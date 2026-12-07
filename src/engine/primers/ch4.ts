// Chapter 4 "Mains & Rectifiers" concept cards (docs/PRIMERS.md section 3, chapter 4). Every number is the solver's, a catalogue model's closed form, or the bench's thermal law.
import { LEVEL_DEFS } from '../../data/levels';
import { sine } from '../../sim/mna/waveforms';
import { axis, ckt, dense, demo, getDef, mark, op, r3, r4, sample, step, tran, type ElSpec, type PartSpec, series } from './lib';
import type { CardSpec, PrimerPlot } from './types';

/** The demo values of chapter 4 (none equals a job's own value: asserted in primers.test.ts). */
export const DEMO4 = {
  rms: { picks: [18, 36], rLoad: 160 },
  diodeMa: [1, 10, 100, 300, 1000], bridge: { vrms: 18, rLoad: 360 },
  winding: 1.5,
  reservoir: { vrms: 18, iLoadMa: 60, picks: [0, 680, 820, 2700] },
  zener: { rs: 360, inputs: [10.8, 14.4], loadsMa: [0, 9.1, 16], sweepMa: [0.1, 0.5, 1, 2, 5, 10, 20, 40, 60] },
  theta: { airC: 30, paths: [60, 30, 14], power: { min: 0.5, max: 4, step: 0.1, initial: 2.4 } },
  adj: { vin: 14.4, r1: 360, r2: [360, 750, 1600] },
} as const;

/** The bench's thermal law (steadyT in src/sim/thermal.ts): the chip sits at the air temperature plus power times thermal resistance. */
const steadyT = (ta: number, p: number, theta: number): number => ta + p * theta;
const mains = (): { vrms: number; f: number } => LEVEL_DEFS.find((d) => d.id === '4-1')!.supplies.find((s) => s.kind === 'mains') as { vrms: number; f: number };
const meanOver = (t: number[], y: number[], from: number): number => { let a = 0, t0 = 0, started = false; for (let i = 1; i < t.length; i++) if (t[i]! >= from) { if (!started) { t0 = t[i - 1]!; started = true; } a += 0.5 * (y[i]! + y[i - 1]!) * (t[i]! - t[i - 1]!); } return a / (t[t.length - 1]! - t0); };
const stride = (n: number, target: number): number => Math.max(1, Math.round(n / target));

/** A full-wave bridge of four 1N4007 on a floating sine of `vrms`, a winding resistance, an optional reservoir (cap-el, 35 V), an optional constant-current load and an optional resistor load. The last two cycles. */
function bridge(vrms: number, f: number, c: number | null, iLoad: number | null, cycles = 12, rLoad: number | null = null): { t: number[]; out: number[]; inp: number[]; mean: number; min: number; max: number } {
  const parts: PartSpec[] = [
    ['d1', '1n4007', null, 'DO41', { A: 'l', K: 'p' }], ['d2', '1n4007', null, 'DO41', { A: 'n', K: 'p' }],
    ['d3', '1n4007', null, 'DO41', { A: '0', K: 'l' }], ['d4', '1n4007', null, 'DO41', { A: '0', K: 'n' }],
  ];
  if (iLoad !== null) parts.push(['ld', 'load-cc', iLoad, 'cc', { '+': 'p', '-': '0' }]);
  if (c !== null) parts.push(['c1', 'cap-el', c, '35V', { '+': 'p', '-': '0' }]);
  const extra: ElSpec[] = rLoad === null ? [] : [['R', 'rl', 'p', '0', { r: rLoad }]];
  const amp = vrms * Math.SQRT2, T = 1 / f;
  const k = ckt(parts, [['V', 'vm', 's', 'n', { v: 0 }, sine(amp, f)], ['R', 'rw', 's', 'l', { r: DEMO4.winding }], ['R', 'riso', 'n', '0', { r: 1e8 }], ...extra]);
  const tStop = cycles * T, r = tran(k, { h: 2e-4, tStop, probes: ['v(p)', 'v(s,n)'] }), from = tStop - 2 * T;
  const t: number[] = [], out: number[] = [], inp: number[] = [];
  r.t.forEach((x, i) => { if (x >= from - 1e-12) { t.push(x - from); out.push(r.series['v(p)']![i]!); inp.push(r.series['v(s,n)']![i]!); } });
  return { t, out, inp, mean: meanOver(t, out, 0), min: Math.min(...out), max: Math.max(...out) };
}
const ms = (t: number[], s: number): number[] => t.filter((_, i) => i % s === 0).map((x) => r4(x * 1000));
const thin = (y: number[], s: number): number[] => y.filter((_, i) => i % s === 0).map(r4);

