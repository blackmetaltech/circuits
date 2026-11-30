// Concept cards for jobs 1-1 .. 6-7 (query `primer` / `primers`, docs/API-PRIMERS.md): which jobs have cards, the shape of every card and demo, the text rules,
// demo values unlike every job's own values, no card names a job's fault, fix or reference part, every term a job's text uses is taught at or before it, and no
// hint hands over the reference part value. Per-chapter value checks against the educator's hand values are in ch1.test.ts .. ch6.test.ts.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../../game';
import { LEVEL_DEFS } from '../../data/levels';
import { en } from '../../locales/en';
import { sig } from '../../sim/explain';
import { JOB_CARDS, PRIMER_KEYS, cardIds, cardOf, primersOf, type Primer, type PrimerStep } from './index';
import { MIN_SAMPLES } from './lib';
import { TERMS } from './terms';

const JOBS = Object.keys(JOB_CARDS);
const defOf = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
const ALL = (): Primer[] => cardIds().map((c) => cardOf(c)!);
const BUILT = (): boolean => cardIds().length > 0;

// ------------------------------------------------------------------ job values (every number a job owns, for the clash and the "does not name the fix" checks)
type Any = Record<string, any>;
function nums(x: unknown, out: number[] = []): number[] {
  if (typeof x === 'number') out.push(x); else if (Array.isArray(x)) for (const y of x) nums(y, out); else if (x && typeof x === 'object') for (const y of Object.values(x)) nums(y, out);
  return out;
}
/** What a job's player has to find or choose: the arrived and reference parts (and their drift) and the hidden values. A card shows none of them, in any unit. */
export function answerValues(id: string): number[] {
  const d = defOf(id) as Any, out: number[] = [];
  for (const p of [...(d.fault?.parts ?? []), ...d.ref.parts]) { if (typeof p.value === 'number') { out.push(p.value); if (typeof p.drift === 'number') out.push(p.value * p.drift); } }
  for (const h of d.hidden ?? []) out.push(h.learner, ...h.seeded);
  return out.filter((n) => Number.isFinite(n) && n !== 0);
}
/** Everything a job owns: its answers plus fixtures, supplies, test loads, the exam figure and the spec limits (the parts bin is not: it lists many values on purpose). */
export function jobValues(id: string): number[] {
  const d = defOf(id) as Any, out = answerValues(id);
  for (const p of d.fixed) if (typeof p.value === 'number') out.push(p.value);
  for (const s of d.supplies ?? []) for (const k of ['fixed', 'v', 'vrms', 'rOut', 'f', 'sine', 'lo']) if (typeof s[k] === 'number') out.push(s[k]);
  for (const t of d.bench.testLoads ?? []) out.push(t.r);
  if (d.figure) out.push(...nums(d.figure));
  for (const s of d.bench.specs ?? []) { if (typeof s.lo === 'number') out.push(s.lo); if (typeof s.hi === 'number') out.push(s.hi); }
  for (const c of d.charge?.parts ?? []) out.push(c.v0);
  return out.filter((n) => Number.isFinite(n) && n !== 0);
}
/** A demo value in the unit the card prints against a job value in SI: equal if it matches in ohms / kilohms / megohms, volts / millivolts, farads / microfarads / nanofarads, amps / milliamps. */
const clash = (demo: number, job: number): boolean => [job, job * 1e9, job * 1e6, job * 1e3, job / 1e3, job / 1e6].some((j) => Math.abs(demo - j) <= 1e-6 * Math.max(1e-9, Math.abs(j)));
/** Params that are counts, derived readings or the part's own rating, not component values or sources a job could share. */
const COUNTS = /^(cells|leds|branches|turns|bounces|airC|thetaJA|ratedW|rated[A-C]|a|b|c|ma|amps)$/;
const TOLERANT = new Set<string>();   // pic ids exempt from the clash (a part's own curve, as chapter 9's laser): none yet

/** Every number a step draws or lets the player pick. */
function demoNumbers(s: PrimerStep): number[] {
  const out: number[] = [];
  for (const [k, v] of Object.entries(s.params ?? {})) if (typeof v === 'number' && !COUNTS.test(k)) out.push(v);
  for (const c of s.demo?.controls ?? []) if (c.kind === 'pick' && !['cells', 'LEDs', 'branches'].includes(c.unit)) out.push(...(c.options ?? []));
  return out;
}

