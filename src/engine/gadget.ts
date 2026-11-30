// Chapter 9: the customer's gadget on the bench, working or not. Driven by simulated values only: the gadget's probe summarised over the last powered live
// frame (live.watch = [min, max, mean, fraction at or above the level], src/sim/live.ts) and the gadget part's model. Never by a bench verdict.
// The contract is documented in docs/API-REPAIRS.md.
import type { LevelDef } from '../data/levels/types';
import { sig } from '../sim/explain';
import { getDef } from './board';
import type { TicketState } from './state';
import { say } from './text';

export interface Gadget {
  kind: 'tape' | 'cd' | 'crt';
  /** The gadget does its job: tape at the right speed, the disc reading and the spindle turning, a steady picture. */
  works: boolean;
  /** 0..1: motor speed / nominal, laser light / nominal, the share of each frame the picture holds. 0 when off. */
  amount: number;
  /** The same quantity unclamped (a tape running fast reads above 1). */
  ratio: number;
  /** The number the gadget shows and its unit: rpm, mA, or the rectified DC rail's lowest volts over the frame. */
  value: number; unit: string;
  /** The band `value` must sit in to work. */
  lo: number; hi: number;
  /** One plain line: what the customer would see. */
  note: string;
  /** cd only: the spindle turns (the disc was read). */
  spindle?: boolean;
  /** cd only: the laser's light, mW. tape only: tape speed, cm/s. crt only: ripple, V peak to peak. */
  extra?: number;
}

const clamp01 = (x: number): number => (x < 0 ? 0 : x > 1 ? 1 : x);
const r4 = (x: number): number => (Number.isFinite(x) ? Math.round(x * 1e4) / 1e4 : 0);
/** Nominal tape speed, cm/s (the compact cassette standard, 1 7/8 inch per second). */
export const TAPE_CMS = 4.76;

/** The capstan motor at a steady load (src/data/parts/repairs.ts): rpm = (V - I0 Ra) / ke, and nothing below the stall voltage I0 Ra. */
export const motorRpm = (m: Record<string, number>, v: number): number => Math.max(0, (v - (m.i ?? 0) * (m.Ra ?? 0)) / (m.ke ?? 1));

export function gadgetOf(def: LevelDef, tk: TicketState): Gadget | null {
  const g = def.gadget; if (!g) return null;
  const part = tk.board.parts.find((p) => p.uid === g.part), m = part ? getDef(part.partId)?.model ?? {} : {};
  const w = tk.live.powered && tk.live.smoked.length === 0 ? tk.live.watch : undefined;
  const off = (note: string, value = 0): Gadget => ({ kind: g.kind, works: false, amount: 0, ratio: 0, value, unit: g.kind === 'tape' ? 'rpm' : g.kind === 'cd' ? 'mA' : 'V', lo: g.lo, hi: g.hi, note, ...(g.kind === 'cd' ? { spindle: false } : {}) });
  if (!w) return off(say(tk.live.powered ? 'gadget.wait' : def.charge ? 'gadget.unplugged' : 'gadget.off'));
  const [lo, hi, mean, frac] = w as [number, number, number, number];
  if (g.kind === 'tape') {
    // the capstan motor at a steady load: rpm = (V - I0 Ra) / ke, and nothing below the stall voltage I0 Ra (src/data/parts/repairs.ts)
    const rpm = motorRpm(m, mean), nom = m.rpm ?? 1, ratio = rpm / nom;
    const works = rpm >= g.lo && rpm <= g.hi;
    const note = say(rpm <= 0 ? 'gadget.tape.stopped' : works ? 'gadget.tape.ok' : rpm < g.lo ? 'gadget.tape.slow' : 'gadget.tape.fast', { pct: sig(ratio * 100, 3) });
    return { kind: 'tape', works, amount: r4(clamp01(ratio)), ratio: r4(ratio), value: sig(rpm, 4), unit: 'rpm', lo: g.lo, hi: g.hi, note, extra: sig(TAPE_CMS * ratio, 3) };
  }
  if (g.kind === 'cd') {
    // the laser lases above its threshold: light = slope (I - Ith); the disc reads (and the spindle turns) with the current in band
    const i = mean, ith = m.Ith ?? 0, inom = m.Inom ?? 1, light = Math.max(0, (m.slope ?? 0) * (i - ith));
    const works = i >= g.lo && i <= g.hi, ratio = (i - ith) / (inom - ith);
    const note = say(i < ith ? 'gadget.cd.dark' : works ? 'gadget.cd.ok' : i < g.lo ? 'gadget.cd.dim' : 'gadget.cd.hot', { ma: sig(i * 1000, 3) });
    return { kind: 'cd', works, amount: r4(clamp01(ratio)), ratio: r4(Math.max(0, ratio)), value: sig(i * 1000, 4), unit: 'mA', lo: g.lo * 1000, hi: g.hi * 1000, note, spindle: works, extra: sig(light * 1000, 3) };
  }
  // crt: the regulator feeds the line stage while the DC rail is at or above its dropout level; the picture holds for that share of the frame. Steady and within the ripple limit: it works.
  const ripple = hi - lo, works = frac >= 0.999 && ripple <= g.hi;
  const note = say(frac <= 0 ? 'gadget.crt.dead' : frac < 0.999 ? 'gadget.crt.drops' : ripple > g.hi ? 'gadget.crt.hum' : 'gadget.crt.ok', { pct: sig(frac * 100, 3), ripple: sig(ripple, 3), min: sig(lo, 3), level: g.level ?? 0 });
  return { kind: 'crt', works, amount: r4(clamp01(frac)), ratio: r4(frac), value: sig(lo, 4), unit: 'V', lo: g.level ?? 0, hi: g.hi, note, extra: sig(ripple, 3) };
}
