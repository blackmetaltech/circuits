// Chapter 5 concept cards: every number against the educator's hand value (docs/PRIMERS.md section 3) or a closed form of the same model. The engine wins where
// they differ: each difference is stated in the test title and in docs/PRIMERS.md.
import { describe, expect, it } from 'vitest';
import { cardOf } from './index';
import type { PrimerStep } from './types';

const step = (card: string, pic: string): PrimerStep => cardOf(card)!.steps.find((s) => s.pic === pic)!;
const v = (card: string, pic: string): Record<string, number> => step(card, pic).values!;
const at = (card: string, pic: string, k: string, x: number) => step(card, pic).demo!.settings.find((s) => s.at[k] === x)!;
const near = (x: number, hand: number, tol: number): void => { expect(Math.abs(x - hand), `${x} vs ${hand}`).toBeLessThanOrEqual(tol); };

describe('chapter 5 cards: c5.bjt and c5.flyback', () => {
  it('saturation: 16 kohm leaves the transistor half on at 0.32 W (hand: about 0.3 W); 3.9 kohm (moved from 3.6 kohm, another job\'s value, with the control at 4.1 V) saturates it at 0.15 V (hand: about 0.1 V) with the collector current set by the 160 ohm load; every setting has a base current and a collector current that is under the load limit', () => {
    const half = at('c5.bjt', 'saturation', 'rb', 16000).values, sat = at('c5.bjt', 'saturation', 'rb', 3900);
    near(half.watts!, 0.3, 0.03); near(sat.values.vce!, 0.1, 0.06); expect(sat.flags).toEqual(['saturated']); near(sat.values.ic!, 14.4 / 160 * 1000, 1.5);
    expect(at('c5.bjt', 'saturation', 'rb', 91000).flags).toBeUndefined();
    near(half.ic! / half.ib!, 222, 30);   // not saturated: about the gain
    expect(half.vce!).toBeGreaterThan(5);
    const p = step('c5.bjt', 'saturation').plot!; expect(p.x.length).toBeGreaterThanOrEqual(32); for (let i = 1; i < p.y.length; i++) expect(p.y[i]!).toBeLessThanOrEqual(p.y[i - 1]! + 0.01);
    expect(step('c5.bjt', 'base_resistor').formula).toBe('Ib ≈ Ic / 10     Rb = (Vpin − 0.65 V) / Ib');
    expect(step('c5.bjt', 'base_resistor').text).toContain('microcontroller'); expect(step('c5.bjt', 'base_resistor').text).toContain('forced gain of ten');
  });
  it('H16: the saturation text says which demo setting its 0.15 V belongs to, and the demo starts where most of the supply is across the transistor', () => {
    const t = step('c5.bjt', 'saturation'), sat = at('c5.bjt', 'saturation', 'rb', 3900), start = at('c5.bjt', 'saturation', 'rb', 91000);
    const vs = t.demo!.controls[0]!, text = t.text;
    expect(vs.initial, 'the demo starts at its largest resistor').toBe(91000);
    expect(start.values.vce!, 'the bench readout at that moment').toBeGreaterThan(12);
    expect(text).toContain(`${sat.values.vce} V across it`); expect(text).toMatch(/In the demo this is the 3\.9 kΩ setting\. The demo starts at 91 kΩ, where the transistor is barely on and 13(\.\d)? V of the supply is across it\./);
    expect(text).not.toMatch(/\{\w+\}/);
  });
  it('kick: without a diode the stray capacitance lets the switched end rise to the coil\'s I x sqrt(L / C), about 1600 V from 14.4 V (39 mH and 120 pF of stray capacitance, the educator\'s 33 mH and 47 pF equalled other jobs\' values); with a diode across the coil it stays a diode drop above the supply (15.2 V)', () => {
    const k = v('c5.flyback', 'kick'), i = 14.4 / 160, closed = i * Math.sqrt(0.039 / 120e-12);
    near(k.peakNoDiode!, closed, closed * 0.05); near(k.peakWithDiode!, 14.4 + 0.8, 0.5); expect(k.supplyV).toBe(14.4);
    const d = step('c5.flyback', 'kick').demo!; expect(d.controls[0]!.kind).toBe('range'); expect(d.settings.length).toBe(2); expect(d.settings.every((s) => s.plot!.x.length >= 60)).toBe(true);
    expect(step('c5.flyback', 'flyback_loop').formula).toBe('V = L × (change of current) / (time it takes)');
  });
});

