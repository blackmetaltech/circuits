// Chapter 5 "Switches & Gain" concept cards (docs/PRIMERS.md section 3, chapter 5). Every number is the solver's (catalogue models: 2N3904, 2N7000, 1N4148, 1N4007) or a closed form of the same model.
import type { PlacedPart } from '../../sim/board/types';
import { EXPANDERS, NetlistBuilder } from '../../sim/mna/netlist';
import { compileNetlist } from '../../sim/mna/compile';
import type { Circuit } from '../../sim/mna/types';
import { pwl, sine } from '../../sim/mna/waveforms';
import { measure, sliceWindow } from '../../sim/bench/measure';
import { axis, ckt, dense, demo, getDef, mark, op, r3, r4, sample, step, tran, type ElSpec, type PartSpec, series } from './lib';
import type { CardSpec, PrimerPlot } from './types';

/** The demo values of chapter 5 (none equals a job's own value: asserted in primers.test.ts). */
export const DEMO5 = {
  bjt: { vcc: 14.4, rLoad: 160, ctl: 4.1, rbPicks: [91000, 16000, 3900, 1600], rbPlot: [91000, 47000, 24000, 16000, 10000, 6200, 3900, 2400, 1600], pinV: 4.2, pinR: 40 },
  flyback: { v: 14.4, lH: 0.039, rCoil: 160, strayF: 120e-12, openAtS: 3e-6, tStopS: 20e-6 },
  fet: { vcc: 14.4, rLoad: 360, gate: { min: 0, max: 10, step: 0.1, initial: 0 }, vdsOn: 0.5 },
  dtl: { rail: 3.9, rPull: 16000, low: 0.25, high: 3.9, chain: 3 },
  bias: { vcc: 14.4, rc: 2700, rOne: 750000, r1: 36000, r2: 6200, re: 620, bf: [100, 200, 300] },
  gain: { sigV: 0.036, f: 400, picks: [0, 160, 620], cCouple: 10e-6, cBypass: 100e-6 },
  gm: { vce: 7.2, ic: [0.4, 1.8, 3.9] },
} as const;

/** A netlist like lib's ckt(), but with the current gain Bf of every transistor set (the datasheet range, as 5-4's bench conditions do). */
function cktBf(parts: PartSpec[], els: ElSpec[], bf: number): Circuit {
  const b = new NetlistBuilder();
  for (const [uid, partId, value, variant, pins] of parts) {
    const def = getDef(partId)!, ex = EXPANDERS[def.kind]!, nodes = def.pins.map((p) => b.node(pins[p] ?? '0'));
    for (const el of ex({ part: { uid, partId, value, variant, x: 0, y: 0, rot: 0, flip: false } as PlacedPart, def, nodes })) b.add(el.kind === 'Q' ? { ...el, p: { ...el.p, bf } } : el);
  }
  for (const [kind, id, a, c, p, wave] of els) b.add({ id, kind, owner: '', nodes: [b.node(a), b.node(c)], p, ...(wave ? { wave } : {}) });
  const r = compileNetlist(b.build());
  if (!r.ok) throw new Error('primers: netlist does not compile');
  return r.circuit;
}
const mA = (a: number): number => a * 1000;
const stride = (n: number, target: number): number => Math.max(1, Math.round(n / target));
const Q3904 = (c: string, b: string, e: string): PartSpec => ['q1', '2n3904', null, 'TO92', { C: c, B: b, E: e }];

