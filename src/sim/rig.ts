// The rig (DESIGN §3.1, §6.2, §8.6): a placed board plus everything the bench adds to it (bench supply, function generator, scope probes,
// the DMM, hidden-parameter / condition overrides, smoked parts) becomes ONE compiled circuit. Pure: the same inputs give the same circuit
// (compileNetlist memoises by netlist hash, so "compile if dirty" is the memo). sim never imports the engine: inputs are plain structural types.
//
// Conventions fixed here (assumptions, listed in the M2-1 report):
//  - node names are lower-cased connector ids (compile's probe parser lower-cases names); unnamed nodes are 'n<id>', ground is '0';
//  - scope probes and the DMM voltage range load their node with 10 Mohm (DESIGN §3.12), the DMM current range is a 0.1 ohm series branch;
//  - the bench supply is the BENCH device (ideal in CV mode until the CC task), the generator is an ideal V source behind rOut (default 50 ohm).
import type { PartDef, PartKind } from '../data/parts/types';
import { INSTRUMENTS } from '../data/parts';
import type { HeatDef, SupplyDef } from '../data/levels/types';
import type { Board, Pad } from './board/types';
import { boardToNetlist } from './mna/netlist';
import { compileNetlist } from './mna/compile';
import { applyFailures } from './smoke';
import { pulse, pwl, sine, type Wave } from './mna/waveforms';
import type { Circuit, Element, Netlist } from './mna/types';
import type { RatedPart } from './thermal';
import type { Connectivity } from './board/connectivity';

export interface RigIssue { key: string; vars: Record<string, string | number> }
export interface RigBoard extends Board { probes: { ch: 1 | 2; pad: Pad }[]; meter: { mode: string; pads: Pad[] } }
export interface RigOverride { target: string; key: string; value: number }
export interface RigGen { shape: 'sine' | 'square' | 'triangle' | 'pulse'; f: number; vpp: number; offset: number }

export interface RigInput {
  board: RigBoard;
  getDef: (partId: string) => PartDef | undefined;
  supplies: readonly SupplyDef[];
  supply: { v: number; ilim: number };
  gen: RigGen;
  overrides?: readonly RigOverride[];
  smoked?: readonly string[];
  ambientC?: number;
  /** Include the scope probes and the DMM (live view). The pure bench leaves them out. */
  instruments?: boolean;
  /** Node names that get a 10 Mohm probe load (the bench's spec probes). */
  probeLoads?: readonly string[];
  /** Bench-only resistors between two nodes (level `bench.testLoads`); an override whose target is the load's id sets its `r`. */
  testLoads?: readonly { id: string; a: string; b: string; r: number }[];
  /** Chapter 4: seconds of the compressed thermal clock of a bare TO-220 regulator (see BenchPlan.regTau); absent = the real 60 s. */
  regTau?: number;
  /** Chapter 6 (6-5): the temperature program of a fixed NTC (BenchPlan.heat): its resistor becomes a time-programmed NTCT element. */
  heat?: HeatDef;
  /** Chapter 9 (R-3): the plug is out. No bench source is connected and the set's own constant-current loads (its supply) draw nothing: only what is
   *  on the board (capacitors, resistors, a discharge tool) remains. */
  unplugged?: boolean;
  /** Chapter 9 (R-3): resistors from a pad's node to ground (node 0, the chassis): the discharge tool clipped on. */
  toChassis?: readonly { id: string; pad: Pad; r: number }[];
}

export interface Rig {
  circuit: Circuit | null;
  netlist: Netlist;
  conn: Connectivity;
  errors: RigIssue[];
  rated: RatedPart[];
  /** part uid -> PartKind (for applyFailures / explainers). */
  kinds: Record<string, PartKind>;
  /** Node name at a pad, or null when nothing terminates there. */
  padNode(pad: Pad): string | null;
  /** Replace `@partId#n[.PIN]` tokens by element ids / node names; null when a token or an element / node is missing. */
  resolve(probe: string): string | null;
  /** Element ids of every source (battery, bench supply, generator) for the supply-power metric. */
  sources: string[];
  /** Probe expressions of the two scope channels ('' = no probe) and the DMM element id ('' = none). */
  scope: [string, string];
  dmm: string;
}

