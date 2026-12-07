// Queries (DESIGN §8.5): everything the UI shows. Read-only: none of these mutates the state; derived data is recomputed from the saved
// solution (live.x / live.hist) on the saved board, so a loaded save answers exactly as the running game did.
import { TESTBED_BOARDS } from '../data/testbed';
import { dmath } from '@core/numerics';
import type { QueryFn } from '@core/kit';
import { PARTS } from '../data/parts';
import type { LevelDef } from '../data/levels/types';
import type { Connectivity } from '../sim/board/connectivity';
import type { PlacedPart } from '../sim/board/types';
import type { Pad } from '../sim/board/types';
import { pinPads } from '../sim/board/footprints';
import { checkRatings, ratingProbes } from '../sim/ratings';
import { explainFailure, plainNumber, si, sig, type DebCtx, type ExplainContext, type LedLoop, type OaChannel } from '../sim/explain';
import { nameVars, partNames, plainProbe } from './names';
import { elementPowers, thermalState } from '../sim/thermal';
import { SCOPE_SCREEN_POINTS } from '../sim/live';
import { makeProbe } from '../sim/mna/tran';
import { solveOp } from '../sim/mna/op';
import { compileNetlist } from '../sim/mna/compile';
import { nodeVoltage, terminalCurrents } from '../sim/mna/stamp';
import type { Circuit, Element } from '../sim/mna/types';
import type { Rig } from '../sim/rig';
import { t } from '../i18n';
import { REGIONS } from '../regions';
import { formatMinor } from '../regions/data';
import { padKey } from '../sim/board/grid';
import { allowedValues, allowedVariants, getDef } from './board';
import { partPrice } from './metrics';
import { FAILURE_LOG_CAP, SCOPE_POINTS_CAP, UNDO_CAP, type NodeState, type TicketState } from './state';
import { isUnlocked, levelDefOf } from './tickets';
import { liveRig } from './ticket-run';
import { specUnit } from './spec-unit';
import { balanceFormula, rSide } from './nullcheck';
import { say } from './text';
import { buildDebrief, starsRule } from './debrief';
import { condLabel, hasTool } from './money';
import { makeUiQueries, scopeTarget, shoebox } from './ui';
import { gadgetOf } from './gadget';
import { chargeView } from './charge';
import { primerOf } from './primer';
import { primersOf, JOB_CARDS } from './primers/index';

const regionString = (region: string, key: string): string => { const v = REGIONS.get(region).strings[key]; if (v === undefined) throw new Error(`Region '${region}' has no string '${key}'.`); return v; };

interface Solution { rig: Rig; ckt: Circuit; x: Float64Array; state: number[] }
function solution(tk: TicketState, def: LevelDef): Solution | null {
  const rig = liveRig(tk, def), ckt = rig.circuit;
  if (!ckt || rig.errors.length > 0 || ckt.dim === 0 || tk.live.x.length !== ckt.dim || tk.live.hist.length !== ckt.stateSize) return null;
  return { rig, ckt, x: Float64Array.from(tk.live.x), state: tk.live.hist };
}

/** Solutions this module built (liveFrame passes its one solution to nodes / currents / thermal / ratings so the rig is built once per frame). */
const MINE = new WeakSet<object>();
const given = (pre: unknown): Solution | null => (typeof pre === 'object' && pre !== null && MINE.has(pre) ? (pre as Solution) : null);
const mineSolution = (tk: TicketState, def: LevelDef): Solution | null => { const s = solution(tk, def); if (s) MINE.add(s); return s; };

/** How the chit explains the payout: "fee $3.00 + $1.00 per new star". */
const payText = (def: LevelDef, pack: ReturnType<typeof REGIONS.get>): string => (def.pay ? t('pay.explain', { fee: formatMinor(def.pay.fee, pack), perStar: formatMinor(def.pay.perStar, pack) }) : '');
const PREDICT_GRADE: Record<string, string> = { exact: 'bench.predict.exact', close: 'bench.predict.close', miss: 'bench.predict.miss' };
/** Every number in a player text goes through plainNumber: no exponent notation, no float noise, noise-floor values as 0 (H15). */
/** 4 significant digits; the plain-words bench misses (`bench.plain.*`) add digits on purpose until a reading just outside its band no longer prints as the edge it missed (0.7, Mina). */
const cleanVars = (key: string, vars: Record<string, string | number>): Record<string, string | number> => { const o: Record<string, string | number> = {}; for (const [k, v] of Object.entries(vars)) o[k] = typeof v === 'number' ? plainNumber(v, key.startsWith('bench.plain.') ? 8 : 4) : v; return o; };
const text = (f: { key: string; vars: Record<string, string | number> }): string => say(f.key, cleanVars(f.key, f.vars));

/** Context the explainers need to put the player's own numbers in (resistances, electrolytics, supply and LED figures). */
/** 3-2: what OUT did. From the scope's own sweep when it is complete (the same samples the player sees), otherwise the exact RC response of the same circuit. */
function debounceTrace(tk: TicketState, def: LevelDef, r: number, c: number, vSrc: number): DebCtx | undefined {
  const k = def.supplies.find((x) => x.kind === 'contact'); if (!k || k.press === undefined || k.release === undefined) return undefined;
  const pull = tk.board.parts.find((p) => p.partId === 'pullup-10k'), rPull = pull ? (getDef(pull.partId)!.model.R ?? 10e3) : 10e3;
  const sc = tk.live.scope, n = SCOPE_SCREEN_POINTS;
  if (sc.dt > 0 && sc.ch1.length >= n) {
    const at = (t: number): number => Math.max(0, Math.min(sc.ch1.length - 1, Math.round((t - sc.t0) / sc.dt))), seg = (a: number, b: number): number[] => sc.ch1.slice(at(a), at(b) + 1);
    const press = seg(k.press, k.release), rel = seg(k.release, sc.t0 + (sc.ch1.length - 1) * sc.dt);
    if (press.length > 0 && rel.length > 0) return { vStart: sc.ch1[Math.max(0, at(k.press) - 1)]!, vLow: Math.min(...press), vAtRelease: sc.ch1[at(k.release)]!, vHigh: Math.max(...rel), tPress: k.press, tRelease: k.release, rPull, fromScope: true };
  }
  const end = 0.1, dtl = k.release - k.press, vRel = vSrc * dmath.exp(-dtl / (r * c));
  return { vStart: vSrc, vLow: vRel, vAtRelease: vRel, vHigh: vSrc - (vSrc - vRel) * dmath.exp(-(end - k.release) / ((r + rPull) * c)), tPress: k.press, tRelease: k.release, rPull, fromScope: false };
}
/** The parts that lie on some loop through `led` (a simple path between its two pin nodes that does not use the LED itself):
 *  board parts join the nodes of their pins, bench and pin supplies join their two connectors. Tiny boards: a bounded search. */
