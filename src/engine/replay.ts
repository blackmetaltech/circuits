// Replay of a ticket's reference solution as player actions (the expert persona and the core Level solver use the SAME actions a human would).
import type { Action } from '@core/kit';
import type { LevelDef } from '../data/levels/types';
import { getDef } from './board';

/** A repair ticket's faulty board taken apart (wires, then parts), as a player clears the old work. Empty for a build ticket. */
export function clearFaultActions(def: LevelDef): Action[] {
  const out: Action[] = [];
  if (def.fault) {
    def.fault.wires.forEach((_, i) => out.push({ name: 'deleteWire', args: [`xw${i + 1}`] }));
    def.fault.parts.forEach((_, i) => out.push({ name: 'deletePart', args: [`x${i + 1}`] }));
  }
  return out;
}

/** Chapter 9 (R-3): the expert's safe start on a set that holds a charge: read the card, discharge each part with its tool for long enough, take the tool off,
 *  check with the meter where a step says so, and put the meter away. Empty for a ticket without stored charge. */
export function dischargeActions(def: LevelDef): Action[] {
  const ch = def.charge; if (!ch) return [];
  const out: Action[] = [];
  if (def.mains) out.push({ name: 'readSafety', args: [] });
  for (const step of ch.ref) {
    out.push({ name: 'discharge', args: [step.pad, step.tool] });
    for (let k = 0; k < step.frames; k += 8) out.push({ name: 'advance', args: [Math.min(8, step.frames - k)] });
    out.push({ name: 'discharge', args: [null] });
    if (step.meter) out.push({ name: 'setMeter', args: ['dcv', step.meter] }, { name: 'advance', args: [1] }, { name: 'setMeter', args: ['off'] });
  }
  return out;
}

export function refActions(def: LevelDef): Action[] {
  const out: Action[] = [...dischargeActions(def), ...clearFaultActions(def)];
  def.ref.parts.forEach((p, i) => {
    const uid = `p${i + 1}`;
    out.push({ name: 'placePart', args: [p.partId, p.value, p.variant, p.x, p.y, p.rot, p.flip] });
    const d = getDef(p.partId);
    if (p.pos !== undefined && d?.kind === 'POT') out.push({ name: 'setPot', args: [uid, p.pos] });
    if (p.pos !== undefined && d?.kind === 'SLIDEWIRE') out.push({ name: 'setJockey', args: [uid, p.pos * (d.model.lengthM ?? 1) * 1000] });
  });
  for (const path of def.ref.wires) out.push({ name: 'addWire', args: [path] });
  for (const [uid, mm] of Object.entries(def.ref.jockeys ?? {})) out.push({ name: 'setJockey', args: [uid, mm] });
  if (def.ref.supply) out.push({ name: 'setSupply', args: [def.ref.supply.v, def.ref.supply.ilim] });
  for (const [id, v] of Object.entries(def.ref.predictions ?? {})) out.push({ name: 'predict', args: [id, v] });
  if (def.mains && !def.charge) out.push({ name: 'readSafety', args: [] });
  out.push({ name: 'power', args: [true] }, { name: 'advance', args: [4] }, { name: 'runBench' });
  return out;
}
