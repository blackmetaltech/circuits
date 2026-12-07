// Chapter 6 "Op-Amp Alley" concept cards (docs/PRIMERS.md section 3, chapter 6). Every number is the solver's (operating points, transients, the AC analysis the
// bench uses for 6-3) on the catalogue's op-amp, comparator and thermistor models. Decisions of the game lead that differ from the educator's text: the 6-5 and
// 6-6 diagnoses are harder, so c6.comparator has no feedback demo and no sentence about a resistor from the output back to the + input, and c6.integrator
// does not say what limits the output (primers.test and ch6.test hold both).
import { ckt, demo, op, tran, r3, r4, step, axis, mark, ctlValues, type ElSpec, type PartSpec } from './lib';
import { say } from '../text';
import { makeAc, bode, logFreqs } from '../../sim/mna/ac';
import { sine, square, pwl } from '../../sim/mna/waveforms';
import { ntcResistance } from '../../sim/mna/devices/ntc';
import { heatWave } from '../../sim/rig';
import { getDef } from '../board';
import { log10, sin, pow } from '@core/numerics/dmath';
import type { CardSpec, PrimerPlot, PlotSeries } from './types';

/** The demo values of chapter 6 (none equals a job's own value: asserted in primers.test.ts). Capacitors in farads. */
export const DEMO6 = {
  rails: 14,
  openLoop: { diffUv: { min: -100, max: 100, step: 5 } },
  inverting: { rIn: 16e3, rfK: [36, 75, 360], vPk: 0.036, f: 400 },
  source: { rOhm: 270 },
  noninv: { emf: 0.36, rInside: 360e3, rgK: 16, rfK: [0, 36, 75] },
  db: { rIn: 3.9e3, rf: 75e3, perDecade: 30 },
  gbw: { rIn: 3.9e3, rfK: [16, 75, 160] },
  slew: { rfK: 36, rgK: 16, vPk: 1.2, fK: [1.6, 16, 36] },
  ntc: { tempsC: [0, 40, 80], divider: { rail: 4.2, rFixed: 6.8e3 } },
  comparator: { rail: 4.2, rPullK: 16, noiseMv: [0, 25, 70], ramp: { from: 1.8, to: 2.4, s: 0.02 }, seed: 6101 },
  hyst: { rPlusK: 18, rFeedbackK: 270 },
  integrator: { rIn: 16e3, cFarads: 33e-9, vPk: 0.6, f: 400, offsetsMv: [0, 14, 36], tStop: 0.2 },
} as const;

const PI2 = 2 * Math.PI;
const thin = <T>(a: T[], n = 200): T[] => { const k = Math.max(1, Math.ceil(a.length / n)); return a.filter((_, i) => i % k === 0); };
const oa = (partId: string, inp: string, inm: string, out: string): PartSpec => ['u1', partId, null, 'DIP8', { 'IN1+': inp, 'IN1-': inm, OUT1: out, 'V+': 'vp', 'V-': 'vn' }];
const supply = (v: number): ElSpec[] => [['V', 'vp', 'vp', '0', { v }], ['V', 'vn', 'vn', '0', { v: -v }]];

// ---------------------------------------------------------------- c6.opamp
function opamp() {
  const { rails: rail, openLoop: { diffUv } } = DEMO6;
  const out = (dUv: number): number => op(ckt([oa('tl072', 'in', '0', 'out')], [...supply(rail), ['V', 'vd', 'in', '0', { v: dUv * 1e-6 }]])).v('out');
  const ctl = { id: 'diff', unit: 'µV', quantity: 'voltage' as const, ...diffUv, initial: 0 };
  const xs = ctlValues(ctl), ys = xs.map((x) => r3(out(x)));
  const plot: PrimerPlot = { xLabel: axis('c6diff'), yLabel: axis('c6out'), x: xs, y: ys, xQuantity: 'voltage', yQuantity: 'voltage' };
  const d = demo('open_loop', [ctl], [{ id: 'out', unit: 'V', quantity: 'voltage' }], (at) => { const o = out(at.diff!); return { values: { out: r3(o) }, flags: Math.abs(o) > rail - 2 ? ['clipped'] : [] }; }, { plot });
  const hi = out(100), lim = r3(rail - hi), gain = (out(10) - out(-10)) / 20e-6;
  return [
    step('opamp', {}, { params: { rails: rail }, quantities: ['voltage'] }),
    step('open_loop', { lim }, { formula: true, values: { limit: lim, outHigh: r3(hi), outLow: r3(out(-100)), openLoopGain: r3(gain) }, params: { rails: rail }, plot, demo: d, quantities: ['voltage', 'gain'] }),
  ];
}

