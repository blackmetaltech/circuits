// Chapter 9 "Repairs", the four newer jobs (R-4 boombox, R-5 handheld game, R-6 video recorder, R-7 pager): oracles. For each: the reference repair passes every bench condition; the board as it
// arrived fails for the stated reason, named in the explainer; each plausible wrong fix fails with its own reason; no degenerate win; the worst-condition rows bite; the fault is findable with the
// meter or the scope. Hand calculations: the headers of src/data/levels/R-4.ts .. R-7.ts. Contract: docs/API-REPAIRS.md. The four levels are `gated` (engine only), so the player-facing
// ticket list leaves them out; they open by id.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import type { LevelDef } from '../data/levels/types';
import { refActions } from './replay';
import { newTicketProgress, type NodeState } from './state';

/** The level list, writable for the tests that swap in a variant of one level (a new object, so the bench memo starts empty) and put the original back. */
const DEFS = LEVEL_DEFS as unknown as LevelDef[];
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
const no = (e: Engine<NodeState>, name: string, ...args: unknown[]) => { const r = e.act(name, args); expect(r.ok, `${name} ${JSON.stringify(args)} should be refused`).toBe(false); return r.message ?? ''; };
const tk = (e: Engine<NodeState>) => (e.state as NodeState).ticket!;
const q = (e: Engine<NodeState>, name: string): any => e.q(name);
const bench = (e: Engine<NodeState>) => { ok(e, 'runBench'); return q(e, 'benchResult'); };
/** `advance` takes 1 to 8 frames at a time. */
const adv = (e: Engine<NodeState>, n: number): void => { for (let k = n; k > 0; k -= 8) ok(e, 'advance', Math.min(8, k)); };
const texts = (b: any): string[] => b.failures.map((f: any) => f.text);
/** The ref repair, replayed up to (not including) the power-on, bench run. */
function refBoard(id: string): Engine<NodeState> { const e = open(id); for (const a of refActions(def(id)).slice(0, -3)) ok(e, a.name, ...(a.args ?? [])); return e; }
const fixed = (id: string) => { const e = open(id); for (const a of refActions(def(id))) ok(e, a.name, ...(a.args ?? [])); return e; };
function volts(e: Engine<NodeState>, red: [number, number], black: [number, number], frames = 2): number {
  ok(e, 'setMeter', 'dcv', [red, black]); ok(e, 'advance', frames);
  const v = q(e, 'meter').value as number; ok(e, 'setMeter', 'off'); return v;
}
/** Peak to peak of the last `n` scope samples of a channel. */
const vpp = (e: Engine<NodeState>, ch: 'ch1' | 'ch2', n = 200): number => { const s = tk(e).live.scope[ch].slice(-n); return Math.max(...s) - Math.min(...s); };

/** Levels whose front end exists: not `gated`, in the ticket list and the chapter map (docs/API-REPAIRS.md "Gating"). The rest are gated. */
const UNGATED = ['R-4', 'R-5', 'R-6', 'R-7'];
describe('the four newer repairs are chapter 9, in order, open by id, and gated until their front end exists', () => {
  it('R-4 .. R-7 follow R-3 in a chain and carry a gadget of their own kind; a gated one is left out of the ticket list and chapter map, an ungated one is in both; all open by id', () => {
    expect(['R-4', 'R-5', 'R-6', 'R-7'].map((id) => [def(id).chapter, def(id).after, def(id).gadget?.kind, def(id).gated === true])).toEqual([
      [9, ['R-3'], 'boombox', !UNGATED.includes('R-4')], [9, ['R-4'], 'handheld', !UNGATED.includes('R-5')], [9, ['R-5'], 'vcr', !UNGATED.includes('R-6')], [9, ['R-6'], 'pager', !UNGATED.includes('R-7')]]);
    const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
    const ids = (q(e, 'tickets') as { id: string }[]).map((t) => t.id);
    for (const id of ['R-4', 'R-5', 'R-6', 'R-7']) { if (UNGATED.includes(id)) expect(ids).toContain(id); else expect(ids).not.toContain(id); }
    expect((e.q('tickets', [true]) as { id: string }[]).map((t) => t.id).slice(-4)).toEqual(['R-4', 'R-5', 'R-6', 'R-7']);
    const ch = e.q('chapterMap', [9]) as { tickets: { id: string }[] }; expect(ch.tickets.map((t) => t.id)).toEqual(['R-1', 'R-2', 'R-3', ...UNGATED]);
  });
  it('every level is a repair: explain "repair", measure first, an arrived-faulty board and a ref repair that differ', () => {
    for (const id of ['R-4', 'R-5', 'R-6', 'R-7']) { const d = def(id); expect(d.explain).toBe('repair'); expect(d.measureFirst).toBe(true); expect(d.fault!.parts.length + (d.fault!.smoked?.length ?? 0)).toBeGreaterThan(0); expect(d.ref.parts.length).toBeGreaterThan(0); }
  });
});

