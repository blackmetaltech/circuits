// Chapter 2 "Divide & Measure" concept cards (docs/PRIMERS.md section 3, chapter 2). Divider, loading, wire length, the metre bridge, the equivalent source and the
// potential gradient. Every number is the solver's (operating points of plain resistors and sources) or a closed form of the same model.
import { ckt, demo, op, r3, r4, step, axis, series } from './lib';
import type { CardSpec, PrimerPlot } from './types';

/** The demo values of chapter 2 (none equals a job's own value: asserted in primers.test.ts). */
export const DEMO2 = {
  vin: 4.8,
  divider: { rTop: 9100, rBottom: 3900, bottoms: [3900, 39000] },                       // the pair and the pair ten times bigger
  loading: { rA: 36000, rB: 3900, vin: 4.8, bottoms: [3900, 36000], loads: [0, 360000, 36000, 3900] },   // load 0 = none
  wire: { ohm: 6.2, cmMarks: [30, 60, 90], opm: 0.36 },
  bridge: { cellV: 1.2, wireOhm: 6.2, r: 16, x: 9.1, galvoOhm: 100, jockey: { min: 0, max: 100, step: 0.5, initial: 50 } },
  box: { vin: 4.8, rSeries: 3900, rAcross: 9100, rOut: 910, loads: [0, 36000, 3900, 360] },
  pot: { driverV: 2.4, rheostat: 2.7, wireOhm: 9.1, wireCm: 100, cellV: 1.2, cellR: 0.36, across: 3.9, galvoOhm: 100, jockey: { min: 0, max: 100, step: 0.5, initial: 50 } },
} as const;

const mA = (a: number): number => a * 1000;
/** Resistance seen from two nodes, from a 1 A test source: R = V / I. */
const rEquiv = (els: [string, string, string, string, Record<string, number>][]): number => op(ckt([], [...els, ['I', 'it', '0', 'n', { i: 1 }]])).v('n');

// ---------------------------------------------------------------- c2.divider
function divider() {
  const { vin } = DEMO2, { rTop, rBottom, bottoms } = DEMO2.divider, k = rTop / rBottom;
  const at = (rb: number): { out: number; ma: number; mw: number } => {
    const o = op(ckt([], [['V', 'vs', 'p', '0', { v: vin }], ['R', 'r1', 'p', 'o', { r: rb * k }], ['R', 'r2', 'o', '0', { r: rb }]]));
    const i = o.i('r1'); return { out: o.v('o'), ma: mA(i), mw: mA(vin * i) };
  };
  const small = at(bottoms[0]), big = at(bottoms[1]);
  const d = demo('divider_ratio', [{ id: 'rBottom', unit: 'Ω', quantity: 'resistance', options: [...bottoms], initial: bottoms[0] }],
    [{ id: 'out', unit: 'V', quantity: 'voltage' }, { id: 'ma', unit: 'mA', quantity: 'current' }, { id: 'mw', unit: 'mW', quantity: 'power' }],
    (a) => { const s = at(a.rBottom!); return { values: { out: r3(s.out), ma: r4(s.ma), mw: r3(s.mw) } }; });
  return [
    step('divider', {}, { params: { vin, rTop, rBottom }, quantities: ['voltage', 'resistance'] }),
    step('divider_ratio', { a: rTop / 1000, b: rBottom / 1000, a10: (rTop * 10) / 1000, b10: (rBottom * 10) / 1000, vout: r3(small.out) },
      { formula: true, values: { out: r3(small.out), maSmall: r4(small.ma), maBig: r4(big.ma) }, params: { vin, rTop, rBottom, rTopBig: rTop * 10, rBottomBig: rBottom * 10 }, demo: d, quantities: ['voltage', 'current', 'power'] }),
  ];
}

// ---------------------------------------------------------------- c2.loading
function loading() {
  const { rA, rB, vin, bottoms, loads } = DEMO2.loading, rp = rEquiv([['R', 'ra', 'n', '0', { r: rA }], ['R', 'rb', 'n', '0', { r: rB }]]);
  const out = (r: number, load: number): number => {
    const els: [string, string, string, string, Record<string, number>][] = [['V', 'vs', 'p', '0', { v: vin }], ['R', 'r1', 'p', 'o', { r }], ['R', 'r2', 'o', '0', { r }]];
    if (load > 0) els.push(['R', 'rl', 'o', '0', { r: load }]);
    return op(ckt([], els)).v('o');
  };
  const d = demo('loaded_divider', [{ id: 'load', unit: 'Ω', quantity: 'resistance', options: [...loads], initial: 0 }],
    [{ id: 'outBig', unit: 'V', quantity: 'voltage' }, { id: 'outSmall', unit: 'V', quantity: 'voltage' }],
    (a) => ({ values: { outBig: r3(out(bottoms[1], a.load!)), outSmall: r3(out(bottoms[0], a.load!)) } }));
  return [
    step('parallel_r', { ra: rA / 1000, rb: rB / 1000, rp: r3(rp / 1000) }, { values: { rpKohm: r3(rp / 1000) }, params: { rA, rB }, quantities: ['resistance', 'current'] }),
    step('loaded_divider', {}, { formula: true, params: { vin, rBig: bottoms[1], rSmall: bottoms[0] }, demo: d, quantities: ['voltage', 'resistance'] }),
  ];
}