// ---------------------------------------------------------------- c5.bjt
function bjt() {
  const { vcc, rLoad, ctl, rbPicks, rbPlot, pinV, pinR } = DEMO5.bjt, ptot = getDef('2n3904')!.variants[0]!.ratings.Ptot!;
  const at = (rb: number): { ib: number; ic: number; vce: number; p: number } => {
    const o = op(ckt([Q3904('c', 'b', '0')], [['V', 'vs', 'vcc', '0', { v: vcc }], ['R', 'rl', 'vcc', 'c', { r: rLoad }], ['V', 'vc', 'ctl', '0', { v: ctl }], ['R', 'rb', 'ctl', 'b', { r: rb }]]));
    const ic = mA(o.i('rl')), vce = o.v('c'); return { ib: mA(o.i('rb')), ic, vce, p: (vce * ic) / 1000 };
  };
  const pts = rbPlot.map(at);
  const cB = sample((rb) => { const q = at(rb); return [q.ib, q.vce]; }, Math.min(...rbPlot), Math.max(...rbPlot), { n: 36, log: true, stops: rbPlot });
  const plot: PrimerPlot = { xLabel: axis('baseMa'), yLabel: axis('vce'), x: cB.x, y: cB.y, xQuantity: 'current', yQuantity: 'voltage' };
  const d = demo('saturation', [{ id: 'rb', unit: 'Ω', quantity: 'resistance', options: [...rbPicks], initial: rbPicks[0] }],
    [{ id: 'ib', unit: 'mA', quantity: 'current' }, { id: 'ic', unit: 'mA', quantity: 'current' }, { id: 'vce', unit: 'V', quantity: 'voltage' }, { id: 'watts', unit: 'W', quantity: 'power' }],
    (a) => { const x = at(a.rb!); return { values: { ib: r4(x.ib), ic: r3(x.ic), vce: r3(x.vce), watts: r3(x.p) }, flags: x.p > ptot ? ['over_rating'] : x.vce < 0.3 ? ['saturated'] : [] }; }, { plot });
  const sat = at(rbPicks[2]!), half = at(rbPicks[1]!);
  return [
    step('npn', {}, { quantities: ['current'] }),
    step('saturation', { vsat: r3(sat.vce), rbOn: rbPicks[2]! / 1000, rbOff: rbPicks[0]! / 1000, vOff: r3(at(rbPicks[0]!).vce) }, { values: { vsat: r3(sat.vce), halfOnWatts: r3(half.p), satMa: r3(sat.ic) }, params: { vcc, rLoad, ctl }, plot, demo: d, quantities: ['current', 'voltage', 'power'] }),
    step('base_resistor', {}, { formula: true, params: { pinV, rPin: pinR }, quantities: ['voltage', 'current', 'resistance'] }),
  ];
}

// ---------------------------------------------------------------- c5.flyback
function flyback() {
  const f = DEMO5.flyback;
  const run = (withDiode: boolean): { t: number[]; v: number[]; peak: number } => {
    const parts: PartSpec[] = withDiode ? [['d1', '1n4007', null, 'DO41', { A: 'sw', K: 's' }]] : [];
    const k = ckt(parts, [['V', 'vs', 's', '0', { v: f.v }], ['R', 'rc', 's', 'm', { r: f.rCoil }], ['L', 'l1', 'm', 'sw', { l: f.lH }], ['C', 'cs', 'sw', '0', { c: f.strayF }],
      ['SWT', 'sw1', 'sw', '0', { ron: 0.05, roff: 1e9 }, pwl([[0, 1], [f.openAtS, 1], [f.openAtS + 1e-9, 0], [1, 0]])]]);
    const r = tran(k, { h: 2e-8, tStop: f.tStopS, probes: ['v(sw)'], ic: 'op' }), s = stride(r.t.length, 150);
    const v = r.series['v(sw)']!;
    return { t: r.t.filter((_, i) => i % s === 0).map((x) => r4(x * 1e6)), v: v.filter((_, i) => i % s === 0).map(r4), peak: Math.max(...v) };
  };
  const bare = run(false), clamped = run(true);
  const d = demo('kick', [{ id: 'diode', unit: 'diode', quantity: 'current', min: 0, max: 1, step: 1, initial: 0 }], [{ id: 'peak', unit: 'V', quantity: 'voltage' }],
    (a) => { const r = a.diode === 1 ? clamped : bare; return { values: { peak: r3(r.peak) }, plot: { xLabel: axis('us'), yLabel: axis('swV'), x: r.t, y: r.v, xQuantity: 'time', yQuantity: 'voltage' } }; });
  return [
    step('kick', { vpk: r3(bare.peak), v: f.v }, { values: { peakNoDiode: r3(bare.peak), peakWithDiode: r3(clamped.peak), supplyV: f.v }, params: { lMh: f.lH * 1000, rCoil: f.rCoil, strayPf: f.strayF * 1e12 }, demo: d, quantities: ['voltage', 'current', 'field'] }),
    step('flyback_loop', { vd: r3(clamped.peak - f.v) }, { formula: true, values: { clampedPeak: r3(clamped.peak) }, quantities: ['current', 'voltage', 'field'] }),
  ];
}

