// Chapter 3 "Charge" concept cards (docs/PRIMERS.md section 3, chapter 3). Capacitor fill, RC charging, the probe's load, logic thresholds and bounce, the RC filter,
// the coil's current, capacitor banks and stored energy. Every number is the solver's: transients (`tran`) of catalogue and ideal parts, or operating points.
import { INSTRUMENTS } from '../../data/parts';
import { ckt, dense, demo, op, r3, r4, step, axis, mark, tran, type ElSpec, series } from './lib';
import { log } from '@core/numerics/dmath';
import { pwl } from '../../sim/mna/waveforms';
import type { CardSpec, PrimerPlot } from './types';

/** The demo values of chapter 3 (none equals a job's own value: asserted in primers.test.ts). */
export const DEMO3 = {
  fill: { ma: 0.36, tEnd: 0.5, cs: [39, 62, 430] },                                           // uF; the educator's 33, 68, 330 uF equal values of 2-3, 5-4 and 3-2 (330 nF)
  rc: { vin: 4.8, cUf: 6.8, rs: [16000, 36000, 75000], tEnd: 2 },
  probe: { vin: 4.8, pairs: [36000, 3900000] },
  logic: { rail: 4.2, pullUp: 16000 },
  filter: { rail: 4.2, pullUp: 16000, cNf: 6.8, rs: [1600, 39000, 160000], closed: [[0.2, 0.35], [0.5, 0.62], [0.8, 0.88], [1.05, 1.12], [1.25, 1e9]] as [number, number][] },
  coil: { lMh: 39, rWinding: 160, finalMa: 30, supplies: [4.8, 9.6, 14.4], tEndMs: 1 },
  bank: { c1: 2.7, c2: 6.8, vin: 14.4, rSeries: 1000, tEnd: 0.05 },
  energy: { c: 6.8, volts: [0, 6, 12, 18, 24, 30, 36, 42, 48], share: { c1: 2.7, v1: 36, c2: 6.8, rs: [2.7, 16, 160] } },
} as const;

const mA = (a: number): number => a * 1000;
type E = ElSpec;
const lerp = (x: number[], y: number[], at: number): number => { let k = 1; while (k < x.length - 1 && x[k]! < at) k++; const t = (at - x[k - 1]!) / (x[k]! - x[k - 1]!); return y[k - 1]! + t * (y[k]! - y[k - 1]!); };
/** Every `n`-th sample (the first and last always), so a plot has a few hundred points. */
const thin = <T,>(a: T[], n: number): T[] => a.filter((_, i) => i % n === 0 || i === a.length - 1);

// ---------------------------------------------------------------- c3.cap
function cap() {
  const { ma, tEnd, cs } = DEMO3.fill;
  const run = (c: number) => { const r = tran(ckt([['c1', 'cap-ideal', c * 1e-6, 'ideal', { '1': 'a', '2': '0' }]], [['I', 'i1', '0', 'a', { i: ma / 1000 }]]), { h: 0.005, tStop: tEnd, probes: ['v(a)'] }); return r; };
  const runs = cs.map(run), end = runs.map((r) => r.series['v(a)']![r.t.length - 1]!);
  const d = demo('fill', [{ id: 'c', unit: 'µF', quantity: 'charge', options: [...cs], initial: cs[0] }], [{ id: 'vEnd', unit: 'V', quantity: 'voltage' }],
    (a) => { const k = cs.indexOf(a.c as never), r = runs[k]!; return { values: { vEnd: r3(end[k]!) }, plot: { xLabel: axis('c3s'), yLabel: axis('c3volts'), x: thin(r.t, 2).map(r4), y: thin(r.series['v(a)']!, 2).map(r4), xQuantity: 'time', yQuantity: 'voltage' } }; });
  return [
    step('plates', {}, { params: { packV: 4.8 }, quantities: ['charge', 'current', 'voltage'] }),
    step('fill', { t: tEnd, c1: cs[0], v1: r3(end[0]!), c3: cs[2], v3: r3(end[2]!) }, { values: { v1: r3(end[0]!), v3: r3(end[2]!), seconds: tEnd }, params: { ma }, demo: d, quantities: ['charge', 'voltage', 'time'] }),
    step('electrolytic', {}, { formula: true, params: { ratedV: 35 }, quantities: ['charge', 'voltage'] }),
  ];
}

