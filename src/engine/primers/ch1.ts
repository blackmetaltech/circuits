// Chapter 1 "First Light" concept cards (docs/PRIMERS.md section 3, chapter 1). Every number is the solver's, the LED's catalogue model, or the resistor's thermal
// data. The demo source is a pack of 1.2 V rechargeable cells (an ideal source), as on every chapter 1 card.
import { ckt, dense, demo, getDef, op, r3, r4, step, axis, mark } from './lib';
import type { CardSpec, PrimerPlot } from './types';

/** The demo values of chapter 1 (none equals a job's own value: asserted in primers.test.ts). */
export const DEMO1 = {
  cellV: 1.2, packV: 4.8, tiredV: 4.4, cells: [1, 2, 3, 4],
  rLoop: 750, rPair: [360, 1500], rPick: [360, 750, 1500], ledPick: [160, 360, 750], ledV: { min: 1.6, max: 2.2, step: 0.01 }, ledCurrentMa: [1, 2, 4, 8, 13, 18, 22, 27],
  series: { r: 91 }, parallel: { r: 360 }, tired: { oneLed: 750, twoLeds: 91 },
  shareTop: [160, 360, 750, 1500], shareBottom: 750,
  heat: { r: 130, picks: [360, 130, 62], ratedW: 0.25, airC: 25, bodies: ['0.25W', '0.5W', '1W'] },
  inside: { emf: 4.8, r: 1.6, loads: [9.1, 3.9, 2.4, 1.6, 1.2], plotLoads: [0.5, 0.75, 1.2, 1.6, 2.4, 3.9, 5.1, 7.5, 10] },
  node: { a: 3.7, b: 1.2, net: { vs: 4.8, r1: 160, r2: 360, r3: 750 } },
  charging: { cellV: 1.2, r: 16, supply: [0.6, 1.2, 1.8, 2.4] },
} as const;

const mA = (a: number): number => a * 1000;
/** Pack of `v` volts through resistor `r` (ohms): the current, mA. */
const loopMa = (v: number, r: number): number => { const o = op(ckt([], [['V', 'v1', 'p', '0', { v }], ['R', 'r1', 'p', '0', { r }]])); return mA(o.v('p') / r); };
/** A red LED on `v` volts (no resistor): its current, mA. */
const ledAt = (v: number): number => mA(-op(ckt([['d1', 'led-red-5mm', null, '5mm', { A: 'a', K: '0' }]], [['V', 'v1', 'a', '0', { v }]])).i('v1'));
/** The LED's voltage when `ma` flows through it (a current source into it). */
const ledVoltsAt = (ma: number): number => op(ckt([['d1', 'led-red-5mm', null, '5mm', { A: 'a', K: '0' }]], [['I', 'i1', '0', 'a', { i: ma / 1000 }]])).v('a');
/** The LED in series with `r` ohms on `v` volts: current mA and LED volts. */
function ledLoop(v: number, r: number, n = 1): { ma: number; vled: number } {
  const parts: [string, string, number | null, string, Record<string, string>][] = [];
  for (let k = 0; k < n; k++) parts.push([`d${k + 1}`, 'led-red-5mm', null, '5mm', { A: k === 0 ? 'm' : `x${k}`, K: k === n - 1 ? '0' : `x${k + 1}` }]);
  const o = op(ckt(parts, [['V', 'v1', 'p', '0', { v }], ['R', 'r1', 'p', 'm', { r }]]));
  return { ma: mA(o.i('r1')), vled: (o.v('m') - 0) / n };
}
const thermalOf = (variant: string): { thetaJA: number; ratedW: number } => { const v = getDef('res-cf')!.variants.find((x) => x.id === variant)!; return { thetaJA: v.thermal.thetaJA, ratedW: v.ratings.P! }; };

// ---------------------------------------------------------------- c1.loop
function loop() {
  const { packV: v, rLoop: r } = DEMO1, ma = loopMa(v, r);
  return [
    step('loop', {}, { params: { packV: v, cells: 4, rOhm: r }, quantities: ['current', 'voltage'] }),
    step('push', { v }, { values: { packV: v }, params: { packV: v }, quantities: ['voltage'] }),
    step('amps', { ma: r3(ma) }, { values: { ma: r3(ma) }, params: { packV: v, rOhm: r, ma: r3(ma) }, quantities: ['current'] }),
  ];
}

