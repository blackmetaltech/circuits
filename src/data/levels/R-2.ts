// Ticket R-2 "CD Player" (chapter 9 "Repairs", docs/API-REPAIRS.md). A dropped portable CD player shows "no disc" and never spins. Its laser diode (fixture
// laser-cd: lases from Ith = 30 mA, 0.333 mW/mA above it, 5 mW at 45 mA; reads the disc from 40 to 50 mA) hangs from 5 V into a 2N3904 current sink:
// base on a divider (R1 5.1 kΩ from V5, R2 3.0 kΩ to GND), emitter through Re 15 Ω to GND. I = (Vb - Vbe) / Re, nearly whatever the laser drops.
// THE FAULT: the dropped board cracked the joint of Re's ground leg: the ground trace ends one pad short of the leg (wire from 19,15 instead of 20,15).
// No path to ground: no emitter current, no laser current. The bench fails on the laser current: 0 mA against 40 .. 50 mA.
// HAND CALCULATION (2N3904 catalogue: Is 6.734 fA, Bf 200 (src/data/parts/transistors.ts); checked against the solver in src/engine/repairs.test.ts):
//   healthy: Vth = 5 x 3.0 k / (5.1 k + 3.0 k) = 1.852 V, Rth = 5.1 k || 3.0 k = 1889 Ω; Ib = 45 mA / 201 = 0.224 mA; Vb = 1.852 - 0.224 mA x 1889 = 1.429 V;
//            Vbe = Vt ln(Ic / Is) = 0.02585 x ln(0.045 / 6.734e-15) = 0.763 V; Ve = 0.666 V; I = 0.666 / 15 = 44.4 mA.
//            With the Early effect (Vaf 74 V, Vce 2.42 V: beta = 200 x (1 + 2.42 / 74) = 206.5): Ib = 45.2 mA / 207.5 = 0.218 mA, Vb = 1.441 V,
//            Ve = 0.678 V, I = 45.2 mA (solver: base 1.440 V, emitter 0.678 V, 44.98 mA: inside 40 .. 50 mA with 5 mA each side). Laser 1.90 V, so Vce = 5 - 1.90 - 0.68 = 2.42 V: not saturated.
//   arrived: no emitter current, so no base current: the base sits at the unloaded divider, 1.852 V, and the emitter and the cracked leg follow it one weak
//            Vbe lower, 1.417 V (the meter's 10 MΩ is the only path). The trace a pad away reads 0 V.
//   find it: DC volts, black on GND: Re's bottom leg (20,15) reads 1.42 V; on the healthy board it is on the ground trace (0 V). The emitter 1.42 V against
//            0.678 V healthy, the base 1.85 V against 1.44 V. A voltage across a joint that should carry current means the joint is open.
//   fix: re-make the joint (the ground wire to 20,15). A new transistor does nothing; neither does any divider value.
import { eseries } from '../eseries';
import type { LevelDef } from './types';

const BOARD_WIRES = (cracked: boolean): [number, number][][] => [
  [[2, 2], [2, 3], [10, 3]], [[10, 7], [10, 9]], [[10, 7], [16, 7], [16, 11], [19, 11], [19, 10]], [[10, 13], [10, 14], [2, 14]], [[20, 10], [20, 11]],
  cracked ? [[19, 15], [2, 15], [2, 14]] : [[20, 15], [2, 15], [2, 14]],
  [[20, 8], [18, 8], [18, 10]],
];

