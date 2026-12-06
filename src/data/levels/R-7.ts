// Ticket R-7 "Pager" (chapter 9 "Repairs", docs/API-REPAIRS.md). An old pager on one 1.5 V cell: it does not beep when a message arrives. NEW CONCEPT (one line): a boost converter, energy stored in an inductor and a switch
// that needs base drive, read with the scope on the SW node (no earlier job has an inductor in the circuit, a switching waveform or a voltage higher than the supply). The chip and the beeper need about 3 V
// and the cell gives 1.5 V, so the pager makes its own supply: a 47 µH inductor L1 from the cell to the SW node, an NPN switch Q1 (2N2222A) from SW to GND, a Schottky diode D1 (1N5819) from SW to OUT and a 4.7 µF
// output capacitor C1 on OUT (the catalogue's electrolytic stands in for it: its series resistance is not modelled, and at 50 kHz a part with a low one would be used). A square wave on OSC (50 kHz, 25 % on, a 1.5 V logic
// level behind 100 ohm) drives Q1's base through Rb (220 ohm). While Q1 is on, the cell builds current in L1; when Q1 turns off the inductor keeps the current flowing, SW jumps up past the cell voltage, D1 passes the current
// on to OUT and C1 holds it between pulses. The chip and beeper driver hang on OUT as a 560 ohm load. The converter has no feedback here: its output sets itself where the power in equals the power out.
// THE FAULT: Rb, a carbon resistor marked 220 ohm, has gone open (drift 1e5: it measures 22 Mohm). No base current, Q1 never switches, L1 never charges: OUT sits at the cell voltage less D1's drop, 1.23 V.
// The chip needs 2.0 V or more.
// HAND CALCULATION (the numbers of the solver are pinned in src/engine/repairs-gadgets.test.ts; the hand calculation gives the mechanism and the order of magnitude, and does not reproduce 3.31 V exactly):
//   switching, ideal: on-time t = 0.25 / 50 kHz = 5 µs; I = Vin t / L = 1.5 V x 5 µs / 47 µH = 160 mA at the end of the on-time; energy 1/2 L I^2 = 0.60 µJ a pulse x 50 kHz = 30 mW.
//         The coil is empty again before the next pulse (discontinuous mode), and the cell keeps feeding it while it empties, so the output power is that times Vout / (Vout - Vin). Into 560 ohm, Vout (Vout - Vin) = 30 mW x 560 ohm:
//         Vout = 4.9 V with no losses at all.
//   the solver gives 3.31 V because of the losses: the coil's own 0.8 ohm (a few % of the current), the switch's saturation voltage (0.05 V), the diode drop (about 0.35 V) and the time the switch takes to turn on and off:
//         the solver's peak coil current is 122 mA, not 160 mA. Put 122 mA in the same formula with the diode drop (Vout (Vout + 0.35 - 1.5) = 17.5 mW x 560 ohm) and it gives 3.8 V; the coil resistance and the switching losses take
//         the rest: the cell gives 31 mW on average and OUT takes 19.6 mW, 63 %. I did not split the remaining loss between the coil, the switch and the diode by hand.
//   tired cell 1.1 V: the drive falls with the cell too (the pin's high level is the cell voltage): the base gets (1.1 V - 0.7 V) / (Rb + 100 ohm) while the pin is high; the peak coil current is 87 mA and OUT 2.31 V with 220 ohm.
//   gain: the 2N2222A's gain is only known to lie between 100 and 300 (transistors.ts, unverified). The bench runs the tired cell at gain 100 (the lowest) as well, so a pass holds for every transistor in the window:
//         the base has to carry about a hundredth of the coil's peak current (1 mA or so) while the pin is high.
//   arrived: no switching. OUT = 1.5 V - Vf (the Schottky at the 2 mA the load takes, about 0.27 V) = 1.23 V (0.84 V on a 1.1 V cell); SW flat at the cell voltage; the base draws 36 nA on the fresh cell and 18 nA on the tired one.
//   find it: scope on SW: flat against pulses of 3.7 V peak to peak; meter on OUT: 1.23 V against 3.31 V; the base resistor measures 22 Mohm.
//   fixes: Rb from 100 to 330 ohm passes (330 ohm: OUT 2.13 V on the tired cell at gain 100, the worst row); 390 ohm and up fail that row (1.96 V). At the middle gain 680 ohm would pass and at gain 300 1 kohm would: a
//         value that passes only for a good transistor is not a fix, and the explainer says to size Rb for the lowest gain. 4.7 kohm and 47 kohm barely switch the transistor. A new Q1, D1, L1 or C1 with the same open
//         resistor changes nothing.
//   no degenerate win: a jumper across Rb passes no current through it and fails the drive row (the base resistor is in the path and passes 0.05 to 10 mA on average); with it missing there is nothing to measure.
import { eseries } from '../eseries';
import type { LevelDef } from './types';

// E12 from 100 ohm to 1 Mohm, ascending (100 ohm is a good fix: the solvability harness does not count a new value on the faulty part as a shortcut)
const RB_VALUES = eseries('E12', 100, 1e6);
const osc = (v: number): { target: string; key: string; value: number }[] => [{ target: 'osc', key: 'v', value: v }];
/** The transistor at the lowest (-1) or highest (1) gain of its window (the catalogue's tolerance range), as chapter 5 does. */
const gain = (k: number): { target: string; key: string; value: number }[] => [{ target: '*tol', key: 'Bf', value: k }];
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
    h: 1e-6, settle: 0.03, window: 0.0004, ic: 'op', ambientC: 25,
    // settle 30 ms: the output settles in a few times 560 ohm x C, up to 12 ms for the bin's 22 µF; the 7 ms it had before left the 10 and 22 µF unsettled (OUT 2.3 V against 3.31 V)
    conditions: [{ id: 'cell 1.5 V', set: [...cell(1.5), ...osc(1.5)] }, { id: 'tired cell 1.1 V, gain 100', set: [...cell(1.1), ...osc(1.1), ...gain(-1)] }],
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
  hints: { nudge: 'ticket.R-7.hint.nudge', equation: { key: 'ticket.R-7.hint.equation', vars: { vin: 1.5, t: 5, l: 47, i: 160 } } },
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