// ---------------------------------------------------------------- c1.ohm
function ohm() {
  const { packV: v, rPair: [ra, rb], cells, cellV, rLoop } = DEMO1, i1 = loopMa(v, ra), i3 = loopMa(v, rb);
  const ic = cells.map((n) => loopMa(n * cellV, rLoop));
  const cV = dense((x) => loopMa(x, rLoop), 0, Math.max(...cells) * cellV, { stops: cells.map((n) => n * cellV) });
  const plotV: PrimerPlot = { xLabel: axis('packV'), yLabel: axis('mA'), x: cV.x, y: cV.y, xQuantity: 'voltage', yQuantity: 'current' };
  const dV = demo('ohm_volts', [{ id: 'cells', unit: 'cells', quantity: 'voltage', options: [...cells], initial: 1 }], [{ id: 'volts', unit: 'V', quantity: 'voltage' }, { id: 'ma', unit: 'mA', quantity: 'current' }],
    (at) => { const volts = r3(at.cells! * cellV); return { values: { volts, ma: r3(loopMa(volts, rLoop)) } }; }, { plot: plotV });
  const rs = DEMO1.rPick, ir = rs.map((r) => loopMa(v, r));
  const cR = dense((r) => loopMa(v, r), Math.min(...rs) * 0.5, Math.max(...rs) * 1.2, { log: true, stops: rs });
  const plotR: PrimerPlot = { xLabel: axis('ohms'), yLabel: axis('mA'), x: cR.x, y: cR.y, xQuantity: 'resistance', yQuantity: 'current' };
  const dR = demo('ohm_law', [{ id: 'r', unit: 'Ω', quantity: 'resistance', options: [...rs], initial: rs[0] }], [{ id: 'volts', unit: 'V', quantity: 'voltage' }, { id: 'ma', unit: 'mA', quantity: 'current' }],
    (at) => ({ values: { volts: v, ma: r3(loopMa(v, at.r!)) } }), { plot: plotR });
  return [
    step('resistor', { v, r1: ra, i1: r3(i1), r3: rb / 1000, i3: r3(i3) }, { values: { v, r1: ra, i1: r3(i1), r3: rb, i3: r3(i3) }, params: { packV: v, rLeft: ra, rRight: rb }, quantities: ['resistance', 'current'] }),
    step('ohm_volts', { i1: r3(ic[0]!), i4: r3(ic[3]!) }, { values: { i1: r3(ic[0]!), i4: r3(ic[3]!) }, params: { rOhm: rLoop }, plot: plotV, demo: dV, quantities: ['voltage', 'current'] }),
    step('ohm_law', { i2: r3(ir[1]!), r2: rs[1]!, i3: r3(ir[2]!), r3: rs[2]! / 1000 }, { formula: true, values: { i2: r3(ir[1]!), i3: r3(ir[2]!) }, params: { packV: v, rLow: rs[0]!, rMid: rs[1]!, rHigh: rs[2]! }, plot: plotR, demo: dR, quantities: ['resistance', 'current'] }),
  ];
}

// ---------------------------------------------------------------- c1.led
function led() {
  const { ledCurrentMa: ma, ledV, packV: v } = DEMO1, vs = ma.map((i) => r4(ledVoltsAt(i))), imax = getDef('led-red-5mm')!.variants[0]!.ratings.IF! * 1000;
  const cL = dense((x) => ledAt(x), ledV.min, ledV.max, { n: 61, stops: vs });
  const plot: PrimerPlot = { xLabel: axis('ledV'), yLabel: axis('ledMa'), x: cL.x, y: cL.y, marks: [{ x: vs[0]!, y: ma[0]!, label: mark('low') }, { x: vs[vs.length - 1]!, y: ma[ma.length - 1]!, label: mark('high') }], xQuantity: 'voltage', yQuantity: 'current' };
  const dCurve = demo('led_curve', [{ id: 'volts', unit: 'V', quantity: 'voltage', ...ledV, initial: 1.8 }], [{ id: 'ma', unit: 'mA', quantity: 'current' }],
    (at) => { const i = ledAt(at.volts!); return { values: { ma: r3(i) }, flags: i > imax ? ['over_rating'] : [] }; }, { plot });
  const picks = DEMO1.ledPick, lp = picks.map((r) => ledLoop(v, r));
  const dLoop = demo('led_loop', [{ id: 'r', unit: 'Ω', quantity: 'resistance', options: [...picks], initial: picks[0] }],
    [{ id: 'vled', unit: 'V', quantity: 'voltage' }, { id: 'vres', unit: 'V', quantity: 'voltage' }, { id: 'ma', unit: 'mA', quantity: 'current' }],
    (at) => { const l = ledLoop(v, at.r!); return { values: { vled: r3(l.vled), vres: r3(v - l.vled), ma: r3(l.ma) } }; });
  return [
    step('led_way', {}, { quantities: ['current'] }),
    step('led_curve', { ilo: ma[0]!, ihi: ma[ma.length - 1]!, vlo: r3(vs[0]!), vhi: r3(vs[vs.length - 1]!), imax }, { values: { ilo: ma[0]!, ihi: ma[ma.length - 1]!, vlo: r3(vs[0]!), vhi: r3(vs[vs.length - 1]!), imax }, plot, demo: dCurve, quantities: ['voltage', 'current'] }),
    step('led_loop', { v, vled: r3(lp[1]!.vled), r1: picks[0]!, i1: r3(lp[0]!.ma), r3: picks[2]!, i3: r3(lp[2]!.ma) }, { formula: true, values: { vled: r3(lp[1]!.vled), i1: r3(lp[0]!.ma), i3: r3(lp[2]!.ma) }, params: { packV: v, rLow: picks[0]!, rMid: picks[1]!, rHigh: picks[2]! }, demo: dLoop, quantities: ['voltage', 'current'] }),
  ];
}

