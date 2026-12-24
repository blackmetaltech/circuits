// 0.9 testbed devices: six job boards with their reference fix built, and the numbers their cards and breaks quote (godot/look2/testbed.gd).
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import type { NodeState } from './state';

function load(id: string) {
  const ref = LEVEL_DEFS.find((d) => d.id === id)!.ref!;
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  expect(e.act('newGame', [1, 'sandbox']).ok).toBe(true); expect(e.act('openTicket', [id]).ok).toBe(true);
  const tk = () => (e.state as NodeState).ticket!;
  for (const p of tk().board.parts.filter((p) => !p.fixed)) e.act('deletePart', [p.uid]);
  for (const w of tk().board.wires.filter((w) => !w.fixed)) e.act('deleteWire', [w.wid]);
  const r = e.act('loadBoard', [{ parts: ref.parts, wires: ref.wires.map((path) => ({ path })) }]); expect(r.ok, r.message).toBe(true);
  const at = (x: number, y: number) => tk().board.parts.find((p) => p.x === x && p.y === y)!.uid;
  /** Power on, advance n frames; the voltage on a pad per frame. */
  const run = (n: number, pad: [number, number]) => {
    expect(e.act('power', [true]).ok).toBe(true); const out: { t: number; v: number }[] = [];
    for (let i = 0; i < n; i++) { e.act('advance', [1]); const f = e.q('liveFrame') as any; out.push({ t: f.t, v: f.nodes.find((q: any) => q.pads.some((p: any) => p[0] === pad[0] && p[1] === pad[1])).v }); }
    expect(tk().live.smoked).toEqual([]); return out;
  };
  const span = (xs: { v: number }[]) => { const q = xs.slice(xs.length >> 1).map((x) => x.v); return [Math.min(...q), Math.max(...q)] as const; };
  return { e, at, run, span };
}
const reach = (xs: { t: number; v: number }[], v: number) => xs.find((x) => x.v >= v)?.t ?? Infinity;

describe('testbed devices (0.9)', () => {
  it('camera flash timer: 63 % in about 1 s; about 0.2 s with 22 uF; at once with the resistor bridged', () => {
    const a = load('3-1'); expect(reach(a.run(80, [14, 2]), 6.32)).toBeCloseTo(1.0, 1);
    const b = load('3-1'); expect(b.e.act('setValue', [b.at(14, 4), 22e-6]).ok).toBe(true); expect(reach(b.run(40, [14, 2]), 6.32)).toBeCloseTo(0.22, 1);
    const c = load('3-1'); expect(c.e.act('addWire', [[[4, 2], [8, 2]]]).ok).toBe(true); expect(c.run(3, [14, 2])[0]!.v).toBeGreaterThan(9.9);
  });
  it('arcade button: the input swings back up during the bounce only without the capacitor; 1 uF is slower but clean', () => {
    const rises = (xs: { v: number }[]) => xs.filter((x, i) => i > 0 && xs[i - 1]!.v < 2.5 && x.v >= 2.5).length;
    const a = load('3-2'), clean = a.run(250, [14, 8]); expect(rises(clean)).toBe(1);
    const c = load('3-2'); expect(c.e.act('setValue', [c.at(14, 9), 1e-6]).ok).toBe(true); const slow = c.run(250, [14, 8]); expect(rises(slow)).toBe(1);
    const press = (xs: { t: number; v: number }[]) => xs.find((x) => x.v < 2.5)!.t; expect(press(slow)).toBeGreaterThan(press(clean) + 0.01);
    const b = load('3-2'); b.e.act('deletePart', [b.at(14, 9)]); const raw = b.run(250, [14, 8]); expect(rises(raw)).toBeGreaterThan(1);
  });
  it('adjustable supply: 3.30 V; about 7 V with the lower resistor lifted; 1.25 V with it shorted', () => {
    const a = load('4-4'); expect(a.span(a.run(40, [22, 2]))[1]).toBeCloseTo(3.3, 1);
    const b = load('4-4'); b.e.act('deletePart', [b.at(4, 12)]); expect(b.span(b.run(40, [22, 2]))[1]).toBeCloseTo(7.0, 1);
    const c = load('4-4'); expect(c.e.act('addWire', [[[4, 12], [8, 12]]]).ok).toBe(true); expect(c.span(c.run(40, [22, 2]))[1]).toBeCloseTo(1.25, 2);
  });
  it('synth preamp: about 1 V peak; 0.1 to 7.9 V at the collector with the emitter resistor shorted; nothing without the lower bias resistor', () => {
    const a = load('5-4'), s = a.span(a.run(600, [22, 8])); expect(s[1]).toBeGreaterThan(0.85); expect(s[1]).toBeLessThan(1.1);
    const b = load('5-4'); expect(b.e.act('addWire', [[[12, 11], [12, 15]]]).ok).toBe(true); const c = b.span(b.run(600, [12, 8])); expect(c[0]).toBeCloseTo(0.1, 1); expect(c[1]).toBeCloseTo(7.9, 1);
    const d = load('5-4'); d.e.act('deletePart', [d.at(8, 9)]); const q = d.span(d.run(600, [22, 8])); expect(q[1] - q[0]).toBeLessThan(0.05);
  });
  it('microphone preamp: 0.47 V; rail to rail with no feedback; 46 mV with 47 k', () => {
    const a = load('6-1'); expect(a.span(a.run(300, [22, 8]))[1]).toBeCloseTo(0.47, 1);
    const b = load('6-1'); b.e.act('deletePart', [b.at(7, 4)]); const s = b.span(b.run(300, [22, 8])); expect(s[0]).toBeCloseTo(-10.5, 1); expect(s[1]).toBeCloseTo(10.5, 1);
    const c = load('6-1'); expect(c.e.act('setValue', [c.at(7, 4), 47e3]).ok).toBe(true); expect(c.span(c.run(300, [22, 8]))[1]).toBeCloseTo(0.046, 3);
  });
  it('function generator: a 2 V triangle; it slides to -10.5 V without the resistor; 0.96 V with 47 nF', () => {
    const pp = (s: readonly [number, number]) => s[1] - s[0];
    const a = load('6-6'); expect(pp(a.span(a.run(1200, [22, 8])))).toBeCloseTo(2.03, 1);
    const b = load('6-6'); b.e.act('deletePart', [b.at(7, 2)]); expect(b.span(b.run(1200, [22, 8]))[0]).toBeCloseTo(-10.5, 1);
    const c = load('6-6'); expect(c.e.act('setValue', [c.at(7, 4), 47e-9]).ok).toBe(true); expect(pp(c.span(c.run(2400, [22, 8])))).toBeCloseTo(0.96, 1);
  }, 60000);
});