// ---------------------------------------------------------------- c3.rc
const rcRun = (vin: number, r: number, cUf: number, tEnd: number, h: number) => tran(ckt([['c1', 'cap-ideal', cUf * 1e-6, 'ideal', { '1': 'o', '2': '0' }]], [['V', 'vs', 'p', '0', { v: vin }], ['R', 'r1', 'p', 'o', { r }]]), { h, tStop: tEnd, probes: ['v(o)'] });
function rc() {
  const { vin, cUf, rs, tEnd } = DEMO3.rc;
  const runs = rs.map((r) => rcRun(vin, r, cUf, tEnd, 4e-3)), tau = rs.map((r) => r * cUf * 1e-6);
  const vAtTau = tau.map((t, k) => lerp(runs[k]!.t, runs[k]!.series['v(o)']!, t));
  const d = demo('tau', [{ id: 'r', unit: 'Ω', quantity: 'resistance', options: [...rs], initial: rs[0] }], [{ id: 'tau', unit: 's', quantity: 'time' }, { id: 'vTau', unit: 'V', quantity: 'voltage' }],
    (a) => { const k = rs.indexOf(a.r as never), t = runs[k]!.t; return { values: { tau: r3(tau[k]!), vTau: r3(vAtTau[k]!) }, plot: { xLabel: axis('c3s'), yLabel: axis('c3volts'), x: thin(t, 8).map(r4), y: thin(runs[k]!.series['v(o)']!, 8).map(r4), marks: [{ x: r4(tau[k]!), y: r4(vAtTau[k]!), label: mark('c3tau') }], xQuantity: 'time', yQuantity: 'voltage' } }; });
  return [
    step('rc_curve', {}, { params: { vin, rOhm: rs[1], cUf }, quantities: ['voltage', 'current'] }),
    step('tau', { pct: r3((vAtTau[1]! / vin) * 100), v63: r3(vAtTau[1]!), v: vin }, { formula: true, values: { tau1: r3(tau[0]!), tau2: r3(tau[1]!), tau3: r3(tau[2]!), v63: r3(vAtTau[1]!), pct: r3((vAtTau[1]! / vin) * 100) }, params: { vin, cUf }, demo: d, quantities: ['time', 'voltage', 'resistance'] }),
  ];
}

// ---------------------------------------------------------------- c3.probe
function probe() {
  const { vin, pairs } = DEMO3.probe, rin = INSTRUMENTS.find((i) => i.id === 'inst-probe')!.model.rin!;
  const out = (r: number, on: boolean): number => { const els: E[] = [['V', 'vs', 'p', '0', { v: vin }], ['R', 'r1', 'p', 'o', { r }], ['R', 'r2', 'o', '0', { r }]]; if (on) els.push(['R', 'rp', 'o', '0', { r: rin }]); return op(ckt([], els)).v('o'); };
  const d = demo('probe_load', [{ id: 'r', unit: 'Ω', quantity: 'resistance', options: [...pairs], initial: pairs[0] }], [{ id: 'off', unit: 'V', quantity: 'voltage' }, { id: 'on', unit: 'V', quantity: 'voltage' }],
    (a) => ({ values: { off: r4(out(a.r!, false)), on: r4(out(a.r!, true)) } }));
  const [s0, s1, b0, b1] = [out(pairs[0], false), out(pairs[0], true), out(pairs[1], false), out(pairs[1], true)];
  return [
    step('probe', { rin: rin / 1e6 }, { values: { rinMohm: rin / 1e6 }, quantities: ['resistance'] }),
    step('probe_load', { rs: pairs[0] / 1000, rb: pairs[1] / 1e6, v0: r3(b0), v1: r3(b1) }, { values: { smallShift: r4(s0 - s1), bigOff: r3(b0), bigOn: r3(b1) }, params: { vin, rSmall: pairs[0], rBig: pairs[1] }, demo: d, quantities: ['voltage', 'resistance'] }),
  ];
}

// ---------------------------------------------------------------- c3.logic
function logic() {
  const { rail, pullUp } = DEMO3.logic;
  return [
    step('threshold', {}, { params: { rail, threshold: rail / 2 }, quantities: ['voltage'] }),
    step('pullup_bounce', {}, { params: { rail, pullUp }, quantities: ['voltage', 'time'] }),
  ];
}

