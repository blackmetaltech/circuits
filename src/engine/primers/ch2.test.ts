// Chapter 2 concept cards: every number against the educator's hand value (docs/PRIMERS.md section 3) or a closed form of the same model. The engine wins where
// they differ: each difference is stated in the test title.
import { describe, expect, it } from 'vitest';
import { cardOf } from './index';
import type { PrimerStep } from './types';

const step = (card: string, pic: string): PrimerStep => cardOf(card)!.steps.find((s) => s.pic === pic)!;
const v = (card: string, pic: string): Record<string, number> => step(card, pic).values!;
const at = (card: string, pic: string, k: string, x: number) => step(card, pic).demo!.settings.find((s) => s.at[k] === x)!;

describe('chapter 2 cards: c2.divider and c2.loading', () => {
  // The demo resistors changed from the educator's 7.5 k / 3.6 k (3.6 k is 6-5's reference resistor, 7.5 is 2-2's hidden value) to 9.1 k / 3.9 k.
  it('divider_ratio: 9.1 k over 3.9 k gives 1.44 V (hand 1.56 with 7.5 k / 3.6 k) and 0.369 mA; ten times bigger gives the same 1.44 V and a tenth of the current and power', () => {
    const a = at('c2.divider', 'divider_ratio', 'rBottom', 3900).values, b = at('c2.divider', 'divider_ratio', 'rBottom', 39000).values;
    expect(a.out).toBeCloseTo(4.8 * 3.9 / 13, 2); expect(b.out).toBe(a.out);
    expect(a.ma).toBeCloseTo(4.8 / 13, 3); expect(b.ma * 10).toBeCloseTo(a.ma!, 2); expect(b.mw! * 10).toBeCloseTo(a.mw!, 1);
    expect(step('c2.divider', 'divider_ratio').formula).toBe('Vout = Vin × R2 / (R1 + R2)');
  });
  it('parallel_r: 36 k beside 3.9 k act like 3.52 k (hand 3.27 k with 3.6 k)', () => { expect(v('c2.loading', 'parallel_r').rpKohm).toBeCloseTo(36 * 3.9 / 39.9, 2); });
  it('loaded_divider: 36 k pair 2.29, 1.60, 0.43 V and 3.9 k pair 2.39, 2.28, 1.60 V under 360 k, 36 k, 3.9 k (hand 0.40 and 2.29 with 3.6 k); 2.40 V unloaded', () => {
    const o = (l: number) => at('c2.loading', 'loaded_divider', 'load', l).values;
    expect(o(0)).toEqual({ outBig: 2.4, outSmall: 2.4 });
    expect([360000, 36000, 3900].map((l) => o(l).outBig)).toEqual([2.29, 1.6, 0.427]);
    expect([360000, 36000, 3900].map((l) => o(l).outSmall)).toEqual([2.39, 2.28, 1.6]);
  });
});

describe('chapter 2 cards: c2.length and c2.bridge', () => {
  it('wire_length: 1.86, 3.72 and 5.58 ohm at 30, 60 and 90 cm of a 6.2 ohm wire (the hand 3.6 ohm wire at 25, 50, 100 cm clashed with 6-5 and with the 100 ohm of other jobs); per_metre quotes 0.36', () => { expect(v('c2.length', 'wire_length')).toEqual({ r30: 1.86, r60: 3.72, r90: 5.58 }); expect(v('c2.length', 'per_metre').opm).toBe(0.36); });
  it('null: the needle reads zero at 63.7 cm (R over X is l over 100 - l, 16 / 9.1; the wire does not enter), swings opposite ways either side, and the demo has a setting every 0.5 cm', () => {
    const l = v('c2.bridge', 'null').balanceCm; expect(l).toBeCloseTo(63.7, 1); expect(l).toBeCloseTo(100 * 16 / 25.1, 1);
    const d = step('c2.bridge', 'null').demo!; expect(d.settings.length).toBe(201);
    expect(at('c2.bridge', 'null', 'l', 50).values.needle!).toBeLessThan(0); expect(at('c2.bridge', 'null', 'l', 75).values.needle!).toBeGreaterThan(0);
    expect(Math.abs(at('c2.bridge', 'null', 'l', 63.5).values.needle!)).toBeLessThan(150);   // microamps: a 0.2 cm slip is small against the 7000 at the end
    expect(step('c2.bridge', 'ratio').formula).toBe('R / X = l / (100 cm − l)');
  });
  it('the text names the metre bridge and the microamp, as the educator\'s notes ask', () => {
    expect(step('c2.bridge', 'metre_bridge').text).toMatch(/slide wire one metre long/); expect(step('c2.bridge', 'metre_bridge').text).toMatch(/This is a metre bridge/); expect(step('c2.bridge', 'null').text).toMatch(/µA, millionths of an amp/);
  });
});

describe('chapter 2 cards: c2.thevenin and c2.gradient', () => {
  // The box changed from 3.6 k / 7.5 k (clashes) to 3.9 k / 9.1 k: Vopen 3.36 V, Ishort 0.923 mA, Rth 3.64 k (hand 3.24 V, 3.34 k).
  it('open_short and copy: Vopen = 4.8 x 9.1 / 13, Rth = (3.9 k beside 9.1 k) + 910; the copy reads what the box reads under every load', () => {
    const o = v('c2.thevenin', 'open_short'); expect(o.vopen).toBeCloseTo(4.8 * 9.1 / 13, 2); const rth = 3.9 * 9.1 / 13 + 0.91;
    expect(o.ishortMa).toBeCloseTo(o.vopen! / rth, 2); expect(v('c2.thevenin', 'copy').rthKohm).toBeCloseTo(rth, 2);
    const c = (l: number) => at('c2.thevenin', 'copy', 'load', l).values;
    expect(c(3900).box).toBeCloseTo(o.vopen! * 3.9 / (3.9 + rth), 2);
    for (const l of [0, 36000, 3900, 360]) expect(c(l).copy).toBe(c(l).box);
    expect(step('c2.thevenin', 'copy').formula).toBe('R = Vopen / Ishort');
  });
  // Driver 2.4 V, rheostat 2.7 ohm (hand 3.6: clashes with 6-5), wire 9.1 ohm, test cell 1.2 V / 0.36 ohm, 3.9 ohm across it (hand 3.6): gradient 0.0184 V/cm, balance 64.8 / 59.4 cm.
  it('pot_balance: gradient = I x 9.1 / 100 with I = 2.4 / 11.8 (hand 0.0172 with the 3.6 ohm rheostat); balance at E / k open and at the terminal voltage / k with 3.9 ohm across the cell', () => {
    const p = v('c2.gradient', 'pot_balance'), k = 2.4 / 11.8 * 9.1 / 100;
    expect(p.gradient).toBeCloseTo(k, 3); expect(p.gradient! * p.l1!).toBeCloseTo(1.2, 1); expect(p.gradient! * p.l2!).toBeCloseTo(1.2 * 3.9 / 4.26, 1);
    expect(p.l1!).toBeGreaterThan(p.l2!); expect(step('c2.gradient', 'pot_balance').demo!.settings.length).toBe(201);
    expect(step('c2.gradient', 'pot_lengths').formula).toBe('E = k × l1     V = k × l2');
  });
});
