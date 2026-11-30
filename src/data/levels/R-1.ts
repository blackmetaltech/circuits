// Ticket R-1 "Cassette Player" (chapter 9 "Repairs", docs/API-REPAIRS.md). An unbranded portable cassette player plays slow and low. Its capstan motor runs from
// an emitter follower: a 2N2222A whose base sits on a divider (R1 from the 6 V battery box, R2 to GND), so the motor gets the base voltage less one Vbe.
// The motor (fixture motor-capstan) turns at rpm = (V - I0 Ra) / ke = (V - 0.08 A x 12.5 Ω) / (2.0 V / 2400 rpm): 2400 rpm at 3.00 V, and draws a steady
// 80 mA (src/data/parts/repairs.ts). The customer's 47 µF decoupling capacitor sits across it (fixed; without it the solver does not converge on this follower
// into a constant-current load: see docs/API-REPAIRS.md, open issues).
// THE FAULT: R1, a carbon resistor marked 680 Ω, has drifted 30 % high (drift 1.3: it measures 884 Ω). The divider sags, and so does the motor.
// HAND CALCULATION (2N2222A catalogue: Is 1e-14 A, Bf 200; checked against the solver in src/engine/repairs.test.ts):
//   healthy: Vth = 6 x 1.3 k / (680 + 1.3 k) = 3.939 V, Rth = 680 || 1.3 k = 446.5 Ω; Ib = 80 mA / 201 = 0.398 mA; Vb = 3.939 - 0.398 mA x 446.5 Ω = 3.762 V;
//            Vbe = Vt ln(Ic / Is) = 0.02585 x ln(0.08 / 1e-14) = 0.768 V; Vmotor = 3.762 - 0.768 = 2.994 V (solver: base 3.767 V, motor 2.9997 V, 2400 rpm).
//   arrived: Vth = 6 x 1.3 k / (884 + 1.3 k) = 3.571 V, Rth = 884 || 1.3 k = 526.2 Ω; Vb = 3.571 - 0.398 mA x 526.2 = 3.362 V; Vmotor = 3.362 - 0.768 = 2.594 V
//            (solver: base 3.369 V, motor 2.602 V, (2.602 - 1.0) / ke = 1922 rpm, 80 % of speed). Spec 2.94 .. 3.06 V (+-3 %, 2328 .. 2472 rpm): fails by 0.34 V.
//   find it: DC volts, black on GND: the base reads 3.37 V (healthy 3.77 V), MOT 2.60 V (3.00 V). Ohms across R1 in circuit (power off, batteries out:
//            `battery: true`), red on the battery side: 884 Ω against 680 Ω healthy. The other paths from BATT to the base run through Q1's collector-base
//            junction (backwards for this polarity) or collector-emitter-motor-R2 (base below emitter: off), so R1 reads alone. Red on the base side would
//            forward-bias the collector-base junction at 0.88 V across 884 Ω and read lower: measure with red on the battery side, or lift a leg.
//   fix: a new 680 Ω (setValue on R1 fits a fresh part: the drift goes). A new transistor alone leaves MOT at 2.60 V. 680 Ω is not an end of the E24 bin.
import { eseries } from '../eseries';
import type { LevelDef } from './types';

