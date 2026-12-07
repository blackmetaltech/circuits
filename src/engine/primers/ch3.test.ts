// Chapter 3 concept cards: every number against the educator's hand value (docs/PRIMERS.md section 3) or a closed form of the same model. The engine wins where
// they differ: each difference is stated in the test title.
import { describe, expect, it } from 'vitest';
import { cardOf } from './index';
import type { PrimerStep } from './types';

const step = (card: string, pic: string): PrimerStep => cardOf(card)!.steps.find((s) => s.pic === pic)!;
const v = (card: string, pic: string): Record<string, number> => step(card, pic).values!;
const at = (card: string, pic: string, k: string, x: number) => step(card, pic).demo!.settings.find((s) => s.at[k] === x)!;
const near = (x: number, want: number, tol: number): void => { expect(Math.abs(x - want), `${x} vs ${want}`).toBeLessThanOrEqual(tol); };

describe('chapter 3 cards: text is filled and carries the words the jobs use', () => {
  it('no step shows a raw key, and the notes of the educator are in: coulombs, in parallel and in series, chatter, R x C, the megohm', () => {
    for (const id of ['c3.cap', 'c3.rc', 'c3.probe', 'c3.logic', 'c3.filter', 'c3.coil', 'c3.bank', 'c3.energy']) for (const s of cardOf(id)!.steps) expect(`${s.title} ${s.text}`, s.pic).not.toMatch(/primers\./);
    expect(step('c3.cap', 'plates').text).toMatch(/coulombs/); expect(step('c3.bank', 'cap_parallel').text).toMatch(/in parallel/); expect(step('c3.bank', 'cap_series').text).toMatch(/in series/);
    expect(step('c3.logic', 'pullup_bounce').text).toMatch(/chatter/); expect(step('c3.rc', 'tau').text).toMatch(/R x C/); expect(step('c3.probe', 'probe').text).toMatch(/megohm/);
  });
});

describe('chapter 3 cards: c3.cap and c3.rc', () => {
  // Capacitors 39, 62 and 430 uF (hand 33, 68, 330: 33 is 2-3's, 330 is 3-2's 330 nF): the voltage after 0.5 s is I t / C.
  it('fill: 0.36 mA for 0.5 s gives I t / C on 39, 62 and 430 uF (4.62, 2.90, 0.419 V; hand 5.45 and 0.545 V with 33 and 330 uF); a bigger capacitor climbs slower', () => {
    const d = step('c3.cap', 'fill').demo!; expect(d.settings.length).toBe(3);
    for (const c of [39, 62, 430]) near(at('c3.cap', 'fill', 'c', c).values.vEnd!, 0.36e-3 * 0.5 / (c * 1e-6), 0.01);
    const p = at('c3.cap', 'fill', 'c', 39).plot!; for (let i = 1; i < p.y.length; i++) expect(p.y[i]!).toBeGreaterThan(p.y[i - 1]!);
    const q = p.x.findIndex((x) => x >= 0.25); near(p.y[q]! / p.x[q]!, p.y[p.y.length - 1]! / 0.5, 0.05);   // a straight line: half the time, half the voltage
    expect(step('c3.cap', 'electrolytic').formula).toBe('Q = C × V');
  });
  it('tau: R x C is 0.109, 0.245 and 0.51 s with 6.8 uF, and after one time constant the capacitor stands at 63.2 % = 3.03 V of 4.8 V (hand values)', () => {
    const t = [16000, 36000, 75000].map((r) => at('c3.rc', 'tau', 'r', r).values);
    near(t[0]!.tau!, 0.109, 0.001); near(t[1]!.tau!, 0.245, 0.001); near(t[2]!.tau!, 0.51, 0.001);
    for (const x of t) near(x.vTau!, 4.8 * (1 - Math.exp(-1)), 0.02);
    near(v('c3.rc', 'tau').v63!, 3.03, 0.01); near(v('c3.rc', 'tau').pct!, 63.2, 0.1);
    expect(step('c3.rc', 'tau').formula).toBe('τ = R × C   (after τ: 63 % of the way)');
    const m = at('c3.rc', 'tau', 'r', 36000).plot!.marks![0]!; near(m.x, 0.245, 0.001);
  });
});

describe('chapter 3 cards: c3.probe', () => {
  // The big pair is 3.9 M (hand 3.6 M, which is 6-5\'s reference resistor): OUT falls from 2.40 to 2.01 V (hand 2.03).
  it('probe_load: the 10 M probe moves OUT of a 36 k pair by 0.004 V (under a hundredth) and pulls a 3.9 M pair from 2.40 to 2.01 V', () => {
    expect(v('c3.probe', 'probe').rinMohm).toBe(10);
    expect(v('c3.probe', 'probe_load').smallShift).toBeLessThan(0.01);
    const s = at('c3.probe', 'probe_load', 'r', 36000).values, b = at('c3.probe', 'probe_load', 'r', 3900000).values;
    expect(s.off).toBe(2.4); near(b.off, 2.4, 1e-6); near(b.on, 4.8 * (3.9 * 10 / 13.9) / (3.9 + 3.9 * 10 / 13.9), 0.002);
  });
});

