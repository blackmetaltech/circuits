// Chapter 9 concept cards (query `primer`, docs/API-REPAIRS.md): shape, the required pictures in order, every number finite and from the engine (checked here
// against closed forms of the same models), no demo value equal to a job's own value, the text rules, and determinism.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { getDef } from './board';
import { PRIMER_DEMO, primerOf, type Primer } from './primer';
import type { NodeState } from './state';

const card = (id: string): Primer => primerOf(LEVEL_DEFS, id)!;
const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
const PICS: Record<string, string[]> = { 'R-1': ['capstan', 'motor_speed', 'follower'], 'R-2': ['laser_iv', 'sink'], 'R-3': ['rectifier', 'ripple', 'stored_charge'], 'R-4': ['dc_blind', 'coupling', 'pushpull'], 'R-5': ['series_drop', 'where_lost'], 'R-6': ['fuse_opens', 'ohms_off'], 'R-7': ['inductor_energy', 'boost'] };
const allNumbers = (p: Primer): number[] => p.steps.flatMap((s) => [...Object.values(s.values ?? {}), ...(s.plot ? [...s.plot.x, ...s.plot.y, ...(s.plot.marks ?? []).flatMap((m) => [m.x, m.y])] : [])]);

/** Every value a job owns: its resistors and capacitors (arrived and ref), drifted values, the fixtures' values, the supplies, the stored voltages. */
function jobValues(id: string): number[] {
  const d = def(id), out: number[] = [];
  for (const p of [...(d.fault?.parts ?? []), ...d.ref.parts, ...d.fixed]) {
    if (typeof p.value === 'number') { out.push(p.value); if ('drift' in p && typeof p.drift === 'number') out.push(p.value * p.drift); }
    const pd = getDef(p.partId); if (pd?.model.c) out.push(pd.model.c);
  }
  for (const s of d.supplies) { if (s.kind === 'bench' && s.fixed) out.push(s.fixed); }
  for (const c of d.charge?.parts ?? []) out.push(c.v0);
  return out;
}
/** A demo value in the units the card uses (Ω, µF, V, mA) against a job value in SI: equal if either reading matches. */
const clash = (demo: number, job: number): boolean => [job, job * 1e6, job * 1e3].some((j) => Math.abs(demo - j) <= 1e-9 * Math.max(1, Math.abs(j)));

