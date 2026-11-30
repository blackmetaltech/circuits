// Chapter 4 concept cards: every number against the educator's hand value (docs/PRIMERS.md section 3) or a closed form of the same model. The engine wins where
// they differ: each difference is stated in the test title and in docs/PRIMERS.md.
import { describe, expect, it } from 'vitest';
import { cardOf } from './index';
import { getDef } from '../board';
import type { PrimerStep } from './types';

const step = (card: string, pic: string): PrimerStep => cardOf(card)!.steps.find((s) => s.pic === pic)!;
const v = (card: string, pic: string): Record<string, number> => step(card, pic).values!;
const at = (card: string, pic: string, k: string, x: number) => step(card, pic).demo!.settings.find((s) => s.at[k] === x)!;
const near = (x: number, hand: number, tol: number): void => { expect(Math.abs(x - hand), `${x} vs ${hand}`).toBeLessThanOrEqual(tol); };

describe('chapter 4 cards: c4.ac', () => {
  it('sine: the level\'s own mains, 50 Hz, one swing 20 ms; the text says kilohertz', () => {
    expect(v('c4.ac', 'sine')).toEqual({ mainsHz: 50, periodMs: 20 }); expect(step('c4.ac', 'sine').text).toContain('a thousand hertz is a kilohertz, kHz');
  });
  it('rms: 18 V rms peaks at 25.5 V and 36 V rms at 50.9 V (times 1.414), and the steady voltage with the same heat is the rms; 18 V into 160 ohm is 2.03 W', () => {
    const a = at('c4.ac', 'rms', 'vrms', 18).values, b = at('c4.ac', 'rms', 'vrms', 36).values;
    near(a.peak!, 25.5, 0.05); near(b.peak!, 50.9, 0.05); near(a.steady!, 18, 0.02); near(b.steady!, 36, 0.04); near(a.watts!, 18 * 18 / 160, 0.01);
    expect(step('c4.ac', 'transformer').formula).toBe('Vpeak ≈ 1.41 × Vrms     Vout / Vin = turns out / turns in');
  });
});

describe('chapter 4 cards: c4.diode', () => {
  it('diode_iv: the 1N4007 drops 0.63 V at 10 mA and 0.89 V at 1 A (hand: about 0.6 and 0.9), from its own law', () => {
    const d = v('c4.diode', 'diode_iv'); near(d.v10ma!, 0.6, 0.05); near(d.v1a!, 0.9, 0.05);
    const m = getDef('1n4007')!.model, vt = 0.02585, law = (i: number): number => (m.N ?? 1) * vt * Math.log(i / m.Is!) + i * (m.Rs ?? 0);
    near(d.v10ma!, law(0.01), 0.01); near(d.v1a!, law(1), 0.02);
    expect(step('c4.diode', 'diode_iv').plot!.logY).toBe(true);
  });
  it('diode_bridge: the bridge output peaks the input peak minus two diode drops and the winding; the plot has the input and the output', () => {
    const b = v('c4.diode', 'diode_bridge'); near(b.inputPeak!, 25.5, 0.05); expect(b.outputPeak!).toBeLessThan(b.inputPeak! - 1.2); expect(b.outputPeak!).toBeGreaterThan(b.inputPeak! - 2.2);
    const p = step('c4.diode', 'diode_bridge').plot!; expect(p.more!.length).toBe(1); expect(Math.min(...p.more![0]!.y)).toBeGreaterThan(-0.5);
    expect(step('c4.diode', 'diode_bridge').text).toContain('a rectifier');
  });
});

describe('chapter 4 cards: c4.ripple', () => {
  it('reservoir: at 60 mA, 680 / 820 / 2700 uF ripple 0.71 / 0.59 / 0.18 V (the educator\'s 330, 470 and 2200 uF were moved to avoid other jobs\' values; hand estimate I / (2 f C) is 0.88, 0.73, 0.22: the diodes refill before half a cycle, so the engine is 20 % lower); each under the bound and within 30 % of it', () => {
    const r = v('c4.ripple', 'reservoir');
    expect(r.ripple1!).toBeLessThan(r.estimate1!); expect(r.ripple1! / r.estimate1!).toBeGreaterThan(0.7);
    expect(r.ripple2!).toBeLessThan(r.estimate2!); expect(r.ripple2! / r.estimate2!).toBeGreaterThan(0.7);
    expect(r.ripple3!).toBeLessThan(r.estimate3!); expect(r.ripple3! / r.estimate3!).toBeGreaterThan(0.7);
    expect(r.estimate1!).toBeCloseTo(0.06 / (2 * 50 * 680e-6), 2); expect(r.ripple1!).toBeGreaterThan(r.ripple2!); expect(r.ripple2!).toBeGreaterThan(r.ripple3!);
    const d = step('c4.ripple', 'reservoir').demo!; expect(d.settings.map((s) => s.at.uf)).toEqual([0, 680, 820, 2700]);
    expect(d.settings[0]!.values.ripple).toBeGreaterThan(20);   // no capacitor: the output falls to zero between humps
    expect(d.settings.every((s) => s.plot!.x.length >= 90)).toBe(true);
    expect(step('c4.ripple', 'reservoir').text).toContain('smoothing');
  });
  it('rating_margin: with no load the capacitor sits near the peak, and a tenth more mains lifts it a tenth', () => {
    const m = v('c4.ripple', 'rating_margin'); expect(m.noLoadPeak!).toBeGreaterThan(22); expect(m.noLoadPeakHigh! / m.noLoadPeak!).toBeGreaterThan(1.08); expect(m.noLoadPeakHigh! / m.noLoadPeak!).toBeLessThan(1.12);
    expect(step('c4.ripple', 'rating_margin').formula).toBe('ripple ≈ I / (2 × f × C)');
  });
});

