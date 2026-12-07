// Hand play of the new repair jobs (docs/look2/audit-1206/BUGS.md, H29 to H38): what a player sees and has to do, through the same actions the bench uses.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { newTicketProgress, type NodeState } from './state';
import { PRIMER_DEMO, primerOf } from './primer';

function open(id: string): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) { if (d.id === id) break; st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 }; }
  e.setState(st);
  expect(e.act('openTicket', [id]).ok).toBe(true);
  return e;
}
const ok = (e: Engine<NodeState>, name: string, ...args: unknown[]) => { const r = e.act(name, args); expect(r.ok, `${name} ${JSON.stringify(args)}: ${r.message}`).toBe(true); return r; };
const q = (e: Engine<NodeState>, name: string, ...a: unknown[]): any => e.q(name, a);
const bench = (e: Engine<NodeState>) => { ok(e, 'runBench'); return q(e, 'benchResult'); };
const texts = (b: any): string[] => b.failures.map((f: any) => f.text);

describe('H29 R-5: the spring contact can be found and fitted by hand', () => {
  it('the bin names the spring contact and says what it is (0.05 ohm), for the tile and for the part on the board', () => {
    const e = open('R-5');
    const sb = (q(e, 'shoebox') as any[]).find((f) => f.partId === 'bat-spring');
    expect(sb.name).toBe('Battery spring contact'); expect(sb.valueText).toBe('0.05 Ω');
    expect(q(e, 'ticketCard').shoebox.find((f: any) => f.partId === 'bat-spring').valueText).toBe('0.05 Ω');
    const sp = q(e, 'bench').parts.find((p: any) => p.partId === 'bat-spring'); expect(sp.valueText).toBe('0.05 Ω');
    const cap = (q(e, 'shoebox') as any[]).find((f) => f.partId === 'cap-el'); expect(cap.valueText).toBeUndefined();   // a part with values shows the value stepped on its tile
  });
  it('the hand path: remove the spring (its two wires go with it), fit a new one from the bin, wire both legs, Test passes', () => {
    const e = open('R-5');
    const del = ok(e, 'deletePart', 'x1'); expect(del.message).toMatch(/2 wires/);
    const pl = ok(e, 'placePart', 'bat-spring', null, 'steel', 11, 2, 0, false); expect(pl.message).toMatch(/wire each leg/i);
    const np = q(e, 'bench').parts.find((p: any) => p.partId === 'bat-spring'); expect(np.valueText).toBe('0.05 Ω'); expect(np.pins.map((x: any) => x.pad)).toEqual([[11, 2], [17, 2]]);
    ok(e, 'wire', [9, 2], [11, 2]); ok(e, 'wire', [17, 2], [19, 2]);
    const b = bench(e); expect(texts(b)).toEqual([]); expect(b.pass).toBe(true);
  });
});

describe('H30 R-5: a fitted spring with its legs unwired says the CELLS to VDD path is open, not that GND is missing', () => {
  it('names the open path and the legs, and prints no millivolt noise', () => {
    const e = open('R-5'); ok(e, 'deletePart', 'x1'); ok(e, 'placePart', 'bat-spring', null, 'steel', 11, 2, 0, false);
    const b = bench(e); expect(b.pass).toBe(false);
    const t = texts(b); expect(t[0]).toMatch(/CELLS/); expect(t[0]).toMatch(/VDD/); expect(t[0]).toMatch(/battery spring contact/i); expect(t[0]).toMatch(/leg/);
    expect(t.join(' ')).not.toMatch(/GND pad/); expect(t.join(' ')).not.toMatch(/-?0\.00\d/);
    expect(new Set(t).size).toBe(t.length);   // no sentence said twice
  });
});

describe('H31 R-7: the live pager panel and the Test use one band and agree after a pass', () => {
  it('the gadget band is the out spec band, and a base resistor that passes the bench leaves the pager beeping on both cells', () => {
    const d = LEVEL_DEFS.find((x) => x.id === 'R-7')!;
    const out = d.bench.specs.find((s: any) => s.id === 'out') as any; expect([d.gadget!.lo, d.gadget!.hi]).toEqual([out.lo, out.hi]);
    for (const rb of [220, 330]) {
      const e = open('R-7'); const rbp = q(e, 'board').parts.find((p: any) => p.partId === 'res-cf' && !p.fixed);
      ok(e, 'setValue', rbp.uid, rb); ok(e, 'power', true);
      expect(bench(e).pass, `${rb}`).toBe(true);
      for (const sel of [0, 1]) { ok(e, 'setSelector', 'cell', sel); for (let i = 0; i < 12; i++) ok(e, 'advance', 8); const g = q(e, 'gadget'); expect(g.works, `${rb} ohm, cell ${sel}: ${g.note}`).toBe(true); expect(g.value).toBeGreaterThanOrEqual(out.lo); expect(g.value).toBeLessThanOrEqual(out.hi); expect(g.hi).toBe(out.hi); }
    }
  });
});

