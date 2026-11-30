// Chapter 9 (R-3): stored charge. A television keeps a lethal charge after the plug is out: the tube's anode (2 nF at 25 kV) and the main filter capacitor.
// While the set is unplugged the live view keeps simulating what the board holds: every bench source is removed, the set's own supply draws nothing, and the
// capacitors start each frame from the voltage they hold (TicketState.stored). A discharge tool clipped from a pad to the earth return (node 0), a bleeder, the meter's own
// 10 Mohm: each drains them by the RC law, frame by frame, with backward Euler (L-stable: a near-short decays to zero, it never rings). Board edits are refused
// while the set is plugged in, while any stored voltage is above the safe level, or until the meter has read each meterable capacitor below it.
// Engine layer: may use state. Every number here comes from the solver or from the level data (docs/API-REPAIRS.md).
import type { LevelDef } from '../data/levels/types';
import type { Pad } from '../sim/board/types';
import { tranAdvance, tranInit, tranWork } from '../sim/mna/tran';
import { nodeVoltage } from '../sim/mna/stamp';
import { sig } from '../sim/explain';
import { getDef } from './board';
import type { NodeState, TicketState } from './state';
import { liveRig } from './ticket-run';
import { pushFailure } from './state';
import { partName } from './names';

const r6 = (v: number): number => (Number.isFinite(v) ? Math.round(v * 1e6) / 1e6 : 0);

/** The stored voltages a ticket opens with. */
export const initialStored = (def: LevelDef): Record<string, number> => Object.fromEntries((def.charge?.parts ?? []).map((p) => [p.uid, p.v0]));

/** A capacitor part's rated voltage (its variant's Vrated), or Infinity. */
function vrated(tk: TicketState, uid: string): number {
  const p = tk.board.parts.find((x) => x.uid === uid), d = p ? getDef(p.partId) : undefined;
  return (d?.variants.find((v) => v.id === p!.variant) ?? d?.variants[0])?.ratings.Vrated ?? Infinity;
}
/** The capacitance a part has on the board (its marking, or the catalogue's for a fixture, times its drift). */
export function capOf(tk: TicketState, uid: string): number {
  const p = tk.board.parts.find((x) => x.uid === uid), d = p ? getDef(p.partId) : undefined;
  if (!p || !d) return 0;
  return (p.value ?? d.model.c ?? 0) * (p.drift ?? 1);
}
/** A capacitor's equivalent series resistance on the board, ohm: tanD / (2 pi fTan C) over the capacitance it has now (src/data/parts/repairs.ts), or 0 when
 *  the part has no dissipation factor (the tube). Only the bare-wire surge uses it; the solver does not. */
export function esrOf(tk: TicketState, uid: string): number {
  const p = tk.board.parts.find((x) => x.uid === uid), m = p ? getDef(p.partId)?.model : undefined, c = capOf(tk, uid);
  return m?.tanD && m.fTan && c > 0 ? m.tanD / (2 * Math.PI * m.fTan * c) : 0;
}
/** Parts the meter must read below the safe level before work (capacitors rated within the meter's range; the tube is checked with the HV probe). */
export const needsMeter = (def: LevelDef, tk: TicketState, uid: string): boolean => vrated(tk, uid) <= (def.charge?.meterMax ?? 0);

/** Every stored voltage whose part is still on the board, largest first. */
export function storedList(tk: TicketState): { uid: string; v: number }[] {
  return Object.entries(tk.stored ?? {}).filter(([uid]) => tk.board.parts.some((p) => p.uid === uid)).map(([uid, v]) => ({ uid, v })).sort((a, b) => Math.abs(b.v) - Math.abs(a.v) || (a.uid < b.uid ? -1 : 1));
}

/** Why the board may not be touched right now (key + vars for the refusal), or null. */
export function handsOff(def: LevelDef, tk: TicketState): { key: string; vars: Record<string, string | number> } | null {
  const ch = def.charge; if (!ch) return null;
  if (tk.live.powered) return { key: 'charge.refuse.plugged', vars: {} };
  const hot = storedList(tk).filter((x) => Math.abs(x.v) > ch.safeV);
  if (hot.length > 0) return { key: hot.length > 1 ? 'charge.refuse.charged.many' : 'charge.refuse.charged', vars: { part: partName(tk.board, hot[0]!.uid), v: volts(hot[0]!.v), safe: ch.safeV, n: hot.length, others: hot.slice(1).map((x) => `${partName(tk.board, x.uid)} ${volts(x.v)}`).join(', ') } };
  const unchecked = storedList(tk).filter((x) => needsMeter(def, tk, x.uid) && !(tk.checked ?? []).includes(x.uid));
  if (unchecked.length > 0) return { key: 'charge.refuse.unchecked', vars: { part: partName(tk.board, unchecked[0]!.uid), safe: ch.safeV } };
  return null;
}
/** "25 kV", "312 V", "4.1 V", "1.66 mV", "0 V": the way a stored voltage is said. Under 1 mV it is "0 V" (R12: a drained capacitor read "0.000083 V"). */
export function volts(v: number): string {
  const a = Math.abs(v);
  if (!(a >= 1e-3)) return '0 V';
  return a >= 1000 ? `${sig(a / 1000, 3)} kV` : a >= 1 ? `${sig(a, 3)} V` : `${sig(a * 1000, 3)} mV`;
}

