// H15 (hand play 5-4, 6-1): "2.87e-10 V ... far over the band" for what is 0 V, and "1.4100000000000002e-35 V peak to peak". Every number the player reads goes through the engineering
// formatter: no exponent notation, no float noise (at most 4 significant digits), and a value under the noise floor reads as 0. Table over every level and a set of broken builds.
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { refActions } from './replay';
import { newTicketProgress, type NodeState } from './state';

const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
function open(id: string): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) if (d.id !== id) st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 };
  e.setState(st); e.act('openTicket', [id]);
  if (def(id).mains) e.act('readSafety', []);
  return e;
}
/** Numbers in a text that are not part of a word (LM317, 1N4007, 2N3904 are names), as tokens. */
const numbers = (t: string): string[] => t.match(/(?<![\w.])-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?(?![\w])/g) ?? [];
const sigDigits = (n: string): number => { const m = n.replace(/^-/, '').replace(/[eE].*$/, ''), [i = '', f = ''] = m.split('.'); return f ? (i + f).replace(/^0+/, '').length : i.replace(/^0+/, '').replace(/0+$/, '').length; };
const problems = (t: string): string[] => [...(t.match(/\d[eE][+-]?\d/g) ?? []).map((x) => `exponent '${x}'`), ...numbers(t).filter((n) => sigDigits(n) > 4).map((n) => `'${n}' has ${sigDigits(n)} significant digits`)];

/** Every string inside a structure (the exam slip's working lines and answers); its numeric fields are the player's own entries and the truth, not text. */
const strings = (x: unknown): string[] => (typeof x === 'string' ? [x] : Array.isArray(x) ? x.flatMap(strings) : x && typeof x === 'object' ? Object.values(x).flatMap(strings) : []);
const BROKEN: [string, (n: number, a: { name: string; args?: unknown[] }[]) => { name: string; args?: unknown[] }[]][] = [
  ['nothing built', () => []],
  ['no part: each ref part left out', (n, a) => { let k = -1; return a.filter((x) => x.name !== 'placePart' || ++k !== n); }],
  ['open output: each of the first wires left out', (n, a) => { let k = -1; return a.filter((x) => x.name !== 'addWire' || ++k !== n); }],
];

describe('failure texts: no exponent notation, no float noise, over every level and three kinds of broken build', () => {
  let texts = 0;
  for (const d of LEVEL_DEFS) {
    it(`${d.id}`, () => {
      const acts = refActions(d), cut = acts.map((a) => a.name).lastIndexOf('power');
      const base = acts.slice(0, cut), tail = acts.slice(cut);
      for (const [name, edit] of BROKEN) {
        const count = name.startsWith('no part') ? Math.min(d.ref.parts.length, 4) : name.startsWith('open') ? Math.min(d.ref.wires.length, 4) : 1;
        for (let n = 0; n < count; n++) for (const powered of [false, true]) {
          const e = open(d.id);
          for (const a of (name === 'nothing built' ? [] : edit(n, base))) e.act(a.name, a.args ?? []);
          if (powered) { e.act('power', [true]); e.act('advance', [4]); }
          e.act('runBench', []);
          const b = e.q('benchResult', []) as any; if (!b) continue;
          const live = e.q('liveFrame', []) as any;
          const all: string[] = [...b.failures.map((f: any) => f.text), ...(live?.issues ?? []).map((i: any) => i.text), ...strings(b.debrief)];
          for (const t of all) { texts++; expect(problems(t), `${d.id} ${name} #${n} powered=${powered}: ${t}`).toEqual([]); }
        }
      }
      void tail;
    });
  }
  it('it read a real number of texts', () => { expect(texts).toBeGreaterThanOrEqual(300); });
});

describe('the formatter helpers behave', () => {
  it('flags exponents and float noise', () => {
    expect(problems('2.87e-10 V far over the band').length).toBeGreaterThan(0);
    expect(problems('1.4100000000000002e-35 V peak to peak').length).toBeGreaterThan(0);
    expect(problems('3.313 V of 12 V with LM317 and 1N4733A, 1500 µC, 0.7 V')).toEqual([]);
  });
});
