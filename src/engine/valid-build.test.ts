// H13 (hand play 12-06, 4-4 and 4-2): a VALID build failed Test with "couldn't get a steady reading ... last good reading 3.31 V". The stall was not timing and not the wiring:
// the operating point was already the answer (residual ~1e-15), the Newton "residual grew 2x" test tripped on rounding noise at every step size, the stepper halved to ~1 us,
// crept along and the step budget ended the run. A deterministic engine must pass a valid build, whatever probes, meters and power state ride on the board.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { refActions } from './replay';
import { newTicketProgress, type NodeState } from './state';

const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
function open(id: string, safety = true): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) if (d.id !== id) st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 };
  e.setState(st);
  expect(e.act('openTicket', [id]).ok, `open ${id}`).toBe(true);
  if (safety && def(id).mains) e.act('readSafety', []);
  return e;
}
const UNSTEADY = /steady reading|settle to a steady/;
/** The reference actions up to (not including) the closing power / advance / runBench tail; a ticket with stored charge keeps its discharge steps. */
const build = (e: Engine<NodeState>, id: string) => {
  const acts = refActions(def(id)), cut = acts.map((a) => a.name).lastIndexOf('power');
  for (const a of acts.slice(0, cut)) e.act(a.name, a.args ?? []);
};
const bench = (e: Engine<NodeState>) => { e.act('runBench', []); return e.q('benchResult', []) as any; };
const stalls = (b: any): string[] => b.failures.filter((f: any) => /noConverge/.test(f.key) || UNSTEADY.test(f.text)).map((f: any) => f.text);

describe('4-4 with the natural 220 ohm / 360 ohm pair (hand play): a steady 3.31 V, no stall', () => {
  const place = (r1: number, r2: number) => {
    const e = open('4-4');
    e.act('placePart', ['lm317', null, 'TO220', 10, 8, 0, false]); e.act('placePart', ['res-cf', r1, '0.25W', 12, 12, 0, false]); e.act('placePart', ['res-cf', r2, '0.25W', 4, 12, 0, false]);
    for (const w of def('4-4').ref.wires) expect(e.act('addWire', [w]).ok).toBe(true);
    return e;
  };
  it('220 / 360 passes the band at 0, 10 and 500 mA', () => {
    const b = bench(place(220, 360));
    expect(stalls(b)).toEqual([]);
    expect(b.pass, b.failures.map((f: any) => f.text).join(' | ')).toBe(true);
    expect(b.measured.vout).toBeGreaterThan(3.3); expect(b.measured.vout).toBeLessThan(3.333);
  });
  it('every E24 pair near the 3.3 V formula runs without a stall, with the probe on OUT and the power on', () => {
    for (const [r1, r2] of [[220, 330], [220, 360], [240, 390], [270, 430], [180, 300], [330, 560]] as const) {
      const e = place(r1, r2); e.act('attachProbe', [1, [22, 2]]); e.act('power', [true]); e.act('advance', [8]);
      expect(stalls(bench(e)), `${r1}/${r2}`).toEqual([]);
    }
  });
});

describe('4-2 with 220 ohm (hand play H2) and 680 ohm: steady readings, a level miss with value and band', () => {
  it.each([[220], [680], [470]])('%i ohm', (r) => {
    const e = open('4-2');
    e.act('placePart', ['res-cf', r, '1W', 4, 2, 0, false]); e.act('placePart', ['1n4733a', null, 'DO41', 12, 8, 3, false]);
    for (const w of def('4-2').ref.wires) e.act('addWire', [w]);
    const b = bench(e);
    expect(stalls(b)).toEqual([]); expect(b.pass).toBe(false); expect(b.failures.length).toBeGreaterThan(0);
  });
});

describe('property: every level\'s reference build passes Test with a probe or a meter on any connector, powered or not', () => {
  let checked = 0, withProbe = 0;
  for (const d of LEVEL_DEFS) {
    if (!d.ref || d.ref.parts.length === 0) continue;
    it(`${d.id}`, () => {
      const variants: [string, (e: Engine<NodeState>) => void][] = [
        ['plain', () => undefined],
        ['powered', (e) => { e.act('power', [true]); e.act('advance', [4]); }],
        ...d.board.connectors.filter((c) => c.role !== 'ground').slice(0, 2).map((c): [string, (e: Engine<NodeState>) => void] => [`probe on ${c.id}`, (e) => { if (e.act('attachProbe', [1, c.pad]).ok) withProbe++; }]),
        ...d.board.connectors.filter((c) => c.role !== 'ground').slice(0, 1).map((c): [string, (e: Engine<NodeState>) => void] => [`meter on ${c.id}`, (e) => { const g = d.board.connectors.find((x) => x.role === 'ground'); if (g) e.act('setMeter', ['dcv', [c.pad, g.pad]]); }]),
      ];
      for (const [name, apply] of variants) {
        const e = open(d.id); build(e, d.id); apply(e);
        const b = bench(e); checked++;
        expect(stalls(b), `${d.id} ${name}`).toEqual([]);
        expect(b.pass, `${d.id} ${name}: ${b.failures.map((f: any) => f.text).join(' | ')}`).toBe(true);
      }
    });
  }
  it('the property ran a real number of variants, and the probe was attached on many of them', () => { expect(checked).toBeGreaterThanOrEqual(150); expect(withProbe).toBeGreaterThanOrEqual(40); });
});

describe('property: no value the bin offers for a resistor of the reference build makes the solver stall (a wrong value is a level miss, never "no steady reading")', () => {
  let ran = 0;
  for (const d of LEVEL_DEFS) {
    const idx = d.ref.parts.map((p, i) => [p, i] as const).filter(([p]) => /^res-/.test(p.partId) && d.bin.some((b) => b.partId === p.partId));
    if (idx.length === 0) continue;
    it(`${d.id}`, () => {
      const [part, at] = idx[0]!, entry = d.bin.find((b) => b.partId === part.partId)!;
      const vals = (Array.isArray(entry.values) ? entry.values : []) as number[];
      const pick = vals.length <= 8 ? vals : Array.from({ length: 8 }, (_, k) => vals[Math.round((k * (vals.length - 1)) / 7)]!);
      for (const v of pick) {
        const e = open(d.id); let n = 0;
        const acts = refActions(d), cut = acts.map((a) => a.name).lastIndexOf('power');
        for (const a of acts.slice(0, cut)) { const args = a.name === 'placePart' && n++ === at ? [a.args![0], v, ...a.args!.slice(2)] : (a.args ?? []); e.act(a.name, args); }
        const b = bench(e); ran++;
        expect(stalls(b), `${d.id} ${part.partId} ${v}`).toEqual([]);
      }
    });
  }
  it('it swept a real number of builds', () => { expect(ran).toBeGreaterThanOrEqual(60); });
});
