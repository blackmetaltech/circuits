// Ticket R-6 "Video Recorder" (chapter 9 "Repairs", docs/API-REPAIRS.md). A video recorder that is completely dead: no display, no tape motor. Its linear supply, as in 4-1: mains behind the bench's isolation
// transformer, a 12 V rms secondary (the sealed transformer, fixture xfmr-12), then on the secondary side only: a 1 A glass fuse F1 (catalogue part fuse, 0.15 ohm cold) in series, a bridge of four 1N4007, a 1000 µF 25 V reservoir C1 on the
// unregulated RAW rail, and an LM7805 that makes the 5 V logic rail V5. On the rails: the tape-motor driver takes 140 mA from RAW and the logic and display 60 mA from V5 (fixture load-cc, as in 4-1 and R-3).
// THE MAINS SIDE IS NOT OPENED: the transformer's primary sits behind the red keep-out with the card, as on 4-1 and R-3; the job is on the secondary, at 12 V rms. Nothing under the keep-out can be touched, and the
// ticket opens with the mains safety card first.
// THE FAULT: bridge diode D3 (the one from GND to AC1) has failed short and the glass fuse F1 has opened (both arrive burnt; the customer pays for neither: the bench's smoked-part rule). A shorted diode in a bridge works on
// every other half cycle: when AC2 swings below GND the forward diode D4 and the shorted D3 put the winding across itself (the winding's 12 V rms is 17 V peak across 1.5 ohm winding + 0.15 ohm F1 + about 0.5 ohm of the short
// and D4: some 7 A peak, about 3.7 A rms over the half cycle), while on the other half cycle the bridge still rectifies into C1. A 1 A fast fuse at 3.7 A rms clears in tens of milliseconds (its I2t), a few mains cycles,
// and it opens, as it is there to do. With F1 open the set has no supply at all: RAW and V5 read 0 V.
// HAND CALCULATION (checked against the solver in src/engine/repairs.test.ts):
//   healthy: Vpk = 12 V rms x 1.414 = 17 V at 230 V mains (15.3 V at 207 V), less two diode drops (about 1.8 V at the charging peak) and the drop over F1 and the winding at the charging pulses: RAW about 14 V mean
//         at 230 V, 12 V at 207 V; ripple I / (2 f C) = 0.2 A / (2 x 50 Hz x 1000 µF) = 2 V peak to peak at worst (the solver: 1.45 V at 230 V, the pulses are shorter than half a cycle): the lowest RAW is about 11 V at 207 V (the LM7805 needs 7 V in for 5 V out: its dropout is 2 V).
//         The V5 rail is steady at 5.0 V (LM340 data: 4.8 .. 5.2 V).
//   arrived: F1 open: no current anywhere. RAW 0 V, V5 0 V.
//   find it: meter on RAW and V5: about 0 V. Scope across the transformer's secondary (S1 to S2): 12 V rms is there, so the supply input is alive. Ohms (set unplugged) across F1: 2.2 kohm one way, 523 ohm the other
//         (the open fuse; what the meter reads is the winding and the bridge in parallel with it), against 0.15 ohm for a good fuse. That is the symptom. The cause: ohms across each bridge diode, set
//         unplugged: D1, D2, D4 read 520 ohm one way and 1.7 to 2.2 kohm the other (the diode and the paths round it); D3 reads 0.50 ohm both ways, a short.
//   naive fixes: a new F1 alone: the shorted D3 stays (it is still burnt: the customer will not take it back), and the new fuse is overloaded again and blows: the bench says so and names D3. A 0.4 A fuse
//         blows at switch-on (the charging pulses). A wire in place of F1 removes the protection (the bench's safety row). A new C1 or regulator changes nothing.
//   fix: replace both: a new F1 and a new D3 (the burnt ones). Replacing D3 alone leaves the secondary with no path.
import type { LevelDef } from './types';

const mains = (v: number): { target: string; key: string; value: number }[] => [{ target: 'mains', key: 'vrms', value: v }];
const PARTS: LevelDef['ref']['parts'] = [
  { partId: 'fuse', value: null, variant: '1A', x: 13, y: 2, rot: 1, flip: false },                         // F1: the secondary fuse
  { partId: '1n4007', value: null, variant: 'DO41', x: 15, y: 8, rot: 3, flip: false },                    // D1: AC1 -> RAW
  { partId: '1n4007', value: null, variant: 'DO41', x: 19, y: 8, rot: 3, flip: false },                    // D2: AC2 -> RAW
  { partId: '1n4007', value: null, variant: 'DO41', x: 15, y: 14, rot: 3, flip: false },                   // D3: GND -> AC1 (arrives shorted)
  { partId: '1n4007', value: null, variant: 'DO41', x: 19, y: 14, rot: 3, flip: false },                   // D4: GND -> AC2
  { partId: 'cap-el', value: 1000e-6, variant: '25V', x: 21, y: 4, rot: 1, flip: false },                  // C1
  { partId: 'lm7805', value: null, variant: 'TO220', x: 23, y: 1, rot: 1, flip: false },                   // U1
];
const WIRES: [number, number][][] = [
  [[13, 2], [12, 2]], [[15, 8], [13, 8]], [[15, 10], [15, 8]],
  [[19, 8], [19, 6], [12, 6]], [[19, 10], [19, 8]], [[19, 4], [15, 4]],
  [[21, 4], [19, 4]], [[20, 2], [21, 2], [21, 4]], [[23, 1], [20, 1], [20, 2]],
  [[22, 8], [22, 4], [21, 4]], [[19, 14], [15, 14]], [[22, 14], [19, 14]],
  [[23, 14], [22, 14]], [[21, 6], [21, 11], [22, 11], [22, 14]], [[2, 14], [15, 14]],
  [[23, 3], [14, 3], [14, 5], [21, 5], [21, 6]], [[23, 8], [23, 5]], [[20, 10], [20, 12], [23, 12], [23, 8]],
];