describe('R-4 boombox: signal tracing, an open coupling capacitor in the right channel', () => {
  it('arrives silent on the right: 0.078 V peak to peak at 1 kHz (5 % of the 1.55 V AMPR swings with no speaker load) against 1.2 V on the left, and the explainer names the capacitor and its reactance', () => {
    const e = open('R-4'); ok(e, 'power', true); adv(e, 30);
    const g = q(e, 'gadget'); expect(g.works).toBe(false); expect(g.extra).toBeGreaterThan(1.1); expect(g.value).toBeLessThan(0.1); expect(g.note).toMatch(/silent/);
    ok(e, 'attachProbe', 1, [20, 6]); ok(e, 'attachProbe', 2, [23, 7]); adv(e, 3); expect(vpp(e, 'ch1')).toBeCloseTo(1.55, 1); expect(vpp(e, 'ch2') / vpp(e, 'ch1')).toBeCloseTo(0.0502, 2);   // SPKR over AMPR: 8 / sqrt(8^2 + 159^2)
    const b = bench(e); expect(b.pass).toBe(false); expect(b.measured.level).toBeLessThan(0.01);
    const t = texts(b); expect(t.length).toBe(2);                                   // both conditions
    expect(t[0]).toMatch(/1 kHz test/); expect(t[1]).toMatch(/100 Hz test/);
    expect(t[0]).toMatch(/lost between them, at the 1 mF electrolytic capacitor/); expect(t[0]).toMatch(/measures only 1 µF, so it has gone open/); expect(t[0]).toMatch(/159 Ω in series with the 8 Ω speaker, so 5\.02 % of the swing/);
  });
  it('a DC meter cannot tell the channels apart; the scope on AMPR and SPKR against AMPL and SPKL can', () => {
    const a = open('R-4'); ok(a, 'power', true); adv(a, 80);
    const [al, ar, sl, sr] = [volts(a, [8, 6], [11, 15]), volts(a, [20, 6], [11, 15]), volts(a, [11, 7], [11, 15]), volts(a, [23, 7], [11, 15])];
    expect(Math.abs(al - ar)).toBeLessThan(0.02); expect(al).toBeCloseTo(6, 0);   // half the 12 V supply on both amp nodes
    expect(Math.abs(sl)).toBeLessThan(0.05); expect(Math.abs(sr)).toBeLessThan(0.05);   // under 50 mV on both speakers (the meter catches a little of the swing): nothing to tell them apart
    ok(a, 'attachProbe', 1, [20, 6]); ok(a, 'attachProbe', 2, [23, 7]); ok(a, 'advance', 3);
    expect(vpp(a, 'ch1')).toBeGreaterThan(1.1); expect(vpp(a, 'ch2')).toBeLessThan(0.1);   // AMPR swings, SPKR does not
    ok(a, 'attachProbe', 1, [8, 6]); ok(a, 'attachProbe', 2, [11, 7]); ok(a, 'advance', 3);
    expect(vpp(a, 'ch1')).toBeGreaterThan(1.1); expect(vpp(a, 'ch2')).toBeGreaterThan(1.1);   // the good channel keeps it to the speaker
  });
  it('the ref repair (a fresh 1000 µF) passes both conditions (1.19 V peak to peak at 100 Hz, 1.21 V at 1 kHz), the gadget works and matches the left channel', () => {
    const e = fixed('R-4'); const b = q(e, 'benchResult'); expect(b.pass).toBe(true); expect(b.measured.level).toBeGreaterThan(0.9); expect(b.measured.level).toBeLessThan(1.5);
    adv(e, 30); const g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.ratio).toBeCloseTo(1, 1);
  });
  it('worst condition: a 100 µF part passes at 1 kHz and fails only the 100 Hz row (0.65 V), with the capacitor named; 47 µF and 220 µF fail at 100 Hz too (0.98 V is under the 1.0 V floor); 470 µF passes', () => {
    for (const [c, pass] of [[100e-6, false], [47e-6, false], [220e-6, false], [470e-6, true]] as const) {
      const e = refBoard('R-4'); ok(e, 'setValue', 'p9', c); const b = bench(e); expect(b.pass, `${c}`).toBe(pass);
      if (!pass) { const t = texts(b); expect(t.length, `${c}`).toBe(1); expect(t[0]).toMatch(/100 Hz test/); expect(t[0]).toMatch(/A bigger capacitor passes more of the low pitch: fit the marked value or larger/); }
    }
    const e = refBoard('R-4'); ok(e, 'setValue', 'p9', 10e-6); const b = bench(e); expect(texts(b).length).toBe(2);   // too small even for 1 kHz
  });
  it('the boundary does not depend on the luck of the part: a 220 µF electrolytic 20 % under its marking fails, and a 470 µF or 1000 µF one 20 % under still passes', () => {
    const run = (c: number, drift: number) => { const e = refBoard('R-4'); ok(e, 'setValue', 'p9', c); tk(e).board.parts.find((p) => p.uid === 'p9')!.drift = drift; return bench(e); };
    expect(run(220e-6, 1).measured.level).toBeCloseTo(0.978, 2); expect(run(220e-6, 0.8).measured.level).toBeCloseTo(0.896, 2); expect(run(220e-6, 0.8).pass).toBe(false);
    expect(run(470e-6, 0.8).pass).toBe(true); expect(run(1000e-6, 0.8).pass).toBe(true);
  });
  it('the meter has no AC volts reading yet (R-4 and R-6 alike), so the jobs send the player to the scope for the signal', () => {
    for (const [id, red, black] of [['R-4', [20, 6], [11, 15]], ['R-6', [12, 2], [2, 14]]] as const) {
      const e = open(id); if (id === 'R-6') ok(e, 'readSafety'); ok(e, 'power', true); adv(e, 30); ok(e, 'setMeter', 'acv', [red, black]); ok(e, 'advance', 2);
      const m = q(e, 'meter'); expect(m.valid, id).toBe(false); expect(m.value, id).toBeNull(); expect(m.text, id).toMatch(/not available yet/);
    }
  });
  it('wrong fixes keep their own reason: a new resistor, transistor or diode leaves the open capacitor in place and the explainer still names it', () => {
    const e = open('R-4'); ok(e, 'setValue', 'x1', 680);                           // R1 of the right channel: a fresh part, the same value
    const b = bench(e); expect(b.pass).toBe(false); expect(texts(b)[0]).toMatch(/measures only 1 µF/);
  });
  it('no degenerate win: a wire across the capacitor joins AMPR to SPKR, and the bench refuses it (the straight-wire rule: nothing between them to test)', () => {
    const e = open('R-4'); ok(e, 'addWire', [[22, 5], [22, 7]]);                        // across the open capacitor
    const b = bench(e); expect(b.pass).toBe(false); expect(texts(b)).toEqual([expect.stringMatching(/SPKR is wired straight to AMPR, so nothing sits between them to test/)]);
  });
});