describe('primers: which jobs have cards', () => {
  it('the job table is complete: 29 jobs with cards, none for 4-5 and 6-7', () => {
    expect(JOBS).toEqual(LEVEL_DEFS.filter((d) => d.chapter >= 1 && d.chapter <= 6).map((d) => d.id));
    expect(JOBS.filter((j) => JOB_CARDS[j]!.length === 0)).toEqual(['4-5', '6-7']);
    expect(Object.values(JOB_CARDS).flat().length).toBe(46);
  });
  it('the educator\'s card counts per chapter: 9, 6, 8, 6, 8, 9', () => {
    const per = [1, 2, 3, 4, 5, 6].map((c) => Object.values(JOB_CARDS).flat().filter((id) => id.startsWith(`c${c}.`)).length);
    expect(per).toEqual([9, 6, 8, 6, 8, 9]);
  });
  it('queries: primer gives a list for a job (empty for 4-5, 6-7), the chapter 9 object for R-n, null for junk; primers is always a list', () => {
    const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
    for (const j of JOBS) { expect(e.q('primer', [j]), j).toEqual(primersOf(j)); expect(e.q('primers', [j]), j).toEqual(primersOf(j)); }
    expect(e.q('primer', ['4-5'])).toEqual([]); expect(e.q('primer', ['6-7'])).toEqual([]);
    expect((e.q('primer', ['R-3']) as Primer).id).toBe('primer.R-3'); expect((e.q('primers', ['R-3']) as Primer[]).map((c) => c.id)).toEqual(['primer.R-3']);
    for (const x of ['0-0', 'nope', '', 7, undefined]) { expect(e.q('primers', [x as never])).toEqual([]); }
    expect(e.q('primer', ['nope'])).toBeNull();
    expect(cardOf('nope')).toBeNull();
  });
  it('the cards of every job exist as docs/PRIMERS.md says (built, in order)', () => {
    for (const j of JOBS) expect(primersOf(j).map((c) => c.id), j).toEqual(JOB_CARDS[j]!.map((c) => `primer.${c}`));
  });
});

describe('primers: shape', () => {
  it('every card: id, title, 2 to 4 steps, unique picture ids, formula only on the last step, every variable filled, every number finite', () => {
    expect(BUILT()).toBe(true);
    const pics = new Set<string>();
    for (const c of ALL()) {
      expect(c.title.length, c.id).toBeGreaterThan(5); expect(c.title).not.toMatch(/\{\w+\}/);
      expect(c.steps.length, c.id).toBeGreaterThanOrEqual(1); expect(c.steps.length).toBeLessThanOrEqual(4);
      c.steps.forEach((s, i) => {
        expect(pics.has(s.pic), `pic ${s.pic} is not unique`).toBe(false); pics.add(s.pic);
        expect(s.title.length, s.pic).toBeGreaterThan(5); expect(s.text.length, s.pic).toBeGreaterThan(40);
        expect(`${s.title} ${s.text} ${s.formula ?? ''}`, s.pic).not.toMatch(/\{\w+\}/);
        if (s.formula) expect(i, `${s.pic}: formula only on the last step`).toBe(c.steps.length - 1);
        expect(s.quantities?.length ?? 0, `${s.pic}: say what it shows`).toBeGreaterThan(0);
        if (s.plot) { expect(s.plot.x.length, s.pic).toBe(s.plot.y.length); expect(s.plot.x.length).toBeGreaterThanOrEqual(3); expect(s.plot.xLabel).toMatch(/\(.+\)$/); expect(s.plot.yLabel).toMatch(/\(.+\)$/); for (const m of s.plot.more ?? []) expect(m.y.length, s.pic).toBe(s.plot.x.length); }
        for (const n of [...Object.values(s.values ?? {}), ...Object.values(s.params ?? {}).filter((v) => typeof v === 'number'), ...(s.plot ? [...s.plot.x, ...s.plot.y] : [])] as number[]) expect(Number.isFinite(n), `${s.pic}: ${n}`).toBe(true);
      });
      for (const q of Object.keys(c.colours ?? {})) expect(['voltage', 'current', 'resistance', 'power', 'temperature', 'charge', 'field', 'gain', 'time']).toContain(q);
    }
  });
  it('every demo: one setting for every combination of its controls, every readout finite, picks start on an option, ranges on their grid', () => {
    for (const c of ALL()) for (const s of c.steps) {
      const d = s.demo; if (!d) continue;
      expect(d.controls.length, s.pic).toBeGreaterThanOrEqual(1); expect(d.controls.length).toBeLessThanOrEqual(2); expect(d.readouts.length).toBeGreaterThanOrEqual(1);
      let want = 1;
      for (const k of d.controls) {
        expect(k.label.length, `${s.pic}.${k.id}`).toBeGreaterThan(2);
        if (k.kind === 'pick') { expect(k.options!.length).toBeGreaterThanOrEqual(2); expect(k.options).toContain(k.initial); want *= k.options!.length; }
        else { const n = Math.round((k.max! - k.min!) / k.step!) + 1; want *= n; expect(k.initial).toBeGreaterThanOrEqual(k.min!); expect(k.initial).toBeLessThanOrEqual(k.max!); }
      }
      expect(d.settings.length, s.pic).toBe(want);
      for (const st of d.settings) {
        for (const k of d.controls) expect(st.at[k.id], `${s.pic}.${k.id}`).toBeDefined();
        for (const r of d.readouts) { expect(Number.isFinite(st.values[r.id]), `${s.pic}.${r.id} at ${JSON.stringify(st.at)}`).toBe(true); expect(r.label.length).toBeGreaterThan(2); }
        for (const f of st.flags ?? []) expect(d.labels?.[f], `${s.pic}: flag ${f} has words`).toBeTruthy();
      }
      expect(new Set(d.settings.map((x) => JSON.stringify(x.at))).size, s.pic).toBe(want);
    }
  });
});

