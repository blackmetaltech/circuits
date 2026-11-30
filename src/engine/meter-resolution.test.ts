// The DMM's display resolution (audit sweep2 2-3-mid: "17.9 nV" on an unpowered board). The solver leaves a residue of 1e-8 V where the exact answer is 0 V; a
// real meter shows 0.000 there. A reading below the meter's resolution is zero: 1 uV on volts, 1 nA on amps.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { refActions } from './replay';
import { newTicketProgress, type NodeState } from './state';

const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
function open(id: string): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) { if (d.id === id) break; st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 }; }
  e.setState(st);
  expect(e.act('openTicket', [id]).ok).toBe(true);
  return e;
}
const act = (e: Engine<NodeState>, name: string, ...args: unknown[]) => { const r = e.act(name, args); expect(r.ok, `${name}: ${r.message}`).toBe(true); };

function reading(id: string, powered: boolean, a: [number, number], b: [number, number]): { value: number; text: string } {
  const e = open(id);
  for (const x of refActions(def(id))) act(e, x.name, ...(x.args ?? []));
  act(e, 'power', powered); act(e, 'setMeter', 'dcv', [a, b]); act(e, 'advance', 3);
  return e.q('meter') as { value: number; text: string };
}

describe('DMM resolution', () => {
  it('2-3 powered, the leads on the supply pad and the pad its wire runs to: 0 V, not 17.9 nV (the solver leaves 1.79e-8 V of wire drop)', () => {
    const m = reading('2-3', true, [2, 2], [14, 2]);
    expect(m.value).toBe(0);
    expect(m.text).toBe('0 V');
  });
  it('5-3 powered, the same: 0 V, not 33.2 nV', () => {
    const m = reading('5-3', true, [2, 1], [22, 6]);
    expect(m.value).toBe(0);
    expect(m.text).toBe('0 V');
  });
  it('a real reading is untouched: 1-1 across its board is 8.97 V, 3-2 across SW is millivolts', () => {
    expect(reading('1-1', true, [2, 2], [8, 2]).text).toMatch(/^8\.9\d V$/);   // the 1-1 supply, 8.97 V across the board
    expect(reading('3-2', true, [2, 2], [2, 8]).text).toMatch(/^\d+(\.\d+)? mV$/);   // 3-2's switch node, tens of millivolts
  });
});