describe('chapter 5 cards: c5.mosfet', () => {
  it('fet_curve: the 2N7000 starts to conduct at about 2.3 V (1 mA) and is on within 0.5 V by 3.9 V; 101 gate settings; at 10 V it passes 39.7 mA and drops 0.1 V', () => {
    const c = v('c5.mosfet', 'fet_curve'); near(c.vthOn!, 2.1, 0.4); expect(c.vonFull!).toBeGreaterThan(c.vthOn!); near(c.vdsAtFull!, 0.46, 0.05);
    const d = step('c5.mosfet', 'fet_curve').demo!; expect(d.settings.length).toBe(101);
    const top = at('c5.mosfet', 'fet_curve', 'gate', 10).values; near(top.ma!, 14.4 / 360 * 1000, 0.5); expect(top.vds!).toBeLessThan(0.15);
    expect(at('c5.mosfet', 'fet_curve', 'gate', 1).values.ma!).toBeLessThan(0.001);
    const mid = at('c5.mosfet', 'fet_curve', 'gate', 2.6).values; expect(mid.vds!).toBeGreaterThan(5);   // partly on: it drops volts and heats
  });
  it('fet_range: the datasheet range 0.8 / 2.1 / 3.0 V and the pull-down word', () => {
    const r = v('c5.mosfet', 'fet_range'); expect([r.vtMin, r.vtTyp, r.vtMax]).toEqual([0.8, 2.1, 3]); expect(step('c5.mosfet', 'fet_range').text).toContain('a pull-down'); expect(step('c5.mosfet', 'fet_range').formula).toBe('heat in the FET = I² × Ron');
  });
});

describe('chapter 5 cards: c5.logic and c5.dtl', () => {
  it('logic: two pictures, no demo; the words fan-out, sinking, logic low and NAND are on the card', () => {
    const t = cardOf('c5.logic')!.steps.map((s) => s.text).join(' '); for (const w of ['NAND', 'AND', 'fan-out', 'sinking', 'logic low', 'logic high']) expect(t).toContain(w);
  });
  it('diode_and: P is high only when both inputs are high (3.9 V, the rail moved from 3.6 V); a low input of 0.25 V leaves it 0.78 V above GND (hand: about 0.8 V)', () => {
    const d = step('c5.dtl', 'diode_and').demo!; expect(d.settings.length).toBe(4);
    const p = (a: number, b: number): number => at('c5.dtl', 'diode_and', 'a', a).values.p! && d.settings.find((s) => s.at.a === a && s.at.b === b)!.values.p!;
    near(p(3.9, 3.9), 3.9, 0.01); near(p(0.25, 3.9), 0.8, 0.1); near(p(3.9, 0.25), p(0.25, 3.9), 0.001); expect(p(0.25, 0.25)).toBeLessThan(p(0.25, 3.9));
    expect(v('c5.dtl', 'diode_and').vpOneLow).toBeGreaterThan(0.6);
  });
  it('drops_add: a 1N4148 drops 0.61 V at 1 mA (hand: about 0.65 V per diode)', () => { near(v('c5.dtl', 'drops_add').dropAt1ma!, 0.65, 0.06); expect(step('c5.dtl', 'drops_add').formula).toBe('n diodes in a row: about n × 0.65 V before current flows'); });
});