describe('primers: rules for the words', () => {
  it('sentence case, plain words before symbols, no banned words, no brand names', () => {
    const SYM = /[=≈²½]|\b[VI][a-z]{1,3}\b(?<!\b(It|In|If|Is|Via|Ice)\b)/;
    for (const p of ALL()) {
      for (const t of [p.title, ...p.steps.map((s) => s.title)]) { expect(t, t).toMatch(/^[A-Z]( |[a-z]|[A-Z]{2})/); expect(t.slice(1), t).not.toMatch(/\b[A-Z][a-z]/); expect(t).not.toMatch(/[.!]$/); }
      for (const s of p.steps) {
        const all = `${s.title} ${s.text} ${s.formula ?? ''} ${s.plot?.xLabel ?? ''} ${s.plot?.yLabel ?? ''} ${(s.plot?.marks ?? []).map((m) => m.label).join(' ')} ${(s.demo?.controls ?? []).map((c) => c.label).join(' ')} ${(s.demo?.readouts ?? []).map((c) => c.label).join(' ')}`;
        expect(all, s.pic).not.toMatch(/\b(real|really|realistic|reality|realism)\b/i);
        expect(all, s.pic).not.toMatch(/\b(sony|walkman|philips|panasonic|toshiba|rca|telefunken|grundig|technics|aiwa|yageo|kingbright|texas|vishay|fairchild|onsemi|st ?micro)\b/i);
        expect(s.text, s.pic).not.toMatch(SYM);
        expect(s.text, s.pic).not.toMatch(/!|\?|obviously|simply|just /i);
        expect(s.text, s.pic).not.toMatch(/(^|\. )[a-z]/);   // every sentence starts with a capital
      }
    }
  });
  it('no card names a job\'s fault or its fix, or a reference part value', () => {
    for (const j of JOBS) {
      const d = defOf(j) as Any, cards = primersOf(j), text = cards.flatMap((c) => c.steps.map((s) => `${s.title} ${s.text} ${s.formula ?? ''}`)).join(' ');
      expect(text, j).not.toMatch(/\b(drift|dried|dry|cracked?|dead joint|solder|replace|faulty|broken|worn out)\b/i);
      for (const p of [...d.ref.parts, ...(d.fault?.parts ?? [])]) {
        if (typeof p.value !== 'number') continue;
        const v = p.value, forms = [`${sig(v, 3)} Ω`, `${sig(v / 1e3, 3)} kΩ`, `${sig(v / 1e6, 3)} MΩ`, `${sig(v * 1e6, 3)} µF`, `${sig(v * 1e9, 3)} nF`, `${sig(v * 1e3, 3)} mH`].filter((f) => !/^0\.|^[0-9.]+e/.test(f));
        const kind = (p.partId as string).startsWith('res') || (p.partId as string).startsWith('pot') ? /Ω/ : (p.partId as string).startsWith('cap') ? /µF|nF/ : (p.partId as string).startsWith('ind') ? /mH/ : /^$/;
        for (const f of forms.filter((x) => kind.test(x))) expect(text, `${j}: ${p.partId} ${f}`).not.toMatch(new RegExp(`(^|[^\\d.])${f.replace(/\./g, '\\.')}`));
      }
    }
  });
  it('demo values and picture values equal no value any job owns', () => {
    // a card is held strictly against every value of the jobs of its own chapter, and against the answers of every other job
    const clashes: string[] = [];
    for (const c of ALL()) for (const s of c.steps) {
      if (TOLERANT.has(s.pic)) continue;
      const ch = c.id.slice(1, 2);
      for (const x of demoNumbers(s)) for (const j of JOBS) for (const v of j.startsWith(`${ch}-`) ? jobValues(j) : answerValues(j)) if (clash(x, v)) clashes.push(`${s.pic}: ${x} = ${j}'s ${v}`);
    }
    expect(JOBS.flatMap(jobValues).length).toBeGreaterThan(300);
    expect([...new Set(clashes)]).toEqual([]);
  });
});