function loopParts(conn: Connectivity, parts: readonly PlacedPart[], def: LevelDef, led: string): Set<string> {
  const adj = new Map<number, { to: number; id: string }[]>();
  const edge = (a: number | undefined, b: number | undefined, id: string): void => {
    if (a === undefined || b === undefined || a < 0 || b < 0 || a === b) return;
    (adj.get(a) ?? adj.set(a, []).get(a)!).push({ to: b, id }); (adj.get(b) ?? adj.set(b, []).get(b)!).push({ to: a, id });
  };
  for (const q of parts) { const ns = conn.pinNodes[q.uid] ?? []; for (let i = 0; i < ns.length; i++) for (let j = i + 1; j < ns.length; j++) edge(ns[i], ns[j], q.uid); }
  for (const su of def.supplies) if ('plus' in su && 'minus' in su) edge(conn.connectorNodes[su.plus], conn.connectorNodes[su.minus], `supply:${su.id}`);
  const [a, b] = conn.pinNodes[led] ?? [];
  const out = new Set<string>();
  if (a === undefined || b === undefined || a < 0 || b < 0) return out;
  const seen = new Set<number>([a]), path: string[] = [];
  let budget = 20000;
  const walk = (n: number): void => {
    if (--budget < 0) return;
    if (n === b) { for (const id of path) out.add(id); return; }
    for (const e of adj.get(n) ?? []) {
      if (e.id === led || seen.has(e.to)) continue;
      seen.add(e.to); path.push(e.id); walk(e.to); path.pop(); seen.delete(e.to);
    }
  };
  walk(a);
  return out;
}
function explainCtx(tk: TicketState | null, def: LevelDef | undefined, prior = 0): ExplainContext {
  const kinds: Record<string, string> = {};
  const names: Record<string, string> = tk ? partNames(tk.board) : {};
  const ctx: ExplainContext = { resistance: {}, electrolytic: [], led: {}, miss: { names, kinds }, prior };
  if (!tk || !def) return ctx;
  const rig = liveRig(tk, def);
  let vSupply = 0, rSource = 0;
  for (const e of rig.netlist.elements) {
    if (e.kind === 'BAT') { vSupply = Math.max(vSupply, e.p.emf ?? 0); rSource = e.p.r ?? 0; }
    if (e.kind === 'BENCH') vSupply = Math.max(vSupply, e.p.v ?? 0);
  }
  const resistors = tk.board.parts.filter((p) => getDef(p.partId)?.kind === 'R' && p.value !== null);
  const rRes = resistors.reduce((a, p) => a + (p.value ?? 0), 0);
  const rWhat = resistors.length === 1 ? names[resistors[0]!.uid]! : `${resistors.length} resistors`;
  const nLeds = tk.board.parts.filter((p) => getDef(p.partId)?.kind === 'LED').length;
  if (def.explain) ctx.miss!.mode = def.explain;
  if (def.explain === 'divider') {   // 2-1: the player's top resistor (IN to OUT) and bottom resistor (OUT to GND), the fixed load, the supply
    const cn = rig.conn.connectorNodes, nIn = cn.IN ?? -1, nOut = cn.OUT ?? -1, nGnd = cn.GND ?? -1;
    const between = (a: number, b: number): number => { let sum = 0, any = false; for (const p of resistors) { const n = rig.conn.pinNodes[p.uid] ?? []; if ((n[0] === a && n[1] === b) || (n[0] === b && n[1] === a)) { sum += p.value ?? 0; any = true; } } return any ? sum : 0; };
    const fixedLoad = tk.board.parts.find((p) => p.fixed && getDef(p.partId)?.kind === 'LOAD'), load = fixedLoad ? (getDef(fixedLoad.partId)!.model.R ?? 0) : 0;
    const r1 = between(nIn, nOut), r2 = between(nOut, nGnd);
    if (r1 > 0 && r2 > 0 && load > 0) ctx.divider = { r1, r2, rLoad: load, vin: vSupply };
    else if (load > 0 && resistors.length > 0) {   // no resistor from OUT to GND: say which half is missing instead of "check each value"
      const touches = (n: number): boolean => n >= 0 && resistors.some((p) => (rig.conn.pinNodes[p.uid] ?? []).includes(n));
      if (r1 > 0 && r2 === 0 && !touches(nGnd)) ctx.dividerFault = { kind: resistors.length === 1 ? 'nobottom' : 'floating', r1, rLoad: load, vin: vSupply };
      else if (r1 === 0 && r2 > 0 && !touches(nIn)) ctx.dividerFault = { kind: 'notop', r1: 0, rLoad: load, vin: vSupply };
    }
  }
  // chapter 3: the player's RC filter (the resistor and the capacitor between them), the scope probe's load, and the coil with its rail
  if (def.explain === 'rc' || def.explain === 'debounce') {
    const caps = tk.board.parts.filter((p) => { const k = getDef(p.partId)?.kind; return (k === 'C' || k === 'CE') && p.value !== null; });
    const res = resistors.filter((p) => !p.fixed);
    const crossSpec = def.bench.specs.find((x) => x.kind === 'metric' && x.metric === 'crossingTime');
    const rr = res.reduce((a, p) => a + (p.value ?? 0), 0), cc = caps.reduce((a, p) => a + (p.value ?? 0), 0);
    if (crossSpec && crossSpec.kind === 'metric' && rr > 0 && cc > 0) ctx.rc = { r: rr, c: cc, rProbe: 10e6, vSrc: vSupply, level: crossSpec.params?.level ?? 0, tLo: crossSpec.lo, tHi: crossSpec.hi };
    if (def.explain === 'debounce' && ctx.rc) ctx.rc.deb = debounceTrace(tk, def, rr, cc, vSupply);
  }
  if (def.explain === 'coil') {
    const relay = tk.board.parts.find((p) => getDef(p.partId)?.kind === 'RELAY');
    if (relay) {
      const rails = def.supplies.filter((x) => x.kind === 'bench' && x.fixed !== undefined);
      const wired = rails.filter((x) => { const n = rig.conn.connectorNodes[x.plus]; return n !== undefined && n >= 0 && (rig.conn.nodes[n]?.pins.length ?? 0) > 0; });
      const m = getDef(relay.partId)!.model;
      ctx.coil = { relay: relay.uid, rCoil: m.Rcoil ?? 200, lCoil: m.Lcoil ?? 0.1, iPull: m.Ipull ?? 0.04, rSeries: resistors.filter((p) => !p.fixed).reduce((a, p) => a + (p.value ?? 0), 0), vRail: wired.length > 0 ? Math.max(...wired.map((x) => (x as { fixed?: number }).fixed ?? 0)) : 0 };
    }
  }
  // chapter 4: the rectifier, the Zener shunt, the regulator and the LM317 as built
  if (def.explain === 'rectifier') {
    const load = tk.board.parts.find((p) => p.fixed && getDef(p.partId)?.model.cc !== undefined);
    ctx.rect = { c: tk.board.parts.filter((p) => getDef(p.partId)?.kind === 'CE' && p.value !== null).reduce((a, p) => a + (p.value ?? 0), 0), i: load?.value ?? 0.1, nDiodes: tk.board.parts.filter((p) => !p.fixed && getDef(p.partId)?.kind === 'D').length };
  }
  if (def.explain === 'zener') {
    const z = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'Z'), zd = z ? getDef(z.partId) : undefined;
    ctx.zener = { r: resistors.filter((p) => !p.fixed).reduce((a, p) => a + (p.value ?? 0), 0), vz: zd ? ((zd.variants[0]!.ratings.Vz ?? zd.model.BV ?? 5.1)) : 5.1, slope: zd?.model.Rs ?? 7, izt: zd?.model.Ibv ?? 0.005 };
  }
  if (def.explain === 'regulator') {
    const reg = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'REG'), rd = reg ? getDef(reg.partId) : undefined, rv = rd ? (rd.variants.find((x) => x.id === reg!.variant) ?? rd.variants[0]!) : undefined;
    ctx.reg = { rpre: resistors.filter((p) => !p.fixed).reduce((a, p) => a + (p.value ?? 0), 0), vrail: Math.max(0, ...def.supplies.map((x) => (x.kind === 'bench' ? x.fixed ?? 0 : 0))), vout: rd?.model.Vreg ?? 5, theta: rv?.thermal.thetaJA ?? 54, ta: def.bench.ambientC, tjMax: def.bench.tjLimit ?? 125 };
  }
  if (def.explain === 'lm317') {
    const reg = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'REG');
    if (reg) {
      const nodes = rig.conn.pinNodes[reg.uid] ?? [], nAdj = nodes[0] ?? -1, nOut = nodes[1] ?? -1, nGnd = rig.conn.connectorNodes.GND ?? -1;
      const between = (a: number, b: number): number => resistors.filter((p) => { const n = rig.conn.pinNodes[p.uid] ?? []; return (n[0] === a && n[1] === b) || (n[0] === b && n[1] === a); }).reduce((acc, p) => acc + (p.value ?? 0), 0);
      const r1 = between(nAdj, nOut), r2 = between(nAdj, nGnd);
      if (r1 > 0 && r2 > 0) ctx.lm317 = { r1, r2 };
    }
  }
  // chapter 5: the fan driver, the strip gate, the NAND, the amplifier and the exam amplifier as built
  const nodesOf = (uid: string): number[] => rig.conn.pinNodes[uid] ?? [];
  const resBetween = (a: number, b: number): number => resistors.filter((p) => !p.fixed).filter((p) => { const n = nodesOf(p.uid); return (n[0] === a && n[1] === b) || (n[0] === b && n[1] === a); }).reduce((acc, p) => acc + (p.value ?? 0), 0);
  const q5 = tk.board.parts.find((p) => !p.fixed && ['NPN', 'DARLINGTON'].includes(getDef(p.partId)?.kind ?? '')), qd = q5 ? getDef(q5.partId) : undefined;
  const cn = rig.conn.connectorNodes;
  if (def.explain === 'switch' && q5 && qd) {
    const pinSupply = def.supplies.find((x) => x.kind === 'pin'), rb = resistors.filter((p) => !p.fixed).reduce((a, p) => a + (p.value ?? 0), 0), v = qd.variants.find((x) => x.id === q5.variant) ?? qd.variants[0]!;
    ctx.sw = { loadName: t('name.load.fan'), rb, rpin: pinSupply?.kind === 'pin' ? pinSupply.rOut : 25, vpin: pinSupply?.kind === 'pin' ? pinSupply.v : 5, vfan: 12, rfan: 60, beta: qd.model.Bf ?? qd.model.bf ?? (qd.model.hFEmin ?? 100), icLimit: v.ratings.Ic ?? 0.2, pRated: v.ratings.Ptot ?? 0.625, part: q5.uid };
    if (qd.kind === 'NPN' && qd.model.Bf !== undefined) ctx.sw.beta = qd.model.Bf;
  }
  if (def.explain === 'fet') {
    const m = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'NMOS'), md = m ? getDef(m.partId) : undefined, strip = tk.board.parts.find((p) => p.fixed && getDef(p.partId)?.id === 'led-strip');
    if (m && md) {
      const rng = md.tolerance?.Vt, vt = Array.isArray(rng) ? rng : [md.model.Vt ?? 1.5, md.model.Vt ?? 1.5], th = md.variants.find((x) => x.id === m.variant)?.thermal.thetaJA ?? md.variants[0]!.thermal.thetaJA;
      const gnd = cn.GND ?? -1, gate = nodesOf(m.uid)[md.pins.indexOf('G')] ?? -1;
      ctx.fet = { part: m.uid, vgs: 3.3, vstrip: 12, rstrip: strip ? (getDef(strip.partId)!.model.R ?? 40) : 40, vth: { minimum: vt[0]!, typical: md.model.Vt ?? vt[0]!, maximum: vt[1]! }, theta: th, vleak: 1.8, rpd: resBetween(gate, gnd) };
    }
  }
  if (def.explain === 'gate') {
    const nOut = cn.OUT ?? -1, nGnd = cn.GND ?? -1, rcs = resistors.filter((p) => !p.fixed && nodesOf(p.uid).includes(nOut)), base = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'NPN'), baseNode = base ? nodesOf(base.uid)[getDef(base.partId)!.pins.indexOf('B')] ?? -1 : -1;
    ctx.gate = { nDiodes: tk.board.parts.filter((p) => !p.fixed && getDef(p.partId)?.kind === 'D').length, rc: rcs.length > 0 ? (rcs[0]!.value ?? 0) : 1e9, rl: 10e3, vcc: 5, vlow: 0.4, hasPulldown: resBetween(baseNode, nGnd) > 0 };
  }
  if (def.explain === 'amp' && q5 && qd) {
    const n = nodesOf(q5.uid), nC = n[qd.pins.indexOf('C')] ?? -1, nB = n[qd.pins.indexOf('B')] ?? -1, nE = n[qd.pins.indexOf('E')] ?? -1, nV = cn.VCC ?? -1, nG = cn.GND ?? -1;
    const bf = qd.tolerance?.Bf, rng = Array.isArray(bf) ? bf : [qd.model.Bf ?? 200, qd.model.Bf ?? 200];
    // H17: which legs the stage has. A coupling capacitor joins IN to the base and the collector to OUT; the direct "is it there" answers name the likely leg when the swing is dead or wrong.
    const capBetween5 = (a: number, b: number): boolean => tk.board.parts.some((p) => { const k = getDef(p.partId)?.kind, n = nodesOf(p.uid); return !p.fixed && (k === 'C' || k === 'CE') && ((n[0] === a && n[1] === b) || (n[0] === b && n[1] === a)); });
    // H26: the polarity of each coupling capacitor (the + pin is pin 0; it belongs toward the base and toward the collector), the swapped transistor (RC on the emitter pin, RE on the collector
    // pin) and the DC bias point the bench reads (the solved operating point: the signal source is zero at t = 0 and the capacitors are open)
    const capRev = (a: number, b: number): boolean => tk.board.parts.some((p) => { const k = getDef(p.partId)?.kind, n = nodesOf(p.uid); return !p.fixed && k === 'CE' && n[0] === a && n[1] === b; });
    const ckt = rig.circuit, op = ckt && rig.errors.length === 0 ? solveOp(ckt) : null;
    const vAt = (nd: number): number => (op && op.ok && ckt && nd >= 0 ? (nd === 0 ? 0 : nodeVoltage(op.x, ckt.nodeIndex[rig.netlist.nodeNames[nd]!]!)) : NaN);
    const swapQ = resBetween(nV, nE) > 0 && resBetween(nC, nG) > 0 && resBetween(nV, nC) === 0;
    ctx.amp = { r1: resBetween(nV, nB), r2: resBetween(nB, nG), rc: resBetween(nV, nC), re: resBetween(nE, nG), vcc: 9, rsrc: 600, rload: 47e3, beta: { low: rng[0]!, mid: qd.model.Bf ?? rng[0]!, high: rng[1]! },
      cin: capBetween5(cn.IN ?? -1, nB), cout: capBetween5(nC, cn.OUT ?? -1), cinRev: capRev(cn.IN ?? -1, nB), coutRev: capRev(cn.OUT ?? -1, nC), swapQ,
      dc: { b: vAt(nB), e: vAt(nE), c: vAt(nC) } };
  }
  if (def.explain === 'amplifierexam' && q5) {
    const n = nodesOf(q5.uid), nB = n[1] ?? -1, nC = n[0] ?? -1, nV = rig.conn.nodeOfPad([2, 2]);
    // H14 (hand play 5-5: "RB = 568 kohm", which is 565 k + 3 k): resistors between the same two nodes are in PARALLEL, never added; none at all reads 0 and the explainer says the leg is missing
    const par = (a: number, b: number): number => { const g = resistors.filter((p) => !p.fixed).filter((p) => { const n = nodesOf(p.uid); return (n[0] === a && n[1] === b) || (n[0] === b && n[1] === a); }).reduce((acc, p) => acc + (p.value ? 1 / p.value : 0), 0); return g > 0 ? 1 / g : 0; };
    const rbNodes = par(nV, nB), rcNodes = par(nV, nC);
    ctx.ce = { rb: rbNodes, rc: rcNodes, beta: 100, vcc: 12, vbe: 0.7, joined: nB === nC };
  }
  // chapter 6: every op-amp / comparator channel as built (feedback to each input, input resistor from IN, a capacitor across), the source's resistance, the pull-up, the heat program
  if (def.explain === 'opamp') {
    const amps: OaChannel[] = [], gnd = cn.GND ?? -1, nIn = cn.IN ?? -2;
    const capBetween = (a: number, b: number): boolean => tk.board.parts.some((p) => { const k = getDef(p.partId)?.kind, n = nodesOf(p.uid); return (k === 'C' || k === 'CE') && ((n[0] === a && n[1] === b) || (n[0] === b && n[1] === a)); });
    for (const p of tk.board.parts) {
      const d = getDef(p.partId); if (!d || (d.kind !== 'OPAMP' && d.kind !== 'CMP')) continue;
      const ns = nodesOf(p.uid), at = (pin: string): number => ns[d.pins.indexOf(pin)] ?? -3;
      for (const [ip, im, op] of d.pins.includes('OUT') ? [['IN+', 'IN-', 'OUT']] : [['IN1+', 'IN1-', 'OUT1'], ['IN2+', 'IN2-', 'OUT2']]) {
        const nP = at(ip!), nM = at(im!), nO = at(op!), rfMinus = resBetween(nO, nM), rfPlus = resBetween(nO, nP), capFb = capBetween(nO, nM);
        if (rfMinus === 0 && rfPlus === 0 && !capFb && nO !== cn.OUT) continue;   // an unused channel
        amps.push({ part: p.uid, pinPlus: d.pins.indexOf(ip!) + 1, rfMinus, rfPlus, rIn: resBetween(nIn, nM), rToGnd: resBetween(nM, gnd), capFb, gbw: d.model.GBW ?? 0, sr: d.model.SR ?? 0 });
      }
    }
    const src = def.supplies.find((x) => x.kind === 'pin');
    ctx.oa = { ticket: def.id, amps, rs: src?.kind === 'pin' ? src.rOut : 0, pullup: cn.V5 !== undefined && resBetween(cn.V5, cn.OUT ?? -1) > 0, heat: def.bench.heat?.pts };
  }
  // chapter 9: the gadget figures (the motor, the laser, the reservoir as marked and the line stage's current)
  if (def.explain === 'repair' && def.gadget) {
    const g = def.gadget, gp = tk.board.parts.find((p) => p.uid === g.part), gm = gp ? getDef(gp.partId)?.model ?? {} : {};
    if (g.kind === 'tape') ctx.rep = { kind: 'tape', vStall: (gm.i ?? 0) * (gm.Ra ?? 0), ke: gm.ke ?? 1, rpm: gm.rpm ?? 1, vbe: 0.76 };
    else if (g.kind === 'cd') { const gd = gp ? getDef(gp.partId) : undefined, gv = gd?.variants.find((x) => x.id === gp!.variant) ?? gd?.variants[0]; ctx.rep = { kind: 'cd', ith: gm.Ith ?? 0, inom: gm.Inom ?? 0, imax: gv?.ratings.IFAV ?? 0 }; }
    else if (g.kind === 'boombox') {
      const c = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'CE'), spk = tk.board.parts.find((p) => p.fixed && getDef(p.partId)?.kind === 'SPEAKER');
      ctx.rep = { kind: 'boombox', ...(c ? { cap: { part: c.uid, marked: c.value ?? 0, eff: (c.value ?? 0) * (c.drift ?? 1) } } : {}), rSpk: spk ? getDef(spk.partId)?.model.R ?? 8 : 8 };
    } else if (g.kind === 'handheld') {
      const sp = tk.board.parts.find((p) => !p.fixed && p.partId === 'bat-spring'), cells = tk.board.parts.find((p) => p.fixed && p.partId === 'cells-aa');
      const elR = (uid: string): number => rig.netlist.elements.find((e) => e.id === uid)?.p.r ?? 0;
      const tired = def.bench.conditions.flatMap((c) => c.set ?? []).find((x) => x.target === cells?.uid && x.key === 'r');
      ctx.rep = { kind: 'handheld', ...(sp ? { spring: { part: sp.uid, r: elR(sp.uid), rGood: getDef(sp.partId)?.model.R ?? 0.05 } } : {}), rCells: cells ? elR(cells.uid) : 0.292, vCells: (def.supplies.find((x) => x.kind === 'bench') as { fixed?: number } | undefined)?.fixed ?? 3 };
      if (tired) ctx.rep.rCellsTired = tired.value;
    } else if (g.kind === 'pager') {
      const rb = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'R'), pin = def.supplies.find((x) => x.kind === 'pin');
      const elR = (uid: string): number => rig.netlist.elements.find((e) => e.id === uid)?.p.r ?? 0;
      const q = tk.board.parts.find((p) => getDef(p.partId)?.kind === 'NPN');
      ctx.rep = { kind: 'pager', ...(rb ? { rb: elR(rb.uid), rbPart: rb.uid } : {}), vDrive: pin?.kind === 'pin' ? pin.v : 1.5, rPin: pin?.kind === 'pin' ? pin.rOut : 100, vbe: 0.7, beta: q ? getDef(q.partId)?.model.Bf ?? 100 : 100 };
    } else if (g.kind === 'vcr') {
      const fz = tk.board.parts.find((p) => !p.fixed && getDef(p.partId)?.kind === 'FUSE'), fv = fz ? getDef(fz.partId)?.variants.find((x) => x.id === fz.variant) : undefined;
      ctx.rep = { kind: 'vcr', ...(fz ? { fuse: { part: fz.uid, irated: fv?.ratings.Irated ?? 1 } } : {}) };
    } else {
      const ce = tk.board.parts.filter((p) => !p.fixed && getDef(p.partId)?.kind === 'CE'), loads = tk.board.parts.filter((p) => p.fixed && getDef(p.partId)?.model.cc !== undefined);
      const mainsF = (def.supplies.find((x) => x.kind === 'mains') as { f: number } | undefined)?.f ?? 50;
      ctx.rep = { kind: 'crt', cMarked: ce.reduce((a, p) => a + (p.value ?? 0), 0), iLoad: loads.reduce((a, p) => a + (p.value ?? getDef(p.partId)!.model.i ?? 0), 0), f: mainsF };
    }
  }
  for (const p of tk.board.parts) {
    const d = getDef(p.partId); if (!d) continue;
    kinds[p.uid] = d.kind;
    if (d.kind === 'R' || d.kind === 'HEATER') (ctx.resistance as Record<string, number>)[p.uid] = p.value ?? d.model.R ?? 0;
    if (d.kind === 'R') { const vals = def.bin.find((b) => b.partId === p.partId)?.values; if (Array.isArray(vals)) ((ctx.binValues ??= {}) as Record<string, readonly number[]>)[p.uid] = vals; }
    if (d.kind === 'CE') (ctx.electrolytic as string[]).push(p.uid);
    if (d.kind === 'LED') {
      const v = d.variants.find((x) => x.id === p.variant) ?? d.variants[0]!, iw = v.ratings.IFwork ?? 0.02, m = d.model;
      const vf = m.N! * 0.025852 * dmath.log(iw / m.Is! + 1) + iw * m.Rs!;
      // 0.7 (Mina): only the resistors in this LED's own loop limit its current; a resistor lying unwired is named as such, never "in the loop"
      const inLoop = loopParts(rig.conn, tk.board.parts, def, p.uid);
      const mine = resistors.filter((r) => inLoop.has(r.uid)), loose = resistors.filter((r) => !inLoop.has(r.uid));
      const rIn = mine.reduce((a, r) => a + (r.value ?? 0), 0), whatIn = mine.length === 1 ? names[mine[0]!.uid]! : `${mine.length} resistors`;
      const rLoose = loose.length === 0 ? undefined : loose.length === 1 ? names[loose[0]!.uid]! : `${loose.length} resistors`;
      (ctx.led as Record<string, LedLoop>)[p.uid] = { vSupply, vForward: vf, rSource, rLed: m.Rs! + (m.N! * 0.025852) / iw, rRes: rIn, rWhat: whatIn, rLoose, nLeds, model: { Is: m.Is!, N: m.N!, Rs: m.Rs! }, iRated: v.ratings.IF };
    }
  }
  return ctx;
}
/** The customer's thank-you quoting what the bench measured (2-1: "Dead on: 3.358 volts."), to the precision of the band; '' when the ticket has none. */
function thanksText(def: LevelDef, measured: Record<string, number> | undefined): string {
  const th = def.thanks, v = th ? measured?.[th.spec] : undefined;
  if (!th || v === undefined) return '';
  return say(Math.abs(v - th.target) <= th.within * th.target ? th.exactKey : th.nearKey, { v: String(sig(v, 4)) });
}
/** Failure vars the player can read: a probe expression becomes a part name (audit A2: `i(@led-red-5mm#1)` was on screen). */
const readable = (f: { key: string; vars: Record<string, string | number> }): { key: string; vars: Record<string, string | number> } =>
  f.key === 'bench.part.missing' && typeof f.vars.probe === 'string' ? { key: f.key, vars: { ...f.vars, probe: plainProbe(f.vars.probe) } } : f;