export const LR_1: LevelDef = {
  id: 'R-1', chapter: 9, titleKey: 'ticket.R-1.title', briefKey: 'ticket.R-1.brief', customer: 'cassette', teaches: ['emitter-follower', 'divider-under-load', 'resistor-drift', 'dc-motor-speed', 'measure-before-replacing'],
  board: {
    w: 24, h: 16,
    connectors: [{ id: 'BATT', pad: [2, 2], role: 'rail' }, { id: 'MOT', pad: [22, 6], role: 'probe' }, { id: 'GND', pad: [2, 14], role: 'ground' }],
  },
  // the capstan motor is the customer's: soldered between MOT and GND
  fixed: [
    { uid: 'f1', partId: 'motor-capstan', value: null, variant: '3V', x: 22, y: 8, rot: 1, flip: false, fixed: true },
    { uid: 'f2', partId: 'cap-el', value: 47e-6, variant: '16V', x: 23, y: 9, rot: 1, flip: false, fixed: true },   // the motor's decoupling electrolytic, across its terminals
  ],
  fixedWires: [[[22, 6], [22, 8]], [[22, 14], [22, 15], [2, 15], [2, 14]], [[23, 9], [23, 8], [22, 8]], [[23, 11], [23, 14], [22, 14]]],
  fault: {
    parts: [
      { partId: 'res-cf', value: 680, variant: '0.25W', x: 8, y: 3, rot: 1, flip: false, drift: 1.3 },   // R1: marked 680 Ω, measures 884 Ω
      { partId: 'res-cf', value: 1.3e3, variant: '0.25W', x: 8, y: 9, rot: 1, flip: false },               // R2
      { partId: '2n2222a', value: null, variant: 'TO92', x: 14, y: 8, rot: 0, flip: false },               // Q1: E 14,8  B 15,8  C 16,8
    ],
    wires: [
      [[2, 2], [8, 2]], [[8, 2], [8, 3]], [[8, 2], [16, 2], [16, 8]], [[8, 7], [8, 9]], [[8, 7], [15, 7], [15, 8]], [[8, 13], [8, 14], [2, 14]], [[14, 8], [14, 10], [20, 10], [20, 8], [22, 8]],
    ],
    smoked: [],
  },
  supplies: [{ id: 'batt', kind: 'bench', plus: 'BATT', minus: 'GND', fixed: 6, battery: true }],
  instruments: { supply: { v: 6, ilim: 1 }, scope: { timePerDiv: 2e-3, voltsPerDiv: [1, 1] } },
  bin: [
    { partId: 'res-cf', values: eseries('E24', 100, 100e3), variants: ['0.25W'], max: 3 },
    { partId: '2n2222a', max: 1 },
  ],
  constraints: { maxParts: 5 },
  bench: {
    h: 2e-5, settle: 0.004, window: 0.002, ic: 'zero', ambientC: 25,
    conditions: [{ id: 'battery' }],
    specs: [
      { kind: 'level', id: 'speed', probe: 'v(mot)', lo: 2.94, hi: 3.06 },
      { kind: 'rating', id: 'ratings' },
    ],
    names: { speed: 'ticket.R-1.spec.speed' },
  },
  live: { frameSim: 0.002, h: 2e-5, thermalSpeed: 6 },
  stars: { head: 'cost', par: { cost: 12, parts: 3, power: 1e9, area: 300 } },
  explain: 'repair',
  gadget: { kind: 'tape', probe: 'v(mot)', part: 'f1', lo: 2328, hi: 2472 },
  measureFirst: true,
  measureFirstKey: 'bench.measureFirst.repair',
  measureArrived: true,
  ref: {
    parts: [
      { partId: 'res-cf', value: 680, variant: '0.25W', x: 8, y: 3, rot: 1, flip: false },
      { partId: 'res-cf', value: 1.3e3, variant: '0.25W', x: 8, y: 9, rot: 1, flip: false },
      { partId: '2n2222a', value: null, variant: 'TO92', x: 14, y: 8, rot: 0, flip: false },
    ],
    wires: [
      [[2, 2], [8, 2]], [[8, 2], [8, 3]], [[8, 2], [16, 2], [16, 8]], [[8, 7], [8, 9]], [[8, 7], [15, 7], [15, 8]], [[8, 13], [8, 14], [2, 14]], [[14, 8], [14, 10], [20, 10], [20, 8], [22, 8]],
    ],
  },
  hints: {
    nudge: 'ticket.R-1.hint.nudge',
    equation: { key: 'ticket.R-1.hint.equation', vars: { r1: 680, r2: 1300, vb: 3.76, vm: 3.0 } },
  },
  onBoard: 'ticket.R-1.onboard',
  specShort: 'ticket.R-1.short',
  coach: [
    { id: 'power', key: 'coach.R-1.s1', anchor: { target: 'power' }, done: 'powered|benched' },
    { id: 'motor', key: 'coach.R-1.s2', anchor: { target: 'dmm' }, done: 'probed|benched', when: 'powered', optional: true },
    { id: 'fix', key: 'coach.R-1.s3', anchor: { target: 'part', partId: '2n2222a', pin: 'B' }, done: 'passed', when: 'powered|benched' },
    { id: 'done', key: 'coach.R-1.s4', anchor: { target: 'chit' }, done: '!passed', when: 'passed' },
  ],
  scope: 'stretch',
  pay: { fee: 1200, perStar: 300 },
  after: ['5-1'],
  chit: { x: 0.2, y: 0.3 },
};
