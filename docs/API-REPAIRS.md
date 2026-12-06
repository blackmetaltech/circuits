# CIRCUITS chapter 9 "Repairs": what is new in the engine contract

Everything in `docs/API-CH1.md` .. `API-CH5.md` still holds. Level data: `src/data/levels/R-1.ts`, `R-2.ts`, `R-3.ts` (each header carries its hand calculation and the
solver's numbers); oracles: `src/engine/repairs.test.ts`; the three tickets are also in the arrived-faulty list of `src/engine/repair.test.ts`. Strings:
`src/locales/repairs.en.ts`. Parts: `src/data/parts/repairs.ts`. Engine status: R-1 .. R-7 have a Godot front end (workbench and repair desk; R-4 .. R-7 in `godot/look2/repairs/gadget_forms.gd`) and no wiki page or stills yet. R-4 .. R-7 (below) were first engine and tests only and gated; the gate is lifted level by level (see "Gating").

## Ids, chapter and unlocking

- Ids stay `R-1`, `R-2`, `R-3`. Nothing in the engine reads the number after the dash, and ids are only compared as strings, so the `R-` prefix works.
- **Chapter 9**, title "Repairs" (`chapter.9.title` / `chapter.9.blurb`; `chapterMap(9)` in `src/engine/ui.ts`). Chapter is a number in `LevelDef` and in every query, so
  a non-numeric chapter was not an option. DESIGN reserves 7 (Tone & Resonance) and 8 (Oscillate) for chapters not yet built, so the Repairs set takes the next free
  number and those two can arrive without renumbering.
- Unlock order (`after`): **R-1 after 5-1** (it needs the emitter follower and transistor bias from chapter 5); **R-2 after R-1**; **R-3 after R-2**.
- The wiki skips chapter 9 (`WIKI_PENDING` in `src/wiki.ts`) until its jobs have stills (`assets/jobs/R-*.jpg`). Remove 9 from that list when they do.
- Customers (region packs): `customer.cassette`, `customer.cdplayer`, `customer.television` (global: Rosa, Theo, Mr. Hale; in: Nani, Arjun, Mr. Pillai; na copies global).

## The three tickets

| id | gadget | circuit | fault | found with | fix | bench | gadget arrived -> fixed |
|---|---|---|---|---|---|---|---|
| R-1 Cassette Player | `tape` | 6 V battery box; 2N2222A emitter follower, base on R1 680 Ω / R2 1.3 kΩ; capstan motor (fixture, 1.0 V + 2.0 V / 2400 rpm, 80 mA) with its 47 µF across it | R1 drifted to 1.3 x 680 = 884 Ω (still marked 680 Ω) | DC volts to GND: base 3.37 V (healthy 3.77 V), MOT 2.60 V (3.00 V); in-circuit ohms across R1, batteries out, red on the battery side: 884 Ω (680 Ω) | a new 680 Ω (setValue R1) | MOT 2.94 .. 3.06 V (2328 .. 2472 rpm), ratings | 1922 rpm, 80 %, "plays slow" -> 2400 rpm, works |
| R-2 CD Player | `cd` | 5 V; laser (fixture, Ith 30 mA, 0.333 mW/mA) into a 2N3904 sink, base on 5.1 kΩ / 3.0 kΩ, Re 15 Ω | Re's ground joint cracked: the trace ends one pad short of the leg | DC volts to GND: Re's bottom leg 1.42 V (healthy: on the ground trace, 0 V); emitter 1.42 V (0.678 V); base 1.85 V (1.44 V) | re-make the joint | laser current 40 .. 50 mA, ratings | 0 mA, dark, "no disc" -> 44.98 mA, 5.0 mW, spindle turns |
| R-3 Television | `crt` | mains (1:1 isolation) -> 4.7 Ω -> 1N4007 bridge -> 220 µF 400 V -> rectified DC rail (about 315 V, connector RAIL); regulator and line stage as one 150 mA constant-current load, dropout under 250 V; tube 1 nF on its own node | filter capacitor dried to 0.045 x 220 µF = 9.9 µF (still marked 220 µF) | scope on BPLUS: 106 V peak to peak (healthy 5.8 V) | discharge, check, new 220 µF 400 V | rail ripple <= 20 Vpp and mean >= 270 V at 207 / 230 / 253 V mains, ratings | picture drops out each cycle (rail 217 .. 323 V) -> steady (312 .. 318 V) |

Designed wrong fixes (tested): R-1 a new transistor (MOT stays 2.60 V); R-2 a new transistor (still 0 mA); R-3 a 250 V part (sees 351 V at 253 V mains, vents) and
a 47 µF part (26.9 V ripple). The bin for R-3 has 250 V, 400 V and 450 V parts (the rating explainer suggests 450 V for 30 % margin; 400 V passes with 14 %).

`PlacedPart.drift` (new, optional): an aged part measures `drift` x its marked value (R and C only, applied in `buildRig`). It never appears on a part the player
places. `setValue` and `swapVariant` on a drifted part fit a fresh part, so the drift goes (setting R1 to its own 680 Ω is the repair).

## Gadget contract

`LevelDef.gadget = { kind: 'tape' | 'cd' | 'crt', probe, part, lo, hi, level? }`. The live view sums the probe up over every powered frame into
`live.watch = [min, max, time-weighted mean, fraction of the frame at or above level]` (`LiveCfg.watch`, `summarise()` in `src/sim/live.ts`). The gadget is
computed from that summary and the gadget part's model only. It never reads a bench verdict or a pass flag.

Query `gadget` (also in `ticketView.gadget` and `liveFrame.gadget`; null on other tickets):

```ts
{ kind: 'tape'|'cd'|'crt', works: boolean, amount: number /* 0..1 */, ratio: number /* unclamped */,
  value: number, unit: 'rpm'|'mA'|'V', lo: number, hi: number, note: string, spindle?: boolean /* cd */, extra?: number }
```

| kind | value | amount | works | extra |
|---|---|---|---|---|
| tape | motor speed, rpm = (mean V - I0 Ra) / ke, never below 0 | rpm / 2400, clamped | 2328 <= rpm <= 2472 (+-3 %) | tape speed, cm/s (4.76 x ratio) |
| cd | laser current, mA (frame mean) | (I - Ith) / (Inom - Ith), clamped | 40 <= I <= 50 mA (then `spindle: true`) | light, mW = 0.333 x (I - 30 mA) |
| crt | DC rail minimum over the frame, V | share of the frame with the rail >= 250 V (the regulator's dropout) | that share >= 0.999 and ripple (max - min) <= 20 V | ripple, V peak to peak |

Off, unplugged, starting, or with a burnt part on the board: `works: false`, `amount: 0`, and the note says which.

## Stored charge (R-3)

`LevelDef.charge = { parts: [{ uid, v0 }], safeV: 50, meterMax: 1000, tools, ref, tube, frameSim: 1/30, h: 1/1920 }`.

- **State**: `TicketState.stored` (uid -> V), `tool` (`{ id, pad }` or absent), `checked` (uids the meter has read under `safeV`). The ticket opens with the tube
  `f7` at 25 kV and the capacitor `x1` at 300 V.
- **Unplugged simulation**: with the power off, `advance` simulates the board as it stands. Bench sources are removed, the set's constant-current loads draw nothing,
  each capacitor starts from its stored voltage (an `ic` override), and the clipped tool is a resistor from its pad to node 0, the earth return: the tube's earth braid and the capacitor's - leg (`RigInput.toChassis`). Each frame is
  `frameSim` = 1/30 s of backward Euler at `h`, so a near-short decays to zero without ringing. The stored voltages are written back after each frame. The meter
  and each capacitor's voltage in `liveFrame.parts` show it falling. Plugged in, the same stored voltages are the capacitors' starting voltages.
- **Unplugging after a run** (`power false`): every capacitor keeps its voltage at that instant. The tube goes back to its `eht` (25 kV) if the picture ran during
  the last frame. The flyback is not simulated; that 25 kV is the fixture's number.
- **Edit guard** on `placePart`, `movePart`, `rotatePart`, `deletePart`, `setValue`, `swapVariant`, `addWire`, `wire`, `unwire`, `deleteWire`, `undo`, `redo`,
  `replaceSmoked`, `loadBoard`. It refuses when the set is plugged in, when any stored voltage is above 50 V (naming the part and its voltage), or until the meter (DC
  volts, across the capacitor's two pins) has read each capacitor rated at or under `meterMax` below 50 V. The tube, rated 30 kV, is checked by the HV probe and not by
  the meter. Plugging in clears `checked`.
- **Action `discharge(pad, tool)`** clips a tool from a pad to the earth return (node 0), and `discharge(null)` takes it off. Both need the set unplugged and the card read. Tools:
  `hv` (1 MΩ, up to 30 kV), `lead` (2.2 kΩ, up to 500 V: refused on the anode), `wire` (0.1 Ω). The bare wire is allowed because it does discharge the part, but it is
  logged as failure `charge.short.cap` / `charge.short.tube`. The message uses the solver's numbers: the energy 1/2 C V^2 of what sits on that node, V / 0.1 Ω at
  the first instant, and what the lead would have allowed. `power true` is refused while a tool is clipped on.
- **Instrument range**: meter leads and scope probes are refused on any node above `meterMax` (the anode, plugged in or not).
- **Query `charge`** (also `ticketView.charge`, `liveFrame.charge`): `{ unplugged, safeV, meterMax, parts: [{ uid, name, v, text, safe, meter, checked, joules }],
  tool, tools, touch, why }`. `touch` is true when the board may be edited; `why` is the refusal text when it may not.
- **Safety card**: `ticketCard.crt = { safetyRead, firstView, title, lines[7], button }`, in order: unplug; wait, and never trust a bleeder; discharge the tube with
  the HV probe, ground clip first; discharge the filter capacitor through the lead, never a bare wire; check with the meter under 50 V; one hand, isolation
  transformer; every run charges it again. `readSafety` marks both `mains-safety` and `crt-safety` seen.
- **Coach atoms**: `discharged` (nothing above `safeV`), `handsfree` (the board may be touched), `tool`, `gadget` (the gadget works).
- **refActions**: `dischargeActions(def)` comes first: read the card, put the HV probe on the anode for 8 frames, take it off, put the lead on the capacitor for 8
  frames, take it off, meter the capacitor, meter off. Then the usual clear / place / wire / power / bench.

Numbers asserted in `repairs.test.ts`. HV probe: tau = 1 MΩ x 1 nF = 1 ms, so the tube is under 1 V after one frame. The capacitor drifts by its own 100 MΩ leakage
only (299.990 V after one frame). Lead: tau = 2199.5 Ω (the lead, the meter's 10 MΩ and the leakage in parallel) x 9.9 µF = 21.8 ms. Three frames match
`300 x (1 / (1 + h / tau))^(64 k)` to 0.05 %, and the first frame is within 2 % of the exact exponential (66.1 V against 65.0 V). Bare wire: 0.445 J and up to 14.9 A
from the capacitor (300 V over 0.1 Ω of wire plus the dried part's ESR, 20.1 Ω), 0.313 J from the tube. The lead: 300 V / (2200 + 20.1) Ω = 0.135 A.

## "Measure it first" on the repairs (bug R7)

`LevelDef.measureArrived` (R-1, R-2, R-3, with `measureFirst`): `src/engine/measure.ts`. A reading sets `TicketState.probed` only when

- the meter's two leads are on two different nodes (one lead: against GND), or a scope probe is on a node other than ground;
- the board's parts and wires equal the ticket's start board (no edit since open; an undo back to it, or a part moved away and back, counts as arrived);
- the set is switched on, or the meter is on ohms. Volts on a switched-off board and the R-3 stored-charge check across the capacitor are not readings of the fault.

It is checked on `setMeter`, `dmmLead`, `dmmDial`, `attachProbe`, `power` and every `advance`. The player's TEST (`runBench(true)` or `'auto'`) refuses with
`bench.measureFirst.repair` when nothing was read, and with `bench.measureFirst.repair.edited` when the board has been changed: "Measure the fault first: undo
your change and take a reading on the board as it came in." Other chapters keep the old rule (leads or a probe on the board once). Tests:
`src/engine/repairs-measure.test.ts`.

## Concept cards (query `primer`)

`engine.q('primer', [ticketId])`: the theory card a repair ticket shows before its work starts (R-3: before the safety card). Null for any ticket that is not
R-1 .. R-3. No ticket needs to be open. Code: `src/engine/primer.ts`; text: `primer.*` in `src/locales/repairs.en.ts`; tests: `src/engine/primer.test.ts`.

```ts
{ id: 'primer.R-1' | 'primer.R-2' | 'primer.R-3', title: string,
  steps: Array<{ pic: string, title: string, text: string, formula?: string,
                 plot?: { xLabel: string, yLabel: string, x: number[], y: number[], marks?: Array<{ x: number, y: number, label: string }> },
                 values?: Record<string, number> }> }
```

| card | pic | numbers from | demo values (the job's in brackets) | formula |
|---|---|---|---|---|
| R-1 | `capstan` | `TAPE_CMS` (4.76 cm/s) | none | |
| R-1 | `motor_speed` | `motorRpm()`, the gadget's motor law on the `motor-capstan` model; plot rpm against volts, a mark at the 1.0 V stall | 1.4, 1.8, 2.2, 3.4, 3.8 V (2.60, 3.00 V) | |
| R-1 | `follower` | operating point of the 2N2222A model, base on an ideal source, load from the emitter | 9 V collector, base 2 / 4.5 V, loads 270 / 2700 Ω (6 V, 680 / 1300 Ω, an 80 mA motor) | Ve ≈ Vb − 0.65 V |
| R-2 | `laser_iv` | the `laser-cd` diode model driven by a current source, 2 .. 60 mA; marks at the threshold (`Ith`, 30 mA) and the maximum (`IFAV`, 55 mA) | the part's own curve | |
| R-2 | `sink` | operating point of the 2N3904 model with an emitter resistor, collector at three voltages | base 2.2 V, Re 68 Ω, collector 2.5 / 3.5 / 4.5 V (1.44 V, 15 Ω) | I = (Vb − Vbe) / Re |
| R-3 | `rectifier` | transient of the level's own mains (230 V, 50 Hz, floating) through four 1N4007 and a 10 Ω resistor into the job's load model (`load-cc`); the plot is the rail with no reservoir, the text gives the 120 µF case | 100 mA, 10 Ω (150 mA, 4.7 Ω) | |
| R-3 | `ripple` | the same transient for three reservoirs (`cap-el-hv`), ripple over the last two cycles, with the I / (2 f C) estimate beside it | 68, 120, 470 µF at 100 mA (220 µF, 9.9 µF, 150 mA) | ripple ≈ I / (2 f C) |
| R-3 | `stored_charge` | the 470 µF demo at its solved mean rail: ½CV², the model's 100 MΩ leakage and a demo bleeder, V(t) = V0 exp(−t / RC); the tube's `eht` | 470 µF, 330 kΩ bleeder (no bleeder in the set; the arrived 300 V) | E = ½ C V²     t = R C ln(V / 50 V) |

Rules the tests hold: the pics in this order; 2 to 4 steps; every number finite; no demo value equals any job resistor, capacitor, drifted value, fixture value,
supply or stored voltage (in Ω, µF, V or mA: 220 Ω, 150 µF and 220 kΩ were moved because they read like the job's 220 µF and 150 mA); the text never names a
dried, drifted or cracked part, a replacement, or a job value; sentence case titles; no symbols (=, ≈, ², ½, Vb) in `text`, only in `formula`; none of the banned
words or brand names. The card is computed once per ticket (R-3 about 0.2 s, three transients) and returned as a copy. Example (R-3, the 401-point plot cut):

```json
{ "id": "primer.R-3", "title": "How a mains supply stores its charge", "steps": [
  { "pic": "rectifier", "title": "From mains to a steady rail",
    "text": "The mains swings 230 V either way, 50 times a second, with peaks of 325 V. Four diodes in a bridge flip the negative half up, so the output is a row of one-way pulses that reach about 323 V. A big capacitor, the reservoir, fills at each peak and feeds the set between them: with 120 µF and a 100 mA load the rail only moves between 310 V and 317 V.",
    "plot": { "xLabel": "time (ms)", "yLabel": "rail voltage (V)", "x": [0, 0.1, 0.2, "... 401 points"], "y": [2.73, 12.94, 23.14, "..."] },
    "values": { "mainsVrms": 230, "mainsHz": 50, "mainsPeak": 325.3, "pulsePeak": 322.7, "loadMa": 100, "demoUf": 120, "demoMin": 309.9, "demoMax": 317 } },
  { "pic": "ripple", "title": "The dip between peaks is the ripple",
    "text": "Between two peaks only the capacitor feeds the load, and its voltage sinks until the next peak fills it again. That dip is the ripple. A bigger capacitor or a smaller load gives less: at 100 mA, 68 µF dips 12.4 V and 470 µF only 1.8 V. The bridge gives two peaks per mains cycle, so the capacitor waits at most half a cycle.",
    "formula": "ripple ≈ I / (2 f C)",
    "plot": { "xLabel": "reservoir capacitor (µF)", "yLabel": "ripple, peak to peak (V)", "x": [68, 120, 470], "y": [12.35, 7.022, 1.802] },
    "values": { "loadMa": 100, "mainsHz": 50, "uf1": 68, "ripple1": 12.35, "estimate1": 14.71, "uf2": 120, "ripple2": 7.022, "estimate2": 8.333, "uf3": 470, "ripple3": 1.802, "estimate3": 2.128 } },
  { "pic": "stored_charge", "title": "Unplugged is not empty",
    "text": "Pull the plug and the reservoir keeps its charge until something drains it. A 470 µF capacitor at 314 V holds 23.2 J. With nothing across it but its own leakage it stays above 50 V for about 24 hours; a 330 kΩ bleeder resistor would bring it under 50 V in about 285 s, if the set has one and it has not failed. A picture tube holds its 25 kV the same way.",
    "formula": "E = ½ C V²     t = R C ln(V / 50 V)",
    "plot": { "xLabel": "time after unplugging (hours)", "yLabel": "capacitor voltage (V)", "x": [0, 2, 4, 8, 12, 24], "y": [313.9, 269.3, 231.1, 170.1, 125.2, 49.94], "marks": [{ "x": 23.98, "y": 50, "label": "under 50 V" }] },
    "values": { "uf": 470, "volts": 313.9, "joules": 23.16, "leakMohm": 100, "hoursToSafe": 23.98, "bleederKohm": 330, "secondsToSafe": 284.9, "safeV": 50, "tubeKv": 25 } } ] }
```

## Explainers

`explain: 'repair'`, keys `explain.rep.*`: tape stopped, slow and fast, with rpm and per cent from the measured voltage; cd none, dark, dim and hot; crt dried,
small and mean. The crt explainer turns the measured ripple back into a capacitance, C <= I t / dV with t = 10 ms. That is an upper bound: with a deep sag the
diodes conduct again before 10 ms, so for 106 V it says "no more than about 14 µF" for a part that holds 9.9 µF. It says "dried out" when that bound is under half
of the marking.

## New parts (`src/data/parts/repairs.ts`; game-defined fixtures, unverified, sandbox scope)

- `motor-capstan` 3 V: constant-current load 80 mA, Ra 12.5 Ω, ke 2.0 V / 2400 rpm. Speed comes from voltage, not torque, and the load is fixed.
- `laser-cd` 780 nm: a diode (Is 6.7e-17, N 2, Rs 3 Ω) with threshold 30 mA and slope 0.333 mW/mA; IFAV 55 mA.
- `crt-tube` 14 in: 1 nF, Vrated 30 kV, `eht` 25 kV, leakage 10 TΩ (see the tube capacitance note below).
- `cap-el-hv`: 22 .. 330 µF, 250 V / 400 V / 450 V, 100 MΩ leakage. Values and ratings are generic, not from a series datasheet.

## 11-30 review changes (domain engineer)

- **ESR in the bare-wire surge** (point 4). `cap-el-hv` carries `tanD` 0.15 at `fTan` 120 Hz (generic catalogue ceiling for the 400 V class, unverified).
  `esrOf()` in `src/engine/charge.ts` gives ESR = tanD / (2 pi fTan C) over the capacitance the part has now: 0.90 Ω for a fresh 220 µF, 20.1 Ω for the
  dried 9.9 µF (a lower bound: a drying part's tan d rises too). `charge.short.cap` says "up to {i} A" with i = V / (R wire + ESR) and names `{esr}`. ESR is not
  in the transient solver: it would move the rectifier's charging peaks, and the frame-scale decays (1/30 s) do not see a 20 Ω x 9.9 µF = 0.2 ms term.
- **The rail is named honestly** (point 5). The 315 V on RAIL is the rectified DC rail, not B+ (in a set like this B+ is the regulated 110 .. 150 V line
  supply made from it). Text: "the regulator and line stage take a steady 150 mA from the rail, whatever its voltage, and drop out when it falls under 250 V".
  The connector was `BPLUS` until R11 (11-30); it is `RAIL` now, because the board silk prints the id and the ticket text names it (Godot never read the id by name). Godot still has its own "B+" in `godot/look2/repairs/repair_desk.gd` line 244 (not edited here).
- **Safety card** (point 6). Line 3: the HV probe's ground lead goes to the tube's earth braid first, then the probe on the anode. Line 4: the lead across the
  capacitor, + leg to - leg. Line 5: prove the meter on a known live source first. Still 7 lines. No line says "to chassis"; coach R-3 s1 / s2 and
  `charge.tool.on.ok` follow.
- **Ohms with the batteries out** (point 7). A `bench` supply with `battery: true` (R-1, R-2) is taken out of the circuit for the ohm range instead of zeroed.
  R1 alone reads 884 Ω (680 Ω healthy). With the leads reversed the collector-base junction conducts and the meter reads 648.5 Ω: that is in the test too.
- **Laser over-drive wording** (point 8). `explain.rep.cd.hot` says 50 mA is the top of the read window and names the absolute maximum `{imax}` from the
  part's IFAV (55 mA).
- **Tube capacitance** (point 9): changed from 2 nF to 1 nF. A parallel plate across the funnel glass of a 14-inch tube (er 6.5, 0.10 .. 0.15 m^2,
  6 .. 10 mm) gives 0.6 .. 1.4 nF. Published figures run from about 500 pF (small tubes) to 1350 .. 1750 pF on an RCA colour tube data sheet (larger tubes),
  and about 1 nF measured on TV tubes. 2 nF is a 20 to 25 inch tube. Dependent numbers: 0.3125 J stored (0.313 J in the text), HV probe tau 1 ms. Nothing in
  the bench depends on it (the tube is on its own node). Still UNVERIFIED for any one tube.

## Open issues

- **Solver, R-2**: with Re 10 Ω or 12 Ω (the joint re-made) the bench does not converge ("couldn't get a steady reading", last good reading 56.5 / 51.2 mA);
  11 Ω and 13 Ω converge (53.7 / 48.96 mA). Same family as the R-1 issue below: a transistor driving a stiff load with no capacitance on the node. Not fixed.

- **Solver**: R-1 without the 47 µF across the motor fails to converge (Newton gives up at about 1.6 ms with thousands of rejected steps) for some divider values,
  for example 1.2 kΩ / 2.2 kΩ. The case is an emitter follower driving a constant-current load with no capacitance on the node. The capacitor is physically right (a
  motor has one), but the root cause in the transient solver is not found. A player who removes it (it is fixed, so they cannot) would hit it.
- The bench is a pure transient from zero and does not see the stored charge. Stored charge is a live-bench and edit-guard matter only.
- The supply's own drain after unplugging (the regulator and line stage running the rail down for a few hundred ms) is not modelled. The capacitor keeps the voltage it had at the instant of
  unplugging.
- R-4 .. R-7 have no front end yet (see "Gating"). `godot/stall/engine_bench.gd` REFS entries for them are not written.

---

# R-4 .. R-7: boombox, handheld game, video recorder, pager

Level data: `src/data/levels/R-4.ts` .. `R-7.ts` (each header: the hand calculation and the solver's numbers). Oracles: `src/engine/repairs-gadgets.test.ts` (39 tests). Strings: `src/locales/repairs.en.ts`.
Concept cards: `src/engine/primer.ts` (`cardR4` .. `cardR7`, demo values in `PRIMER_DEMO`). Customers (region packs, id -> global / in): `boombox` Max / Kabir, `handheld` Pia / Meera,
`videorecorder` Mr. Okoye / Mr. Iyer, `pager` Dr. Vale / Dr. Nair (na copies global). No brand names anywhere. All four are chapter 9, scope: R-4 `must`, R-5 .. R-7 `stretch`.

Chain (`after`): R-4 after R-3, R-5 after R-4, R-6 after R-5, R-7 after R-6.

## Gating

The four levels carry `gated: true` (`LevelDef.gated`, `src/data/levels/types.ts`). A gated level is a level whose engine is finished and whose gadget the front end does not draw yet. What the flag does:

- `tickets` (the campaign list) leaves gated levels out. `tickets(true)` (argument `true`) lists them all, for tests.
- `chapterMap(9)` leaves them out, so the chapter's star total and its "complete" flag still count R-1 .. R-3 only, and the workbench's job list (`workbench.gd` lists "R-1", "R-2", "R-3" by id) is unchanged.
- `openTicket('R-4')` and the rest of the engine still work by id, with the full feature set: the engine tests, `refActions` and the generic suites (valid-build, spec-unit, number-text, repairs-text, primers, locales, regions) all cover the four levels.
- The wiki skips chapter 9 already (`WIKI_PENDING`).

**To un-gate** a level: delete `gated: true` from its file, add its id to the workbench's job list in the front end, and teach the front end the gadget kind (`boombox`, `handheld`, `vcr`, `pager`: the tag and the picture below).
No test changes are needed. When all four are un-gated the `gated` flag and its two filters can go.

## Engine additions

- `LevelDef.gated`; `GadgetDef.kind` is `'tape' | 'cd' | 'crt' | 'boombox' | 'handheld' | 'vcr' | 'pager'`; `GadgetDef.ref` (R-4: the good channel's probe, `v(spkl)`), summarised by `live.watch2` alongside `live.watch` (`LiveCfg.watch2`, same four numbers).
- The `gadget` query for the new kinds (`gadgetOfLater`, `src/engine/gadget.ts`): `value`, `unit`, `lo`, `hi`, `amount`, `ratio`, `note` as above, plus `extra` and (handheld) `resets`.
  With a burnt part on the board the gadget cannot work (as for R-1 .. R-3), but R-6 still reports the dead set instead of "starting up".
- Explainers: `explain.rep.boombox.*`, `handheld.*`, `pager.*`, `vcr.*` in `src/sim/explain.ts` (`RepCtx`, built in `src/engine/queries.ts`). Every one names the part the player can point at and gives the measured number.
- Catalogue: `bat-spring` (steel, gold; 0.05 Ω, game-defined fixture, unverified) and `cells-aa` (2xAA: 3.0 V behind 2 x 0.146 Ω from `bat-aa`; fixture). Prices in `src/regions/global/prices.ts`. R-6 uses the existing `fuse` (0.4 A, 1 A) and `1n4007`, `lm7805`, `xfmr-12`, `load-cc`; R-7 the existing `ind-pwr`, `1n5819`, `2n2222a`; R-4 `2n3904`, `2n3906`, `1n4148`, `speaker-8`.
- Four rules that every level here follows, for anyone adding a fifth: (1) the bench must measure the part on trial, so a jumper across it cannot win (R-5 `contact`, R-6 `fusecarry`, R-7 `drive`: a probe of the part's own current or drop, with a floor above zero; with the part missing the bench says "not on the board yet"). (2) A fixed wire must not end on a pad of a removable part: `deletePart` takes it with the part. (3) Each wire may cross at most one other wire and share no edge with one (the engine prints a sentence for each, and the text suite forbids a sentence said twice). (4) `advance` takes 1 to 8 frames at a time; the live gadget of these levels needs about 15 to 40 frames to settle (the constant-current loads switch on after 30 ms).

## R-4 Boombox (`gadget.kind: 'boombox'`)

- **New concept (one line):** tracing a signal with the scope and comparing a bad channel with a good one: the fault is invisible to DC volts, which every earlier job used.
- **Customer:** "the left plays, the right is silent". Spec: right speaker 1.0 to 1.5 V peak to peak at 1 kHz and at 100 Hz (`level` on `v(spkr)`, metric `vpp`), plus the ratings row.
- **Board (24 x 16):** connectors `VCC` (11,0) rail, `GND` (11,15), `INL` (7,9) and `INR` (19,9) sources, `AMPL` (8,6), `AMPR` (20,6), `SPKL` (11,7), `SPKR` (23,7) probes. Supplies: `psu9` bench 12 V (the id is old), `srcl` and `srcr` pin sine, 0.9 V peak, 50 Ω, 1 kHz.
  Per channel (left fixed `f1`..`f11`, right removable `x1`..`x9`, 12 columns further right): R1 and R2 680 Ω `res-cf` (1,1) and (1,9) rot 1; D1, D2 `1n4148` (4,2), (4,7) rot 1; Q1 `2n3904` (6,1), Q2 `2n3906` (6,12);
  Re1, Re2 1 Ω (9,2), (9,7) rot 1; Cout `cap-el` 1000 µF 16 V (10,5) rot 1; input capacitor 47 µF (6,7) and speaker `speaker-8` (10,8) rot 1, both fixed in both channels. Nets: VCC bus, base ladder (BU, MID, BL), emitters, the amp node (AMP post, Cout +), SPK (Cout -, speaker, SPK post), GND bus.
- **Fault:** right Cout has drift 0.001 (1 µF instead of 1000 µF): the capacitor is open. **Fix actions:** `setValue x9 <C>` (470 µF and 1000 µF pass; 220 µF reads 0.978 V at 100 Hz and fails the 1.0 V floor, because a part 20 % under its marking would read 0.896 V; 100 µF and 47 µF fail the 100 Hz row at 0.65 V and 0.35 V; 10 µF fails both) or `deletePart x9`, `placePart cap-el`, `addWire`. `refActions` fits a fresh 1000 µF.
- **Test points (good / faulty):** DC volts to GND on AMPL and AMPR: 6.02 V and 6.00 V (equal in both states: DC cannot tell); on SPKL and SPKR: 0.01 V and 0.04 V (the meter catches a little swing). Scope at 1 kHz, peak to peak: AMPL 1.2 V, AMPR 1.2 V, SPKL 1.2 V, SPKR 1.21 V fixed / 0.078 V arrived.
  Ohms across Cout (power off): not a test, the bench has no capacitance range; trace with the scope.
- **`works` signal:** peak to peak of `v(spkr)` over the last frame inside 1.0 to 1.5 V (`g.lo`, `g.hi`), and nothing burnt. `value` = that swing; `extra` = the left channel's swing; `ratio` = right / left; `note` says silent (under 10 % of the left), faint, loud, or both play.
- **Fixed, visible:** both speaker cones move with equal amplitude (`ratio` near 1); the right cone is still, or barely moves, on arrival.
- **Physical form:** a stereo radio-cassette about 45 x 20 x 18 cm. A plastic back panel (5 screws) lifts off and the main board lies flat under the tape deck, in sight with the deck lifted. The two speakers sit in the front corners; the right speaker's lead comes
  to a two-pin socket on the board. The amplifier is a small heatsink-less stage at the right edge of the board, with a tall electrolytic beside it: the one to test.
- **Wrong fixes tested:** a fresh resistor in the stage (the open capacitor stays, named); 47 µF and 100 µF (only the 100 Hz row fails, "a bigger capacitor passes more of the low pitch: fit the marked value or larger"); a wire across Cout (refused by the straight-wire rule: AMPR joined to SPKR).

## R-5 Handheld game (`gadget.kind: 'handheld'`)

- **New concept (one line):** voltage drop and series resistance under load: a loss that exists only when the load is on, found by measuring loaded and unloaded and across each part of the supply path.
- **Customer:** "plays until the sound comes on, then dims and restarts". Specs (conditions `sound on`, `sound on, tired cells` where the cells' resistance is 0.8 Ω): `reset` lowest VDD at least 2.4 V; `screen` average VDD at least 2.6 V; `contact` the spring's own drop from 0.5 mV to 0.1 V (the spring is in the path and good).
- **Board:** connectors `CELLS` (2,2) rail, `VDD` (22,2) probe, `SND` (2,9) source, `GND` (2,14). Fixed: `f1` `cells-aa` (3,2), `f2` `load-cc` 12 mA (20,4) rot 1, `f3` `cap-el` 150 µF 10 V (22,4) rot 1, `f4` `speaker-8` (18,4) rot 1, `f5` 15 Ω (12,11), `f6` `2n2222a` (8,13), `f7` 680 Ω (9,8) rot 1.
  Removable: `x1` `bat-spring` at (11,2) (pins (11,2) and (17,2)), wires `xw1` [(9,2),(11,2)] and `xw2` [(17,2),(19,2)]. Supplies: `batt` 3.0 V battery on CELLS, `snd` pin 3 V, 100 Ω, 2 kHz, 50 %. Selector `sound` (off / on; initial off).
- **Fault:** `x1` drift 200: 10 Ω instead of 0.05 Ω. **Fix actions:** `swapVariant x1 gold` or `steel` (both 0.05 Ω), or `deletePart x1` then `placePart bat-spring` and its two wires. A second spring in parallel is refused by the bin (the corroded one is the bin's one spring). A larger capacitor in parallel with `f3` fails (average stays 2.34 V); a jumper across the spring fails `contact`.
- **Test points:** DC volts across the spring (red CELLS (2,2), black VDD (22,2)): sound off 0.124 V arrived / 0.004 V fixed; sound on 0.59 V / 0.004 V. VDD to GND with the sound on: 2.41 V arrived (average) / 3.00 V fixed. Bench: lowest VDD 2.30 V (arrived) and 2.90 V (fixed); average 2.34 V and 2.94 V.
- **`works` signal:** last frame's lowest VDD at least 2.4 V (`resets` false) and its average at least 2.6 V. `value` = average VDD, `extra` = lowest VDD, `amount` = average / 3 V. With the sound off the arrived set works (it plays): switch the `sound` selector to see the fault.
- **Fixed, visible:** the picture holds at full contrast and the game keeps playing when the beeper sounds; arrived with sound on: the picture dims (below 2.6 V) and the game restarts (below 2.4 V), the restart repeating each time the beep starts.
- **Physical form:** a handheld about 14 x 8 x 3 cm. The back has a battery door (one screw) over two cells in series; the spring contact is the metal tab at the positive end of the compartment, with a white crust of leaked cell on it. The board sits behind the screen and is reached by 4 more screws; the sound pin and the beeper are on its lower edge.

## R-6 Video recorder (`gadget.kind: 'vcr'`, mains)

- **New concept (one line):** root-cause repair: the dead set's symptom (an opened fuse) is not its cause (a shorted bridge diode); test with ohms, power off, before replacing anything.
- **Safety (reused, no new system):** `mains: true` with the 4-1 / R-3 pattern. The mains side is NOT opened: `xfmr-12` is fixed at (8,2), L (2,2) and N (2,6) are wired to its primary under the keep-out `{x:0, y:0, w:10, h:8}`; nothing can be placed or wired there. The job is on the secondary, 12 V rms behind the isolation transformer.
  The mains safety card (`readSafety`) must be read before `power` (`refActions` does). The ticket stores no charge (no `charge` block): the 1000 µF reservoir is at 14 V, which the card's wording covers.
- **Customer:** "completely dead, no display and no motor; the fuse has opened". Specs (mains 207, 230, 253 V): `logic` mean of `v(v5)` 4.85 to 5.15 V; `headroom` lowest `v(raw)` at least 10 V; `ripple` `v(raw)` peak to peak at most 2.5 V; `fusecarry` rms of the fuse's current at least 0.05 A; `protect` safety, a fuse rated 0.3 to 1.5 A on the board; ratings.
- **Board:** connectors `L` (2,2), `N` (2,6) role mains, `RAW` (20,2), `V5` (20,10) probes, `GND` (2,14). Fixed: `f1` `xfmr-12` (8,2) (S1 (12,2), S2 (12,6)), `f2` `load-cc` 60 mA on V5 (23,8) rot 1, `f3` `load-cc` 140 mA on RAW (22,8) rot 1.
  Removable: `x1` F1 `fuse` 1 A (13,2) rot 1 (pins (13,2), (13,8)); `x2` D1 `1n4007` (15,8) rot 3 (A (15,8), K (15,4)); `x3` D2 (19,8) rot 3; `x4` D3 (15,14) rot 3 (A (15,14), K (15,10)); `x5` D4 (19,14) rot 3; `x6` C1 `cap-el` 1000 µF 25 V (21,4) rot 1;
  `x7` U1 `lm7805` TO220 (23,1) rot 1 (IN (23,1), GND (23,3), OUT (23,5)). 18 removable wires `xw1`..`xw18` (see the level file). Nets: S1 - F1 - AC1 (D1 anode, D3 cathode); S2 - AC2 (D2 anode, D4 cathode); RAW (D1, D2 cathodes, C1 +, U1 IN, the 140 mA load, the RAW post); GND; V5 (U1 OUT, the 60 mA load, the V5 post).
- **Fault:** arrives with `smoked: [0, 3]`: F1 open and D3 shorted (0.5 Ω), both free to replace (the bench refuses them while they stay: `smoke.refused`). **Fix actions:** replace both: `deletePart x1`, `deletePart x4`, then `placePart` a `fuse` 1 A and a `1n4007` at the same places (dangling wires: only the one at D3's cathode goes, `addWire [(15,10),(15,8)]`
  restores it). `refActions` does this with `p1` .. `p7`. Replacing only one is refused by name. A 0.4 A fuse opens on the switch-on pulses (rail dead, "is rated 0.4 A and opens on the charging pulses"); a wire in place of the fuse, or across it, fails the fuse rows; leaving D3 out gives a half-wave supply that holds 5 V and fails `headroom` (9.6 V at 207 V) and `ripple` (2.7 V); a 1N4148 as the new D3 fails the ratings row (0.9 A pulses, 0.5 A repetitive peak); a wire in place of D3 shorts the winding and the fuse opens.
- **Test points (good / faulty):** RAW 13.4 V / about 0 V; V5 5.00 V / about 0 V (the constant-current loads pull an unpowered rail a few hundred mV negative; the explainers say "dead"); across the winding (12,2) to (12,6): 12 V rms on the scope in both states. In-circuit ohms, set unplugged: the fuse 0.15 Ω fixed / 523 Ω or 2.18 kΩ arrived (the bridge and winding in parallel with an open fuse);
  D3 about 489 Ω one way and 2.14 kΩ the other fixed / 0.50 Ω both ways arrived; D1 521 Ω / 1.65 kΩ and D4 521 Ω / 2.17 kΩ in both states (a short stands out; a good diode does not read open on a board).
- **`works` signal:** the 5 V rail's lowest and highest inside `lo` 4.85 .. `hi` 5.15 V over the last frame and nothing burnt. `value` = mean V5, `extra` = its ripple. `note`: dead (under 0.5 V), low, high, or lights and runs.
- **Fixed, visible:** the front-panel display lights and the tape motor turns; on arrival the display is dark and nothing moves.
- **Physical form:** a video recorder about 36 x 8 x 28 cm. The lid has 6 screws; inside, the transformer and mains inlet sit behind a fixed shield at the back left (the red keep-out: it is not opened), the low-voltage supply board in the back right corner with a clear fuse holder, the bridge of four diodes and the big electrolytic. The tape-deck motor and the front board are on the other side; the
  supply board is the one on the bench.
- **Mains statement:** the mains side is not opened and there is nothing in the ticket to open it. Nothing else in the safety design is new.

## R-7 Pager (`gadget.kind: 'pager'`)

- **New concept (one line):** a boost converter: energy stored in an inductor and released through a diode makes a voltage above the supply, a switch needs base drive, and the SW node on the scope shows it (no earlier job has an inductor, a switching waveform or a voltage above the supply).
- **Customer:** "does not beep on a message". Specs (conditions `cell 1.5 V` and `tired cell 1.1 V, gain 100`: both set `batt` and the drive level, the second also puts the transistor at the low end of its gain window with `*tol` on `Bf`; settle 30 ms, so every capacitor in the bin has settled): `out` mean of `v(out)` 2.0 to 3.6 V; `ripple` `v(out)` peak to peak at most 0.4 V; `drive` the base resistor's mean current 0.05 mA to 10 mA; ratings.
- **Board:** connectors `BATT` (2,2) rail, `OSC` (2,9) source, `GND` (2,14), `SW` (8,4), `BASE` (7,9), `OUT` (22,2) probes. Removable: `x1` Rb `res-cf` 220 Ω (9,5) rot 1 (pins (9,5), (9,9)); `x2` Q1 `2n2222a` (8,10) (E (8,10), B (9,10), C (10,10)); `x3` L1 `ind-pwr` 47 µH 0.5 A (4,2) (pins (4,2), (8,2));
  `x4` D1 `1n5819` (10,2) (A (10,2), K (14,2)); `x5` C1 `cap-el` 4.7 µF 10 V (17,4) rot 1. Fixed: `f1` load `res-cf` 560 Ω 0.5 W (20,4) rot 1. Supplies: `batt` 1.5 V battery, `osc` pin square 1.5 V, 100 Ω, 50 kHz, 25 % (selector `cell`: 1.5 V / 1.1 V).
- **Fault:** Rb drift 1e5: 22 MΩ. **Fix actions:** `setValue x1 <R>` (100 Ω .. 330 Ω pass at every gain from 100 to 300; 390 Ω and up fail the tired row at gain 100, and the explainer says to size Rb for the lowest gain; 4.7 kΩ and 47 kΩ fail both cells) or `deletePart x1` and `placePart res-cf`. A jumper across Rb fails `drive`.
- **Test points (good / faulty):** OUT 3.30 V / 1.23 V (0.84 V on the 1.1 V cell); SW on the scope 3.66 V peak to peak of pulses / flat at the cell voltage (0.2 mV); the base resistor 220 Ω / 22 MΩ; the base current 36 nA arrived.
- **`works` signal:** mean of `v(out)` inside `lo` 2.0 .. `hi` 3.6 V and its ripple at most 0.4 V, nothing burnt. `value` = mean OUT, `extra` = ripple, `amount` = mean / 3 V (`level` 3). `note`: dead (under 1.7 V), weak, high, noisy, or beeps.
- **Fixed, visible:** the beeper sounds when a message arrives (the front end can play a short tone when `works` turns true and `value` is near 3 V); on arrival the pager is silent and its LCD does not wake.
- **Physical form:** a pager about 6 x 4 x 1.5 cm with one AAA cell. The back clips off (thumb catch), the cell door is a separate flap; the board has the small coil (the tallest part), the transistor, the diode and a tiny electrolytic beside the beeper disc. The board lies under the LCD, in sight once the back is off.

## Generic suites that include the four levels

`src/regions.test.ts` (every level's wiki/region strings), `src/engine/repair.test.ts` (arrived-faulty), `valid-build`, `spec-unit`, `number-text` (iterate `LEVEL_DEFS`), `src/engine/repairs-text.test.ts` (player text for R-1 .. R-7, silk labels), `src/engine/primer.test.ts` (demo values never equal a job's value; no
fault or fix named), the locale and price tests. No exam or givens (none of the four is an exam). No site or wiki page was regenerated: the wiki skips chapter 9 until stills exist (`WIKI_PENDING`), and no job still was made for R-4 .. R-7.

## Open issues (R-4 .. R-7)

- **Primer demo values are constrained by the older jobs.** The test forbids a demo value equal to any job's value in any unit reading, so R-4's Cout is 1000 µF (not 470 µF: R-3's card uses 470 µF), R-5's cap is 150 µF, R-7's coil is 47 µH, R-7's base resistor 220 Ω. This is a test of the demos, not of physics; it pushes job values, which is backwards.
- **In-circuit ohms on R-6 are rough** (523 Ω for an open fuse): true to the circuit (the winding and the bridge conduct round it), and the explanation of "open fuse reads over range" in textbooks is a bare-part reading. The primer says so.
- **A negative reading on a dead rail** (R-6: -0.26 V): the constant-current loads pull a floating rail through the solver's leakage. The text never prints it; the meter does. A fixture that cuts off under 1 V would remove it.
- **The meter's AC volts mode gives no reading** (`meter.acvNotYet`, queries.ts): the meter reads the DC solution. R-4 and R-6 therefore send the player to the scope for a signal (R-6's `coach.R-6.s2`). Building an rms reading needs a transient capture behind the meter.
- **Gain window.** `2n2222a` Bf 100 to 300 is unverified (transistors.ts). R-7's tired row runs at 100, so a pass holds across the window; the same `*tol` condition is the way to harden any other job that depends on gain.
- **Wire-length and crossings** are tightly limited by the repairs-text rule (one sentence per kind, once): R-6's layout uses single crossings only.
- **Cell models:** `cells-aa` is two cells as one series resistance; no discharge curve. The tired-cell condition changes its resistance only.
- **R-5 contact and R-7 base resistor** are on trial by their own probes (`@bat-spring#1`, `@res-cf#2`). That ties the spec to part order on the board (the load `f1` is res-cf #1 in R-7). If a level adds another `res-cf` ahead of the base resistor, the probe index must change.
- Part data: `bat-spring` and `cells-aa` are game-defined fixtures with no datasheet; the fuse's I2t (50 ms window) is generic; the primers' demo numbers come from the same unverified models.