// ---------------------------------------------------------------- c6.feedback
interface InvRun { gain: number; peak: number; plot: PrimerPlot }
function inverting(rfK: number): InvRun {
  const { rIn, vPk, f } = DEMO6.inverting, T = 1 / f, tStop = 3 * T;
  const c = ckt([oa('tl072', '0', 'm', 'out')], [...supply(DEMO6.rails), ['V', 'vs', 'src', '0', { v: 0 }, sine(vPk, f)], ['R', 'rin', 'src', 'm', { r: rIn }], ['R', 'rf', 'm', 'out', { r: rfK * 1e3 }]]);
  const r = tran(c, { h: 2e-5, tStop, probes: ['v(src)', 'v(out)'], ic: 'op' });
  const vin = r.series['v(src)']!, vout = r.series['v(out)']!, from = r.t.findIndex((t) => t >= tStop - T);
  let sxy = 0, sxx = 0, pk = 0;
  for (let i = from; i < r.t.length; i++) { sxy += vout[i]! * vin[i]!; sxx += vin[i]! * vin[i]!; pk = Math.max(pk, Math.abs(vout[i]!)); }
  const ms = thin(r.t.map((t) => r4(t * 1000))), idx = thin(r.t.map((_, i) => i));
  const plot: PrimerPlot = { xLabel: axis('c6ms'), yLabel: axis('c6sig'), x: ms, y: idx.map((i) => r4(vin[i]!)), label: say('primers.series.c6in'), more: [{ label: say('primers.series.c6out'), quantity: 'voltage', y: idx.map((i) => r4(vout[i]!)) }], xQuantity: 'time', yQuantity: 'voltage' };
  return { gain: sxy / sxx, peak: pk, plot };
}
function feedback() {
  const { rIn, rfK } = DEMO6.inverting, runs = rfK.map(inverting);
  const d = demo('inverting', [{ id: 'rf', unit: 'kΩ', quantity: 'resistance', options: [...rfK], initial: rfK[0] }], [{ id: 'gain', unit: '×', quantity: 'gain' }, { id: 'outPeak', unit: 'V', quantity: 'voltage' }],
    (at) => { const r = runs[rfK.indexOf(at.rf! as never)]!; return { values: { gain: r3(r.gain), outPeak: r3(r.peak) }, plot: r.plot }; });
  const gDc = (rf: number, rs: number): number => { const o = op(ckt([oa('tl072', '0', 'm', 'out')], [...supply(DEMO6.rails), ['V', 'vs', 'src', '0', { v: 0.01 }], ['R', 'rs', 'src', 'x', { r: Math.max(rs, 1e-3) }], ['R', 'rin', 'x', 'm', { r: rIn }], ['R', 'rf', 'm', 'out', { r: rf }]])); return o.v('out') / 0.01; };
  const rs = DEMO6.source.rOhm, rf = rfK[1]! * 1e3, g0 = gDc(rf, 0), gs = gDc(rf, rs);
  const g = runs.map((r) => Math.abs(r.gain));
  return [
    step('neg_fb', {}, { quantities: ['voltage', 'current'] }),
    step('inverting', { g1: r3(g[0]!), rf1: rfK[0]!, g3: r3(g[2]!), rf3: rfK[2]! }, { values: { gain1: r3(runs[0]!.gain), gain2: r3(runs[1]!.gain), gain3: r3(runs[2]!.gain), peak1: r3(runs[0]!.peak), peak3: r3(runs[2]!.peak) }, params: { rIn, rf1: rfK[0]! * 1e3, rf2: rf, rf3: rfK[2]! * 1e3 }, demo: d, quantities: ['gain', 'voltage', 'current'] }),
    step('rin_source', {}, { formula: true, values: { gainWithout: r3(g0), gainWith: r3(gs) }, params: { rSource: rs, rIn }, quantities: ['resistance', 'gain'] }),
  ];
}