const TOKEN = /@([a-z0-9-]+)#(\d+)(?:\.(\+|-|[A-Za-z0-9]+))?/g;

export const PROBE_RIN = 10e6;
export const DMM_BURDEN = 0.1;
/** Insulation resistance of the isolation transformer: the only thing that ties the floating mains to ground (a numerical reference, ohm). */
export const MAINS_ISO = 1e8;
const SQRT2 = Math.sqrt(2);
/** The constant-current load's switch-on: 0 until `ton`, a 1 ms ramp to its current (a pure function of the element's parameters, so a condition that sets `i` moves it). */
export const ccWave = (i: number, ton: number): Wave => (i > 0 ? pwl([[0, 0], [ton, 0], [ton + 1e-3, i]]) : pwl([[0, 0]]));
const INST = (id: string): Record<string, number> => INSTRUMENTS.find((i) => i.id === id)!.model;

export function genWave(g: RigGen): Wave {
  const T = 1 / g.f, lo = g.offset - g.vpp / 2, hi = g.offset + g.vpp / 2;
  switch (g.shape) {
    case 'sine': return sine(g.vpp / 2, g.f, 0, g.offset);
    case 'square': return pulse(lo, hi, T / 2 - 1e-9, { rise: 1e-9, fall: 1e-9, period: T });
    case 'triangle': return pulse(lo, hi, 0, { rise: T / 2, fall: T / 2, period: T });
    default: return pulse(lo, hi, 0.1 * T - 1e-9, { rise: 1e-9, fall: 1e-9, period: T });
  }
}

/** The probe temperature of a heat program (deg C over time) as a PWL: the program's points, plus seeded noise of +-noiseK every noiseDt seconds. Pure: the same def gives the same wave. */
export function heatWave(h: HeatDef): Wave {
  const pts = h.pts, tEnd = pts[pts.length - 1]![0];
  const base = (t: number): number => { for (let k = 1; k < pts.length; k++) if (t <= pts[k]![0]) { const [t0, y0] = pts[k - 1]!, [t1, y1] = pts[k]!; return t1 > t0 ? y0 + ((t - t0) / (t1 - t0)) * (y1 - y0) : y1; } return pts[pts.length - 1]![1]; };
  if (!h.noiseK || !h.noiseDt) return pwl(pts.map(([t, y]) => [t, y]));
  let a = (h.seed ?? 1) >>> 0;
  const rnd = (): number => { a = (a + 0x6d2b79f5) >>> 0; let x = a; x = Math.imul(x ^ (x >>> 15), x | 1); x ^= x + Math.imul(x ^ (x >>> 7), x | 61); return ((x ^ (x >>> 14)) >>> 0) / 4294967296; };   // mulberry32
  const out: [number, number][] = [], n = Math.round(tEnd / h.noiseDt);
  for (let k = 0; k <= n; k++) { const t = k * h.noiseDt; out.push([t, base(t) + (k === 0 || k === n ? 0 : (2 * rnd() - 1) * h.noiseK)]); }
  return pwl(out);
}

/** The closedness (0 open, 1 closed) of a contact over time: it closes at `press` with the bounce pattern `k` (open / close times after the first contact), and opens again at `release`
 *  with the mirror image of the same bounce (time reversed about the end of the bounce, DESIGN §2.8 ticket 3-2). No pattern: a plain switch that closes once at `press`. */
