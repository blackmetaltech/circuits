// H2 (hand play, 4-2): "couldn't get a steady reading ... look for a part wired backwards" was shown for a reading of 4.78 V that was out of band.
// A steady reading outside its band is a level miss and says so (value and band); a stalled solve whose last reading is outside the band says that
// too, before it blames the wiring. Tables over every level, plus the real 4-2 stall (680 ohm) end to end.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { createI18n } from '@core/i18n';
import { simEn } from '../locales/sim.en';
import { explainFailure, type Explained } from '../sim/explain';
import { newTicketProgress, type NodeState } from './state';

const i18n = createI18n({ en: simEn });
const say = (e: Explained): string => i18n.t(e.key, e.vars);
const UNSTEADY = /steady reading|settle to a steady/;
const anyName = new Proxy({}, { get: () => 'PART' }) as Record<string, string>;
const ctx = { miss: { names: anyName, kinds: {} as Record<string, string> } };
const levelSpecs = (d: (typeof LEVEL_DEFS)[number]) => (d.bench.specs as any[]).filter((s) => s.kind === 'level' && /^[ivp]\(/.test(s.probe));

describe('a steady reading outside its band never gets the unsteady text (every level)', () => {
  for (const d of LEVEL_DEFS) {
    const specs = levelSpecs(d);
    if (specs.length === 0) continue;
    it(`${d.id}: ${specs.map((s) => s.id).join(', ')}`, () => {
      for (const s of specs) for (const where of ['below', 'above'] as const) {
        const span = Math.max(Math.abs(s.hi - s.lo), 1e-3), value = where === 'below' ? s.lo - span * 0.1 : s.hi + span * 0.1;
        const steady = explainFailure({ key: 'bench.level.fail', vars: { id: s.id, probe: s.probe, metric: 'mean', value, lo: s.lo, hi: s.hi, cond: 'nominal' } }, ctx);
        expect(say(steady), `${d.id} ${s.id} steady ${where}`).not.toMatch(UNSTEADY);
        // a stalled solve whose last reading is outside the band: the text says so, with the value and the band
        const stuck = explainFailure({ key: 'tran.noConverge', vars: { probe: s.probe, value, lo: s.lo, hi: s.hi, cond: 'nominal' } }, ctx);
        const txt = say(stuck);
        {
          expect(stuck.key, `${d.id} ${s.id} stalled ${where}`).toMatch(/^bench\.stuck\.out/);
          expect(txt).toMatch(/band/);
          expect(txt).toMatch(/needs|must stay/);
        }
      }
    });
  }
  it('a stalled solve whose last reading is inside the band keeps the old text, with no band talk', () => {
    const e = explainFailure({ key: 'tran.noConverge', vars: { probe: 'v(out)', value: 5.0, lo: 4.845, hi: 5.355, cond: '13 V, 30 mA' } }, ctx);
    expect(e.key).toBe('bench.stuck.last'); expect(say(e)).toMatch(/last good reading of OUT was about 5 V/);
  });
  it('4-2 at 4.78 V: the words give the value and the band', () => {
    const e = explainFailure({ key: 'tran.noConverge', vars: { probe: 'v(out)', value: 4.78, lo: 4.845, hi: 5.355, cond: '13 V, 30 mA' } }, ctx);
    expect(say(e)).toMatch(/OUT is under the band: it was about 4\.78 V in the 13 V, 30 mA test, and it needs 4\.845 to 5\.355 V/);
  });
});

describe('the real stalled bench carries the band to the explainer', () => {
  it('4-2 with 680 ohm (the solver stalls) says the last reading is out of band, with value and band', () => {
    const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
    const st = structuredClone(e.state) as NodeState;
    for (const t of ['3-3', '4-1']) st.progress.tickets[t] = { ...newTicketProgress(), passed: true, stars: 1 };
    e.setState(st); expect(e.act('openTicket', ['4-2']).ok).toBe(true);
    e.act('placePart', ['res-cf', 680, '1W', 4, 2, 0, false]); e.act('placePart', ['1n4733a', null, 'DO41', 12, 8, 3, false]);
    for (const w of LEVEL_DEFS.find((d) => d.id === '4-2')!.ref.wires) e.act('addWire', [w]);
    e.act('runBench', []); const b = e.q('benchResult', []) as any;
    const stuck = b.failures.filter((f: any) => /noConverge/.test(f.key));
    expect(stuck.length, 'the 680 ohm build stalls').toBeGreaterThan(0);
    for (const f of stuck) {
      expect(f.vars.lo, 'the band travels with the stall').toBeCloseTo(4.845, 3); expect(f.vars.hi).toBeCloseTo(5.355, 3);
      const v = Number(f.vars.value);
      if (v < 4.845 || v > 5.355) expect(f.text).toMatch(/band: it was about [\d.]+ V.*needs 4\.8\d* to 5\.3\d* V/);   // the engine rounds the band to three digits, as the level text does
      else expect(f.text).not.toMatch(/band/);
    }
  });
});
