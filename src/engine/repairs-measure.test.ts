// Chapter 9 "Repairs", bug R7 (audit 11-30): "Measure it first" must mean a measurement of the FAULT, before the fix. On R-1 .. R-3 a reading counts toward
// `probed` only when the meter's two leads (or a scope probe, against the scope's ground) sit on two different nodes, the board is still as it arrived (no
// player edit since open; undoing back to the arrived board counts as arrived), and the reading shows something: the set running, or the meter on ohms.
// Before 11-30, fixing first and then putting the leads on (even both on one node) satisfied the rule. Other chapters keep the old rule (their tests).
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { dischargeActions } from './replay';
import { newTicketProgress, type NodeState } from './state';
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
const FIRST = repairsEn['bench.measureFirst.repair']!, UNDO = repairsEn['bench.measureFirst.repair.edited']!;

describe('R7: the repair tickets need a reading of the fault before the fix', () => {
  it('the refusal texts: the plain one, and the one that says what to do after an edit', () => {
    expect(FIRST).toMatch(/^Measure it first/);
    expect(UNDO).toBe('Measure the fault first: undo your change and take a reading on the board as it came in.');
  });

  it('R-1: fix first, then TEST: refused with the undo text; measuring AFTER the fix (two different nodes, powered) does not count', () => {
    const e = open('R-1'); ok(e, 'setValue', 'x1', 680);
    expect(no(e, 'runBench', true)).toBe(UNDO);
    ok(e, 'power', true); ok(e, 'setMeter', 'dcv', [[22, 6], [2, 14]]); ok(e, 'advance', 2);
    expect(tk(e).probed).not.toBe(true);
    expect(no(e, 'runBench', true)).toBe(UNDO);
    expect(no(e, 'runBench', 'auto')).toBe(UNDO);
    // the path R7 was filed on: the leads dragged on after the fix, both on one node (MOT and the motor's + leg). Before 11-30 this unlocked TEST.
    ok(e, 'setMeter', 'off'); ok(e, 'dmmLead', 'red', [22, 6]); ok(e, 'dmmLead', 'black', [22, 8]); ok(e, 'advance', 1);
    expect(no(e, 'runBench', true)).toBe(UNDO);
  });

  it('R-1: both DMM leads on one node never count, even on the arrived board and running', () => {
    const e = open('R-1'); ok(e, 'power', true);
    ok(e, 'dmmLead', 'red', [22, 6]); ok(e, 'dmmLead', 'black', [22, 8]); ok(e, 'advance', 2);   // MOT and the motor's + leg: one node
    expect(tk(e).probed).not.toBe(true);
    expect(no(e, 'runBench', true)).toBe(FIRST);
  });

  it('R-1: DC volts with the player switched off is not a reading; switching on with the leads in place is', () => {
    const e = open('R-1'); ok(e, 'setMeter', 'dcv', [[15, 8], [2, 14]]);
    expect(tk(e).probed).not.toBe(true);
    ok(e, 'power', true); expect(tk(e).probed).toBe(true);
  });

  it('R-1: ohms across R1 with the power off, on the arrived board, is a reading of the fault', () => {
    const e = open('R-1'); ok(e, 'setMeter', 'ohm', [[8, 3], [8, 7]]); expect(tk(e).probed).toBe(true);
    ok(e, 'setMeter', 'off'); ok(e, 'setValue', 'x1', 680);
    expect(e.act('runBench', [true]).ok).toBe(true);
  });

  it('R-1: measure the arrived board, then fix: TEST runs and passes', () => {
    const e = open('R-1'); ok(e, 'power', true); ok(e, 'setMeter', 'dcv', [[15, 8], [2, 14]]); ok(e, 'advance', 2);
    expect(tk(e).probed).toBe(true);
    ok(e, 'setMeter', 'off'); ok(e, 'setValue', 'x1', 680);
    expect(e.act('runBench', [true]).ok).toBe(true); expect((e.q('benchResult') as { pass: boolean }).pass).toBe(true);
  });

  it('R-1: an edit, undone back to the arrived board, then a reading: it counts', () => {
    const e = open('R-1'); ok(e, 'setValue', 'x1', 680); ok(e, 'undo');
    ok(e, 'power', true); ok(e, 'setMeter', 'dcv', [[15, 8], [2, 14]]); ok(e, 'advance', 1);
    expect(tk(e).probed).toBe(true);
    ok(e, 'redo'); expect(e.act('runBench', [true]).ok).toBe(true);
  });

  it('R-1: moving a part away and back by hand is a change undone: the board is as it arrived again', () => {
    const e = open('R-1'); ok(e, 'movePart', 'x2', 5, 9); expect(no(e, 'runBench', true)).toBe(UNDO); ok(e, 'movePart', 'x2', 8, 9);
    ok(e, 'power', true); ok(e, 'setMeter', 'dcv', [[15, 8], [2, 14]]);
    expect(tk(e).probed).toBe(true);
  });

  it('R-2: the scope probe on the arrived board, running, counts (probe against the scope ground); on GND it does not', () => {
    const g = open('R-2'); ok(g, 'power', true); ok(g, 'attachProbe', 1, [2, 14]); ok(g, 'advance', 1);
    expect(tk(g).probed).not.toBe(true);
    const e = open('R-2'); ok(e, 'power', true); ok(e, 'attachProbe', 1, [20, 10]); ok(e, 'advance', 1);
    expect(tk(e).probed).toBe(true);
  });

  it('R-3: the safety check with the meter on the capacitor does not count (it reads stored charge, not the fault); the scope on the running rail does', () => {
    const e = open('R-3');
    for (const a of dischargeActions(def('R-3'))) ok(e, a.name, ...(a.args ?? []));
    expect(tk(e).probed).not.toBe(true);
    ok(e, 'attachProbe', 1, [22, 2]); ok(e, 'power', true); ok(e, 'advance', 2);
    expect(tk(e).probed).toBe(true);
  });

  it('R-3: fixed without a reading of the running set: TEST refuses with the undo text', () => {
    const e = open('R-3');
    for (const a of dischargeActions(def('R-3'))) ok(e, a.name, ...(a.args ?? []));
    ok(e, 'setValue', 'x1', 220e-6);
    expect(no(e, 'runBench', true)).toBe(UNDO);
  });

  it('other chapters keep the old rule: 1-4 counts the leads on the board once, whatever the board', () => {
    const d14 = def('1-4'); expect(d14.measureFirst).toBe(true); expect(d14.measureArrived).toBeUndefined();
    for (const id of ['R-1', 'R-2', 'R-3']) expect(def(id).measureArrived, id).toBe(true);
  });
});
