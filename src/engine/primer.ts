// Chapter 9 "Repairs": concept cards (query `primer`, docs/API-REPAIRS.md). Theory before the job: a short card of 2 to 3 steps, one picture each, shown before
// the ticket's own work starts (R-3: before the safety card). Every number comes from the engine: the parts' catalogue models (src/data/parts) expanded with the
// board expanders and solved by the MNA solver (operating points and transients), the gadget's motor law, and the level's own mains. The demos use values unlike
// the job's (other resistors, capacitors, voltages, loads) and never name the faulty part or the fix: they teach the idea, the job is still the player's.
// Text: src/locales/repairs.en.ts, keys primer.*. Plain words in `text`; symbols only in `formula`, on the last step that teaches a law.
import type { LevelDef } from '../data/levels/types';
import type { PlacedPart } from '../sim/board/types';
import { EXPANDERS, NetlistBuilder } from '../sim/mna/netlist';
import { compileNetlist } from '../sim/mna/compile';
import { solveOp, nodeVoltage } from '../sim/mna/op';
import { runTran } from '../sim/mna/tran';
import { sine } from '../sim/mna/waveforms';
import type { Circuit } from '../sim/mna/types';
import { sig } from '../sim/explain';
import { getDef } from './board';
import { TAPE_CMS, motorRpm } from './gadget';
import { say } from './text';
import { dense, sample } from './primers/lib';
import { exp, log } from '@core/numerics/dmath';

/** Every text key the cards use, spelled out (the locale test looks for each key in the source). */
const KEYS = {
  card: { 'R-1': 'primer.R-1.title', 'R-2': 'primer.R-2.title', 'R-3': 'primer.R-3.title' } as Record<string, string>,
  title: { capstan: 'primer.capstan.title', motor_speed: 'primer.motor_speed.title', follower: 'primer.follower.title', laser_iv: 'primer.laser_iv.title', sink: 'primer.sink.title', rectifier: 'primer.rectifier.title', ripple: 'primer.ripple.title', stored_charge: 'primer.stored_charge.title' } as Record<string, string>,
  text: { capstan: 'primer.capstan.text', motor_speed: 'primer.motor_speed.text', follower: 'primer.follower.text', laser_iv: 'primer.laser_iv.text', sink: 'primer.sink.text', rectifier: 'primer.rectifier.text', ripple: 'primer.ripple.text', stored_charge: 'primer.stored_charge.text' } as Record<string, string>,
  formula: { follower: 'primer.follower.formula', sink: 'primer.sink.formula', ripple: 'primer.ripple.formula', stored_charge: 'primer.stored_charge.formula' } as Record<string, string>,
};

export interface PrimerPlot { xLabel: string; yLabel: string; x: number[]; y: number[]; marks?: { x: number; y: number; label: string }[] }
export interface PrimerStep { pic: string; title: string; text: string; formula?: string; plot?: PrimerPlot; values?: Record<string, number> }
export interface Primer { id: string; title: string; steps: PrimerStep[] }

/** The demo values (none equals a job's resistor, capacitor, faulty value or fix: asserted in primer.test.ts). */
export const PRIMER_DEMO = {
  motorVolts: [1.4, 1.8, 2.2, 3.4, 3.8],            // R-1 runs its motor at 2.60 V (arrived) and 3.00 V (healthy)
  follower: { vcc: 9, vb: [2, 4.5], rl: [270, 2700] },  // R-1: 6 V, a 680 / 1300 ohm divider, an 80 mA motor
  laserMa: [2, 10, 20, 30, 40, 50, 55, 60],          // the laser's own curve (its threshold and maximum are the part's, not the job's answer)
  sink: { vb: 2.2, re: 68, vc: [2.5, 3.5, 4.5] },    // R-2: base 1.44 V, Re 15 ohm, 5 V
  rect: { rs: 10, iLoad: 0.1, caps: [68e-6, 120e-6, 470e-6] },   // R-3: 4.7 ohm surge resistor, 150 mA, 220 uF (9.9 uF dried)
  store: { bleeder: 330e3 },                         // R-3 has no bleeder; the stored-charge demo uses the 470 uF demo part at its own solved voltage
} as const;

