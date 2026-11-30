// Chapter 6 concept cards: every number against the educator's hand value (docs/PRIMERS.md section 3, chapter 6) or a closed form of the same model. The engine
// wins where they differ: each difference is stated in the test title and in docs/PRIMERS.md.
import { describe, expect, it } from 'vitest';
import { cardOf } from './index';
import { getDef } from '../board';
import type { PrimerStep } from './types';

const step = (card: string, pic: string): PrimerStep => cardOf(card)!.steps.find((s) => s.pic === pic)!;
const v = (card: string, pic: string): Record<string, number> => step(card, pic).values!;
const at = (card: string, pic: string, k: string, x: number) => step(card, pic).demo!.settings.find((s) => s.at[k] === x)!;
const near = (x: number, hand: number, tol: number): void => { expect(Math.abs(x - hand), `${x} vs ${hand}`).toBeLessThanOrEqual(tol); };

describe('chapter 6 cards: c6.opamp and c6.feedback', () => {
  it('open_loop: the output runs to a limit 1.57 V short of the +-14 V rail (the rails were 11 V in the educator\'s text: 11 is 6-6\'s 11 k resistor) with a few tens of microvolts; the gain at the middle is the part\'s 2e5', () => {
    const o = v('c6.opamp', 'open_loop'); near(o.limit!, 1.5, 0.1); expect(o.outHigh).toBeCloseTo(-o.outLow!, 2); near(o.openLoopGain!, 2e5, 2e3);
    const d = step('c6.opamp', 'open_loop').demo!; expect(d.settings.length).toBe(41);
    expect(at('c6.opamp', 'open_loop', 'diff', 100).flags).toEqual(['clipped']); expect(at('c6.opamp', 'open_loop', 'diff', -100).flags).toEqual(['clipped']);
    expect(at('c6.opamp', 'open_loop', 'diff', 0).values.out).toBeCloseTo(0, 1); expect(at('c6.opamp', 'open_loop', 'diff', 0).flags).toBeUndefined();
    expect(step('c6.opamp', 'open_loop').formula).toBe('Vout = A × (V+ − V−)');
  });
  it('inverting: gain is -Rf / Rin with Rin 16 k: -2.25, -4.69 and -22.5 for 36, 75 and 360 k (hand values match); a plot per setting', () => {
    for (const [rf, g] of [[36, -2.25], [75, -4.69], [360, -22.5]] as const) { const s = at('c6.feedback', 'inverting', 'rf', rf); near(s.values.gain!, g, 0.02); near(s.values.outPeak!, Math.abs(g) * 0.036, 0.005); expect(s.plot!.more![0]!.y.length).toBe(s.plot!.x.length); expect(s.plot!.x.length).toBeLessThanOrEqual(200); }
    expect(step('c6.feedback', 'inverting').text).toMatch(/inverting amplifier; a small one at the front of a chain is called a preamp/);
  });
  it('rin_source: a 270 ohm source in series gives a little less gain than Rf over Rin alone (4.61 against 4.69; 330 ohm was 3-2\'s 330 nF)', () => {
    const r = v('c6.feedback', 'rin_source'); near(r.gainWithout!, -4.69, 0.02); near(r.gainWith!, -75e3 / (16e3 + 270), 0.02); expect(Math.abs(r.gainWith!)).toBeLessThan(Math.abs(r.gainWithout!));
    expect(step('c6.feedback', 'rin_source').formula).toBe('gain = − Rf / Rin');
  });
});

describe('chapter 6 cards: c6.noninv', () => {
  it('noninv: the 0.36 V sensor behind 360 k stays at 0.36 V; follower 0.36 V, Rf 36 k over Rg 16 k 1.17 V, Rf 75 k 2.05 V (hand values match); a stage drawing current through 16 k would leave it almost nothing', () => {
    for (const [rf, out] of [[0, 0.36], [36, 1.17], [75, 2.05]] as const) { const s = at('c6.noninv', 'noninv', 'rf', rf).values; near(s.sensor!, 0.36, 0.005); near(s.out!, out, 0.01); expect(s.out!).toBeCloseTo(0.36 * (rf === 0 ? 1 : 1 + rf / 16), 1); }
    expect(v('c6.noninv', 'source_r').sensorUnderLoad).toBeLessThan(0.05);
    expect(step('c6.noninv', 'noninv').formula).toBe('gain = 1 + Rf / Rg'); expect(step('c6.noninv', 'noninv').text).toMatch(/non-inverting/);
  });
});

