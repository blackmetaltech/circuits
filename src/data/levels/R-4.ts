// Ticket R-4 "Boombox" (chapter 9 "Repairs", docs/API-REPAIRS.md). A portable stereo radio-cassette: the left speaker plays, the right one is silent. NEW CONCEPT (one line): signal tracing with the scope against
// a good channel; a DC meter cannot find this fault (R-1 .. R-3 are all found with DC volts, resistance or ripple). Each channel ends in a complementary emitter-follower output stage (class AB): a 2N3904 pulls the speaker
// node up, a 2N3906 pulls it down, two 1N4148 between their bases hold both just on (the bias that removes crossover distortion), 1 ohm in each emitter, and a coupling electrolytic (Cout, 1000 µF) between the stage
// and the 8 ohm speaker. R1 and R2 (680 ohm) from 12 V and to GND sit the two bases a diode pair apart about the middle of the supply, so the output node idles near half the supply. The signal reaches the diode chain
// through the channel's input capacitor (47 µF, the previous stage's own, fixed) from a source of 0.9 V peak behind 50 ohm. The left channel is the customer's own and fixed: it is the reference.
// THE FAULT: the right channel's Cout, marked 1000 µF, has gone open: almost no capacitance is left (it measures 1 µF: 0.001 x 1000 µF, drift 0.001). AMPR still idles at half supply and swings with the signal, so a DC meter finds
// nothing wrong (6.0 V on both amp nodes, under 50 mV on both speakers); the speaker side SPKR sees almost no signal.
// HAND CALCULATION (checked against the solver in src/engine/repairs-gadgets.test.ts):
//   arrived: Xc = 1 / (2 pi f C) = 1 / (2 pi x 1 kHz x 1 µF) = 159 ohm in series with 8 ohm: the speaker gets 8 / sqrt(8^2 + 159^2) = 5.0 % of the amp-node swing. With the capacitor open AMPR carries no speaker load and swings
//         1.55 V peak to peak (1.21 V on the good channel, where the speaker loads it), so SPKR gets 5.0 % x 1.55 V = 0.078 V (the solver: 0.0779 V; the speaker's 0.5 mH adds a little). At 100 Hz Xc is 1.59 kohm: 0.5 %.
//   healthy: 1.2 V peak to peak on AMPL, AMPR, SPKL, SPKR at 1 kHz (1.19 V on the speaker at 100 Hz); the stage's gain is Rl / (Rl + Re + Rout), about 0.7 of the 1.7 V input. The worst row is 100 Hz (the bass): 1000 µF is 1.6 ohm there.
//   fixes and the band: the speaker must get 1.0 to 1.5 V (within 1.5 dB of the good channel). 10 µF fails both rows (Xc 16 ohm at 1 kHz), 47 µF and 100 µF pass at 1 kHz and fail at 100 Hz (0.35 V and 0.65 V), 220 µF reads 0.978 V
//         at 100 Hz and fails: a 220 µF part 20 % under its marking (an ordinary electrolytic tolerance) reads 0.896 V, so a pass there would depend on the luck of the part. 470 µF (1.14 V; 1.11 V at -20 %) and 1000 µF
//         (1.19 V; 1.18 V at -20 %) pass. The rule the explainer teaches: fit the marked value or larger. The bin offers 16 V and 25 V parts: the amp node idles at 6 V, and fitted backwards the part vents.
//   shortcuts: a wire across Cout puts AMPR straight on SPKR (refused by the bench's own straight-wire rule: nothing between them to test).
import { eseries } from '../eseries';
import type { LevelDef } from './types';
import type { Pad, PlacedPart } from '../../sim/board/types';

