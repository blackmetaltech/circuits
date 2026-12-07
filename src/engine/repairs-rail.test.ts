// R10 (11-30, BUGS.md): R-3's test rows said "DC rail averages 348 V" while the card said "DC rail lowest 313 V, ripple 6 V" for the same right fix.
// Cause: the bench reported each level / metric spec's value from the LAST condition it ran (253 V mains), unlabelled, while the card reads the live run at
// 230 V. Both numbers were right for their own mains voltage; shown side by side they contradicted each other. The bench now reports the value of the
// condition that sets the spec's margin (the worst case) and says which (`measuredIn`), and R-3's ripple spec no longer has a binding lower bound (lo -1
// made the 207 V ripple, the smallest, look like the worst case).
//
// ORACLE: a bridge rectifier, a reservoir capacitor and a constant-current load. For every surface that reports the rail, in one condition:
//   lowest <= average <= peak, ripple = peak - lowest, and average - lowest = ripple / 2 within RIPPLE_SHAPE_TOL x ripple (+ 0.05 V). The rail is a sawtooth:
//   a linear sag at I / C for most of the cycle, then a short recharge along the sine. A pure sawtooth sits exactly at the middle; the recharge is short but
//   rounded, which lifts the average above the middle by a few % of the ripple at 6 V of ripple and by more at 100 V (the recharge then lasts 3 of 10 ms).
// HAND CALCULATION (230 V, 220 µF, 150 mA): peak <= 230 x 1.414 = 325.3 V less two diode drops (0.7 .. 1.1 V each) and the 4.7 Ω drop at the charging peak:
//   the solver gives 318.3 V. Ripple <= I / (2 f C) = 0.15 / (2 x 50 x 220e-6) = 6.82 V (the bound assumes the load is fed for the full 10 ms); solver 5.83 V.
//   Average = peak - ripple / 2 = 318.3 - 2.92 = 315.4 V; solver 315.45 V. The ticket says "about 315 V".
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import type { LevelDef } from '../data/levels/types';
import { dischargeActions, refActions } from './replay';
import { newTicketProgress, type NodeState } from './state';
import { benchTicketRaw } from './ticket-run';

// measured 11-30: at most 1.7 % of the ripple above the middle for 47 .. 220 µF, 5.4 % for the dried 9.9 µF (106 V of ripple)
const RIPPLE_SHAPE_TOL = { healthy: 0.03, dried: 0.08 };
const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
const R3 = def('R-3');
function open(): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) { if (d.id === 'R-3') break; st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 }; }
  e.setState(st);
  expect(e.act('openTicket', ['R-3']).ok).toBe(true);
  return e;
}
const ok = (e: Engine<NodeState>, name: string, ...args: unknown[]) => { const r = e.act(name, args); expect(r.ok, `${name} ${JSON.stringify(args)}: ${r.message}`).toBe(true); return r; };
const q = (e: Engine<NodeState>, name: string): any => e.q(name);
const replay = (e: Engine<NodeState>, acts: { name: string; args?: unknown[] }[]) => { for (const a of acts) ok(e, a.name, ...(a.args ?? [])); };

type Fix = { name: string; c: number | null; variant?: string; shape: number };
const FIXES: Fix[] = [
  { name: 'right fix, 220 µF 400 V', c: 220e-6, shape: RIPPLE_SHAPE_TOL.healthy },
  { name: 'wrong fix, 47 µF 400 V (too small)', c: 47e-6, shape: RIPPLE_SHAPE_TOL.healthy },
  { name: 'wrong fix, 100 µF 400 V (small, passes)', c: 100e-6, shape: RIPPLE_SHAPE_TOL.healthy },
  { name: 'as it came, the dried 220 µF (9.9 µF)', c: null, shape: RIPPLE_SHAPE_TOL.dried },
];
function build(f: Fix): Engine<NodeState> {
  const e = open();
  if (f.c === 220e-6) { replay(e, refActions(R3)); return e; }
  if (f.c === null) { ok(e, 'readSafety'); ok(e, 'power', true); ok(e, 'advance', 4); ok(e, 'runBench'); return e; }
  replay(e, dischargeActions(R3)); ok(e, 'setValue', 'x1', f.c); ok(e, 'power', true); ok(e, 'advance', 4); ok(e, 'runBench');
  return e;
}
/** The player's own bench on this board, one condition at a time, with the rail's lowest and highest added: the same model and window as the test rows. */
function railIn(e: Engine<NodeState>, condId: string): { lowest: number; top: number; mean: number; ripple: number } {
  const probe = 'v(rail)';
  const d: LevelDef = {
    ...R3, bench: {
      ...R3.bench, conditions: R3.bench.conditions.filter((c) => c.id === condId),
      specs: [...R3.bench.specs, { kind: 'metric', id: 'lowest', probe, metric: 'min', lo: -1e9, hi: 1e9 }, { kind: 'metric', id: 'top', probe, metric: 'max', lo: -1e9, hi: 1e9 }],
    },
  };
  const m = benchTicketRaw(e.state as NodeState, d).result.measured!;
  return { lowest: m.lowest!, top: m.top!, mean: m.mean!, ripple: m.ripple! };
}
const fits = (r: { lowest: number; top: number; mean: number; ripple: number }, shape: number, what: string) => {
  expect(r.lowest, what).toBeLessThanOrEqual(r.mean); expect(r.mean, what).toBeLessThanOrEqual(r.top);
  expect(Math.abs(r.ripple - (r.top - r.lowest)), what).toBeLessThan(1e-9);
  expect(Math.abs(r.mean - r.lowest - r.ripple / 2), `${what}: average - lowest = ${r.mean - r.lowest} V against ripple / 2 = ${r.ripple / 2} V`).toBeLessThanOrEqual(shape * r.ripple + 0.05);
};
const conds = R3.bench.conditions.map((c) => c.id);

