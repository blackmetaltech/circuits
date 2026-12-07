// Chapter 9 "Repairs" (bug R7, 11-30): "Measure it first" means a reading of the FAULT, before the fix. On a ticket with `measureArrived`, a reading counts
// toward `TicketState.probed` only when
//   - the meter's two leads sit on two different nodes (one lead: against GND), or a scope probe sits on a node that is not the scope's ground (node 0);
//   - the board is as it arrived: its parts and wires equal the ticket's start board (no player edit since open; undoing back to it, or moving a part away and
//     back, counts as arrived: the comparison is of the board, not of the history);
//   - the reading shows something about the fault: the set is switched on, or the meter is on ohms (read with the power off). A volts reading of a switched-off
//     board, or the R-3 safety check of the stored charge, is not a reading of the fault.
// It is checked whenever a lead, a probe, the dial or the power changes, and on every live frame. Tickets without `measureArrived` keep the old rule (actions.ts).
import type { LevelDef } from '../data/levels/types';
import { buildConnectivity } from '../sim/board/connectivity';
import { getDef } from './board';
import type { TicketState } from './state';
import { startBoard } from './tickets';

const canon = (v: unknown): string => JSON.stringify(v, (_k, x) => (x && typeof x === 'object' && !Array.isArray(x) ? Object.fromEntries(Object.keys(x).sort().map((k) => [k, (x as Record<string, unknown>)[k]])) : x));
const sorted = <T>(xs: readonly T[], key: (x: T) => string): string[] => xs.map((x) => [key(x), canon(x)] as const).sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0)).map((x) => x[1]);

/** The board's parts and wires are those the ticket opened with (order does not matter). */
export function asArrived(def: LevelDef, tk: TicketState): boolean {
  const a = startBoard(def), b = tk.board;
  if (a.parts.length !== b.parts.length || a.wires.length !== b.wires.length) return false;
  return canon(sorted(a.parts, (p) => p.uid)) === canon(sorted(b.parts, (p) => p.uid)) && canon(sorted(a.wires, (w) => w.wid)) === canon(sorted(b.wires, (w) => w.wid));
}

/** The instruments on the board now take a reading of the fault (see the header): the meter across two nodes, or a scope probe off ground. */
export function readsFault(tk: TicketState): boolean {
  const conn = buildConnectivity(tk.board, getDef), m = tk.board.meter, on = tk.live.powered;
  if (m.mode !== 'off' && m.pads.length >= 1 && (on || m.mode === 'ohm')) {
    const a = conn.nodeOfPad(m.pads[0]!), b = m.pads.length >= 2 ? conn.nodeOfPad(m.pads[1]!) : 0;
    if (a >= 0 && b >= 0 && a !== b) return true;
  }
  if (on) for (const p of tk.board.probes) { const n = conn.nodeOfPad(p.pad); if (n > 0) return true; }
  return false;
}

/** Mark `probed` when a `measureArrived` ticket's instruments read the fault on the board as it arrived. No-op on other tickets and once marked. */
export function noteReading(def: LevelDef, tk: TicketState): void {
  if (!def.measureArrived || tk.probed === true) return;
  if (readsFault(tk) && asArrived(def, tk)) tk.probed = true;
}

/** The refusal key of the player's TEST when `measureFirst` is unmet: after an edit on a `measureArrived` ticket, the text that says to undo and read first. */
export const measureFirstRefusal = (def: LevelDef, tk: TicketState): string =>
  def.measureArrived && !asArrived(def, tk) ? 'bench.measureFirst.repair.edited' : def.measureFirstKey ?? 'bench.measureFirst';
