// H17 (hand play 5-4): the first build gave a 236 mV swing and the text did not point at a cause. Each common wrong build of the amplifier names its likely leg or part, and the gain and the
// distortion rows of one build give one line (they used to give "the output swung 296 V" for a distortion of 296 %). H15: no reading is printed in exponent notation, and 0 V is never "far over the band".
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { newTicketProgress, type NodeState } from './state';

const d = LEVEL_DEFS.find((x) => x.id === '5-4')!;
function build(edit: (p: any[], i: number) => any[] | null): { pass: boolean; texts: string[] } {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const l of LEVEL_DEFS) if (l.id !== '5-4') st.progress.tickets[l.id] = { ...newTicketProgress(), passed: true, stars: 1 };
  e.setState(st); e.act('openTicket', ['5-4']);
  d.ref.parts.forEach((p, i) => { const a = edit([p.partId, p.value, p.variant, p.x, p.y, p.rot, p.flip], i); if (a) e.act('placePart', a); });
  for (const w of d.ref.wires) e.act('addWire', [w]);
  e.act('runBench', []); const b = e.q('benchResult', []) as any;
  return { pass: b.pass, texts: b.failures.map((f: any) => f.text) };
}
// ref parts: 0 R1 (VCC to base), 1 R2 (base to GND), 2 transistor, 3 RC, 4 RE, 5 input capacitor, 6 output capacitor
const without = (k: number) => (a: any[], i: number) => (i === k ? null : a);

describe('5-4: each common wrong build names the likely leg or part', () => {
  it('the reference passes with no failure text', () => { const b = build((a) => a); expect(b.pass).toBe(true); expect(b.texts).toEqual([]); });
  it.each([
    ['no input capacitor', without(5), /No capacitor joins IN to the base/],
    ['no output capacitor', without(6), /No capacitor joins the collector to OUT/],
    ['no collector resistor', without(3), /No resistor joins VCC to the collector/],
    ['no R1', without(0), /No resistor joins VCC to the base/],
    ['no R2', without(1), /The base has no resistor to GND/],
    ['no emitter resistor', without(4), /There is no emitter resistor to GND/],
    ['the divider the wrong way up', (a: any[], i: number) => (i === 0 ? [a[0], 10e3, ...a.slice(2)] : i === 1 ? [a[0], 68e3, ...a.slice(2)] : a), /divider is the wrong way up.*10 kΩ from VCC to the base and 68 kΩ/],
  ])('%s', (_n, edit, re) => {
    const b = build(edit as never);
    expect(b.pass).toBe(false);
    expect(b.texts.join(' | ')).toMatch(re as RegExp);
    expect(new Set(b.texts).size, 'the gain and distortion rows of one condition do not give two stories').toBeLessThanOrEqual(3);   // one line per beta test
    for (const t of b.texts) { expect(t).not.toMatch(/\d[eE][+-]?\d/); expect(t).not.toMatch(/swung [\d.]+ V peak to peak.*distortion/); }
  });
  it('capacitors the wrong way round are named by the rating text', () => {
    const b = build((a, i) => (i === 5 ? [a[0], a[1], a[2], 4, 8, 0, false] : i === 6 ? [a[0], a[1], a[2], 16, 8, 2, false] : a));
    expect(b.texts.join(' | ')).toMatch(/wrong way round/);
  });
  it('nothing built: 0 V is a miss that is too low, never "far over the band"', () => {
    const b = build(() => null);
    expect(b.texts.join(' | ')).toMatch(/reads 0 V, but it needs 1\.7 to 2\.2 V/);
    expect(b.texts.join(' | ')).not.toMatch(/far over/);
  });
});