// ---------------------------------------------------------------- c1.row
function row() {
  const { packV: v } = DEMO1, rs = DEMO1.series.r, s = ledLoop(v, rs, 2), rp = DEMO1.parallel.r;
  const b = ledLoop(v, rp, 1), itot = 2 * b.ma;
  return [
    step('series', { i: r3(s.ma), vled: r3(s.vled) }, { values: { ma: r3(s.ma), vled: r3(s.vled) }, params: { packV: v, rOhm: rs, leds: 2 }, quantities: ['current', 'voltage'] }),
    step('parallel', { ib: r3(b.ma), itot: r3(itot) }, { values: { ibMa: r3(b.ma), itotMa: r3(itot) }, params: { packV: v, rOhm: rp, branches: 2 }, quantities: ['current', 'voltage'] }),
    step('rules', {}, { formula: true, quantities: ['voltage', 'current'] }),
  ];
}

// ---------------------------------------------------------------- c1.tired
function tired() {
  const { packV: vf, tiredV: vt, tired: t } = DEMO1;
  const one = [ledLoop(vf, t.oneLed).ma, ledLoop(vt, t.oneLed).ma], two = [ledLoop(vf, t.twoLeds, 2).ma, ledLoop(vt, t.twoLeds, 2).ma];
  const pct = (a: number[]): number => r3(((a[0]! - a[1]!) / a[0]!) * 100);
  const d = demo('margin', [{ id: 'leds', unit: 'LEDs', quantity: 'current', options: [1, 2], initial: 1 }],
    [{ id: 'fresh', unit: 'mA', quantity: 'current' }, { id: 'tired', unit: 'mA', quantity: 'current' }, { id: 'drop', unit: '%', quantity: 'current' }],
    (at) => { const a = at.leds === 1 ? one : two; return { values: { fresh: r3(a[0]!), tired: r3(a[1]!), drop: pct(a) } }; });
  return [
    step('tired', { vf, vt }, { values: { fresh: vf, tired: vt }, params: { freshV: vf, tiredV: vt, rOhm: t.oneLed }, quantities: ['voltage'] }),
    step('margin', { r1: t.oneLed, a1: r3(one[0]!), b1: r3(one[1]!), p1: pct(one), r2: t.twoLeds, a2: r3(two[0]!), b2: r3(two[1]!), p2: pct(two) },
      { values: { a1: r3(one[0]!), b1: r3(one[1]!), p1: pct(one), a2: r3(two[0]!), b2: r3(two[1]!), p2: pct(two) }, params: { r1: t.oneLed, r2: t.twoLeds }, demo: d, quantities: ['current'] }),
  ];
}

// ---------------------------------------------------------------- c1.share
function share() {
  const { packV: v, shareTop: tops, shareBottom: rb } = DEMO1;
  const solved = (rt: number): { i: number; vt: number; vb: number } => { const o = op(ckt([], [['V', 'v1', 'p', '0', { v }], ['R', 'rt', 'p', 'm', { r: rt }], ['R', 'rb', 'm', '0', { r: rb }]])); return { i: mA(o.i('rt')), vt: v - o.v('m'), vb: o.v('m') }; };
  const d = demo('share', [{ id: 'rTop', unit: 'Ω', quantity: 'resistance', options: [...tops], initial: tops[1] }],
    [{ id: 'ma', unit: 'mA', quantity: 'current' }, { id: 'vTop', unit: 'V', quantity: 'voltage' }, { id: 'vBottom', unit: 'V', quantity: 'voltage' }],
    (a) => { const s = solved(a.rTop!); return { values: { ma: r3(s.i), vTop: r3(s.vt), vBottom: r3(s.vb) } }; });
  const rt = tops[1]!, s = solved(rt), sum = rt + rb;
  return [
    step('share', { rb, rt, vb: r3(s.vb), v }, { values: { vb: r3(s.vb) }, params: { packV: v, rBottom: rb }, demo: d, quantities: ['voltage', 'resistance', 'current'] }),
    step('total', { rt, rb, rsum: sum, v, i: r3(s.i) }, { formula: true, values: { rsum: sum, ma: r3(s.i) }, params: { rTop: rt, rBottom: rb, rSum: sum, packV: v }, quantities: ['resistance', 'current'] }),
  ];
}