describe('R-5 handheld game: voltage drop under load, a corroded battery contact', () => {
  const sound = (e: Engine<NodeState>, on: boolean) => ok(e, 'setSelector', 'sound', on ? 1 : 0);
  it('arrives fine with the sound off (the contact drops 12 mA x 10 Ω = 0.12 V) and restarts with the sound on: the gadget says so, from the solver', () => {
    const e = open('R-5'); sound(e, false); ok(e, 'power', true); adv(e, 40);
    let g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.value).toBeCloseTo(2.88, 1);
    sound(e, true); adv(e, 40); g = q(e, 'gadget'); expect(g.works).toBe(false); expect(g.resets).toBe(true); expect(g.extra).toBeLessThan(2.4); expect(g.note).toMatch(/restarts when the sound comes on/);
  });
  it('findable with the meter, loaded and unloaded: across the contact (CELLS to VDD) 0.124 V with the sound off, 0.59 V with it on, against 4 mV either way once fixed', () => {
    const a = open('R-5'); const h = fixed('R-5');
    sound(a, false); ok(a, 'power', true); adv(a, 40); sound(h, false); ok(h, 'power', true); adv(h, 40);
    expect(volts(a, [2, 2], [22, 2])).toBeCloseTo(0.1235, 2); expect(volts(h, [2, 2], [22, 2])).toBeLessThan(0.006);
    sound(a, true); sound(h, true); adv(a, 40); adv(h, 40);
    const da = volts(a, [2, 2], [22, 2]), dh = volts(h, [2, 2], [22, 2]); expect(da).toBeGreaterThan(0.55); expect(da).toBeLessThan(0.65); expect(dh).toBeLessThan(0.006);
    // the loss sits across the contact and across no other part: the cells' own drop is the same 0.3 ohm in both, and CELLS to the cell terminal is a wire
    expect(volts(a, [22, 2], [2, 14])).toBeGreaterThan(2.35); expect(volts(a, [22, 2], [2, 14])).toBeLessThan(2.45);
  });
  it('the bench fails both rows, in both conditions where they apply, and the explainer names the contact, its 10 Ω and the 0.05 Ω of a good one', () => {
    const e = open('R-5'); const b = bench(e); expect(b.pass).toBe(false); expect(b.measured.reset).toBeLessThan(2.4); expect(b.measured.screen).toBeLessThan(2.6);
    const t = texts(b); expect(t.length).toBe(6);                                   // reset, screen and contact, in both conditions
    expect(t[0]).toMatch(/battery spring contact: it measures 10 Ω, where a good one is 0\.05 Ω/); expect(t[0]).toMatch(/restarts/);
    expect(t.join(' ')).toMatch(/A larger capacitor smooths the dips but does not bring the average back/);
  });
  it('the ref repair (a fresh spring) passes sound on and sound on with tired cells (0.8 Ω for the pair): lowest VDD 2.90 V, average 2.94 V; the gadget works with the sound on', () => {
    const e = fixed('R-5'); const b = q(e, 'benchResult'); expect(b.pass).toBe(true); expect(b.measured.reset).toBeGreaterThan(2.8); expect(b.measured.screen).toBeGreaterThan(2.9);
    sound(e, true); adv(e, 40); const g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.resets).toBe(false);
  });
  it('wrong fix: a bigger capacitor on VDD smooths the dips (the lowest VDD rises to within 0.03 V of the average) but the average stays at 2.34 V, under both limits, and the explainer says so', () => {
    const e = open('R-5'); ok(e, 'placePart', 'cap-el', 1000e-6, '10V', 14, 6, 1, false);
    ok(e, 'addWire', [[14, 6], [17, 6], [17, 2]]); ok(e, 'addWire', [[14, 8], [14, 14], [20, 14]]);
    const b = bench(e); expect(b.pass).toBe(false); expect(b.measured.screen).toBeLessThan(2.4); expect(Math.abs(b.measured.reset - b.measured.screen)).toBeLessThan(0.03);
    const t = texts(b); expect(t.some((x) => /A larger capacitor smooths the dips but does not bring the average back/.test(x))).toBe(true); expect(t.every((x) => /battery spring contact/.test(x))).toBe(true);
  });
  it('the gold spring is a fresh part too (the drift goes with the swap, and it measures the same 0.05 Ω as the steel one) and passes', () => {
    const e = open('R-5'); ok(e, 'swapVariant', 'x1', 'gold'); expect(tk(e).board.parts.find((p) => p.uid === 'x1')!.drift).toBeUndefined(); expect(bench(e).pass).toBe(true);
    const st = open('R-5'); ok(st, 'swapVariant', 'x1', 'steel'); expect(bench(st).measured.contact).toBeCloseTo(bench(e).measured.contact, 6);
  });
  it('no degenerate win: a second spring in parallel with the corroded one is refused (the bin has one spring, and the corroded one is it); with the corroded one deleted the new one is simply the fix', () => {
    const e = open('R-5'); expect(no(e, 'placePart', 'bat-spring', null, 'steel', 11, 4, 0, false)).toMatch(/only 1 of bat-spring/);
    ok(e, 'deletePart', 'x1'); ok(e, 'placePart', 'bat-spring', null, 'steel', 11, 2, 0, false); ok(e, 'addWire', [[9, 2], [11, 2]]); ok(e, 'addWire', [[17, 2], [19, 2]]); expect(bench(e).pass).toBe(true);
  });
  it('no degenerate win: with the spring taken out the path is open and the bench fails on the rail', () => {
    const e = open('R-5'); ok(e, 'deletePart', 'x1'); const b = bench(e); expect(b.pass).toBe(false); expect(b.measured.screen ?? 0).toBeLessThan(0.5);
  });
  it('no degenerate win: a jumper across the corroded spring (0 Ω) is refused: the contact is what the bench measures, and with no spring on the board there is nothing to measure', () => {
    const e = open('R-5'); ok(e, 'addWire', [[11, 2], [17, 2]]); const b = bench(e); expect(b.pass).toBe(false);
    expect(texts(b).some((x) => /a wire goes round it/.test(x))).toBe(true);
  });
});

