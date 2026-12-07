// Chapter 1 concept cards: every number against the educator's hand value (docs/PRIMERS.md section 3) or a closed form of the same model. The engine wins where
// they differ: each difference is stated in the test and in docs/PRIMERS.md.
import { describe, expect, it } from 'vitest';
import { cardOf } from './index';
import { getDef } from '../board';
import type { PrimerStep } from './types';

const step = (card: string, pic: string): PrimerStep => cardOf(card)!.steps.find((s) => s.pic === pic)!;
const v = (card: string, pic: string): Record<string, number> => step(card, pic).values!;
const at = (card: string, pic: string, k: string, x: number) => step(card, pic).demo!.settings.find((s) => s.at[k] === x)!;
/** The LED's own law with the catalogue's numbers: V = N Vt ln(I / Is) + I Rs. */
const ledV = (i: number): number => { const m = getDef('led-red-5mm')!.model; return m.N! * 0.02585 * Math.log(i / m.Is!) + i * m.Rs!; };

describe('chapter 1 cards: c1.loop and c1.ohm', () => {
  it('amps: 4.8 V across 750 ohm is 6.4 mA', () => { expect(v('c1.loop', 'amps').ma).toBeCloseTo(6.4, 3); expect(v('c1.loop', 'push').packV).toBe(4.8); });
  it('resistor: 13.3 mA and 3.2 mA (Ohm\'s law)', () => { const r = v('c1.ohm', 'resistor'); expect(Math.abs(r.i1! - 4.8 / 360 * 1000)).toBeLessThan(0.05); expect(r.i3).toBeCloseTo(3.2, 3); });
  it('ohm_volts: 1.6 mA with one cell and 6.4 mA with four; four settings on a straight line through zero', () => {
    const d = step('c1.ohm', 'ohm_volts').demo!;
    expect(d.settings.map((s) => s.values.ma)).toEqual([1.6, 3.2, 4.8, 6.4]);
    expect(d.settings.map((s) => s.values.volts)).toEqual([1.2, 2.4, 3.6, 4.8]);
    const p = step('c1.ohm', 'ohm_volts').plot!;   // dense (audit P1): the curve passes through the four settings and is one straight line through zero
    expect([1.2, 2.4, 3.6, 4.8].map((x) => p.y[p.x.indexOf(x)])).toEqual([1.6, 3.2, 4.8, 6.4]);
    expect(p.x[0]).toBe(0); expect(p.y[0]).toBe(0);
    for (let i = 1; i < p.x.length; i++) expect(p.y[i]! / p.x[i]!).toBeCloseTo(1.3333, 2);
  });
  it('ohm_law: 13.3, 6.4 and 3.2 mA for 360, 750 and 1500 ohm, and twice the resistance gives half the current', () => {
    const s = [360, 750, 1500].map((r) => at('c1.ohm', 'ohm_law', 'r', r).values.ma);
    expect(s[0]).toBeCloseTo(13.3, 1); expect(s[1]).toBeCloseTo(6.4, 3); expect(s[2]).toBeCloseTo(3.2, 3);
    expect(s[1]! / s[2]!).toBeCloseTo(2, 3);
    expect(step('c1.ohm', 'ohm_law').formula).toBe('I = V / R');
  });
});

describe('chapter 1 cards: c1.led', () => {
  it('led_curve: the LED voltage at 1 and 27 mA is the diode law (1.67 and 2.10 V), the rating is 30 mA, and 2.20 V draws about 36 mA and is flagged', () => {
    const c = v('c1.led', 'led_curve');
    expect(c.vlo).toBeCloseTo(ledV(0.001), 2); expect(c.vhi).toBeCloseTo(ledV(0.027), 2);
    expect(c.vlo).toBeCloseTo(1.67, 2); expect(c.vhi).toBeCloseTo(2.1, 2); expect(c.imax).toBe(30);
    const hot = at('c1.led', 'led_curve', 'volts', 2.2); expect(hot.values.ma).toBeCloseTo(36, 0); expect(hot.flags).toEqual(['over_rating']);
    expect(at('c1.led', 'led_curve', 'volts', 2.1).flags).toBeUndefined();
    const d = step('c1.led', 'led_curve').demo!; expect(d.settings.length).toBe(61);
    // the demo reads the same law: I(V) from the model, strictly rising
    const ma = d.settings.map((s) => s.values.ma); for (let i = 1; i < ma.length; i++) expect(ma[i]!).toBeGreaterThan(ma[i - 1]!);
  });
  it('led_loop: KVL and Ohm: 160 ohm 17.6 mA (LED 1.98 V), 360 ohm 8.2 mA (1.85 V), 750 ohm 4.0 mA (1.77 V)', () => {
    for (const [r, ma, vl] of [[160, 17.6, 1.98], [360, 8.2, 1.85], [750, 4.04, 1.77]] as const) {
      const s = at('c1.led', 'led_loop', 'r', r).values;
      expect(s.ma).toBeCloseTo(ma, 1); expect(s.vled).toBeCloseTo(vl, 2);
      expect(s.vled! + s.vres!).toBeCloseTo(4.8, 2); expect(s.vres! / r * 1000).toBeCloseTo(s.ma!, 1);
    }
    expect(step('c1.led', 'led_loop').formula).toBe('I = (Vbattery − VLED) / R');
  });
});

