// H3 (hand play): result rows printed "1.04 %" for a time (3-1) and "287 µA" for a time (3-3): the unit was guessed from the words of the row's name.
// The engine now gives every measured row its unit from what is measured, and this table holds it to the kind of quantity for every level.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { newTicketProgress, type NodeState } from './state';

const KIND: Record<string, string> = { crossingTime: 's', riseTime: 's', settlingTime: 's', fallTime: 's', freq: 'Hz', energy: 'J', thd: '%', crossingCount: 'count' };
const byProbe = (p: string): string => ({ i: 'A', p: 'W', v: 'V' } as Record<string, string>)[p.trim().toLowerCase()[0] ?? 'v']!;
function card(id: string): any {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) if (d.id !== id) st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 };
  e.setState(st);
  expect(e.act('openTicket', [id]).ok, `open ${id}`).toBe(true);
  return e.q('ticketCard', []);
}
describe('every measured row carries the unit of what it measures', () => {
  for (const d of LEVEL_DEFS) {
    const rows = (d.bench.specs as any[]).filter((s) => ['level', 'metric', 'band'].includes(s.kind) && d.bench.names[s.id]);
    if (rows.length === 0) continue;
    it(`${d.id}: ${rows.map((s) => s.id).join(', ')}`, () => {
      const specs = card(d.id).specs as { id: string; unit?: string }[];
      for (const s of rows) {
        const got = specs.find((x) => x.id === s.id);
        if (!got) continue;   // an exam hides its level and metric rows until the predictions are in
        const want = s.kind === 'metric' ? (KIND[s.metric] ?? byProbe(s.probe)) : byProbe(s.probe);
        expect(got.unit, `${d.id} row ${s.id} (${s.kind} ${s.metric ?? ''} ${s.probe})`).toBe(want);
      }
    });
  }
  it('the two rows from the hand play: 3-1 and 3-3 times are seconds, the 3-3 steady current is amps', () => {
    const u = (id: string, row: string): string | undefined => (card(id).specs as any[]).find((x) => x.id === row)?.unit;
    expect(u('3-1', 'tcross')).toBe('s'); expect(u('3-3', 'tpull')).toBe('s'); expect(u('3-3', 'isteady')).toBe('A');
  });
});