const r4 = (x: number): number => sig(x, 4);
const place = (uid: string, partId: string, value: number | null, variant: string): PlacedPart => ({ uid, partId, value, variant, x: 0, y: 0, rot: 0, flip: false } as PlacedPart);

/** A netlist from catalogue parts: each `parts` entry is [uid, partId, value, variant, { pinName: nodeName }]; `extra` adds plain elements. */
function circuit(parts: [string, string, number | null, string, Record<string, string>][], extra: (b: NetlistBuilder) => void): Circuit {
  const b = new NetlistBuilder();
  for (const [uid, partId, value, variant, pins] of parts) {
    const def = getDef(partId)!, ex = EXPANDERS[def.kind]!;
    const nodes = def.pins.map((p) => b.node(pins[p] ?? '0'));
    for (const el of ex({ part: place(uid, partId, value, variant), def, nodes })) b.add(el);
  }
  extra(b);
  const r = compileNetlist(b.build());
  if (!r.ok) throw new Error(`primer: netlist does not compile`);
  return r.circuit;
}
function op(ckt: Circuit): (n: string) => number {
  const o = solveOp(ckt); if (!o.ok) throw new Error('primer: no operating point');
  return (n) => nodeVoltage(o.x, ckt.nodeIndex[n]!);
}

// ---------------------------------------------------------------- R-1
function motorCurve(): { v: number[]; rpm: number[]; cms: number[]; vStall: number; nom: number; curve: { x: number[]; y: number[] } } {
  const m = getDef('motor-capstan')!.model, v = [...PRIMER_DEMO.motorVolts];
  const rpm = v.map((x) => r4(motorRpm(m, x)));
  // the curve is drawn from dense samples of the same motor law (audit P1), through every demo voltage
  return { v, rpm, cms: rpm.map((x) => sig((TAPE_CMS * x) / (m.rpm ?? 1), 3)), vStall: (m.i ?? 0) * (m.Ra ?? 0), nom: m.rpm ?? 0, curve: dense((x) => motorRpm(m, x), 0, Math.max(...v) * 1.1, { stops: v }) };
}
/** The 2N2222A as an emitter follower on a demo supply: emitter voltage for each base voltage and emitter load, from the solver. */
function followerTable(): { vb: number; rl: number; ve: number; drop: number }[] {
  const { vcc, vb, rl } = PRIMER_DEMO.follower, out: { vb: number; rl: number; ve: number; drop: number }[] = [];
  for (const b of vb) for (const r of rl) {
    const v = op(circuit([['q1', '2n2222a', null, 'TO92', { C: 'vcc', B: 'b', E: 'e' }]], (n) => {
      n.add({ id: 'vcc', kind: 'V', owner: '', nodes: [n.node('vcc'), 0], p: { v: vcc } });
      n.add({ id: 'vb', kind: 'V', owner: '', nodes: [n.node('b'), 0], p: { v: b } });
      n.add({ id: 'rl', kind: 'R', owner: '', nodes: [n.node('e'), 0], p: { r } });
    }));
    out.push({ vb: b, rl: r, ve: r4(v('e')), drop: r4(b - v('e')) });
  }
  return out;
}

