// Level text fixes found by the educator's concept map (docs/PRIMERS.md section 7): the 1-1 brief and nudge, hints that gave the reference answer, the 5-1 brief and
// formula hint, the chapter 6 briefs. Each string is pinned to its new wording, and no hint of any job carries a reference part value.
import { describe, expect, it } from 'vitest';
import { LEVEL_DEFS } from '../data/levels';
import { en } from '../locales/en';
import { sig } from '../sim/explain';

const JOBS = LEVEL_DEFS.filter((d) => d.chapter >= 1 && d.chapter <= 6).map((d) => d.id);
const defOf = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
type Any = Record<string, any>;

describe('level text fixes', () => {
  it('1-1: the brief says an LED does not limit its own current (it does not say it has no resistance), and the nudge says "in the loop", not "in series"', () => {
    expect(en['ticket.1-1.brief']).toContain('an LED does not limit its own current, so you must add a resistor that does.');
    expect(en['ticket.1-1.brief']).not.toMatch(/no resistance of its own/);
    expect(en['ticket.1-1.hint.nudge']).toBe('The LED needs something in the loop with it to limit its current.');
  });
  it('5-1: the brief gives the base a tenth of the load current, not "a hundred times more"; the formula hint no longer contradicts itself and takes its base current from the level', () => {
    expect(en['ticket.5-1.brief']).toContain("a base current of about a tenth of the fan's current");
    expect(en['ticket.5-1.brief']).not.toMatch(/hundred times/);
    expect(en['ticket.5-1.hint.equation']).toContain('A forced gain of {beta} asks the base for {ib} A, and the pin may give at most 20 mA through its {rpin} ohm.');
    expect(en['ticket.5-1.hint.equation']).not.toMatch(/push less|use a part whose actual gain/);
    expect(Object.keys((defOf('5-1') as Any).hints.equation.vars)).toContain('ib');
  });
  it('6-1 says "stuck near one rail"; 6-6 puts the output at -10.5 V, the lowest it can go, not at a rail (the rails are 12 V)', () => {
    expect(en['ticket.6-1.brief']).toContain('stuck near one rail');
    expect(en['ticket.6-1.brief']).not.toMatch(/stuck at one rail/);
    expect(en['ticket.6-6.brief']).toContain('it sits down at -10.5 V, as low as the output can go, flattened.');
    expect(en['ticket.6-6.brief']).not.toMatch(/10\.5 V rail/);
  });
});

describe('level hints do not hand over the reference answer', () => {
  /** A reference part value in the units a hint would print it. */
  const forms = (v: number, partId: string): RegExp[] => {
    const f: string[] = [];
    if (partId.startsWith('res') || partId.startsWith('pot')) f.push(`${sig(v, 3)} ?(ohm|Ω)`, `${sig(v / 1e3, 3)} ?(kilohm|kΩ|k)`, `${sig(v / 1e6, 3)} ?(megohm|MΩ)`);
    if (partId.startsWith('cap')) f.push(`${sig(v * 1e6, 3)} ?(microfarad|µF|uF)`, `${sig(v * 1e9, 3)} ?(nanofarad|nF)`);
    return f.map((x) => new RegExp(`(^|[^\\d.])${x.replace(/\./g, '\\.')}`, 'i'));
  };
  it('no hint string of a job (either tier) contains a reference part value of that job', () => {
    const bad: string[] = [];
    for (const j of JOBS) {
      const d = defOf(j) as Any;
      for (const [k, v] of Object.entries(en)) {
        if (!(k.startsWith(`ticket.${j}.hint.`))) continue;
        for (const p of d.ref.parts) if (typeof p.value === 'number') for (const re of forms(p.value, p.partId)) if (re.test(v)) bad.push(`${k} gives ${p.partId} ${p.value}: ${v}`);
      }
    }
    expect(bad).toEqual([]);
  });
});


