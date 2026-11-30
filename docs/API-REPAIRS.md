# CIRCUITS chapter 9 "Repairs": what is new in the engine contract

Everything in `docs/API-CH1.md` .. `API-CH5.md` still holds. Level data: `src/data/levels/R-1.ts`, `R-2.ts`, `R-3.ts` (each header carries its hand calculation and the
solver's numbers); oracles: `src/engine/repairs.test.ts`; the three tickets are also in the arrived-faulty list of `src/engine/repair.test.ts`. Strings:
`src/locales/repairs.en.ts`. Parts: `src/data/parts/repairs.ts`. Engine status: engine and tests only. No Godot front end, no wiki page and no workbench stills yet.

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
- No front end yet. `godot/stall/engine_bench.gd` REFS entries for the three tickets are in the lead's report (not edited here).
