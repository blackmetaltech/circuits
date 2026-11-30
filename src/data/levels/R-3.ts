// Ticket R-3 "Television" (chapter 9 "Repairs", docs/API-REPAIRS.md). An old colour television: the picture shrinks, rolls and drops out. The low-voltage side:
// mains (through the bench's isolation transformer, 1:1, behind the keep-out) -> a 4.7 Ω surge resistor -> a 1N4007 bridge -> the main filter capacitor
// (220 µF 400 V) -> the rectified DC rail (about 315 V, on the connector RAIL). Not "B+" (nor "BPLUS", the id it had until R11, 11-30): in a set like this B+ is the regulated line supply (110 .. 150 V) the regulator
// makes FROM this rail. The regulator and line stage are modelled as one constant-current load of 150 mA on the rail (fixture load-cc: the same current
// whatever the rail's voltage, as a regulator feeding a fixed load draws), and the regulator drops out (the picture fails) when the rail falls under 250 V
// (the gadget's `level`). The tube (fixture crt-tube, 1 nF) holds the flyback's 25 kV on its anode, on a node of its own (the flyback is not simulated).
// There is no bleeder resistor.
// THE FAULT: the filter capacitor has dried out: still marked 220 µF, it holds 220 x 0.045 = 9.9 µF (drift 0.045).
// HAND CALCULATION (checked against the solver in src/engine/repairs.test.ts):
//   peak: 230 V x 1.414 = 325 V, less two diode drops and the surge resistor at the charging peak: the solver's rail peaks at 318 V (207 V: 286 V; 253 V: 351 V).
//   ripple, healthy: dV = I t / C with the load fed for at most half a cycle, t = 10 ms: 0.15 A x 10 ms / 220 µF = 6.8 V; solver 5.83 V (the diodes refill it
//            before the full 10 ms). Spec <= 20 V: 3.4 x margin. Mean 315 V at 230 V, 283 V at 207 V (spec >= 270 V), 348 V at 253 V.
//   ripple, arrived: 0.15 A x 10 ms / 9.9 µF = 152 V by the same bound; the solver gives 106 V because with a sag that deep the diodes conduct again after
//            about 7 ms (C dV / I = 9.9 µF x 106 V / 0.15 A = 7.0 ms). The rail swings 217 .. 323 V; at 207 V mains it averages 244 V: fails ripple and mean.
//   the picture (gadget): the regulator needs the rail >= 250 V; arrived it drops below that for part of every cycle; the healthy rail never leaves 312 .. 318 V.
//   find it: the scope on RAIL: 106 V peak to peak against 5.8 V. The explainer turns the ripple back into capacitance: C <= I t / dV = 1.5 mC / 106 V = 14 µF.
//   naive fixes: a 250 V part sees 351 V at 253 V mains and vents (rating); a 47 µF part ripples 26.9 V; 100 µF and up pass.
// STORED CHARGE (the safety half of the job; numbers asserted in repairs.test.ts):
//   the set arrives with the tube at 25 kV (1/2 C V^2 = 0.5 x 1 nF x 25 kV^2 = 0.3125 J) and the capacitor at 300 V (0.5 x 9.9 µF x 300^2 = 0.446 J).
//   HV probe, 1 MΩ: tau = 1 MΩ x 1 nF = 1 ms: under 1 V within one live frame (1/30 s). The 2.2 kΩ discharge lead is rated 500 V: refused on the anode.
//   discharge lead on the capacitor: tau = 2.2 kΩ x 9.9 µF = 21.8 ms: 300 V -> 66 V -> 14.6 V -> 3.2 V frame by frame (BE, 64 steps per frame, within 2 % of
//   the exponential). A bare wire, about 0.1 Ω, in series with the dried part's own ESR (tan d 0.15 at 120 Hz over 9.9 µF: 20.1 Ω): 300 V / 20.2 Ω = 14.9 A
//   at the first instant (a fresh 220 µF, ESR 0.90 Ω, would give 300 A): allowed, logged, explained.
import type { LevelDef } from './types';

const mains = (v: number): { target: string; key: string; value: number }[] => [{ target: 'mains', key: 'vrms', value: v }];
const CAP_WIRES: [number, number][][] = [[[16, 2], [16, 4]], [[16, 6], [18, 6], [18, 14]]];