/** Node voltages of the unplugged board at this instant (the stored voltages as initial conditions, no time step): a pad's voltage to chassis, or null.
 *  `running`: the set is plugged in, so the tube's anode is at the flyback's EHT (the part's `eht`; the flyback is not simulated). */
export function padVolts(def: LevelDef, tk: TicketState, pad: Pad, running = false): number | null {
  const rig = liveRig({ ...tk, live: { ...tk.live, powered: false } }, def), ckt = rig.circuit;
  if (!ckt || rig.errors.length > 0) return null;
  const n = rig.padNode(pad); if (n === null) return null;
  if (n === '0') return 0;
  const tube = def.charge?.tube, tp = tube ? tk.board.parts.find((x) => x.uid === tube) : undefined;
  if (running && tp && pinNodeNames(rig, tube!).filter((x) => x !== '0').includes(n)) return getDef(tp.partId)?.model.eht ?? null;
  const init = tranInit(ckt, { h: def.charge!.h, tStop: def.charge!.h, ic: 'zero', ramp: false, method: 'BE' });
  if (!init.ok) return null;
  const k = ckt.nodeIndex[n]; return k === undefined ? null : nodeVoltage(init.st.x, k);
}

/** The two nodes of a part's pins (names), from a rig's connectivity. */
function pinNodeNames(rig: ReturnType<typeof liveRig>, uid: string): string[] {
  const ns = rig.conn.pinNodes[uid] ?? [];
  return ns.map((k) => rig.netlist.nodeNames[k] ?? '');
}

/** Advance the unplugged board `frames` frames: each a fresh BE transient of `charge.frameSim` seconds from the stored voltages; then the meter check. */
export function advanceUnplugged(tk: TicketState, def: LevelDef, frames: number): void {
  const ch = def.charge!, live = tk.live;
  for (let f = 0; f < frames; f++) {
    live.frame += 1;
    const rig = liveRig(tk, def), ckt = rig.circuit;
    if (!ckt || rig.errors.length > 0 || ckt.dim === 0) { live.x = []; live.hist = []; live.status = 'ok'; continue; }
    const init = tranInit(ckt, { h: ch.h, tStop: ch.frameSim, ic: 'zero', ramp: false, method: 'BE' });
    if (!init.ok) { live.status = 'noconv'; continue; }
    const st = init.st;
    const r = tranAdvance(tranWork(ckt, st, true), st, Infinity);
    if (r.failure) { live.status = 'noconv'; continue; }
    const stored = (tk.stored ??= {});
    for (const uid of Object.keys(stored)) {
      const ce = ckt.elements.find((e) => e.el.id === uid && e.el.kind === 'C');
      if (ce) stored[uid] = r6(st.state[ce.so]!);
    }
    live.x = st.x.slice(); live.hist = st.state.slice(); live.h = st.h; live.be = st.be; live.t = r6(live.t + ch.frameSim); live.status = 'ok';
  }
  meterCheck(tk, def);
}

/** The meter (volts) across a charged capacitor reading below the safe level marks it checked. */
export function meterCheck(tk: TicketState, def: LevelDef): void {
  const ch = def.charge, m = tk.board.meter; if (!ch || tk.live.powered || m.mode !== 'dcv' || m.pads.length !== 2) return;
  const rig = liveRig(tk, def), a = rig.padNode(m.pads[0]!), b = rig.padNode(m.pads[1]!);
  if (a === null || b === null) return;
  for (const { uid, v } of storedList(tk)) {
    if (!needsMeter(def, tk, uid) || Math.abs(v) >= ch.safeV) continue;
    const [p, q] = pinNodeNames(rig, uid);
    if ((a === p && b === q) || (a === q && b === p)) { const c = (tk.checked ??= []); if (!c.includes(uid)) { c.push(uid); c.sort(); } }
  }
}

/** The plug is pulled after a run: every capacitor keeps the voltage it had at that instant (the supply's own drain after unplugging is not modelled), and the
 *  tube's anode holds the flyback's EHT if the line stage ran in the last frame (the flyback is not simulated: its 25 kV is the part's `eht`). */