// ---------------------------------------------------------------- c4.ac
function ac() {
  const m = mains(), periodMs = 1000 / m.f, { picks, rLoad } = DEMO4.rms, T = 1 / m.f;
  const at = (vrms: number): { peak: number; p: number; steady: number } => {
    const k = ckt([], [['V', 'vs', 's', '0', { v: 0 }, sine(vrms * Math.SQRT2, m.f)], ['R', 'r1', 's', '0', { r: rLoad }]]);
    const r = tran(k, { h: T / 200, tStop: 4 * T, probes: ['v(s)'] }), from = 2 * T, t: number[] = [], v: number[] = [];
    r.t.forEach((x, i) => { if (x >= from - 1e-12) { t.push(x); v.push(r.series['v(s)']![i]!); } });
    const p = meanOver(t, v.map((x) => (x * x) / rLoad), 0);
    return { peak: Math.max(...v), p, steady: Math.sqrt(p * rLoad) };
  };
  const res = picks.map(at);
  const d = demo('rms', [{ id: 'vrms', unit: 'V', quantity: 'voltage', options: [...picks], initial: picks[0] }],
    [{ id: 'vrms', unit: 'V', quantity: 'voltage' }, { id: 'peak', unit: 'V', quantity: 'voltage' }, { id: 'watts', unit: 'W', quantity: 'power' }, { id: 'steady', unit: 'V', quantity: 'voltage' }],
    (a) => { const x = res[picks.indexOf(a.vrms! as 18)]!; return { values: { vrms: a.vrms!, peak: r3(x.peak), watts: r3(x.p), steady: r3(x.steady) } }; });
  return [
    step('sine', { f: m.f, ms: periodMs }, { values: { mainsHz: m.f, periodMs }, params: { rLoad }, quantities: ['voltage', 'time'] }),
    step('rms', { vrms: picks[0]!, vpk: r3(res[0]!.peak) }, { values: { vrms: picks[0]!, peak: r3(res[0]!.peak), steady: r3(res[0]!.steady) }, params: { rOhm: rLoad }, demo: d, quantities: ['voltage', 'power'] }),
    step('transformer', {}, { formula: true, params: { turns: '10:1' }, quantities: ['voltage'] }),
  ];
}