export const LR_3: LevelDef = {
  id: 'R-3', chapter: 9, titleKey: 'ticket.R-3.title', briefKey: 'ticket.R-3.brief', customer: 'television', teaches: ['stored-charge', 'discharge-rc', 'crt-safety', 'reservoir-ripple', 'dried-electrolytic', 'isolation-transformer'], mains: true,
  board: {
    w: 24, h: 16,
    connectors: [
      { id: 'L', pad: [2, 2], role: 'mains' }, { id: 'N', pad: [2, 6], role: 'mains' }, { id: 'RAIL', pad: [22, 2], role: 'probe' }, { id: 'GND', pad: [22, 14], role: 'ground' },
    ],
    keepOut: [{ x: 0, y: 0, w: 12, h: 14 }],
  },
  // the set's own parts: the surge resistor and the bridge (behind the keep-out, on the mains side), the line stage as a constant-current load, and the tube
  fixed: [
    { uid: 'f1', partId: 'res-ww5', value: 4.7, variant: '5W', x: 3, y: 2, rot: 0, flip: false, fixed: true },
    { uid: 'f2', partId: '1n4007', value: null, variant: 'DO41', x: 8, y: 2, rot: 0, flip: false, fixed: true },
    { uid: 'f3', partId: '1n4007', value: null, variant: 'DO41', x: 8, y: 6, rot: 0, flip: false, fixed: true },
    { uid: 'f4', partId: '1n4007', value: null, variant: 'DO41', x: 12, y: 9, rot: 2, flip: false, fixed: true },
    { uid: 'f5', partId: '1n4007', value: null, variant: 'DO41', x: 12, y: 12, rot: 2, flip: false, fixed: true },
    { uid: 'f6', partId: 'load-cc', value: 0.15, variant: 'cc', x: 22, y: 4, rot: 1, flip: false, fixed: true },
    { uid: 'f7', partId: 'crt-tube', value: null, variant: '14in', x: 14, y: 7, rot: 1, flip: false, fixed: true },
  ],
  fixedWires: [
    [[2, 2], [3, 2]], [[7, 2], [8, 2]], [[2, 6], [6, 6]], [[6, 6], [8, 6]], [[8, 9], [7, 9], [7, 2]], [[8, 12], [6, 12], [6, 6]],
    [[12, 2], [12, 6]], [[12, 2], [16, 2]], [[16, 2], [22, 2]], [[22, 2], [22, 4]],
    [[12, 9], [12, 12]], [[12, 12], [12, 14], [14, 14]], [[14, 14], [18, 14]], [[18, 14], [22, 14]], [[22, 10], [22, 14]], [[14, 13], [14, 14]],
  ],
  fault: {
    parts: [{ partId: 'cap-el-hv', value: 220e-6, variant: '400V', x: 16, y: 4, rot: 1, flip: false, drift: 0.045 }],
    wires: CAP_WIRES, smoked: [],
  },
  supplies: [{ id: 'mains', kind: 'mains', plus: 'L', minus: 'N', vrms: 230, f: 50 }],
  instruments: { scope: { timePerDiv: 0.005, voltsPerDiv: [50, 50] } },
  bin: [{ partId: 'cap-el-hv', variants: ['250V', '400V', '450V'], max: 1 }],
  constraints: { maxParts: 2 },
  bench: {
    h: 1e-4, settle: 0.2, window: 0.1, ic: 'zero', ambientC: 25,
    conditions: [{ id: '230 V', set: mains(230) }, { id: '207 V', set: mains(207) }, { id: '253 V', set: mains(253) }],
    specs: [
      { kind: 'metric', id: 'ripple', probe: 'v(rail)', metric: 'vpp', lo: -1e4, hi: 20 },
      { kind: 'metric', id: 'mean', probe: 'v(rail)', metric: 'mean', lo: 270, hi: 1e4 },
      { kind: 'rating', id: 'ratings' },
    ],
    names: { ripple: 'ticket.R-3.spec.ripple', mean: 'ticket.R-3.spec.mean' },
  },
  live: { frameSim: 0.02, h: 1e-4, thermalSpeed: 6 },
  stars: { head: 'cost', par: { cost: 60, parts: 1, power: 1e9, area: 300 } },
  explain: 'repair',
  measureFirst: true,
  measureFirstKey: 'bench.measureFirst.repair',
  measureArrived: true,
  gadget: { kind: 'crt', probe: 'v(rail)', part: 'f7', lo: 0, hi: 20, level: 250 },
  charge: {
    parts: [{ uid: 'f7', v0: 25000 }, { uid: 'x1', v0: 300 }],
    safeV: 50, meterMax: 1000,
    tools: [{ id: 'hv', r: 1e6, vmax: 30000 }, { id: 'lead', r: 2.2e3, vmax: 500 }, { id: 'wire', r: 0.1, vmax: 1e6 }],
    ref: [{ tool: 'hv', pad: [14, 7], frames: 8 }, { tool: 'lead', pad: [16, 4], frames: 8, meter: [[16, 4], [16, 6]] }],
    tube: 'f7', frameSim: 1 / 30, h: 1 / 1920,
  },
  ref: {
    parts: [{ partId: 'cap-el-hv', value: 220e-6, variant: '400V', x: 16, y: 4, rot: 1, flip: false }],
    wires: CAP_WIRES,
  },
  hints: {
    nudge: 'ticket.R-3.hint.nudge',
    equation: { key: 'ticket.R-3.hint.equation', vars: { i: 0.15, f: 50, c: 220, dv: 6.8 } },
  },
  onBoard: 'ticket.R-3.onboard',
  specShort: 'ticket.R-3.short',
  coach: [
    { id: 'tube', key: 'coach.R-3.s1', anchor: { target: 'part', partId: 'crt-tube' }, done: 'low:f7|powered|benched' },
    { id: 'cap', key: 'coach.R-3.s2', anchor: { target: 'part', partId: 'cap-el-hv', pin: '+' }, done: 'low:x1|powered|benched', when: 'low:f7' },
    { id: 'check', key: 'coach.R-3.s3', anchor: { target: 'dmm' }, done: 'handsfree|powered|benched', when: 'discharged' },
    { id: 'find', key: 'coach.R-3.s4', anchor: { target: 'scope' }, done: 'passed', when: 'handsfree|powered|benched' },
    { id: 'done', key: 'coach.R-3.s5', anchor: { target: 'chit' }, done: '!passed', when: 'passed' },
  ],
  scope: 'stretch',
  pay: { fee: 2500, perStar: 400 },
  after: ['R-2'],
  chit: { x: 0.8, y: 0.3 },
};
