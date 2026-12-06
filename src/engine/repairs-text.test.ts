// R11 / R12 (11-30, BUGS.md): player-facing repair text showed an internal connector id ("on BPLUS") and a raw float ("discharged: 0.000083 V").
// This scans what the engine hands the player for R-1 .. R-3 (briefs, ticket cards, coach lines, card and safety lines, test rows, failure texts, the
// gadget's line, the stored-charge readouts, action messages and refusals) over the states a player reaches: as it came, discharged, each wrong fix, fixed.
// Rules: (1) every all-caps word is a standard abbreviation or a connector's silk label, and every connector's silk label is one a real board would print;
// (2) no number with more digits than the display rounding gives (no "0.000083", no "347.730724"), no exponent; (3) no solver names (v(rail), x1, f7).
import { describe, expect, it } from 'vitest';
import { Engine } from '@core/kit';
import { GAME } from '../game';
import { LEVEL_DEFS } from '../data/levels';
import { dischargeActions, refActions } from './replay';
import { newTicketProgress, type NodeState } from './state';
import { repairsEn } from '../locales/repairs.en';
import { volts } from './charge';

const IDS = ['R-1', 'R-2', 'R-3', 'R-4', 'R-5', 'R-6', 'R-7'] as const;
const def = (id: string) => LEVEL_DEFS.find((d) => d.id === id)!;
/** Abbreviations an electronics learner reads on any bench. */
const ABBREV = new Set(['HV', 'DC', 'AC', 'LED', 'CD', 'CRT', 'ESR', 'RPM', 'OK', 'TEST', 'OFF', 'ON', 'RMS', 'PCB', 'IC', 'NPN', 'PNP', 'LM7805']);
/** English words set in capitals for weight: a warning sticker ("HIGH VOLTAGE") and the board rule's emphasis ("ARE joined", "the MINUS leg"). */
const EMPHASIS = new Set(['HIGH', 'VOLTAGE', 'ARE', 'MINUS', 'NOT', 'ONLY']);
/** The silk labels the repair boards may print on their connector posts (reviewed 11-30). "BPLUS" is not one: it was an id, not a label. */
const SILK = new Set(['GND', 'BATT', 'MOT', 'V5', 'RAIL', 'L', 'N', 'VCC', 'INL', 'INR', 'AMPL', 'AMPR', 'SPKL', 'SPKR', 'CELLS', 'VDD', 'SND', 'RAW', 'OSC', 'SW', 'BASE', 'OUT']);
const RAW_FLOAT = /\d\.\d{5,}|\b0\.0{3,}\d|\d[eE][-+]?\d/;
const SOLVER = /\b[vip]\([a-z0-9#@,\- ]+\)|\b[xf]\d+\b/;

function open(id: string): Engine<NodeState> {
  const e = new Engine(GAME, { mode: 'learner' }); e.autosave = false;
  const st = structuredClone(e.state) as NodeState;
  for (const d of LEVEL_DEFS) { if (d.id === id) break; st.progress.tickets[d.id] = { ...newTicketProgress(), passed: true, stars: 1 }; }
  e.setState(st);
  expect(e.act('openTicket', [id]).ok).toBe(true);
  return e;
}
/** Every string with a space in it (a sentence or a "number unit" reading; ids and part names have none) anywhere in a value. */
function texts(v: unknown, out: string[] = []): string[] {
  if (typeof v === 'string') { if (/\s/.test(v) && /[a-zA-Z]/.test(v)) out.push(v); }
  else if (Array.isArray(v)) for (const x of v) texts(x, out);
  else if (v && typeof v === 'object') for (const x of Object.values(v)) texts(x, out);
  return out;
}
const QUERIES = ['ticketCard', 'bench', 'liveFrame', 'coach', 'dmm', 'gadget', 'charge', 'benchResult', 'failureLog', 'meter', 'liveStatus'];
function snap(e: Engine<NodeState>, out: string[]): void {
  for (const name of QUERIES) { try { texts(e.q(name), out); } catch { /* a query that does not apply to this ticket */ } }
}
function run(e: Engine<NodeState>, acts: { name: string; args?: unknown[] }[], out: string[]): void {
  for (const a of acts) { const r = e.act(a.name, a.args ?? []); if (r.message) out.push(r.message); snap(e, out); }
}
/** The states a player reaches on each repair, and every string the engine shows on the way. */
function harvest(id: string): string[] {
  const d = def(id), out: string[] = [];
  const came = open(id); snap(came, out);
  run(came, [{ name: 'power', args: [true] }, { name: 'readSafety' }, { name: 'power', args: [true] }, { name: 'advance', args: [8] }, { name: 'runBench' }, { name: 'hint' }, { name: 'hint' }, { name: 'power', args: [false] }], out);
  const fixed = open(id); run(fixed, refActions(d), out); run(fixed, [{ name: 'advance', args: [8] }, { name: 'power', args: [false] }, { name: 'advance', args: [2] }], out);
  if (d.charge) {
    const wrong = open(id); run(wrong, [{ name: 'readSafety' }, ...dischargeActions(d), { name: 'setValue', args: ['x1', 47e-6] }, { name: 'power', args: [true] }, { name: 'advance', args: [8] }, { name: 'runBench' }, { name: 'power', args: [false] }, { name: 'advance', args: [1] }], out);
    const vent = open(id); run(vent, [{ name: 'readSafety' }, ...dischargeActions(d), { name: 'swapVariant', args: ['x1', '250V'] }, { name: 'runBench' }], out);
    const bare = open(id); run(bare, [{ name: 'readSafety' }, { name: 'discharge', args: [[16, 4], 'wire'] }, { name: 'discharge', args: [[14, 7], 'lead'] }, { name: 'deletePart', args: ['x1'] }], out);
  }
  return [...new Set(out)];
}
const capsWords = (s: string): string[] => [...s.matchAll(/\b[A-Z][A-Z0-9]+\b/g)].map((m) => m[0]).filter((w) => !/^\d/.test(w) && !/^[A-Z]\d*$/.test(w) && !/^(?:[kMGmµnp]?(?:V|A|W|Ω|F|Hz))$/.test(w));

describe('repair text shows the player words and rounded numbers, never internal ids or raw floats (R11, R12)', () => {
  it('every connector on a repair board has a silk label a real board would print', () => {
    for (const id of IDS) for (const c of def(id).board.connectors) expect(SILK.has(c.id), `${id} connector ${c.id}`).toBe(true);
  });
  it('the chapter 9 locale: every all-caps word is an abbreviation or a silk label; no raw numbers', () => {
    for (const [k, v] of Object.entries(repairsEn)) {
      for (const w of capsWords(v)) expect(ABBREV.has(w) || SILK.has(w) || EMPHASIS.has(w), `${k}: "${w}" in "${v}"`).toBe(true);
      expect(v, k).not.toMatch(RAW_FLOAT); expect(v, k).not.toMatch(/BPLUS/);
    }
  });
  it.each(IDS.map((id) => [id]))('%s: everything the engine shows on the way through, as it came, wrong and fixed', (id) => {
    const all = harvest(id);
    expect(all.length).toBeGreaterThan(20);
    const bad: string[] = [];
    for (const s of all) {
      for (const w of capsWords(s)) if (!ABBREV.has(w) && !SILK.has(w) && !EMPHASIS.has(w)) bad.push(`id "${w}": ${s}`);
      if (RAW_FLOAT.test(s)) bad.push(`raw float: ${s}`);
      if (SOLVER.test(s)) bad.push(`solver name: ${s}`);
      const sentences = s.split(/(?<=\.) /).filter((x) => x.length > 30);
      if (new Set(sentences).size < sentences.length) bad.push(`said twice: ${s}`);
    }
    expect(bad).toEqual([]);
  });
  it('stored voltages read the way a meter would: under 1 mV is 0 V, then mV, V and kV with three digits', () => {
    expect([volts(0.000083), volts(-0.0004), volts(0), volts(0.00166), volts(0.47), volts(3.214), volts(-312.46), volts(25000), volts(24873)])
      .toEqual(['0 V', '0 V', '0 V', '1.66 mV', '470 mV', '3.21 V', '312 V', '25 kV', '24.9 kV']);
    const e = open('R-3'); run(e, [{ name: 'readSafety' }, ...dischargeActions(def('R-3'))], []);
    for (const p of (e.q('charge') as { parts: { text: string }[] }).parts) expect(p.text).toMatch(/^(0|\d+(\.\d+)?) (m|k)?V$/);
  });
});
