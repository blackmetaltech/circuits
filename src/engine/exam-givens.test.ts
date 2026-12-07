// H25 (hand play 12-06, 6-7): the tester could not work out the predictions because the brief did not print the numbers (6-7 said "three voltages, each through its own resistor"). Predictions lock,
// so the card must carry every given BEFORE the player locks in. Each exam level lists its `givens` (the quantities its reference prediction is worked from) and the player-visible card text must contain each.
import { describe, expect, it } from 'vitest';
import { LEVEL_DEFS } from '../data/levels';
import { en } from '../locales/en';

const exams = LEVEL_DEFS.filter((d) => d.eb === true);
const card = (id: string): string => String(en[`ticket.${id}.brief`] ?? '');
const norm = (s: string): string => s.replace(/ /g, ' ').replace(/−/g, '-');

describe('every exam: the card text states what the predictions are worked from', () => {
  it('finds every exam level', () => { expect(exams.map((d) => d.id)).toEqual(['1-5', '2-4', '3-4', '4-5', '5-5', '6-7']); });
  for (const d of exams) {
    it(`${d.id}: givens are listed and every one is in the card text`, () => {
      expect(d.givens?.length ?? 0, `${d.id} lists its givens`).toBeGreaterThanOrEqual(3);
      const t = norm(card(d.id));
      for (const g of d.givens ?? []) expect(t, `${d.id}: "${g}" is on the card`).toContain(g);
    });
    it(`${d.id}: every solder-on source value of the board is given`, () => {
      const t = norm(card(d.id));
      for (const f of d.fixed ?? []) if (f.partId === 'ideal-vsource' || f.partId === 'battery') {
        const v = Math.abs(f.value ?? 0); const s = Number.isInteger(v) ? `${v}` : v.toFixed(1);
        expect(t, `${d.id}: ${f.uid} = ${f.value} V is on the card`).toMatch(new RegExp(`(^|[^0-9.])${s.replace('.', '\\.')}( |\\.0)? ?V`));
      }
    });
  }
  it('6-7: every input, its resistor, Rf and the rails are on the card; the player is told it asks for doubled and tripled', () => {
    const t = norm(card('6-7'));
    for (const g of ['1.0 V', '10 kilohm', '2.0 V', '5 kilohm', '-0.5 V', '20 kilohm', 'Rf = 10 kilohm', '15 V']) expect(t).toContain(g);
    expect(t).toMatch(/doubled/); expect(t).toMatch(/tripled/);
  });
});
