// Live frame pipeline (DESIGN §3.11, §8.6): compileIfDirty (the rig memo) → topologyCheck → dcopIfNeeded → transientAdvance(frame) →
// thermalAdvance(wallDt × thermalSpeed) → ratingsAndSmoke → scopeCapture(decimate). Pure and deterministic: no clock (one frame is a FIXED
// sim-time quantum `frameSim` and a FIXED thermal quantum), the persisted state is plain JSON, and resuming from a JSON round trip of
// `LiveLike` is bit-identical to carrying on in memory (advance(a); advance(b) from a save equals the uninterrupted run).
//
// ASSUMPTIONS (reported): the rig is rebuilt each call (compile is memoised by netlist hash); each frame starts a fresh TranState whose tStop
// is the frame end, so frame boundaries are step boundaries; instant failures (§3.9) are evaluated over the steps of ONE frame, so a 50 ms
// dwell rule accumulates only within a frame; ratings warnings are not stored (the `ratings` query recomputes them from the saved solution).
import { solveOp } from './mna/op';
import { makeProbe, tranAdvance, tranInit, tranWork, type TranState } from './mna/tran';
import { interpAt } from './bench/measure';
import { CAP_OVER, CAP_OVER_S, ELEC_REVERSE_S, ELEC_REVERSE_V, instantFailures } from './smoke';
import { dwell, partPower, partSignals, ratingProbes, sig as sigOf, stepThermal, thetaTotal, type Window } from './thermal';
import { explainSolve, sig } from './explain';
import type { Rig, RigIssue } from './rig';

/** Wall time of one live frame (30 Hz). Thermal runs thermalSpeed times faster than this. */
export const LIVE_FRAME_WALL_DT = 1 / 30;
/** One scope screen (10 divisions) holds this many points; the ring holds two screens. */
export const SCOPE_SCREEN_POINTS = 256;

export interface LiveCfg {
  frameSim: number; h: number; thermalSpeed: number; ambientC: number; xCap: number; histCap: number; scopeCap: number; timePerDiv: number;
  /** Initial condition of the transient: 'zero' (capacitors empty, the supply steps on at t = 0) or 'op' (the circuit has been on for ever: a pulled-up input at rest). */
  ic?: 'zero' | 'op';
  /** Single sweep (chapter 3): the capture holds ONE screen from power-on and stops, so the trace forms once and stays. */
  oneShot?: boolean;
  /** Chapter 9: a probe expression (resolved) summarised over each frame into `live.watch` = [min, max, time-weighted mean, fraction of the frame at or above `level`]. */
  watch?: { probe: string; level: number };
  /** Chapter 9 (R-4): a second watched probe, summarised the same way into `live.watch2` (the good channel the faulty one is compared with). */
  watch2?: { probe: string; level: number };
}
export interface LiveLike {
  powered: boolean; frame: number; t: number; x: number[]; hist: number[]; temps: Record<string, number>; smoked: string[];
  status: 'ok' | 'float' | 'noconv' | 'loop' | 'big'; h: number; be: number;
  scope: { ch1: number[]; ch2: number[]; t0: number; dt: number };
  /** Sim seconds each capacitor has spent over its rating / reversed (the 50 ms and 0.5 s vent rules, kept across frames). */
  dw?: Record<string, number>;
  /** Chapter 9: the watched probe over the last frame (see LiveCfg.watch). */
  watch?: number[];
  /** Chapter 9 (R-4): the second watched probe over the last frame (see LiveCfg.watch2). */
  watch2?: number[];
}
export interface LiveEvent { part: string; key: string; vars: Record<string, string | number> }
export interface AdvanceOut { events: LiveEvent[]; issues: RigIssue[]; frames: number }

const q2 = (v: number): number => Math.round(v * 100) / 100;
const q5 = (v: number): number => (Number.isFinite(v) ? Math.round(v * 1e5) / 1e5 : 0);

