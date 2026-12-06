// Ticket R-7 "Pager" (chapter 9 "Repairs", docs/API-REPAIRS.md). An old pager on one 1.5 V cell: it does not beep when a message arrives. NEW CONCEPT (one line): a boost converter, energy stored in an inductor and a switch
// that needs base drive, read with the scope on the SW node (no earlier job has an inductor in the circuit, a switching waveform or a voltage higher than the supply). The chip and the beeper need about 3 V
// and the cell gives 1.5 V, so the pager makes its own supply: a 47 µH inductor L1 from the cell to the SW node, an NPN switch Q1 (2N2222A) from SW to GND, a Schottky diode D1 (1N5819) from SW to OUT and a 4.7 µF
// electrolytic C1 on OUT. A square wave on OSC (50 kHz, 25 % on, a 1.5 V logic level behind 100 ohm) drives Q1's base through Rb (220 ohm). While Q1 is on, the cell builds current in L1; when Q1 turns off the
// inductor keeps the current flowing, SW jumps up past the cell voltage, D1 passes the current on to OUT and C1 holds it between pulses. The chip and beeper driver hang on OUT as a 560 ohm load. The
// converter has no feedback here: its output sets itself where the power in equals the power out.
// THE FAULT: Rb, a carbon resistor marked 220 ohm, has gone open (drift 1e5: it measures 22 Mohm). No base current, Q1 never switches, L1 never charges: OUT sits at the cell voltage less D1's drop, 1.23 V.
// The chip needs 2.0 V or more.
// HAND CALCULATION (checked against the solver in src/engine/repairs-gadgets.test.ts):
//   switching: on-time t = 0.25 / 50 kHz = 5 µs; I = Vin t / L = 1.4 V x 5 µs / 47 µH = 149 mA at the end of the on-time (less the DCR drop); energy 1/2 L I^2 = 0.52 µJ a pulse x 50 kHz = 26 mW;
//         in discontinuous mode the output power is that times Vout / (Vout - Vin) (the cell keeps feeding the coil while it empties); into 560 ohm: Vout = sqrt(P R) = about 3.3 V (the solver: 3.31 V fresh; the tired 1.1 V
//         cell, where the drive falls with the cell too, still clears the 2.0 V floor).
//   arrived: no switching. OUT = 1.5 V - Vf (the Schottky at the 2 mA the load takes, about 0.27 V) = 1.23 V (0.84 V on a 1.1 V cell); SW flat at the cell voltage; the base draws 36 nA.
//   find it: scope on SW: flat against pulses of 3.7 V peak to peak; meter on OUT: 1.23 V against 3.30 V; the base resistor measures 22 Mohm.
//   fixes: Rb from 100 to 680 ohm passes. 1 kohm passes the fresh cell and fails only the tired one (OUT 1.82 V: the worst row); 4.7 kohm and 47 kohm barely switch the transistor. A new Q1, D1, L1 or C1 with
//         the same open resistor changes nothing.
//   no degenerate win: a jumper across Rb passes no current through it and fails the drive row (the base resistor is in the path and passes 0.05 to 10 mA on average); with it missing there is nothing to measure.
import { eseries } from '../eseries';
import type { LevelDef } from './types';

// E12 from 100 ohm to 1 Mohm, the 47 kohm first: the solvability harness tries only the first and the last bin value, and a 100 ohm first value is a genuine fix
const RB_VALUES = [47e3, ...eseries('E12', 100, 1e6).filter((v) => Math.abs(v - 47e3) > 1)];
const osc = (v: number): { target: string; key: string; value: number }[] => [{ target: 'osc', key: 'v', value: v }];
const cell = (v: number): { target: string; key: string; value: number }[] => [{ target: 'batt', key: 'v', value: v }];
const PARTS = (rb: { drift?: number }): LevelDef['ref']['parts'] => [
  { partId: 'res-cf', value: 220, variant: '0.25W', x: 9, y: 5, rot: 1, flip: false, ...rb },                  // Rb
  { partId: '2n2222a', value: null, variant: 'TO92', x: 8, y: 10, rot: 0, flip: false },                     // Q1: E 8,10  B 9,10  C 10,10
  { partId: 'ind-pwr', value: 47e-6, variant: '0.5A', x: 4, y: 2, rot: 0, flip: false },                    // L1
  { partId: '1n5819', value: null, variant: 'DO41', x: 10, y: 2, rot: 0, flip: false },                      // D1: A 10,2  K 14,2
  { partId: 'cap-el', value: 4.7e-6, variant: '10V', x: 17, y: 4, rot: 1, flip: false },                      // C1
];
const WIRES: [number, number][][] = [
  [[2, 2], [4, 2]], [[8, 2], [10, 2]], [[8, 2], [8, 4]], [[8, 4], [12, 4], [12, 10], [10, 10]],           // BATT, L1, SW, D1, Q1 collector
  [[9, 5], [2, 5], [2, 9]], [[9, 9], [9, 10]], [[9, 9], [7, 9]],                                           // OSC to Rb, Rb to the base, the BASE post
  [[8, 10], [8, 14]], [[2, 14], [8, 14]], [[8, 14], [17, 14]], [[17, 6], [17, 14]],                        // GND
  [[14, 2], [17, 2]], [[17, 2], [20, 2]], [[17, 2], [17, 4]],                                              // OUT: D1, C1
];