describe('chapter 5 cards: c5.bias, c5.gain and c5.gm', () => {
  it('stiff_divider: with a 2.7 kohm collector resistor (the educator\'s 3.6 kohm equals another job\'s value) one resistor gives 2.05 / 3.85 / 5.25 mA for gain 100 / 200 / 300 (hand: 1.8 / 3.7 / saturated: the engine\'s first is higher, the third sits at its saturation limit and is flagged); the divider gives 2.12 to 2.24 mA, a 6 % spread (hand: 2.2 to 2.3, about 5 %)', () => {
    const a = [100, 200, 300].map((b) => at('c5.bias', 'stiff_divider', 'bf', b));
    near(a[0]!.values.oneResistor!, 1.8, 0.25); near(a[1]!.values.oneResistor!, 3.7, 0.2); expect(a[2]!.flags).toEqual(['saturated']); expect(a[0]!.flags).toBeUndefined();
    near(a[2]!.values.oneResistor!, (14.4 - 0.2) / 2700 * 1000, 0.25);
    const b = a.map((x) => x.values.divider!); near(b[0]!, 2.2, 0.15); near(b[2]!, 2.3, 0.15); expect((b[2]! - b[0]!) / b[0]!).toBeLessThan(0.08);
    expect((a[1]!.values.oneResistor! - a[0]!.values.oneResistor!) / a[0]!.values.oneResistor!).toBeGreaterThan(0.5);
    expect(step('c5.bias', 'stiff_divider').formula).toBe('resting base voltage ≈ V × R2 / (R1 + R2)'); expect(step('c5.bias', 'coupling').text).toContain('(DC, direct current)');
  });
  it('re_gain: 160 ohm gives gain 15.6 and 620 ohm gives 4.25 (hand: about 21 and 5.7 with a 3.6 kohm collector resistor; 2.7 kohm here, so RC / (RE + re) gives 15.7 and 4.27), both clean; nothing under the emitter gives 164, runs into the limits and distorts about 21 %', () => {
    const g = (r: number) => at('c5.gain', 're_gain', 're', r);
    near(g(160).values.gain!, 15.7, 0.6); near(g(620).values.gain!, 4.27, 0.2); expect(g(160).values.thd!).toBeLessThan(1); expect(g(620).values.thd!).toBeLessThan(1);
    expect(g(0).values.gain!).toBeGreaterThan(100); expect(g(0).values.thd!).toBeGreaterThan(10); expect(g(0).flags).toEqual(['clipped']); expect(g(160).flags).toBeUndefined();
    const r = v('c5.gain', 're_gain'); expect(r.lowBypassed!).toBeLessThan(1.8); expect(r.highBypassed!).toBeGreaterThan(12);
    near(g(160).values.gain!, 2700 / (160 + 0.02585 / 0.0022), 1.5);   // RC / (RE + 26 mV / Ie)
    expect(step('c5.gain', 're_gain').text).toContain('it clips'); expect(step('c5.gain', 'input_r').formula).toBe('signal reaching the stage = source × Rin / (Rsource + Rin)');   // H21: the line belongs to the page it is on (the gain line is in the text of re_gain)
    expect(step('c5.gain', 're_gain').demo!.settings.every((s) => s.plot!.more![0]!.y.length === s.plot!.x.length)).toBe(true);
  });
  it('gm: 15.8 / 71 / 154 mA per volt at 0.4 / 1.8 / 3.9 mA (the educator\'s 0.36, 1.6 and 3.6 mA moved to avoid other jobs\' values; hand I / 25.85 mV: 15.5, 69.6, 150.9; the Early effect adds 2 %)', () => {
    const g = [0.4, 1.8, 3.9].map((i) => at('c5.gm', 'gm', 'ic', i).values);
    [15.5, 69.6, 150.9].forEach((h, k) => near(g[k]!.gm!, h, h * 0.03)); expect(g[0]!.vbe!).toBeLessThan(g[2]!.vbe!);
    expect(step('c5.gm', 'gm').formula).toContain('gm = IC / 25.85 mV'); expect(step('c5.gm', 'labels').text).toContain('Beta');
    expect(step('c5.gm', 'gm').formula).toContain('beta'); expect(step('c5.gm', 'gm').formula).toContain('VBE'); expect(step('c5.gm', 'gm').formula).toContain('VCE');
  });
});
