// Chapter 9 "Repairs" (R-1 cassette player, R-2 CD player, R-3 television): oracles. Each repair arrives failing the bench for the stated reason, the fault is
// found with the meter or the scope (the arrived reading differs measurably from the healthy board's), the ref repair passes, a naive wrong fix fails, the gadget
// is driven by simulated values only, and R-3's stored charge refuses work until it is drained (RC decay checked against the closed form) and checked with the meter.
// Hand calculations: the headers of src/data/levels/R-1.ts, R-2.ts, R-3.ts. Contract: docs/API-REPAIRS.md.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { clearFaultActions, dischargeActions, refActions } from './replay';
import { newTicketProgress, type NodeState } from './state';
import { REPAIR_PARTS } from '../data/parts/repairs';
import { repairsEn } from '../locales/repairs.en';

const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
function open(id: string): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) { if (d.id === id) break; st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 }; }
  e.setState(st);
  expect(e.act('openTicket', [id]).ok).toBe(true);
  return e;
}
const ok = (e: Engine<NodeState>, name: string, ...args: unknown[]) => { const r = e.act(name, args); expect(r.ok, `${name} ${JSON.stringify(args)}: ${r.message}`).toBe(true); return r; };
const no = (e: Engine<NodeState>, name: string, ...args: unknown[]) => { const r = e.act(name, args); expect(r.ok, `${name} ${JSON.stringify(args)} should be refused`).toBe(false); return r.message; };
const tk = (e: Engine<NodeState>) => (e.state as NodeState).ticket!;
const q = (e: Engine<NodeState>, name: string): any => e.q(name);
const replay = (e: Engine<NodeState>, acts: { name: string; args?: unknown[] }[]) => { for (const a of acts) ok(e, a.name, ...(a.args ?? [])); };
const bench = (e: Engine<NodeState>) => { ok(e, 'runBench'); return q(e, 'benchResult'); };
/** DC volts between two pads on the running board (meter on, two live frames, meter off). */
function volts(e: Engine<NodeState>, red: [number, number], black: [number, number]): number {
  ok(e, 'setMeter', 'dcv', [red, black]); ok(e, 'advance', 2);
  const v = q(e, 'meter').value as number; ok(e, 'setMeter', 'off'); return v;
}
const fixed = (id: string) => { const e = open(id); replay(e, refActions(def(id))); return e; };

describe('chapter 9 data', () => {
  it('R-1 .. R-3 are chapter 9, unlock in order after 5-1, carry a gadget, and only R-3 stores charge', () => {
    expect(['R-1', 'R-2', 'R-3'].map((id) => [def(id).chapter, def(id).after, def(id).gadget?.kind, !!def(id).charge])).toEqual([[9, ['5-1'], 'tape', false], [9, ['R-1'], 'cd', false], [9, ['R-2'], 'crt', true]]);
  });
});