// ---------------------------------------------------------------- c2.length
function length() {
  const { ohm, cmMarks, opm } = DEMO2.wire;
  const rAt = (cm: number): number => rEquiv([['R', 'rw', 'n', '0', { r: (ohm * cm) / 100 }]]);
  const rs = cmMarks.map(rAt);
  return [
    step('wire_length', {}, { values: { r30: r3(rs[0]!), r60: r3(rs[1]!), r90: r3(rs[2]!) }, params: { wireOhm: ohm, cm1: cmMarks[0], cm2: cmMarks[1], cm3: cmMarks[2] }, quantities: ['resistance', 'current'] }),
    step('per_metre', { opm }, { formula: true, values: { opm }, params: { opm }, quantities: ['resistance'] }),
  ];
}

// ---------------------------------------------------------------- c2.bridge
/** The metre bridge of the card: the cell across the wire, R and X in a row across it, the galvanometer from their junction to the jockey at `l` cm. Needle current, A (C to J). */
function needle(l: number): number {
  const { cellV, wireOhm, r, x, galvoOhm } = DEMO2.bridge, a = Math.max((wireOhm * l) / 100, 1e-3), b = Math.max(wireOhm - (wireOhm * l) / 100, 1e-3);
  const o = op(ckt([], [['V', 'e', 'a', '0', { v: cellV }], ['R', 'wa', 'a', 'j', { r: a }], ['R', 'wb', 'j', '0', { r: b }], ['R', 'r', 'a', 'c', { r }], ['R', 'x', 'c', '0', { r: x }], ['R', 'g', 'c', 'j', { r: galvoOhm }]]));
  return o.i('g');
}
/** Where the needle reads zero: bisection of the solver's needle current. */
function balance(f: (l: number) => number): number {
  let lo = 0.5, hi = 99.5; const s = Math.sign(f(lo));
  for (let k = 0; k < 40; k++) { const m = (lo + hi) / 2; if (Math.sign(f(m)) === s) lo = m; else hi = m; }
  return (lo + hi) / 2;
}
function bridge() {
  const { cellV, wireOhm, r, x, jockey } = DEMO2.bridge, l0 = balance(needle);
  const g = (i: number): number => i * 1e6;
  const d = demo('null', [{ id: 'l', unit: 'cm', quantity: 'time', ...jockey }], [{ id: 'needle', unit: 'µA', quantity: 'current' }], (a) => ({ values: { needle: r3(g(needle(a.l!))) } }));
  const plot: PrimerPlot = { xLabel: axis('cm'), yLabel: axis('microamps'), x: d.settings.map((s) => s.at.l!), y: d.settings.map((s) => s.values.needle!), xQuantity: 'time', yQuantity: 'current' };
  return [
    step('metre_bridge', {}, { params: { cellV, wireOhm, rKnown: r, rUnknown: x }, quantities: ['voltage', 'resistance', 'current'] }),
    step('null', { l: r3(l0) }, { values: { balanceCm: r3(l0) }, params: { cellV, wireOhm, rKnown: r, rUnknown: x }, plot, demo: d, quantities: ['current', 'time'] }),
    step('ratio', {}, { formula: true, params: { rKnown: r, rUnknown: x, balanceCm: r3(l0) }, quantities: ['resistance', 'time'] }),
  ];
}