// ---------------------------------------------------------------- c4.diode
function diode() {
  const ma = DEMO4.diodeMa, vs = ma.map((i) => r4(op(ckt([['d1', '1n4007', null, 'DO41', { A: 'a', K: '0' }]], [['I', 'i1', '0', 'a', { i: i / 1000 }]])).v('a')));
  const cD = sample((i) => [op(ckt([['d1', '1n4007', null, 'DO41', { A: 'a', K: '0' }]], [['I', 'i1', '0', 'a', { i: i / 1000 }]])).v('a'), i / 1000], Math.min(...ma), Math.max(...ma), { log: true, stops: ma });
  const plot: PrimerPlot = { xLabel: axis('diodeV'), yLabel: axis('amps'), x: cD.x, y: cD.y, logY: true, xQuantity: 'voltage', yQuantity: 'current' };
  const m = mains(), b = bridge(DEMO4.bridge.vrms, m.f, null, null, 6, DEMO4.bridge.rLoad), n = stride(b.t.length, 100);
  const inPeak = DEMO4.bridge.vrms * Math.SQRT2, outPeak = b.max;
  const plotB: PrimerPlot = { xLabel: axis('c4ms'), yLabel: axis('c4volts'), x: ms(b.t, n), y: thin(b.inp, n), label: series('c4input'), more: [{ label: mark('c4output'), quantity: 'voltage', y: thin(b.out, n) }], xQuantity: 'time', yQuantity: 'voltage' };
  return [
    step('diode_iv', { v1: vs[1]!, i1: ma[1]!, v2: vs[4]!, i2: ma[4]! / 1000 }, { values: { v10ma: vs[1]!, v1a: vs[4]!, v1ma: vs[0]! }, plot, quantities: ['voltage', 'current'] }),
    step('diode_bridge', { drops: r3(inPeak - outPeak) }, { values: { inputPeak: r3(inPeak), outputPeak: r3(outPeak), dropsTotal: r3(inPeak - outPeak) }, params: { rOhm: DEMO4.bridge.rLoad }, plot: plotB, quantities: ['voltage', 'current'] }),
  ];
}

// ---------------------------------------------------------------- c4.ripple
function ripple() {
  const m = mains(), { vrms, iLoadMa, picks } = DEMO4.reservoir, iL = iLoadMa / 1000;
  const runs = picks.map((c) => bridge(vrms, m.f, c === 0 ? null : c * 1e-6, iL));
  const rip = runs.map((r) => r.max - r.min), est = picks.map((c) => (c === 0 ? 0 : iL / (2 * m.f * c * 1e-6)));
  const d = demo('reservoir', [{ id: 'uf', unit: 'µF', quantity: 'charge', options: [...picks], initial: picks[1] }], [{ id: 'mean', unit: 'V', quantity: 'voltage' }, { id: 'ripple', unit: 'V', quantity: 'voltage' }],
    (a) => {
      const k = picks.indexOf(a.uf! as 0), r = runs[k]!, n = stride(r.t.length, 100);
      return { values: { mean: r3(r.mean), ripple: r3(rip[k]!) }, plot: { xLabel: axis('c4ms'), yLabel: axis('c4outV'), x: ms(r.t, n), y: thin(r.out, n), xQuantity: 'time', yQuantity: 'voltage' } };
    });
  // the no-load peak at nominal and at a tenth high: the capacitor sits at the very peak
  const nl = bridge(vrms, m.f, 330e-6, null, 4).max, nlHigh = bridge(vrms * 1.1, m.f, 330e-6, null, 4).max;
  return [
    step('reservoir', { ma: iLoadMa, c1: picks[1]!, r1: r3(rip[1]!), c3: picks[3]!, r3: r3(rip[3]!) },
      { values: { loadMa: iLoadMa, uf1: picks[1]!, ripple1: r3(rip[1]!), estimate1: r3(est[1]!), uf3: picks[3]!, ripple3: r3(rip[3]!), estimate3: r3(est[3]!), ripple2: r3(rip[2]!), estimate2: r3(est[2]!), mainsHz: m.f }, params: { vrms }, demo: d, quantities: ['voltage', 'charge'] }),
    step('rating_margin', { nl: r3(nl), nlh: r3(nlHigh) }, { formula: true, values: { noLoadPeak: r3(nl), noLoadPeakHigh: r3(nlHigh), tolerancePct: 10 }, quantities: ['voltage'] }),
  ];
}