/** Parts cool (or heat) toward ambient with P = power(uid); `power` null = unpowered (P = 0). */
function thermalStep(live: LiveLike, rig: Rig, cfg: LiveCfg, power: ((uid: string) => number) | null, out: LiveEvent[]): void {
  const dt = LIVE_FRAME_WALL_DT * cfg.thermalSpeed, ta = cfg.ambientC;
  for (const part of rig.rated) {
    if (live.smoked.includes(part.id)) { delete live.temps[part.id]; continue; }
    if (part.kind === 'REG' && power) {   // a regulator's junction is the macro's own (its thermal shutdown latch cycles around 135-150 C): show that, and never smoke it
      const ce = rig.circuit?.elements.find((x) => (x.el.owner || x.el.id) === part.id && x.el.kind === 'REG');
      if (ce && ce.el.p.thermal) { live.temps[part.id] = q2(ta + (live.hist[ce.so] ?? 0)); continue; }
    }
    const P = power ? power(part.id) : 0;
    const T0 = live.temps[part.id] ?? ta;
    if (!power && live.temps[part.id] === undefined) continue;
    const T = q2(stepThermal(T0, P, dt, part.thermal, ta, thetaTotal(part.thermal, part.heatsink)));
    if (T > part.thermal.tFail) {
      live.smoked.push(part.id); delete live.temps[part.id];
      const rated = part.ratings.P ?? part.ratings.Pd ?? 0;
      if (part.kind === 'R') out.push({ part: part.id, key: 'smoke.resistor', vars: { part: part.id, P: sig(P), Prated: rated, ratio: rated > 0 ? sig(P / rated) : 0, T: sig(T), tFail: part.thermal.tFail } });
      else out.push({ part: part.id, key: 'smoke.thermal', vars: { part: part.id, P: sig(P), T: sig(T), tFail: part.thermal.tFail } });
    } else if (Math.abs(T - ta) < 0.5 && P === 0) delete live.temps[part.id];
    else live.temps[part.id] = T;
  }
}

function clearScope(live: LiveLike): void { live.scope.ch1 = []; live.scope.ch2 = []; live.scope.dt = 0; live.scope.t0 = 0; }

function capture(live: LiveLike, cfg: LiveCfg, ts: number[], y1: number[], y2: number[], tEnd: number): void {
  const dt = (10 * cfg.timePerDiv) / SCOPE_SCREEN_POINTS, sc = live.scope;
  if (sc.dt !== dt || sc.ch1.length === 0) {
    sc.ch1 = []; sc.ch2 = []; sc.dt = dt;
    let k = 0; while (k * dt < ts[0]! - 1e-12) k++;   // first grid point at or after the frame start (loop, no Math.ceil on a quotient)
    sc.t0 = k * dt;
  }
  const cap = cfg.oneShot ? SCOPE_SCREEN_POINTS : Infinity;
  while (sc.ch1.length < cap) {
    const tq = sc.t0 + sc.ch1.length * dt;
    if (tq > tEnd + 1e-12) break;
    sc.ch1.push(q5(y1.length ? interpAt(ts, y1, tq) : 0)); sc.ch2.push(q5(y2.length ? interpAt(ts, y2, tq) : 0));
  }
  const over = cfg.oneShot ? 0 : sc.ch1.length - cfg.scopeCap;
  if (over > 0) { sc.ch1.splice(0, over); sc.ch2.splice(0, over); sc.t0 += over * dt; }
}

/** Chapter 9: [min, max, time-weighted mean, fraction of the time at or above `level`] of a sampled series (trapezoids; the crossing inside a step is interpolated). Rounded to 1e-6. */
export function summarise(t: readonly number[], y: readonly number[], level: number): number[] {
  const r6 = (v: number): number => (Number.isFinite(v) ? Math.round(v * 1e6) / 1e6 : 0);
  if (y.length === 0) return [0, 0, 0, 0];
  let lo = y[0]!, hi = y[0]!, area = 0, above = 0;
  for (const v of y) { if (v < lo) lo = v; if (v > hi) hi = v; }
  const span = t[t.length - 1]! - t[0]!;
  for (let k = 1; k < y.length; k++) {
    const dt = t[k]! - t[k - 1]!, a = y[k - 1]!, b = y[k]!;
    area += ((a + b) / 2) * dt;
    if (a >= level && b >= level) above += dt;
    else if (a >= level || b >= level) above += dt * (Math.max(a, b) - level) / Math.abs(b - a);
  }
  return span > 0 ? [r6(lo), r6(hi), r6(area / span), r6(above / span)] : [r6(lo), r6(hi), r6(y[0]!), y[0]! >= level ? 1 : 0];
}