// ---------------------------------------------------------------- c5.mosfet
function mosfet() {
  const { vcc, rLoad, gate, vdsOn } = DEMO5.fet, pd = getDef('2n7000')!.variants[0]!.ratings.Pd!;
  const at = (vg: number): { ma: number; vds: number; p: number } => {
    const o = op(ckt([['m1', '2n7000', null, 'TO92', { S: '0', G: 'g', D: 'd' }]], [['V', 'vs', 'vcc', '0', { v: vcc }], ['R', 'rl', 'vcc', 'd', { r: rLoad }], ['V', 'vg', 'g', '0', { v: vg }]]));
    const i = o.i('rl'), vds = o.v('d'); return { ma: mA(i), vds, p: vds * i };
  };
  const grid: number[] = []; for (let k = 0; k <= Math.round((gate.max - gate.min) / gate.step); k++) grid.push(Number((gate.min + k * gate.step).toFixed(6)));
  const pts = grid.map(at);
  const vth = grid[pts.findIndex((p) => p.ma >= 1)]!, von = grid[pts.findIndex((p) => p.vds <= vdsOn)]!, vdsAt = pts[grid.indexOf(von)]!.vds;
  const plot: PrimerPlot = { xLabel: axis('gateV'), yLabel: axis('drainMa'), x: grid.filter((_, i) => i % 2 === 0), y: pts.filter((_, i) => i % 2 === 0).map((p) => r3(p.ma)), xQuantity: 'voltage', yQuantity: 'current' };
  const d = demo('fet_curve', [{ id: 'gate', unit: 'V', quantity: 'voltage', ...gate }], [{ id: 'ma', unit: 'mA', quantity: 'current' }, { id: 'vds', unit: 'V', quantity: 'voltage' }, { id: 'watts', unit: 'W', quantity: 'power' }],
    (a) => { const x = pts[grid.indexOf(a.gate!)]!; return { values: { ma: r3(x.ma), vds: r3(x.vds), watts: r4(x.p) }, flags: x.p > pd ? ['over_rating'] : [] }; }, { plot });
  const m = getDef('2n7000')!, tol = m.tolerance!.Vt as [number, number];
  return [
    step('fet', {}, { quantities: ['voltage', 'current'] }),
    step('fet_curve', { vth: r3(vth), von: r3(von), vds: r3(vdsAt) }, { values: { vthOn: r3(vth), vonFull: r3(von), vdsAtFull: r3(vdsAt) }, params: { vcc, rLoad }, plot, demo: d, quantities: ['voltage', 'current', 'power'] }),
    step('fet_range', { vmin: tol[0], vmax: tol[1] }, { formula: true, values: { vtMin: tol[0], vtTyp: m.model.Vt!, vtMax: tol[1] }, quantities: ['voltage'] }),
  ];
}

// ---------------------------------------------------------------- c5.logic
function logic() {
  return [
    step('truth', {}, { quantities: ['voltage'] }),
    step('levels_fanout', {}, { params: { branches: 3 }, quantities: ['voltage', 'current'] }),
  ];
}