// ---------------------------------------------------------------- c6.noninv
function noninv() {
  const { emf, rInside, rgK, rfK } = DEMO6.noninv;
  const run = (rf: number): { sensor: number; out: number } => {
    const els: ElSpec[] = [...supply(DEMO6.rails), ['V', 'vsen', 'e', '0', { v: emf }], ['R', 'rsen', 'e', 'p', { r: rInside }]];
    if (rf > 0) els.push(['R', 'rf', 'm', 'out', { r: rf * 1e3 }], ['R', 'rg', 'm', '0', { r: rgK * 1e3 }]);
    const o = op(ckt([oa('tl072', 'p', rf > 0 ? 'm' : 'out', 'out')], els));
    return { sensor: o.v('p'), out: o.v('out') };
  };
  const runs = rfK.map(run);
  const d = demo('noninv', [{ id: 'rf', unit: 'kΩ', quantity: 'resistance', options: [...rfK], initial: rfK[0] }], [{ id: 'sensor', unit: 'V', quantity: 'voltage' }, { id: 'out', unit: 'V', quantity: 'voltage' }],
    (at) => { const r = runs[rfK.indexOf(at.rf! as never)]!; return { values: { sensor: r3(r.sensor), out: r3(r.out) } }; });
  // what a stage that draws current would leave of the sensor's voltage (a 16 kohm input resistor): the loss the + input avoids
  const loaded = op(ckt([], [['V', 'vsen', 'e', '0', { v: emf }], ['R', 'rsen', 'e', 'p', { r: rInside }], ['R', 'rl', 'p', '0', { r: rgK * 1e3 }]])).v('p');
  return [
    step('source_r', {}, { values: { emf, sensorUnderLoad: r3(loaded) }, params: { emf, rInside }, quantities: ['voltage', 'resistance'] }),
    step('noninv', {}, { formula: true, values: Object.fromEntries(runs.flatMap((r, i) => [[`sensor${i + 1}`, r3(r.sensor)], [`out${i + 1}`, r3(r.out)]])), params: { emf, rInside, rg: rgK * 1e3 }, demo: d, quantities: ['voltage', 'gain'] }),
  ];
}