// ---------------------------------------------------------------- R-2
/** The laser diode's voltage at each demo current (a current source into the diode, solved). */
function laserCurve(): { ma: number[]; v: number[]; ith: number; imax: number; curve: { x: number[]; y: number[] } } {
  const d = getDef('laser-cd')!, ma = [...PRIMER_DEMO.laserMa];
  const v = ma.map((i) => r4(op(circuit([['d1', 'laser-cd', null, '780nm', { A: 'a', K: '0' }]], (n) => n.add({ id: 'i1', kind: 'I', owner: '', nodes: [0, n.node('a')], p: { i: i / 1000 } })))('a')));
  const volts = (i: number): number => op(circuit([['d1', 'laser-cd', null, '780nm', { A: 'a', K: '0' }]], (n) => n.add({ id: 'i1', kind: 'I', owner: '', nodes: [0, n.node('a')], p: { i: i / 1000 } })))('a');
  const curve = sample((i) => [volts(i), i], Math.min(...ma), Math.max(...ma), { n: 33, stops: ma });
  return { ma, v, ith: (d.model.Ith ?? 0) * 1000, imax: (d.variants[0]!.ratings.IFAV ?? 0) * 1000, curve };
}
/** A 2N3904 with an emitter resistor: the collector current for several collector voltages (stand-ins for loads that drop different voltages). */
function sinkTable(): { vc: number; ma: number; ve: number }[] {
  const { vb, re, vc } = PRIMER_DEMO.sink;
  return vc.map((c) => {
    const ckt = circuit([['q1', '2n3904', null, 'TO92', { C: 'c', B: 'b', E: 'e' }]], (n) => {
      n.add({ id: 'vc', kind: 'V', owner: '', nodes: [n.node('c'), 0], p: { v: c } });
      n.add({ id: 'vb', kind: 'V', owner: '', nodes: [n.node('b'), 0], p: { v: vb } });
      n.add({ id: 're', kind: 'R', owner: '', nodes: [n.node('e'), 0], p: { r: re } });
    });
    const v = op(ckt);
    return { vc: c, ma: r4((v('e') / re) * 1000), ve: r4(v('e')) };
  });
}

// ---------------------------------------------------------------- R-3
/** The job's mains (vrms, f) through a 1N4007 bridge and a demo surge resistor into a reservoir C (or none) and a constant-current load (the job's load model
 *  at a demo current). Floating mains with 100 Mohm to ground, as the bench's isolation transformer. Returns the rail over the last two cycles. */
function rectifier(def: LevelDef, c: number | null, fast = false): { t: number[]; v: number[]; min: number; max: number; mean: number; peakIn: number } {
  const mains = def.supplies.find((s) => s.kind === 'mains') as { vrms: number; f: number }, amp = mains.vrms * Math.SQRT2, T = 1 / mains.f;
  const { rs, iLoad } = PRIMER_DEMO.rect;
  const parts: [string, string, number | null, string, Record<string, string>][] = [
    ['d1', '1n4007', null, 'DO41', { A: 'l', K: 'p' }], ['d2', '1n4007', null, 'DO41', { A: 'n', K: 'p' }],
    ['d3', '1n4007', null, 'DO41', { A: '0', K: 'l' }], ['d4', '1n4007', null, 'DO41', { A: '0', K: 'n' }],
    ['ld', 'load-cc', iLoad, 'cc', { '+': 'p', '-': '0' }],
  ];
  if (c !== null) parts.push(['c1', 'cap-el-hv', c, '400V', { '+': 'p', '-': '0' }]);
  const ckt = circuit(parts, (n) => {
    n.add({ id: 'vm', kind: 'V', owner: '', nodes: [n.node('s'), n.node('n')], p: { v: 0 }, wave: sine(amp, mains.f) });
    n.add({ id: 'rs', kind: 'R', owner: '', nodes: [n.node('s'), n.node('l')], p: { r: rs } });
    n.add({ id: 'riso', kind: 'R', owner: '', nodes: [n.node('n'), 0], p: { r: 1e8 } });
  });
  const tStop = 15 * T, r = runTran(ckt, { h: fast ? 2e-4 : 1e-4, tStop, ic: 'zero', probes: ['v(p)'] });   // `fast`: the 32 points of the ripple curve
  if (!r.ok) throw new Error('primer: rectifier transient failed');
  const from = tStop - 2 * T, t: number[] = [], v: number[] = [];
  r.t.forEach((x, i) => { if (x >= from - 1e-12) { t.push(x); v.push(r.series['v(p)']![i]!); } });
  let area = 0; for (let i = 1; i < t.length; i++) area += 0.5 * (v[i]! + v[i - 1]!) * (t[i]! - t[i - 1]!);
  return { t, v, min: Math.min(...v), max: Math.max(...v), mean: area / (t[t.length - 1]! - t[0]!), peakIn: amp };
}

// ---------------------------------------------------------------- cards
const step = (pic: string, vars: Record<string, string | number>, extra: Omit<PrimerStep, 'pic' | 'title' | 'text'> = {}): PrimerStep =>
  ({ pic, title: say(KEYS.title[pic]!, vars), text: say(KEYS.text[pic]!, vars), ...extra });