// ---------------------------------------------------------------- c5.dtl
function dtl() {
  const { rail, rPull, low, high, chain } = DEMO5.dtl;
  const at = (a: number, b: number): number => op(ckt([['da', '1n4148', null, 'DO35', { A: 'p', K: 'a' }], ['db', '1n4148', null, 'DO35', { A: 'p', K: 'b' }]],
    [['V', 'vr', 'rail', '0', { v: rail }], ['R', 'rp', 'rail', 'p', { r: rPull }], ['V', 'va', 'a', '0', { v: a }], ['V', 'vb', 'b', '0', { v: b }]])).v('p');
  const d = demo('diode_and', [{ id: 'a', unit: 'V', quantity: 'voltage', options: [low, high], initial: low }, { id: 'b', unit: 'V', quantity: 'voltage', options: [low, high], initial: high }], [{ id: 'p', unit: 'V', quantity: 'voltage' }],
    (x) => ({ values: { p: r3(at(x.a!, x.b!)) } }));
  const vpOneLow = at(low, high), vpBoth = at(high, high), vpLow = at(low, low);
  const dropAt1ma = op(ckt([['d1', '1n4148', null, 'DO35', { A: 'a', K: '0' }]], [['I', 'i1', '0', 'a', { i: 1e-3 }]])).v('a');
  return [
    step('diode_and', { vp: r3(vpOneLow) }, { values: { vpOneLow: r3(vpOneLow), vpBothLow: r3(vpLow), vpBothHigh: r3(vpBoth) }, params: { rail, rPull }, demo: d, quantities: ['voltage'] }),
    step('transistor_not', {}, { params: { rail }, quantities: ['voltage', 'current'] }),
    step('drops_add', {}, { formula: true, values: { dropAt1ma: r3(dropAt1ma), chain }, quantities: ['voltage'] }),
  ];
}

// ---------------------------------------------------------------- c5.bias
function bias() {
  const b = DEMO5.bias;
  const one = (bf: number): { ma: number; vce: number } => { const o = op(cktBf([Q3904('c', 'b', '0')], [['V', 'vs', 'vcc', '0', { v: b.vcc }], ['R', 'rc', 'vcc', 'c', { r: b.rc }], ['R', 'rb', 'vcc', 'b', { r: b.rOne }]], bf)); return { ma: mA(o.i('rc')), vce: o.v('c') }; };
  const div = (bf: number): { ma: number; vce: number } => { const o = op(cktBf([Q3904('c', 'b', 'e')], [['V', 'vs', 'vcc', '0', { v: b.vcc }], ['R', 'rc', 'vcc', 'c', { r: b.rc }], ['R', 'r1', 'vcc', 'b', { r: b.r1 }], ['R', 'r2', 'b', '0', { r: b.r2 }], ['R', 're', 'e', '0', { r: b.re }]], bf)); return { ma: mA(o.i('rc')), vce: o.v('c') - o.v('e') }; };
  const A = b.bf.map(one), B = b.bf.map(div);
  const d = demo('stiff_divider', [{ id: 'bf', unit: 'gain', quantity: 'gain', min: 100, max: 300, step: 100, initial: 200 }], [{ id: 'oneResistor', unit: 'mA', quantity: 'current' }, { id: 'divider', unit: 'mA', quantity: 'current' }],
    (a) => { const k = b.bf.indexOf(a.bf! as 100); return { values: { oneResistor: r3(A[k]!.ma), divider: r3(B[k]!.ma) }, flags: A[k]!.vce < 0.3 ? ['saturated'] : [] }; });
  return [
    step('bias', {}, { quantities: ['voltage', 'current'] }),
    step('coupling', {}, { quantities: ['voltage'] }),
    step('stiff_divider', { a1: r3(A[0]!.ma), a2: r3(A[1]!.ma), a3: r3(A[2]!.ma), b1: r3(B[0]!.ma), b2: r3(B[1]!.ma), b3: r3(B[2]!.ma) },
      { formula: true, values: { a1: r3(A[0]!.ma), a2: r3(A[1]!.ma), a3: r3(A[2]!.ma), a3Vce: r3(A[2]!.vce), b1: r3(B[0]!.ma), b2: r3(B[1]!.ma), b3: r3(B[2]!.ma) }, params: { vcc: b.vcc, rc: b.rc, rOne: b.rOne, r1: b.r1, r2: b.r2, re: b.re }, demo: d, quantities: ['voltage', 'current', 'gain'] }),
  ];
}

