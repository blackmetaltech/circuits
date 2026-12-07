// Ticket R-5 "Handheld Game" (chapter 9 "Repairs", docs/API-REPAIRS.md). A handheld game on two cells: the screen is fine and the game plays until the sound comes on, then the picture dims and the game restarts.
// NEW CONCEPT (one line): voltage drop and series resistance under load (chapter 2 has internal resistance of a source; here the loss is in a part of the supply path that only shows when the load is on: measure
// loaded and unloaded, and across each part in the path). The customer has already put in new cells. Supply path: the cells (3.0 V behind 2 x 0.146 ohm, fixture cells-aa) -> the positive battery spring
// (X1, fixture bat-spring) -> the VDD rail. On VDD: the game chip and screen (fixture load-cc, a steady 12 mA), a 150 µF decoupling electrolytic, and the beeper (an 8 ohm speaker and 15 ohm from VDD into a
// 2N2222A switch, base on 680 ohm from the sound pin: a 2 kHz square wave, 50 % duty). The chip resets when VDD falls under 2.4 V; the screen keeps its contrast while the average VDD holds 2.6 V or more.
// THE FAULT: the cells leaked and the crust on the positive spring raised its contact resistance to 200 x 0.05 ohm = 10 ohm (drift 200). With the sound off the whole set draws 12 mA and the contact drops
// 12 mA x 10 ohm = 0.12 V: the game plays. With the sound on the beeper adds about 0.1 A while its transistor is on (average about 55 mA more), and the drop grows to 0.6 V on average and more on the beeps:
// VDD dips under 2.4 V and the chip resets.
// HAND CALCULATION (checked against the solver in src/engine/repairs-gadgets.test.ts):
//   rule: V(VDD) = 3.0 V - I (0.292 + Rc): a series resistance drops I x R and whatever is downstream carries the loss. Sound on, average I = about 65 mA: 3.0 - 0.065 x 10.3 = 2.33 V (the solver: 2.34 V mean,
//         2.30 V lowest); healthy 3.0 - 0.065 x 0.34 = 2.98 V on fresh cells. The bench's worst row is the tired pair (0.8 ohm for the two cells, not each): 3.0 - 0.065 x 0.85 = 2.94 V mean (the solver: 2.94 V mean, 2.90 V lowest).
//   find it: DC volts across the spring (CELLS to VDD): with the sound off 0.124 V against 4 mV healthy; with the sound on 0.59 V against 4.4 mV. Measuring the rail alone (VDD to GND) says "low" and not where
//         the loss is: the loss is across the contact and across no other part.
//   wrong fixes: a bigger decoupling capacitor smooths the dips (the lowest VDD rises to within 30 mV of the average) but the average stays 2.34 V: both rows still fail, and the explainer says why.
//   no degenerate win: a second spring in parallel is refused by the bin (the corroded spring counts as the one spring the bin has); a jumper across the spring drops 0 V and fails the contact row (the contact is in the path and drops 0.5 mV to 100 mV); with the part missing there is nothing to measure.
//   fix: a new spring (swap the variant, or delete it and fit one from the box).
import type { LevelDef } from './types';

const snd = (v: number): { target: string; key: string; value: number }[] => [{ target: 'snd', key: 'v', value: v }];
const cells = (r: number): { target: string; key: string; value: number }[] => [{ target: 'f1', key: 'r', value: r }];
const EDIT_WIRES: [number, number][][] = [[[9, 2], [11, 2]], [[17, 2], [19, 2]]];