export const explainedText = (f: { key: string; vars: Record<string, string | number> }, tk: TicketState | null, def: LevelDef | undefined, prior = 0): string => text(explainFailure(readable(f), explainCtx(tk, def, prior)));

/** Current into the part at each node (sum over its elements), from the saved solution. */
function partPinCurrents(sol: Solution, uid: string): Record<number, number> {
  const out: Record<number, number> = {};
  for (const ce of sol.ckt.elements) {
    if ((ce.el.owner || ce.el.id) !== uid) continue;
    const cur = terminalCurrents(ce, sol.x, sol.state);
    ce.el.nodes.forEach((n, k) => { out[n] = (out[n] ?? 0) + (cur[k] ?? 0); });
  }
  return out;
}

export function makeQueries(defs: readonly LevelDef[]): Record<string, QueryFn<NodeState>> {
  const defOf = (s: NodeState): { tk: TicketState; def: LevelDef } | null => { if (!s.ticket) return null; const def = levelDefOf(defs, s.ticket.id); return def ? { tk: s.ticket, def } : null; };
  const wallet = (s: NodeState): string => formatMinor(s.progress.wallet, REGIONS.get(s.region));

  const Q: Record<string, QueryFn<NodeState>> = {
    /** Campaign progress for the HUD and the chapter board; the wallet is also given formatted for the active region. */
    progress: (s) => { const { failureLog, ...rest } = s.progress; return { ...rest, failureCount: failureLog.length, walletText: wallet(s) }; },
    /** The campaign ticket list with lock state (the core `levels` query is the core-Level list and is reserved). */
    /** Levels marked `gated` (engine only, no front end yet: docs/API-REPAIRS.md "Gating") are left out unless the caller asks with `tickets(true)`; openTicket still opens them by id. */
    tickets: (s, withGated?: unknown) => defs.filter((d) => !d.gated || withGated === true).map((d) => {
      const p = s.progress.tickets[d.id];
      return { id: d.id, chapter: d.chapter, title: t(d.titleKey), customerId: d.customer, scope: d.scope, passed: !!p?.passed, stars: p?.stars ?? 0, attempts: p?.attempts ?? 0, unlocked: isUnlocked(d, (a) => !!s.progress.tickets[a]?.passed) };
    }),
    /** The open ticket as a card: title, brief, customer with the region's names, specs, bin, par. Null at the counter. */
    ticketCard: (s) => {
      const o = defOf(s); if (!o) return null;
      const { def } = o;
      const customer = regionString(s.region, `customer.${def.customer}`), mentor = regionString(s.region, 'mentor');
      const stall = regionString(s.region, 'stall'), lane = regionString(s.region, 'lane');
      // an exam hides the numbers the student is about to predict until every prediction is locked in (the balance lengths, the test cell's EMF, the band)
      const examHidden = def.eb === true && !def.bench.specs.filter((x) => x.kind === 'predict').every((x) => o.tk.predictions[x.id] !== undefined);
      const sources = o.tk.board.parts.filter((p) => p.fixed && ['cell-2v', 'cell-test', 'ideal-vsource'].includes(p.partId)).map((p) => {
        const d = getDef(p.partId)!, emf = p.partId === 'ideal-vsource' ? (p.value ?? 0) : (d.model.emf ?? 0);
        return { uid: p.uid, partId: p.partId, name: t(d.nameKey), volts: p.partId === 'cell-test' && examHidden ? null : sig(emf, 4), hidden: p.partId === 'cell-test' && examHidden };
      });
      return {
        id: def.id, chapter: def.chapter, title: t(def.titleKey), brief: t(def.briefKey, { customer, mentor, stall, lane }), customerId: def.customer, customer, mentor, stall, lane,
        examHidden, sources,
        specs: def.bench.specs.filter((x) => def.bench.names[x.id] && !(examHidden && (x.kind === 'level' || x.kind === 'metric'))).map((x) => ({ id: x.id, name: t(def.bench.names[x.id]!), ...(x.kind === 'level' ? { probe: x.probe } : {}), ...(specUnit(x) !== undefined ? { unit: specUnit(x) } : {}) })),
        bin: def.bin.map((b) => ({ partId: b.partId, values: allowedValues(getDef(b.partId)!, b), variants: allowedVariants(getDef(b.partId)!, b), max: b.max ?? null })),
        maxParts: def.constraints?.maxParts ?? 40, stars: def.stars, instruments: { supply: def.supplies.some((x) => x.kind === 'bench'), gen: def.supplies.some((x) => x.kind === 'gen'), scope: !!def.instruments.scope },
        hasHints: !!def.hints, hintRung: o.tk.hintRung,
        shoebox: shoebox(s, o.tk, def), eb: def.eb === true, fee: def.pay?.fee ?? 0, feeText: def.pay ? formatMinor(def.pay.fee, REGIONS.get(s.region)) : '',
        conditions: def.bench.conditions.map((c) => ({ id: c.id, set: c.set ?? [], ambientC: c.ambientC ?? def.bench.ambientC })),
        targets: def.bench.specs.flatMap((x) => (x.kind === 'level' && !examHidden ? [{ id: x.id, name: def.bench.names[x.id] ? t(def.bench.names[x.id]!) : '', lo: x.lo, hi: x.hi }] : [])),
        predictions: def.bench.specs.flatMap((x) => (x.kind === 'predict' ? [{ id: x.id, name: def.bench.names[x.id] ? t(def.bench.names[x.id]!) : '', unit: x.unit ?? (x.of.probe.trim().toLowerCase().startsWith('i(') ? 'A' : 'V'), entered: o.tk.predictions[x.id] ?? null }] : [])),
        answers: (def.answers ?? []).map((a) => ({ id: a.id, name: def.bench.names[a.id] ? t(def.bench.names[a.id]!) : '', unit: a.unit, entered: o.tk.predictions[a.id] ?? null, ...(def.nullCheck ? ((side) => ({ side, formula: balanceFormula(side) }))(rSide(o.tk.board, def, (uid, pin) => liveRig(o.tk, def).conn.pinNodes[uid]?.[pin] ?? -1)) : {}) })),
        specShort: def.specShort ? t(def.specShort) : '', onBoard: def.onBoard ? t(def.onBoard) : '', gauge: def.gauge ?? null, supplies: def.supplies, chit: def.chit ?? null, ambientC: def.bench.ambientC, figure: def.figure ?? null,
        payText: payText(def, REGIONS.get(s.region)), starRule: def.eb ? starsRule() : '',
        // chapter 4: the mains safety card (its words are Wren's), the live switches and the thermal camera
        mains: def.mains ? { safetyRead: o.tk.safetyRead === true, firstView: !s.progress.codexSeen.includes('mains-safety'), vrms: (def.supplies.find((x) => x.kind === 'mains') as { vrms: number } | undefined)?.vrms ?? 0, hz: (def.supplies.find((x) => x.kind === 'mains') as { f: number } | undefined)?.f ?? 0,
          ribbon: t('safety.ribbon'), title: t('safety.card.title'), lines: [t('safety.card.1'), t('safety.card.2'), t('safety.card.3'), t('safety.card.4', { mentor })], button: t('safety.card.button'), keepOut: t('safety.keepout'), isolation: t('safety.isolation') } : null,
        selectors: (def.selectors ?? []).map((sd) => ({ id: sd.id, label: t(sd.labelKey), options: sd.options.map((x) => t(x.labelKey)), index: o.tk.sel?.[sd.id] ?? sd.initial })),
        camera: def.chapter === 4 || hasTool(s, 'thermal-camera'),   // 0.7 (D-tools-07): bought, it comes to every job
        // chapter 9 (R-3): the picture-tube safety card (every step, in order; it opens first like the mains card and supersedes it on this job)
        crt: def.charge ? { safetyRead: o.tk.safetyRead === true, firstView: !s.progress.codexSeen.includes('crt-safety'), title: t('crt.card.title'), lines: [t('crt.card.1'), t('crt.card.2'), t('crt.card.3', { safe: def.charge.safeV }), t('crt.card.4'), t('crt.card.5', { safe: def.charge.safeV }), t('crt.card.6'), t('crt.card.7')], button: t('crt.card.button') } : null,
      };
    },
    /** The board with part names, rotated pin pads and ratings, probes and meter. */
    board: (s) => {
      const o = defOf(s); if (!o) return null;
      const b = o.tk.board;
      return {
        w: b.w, h: b.h, connectors: b.connectors, wires: b.wires, probes: b.probes, meter: b.meter,
        parts: b.parts.map((p) => { const d = getDef(p.partId)!; const pads = pinPads(p, d); return { ...p, name: t(d.nameKey), kind: d.kind, pins: d.pins.map((n, i) => ({ name: n, pad: pads[i]! })), ratings: (d.variants.find((v) => v.id === p.variant) ?? d.variants[0]!).ratings, smoked: o.tk.live.smoked.includes(p.uid) }; }),
        undoDepth: o.tk.undo.length, redoDepth: o.tk.redo.length,
      };
    },
    /** The compiled netlist for debugging and agents (nodes, elements, topology findings, board errors). */
    netlist: (s) => {
      const o = defOf(s); if (!o) return null;
      const rig = liveRig(o.tk, o.def), nl = rig.netlist;
      return { nodes: nl.nodeNames, elements: nl.elements.map((e) => ({ id: e.id, kind: e.kind, owner: e.owner, nodes: e.nodes.map((n) => nl.nodeNames[n]), p: e.p })), issues: (rig.circuit?.issues ?? []).map((i) => ({ code: i.code, severity: i.severity, key: i.key, text: text(i) })), errors: rig.errors.map((e) => ({ ...e, text: text(e) })), dim: rig.circuit?.dim ?? 0 };
    },
    /** Voltage of every electrical node with its pads and a 0..1 colour scalar (span of the board's voltages). */
    nodes: (s, pre?: unknown) => {
      const o = defOf(s); if (!o) return null;
      const sol = given(pre) ?? solution(o.tk, o.def);
      const nodes = (sol ? sol.rig.conn : liveRig(o.tk, o.def).conn).nodes.map((n) => {
        const name = (sol ? sol.rig.netlist : liveRig(o.tk, o.def).netlist).nodeNames[n.id]!;
        const v = sol ? (n.id === 0 ? 0 : nodeVoltage(sol.x, sol.ckt.nodeIndex[name]!)) : 0;
        return { id: n.id, name, v, pads: n.pads, connectors: n.connectors };
      });
      const vs = nodes.map((n) => n.v), vmin = Math.min(0, ...vs), vmax = Math.max(0, ...vs), span = vmax - vmin;
      return { valid: !!sol, vmin, vmax, nodes: nodes.map((n) => ({ ...n, norm: span > 0 ? (n.v - vmin) / span : 0 })) };
    },
    /** Current per wire (signed along path[0] to the last pad, A) and per part pin (into the part), for the moving dots. */
    currents: (s, pre?: unknown) => {
      const o = defOf(s); if (!o) return null;
      const sol = given(pre) ?? solution(o.tk, o.def);
      if (!sol) return { valid: false, wires: o.tk.board.wires.map((w) => ({ wid: w.wid, i: 0, mag: 0 })), parts: [] };
      const conn = sol.rig.conn, inj = new Map<string, number>();
      const parts = o.tk.board.parts.map((p) => {
        const d = getDef(p.partId)!, pads = pinPads(p, d), nodes = conn.pinNodes[p.uid] ?? [];
        const into = partPinCurrents(sol, p.uid);
        const pins = d.pins.map((name, i) => {
          const nodeIdx = nodes[i]!, share = nodes.filter((n) => n === nodeIdx).length;
          const cur = (into[nodeIdx] ?? 0) / share;
          inj.set(padKey(pads[i]!), (inj.get(padKey(pads[i]!)) ?? 0) - cur);
          return { name, pad: pads[i]!, i: cur };
        });
        return { uid: p.uid, pins };
      });
      // wire currents: a spanning tree of each connected wire network carries the net injection of its subtree
      const wires = o.tk.board.wires, adj = new Map<string, { wid: string; other: string; sign: number }[]>();
      for (const w of wires) {
        const a = padKey(w.path[0]!), z = padKey(w.path[w.path.length - 1]!);
        (adj.get(a) ?? adj.set(a, []).get(a)!).push({ wid: w.wid, other: z, sign: 1 });
        (adj.get(z) ?? adj.set(z, []).get(z)!).push({ wid: w.wid, other: a, sign: -1 });
      }
      const flow = new Map<string, number>(), seen = new Set<string>();
      const roots = [...adj.keys()].sort();
      for (const r of roots) {
        if (seen.has(r)) continue;
        const order: string[] = [r], par = new Map<string, { from: string; wid: string; sign: number }>(); seen.add(r);
        for (let h = 0; h < order.length; h++) for (const e of adj.get(order[h]!)!) if (!seen.has(e.other)) { seen.add(e.other); par.set(e.other, { from: order[h]!, wid: e.wid, sign: e.sign }); order.push(e.other); }
        const sub = new Map<string, number>(order.map((k) => [k, inj.get(k) ?? 0]));
        for (let k = order.length - 1; k > 0; k--) {
          const v = order[k]!, p = par.get(v)!;
          const toParent = sub.get(v)!;            // current leaving the subtree of v towards its parent along this wire
          // wire orientation: sign = +1 when the wire runs path[0] = parent .. path[last] = child (parent -> child)
          flow.set(p.wid, (flow.get(p.wid) ?? 0) + (p.sign === 1 ? -toParent : toParent));
          sub.set(p.from, sub.get(p.from)! + toParent);
        }
      }
      return { valid: true, wires: wires.map((w) => { const i = flow.get(w.wid) ?? 0; return { wid: w.wid, i, mag: Math.abs(i) }; }), parts };
    },
    /** Part temperatures, thermal state and smoked parts. */
    thermal: (s, pre?: unknown) => {
      const o = defOf(s); if (!o) return null;
      const sol = given(pre) ?? solution(o.tk, o.def), rig = sol?.rig ?? liveRig(o.tk, o.def);
      const pw = sol ? elementPowers(sol.ckt, sol.x, sol.state) : {};
      return {
        ambient: o.def.bench.ambientC, smoked: o.tk.live.smoked.slice(),
        parts: rig.rated.map((p) => { const T = o.tk.live.temps[p.id] ?? o.def.bench.ambientC; return { uid: p.id, temp: T, power: pw[p.id] ?? 0, state: o.tk.live.smoked.includes(p.id) ? 'smoke' : thermalState(p, Math.max(0, pw[p.id] ?? 0), T), smoked: o.tk.live.smoked.includes(p.id) }; }),
      };
    },
    /** Rating ratios per part from the saved solution: power / rating and every rating violated right now. */
    ratings: (s, pre?: unknown) => {
      const o = defOf(s); if (!o) return null;
      const sol = given(pre) ?? solution(o.tk, o.def); if (!sol) return { valid: false, parts: [] };
      const names = ratingProbes(sol.rig, sol.rig.rated), series: Record<string, number[]> = {};
      for (const n of names) series[n] = [makeProbe(sol.ckt, n)(sol.x, sol.state)];
      const rr = checkRatings(sol.rig, sol.rig.rated, { t: [o.tk.live.t], series }, { ta: o.def.bench.ambientC });
      return {
        valid: true,
        parts: sol.rig.rated.map((p) => {
          const P = Math.max(0, rr.power[p.id]?.avg ?? 0), pr = p.ratings.P ?? p.ratings.Pd ?? p.ratings.PD ?? p.ratings.Ptot;
          const finds = rr.findings.filter((f) => f.part === p.id);
          const ratio = pr ? P / pr : finds.reduce((m, f) => Math.max(m, f.limit > 0 ? f.value / f.limit : 0), 0);
          return { uid: p.id, power: P, rated: pr ?? null, ratio, violations: finds.map((f) => ({ what: f.what, value: f.value, limit: f.limit, key: f.key, text: text({ key: f.key, vars: nameVars(o.tk.board, f.vars) }) })) };
        }),
      };
    },
    /** One scope channel: the trigger-aligned window of the capture ring (`window` points, default one screen of 256, at most 512). */
    scope: (s, ch?: unknown, window?: unknown) => {
      const o = defOf(s); if (!o) return null;
      const c = ch === 2 ? 2 : 1, sc = o.tk.live.scope, set = o.tk.instruments.scope;
      const data = c === 1 ? sc.ch1 : sc.ch2, n = Math.max(8, Math.min(SCOPE_POINTS_CAP, typeof window === 'number' && Number.isFinite(window) ? Math.floor(window) : SCOPE_SCREEN_POINTS));
      const attached = o.tk.board.probes.some((p) => p.ch === c);
      const trig = set.trigger, tdata = trig.source === 2 ? sc.ch2 : sc.ch1;
      let start = Math.max(0, data.length - n), triggered = false;
      const limit = Math.max(0, tdata.length - n);
      if (o.def.trace) { start = 0; triggered = true; }   // a single sweep always starts at power-on
      else for (let i = 1; i <= limit; i++) {
        const a = tdata[i - 1]!, b = tdata[i]!;
        if (trig.edge === 'rise' ? a < trig.level && b >= trig.level : a > trig.level && b <= trig.level) { start = i; triggered = true; break; }
      }
      const end = Math.min(data.length, start + n);
      return {
        ch: c, attached, triggered, t0: sc.t0 + start * sc.dt, dt: sc.dt, v: data.slice(start, end), voltsPerDiv: set.voltsPerDiv[c - 1], timePerDiv: set.timePerDiv, trigger: trig,
        unit: 'V', badSamples: o.tk.lastBench?.badSamples ?? {}, ...scopeTarget(s, o.tk, o.def, solution(o.tk, o.def)),
      };
    },
    /** The DMM reading from the saved solution (or a zero-source resistance measurement in ohm mode). */
    meter: (s) => {
      const o = defOf(s); if (!o) return null;
      const m = o.tk.board.meter;
      if (m.mode === 'off') return { mode: 'off', pads: [], value: null, unit: '', text: '', valid: false };
      const unit = m.mode === 'dca' ? 'A' : m.mode === 'ohm' ? 'Ω' : 'V';
      let floating = false;   // a lead sits on an island with no tie to the GND pad: the reading is real but only relative (the bench measures from GND)
      // A meter has a resolution: below it the display reads zero, not the solver's 1e-8 V residue of a wire drop ("17.9 nV" on 2-3, audit sweep2).
      const RES: Readonly<Record<string, number>> = { dcv: 1e-6, dca: 1e-9 };
      const done = (v0: number | null, key = ''): unknown => {
        const res = RES[m.mode], value = v0 !== null && res !== undefined ? Math.round(v0 / res) * res || 0 : v0;
        return { mode: m.mode, pads: m.pads, value, unit, valid: value !== null, floating, text: value === null ? (key ? t(key) : '') : si(value, unit) };
      };
      if (m.mode === 'acv') return done(null, 'meter.acvNotYet');
      if (m.mode === 'ohm') return done(measureOhms(o.tk, o.def));
      const sol = solution(o.tk, o.def); if (!sol || !sol.rig.dmm) return done(null);
      const na = sol.rig.padNode(m.pads[0]!), nb = m.pads[1] ? sol.rig.padNode(m.pads[1]) : '0';
      if (m.mode !== 'dca' && (na === null || nb === null)) return done(null);
      if (na !== null && nb !== null) { const isl = new Set<string>(); for (const i of sol.ckt.issues) if (i.code === 'island') for (const n of i.nodes) isl.add(n); floating = isl.has(na) || isl.has(nb); }
      return done(m.mode === 'dca' ? makeProbe(sol.ckt, 'i(dmm)')(sol.x, sol.state) : makeProbe(sol.ckt, `v(${na},${nb})`)(sol.x, sol.state));
    },
    /** Chapter 9: the customer's gadget on the bench (null on other tickets). */
    gadget: (s) => { const o = defOf(s); return o && o.def.gadget ? gadgetOf(o.def, o.tk) : null; },
    /** Chapter 9 (R-3): stored charge, the discharge tool and whether the board may be touched (null on other tickets). */
    charge: (s) => { const o = defOf(s); return o && o.def.charge ? chargeView(o.def, o.tk, say) : null; },
    /** Concept cards (docs/API-PRIMERS.md). Args [ticketId]. R-1 .. R-3: the one chapter 9 card (an object, as before; null for junk). Jobs 1-1 .. 6-7: the list of cards that open before the job (empty for 4-5 and 6-7). Numbers from the solver and the catalogue. */
    primer: (_s, id?: unknown) => (typeof id === 'string' && JOB_CARDS[id] ? primersOf(id) : primerOf(defs, id)),
    /** The same cards, always as a list: R-1 .. R-3 give one card; a job with none, or any other id, an empty list. */
    primers: (_s, id?: unknown) => { const r = primerOf(defs, id); return r ? [r] : primersOf(id); },
    liveStatus: (s) => {
      const o = defOf(s); if (!o) return null;
      const l = o.tk.live;
      return {
        powered: l.powered, frame: l.frame, t: l.t, status: l.status, running: l.powered && l.x.length > 0, smoked: l.smoked.slice(),
        issues: l.issues.map((i) => ({ key: i.key, vars: i.vars, text: text(i) })), simSpeed: sig(o.def.live.frameSim * 30, 3), supply: o.tk.instruments.supply, gen: o.tk.instruments.gen,
      };
    },
    benchResult: (s) => {
      const o = defOf(s); if (!o || !o.tk.lastBench) return null;
      const b = o.tk.lastBench, pack = REGIONS.get(s.region);
      return {
        pass: b.pass, stars: b.stars, metrics: b.metrics, costText: formatMinor(b.metrics.cost, pack), smoked: b.smoked, badSamples: b.badSamples,
        pay: b.pay ?? 0, payText: b.pay ? formatMinor(b.pay, pack) : '', measured: b.measured ?? {}, measuredIn: Object.fromEntries(Object.entries(b.measuredIn ?? {}).map(([k, c]) => [k, condLabel(c)])), thanks: b.pass ? thanksText(o.def, b.measured) : '',
        /** An exam stamped FIXED at fewer than 3 stars can be sat again: predict again, bench again (the `retryExam` action). */
        retry: b.pass && o.def.eb === true && b.stars < 3,
        predictions: b.predictions.map((p) => ({ ...p, name: o.def.bench.names[p.id] ? t(o.def.bench.names[p.id]!) : p.id, gradeText: t(PREDICT_GRADE[p.grade] ?? 'bench.predict.miss'), gap: p.truth === 0 ? 0 : sig(((p.entered - p.truth) / Math.abs(p.truth)) * 100, 3) })),
        debrief: o.def.figure && b.predictions.length > 0 ? buildDebrief(o.def.figure, b.predictions.map((p) => ({
          id: p.id, name: o.def.bench.names[p.id] ? t(o.def.bench.names[p.id]!) : p.id, unit: ((sp) => (sp?.kind === 'predict' && sp.unit ? sp.unit : p.id === 'pie2' || (sp?.kind === 'predict' && sp.of.probe.trim().toLowerCase().startsWith('i(')) ? 'A' : 'V'))(o.def.bench.specs.find((x) => x.id === p.id)),
          entered: p.entered, truth: sig(p.truth, 5), gapPct: p.truth === 0 ? 0 : sig(((p.entered - p.truth) / Math.abs(p.truth)) * 100, 3), grade: p.grade, gradeText: t(PREDICT_GRADE[p.grade] ?? 'bench.predict.miss'),
        })), b.stars, b.pass, b.measured) : null,
        specs: b.specs.map((x) => ({ ...x, name: t(x.key) })),
        failures: b.failures.map((f) => ({ key: f.key, vars: f.vars, text: explainedText(f, o.tk, o.def, Math.max(0, (s.progress.tickets[o.tk.id]?.attempts ?? 1) - 1) + s.progress.failureLog.filter((x) => x.ticket === o.tk.id).length - b.smoked.length) })).filter((f, i, all) => all.findIndex((g) => g.text === f.text) === i),
      };
    },
    /** An explainer from the failure log (the player's own numbers, DESIGN §7.3); `id` is the failure id. */
    explain: (s, id?: unknown) => {
      const f = s.progress.failureLog.find((x) => x.id === id);
      if (!f) return null;
      const o = defOf(s), ctxTk = o && o.tk.id === f.ticket ? o : null;
      const raw = { key: f.kind, vars: f.vars }, up = explainFailure(raw, explainCtx(ctxTk?.tk ?? null, ctxTk?.def, s.progress.failureLog.filter((x) => x.ticket === f.ticket && x.id < f.id).length));
      return { id: f.id, ticket: f.ticket, tick: f.tick, key: up.key, vars: up.vars, text: text(up) };
    },
    failureLog: (s) => s.progress.failureLog.map((f) => { const o = defOf(s); return { id: f.id, ticket: f.ticket, tick: f.tick, kind: f.kind, text: say(f.kind, readable({ key: f.kind, vars: o && o.tk.id === f.ticket ? nameVars(o.tk.board, f.vars) : f.vars }).vars) }; }),
    /** The catalogue as the tray shows it: bin parts (default while a ticket is open) or all, with allowed values, variants and prices. */
    parts: (s, binOnly?: unknown) => {
      const o = defOf(s), only = binOnly === undefined ? !!o : binOnly === true, pack = REGIONS.get(s.region);
      return PARTS.filter((d) => !(only && o && s.mode !== 'sandbox' && !o.def.bin.some((b) => b.partId === d.id))).map((d) => {
        const entry = o && s.mode !== 'sandbox' ? o.def.bin.find((b) => b.partId === d.id) ?? null : null;
        return {
          id: d.id, kind: d.kind, name: t(d.nameKey), footprint: d.footprint, pins: d.pins, scope: d.scope, verified: d.verified, inBin: !o || s.mode === 'sandbox' || !!entry,
          values: allowedValues(d, entry), unavailable: pack.data.unavailable.includes(d.id),
          variants: allowedVariants(d, entry).map((id) => { const v = d.variants.find((x) => x.id === id)!; const price = partPrice(pack, d.id, id, d.values ? d.values[0]! : null); return { id, ratings: v.ratings, price, priceText: formatMinor(price, pack) }; }),
        };
      });
    },
    /** The candidate actions the agents and personas choose from (probe-filtered by the core env). */
    legalActions: (s, full?: unknown) => candidateActions(s, defs, full === true),
    /** 0.6 testbed: a device board that is not a ticket's own (src/data/testbed.ts), for the Godot testbed to load on its host. */
    testbedBoard: (_s, id?: unknown) => (typeof id === 'string' ? TESTBED_BOARDS[id] ?? null : Object.keys(TESTBED_BOARDS)),
    caps: () => ({ undo: UNDO_CAP, failureLog: FAILURE_LOG_CAP, scopePoints: SCOPE_POINTS_CAP }),
  };
  Object.assign(Q, makeUiQueries({ defs, Q, mine: mineSolution, regionString, explained: explainedText }));
  return Q;
}