describe('R-1 cassette player: the motor speed regulator', () => {
  it('arrives slow: MOT 2.60 V (1922 rpm, 80 %), the bench fails on speed for that reason, and the gadget says slow', () => {
    const e = open('R-1'); ok(e, 'power', true); ok(e, 'advance', 4);
    const g = q(e, 'gadget');
    expect(g.works).toBe(false); expect(g.value).toBeGreaterThan(1900); expect(g.value).toBeLessThan(1945); expect(g.amount).toBeCloseTo(0.80, 2); expect(g.note).toMatch(/slow/);
    const b = bench(e); expect(b.pass).toBe(false);
    expect(b.specs.find((s: any) => s.id === 'speed').pass).toBe(false);
    expect(b.measured.speed).toBeCloseTo(2.602, 2);
    expect(b.failures[0].text).toMatch(/1920 rpm/);
  });
  it('findable with the meter: the base reads 3.37 V against 3.77 V healthy and MOT 2.60 V against 3.00 V (DC volts, black on GND)', () => {
    const a = open('R-1'); ok(a, 'power', true); ok(a, 'advance', 4);
    const h = fixed('R-1'); ok(h, 'advance', 4);
    const [ba, bh] = [volts(a, [15, 8], [2, 14]), volts(h, [15, 8], [2, 14])], [ma, mh] = [volts(a, [22, 6], [2, 14]), volts(h, [22, 6], [2, 14])];
    expect(ba).toBeCloseTo(3.369, 2); expect(bh).toBeCloseTo(3.767, 2); expect(bh - ba).toBeGreaterThan(0.3);
    expect(ma).toBeCloseTo(2.602, 2); expect(mh).toBeCloseTo(3.000, 2);
    expect(bh - mh).toBeCloseTo(0.767, 2);                                   // one Vbe at 80 mA: Vt ln(Ic / Is) with the catalogue's Is
    // in-circuit ohms across R1 (power off: the battery box is a battery-out source, so it is taken out, not shorted). Red on the battery side drives the
    // collector-base junction backwards and the base-emitter junction backwards, so no other path conducts: R1 alone, 884 Ω arrived against 680 Ω healthy.
    // (Before 11-30 the meter shorted the battery: 884 || 1.3 k = 526 Ω, a reading no technician with the batteries out would see.)
    ok(a, 'power', false); ok(a, 'setMeter', 'ohm', [[8, 3], [8, 7]]); expect(q(a, 'meter').value).toBeCloseTo(680 * 1.3, 0);
    ok(h, 'power', false); ok(h, 'setMeter', 'ohm', [[8, 3], [8, 7]]); expect(q(h, 'meter').value).toBeCloseTo(680, 0);
    // leads the other way round: 1 mA through 884 Ω puts 0.88 V on Q1's collector-base junction forwards, and it conducts: 648.5 Ω, not R1's value
    ok(a, 'setMeter', 'ohm', [[8, 7], [8, 3]]); expect(q(a, 'meter').value).toBeGreaterThan(600); expect(q(a, 'meter').value).toBeLessThan(700);
  });
  it('the ref repair (a fresh 680 Ω for R1) passes: MOT 3.000 V, 2400 rpm, the gadget works', () => {
    const e = fixed('R-1'); const b = q(e, 'benchResult'); expect(b.pass).toBe(true); expect(b.measured.speed).toBeCloseTo(3.0, 2);
    ok(e, 'advance', 4); const g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.value).toBeGreaterThan(2390); expect(g.value).toBeLessThan(2410);
  });
  it('the shortest real fix: setting R1 to its own marked value fits a new part (the drift goes) and passes; a new transistor alone does not', () => {
    const e = open('R-1'); ok(e, 'setValue', 'x1', 680); expect(tk(e).board.parts.find((p) => p.uid === 'x1')!.drift).toBeUndefined();
    expect(bench(e).pass).toBe(true);
    const n = open('R-1'); ok(n, 'deletePart', 'x3'); ok(n, 'placePart', '2n2222a', null, 'TO92', 14, 8, 0, false);   // its legs' wires go with it: wire the new one the same way
    for (const w of [[[8, 2], [16, 2], [16, 8]], [[8, 7], [15, 7], [15, 8]], [[14, 8], [14, 10], [20, 10], [20, 8], [22, 8]]]) ok(n, 'addWire', w);
    const b = bench(n); expect(b.pass).toBe(false); expect(b.measured.speed).toBeCloseTo(2.602, 2);
  });
});