export function contactWave(s: Extract<SupplyDef, { kind: 'contact' }>, k: number): Wave {
  const E = 1e-9, pts: [number, number][] = [[0, 0]];
  const to = (t: number, v: number): void => { const last = pts[pts.length - 1]!; if (t <= last[0]) return; pts.push([t, last[1]]); pts.push([t + E, v]); };
  const pat = s.bounce?.[k % (s.bounce?.length || 1)];
  if (!pat || pat.length === 0) {
    to(s.press, 1);
    if (s.release !== undefined) to(s.release, 0);
    return pwl(pts);
  }
  const T = pat[pat.length - 1]! + E;
  to(s.press, 1);
  for (let j = 0; j < pat.length; j++) to(s.press + pat[j]!, j % 2 === 0 ? 0 : 1);
  if (s.release !== undefined) {
    // mirror: the contact stays closed until the bounce window opens, then follows the reversed pattern and ends open
    const rev = pat.map((t) => T - t).reverse();   // times T-c6, T-o6, ..., T-c1, T-o1 (open, close, ...)
    for (let j = 0; j < rev.length; j++) to(s.release + rev[j]!, j % 2 === 0 ? 0 : 1);
    to(s.release + T, 0);
  }
  return pwl(pts);
}

export function buildRig(inp: RigInput): Rig {
  const { getDef } = inp;
  // `pos` overrides (a condition sets the jockey of a fixed slide wire, or a wiper) apply to the board before it is expanded
  const posOv = (inp.overrides ?? []).filter((o) => o.key === 'pos');
  const board: RigBoard = posOv.length === 0 ? inp.board : { ...inp.board, parts: inp.board.parts.map((p) => { const o = posOv.find((x) => x.target === p.uid); return o ? { ...p, pos: o.value } : p; }) };
  const base = boardToNetlist(board, getDef, undefined, { tempC: inp.ambientC ?? 25 });
  const errors: RigIssue[] = [];
  for (const e of base.errors) {
    if (e.code === 'noGround') errors.push({ key: 'rig.noGround', vars: {} });
    else if (e.code === 'noExpander') errors.push({ key: 'rig.noExpander', vars: { part: e.uid ?? '' } });
    else if (e.code === 'badValue') errors.push({ key: 'rig.badValue', vars: { part: e.uid ?? '' } });
    else errors.push({ key: 'rig.board', vars: { code: e.code, part: e.uid ?? '' } });
  }
  const kinds: Record<string, PartKind> = {};
  const rated: RatedPart[] = [];
  for (const p of board.parts) {
    const d = getDef(p.partId); if (!d) continue;
    kinds[p.uid] = d.kind;
    const v = d.variants.find((x) => x.id === p.variant) ?? d.variants[0]!;
    const m = d.model as Record<string, number | undefined>, cNow = (p.value ?? m.c ?? 0) * (p.drift ?? 1);
    const esr = (d.kind === 'C' || d.kind === 'CE') && m.tanD && m.fTan && cNow > 0 ? m.tanD / (2 * Math.PI * m.fTan * cNow) : undefined;
    rated.push({ id: p.uid, kind: d.kind, ratings: v.ratings, thermal: v.thermal, ...(esr !== undefined ? { esr } : {}) });
  }
  const names = base.netlist.nodeNames.map((n) => n.toLowerCase());
  const nodeId = (n: string): number => names.indexOf(n.toLowerCase());
  const connNode = (id: string): number => { const c = base.conn.connectorNodes[id]; return c === undefined ? -1 : c; };
  let elements: Element[] = base.netlist.elements.map((e) => ({ ...e, p: { ...e.p } }));

  // overrides (hidden parameters, bench conditions), then smoked parts behave as failed parts
  for (const o of inp.overrides ?? []) if (o.key !== 'pos') for (const e of elements) if (e.owner === o.target || e.id === o.target) e.p[o.key] = o.value;
  // chapter 9: an aged part measures drift x its marking (the resistor's own resistance, the capacitor's own capacitance; a bleeder stays as it is)
  for (const p of board.parts) if (p.drift !== undefined && p.drift > 0) for (const e of elements) if (e.owner === p.uid && e.id === p.uid) { if (e.kind === 'R' && e.p.r !== undefined) e.p.r *= p.drift; if (e.kind === 'C' && e.p.c !== undefined) e.p.c *= p.drift; }
  let nl: Netlist = { nodeNames: names, elements, models: {}, modelTypes: {} };
  if (inp.smoked && inp.smoked.length > 0) nl = applyFailures(nl, inp.smoked, kinds);
  elements = nl.elements.slice();

  // a tolerance condition: `{ target: '*tol', key: 'Vt' | 'Bf', value: -1 | 0 | 1 }` puts every part that has that tolerance range at its datasheet minimum, nominal or maximum (5-2: the threshold voltage at min, typ and max)
  for (const o of inp.overrides ?? []) if (o.target === '*tol') for (const p of board.parts) {
    const d = getDef(p.partId), r = d?.tolerance?.[o.key]; if (!d || !Array.isArray(r)) continue;
    for (const e of elements) if (e.owner === p.uid && e.p[o.key.toLowerCase()] !== undefined) e.p[o.key.toLowerCase()] = o.value < 0 ? r[0] : o.value > 0 ? r[1] : e.p[o.key.toLowerCase()]!;
  }
  // bench-provided sources
  const sources: string[] = elements.filter((e) => e.kind === 'BAT' || e.kind === 'BENCH' || e.kind === 'V').map((e) => e.id);
  const add = (e: Element): void => { elements.push(e); };
  const nodeNames = names.slice();
  if (inp.unplugged) elements = elements.filter((e) => e.kind !== 'CCL');
  for (const s of inp.unplugged ? [] : inp.supplies) {
    const a = connNode(s.plus), b = connNode(s.minus);
    if (a < 0 || b < 0) continue;
    if (s.kind === 'bench') { add({ id: s.id, kind: 'BENCH', owner: s.id, nodes: [a, b], p: { v: s.fixed ?? inp.supply.v, ilim: inp.supply.ilim } }); sources.push(s.id); }
    else if (s.kind === 'mains') {
      add({ id: s.id, kind: 'V', owner: s.id, nodes: [a, b], p: { v: 0, vrms: s.vrms, f: s.f }, wave: sine(s.vrms * SQRT2, s.f) });
      add({ id: `${s.id}.iso`, kind: 'R', owner: s.id, nodes: [b, 0], p: { r: MAINS_ISO } });
      sources.push(s.id);
    }
    else if (s.kind === 'pin') {   // the customer's driven pin: a source behind rOut; a condition may set v, pwm (1 = 100 Hz style on / off) and sine
      const mid = nodeNames.length; nodeNames.push(`${s.id}#o`);
      const p: Record<string, number> = { v: s.v, pwm: s.pwm ?? 0, f: s.f ?? 100, duty: s.duty ?? 0.5, sine: s.sine ?? 0 };
      if (s.ac !== undefined) p.ac = s.ac;
      if (s.lo !== undefined) p.vlo = s.lo;
      add({ id: s.id, kind: 'V', owner: s.id, nodes: [mid, b], p });
      add({ id: `${s.id}.r`, kind: 'R', owner: s.id, nodes: [mid, a], p: { r: s.rOut } });
      sources.push(s.id);
    }
    else if (s.kind === 'contact') add({ id: s.id, kind: 'SWT', owner: s.id, nodes: [a, b], p: { ron: s.ron ?? 0.05, roff: 1e9, pattern: 0 }, wave: contactWave(s, 0) });
    else {
      const mid = nodeNames.length; nodeNames.push(`${s.id}#o`);
      add({ id: s.id, kind: 'V', owner: s.id, nodes: [mid, b], p: { v: inp.gen.offset }, wave: genWave(inp.gen) });
      add({ id: `${s.id}.r`, kind: 'R', owner: s.id, nodes: [mid, a], p: { r: s.rOut ?? INST('inst-fgen').rOut! } });
      sources.push(s.id);
    }
  }
  // overrides targeting a bench source (conditions such as "12 V supply") apply to the injected element too
  for (const o of inp.overrides ?? []) for (const e of elements) if (e.owner === o.target && (e.kind === 'BENCH' || e.kind === 'V' || e.kind === 'SWT' || (e.kind === 'R' && e.id === `${o.target}.r`))) e.p[o.key] = o.value;   // (a pin's output resistance `r` too)
  // a pin's wave follows its (possibly overridden) parameters: a sine about v, or a pwm square between v and 0 V, else a plain DC level
  for (const e of elements) if (e.kind === 'V' && e.p.pwm !== undefined && e.p.duty !== undefined) {
    if (e.p.sine > 0) e.wave = sine(e.p.sine, e.p.f, 0, e.p.v);
    else if (e.p.pwm === 1) { const T = 1 / e.p.f; e.wave = pulse(e.p.vlo ?? 0, e.p.v, e.p.duty * T - 2e-6, { rise: 1e-6, fall: 1e-6, period: T }); }
  }
  // the mains' voltage and frequency are picked by the condition / selector (`vrms`, `f`)
  for (const e of elements) if (e.kind === 'V' && e.p.vrms !== undefined && e.wave?.k === 'sine') e.wave = sine(e.p.vrms * SQRT2, e.p.f ?? e.wave.f);
  // the constant-current loads switch on after `ton`; the regulator's thermal clock runs on game time (4-3) and knows the ambient it sits in
  for (const e of elements) {
    if (e.kind === 'CCL' && e.p.cc === 1) e.wave = ccWave(e.p.i, e.p.ton ?? 0);
    if (e.kind === 'REG') { e.p.ta = inp.ambientC ?? 25; if (inp.regTau !== undefined) e.p.tau = (inp.regTau * e.p.tau) / 60; }
  }
  // chapter 6 (6-5): a fixed NTC whose probe temperature follows the heat program becomes a time-programmed thermistor (its own R25 and B)
  if (inp.heat) {
    const part = board.parts.find((p) => p.uid === inp.heat!.part), d = part ? getDef(part.partId) : undefined;
    if (part && d?.kind === 'NTC') {
      const wave = heatWave(inp.heat);
      elements = elements.map((e) => (e.owner === part.uid && e.kind === 'R' ? { ...e, kind: 'NTCT', p: { r25: d.model.R25!, b: d.model.B!, t0: d.model.T0 ?? 298.15 }, wave } : e));
    }
  }
  // a contact's bounce pattern is picked by the condition (`key: 'pattern'`)
  for (const e of elements) if (e.kind === 'SWT') { const sd = inp.supplies.find((x) => x.id === e.owner); if (sd && sd.kind === 'contact') e.wave = contactWave(sd, Math.round(e.p.pattern ?? 0)); }

  const padName = (pad: Pad): string | null => { const k = base.conn.nodeOfPad(pad); return k < 0 ? null : names[k]!; };
  const scope: [string, string] = ['', ''];
  let dmm = '';
  if (inp.instruments) {
    for (const pr of board.probes) {
      const n = padName(pr.pad); if (n === null) continue;
      const k = nodeId(n);
      if (k > 0) { add({ id: `ch${pr.ch}`, kind: 'R', owner: `ch${pr.ch}`, nodes: [k, 0], p: { r: PROBE_RIN } }); scope[pr.ch - 1] = `v(${n})`; }
      else scope[pr.ch - 1] = 'v(0)';
    }
    const m = board.meter;
    if (m.mode !== 'off' && m.mode !== 'ohm' && m.pads.length >= 1) {
      const a = padName(m.pads[0]!), b = m.pads.length > 1 ? padName(m.pads[1]!) : '0';
      const ia = a === null ? -1 : nodeId(a), ib = b === null ? -1 : nodeId(b);
      if (ia >= 0 && ib >= 0 && ia !== ib) {
        if (m.mode === 'dca') add({ id: 'dmm', kind: 'AM', owner: 'dmm', nodes: [ia, ib], p: { r: INST('inst-dmm').burdenAmps! } });
        else add({ id: 'dmm', kind: 'R', owner: 'dmm', nodes: [ia, ib], p: { r: INST('inst-dmm').rinVolts! } });
        dmm = 'dmm';
      }
    }
  }
  // a test load's end is a connector / node name, `0`, or a part pin `@partId#n.PIN` (the cell under test's + terminal)
  const endNode = (ref: string): number => {
    const m = /^@([a-z0-9-]+)#(\d+)\.(.+)$/.exec(ref);
    if (m) { const uid = board.parts.filter((p) => p.partId === m[1]!)[Number(m[2]) - 1]?.uid, d = getDef(m[1]!), idx = d ? d.pins.indexOf(m[3]!) : -1, ns = uid ? base.conn.pinNodes[uid] : undefined; return ns && idx >= 0 ? ns[idx]! : -1; }
    return ref === '0' || ref.toLowerCase() === 'gnd' ? 0 : nodeNames.indexOf(ref.toLowerCase());
  };
  for (const tl of inp.testLoads ?? []) {   // bench-only test loads: a condition overrides their r
    const ov = (inp.overrides ?? []).find((o) => o.target === tl.id && o.key === 'r');
    const ia = endNode(tl.a), ib = endNode(tl.b);
    if (ia >= 0 && ib >= 0 && ia !== ib) add({ id: tl.id, kind: 'R', owner: tl.id, nodes: [ia, ib], p: { r: ov ? ov.value : tl.r } });
  }
  for (const tl of inp.toChassis ?? []) { const n = padName(tl.pad), k = n === null ? -1 : nodeId(n); if (k > 0) add({ id: tl.id, kind: 'R', owner: tl.id, nodes: [k, 0], p: { r: tl.r } }); }
  for (const n of inp.probeLoads ?? []) { const k = nodeNames.indexOf(n.toLowerCase()); if (k > 0) add({ id: `load.${n.toLowerCase()}`, kind: 'R', owner: '', nodes: [k, 0], p: { r: PROBE_RIN } }); }

  const netlist: Netlist = { nodeNames, elements, models: {}, modelTypes: {} };
  const comp = compileNetlist(netlist);
  const circuit = comp.ok ? comp.circuit : null;
  if (!comp.ok) for (const e of comp.errors) errors.push({ key: 'rig.compile', vars: { id: e.id, detail: e.message } });

  const partsOf = (id: string): string[] => board.parts.filter((p) => p.partId === id).map((p) => p.uid);
  const resolve = (probe: string): string | null => {
    let bad = false;
    const out = probe.replace(TOKEN, (_m, pid: string, nStr: string, pin: string | undefined) => {
      const uid = partsOf(pid)[Number(nStr) - 1];
      if (uid === undefined) { bad = true; return ''; }
      if (pin === undefined) { const e = elements.find((x) => (x.owner || x.id) === uid); if (!e) { bad = true; return ''; } return e.id; }
      const d = getDef(pid); const idx = d ? d.pins.indexOf(pin) : -1; const ns = base.conn.pinNodes[uid];
      if (idx < 0 || !ns) { bad = true; return ''; }
      return names[ns[idx]!]!;
    });
    if (bad || !circuit) return bad ? null : out;
    const m = /^([vip])\(([^)]*)\)$/i.exec(out.trim());
    if (!m) return null;
    const args = m[2]!.split(',').map((s) => s.trim());
    if (m[1]!.toLowerCase() === 'v') { for (const a of args) if (a.toLowerCase() !== 'gnd' && a !== '0' && circuit.nodeIndex[a.toLowerCase()] === undefined) return null; }
    else if (circuit.elementIndex[args[0]!] === undefined) return null;
    return out;
  };
  return { circuit, netlist, conn: base.conn, errors, rated, kinds, padNode: padName, resolve, sources, scope, dmm };
}