// ---------------------------------------------------------------- c4.zener
const zenerCkt = (vin: number | null, ma: number | null, loadMa: number): ReturnType<typeof ckt> => {
  const parts: PartSpec[] = [['z1', '1n4733a', null, 'DO35', { A: '0', K: 'o' }]];
  if (loadMa > 0) parts.push(['ld', 'load-cc', loadMa / 1000, 'cc', { '+': 'o', '-': '0' }]);
  const els: ElSpec[] = [];
  if (vin !== null) { els.push(['V', 'vs', 's', '0', { v: vin }], ['R', 'rs', 's', 'o', { r: DEMO4.zener.rs }]); }
  if (ma !== null) els.push(['I', 'i1', '0', 'o', { i: ma / 1000 }]);
  return ckt(parts, els);
};
function zener() {
  const z = DEMO4.zener, sweep = z.sweepMa.map((i) => r4(op(zenerCkt(null, i, 0)).v('o')));
  const cZ = sample((i) => [op(zenerCkt(null, i, 0)).v('o'), i], Math.min(...z.sweepMa), Math.max(...z.sweepMa), { log: true, stops: z.sweepMa });
  const plot: PrimerPlot = { xLabel: axis('revV'), yLabel: axis('revMa'), x: cZ.x, y: cZ.y, xQuantity: 'voltage', yQuantity: 'current' };
  const feed = (vin: number, loadMa: number): { out: number; iR: number; iZ: number; pZ: number; pR: number } => {
    const o = op(zenerCkt(vin, null, loadMa)), out = o.v('o'), iR = ((vin - out) / z.rs) * 1000, iZ = -o.i('z1') * 1000;
    return { out, iR, iZ, pZ: (out * iZ) / 1000, pR: (iR / 1000) * (iR / 1000) * z.rs };
  };
  const limit = getDef('1n4733a')!.variants[0]!.ratings.Pd!;
  const d = demo('zener_feed', [{ id: 'vin', unit: 'V', quantity: 'voltage', options: [...z.inputs], initial: z.inputs[0] }, { id: 'load', unit: 'mA', quantity: 'current', options: [...z.loadsMa], initial: 0 }],
    [{ id: 'out', unit: 'V', quantity: 'voltage' }, { id: 'iR', unit: 'mA', quantity: 'current' }, { id: 'iZ', unit: 'mA', quantity: 'current' }, { id: 'pZ', unit: 'W', quantity: 'power' }, { id: 'pR', unit: 'W', quantity: 'power' }],
    (a) => { const x = feed(a.vin!, a.load!); return { values: { out: r3(x.out), iR: r3(x.iR), iZ: r3(x.iZ), pZ: r3(x.pZ), pR: r3(x.pR) }, flags: x.pZ > limit ? ['over_rating'] : [] }; });
  const busy = feed(z.inputs[0], z.loadsMa[2]), idle = feed(z.inputs[1], 0);
  return [
    step('zener_iv', { vz: r3(sweep[4]!), vz60: r3(sweep[sweep.length - 1]!) }, { values: { vzAt5ma: sweep[4]!, vzAt01ma: sweep[0]!, vzAt60ma: sweep[sweep.length - 1]! }, plot, quantities: ['voltage', 'current'] }),
    step('zener_feed', { rs: z.rs, vlow: z.inputs[0], iload: z.loadsMa[2]!, vsag: r3(busy.out), vhigh: z.inputs[1], iz: r3(idle.iZ), pz: r3(idle.pZ) },
      { values: { sagOut: r3(busy.out), idleIz: r3(idle.iZ), idlePz: r3(idle.pZ), idlePr: r3(idle.pR) }, params: { rOhm: z.rs }, demo: d, quantities: ['current', 'voltage', 'power'] }),
    step('worst_cases', {}, { formula: true, quantities: ['current', 'power'] }),
  ];
}