// ---------------------------------------------------------------- c1.power
function power() {
  const { packV: v, heat } = DEMO1, base = thermalOf('0.25W');
  const pOf = (r: number): number => { const o = op(ckt([], [['V', 'v1', 'p', '0', { v }], ['R', 'r1', 'p', '0', { r }]])); return o.v('p') * o.i('r1'); };
  const tOf = (p: number, variant = '0.25W'): number => heat.airC + p * thermalOf(variant).thetaJA;
  const p0 = pOf(heat.r), i0 = mA(v / heat.r);
  const ps = heat.picks.map(pOf), ts = ps.map((p) => r3(tOf(p)));
  const cT = dense((p) => tOf(p), 0, 0.4, { n: 41 });
  const plot: PrimerPlot = { xLabel: axis('watts'), yLabel: axis('degC'), x: cT.x, y: cT.y, marks: [{ x: base.ratedW, y: r3(tOf(base.ratedW)), label: mark('rating') }], xQuantity: 'power', yQuantity: 'temperature' };
  const d = demo('rating', [{ id: 'r', unit: 'Ω', quantity: 'resistance', options: [...heat.picks], initial: heat.picks[0] }], [{ id: 'watts', unit: 'W', quantity: 'power' }, { id: 'degC', unit: '°C', quantity: 'temperature' }],
    (at) => { const p = pOf(at.r!); return { values: { watts: r3(p), degC: r3(tOf(p)) }, flags: p > base.ratedW ? ['over_rating'] : [] }; }, { plot });
  const pHot = ps[2]!, bodies = heat.bodies.map((b) => ({ b, w: thermalOf(b).ratedW, t: r3(tOf(pHot, b)) }));
  return [
    step('watts', { v, i: r3(i0), p: r3(p0) }, { values: { volts: v, ma: r3(i0), watts: r3(p0) }, params: { rOhm: heat.r, packV: v }, quantities: ['voltage', 'current', 'power', 'temperature'] }),
    step('rating', { pr: base.ratedW, p1: r3(ps[0]!), t1: ts[0]!, p3: r3(ps[2]!), t3: ts[2]! }, { values: { ratedW: base.ratedW, p1: r3(ps[0]!), t1: ts[0]!, p3: r3(ps[2]!), t3: ts[2]! }, params: { ratedW: base.ratedW, thetaJA: base.thetaJA, airC: heat.airC }, plot, demo: d, quantities: ['power', 'temperature'] }),
    step('share_heat', { p: r3(pHot), pa: bodies[0]!.w, ta: bodies[0]!.t, pb: bodies[1]!.w, tb: bodies[1]!.t, pc: bodies[2]!.w, tc: bodies[2]!.t },
      { formula: true, values: { watts: r3(pHot), ta: bodies[0]!.t, tb: bodies[1]!.t, tc: bodies[2]!.t }, params: { ratedA: bodies[0]!.w, ratedB: bodies[1]!.w, ratedC: bodies[2]!.w }, quantities: ['power', 'temperature'] }),
  ];
}