/** Resistance between the DMM leads with every source zeroed and 1 mA pushed in: the DMM ohm range (never from the powered state). A battery box
 *  (`battery: true`, chapter 9) is taken out instead of zeroed: a technician measures with the batteries out, and a zeroed battery would put a short
 *  across the board that is not there (R-1: R1 alone reads 884 ohm; with the battery shorted it read 884 || 1.3 k = 526 ohm). */
function measureOhms(tk: TicketState, def: LevelDef): number | null {
  const m = tk.board.meter;
  if (m.pads.length < 2) return null;
  const rig = liveRig(tk, def), ckt = rig.circuit;
  if (!ckt || rig.errors.length > 0) return null;
  const a = rig.padNode(m.pads[0]!), b = rig.padNode(m.pads[1]!); if (a === null || b === null) return null;
  const nl = rig.netlist, ia = nl.nodeNames.indexOf(a), ib = nl.nodeNames.indexOf(b);
  const out = new Set(def.supplies.filter((x) => x.kind === 'bench' && x.battery === true).map((x) => x.id));
  const els: Element[] = nl.elements.filter((e) => !out.has(e.owner)).map((e) => {
    if (e.kind === 'BAT') return { ...e, p: { ...e.p, emf: 0 } };
    if (e.kind === 'BENCH' || e.kind === 'V') { const { wave: _w, ...rest } = e; return { ...rest, p: { ...e.p, v: 0 } }; }
    return e;
  });
  els.push({ id: 'ohm.i', kind: 'I', owner: '', nodes: [ib, ia], p: { i: 1e-3 } });
  const r = compileNetlist({ ...nl, elements: els });
  if (!r.ok) return null;
  const op = solveOp(r.circuit); if (!op.ok) return null;
  const k = (n: string): number => r.circuit.nodeIndex[n]!;
  return (nodeVoltage(op.x, k(a)) - nodeVoltage(op.x, k(b))) / 1e-3;
}