// ---------------------------------------------------------------- c6.db and c6.gbw
interface Curve { f: number[]; db: number[]; flat: number; corner: number }
/** Closed-loop gain against frequency of an inverting stage on the catalogue op-amp (the AC analysis), the flat gain at the low end and the 3 dB corner (log interpolation). */
function sweep(partId: string, rIn: number, rf: number): Curve {
  const c = ckt([oa(partId, '0', 'm', 'out')], [...supply(DEMO6.rails), ['V', 'vs', 'src', '0', { v: 0, ac: 1 }], ['R', 'rin', 'src', 'm', { r: rIn }], ['R', 'rf', 'm', 'out', { r: rf }]]);
  const ac = makeAc(c); if (!ac.ok) throw new Error('primers: no AC point');
  const bd = bode(ac, 'out', 'src', logFreqs(10, 1e7, DEMO6.db.perDecade)), flat = bd.magDb[0]!, target = flat - 3.0103;
  const k = bd.magDb.findIndex((m) => m < target);
  const a = log10(bd.f[k - 1]!), b = log10(bd.f[k]!), t = (bd.magDb[k - 1]! - target) / (bd.magDb[k - 1]! - bd.magDb[k]!);
  return { f: bd.f, db: bd.magDb, flat, corner: pow(10, a + t * (b - a)) };
}
function db() {
  const { rIn, rf } = DEMO6.db, s = sweep('tl072', rIn, rf), ladder = [1, 10, 100, 1000].map((g) => r3(20 * log10(g)));
  const plot: PrimerPlot = { xLabel: axis('c6hz'), yLabel: axis('c6db'), x: s.f.map(r4), y: s.db.map(r3), logX: true, marks: [{ x: r3(s.corner), y: r3(s.flat - 3.0103), label: mark('c6corner') }], xQuantity: 'time', yQuantity: 'gain' };
  return [
    step('db', { d10: ladder[1]!, d100: ladder[2]! }, { values: { db1: ladder[0]!, db10: ladder[1]!, db100: ladder[2]!, db1000: ladder[3]!, dbDown: -3.01, ratioDown: r3(pow(10, -3.0103 / 20)) }, quantities: ['gain'] }),
    step('bode', { flat: r3(s.flat), fc: r3(s.corner / 1000) }, { formula: true, values: { flatDb: r3(s.flat), cornerHz: r3(s.corner) }, params: { rIn, rF: rf }, plot, quantities: ['gain', 'time'] }),
  ];
}
function gbw() {
  const { rIn, rfK } = DEMO6.gbw, cs = rfK.map((r) => sweep('lm358', rIn, r * 1e3)), g = rfK.map((r) => (r * 1e3) / rIn);
  const mk = (i: number): PlotSeries => ({ label: say('primers.series.c6gbw', { rf: rfK[i]! }), quantity: 'gain', y: cs[i]!.db.map(r3) });
  const plot: PrimerPlot = { xLabel: axis('c6hz'), yLabel: axis('c6db'), x: cs[0]!.f.map(r4), y: cs[0]!.db.map(r3), label: say('primers.series.c6gbw', { rf: rfK[0]! }), more: [mk(1), mk(2)], logX: true, xQuantity: 'time', yQuantity: 'gain' };
  const d = demo('gbw', [{ id: 'rf', unit: 'kΩ', quantity: 'resistance', options: [...rfK], initial: rfK[0] }], [{ id: 'gain', unit: '×', quantity: 'gain' }, { id: 'corner', unit: 'kHz', quantity: 'time' }],
    (at) => { const i = rfK.indexOf(at.rf! as never); return { values: { gain: r3(g[i]!), corner: r3(cs[i]!.corner / 1000) } }; }, { plot });
  const ng = 1 + g[2]!, gbwHz = getDef('lm358')!.model.GBW!;
  return [
    step('gbw', { g1: r3(g[0]!), f1: r3(cs[0]!.corner / 1000), g3: r3(g[2]!), f3: r3(cs[2]!.corner / 1000) }, { values: { gain1: r3(g[0]!), corner1Hz: r3(cs[0]!.corner), gain3: r3(g[2]!), corner3Hz: r3(cs[2]!.corner), gbwHz }, params: { rIn, rf1: rfK[0]! * 1e3, rf2: rfK[1]! * 1e3, rf3: rfK[2]! * 1e3 }, plot, demo: d, quantities: ['gain', 'time'] }),
    step('noise_gain', { g3: r3(g[2]!), ng: r3(ng) }, { formula: true, values: { gain3: r3(g[2]!), noiseGain: r3(ng), flatDb1: r3(cs[0]!.flat), flatDb3: r3(cs[2]!.flat), corner2Hz: r3(cs[1]!.corner) }, params: { rIn, rf: rfK[2]! * 1e3 }, quantities: ['gain', 'resistance'] }),
  ];
}

