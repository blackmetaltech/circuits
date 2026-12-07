// Hand play of the new repair jobs (docs/look2/audit-1206/BUGS.md, H29 to H38): what a player sees and has to do, through the same actions the bench uses.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { newTicketProgress, type NodeState } from './state';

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