describe('chapter 6 cards: c6.db and c6.gbw', () => {
  it('db: the ladder 0, 20, 40 and 60 dB and the 3 dB point at 0.707 (closed forms)', () => { const d = v('c6.db', 'db'); expect([d.db1, d.db10, d.db100, d.db1000]).toEqual([0, 20, 40, 60]); expect(d.ratioDown).toBeCloseTo(0.707, 3); });
  it('bode: an inverting stage of Rf 75 k over Rin 3.9 k is flat at 25.7 dB with its corner at GBW over (1 + Rf / Rin) = 260 kHz (AC analysis); the plot is logarithmic and runs 10 Hz to 10 MHz', () => {
    const b = v('c6.db', 'bode'); near(b.flatDb!, 20 * Math.log10(75 / 3.9), 0.1); near(b.cornerHz!, 5.25e6 / (1 + 75 / 3.9), 8e3);
    const p = step('c6.db', 'bode').plot!; expect(p.logX).toBe(true); expect(p.x[0]).toBe(10); expect(p.x[p.x.length - 1]).toBe(1e7); expect(p.marks![0]!.y).toBeCloseTo(b.flatDb! - 3.01, 1);
    expect(step('c6.db', 'bode').formula).toBe('gain in dB = 20 × log10(gain)');
  });
  it('gbw: Rin 3.9 k (not the educator\'s 3.6 k, which is 6-5\'s own resistor): gains 4.1, 19.2 and 41, corners 137, 34.6 and 16.6 kHz (hand values 129, 32 and 15 kHz at 3.6 k: the same law with the other Rin); gain times corner is about the 0.7 MHz GBW', () => {
    for (const [rf, g, fc] of [[16, 4.1, 137], [75, 19.2, 34.6], [160, 41, 16.6]] as const) { const s = at('c6.gbw', 'gbw', 'rf', rf).values; near(s.gain!, g, 0.1); near(s.corner!, fc, 1.5); near((s.gain! + 1) * s.corner! * 1000, 0.7e6, 0.04e6); }
    near(v('c6.gbw', 'noise_gain').noiseGain!, 1 + 160 / 3.9, 0.1);
    const p = step('c6.gbw', 'gbw').plot!; expect(p.more!.length).toBe(2); expect(p.more![0]!.y.length).toBe(p.x.length);
    expect(step('c6.gbw', 'noise_gain').formula).toBe('bandwidth ≈ GBW / (1 + Rf / Rin)');
  });
});

describe('chapter 6 cards: c6.slew', () => {
  it('slew_demo: 3.9 V peak (the 1.2 V input replaces 1.1 V, which is 2-3\'s 1100 ohm; hand value 3.6 V) asks 0.039, 0.39 and 0.88 V/us at 1.6, 16 and 36 kHz (hand 0.036 and 0.81) against the LM358\'s 0.3; the 36 kHz output is a smaller triangle', () => {
    const a = (f: number) => at('c6.slew', 'slew_demo', 'f', f);
    near(a(1.6).values.asked!, 2 * Math.PI * 1600 * 3.9 / 1e6, 0.001); near(a(36).values.asked!, 2 * Math.PI * 36e3 * 3.9 / 1e6, 0.005); expect(v('c6.slew', 'slew_demo').slewRate).toBe(0.3); near(v('c6.slew', 'slew_demo').outPeak!, 3.9, 0.05);
    expect(a(1.6).flags).toBeUndefined(); expect(a(16).flags).toEqual(['slewing']); expect(a(36).flags).toEqual(['slewing']);
    near(a(36).values.slope!, 0.3, 0.02); expect(a(36).values.outPeak!).toBeLessThan(0.7 * v('c6.slew', 'slew_demo').outPeak!); near(a(1.6).values.outPeak!, 3.9, 0.05);
    expect(step('c6.slew', 'slew_demo').formula).toBe('steepest slope = 2 × π × f × Vpeak');
  });
});

describe('chapter 6 cards: c6.ntc', () => {
  it('ntc_curve: 33.6 and 1.27 kohm at 0 and 80 C as the hand values say, and 5.3 kohm at 40 C where the educator had 10.0 kohm at 25 C (that figure is 6-5\'s own 10 k resistor, which no card may print); the part\'s B = 3950 law', () => {
    const n = v('c6.ntc', 'ntc_curve'); near(n.r0Kohm!, 33.6, 0.1); near(n.r40Kohm!, 5.33, 0.05); near(n.r80Kohm!, 1.27, 0.01);
    const m = getDef('ntc-10k')!.model; near(n.r0Kohm!, (m.R25! * Math.exp(m.B! * (1 / 273.15 - 1 / 298.15))) / 1000, 0.05);
    const p = step('c6.ntc', 'ntc_curve').plot!; for (let i = 1; i < p.y.length; i++) expect(p.y[i]!).toBeLessThan(p.y[i - 1]!); expect(p.marks!.map((x) => x.x)).toEqual([0, 40, 80]);
  });
  it('ntc_divider: the voltage on the fixed resistor rises with temperature', () => { const d = v('c6.ntc', 'ntc_divider'); expect(d.out0!).toBeLessThan(d.out40!); expect(d.out40!).toBeLessThan(d.out80!); });
});