// ---------------------------------------------------------------- c5.gain
/** The divider-biased stage of c5.bias with a 36 mV peak sine in through a coupling capacitor; the signal sees `pick` ohms under the emitter (0: the whole resistor is bypassed). */
function stage(pick: number): { t: number[]; out: number[]; inp: number[]; gain: number; thd: number; clipped: boolean; lo: number; hi: number } {
  const b = DEMO5.bias, g = DEMO5.gain, T = 1 / g.f, reBot = b.re - pick;
  const els: ElSpec[] = [['V', 'vs', 'vcc', '0', { v: b.vcc }], ['R', 'rc', 'vcc', 'c', { r: b.rc }], ['R', 'r1', 'vcc', 'b', { r: b.r1 }], ['R', 'r2', 'b', '0', { r: b.r2 }],
    ['V', 'vi', 'in', '0', { v: 0 }, sine(g.sigV, g.f)], ['C', 'cc', 'in', 'b', { c: g.cCouple }]];
  const e2 = pick > 0 ? (reBot > 0 ? 'e2' : '0') : 'e';
  if (pick > 0) els.push(['R', 'rt', 'e', e2, { r: pick }]);
  if (reBot > 0) els.push(['R', 'rbot', e2, '0', { r: reBot }], ['C', 'cb', e2, '0', { c: g.cBypass }]);
  const k = ckt([Q3904('c', 'b', 'e')], els), cycles = 10;
  const r = tran(k, { h: T / 100, tStop: cycles * T, probes: ['v(c)', 'v(in)'], ic: 'op' });
  const from = (cycles - 4) * T, w = sliceWindow(r.t, r.series['v(c)']!, from, cycles * T), mean = w.y.reduce((a, x) => a + x, 0) / w.y.length;
  const amp = (Math.max(...w.y) - Math.min(...w.y)) / 2, thd = measure('thd', { t: w.t, y: w.y.map((x) => x - mean) }, { periods: 4 });
  const t: number[] = [], out: number[] = [], inp: number[] = [];
  r.t.forEach((x, i) => { if (x >= (cycles - 3) * T - 1e-12) { t.push(x - (cycles - 3) * T); out.push(r.series['v(c)']![i]!); inp.push(r.series['v(in)']![i]!); } });
  return { t, out, inp, gain: amp / g.sigV, thd, clipped: Math.max(...w.y) > b.vcc - 0.15 || Math.min(...w.y) < 1.8, lo: Math.min(...w.y), hi: Math.max(...w.y) };
}
function gain() {
  const g = DEMO5.gain, runs = g.picks.map(stage), b = DEMO5.bias;
  const d = demo('re_gain', [{ id: 're', unit: 'Ω', quantity: 'resistance', options: [...g.picks], initial: g.picks[0] }], [{ id: 'gain', unit: '×', quantity: 'gain' }, { id: 'thd', unit: '%', quantity: 'gain' }],
    (a) => {
      const r = runs[g.picks.indexOf(a.re! as 0)]!, n = stride(r.t.length, 120);
      return { values: { gain: r3(r.gain), thd: r3(r.thd) }, flags: r.clipped ? ['clipped'] : [],
        plot: { xLabel: axis('c5ms'), yLabel: axis('c5outV'), x: r.t.filter((_, i) => i % n === 0).map((x) => r4(x * 1000)), y: r.out.filter((_, i) => i % n === 0).map(r4), label: series('c5output'), more: [{ label: mark('c5input'), quantity: 'voltage', ownScale: true, y: r.inp.filter((_, i) => i % n === 0).map((x) => r4(x)) }], xQuantity: 'time', yQuantity: 'voltage' } };
    });
  return [
    step('ce_stage', {}, { quantities: ['voltage', 'current', 'gain'] }),
    step('re_gain', { g1: r3(runs[1]!.gain), r1: g.picks[1]!, g2: r3(runs[2]!.gain), r2: g.picks[2]! }, { values: { gainBypassed: r3(runs[0]!.gain), thdBypassed: r3(runs[0]!.thd), lowBypassed: r3(runs[0]!.lo), highBypassed: r3(runs[0]!.hi), gain160: r3(runs[1]!.gain), thd160: r3(runs[1]!.thd), gain620: r3(runs[2]!.gain), thd620: r3(runs[2]!.thd) }, params: { vcc: b.vcc, rc: b.rc, sigMv: g.sigV * 1000, hz: g.f }, demo: d, quantities: ['gain', 'voltage'] }),
    step('input_r', {}, { formula: true, quantities: ['resistance', 'voltage'] }),
  ];
}

