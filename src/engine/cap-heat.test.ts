// R15 (11-30, BUGS.md): a capacitor's heat is the loss in its ESR, i^2 x ESR, not v x i. v x i is the rate its stored energy (1/2 C V^2) changes: it goes in
// at the inrush and comes back out on discharge, and over a steady cycle averages zero. Counted as heat, R-3's correct 220 µF 400 V part smoked on a 253 V
// cold start ("dissipated 672 W, 126 C") and sat at 70 C a fraction of a second after the 230 V power-on.
// HAND CALCULATION, 253 V cold start: stored 1/2 x 220 µF x 357^2 = 14.0 J. Charged through the 4.7 Ω surge resistor, the diodes and the cap's own ESR
// (tan d 0.15 at 120 Hz: 0.15 / (2 pi 120 x 220 µF) = 0.90 Ω), the ESR takes its share of an equal 14 J lost on the way: at most 14 x 0.90 / (0.90 + 4.7)
// = 2.3 J. A can that size holds on the order of 10 J/K: a fraction of a degree. In steady running the ripple current (about 0.4 A rms) gives 0.4^2 x 0.9 =
// 0.15 W. In the game's thermal model (src/data/parts/repairs.ts: theta 25 K/W, tau 60 s, so 2.4 J/K; live thermalSpeed 6 runs the heat clock 6 x fast, so
// an impulse counts 6 x): steady rise 0.15 W x 25 K/W = 3.8 K; each inrush at most 2.3 J x 6 / 2.4 J/K = 5.8 K. The ref powers on once, the dial's cold
// start is a second inrush: bound 25 + 3.8 + 2 x 5.8 = 40 C. Before R15 it read 69 C after one power-on and smoked (126 C) on the 253 V cold start.
const T_BOUND = 25 + 0.15 * 25 + 2 * ((2.3 * 6) / (60 / 25));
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
  st.progress.upgrades.push('condition-dial');
  e.setState(st);
  expect(e.act('openTicket', [id]).ok).toBe(true);
  return e;
}
const tk = (e: Engine<NodeState>) => (e.state as NodeState).ticket!;
const ok = (e: Engine<NodeState>, name: string, ...args: unknown[]) => { const r = e.act(name, args); expect(r.ok, `${name}: ${r.message}`).toBe(true); return r; };

describe('a capacitor heats by its ESR loss, not by the energy it stores (R15)', () => {
  it('R-3 right fix: after the 230 V power-on the new capacitor stays under the hand-calculated bound (was 69 C)', () => {
    const e = open('R-3'); for (const a of refActions(def('R-3'))) ok(e, a.name, ...(a.args ?? []));
    ok(e, 'advance', 8);
    const x1 = tk(e).board.parts.find((p) => p.partId === 'cap-el-hv')!.uid;
    expect(tk(e).live.smoked).toEqual([]);
    expect(tk(e).live.temps[x1] ?? 25).toBeLessThan(T_BOUND);
  });
  it.each([['230 V'], ['207 V'], ['253 V']])('R-3 right fix: a cold start at %s (the dial resets the rail to 0 V) smokes nothing and the can stays under the hand-calculated bound', (c) => {
    const e = open('R-3'); for (const a of refActions(def('R-3'))) ok(e, a.name, ...(a.args ?? []));
    ok(e, 'setCondition', c); ok(e, 'power', true);
    for (let k = 0; k < 4; k++) ok(e, 'advance', 8);
    const x1 = tk(e).board.parts.find((p) => p.partId === 'cap-el-hv')!.uid;
    expect(tk(e).live.smoked).toEqual([]);
    expect(tk(e).live.temps[x1] ?? 25).toBeLessThan(T_BOUND);
    expect((e.q('gadget') as { works: boolean }).works).toBe(true);
  });
});