describe('primer: the concept cards of chapter 9', () => {
  it('null for every ticket that is not a repair, and for junk', () => {
    for (const d of LEVEL_DEFS.filter((x) => x.chapter !== 9)) expect(primerOf(LEVEL_DEFS, d.id), d.id).toBeNull();
    for (const x of [undefined, null, 7, 'R-9', '']) expect(primerOf(LEVEL_DEFS, x)).toBeNull();
  });

  it('the engine query: q("primer", [id]) gives the same card; a build ticket gives null', () => {
    const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
    expect(e.q('primer', ['R-3'])).toEqual(card('R-3'));
    expect(e.q('primer', ['nope'])).toBeNull();   // a job 1-1 .. 6-7 gives a list instead (primers/primers.test.ts)
    expect((e.state as NodeState).ticket ?? null).toBeNull();   // no ticket needs to be open
  });

  it.each(Object.keys(PICS))('%s: shape, the required pictures in order, 2 to 4 steps, every number finite', (id) => {
    const p = card(id);
    expect(p.id).toBe(`primer.${id}`); expect(p.title.length).toBeGreaterThan(5);
    expect(p.steps.map((s) => s.pic)).toEqual(PICS[id]);
    expect(p.steps.length).toBeGreaterThanOrEqual(2); expect(p.steps.length).toBeLessThanOrEqual(4);
    for (const s of p.steps) {
      expect(s.title.length, s.pic).toBeGreaterThan(5); expect(s.text.length, s.pic).toBeGreaterThan(40);
      expect(s.text, s.pic).not.toMatch(/\{\w+\}/); expect(s.title).not.toMatch(/\{\w+\}/);   // every variable filled
      if (s.plot) { expect(s.plot.x.length, s.pic).toBe(s.plot.y.length); expect(s.plot.x.length).toBeGreaterThanOrEqual(32); /* dense (audit P1) */ expect(s.plot.xLabel).toMatch(/\(.+\)$/); expect(s.plot.yLabel).toMatch(/\(.+\)$/); }
    }
    for (const n of allNumbers(p)) expect(Number.isFinite(n)).toBe(true);
  });

  it('the formulas the brief asks for, each on its step', () => {
    const f = (id: string, pic: string) => card(id).steps.find((s) => s.pic === pic)!.formula;
    expect(f('R-1', 'follower')).toBe('Ve ≈ Vb − 0.65 V');
    expect(f('R-2', 'sink')).toBe('I = (Vb − Vbe) / Re');
    expect(f('R-3', 'ripple')).toBe('ripple ≈ I / (2 f C)');
    expect(f('R-3', 'stored_charge')).toMatch(/½ C V²/);
    for (const id of Object.keys(PICS)) { const st = card(id).steps; expect(st[st.length - 1]!.formula, id).toBeTruthy(); }
  });

  it('no demo value equals a job\'s own value (resistors, capacitors, the faulty part\'s value, the fix, the supplies, the stored voltages)', () => {
    const demo = [...PRIMER_DEMO.motorVolts, PRIMER_DEMO.follower.vcc, ...PRIMER_DEMO.follower.vb, ...PRIMER_DEMO.follower.rl, PRIMER_DEMO.sink.vb, PRIMER_DEMO.sink.re, ...PRIMER_DEMO.sink.vc,
      PRIMER_DEMO.rect.rs, PRIMER_DEMO.rect.iLoad, ...PRIMER_DEMO.rect.caps, PRIMER_DEMO.store.bleeder,
      PRIMER_DEMO.trace.vBias, PRIMER_DEMO.trace.amp, PRIMER_DEMO.trace.f, PRIMER_DEMO.trace.rLoad, PRIMER_DEMO.couple.c, PRIMER_DEMO.couple.r, ...PRIMER_DEMO.couple.fs, PRIMER_DEMO.pp.vcc, PRIMER_DEMO.pp.rBias, PRIMER_DEMO.pp.rIn, PRIMER_DEMO.pp.rLoad, ...PRIMER_DEMO.pp.vin,
      PRIMER_DEMO.drop.e, PRIMER_DEMO.drop.rs, ...PRIMER_DEMO.drop.mA, PRIMER_DEMO.drop.ra, PRIMER_DEMO.drop.rb, PRIMER_DEMO.drop.iPath * 1000, PRIMER_DEMO.fuse.v, ...PRIMER_DEMO.fuse.amps,
      PRIMER_DEMO.boost.vin, PRIMER_DEMO.boost.l, PRIMER_DEMO.boost.c, PRIMER_DEMO.boost.rb, PRIMER_DEMO.boost.rLoad, PRIMER_DEMO.boost.f, ...PRIMER_DEMO.boost.duty];
    const jobs = ['R-1', 'R-2', 'R-3', 'R-4', 'R-5', 'R-6', 'R-7'].flatMap(jobValues);
    expect(jobs).toEqual(expect.arrayContaining([680, 680 * 1.3, 1300, 47e-6, 5100, 3000, 15, 220e-6, 220e-6 * 0.045, 6, 5, 300]));
    for (const d of demo) for (const j of jobs) expect(clash(d, j), `demo ${d} = job ${j}`).toBe(false);
    // and the numbers on the cards themselves: no resistor, capacitor or ohm/microfarad value of a job appears among a card's values
    for (const id of Object.keys(PICS)) for (const s of card(id).steps) for (const [k, v] of Object.entries(s.values ?? {})) {
      if (/^(rl|re|uf|demoUf|bleeder)/i.test(k)) for (const j of jobs) expect(clash(v, j), `${id} ${s.pic}.${k} = ${v}`).toBe(false);
    }
  });

  it('never names the faulty part or the fix', () => {
    const text = Object.keys(PICS).flatMap((id) => card(id).steps.map((s) => `${s.title} ${s.text}`)).join(' ');
    expect(text).not.toMatch(/drift|dried|dry|crack|joint|solder|replace|faulty|broken/i);
    expect(text).not.toMatch(/\b(680|884|1\.3 k|1300|5\.1 k|15 Ω|220 µF|9\.9 µF)\b/);
  });

  it('text rules: sentence case, plain words before symbols, no banned words, no brand names', () => {
    for (const id of Object.keys(PICS)) {
      const p = card(id), titles = [p.title, ...p.steps.map((s) => s.title)];
      for (const t of titles) { expect(t, t).toMatch(/^[A-Z]( |[a-z])/); expect(t.slice(1), t).not.toMatch(/\b[A-Z][a-z]/); expect(t).not.toMatch(/[.!]$/); }
      for (const s of p.steps) {
        const all = `${s.title} ${s.text} ${s.formula ?? ''} ${s.plot?.xLabel ?? ''} ${s.plot?.yLabel ?? ''} ${(s.plot?.marks ?? []).map((m) => m.label).join(' ')}`;
        expect(all, s.pic).not.toMatch(/\b(real|really|realistic|reality|realism)\b/i);
        expect(all, s.pic).not.toMatch(/\b(sony|walkman|philips|panasonic|toshiba|rca|telefunken|grundig|technics|aiwa)\b/i);
        expect(s.text, s.pic).not.toMatch(/[=≈²½]|\b[VI][a-z]{1,2}\b/);           // symbols only in the formula
        expect(s.text, s.pic).not.toMatch(/!|\?|obviously|simply|just /i);         // plain, no sarcasm
      }
    }
  });

  it('the numbers are the engine\'s: the motor law, Vbe from the 2N2222A model, the laser diode law, and the reservoir closed forms', () => {
    const m = getDef('motor-capstan')!.model, [cap, mot, fol] = card('R-1').steps;
    expect(cap!.values!.tapeCms).toBe(4.76);
    for (const v of PRIMER_DEMO.motorVolts) expect(mot!.values![`rpmAt${v}V`]).toBeCloseTo((v - m.i! * m.Ra!) / m.ke!, 0);
    // the follower: Vbe = Vt ln(Ie / Is) for the catalogue's Is (1e-14 A) to 2 mV (Bf 200 makes Ie and Ic differ by 0.5 %)
    for (let i = 1; i <= 4; i++) { const ve = fol!.values![`ve${i}`]!, ie = ve / fol!.values![`rl${i}`]!; expect(fol!.values![`drop${i}`]!).toBeCloseTo(0.02585 * Math.log(ie / 1e-14), 2); }
    // the laser: V = N Vt ln(I / Is) + I Rs (N 2, Is 6.7e-17, Rs 3) at 30 mA = 1.834 V
    const lz = card('R-2').steps[0]!.values!; expect(lz.voltsAtThreshold).toBeCloseTo(2 * 0.02585 * Math.log(0.03 / 6.7e-17) + 0.03 * 3, 2);
    expect(lz.thresholdMa).toBe(30); expect(lz.maxMa).toBe(55);
    // the sink holds its current within 0.1 % over a 2 V swing of the collector
    const sk = card('R-2').steps[1]!.values!; expect(Math.abs(sk.ma3! - sk.ma1!) / sk.ma1!).toBeLessThan(1e-3);
    expect(sk.ma1).toBeCloseTo(((PRIMER_DEMO.sink.vb - (PRIMER_DEMO.sink.vb - sk.ve1!)) / PRIMER_DEMO.sink.re) * 1000, 1);
    // the reservoir: the solved ripple sits under the I / (2 f C) bound (the diodes refill before half a cycle) and within 30 % of it; it falls as C grows
    const rp = card('R-3').steps[1]!.values!;
    for (let i = 1; i <= 3; i++) { expect(rp[`ripple${i}`]!).toBeLessThan(rp[`estimate${i}`]!); expect(rp[`ripple${i}`]! / rp[`estimate${i}`]!).toBeGreaterThan(0.7); }
    expect(rp.ripple1!).toBeGreaterThan(rp.ripple2!); expect(rp.ripple2!).toBeGreaterThan(rp.ripple3!);
    const sc = card('R-3').steps[2]!.values!, c = sc.uf! * 1e-6;
    expect(sc.joules).toBeCloseTo(0.5 * c * sc.volts! ** 2, 1);
    expect(sc.hoursToSafe).toBeCloseTo((sc.leakMohm! * 1e6 * c * Math.log(sc.volts! / 50)) / 3600, 1);
    expect(sc.secondsToSafe).toBeCloseTo(sc.bleederKohm! * 1e3 * c * Math.log(sc.volts! / 50), 0);
    expect(sc.tubeKv).toBe(25);
    const rc = card('R-3').steps[0]!.values!; expect(rc.mainsPeak).toBeCloseTo(230 * Math.SQRT2, 1); expect(rc.pulsePeak).toBeLessThan(rc.mainsPeak!); expect(rc.pulsePeak).toBeGreaterThan(rc.mainsPeak! - 5);
  });

  it('deterministic: the same card twice, and a caller cannot change the cached one', () => {
    for (const id of Object.keys(PICS)) expect(JSON.stringify(card(id))).toBe(JSON.stringify(card(id)));
    const a = card('R-1'); a.steps[0]!.title = 'x'; expect(card('R-1').steps[0]!.title).not.toBe('x');
  });
});