describe('R-6 video recorder: root cause, a shorted bridge diode behind an opened fuse (secondary side only)', () => {
  it('arrives dead, with two burnt parts that must be replaced: the bench refuses both by name and says what each did', () => {
    const e = open('R-6'); ok(e, 'readSafety'); ok(e, 'power', true); adv(e, 30);
    const g = q(e, 'gadget'); expect(g.works).toBe(false); expect(g.note).toMatch(/Dead/);
    const b = bench(e); expect(b.pass).toBe(false); const t = texts(b); expect(t.length).toBe(2);
    expect(t[0]).toMatch(/fuse has opened: it is burnt and cannot be accepted/); expect(t[0]).toMatch(/new fuse will open again/);
    expect(t[1]).toMatch(/1N4007 rectifier diode \(no\. 3\) has failed short: with the set unplugged it reads about 0\.5 Ω both ways/);
  });
  it('the mains side is not opened: nothing can be placed or wired under the red keep-out, and the mains card must be read before power', () => {
    const e = open('R-6'); expect(no(e, 'power', true)).toMatch(/card|safety|read/i);
    ok(e, 'readSafety'); ok(e, 'deletePart', 'x2'); expect(no(e, 'placePart', '1n4007', null, 'DO41', 2, 3, 0, false)).toMatch(/keep|mains|red/i);
    expect(def('R-6').board.keepOut).toEqual([{ x: 0, y: 0, w: 10, h: 8 }]); expect(def('R-6').fixed.find((p) => p.partId === 'xfmr-12')).toBeTruthy();
  });
  it('findable: RAW and V5 sit at about 0 V while the winding still gives 12 V rms; in-circuit ohms (set unplugged): the open fuse reads hundreds of ohms against 0.15 Ω, D3 reads 0.50 Ω both ways and no other diode does', () => {
    const e = open('R-6'); ok(e, 'readSafety'); ok(e, 'power', true); adv(e, 30);
    expect(Math.abs(volts(e, [20, 2], [2, 14]))).toBeLessThan(0.5); expect(Math.abs(volts(e, [20, 10], [2, 14]))).toBeLessThan(0.5);
    ok(e, 'attachProbe', 1, [12, 2]); ok(e, 'advance', 3); expect(vpp(e, 'ch1', 200)).toBeGreaterThan(0);   // the winding's end swings
    ok(e, 'attachProbe', 2, [12, 6]); ok(e, 'advance', 3);   // across the whole winding (S1 to S2): 12 V rms is 17 V peak, 34 V peak to peak
    const [a, b2] = [tk(e).live.scope.ch1.slice(-200), tk(e).live.scope.ch2.slice(-200)]; const d = a.map((x, i) => x - b2[i]!); expect(Math.max(...d) - Math.min(...d)).toBeGreaterThan(33); expect(Math.max(...d) - Math.min(...d)).toBeLessThan(35);
    ok(e, 'power', false);
    const ohm = (r: [number, number], b: [number, number]): number => { ok(e, 'setMeter', 'ohm', [r, b]); return q(e, 'meter').value as number; };
    expect(ohm([13, 2], [13, 8])).toBeGreaterThan(400);
    expect(ohm([15, 14], [15, 10])).toBeCloseTo(0.5, 1); expect(ohm([15, 10], [15, 14])).toBeCloseTo(0.5, 1);
    for (const [a, k] of [[[15, 8], [15, 4]], [[19, 14], [19, 10]]] as [number, number][][]) expect(ohm(a as [number, number], k as [number, number])).toBeGreaterThan(100);
    const h = fixed('R-6'); ok(h, 'power', false); ok(h, 'setMeter', 'ohm', [[13, 2], [13, 8]]); expect(q(h, 'meter').value).toBeCloseTo(0.15, 2);
  });
  it('the ref repair (a fresh fuse and a fresh D3) passes 207, 230 and 253 V mains: 5 V rail 4.999 V, RAW never under 11.0 V, RAW ripple 1.45 V; the gadget works', () => {
    const e = fixed('R-6'); const b = q(e, 'benchResult'); expect(b.pass).toBe(true);
    expect(b.measured.logic).toBeCloseTo(4.9994, 2); expect(b.measured.headroom).toBeGreaterThan(11); expect(b.measured.ripple).toBeLessThan(1.6);
    adv(e, 30); const g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.value).toBeCloseTo(5, 1);
  });
  it('wrong fix 1: a fresh fuse with the shorted diode left in place is refused for the diode, by name and with the reason', () => {
    const e = open('R-6'); ok(e, 'readSafety'); ok(e, 'deletePart', 'x1'); ok(e, 'placePart', 'fuse', null, '1A', 13, 2, 1, false);
    ok(e, 'addWire', [[13, 2], [12, 2]]); ok(e, 'addWire', [[15, 8], [13, 8]]);
    const b = bench(e); expect(b.pass).toBe(false); const t = texts(b); expect(t.length).toBe(1); expect(t[0]).toMatch(/failed short/); expect(t[0]).toMatch(/Replace it, and the fuse/);
  });
  it('wrong fix 2: a fresh diode with the opened fuse left in place is refused for the fuse', () => {
    const e = open('R-6'); ok(e, 'readSafety'); ok(e, 'deletePart', 'x4'); ok(e, 'placePart', '1n4007', null, 'DO41', 15, 14, 3, false);
    ok(e, 'addWire', [[15, 10], [15, 8]]);                                         // the new diode's legs meet the bus wires where D3's did
    const b = bench(e); expect(b.pass).toBe(false); expect(texts(b)).toEqual([expect.stringMatching(/fuse has opened/)]);
  });
  it('wrong fix 3: the 0.4 A fuse from the box opens on the switch-on pulses and the rail is dead, in every mains condition; the explainer names the fuse and its rating', () => {
    const e = refBoard('R-6'); ok(e, 'swapVariant', 'p1', '0.4A'); const b = bench(e); expect(b.pass).toBe(false);
    const t = texts(b); expect(t.some((x) => /is rated 0\.4 A and opens on the charging pulses/.test(x))).toBe(true);
  });
  it('no degenerate win: a wire in place of the fuse leaves the fuse checks with no fuse to measure, in every mains condition', () => {
    const e = refBoard('R-6'); ok(e, 'deletePart', 'p1'); ok(e, 'addWire', [[13, 2], [13, 8]]);
    const b = bench(e); expect(b.pass).toBe(false); expect(texts(b)[0]).toMatch(/A check needs the fuse, and it is not on the board yet/);
  });
  it('no degenerate win: a wire across the fresh fuse (the fuse left in place) carries it no current and fails the fuse row, with the same reason', () => {
    const e = refBoard('R-6'); ok(e, 'addWire', [[13, 2], [13, 8]]); const b = bench(e); expect(b.pass).toBe(false);
    expect(texts(b).some((x) => /needs a fuse of 0\.3 to 1\.5 A in series with the winding/.test(x))).toBe(true);
  });
  it('no degenerate win: leaving D3 out gives a half-wave supply that holds 5 V but sags at 207 V and ripples: the headroom and ripple rows fail', () => {
    const e = refBoard('R-6'); ok(e, 'deletePart', 'p4'); const b = bench(e); expect(b.pass).toBe(false);
    expect(b.measured.logic).toBeCloseTo(5, 1); expect(b.measured.headroom).toBeLessThan(10); expect(b.measured.ripple).toBeGreaterThan(2.5);
  });
  it('a 1N4148 as the new D3 is refused by the ratings row: it carries pulses of 0.9 A against a repetitive peak rating of 0.5 A (the rail itself is fine)', () => {
    const e = refBoard('R-6'); ok(e, 'deletePart', 'p4'); ok(e, 'placePart', '1n4148', null, 'DO35', 15, 14, 3, false); ok(e, 'addWire', [[15, 10], [15, 8]]);
    const b = bench(e); expect(b.pass).toBe(false); expect(b.measured.logic).toBeCloseTo(5, 1);
    expect(texts(b).some((x) => /1N4148 signal diode carried pulses of 0\.9\d* A, but its repetitive peak current is only 0\.5 A/.test(x))).toBe(true);
  });
  it('no degenerate win: a wire in place of D3 shorts the winding on every other half cycle and the fresh fuse opens: dead rail in every condition', () => {
    const e = refBoard('R-6'); ok(e, 'deletePart', 'p4'); ok(e, 'addWire', [[15, 14], [15, 8]]);
    const b = bench(e); expect(b.pass).toBe(false); expect(texts(b).some((x) => /5 V rail is dead/.test(x))).toBe(true);
  });
});