describe('R-2 CD player: the laser current source', () => {
  it('arrives dark: no laser current, the bench fails on the laser current, the gadget says no disc', () => {
    const e = open('R-2'); ok(e, 'power', true); ok(e, 'advance', 4);
    const g = q(e, 'gadget'); expect(g.works).toBe(false); expect(g.spindle).toBe(false); expect(g.value).toBe(0); expect(g.note).toMatch(/dark/);
    const b = bench(e); expect(b.pass).toBe(false);
    expect(b.specs.find((s: any) => s.id === 'laser').pass).toBe(false); expect(b.measured.laser).toBeLessThan(1e-6);
    expect(b.failures[0].text).toMatch(/No current flows through the laser \(0 mA\)/);
  });
  it('findable with the meter: the emitter resistor\'s bottom leg reads 1.42 V to GND (healthy: it is on the ground trace, 0 V); the emitter 1.42 V against 0.678 V', () => {
    const a = open('R-2'); ok(a, 'power', true); ok(a, 'advance', 4);
    const h = fixed('R-2'); ok(h, 'advance', 4);
    expect(volts(a, [20, 15], [2, 14])).toBeCloseTo(1.417, 2);              // across the cracked joint: no current, so the emitter's voltage sits on the leg
    expect(no(h, 'setMeter', 'dcv', [[20, 15], [2, 14]])).toMatch(/same wire network/);   // healthy: the leg and GND are one node
    expect(volts(a, [20, 10], [2, 14])).toBeCloseTo(1.417, 2); expect(volts(h, [20, 10], [2, 14])).toBeCloseTo(0.678, 2);
    expect(volts(a, [19, 10], [2, 14])).toBeCloseTo(1.852, 2); expect(volts(h, [19, 10], [2, 14])).toBeCloseTo(1.440, 2);   // no base current: the divider unloaded
  });
  it('the ref repair passes at 45.0 mA (0.678 V / 15 Ω); re-making only the cracked joint passes the same; a new transistor does not', () => {
    const e = fixed('R-2'); const b = q(e, 'benchResult'); expect(b.pass).toBe(true); expect(b.measured.laser * 1000).toBeCloseTo(44.98, 1);
    ok(e, 'advance', 4); const g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.spindle).toBe(true); expect(g.value).toBeCloseTo(44.98, 1);
    const j = open('R-2'); const w = tk(j).board.wires.find((x) => !x.fixed && x.path[0]![0] === 19 && x.path[0]![1] === 15)!;
    ok(j, 'deleteWire', w.wid); ok(j, 'addWire', [[20, 15], [2, 15], [2, 14]]);
    expect(bench(j).measured.laser * 1000).toBeCloseTo(44.98, 1);
    const n = open('R-2'); ok(n, 'deletePart', 'x3'); ok(n, 'placePart', '2n3904', null, 'TO92', 18, 10, 0, false);
    expect(bench(n).pass).toBe(false);
  });
});

describe('R-2 over-driven laser (11-30 review, point 8)', () => {
  it('an 11 Ω emitter resistor drives 53.7 mA: over the 50 mA top of the read window, under the 55 mA absolute maximum, and the text says which is which', () => {
    const e = open('R-2'); const w = tk(e).board.wires.find((x) => !x.fixed && x.path[0]![0] === 19 && x.path[0]![1] === 15)!;
    ok(e, 'deleteWire', w.wid); ok(e, 'addWire', [[20, 15], [2, 15], [2, 14]]); ok(e, 'setValue', 'x4', 11);
    const b = bench(e); expect(b.pass).toBe(false); expect(b.measured.laser * 1000).toBeGreaterThan(50); expect(b.measured.laser * 1000).toBeLessThan(55);
    const why = b.failures.map((f: any) => f.text).join(' ');
    expect(why).toMatch(/top of its read window/); expect(why).toMatch(/absolute maximum is 55 mA/);
  });
});