describe('H53 R-7: the live panel agrees with the Test after a base resistor is changed while powered (it read 3.94 V, too high, from 1 s of running on)', () => {
  const t = (e: Engine<NodeState>) => (e.state as NodeState).ticket!;
  const run = (e: Engine<NodeState>, steps: number) => { for (let i = 0; i < steps; i++) ok(e, 'advance', 8); return q(e, 'gadget'); };
  it('the hand steps: 220 ohm on, leads on OUT and GND, 330 ohm while powered; the panel holds the Test reading at once and again after more than a second of running', () => {
    const e = open('R-7'); const rb = q(e, 'board').parts.find((p: any) => p.partId === 'res-cf' && !p.fixed);
    ok(e, 'power', true); ok(e, 'setMeter', 'dcv', [[22, 2], [2, 14]]); run(e, 4);
    expect(run(e, 2).works).toBe(false);   // 220 ohm base: silent, OUT 1.23 V
    ok(e, 'setValue', rb.uid, 330);
    const g1 = run(e, 4); expect(g1.works, g1.note).toBe(true);
    // the first second of the run is cheap to cover; to reach 1 s of live time without simulating it, jump the clock (the drive is periodic, so the state at 0.99 s is the state now)
    t(e).live.t = 0.99;
    const out = g1.value;
    for (let i = 0; i < 8; i++) { const g = run(e, 4); expect(g.works, `after ${i}: ${g.note}`).toBe(true); expect(g.value, `after ${i}`).toBeCloseTo(out, 1); }
    ok(e, 'runBench'); expect(q(e, 'benchResult').pass).toBe(true);
    const cold = open('R-7'); const rb2 = q(cold, 'board').parts.find((p: any) => p.partId === 'res-cf' && !p.fixed);
    ok(cold, 'setValue', rb2.uid, 330); ok(cold, 'power', true); const gc = run(cold, 6);
    expect(gc.value).toBeCloseTo(out, 1);   // power cycle and the edit made under power read the same
  });
});

describe('H32 R-4: the live panel reads one tone and the Test plays two; the panel line says so', () => {
  it('the panel reads 1 kHz (green with 220 µF at 1.2 V) while the Test fails at 100 Hz (0.98 V): the gadget band is the Test band, so the line can name the tone', () => {
    const e = open('R-4'); const cap = q(e, 'board').parts.find((p: any) => p.partId === 'cap-el' && !p.fixed);
    ok(e, 'setValue', cap.uid, 220e-6); ok(e, 'power', true); for (let i = 0; i < 30; i++) ok(e, 'advance', 8);
    const g = q(e, 'gadget'); expect(g.works).toBe(true); expect(g.value).toBeGreaterThan(1.1);
    const b = bench(e); expect(b.pass).toBe(false); expect(texts(b).length).toBe(1); expect(texts(b)[0]).toMatch(/100 Hz test/);
    const d = LEVEL_DEFS.find((x) => x.id === 'R-4')!; expect(d.gadget!.lo).toBe((d.bench.specs.find((s: any) => s.id === 'level') as any).lo);
    expect(d.bench.conditions.map((c: any) => c.id)).toEqual(['1 kHz', '100 Hz']); expect((d.supplies.find((s: any) => s.id === 'srcr') as any).f).toBe(1000);   // the live tone
  });
});

describe('H36 R-7 idea card: the coil text agrees with V x t / L', () => {
  it('gives the ideal current V t / L and the solver current, and says why they differ', () => {
    const s = primerOf(LEVEL_DEFS, 'R-7')!.steps.find((x) => x.pic === 'inductor_energy')!;
    const b = PRIMER_DEMO.boost, ideal = (b.vin * b.tOn[2]!) / b.l * 1000;   // 72.7 mA
    expect(s.text).toContain(`${ideal.toFixed(1)} mA`); expect(s.text).toMatch(/69\.\d mA/); expect(s.text).toMatch(/resistance of the coil/);
  });
});