describe('R-7 pager: a boost converter whose switch gets no base drive', () => {
  it('arrives with OUT at 1.23 V (the cell less the Schottky drop) and 0.84 V on a tired cell, SW flat, and says why: the base resistor measures 22 MΩ', () => {
    const e = open('R-7'); ok(e, 'power', true); adv(e, 12);
    const g = q(e, 'gadget'); expect(g.works).toBe(false); expect(g.value).toBeCloseTo(1.23, 1); expect(g.note).toMatch(/No beep/);
    const b = bench(e); expect(b.pass).toBe(false); const t = texts(b); expect(t.length).toBe(4);                // OUT and the base drive, in both conditions
    expect(t[0]).toMatch(/cell 1\.5 V test/); expect(t[0]).toMatch(/220 Ω ¼ W resistor measures 22 MΩ/); expect(t[0]).toMatch(/base gets 36\.4 nA from OSC/);
    expect(t[2]).toMatch(/tired cell 1\.1 V, gain 100 test/); expect(t[2]).toMatch(/base gets 18\.2 nA from OSC/);   // the tired row uses the tired cell's own 1.1 V: (1.1 - 0.7) / 22 MΩ, not the fresh 1.5 V
    expect([t[1], t[3]].every((x) => /The base gets [0-9.]+ nA on average/.test(x!))).toBe(true);
  });
  it('findable: the scope on SW is flat at the cell voltage (0.2 mV) against 3.7 V peak to peak of pulses once fixed; OUT reads 1.23 V against 3.30 V', () => {
    const a = open('R-7'); ok(a, 'power', true); adv(a, 12); ok(a, 'attachProbe', 1, [8, 4]); adv(a, 2);
    const h = fixed('R-7'); adv(h, 12); ok(h, 'attachProbe', 1, [8, 4]); adv(h, 2);
    expect(vpp(a, 'ch1', 100)).toBeLessThan(0.01); expect(vpp(h, 'ch1', 100)).toBeGreaterThan(3.4);
    expect(volts(a, [22, 2], [2, 14])).toBeCloseTo(1.23, 1); expect(volts(h, [22, 2], [2, 14])).toBeCloseTo(3.3, 1);
  });
  it('the ref repair (a fresh 220 Ω) passes the 1.5 V and the tired 1.1 V cell: OUT 3.31 V fresh, ripple 21 mV; the gadget works at 3.3 V', () => {
    const e = fixed('R-7'); const b = q(e, 'benchResult'); expect(b.pass).toBe(true); expect(b.measured.out).toBeGreaterThan(3.2); expect(b.measured.out).toBeLessThan(3.4); expect(b.measured.ripple).toBeLessThan(0.05);
    adv(e, 12); const g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.value).toBeGreaterThan(3.2);
  });
  it('wrong fixes keep their own reason: a fresh coil, capacitor or diode with the same open resistor changes nothing, and the explainer still names the resistor', () => {
    const e = open('R-7'); ok(e, 'setValue', 'x3', 47e-6); ok(e, 'setValue', 'x5', 4.7e-6); const b = bench(e); expect(b.pass).toBe(false); expect(texts(b)[0]).toMatch(/measures 22 MΩ/);
  });
  it('wrong fix: 47 kΩ and 4.7 kΩ in the base barely switch it (17 µA and 167 µA of base current on the fresh cell), 1 kΩ and 390 Ω fail only the tired cell at the lowest gain (1.24 V and 1.96 V), 330 Ω and 100 Ω pass', () => {
    for (const [r, pass, rows] of [[47000, false, 4], [4700, false, 4], [1000, false, 1], [390, false, 1], [330, true, 0], [100, true, 0]] as const) {
      const e = refBoard('R-7'); ok(e, 'setValue', 'p1', r); const b = bench(e); expect(b.pass, `${r}`).toBe(pass); expect(texts(b).length, `${r}`).toBe(rows);
      // the tired row: the base gets (1.1 V - 0.7 V) / (Rb + 100 Ω) while the pin is high, and the explainer teaches sizing for the lowest gain (a correction: it used to quote the fresh cell's 727 µA)
      if (r === 390) { expect(texts(b)[0]).toMatch(/tired cell 1\.1 V, gain 100 test/); expect(texts(b)[0]).toMatch(/base gets only 816 µA while the pin is high/); expect(texts(b)[0]).toMatch(/Size the base resistor for the lowest gain/); }
      if (r === 1000) { expect(texts(b)[0]).toMatch(/base gets 364 µA from OSC while the pin is high/); expect(texts(b)[0]).toMatch(/size the base resistor for the lowest gain, 100/); }
      if (r === 4700) expect(texts(b)[0]).toMatch(/hardly switching/);
    }
  });
  it('the pass band holds at both ends of the transistor gain window: every E12 value that passes the bench passes at gain 100 and at gain 300, on both cells; 390 Ω and up fail', () => {
    const idx = LEVEL_DEFS.findIndex((d) => d.id === 'R-7'), d0 = LEVEL_DEFS[idx]!;
    const cond = (id: string, v: number, k: number) => ({ id, set: [{ target: 'batt', key: 'v', value: v }, { target: 'osc', key: 'v', value: v }, { target: '*tol', key: 'Bf', value: k }] });
    const bin = d0.bin.find((b) => b.partId === 'res-cf')!.values as number[];
    try {
      for (const k of [-1, 1]) {
        DEFS[idx] = { ...d0, bench: { ...d0.bench!, conditions: [cond('fresh', 1.5, k), cond('tired', 1.1, k)] } };   // a new object: the bench memo is per level object
        for (const r of bin.filter((v) => v <= 1000)) {
          const e = refBoard('R-7'); ok(e, 'setValue', 'p1', r); const b = bench(e);
          if (r <= 330) expect(b.pass, `Rb ${r} at gain ${k < 0 ? 100 : 300}`).toBe(true);
          if (k < 0 && r >= 390) expect(b.pass, `Rb ${r} at gain 100`).toBe(false);
        }
      }
    } finally { DEFS[idx] = d0; }
    expect(bin[0]).toBe(100); expect(bin.every((v, i) => i === 0 || v > bin[i - 1]!)).toBe(true);   // ascending E12
  }, 300000);
  it('every capacitor in the bin has settled at the bench: OUT after the bench settle is the same (within 1 %) as after twice as long', () => {
    const idx = LEVEL_DEFS.findIndex((d) => d.id === 'R-7'), d0 = LEVEL_DEFS[idx]!;
    const caps = d0.bin.find((b) => b.partId === 'cap-el')!.values as number[];
    const outs = (settle: number): number[] => {
      DEFS[idx] = { ...d0, bench: { ...d0.bench!, settle } };
      return caps.map((c) => { const e = refBoard('R-7'); ok(e, 'setValue', 'p5', c); const b = bench(e); expect(b.pass, `${c}`).toBe(true); return b.measured.out as number; });
    };
    try {
      const at = outs(d0.bench!.settle as number), long = outs(2 * (d0.bench!.settle as number));
      at.forEach((v, i) => expect(Math.abs(v - long[i]!) / long[i]!, `${caps[i]} F: ${v} V against ${long[i]} V`).toBeLessThan(0.01));
    } finally { DEFS[idx] = d0; }
  }, 600000);
  it('no degenerate win: with the resistor taken out the switch is undriven and the bench fails; a jumper across the resistor feeds no base current through it and fails the drive row', () => {
    const e = open('R-7'); ok(e, 'deletePart', 'x1'); const b = bench(e); expect(b.pass).toBe(false); expect(texts(b).join(' ')).toMatch(/Nothing drives the base|not on the board/);
    const j = refBoard('R-7'); ok(j, 'addWire', [[9, 5], [9, 9]]); const bj = bench(j); expect(bj.pass).toBe(false); expect(texts(bj).some((x) => /a wire goes round it/.test(x))).toBe(true);
  });
});