export function captureStored(tk: TicketState, def: LevelDef): void {
  const ch = def.charge; if (!ch) return;
  const stored = (tk.stored ??= {});
  const rig = liveRig(tk, def), ckt = rig.circuit;
  if (ckt && tk.live.x.length === ckt.dim && tk.live.hist.length === ckt.stateSize && ckt.dim > 0) {
    for (const p of tk.board.parts) {
      const d = getDef(p.partId); if (!d || (d.kind !== 'C' && d.kind !== 'CE')) continue;
      const ce = ckt.elements.find((e) => e.el.id === p.uid && e.el.kind === 'C'); if (!ce) continue;
      const v = r6(tk.live.hist[ce.so]!);
      if (Math.abs(v) >= 1 || stored[p.uid] !== undefined) stored[p.uid] = v;
    }
    const w = tk.live.watch;
    if (ch.tube && w && w[3]! > 0) { const tp = tk.board.parts.find((x) => x.uid === ch.tube), td = tp ? getDef(tp.partId) : undefined; if (td?.model.eht) stored[ch.tube] = td.model.eht; }
  }
}

/** A bare wire across a charged part: allowed (it does discharge it), recorded, and explained with the solver's numbers: the energy 1/2 C V^2 of the parts on that
 *  node and the first-instant current, V / (R wire + ESR), with the ESRs of the capacitors on that node in parallel (a dried part's ESR is what keeps the
 *  surge to tens of amps rather than thousands). The lead's current is said the same way. Returns the explanation's key and vars. */
export function shortOut(s: NodeState, tk: TicketState, def: LevelDef, pad: Pad, v: number, rWire: number): { key: string; vars: Record<string, string | number> } | null {
  const ch = def.charge; if (!ch || Math.abs(v) <= ch.safeV) return null;
  const rig = liveRig({ ...tk, live: { ...tk.live, powered: false } }, def), n = rig.padNode(pad);
  let e = 0, g = 0; const who: string[] = [];
  for (const { uid, v: vs } of storedList(tk)) {
    const [p, q] = pinNodeNames(rig, uid);
    if ((p === n && q === '0') || (q === n && p === '0')) { e += 0.5 * capOf(tk, uid) * vs * vs; who.push(uid); const r = esrOf(tk, uid); g += r > 0 ? 1 / r : Infinity; }
  }
  const esr = g > 0 && Number.isFinite(g) ? 1 / g : 0, rLead = ch.tools.find((x) => x.id === 'lead')?.r ?? 1;
  const tube = who.length > 0 && who.every((u) => !needsMeter(def, tk, u));
  const out = { key: tube ? 'charge.short.tube' : 'charge.short.cap', vars: { part: who.length > 0 ? partName(tk.board, who[0]!) : '-', v: volts(v), e: sig(e, 3), i: sig(Math.abs(v) / (rWire + esr), 3), r: rWire, esr: sig(esr, 3), iLead: sig(Math.abs(v) / (rLead + esr), 3) } };
  const id = (s.progress.failureLog[s.progress.failureLog.length - 1]?.id ?? 0) + 1;
  pushFailure(s.progress, { id, ticket: tk.id, tick: s.tick, kind: out.key, vars: out.vars });
  return out;
}

/** What the bench shows about stored charge (docs/API-REPAIRS.md `charge`): each charged part's voltage now, whether it is safe and checked, the tool, and why
 *  the board may not be touched (null when it may). Null for a ticket without stored charge. */
export function chargeView(def: LevelDef, tk: TicketState, say: (k: string, v?: Record<string, string | number>) => string): Record<string, unknown> | null {
  const ch = def.charge; if (!ch) return null;
  const h = handsOff(def, tk), tool = tk.tool ?? null;
  return {
    unplugged: !tk.live.powered, safeV: ch.safeV, meterMax: ch.meterMax,
    parts: storedList(tk).map(({ uid, v }) => ({ uid, name: partName(tk.board, uid), v: sig(v, 5), text: volts(v), safe: Math.abs(v) <= ch.safeV, meter: needsMeter(def, tk, uid), checked: (tk.checked ?? []).includes(uid), joules: sig(0.5 * capOf(tk, uid) * v * v, 3) })),
    tool: tool ? { id: tool.id, pad: tool.pad, r: ch.tools.find((x) => x.id === tool.id)?.r ?? 0 } : null,
    tools: ch.tools.map((x) => ({ id: x.id, r: x.r, vmax: x.vmax })),
    touch: h === null, why: h ? say(h.key, h.vars) : '',
  };
}