describe('chapter 1 cards: c1.row and c1.tired', () => {
  it('series: one current through a 91 ohm resistor and two LEDs, 11.1 mA (hand value 11.2: the engine wins), each LED 1.89 V', () => {
    const s = v('c1.row', 'series'); expect(Math.abs(s.ma! - 11.2)).toBeLessThan(0.15); expect(Math.abs(s.ma! - (4.8 - 2 * s.vled!) / 91 * 1000)).toBeLessThan(0.15); expect(s.vled).toBeCloseTo(1.89, 2);
  });
  it('parallel: two branches of 8.2 mA make 16.4 mA from the battery', () => { const s = v('c1.row', 'parallel'); expect(s.ibMa).toBeCloseTo(8.2, 1); expect(s.itotMa).toBeCloseTo(2 * s.ibMa!, 1); });
  it('tired: 4.8 V fresh, 4.4 V tired', () => { expect(v('c1.tired', 'tired')).toEqual({ fresh: 4.8, tired: 4.4 }); });
  it('margin: one LED 4.04 to 3.52 mA (12.8 %, hand value 13 %); two LEDs in a row 11.1 to 7.86 mA (29.5 %, hand value 30 %); the smaller share moves more', () => {
    const m = v('c1.tired', 'margin'); expect(m.a1).toBeCloseTo(4.04, 2); expect(m.b1).toBeCloseTo(3.51, 1); expect(m.p1).toBeCloseTo(13, 0);
    expect(m.a2).toBeCloseTo(11.2, 0); expect(m.b2).toBeCloseTo(7.9, 1); expect(Math.abs(m.p2! - 30)).toBeLessThan(1); expect(m.p2!).toBeGreaterThan(2 * m.p1!);
    expect(at('c1.tired', 'margin', 'leds', 2).values.drop).toBe(m.p2);
  });
});

describe('chapter 1 cards: c1.share and c1.power', () => {
  it('share: the bottom 750 ohm gets 3.96, 3.24, 2.40 and 1.60 V under 160, 360, 750 and 1500 ohm; the shares add to 4.8 V', () => {
    for (const [r, vb] of [[160, 3.96], [360, 3.24], [750, 2.4], [1500, 1.6]] as const) { const s = at('c1.share', 'share', 'rTop', r).values; expect(s.vBottom).toBeCloseTo(vb, 2); expect(s.vTop! + s.vBottom!).toBeCloseTo(4.8, 2); expect(Math.abs(s.vBottom! / 750 * 1000 - s.ma!)).toBeLessThan(0.02); }
    expect(v('c1.share', 'share').vb).toBeCloseTo(3.24, 2);
  });
  it('total: 360 + 750 = 1110 ohm drives 4.32 mA', () => { const t = v('c1.share', 'total'); expect(t.rsum).toBe(1110); expect(t.ma).toBeCloseTo(4.8 / 1110 * 1000, 2); expect(step('c1.share', 'total').formula).toBe('in a row: R = R1 + R2'); });
  it('watts: 4.8 V and 36.9 mA make 0.177 W in 130 ohm', () => { const w = v('c1.power', 'watts'); expect(w.ma).toBeCloseTo(36.9, 1); expect(w.watts).toBeCloseTo(0.177, 3); expect(w.watts).toBeCloseTo(w.volts! * w.ma! / 1000, 3); });
  it('rating: 0.064, 0.177 and 0.372 W give 47, 85 and 151 C with theta 340 C/W from the part\'s thermal data; only the last is over the 0.25 W rating', () => {
    expect(getDef('res-cf')!.variants.find((x) => x.id === '0.25W')!.thermal.thetaJA).toBe(340);
    const s = [360, 130, 62].map((r) => at('c1.power', 'rating', 'r', r));
    expect(s.map((x) => x.values.watts)).toEqual([0.064, 0.177, 0.372]);
    expect(s[0]!.values.degC).toBeCloseTo(47, 0); expect(s[1]!.values.degC).toBeCloseTo(85, 0); expect(s[2]!.values.degC).toBeCloseTo(151, 0);
    expect(s.map((x) => x.flags?.[0])).toEqual([undefined, undefined, 'over_rating']);
  });
  it('share_heat: 0.372 W heats the 0.25, 0.5 and 1 W bodies to 151, 88 and 57 C', () => { const h = v('c1.power', 'share_heat'); expect([h.ta, h.tb, h.tc].map((x) => Math.round(x!))).toEqual([151, 88, 57]); expect(step('c1.power', 'share_heat').formula).toBe('P = V × I = I² × R'); });
});