const formula = (pic: string, vars: Record<string, string | number> = {}): string => say(KEYS.formula[pic]!, vars);

function cardR1(): PrimerStep[] {
  const mc = motorCurve(), ft = followerTable(), drops = ft.map((x) => x.drop);
  const [a, b] = [ft[0]!, ft[ft.length - 1]!];
  return [
    step('capstan', { cms: TAPE_CMS }, { values: { tapeCms: TAPE_CMS } }),
    step('motor_speed', { v1: mc.v[0]!, r1: mc.rpm[0]!, v2: mc.v[mc.v.length - 1]!, r2: mc.rpm[mc.rpm.length - 1]!, c1: mc.cms[0]!, c2: mc.cms[mc.cms.length - 1]!, stall: r4(mc.vStall) }, {
      plot: { xLabel: say('primer.axis.motorVolts'), yLabel: say('primer.axis.rpm'), ...mc.curve, marks: [{ x: r4(mc.vStall), y: 0, label: say('primer.mark.stall') }] },
      values: Object.fromEntries([...mc.v.map((v, i) => [`rpmAt${v}V`, mc.rpm[i]!]), ...mc.v.map((v, i) => [`cmsAt${v}V`, mc.cms[i]!]), ['stallV', r4(mc.vStall)]]),
    }),
    step('follower', { vb1: a.vb, rl1: a.rl, ve1: a.ve, vb2: b.vb, rl2: b.rl, ve2: b.ve, dlo: Math.min(...drops), dhi: Math.max(...drops), vcc: PRIMER_DEMO.follower.vcc }, {
      formula: formula('follower'),
      values: Object.fromEntries([['vcc', PRIMER_DEMO.follower.vcc], ...ft.flatMap((x, i) => [[`vb${i + 1}`, x.vb], [`rl${i + 1}`, x.rl], [`ve${i + 1}`, x.ve], [`drop${i + 1}`, x.drop]])]),
    }),
  ];
}
function cardR2(): PrimerStep[] {
  const lc = laserCurve(), at = (ma: number): number => lc.v[lc.ma.indexOf(ma)]!, st = sinkTable(), { vb, re } = PRIMER_DEMO.sink;
  const dv = r4(at(lc.imax) - at(lc.ith));
  return [
    step('laser_iv', { ith: lc.ith, imax: lc.imax, vth: at(lc.ith), vmax: at(lc.imax), dv }, {
      plot: { xLabel: say('primer.axis.laserVolts'), yLabel: say('primer.axis.laserMa'), ...lc.curve, marks: [{ x: at(lc.ith), y: lc.ith, label: say('primer.mark.threshold') }, { x: at(lc.imax), y: lc.imax, label: say('primer.mark.max') }] },
      values: { thresholdMa: lc.ith, maxMa: lc.imax, voltsAtThreshold: at(lc.ith), voltsAtMax: at(lc.imax), voltsBetween: dv },
    }),
    step('sink', { vb, re, ma1: st[0]!.ma, ma2: st[st.length - 1]!.ma, vc1: st[0]!.vc, vc2: st[st.length - 1]!.vc }, {
      formula: formula('sink'),
      values: Object.fromEntries([['vb', vb], ['re', re], ...st.flatMap((x, i) => [[`vc${i + 1}`, x.vc], [`ma${i + 1}`, x.ma], [`ve${i + 1}`, x.ve]])]),
    }),
  ];
}
function cardR3(def: LevelDef): PrimerStep[] {
  const mains = def.supplies.find((s) => s.kind === 'mains') as { vrms: number; f: number };
  const bare = rectifier(def, null), caps = PRIMER_DEMO.rect.caps.map((c) => ({ c, r: rectifier(def, c) })), iL = PRIMER_DEMO.rect.iLoad;
  const mid = caps[1]!, ms = (x: number): number => sig((x - bare.t[0]!) * 1000, 4);
  const rippleCurve = sample((c) => { const q = rectifier(def, c * 1e-6, true); return [c, q.max - q.min]; }, Math.min(...PRIMER_DEMO.rect.caps) * 1e6, Math.max(...PRIMER_DEMO.rect.caps) * 1e6, { n: 32, log: true, stops: PRIMER_DEMO.rect.caps.map((c) => c * 1e6) });
  const ripple = caps.map((x) => r4(x.r.max - x.r.min)), est = caps.map((x) => r4(iL / (2 * mains.f * x.c)));
  const big = caps[caps.length - 1]!, v0 = r4(big.r.mean), cap = getDef('cap-el-hv')!, rLeak = cap.model.rbleed ?? 0;
  const e = r4(0.5 * big.c * v0 * v0), tauLeak = rLeak * big.c, tauBleed = PRIMER_DEMO.store.bleeder * big.c, safe = def.charge?.safeV ?? 50;
  const hLeak = r4((tauLeak * log(v0 / safe)) / 3600), sBleed = r4(tauBleed * log(v0 / safe));
  const hours = [0, 2, 4, 8, 12, 24], vt = hours.map((h) => r4(v0 * exp((-h * 3600) / tauLeak)));
  const uF = (c: number): number => sig(c * 1e6, 3), tube = getDef('crt-tube')!.model.eht ?? 0;
  return [
    step('rectifier', { vrms: mains.vrms, f: mains.f, peak: r4(bare.peakIn), rail: r4(bare.max), ma: iL * 1000, c: uF(mid.c), lo: r4(mid.r.min), hi: r4(mid.r.max) }, {
      plot: { xLabel: say('primer.axis.ms'), yLabel: say('primer.axis.rail'), x: bare.t.map(ms), y: bare.v.map(r4) },
      values: { mainsVrms: mains.vrms, mainsHz: mains.f, mainsPeak: r4(bare.peakIn), pulsePeak: r4(bare.max), loadMa: iL * 1000, demoUf: uF(mid.c), demoMin: r4(mid.r.min), demoMax: r4(mid.r.max) },
    }),
    step('ripple', { ma: iL * 1000, c1: uF(caps[0]!.c), r1: ripple[0]!, c3: uF(big.c), r3: ripple[2]!, f: mains.f }, {
      formula: formula('ripple'),
      plot: { xLabel: say('primer.axis.uf'), yLabel: say('primer.axis.ripple'), ...rippleCurve },
      values: Object.fromEntries([['loadMa', iL * 1000], ['mainsHz', mains.f], ...caps.flatMap((x, i) => [[`uf${i + 1}`, uF(x.c)], [`ripple${i + 1}`, ripple[i]!], [`estimate${i + 1}`, est[i]!]])]),
    }),
    step('stored_charge', { c: uF(big.c), v: v0, e, hours: hLeak, safe, bleeder: PRIMER_DEMO.store.bleeder / 1000, seconds: sBleed, kv: tube / 1000 }, {
      formula: formula('stored_charge'),
      plot: { xLabel: say('primer.axis.hours'), yLabel: say('primer.axis.volts'), ...dense((h) => v0 * exp((-h * 3600) / tauLeak), 0, Math.max(...hours), { stops: [...hours, hLeak] }), marks: [{ x: hLeak, y: safe, label: say('primer.mark.safe', { safe }) }] },
      values: { uf: uF(big.c), volts: v0, joules: e, leakMohm: rLeak / 1e6, hoursToSafe: hLeak, bleederKohm: PRIMER_DEMO.store.bleeder / 1000, secondsToSafe: sBleed, safeV: safe, tubeKv: tube / 1000 },
    }),
  ];
}

const CARDS: Record<string, (def: LevelDef) => PrimerStep[]> = { 'R-1': cardR1, 'R-2': cardR2, 'R-3': cardR3 };
const memo = new Map<string, Primer>();

/** The concept card for a repair ticket, or null for any other ticket. Deterministic (memoised: the card depends only on the catalogue and the level data). */
export function primerOf(defs: readonly LevelDef[], id: unknown): Primer | null {
  if (typeof id !== 'string' || !CARDS[id]) return null;
  const def = defs.find((d) => d.id === id); if (!def) return null;
  const hit = memo.get(id); if (hit) return structuredClone(hit);
  const card: Primer = { id: `primer.${id}`, title: say(KEYS.card[id]!), steps: CARDS[id]!(def) };
  memo.set(id, card);
  return structuredClone(card);
}