// ---------------------------------------------------------------- c1.inside
function inside() {
  const { emf, r, loads, plotLoads } = DEMO1.inside;
  const at = (rl: number): { v: number; i: number; lost: number; p: number } => {
    const o = op(ckt([], [['V', 'e1', 'e', '0', { v: emf }], ['R', 'ri', 'e', 't', { r }], ['R', 'rl', 't', '0', { r: rl }]]));
    const i = o.i('rl'), v = o.v('t'); return { v, i, lost: emf - v, p: v * i };
  };
  const pts = loads.map(at), sorted = [...pts].sort((a, b) => a.i - b.i);
  const sagV = (i: number): number => op(ckt([], [['V', 'e1', 'e', '0', { v: emf }], ['R', 'ri', 'e', 't', { r }], ['I', 'il', 't', '0', { i }]])).v('t');
  const cS = dense(sagV, 0, Math.max(...sorted.map((p) => p.i)), { stops: sorted.map((p) => p.i) });
  const plot: PrimerPlot = { xLabel: axis('amps'), yLabel: axis('terminalV'), x: cS.x, y: cS.y, xQuantity: 'current', yQuantity: 'voltage' };
  const d = demo('sag', [{ id: 'load', unit: 'Ω', quantity: 'resistance', options: [...loads], initial: loads[0] }],
    [{ id: 'amps', unit: 'A', quantity: 'current' }, { id: 'terminalV', unit: 'V', quantity: 'voltage' }, { id: 'lostV', unit: 'V', quantity: 'voltage' }],
    (a) => { const p = at(a.load!); return { values: { amps: r3(p.i), terminalV: r3(p.v), lostV: r3(p.lost) } }; }, { plot });
  const a = pts[0]!, b = pts[pts.length - 1]!, rIn = r3(b.lost / b.i);
  const ps = plotLoads.map((rl) => at(rl).p), pmax = Math.max(...ps);
  const cP = dense((rl) => at(rl).p, Math.min(...plotLoads) * 0.6, Math.max(...plotLoads) * 1.2, { log: true, stops: plotLoads });
  const plotP: PrimerPlot = { xLabel: axis('ohms'), yLabel: axis('watts'), x: cP.x, y: cP.y, marks: [{ x: plotLoads[ps.indexOf(pmax)]!, y: r4(pmax), label: mark('match') }], xQuantity: 'resistance', yQuantity: 'power' };
  return [
    step('emf', { emf }, { values: { emf }, params: { emf, rInside: r }, quantities: ['voltage'] }),
    step('sag', { v1: r3(a.v), i1: r3(a.i), v2: r3(b.v), i2: r3(b.i), r: rIn }, { values: { v1: r3(a.v), i1: r3(a.i), v2: r3(b.v), i2: r3(b.i), rInside: rIn }, params: { emf, rInside: r }, plot, demo: d, quantities: ['voltage', 'current', 'resistance'] }),
    step('max_power', { pmax: r3(pmax), r: rIn }, { formula: true, values: { pmax: r3(pmax), rInside: rIn }, params: { emf, rInside: r }, plot: plotP, quantities: ['power', 'resistance'] }),
  ];
}

// ---------------------------------------------------------------- c1.node
function node() {
  const { a, b } = DEMO1.node, c = a + b, n = DEMO1.node.net, cv = DEMO1.charging;
  const o = op(ckt([], [['V', 'v1', 'p', '0', { v: n.vs }], ['R', 'r1', 'p', 'a', { r: n.r1 }], ['R', 'r2', 'a', '0', { r: n.r2 }], ['R', 'r3', 'a', '0', { r: n.r3 }]]));
  const va = o.v('a'), iin = mA(o.i('r1')), io1 = mA(o.i('r2')), io2 = mA(o.i('r3'));
  const into = (vs: number): number => { const q = op(ckt([], [['V', 'vs', 's', '0', { v: vs }], ['R', 'r1', 's', 'c', { r: cv.r }], ['V', 'vc', 'c', '0', { v: cv.cellV }]])); return mA(q.i('r1')); };
  const d = demo('charging', [{ id: 'supply', unit: 'V', quantity: 'voltage', options: [...cv.supply], initial: cv.supply[0] }], [{ id: 'ma', unit: 'mA', quantity: 'current' }],
    (at) => { const i = into(at.supply!); return { values: { ma: r3(i) } }; });
  return [
    step('node', { a, b, c }, { values: { a, b, c }, params: { a, b, c }, quantities: ['current'] }),
    step('node_solve', { r1: n.r1, va: r3(va), iin: r3(iin), io1: r3(io1), io2: r3(io2) }, { values: { va: r3(va), iin: r3(iin), io1: r3(io1), io2: r3(io2) }, params: { packV: n.vs, r1: n.r1, r2: n.r2, r3: n.r3 }, quantities: ['voltage', 'current'] }),
    step('charging', { vc: cv.cellV }, { formula: true, values: { cellV: cv.cellV }, params: { cellV: cv.cellV, rOhm: cv.r }, demo: d, quantities: ['current', 'voltage'] }),
  ];
}

export const CH1: CardSpec[] = [
  { id: 'c1.loop', build: loop }, { id: 'c1.ohm', build: ohm }, { id: 'c1.led', build: led }, { id: 'c1.row', build: row }, { id: 'c1.tired', build: tired },
  { id: 'c1.share', build: share }, { id: 'c1.power', build: power }, { id: 'c1.inside', build: inside }, { id: 'c1.node', build: node },
];