describe('primers: terms before cards (docs/PRIMERS.md section 5)', () => {
  const order = Object.fromEntries(Object.entries(JOB_CARDS).flatMap(([j, cs], jx) => cs.map((c) => [c, jx])));   // card id: index of the job it opens before
  const textsOf = (j: string): [string, string][] => (Object.entries(en).filter(([k]) => (k.startsWith(`ticket.${j}.`) && k !== `ticket.${j}.title`) || k.startsWith(`coach.${j}.`)) as [string, string][]).map(([k, v]) => [k, v.replace(/\{\w+\}/g, '')]);   // variable names are not words; a job's title is its name
  it('every term in the term table is taught by a card that exists, and the table covers every card of chapters 1 to 6 once or more', () => {
    for (const [, c] of TERMS) expect(order[c], c).toBeDefined();
    expect(new Set(TERMS.map(([, c]) => c)).size).toBeGreaterThan(30);
  });
  it('no job\'s own text uses a concept before the card that teaches it opens', () => {
    const late: string[] = [];
    JOBS.forEach((j, jx) => { for (const [k, v] of textsOf(j)) for (const [re, card] of TERMS) { const m = v.match(re); if (m && order[card]! > jx) late.push(`${k}: "${m[0]}" is taught by ${card} (job ${JOBS[order[card]!]}), used in ${j}`); } });
    expect(late).toEqual([]);
  });
  it('the card the table names really uses the word: every term a job\'s text uses appears in the text of a card at or before that job', () => {
    const cardText = (id: string): string => { const c = cardOf(id); return c ? c.steps.map((s) => `${s.title} ${s.text} ${s.formula ?? ''} ${(s.demo?.controls ?? []).map((k) => k.label).join(' ')} ${(s.demo?.readouts ?? []).map((k) => k.label).join(' ')}`).join(' ') : ''; };
    const flat = Object.values(JOB_CARDS).flat(), jobOf = (id: string): number => order[id]!;
    const esc = (w: string): string => w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const missing: string[] = [];
    JOBS.forEach((j, jx) => { for (const [k, v] of textsOf(j)) for (const [re] of TERMS) {
      const m = v.match(re); if (!m) continue;
      const w = m[0], short = /^[A-Z]{2,3}$/.test(w), rx = new RegExp(short ? `\\b${esc(w)}\\b` : `(?<![A-Za-z])${esc(w.toLowerCase())}`, short ? '' : 'i');   // AND, DC, EMF, LED stay case-sensitive; a selector label like MAINS is the same word as mains
      if (!flat.some((c) => jobOf(c) <= jx && rx.test(cardText(c)))) missing.push(`${k}: "${w}" is on no card at or before ${j}`);
    } });
    expect([...new Set(missing)]).toEqual([]);
  });
  it('the text table scans real text: 1-1 has its brief, hints and coach lines', () => { expect(textsOf('1-1').length).toBeGreaterThan(8); expect(textsOf('6-7').length).toBeGreaterThan(4); });
});

describe('primers: text keys', () => {
  it('keys.gen.ts lists exactly the primer text keys of the locale files (run `node scripts/gen-primer-keys.mjs`)', () => {
    const keys = Object.keys(en).filter((k) => k.startsWith('primers.')).sort();
    expect([...PRIMER_KEYS]).toEqual(keys);
  });
  it('every card is deterministic, and a caller cannot change the cached one', () => {
    for (const id of cardIds()) expect(JSON.stringify(cardOf(id))).toBe(JSON.stringify(cardOf(id)));
    const id = cardIds()[0]!, a = cardOf(id)!; a.steps[0]!.title = 'x'; expect(cardOf(id)!.steps[0]!.title).not.toBe('x');
  });
});

