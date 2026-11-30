// Helpers the chapter files share: netlists from catalogue parts and plain elements, operating points and transients from the MNA solver, and the card
// pieces (steps, demos). Nothing here has a number of its own: every value on a card is computed in the chapter files from the catalogue and the solver.
import type { PlacedPart } from '../../sim/board/types';
import { EXPANDERS, NetlistBuilder } from '../../sim/mna/netlist';
import { compileNetlist } from '../../sim/mna/compile';
import { solveOp, nodeVoltage } from '../../sim/mna/op';
import { runTran } from '../../sim/mna/tran';
import type { Circuit } from '../../sim/mna/types';
import type { Wave } from '../../sim/mna/waveforms';
import { sig } from '../../sim/explain';
import { exp, log } from '@core/numerics/dmath';
import { getDef } from '../board';
import { say, type Vars } from '../text';
import type { DemoControl, DemoReadout, DemoSetting, PrimerDemo, PrimerPlot, PrimerStep, Quantity } from './types';

export { sig, getDef };

/** The fewest samples any curve on a card is drawn from (primers.test.ts holds every plot to it; the Godot card draws them as a smooth line). */
export const MIN_SAMPLES = 32;
/**
 * Engine samples of a curve: `f(t)` gives the point (x, y) for the control value t. t runs over [lo, hi] on `n` grid points (log-spaced when `log`),
 * merged with `stops` (the demo's own control values, so the curve passes exactly through every setting the player can pick). Same input, same samples.
 */
export function sample(f: (t: number) => [number, number], lo: number, hi: number, o: { n?: number; log?: boolean; stops?: readonly number[] } = {}): { x: number[]; y: number[] } {
  const n = Math.max(o.n ?? 48, MIN_SAMPLES), ts: number[] = [];
  for (let k = 0; k < n; k++) { const u = k / (n - 1); ts.push(o.log ? lo * exp(u * log(hi / lo)) : lo + (hi - lo) * u); }
  for (const t of o.stops ?? []) if (t >= lo - 1e-12 && t <= hi + 1e-12 && !ts.some((u) => Math.abs(u - t) <= 1e-9 * Math.max(1, Math.abs(t)))) ts.push(t);
  ts.sort((a, b) => a - b);
  const pts = ts.map(f).sort((a, b) => a[0] - b[0]);   // a curve to draw is a function of x
  return { x: pts.map((p) => r4(p[0])), y: pts.map((p) => r4(p[1])) };
}
/** `sample` for a plain y = f(x). */
export const dense = (f: (x: number) => number, lo: number, hi: number, o: { n?: number; log?: boolean; stops?: readonly number[] } = {}): { x: number[]; y: number[] } => sample((t) => [t, f(t)], lo, hi, o);
export const r3 = (x: number): number => sig(x, 3);
export const r4 = (x: number): number => sig(x, 4);

/** A catalogue part in a netlist: [uid, partId, value (or null), variant, { pinName: nodeName }]. Node name '0' is ground. */
export type PartSpec = [string, string, number | null, string, Record<string, string>];
/** A plain element: [kind (R V I C L ...), id, node a, node b, params, wave?]. */
export type ElSpec = [string, string, string, string, Record<string, number>, Wave?];

const place = (uid: string, partId: string, value: number | null, variant: string): PlacedPart => ({ uid, partId, value, variant, x: 0, y: 0, rot: 0, flip: false } as PlacedPart);

/** Compile catalogue parts (expanded with the board's expanders) plus plain elements into one circuit. */
export function ckt(parts: PartSpec[], els: ElSpec[] = []): Circuit {
  const b = new NetlistBuilder();
  for (const [uid, partId, value, variant, pins] of parts) {
    const def = getDef(partId)!, ex = EXPANDERS[def.kind]!;
    const nodes = def.pins.map((p) => b.node(pins[p] ?? '0'));
    for (const el of ex({ part: place(uid, partId, value, variant), def, nodes })) b.add(el);
  }
  for (const [kind, id, a, c, p, wave] of els) b.add({ id, kind, owner: '', nodes: [b.node(a), b.node(c)], p, ...(wave ? { wave } : {}) });
  const r = compileNetlist(b.build());
  if (!r.ok) throw new Error('primers: netlist does not compile');
  return r.circuit;
}