type Wires = Pad[][];
const sig = (f: number): { target: string; key: string; value: number }[] => [{ target: 'srcl', key: 'f', value: f }, { target: 'srcr', key: 'f', value: f }];
/** Wires of one channel in local coordinates, moved right by ox. */
const shift = (ox: number, w: Wires): Wires => w.map((p) => p.map(([x, y]) => [x + ox, y] as Pad));
// editable wires of one channel (local coordinates)
const WIRES: Wires = [
  [[1, 1], [1, 0]], [[1, 0], [6, 0]], [[6, 0], [6, 1]],                            // VCC bus
  [[1, 5], [2, 5], [2, 2], [4, 2]], [[4, 2], [7, 2], [7, 1]],                       // BU: R1, D1 anode, Q1 base
  [[4, 6], [4, 7]], [[4, 7], [6, 7]],                                              // MID: D1 cathode, D2 anode, the input capacitor
  [[1, 9], [2, 9], [2, 11], [4, 11]], [[4, 11], [7, 11], [7, 12]],                   // BL: R2, D2 cathode, Q2 base
  [[8, 1], [9, 1], [9, 2]], [[8, 12], [9, 12], [9, 11]],                            // emitter resistors
  [[9, 6], [9, 7]], [[9, 6], [10, 6], [10, 5]], [[9, 6], [8, 6]],                     // the amp node: AMP post, Cout +
  [[10, 7], [10, 8]], [[10, 7], [11, 7]],                                          // Cout -: the speaker, the SPK post
  [[1, 13], [1, 15]], [[1, 15], [6, 15]], [[6, 15], [6, 12]],                        // GND bus
];
const FIXED_WIRES: Wires = [
  [[6, 9], [7, 9]],                                                               // the input capacitor to the IN post
  [[10, 15], [10, 14]],                                                            // the speaker to GND
  [[6, 15], [10, 15]],                                                             // GND bus on to the speaker
];
const PARTS = (ox: number, c: number | undefined): Omit<PlacedPart, 'uid' | 'fixed'>[] => [
  { partId: 'res-cf', value: 680, variant: '0.25W', x: ox + 1, y: 1, rot: 1, flip: false },    // R1
  { partId: 'res-cf', value: 680, variant: '0.25W', x: ox + 1, y: 9, rot: 1, flip: false },    // R2
  { partId: '1n4148', value: null, variant: 'DO35', x: ox + 4, y: 2, rot: 1, flip: false },      // D1
  { partId: '1n4148', value: null, variant: 'DO35', x: ox + 4, y: 7, rot: 1, flip: false },      // D2
  { partId: '2n3904', value: null, variant: 'TO92', x: ox + 6, y: 1, rot: 0, flip: false },      // Q1  C B E
  { partId: '2n3906', value: null, variant: 'TO92', x: ox + 6, y: 12, rot: 0, flip: false },     // Q2  C B E
  { partId: 'res-cf', value: 1, variant: '0.25W', x: ox + 9, y: 2, rot: 1, flip: false },        // Re1
  { partId: 'res-cf', value: 1, variant: '0.25W', x: ox + 9, y: 7, rot: 1, flip: false },        // Re2
  { partId: 'cap-el', value: 1000e-6, variant: '16V', x: ox + 10, y: 5, rot: 1, flip: false, ...(c !== undefined ? { drift: c } : {}) },   // Cout
];
const RIGHT = 12;
/** The channel's input capacitor (the previous stage's own) and its speaker: fixed in both channels. */
const ends = (ox: number): Omit<PlacedPart, 'uid' | 'fixed'>[] => [
  { partId: 'cap-el', value: 47e-6, variant: '16V', x: ox + 6, y: 7, rot: 1, flip: false },
  { partId: 'speaker-8', value: null, variant: '8ohm', x: ox + 10, y: 8, rot: 1, flip: false },
];
const fix = (list: Omit<PlacedPart, 'uid' | 'fixed'>[], uid0: number): PlacedPart[] => list.map((p, i) => ({ ...p, uid: `f${uid0 + i}`, fixed: true }) as PlacedPart);