// ---------------------------------------------------------------- c3.filter
/** A bouncing contact to GND with a pull-up from the rail, an R from the contact to OUT and a capacitor from OUT to GND. Returns OUT over the window. */
function debounceRun(r: number) {
  const f = DEMO3.filter, c = f.cNf * 1e-9, tau = r * c;
  const pts: [number, number][] = [[0, 0]]; for (const [a, b] of f.closed) { pts.push([a * 1e-3 - 1e-9, 0], [a * 1e-3, 1]); if (b < 1e8) pts.push([b * 1e-3 - 1e-9, 1], [b * 1e-3, 0]); }
  const tStop = Math.min(0.25, Math.max(4e-3, 6 * (r + f.pullUp) * c + 1.5e-3)), h = Math.min(2e-5, tStop / 2500);
  const circ = ckt([['c1', 'cap-ideal', c, 'ideal', { '1': 'o', '2': '0' }]], [['V', 'vr', 'rail', '0', { v: f.rail }], ['R', 'pu', 'rail', 'x', { r: f.pullUp }], ['R', 'r1', 'x', 'o', { r }], ['SWT', 'sw', 'x', '0', { ron: 10, roff: 1e9 }, pwl(pts)]]);   // the contact: a PWL closedness wave on the switch
  const t = tran(circ, { h, tStop, probes: ['v(o)'], ic: 'op' });
  return { t: t.t, v: t.series['v(o)']!, tau, tStop };
}
function filter() {
  const f = DEMO3.filter, half = f.rail / 2;
  const runs = f.rs.map(debounceRun);
  const stats = runs.map((r) => { let n = 0, first = -1; for (let i = 1; i < r.v.length; i++) if ((r.v[i - 1]! - half) * (r.v[i]! - half) < 0) { n++; if (first < 0) first = r.t[i]! * 1000; } return { n, first }; });
  const d = demo('debounce', [{ id: 'r', unit: 'Ω', quantity: 'resistance', options: [...f.rs], initial: f.rs[0] }], [{ id: 'crossings', unit: 'crossings', quantity: 'time' }, { id: 'first', unit: 'ms', quantity: 'time' }, { id: 'tau', unit: 'ms', quantity: 'time' }],
    (a) => { const k = f.rs.indexOf(a.r as never), r = runs[k]!; return { values: { crossings: stats[k]!.n, first: r3(stats[k]!.first), tau: r3(r.tau * 1000) }, plot: { xLabel: axis('c3ms'), yLabel: axis('c3volts'), x: thin(r.t, Math.ceil(r.t.length / 300)).map((x) => r4(x * 1000)), y: thin(r.v, Math.ceil(r.t.length / 300)).map(r4), marks: [{ x: 0, y: half, label: mark('c3threshold') }], xQuantity: 'time', yQuantity: 'voltage' } }; });
  return [
    step('debounce', {}, { values: { tau1: r3(runs[0]!.tau * 1000), tau2: r3(runs[1]!.tau * 1000), tau3: r3(runs[2]!.tau * 1000) }, params: { rail: f.rail, pullUp: f.pullUp, cNf: f.cNf, bounces: f.closed.length }, demo: d, quantities: ['voltage', 'time', 'resistance'] }),
    step('two_paths', {}, { formula: true, values: { halfway: r3(log(2)) }, params: { rail: f.rail, pullUp: f.pullUp }, quantities: ['current', 'time'] }),
  ];
}