export interface Op { v: (node: string) => number; /** Current into terminal 0 of an element, A (through a resistor a to b: a to b). */ i: (elementId: string) => number }
/** The operating point of a circuit. */
export function op(c: Circuit): Op {
  const o = solveOp(c); if (!o.ok) throw new Error('primers: no operating point');
  return {
    v: (n) => nodeVoltage(o.x, c.nodeIndex[n.toLowerCase()]!),
    i: (id) => { const e = c.elements[c.elementIndex[id]!]!; return e.dev.terminalCurrents(e, o.x, new Array(c.stateSize).fill(0))[0]!; },
  };
}
/** A transient; `series` has what `probes` asked for. */
export function tran(c: Circuit, o: { h: number; tStop: number; probes: string[]; ic?: 'zero' | 'op'; decimate?: number }): { t: number[]; series: Record<string, number[]> } {
  const r = runTran(c, { ic: 'zero', ...o });
  if (!r.ok) throw new Error('primers: transient failed');
  return { t: r.t, series: r.series };
}

// ---------------------------------------------------------------- steps and demos
/** A step: title and text from `primers.<pic>.title` and `.text`, the formula from `.formula` when `formula` is true. */
export function step(pic: string, vars: Vars, extra: Omit<PrimerStep, 'pic' | 'title' | 'text' | 'formula'> & { formula?: boolean } = {}): PrimerStep {
  const { formula, ...rest } = extra;
  return { pic, title: say(`primers.${pic}.title`, vars), text: say(`primers.${pic}.text`, vars), ...(formula ? { formula: say(`primers.${pic}.formula`, vars) } : {}), ...rest };
}

export type CtlSpec = { id: string; unit: string; quantity: Quantity } & ({ options: number[]; initial?: number } | { min: number; max: number; step: number; initial: number });
export type OutSpec = { id: string; unit: string; quantity: Quantity };
/** Values of a control: its options, or its grid min..max (exact to 1e-6). */
export const ctlValues = (c: CtlSpec): number[] => {
  if ('options' in c) return c.options;
  const out: number[] = [], n = Math.round((c.max - c.min) / c.step);
  for (let k = 0; k <= n; k++) out.push(Number((c.min + k * c.step).toFixed(6)));
  return out;
};
/** A demo: every combination of the controls gets one setting from `f` (a solver run). Labels: `primers.ctl.<pic>.<id>`, `primers.out.<pic>.<id>`, flags `primers.flag.<id>`. */
export function demo(pic: string, ctls: CtlSpec[], outs: OutSpec[], f: (at: Record<string, number>) => { values: Record<string, number>; flags?: string[]; plot?: PrimerPlot },
  o: { plot?: PrimerPlot; flags?: string[] } = {}): PrimerDemo {
  const controls: DemoControl[] = ctls.map((c) => ({
    id: c.id, label: say(`primers.ctl.${pic}.${c.id}`), unit: c.unit, quantity: c.quantity, kind: 'options' in c ? 'pick' : 'range',
    ...('options' in c ? { options: c.options, initial: c.initial ?? c.options[0]! } : { min: c.min, max: c.max, step: c.step, initial: c.initial }),
  }));
  const readouts: DemoReadout[] = outs.map((x) => ({ id: x.id, label: say(`primers.out.${pic}.${x.id}`), unit: x.unit, quantity: x.quantity }));
  let combos: Record<string, number>[] = [{}];
  for (const c of ctls) combos = combos.flatMap((a) => ctlValues(c).map((v) => ({ ...a, [c.id]: v })));
  const settings: DemoSetting[] = combos.map((at) => { const r = f(at); return { at, values: r.values, ...(r.flags?.length ? { flags: r.flags } : {}), ...(r.plot ? { plot: r.plot } : {}) }; });
  const flagIds = o.flags ?? [...new Set(settings.flatMap((s) => s.flags ?? []))];
  return { controls, readouts, settings, ...(o.plot ? { plot: o.plot } : {}), ...(flagIds.length ? { labels: Object.fromEntries(flagIds.map((id) => [id, say(`primers.flag.${id}`)])) } : {}) };
}

/** Plot axes labels by key: `primers.axis.<id>` (every label ends with its unit in brackets). */
export const axis = (id: string): string => say(`primers.axis.${id}`);
export const mark = (id: string, vars: Vars = {}): string => say(`primers.mark.${id}`, vars);
/** A curve's name on a plot with more than one: `primers.series.<id>`. */
export const series = (id: string, vars: Vars = {}): string => say(`primers.series.${id}`, vars);

// ---------------------------------------------------------------- shared closed forms
export const VT = 0.02585;   // thermal voltage the catalogue uses, V (2N3904 / 2N2222A notes: 25.85 mV)