describe('R-3: every number shown for the DC rail comes from one model (R10)', () => {
  it('hand calculation, right fix at 230 V: peak under 230 x 1.414 less two diode drops, ripple under I / (2 f C), average = peak - ripple / 2', () => {
    const r = railIn(build(FIXES[0]!), '230 V');
    const pk = 230 * Math.SQRT2, bound = 0.15 / (2 * 50 * 220e-6);
    expect(r.top).toBeLessThan(pk - 2 * 0.7); expect(r.top).toBeGreaterThan(pk - 2 * 1.1 - 6);
    expect(r.ripple).toBeLessThanOrEqual(bound); expect(r.ripple).toBeGreaterThan(0.8 * bound);
    expect(Math.abs(r.mean - (r.top - r.ripple / 2))).toBeLessThan(0.3);
  });
  it.each(FIXES.map((f) => [f.name, f] as const))('%s: the bench rail in each mains condition fits lowest <= average <= peak and average - lowest = ripple / 2', (_n, f) => {
    const e = build(f);
    for (const c of conds) fits(railIn(e, c), f.shape, `${f.name}, ${c}`);
  });
  it.each(FIXES.map((f) => [f.name, f] as const))('%s: the test rows quote the worst condition, say which, and match that condition exactly', (_n, f) => {
    const e = build(f); const b = q(e, 'benchResult');
    const per = Object.fromEntries(conds.map((c) => [c, railIn(e, c)]));
    const worstMean = conds.reduce((a, c) => (per[c]!.mean < per[a]!.mean ? c : a));
    const worstRipple = conds.reduce((a, c) => (per[c]!.ripple > per[a]!.ripple ? c : a));
    expect(b.measuredIn.mean).toBe(worstMean); expect(b.measuredIn.ripple).toBe(worstRipple);
    expect(b.measured.mean).toBeCloseTo(per[worstMean]!.mean, 9); expect(b.measured.ripple).toBeCloseTo(per[worstRipple]!.ripple, 9);
    // the failure texts quote, for each condition they name, that condition's own numbers (3 significant digits)
    let quoted = 0;
    for (const fl of b.failures as { key: string; text: string }[]) {
      for (const m of fl.text.matchAll(/(averages|ripples) (\d+(?:\.\d+)?) V[^,;]*, in the (\d+ V) test/g)) {
        const at = per[m[3]!]!, v = m[1] === 'averages' ? at.mean : at.ripple;
        expect(Number(m[2]), fl.text).toBe(Number(v.toPrecision(3))); quoted++;
      }
    }
    if (!b.pass) expect(quoted, 'a failing bench quotes the rail').toBeGreaterThan(0);
  });
  it.each(FIXES.map((f) => [f.name, f] as const))('%s: the card (live run, 230 V) agrees with the bench at 230 V: lowest, ripple and its own words', (_n, f) => {
    const e = build(f);
    if (!(e.state as NodeState).ticket!.live.powered) ok(e, 'power', true);
    ok(e, 'advance', 8); ok(e, 'advance', 8);
    const w = (e.state as NodeState).ticket!.live.watch!, g = q(e, 'gadget'), r = railIn(e, '230 V');
    fits({ lowest: w[0]!, top: w[1]!, mean: w[2]!, ripple: w[1]! - w[0]! }, f.shape, `${f.name}, live`);
    expect(Math.abs(g.value - r.lowest), `card lowest ${g.value} V, bench ${r.lowest} V`).toBeLessThan(0.5);
    expect(Math.abs(g.extra - r.ripple), `card ripple ${g.extra} V, bench ${r.ripple} V`).toBeLessThan(0.3);
    expect(Math.abs(w[2]! - r.mean), `live average ${w[2]} V, bench ${r.mean} V`).toBeLessThan(0.5);
    const nums = [...String(g.note).matchAll(/lowest (\d+(?:\.\d+)?) V|ripples (\d+(?:\.\d+)?) V/g)];
    for (const m of nums) {
      if (m[1]) expect(Math.abs(Number(m[1]) - r.lowest)).toBeLessThan(Math.max(0.5, r.lowest * 0.005));
      if (m[2]) expect(Math.abs(Number(m[2]) - r.ripple)).toBeLessThan(Math.max(0.3, r.ripple * 0.005));
    }
  });
  it('the ticket text\'s "about 315 V" is the right fix\'s average at the nominal 230 V, to 1 %', () => {
    const e = build(FIXES[0]!); const on = String(q(e, 'ticketCard').onBoard);
    const said = Number(/about (\d+) V/.exec(on)![1]);
    expect(Math.abs(said - railIn(e, '230 V').mean) / said).toBeLessThan(0.01);
  });
});