export const LR_7: LevelDef = {
  id: 'R-7', chapter: 9, titleKey: 'ticket.R-7.title', briefKey: 'ticket.R-7.brief', customer: 'pager', teaches: ['boost-converter', 'inductor-energy', 'switch-needs-drive', 'scope-on-the-switch-node', 'low-voltage-single-cell'],
  board: {
    w: 24, h: 16,
    connectors: [
      { id: 'BATT', pad: [2, 2], role: 'rail' }, { id: 'OSC', pad: [2, 9], role: 'source' }, { id: 'GND', pad: [2, 14], role: 'ground' },
      { id: 'SW', pad: [8, 4], role: 'probe' }, { id: 'BASE', pad: [7, 9], role: 'probe' }, { id: 'OUT', pad: [22, 2], role: 'probe' },
    ],
  },
  // the pager chip and beeper driver, as the load on OUT
  fixed: [{ uid: 'f1', partId: 'res-cf', value: 560, variant: '0.5W', x: 20, y: 4, rot: 1, flip: false, fixed: true }],
  fixedWires: [[[20, 2], [22, 2]], [[20, 2], [20, 4]], [[20, 8], [20, 14]], [[17, 14], [20, 14]]],
  fault: { parts: PARTS({ drift: 1e5 }), wires: WIRES, smoked: [] },
  supplies: [
    { id: 'batt', kind: 'bench', plus: 'BATT', minus: 'GND', fixed: 1.5, battery: true },
    { id: 'osc', kind: 'pin', plus: 'OSC', minus: 'GND', v: 1.5, rOut: 100, f: 50e3, duty: 0.25, pwm: 1 },
  ],
  instruments: { supply: { v: 1.5, ilim: 0.5 }, scope: { timePerDiv: 2e-5, voltsPerDiv: [1, 1] } },
  bin: [
    { partId: 'res-cf', values: RB_VALUES, variants: ['0.25W'], max: 1 },
    { partId: '2n2222a', max: 1 }, { partId: '1n5819', max: 1 },
    { partId: 'ind-pwr', values: [47e-6, 100e-6, 220e-6], variants: ['0.5A', '1.0A'], max: 1 },
    { partId: 'cap-el', values: [2.2e-6, 4.7e-6, 10e-6, 22e-6], variants: ['10V', '16V'], max: 1 },
  ],
  constraints: { maxParts: 5 },
  bench: {
    h: 1e-6, settle: 0.007, window: 0.0004, ic: 'op', ambientC: 25,
    conditions: [{ id: 'cell 1.5 V', set: [...cell(1.5), ...osc(1.5)] }, { id: 'tired cell 1.1 V', set: [...cell(1.1), ...osc(1.1)] }],
    specs: [
      { kind: 'metric', id: 'out', probe: 'v(out)', metric: 'mean', lo: 2.0, hi: 3.6 },
      { kind: 'metric', id: 'ripple', probe: 'v(out)', metric: 'vpp', lo: -1, hi: 0.4 },
      // the base resistor is on trial: it must be in the path and pass a base current (a jumper across it carries none; with it missing there is nothing to measure)
      { kind: 'metric', id: 'drive', probe: 'i(@res-cf#2)', metric: 'mean', lo: 5e-5, hi: 0.01 },
      { kind: 'rating', id: 'ratings' },
    ],
    names: { out: 'ticket.R-7.spec.out', ripple: 'ticket.R-7.spec.ripple', drive: 'ticket.R-7.spec.drive' },
  },
  live: { frameSim: 1e-3, h: 1e-6, thermalSpeed: 6 },
  selectors: [
    { id: 'cell', labelKey: 'ticket.R-7.sel.cell', initial: 0, options: [{ labelKey: 'ticket.R-7.sel.cell.fresh', set: [...cell(1.5), ...osc(1.5)] }, { labelKey: 'ticket.R-7.sel.cell.tired', set: [...cell(1.1), ...osc(1.1)] }] },
  ],
  stars: { head: 'cost', par: { cost: 3, parts: 1, power: 1e9, area: 300 } },
  explain: 'repair',
  gadget: { kind: 'pager', probe: 'v(out)', part: 'f1', lo: 2.0, hi: 3.6, level: 3 },
  measureFirst: true,
  measureFirstKey: 'bench.measureFirst.repair',
  measureArrived: true,
  ref: { parts: PARTS({}), wires: WIRES },
  hints: { nudge: 'ticket.R-7.hint.nudge', equation: { key: 'ticket.R-7.hint.equation', vars: { vin: 1.5, t: 6.8, l: 100, i: 95 } } },
  onBoard: 'ticket.R-7.onboard',
  specShort: 'ticket.R-7.short',
  coach: [
    { id: 'power', key: 'coach.R-7.s1', anchor: { target: 'power' }, done: 'powered|benched' },
    { id: 'scope', key: 'coach.R-7.s2', anchor: { target: 'scope' }, done: 'probed|benched', when: 'powered', optional: true },
    { id: 'fix', key: 'coach.R-7.s3', anchor: { target: 'part', partId: '2n2222a', pin: 'B' }, done: 'passed', when: 'powered|benched' },
    { id: 'done', key: 'coach.R-7.s4', anchor: { target: 'chit' }, done: '!passed', when: 'passed' },
  ],
  scope: 'stretch',
  pay: { fee: 1500, perStar: 300 },
  after: ['R-6'],
  gated: true,
  chit: { x: 0.8, y: 0.6 },
};