// ---------------------------------------------------------------- c6.slew
function slew() {
  const { rfK, rgK, vPk, fK } = DEMO6.slew, sr = getDef('lm358')!.model.SR! / 1e6;   // V/us
  const o = op(ckt([oa('lm358', 'p', 'm', 'out')], [...supply(DEMO6.rails), ['V', 'vs', 'p', '0', { v: 0.3 }], ['R', 'rf', 'm', 'out', { r: rfK * 1e3 }], ['R', 'rg', 'm', '0', { r: rgK * 1e3 }]]));
  const gain = o.v('out') / 0.3, vp = gain * vPk;
  const run = (fk: number) => {
    const f = fk * 1e3, T = 1 / f, tStop = 3 * T;
    const c = ckt([oa('lm358', 'p', 'm', 'out')], [...supply(DEMO6.rails), ['V', 'vs', 'p', '0', { v: 0 }, sine(vPk, f)], ['R', 'rf', 'm', 'out', { r: rfK * 1e3 }], ['R', 'rg', 'm', '0', { r: rgK * 1e3 }]]);
    const r = tran(c, { h: T / 250, tStop, probes: ['v(out)'], ic: 'op' }), y = r.series['v(out)']!;
    let slope = 0, peak = 0;
    for (let i = 1; i < r.t.length; i++) { if (r.t[i]! > T) slope = Math.max(slope, Math.abs(y[i]! - y[i - 1]!) / (r.t[i]! - r.t[i - 1]!) / 1e6); }
    for (let i = 0; i < r.t.length; i++) if (r.t[i]! > T) peak = Math.max(peak, Math.abs(y[i]!));
    const idx = thin(r.t.map((_, i) => i));
    const plot: PrimerPlot = { xLabel: axis('c6us'), yLabel: axis('c6outv'), x: idx.map((i) => r4(r.t[i]! * 1e6)), y: idx.map((i) => r4(y[i]!)), label: say('primers.series.c6out'), more: [{ label: say('primers.series.c6wanted'), quantity: 'voltage', y: idx.map((i) => r4(gain * vPk * sin(PI2 * f * r.t[i]!))) }], xQuantity: 'time', yQuantity: 'voltage' };
    return { asked: (PI2 * f * vp) / 1e6, slope, peak, plot };
  };
  const runs = fK.map(run);
  const d = demo('slew_demo', [{ id: 'f', unit: 'kHz', quantity: 'time', options: [...fK], initial: fK[0] }], [{ id: 'asked', unit: 'V/µs', quantity: 'voltage' }, { id: 'slope', unit: 'V/µs', quantity: 'voltage' }, { id: 'outPeak', unit: 'V', quantity: 'voltage' }],
    (at) => { const r = runs[fK.indexOf(at.f! as never)]!; return { values: { asked: r4(r.asked), slope: r3(r.slope), outPeak: r3(r.peak) }, flags: r.asked > sr ? ['slewing'] : [], plot: r.plot }; });
  return [
    step('slew', {}, { quantities: ['voltage', 'time'] }),
    step('slew_demo', { vp: r3(vp), s1: r3(runs[0]!.asked), f1: fK[0]!, s3: r3(runs[2]!.asked), f3: fK[2]!, sr }, { formula: true, values: { outPeak: r3(vp), asked1: r4(runs[0]!.asked), asked2: r3(runs[1]!.asked), asked3: r3(runs[2]!.asked), slewRate: sr, slope3: r3(runs[2]!.slope), peak3: r3(runs[2]!.peak), gain: r3(gain) }, params: { vIn: vPk, rf: rfK * 1e3, rg: rgK * 1e3 }, demo: d, quantities: ['voltage', 'time'] }),
  ];
}

