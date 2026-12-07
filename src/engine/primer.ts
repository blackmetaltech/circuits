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
import { sine, square } from '../sim/mna/waveforms';
import type { Circuit } from '../sim/mna/types';
import { sig } from '../sim/explain';
import { getDef } from './board';
import { TAPE_CMS, motorRpm } from './gadget';
import { say } from './text';
import { dense, sample } from './primers/lib';
import { exp, log } from '@core/numerics/dmath';

/** Every text key the cards use, spelled out (the locale test looks for each key in the source). */
const KEYS = {
  card: { 'R-1': 'primer.R-1.title', 'R-2': 'primer.R-2.title', 'R-3': 'primer.R-3.title', 'R-4': 'primer.R-4.title', 'R-5': 'primer.R-5.title', 'R-6': 'primer.R-6.title', 'R-7': 'primer.R-7.title' } as Record<string, string>,
  title: { capstan: 'primer.capstan.title', motor_speed: 'primer.motor_speed.title', follower: 'primer.follower.title', laser_iv: 'primer.laser_iv.title', sink: 'primer.sink.title', rectifier: 'primer.rectifier.title', ripple: 'primer.ripple.title', stored_charge: 'primer.stored_charge.title', dc_blind: 'primer.dc_blind.title', coupling: 'primer.coupling.title', pushpull: 'primer.pushpull.title', series_drop: 'primer.series_drop.title', where_lost: 'primer.where_lost.title', fuse_opens: 'primer.fuse_opens.title', ohms_off: 'primer.ohms_off.title', inductor_energy: 'primer.inductor_energy.title', boost: 'primer.boost.title' } as Record<string, string>,
  text: { capstan: 'primer.capstan.text', motor_speed: 'primer.motor_speed.text', follower: 'primer.follower.text', laser_iv: 'primer.laser_iv.text', sink: 'primer.sink.text', rectifier: 'primer.rectifier.text', ripple: 'primer.ripple.text', stored_charge: 'primer.stored_charge.text', dc_blind: 'primer.dc_blind.text', coupling: 'primer.coupling.text', pushpull: 'primer.pushpull.text', series_drop: 'primer.series_drop.text', where_lost: 'primer.where_lost.text', fuse_opens: 'primer.fuse_opens.text', ohms_off: 'primer.ohms_off.text', inductor_energy: 'primer.inductor_energy.text', boost: 'primer.boost.text' } as Record<string, string>,
  formula: { follower: 'primer.follower.formula', sink: 'primer.sink.formula', ripple: 'primer.ripple.formula', stored_charge: 'primer.stored_charge.formula', pushpull: 'primer.pushpull.formula', where_lost: 'primer.where_lost.formula', ohms_off: 'primer.ohms_off.formula', boost: 'primer.boost.formula', coupling: 'primer.coupling.formula' } as Record<string, string>,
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
  // R-4 (boombox 680 / 1 ohm / 47 uF / 1000 uF, 12 V, 0.9 V peak): a 0.8 V peak swing on 3.6 V, a 33 uF capacitor into 22 ohm, a 12 V push-pull stage with 1.2 kohm and 270 ohm
  trace: { vBias: 3.6, amp: 0.8, f: 1200, rLoad: 2200 }, couple: { c: 33e-6, r: 22, fs: [25, 50, 100, 200, 400, 800, 1600, 3200] }, pp: { vcc: 7.5, rBias: 1200, rIn: 22, rLoad: 33, vin: [2.75, 3.25, 3.75, 4.25, 4.75] },
  // R-5 (3.0 V cells, 12 mA, 15 / 680 ohm): a 4.5 V cell, 3.3 ohm in series (a stand-in), loads of 20 .. 120 mA; two series parts of 0.4 and 2.7 ohm
  drop: { e: 4.5, rs: 3.3, mA: [8, 25, 45, 70, 90, 110, 130], ra: 0.4, rb: 2.7, iPath: 0.1 },
  // R-6 (a 1 A fuse, 12 V rms secondary): a 0.4 A demo fuse on 24 V into loads that draw 0.6 .. 4 A; a 1N4148 at the meter's 1 mA test current
  fuse: { variant: '0.4A', v: 24, amps: [0.6, 0.8, 1.2, 2, 4], rTest: 1e-3 },
  // R-7 (1.5 V cell, 47 uH, 4.7 uF, 220 ohm base resistor, 560 ohm load, 25 % at 50 kHz): 2.4 V, 330 uH, 6.8 uF, 270 / 390 ohm, 40 kHz
  boost: { vin: 2.4, l: 330e-6, c: 6.8e-6, rb: 270, rLoad: 390, f: 40e3, duty: [0.2, 0.3, 0.4, 0.5], tOn: [3e-6, 6e-6, 10e-6, 12e-6, 15e-6] },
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


// ---------------------------------------------------------------- R-4 .. R-7
/** A transient of a circuit over the last `tail` seconds of `tStop`: the probe's samples (time, value). */
function tail(ckt: Circuit, probe: string, tStop: number, h: number, from: number): { t: number[]; y: number[] } {
  const r = runTran(ckt, { h, tStop, ic: 'zero', probes: [probe] }); if (!r.ok) throw new Error('primer: transient failed');
  const t: number[] = [], y: number[] = [];
  r.t.forEach((x, i) => { if (x >= from - 1e-12) { t.push(x); y.push(r.series[probe]![i]!); } });
  return { t, y };
}
const mean = (t: number[], y: number[]): number => { let a = 0; for (let i = 1; i < t.length; i++) a += 0.5 * (y[i]! + y[i - 1]!) * (t[i]! - t[i - 1]!); return a / (t[t.length - 1]! - t[0]!); };
const vpp = (y: number[]): number => Math.max(...y) - Math.min(...y);

function cardR4(): PrimerStep[] {
  const T = PRIMER_DEMO.trace, k = PRIMER_DEMO.couple, pp = PRIMER_DEMO.pp, per = 1 / T.f;
  // a node that carries a swing around a DC level: the meter reads the level whether or not the swing is there; the scope reads the swing
  const node = (amp: number): { mean: number; vpp: number } => {
    const ckt = circuit([], (n) => { n.add({ id: 'vs', kind: 'V', owner: '', nodes: [n.node('a'), 0], p: { v: T.vBias }, wave: sine(amp, T.f, 0, T.vBias) }); n.add({ id: 'rl', kind: 'R', owner: '', nodes: [n.node('a'), 0], p: { r: T.rLoad } }); });
    const w = tail(ckt, 'v(a)', 6 * per, per / 100, 4 * per); return { mean: r4(mean(w.t, w.y)), vpp: r4(vpp(w.y)) };
  };
  const on = node(T.amp), off = node(0);
  // a capacitor in series with a load: the swing that reaches the load against frequency, from the solver
  const through = (f: number): number => {
    const ckt = circuit([['c1', 'cap-el', k.c, '25V', { '+': 'a', '-': 'b' }]], (n) => { n.add({ id: 'vs', kind: 'V', owner: '', nodes: [n.node('a'), 0], p: { v: 0 }, wave: sine(1, f) }); n.add({ id: 'rl', kind: 'R', owner: '', nodes: [n.node('b'), 0], p: { r: k.r } }); });
    const T2 = 1 / f, w = tail(ckt, 'v(b)', Math.max(14 * T2, 0.06), T2 / 200, Math.max(14 * T2, 0.06) - 2 * T2); return vpp(w.y) / 2;
  };
  const ratio = k.fs.map(through), fc = 1 / (2 * Math.PI * k.r * k.c);
  const rCurve = sample((f) => [f, through(f)], 25, 3200, { n: 10, log: true, stops: k.fs });
  // the push-pull stage: the output follows the input about the middle of the supply, each transistor on for its half
  const stage = (vin: number): { out: number; ma: number } => {
    const ckt = circuit([['q1', '2n3904', null, 'TO92', { C: 'vcc', B: 'bu', E: 'o' }], ['q2', '2n3906', null, 'TO92', { C: '0', B: 'bl', E: 'o' }], ['d1', '1n4148', null, 'DO35', { A: 'bu', K: 'm' }], ['d2', '1n4148', null, 'DO35', { A: 'm', K: 'bl' }]], (n) => {
      n.add({ id: 'vcc', kind: 'V', owner: '', nodes: [n.node('vcc'), 0], p: { v: pp.vcc } });
      n.add({ id: 'r1', kind: 'R', owner: '', nodes: [n.node('vcc'), n.node('bu')], p: { r: pp.rBias } });
      n.add({ id: 'r2', kind: 'R', owner: '', nodes: [n.node('bl'), 0], p: { r: pp.rBias } });
      n.add({ id: 'vi', kind: 'V', owner: '', nodes: [n.node('in'), 0], p: { v: vin } });
      n.add({ id: 'ri', kind: 'R', owner: '', nodes: [n.node('in'), n.node('m')], p: { r: pp.rIn } });
      n.add({ id: 'rl', kind: 'R', owner: '', nodes: [n.node('o'), n.node('mid')], p: { r: pp.rLoad } });
      n.add({ id: 'vm', kind: 'V', owner: '', nodes: [n.node('mid'), 0], p: { v: pp.vcc / 2 } });
    });
    const o = solveOp(ckt); if (!o.ok) throw new Error('primer: no operating point');
    return { out: nodeVoltage(o.x, ckt.nodeIndex.o!), ma: 0 };
  };
  const outs = pp.vin.map((v) => stage(v).out), slope = (stage(4.05).out - stage(3.45).out) / 0.6;
  const curve = sample((v) => [v, stage(v).out], 2.75, 4.75, { n: 12, stops: pp.vin });
  return [
    step('dc_blind', { v: T.vBias, a: T.amp, f: T.f, vpp: on.vpp }, { values: { biasV: T.vBias, swingPeak: T.amp, meterWith: on.mean, meterWithout: off.mean, scopeWith: on.vpp, scopeWithout: off.vpp } }),
    step('coupling', { c: sig(k.c * 1e6, 3), r: k.r, fc: sig(fc, 3), lo: r4(ratio[0]! * 100), hi: r4(ratio[ratio.length - 1]! * 100) }, {
      formula: formula('coupling'), plot: { xLabel: say('primer.axis.hz'), yLabel: say('primer.axis.share'), ...rCurve },
      values: Object.fromEntries([['demoUf', sig(k.c * 1e6, 3)], ['loadOhm', k.r], ['cornerHz', sig(fc, 3)], ...k.fs.map((f, i) => [`share${f}Hz`, r4(ratio[i]!)])]),
    }),
    step('pushpull', { vcc: pp.vcc, mid: pp.vcc / 2, slope: r4(slope) }, {
      formula: formula('pushpull'), plot: { xLabel: say('primer.axis.vin'), yLabel: say('primer.axis.vout'), ...curve },
      values: Object.fromEntries([['supplyV', pp.vcc], ['slope', r4(slope)], ...pp.vin.flatMap((v, i) => [[`vin${i + 1}`, v], [`vout${i + 1}`, r4(outs[i]!)]])]),
    }),
  ];
}
function cardR5(): PrimerStep[] {
  const d = PRIMER_DEMO.drop;
  const rail = (i: number): number => {
    const ckt = circuit([], (n) => { n.add({ id: 'e', kind: 'V', owner: '', nodes: [n.node('e'), 0], p: { v: d.e } }); n.add({ id: 'rs', kind: 'R', owner: '', nodes: [n.node('e'), n.node('r')], p: { r: d.rs } }); n.add({ id: 'ld', kind: 'I', owner: '', nodes: [n.node('r'), 0], p: { i: i / 1000 } }); n.add({ id: 'rb', kind: 'R', owner: '', nodes: [n.node('r'), 0], p: { r: 1e9 } }); });
    return op(ckt)('r');
  };
  const rails = d.mA.map(rail), curve = sample((i) => [i, rail(i)], 8, 130, { n: 12, stops: d.mA });
  // two parts in series on the path: the meter across each shows where the volts go
  const path = op(circuit([], (n) => { n.add({ id: 'e', kind: 'V', owner: '', nodes: [n.node('e'), 0], p: { v: d.e } }); n.add({ id: 'ra', kind: 'R', owner: '', nodes: [n.node('e'), n.node('m')], p: { r: d.ra } }); n.add({ id: 'rb', kind: 'R', owner: '', nodes: [n.node('m'), n.node('r')], p: { r: d.rb } }); n.add({ id: 'ld', kind: 'I', owner: '', nodes: [n.node('r'), 0], p: { i: d.iPath } }); n.add({ id: 'rk', kind: 'R', owner: '', nodes: [n.node('r'), 0], p: { r: 1e9 } }); }));
  const dA = r4(d.e - path('m')), dB = r4(path('m') - path('r'));
  return [
    step('series_drop', { e: d.e, rs: d.rs, i1: d.mA[1]!, v1: r4(rails[1]!), i2: d.mA[d.mA.length - 1]!, v2: r4(rails[rails.length - 1]!) }, {
      plot: { xLabel: say('primer.axis.loadMa'), yLabel: say('primer.axis.railV'), ...curve },
      values: Object.fromEntries([['cellV', d.e], ['seriesOhm', d.rs], ...d.mA.flatMap((m, i) => [[`ma${i}`, m], [`rail${i}`, r4(rails[i]!)]])]),
    }),
    step('where_lost', { ma: d.iPath * 1000, ra: d.ra, rb: d.rb, da: dA, db: dB }, {
      formula: formula('where_lost'),
      values: { pathMa: d.iPath * 1000, firstOhm: d.ra, secondOhm: d.rb, firstDrop: dA, secondDrop: dB },
    }),
  ];
}
function cardR6(): PrimerStep[] {
  const f = PRIMER_DEMO.fuse, fd = getDef('fuse')!, irated = fd.variants.find((x) => x.id === f.variant)!.ratings.Irated ?? 0.4;
  // the time a demo fuse takes to open at each current: its load's voltage collapses when it opens
  const tOpen = (a: number): number => {
    const ckt = circuit([['f1', 'fuse', null, f.variant, { '1': 'v', '2': 'l' }]], (n) => { n.add({ id: 'vs', kind: 'V', owner: '', nodes: [n.node('v'), 0], p: { v: f.v } }); n.add({ id: 'rl', kind: 'R', owner: '', nodes: [n.node('l'), 0], p: { r: f.v / a } }); });
    const r = runTran(ckt, { h: 5e-5, tStop: 1.5, ic: 'zero', probes: ['v(l)'] }); if (!r.ok) throw new Error('primer: fuse transient failed');
    const y = r.series['v(l)']!, pk = y.indexOf(Math.max(...y)), k = y.findIndex((x, i) => i > pk && x < 0.5 * y[pk]!); return k < 0 ? 1.5 : r.t[k]!;
  };
  const ts = f.amps.map(tOpen), curve = sample((a) => [a, tOpen(a) * 1000], f.amps[0]!, f.amps[f.amps.length - 1]!, { n: 8, stops: f.amps });
  const volts = op(circuit([['d1', '1n4148', null, 'DO35', { A: 'a', K: '0' }]], (n) => n.add({ id: 'i1', kind: 'I', owner: '', nodes: [0, n.node('a')], p: { i: f.rTest } })))('a');
  const good = r4(volts / f.rTest);
  return [
    step('fuse_opens', { a: irated, v: f.v, a1: f.amps[0]!, t1: sig(ts[0]! * 1000, 3), a2: f.amps[f.amps.length - 1]!, t2: sig(ts[ts.length - 1]! * 1000, 3) }, {
      plot: { xLabel: say('primer.axis.amps'), yLabel: say('primer.axis.ms'), ...curve },
      values: Object.fromEntries([['ratedA', irated], ...f.amps.flatMap((a, i) => [[`amps${i}`, a], [`openMs${i}`, sig(ts[i]! * 1000, 3)]])]),
    }),
    step('ohms_off', { good, ma: f.rTest * 1000 }, { formula: formula('ohms_off'), values: { testMa: f.rTest * 1000, goodForwardOhm: good } }),
  ];
}
function cardR7(): PrimerStep[] {
  const b = PRIMER_DEMO.boost, per = 1 / b.f;
  const ramp = circuit([['l1', 'ind-pwr', b.l, '0.5A', { '1': 'a', '2': 'b' }]], (n) => { n.add({ id: 'vs', kind: 'V', owner: '', nodes: [n.node('a'), 0], p: { v: b.vin } }); n.add({ id: 'sw', kind: 'R', owner: '', nodes: [n.node('b'), 0], p: { r: 0.05 } }); });
  const r = runTran(ramp, { h: 1e-7, tStop: Math.max(...b.tOn), ic: 'zero', probes: ['i(l1)'] }); if (!r.ok) throw new Error('primer: inductor transient failed');
  const at = (t: number): number => { let k = 0; while (k < r.t.length - 1 && r.t[k]! < t - 1e-12) k++; return r.series['i(l1)']![k]!; };
  const amps = b.tOn.map(at), ramps = dense((t) => at(t * 1e-6) * 1000, 0, Math.max(...b.tOn) * 1e6, { n: 12, stops: b.tOn.map((x) => x * 1e6) });
  const iPk = amps[2]!, eJ = 0.5 * b.l * iPk * iPk;
  // the boost stage of the card: an NPN switch driven by a square wave, the inductor, a Schottky diode and a reservoir into a load
  const run = (duty: number): { mean: number; ripple: number } => {
    const ckt = circuit([['q1', '2n2222a', null, 'TO92', { C: 'sw', B: 'bs', E: '0' }], ['d1', '1n5819', null, 'DO41', { A: 'sw', K: 'o' }], ['l1', 'ind-pwr', b.l, '0.5A', { '1': 'vin', '2': 'sw' }], ['c1', 'cap-el', b.c, '10V', { '+': 'o', '-': '0' }]], (n) => {
      n.add({ id: 'vb', kind: 'V', owner: '', nodes: [n.node('vin'), 0], p: { v: b.vin } });
      n.add({ id: 'osc', kind: 'V', owner: '', nodes: [n.node('os'), 0], p: { v: 0 }, wave: square(0, b.vin, per, duty) });
      n.add({ id: 'rb', kind: 'R', owner: '', nodes: [n.node('os'), n.node('bs')], p: { r: b.rb } });
      n.add({ id: 'rl', kind: 'R', owner: '', nodes: [n.node('o'), 0], p: { r: b.rLoad } });
    });
    const w = tail(ckt, 'v(o)', 12e-3, 1e-6, 11e-3); return { mean: mean(w.t, w.y), ripple: vpp(w.y) };
  };
  const outs = b.duty.map((d) => run(d)), curve = sample((d) => [d * 100, run(d).mean], 0.2, 0.5, { n: 6, stops: b.duty });
  const vout = outs[2]!.mean, pOut = (vout * vout) / b.rLoad, pEst = 0.5 * b.l * iPk * iPk * b.f * (vout / (vout - b.vin));
  return [
    step('inductor_energy', { vin: b.vin, l: sig(b.l * 1e6, 3), t: b.tOn[2]! * 1e6, ideal: sig((b.vin * b.tOn[2]!) / b.l * 1000, 3), i: sig(iPk * 1000, 3), e: sig(eJ * 1e6, 3) }, {
      plot: { xLabel: say('primer.axis.us'), yLabel: say('primer.axis.coilMa'), ...ramps },
      values: Object.fromEntries([['supplyV', b.vin], ['coilUh', sig(b.l * 1e6, 3)], ...b.tOn.flatMap((t, i) => [[`us${i}`, t * 1e6], [`ma${i}`, sig(amps[i]! * 1000, 4)]]), ['energyUj', sig(eJ * 1e6, 3)]]),
    }),
    step('boost', { vin: b.vin, f: b.f / 1000, d1: b.duty[0]! * 100, v1: r4(outs[0]!.mean), d2: b.duty[3]! * 100, v2: r4(outs[3]!.mean) }, {
      formula: formula('boost'), plot: { xLabel: say('primer.axis.duty'), yLabel: say('primer.axis.railV'), ...curve },
      values: Object.fromEntries([['supplyV', b.vin], ['switchKhz', b.f / 1000], ['loadOhm', b.rLoad], ['deliveredMw', sig(pOut * 1000, 3)], ['estimateMw', sig(pEst * 1000, 3)], ...b.duty.flatMap((d, i) => [[`duty${i}`, d * 100], [`out${i}`, r4(outs[i]!.mean)], [`ripple${i}`, r4(outs[i]!.ripple)]])]),
    }),
  ];
}

const CARDS: Record<string, (def: LevelDef) => PrimerStep[]> = { 'R-1': cardR1, 'R-2': cardR2, 'R-3': cardR3, 'R-4': cardR4, 'R-5': cardR5, 'R-6': cardR6, 'R-7': cardR7 };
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