// ---------------------------------------------------------------- c5.gm
function gm() {
  const { vce, ic } = DEMO5.gm;
  const icAt = (vb: number): number => mA(op(ckt([Q3904('c', 'b', '0')], [['V', 'vc', 'c', '0', { v: vce }], ['V', 'vb', 'b', '0', { v: vb }]])).i('vc') * -1);
  const rest = (target: number): { vb: number; gm: number } => {
    let lo = 0.4, hi = 0.9; for (let i = 0; i < 40; i++) { const mid = (lo + hi) / 2; if (icAt(mid) > target) hi = mid; else lo = mid; }
    const vb = (lo + hi) / 2;
    return { vb, gm: (icAt(vb + 0.001) - icAt(vb)) / 0.001 };
  };
  const rs = ic.map((i) => ({ i, ...rest(i) }));
  const cG = dense((i) => rest(i).gm, Math.min(...ic) * 0.5, Math.max(...ic) * 1.5, { n: 33, log: true, stops: ic });
  const plot: PrimerPlot = { xLabel: axis('restMa'), yLabel: axis('gmMa'), x: cG.x, y: cG.y, xQuantity: 'current', yQuantity: 'gain' };
  const d = demo('gm', [{ id: 'ic', unit: 'mA', quantity: 'current', options: [...ic], initial: ic[0] }], [{ id: 'gm', unit: 'mA/V', quantity: 'gain' }, { id: 'vbe', unit: 'V', quantity: 'voltage' }],
    (a) => { const r = rs[ic.indexOf(a.ic! as 0.4)]!; return { values: { gm: r3(r.gm), vbe: r3(r.vb) } }; }, { plot });
  return [
    step('labels', {}, { quantities: ['current', 'voltage'] }),
    step('gm', { i1: ic[0]!, g1: r3(rs[0]!.gm), i3: ic[2]!, g3: r3(rs[2]!.gm) }, { formula: true, values: { gm1: r3(rs[0]!.gm), gm2: r3(rs[1]!.gm), gm3: r3(rs[2]!.gm), vbe1: r3(rs[0]!.vb), vbe3: r3(rs[2]!.vb) }, params: { vce }, plot, demo: d, quantities: ['current', 'voltage', 'gain'] }),
  ];
}

export const CH5: CardSpec[] = [
  { id: 'c5.bjt', build: bjt }, { id: 'c5.flyback', build: flyback }, { id: 'c5.mosfet', build: mosfet }, { id: 'c5.logic', build: logic }, { id: 'c5.dtl', build: dtl },
  { id: 'c5.bias', build: bias }, { id: 'c5.gain', build: gain }, { id: 'c5.gm', build: gm },
];