/** Advance `frames` live frames in place. */
export function advanceLive(live: LiveLike, rig: Rig, cfg: LiveCfg, frames: number): AdvanceOut {
  const out: AdvanceOut = { events: [], issues: [], frames: 0 };
  const ckt = rig.circuit;
  for (let f = 0; f < frames; f++) {
    live.frame += 1; out.frames++;
    out.issues = [];
    if (!live.powered) { thermalStep(live, rig, cfg, null, out.events); live.status = 'ok'; continue; }
    // ---- topology check (blocking problems are explained, never solved)
    const blocks = ckt ? ckt.issues.filter((i) => i.severity === 'block').map((i) => ({ key: i.key, vars: i.vars })) : [];
    if (rig.errors.length > 0 || blocks.length > 0 || !ckt) {
      out.issues = rig.errors.length > 0 ? rig.errors : blocks;
      live.status = rig.errors.some((e) => e.key === 'rig.noGround') ? 'float' : 'loop'; live.x = []; live.hist = []; live.h = 0; live.be = 0;
      thermalStep(live, rig, cfg, null, out.events); continue;
    }
    if (ckt.dim > cfg.xCap || ckt.stateSize > cfg.histCap) {
      out.issues = [{ key: 'live.big', vars: { dim: ckt.dim, cap: cfg.xCap } }]; live.status = 'big'; live.x = []; live.hist = []; live.h = 0; live.be = 0;
      thermalStep(live, rig, cfg, null, out.events); continue;
    }
    const warns = ckt.issues.filter((i) => i.severity === 'warn').map((i) => ({ key: i.key, vars: i.vars }));
    if (ckt.dim === 0) { live.t += cfg.frameSim; live.status = 'ok'; thermalStep(live, rig, cfg, () => 0, out.events); continue; }

    // ---- DC operating point (first frame after power-on or after the circuit's shape changed), then the transient from power-on
    let st: TranState;
    if (live.x.length !== ckt.dim || live.hist.length !== ckt.stateSize || !(live.h > 0)) {
      const op = solveOp(ckt);
      if (!op.ok) {
        const ex = op.failure ? explainSolve(op.failure) : { key: 'solve.noConverge', vars: {} };
        out.issues = [{ key: ex.key, vars: ex.vars }]; live.status = 'noconv'; thermalStep(live, rig, cfg, null, out.events); continue;
      }
      clearScope(live); live.t = 0;
      const init = tranInit(ckt, { h: cfg.h, tStop: cfg.frameSim, ic: cfg.ic ?? 'zero' });
      if (!init.ok) {
        const ex = init.failure ? explainSolve(init.failure) : { key: 'solve.noConverge', vars: {} };
        out.issues = [{ key: ex.key, vars: ex.vars }]; live.status = 'noconv'; thermalStep(live, rig, cfg, null, out.events); continue;
      }
      st = init.st;
    } else {
      st = { t: live.t, h: live.h, h0: cfg.h, tStop: live.t + cfg.frameSim, x: live.x.slice(), state: live.hist.slice(), be: live.be, method: 'auto', ramp: false, gmin: 1e-12, done: false, stats: { steps: 0, newtonIters: 0, rejected: 0 } };
    }
    // ---- transient advance, recording the probes the ratings and the scope need
    const names = ratingProbes(rig, rig.rated);
    const fns = names.map((n) => makeProbe(ckt, n));
    const sf = rig.scope.map((e) => (e ? makeProbe(ckt, e) : null));
    let wf: ((x: Float64Array, s: number[]) => number) | null = null;
    if (cfg.watch) { try { wf = makeProbe(ckt, cfg.watch.probe); } catch { wf = null; } }
    let w2f: ((x: Float64Array, s: number[]) => number) | null = null;
    if (cfg.watch2) { try { w2f = makeProbe(ckt, cfg.watch2.probe); } catch { w2f = null; } }
    const ts: number[] = [st.t], series: Record<string, number[]> = {}, y1: number[] = [], y2: number[] = [], yw: number[] = [], yw2: number[] = [];
    const x0 = Float64Array.from(st.x);
    names.forEach((n, i) => { series[n] = [fns[i]!(x0, st.state)]; });
    if (sf[0]) y1.push(sf[0](x0, st.state)); if (sf[1]) y2.push(sf[1](x0, st.state)); if (wf) yw.push(wf(x0, st.state)); if (w2f) yw2.push(w2f(x0, st.state));
    const r = tranAdvance(tranWork(ckt, st, true), st, Infinity, (s) => {
      ts.push(s.t); names.forEach((n, i) => series[n]!.push(fns[i]!(s.x, s.state)));
      if (sf[0]) y1.push(sf[0](s.x, s.state)); if (sf[1]) y2.push(sf[1](s.x, s.state)); if (wf) yw.push(wf(s.x, s.state)); if (w2f) yw2.push(w2f(s.x, s.state));
    });
    if (wf && cfg.watch) live.watch = summarise(ts, yw, cfg.watch.level); else delete live.watch;
    if (w2f && cfg.watch2) live.watch2 = summarise(ts, yw2, cfg.watch2.level); else delete live.watch2;
    live.x = st.x.slice(); live.hist = st.state; live.h = st.h; live.be = st.be; live.t = st.t;
    if (r.failure) {
      const ex = explainSolve(r.failure); out.issues = [{ key: ex.key, vars: ex.vars }]; live.status = 'noconv';
    } else { live.status = warns.length > 0 ? 'float' : 'ok'; out.issues = warns; }
    capture(live, cfg, ts, y1, y2, st.t);
    // ---- thermal advance and ratings / smoke
    const w: Window = { t: ts, series };
    thermalStep(live, rig, cfg, (uid) => { const p = rig.rated.find((x) => x.id === uid)!; return Math.max(0, partPower(rig, p, w).avg); }, out.events);
    const alive = rig.rated.filter((p) => !live.smoked.includes(p.id));
    const failures = instantFailures(rig, alive, w);
    // the capacitor rules that need more than one frame (over its rating for 50 ms, reversed for 0.5 s): the dwell is kept across frames
    const span = ts[ts.length - 1]! - ts[0]!, dw = (live.dw ??= {});
    for (const part of alive) {
      if (part.kind !== 'C' && part.kind !== 'CE') continue;
      const v = sigOf(w, partSignals(rig, part).v); if (!v || !(span > 0)) continue;
      const lim = part.ratings.Vrated !== undefined ? CAP_OVER * part.ratings.Vrated : Infinity;
      const rules: [string, (x: number) => boolean, number, string, Record<string, number>][] = [
        [`${part.id}.o`, (x) => Math.abs(x) > lim, CAP_OVER_S, 'smoke.cap.over', { v: Math.max(...v.y.map(Math.abs)), vrated: part.ratings.Vrated ?? 0, limit: lim, electrolytic: part.kind === 'CE' ? 1 : 0 }],
        ...(part.kind === 'CE' ? [[`${part.id}.r`, (x: number) => x < -ELEC_REVERSE_V, ELEC_REVERSE_S, 'smoke.cap.reverse', { v: Math.min(...v.y), limit: -ELEC_REVERSE_V }] as [string, (x: number) => boolean, number, string, Record<string, number>]] : []),
      ];
      for (const [k, pred, limit, key, vars] of rules) {
        const full = dwell(v, pred) >= span * 0.999;
        dw[k] = full ? (dw[k] ?? 0) + span : 0;
        if (dw[k]! > limit && !failures.some((f) => f.part === part.id)) failures.push({ part: part.id, rule: key === 'smoke.cap.over' ? 'capOverVoltage' : 'capReverse', key, vars: { part: part.id, ...vars } });
      }
    }
    for (const f2 of failures) {
      if (live.smoked.includes(f2.part)) continue;
      live.smoked.push(f2.part); delete live.temps[f2.part];
      const vars: Record<string, string | number> = {}; for (const [k, v] of Object.entries(f2.vars)) vars[k] = typeof v === 'number' ? sig(v) : v;
      out.events.push({ part: f2.part, key: f2.key, vars });
    }
    if (out.events.length > 0) break;   // stop at a smoke so the player sees it (the explainer opens)
  }
  return out;
}