describe('chapter 4 cards: c4.zener', () => {
  it('zener_iv: the 1N4733A reads 4.76 V at 5 mA and 5.18 V at 60 mA; a lot more current changes the voltage only a little', () => {
    const z = v('c4.zener', 'zener_iv'); near(z.vzAt5ma!, 4.76, 0.02); near(z.vzAt60ma!, 5.18, 0.02); expect(z.vzAt60ma! - z.vzAt5ma!).toBeLessThan(0.5); expect(z.vzAt5ma! - z.vzAt01ma!).toBeGreaterThan(0.05);
    const p = step('c4.zener', 'zener_iv').plot!; for (let i = 1; i < p.x.length; i++) expect(p.x[i]!).toBeGreaterThanOrEqual(p.x[i - 1]!);   // dense (audit P1): 40+ samples, so two neighbours can round to one value
    expect(p.x[p.x.length - 1]! - p.x[0]!).toBeGreaterThan(0.4);
  });
  it('zener_feed: 14.4 V in with no load puts about 26 mA and 0.13 W in the Zener (hand: 26 mA, 0.13 W); 10.8 V with 16 mA of load leaves it about 1 mA and OUT 4.69 V, under the 4.76 V it reads at 5 mA', () => {
    const idle = at('c4.zener', 'zener_feed', 'vin', 14.4), a = step('c4.zener', 'zener_feed').demo!.settings.find((s) => s.at.vin === 14.4 && s.at.load === 0)!.values;
    near(a.iZ!, 26, 0.5); near(a.pZ!, 0.13, 0.005); near(a.pR!, ((14.4 - a.out!) / 360) ** 2 * 360, 0.002); void idle;
    const b = step('c4.zener', 'zener_feed').demo!.settings.find((s) => s.at.vin === 10.8 && s.at.load === 16)!.values;
    expect(b.iZ!).toBeLessThan(1.5); expect(b.out!).toBeLessThan(v('c4.zener', 'zener_iv').vzAt5ma!);
    near(a.iR! - 0, a.iZ!, 0.01);   // no load: the resistor carries what the Zener takes
    expect(step('c4.zener', 'zener_feed').text).toContain('unregulated');
    expect(step('c4.zener', 'worst_cases').formula).toBe('(Vin − Vz) / R = I load + I Zener');
  });
});

describe('chapter 4 cards: c4.regheat and c4.adj', () => {
  it('theta: at 2.4 W a 60 C/W path puts the chip at 174 C (hand 174) and a 14 C/W path at 63.6 C (the educator\'s 12 C/W equals another job\'s value, so it moved to 14; hand 59), air 30 C; 36 power steps for each of 3 paths', () => {
    const t = v('c4.regheat', 'theta'); near(t.t1!, 174, 0.5); near(t.t3!, 63.6, 0.5);
    const d = step('c4.regheat', 'theta').demo!; expect(d.settings.length).toBe(36 * 3);
    expect(at('c4.regheat', 'theta', 'watts', 4).values.chipC).toBeDefined();
    for (const s of d.settings) near(s.values.chipC!, 30 + s.at.watts! * s.at.theta!, 0.06);
    expect(step('c4.regheat', 'theta').text).toMatch(/junction/); expect(step('c4.regheat', 'theta').text).toMatch(/theta/);
  });
  it('predrop: the chip shuts itself off at the part\'s 150 C', () => { expect(v('c4.regheat', 'predrop').shutdownC).toBe(150); expect(step('c4.regheat', 'predrop').formula).toBe('P = (Vin − Vout) × I     T chip = T air + P × θ'); });
  it('adj_set: 360 / 750 / 1600 ohm for R2 give 2.54 / 3.92 / 6.94 V (hand: about 2.52, 3.89, 6.89: the engine adds a little more through the ADJ current), above 1.25 V x (1 + R2 / R1) every time', () => {
    const o = [360, 750, 1600].map((r) => at('c4.adj', 'adj_set', 'r2', r).values.out!);
    near(o[0]!, 2.52, 0.03); near(o[1]!, 3.89, 0.05); near(o[2]!, 6.89, 0.08);
    [360, 750, 1600].forEach((r, i) => { const plain = 1.25 * (1 + r / 360); expect(o[i]!).toBeGreaterThan(plain); expect(o[i]!).toBeLessThan(plain + 0.1 * r * 1e-3 + 0.05); });
    expect(v('c4.adj', 'adj_reg').vref).toBe(1.25); expect(step('c4.adj', 'adj_reg').text).toContain('its reference');
    expect(v('c4.adj', 'minload').minLoadMa).toBe(3.5); expect(step('c4.adj', 'minload').formula).toBe('Vout = 1.25 V × (1 + R2 / R1) + Iadj × R2');
  });
});