describe('R-3 television: the B+ filter capacitor and the stored charge', () => {
  const discharge = (e: Engine<NodeState>) => replay(e, dischargeActions(def('R-3')));
  it('opens unplugged with the tube at 25 kV and the filter capacitor at 300 V; every board edit is refused, with the reason', () => {
    const e = open('R-3'); const c = q(e, 'charge');
    expect(c.unplugged).toBe(true); expect(c.touch).toBe(false);
    expect(c.parts.map((p: any) => [p.uid, p.v])).toEqual([['f7', 25000], ['x1', 300]]);
    expect(0.5 * 1e-9 * 25000 ** 2).toBe(0.3125); expect(c.parts[0].joules).toBe(0.313);   // 0.3125 J, said to 3 figures, in the tube (1 nF: a 14-inch funnel, see docs/API-REPAIRS.md)
    expect(no(e, 'deletePart', 'x1')).toMatch(/still holds 25 kV.*300 V/);
    expect(no(e, 'setValue', 'x1', 220e-6)).toMatch(/Discharge each one below 50 V/);
    expect(no(e, 'addWire', [[16, 6], [16, 8]])).toMatch(/still holds/);
    expect(no(e, 'deleteWire', 'xw1')).toMatch(/still holds/);
  });
  it('the arrived board, plugged in, fails the bench on ripple: 106 V peak to peak against 20 V (and B+ 244 V at 207 V mains), and the explainer finds the capacitance gone', () => {
    const e = open('R-3'); ok(e, 'readSafety'); ok(e, 'power', true); ok(e, 'advance', 4);
    const b = bench(e); expect(b.pass).toBe(false);
    expect(b.measured.ripple).toBeGreaterThan(100); expect(b.measured.ripple).toBeLessThan(112);
    const why = b.failures.map((f: any) => f.text).join(' | ');
    expect(why).toMatch(/dried out/); expect(why).toMatch(/marked 220 µF/);
  });
  it('findable with the scope on RAIL: 106 V of ripple and the picture dropping out, against 5.8 V and a steady picture once fixed', () => {
    const e = open('R-3'); ok(e, 'readSafety'); ok(e, 'attachProbe', 1, [22, 2]); ok(e, 'power', true); ok(e, 'advance', 8); ok(e, 'advance', 7);
    const w = tk(e).live.watch!; expect(w[1]! - w[0]!).toBeGreaterThan(95); expect(w[3]!).toBeLessThan(0.999);
    const g = q(e, 'gadget'); expect(g.works).toBe(false); expect(g.note).toMatch(/drops out/);
    const sc = tk(e).live.scope.ch1.slice(-200); expect(Math.max(...sc) - Math.min(...sc)).toBeGreaterThan(95);
    const h = fixed('R-3'); ok(h, 'attachProbe', 1, [22, 2]); ok(h, 'advance', 8); ok(h, 'advance', 7);
    const wh = tk(h).live.watch!; expect(wh[1]! - wh[0]!).toBeLessThan(8); expect(wh[3]).toBe(1);
    const gh = q(h, 'gadget'); expect(gh.works).toBe(true); expect(gh.note).toBe('Steady picture.');
  });
  it('the HV probe drains the tube by the RC law: 1 MΩ x 2 nF = 2 ms; after one frame (1/30 s) it is under 1 V; the 500 V lead and the meter are refused on 25 kV', () => {
    const e = open('R-3'); ok(e, 'readSafety');
    expect(no(e, 'discharge', [14, 7], 'lead')).toMatch(/holds 25 kV.*rated 500 V/);
    expect(no(e, 'setMeter', 'dcv', [[14, 7], [14, 13]])).toMatch(/holds 25 kV/);
    ok(e, 'discharge', [14, 7], 'hv'); ok(e, 'advance', 1);
    expect(tk(e).stored!.f7).toBeLessThan(1); expect(tk(e).stored!.x1).toBeCloseTo(300 * Math.exp(-(1 / 30) / (1e8 * 9.9e-6)), 3);   // the tube is on its own node: the capacitor keeps its charge, less its own 100 MΩ leakage (299.990 V)
    expect(no(e, 'deletePart', 'x1')).toMatch(/still holds 300 V/);
  });
  it('the discharge lead drains the 9.9 µF that is left of the capacitor: tau = 2.2 kΩ x 9.9 µF = 21.8 ms; the meter reads it falling, frame by frame, as backward Euler predicts', () => {
    const e = open('R-3'); ok(e, 'readSafety'); ok(e, 'discharge', [14, 7], 'hv'); ok(e, 'advance', 1); ok(e, 'discharge', null);
    ok(e, 'setMeter', 'dcv', [[16, 4], [16, 6]]);
    ok(e, 'discharge', [16, 4], 'lead');
    // what drains it: the lead, the meter's 10 MΩ and the capacitor's own 100 MΩ leakage in parallel (2199.5 Ω); the dried capacitor is 220 µF x 0.045 = 9.9 µF
    const rPar = 1 / (1 / 2.2e3 + 1 / 1e7 + 1 / 1e8), tau = rPar * 220e-6 * 0.045, h = 1 / 1920, step = 1 / (1 + h / tau), reads: number[] = [];
    for (let k = 0; k < 3; k++) { ok(e, 'advance', 1); reads.push(q(e, 'meter').value); }
    // BE per frame: (1 / (1 + h / tau))^64
    reads.forEach((v, k) => expect(v / (300 * step ** (64 * (k + 1)))).toBeCloseTo(1, 3));
    expect(reads[0]! / (300 * Math.exp(-(1 / 30) / tau))).toBeCloseTo(1.017, 2);   // and within 2 % of the exact exponential at 64 steps per frame
    expect(reads[0]).toBeGreaterThan(50); expect(reads[1]).toBeLessThan(50);     // 66 V after one frame, 14.6 V after two
  });
  it('edits are refused until the meter has read the capacitor under 50 V, then allowed; plugging in with the tool on is refused; plugging in resets the check', () => {
    const e = open('R-3'); ok(e, 'readSafety');
    ok(e, 'discharge', [14, 7], 'hv'); ok(e, 'advance', 1); ok(e, 'discharge', null);
    ok(e, 'discharge', [16, 4], 'lead'); ok(e, 'advance', 8);
    expect(no(e, 'power', true)).toMatch(/Take the discharge tool off/);
    ok(e, 'discharge', null);
    expect(no(e, 'deletePart', 'x1')).toMatch(/Check .* with the meter first/);
    ok(e, 'setMeter', 'dcv', [[16, 4], [16, 6]]); expect(q(e, 'charge').touch).toBe(true);
    ok(e, 'setMeter', 'off'); ok(e, 'swapVariant', 'x1', '400V');
    ok(e, 'power', true); expect(no(e, 'setValue', 'x1', 220e-6)).toMatch(/Unplug the set first/);
    ok(e, 'advance', 8); ok(e, 'advance', 7); ok(e, 'power', false);
    const c = q(e, 'charge');                                                 // it ran: charged again, the tube back at the flyback's 25 kV
    expect(c.parts[0].uid).toBe('f7'); expect(c.parts[0].v).toBe(25000); expect(c.parts[1].v).toBeGreaterThan(280); expect(c.touch).toBe(false);
  });
  it('a bare wire is allowed (it does drain it) but it is the wrong way, and the text says why with the solver\'s numbers', () => {
    const e = open('R-3'); ok(e, 'readSafety'); ok(e, 'discharge', [14, 7], 'hv'); ok(e, 'advance', 1); ok(e, 'discharge', null);
    const r = ok(e, 'discharge', [16, 4], 'wire');
    // the dried capacitor's own ESR limits the surge: tan d 0.15 at 120 Hz over the 9.9 uF left, ESR = 0.15 / (2 pi 120 x 9.9 uF) = 20.1 ohm;
    // 300 V / (0.1 + 20.1) ohm = 14.9 A (not the 3000 A of the wire alone); the lead: 300 V / (2200 + 20.1) ohm = 0.135 A
    const esr = 0.15 / (2 * Math.PI * 120 * 220e-6 * 0.045); expect(esr).toBeCloseTo(20.1, 1);
    expect(r.message).toMatch(/dead short/); expect(r.message).toMatch(/300 V, 0\.445 J/); expect(r.message).toMatch(/up to 14\.9 A/); expect(r.message).toMatch(/20\.1 Ω/); expect(r.message).toMatch(/0\.135 A/);
    expect(r.message).not.toMatch(/3000 A/);
    expect((e.state as NodeState).progress.failureLog.at(-1)!.kind).toBe('charge.short.cap');
    ok(e, 'advance', 1); expect(Math.abs(tk(e).stored!.x1)).toBeLessThan(1e-6);
    const t = open('R-3'); ok(t, 'readSafety'); expect(ok(t, 'discharge', [14, 7], 'wire').message).toMatch(/0\.313 J/);
  });
  it('the ref (discharge, check, a new 220 µF 400 V) passes at all three mains voltages; a 250 V part vents at 253 V; a 47 µF part ripples over 20 V', () => {
    const e = fixed('R-3'); const b = q(e, 'benchResult'); expect(b.pass).toBe(true);
    expect(b.measured.ripple).toBeLessThan(6); expect(b.measuredIn.ripple).toBe('253 V');
    // R10: the row quotes the worst case, 207 V mains (283 V, header of R-3.ts), not the last test run (253 V, 348 V)
    expect(b.measuredIn.mean).toBe('207 V'); expect(Math.abs(b.measured.mean - 283)).toBeLessThan(1.5);
    const lowV = open('R-3'); discharge(lowV); ok(lowV, 'swapVariant', 'x1', '250V'); ok(lowV, 'setValue', 'x1', 220e-6);
    const bl = bench(lowV); expect(bl.pass).toBe(false); expect(bl.failures.map((f: any) => f.text).join(' ')).toMatch(/250 V\) saw 351 V/);
    const small = open('R-3'); discharge(small); ok(small, 'setValue', 'x1', 47e-6);
    const bs = bench(small); expect(bs.pass).toBe(false); expect(bs.measured.ripple).toBeGreaterThan(20);
  });
  it('the safety card lists every step in order and opens first', () => {
    const e = open('R-3'); const card = q(e, 'ticketCard').crt;
    expect(card.firstView).toBe(true); expect(card.lines).toHaveLength(7);
    expect(card.lines.join(' ')).toMatch(/Unplug it.*Wait.*Discharge the tube.*filter capacitor.*meter.*One hand.*charged again/s);
    // a drained tube recovers part of its charge by dielectric absorption (not simulated): the card must say to discharge it again, in the tube's own step
    expect(card.lines[2]).toMatch(/soaks.*back.*again/);
    // 11-30 review (point 6): on a hot chassis the return is the tube's earth braid (outer coating), never "chassis"; the meter is proved on a known live source first
    expect(card.lines[2]).toMatch(/earth braid/);
    expect(card.lines.join(' ')).not.toMatch(/to chassis/);
    expect(card.lines[4]).toMatch(/known live source/);
  });
  it('R-3 text names the rail honestly: no "B+" for the 315 V rectified rail; the regulator and line stage draw a steady 150 mA and drop out under 250 V', () => {
    const r3 = Object.entries(repairsEn).filter(([k]) => /R-3|crt|charge\.|rep\.crt/.test(k));
    for (const [k, v] of r3) expect(v, k).not.toMatch(/B\+/);
    expect(repairsEn['ticket.R-3.onboard']).toMatch(/regulator and line stage/); expect(repairsEn['ticket.R-3.onboard']).toMatch(/150 mA/); expect(repairsEn['ticket.R-3.onboard']).toMatch(/250 V/);
    for (const k of ['coach.R-3.s1', 'coach.R-3.s2', 'charge.tool.on.ok']) expect(repairsEn[k], k).not.toMatch(/chassis/);
  });
  it('the brief does not claim the dried capacitor held 300 V for hours: its own 100 MΩ leakage on 9.9 µF gives tau = 990 s', () => {
    const x1 = def('R-3').fault!.parts[0]!; const cap = REPAIR_PARTS.find((p) => p.id === x1.partId)!;
    const tau = (cap.model as { rbleed: number }).rbleed * x1.value! * x1.drift!;
    expect(tau).toBeCloseTo(990, 0);                                          // after 3 h on its own: 300 x exp(-10800 / 990) = 5 mV, not 300 V
    expect(repairsEn['ticket.R-3.brief']).not.toMatch(/this morning|hours ago|yesterday/);
    expect(repairsEn['ticket.R-3.brief']).toMatch(/just been unplugged/);
  });
});

describe('determinism', () => {
  it.each([['R-1'], ['R-2'], ['R-3']])('%s: two ref replays give the same bench, gadget and stored charge', (id) => {
    const snap = (e: Engine<NodeState>) => JSON.stringify([q(e, 'benchResult').measured, (ok(e, 'advance', 4), q(e, 'gadget')), tk(e).stored ?? null]);
    expect(snap(fixed(id))).toBe(snap(fixed(id)));
  });
  it('R-3: clearing the fault while charged is refused at the first action', () => {
    const e = open('R-3'); ok(e, 'readSafety');
    const first = clearFaultActions(def('R-3'))[0]!; expect(no(e, first.name, ...(first.args ?? []))).toMatch(/still holds/);
  });
});