// ---------------------------------------------------------------- c6.ntc
function ntc() {
  const m = getDef('ntc-10k')!.model, R = (t: number): number => ntcResistance(m.R25!, m.B!, t, m.T0!);
  const temps: number[] = []; for (let t = 0; t <= 100; t += 2.5) temps.push(t);
  const [t0, t1, t2] = DEMO6.ntc.tempsC, k = (t: number): number => r3(R(t) / 1000);
  const plot: PrimerPlot = { xLabel: axis('c6degC'), yLabel: axis('c6kohm'), x: temps, y: temps.map(k), marks: [t0, t1, t2].map((t) => ({ x: t, y: k(t), label: say('primers.mark.c6at', { t }) })), xQuantity: 'temperature', yQuantity: 'resistance' };
  const { rail, rFixed } = DEMO6.ntc.divider;
  const out = (t: number): number => op(ckt([], [['V', 'vc', 'vc', '0', { v: rail }], ['R', 'rt', 'vc', 'o', { r: R(t) }], ['R', 'rf', 'o', '0', { r: rFixed }]])).v('o');
  const plotD: PrimerPlot = { xLabel: axis('c6degC'), yLabel: axis('c6outv'), x: temps, y: temps.map((t) => r3(out(t))), xQuantity: 'temperature', yQuantity: 'voltage' };
  return [
    step('ntc_curve', { r0: k(t0!), r40: k(t1!), r80: k(t2!) }, { values: { r0Kohm: k(t0!), r40Kohm: k(t1!), r80Kohm: k(t2!) }, plot, quantities: ['resistance', 'temperature'] }),
    step('ntc_divider', {}, { values: { out0: r3(out(t0!)), out40: r3(out(t1!)), out80: r3(out(t2!)) }, params: { rail, rFixed }, plot: plotD, quantities: ['voltage', 'resistance', 'temperature'] }),
  ];
}