export const LR_6: LevelDef = {
  id: 'R-6', chapter: 9, titleKey: 'ticket.R-6.title', briefKey: 'ticket.R-6.brief', customer: 'videorecorder', teaches: ['find-the-cause', 'shorted-diode', 'glass-fuse', 'ohms-power-off', 'bridge-rectifier-failure'], mains: true,
  board: {
    w: 24, h: 16,
    connectors: [
      { id: 'L', pad: [2, 2], role: 'mains' }, { id: 'N', pad: [2, 6], role: 'mains' }, { id: 'RAW', pad: [20, 2], role: 'probe' }, { id: 'V5', pad: [20, 10], role: 'probe' }, { id: 'GND', pad: [2, 14], role: 'ground' },
    ],
    keepOut: [{ x: 0, y: 0, w: 10, h: 8 }],
  },
  fixed: [
    { uid: 'f1', partId: 'xfmr-12', value: null, variant: '6VA', x: 8, y: 2, rot: 0, flip: false, fixed: true },
    { uid: 'f2', partId: 'load-cc', value: 0.06, variant: 'cc', x: 23, y: 8, rot: 1, flip: false, fixed: true },
    { uid: 'f3', partId: 'load-cc', value: 0.14, variant: 'cc', x: 22, y: 8, rot: 1, flip: false, fixed: true },
  ],
  fixedWires: [[[2, 2], [8, 2]], [[2, 6], [8, 6]]],
  fault: { parts: PARTS, wires: WIRES, smoked: [0, 3] },
  supplies: [{ id: 'mains', kind: 'mains', plus: 'L', minus: 'N', vrms: 230, f: 50 }],
  instruments: { scope: { timePerDiv: 0.005, voltsPerDiv: [5, 5] } },
  bin: [
    { partId: 'fuse', variants: ['0.4A', '1A'], max: 1 },
    { partId: '1n4007', max: 4 }, { partId: '1n4148', max: 4 },
    { partId: 'cap-el', values: [470e-6, 1000e-6, 2200e-6], variants: ['16V', '25V'], max: 1 },
    { partId: 'lm7805', variants: ['TO220'], max: 1 },
  ],
  constraints: { maxParts: 7 },
  bench: {
    h: 1e-4, settle: 0.2, window: 0.1, ic: 'zero', ambientC: 25,
    conditions: [{ id: '230 V', set: mains(230) }, { id: '207 V', set: mains(207) }, { id: '253 V', set: mains(253) }],
    specs: [
      { kind: 'metric', id: 'logic', probe: 'v(v5)', metric: 'mean', lo: 4.85, hi: 5.15 },
      { kind: 'metric', id: 'headroom', probe: 'v(raw)', metric: 'min', lo: 10, hi: 1e3 },
      { kind: 'metric', id: 'ripple', probe: 'v(raw)', metric: 'vpp', lo: -1, hi: 2.5 },
      { kind: 'metric', id: 'fusecarry', probe: 'i(@fuse#1)', metric: 'rms', lo: 0.05, hi: 3 },   // the fuse is in the path and carries the supply (a wire across it carries none)
      { kind: 'safety', id: 'protect', rule: { rule: 'partParam', kind: 'FUSE', key: 'irated', min: 0.3, max: 1.5 } },
      { kind: 'rating', id: 'ratings' },
    ],
    names: { logic: 'ticket.R-6.spec.logic', headroom: 'ticket.R-6.spec.headroom', fusecarry: 'ticket.R-6.spec.fusecarry', ripple: 'ticket.R-6.spec.ripple', protect: 'ticket.R-6.spec.protect' },
  },
  live: { frameSim: 0.02, h: 1e-4, thermalSpeed: 6 },
  stars: { head: 'cost', par: { cost: 12, parts: 7, power: 1e9, area: 300 } },
  explain: 'repair',
  gadget: { kind: 'vcr', probe: 'v(v5)', part: 'f2', lo: 4.85, hi: 5.15 },
  measureFirst: true,
  measureFirstKey: 'bench.measureFirst.repair',
  measureArrived: true,
  ref: { parts: PARTS, wires: WIRES },
  hints: { nudge: 'ticket.R-6.hint.nudge', equation: { key: 'ticket.R-6.hint.equation', vars: { vpk: 17, r: 2.2, i: 7.3 } } },
  onBoard: 'ticket.R-6.onboard',
  specShort: 'ticket.R-6.short',
  coach: [
    { id: 'power', key: 'coach.R-6.s1', anchor: { target: 'power' }, done: 'powered|benched' },
    { id: 'measure', key: 'coach.R-6.s2', anchor: { target: 'dmm' }, done: 'probed|benched', when: 'powered', optional: true },
    { id: 'fix', key: 'coach.R-6.s3', anchor: { target: 'part', partId: '1n4007' }, done: 'passed', when: 'powered|benched' },
    { id: 'done', key: 'coach.R-6.s4', anchor: { target: 'chit' }, done: '!passed', when: 'passed' },
  ],
  scope: 'stretch',
  pay: { fee: 1800, perStar: 350 },
  after: ['R-5'],
  gated: true,
  chit: { x: 0.5, y: 0.8 },
};