describe('H46: leaving a job in the middle keeps the half-built board for the next visit', () => {
  it('a board edited and left comes back on the next open of the same job, once, and a board left as it arrived parks nothing', () => {
    const e = open('R-5');
    ok(e, 'closeTicket'); expect((e.state as NodeState).progress.parked).toBeUndefined();   // untouched: nothing to keep
    ok(e, 'openTicket', 'R-5');
    ok(e, 'deletePart', 'x1'); ok(e, 'placePart', 'bat-spring', null, 'steel', 11, 2, 0, false); ok(e, 'wire', [9, 2], [11, 2]);
    ok(e, 'closeTicket');
    const r = ok(e, 'openTicket', 'R-5'); expect(r.message).toMatch(/your unfinished board is back/i);
    const b = q(e, 'board'); expect(b.parts.some((p: any) => p.uid === 'x1')).toBe(false); expect(b.parts.some((p: any) => p.partId === 'bat-spring' && p.x === 11)).toBe(true);
    expect(b.wires.some((w: any) => !w.fixed && JSON.stringify(w.path).includes('[9,2]'))).toBe(true);
    ok(e, 'closeTicket'); expect((e.state as NodeState).progress.parked?.['R-5']).toBeDefined();
    ok(e, 'openTicket', 'R-5'); expect(e.act('undo', []).ok).toBe(false);   // the undo history is not kept, only the board
  });
  it('a restart (closeTicket with true: the front end opens the same ticket again from scratch) keeps nothing, and drops what was kept before', () => {
    const e = open('R-5');
    ok(e, 'deletePart', 'x1'); ok(e, 'closeTicket'); expect((e.state as NodeState).progress.parked?.['R-5']).toBeDefined();
    const r = ok(e, 'openTicket', 'R-5'); expect(r.message).toMatch(/unfinished board is back/i);
    ok(e, 'closeTicket', true); expect((e.state as NodeState).progress.parked?.['R-5']).toBeUndefined();   // the kept board went with the restart
    const r2 = ok(e, 'openTicket', 'R-5'); expect(r2.message).not.toMatch(/unfinished board is back/i);
    expect(q(e, 'board').parts.some((p: any) => p.uid === 'x1')).toBe(true);   // a fresh board: the old spring is there
    ok(e, 'deletePart', 'x1'); ok(e, 'closeTicket', true); ok(e, 'openTicket', 'R-5');
    expect(q(e, 'board').parts.some((p: any) => p.uid === 'x1')).toBe(true);   // and a restart of an edited board parks nothing
  });
});

describe('C1 (first-timer 12-08): locked predictions survive leaving a job and coming back', () => {
  const exams = LEVEL_DEFS.filter((d) => d.eb === true || (d.answers ?? []).length > 0);
  it('there are exams to check', () => { expect(exams.length).toBeGreaterThanOrEqual(6); });
  for (const d of exams) {
    it(`${d.id}: the numbers locked before leaving are still locked when the job is opened again, on an untouched board too`, () => {
      const e = open(d.id);
      const ids = [...d.bench.specs.filter((x) => x.kind === 'predict').map((x) => x.id), ...(d.answers ?? []).map((a) => a.id)];
      ids.forEach((id, i) => ok(e, 'predict', id, 1.5 + i));
      ok(e, 'closeTicket');
      ok(e, 'openTicket', d.id);
      const st = (e.state as NodeState).ticket!.predictions;
      expect(Object.keys(st).sort()).toEqual([...ids].sort());
      expect(st[ids[0]!]).toBe(1.5);
      const card = q(e, 'ticketCard'); const shown = [...(card.predictions ?? []), ...(card.answers ?? [])];
      expect(shown.length).toBe(ids.length); expect(shown.every((p: any) => p.entered !== null && p.entered !== undefined)).toBe(true);
      expect(shown.every((p: any) => p.entered !== null && p.entered !== undefined && p.entered !== 0 || p.entered === 0 && false)).toBe(true);
    });
  }
  it('a restart forgets them, and a retry (sit the exam again) is not undone by a reopen', () => {
    const e = open('1-5');
    ok(e, 'predict', 'pva', 2); ok(e, 'closeTicket', true); ok(e, 'openTicket', '1-5');
    expect(Object.keys((e.state as NodeState).ticket!.predictions)).toEqual([]);
    ok(e, 'predict', 'pva', 2); ok(e, 'retryExam'); ok(e, 'closeTicket'); ok(e, 'openTicket', '1-5');
    expect(Object.keys((e.state as NodeState).ticket!.predictions)).toEqual([]);
  });
});