export const LR_2: LevelDef = {
  id: 'R-2', chapter: 9, titleKey: 'ticket.R-2.title', briefKey: 'ticket.R-2.brief', customer: 'cdplayer', teaches: ['current-source', 'laser-threshold', 'cracked-joint', 'voltage-across-a-joint'],
  board: { w: 24, h: 16, connectors: [{ id: 'V5', pad: [2, 2], role: 'rail' }, { id: 'GND', pad: [2, 14], role: 'ground' }] },
  fixed: [{ uid: 'f1', partId: 'laser-cd', value: null, variant: '780nm', x: 20, y: 2, rot: 1, flip: false, fixed: true }],
  fixedWires: [[[2, 2], [2, 1], [20, 1], [20, 2]]],
  fault: {
    parts: [
      { partId: 'res-cf', value: 5.1e3, variant: '0.25W', x: 10, y: 3, rot: 1, flip: false },
      { partId: 'res-cf', value: 3e3, variant: '0.25W', x: 10, y: 9, rot: 1, flip: false },
      { partId: '2n3904', value: null, variant: 'TO92', x: 18, y: 10, rot: 0, flip: false },
      { partId: 'res-cf', value: 15, variant: '0.25W', x: 20, y: 11, rot: 1, flip: false },
    ],
    wires: BOARD_WIRES(true), smoked: [],
  },
  supplies: [{ id: 'v5', kind: 'bench', plus: 'V5', minus: 'GND', fixed: 5, battery: true }],
  instruments: { supply: { v: 5, ilim: 1 }, scope: { timePerDiv: 2e-3, voltsPerDiv: [1, 1] } },
  bin: [
    { partId: 'res-cf', values: eseries('E24', 10, 100e3), variants: ['0.25W'], max: 4 },
    { partId: '2n3904', max: 1 },
  ],
  constraints: { maxParts: 6 },
  bench: {
    h: 2e-5, settle: 0.002, window: 0.002, ic: 'zero', ambientC: 25,
    conditions: [{ id: 'disc' }],
    specs: [
      { kind: 'level', id: 'laser', probe: 'i(@laser-cd#1)', lo: 0.04, hi: 0.05 },
      { kind: 'rating', id: 'ratings' },
    ],
    names: { laser: 'ticket.R-2.spec.laser' },
  },
  live: { frameSim: 0.002, h: 2e-5, thermalSpeed: 6 },
  stars: { head: 'cost', par: { cost: 12, parts: 4, power: 1e9, area: 300 } },
  explain: 'repair',
  gadget: { kind: 'cd', probe: 'i(@laser-cd#1)', part: 'f1', lo: 0.04, hi: 0.05 },
  measureFirst: true,
  measureFirstKey: 'bench.measureFirst.repair',
  measureArrived: true,
  ref: {
    parts: [
      { partId: 'res-cf', value: 5.1e3, variant: '0.25W', x: 10, y: 3, rot: 1, flip: false },
      { partId: 'res-cf', value: 3e3, variant: '0.25W', x: 10, y: 9, rot: 1, flip: false },
      { partId: '2n3904', value: null, variant: 'TO92', x: 18, y: 10, rot: 0, flip: false },
      { partId: 'res-cf', value: 15, variant: '0.25W', x: 20, y: 11, rot: 1, flip: false },
    ],
    wires: BOARD_WIRES(false),
  },
  hints: {
    nudge: 'ticket.R-2.hint.nudge',
    equation: { key: 'ticket.R-2.hint.equation', vars: { r1: 5100, r2: 3000, vb: 1.44, ve: 0.678, re: 15, ima: 45 } },
  },
  onBoard: 'ticket.R-2.onboard',
  specShort: 'ticket.R-2.short',
  coach: [
    { id: 'power', key: 'coach.R-2.s1', anchor: { target: 'power' }, done: 'powered|benched' },
    { id: 'measure', key: 'coach.R-2.s2', anchor: { target: 'dmm' }, done: 'probed|benched', when: 'powered', optional: true },
    { id: 'fix', key: 'coach.R-2.s3', anchor: { target: 'part', partId: '2n3904', pin: 'E' }, done: 'passed', when: 'powered|benched' },
    { id: 'done', key: 'coach.R-2.s4', anchor: { target: 'chit' }, done: '!passed', when: 'passed' },
  ],
  scope: 'stretch',
  pay: { fee: 1400, perStar: 300 },
  after: ['R-1'],
  chit: { x: 0.5, y: 0.3 },
};