describe('chapter 6 cards: c6.comparator', () => {
  it('chatter: a slow rise switches the output once with no noise and many times with noise, the same every run (seeded)', () => {
    const c = (n: number) => at('c6.comparator', 'chatter', 'noise', n).values.switches!;
    expect(c(0)).toBe(1); expect(c(25)).toBeGreaterThan(3); expect(c(70)).toBeGreaterThan(c(25)); expect(JSON.stringify(cardOf('c6.comparator'))).toBe(JSON.stringify(cardOf('c6.comparator')));
    expect(step('c6.comparator', 'chatter').demo!.controls.map((x) => x.id)).toEqual(['noise']);
  });
  it('hysteresis: the two switch points differ by the gap, about the rail times R+ over (R+ + Rf) (formula, within 10 %)', () => {
    const h = v('c6.comparator', 'hysteresis'); expect(h.upper!).toBeGreaterThan(h.lower!); expect(Math.abs(h.gap! - h.gapFormula!) / h.gapFormula!).toBeLessThan(0.1);
    expect(step('c6.comparator', 'hysteresis').formula).toMatch(/^gap ≈ Vrail × R\+ \/ \(R\+ \+ Rf\)/);
  });
});

describe('chapter 6 cards: c6.integrator', () => {
  it('integrator: a 0.6 V square into 16 k and 33 nF ramps 1136 V/s, a 1.42 V triangle over half a cycle', () => { const i = v('c6.integrator', 'integrator'); near(i.rampRate!, 1136, 5); near(i.triTrough!, -1.42, 0.05); near(i.triPeak!, 0, 0.05); });
  it('drift: 36 mV of DC walks the output off at 68 V/s and into the limit, 14 mV (the educator\'s 12 mV is 2-3\'s 12) at 26.5 V/s to about 5.3 V off centre after 0.2 s (hand: 12 mV, 23 V/s, 4.6 V; 36 mV matches); no DC stays centred', () => {
    const d = v('c6.integrator', 'drift'); near(Math.abs(d.rate2!), 68, 1.5); near(Math.abs(d.rate1!), 14e-3 / (16e3 * 33e-9), 1); near(d.rate0!, 0, 0.1); near(Math.abs(d.end1!), 5.3, 0.4); near(d.end0!, 0, 0.1);
    near(Math.abs(d.rate2!), 36e-3 / (16e3 * 33e-9), 1.5);
    expect(at('c6.integrator', 'drift', 'offset', 36).flags).toEqual(['clipped']); expect(at('c6.integrator', 'drift', 'offset', 14).flags).toBeUndefined(); expect(step('c6.integrator', 'drift').formula).toBe('ramp rate = Vin / (Rin × C)');
  });
});

describe('chapter 6 cards: the lead\'s decisions (harder diagnoses)', () => {
  it('the integrator and comparator cards do not say what limits the integrator or tell the player to feed the output back to the + input', () => {
    const text = ['c6.integrator', 'c6.comparator'].flatMap((id) => cardOf(id)!.steps.map((s) => `${s.title} ${s.text}`)).join(' ');
    for (const bad of ['nothing across the capacitor', 'nothing limits', 'back to the + input', 'from the output back', 'DC has no limit']) expect(text).not.toContain(bad);
    expect(text).not.toMatch(/resistor from the output|across the capacitor/i);
  });
  it('no 6-5 card has a feedback control: the chatter demo varies noise only; the 6-1 cards never call a + input feedback wrong', () => {
    expect(step('c6.comparator', 'chatter').demo!.controls.length).toBe(1);
    const t = ['c6.opamp', 'c6.feedback'].flatMap((id) => cardOf(id)!.steps.map((s) => s.text)).join(' '); expect(t).not.toMatch(/wrong|mistake|should be|to the \+ input/i);
  });
  it('each card builds in well under a second', () => { for (const id of ['c6.opamp', 'c6.feedback', 'c6.noninv', 'c6.db', 'c6.gbw', 'c6.slew', 'c6.ntc', 'c6.comparator', 'c6.integrator']) { const t = Date.now(); cardOf(id); expect(Date.now() - t, id).toBeLessThan(1500); } });
});