// ---------------------------------------------------------------- c3.coil
function coil() {
  const k = DEMO3.coil, l = k.lMh * 1e-3, ifin = k.finalMa / 1000;
  const run = (v: number) => {
    const rTotal = v / ifin, rAdd = rTotal - k.rWinding, tau = l / rTotal;
    const tEnd = k.tEndMs / 1000, r = tran(ckt([], [['V', 'vs', 'p', '0', { v }], ['R', 'rs', 'p', 'm', { r: Math.max(rAdd, 1e-3) }], ['R', 'rw', 'm', 'n', { r: k.rWinding }], ['L', 'l1', 'n', '0', { l }]]), { h: 2e-6, tStop: tEnd, probes: ['i(l1)'] });
    const i = r.series['i(l1)']!.map(mA), end = mA(op(ckt([], [['V', 'vs', 'p', '0', { v }], ['R', 'rs', 'p', 'm', { r: Math.max(rAdd, 1e-3) }], ['R', 'rw', 'm', 'n', { r: k.rWinding }], ['L', 'l1', 'n', '0', { l }]])).i('l1'));   // the final current: the operating point (the coil is a wire at DC)
    return { v, rAdd, tau, t: r.t, i, end, iTau: lerp(r.t, i, tau), p: v * (end / 1000) };
  };
  const runs = k.supplies.map(run);
  const d = demo('rl_rise', [{ id: 'supply', unit: 'V', quantity: 'voltage', options: [...k.supplies], initial: k.supplies[0] }],
    [{ id: 'ifinal', unit: 'mA', quantity: 'current' }, { id: 'tau', unit: 'ms', quantity: 'time' }, { id: 'power', unit: 'W', quantity: 'power' }, { id: 'rAdd', unit: 'Ω', quantity: 'resistance' }],
    (a) => { const q = runs[k.supplies.indexOf(a.supply as never)]!; return { values: { ifinal: r3(q.end), tau: r3(q.tau * 1000), power: r3(q.p), rAdd: r3(q.rAdd) }, plot: { xLabel: axis('c3ms'), yLabel: axis('mA'), x: thin(q.t, 5).map((x) => r4(x * 1000)), y: thin(q.i, 5).map(r4), marks: [{ x: r4(q.tau * 1000), y: r4(q.iTau), label: mark('c3tau') }], xQuantity: 'time', yQuantity: 'current' } }; });
  return [
    step('relay', {}, { quantities: ['field', 'current'] }),
    step('rl_rise', { ifin: r3(runs[0]!.end), p1: r3(runs[0]!.p), p3: r3(runs[2]!.p) }, { formula: true, values: { ifinMa: r3(runs[0]!.end), tau1: r3(runs[0]!.tau * 1000), tau2: r3(runs[1]!.tau * 1000), tau3: r3(runs[2]!.tau * 1000), p1: r3(runs[0]!.p), p2: r3(runs[1]!.p), p3: r3(runs[2]!.p) }, params: { lMh: k.lMh, rWinding: k.rWinding }, demo: d, quantities: ['current', 'time', 'power', 'field'] }),
  ];
}

// ---------------------------------------------------------------- c3.bank
function bank() {
  const b = DEMO3.bank;
  const r = tran(ckt([['c1', 'cap-ideal', b.c1 * 1e-6, 'ideal', { '1': 'a', '2': 'm' }], ['c2', 'cap-ideal', b.c2 * 1e-6, 'ideal', { '1': 'm', '2': '0' }]], [['V', 'vs', 'p', '0', { v: b.vin }], ['R', 'rs', 'p', 'a', { r: b.rSeries }]]), { h: 1e-4, tStop: b.tEnd, probes: ['v(a,m)', 'v(m)'] });
  const v1 = r.series['v(a,m)']![r.t.length - 1]!, v2 = r.series['v(m)']![r.t.length - 1]!;
  return [
    step('cap_parallel', {}, { params: { c1: b.c1, c2: b.c2 }, quantities: ['charge', 'voltage'] }),
    step('cap_series', { v: b.vin, c1: b.c1, v1: r3(v1), c2: b.c2, v2: r3(v2) }, { values: { v1: r3(v1), v2: r3(v2) }, params: { c1: b.c1, c2: b.c2, vin: b.vin }, quantities: ['charge', 'voltage'] }),
    step('cap_rules', {}, { formula: true, quantities: ['charge', 'voltage'] }),
  ];
}