export const LR_5: LevelDef = {
  id: 'R-5', chapter: 9, titleKey: 'ticket.R-5.title', briefKey: 'ticket.R-5.brief', customer: 'handheld', teaches: ['voltage-drop-under-load', 'contact-resistance', 'measure-loaded-and-unloaded', 'brown-out', 'series-resistance-in-the-supply-path'],
  board: {
    w: 24, h: 16,
    connectors: [{ id: 'CELLS', pad: [2, 2], role: 'rail' }, { id: 'VDD', pad: [22, 2], role: 'probe' }, { id: 'SND', pad: [2, 9], role: 'source' }, { id: 'GND', pad: [2, 14], role: 'ground' }],
  },
  fixed: [
    { uid: 'f1', partId: 'cells-aa', value: null, variant: '2xAA', x: 3, y: 2, rot: 0, flip: false, fixed: true },
    { uid: 'f2', partId: 'load-cc', value: 0.012, variant: 'cc', x: 20, y: 4, rot: 1, flip: false, fixed: true },
    { uid: 'f3', partId: 'cap-el', value: 150e-6, variant: '10V', x: 22, y: 4, rot: 1, flip: false, fixed: true },
    { uid: 'f4', partId: 'speaker-8', value: null, variant: '8ohm', x: 18, y: 4, rot: 1, flip: false, fixed: true },
    { uid: 'f5', partId: 'res-cf', value: 15, variant: '0.5W', x: 12, y: 11, rot: 0, flip: false, fixed: true },
    { uid: 'f6', partId: '2n2222a', value: null, variant: 'TO92', x: 8, y: 13, rot: 0, flip: false, fixed: true },
    { uid: 'f7', partId: 'res-cf', value: 680, variant: '0.25W', x: 9, y: 8, rot: 1, flip: false, fixed: true },
  ],
  fixedWires: [
    [[2, 2], [3, 2]],
    [[19, 2], [20, 2]], [[20, 2], [22, 2]], [[20, 2], [20, 4]], [[22, 2], [22, 4]], [[19, 2], [19, 3], [18, 3], [18, 4]],
    [[18, 10], [18, 11], [16, 11]], [[12, 11], [10, 11], [10, 13]],
    [[9, 8], [2, 8], [2, 9]], [[9, 12], [9, 13]],
    [[2, 14], [8, 14]], [[8, 13], [8, 14]], [[8, 14], [20, 14]], [[20, 14], [22, 14]], [[20, 10], [20, 14]], [[22, 6], [22, 14]],
  ],
  fault: {
    parts: [{ partId: 'bat-spring', value: null, variant: 'steel', x: 11, y: 2, rot: 0, flip: false, drift: 200 }],
    wires: EDIT_WIRES, smoked: [],
  },
  supplies: [
    { id: 'batt', kind: 'bench', plus: 'CELLS', minus: 'GND', fixed: 3, battery: true },
    { id: 'snd', kind: 'pin', plus: 'SND', minus: 'GND', v: 3, rOut: 100, f: 2000, duty: 0.5, pwm: 1 },
  ],
  instruments: { supply: { v: 3, ilim: 1 }, scope: { timePerDiv: 5e-4, voltsPerDiv: [1, 1] } },   // VDD (2.3 to 3 V) must fit the screen: at 0.5 V/div it sat off the top, so the scope showed a flat edge
  bin: [
    { partId: 'bat-spring', variants: ['steel', 'gold'], max: 1 },
    { partId: 'cap-el', values: [150e-6, 470e-6, 1000e-6, 2200e-6], variants: ['10V', '16V'], max: 1 },
  ],
  constraints: { maxParts: 2 },
  bench: {
    h: 1e-5, settle: 0.05, window: 0.02, ic: 'op', ambientC: 25,
    conditions: [{ id: 'sound on', set: snd(3) }, { id: 'sound on, tired cells', set: [...snd(3), ...cells(0.8)] }],
    specs: [
      { kind: 'metric', id: 'reset', probe: 'v(vdd)', metric: 'min', lo: 2.4, hi: 10 },
      { kind: 'metric', id: 'screen', probe: 'v(vdd)', metric: 'mean', lo: 2.6, hi: 10 },
      // the contact itself is on trial: it must be in the path (a jumper across its pads drops 0 V and fails the floor; with the part missing the check has nothing to measure) and drop little
      { kind: 'metric', id: 'contact', probe: 'v(@bat-spring#1.1,@bat-spring#1.2)', metric: 'mean', lo: 0.0005, hi: 0.1 },
      { kind: 'rating', id: 'ratings' },
    ],
    names: { reset: 'ticket.R-5.spec.reset', screen: 'ticket.R-5.spec.screen', contact: 'ticket.R-5.spec.contact' },
  },
  live: { frameSim: 0.002, h: 1e-5, thermalSpeed: 6 },
  selectors: [
    { id: 'sound', labelKey: 'ticket.R-5.sel.sound', initial: 0, options: [{ labelKey: 'ticket.R-5.sel.sound.off', set: snd(0) }, { labelKey: 'ticket.R-5.sel.sound.on', set: snd(3) }] },
  ],
  stars: { head: 'cost', par: { cost: 5, parts: 1, power: 1e9, area: 300 } },
  explain: 'repair',
  gadget: { kind: 'handheld', probe: 'v(vdd)', part: 'f2', lo: 2.4, hi: 3, level: 2.6 },
  measureFirst: true,
  measureFirstKey: 'bench.measureFirst.repair',
  measureArrived: true,
  ref: { parts: [{ partId: 'bat-spring', value: null, variant: 'steel', x: 11, y: 2, rot: 0, flip: false }], wires: EDIT_WIRES },
  hints: { nudge: 'ticket.R-5.hint.nudge', equation: { key: 'ticket.R-5.hint.equation', vars: { ma: 110, r: 0.05, dv: 0.0055 } } },
  onBoard: 'ticket.R-5.onboard',
  specShort: 'ticket.R-5.short',
  coach: [
    { id: 'power', key: 'coach.R-5.s1', anchor: { target: 'power' }, done: 'powered|benched' },
    { id: 'measure', key: 'coach.R-5.s2', anchor: { target: 'dmm' }, done: 'probed|benched', when: 'powered', optional: true },
    { id: 'fix', key: 'coach.R-5.s3', anchor: { target: 'part', partId: 'bat-spring', pin: '1' }, done: 'passed', when: 'powered|benched' },
    { id: 'done', key: 'coach.R-5.s4', anchor: { target: 'chit' }, done: '!passed', when: 'passed' },
  ],
  scope: 'stretch',
  pay: { fee: 1300, perStar: 300 },
  after: ['R-4'],
  chit: { x: 0.5, y: 0.6 },
};