export const LR_4: LevelDef = {
  id: 'R-4', chapter: 9, titleKey: 'ticket.R-4.title', briefKey: 'ticket.R-4.brief', customer: 'boombox', teaches: ['signal-tracing', 'class-ab-output', 'ac-vs-dc-test', 'compare-with-good-channel', 'coupling-capacitor-open'],
  board: {
    w: 24, h: 16,
    connectors: [
      { id: 'VCC', pad: [11, 0], role: 'rail' }, { id: 'GND', pad: [11, 15], role: 'ground' },
      { id: 'INL', pad: [7, 9], role: 'source' }, { id: 'AMPL', pad: [8, 6], role: 'probe' }, { id: 'SPKL', pad: [11, 7], role: 'probe' },
      { id: 'INR', pad: [RIGHT + 7, 9], role: 'source' }, { id: 'AMPR', pad: [RIGHT + 8, 6], role: 'probe' }, { id: 'SPKR', pad: [RIGHT + 11, 7], role: 'probe' },
    ],
  },
  // the whole left channel is the customer's own and works (f1 .. f11: R1 R2 D1 D2 Q1 Q2 Re1 Re2 Cout, input capacitor, speaker; f12 and f13: the right channel's input capacitor and speaker); the right channel's input capacitor and speaker are fixed too
  fixed: [...fix([...PARTS(0, undefined), ...ends(0)], 1), ...fix(ends(RIGHT), 12)],
  fixedWires: [...WIRES, ...FIXED_WIRES, [[6, 0], [11, 0]], [[10, 15], [11, 15]], [[11, 0], [RIGHT + 1, 0]], [[11, 15], [RIGHT + 1, 15]], ...shift(RIGHT, FIXED_WIRES)],
  fault: {
    parts: PARTS(RIGHT, 0.001),
    wires: shift(RIGHT, WIRES), smoked: [],
  },
  supplies: [
    { id: 'psu9', kind: 'bench', plus: 'VCC', minus: 'GND', fixed: 12, battery: true },
    { id: 'srcl', kind: 'pin', plus: 'INL', minus: 'GND', v: 0, rOut: 50, f: 1000, sine: 0.9 },
    { id: 'srcr', kind: 'pin', plus: 'INR', minus: 'GND', v: 0, rOut: 50, f: 1000, sine: 0.9 },
  ],
  instruments: { supply: { v: 12, ilim: 1 }, scope: { timePerDiv: 5e-4, voltsPerDiv: [0.5, 0.5] } },
  bin: [
    { partId: 'res-cf', values: eseries('E12', 1, 100e3), variants: ['0.25W'], max: 4 },
    { partId: '1n4148', max: 2 }, { partId: '2n3904', max: 1 }, { partId: '2n3906', max: 1 },
    { partId: 'cap-el', values: [10e-6, 47e-6, 100e-6, 220e-6, 470e-6, 1000e-6], variants: ['16V', '25V'], max: 2 },
  ],
  constraints: { maxParts: 9 },
  bench: {
    h: 2e-5, settle: 0.03, window: 0.02, ic: 'op', ambientC: 25,
    conditions: [{ id: '1 kHz', set: sig(1000) }, { id: '100 Hz', set: sig(100) }],
    specs: [
      { kind: 'metric', id: 'level', probe: 'v(spkr)', metric: 'vpp', lo: 1.0, hi: 1.5 },
      { kind: 'rating', id: 'ratings' },
    ],
    names: { level: 'ticket.R-4.spec.level' },
  },
  live: { frameSim: 0.002, h: 2e-5, thermalSpeed: 6 },
  stars: { head: 'cost', par: { cost: 20, parts: 9, power: 1e9, area: 300 } },
  explain: 'repair',
  gadget: { kind: 'boombox', probe: 'v(spkr)', ref: 'v(spkl)', part: 'f13', lo: 1.0, hi: 1.5 },
  measureFirst: true,
  measureFirstKey: 'bench.measureFirst.repair',
  measureArrived: true,
  ref: { parts: PARTS(RIGHT, undefined), wires: shift(RIGHT, WIRES) },
  hints: { nudge: 'ticket.R-4.hint.nudge', equation: { key: 'ticket.R-4.hint.equation', vars: { c: 1000, f: 1000, rl: 8, xc: 0.16 } } },
  onBoard: 'ticket.R-4.onboard',
  specShort: 'ticket.R-4.short',
  coach: [
    { id: 'power', key: 'coach.R-4.s1', anchor: { target: 'power' }, done: 'powered|benched' },
    { id: 'trace', key: 'coach.R-4.s2', anchor: { target: 'scope' }, done: 'probed|benched', when: 'powered', optional: true },
    { id: 'fix', key: 'coach.R-4.s3', anchor: { target: 'part', partId: 'cap-el', pin: '+' }, done: 'passed', when: 'powered|benched' },
    { id: 'done', key: 'coach.R-4.s4', anchor: { target: 'chit' }, done: '!passed', when: 'passed' },
  ],
  scope: 'must',
  pay: { fee: 1600, perStar: 350 },
  after: ['R-3'],
  gated: true,
  chit: { x: 0.2, y: 0.6 },
};