describe('chapter 1 cards: c1.inside and c1.node', () => {
  it('emf: 4.8 V', () => { expect(v('c1.inside', 'emf').emf).toBe(4.8); });
  it('sag: the terminal voltage is EMF minus current times 1.6 ohm; 9.1 ohm gives 4.08 V at 0.449 A; the loads changed from 3.6 and 1.1 to 3.9 and 1.2 ohm (those equal other jobs\' values), so the lowest gives 1.71 A at 2.06 V', () => {
    const d = step('c1.inside', 'sag').demo!; expect(d.controls[0]!.options).toEqual([9.1, 3.9, 2.4, 1.6, 1.2]);
    for (const s of d.settings) { expect(s.values.terminalV).toBeCloseTo(4.8 - 1.6 * s.values.amps!, 2); expect(s.values.lostV).toBeCloseTo(1.6 * s.values.amps!, 2); }
    const lo = at('c1.inside', 'sag', 'load', 1.2).values; expect(lo.amps).toBeCloseTo(1.71, 2); expect(lo.terminalV).toBeCloseTo(2.06, 2);
    const a = at('c1.inside', 'sag', 'load', 9.1).values; expect(a.terminalV).toBeCloseTo(4.08, 2); expect(a.amps).toBeCloseTo(0.449, 3);
    expect(v('c1.inside', 'sag').rInside).toBeCloseTo(1.6, 2);
  });
  it('max_power: the most power is 3.6 W, when the load matches the 1.6 ohm inside', () => {
    const m = step('c1.inside', 'max_power'); expect(m.values!.pmax).toBeCloseTo(3.6, 2); const p = m.plot!; expect(p.x[p.y.indexOf(Math.max(...p.y))]).toBe(1.6); expect(p.marks![0]!.x).toBe(1.6);
  });
  it('node: 3.7 + 1.2 mA in, 4.9 mA out', () => { expect(v('c1.node', 'node')).toEqual({ a: 3.7, b: 1.2, c: 4.9 }); });
  it('node_solve: A at 2.90 V, 11.9 mA in, 8.04 and 3.86 mA out, and the currents add up', () => {
    const n = v('c1.node', 'node_solve'); expect(n.va).toBeCloseTo(2.9, 2); expect(n.iin).toBeCloseTo(11.9, 1); expect(n.io1).toBeCloseTo(8.04, 2); expect(n.io2).toBeCloseTo(3.86, 2); expect(n.io1! + n.io2!).toBeCloseTo(n.iin!, 1);
  });
  it('charging: 0.6 V gives 37.5 mA out of the cell (negative), 1.2 V none, 1.8 V 37.5 mA in, 2.4 V 75 mA in', () => {
    expect([0.6, 1.2, 1.8, 2.4].map((x) => at('c1.node', 'charging', 'supply', x).values.ma)).toEqual([-37.5, 0, 37.5, 75]);
    expect(step('c1.node', 'charging').formula).toMatch(/^I = \(push − cell voltage\) \/ R/);   // H21: the page is about a cell being pushed backwards, not the node law of page one
  });
});