// ---------------------------------------------------------------- c4.regheat
function regheat() {
  const { airC, paths, power } = DEMO4.theta, tOf = (p: number, th: number): number => steadyT(airC, p, th);
  const grid: number[] = []; for (let p = power.min; p <= power.max + 1e-9; p += power.step) grid.push(Number(p.toFixed(2)));   // the demo's own grid: every setting a player can pick is a point
  const plot: PrimerPlot = { xLabel: axis('watts'), yLabel: axis('chipC'), x: grid, y: grid.map((p) => r3(tOf(p, paths[0]!))), label: mark('c4path', { th: paths[0]! }), more: paths.slice(1).map((th) => ({ label: mark('c4path', { th }), quantity: 'temperature' as const, y: grid.map((p) => r3(tOf(p, th))) })), xQuantity: 'power', yQuantity: 'temperature' };
  const d = demo('theta', [{ id: 'watts', unit: 'W', quantity: 'power', ...power }, { id: 'theta', unit: '°C/W', quantity: 'resistance', options: [...paths], initial: paths[0] }],
    [{ id: 'chipC', unit: '°C', quantity: 'temperature' }], (a) => ({ values: { chipC: r3(tOf(a.watts!, a.theta!)) } }), { plot });
  const p = 2.4, th = getDef('lm317')!.variants[0]!.thermal;
  return [
    step('linreg', {}, { quantities: ['voltage', 'current', 'temperature'] }),
    step('theta', { p, th1: paths[0]!, t1: r3(tOf(p, paths[0]!)), th3: paths[2]!, t3: r3(tOf(p, paths[2]!)) }, { values: { watts: p, t1: r3(tOf(p, paths[0]!)), t3: r3(tOf(p, paths[2]!)) }, params: { airC, thetaBare: paths[0]!, thetaSmall: paths[1]!, thetaLarge: paths[2]! }, plot, demo: d, quantities: ['power', 'temperature'] }),
    step('predrop', {}, { formula: true, values: { shutdownC: th.tMax }, quantities: ['temperature', 'power'] }),
  ];
}

// ---------------------------------------------------------------- c4.adj
function adj() {
  const { vin, r1, r2 } = DEMO4.adj, m = getDef('lm317')!.model;
  const out = (rb: number): number => op(ckt([['u1', 'lm317', null, 'TO220', { IN: 'in', OUT: 'o', ADJ: 'a' }]], [['V', 'vs', 'in', '0', { v: vin }], ['R', 'r1', 'o', 'a', { r: r1 }], ['R', 'r2', 'a', '0', { r: rb }]])).v('o');
  const vs = r2.map(out);
  const cA = dense(out, Math.min(...r2) * 0.6, Math.max(...r2) * 1.4, { log: true, stops: r2 });
  const plot: PrimerPlot = { xLabel: axis('c4r2'), yLabel: axis('c4outV'), x: cA.x, y: cA.y, xQuantity: 'resistance', yQuantity: 'voltage' };
  const d = demo('adj_set', [{ id: 'r2', unit: 'Ω', quantity: 'resistance', options: [...r2], initial: r2[0] }], [{ id: 'out', unit: 'V', quantity: 'voltage' }], (a) => ({ values: { out: r3(out(a.r2!)) } }), { plot });
  return [
    step('adj_reg', { vref: m.Vref! }, { values: { vref: m.Vref! }, params: { vref: m.Vref! }, quantities: ['voltage', 'current'] }),
    step('adj_set', { r1, ra: r2[0]!, va: r3(vs[0]!), rc: r2[2]!, vc: r3(vs[2]!) }, { values: { va: r3(vs[0]!), vb: r3(vs[1]!), vc: r3(vs[2]!) }, params: { vin, r1 }, plot, demo: d, quantities: ['voltage', 'resistance'] }),
    step('minload', {}, { formula: true, values: { minLoadMa: m.IminLoad! * 1000, iadjUa: m.Iadj! * 1e6 }, quantities: ['current'] }),
  ];
}

export const CH4: CardSpec[] = [
  { id: 'c4.ac', build: ac }, { id: 'c4.diode', build: diode }, { id: 'c4.ripple', build: ripple }, { id: 'c4.zener', build: zener }, { id: 'c4.regheat', build: regheat }, { id: 'c4.adj', build: adj },
];