// ---------------------------------------------------------------- candidate actions
/** The values the ticket's reference repair fits for a part (those the bin allows), so the solvability search tries the answer as well as the ends of the bin when it places a new part (not on setValue: on a ready-made board a swap to the answer is the whole job). */
function refValues(def: LevelDef, partId: string, allowed: readonly number[]): number[] {
  const near = (a: number, b: number): boolean => Math.abs(a - b) <= 1e-9 * Math.max(Math.abs(a), Math.abs(b));
  const out: number[] = [];
  for (const r of def.ref.parts) { if (r.partId !== partId || r.value === null) continue; const v = allowed.find((a) => near(a, r.value!)); if (v !== undefined && !out.includes(v)) out.push(v); }
  return out;
}
const SPOTS: Pad[] = [[3, 8], [9, 8], [15, 8], [3, 12], [9, 12], [15, 12], [20, 6]];
export function candidateActions(s: Readonly<NodeState>, defs: readonly LevelDef[], full: boolean): { name: string; args?: unknown[] }[] {
  const out: { name: string; args?: unknown[] }[] = [];
  if (!s.ticket) { for (const d of defs) out.push({ name: 'openTicket', args: [d.id] }); return out; }
  const tk = s.ticket, def = levelDefOf(defs, tk.id);
  out.push({ name: 'closeTicket' }, { name: 'power', args: [!tk.live.powered] }, { name: 'advance', args: [2] }, { name: 'runBench' }, { name: 'hint' });
  if (tk.undo.length) out.push({ name: 'undo' }); if (tk.redo.length) out.push({ name: 'redo' });
  for (const u of tk.live.smoked) out.push({ name: 'replaceSmoked', args: [u] });
  if (!def) return out;
  const placed = tk.board.parts.filter((p) => !p.fixed);
  for (const p of placed.slice(0, full ? 40 : 6)) {
    out.push({ name: 'deletePart', args: [p.uid] }, { name: 'rotatePart', args: [p.uid] });
    const d = getDef(p.partId);
    // a new value on an aged part (chapter 9 `drift`) is the repair itself, the way a player swaps it, so it is not offered as a shortcut: the oracle tests cover each value
    if (d && p.drift === undefined) { const vals = allowedValues(d, def.bin.find((b) => b.partId === p.partId) ?? null); if (vals && vals.length > 1) { for (const v of [vals[0]!, vals[vals.length - 1]!]) out.push({ name: 'setValue', args: [p.uid, v] }); } }
  }
  for (const w of tk.board.wires.filter((x) => !x.fixed).slice(0, full ? 40 : 6)) out.push({ name: 'deleteWire', args: [w.wid] });
  for (const b of def.bin) {
    const d = getDef(b.partId); if (!d) continue;
    const vals = allowedValues(d, b), pick = vals ? [vals[0]!, vals[Math.floor(vals.length / 2)]!, ...refValues(def, b.partId, vals), vals[vals.length - 1]!].filter((v, i, a) => a.indexOf(v) === i) : [null];
    for (const v of pick) for (const sp of SPOTS.slice(0, full ? SPOTS.length : 4)) out.push({ name: 'placePart', args: [b.partId, v, null, sp[0], sp[1], 0, false] });
  }
  // wires between the interesting pads (pins and connectors), L-shaped
  const pads: Pad[] = [...tk.board.connectors.map((c) => c.pad)];
  for (const p of tk.board.parts) { const d = getDef(p.partId); if (d) pads.push(...pinPads(p, d)); }
  const uniq = pads.filter((p, i) => pads.findIndex((q) => q[0] === p[0] && q[1] === p[1]) === i).sort((a, b) => a[1] - b[1] || a[0] - b[0]);
  let n = 0;
  for (let i = 0; i < uniq.length && n < (full ? 60 : 16); i++) for (let j = i + 1; j < uniq.length && n < (full ? 60 : 16); j++) {
    const a = uniq[i]!, z = uniq[j]!;
    if (a[0] === z[0] || a[1] === z[1]) out.push({ name: 'addWire', args: [[a, z]] }); else out.push({ name: 'addWire', args: [[a, [z[0], a[1]], z]] });
    n++;
  }
  if (tk.board.connectors.length > 0) { out.push({ name: 'attachProbe', args: [1, tk.board.connectors[0]!.pad] }); out.push({ name: 'setMeter', args: ['dcv', [tk.board.connectors[0]!.pad]] }); }
  return out;
}
