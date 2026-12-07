// Concept cards for jobs 1-1 .. 6-7 (query `primer` / `primers`, docs/API-PRIMERS.md). Each job lists the cards that open before its work; a card is
// built from the catalogue and the solver on first use, memoised, and returned as a copy.
import { say } from '../text';
import { CH1 } from './ch1';
import { CH2 } from './ch2';
import { CH3 } from './ch3';
import { CH4 } from './ch4';
import { CH5 } from './ch5';
import { CH6 } from './ch6';
import { PRIMER_COLOURS, type CardSpec, type Primer, type Quantity } from './types';

export * from './types';

/** Play order of the jobs and the cards that open before each (none for 4-5 and 6-7: nothing new). */
export const JOB_CARDS: Readonly<Record<string, readonly string[]>> = {
  '1-1': ['c1.loop', 'c1.ohm', 'c1.led'], '1-2': ['c1.row', 'c1.tired'], '1-3': ['c1.share', 'c1.power'], '1-4': ['c1.inside'], '1-5': ['c1.node'],
  '2-1': ['c2.divider', 'c2.loading'], '2-2': ['c2.length', 'c2.bridge'], '2-3': ['c2.thevenin'], '2-4': ['c2.gradient'],
  '3-1': ['c3.cap', 'c3.rc', 'c3.probe'], '3-2': ['c3.logic', 'c3.filter'], '3-3': ['c3.coil'], '3-4': ['c3.bank', 'c3.energy'],
  '4-1': ['c4.ac', 'c4.diode', 'c4.ripple'], '4-2': ['c4.zener'], '4-3': ['c4.regheat'], '4-4': ['c4.adj'], '4-5': [],
  '5-1': ['c5.bjt', 'c5.flyback'], '5-2': ['c5.mosfet'], '5-3': ['c5.logic', 'c5.dtl'], '5-4': ['c5.bias', 'c5.gain'], '5-5': ['c5.gm'],
  '6-1': ['c6.opamp', 'c6.feedback'], '6-2': ['c6.noninv'], '6-3': ['c6.db', 'c6.gbw'], '6-4': ['c6.slew'], '6-5': ['c6.ntc', 'c6.comparator'], '6-6': ['c6.integrator'], '6-7': [],
};

const SPECS = new Map<string, CardSpec>([...CH1, ...CH2, ...CH3, ...CH4, ...CH5, ...CH6].map((c) => [c.id, c]));
const memo = new Map<string, Primer>();

/** Every card id that exists (built), in play order. */
export const cardIds = (): string[] => Object.values(JOB_CARDS).flat().filter((id) => SPECS.has(id));

/** One card by id (`c1.loop`), or null when unknown or not built yet. */
export function cardOf(id: unknown): Primer | null {
  if (typeof id !== 'string' || !SPECS.has(id)) return null;
  let hit = memo.get(id);
  if (!hit) {
    const spec = SPECS.get(id)!, steps = spec.build();
    const qs = new Set<Quantity>(steps.flatMap((s) => s.quantities ?? []));
    hit = { id: `primer.${id}`, title: say(`primers.card.${id}.title`), steps, colours: Object.fromEntries([...qs].map((q) => [q, PRIMER_COLOURS[q]])) };
    memo.set(id, hit);
  }
  return structuredClone(hit);
}

/** The cards that open before a job, in order: an empty list for a job with none (4-5, 6-7) and for anything that is not a job 1-1 .. 6-7. */
export function primersOf(id: unknown): Primer[] {
  if (typeof id !== 'string' || !JOB_CARDS[id]) return [];
  return JOB_CARDS[id]!.map((c) => cardOf(c)).filter((c): c is Primer => c !== null);
}

export { PRIMER_KEYS } from './keys.gen';