// ---------------------------------------------------------------- c2.thevenin
function thevenin() {
  const b = DEMO2.box, ser = (extra: [string, string, string, string, Record<string, number>][]) => [['V', 'vs', 'p', '0', { v: b.vin }], ['R', 'r1', 'p', 'x', { r: b.rSeries }], ['R', 'r2', 'x', '0', { r: b.rAcross }], ['R', 'r3', 'x', 't', { r: b.rOut }], ...extra] as [string, string, string, string, Record<string, number>][];
  const vopen = op(ckt([], ser([]))).v('t'), ishort = op(ckt([], ser([['V', 'vm', 't', '0', { v: 0 }]]))).i('r3'), rth = vopen / ishort;
  const box = (load: number): number => op(ckt([], ser(load > 0 ? [['R', 'rl', 't', '0', { r: load }]] : []))).v('t');
  const copy = (load: number): number => op(ckt([], [['V', 'vc', 'p', '0', { v: vopen }], ['R', 'rt', 'p', 't', { r: rth }], ...(load > 0 ? [['R', 'rl', 't', '0', { r: load }] as [string, string, string, string, Record<string, number>]] : [])])).v('t');
  const d = demo('copy', [{ id: 'load', unit: 'Ω', quantity: 'resistance', options: [...b.loads], initial: 0 }], [{ id: 'box', unit: 'V', quantity: 'voltage' }, { id: 'copy', unit: 'V', quantity: 'voltage' }],
    (a) => ({ values: { box: r3(box(a.load!)), copy: r3(copy(a.load!)) } }));
  return [
    step('box', {}, { params: { vin: b.vin, rSeries: b.rSeries, rAcross: b.rAcross, rOut: b.rOut }, quantities: ['voltage', 'resistance'] }),
    step('open_short', {}, { values: { vopen: r3(vopen), ishortMa: r3(mA(ishort)) }, params: { vin: b.vin }, quantities: ['voltage', 'current'] }),
    step('copy', {}, { formula: true, values: { vopen: r3(vopen), rthKohm: r3(rth / 1000) }, params: { vopen: r3(vopen), rth: r3(rth) }, demo: d, quantities: ['voltage', 'resistance'] }),
  ];
}

// ---------------------------------------------------------------- c2.gradient
function gradient() {
  const p = DEMO2.pot, wireAt = (l: number): [number, number] => { const a = (p.wireOhm * l) / p.wireCm; return [Math.max(a, 1e-3), Math.max(p.wireOhm - a, 1e-3)]; };
  /** Needle current (A, cell minus side to jockey) with the cell open (`across` false) or with the resistor across it. */
  const run = (l: number, across: boolean) => {
    const [a, b] = wireAt(l);
    const els: [string, string, string, string, Record<string, number>][] = [['V', 'vd', 'd', '0', { v: p.driverV }], ['R', 'rh', 'd', 'a', { r: p.rheostat }], ['R', 'wa', 'a', 'j', { r: a }], ['R', 'wb', 'j', '0', { r: b }],
      ['V', 'ec', 'ie', 'm', { v: p.cellV }], ['R', 'ri', 'ie', 'a', { r: p.cellR }], ['R', 'g', 'm', 'j', { r: p.galvoOhm }]];
    if (across) els.push(['R', 'rx', 'a', 'm', { r: p.across }]);
    return op(ckt([], els));
  };
  const needle = (l: number, across: boolean): number => run(l, across).i('g');
  const l1 = balance((l) => needle(l, false)), l2 = balance((l) => needle(l, true));
  const k = (run(50, false).i('rh') * p.wireOhm) / p.wireCm;     // volts per cm
  const d = demo('pot_balance', [{ id: 'l', unit: 'cm', quantity: 'time', ...p.jockey }], [{ id: 'open', unit: 'µA', quantity: 'current' }, { id: 'loaded', unit: 'µA', quantity: 'current' }, { id: 'gradient', unit: 'V/cm', quantity: 'voltage' }],
    (a) => ({ values: { open: r3(needle(a.l!, false) * 1e6), loaded: r3(needle(a.l!, true) * 1e6), gradient: r3(k) } }));
  const plot: PrimerPlot = { xLabel: axis('cm'), yLabel: axis('microamps'), x: d.settings.map((s) => s.at.l!), y: d.settings.map((s) => s.values.open!), label: series('c2open'), more: [{ label: series('c2loaded'), quantity: 'current', y: d.settings.map((s) => s.values.loaded!) }], xQuantity: 'time', yQuantity: 'current' };
  return [
    step('gradient', {}, { values: { gradient: r4(k) }, params: { driverV: p.driverV, rheostat: p.rheostat, wireOhm: p.wireOhm }, quantities: ['voltage', 'resistance'] }),
    step('pot_balance', { l1: r3(l1), l2: r3(l2) }, { values: { gradient: r4(k), l1: r3(l1), l2: r3(l2) }, params: { driverV: p.driverV, rheostat: p.rheostat, wireOhm: p.wireOhm, cellV: p.cellV, cellR: p.cellR, across: p.across }, plot, demo: d, quantities: ['voltage', 'current', 'time'] }),
    step('pot_lengths', {}, { formula: true, values: { gradient: r4(k), l1: r3(l1), l2: r3(l2) }, quantities: ['voltage', 'time'] }),
  ];
}

export const CH2: CardSpec[] = [
  { id: 'c2.divider', build: divider }, { id: 'c2.loading', build: loading }, { id: 'c2.length', build: length }, { id: 'c2.bridge', build: bridge },
  { id: 'c2.thevenin', build: thevenin }, { id: 'c2.gradient', build: gradient },
];