// ---------------------------------------------------------------- c3.energy
/** Energy stored in `c` uF charged to `v` volts through 1 kohm: the integral of v * i over the charge (the ledger of the transient), mJ. */
function storedMj(cUf: number, v: number): number {
  if (v === 0) return 0;
  const r = tran(ckt([['c1', 'cap-ideal', cUf * 1e-6, 'ideal', { '1': 'a', '2': '0' }]], [['V', 'vs', 'p', '0', { v }], ['R', 'rs', 'p', 'a', { r: 1000 }]]), { h: 1e-4, tStop: 0.06, probes: ['v(a)', 'i(c1)'] });
  let e = 0; for (let k = 1; k < r.t.length; k++) e += 0.5 * (r.series['v(a)']![k]! * r.series['i(c1)']![k]! + r.series['v(a)']![k - 1]! * r.series['i(c1)']![k - 1]!) * (r.t[k]! - r.t[k - 1]!);
  return e * 1000;
}
function energy() {
  const { c, volts, share } = DEMO3.energy, es = volts.map((v) => storedMj(c, v));
  const at = (v: number): number => es[volts.indexOf(v as never)]!;
  const cE = dense((v) => storedMj(c, v), 0, Math.max(...volts), { n: 33, stops: volts });
  const plot: PrimerPlot = { xLabel: axis('c3volts'), yLabel: axis('c3mJ'), x: cE.x, y: cE.y, xQuantity: 'voltage', yQuantity: 'power' };
  const run = (rs: number) => {
    const c1 = share.c1 * 1e-6, c2 = share.c2 * 1e-6, tau = rs * ((c1 * c2) / (c1 + c2)), tStop = 12 * tau;
    const circ = ckt([['c1', 'cap-ideal', c1, 'ideal', { '1': 'a', '2': '0' }], ['c2', 'cap-ideal', c2, 'ideal', { '1': 'b', '2': '0' }]], [['SWT', 'sw', 'a', 'b', { ron: rs, roff: 1e9 }, pwl([[0, 1], [1, 1]])]]);
    const r = tran(circ, { h: tau / 20, tStop, probes: ['v(a)', 'v(b)'], ic: { c1: share.v1 } as never });
    const va = r.series['v(a)']!, vb = r.series['v(b)']!, n = r.t.length - 1, vEnd = va[n]!;
    const eb = 0.5 * c1 * share.v1 * share.v1 * 1000, ea = 0.5 * (c1 + c2) * vEnd * vEnd * 1000;
    return { t: r.t, va, vb, vEnd, eb, ea, heat: eb - ea };
  };
  const runs = share.rs.map(run);
  const d = demo('share_charge', [{ id: 'r', unit: 'Ω', quantity: 'resistance', options: [...share.rs], initial: share.rs[0] }],
    [{ id: 'vShared', unit: 'V', quantity: 'voltage' }, { id: 'before', unit: 'mJ', quantity: 'power' }, { id: 'after', unit: 'mJ', quantity: 'power' }, { id: 'heat', unit: 'mJ', quantity: 'power' }],
    (a) => { const q = runs[share.rs.indexOf(a.r as never)]!, n = Math.ceil(q.t.length / 200); return { values: { vShared: r3(q.vEnd), before: r3(q.eb), after: r3(q.ea), heat: r3(q.heat) }, plot: { xLabel: axis('c3us'), yLabel: axis('c3volts'), x: thin(q.t, n).map((x) => r4(x * 1e6)), y: thin(q.va, n).map(r4), label: series('c3first'), more: [{ label: series('c3second'), quantity: 'voltage', y: thin(q.vb, n).map(r4) }], xQuantity: 'time', yQuantity: 'voltage' } }; });
  const q = runs[0]!;
  return [
    step('half_cv2', { c, e1: r3(at(18)), v1: 18, e2: r3(at(36)), v2: 36 }, { values: { uf: c, e1: r3(at(18)), e2: r3(at(36)) }, params: { cUf: c }, plot, quantities: ['power', 'voltage', 'charge'] }),
    step('share_charge', { eb: r3(q.eb), ea: r3(q.ea), eh: r3(q.heat) }, { formula: true, values: { shared: r3(q.vEnd), before: r3(q.eb), after: r3(q.ea), heat: r3(q.heat) }, params: { c1: share.c1, c2: share.c2, v1: share.v1 }, demo: d, quantities: ['charge', 'voltage', 'power'] }),
  ];
}

export const CH3: CardSpec[] = [
  { id: 'c3.cap', build: cap }, { id: 'c3.rc', build: rc }, { id: 'c3.probe', build: probe }, { id: 'c3.logic', build: logic }, { id: 'c3.filter', build: filter },
  { id: 'c3.coil', build: coil }, { id: 'c3.bank', build: bank }, { id: 'c3.energy', build: energy },
];
