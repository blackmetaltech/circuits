// Chapter 9: the customer's gadget on the bench, working or not. Driven by simulated values only: the gadget's probe summarised over the last powered live
// frame (live.watch = [min, max, mean, fraction at or above the level], src/sim/live.ts) and the gadget part's model. Never by a bench verdict.
// The contract is documented in docs/API-REPAIRS.md.
import type { LevelDef } from '../data/levels/types';
import { sig } from '../sim/explain';
import { getDef } from './board';
import type { TicketState } from './state';
import { say } from './text';

export interface Gadget {
  kind: 'tape' | 'cd' | 'crt' | 'boombox' | 'handheld' | 'vcr' | 'pager';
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
  /** cd only: the laser's light, mW. tape only: tape speed, cm/s. crt only: ripple, V peak to peak. boombox: the good (left) channel's level, V peak to peak. handheld: the lowest rail over the frame, V.
   *  vcr and pager: the rail's ripple, V peak to peak. */
  extra?: number;
  /** handheld only: the game restarts (the rail went under the chip's brown-out level during the frame). */
  resets?: boolean;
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
  // the four newer gadgets (R-4 .. R-7) show what the board does even with a burnt part on it (R-6 arrives with two: the set is dead, and says so); they work only once nothing on the board is burnt
  if (g.kind === 'boombox' || g.kind === 'handheld' || g.kind === 'vcr' || g.kind === 'pager') return gadgetOfLater(def, tk, off);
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

/** R-4 .. R-7. Each is a function of the watched probe over the last frame ([min, max, mean, share at or above `level`]) and nothing else.
 *  boombox: speaker voltage peak to peak against its band and against the good channel's. handheld: the supply rail's lowest and mean voltage against the chip's brown-out level (`lo`) and the screen's
 *  contrast level (`level`); `hi` is the full cell voltage. vcr: the 5 V logic rail inside its band (`lo` .. `hi`). pager: the boost output's mean inside `lo` .. `hi` with ripple at most 0.4 V; `level` is the nominal 3 V. */
function gadgetOfLater(def: LevelDef, tk: TicketState, off: (note: string, value?: number) => Gadget): Gadget {
  const g = def.gadget!, burnt = tk.live.smoked.length > 0, w = tk.live.powered ? tk.live.watch : undefined;
  if (!w) return off(say(tk.live.powered ? 'gadget.wait' : def.charge ? 'gadget.unplugged' : 'gadget.off'));
  const [lo, hi, mean] = w as [number, number, number, number], span = hi - lo;
  if (g.kind === 'boombox') {
    const w2 = tk.live.watch2, good = w2 ? (w2[1]! - w2[0]!) : 0, ratio = good > 0 ? span / good : 0;
    const works = !burnt && span >= g.lo && span <= g.hi;
    const note = say(span < 0.1 * Math.max(good, g.lo) ? 'gadget.boombox.dead' : span < g.lo ? 'gadget.boombox.weak' : span > g.hi ? 'gadget.boombox.loud' : 'gadget.boombox.ok', { vpp: sig(span, 3), good: sig(good, 3) });
    return { kind: 'boombox', works, amount: r4(clamp01(ratio)), ratio: r4(ratio), value: sig(span, 3), unit: 'V', lo: g.lo, hi: g.hi, note, extra: sig(good, 3) };
  }
  if (g.kind === 'handheld') {
    const full = g.hi, level = g.level ?? 0, resets = lo < g.lo, dim = mean < level, ratio = mean / full;
    const works = !burnt && !resets && !dim;
    const note = say(resets ? 'gadget.handheld.reset' : dim ? 'gadget.handheld.dim' : 'gadget.handheld.ok', { min: sig(lo, 3), mean: sig(mean, 3), lo: g.lo, level });
    return { kind: 'handheld', works, amount: r4(clamp01(ratio)), ratio: r4(ratio), value: sig(mean, 3), unit: 'V', lo: g.lo, hi: g.hi, note, extra: sig(lo, 3), resets };
  }
  if (g.kind === 'vcr') {
    const ratio = mean / ((g.lo + g.hi) / 2), works = !burnt && lo >= g.lo && hi <= g.hi;
    const note = say(mean < 0.5 ? 'gadget.vcr.dead' : lo < g.lo ? 'gadget.vcr.low' : hi > g.hi ? 'gadget.vcr.high' : 'gadget.vcr.ok', { v: sig(mean, 3) });
    return { kind: 'vcr', works, amount: r4(clamp01(ratio)), ratio: r4(ratio), value: sig(mean, 3), unit: 'V', lo: g.lo, hi: g.hi, note, extra: sig(span, 3) };
  }
  const nominal = g.level ?? 3, ratio = mean / nominal, works = !burnt && mean >= g.lo && mean <= g.hi && span <= 0.4;
  const note = say(mean < 1.7 ? 'gadget.pager.dead' : mean < g.lo ? 'gadget.pager.weak' : mean > g.hi ? 'gadget.pager.high' : span > 0.4 ? 'gadget.pager.noisy' : 'gadget.pager.ok', { v: sig(mean, 3), lo: g.lo });
  return { kind: 'pager', works, amount: r4(clamp01(ratio)), ratio: r4(ratio), value: sig(mean, 3), unit: 'V', lo: g.lo, hi: g.hi, note, extra: sig(span, 3) };
}
