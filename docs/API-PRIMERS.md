# CIRCUITS concept cards for jobs 1-1 .. 6-7: engine contract (for the Godot cards)

Educator's map and reasons: `docs/PRIMERS.md`. Code: `src/engine/primers/` (`ch1.ts` .. `ch6.ts`, one file per chapter; `lib.ts` helpers; `index.ts` the job table). Text: `src/locales/primers.ch1.en.ts` .. `ch6`
(all text is data: no strings in code). Tests: `src/engine/primers/primers.test.ts` (rules over every card) and `ch1.test.ts` .. `ch6.test.ts` (values against the educator's hand values).
Chapter 9's cards (R-1 .. R-3, `src/engine/primer.ts`) keep their shape; every field added here is optional, so one card view draws all of them.

## Queries

| query | args | result |
|---|---|---|
| `primers` | [ticketId] | **Always a list** of cards: the cards that open before that job, in order. Jobs 1-1 .. 6-7 give 1 to 3 cards, except **4-5 and 6-7: an empty list** (nothing new). R-1 .. R-3 give a one-card list. Anything else: `[]`. |
| `primer` | [ticketId] | Same cards, but as before for chapter 9: R-1 .. R-3 give the one card **object**, junk gives null. Jobs 1-1 .. 6-7 give the list. New code should call `primers`. |

No ticket needs to be open. Cards are computed on first use from the catalogue and the solver (each in under about 0.3 s), memoised, and returned as copies. Same input, same card: deterministic.
Play order: the cards of a job open before its work (after a safety card, where the job has one, as R-3 does; for 4-1 after its safety card). A card already seen is shown again only on request (a "concepts" button on the ticket).
The job to cards table is `JOB_CARDS` in `src/engine/primers/index.ts`: 1-1 c1.loop c1.ohm c1.led; 1-2 c1.row c1.tired; 1-3 c1.share c1.power; 1-4 c1.inside; 1-5 c1.node; 2-1 c2.divider c2.loading; 2-2 c2.length c2.bridge;
2-3 c2.thevenin; 2-4 c2.gradient; 3-1 c3.cap c3.rc c3.probe; 3-2 c3.logic c3.filter; 3-3 c3.coil; 3-4 c3.bank c3.energy; 4-1 c4.ac c4.diode c4.ripple; 4-2 c4.zener; 4-3 c4.regheat; 4-4 c4.adj; 4-5 none;
5-1 c5.bjt c5.flyback; 5-2 c5.mosfet; 5-3 c5.logic c5.dtl; 5-4 c5.bias c5.gain; 5-5 c5.gm; 6-1 c6.opamp c6.feedback; 6-2 c6.noninv; 6-3 c6.db c6.gbw; 6-4 c6.slew; 6-5 c6.ntc c6.comparator; 6-6 c6.integrator; 6-7 none.
46 cards, 115 steps, 39 demos.

## Shape

```ts
Primer = { id: 'primer.c1.loop', title: string, steps: PrimerStep[], colours?: { [quantity]: tokenName } }   // colours: only the quantities this card uses
PrimerStep = {
  pic: string,                 // picture id, unique across all cards (table below); the Godot side draws it
  title: string, text: string, // plain words, numbers filled from the engine
  formula?: string,            // one line, on the LAST step of a card that teaches a law; symbols live only here
  values?: { [name]: number }, // the numbers the text quotes, by name
  params?: { [name]: number | string },  // what the picture draws: component values in the units the picture prints (ohms, microfarads, volts, mA), counts (cells, leds, branches)
  quantities?: Quantity[],     // what the step shows: pick colours from these
  plot?: PrimerPlot,           // a curve for the whole step
  demo?: PrimerDemo }          // something the player varies
Quantity = 'voltage' | 'current' | 'resistance' | 'power' | 'temperature' | 'charge' | 'field' | 'gain' | 'time'
PrimerPlot = { xLabel, yLabel,  // labels end with the unit in brackets
  x: number[], y: number[], marks?: {x, y, label}[],
  label?: string,               // name of the main (y) curve; set on every plot that has `more`
  xQuantity?, yQuantity?,       // y series takes its quantity's colour; x axes are paper
  more?: {label, quantity, y: number[], ownScale?: boolean}[],   // more series on the same x
  logX?: boolean, logY?: boolean }
```

**Dense curves (11-30, audit P1).** Every plot is drawn from at least `MIN_SAMPLES` = 32 engine samples (the card draws them as one smooth line, never as straight segments between a few demo stops).
`sample()` / `dense()` in `lib.ts` build them: a uniform (or log-spaced) grid over the control's range, merged with the demo's own control values, so the curve passes exactly through every setting a
player can pick. The x values rise (the hysteresis loop is the one exception: it goes up and back). Same input, same samples. `primers.test.ts` holds all of it: the sample count of every step,
demo and per-setting plot; the curve against the solver at each stop (ohm_volts, ohm_law, led_curve, rating, sag, adj_set, gm); and that a plot with more than one curve names every curve.
Two curves of one quantity (input and output, both volts): the card draws the second dashed and darker, and each is labelled at its end. `ownScale: true` (the 5-4 input, millivolts beside a volt output)
draws that series on its own vertical scale, with its numbers on the right edge. The pictures that make up a curve of their own (debounce, reservoir, slew, chatter, hysteresis, gm) carry a tag, "sketch: the shape,
not the numbers", and have no numbers on their axes; the engine's curve for the same step is the plot beside them.

## Colour key (one colour per quantity, on every card and plot)

The names are stall style tokens; `PRIMER_COLOURS` in `src/engine/primers/types.ts` has them as data. Each colour has a shape so a card reads without colour.

| quantity | colour token | shape that goes with it |
|---|---|---|
| voltage | AMBER (fading to SLATE at 0 V; the bench tints wires the same way) | brackets and bars beside parts, V readouts |
| current | CYAN | arrows along wires, moving dots |
| resistance | BRASS | resistor bodies, ohm readouts |
| power | MAGENTA | a ring round the part, W readouts |
| temperature | INK_RED (brightened on dark cards) | a glow on the body, a thermometer |
| charge (and capacitance) | VIOLET (new token, between magenta and ink blue) | + and - signs on plates |
| magnetic field | INK (brightened) | field lines (coil and relay cards only) |
| gain, ratios, decibels | GOLD | x and dB readouts |
| time, frequency, length | PAPER | x axes and rulers; never a plotted series colour |

Phosphor green stays the scope's own colour and is not used on cards.

## Demo protocol

```ts
PrimerDemo = {
  controls: DemoControl[],     // 1 or 2 things the player varies
  readouts: { id, label, unit, quantity }[],
  settings: DemoSetting[],     // the engine's answer for EVERY combination of the controls
  plot?: PrimerPlot,           // shared plot (points appear as the player tries settings); absent when each setting carries its own
  labels?: { [flagId]: string } }   // words for the flags below
DemoControl = { id, label, unit, quantity, kind: 'pick' | 'range', options?: number[], min?, max?, step?, initial }
DemoSetting = { at: { [controlId]: number }, values: { [readoutId]: number }, flags?: string[], plot?: PrimerPlot }
```

- The Godot side never computes physics: it finds the setting whose `at` equals the control values and shows its `values`, `flags` and `plot`. `pick`: one of `options`. `range`: every grid point `min + k * step` has a setting (snap the slider to the grid).
- Two controls: one setting per pair (the cartesian product), looked up by both values.
- Controls whose unit is `LEDs` or `cells` are counts; a control with unit `diode` (range 0 to 1, step 1: c5 `kick`) is a switch, draw a toggle. Quantities of a control say which colour its handle takes.
- `flags` (ids with words in `labels`): `over_rating` (readout turns red), `burns`, `saturated`, `clipped`, `slewing` and any other id a card adds: show the label next to the readout.
- Signs: a current readout may be negative (c1.node `charging`: negative is the cell giving current, positive is it being charged; the card says which in words).
- Every number comes from the catalogue part models and the MNA solver (or the part's thermal data, or a closed form of the same model); demo values differ from every job's values (tested).

## Pictures the Godot side draws

One row per step. `params` are the names the picture can read; `quantities` say what colours it needs; the last column is the demo's controls (-> readouts). Resistor bands, cell holders, thermometers and the rest are the picture's business; docs/PRIMERS.md section 3 describes each picture.

| card | pic | params | quantities | demo |
|---|---|---|---|---|
| c1.loop | `loop` | packV, cells, rOhm | current, voltage |  |
| c1.loop | `push` | packV | voltage |  |
| c1.loop | `amps` | packV, rOhm, ma | current |  |
| c1.ohm | `resistor` | packV, rLeft, rRight | resistance, current |  |
| c1.ohm | `ohm_volts` | rOhm | voltage, current | cells:1/2/3/4 -> volts, ma |
| c1.ohm | `ohm_law` | packV, rLow, rMid, rHigh | resistance, current | r:360/750/1500 -> volts, ma |
| c1.led | `led_way` |  | current |  |
| c1.led | `led_curve` |  | voltage, current | volts:1.6..2.2 by 0.01 -> ma |
| c1.led | `led_loop` | packV, rLow, rMid, rHigh | voltage, current | r:160/360/750 -> vled, vres, ma |
| c1.row | `series` | packV, rOhm, leds | current, voltage |  |
| c1.row | `parallel` | packV, rOhm, branches | current, voltage |  |
| c1.row | `rules` |  | voltage, current |  |
| c1.tired | `tired` | freshV, tiredV, rOhm | voltage |  |
| c1.tired | `margin` | r1, r2 | current | leds:1/2 -> fresh, tired, drop |
| c1.share | `share` | packV, rBottom | voltage, resistance, current | rTop:160/360/750/1500 -> ma, vTop, vBottom |
| c1.share | `total` | rTop, rBottom, rSum, packV | resistance, current |  |
| c1.power | `watts` | rOhm, packV | voltage, current, power, temperature |  |
| c1.power | `rating` | ratedW, thetaJA, airC | power, temperature | r:360/130/62 -> watts, degC |
| c1.power | `share_heat` | ratedA, ratedB, ratedC | power, temperature |  |
| c1.inside | `emf` | emf, rInside | voltage |  |
| c1.inside | `sag` | emf, rInside | voltage, current, resistance | load:9.1/3.9/2.4/1.6/1.2 -> amps, terminalV, lostV |
| c1.inside | `max_power` | emf, rInside | power, resistance |  |
| c1.node | `node` | a, b, c | current |  |
| c1.node | `node_solve` | packV, r1, r2, r3 | voltage, current |  |
| c1.node | `charging` | cellV, rOhm | current, voltage | supply:0.6/1.2/1.8/2.4 -> ma |
| c2.divider | `divider` | vin, rTop, rBottom | voltage, resistance |  |
| c2.divider | `divider_ratio` | vin, rTop, rBottom, rTopBig, rBottomBig | voltage, current, power | rBottom:3900/39000 -> out, ma, mw |
| c2.loading | `parallel_r` | rA, rB | resistance, current |  |
| c2.loading | `loaded_divider` | vin, rBig, rSmall | voltage, resistance | load:0/360000/36000/3900 -> outBig, outSmall |
| c2.length | `wire_length` | wireOhm, cm1, cm2, cm3 | resistance, current |  |
| c2.length | `per_metre` | opm | resistance |  |
| c2.bridge | `metre_bridge` | cellV, wireOhm, rKnown, rUnknown | voltage, resistance, current |  |
| c2.bridge | `null` | cellV, wireOhm, rKnown, rUnknown | current, time | l:0..100 by 0.5 -> needle |
| c2.bridge | `ratio` | rKnown, rUnknown, balanceCm | resistance, time |  |
| c2.thevenin | `box` | vin, rSeries, rAcross, rOut | voltage, resistance |  |
| c2.thevenin | `open_short` | vin | voltage, current |  |
| c2.thevenin | `copy` | vopen, rth | voltage, resistance | load:0/36000/3900/360 -> box, copy |
| c2.gradient | `gradient` | driverV, rheostat, wireOhm | voltage, resistance |  |
| c2.gradient | `pot_balance` | driverV, rheostat, wireOhm, cellV, cellR, across | voltage, current, time | l:0..100 by 0.5 -> open, loaded, gradient |
| c2.gradient | `pot_lengths` |  | voltage, time |  |
| c3.cap | `plates` | packV | charge, current, voltage |  |
| c3.cap | `fill` | ma | charge, voltage, time | c:39/62/430 -> vEnd |
| c3.cap | `electrolytic` | ratedV | charge, voltage |  |
| c3.rc | `rc_curve` | vin, rOhm, cUf | voltage, current |  |
| c3.rc | `tau` | vin, cUf | time, voltage, resistance | r:16000/36000/75000 -> tau, vTau |
| c3.probe | `probe` |  | resistance |  |
| c3.probe | `probe_load` | vin, rSmall, rBig | voltage, resistance | r:36000/3900000 -> off, on |
| c3.logic | `threshold` | rail, threshold | voltage |  |
| c3.logic | `pullup_bounce` | rail, pullUp | voltage, time |  |
| c3.filter | `debounce` | rail, pullUp, cNf, bounces | voltage, time, resistance | r:1600/39000/160000 -> crossings, first, tau |
| c3.filter | `two_paths` | rail, pullUp | current, time |  |
| c3.coil | `relay` |  | field, current |  |
| c3.coil | `rl_rise` | lMh, rWinding | current, time, power, field | supply:4.8/9.6/14.4 -> ifinal, tau, power, rAdd |
| c3.bank | `cap_parallel` | c1, c2 | charge, voltage |  |
| c3.bank | `cap_series` | c1, c2, vin | charge, voltage |  |
| c3.bank | `cap_rules` |  | charge, voltage |  |
| c3.energy | `half_cv2` | cUf | power, voltage, charge |  |
| c3.energy | `share_charge` | c1, c2, v1 | charge, voltage, power | r:2.7/16/160 -> vShared, before, after, heat |
| c4.ac | `sine` | rLoad | voltage, time |  |
| c4.ac | `rms` | rOhm | voltage, power | vrms:18/36 -> vrms, peak, watts, steady |
| c4.ac | `transformer` | turns | voltage |  |
| c4.diode | `diode_iv` |  | voltage, current |  |
| c4.diode | `diode_bridge` | rOhm | voltage, current |  |
| c4.ripple | `reservoir` | vrms | voltage, charge | uf:0/680/820/2700 -> mean, ripple |
| c4.ripple | `rating_margin` |  | voltage |  |
| c4.zener | `zener_iv` |  | voltage, current |  |
| c4.zener | `zener_feed` | rOhm | current, voltage, power | vin:10.8/14.4; load:0/9.1/16 -> out, iR, iZ, pZ, pR |
| c4.zener | `worst_cases` |  | current, power |  |
| c4.regheat | `linreg` |  | voltage, current, temperature |  |
| c4.regheat | `theta` | airC, thetaBare, thetaSmall, thetaLarge | power, temperature | watts:0.5..4 by 0.1; theta:60/30/14 -> chipC |
| c4.regheat | `predrop` |  | temperature, power |  |
| c4.adj | `adj_reg` | vref | voltage, current |  |
| c4.adj | `adj_set` | vin, r1 | voltage, resistance | r2:360/750/1600 -> out |
| c4.adj | `minload` |  | current |  |
| c5.bjt | `npn` |  | current |  |
| c5.bjt | `saturation` | vcc, rLoad, ctl | current, voltage, power | rb:91000/16000/3900/1600 -> ib, ic, vce, watts |
| c5.bjt | `base_resistor` | pinV, rPin | voltage, current, resistance |  |
| c5.flyback | `kick` | lMh, rCoil, strayPf | voltage, current, field | diode:0..1 by 1 -> peak |
| c5.flyback | `flyback_loop` |  | current, voltage, field |  |
| c5.mosfet | `fet` |  | voltage, current |  |
| c5.mosfet | `fet_curve` | vcc, rLoad | voltage, current, power | gate:0..10 by 0.1 -> ma, vds, watts |
| c5.mosfet | `fet_range` |  | voltage |  |
| c5.logic | `truth` |  | voltage |  |
| c5.logic | `levels_fanout` | branches | voltage, current |  |
| c5.dtl | `diode_and` | rail, rPull | voltage | a:0.25/3.9; b:0.25/3.9 -> p |
| c5.dtl | `transistor_not` | rail | voltage, current |  |
| c5.dtl | `drops_add` |  | voltage |  |
| c5.bias | `bias` |  | voltage, current |  |
| c5.bias | `coupling` |  | voltage |  |
| c5.bias | `stiff_divider` | vcc, rc, rOne, r1, r2, re | voltage, current, gain | bf:100..300 by 100 -> oneResistor, divider |
| c5.gain | `ce_stage` |  | voltage, current, gain |  |
| c5.gain | `re_gain` | vcc, rc, sigMv, hz | gain, voltage | re:0/160/620 -> gain, thd |
| c5.gain | `input_r` |  | resistance, voltage |  |
| c5.gm | `labels` |  | current, voltage |  |
| c5.gm | `gm` | vce | current, voltage, gain | ic:0.4/1.8/3.9 -> gm, vbe |
| c6.opamp | `opamp` | rails | voltage |  |
| c6.opamp | `open_loop` | rails | voltage, gain | diff:-100..100 by 5 -> out |
| c6.feedback | `neg_fb` |  | voltage, current |  |
| c6.feedback | `inverting` | rIn, rf1, rf2, rf3 | gain, voltage, current | rf:36/75/360 -> gain, outPeak |
| c6.feedback | `rin_source` | rSource, rIn | resistance, gain |  |
| c6.noninv | `source_r` | emf, rInside | voltage, resistance |  |
| c6.noninv | `noninv` | emf, rInside, rg | voltage, gain | rf:0/36/75 -> sensor, out |
| c6.db | `db` |  | gain |  |
| c6.db | `bode` | rIn, rF | gain, time |  |
| c6.gbw | `gbw` | rIn, rf1, rf2, rf3 | gain, time | rf:16/75/160 -> gain, corner |
| c6.gbw | `noise_gain` | rIn, rf | gain, resistance |  |
| c6.slew | `slew` |  | voltage, time |  |
| c6.slew | `slew_demo` | vIn, rf, rg | voltage, time | f:1.6/16/36 -> asked, slope, outPeak |
| c6.ntc | `ntc_curve` |  | resistance, temperature |  |
| c6.ntc | `ntc_divider` | rail, rFixed | voltage, resistance, temperature |  |
| c6.comparator | `comparator` | rail, rPullup | voltage |  |
| c6.comparator | `chatter` | rail, rPullup | voltage, time | noise:0/25/70 -> switches |
| c6.comparator | `hysteresis` |  | voltage |  |
| c6.integrator | `integrator` | rIn, cFarads, vPk | voltage, current, time |  |
| c6.integrator | `drift` | rIn, cFarads | voltage, time | offset:0/14/36 -> rate, endV |

## Text and keys

- Keys: `primers.card.<card id>.title`, `primers.<pic>.title` / `.text` / `.formula`, `primers.ctl.<pic>.<control id>`, `primers.out.<pic>.<readout id>`, `primers.flag.<id>`, `primers.axis.<id>`, `primers.mark.<id>`.
- `src/engine/primers/keys.gen.ts` lists them as string literals (the locale test needs that); after editing a locale file run `node scripts/gen-primer-keys.mjs`. A test fails if it is stale.
- Rules the tests hold (`primers.test.ts`): sentence case titles; plain words in `text`, symbols and = only in `formula`; no "real X", no brand names, no `!` `?`; a formula only on the last step; every variable filled; no card names the job's fault or fix or a reference part value; demo and picture values equal no value any job owns; every concept word a job's text uses (the `TERMS` table in `src/engine/primers/terms.ts`) is on a card at or before that job.

## Level text fixes that came with this (tested in `src/engine/level-text-fixes.test.ts`)

1-1 brief and nudge ("in the loop with it"), the four hints that gave the reference answer (3-1, 3-2, 4-1, 4-4), 5-1 brief and formula hint (new hint variable `ib`), 6-1 "stuck near one rail", 6-6 "-10.5 V, as low as the output can go". The player wiki's 1-1 line says "in the loop with it" too. Tests: no hint string of any job contains a reference part value.