describe('chapter 3 cards: c3.logic and c3.filter', () => {
  // Rail 4.2 V, 6.8 nF, resistors 1.6 k, 39 k, 160 k with a 16 k pull-up. The educator\'s 0.68 uF with 1.6 k, 16 k, 160 k never lets a bounce through at all, whatever R: the capacitor
  // empties through R but refills through the 16 k pull-up (time constant 11 ms against 0.1 ms bounces), so OUT crosses once for every R. The engine wins: 6.8 nF.
  it('debounce: a short time constant lets all 9 edges of five bounces through, a long one gives one crossing, late; time constants 0.011, 0.265 and 1.09 ms (R x 6.8 nF)', () => {
    const o = [1600, 39000, 160000].map((r) => at('c3.filter', 'debounce', 'r', r).values);
    expect(o.map((x) => x.crossings)).toEqual([9, 5, 1]);
    near(o[0]!.tau!, 0.0109, 0.0001); near(o[1]!.tau!, 0.265, 0.001); near(o[2]!.tau!, 1.09, 0.01);
    expect(o[0]!.first!).toBeLessThan(0.25); expect(o[2]!.first!).toBeGreaterThan(1.25);   // the last bounce ends at 1.25 ms: only the slow filter waits for it
    expect(v('c3.filter', 'two_paths').halfway).toBeCloseTo(0.693, 3); expect(step('c3.filter', 'two_paths').formula).toBe('time to halfway ≈ 0.69 × R × C');
  });
});

describe('chapter 3 cards: c3.coil', () => {
  // L 39 mH (hand 33: 33 is 2-3\'s), winding 160 ohm: the final current is 30 mA for every drive, tau = L / R total (0.244, 0.122, 0.0813 ms; hand 0.206, 0.103, 0.069).
  it('rl_rise: 4.8 V alone, 9.6 V with 160 ohm and 14.4 V with 320 ohm all reach 30 mA; tau is L / R; the supply power is 0.144, 0.288, 0.432 W (hand values)', () => {
    const q = [4.8, 9.6, 14.4].map((x) => at('c3.coil', 'rl_rise', 'supply', x).values);
    for (const x of q) near(x.ifinal!, 30, 0.01);
    expect(q.map((x) => x.rAdd)).toEqual([0, 160, 320]);
    [4.8, 9.6, 14.4].forEach((s, k) => { near(q[k]!.tau!, 39e-3 / (s / 0.03) * 1000, 0.001); near(q[k]!.power!, s * 0.03, 0.0005); });
    expect(q.map((x) => x.power)).toEqual([0.144, 0.288, 0.432]);
    const p = at('c3.coil', 'rl_rise', 'supply', 4.8).plot!; near(p.marks![0]!.y, 0.632 * 30, 0.4);
    expect(step('c3.coil', 'rl_rise').formula).toBe('τ = L / R   (R: the coil plus anything in series)');
  });
});

describe('chapter 3 cards: c3.bank and c3.energy', () => {
  // 2.7 and 6.8 uF in a row on 14.4 V (hand 3.3 and 6.8: 3.3 is 1-4\'s and 2-1\'s): the smaller takes 10.3 V and the larger 4.09 V, the same charge on each.
  it('cap_series: the voltages divide in inverse proportion to the capacitances and the charges are equal', () => {
    const s = v('c3.bank', 'cap_series'); near(s.v1!, 14.4 * 6.8 / 9.5, 0.02); near(s.v2!, 14.4 * 2.7 / 9.5, 0.02); near(2.7 * s.v1!, 6.8 * s.v2!, 0.1); near(s.v1! + s.v2!, 14.4, 0.01);
    expect(step('c3.bank', 'cap_rules').formula).toBe('side by side: C = C1 + C2     in a row: 1/C = 1/C1 + 1/C2');
  });
  it('half_cv2: 6.8 uF holds 1.10 mJ at 18 V and 4.41 mJ at 36 V, from the integral of v i over the charge; four times the energy at twice the voltage (hand values)', () => {
    const e = v('c3.energy', 'half_cv2'); near(e.e1!, 1.1, 0.01); near(e.e2!, 4.41, 0.02); near(e.e2! / e.e1!, 4, 0.02);
    for (const [x, y] of (() => { const p = step('c3.energy', 'half_cv2').plot!; return p.x.map((x, i) => [x, p.y[i]!] as const); })()) near(y, 0.5 * 6.8e-6 * x * x * 1000, 0.02);
  });
  // 2.7 uF at 36 V shared with an empty 6.8 uF (hand 3.3 uF: 11.8 V, 2.14 mJ to 0.70, heat 1.44): shared 10.2 V, 1.75 mJ to 0.50, heat 1.25 mJ, the same for every switch resistance (2.7, 16, 160 ohm; hand 1, 16, 160).
  it('share_charge: the shared voltage is Q / (C1 + C2); the energy lost is the same heat for every switch resistance', () => {
    for (const r of [2.7, 16, 160]) {
      const x = at('c3.energy', 'share_charge', 'r', r).values;
      near(x.vShared!, 36 * 2.7 / 9.5, 0.05); near(x.before!, 0.5 * 2.7e-6 * 36 * 36 * 1000, 0.01); near(x.heat!, x.before! * 6.8 / 9.5, 0.01); near(x.after!, x.before! - x.heat!, 0.005);
    }
    expect(step('c3.energy', 'share_charge').formula).toBe('E = ½ × C × V²     Q = C × V   (the total Q stays the same)');
  });
});