// ---------------------------------------------------------------- c6.comparator
/** Number of times a trace crosses the middle of its range (a 0.3 V dead band either side counts each flip once). */
const flips = (y: number[], mid: number): number => { let n = 0, hi = y[0]! > mid; for (const v of y) { if (hi && v < mid - 0.3) { hi = false; n++; } else if (!hi && v > mid + 0.3) { hi = true; n++; } } return n; };
function comparator() {
  const { rail, rPullK, noiseMv, ramp, seed } = DEMO6.comparator, ref = rail / 2;
  const run = (mv: number) => {
    const wave = heatWave({ part: 'sig', pts: [[0, ramp.from], [ramp.s, ramp.to]], noiseK: mv / 1000, noiseDt: 1e-4, seed });
    const c = ckt([['u1', 'lm393', null, 'DIP8', { 'IN1+': 'ref', 'IN1-': 'sig', OUT1: 'o', VCC: 'vcc', GND: '0' }]],
      [['V', 'vcc', 'vcc', '0', { v: rail }], ['V', 'vref', 'ref', '0', { v: ref }], ['V', 'vs', 'sig', '0', { v: 0 }, wave], ['R', 'rp', 'vcc', 'o', { r: rPullK * 1e3 }]]);
    const r = tran(c, { h: 2e-5, tStop: ramp.s, probes: ['v(sig)', 'v(o)'], ic: 'op' }), y = r.series['v(o)']!, idx = thin(r.t.map((_, i) => i), 150);
    const plot: PrimerPlot = { xLabel: axis('c6ms'), yLabel: axis('c6sig'), x: idx.map((i) => r4(r.t[i]! * 1000)), y: idx.map((i) => r4(r.series['v(sig)']![i]!)), label: say('primers.series.c6signal'), more: [{ label: say('primers.series.c6ref'), quantity: 'voltage', y: idx.map(() => ref) }, { label: say('primers.series.c6outc'), quantity: 'voltage', y: idx.map((i) => r4(y[i]!)) }], xQuantity: 'time', yQuantity: 'voltage' };
    return { n: flips(y, ref), plot };
  };
  const runs = noiseMv.map(run);
  const d = demo('chatter', [{ id: 'noise', unit: 'mV', quantity: 'voltage', options: [...noiseMv], initial: noiseMv[0] }], [{ id: 'switches', unit: '×', quantity: 'gain' }],
    (at) => { const r = runs[noiseMv.indexOf(at.noise! as never)]!; return { values: { switches: r.n }, plot: r.plot }; });
  return [
    step('comparator', {}, { params: { rail, rPullup: rPullK * 1e3 }, quantities: ['voltage'] }),
    step('chatter', { n0: runs[0]!.n, n: runs[2]!.n, amp: noiseMv[2]! }, { values: { switches0: runs[0]!.n, switches1: runs[1]!.n, switches2: runs[2]!.n }, params: { rail, rPullup: rPullK * 1e3 }, demo: d, quantities: ['voltage', 'time'] }),
    hysteresis(),
  ];
}
function hysteresis() {
  const { rail, rPullK } = DEMO6.comparator, { rPlusK, rFeedbackK } = DEMO6.hyst, ref = rail / 2, lo = 1.8, hi = 2.4, s = 0.02;
  const c = ckt([['u1', 'lm393', null, 'DIP8', { 'IN1+': 'p', 'IN1-': 'sig', OUT1: 'o', VCC: 'vcc', GND: '0' }]],
    [['V', 'vcc', 'vcc', '0', { v: rail }], ['V', 'vref', 'ref', '0', { v: ref }], ['V', 'vs', 'sig', '0', { v: 0 }, pwl([[0, lo], [s, hi], [2 * s, lo]])], ['R', 'rp', 'vcc', 'o', { r: rPullK * 1e3 }],
      ['R', 'rplus', 'ref', 'p', { r: rPlusK * 1e3 }], ['R', 'rfb', 'o', 'p', { r: rFeedbackK * 1e3 }]]);
  const r = tran(c, { h: 5e-5, tStop: 2 * s, probes: ['v(sig)', 'v(o)'], ic: 'op' }), x = r.series['v(sig)']!, y = r.series['v(o)']!;
  let up = NaN, down = NaN, state = y[0]! > ref;
  for (let i = 1; i < y.length; i++) { const hiNow = state ? y[i]! > ref - 0.3 : y[i]! > ref + 0.3; if (state && !hiNow) { if (Number.isNaN(up)) up = x[i]!; state = false; } else if (!state && hiNow) { if (Number.isNaN(down)) down = x[i]!; state = true; } }
  const idx = thin(r.t.map((_, i) => i), 200), gap = up - down;
  const plot: PrimerPlot = { xLabel: axis('c6inv'), yLabel: axis('c6outc'), x: idx.map((i) => r4(x[i]!)), y: idx.map((i) => r4(y[i]!)), marks: [{ x: r3(down), y: 0, label: mark('c6lower') }, { x: r3(up), y: rail, label: mark('c6upper') }], xQuantity: 'voltage', yQuantity: 'voltage' };
  return step('hysteresis', { hi: r3(up), lo: r3(down), gap: r3(gap) }, { formula: true, values: { upper: r3(up), lower: r3(down), gap: r3(gap), rPlusOhm: rPlusK * 1e3, rFeedbackOhm: rFeedbackK * 1e3, gapFormula: r3((rail * rPlusK) / (rPlusK + rFeedbackK)) }, plot, quantities: ['voltage'] });
}