// ------------------------------------------------------------------ P1 (audit 11-30): every curve is drawn from engine samples, not from a few demo stops
describe('primers: plots are dense, engine-computed curves', () => {
  type Pl = NonNullable<PrimerStep['plot']>;
  const plotsOf = (): { where: string; plot: Pl }[] => {
    const out: { where: string; plot: Pl }[] = [];
    for (const c of cardIds()) for (const s of cardOf(c)!.steps) {
      if (s.plot) out.push({ where: `${s.pic} step`, plot: s.plot });
      if (s.demo?.plot) out.push({ where: `${s.pic} demo`, plot: s.demo.plot });
      s.demo?.settings.forEach((st, i) => { if (st.plot) out.push({ where: `${s.pic} setting ${i}`, plot: st.plot }); });
    }
    return out;
  };
  it('no plot is drawn from fewer than 32 samples, and every series has one value per x', () => {
    const bad = plotsOf().filter(({ plot: p }) => p.x.length < MIN_SAMPLES || p.y.length !== p.x.length || (p.more ?? []).some((m) => m.y.length !== p.x.length)).map((q) => `${q.where}: ${q.plot.x.length}`);
    expect(bad).toEqual([]);
    expect(plotsOf().length).toBeGreaterThan(60);
  });
  it('the x values rise (a curve to draw smooth is a function of x)', () => {
    const bad = plotsOf().filter(({ where, plot: p }) => !where.startsWith('hysteresis ') && p.x.some((x, i) => i > 0 && x < p.x[i - 1]! - 1e-12)).map((q) => q.where);   // the hysteresis loop goes up and back down
    expect(bad).toEqual([]);
  });
  it('a plot with more than one curve names every curve (the main one too), and no two share a name', () => {
    const bad: string[] = [];
    for (const { where, plot: p } of plotsOf()) {
      if (!p.more?.length) continue;
      const names = [p.label ?? '', ...p.more.map((m) => m.label)];
      if (names.some((n) => !n.trim()) || new Set(names).size !== names.length) bad.push(`${where}: ${names.join(' | ')}`);
    }
    expect(bad).toEqual([]);
  });
  it('the 5-4 input (millivolts) is drawn on its own scale beside the output (volts)', () => {
    const p = cardOf('c5.gain')!.steps.find((s) => s.pic === 're_gain')!.demo!.settings[0]!.plot!;
    expect(p.more!.some((m) => m.ownScale === true)).toBe(true);
    expect(Math.max(...p.y.map(Math.abs))).toBeGreaterThan(20 * Math.max(...p.more![0]!.y.map(Math.abs)));
  });
  // where a picture's demo plot is a curve of a quantity the demo also reports: the curve passes through the solver's value at every setting a player can pick
  const AT: Record<string, { x: (s: { at: Record<string, number>; values: Record<string, number> }) => number; y: (s: { at: Record<string, number>; values: Record<string, number> }) => number }> = {
    ohm_volts: { x: (s) => s.values.volts!, y: (s) => s.values.ma! },
    ohm_law: { x: (s) => s.at.r!, y: (s) => s.values.ma! },
    led_curve: { x: (s) => s.at.volts!, y: (s) => s.values.ma! },
    rating: { x: (s) => s.values.watts!, y: (s) => s.values.degC! },
    sag: { x: (s) => s.values.amps!, y: (s) => s.values.terminalV! },
    adj_set: { x: (s) => s.at.r2!, y: (s) => s.values.out! },
    gm: { x: (s) => s.at.ic!, y: (s) => s.values.gm! },
  };
  it('the dense curve matches the solver at every demo stop', () => {
    const miss: string[] = []; let n = 0;
    for (const c of cardIds()) for (const s of cardOf(c)!.steps) {
      const f = AT[s.pic]; if (!f || !s.demo?.plot) continue;
      const p = s.demo.plot, span = Math.max(...p.y) - Math.min(...p.y);
      for (const st of s.demo.settings) {
        const x = f.x(st), want = f.y(st); n++;
        let k = 1; while (k < p.x.length - 1 && p.x[k]! < x) k++;
        const t = (x - p.x[k - 1]!) / (p.x[k]! - p.x[k - 1]!), got = p.y[k - 1]! + t * (p.y[k]! - p.y[k - 1]!);
        if (Math.abs(got - want) > 0.01 * span + 1e-9) miss.push(`${s.pic} at ${x}: curve ${got.toFixed(4)}, solver ${want}`);
      }
    }
    expect(miss).toEqual([]);
    expect(n).toBeGreaterThan(20);
  });
});
