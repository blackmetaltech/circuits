// H14 (hand play 5-5): "RB = 568 kohm ... check the two resistor values" on an exam whose answer is RB = 565 kohm. The bin does offer 565 kohm (the engine snaps nothing); 568 kohm was the explainer ADDING
// the 565 k and the 3 k it found between the same two nodes (a mis-wire), and it printed the card's own 565 k when RB was missing. Resistors between the same nodes are in parallel, and a leg that
// is not where the card puts it is named. Also: every level's reference parts are buildable from the values the bin offers (the player cannot set any other).
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { allowedValues, getDef } from './board';
import { newTicketProgress, type NodeState } from './state';

const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
function open(id: string): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) if (d.id !== id) st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 };
  e.setState(st); expect(e.act('openTicket', [id]).ok).toBe(true); return e;
}

describe('every level: the reference parts are buildable from the bin (value and rating the player can set)', () => {
  for (const d of LEVEL_DEFS) {
    it(`${d.id}${d.eb ? ' (exam)' : ''}`, () => {
      for (const p of d.ref.parts) {
        const entry = d.bin.find((b) => b.partId === p.partId);
        expect(entry, `${d.id}: ${p.partId} is in the bin`).toBeDefined();
        const dd = getDef(p.partId)!, vals = allowedValues(dd, entry!);
        if (p.value !== null && vals) expect(vals.some((v) => Math.abs(v - p.value!) <= 1e-9 * v), `${d.id}: ${p.partId} ${p.value} is offered (${vals.join(', ')})`).toBe(true);
        const vs = (dd.variants ?? []).map((v) => v.id), allowed = entry!.variants ?? vs;
        expect(allowed.includes(p.variant), `${d.id}: ${p.partId} ${p.variant} is offered`).toBe(true);
      }
    });
  }
});

describe('5-5: the failure text names the real RB and RC, or the leg that is missing', () => {
  const d = def('5-5');
  const P = d.ref.parts.map((p) => [p.partId, p.value, p.variant, p.x, p.y, p.rot, p.flip]);
  const run = (parts: unknown[][], wires: unknown[]) => {
    const e = open('5-5'); for (const p of parts) e.act('placePart', p); for (const w of wires) { const r = e.act('addWire', [w]); expect(r.ok, JSON.stringify(w) + ' ' + r.message).toBe(true); }
    for (const [k, v] of Object.entries(d.ref.predictions!)) e.act('predict', [k, v]);
    e.act('runBench', []); return e.q('benchResult', []) as any;
  };
  it('565 k is a value the bin offers and the reference passes', () => { expect(run(P, d.ref.wires).pass).toBe(true); });
  it('RC joined to the base resistor (the hand-play build): no "568 kohm", it says RC is not wired that way', () => {
    const wires = d.ref.wires.filter((w) => JSON.stringify(w) !== JSON.stringify([[11, 6], [11, 8]])).concat([[[11, 6], [8, 6], [8, 4]]] as never);
    const b = run(P, wires), t = b.failures.map((f: any) => f.text).join(' | ');
    expect(b.pass).toBe(false); expect(t).not.toMatch(/568/); expect(t).toMatch(/RC is not wired that way/);
  });
  it('no RB placed: the text does not print the card\'s own 565 k as if it were built', () => {
    const t = run([P[1]!, P[2]!], d.ref.wires).failures.map((f: any) => f.text).join(' | ');
    expect(t).not.toMatch(/RB = 565/); expect(t).toMatch(/RB is not wired that way/);
  });
  it('a wrong value is still worked through with the real numbers', () => {
    const t = run([[P[0]![0], 470e3, ...P[0]!.slice(2)], P[1]!, P[2]!], d.ref.wires).failures.map((f: any) => f.text).join(' | ');
    expect(t).toMatch(/RB = 470 kΩ and RC = 3 kΩ/);
  });
});