// ---------------------------------------------------------------- c6.integrator
function integ(offMv: number, tStop: number) {
  const { rIn, cFarads, vPk, f } = DEMO6.integrator, off = offMv / 1000;
  const c = ckt([oa('tl072', '0', 'm', 'out')], [...supply(DEMO6.rails), ['V', 'vs', 'src', '0', { v: 0 }, square(-vPk + off, vPk + off, 1 / f)], ['R', 'rin', 'src', 'm', { r: rIn }], ['C', 'cf', 'm', 'out', { c: cFarads }]]);
  return tran(c, { h: 5e-5, tStop, probes: ['v(src)', 'v(out)'], ic: 'zero' });
}
function integrator() {
  const { rIn, cFarads, vPk, f, offsetsMv, tStop } = DEMO6.integrator, T = 1 / f, rail = DEMO6.rails;
  const runs = offsetsMv.map((o) => integ(o, tStop));
  const at = (r: ReturnType<typeof integ>, t: number): number => r.series['v(out)']![r.t.findIndex((x) => x >= t - 1e-12)]!;
  const info = runs.map((r) => ({ drift: (at(r, 13 * T) - at(r, 3 * T)) / (10 * T), end: r.series['v(out)']![r.t.length - 1]!, extreme: Math.max(...r.series['v(out)']!.map(Math.abs)) }));
  // step 1: the zero-offset run over its first three cycles, input and triangle
  const r0 = runs[0]!, n = r0.t.findIndex((t) => t >= 3 * T), idx1 = thin(r0.t.slice(0, n + 1).map((_, i) => i), 150);
  const plot1: PrimerPlot = { xLabel: axis('c6ms'), yLabel: axis('c6sig'), x: idx1.map((i) => r4(r0.t[i]! * 1000)), y: idx1.map((i) => r4(r0.series['v(src)']![i]!)), label: say('primers.series.c6in'), more: [{ label: say('primers.series.c6out'), quantity: 'voltage', y: idx1.map((i) => r4(r0.series['v(out)']![i]!)) }], xQuantity: 'time', yQuantity: 'voltage' };
  const peak0 = Math.max(...r0.series['v(out)']!.slice(0, n + 1)), trough0 = Math.min(...r0.series['v(out)']!.slice(0, n + 1));
  const plotOf = (r: ReturnType<typeof integ>): PrimerPlot => { const ix = thin(r.t.map((_, i) => i), 200); return { xLabel: axis('c6ms'), yLabel: axis('c6outv'), x: ix.map((i) => r4(r.t[i]! * 1000)), y: ix.map((i) => r4(r.series['v(out)']![i]!)), xQuantity: 'time', yQuantity: 'voltage' }; };
  const d = demo('drift', [{ id: 'offset', unit: 'mV', quantity: 'voltage', options: [...offsetsMv], initial: offsetsMv[0] }], [{ id: 'rate', unit: 'V/s', quantity: 'voltage' }, { id: 'endV', unit: 'V', quantity: 'voltage' }],
    (a) => { const i = offsetsMv.indexOf(a.offset! as never); return { values: { rate: r3(info[i]!.drift), endV: r3(info[i]!.end) }, flags: info[i]!.extreme > rail - 2 ? ['clipped'] : [], plot: plotOf(runs[i]!) }; });
  const big = info[2]!;
  return [
    step('integrator', {}, { values: { rampRate: r3(vPk / (rIn * cFarads)), triPeak: r3(peak0), triTrough: r3(trough0) }, params: { rIn, cFarads, vPk }, plot: plot1, quantities: ['voltage', 'current', 'time'] }),
    step('drift', { mv: offsetsMv[2]!, rate: r3(Math.abs(big.drift)) }, { formula: true, values: { rate0: r3(info[0]!.drift), rate1: r3(info[1]!.drift), rate2: r3(big.drift), end0: r3(info[0]!.end), end1: r3(info[1]!.end), end2: r3(big.end) }, params: { rIn, cFarads }, demo: d, quantities: ['voltage', 'time'] }),
  ];
}

export const CH6: CardSpec[] = [
  { id: 'c6.opamp', build: opamp }, { id: 'c6.feedback', build: feedback }, { id: 'c6.noninv', build: noninv }, { id: 'c6.db', build: db }, { id: 'c6.gbw', build: gbw },
  { id: 'c6.slew', build: slew }, { id: 'c6.ntc', build: ntc }, { id: 'c6.comparator', build: comparator }, { id: 'c6.integrator', build: integrator },
];
