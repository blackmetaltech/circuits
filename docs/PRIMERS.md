# Concept cards for chapters 1 to 6

The owner, after playing a sister game: "the chapters needed some theoretical understanding building before the stages introducing new concepts
start, or maybe a popup with diagrams or demonstrations". This is the educator's map for that: what each job asks the player to know, the cards that
teach it before the job opens, and the words each card has to introduce so no brief uses a term first. The programmer builds chapter 1 first, to a
finished standard; chapters 2 to 6 are complete enough to build.

Model: the chapter 9 cards (`src/engine/primer.ts`, `primer.test.ts`, `docs/API-REPAIRS.md`, text `primer.*` in `src/locales/repairs.en.ts`). Same
shape (`Primer { id, title, steps: { pic, title, text, formula?, plot?, values? }[] }`), same rules, extended:

- 2 to 4 steps per card, one picture per step. 1 to 3 cards before a job that brings in something new; none before a job that brings nothing new.
- Words before symbols. Symbols only in `formula`, which comes on the last step of a card that teaches a law, on one line.
- Every number on a card comes from the engine (catalogue part models through the MNA solver, `solveOp` / `runTran`, or the part's thermal data).
  Demo values differ from every job's values (list in section 6). A card never says what is wrong with the device on the bench or which part fixes it.
- Short, plain, sentence case, no sarcasm, no "real X", no brand names, readable by a 15-year-old. Ohm, kilohm, volt and similar unit words are fine.
- The test regex `\b[VI][a-z]{1,2}\b` from `primer.test.ts` also catches the ordinary words "It", "In", "If", "Is" and "Via" when capitalised. The
  texts below avoid them at the start of sentences; keep it that way when editing, or narrow the regex to `\b[VI][a-z]?\b(?<!\b(It|In|If|Is)\b)`.

One open tension the manager should know about: chapter 6 jobs are repairs where the fault is a wrong topology (feedback on the wrong input, an
inverting stage where a non-inverting one is needed, no hysteresis, no resistor across an integrator's capacitor). The concept the job teaches and the
repair are then the same idea. The cards below teach the concept on other circuits with other values, and they never say what is wrong with the
customer's device; the player still has to measure, notice the symptom and connect it. That is the line I hold. If the manager wants the chapter 6
diagnosis to be harder, drop the last sentence of `c6.integrator` step 2 and `c6.comparator` step 2's feedback demo, nothing else.

---

## 1. One colour per quantity

The same colour means the same quantity on every card, in every plot (the plotted series takes its quantity's colour; axes are drawn in paper), and
on the bench where the bench already colours it. Each colour is paired with a shape so the cards still read without colour.

| quantity | colour (stall style token) | shape that goes with it | note |
|---|---|---|---|
| voltage | amber, fading to slate at 0 V (`AMBER`, `SLATE`) | brackets and bars beside parts, "V" readouts | the bench already tints wires slate to amber by node voltage (`godot/world/bench_view.gd`, `_node_color`); the cards match it. Amber is also the scope's target band, but cards draw no target bands; where a card needs a band, draw it hatched in paper |
| current | cyan (`CYAN`) | arrows along wires, moving dots | the dots on the bench are the same idea |
| resistance | brass (`BRASS`) | resistor bodies and "Ω" readouts | |
| power | magenta (`MAGENTA`) | ring around a part, "W" readouts | |
| temperature and heat | red (`INK_RED`, brightened for dark cards) | glow on a part's body, thermometer | glow brightness follows the part's temperature from its thermal data |
| charge and capacitance | violet (new token, between magenta and ink blue) | + and − signs on plates | |
| magnetic field | ink blue (`INK`, brightened) | field lines | only on coil and relay cards |
| gain, ratios, decibels | gold (`GOLD`) | "×" and "dB" readouts | |
| time, frequency, length | paper (`PAPER`) | x axes and rulers | never a plotted series colour |

Phosphor green stays the scope's own trace and lock colour and is not used on cards.

---

## 2. Concept order

Each line needs the lines above it. The card that first teaches the idea is in brackets.

1. Current flows round a closed loop and is not used up; amps and milliamps (`c1.loop`)
2. Voltage is the push, measured between two points; GND is zero (`c1.loop`)
3. Resistance, ohms and kilohms; Ohm's law (`c1.ohm`)
4. An LED conducts one way; its voltage hardly moves, so its current must be limited; voltages round a loop add up (`c1.led`)
5. Series: one current, voltages add. Parallel: one voltage, currents add (`c1.row`)
6. A falling battery voltage moves the current most when the resistor's share is small (`c1.tired`)
7. Resistances in series add; the bigger one takes the bigger share (`c1.share`)
8. Power is voltage times current, and it is heat; ratings; sharing heat (`c1.power`)
9. EMF, internal resistance, terminal voltage, the most power into a load (`c1.inside`)
10. Nodes: currents in equal currents out; a battery can be charged (`c1.node`)
11. The voltage divider (`c2.divider`) and parallel resistance, loading (`c2.loading`)
12. Resistance in proportion to length (`c2.length`); the bridge and the null (`c2.bridge`)
13. Any two terminals are one source and one resistor (`c2.thevenin`)
14. Potential gradient; measuring an EMF with no current (`c2.gradient`)
15. Capacitors and charge, polarity and voltage rating (`c3.cap`); RC charging, the time constant (`c3.rc`); the probe is a load (`c3.probe`)
16. Logic thresholds, rails and pull-ups, contact bounce (`c3.logic`); RC as a low-pass filter (`c3.filter`)
17. Coils and relays, L over R (`c3.coil`)
18. Capacitors in series and parallel (`c3.bank`); stored energy, charge sharing (`c3.energy`)
19. Alternating voltage, rms and peak, transformers (`c4.ac`); diodes and the bridge (`c4.diode`); smoothing, ripple, rating margin (`c4.ripple`)
20. The Zener and its two worst cases (`c4.zener`)
21. Linear regulators, thermal resistance, heatsinks, datasheets (`c4.regheat`); feedback and the adjustable regulator (`c4.adj`)
22. The bipolar transistor as a switch (`c5.bjt`); the coil's turn-off kick (`c5.flyback`)
23. The MOSFET, its threshold range, floating gates (`c5.mosfet`)
24. Logic levels, gates, fan-out (`c5.logic`); gates from diodes and a transistor (`c5.dtl`)
25. Bias and coupling capacitors (`c5.bias`); the common-emitter stage and its gain (`c5.gain`); exam names and transconductance (`c5.gm`)
26. The op-amp (`c6.opamp`); negative feedback, virtual ground, inverting gain (`c6.feedback`); non-inverting stage and buffer (`c6.noninv`)
27. Decibels and Bode plots (`c6.db`); gain-bandwidth (`c6.gbw`); slew rate (`c6.slew`)
28. Thermistors (`c6.ntc`); comparators, positive feedback, hysteresis (`c6.comparator`)
29. The integrator and DC drift (`c6.integrator`)

---

## 3. Cards per job

Card ids are `c<chapter>.<name>`. Each step's `pic` id is unique across all chapters (text keys `primer.<pic>.title`, `.text`, `.formula`; card
title `primer.<card id>.title`). `{name}` is a value the engine fills. "Engine" says where the numbers come from; "expect" gives my hand
calculation so the programmer can catch a wrong wiring (the engine wins where they differ by rounding).

The demo standard source is a pack of rechargeable cells, 1.2 V each, one to four of them (1.2, 2.4, 3.6, 4.8 V), drawn as cylinders in a holder.
It is an `ideal-vsource` in the engine. Using the same pack throughout chapter 1 lets every card build on the one before.

### Chapter 1 "First Light" (final text)

#### Job 1-1 "Torch": three cards

New: current, voltage, GND, amps and milliamps; resistance, ohms, kilohms, Ohm's law; the LED as a one-way part with a nearly fixed voltage;
voltages round a loop add up; the current limiting resistor.

**Card `c1.loop`: "What flows in a circuit"**

Step 1, pic `loop`: "Current goes round a loop"
- Picture: the 4.8 V pack (four cells in a holder, + end marked) on the left. A wire from + over the top to a resistor (beige body, colour bands
  violet green brown) on the right, and a wire back underneath to the − end. Cyan dots spaced evenly along the whole loop, all moving the same way
  (+ end, top wire, resistor, bottom wire, − end); a cyan arrow beside the top wire labelled "current". Inset bottom right: the same loop with the
  top wire cut by a small gap, wires grey, no dots.
- Text: "Current is a flow of charge, and it only flows round a closed loop: out of the battery's + end, through every part in the loop, and back
  into its − end. Cut the loop anywhere and the current stops everywhere at once. Nothing is used up on the way round: as much current comes back
  to the battery as left it."

Step 2, pic `push`: "Voltage is the push"
- Picture: the same loop. An amber bar beside the pack, its height the pack's voltage. A meter with its red lead on the + end and its black lead on
  the − end, display "{v} V". The − wire carries a ground symbol and the label GND. The + side wires tinted amber, the − side wires slate.
- Text: "Voltage is the push that drives the current round, measured in volts (V). This pack pushes {v} V. A meter reads the difference in push
  between its red lead and its black lead. On the bench one point is called GND, and every voltage is measured from it, so GND is zero volts. The
  bench tints its wires the same way: slate at GND, amber where the push is high."
- Engine: none (the pack's voltage). Expect v 4.8.

Step 3, pic `amps`: "Current is counted in amps"
- Picture: the same loop. A meter clip on the resistor's lower leg, display "{ma} mA". Under it a strip of 1000 small cyan ticks grouped into one
  long bar, labelled "1000 mA make 1 A".
- Text: "Current is measured in amps (A). Small gadgets run on a few thousandths of an amp, so we count in milliamps (mA): a thousand milliamps make
  one amp. Here {ma} mA flows. On the bench the dots on the wires show it: the faster they move, the more current. A meter clipped on a leg reads
  the current through that leg."
- Engine: `solveOp` of the 4.8 V source and a `res-cf` 750 Ω. Expect ma 6.4.

**Card `c1.ohm`: "Resistance holds current back"**

Step 1, pic `resistor`: "A resistor sets how much flows"
- Picture: two loops side by side on two identical 4.8 V packs. Left: a 360 Ω resistor (bands orange blue brown), dense fast cyan dots, meter
  "{i1} mA". Right: a 1.5 kΩ resistor (bands brown green red), sparse slow dots, meter "{i3} mA". Each resistor's shoebox label under it in plain
  numbers.
- Text: "A resistor holds the current back. How hard it holds is its resistance, measured in ohms (Ω); a thousand ohms make a kilohm (kΩ). On the
  same {v} V, {r1} Ω lets {i1} mA through and {r3} kΩ only {i3} mA. The resistance is printed on the part as coloured bands, and the shoebox label
  says it in plain numbers."
- Engine: `solveOp`, 4.8 V source, `res-cf` 360 and 1500 Ω. Expect i1 13.3, i3 3.2.

Step 2, pic `ohm_volts`: "More push, more current"
- Picture: one 750 Ω resistor on a holder that shows one to four cells. Meter on the resistor's leg. Plot to the right: current (mA, cyan) against
  voltage (V, amber), the points so far on a straight line through zero.
- Demo: the player adds or removes cells, 1 to 4 (1.2, 2.4, 3.6, 4.8 V). Readout: the current; each new point appears on the plot.
  Engine: `solveOp` per cell count, `ideal-vsource` and `res-cf` 750 Ω.
- Plot: x "pack voltage (V)" [1.2, 2.4, 3.6, 4.8], y "current (mA)".
- Text: "Keep the resistor and add cells. Each 1.2 V cell adds the same push, and the current climbs by the same step each time: {i1} mA with one
  cell, {i4} mA with four. Twice the voltage, twice the current. The points sit on a straight line through zero."
- Expect i1 1.6, i4 6.4.

Step 3, pic `ohm_law`: "More resistance, less current"
- Picture: the four-cell pack and a tray of three resistors (360 Ω, 750 Ω, 1.5 kΩ); the chosen one sits in the loop. Plot: current against
  resistance, a falling curve.
- Demo: the player picks one of the three resistors. Readout: "{v} V across {r} Ω: {i} mA". Engine: `solveOp`.
- Plot: x "resistance (Ω)" [360, 750, 1500], y "current (mA)".
- Text: "Now keep the push and change the resistor. Twice the resistance lets half the current through: {i2} mA through {r2} Ω, {i3} mA through
  {r3} kΩ. Put the two together and you have Ohm's law: the current is the voltage across a resistor divided by its resistance. Volts divided by
  ohms give amps; volts divided by kilohms give milliamps."
- Formula: `I = V / R`
- Expect 13.3, 6.4, 3.2 mA.

**Card `c1.led`: "An LED needs a resistor"**

Step 1, pic `led_way`: "Current goes through an LED one way"
- Picture: a red 5 mm LED drawn large: long leg labelled A, short leg labelled K, the flat edge on the rim on the K side. Beside it the symbol (a
  triangle pointing at a bar, two small arrows leaving it). Below, two small loops on the pack: left, A towards the + end, LED lit, cyan dots;
  right, the LED turned round, dark, no dots.
- Text: "An LED, a light-emitting diode, lets current through one way only: in at its long leg, the anode (A), out at its short leg, the cathode
  (K), on the side with the flat edge. Turned round, it stays dark and passes nothing. The current through it, not the voltage across it, sets how
  bright it glows."

Step 2, pic `led_curve`: "Its voltage hardly moves"
- Picture: the LED on an adjustable voltage, meter clip on its leg. Plot: LED current (mA, cyan, y) against LED voltage (V, amber, x), nearly flat
  then shooting up; the region above the part's rating shaded red, labelled "burns".
- Demo: the player drags the LED voltage from 1.60 V to 2.20 V in 0.01 V steps. Readouts: LED current; the LED's glow follows the current; past the
  part's absolute maximum the readout turns red and says "over its rating". Engine: `solveOp` of `led-red-5mm` on an `ideal-vsource`; the rating is
  the variant's `IF` (30 mA).
- Plot: x "LED voltage (V)", y "LED current (mA)", the curve from a current source at 1, 2, 4, 8, 13, 18, 22, 27 mA (as `laserCurve` in
  `primer.ts`), marks at 1 mA and 27 mA.
- Text: "From {ilo} mA to {ihi} mA, the LED's voltage only moves from {vlo} V to {vhi} V. Read the curve the other way and a tiny bit more voltage
  makes a lot more current. A battery holds its voltage nearly steady, so an LED put straight across one takes whatever current that voltage forces
  through, far more than the {imax} mA it can stand, and it burns at once."
- Expect vlo 1.67, vhi 2.10, imax 30. Demo at 2.20 V: about 36 mA.

Step 3, pic `led_loop`: "A resistor takes the rest"
- Picture: the 4.8 V pack, a resistor and the LED in one loop. Amber brackets: across the LED "{vled} V", across the resistor "the rest". Beside the
  pack, its amber bar split into two stacked segments (LED, resistor) that together reach the pack's height. One cyan arrow, the same size through
  both parts.
- Demo: the player picks the resistor: 160, 360 or 750 Ω. Readouts: LED voltage, resistor voltage, current; the stacked bar and the LED's glow
  update. Engine: `solveOp` of `ideal-vsource` 4.8 V, `res-cf`, `led-red-5mm`.
- Text: "Put a resistor in the loop with the LED. Going round a loop, the voltages across the parts add up to the battery's push: the LED takes its
  {vled} V or so and the resistor takes the rest. By Ohm's law the resistor's share sets the current, and the same current flows through the LED.
  On {v} V, {r1} Ω gives {i1} mA and {r3} Ω gives {i3} mA."
- Formula: `I = (Vbattery − VLED) / R`
- Expect: 160 Ω 17.6 mA (LED 1.98 V); 360 Ω 8.2 mA (1.85 V); 750 Ω 4.0 mA (1.77 V).

Terms introduced: circuit, loop, current, charge, amp (A), milliamp (mA), voltage, volt (V), push, meter, GND, ground, zero volts, resistor,
resistance, ohm (Ω), kilohm (kΩ), Ohm's law, LED, light-emitting diode, anode, cathode, A and K legs, rating, burn, in series with (step 3 says
"in the loop with"; the word series itself comes in `c1.row`; see the 1-1 fix below).

Terms the job's texts use (brief, hints, coach, spec): LED, battery, 9 V, glows, burns out, resistance, current, limit, in series (hint nudge),
Ohm's law, ohm, mA, milliamps, + leg, A, GND, meter, dots, bench. All covered except "in series", which the 1-1 hint uses one job early: change the
1-1 nudge to "in the loop with it" (section 7).

#### Job 1-2 "Tail-light": two cards

New: series and parallel, which quantity is shared and which adds; a sagging battery moves the current most when the resistor's share is small.

**Card `c1.row`: "In a row or side by side"**

Step 1, pic `series`: "In a row, one current"
- Picture: the 4.8 V pack, a 91 Ω resistor and two LEDs one after another (K of the first wired to A of the second), one loop. Three meter clips,
  one on each part, all showing "{i} mA". Cyan dots the same speed everywhere.
- Text: "Parts in a row, one after another, are in series. There is only one path, so the same current flows through every part: clip the meter
  anywhere in the row and it reads {i} mA. The push is shared out along the row: each LED takes its {vled} V or so and the resistor takes what is
  left."
- Engine: `solveOp`, 4.8 V, `res-cf` 91 Ω, two `led-red-5mm` in series. Built: i 11.1 mA (hand value 11.2: the engine wins), vled 1.89.

Step 2, pic `parallel`: "Side by side, the currents add"
- Picture: the pack; two branches side by side, each a 360 Ω resistor and an LED; both branch tops on one amber wire, both bottoms on the slate GND
  wire. The wire from the pack carries a thick cyan arrow labelled "{itot} mA" that splits into two thin arrows labelled "{ib} mA".
- Text: "Parts side by side, joined at both ends, are in parallel. Each branch gets the whole push and takes its own current, and the battery has to
  give the sum: two branches of {ib} mA each make {itot} mA from the battery. Every branch you add costs the battery another branch's worth."
- Engine: `solveOp`. Expect ib 8.2, itot 16.4.

Step 3, pic `rules`: "Add the voltages, or add the currents"
- Picture: left, a row of three parts with amber brackets stacking into one long bracket; right, three parallel branches with cyan arrows merging
  into one thick arrow.
- Text: "So there are two rules. Along a row the current is the same and the voltages add. Across a parallel set the voltage is the same and the
  currents add. A row of LEDs gives light from one current, but each LED in the row takes its share of the push, which leaves less for the
  resistor."
- Formula: `series: V = V1 + V2 + …     parallel: I = I1 + I2 + …`

**Card `c1.tired`: "Leave room for a tired battery"**

Step 1, pic `tired`: "A tired battery pushes less"
- Picture: two packs side by side, each lighting one LED through a resistor. Left labelled fresh, full amber bar, meter "{vf} V"; right labelled
  tired, shorter bar, meter "{vt} V".
- Text: "As a battery runs down, its push falls: this pack gives {vf} V fresh and {vt} V when tired. A gadget has to work on both, so its current
  has to stay inside its band from the first day to the last."
- Expect vf 4.8, vt 4.4.

Step 2, pic `margin`: "A big share for the resistor keeps the current steady"
- Picture: the chosen circuit drawn once; beside it a bar chart with two bars (fresh, tired) of current, the drop between them labelled in per cent.
- Demo: the player chooses one LED with 750 Ω, or two LEDs in a row with 91 Ω, and flips fresh or tired. Readouts: current fresh, current tired,
  the drop in per cent. Engine: `solveOp` at 4.8 V and 4.4 V.
- Text: "The LEDs keep their voltage when the battery sags, so the whole loss lands on the resistor. One LED with {r1} Ω: the current goes from
  {a1} to {b1} mA, {p1} % less. Two LEDs in a row with {r2} Ω, which leaves the resistor only a little of the push: from {a2} to {b2} mA, {p2} %
  less. The smaller the resistor's share, the more a tired battery moves the current."
- Built: one LED 4.04 to 3.52 mA (12.8 %); two LEDs 11.1 to 7.86 mA (29.5 %) (hand values 13 % and 30 %: the engine wins).

Terms introduced: series, in a row, parallel, side by side, branch, fresh, tired, share of the push.

Terms the job's texts use: LEDs in a row, share one current, side by side, battery current, tired battery, fresh, resistor, LED drop, leg K / leg A.
All covered.

#### Job 1-3 "Hot Resistor": two cards

New: resistances in series add and share the voltage; power, watts, heat; power ratings; a bigger rating or two parts sharing.

**Card `c1.share`: "Resistors in a row share the voltage"**

Step 1, pic `share`: "The bigger resistance takes the bigger share"
- Picture: the 4.8 V pack, two resistors in a row: the top one chosen, the bottom one 750 Ω. Amber brackets beside each, their heights in
  proportion; a meter across the bottom resistor.
- Demo: the player picks the top resistor: 160, 360, 750 or 1500 Ω. Readouts: current, voltage across each resistor. Engine: `solveOp`.
- Text: "Two resistors in a row carry one current, so by Ohm's law each one's voltage is that current times its resistance. The bigger resistance
  takes the bigger share of the push, and the two shares always add up to the whole. With {rb} Ω at the bottom and {rt} Ω on top, the bottom one
  gets {vb} V of the {v} V."
- Expect (top, bottom V): 160 Ω 3.96 V; 360 Ω 3.24 V; 750 Ω 2.40 V; 1500 Ω 1.60 V.

Step 2, pic `total`: "Resistances in a row add"
- Picture: two resistors in a row, an arrow, one resistor labelled with their sum; under it the pack and meter "{i} mA".
- Text: "To find the current, add the resistances in the row and divide the push by the total: {rt} Ω and {rb} Ω make {rsum} Ω, and {v} V across
  that drives {i} mA. Then each share is that current times each resistance."
- Formula: `in a row: R = R1 + R2`
- Expect (top 360 Ω): rsum 1110 Ω, i 4.32 mA.

**Card `c1.power`: "Watts are heat"**

Step 1, pic `watts`: "Power is how fast energy turns into heat"
- Picture: one 130 Ω resistor on the 4.8 V pack, a faint red glow round its body, a thermometer beside it. Three readouts in their colours: amber
  "{v} V", cyan "{i} mA", magenta "{p} W".
- Text: "A resistor turns the energy of the current into heat: it dissipates it. How fast it does that is its power, in watts (W); a thousandth of a watt is a
  milliwatt (mW). Power is the voltage across a part times the current through it: {v} V and {i} mA make {p} W."
- Expect i 36.9 mA, p 0.177 W.

Step 2, pic `rating`: "Every part has a power rating"
- Picture: a 1/4 W carbon resistor with its label "0.25 W"; its glow follows the chosen resistor's temperature. Plot: body temperature (°C, red)
  against power (W, magenta), a straight line, with a vertical paper line at the rating labelled "rating".
- Demo: the player picks 360, 130 or 62 Ω across the pack. Readouts: power, the body's steady temperature in 25 °C air; over the rating the
  readout turns red and says "over its rating". Engine: power from `solveOp`; temperature from the part's thermal data, T = 25 °C + P × thetaJA
  (`res-cf` 0.25 W: thetaJA = 85 / 0.25 = 340 °C/W, `resistorThermal`).
- Text: "The rating printed on a resistor is the most power it is made to turn into heat. This small one is rated {pr} W. At {p1} W it sits at
  {t1} °C; at {p3} W, over its rating, it climbs to {t3} °C, far too hot to touch, and much more burns it. A warm place makes it worse: it starts
  from the air around it."
- Expect: 360 Ω 0.064 W, 47 °C; 130 Ω 0.177 W, 85 °C; 62 Ω 0.372 W, 151 °C.

Step 3, pic `share_heat`: "Share the heat"
- Picture: three resistors of the same value with bodies of growing size, labelled 0.25 W, 0.5 W and 1 W, each glowing according to its temperature
  at the same power; beside them, two equal resistors side by side between the same two wires, each glowing half as bright as one alone.
- Text: "A bigger body sheds heat faster, so a part with a bigger rating runs cooler on the same power: {p} W heats the {pa} W part to {ta} °C, the
  {pb} W part to {tb} °C and the {pc} W part to {tc} °C. Another way is to share: two equal resistors side by side make half the resistance of one,
  and each takes half the current and half the heat."
- Formula: `P = V × I = I² × R`
- Engine: thermal data of the `res-cf` variants at 0.372 W in 25 °C air. Expect 151, 88, 57 °C.

Terms introduced: in a row add, share, total resistance, power, watt (W), milliwatt (mW), heat, rating, over its rating, side by side shares heat.

Terms the job's texts use: fixed 50 ohm element, supply, 12 V, voltage across it, series, resistor, drop, watts are heat, I squared times R (hint),
power rating, rating, dissipated (coach s5, on `c1.power` step 1), DMM, scope, amber band. DMM, scope and amber band are instruments the coach names; they are not concept terms.

#### Job 1-4 "Tired Battery": one card

New: EMF, internal resistance, terminal voltage, load, the most power into a load.

**Card `c1.inside`: "A battery has a resistance inside"**

Step 1, pic `emf`: "With nothing connected, the full push"
- Picture: the pack drawn with a dashed outline; inside, an ideal cell symbol and a small resistor labelled "inside". A meter across the two
  terminals reads "{emf} V"; nothing else connected, no dots.
- Text: "Every battery has a little resistance inside it, its internal resistance. With nothing connected no current flows, nothing is lost inside, and a meter on the
  terminals reads the battery's full push: its EMF (electromotive force), also called its open-circuit voltage. This pack reads {emf} V."
- Engine: the demo pack is `ideal-vsource` 4.8 V in series with an ideal 1.6 Ω.

Step 2, pic `sag`: "Draw current and the voltage sags"
- Picture: the same pack with a load resistor across the terminals; cyan dots; the amber bracket at the terminals shorter than the EMF bar, the
  missing piece drawn across the inside resistor. Plot: terminal voltage (V, amber) against current (A, cyan x axis), a falling straight line that
  starts at the EMF.
- Demo: the player picks the load: 9.1, 3.9, 2.4, 1.6 or 1.2 Ω (3.6 and 1.1 Ω equalled 6-5's 3.6 kΩ and 2-3's 1.1 kΩ in the clash test). Readouts: current, terminal voltage, volts lost inside. Engine: `solveOp`.
- Text: "Connect a load, the part the battery is there to power, and current flows through the inside resistance too. That takes some of the push
  before it reaches the terminals, so the terminal voltage sags: {v1} V at {i1} A, {v2} V at {i2} A. The volts lost divided by the current is the
  inside resistance, here {r} Ω."
- Built: 9.1 Ω 4.08 V at 0.449 A; 1.2 Ω 2.06 V at 1.71 A; r 1.6.

Step 3, pic `max_power`: "The most power"
- Picture: plot of the power into the load (W, magenta) against load resistance (Ω, brass x axis), 0.5 to 10 Ω, a hump with its top marked
  "load matches inside".
- Text: "A small load draws a big current but gets little voltage; a big load gets the voltage but little current. The power into the load, its
  voltage times its current, is biggest in between: with this pack, {pmax} W when the load matches the {r} Ω inside, and less on either side. At
  that point the battery heats itself as much as it heats the load."
- Formula: `r = (EMF − V) / I`
- Engine: `solveOp` per load, loads 0.5, 0.75, 1.2, 1.6, 2.4, 3.9, 5.1, 7.5, 10 Ω for the plot only (not in the demo picker). Expect pmax 3.6 W.

Terms introduced: EMF, electromotive force, open-circuit voltage, inside (internal) resistance, terminal, terminal voltage, load, sag, most power.

Terms the job's texts use: tired battery pack, voltage sags, load resistor, power, hidden resistance inside, open-circuit voltage, terminal voltage,
inside resistance, terminals, loaded voltage, 1 W / 5 W part. All covered.

#### Job 1-5 "Exam: Two Batteries": one card

New: the node and its current rule; a battery being charged. The card teaches the rule on a different network (one source, two resistors to GND)
and charging on a single loop. Combining them on two sources is the exam's transfer.

**Card `c1.node`: "Currents meet at a node"**

Step 1, pic `node`: "What flows in flows out"
- Picture: a dot where three wires meet. Two cyan arrows point in, labelled "{a} mA" and "{b} mA"; one points out, labelled "{c} mA".
- Text: "A node is a point where wires meet. Charge does not pile up in a wire, so whatever current flows into a node flows out of it again: {a} mA
  and {b} mA in, {c} mA out. Count currents in as plus and currents out as minus, and the currents at any node add up to zero."
- Values: fixed picture values a 3.7, b 1.2, c 4.9 (not from the solver; they illustrate the rule).

Step 2, pic `node_solve`: "One unknown voltage"
- Picture: the 4.8 V pack through a 160 Ω resistor into a node A; from A, a 360 Ω and a 750 Ω resistor down to GND. Amber value at A
  "{va} V", three cyan arrows with their currents.
- Text: "Here only the voltage at A is unknown. The current in from the battery is the push across the {r1} Ω resistor divided by {r1} Ω; each
  current out is the voltage at A divided by its resistance. Write every current with the voltage at A in it, make the ins equal the outs, and
  solve: A sits at {va} V, with {iin} mA in and {io1} mA plus {io2} mA out."
- Engine: `solveOp`. Expect va 2.90 V, iin 11.9, io1 8.04, io2 3.86 mA.

Step 3, pic `charging`: "A battery can be pushed backwards"
- Picture: an adjustable supply through a 16 Ω resistor to a single 1.2 V cell; a cyan arrow at the cell's + end that turns round as the supply
  changes, with the label "charging" when it points in and "giving current" when it points out.
- Demo: the player sets the supply to 0.6, 1.2, 1.8 or 2.4 V. Readouts: the current and its direction. Engine: `solveOp` of two `ideal-vsource`
  and `res-exact` 16 Ω.
- Text: "A battery does not always give current. Connect a higher push across it through a resistor and current flows into its + end, backwards:
  it is being charged. Turn the push down below the cell's own {vc} V and the current turns round: the cell gives current again, discharging. The
  direction of the current tells you which."
- Formula: `I1 + I2 + I3 = 0   (every current counted into the node)`
- Expect: 0.6 V gives 37.5 mA out of the cell; 1.2 V none; 1.8 V 37.5 mA in; 2.4 V 75 mA in.

Terms introduced: node, currents in and out add to zero, unknown voltage, charging, giving current, direction.

Terms the job's texts use: E1, R1, node A, ground, voltage at A, current through E2, charging, discharging, predict, probe, textbook box. The
symbols E1, R1 are defined by the exam card itself; "charging" and "discharging" are both on step 3.

### Chapter 2 "Divide & Measure"

#### Job 2-1 "Sensor Reference": two cards

New: the divider and its ratio; parallel resistance; a load across the bottom half; the power against accuracy trade.

**Card `c2.divider`: "A divider makes a smaller voltage"**

Step 1, pic `divider`: "Two resistors, a voltage in the middle"
- Picture: the 4.8 V source at IN on top, R1 from IN down to a pad OUT, R2 from OUT down to GND. Amber bar at IN full height, at OUT partial; a
  meter from OUT to GND.
- Text: "Two resistors in a row from IN to GND, with OUT taken from the point between them, make a voltage divider. From chapter one: the bigger
  resistance takes the bigger share. OUT gets the bottom resistor's share, so the ratio of the two resistors sets OUT, whatever their size."

Step 2, pic `divider_ratio`: "The ratio sets OUT, the size sets the waste"
- Demo: the player picks a pair: 7.5 kΩ over 3.6 kΩ, or ten times bigger, 75 kΩ over 36 kΩ. Readouts: OUT, the current from the source, the power
  wasted in the pair. Engine: `solveOp`.
- Text: "{a} kΩ over {b} kΩ and the pair ten times bigger, {a10} kΩ over {b10} kΩ, give the same {vout} V at OUT. The bigger pair draws a tenth of
  the current from the supply, so it wastes a tenth of the power."
- Formula: `Vout = Vin × R2 / (R1 + R2)`
- Expect vout 1.56 V; 0.432 mA against 0.0432 mA.

**Card `c2.loading`: "A load joins the bottom half"**

Step 1, pic `parallel_r`: "Side by side, less resistance"
- Picture: two resistors side by side between two wires, a cyan arrow splitting into two; a readout of the pair's resistance.
- Text: "Two resistors side by side give the current two paths, so together they pass more than either alone: their combined resistance is less than
  the smaller one. Two equal ones make half. {ra} kΩ beside {rb} kΩ act like {rp} kΩ."
- Engine: `solveOp` of 36 kΩ beside 3.6 kΩ on any source, R = V / I. Expect rp 3.27.

Step 2, pic `loaded_divider`: "Attach a load and OUT drops"
- Picture: a divider of two equal resistors with a load resistor from OUT to GND drawn dotted; OUT's amber bar drops when the load is attached.
- Demo: two dividers on 4.8 V, 36 kΩ over 36 kΩ and 3.6 kΩ over 3.6 kΩ (2.4 V each with nothing attached); the player picks the load: none,
  360 kΩ, 36 kΩ or 3.6 kΩ. Readouts: OUT of both dividers side by side. Engine: `solveOp`.
- Text: "A load across the bottom resistor sits side by side with it, so the bottom half gets smaller and OUT drops. A load a hundred times the
  bottom resistor hardly matters; one the same size pulls OUT a long way down. Smaller divider resistors hold OUT better under a load but waste
  more power: choosing them is a trade."
- Formula: `bottom half with a load = R2 × RL / (R2 + RL)`
- Expect: 36 kΩ pair 2.29 / 1.60 / 0.40 V; 3.6 kΩ pair 2.39 / 2.29 / 1.60 V.

Terms introduced: voltage divider, ratio, top and bottom resistor, parallel resistance, load, pull down, trade between power and accuracy.

Terms the job's texts use: converter chip (ADC, defined in the brief), input pin, give or take 2 %, 10 kilohm resistor to ground, bench supply,
divider, the divider formula forgets the load, low-power, parallel. All covered.

#### Job 2-2 "Cable Fault": two cards

New: resistance in proportion to length; the loop of a two-core cable; the bridge, the galvanometer, the jockey, the null and the ratio.

**Card `c2.length`: "Resistance grows with length"**

Step 1, pic `wire_length`: "Twice the wire, twice the resistance"
- Picture: a straight resistance wire on a ruler marked 0 to 100 cm; a meter on ohms from the left end to a clip at 25, 50 and 100 cm, reading
  "{r25} Ω", "{r50} Ω", "{r100} Ω". Below: a two-core cable running off to the right, its two cores touching at a spot marked with a spark (the
  short), and a cyan arrow out along one core and back along the other.
- Text: "A wire of one kind has the same resistance in every centimetre, so its resistance grows in step with its length: half the wire, half the
  ohms. A cable with a short in it makes a loop: out along one core to the short and back along the other, so the loop is twice as long as the
  distance to the short."
- Engine: a 100 cm demo wire of 3.6 Ω (`slidewire` part set to 3.6 Ω, or two ideal resistors split by length). Expect 0.9, 1.8, 3.6 Ω.

Step 2, pic `per_metre`: "Ohms per metre"
- Picture: a cable drum labelled "{opm} Ω per metre of loop", a tape measure.
- Text: "Cable makers give the resistance per metre. Measure the loop's resistance, divide by the resistance of one metre of loop, and you have the
  length of the loop; the short lies half that loop length away, or the full distance if the figure is per metre of loop already."
- Formula: `resistance = (ohms per metre) × length`
- Values: opm 0.36 (demo).

**Card `c2.bridge`: "A bridge is a balance"**

Step 1, pic `metre_bridge`: "Two dividers side by side"
- Picture: a 100 cm wire from end A to end B along the bottom, a cell across A and B. Above it, a known resistor R from A to a junction C and an
  unknown X from C to B. A galvanometer (a dial with its zero in the middle, needle able to swing either way) from C down to a sliding contact on the
  wire, the jockey, at a distance l from A.
- Text: "R and X in a row make one divider; the wire, split by a sliding contact called the jockey, makes another. A galvanometer, a meter with its
  zero in the middle that swings either way for a tiny current, joins the two middle points. When both middles sit at the same voltage, no current
  flows through it and the needle rests on zero: the bridge is balanced."

Step 2, pic `null`: "Slide to the null"
- Demo: R 16 Ω, X 9.1 Ω, a 1.2 V cell, the 3.6 Ω demo wire, the catalogue galvanometer. The player drags the jockey from 0 to 100 cm (0.1 cm steps).
  Readout: the needle in µA with its sign. Plot: needle current (µA, cyan) against l (cm), crossing zero. Engine: `solveOp` per position.
- Text: "Drag the jockey: on one side of the balance the needle swings left, on the other side right, and at one point it reads zero, here {l} cm
  from end A. Near the balance a millimetre moves the needle a lot, so the null pins the position down finely."
- Expect l 63.7 cm.

Step 3, pic `ratio`: "At balance the ratios match"
- Picture: the bridge with R and the wire to the left of the jockey bracketed together, X and the wire to the right bracketed together.
- Text: "At balance, R is to X as the wire on R's side is to the wire on X's side. The wire is the same all along, so its two parts are in the ratio
  of their lengths, and neither the cell's voltage nor the meter enters the answer. A balance near the middle of the wire gives the most accurate
  result."
- Formula: `R / X = l / (100 cm − l)`

Terms introduced: length, per metre, core, short, loop of cable, bridge, divider (again), jockey, galvanometer, needle, null, balance, ratio.

Terms the job's texts use: telephone cable, shorted, loop of cable, resistor X, 0.1 ohm for every metre, metre bridge, balance, jockey, needle on
zero, ratios, plug R, gap, junction C, slide wire, galvanometer. "Metre bridge" and "slide wire": add both words to step 1's text ("...the wire,
a slide wire one metre long, split by...", "This is a metre bridge."). "Plug" is the resistance box's own name, explained by coach s2.

#### Job 2-3 "Black Box": one card

New: any two-terminal network is one source and one resistor; open-circuit voltage and short-circuit current give both.

**Card `c2.thevenin`: "One source and one resistor"**

Step 1, pic `box`: "Two terminals hide a simple circuit"
- Picture: a sealed grey box with two terminals; a ghosted view inside of a battery and three resistors; an arrow to a simple equivalent, one
  battery in series with one resistor, on the same two terminals.
- Text: "Seen from two terminals, any network of batteries and resistors behaves exactly like one battery in series with one resistor. From outside
  you cannot tell them apart: put the same load on either and you read the same voltage."

Step 2, pic `open_short`: "Two readings tell you both"
- Picture: left, a meter on volts across the box's terminals, nothing else connected; right, a meter on milliamps across the same terminals, which
  shorts them.
- Text: "With nothing connected no current flows through the hidden resistor, so the meter reads the hidden battery's voltage: the open-circuit
  voltage, as with the battery in chapter one. A meter on its current range is close to a plain wire, so across the terminals it makes a short
  circuit, and the only thing holding the current back is the hidden resistor: that reading is the short-circuit current. Divide the first by the
  second and you have the resistor."

Step 3, pic `copy`: "Check the copy under load"
- Demo: a demo box (inside: 4.8 V, 3.6 kΩ in series, 7.5 kΩ across, 910 Ω out) and its copy built from the two readings. The player picks the
  same load for both: none, 36 kΩ, 3.6 kΩ or 360 Ω. Readouts: both voltages side by side. Engine: `solveOp` of both networks.
- Text: "Build the copy from the two readings and load both the same way: open, light or heavy, the two read the same. A copy that only matches the
  open-circuit voltage drifts away from the box as soon as a load draws current."
- Formula: `R = Vopen / Ishort`
- Expect: box Vopen 3.24 V, Rth 3.34 kΩ; at 3.6 kΩ 1.68 V; at 360 Ω 0.32 V.

Terms introduced: terminal, network, equivalent, open-circuit voltage (again), short circuit, short-circuit current, current range, copy.

Terms the job's texts use: sealed module, adjustable source, series resistance, open-circuit voltage, short-circuit current, 100 ohm / 1 kilohm /
10 kilohm loads, network seen from two terminals, trimmer. "Trimmer" (coach s4) is a part name, explained by the coach. All concept terms covered.

#### Job 2-4 "Exam: Potentiometer": one card

New: potential gradient; a rheostat; measuring an EMF with no current through the cell. The inside resistance from two balance lengths is left
for the player to derive from `c1.inside` (that derivation is the exam's transfer step), so the formula line stops at the two voltages.

**Card `c2.gradient`: "Volts spread along a wire"**

Step 1, pic `gradient`: "A current makes a slope of voltage"
- Picture: a driver cell, then a rheostat (a resistor drawn with a sliding arrow), then the 100 cm wire from A to B, back to the cell. The wire
  shaded amber bright at A fading to slate at B, tick marks every 10 cm; a meter from A to a clip at l.
- Text: "Send a steady current along a uniform wire and the voltage falls evenly along it, the same number of volts in every centimetre. That is the
  potential gradient, in volts per centimetre. A rheostat, a resistor you can set, in series with the wire controls the current and so the
  gradient."

Step 2, pic `pot_balance`: "Balance a cell against the wire"
- Picture: as step 1, plus a test cell with its + to A and its − through a galvanometer to the jockey. A switch puts a resistor across the test
  cell.
- Demo: driver 2.4 V, rheostat 3.6 Ω, the 3.6 Ω demo wire swapped for a 9.1 Ω one, test cell 1.2 V with 0.36 Ω inside, the resistor across it
  3.6 Ω. The player drags the jockey and flips the switch. Readouts: needle µA, l, the gradient. Engine: `solveOp`.
- Text: "At balance no current flows through the test cell, so nothing is lost inside it, and the wire up to the jockey matches its full EMF: here
  at {l1} cm. Put a resistor across the cell and current flows through its inside resistance; its terminal voltage drops, and the balance moves in
  to {l2} cm."
- Expect gradient 0.0172 V/cm, l1 69.8 cm, l2 63.4 cm.

Step 3, pic `pot_lengths`: "Two lengths, two voltages"
- Text: "The EMF is the gradient times the first length; the terminal voltage with the resistor across is the gradient times the second. From those
  two voltages and the resistor, chapter one's inside resistance follows. Only the ratio of the lengths matters for it, so a gradient that is a
  little off still gives the right inside resistance."
- Formula: `E = k × l1     V = k × l2`

Terms introduced: uniform wire, potential gradient, volts per centimetre, rheostat, driver cell, test cell, balance length.

Terms the job's texts use: driver cell, rheostat, slide wire, balances at 75.0 cm, open circuit, connected across it, potential gradient, EMF,
internal resistance, predict. All covered ("internal resistance" is on `c1.inside` step 1).

### Chapter 3 "Charge"

#### Job 3-1 "Flash Timer": three cards

New: the capacitor, charge, farads, polarity and rating; charging through a resistor; the time constant; the probe as a load.

**Card `c3.cap`: "A capacitor stores charge"**

Step 1, pic `plates`: "Two plates and a gap"
- Picture: two metal plates facing across a thin gap; a battery wired to them; violet + signs gathering on one plate, − signs on the other; cyan
  arrows on the wires only, none across the gap. Beside it the symbol (two short parallel lines) and a can-shaped electrolytic.
- Text: "A capacitor is two metal plates with a thin insulating gap. Charge cannot cross the gap, but a battery can pile charge onto one plate and
  pull the same amount off the other. The more charge it holds, the higher its voltage. The capacitance, in farads, says how much charge it holds per
  volt. The parts on the bench are in microfarads (µF), millionths of a farad, and nanofarads (nF), thousandths of a microfarad."

Step 2, pic `fill`: "A steady current fills it in a straight line"
- Demo: an `ideal-isource` of 0.36 mA into a `cap-ideal`; the player picks 33, 68 or 330 µF. Plot: voltage (V, amber) against time (0 to 0.5 s),
  a straight line, steeper for the smaller capacitor. Engine: `runTran`.
- Text: "Feed a capacitor a steady current and its voltage climbs in a straight line, because the charge on it grows by the same amount every
  second. A bigger capacitor climbs slower: in {t} s, {c1} µF reaches {v1} V and {c3} µF only {v3} V."
- Expect at 0.5 s: 33 µF 5.45 V, 330 µF 0.55 V.

Step 3, pic `electrolytic`: "Plus, minus and a voltage rating"
- Picture: an electrolytic can, the stripe of − signs on its sleeve, its short leg marked −, a rating "35 V" printed on it. Beside it, a second can
  with its top bulged and split.
- Text: "The big capacitors are electrolytics. They have a + leg and a − leg (the stripe on the sleeve marks −) and a voltage rating printed on them.
  Wired backwards, or pushed over their rating, they heat up and vent."
- Formula: `Q = C × V`

**Card `c3.rc`: "Filling through a resistor"**

Step 1, pic `rc_curve`: "Fast at first, then slower"
- Picture: source, resistor, OUT, capacitor to GND; beside it the curve of OUT against time, rising steeply then levelling towards a dashed line at
  the source voltage. Cyan arrow on the resistor, thick at the start, thin later (two small inset frames).
- Text: "Charge an empty capacitor through a resistor. At first the capacitor's voltage is zero, the whole push is across the resistor and a big
  current pours in. As it fills, its voltage rises, less push is left across the resistor, and the current slows. The voltage climbs quickly, then
  more and more slowly, towards the supply."

Step 2, pic `tau`: "R times C sets the pace"
- Demo: 4.8 V step, `cap-el` 6.8 µF, the player picks R: 16, 36 or 75 kΩ. Plot: OUT against time (0 to 2 s) with a mark at one time constant
  (63 %). Readout: R × C in seconds. Engine: `runTran`, `ic: 'zero'`.
- Text: "Multiply the resistance in ohms by the capacitance in farads and you get a time in seconds: the time constant. After one time constant the
  capacitor has climbed {pct} % of the way, here {v63} V of {v} V; after five it is nearly full. Double R or double C and every point on the curve
  takes twice as long."
- Formula: `τ = R × C   (after τ: 63 % of the way)`
- Expect τ 0.109, 0.245, 0.51 s; v63 3.03 V.

**Card `c3.probe`: "The probe is part of the circuit"**

Step 1, pic `probe`: "A clip is a resistor too"
- Picture: the scope clip on OUT; inside the probe body a dotted resistor labelled "10 MΩ" to GND.
- Text: "A scope clip or a meter lead is not invisible. Inside, a large resistance, ten megohms here (a megohm is a million ohms), connects what you
  probe to GND. Next to small resistors that is nothing; next to resistors of a megohm or so, it is a load, as in chapter two."

Step 2, pic `probe_load`: "Big resistors feel the probe"
- Demo: a divider of two equal resistors on 4.8 V; the player picks 36 kΩ pair or 3.6 MΩ pair, and clips the probe on or off. Readout: OUT.
  Engine: `solveOp` with the probe's 10 MΩ (`inst-probe` model) to GND.
- Text: "With {rs} kΩ resistors the probe moves OUT by less than a hundredth of a volt. With {rb} MΩ resistors it pulls OUT down from {v0} V to
  {v1} V. Keep the resistors you probe far below the probe's own resistance."
- Expect 3.6 MΩ pair: 2.40 to 2.03 V.

Terms introduced: capacitor, plate, insulating gap, capacitance, farad, microfarad (µF), nanofarad (nF), electrolytic, voltage rating, vent, time
constant, 63 %, scope clip, probe, megohm (MΩ).

Terms the job's texts use: resistor, capacitor, microfarad, OUT reaches 6.32 V, 63.2 %, R times C, charges, curve, scope, time constant, scope
probe, 10 megohm. All covered.

#### Job 3-2 "Debounce": two cards

New: logic thresholds, rails, pull-ups, contact bounce; the low-pass filter; different charge and discharge paths.

**Card `c3.logic`: "A logic input asks one question"**

Step 1, pic `threshold`: "Above or below the line"
- Picture: a wandering amber trace; a dashed horizontal line at half the rail; stretches above the line marked 1 (high), below marked 0 (low); a
  small chip pin at the right.
- Text: "A logic input only asks whether its voltage is above or below a threshold, often half its supply. Above is high, a 1; below is low, a 0.
  Each time the voltage crosses the line, the chip sees a new edge."

Step 2, pic `pullup_bounce`: "A pull-up and a bouncing contact"
- Picture: a supply wire across the top labelled "rail", a pull-up resistor from it down to the input, a push button from the input to GND. Below,
  the input's trace: high, then at the press a burst of rapid drops and jumps, then low.
- Text: "A rail is a supply wire held at a fixed voltage. A pull-up resistor from the rail holds the input high while the button is open; pressing
  the button pulls it to GND. But metal contacts bounce: for a few milliseconds they open and close many times, and each bounce is another edge."

**Card `c3.filter`: "Slow it down with R and C"**

Step 1, pic `debounce`: "A slow slope crosses once"
- Demo: a bouncing contact on a 3.6 V rail (five bounces over 1.2 ms, a bench-driven contact as in 3-2 with demo timings), R from the contact to
  OUT, 0.68 µF from OUT to GND. The player picks R: 1.6, 16 or 160 kΩ. Plot: OUT against time with the threshold line; readout: number of
  crossings and the time of the first. Engine: `runTran`.
- Text: "Put a resistor and a capacitor between the contact and the input. The capacitor cannot follow fast wiggles; it only follows what lasts.
  With a time constant much shorter than the bounce, every bounce gets through; much longer, OUT crosses the line once, but late. This is a
  low-pass filter: slow changes pass, fast ones are smoothed away."
- Expect τ 1.1, 10.9, 109 ms.

Step 2, pic `two_paths`: "Two paths, two speeds"
- Picture: two frames. Pressed: the capacitor empties through R to GND (cyan arrow, short path). Released: it fills from the rail through the
  pull-up and R in a row (cyan arrow, longer path).
- Text: "Watch which resistors the charge goes through. When the button closes, the capacitor empties through R to GND; when it opens, it fills from
  the rail through the pull-up and R in a row, which is slower. Halfway up or halfway down takes about seven tenths of a time constant."
- Formula: `time to halfway ≈ 0.69 × R × C`

Terms introduced: logic input, threshold, high, low, edge, rail, pull-up, contact, bounce, low-pass filter, charge path, discharge path.

Terms the job's texts use: contact bounces, chatters, logic input, above or below 2.5 V, resistor, capacitor, crosses, pull-up, low-pass filter,
time constant, 0.69 time constants, nanofarad. All covered.

#### Job 3-3 "Relay Pull-in": one card

New: the relay, the coil, inductance and henries, the current's rise with L over R, speed costs power.

**Card `c3.coil`: "A coil holds back a change of current"**

Step 1, pic `relay`: "A relay is a switch worked by a coil"
- Picture: copper wire wound on an iron core; a hinged iron arm above it with a contact on its end and a spring; cyan current in the coil, ink blue
  field lines round the core, the arm pulled down onto a second contact.
- Text: "A relay is a switch moved by a magnet. Current through its coil makes a magnetic field that pulls an iron arm, which closes the contacts. The
  relay pulls in once the current passes a certain value, and while it holds, the coil heats like any resistor."

Step 2, pic `rl_rise`: "The current rises like a filling capacitor"
- Demo: an ideal 33 mH coil with 160 Ω of winding; the player picks the drive: 4.8 V alone, 9.6 V with 160 Ω added, or 14.4 V with 320 Ω added.
  Plot: coil current (mA, cyan) against time (0 to 1 ms), with a mark at one time constant. Readouts: final current, time constant, power from the
  supply. Engine: `runTran`.
- Text: "A coil resists any change in its current. Switch it on and the current does not jump; it climbs the same curve a capacitor's voltage does,
  towards the supply divided by the total resistance. The coil's inductance, in henries (millihenries, mH, on the bench), sets how slowly. A higher supply
  with a resistor added reaches the same final {ifin} mA in a shorter time, and the resistor turns the extra into heat: {p1} W from the supply
  against {p3} W."
- Formula: `τ = L / R   (R: the coil plus anything in series)`
- Expect ifin 30 mA; τ 0.206, 0.103, 0.069 ms; p 0.144, 0.288, 0.432 W.

Terms introduced: relay, coil, magnetic field, pull in, inductance, henry, millihenry (mH), L over R.

Terms the job's texts use: relay, pull in, rail, resistor, coil, inductance, millihenry, rated, time constant of L over R, current on the scope.
All covered.

#### Job 3-4 "Exam: Capacitor Bank": two cards

New: capacitors side by side and in a row; stored energy; charge sharing and the energy lost in the switch.

**Card `c3.bank`: "Capacitors side by side and in a row"**

Step 1, pic `cap_parallel`: "Side by side, the capacitances add"
- Picture: two capacitors side by side across one voltage; their plates drawn merging into one wider pair of plates.
- Text: "Capacitors side by side share one voltage, and each holds its own charge, so together they hold the sum: as if the plates were bigger.
  Their capacitances add."

Step 2, pic `cap_series`: "In a row, the same charge on each"
- Picture: 3.3 µF and 6.8 µF in a row on 14.4 V; the same number of violet ± signs on each; amber brackets unequal, the smaller capacitor's bigger.
- Text: "Capacitors in a row carry the same charge, because whatever leaves the inner plate of one lands on the inner plate of the next. The smaller
  one takes the bigger voltage: on {v} V, {c1} µF gets {v1} V and {c2} µF gets {v2} V. Together they hold less per volt than either one alone."
- Engine: `runTran` to steady state of `cap-ideal` 3.3 and 6.8 µF on a 14.4 V source through 1 kΩ. Expect 9.70 V and 4.70 V.

Step 3, pic `cap_rules`: "The two rules"
- Text: "So side by side the capacitances add, the way resistors add in a row; in a row their inverses add, the way resistors combine side by side.
  The charge on a row is its total capacitance times the voltage across the whole row."
- Formula: `side by side: C = C1 + C2     in a row: 1/C = 1/C1 + 1/C2`

**Card `c3.energy`: "Energy in a capacitor"**

Step 1, pic `half_cv2`: "Energy grows with the square of the voltage"
- Plot: stored energy (mJ, magenta) against voltage (0 to 48 V) for 6.8 µF.
- Text: "Charging a capacitor stores energy. Double its voltage and it holds twice the charge, pushed in against twice the voltage, so four times the
  energy: {c} µF holds {e1} mJ at {v1} V and {e2} mJ at {v2} V."
- Engine: the part's C and the energy ledger of a charging `runTran`. Expect 1.10 mJ at 18 V, 4.41 mJ at 36 V.

Step 2, pic `share_charge`: "Sharing charge costs energy"
- Picture: a charged capacitor, a switch with a small resistor, an empty capacitor; after the switch closes, the ± signs spread over both.
- Demo: 3.3 µF charged to 36 V (`cap-charged`), a switch closing into an empty 6.8 µF through 1, 16 or 160 Ω (player's choice). Plot: both voltages
  against time. Readouts: final shared voltage, energy before and after, heat in the switch. Engine: `runTran` with the energy ledger, as 3-4's bench.
- Text: "Close the switch and charge flows until both sit at one voltage. No charge is lost: the total stays the same, now spread over more
  capacitance. But there is less energy afterwards: here {eb} mJ becomes {ea} mJ, and the missing {eh} mJ became heat in the switch and wires.
  Change the switch's resistance and the heat stays the same; only how fast it happens changes."
- Formula: `E = ½ × C × V²     Q = C × V   (the total Q stays the same)`
- Expect shared 11.8 V; 2.14 mJ to 0.70 mJ; heat 1.44 mJ for every resistance.

Terms introduced: side by side and in a row for capacitors, inverse adds, total capacitance, stored energy, charge sharing, energy lost as heat.

Terms the job's texts use: µF, in series, in parallel, charge, total energy stored, charged to, uncharged, final voltage, energy lost, 1/C adds,
Q = C V, U = 1/2 C V squared, charge is conserved, coulombs. "Coulomb" is not on a card: add to `c3.cap` step 1 text "...how much charge it holds
per volt; charge is counted in coulombs." "In series / in parallel": `c1.row` taught them for resistors; `c3.bank` uses "side by side / in a row";
add "(in parallel)" and "(in series)" to the two step titles' first sentences.

### Chapter 4 "Mains & Rectifiers"

#### Job 4-1 "Wall Wart": three cards

New: alternating voltage, frequency, rms and peak, the transformer; the diode and the bridge; smoothing, ripple, rating margin and mains tolerance.

**Card `c4.ac`: "Mains goes back and forth"**

Step 1, pic `sine`: "Alternating voltage"
- Picture: a sine crossing zero, its peaks marked, one cycle bracketed "{ms} ms"; a wall socket feeding the bench through the isolation
  transformer drawn as a box.
- Text: "The mains is alternating: its voltage swings up, through zero, down and back, {f} times a second ({f} hertz, Hz). The current it drives
  turns round with it. On this bench it always arrives through an isolation transformer, and nobody works on the mains itself."
- Values: the level's own mains (f 50, ms 20), read from the def as `cardR3` does.

Step 2, pic `rms`: "Rms is the heating value"
- Picture: two identical resistors glowing equally: one on a sine, one on a steady voltage, an "equal heat" sign between them.
- Demo: the player picks a sine of 18 or 36 V rms into 160 Ω. Readouts: rms, peak, the average heat; the steady voltage that heats the same.
  Engine: `runTran` over whole cycles, average power.
- Text: "A swinging voltage is described by its rms value: the steady voltage that would heat a resistor exactly as much. The peaks go higher, about
  1.41 times the rms: {vrms} V rms peaks at {vpk} V. A capacitor charged from it fills to the peak, not to the rms."
- Expect 18 V rms: peak 25.5 V; 36 V rms: 50.9 V.

Step 3, pic `transformer`: "A transformer changes the size"
- Picture: an iron core with two windings, many turns on the left, few on the right; a big sine going in, a small one coming out; no wire joins
  the two sides.
- Text: "A transformer has two coils, its windings, on one iron core. An alternating voltage on one makes an alternating voltage on the other, scaled
  by the ratio of their turns: ten times fewer turns, ten times less voltage. The two windings are not wired together, which is what keeps the bench
  side isolated."
- Formula: `Vpeak ≈ 1.41 × Vrms     Vout / Vin = turns out / turns in`

**Card `c4.diode`: "A diode is a one-way valve"**

Step 1, pic `diode_iv`: "One way, after a small drop"
- Picture: a black diode body with a grey band at one end (the cathode), its symbol beside it. Plot: forward current (A, cyan, log scale 1 mA to
  1 A) against voltage (V, amber); reverse: a flat line on zero.
- Text: "A diode passes current from its anode to its cathode, the end with the band, and blocks it the other way, like an LED without the light.
  Going forward, it drops a little voltage while it conducts: about {v1} V at {i1} mA and {v2} V at {i2} A."
- Engine: `1n4007` driven by a current source at 1, 10, 100, 300, 1000 mA (its own curve). Expect about 0.6 V at 10 mA, 0.9 V at 1 A.

Step 2, pic `diode_bridge`: "Four diodes flip the back half"
- Picture: four diodes in a diamond, the alternating input on the left and right corners, + out at the top, − at the bottom. Two frames: positive
  half, two diodes lit and a cyan path through the load; negative half, the other two lit, the current through the load still the same way. Plot
  under it: input sine and output humps.
- Demo: none to vary; the plot comes from `runTran` of an 18 V rms floating sine, four `1n4007` and a 360 Ω load.
- Text: "Arrange four diodes in a bridge and on each half of the swing two of them steer the current the same way through the load. The output is a
  row of humps, all above zero, two for every mains cycle. The current always passes two diodes, so each hump peaks about two diode drops below the
  input's peak."

**Card `c4.ripple`: "Smoothing and its ripple"**

Step 1, pic `reservoir`: "A capacitor fills at each peak"
- Demo: the bridge from `c4.diode` at 18 V rms and the level's mains frequency, a constant-current load of 60 mA (`load-cc`), and a reservoir the
  player picks: none, 330, 470 or 2200 µF (`cap-el`, 35 V). Plot: output over two cycles. Readouts: average and ripple peak to peak. Engine:
  `runTran` as `rectifier()` in `primer.ts`.
- Text: "Put a big capacitor across the output. The capacitor fills to the peak of each hump and feeds the load between them, sinking a little until the next
  peak tops it up. That dip is the ripple, measured peak to peak. A bigger capacitor dips less: at {ma} mA, {c1} µF ripples {r1} V and {c3} µF only
  {r3} V."
- Expect about 1.8, 1.3, 0.27 V.

Step 2, pic `rating_margin`: "Leave room at the top"
- Picture: the output's flat no-load line at the peak, the capacitor's rating drawn as a red line above it, and a "+10 %" arrow lifting the peak
  line towards the rating.
- Text: "With no load nothing drains the capacitor, so it sits at the very peak. The mains is allowed to run a tenth high or a tenth low, and the
  peak moves with it. The capacitor's rating has to clear the highest peak with no load, and the lowest mains at full load still has to keep the
  output high enough."
- Formula: `ripple ≈ I / (2 × f × C)`

Terms introduced: alternating, mains, cycle, frequency, hertz (Hz), isolation transformer, rms, peak, transformer, winding, turns, diode, anode,
cathode, band, diode drop, bridge, rectifier (add "a rectifier" to `diode_bridge` text: "...in a bridge, a rectifier, and..."), hump, reservoir,
smoothing capacitor (add "smoothing" to step 1 text: "...a big smoothing capacitor..."), ripple, peak to peak, mains tolerance, rating margin.

Terms the job's texts use: adapter, transformer, steps down, 12 V rms, diode bridge, smoothing capacitor, average, ripple (peak to peak), mains
sags 10 %, voltage rating, rms is the heating value, peak is 1.41 times, capacitor charges to the peak, humps, diode drops. All covered with the
two additions above.

#### Job 4-2 "Zener Shunt": one card

New: the Zener and breakdown; one resistor feeding the load and the Zener; the two worst cases; Zener power.

**Card `c4.zener`: "A Zener holds a voltage"**

Step 1, pic `zener_iv`: "Backwards, it holds its voltage"
- Picture: a Zener diode (glass body, black band) with its cathode up to the higher voltage; plot of reverse current (mA, cyan) against reverse
  voltage (V, amber): flat near zero, then a sharp knee rising almost straight up.
- Engine: the catalogue `1n4733a` driven in reverse by a current source, 0.1 to 60 mA (the part's own curve, as the laser card in R-2 uses the
  laser's).
- Text: "A Zener diode is made to work backwards, its cathode (the band) to the higher voltage. Below its breakdown voltage it passes almost
  nothing; at its breakdown voltage it starts to conduct, and from there a lot more current changes its voltage only a little. Fed through a
  resistor, it holds the voltage across it steady: it regulates it."

Step 2, pic `zener_feed`: "The resistor feeds both"
- Picture: input, a series resistor, OUT; the Zener and the load side by side from OUT to GND; the resistor's cyan arrow splitting into a Zener arrow
  and a load arrow.
- Demo: series resistor 360 Ω, the same Zener; the player picks the input (10.8 or 14.4 V) and the load current (0, 9.1 or 16 mA, `load-cc`).
  Readouts: OUT, resistor current, Zener current, Zener power, resistor power. Engine: `solveOp`.
- Text: "The series resistor carries one current, set by the voltage across it: the input minus the Zener's. The load takes what it needs and the
  Zener takes the rest. A busy load at a low input can leave the Zener nothing, and OUT sags; no load at a high input sends the whole current through
  the Zener, which heats."
- Expect 10.8 V with 16 mA: OUT below the knee; 14.4 V with no load: Zener about 26 mA, 0.13 W.

Step 3, pic `worst_cases`: "Check both ends"
- Picture: two small frames side by side, "lowest input, biggest load" (thin Zener arrow) and "highest input, no load" (thick Zener arrow, red glow).
- Text: "So size the resistor for both worst cases: the lowest input with the biggest load must still leave the Zener a few milliamps, and the
  highest input with no load must not overheat the Zener or the resistor."
- Formula: `(Vin − Vz) / R = I load + I Zener`

Terms introduced: Zener, breakdown, knee, regulate, unregulated (add to step 2 text: "an unregulated input that wanders"), series resistor,
worst case.

Terms the job's texts use: steady 5.1 V rail, unregulated, Zener, cathode, banded end, worst case, highest load, keep a few milliamps, heats,
dissipates (on `c1.power` step 1). All covered.

#### Job 4-3 "Hot Regulator": one card

New: the linear regulator, headroom, datasheets, thermal resistance, heatsinks, the pre-drop resistor, thermal shutdown.

**Card `c4.regheat`: "A regulator turns extra volts into heat"**

Step 1, pic `linreg`: "What a linear regulator does"
- Picture: a three-leg chip, legs labelled IN, GND, OUT; amber bar on IN taller than on OUT; the difference drawn as a red glow on the chip; one cyan
  arrow, the same size in and out.
- Text: "A linear regulator holds its output steady whatever its input does, as long as the input stays a couple of volts above the output. The load's
  current flows through it, and the volts it drops times that current become heat in the chip. The part's datasheet, the maker's pages of numbers for the
  part, says how much headroom it needs."

Step 2, pic `theta`: "Degrees per watt"
- Picture: the chip bare, on a small finned heatsink, and on a large one, each with a thermometer. Plot: chip temperature (°C, red) against power
  (W, magenta), three straight lines from the air temperature.
- Demo: the player sets the power, 0.5 to 4 W, and picks a path of 60, 30 or 12 °C/W, air at 30 °C. Readouts: chip temperature. Engine: the
  thermal law the bench uses, T = Ta + P × theta.
- Text: "Heat has to flow from the chip to the air, and each path has a thermal resistance in degrees per watt: every watt raises the chip that many
  degrees above the air. A heatsink lowers it. At {p} W, a path of {th1} °C/W puts the chip at {t1} °C and {th3} °C/W at {t3} °C."
- Expect at 2.4 W: 174 °C and 59 °C.

Step 3, pic `predrop`: "Share the drop; a chip that saves itself"
- Picture: a power resistor in front of the chip, both glowing; beside it the chip with a thermometer at its limit and its OUT trace blinking.
- Text: "A resistor in front of the regulator can take part of the drop, and with it part of the heat, as long as the regulator still gets its
  headroom at full current. Too hot, a regulator protects itself: it shuts off, cools a little and comes back, so its output blinks."
- Formula: `P = (Vin − Vout) × I     T chip = T air + P × θ`

Terms introduced: linear regulator, headroom, datasheet, thermal resistance, degrees per watt, heatsink, junction (add to step 2: "the chip's
inside, its junction"), shuts itself off.

Terms the job's texts use: linear regulator, drops, heat, P = (Vin - Vout) x I, chip, heatsink, degrees per watt, power resistor, shuts itself off
at 150 degrees, thermal camera, theta. "Theta": add "(theta, θ)" after "thermal resistance" in step 2.

#### Job 4-4 "Bench Supply": one card

New: feedback; the adjustable regulator and its reference; the ADJ current; minimum load.

**Card `c4.adj`: "Setting a regulator with two resistors"**

Step 1, pic `adj_reg`: "It holds a fixed voltage across one resistor"
- Picture: a chip with IN, OUT and ADJ; R1 from OUT to ADJ, R2 from ADJ to GND; amber bracket "1.25 V" across R1; one cyan arrow down through R1
  and on through R2.
- Text: "An adjustable regulator keeps 1.25 V between its OUT and ADJ pins. The chip does that by feedback: it keeps watching the difference and corrects
  its output until the difference is right. Across R1 that makes a fixed current, which flows on down through R2, so OUT sits at 1.25 V plus R2's
  share."

Step 2, pic `adj_set`: "R2 sets the output"
- Demo: 14.4 V in, R1 360 Ω, the player picks R2: 360, 750 or 1600 Ω. Readout: OUT. Plot: OUT against R2. Engine: `solveOp` of the `lm317` model.
- Text: "With {r1} Ω for R1, {ra} Ω for R2 gives {va} V and {rc} Ω gives {vc} V. A small current also comes out of ADJ into R2, so OUT sits a little
  above what the two resistors alone would say."
- Expect about 2.52, 3.89, 6.89 V.

Step 3, pic `minload`: "It needs a little load"
- Text: "The chip runs on a few milliamps of its own and sends them out of OUT. With nothing to take them, OUT creeps up. A small enough R1 makes the
  two resistors themselves that minimum load, which is why datasheets suggest a value for R1."
- Formula: `Vout = 1.25 V × (1 + R2 / R1) + Iadj × R2`

Terms introduced: feedback, adjustable regulator, ADJ pin, reference voltage (add "the reference" to step 1: "keeps 1.25 V, its reference,"),
minimum load.

Terms the job's texts use: LM317 (part number), R1, ADJ pin, R2, keeps 1.25 V, Iadj, microamps, minimum load, datasheet. "Microamp" first appears
here; `c2.bridge` uses µA on its readout: add "(µA, millionths of an amp)" to `c2.bridge` step 2 text.

#### Job 4-5 "Exam: Zener Regulator": no card

Nothing new: the Zener, its minimum current and the series resistor feeding load and Zener are `c4.zener`; the exam asks for them on new numbers.
Terms the brief uses (Zener, Rs, RL, regulate, Zener current, Zener power, at least 2 mA to hold its voltage) are all on `c4.zener` or earlier. The
smallest load resistance is the transfer step: no card may give it.

### Chapter 5 "Switches & Gain"

#### Job 5-1 "Fan Driver": two cards

New: the bipolar transistor, its legs and its current gain; saturation and the switch; sizing the base resistor; a pin as a source with a
resistance; the coil's turn-off kick and the diode across it.

**Card `c5.bjt`: "A small current controls a big one"**

Step 1, pic `npn`: "Base, collector, emitter"
- Picture: a black half-round transistor body with three legs labelled E, B, C; its symbol beside it with the arrow on the emitter; a small cyan
  arrow into B, a big one from C to E.
- Text: "A bipolar transistor has three legs: base, collector and emitter. A small current into the base lets a much bigger current flow from the
  collector to the emitter, often around a hundred times bigger: its current gain. The base has to sit about 0.65 V above the emitter, like a diode,
  before anything flows."

Step 2, pic `saturation`: "Fully on, it is a switch"
- Picture: a 160 Ω load from a 14.4 V supply to the collector, emitter to GND, a base resistor from a 3.6 V control. Plot: collector-emitter voltage
  (V, amber) against base current (mA, cyan): falling, then flat near zero.
- Demo: the player picks the base resistor: 91, 16, 3.6 or 1.6 kΩ. Readouts: base current, collector current, voltage across the transistor, its
  power (magenta, red glow when hot). Engine: `solveOp` of the `2n3904` model.
- Text: "Give the base a little current and the transistor passes about its gain times that, dropping the rest of the supply across itself and
  heating. Give it more base current than the load needs and it can pass no more than the load allows: it is fully on, saturated, with only about
  {vsat} V across it. A switch should be either off or saturated, never in between."
- Expect: 16 kΩ about 0.3 W in the transistor; 3.6 kΩ saturated, about 0.1 V.

Step 3, pic `base_resistor`: "Size the base resistor"
- Picture: a control pin drawn as a source with its own small resistor inside a dashed box (like `c2.thevenin`), then the base resistor, then the base.
- Text: "The current gain varies from part to part and falls when the transistor is fully on, so for a switch give the base about a tenth of the load
  current, a forced gain of ten. A control pin, such as a microcontroller's (a small computer chip), is a source with a resistance of its own, like the black box of
  chapter two, and it can only give so much. The base
  resistor takes the pin's voltage less the 0.65 V, divided by the base current you want."
- Formula: `Ib ≈ Ic / 10     Rb = (Vpin − 0.65 V) / Ib`

**Card `c5.flyback`: "A coil kicks when switched off"**

Step 1, pic `kick`: "The current wants to keep going"
- Demo: a 33 mH coil with 160 Ω of winding on 14.4 V, switched off by a bench-driven contact at 1 ms; the player puts a diode across the coil or
  takes it away. Plot: the voltage at the switched end of the coil against time. Readout: its peak. Engine: `runTran`, with `1n4007`.
- Text: "A coil holds back changes in its current, as chapter three showed. Switch it off suddenly and the current has nowhere to go, so the coil
  raises its voltage as high as it takes to keep it flowing: here {vpk} V on a {v} V supply, far beyond what a small transistor can stand."

Step 2, pic `flyback_loop`: "Give the current a way round"
- Picture: a diode across the coil, its cathode to the supply side; at switch-off a cyan loop circling coil, diode, coil, fading out.
- Text: "A diode across the coil, pointing back to the supply, blocks while the coil is powered. At switch-off it gives the current a loop to circle
  in, the voltage stays a diode drop above the supply, and the current dies away gently."
- Formula: `V = L × (change of current) / (time it takes)`

Terms introduced: bipolar transistor, base, collector, emitter, current gain, gain, microcontroller, base current, collector current, saturated, fully on, switch, base
resistor, control pin, turn-off kick, diode across the coil (flyback).

Terms the job's texts use: microcontroller, pin, 5 V through 25 ohm, transistor, base current, heavy lifting, winding, pin high / low, 100 Hz,
saturated, forced gain, a coil does not like to be switched off. All covered.

#### Job 5-2 "3.3 V Gate": one card

New: the MOSFET, gate, threshold, on-resistance; part-to-part spread on a datasheet; a floating gate and its pull-down.

**Card `c5.mosfet`: "A MOSFET is driven by voltage"**

Step 1, pic `fet`: "Gate, drain, source"
- Picture: a square-tabbed power package with legs G, D, S; the symbol beside it, its gate drawn as a plate separated from the channel by a gap;
  amber gate voltage, cyan current from D to S.
- Text: "A MOSFET has a gate, a drain and a source. The gate is insulated: it takes no steady current. The voltage between gate and source opens a
  channel from drain to source: below the threshold voltage nothing flows, a little above it some current flows, and well above it the channel is
  wide open, with only a small on-resistance."

Step 2, pic `fet_curve`: "Enough gate voltage"
- Demo: the `2n7000` model, a 360 Ω load from 14.4 V; the player drags the gate voltage from 0 to 10 V in 0.1 V steps. Readouts: drain current,
  drain-source voltage, FET power. Plot: drain current against gate voltage. Engine: `solveOp`.
- Text: "Turn the gate voltage up: past about {vth} V current starts, and only around {von} V is the FET fully on, with {vds} V left across it.
  Between the two it is partly on: it drops volts and heats, like a transistor that is not driven hard enough."

Step 3, pic `fet_range`: "A range, and a gate that floats"
- Picture: a datasheet row "threshold: minimum, typical, maximum" with three shifted curves; a gate with a resistor down to GND.
- Text: "No two batches of a part agree exactly, so the datasheet gives the threshold as a minimum, a typical and a maximum, and a design must work
  across the whole range. A gate that nobody drives floats: stray leakage can charge it and turn the FET on. A resistor from gate to source holds it
  off."
- Formula: `heat in the FET = I² × Ron`

Terms introduced: MOSFET (FET), gate, drain, source, insulated, threshold voltage, on-resistance, partly on, minimum / typical / maximum, float,
pull-down (add the word: "A resistor from gate to source, a pull-down, holds it off.").

Terms the job's texts use: board speaks 3.3 V, LED strip, MOSFET, switch you drive with voltage, gate, threshold, FET, datasheet minimum, typical
and maximum, batches, pin floats, resets, on-resistance. All covered.

#### Job 5-3 "Gate Builder": two cards

New: logic levels as ranges; AND, NOT, NAND; fan-out, sourcing and sinking; diode logic and the transistor inverter; diode drops in a chain.

**Card `c5.logic`: "Logic levels and gates"**

Step 1, pic `truth`: "AND, NOT and NAND"
- Picture: three small truth tables with lamp icons (lit for high): AND (lit only when both inputs are lit), NOT (opposite of its input), NAND
  (dark only when both inputs are lit).
- Text: "Logic works with two levels, high and low. An AND gate's output is high only when all its inputs are high. A NOT gate turns high into low and
  low into high. Put them together and you get a NAND: its output is low only when all its inputs are high. Every other gate can be built from NANDs."

Step 2, pic `levels_fanout`: "Ranges, not exact voltages"
- Picture: a voltage scale from 0 to the supply with a band "counts as low" at the bottom, a band "counts as high" at the top and a gap between;
  an output driving three inputs, each drawn as a small resistor load.
- Text: "A low is not exactly zero and a high is not exactly the supply: each is a range, and a low can sit a few tenths of a volt above GND. An
  output has to stay in its range while the inputs it drives pull on it, its fan-out: it must hold up a high while they draw current from it, and
  hold down a low while it sinks theirs."

**Card `c5.dtl`: "Gates from diodes and a transistor"**

Step 1, pic `diode_and`: "Two diodes make an AND"
- Picture: a pull-up from the rail to a point P; two diodes from P to inputs A and B, cathodes towards the inputs.
- Demo: rail 3.6 V, pull-up 16 kΩ, `1n4148` diodes; the player sets each input low (0.2 V) or high (3.6 V). Readout: P. Engine: `solveOp`.
- Text: "The pull-up tries to lift P; each diode lets an input that is low pull P down to a diode drop above it. P is high only when both inputs are
  high: an AND. A low input leaves P about {vp} V above GND, not at zero."
- Expect vp about 0.8 V.

Step 2, pic `transistor_not`: "A transistor makes a NOT"
- Picture: a transistor with a pull-up from the rail to its collector (the output); two frames: base current, output low; no base current, output
  high.
- Text: "A transistor with a pull-up on its collector inverts: base current turns it on and drags the output low; with no base current it is off and
  the pull-up lifts the output high. The base needs about 0.65 V before any current flows."

Step 3, pic `drops_add`: "Diode drops add up"
- Picture: a chain of diodes in a row, each with an amber bracket of about 0.65 V, the brackets stacked.
- Text: "Diodes in a row each take their own drop, so a chain of them needs the sum of their drops before any current flows. That gives a designer a
  way to decide how high a voltage must be before it can reach something."
- Formula: `n diodes in a row: about n × 0.65 V before current flows`

Terms introduced: logic level, high, low, AND, NOT, NAND, truth table, fan-out, sink, inverter, diode logic, diode chain.

Terms the job's texts use: logic chips, diodes, transistor, NAND gate, output low only when both inputs high, logic low of 0.4 V, high, combinations,
10 kilohm load, fan-out, sinking 1 mA, AND, NOT, diode drop. All covered.

#### Job 5-4 "Synth Preamp": two cards

New: bias and the resting point; coupling capacitors; a stiff divider against the current gain's spread; the common-emitter stage, its inverted
output, the emitter resistor and the gain; distortion; input resistance.

**Card `c5.bias`: "Lift the signal to a resting point"**

Step 1, pic `bias`: "A transistor needs a resting current"
- Picture: a small sine centred on 0 V going into a base, its lower half cut off (the transistor is off there); then the same sine riding on a
  steady level set by a divider, all of it inside the working range.
- Text: "An audio signal swings a little either side of zero, but a transistor only conducts once its base is about 0.65 V above its emitter. So it
  is given a resting current, its bias, and the signal rides on top, nudging the current up and down. A divider on the base sets the resting
  voltage."

Step 2, pic `coupling`: "Capacitors pass the swing, block the rest"
- Picture: a capacitor between the source and the base and another at the output; the steady level stops at each capacitor, the wiggle passes.
- Text: "A capacitor in the signal path blocks a steady voltage, since no steady current can cross its gap, but a swing passes through it, charging
  and discharging it a little each way. A coupling capacitor at the input keeps the source from upsetting the bias; one at the output keeps the bias
  out of the next stage."

Step 3, pic `stiff_divider`: "A stiff divider ignores the gain"
- Demo: the `2n3904` model on 14.4 V with a 3.6 kΩ collector resistor; two bias styles: one 750 kΩ resistor from the supply to the base, or a
  36 kΩ / 6.2 kΩ divider with 620 Ω under the emitter. The player sets the current gain to 100, 200 or 300 (the model's `Bf`, as 5-4's bench
  conditions do). Readouts: collector current for both styles. Engine: `solveOp`.
- Text: "Bias the base through one big resistor and the collector current is the base current times the gain, so it changes with every part:
  {a1}, {a2} and {a3} mA for gains of 100, 200 and 300. Hold the base at a divider's voltage with a resistor under the emitter and the current hardly
  moves: {b1}, {b2} and {b3} mA."
- Formula: `resting base voltage ≈ V × R2 / (R1 + R2)`
- Expect: one resistor 1.8 / 3.7 mA / saturated (5.5 mA would need more than the supply across 3.6 kΩ); divider 2.2 to 2.3 mA (about 5 %).

**Card `c5.gain`: "The emitter resistor sets the gain"**

Step 1, pic `ce_stage`: "Current into voltage, upside down"
- Picture: the stage: a small wiggle at the base, the collector resistor from the supply, a bigger, upside-down wiggle at the collector.
- Text: "The signal nudges the collector current up and down. That current flows through the collector resistor, so the collector's voltage swings
  too, the other way: more current, more drop, a lower collector. A small swing in makes a bigger, upside-down swing out. This is a common-emitter
  amplifier, and the ratio of the swing out to the swing in is its gain."

Step 2, pic `re_gain`: "A resistor under the emitter tames it"
- Demo: the `c5.bias` divider stage, a 36 mV peak sine at 400 Hz in through a coupling capacitor; the player picks what the signal sees under the
  emitter: nothing (a large capacitor across the emitter resistor), 160 Ω or 620 Ω. Plot: input and output against time. Readouts: gain, distortion
  in per cent. Engine: `runTran`, THD as the bench computes it.
- Text: "With nothing under the emitter the gain is huge and set by the transistor itself, which varies: the output runs into the supply and GND, its
  tops flatten, and that flattening is distortion. With a resistor under the emitter the gain becomes roughly the collector resistor over the
  emitter resistor: {g1} with {r1} Ω, {g2} with {r2} Ω, steady and clean."
- Expect: about 21 and 5.7.

Step 3, pic `input_r`: "The source loses a little"
- Picture: the source with its own resistance, then the stage's input drawn as one resistance to GND (the bias resistors and the base side by side);
  together they make a divider.
- Text: "The stage's input looks like a resistance to the source: the bias resistors and the base, side by side. The source's own resistance and
  that input resistance make a divider, so a little of the signal is lost before the stage even starts."
- Formula: `gain ≈ − RC / (RE + 26 mV / Ie)`

Terms introduced: bias, resting point, coupling capacitor, signal, stiff divider, common-emitter amplifier, collector resistor, emitter resistor,
gain, distortion, clip (add "it clips:" before "its tops flatten"), input resistance.

Terms the job's texts use: line-out, 100 mV peak at 1 kHz through 600 ohm, ten times, one transistor, common-emitter stage, divider that sets the
bias, collector resistor, emitter resistor, gain, coupling capacitor, distortion, transistor's gain, input resistance, 26 mV / Ie. All covered.
"kHz" (kilohertz) is new: add to `c4.ac` step 1 "(hertz, Hz; a thousand hertz is a kilohertz, kHz)".

#### Job 5-5 "Exam: CE Amplifier": one card

New: the exam's short names for transistor quantities; transconductance. Everything else is `c5.bjt` and `c5.gain`. The names are introduced on the
picture labels and in the formula line; the text uses words, as the rule says.

**Card `c5.gm`: "Exam names and transconductance"**

Step 1, pic `labels`: "Names on a transistor"
- Picture: an NPN transistor with a base resistor RB from the top rail VCC and a collector resistor RC from VCC; labels IB (arrow into the base), IC
  (arrow into the collector), VBE (bracket base to emitter), VCE (bracket collector to emitter).
- Text: "Exam cards give a transistor's quantities short names, shown on the picture: the base current, the collector current, the voltage from base
  to emitter (about 0.65 to 0.7 V), the voltage from collector to emitter, and the supply rail. Beta is the current gain: the collector current over
  the base current, while the transistor is not saturated."
- Formula: `IC = beta × IB     VCE = VCC − IC × RC`

Step 2, pic `gm`: "How much the current follows the base"
- Picture: a small amber wiggle on the base-emitter voltage and a large cyan wiggle on the collector current; the curve of collector current against
  base-emitter voltage with a tangent at the resting point.
- Demo: the `2n3904` model at resting currents of 0.36, 1.6 and 3.6 mA; the player picks one. Readout: transconductance from a small step in the
  base voltage. Engine: two `solveOp` runs 1 mV apart.
- Text: "Wiggle the base-emitter voltage a little and the collector current wiggles in step. How many milliamps it moves per volt is the
  transconductance, gm on exam cards, and it depends only on the resting current: about the current divided by 26 mV at room temperature. Times
  the collector resistor, that is the stage's gain with nothing under the emitter."
- Formula: `gm = IC / 25.85 mV     gain = − gm × RC`
- Expect 13.9, 62, 139 mS.

Terms introduced: VCC, RB, RC, IB, IC, VBE, VCE, beta, transconductance, gm, voltage gain (with a minus sign: inverting).

Terms the job's texts use: VCC, RB, RC, beta, VBE, IB, IC, VCE, voltage gain, gm, 25.85 mV. All covered.

### Chapter 6 "Op-Amp Alley"

#### Job 6-1 "Mic Preamp": two cards

New: the op-amp, its rails and output limits, its open-loop gain; negative feedback, virtual ground, the inverting stage.

**Card `c6.opamp`: "An op-amp compares its two inputs"**

Step 1, pic `opamp`: "Two inputs, one output, two rails"
- Picture: the triangle symbol, + and − inputs on the left, the output on the right; a rail above (+) and a rail below (−); the output's reach drawn
  as a band that stops short of both rails.
- Text: "An op-amp is an amplifier on a chip with two inputs, marked + and −, and one output. The op-amp multiplies the difference between its inputs by an
  enormous gain, hundreds of thousands. The chip runs from two rails, one above GND and one below, and its output can swing between them, but not all the
  way to either."

Step 2, pic `open_loop`: "On its own, it runs to a limit"
- Demo: the `tl072` model on ±11 V rails, no feedback; the player drags the difference between the inputs from −100 to +100 µV. Readout: output.
  Plot: output against input difference: a steep line between two flat limits. Engine: `solveOp`.
- Text: "Make the + input a tiny bit higher than the − input, a few tens of microvolts, and the output runs up until it hits its limit, about {lim} V
  short of the rail. A tiny bit lower and it runs to the bottom. On its own an op-amp nearly always sits at one limit or the other."
- Formula: `Vout = A × (V+ − V−)`

**Card `c6.feedback`: "Feedback to the minus input"**

Step 1, pic `neg_fb`: "The output corrects itself"
- Picture: an op-amp with a resistor Rf from the output back to the − input and the + input on GND; a ring of three small arrows: output up, −
  input up, output brought down.
- Text: "Connect the output back to the − input through a resistor and the op-amp corrects itself: whenever − rises above +, the output falls and
  pulls it back, and the other way round. This is negative feedback. The op-amp settles where its two inputs sit at the same voltage. With + on GND,
  the − input sits at zero volts too, though it is not wired to GND: a virtual ground."

Step 2, pic `inverting`: "Rf over Rin sets the gain"
- Picture: the inverting amplifier: input through Rin to the − input, Rf from output to −, + to GND; one cyan arrow through Rin that continues
  through Rf, none into the op-amp.
- Demo: `tl072` on ±11 V, Rin 16 kΩ, the player picks Rf: 36, 75 or 360 kΩ; a 36 mV peak sine at 400 Hz in. Plot: input and output against time.
  Readouts: gain, output peak. Engine: `runTran`.
- Text: "No current goes into the − input, so the current that comes in through Rin has to leave through Rf. The − input stays at zero, so the input
  voltage is across Rin and the output voltage across Rf, the other way up. The gain is Rf over Rin, with a minus sign: {g1} with {rf1} kΩ, {g3}
  with {rf3} kΩ."
- Expect 2.25, 4.69, 22.5.

Step 3, pic `rin_source`: "Everything in series counts"
- Picture: the source drawn with its own small resistance in series before Rin, the two bracketed together.
- Text: "Anything in series with the input counts as part of Rin, even the source's own resistance, so a source with a resistance of its own gets a
  little less gain than Rf over Rin alone."
- Formula: `gain = − Rf / Rin`

Terms introduced: op-amp, + input, − input, rails, output limit (swing), open-loop gain, negative feedback, virtual ground, inverting amplifier, Rf,
Rin, preamp (add to `inverting` text: "This is an inverting amplifier; a small one at the front of a chain is called a preamp.").

Terms the job's texts use: dynamic mic, preamp, 10 mV, 470 mV, inverting gain of 47, output stuck at one rail, feedback to its − input, holds its
two inputs at the same voltage, feedback to the + input, rail, Rin, Rf, mic's Ω. "Feedback to the + input" (the hint) is taught only in `c6.comparator`
(6-5). That is deliberate: the card must not name the 6-1 fault. The hint is the place where the game says it.

#### Job 6-2 "Sensor Buffer": one card

New: sources that cannot give current; the non-inverting stage; the follower (buffer).

**Card `c6.noninv`: "Into the plus input"**

Step 1, pic `source_r`: "Some sources cannot give current"
- Picture: a sensor drawn as a cell with a large resistor inside a dashed outline; a stage drawing current through it; a big amber bracket across
  the inside resistor, a small one at the terminals.
- Text: "Some sensors are a voltage behind a very large resistance. Draw current from one and most of its voltage is lost inside it, as with the
  tired battery of chapter one. A stage that draws current through its input resistor cannot read such a sensor."

Step 2, pic `noninv`: "A stage that takes no current"
- Picture: the signal into the + input; Rf from output to −, Rg from − to GND.
- Demo: a demo sensor of 0.36 V behind 360 kΩ; the player picks a follower (output tied to −), Rf 36 kΩ / Rg 16 kΩ, or Rf 75 kΩ / Rg 16 kΩ.
  Readouts: the sensor's terminal voltage and the output. Engine: `solveOp` of `tl072` on ±11 V.
- Text: "Feed the signal into the + input, which takes almost no current, and put the feedback divider on the − input. Feedback makes − follow +, so
  the output has to be the input times the divider's ratio, and upright. The sensor gives no current, so none of its voltage is lost inside it. Leave
  Rf out and tie the output to −, and the gain is one: a follower, also called a buffer."
- Formula: `gain = 1 + Rf / Rg`
- Expect 0.36, 1.17, 2.05 V.

Terms introduced: high-resistance source, non-inverting amplifier, Rg, follower, buffer, upright.

Terms the job's texts use: pH meter, probe, 100 kΩ, cannot drive any current, twice the probe's voltage, inverting stage, + input takes almost
none, non-inverting, gain = 1 + Rf / Rg. All covered.

#### Job 6-3 "Studio Preamp": two cards

New: decibels; gain against frequency and the Bode plot; bandwidth; gain-bandwidth product.

**Card `c6.db`: "Decibels and the frequency sweep"**

Step 1, pic `db`: "Gain in decibels"
- Picture: a ladder of gold rungs: ×1 at 0 dB, ×10 at 20 dB, ×100 at 40 dB, ×1000 at 60 dB, and one rung below, ×0.71 at −3 dB.
- Text: "Gains are often given in decibels (dB). Every ten times more voltage gain adds 20 dB, so ten times is 20 dB and a hundred times 40 dB. Two
  stages in a row multiply their gains, which means their decibels add."

Step 2, pic `bode`: "Gain against frequency"
- Picture: a Bode plot: x log frequency from 10 Hz to 1 MHz (paper), y gain in dB (gold); flat, then a bend marked "3 dB down", then a straight
  fall of 20 dB for every ten times the frequency.
- Text: "Sweep a sine through a stage from low to high frequency and plot its gain: a Bode plot. The gain stays flat, then falls. Where it is 3 dB
  down, about seven tenths of the flat gain, is the corner, and the flat range up to it is the bandwidth. Treble lives at the high end: a corner too
  low makes music sound dull."
- Formula: `gain in dB = 20 × log10(gain)`

**Card `c6.gbw`: "Gain costs bandwidth"**

Step 1, pic `gbw`: "More gain, less bandwidth"
- Demo: the `lm358` model as an inverting stage on ±11 V, Rin 3.6 kΩ, the player picks Rf: 16, 75 or 160 kΩ. Plot: the three Bode curves (AC
  analysis). Readouts: flat gain, corner frequency. Engine: the AC analysis 6-3's bench uses.
- Text: "An op-amp's own gain falls at high frequency, and a stage with feedback gets a bandwidth that shrinks as its gain grows: the gain times the
  bandwidth stays about the same, the op-amp's gain-bandwidth product, GBW. Ask a stage for more gain and its corner moves down: {g1} times reaches
  {f1} kHz, {g3} times only {f3} kHz."

Step 2, pic `noise_gain`: "What the op-amp sees"
- Picture: the inverting stage with its feedback divider (Rf and Rin) bracketed as the op-amp sees it from its output.
- Text: "For the bandwidth, the op-amp counts its feedback divider from the output, which is one more than Rf over Rin. A stage with a gain of
  {g3} times is {ng} times as far as the op-amp is concerned."
- Formula: `bandwidth ≈ GBW / (1 + Rf / Rin)`
- Expect corners about 129, 32, 15 kHz.

Terms introduced: decibel (dB), Bode plot, sweep, corner, 3 dB down, bandwidth, treble, gain-bandwidth product, GBW.

Terms the job's texts use: 40 dB of gain (x100), flat from 20 Hz to 20 kHz, two op-amps in one chip, treble, sweeps, gain x bandwidth, GBW,
stage, bandwidth = GBW / (1 + Rf / Rin). All covered.

#### Job 6-4 "Big Swing": one card

New: slew rate; the steepest slope of a sine; full-power bandwidth. The demo uses the LM358, not the part on the 6-4 bench.

**Card `c6.slew`: "How fast the output can move"**

Step 1, pic `slew`: "A speed limit in volts per microsecond"
- Picture: a large dashed sine (wanted); the output following it at low frequency, and at high frequency drawing straight ramps between the peaks:
  a smaller triangle.
- Text: "An op-amp's output cannot move faster than a certain rate, its slew rate, in volts per microsecond. A big sine at a high frequency asks for
  steep slopes; past the limit the output can only ramp in straight lines, and the sine turns into a smaller triangle."

Step 2, pic `slew_demo`: "Too big and too fast"
- Demo: `lm358` on ±11 V as a non-inverting stage of gain 3.25 (36 kΩ / 16 kΩ), a 1.1 V peak sine in; the player picks 1.6, 16 or 36 kHz. Plot:
  output against time. Readouts: the slope the sine asks for and the op-amp's slew rate. Engine: `runTran`; slew rate from the model.
- Text: "The steepest part of a sine is where it crosses zero, and it gets steeper with both its frequency and its size. Here {vp} V peak asks for
  {s1} V/µs at {f1} kHz but {s3} V/µs at {f3} kHz; this op-amp manages {sr} V/µs, so the faster sine comes out a triangle."
- Formula: `steepest slope = 2 × π × f × Vpeak`
- Expect 3.6 V peak: 0.036 and 0.81 V/µs against about 0.3.

Terms introduced: slew rate, volts per microsecond, microsecond, ramp, triangle, steepest slope.

Terms the job's texts use: ultrasonic cleaner, piezo, 20 V peak to peak at 50 kHz, gain of 5, small triangle instead of a big sine, slew rate,
volts per microsecond, a big sine at a high frequency needs a fast one, pinout (debrief). All covered; "pinout" is in the level's comment, not a
player text I found.

#### Job 6-5 "Thermostat": two cards

New: the NTC thermistor; the comparator and its open-collector output; noise and chatter; positive feedback and hysteresis.

**Card `c6.ntc`: "A thermistor turns heat into resistance"**

Step 1, pic `ntc_curve`: "Warmer, less resistance"
- Plot: resistance (kΩ, brass) against temperature (0 to 100 °C, paper), from the `ntc-10k` model (B 3950); marks at 0, 25 and 80 °C.
- Text: "An NTC thermistor is a resistor whose resistance falls as it warms: this one is {r0} kΩ at 0 °C, {r25} kΩ at 25 °C and {r80} kΩ at 80 °C.
  The fall is not a straight line: steep when cold, gentler when hot."
- Expect 33.6, 10.0, 1.27 kΩ.

Step 2, pic `ntc_divider`: "In a divider it gives a voltage"
- Picture: the thermistor on top from the rail, a fixed resistor below, OUT between them; a thermometer beside; as it warms, OUT's amber bar rises.
- Text: "Put it in a divider with a fixed resistor and the temperature becomes a voltage: as the thermistor warms its resistance falls, it takes a
  smaller share of the push, and the voltage on the fixed resistor rises."

**Card `c6.comparator`: "A comparator and two switch points"**

Step 1, pic `comparator`: "Which input is higher"
- Picture: the triangle symbol; inside the output, a transistor drawn to GND (open collector); outside, a pull-up resistor from the rail to the
  output.
- Text: "A comparator is like an op-amp without feedback, made to switch: its output goes high when + is above − and low when it is below. Many have
  an open-collector output: a transistor inside can pull the output low, but nothing inside pulls it high, so a pull-up resistor outside does that."

Step 2, pic `chatter`: "Noise makes it chatter"
- Demo: the `lm393` model on a 3.6 V rail with a 16 kΩ pull-up; the − input a slow ramp with seeded noise on it crossing a fixed reference on +;
  the player picks a resistor from the output to the + input: none, 750 kΩ or 160 kΩ. Plot: input, reference, output against time. Readout: number
  of output switches. Engine: `runTran`, noise as the bench's `HeatDef` noise (seeded).
- Text: "Feed it a slow, noisy signal and near the switch point the noise carries the input back and forth across the reference, and the output
  chatters on and off. A resistor from the output back to the + input moves the reference a little whenever the output flips, so once it has
  switched, the input has to come back further before it switches again."

Step 3, pic `hysteresis`: "Two switch points"
- Picture: output against input as a loop: high until the input rises past an upper point, then low until it falls below a lower point; the gap
  shaded.
- Text: "That is positive feedback: the output helps itself along instead of correcting itself. That gives two switch points, one for rising and one for
  falling, and the gap between them is called hysteresis. Make the gap wider than the noise and every crossing gives one clean switch."
- Formula: `gap ≈ Vrail × R+ / (R+ + Rf)   (R+: the resistance feeding the + input)`

Terms introduced: NTC, thermistor, comparator, open collector, pull-up (again), noise, chatter, switch point, positive feedback, hysteresis.

Terms the job's texts use: incubator, heat below 47 C, stop above 53 C, heater relay chatters, probe, noise, comparator, flips, resistor from OUT back
to the + input, two switch points, NTC, divider. All covered.

#### Job 6-6 "Ramp": one card

New: the integrator; square to triangle; DC offset that adds up; why something must limit the DC gain.

**Card `c6.integrator`: "An integrator adds up its input"**

Step 1, pic `integrator`: "A capacitor in the feedback"
- Picture: the inverting stage with a capacitor where Rf would be; two small plots: a steady input under a steadily falling output; a square input
  under a triangle output.
- Text: "Put a capacitor where the feedback resistor would be. The input current through Rin cannot enter the op-amp, so it charges the capacitor,
  and a steady input makes the output ramp steadily: the output adds up the input over time. A square wave in gives a triangle out, a ramp down while
  the input is high and a ramp up while it is low."

Step 2, pic `drift`: "A little DC adds up for ever"
- Demo: `tl072` on ±11 V, Rin 16 kΩ, C 33 nF, a square of ±0.6 V at 400 Hz with a DC offset the player picks: 0, 12 or 36 mV. Plot: output over
  200 ms. Engine: `runTran`.
- Text: "The same adding-up applies to any steady part of the input. A square wave with a few millivolts of DC on it ramps a little further one way
  each cycle than the other, and the output walks off until it hits its limit, where the triangle is cut flat. With nothing across the capacitor,
  nothing limits how far a steady input can push the output."
- Formula: `ramp rate = Vin / (Rin × C)`
- Expect 36 mV offset: 68 V/s, at the limit after about 0.14 s; 12 mV: 23 V/s, about 4.6 V off centre by the end of the window; 0 mV: centred.

Terms introduced: integrator, ramp, square wave, triangle, DC, offset, walks off, limit (again).

Terms the job's texts use: function generator, triangle, integrating, square wave, sits at -10.5 V flattened, ±1 V at 1 kHz, 50 mV of DC, adds up
for ever, resistor across the capacitor, DC gain. "DC gain" is not taught: add to step 2 text "...nothing limits how far a steady input can push
the output: its gain for DC has no limit." "DC" itself is taught here, though it appears earlier as "steady" in `c5.bias`; add "(DC, direct
current)" to `c5.bias` step 2's "steady voltage".

#### Job 6-7 "Exam: Summing Amp": no card

Nothing new to teach: the virtual ground (`c6.feedback`), currents adding at a node (`c1.node`) and the output limit (`c6.opamp`) are all the exam
needs. Summing three inputs is the transfer the exam tests; a card would hand it the formula. Terms the brief uses (op-amp, − input, Rf, OUT,
textbook parts) are covered.

---

## 4. Cards per chapter, and jobs with none

| chapter | cards | jobs with none |
|---|---|---|
| 1 First Light | 9 (`c1.loop`, `c1.ohm`, `c1.led`, `c1.row`, `c1.tired`, `c1.share`, `c1.power`, `c1.inside`, `c1.node`) | none |
| 2 Divide & Measure | 6 (`c2.divider`, `c2.loading`, `c2.length`, `c2.bridge`, `c2.thevenin`, `c2.gradient`) | none |
| 3 Charge | 8 (`c3.cap`, `c3.rc`, `c3.probe`, `c3.logic`, `c3.filter`, `c3.coil`, `c3.bank`, `c3.energy`) | none |
| 4 Mains & Rectifiers | 6 (`c4.ac`, `c4.diode`, `c4.ripple`, `c4.zener`, `c4.regheat`, `c4.adj`) | 4-5 (nothing new after `c4.zener`) |
| 5 Switches & Gain | 8 (`c5.bjt`, `c5.flyback`, `c5.mosfet`, `c5.logic`, `c5.dtl`, `c5.bias`, `c5.gain`, `c5.gm`) | none |
| 6 Op-Amp Alley | 9 (`c6.opamp`, `c6.feedback`, `c6.noninv`, `c6.db`, `c6.gbw`, `c6.slew`, `c6.ntc`, `c6.comparator`, `c6.integrator`) | 6-7 (summing is the exam's transfer) |

46 cards, 129 steps. A card the player has seen is shown again only on request (a "concepts" button on the ticket), never forced twice; the first
time it opens before the job's own work, as R-3 does before its safety card (for 4-1: after the safety card, which is about the bench, not the
physics).

---

## 5. Terms before cards: the table for a test

Model: GRID's `src/terms-before-cards.test.ts`. Scope: every player-facing string of a job (`ticket.<id>.*`, `coach.<id>.*`, spec names, selector
labels) in play order 1-1 .. 6-7. A term may appear in the job its card opens before, and in every later job. Chapter blurbs are teasers and are
exempt. Instrument and UI words (bench, shoebox, coin tin, pad, scope, DMM, meter, amber band, thermal camera, condition dial) are exempt. Part
numbers (LM317, 2N2222A) are names, exempt.

```ts
export const TERMS: [RegExp, string][] = [
  [/\bcurrent\b|\bmilliamps?\b|\bmA\b|\bamps?\b/i, 'c1.loop'],
  [/\bvolts?\b|\bvoltage\b|\bGND\b|\bground\b/, 'c1.loop'],
  [/\bresistance\b|\bohms?\b|\bkilohms?\b|Ω|Ohm's law/i, 'c1.ohm'],
  [/\bLEDs?\b|\banode\b|\bcathode\b/, 'c1.led'],
  [/\bin series\b|\bin parallel\b|\bin a row\b|\bside by side\b/i, 'c1.row'],
  [/\btired\b|\bfresh\b/i, 'c1.tired'],
  [/\bwatts?\b|\bpower\b(?! switch)|\brating\b|\brated\b|\bdissipat/i, 'c1.power'],
  [/\bEMF\b|\binternal resistance\b|\binside resistance\b|\bopen-circuit\b|\bterminal voltage\b|\bload\b/i, 'c1.inside'],
  [/\bnode\b|\bcharging\b|\bdischarging\b|\bKirchhoff\b/i, 'c1.node'],
  [/\bdivider\b/i, 'c2.divider'],
  [/\bper metre\b|\bshorted?\b/i, 'c2.length'],
  [/\bbridge\b|\bgalvanometer\b|\bjockey\b|\bslide wire\b|\bbalance\b|\bnull\b/i, 'c2.bridge'],
  [/\bshort-circuit\b|\btwo terminals\b/i, 'c2.thevenin'],
  [/\bgradient\b|\brheostat\b/i, 'c2.gradient'],
  [/\bcapacitors?\b|\bcapacitance\b|\bmicrofarads?\b|\bnanofarads?\b|µF|\bnF\b|\belectrolytic\b|\bcoulombs?\b/i, 'c3.cap'],
  [/\btime constant\b|R times C|R x C/i, 'c3.rc'],
  [/\bscope probe\b|\bprobe is part\b|\bmegohms?\b|MΩ/i, 'c3.probe'],
  [/\blogic\b|\bthreshold\b|\bpull-up\b|\brail\b|\bbounce/i, 'c3.logic'],
  [/\blow-pass\b|\bfilter\b/i, 'c3.filter'],
  [/\brelay\b|\binductance\b|\bmillihenry\b|\bhenr(y|ies)\b|\bcoil\b|\bmH\b/i, 'c3.coil'],
  [/\bcharge is conserved\b|\benergy lost\b|\benergy stored\b/i, 'c3.energy'],
  [/\brms\b|\btransformer\b|\bwinding\b|\bmains\b|\bHz\b|\bhertz\b|\bkHz\b/i, 'c4.ac'],
  [/\bdiodes?\b|\brectifier\b/i, 'c4.diode'],
  [/\bripple\b|\bsmoothing\b|\breservoir\b/i, 'c4.ripple'],
  [/\bZener\b|\bregulat|\bworst case\b/i, 'c4.zener'],
  [/\bheatsink\b|\bdatasheet\b|\bdata sheet\b|\bdegrees per watt\b|\btheta\b|\bjunction\b/i, 'c4.regheat'],
  [/\bfeedback\b|\bADJ\b|\bminimum load\b/i, 'c4.adj'],
  [/\btransistor\b|\bbase\b|\bcollector\b|\bemitter\b|\bsaturat|\bgain\b|\bmicrocontroller\b/i, 'c5.bjt'],
  [/\bflyback\b|\bswitched off\b/i, 'c5.flyback'],
  [/\bMOSFET\b|\bFET\b|\bgate\b|\bon-resistance\b|\bfloat/i, 'c5.mosfet'],
  [/\bNAND\b|\bAND\b|\bfan-out\b|\bsinking\b|\blogic (low|high)\b/, 'c5.logic'],
  [/\bbias\b|\bcoupling\b|\bDC\b/, 'c5.bias'],
  [/\bcommon-emitter\b|\bdistortion\b|\binput resistance\b/i, 'c5.gain'],
  [/\bbeta\b|\bVCE\b|\bVBE\b|\bgm\b/, 'c5.gm'],
  [/\bop-amps?\b|\brails\b.*\bswing\b/i, 'c6.opamp'],
  [/\bpreamp\b|\binverting\b|\bvirtual ground\b/i, 'c6.feedback'],
  [/\bnon-inverting\b|\bbuffer\b|\bfollower\b/i, 'c6.noninv'],
  [/\bdB\b|\bdecibels?\b|\bbandwidth\b|\bBode\b|\bGBW\b|\btreble\b/, 'c6.db'],
  [/\bslew\b/i, 'c6.slew'],
  [/\bNTC\b|\bthermistor\b/, 'c6.ntc'],
  [/\bcomparator\b|\bhysteresis\b|\bchatter/i, 'c6.comparator'],
  [/\bintegrat/i, 'c6.integrator'],
];
```

Known hits this table finds in today's texts, each with the fix (section 7 lists them with lines): "in series" in the 1-1 nudge; "dissipated" in
coach 1-3.s5 (fixed by adding "dissipates" to `c1.power`). "Microcontroller" (5-1 brief) is on `c5.bjt` step 3; "feedback" in the 6-1 hint is fine
after `c4.adj`; "gain" first appears in the 5-1 hint ("forced gain"), so it maps to `c5.bjt`, not `c5.gain`. Words that look like hits but are not:
"power switch" (coach 1-1.s3, excluded by the regex), "probe" as a verb (1-5 and 2-4 briefs: "build and probe"; only "scope probe" maps to
`c3.probe`), and `rLoad` and similar variable names (scan values, not keys).

---

## 6. Demo values

Every demo value on these cards, for the clash test (`clash()` in `primer.test.ts` compares numbers regardless of unit, so 3 V would clash with a
3 Ω job resistor). Extend `jobValues()` to all jobs 1-1 .. 6-7: ref and fault part values, fixed part values, supplies, mains, test loads, hidden
learner values, the exam answers, the spec limits.

Voltages: 1.2, 2.4, 3.6, 4.8, 4.4, 9.6, 14.4, 18 (rms), 36 (rms and charged), 0.6, 1.8, 0.2 (logic low), 0.36 (sensor), 1.1, 1.60 to 2.20 (LED
slider). Resistors: 1.2, 1.6, 2.4, 3.9, 9.1, 16, 62, 91, 130, 160, 320, 360, 620, 750, 910, 1500, 1600, 3600, 6200, 7500, 16k, 36k, 75k, 91k, 160k,
360k, 750k, 3.6M (ohms); 0.36 (inside), 0.9/1.8/3.6 (wire). Capacitors: 0.68, 3.3, 6.8, 33, 68, 330, 470, 2200 µF; 33 nF. Coil: 33 mH.
Currents: 0.36 mA (source and resting), 1.6, 3.6 mA (resting), 9.1, 16, 60 mA (loads), 37.5, 75 mA. Frequencies: 400 Hz, 1.6, 16, 36 kHz. Gains: 100,
200, 300 (the current gain spread is the transistor's datasheet range, the same as 5-4's conditions; it is a property of the part, not an answer).
Thermal: 25, 30 °C air; 60, 30, 12 °C/W. Lengths: 63.7, 69.8, 63.4 cm.

Values I checked against every 1-6 job and kept away from: 9, 12, 10, 5, 6, 4, 3, 2, 8.4, 1.5, 4.5, 7.5, 13, 17, 24, 15, 110, 100, 230, 50 Hz
(except where a card shows the level's own mains), the 1-1 bin (100, 220, 470, 1000), 150, 180, 200, 240, 300, 390, 680, 1100, 1136.7, 3k, 33,
22, 27, 47, 51, 56k, 4.7, 4.7k, 10k, 82k, 565k, 470k, 1000 µF, 680 µF, 100 µF, 22 µF, 330 nF, 22 nF, 100 mH, 40 and 60 mA, 30 mA, 100 mA, 200 mA,
0.3 A, 1 kHz, 50 kHz, the gain 47, the gain 10 (6-3's per-stage gain), the gain 2 (6-2), 40.0 cm, 75.0 and 67.5 cm.

Two values sit close to a job's and are kept on purpose: the LED curve and the 1N4733A and 1N4007 curves are the parts' own, as R-2's laser curve is;
the 50 Hz on `c4.ac` and `c4.ripple` is the level's mains, read from the level, as `cardR3` does.

---

## 7. What the levels' own texts get wrong or say too early

| where | what | fix |
|---|---|---|
| `src/locales/en.ts:42` (1-1 brief) | "an LED has no resistance of its own, so you must add some" is wrong (the model has 9.9 Ω of series resistance) and plants the misconception that the LED behaves like a wire. The point is that its voltage hardly moves, so nothing in it limits the current | "{mentor} says: an LED does not limit its own current, so you must add a resistor that does." |
| `src/locales/en.ts:44` (1-1 nudge) | "in series" one card early | "The LED needs something in the loop with it to limit its current." |
| `src/locales/en.ts:77` (coach 1-3.s5) | "dissipated" was not on a card | now on `c1.power` step 1 ("it dissipates it"); no change to the coach line needed |
| `src/locales/ch3.en.ts:16` (3-1 nudge) | the first-tier hint gives the reference answer, "10 kilohm and 100 microfarad" | drop the example: "For one second you need R x C = 1 s. Then remember the scope probe is part of the circuit too." |
| `src/locales/ch3.en.ts:33` (3-2 equation) | gives the reference answer, "47 kilohm x 330 nanofarad" | keep the 8 to 25 ms range, drop the example |
| `src/locales/ch4.en.ts:38` (4-1 equation) | "C of roughly 1000 microfarad" is the reference capacitor | stop at "so it sags I / (2 f C)"; let the player solve for C |
| `src/locales/ch4.en.ts:92` (4-4 equation) | "is about 390 ohm" is the reference R2 | stop at the formula |
| `src/locales/ch5.en.ts:7` (5-1 brief) | "the transistor lets a hundred times more through the fan" invites a base current of a hundredth of the load, which leaves the transistor half on and hot (the level's own 8.2 kΩ fail). As a switch the base gets about a tenth | "...the pin gives a small base current and the transistor lets up to a hundred times more through the fan. As a switch, give it more than it needs." |
| `src/locales/ch5.en.ts:17` (5-1 equation) | "With a forced gain of {beta} the base needs 20 mA, but the pin may only give 20 mA ... so use a part whose actual gain is higher and push less" contradicts itself: it says the base needs exactly what the pin may give, then tells the player to push less | "A forced gain of {beta} asks the base for {ib} A, and the pin may give at most 20 mA through its {rpin} ohm. Rb = ({vpin} - {vbe} V) / Ib - {rpin} ohm." (programmer computes ib) |
| `src/locales/ch6.en.ts:7` (6-1 brief) | "stuck at one rail": the output sits at its swing limit, 1.5 V short of the rail | "stuck near one rail" |
| `src/locales/ch6.en.ts:79` (6-6 brief) | "it sits down at the -10.5 V rail": the rails are ±12 V; −10.5 V is the output's limit, not a rail | "it sits down at -10.5 V, as low as the output can go, flattened." |
| chapter blurbs `en.ts:206`, `ch4.en.ts:4` | "bridge", "Zener", "LM317" before their cards | exempt as teasers; keep them as names, not explanations |

Hints of the equation tier compute the answer from probes by design (1-1, 1-3, 2-1 and others); that is the last tier and the player chose it. The
nudge tier should never carry the answer; 3-1 is the one that does.

---

## 8. Misconceptions each chapter's cards head off

Chapter 1
- Current is used up by the parts it passes through (`loop` step 1: as much comes back as left).
- A battery gives a fixed current (`ohm_law`: the resistor sets it; `sag`: the battery's voltage moves too).
- More voltage across an LED means proportionally more light (`led_way`, `led_curve`: the current sets brightness, the voltage hardly moves).
- The LED is a kind of resistor (the 1-1 brief's own line; `led_curve` shows it is not).
- In parallel, parts share one current (`parallel`: each branch takes its own, the battery gives the sum).
- A bigger resistor always gets hotter (`watts`, `rating`: power depends on the current too; at a fixed voltage, a smaller resistor heats more).
- A battery's voltage is a constant (`emf`, `sag`).
- The biggest load gets the most power (`max_power`: the most power is at a match).
- Ground is where current goes and disappears (`push`: GND is a reference point, current returns to the battery).

Chapter 2
- A divider's output does not care what is attached (`loaded_divider`).
- Bigger divider resistors are always better (`divider_ratio`, `loaded_divider`: less waste, more sag; a trade).
- A bridge measures with the meter's reading (`null`, `ratio`: it measures at zero, so the meter's accuracy drops out).
- Matching a box's open-circuit voltage makes a copy (`copy`).
- A meter on a battery always reads its EMF (`pot_balance`: only with no current).

Chapter 3
- A capacitor passes steady current (`plates`: charge cannot cross the gap).
- An RC curve is a straight line that gets full at time RC (`rc_curve`, `tau`: 63 %, nearly full after five).
- Measuring changes nothing (`probe`, `probe_load`).
- A debounce filter only needs to be slow (`debounce`: too slow misses the time window).
- A coil's current jumps to its final value (`rl_rise`).
- Charge sharing between capacitors conserves energy (`share_charge`).
- Capacitors combine like resistors (`cap_rules`: the other way round).

Chapter 4
- Mains "12 V" means it peaks at 12 V (`rms`).
- A capacitor's rating only has to clear the working voltage (`rating_margin`: the no-load peak at high mains).
- A diode drops nothing (`diode_iv`, `diode_bridge`: two drops in a bridge).
- A Zener holds its voltage whatever happens (`zener_feed`: it needs current to hold, and heats with too much).
- A regulator's heat depends on its output voltage (`linreg`: on the drop times the current).
- A heatsink cools the chip to the air's temperature (`theta`: each watt still costs degrees).

Chapter 5
- A transistor's current gain sets the base current for a switch (`saturation`, `base_resistor`: drive it to saturation, about a tenth).
- A transistor half on is safe (`saturation`: it drops volts and heats).
- A MOSFET is on at its threshold (`fet_curve`: only well above it).
- A floating input reads as low (`fet_range`).
- A logic low is 0 V (`levels_fanout`, `diode_and`).
- Gain comes from the transistor alone (`re_gain`: the emitter resistor sets it once it is there).
- Coupling capacitors are optional (`coupling`: they protect the bias).

Chapter 6
- An op-amp amplifies by its gain in any circuit (`open_loop`: without feedback it sits at a limit).
- The − input is connected to ground in an inverting stage (`neg_fb`: it is held there by feedback, a virtual ground).
- The output can reach the rails (`opamp`, `open_loop`).
- Gain is free at any frequency (`gbw`).
- A distorted output at high frequency is clipping (`slew`: it is a speed limit, the output turns into a triangle).
- One comparator switch point is enough (`chatter`, `hysteresis`).
- An integrator only integrates the signal you meant (`drift`: it adds up every millivolt of DC).

---

## 9. For the programmer

- Generalise `primerOf` to return the cards of any job: `primers(defs, ticketId) -> Primer[]` (zero to three cards), keeping `primer(…)` for R-1 ..
  R-3. The test "null for every ticket that is not a repair" becomes "an empty list for 4-5 and 6-7; one to three cards for every other job 1-1 ..
  6-7".
- Build chapter 1 first with the expected values above as test oracles (closed forms: Ohm's law, the LED model's V = N Vt ln(I / Is) + I Rs, the
  thermal law, KCL), then run the full rule set of `primer.test.ts` over the new cards plus the terms table of section 5.
- Picture ids are unique; draw them procedurally in the chapter 9 card view's style. A card opens before the job's work, after any safety card. The
  ticket keeps a "concepts" button that reopens the job's cards.
- Text keys: `primer.<card id>.title`, `primer.<pic>.title`, `primer.<pic>.text`, `primer.<pic>.formula`, plot axes `primer.axis.*`, marks
  `primer.mark.*`, in a new `src/locales/primers.en.ts` spread into `en.ts`.

---

## 10. As built (engine, 11-30): where the solver replaced the hand values

Code and contract: `docs/API-PRIMERS.md`. 46 cards, 115 steps (some of the steps above were merged), 39 demos. The engine wins; the clash test (every demo value against every value of the same chapter's jobs and the
answers of all jobs) moved many values. Where a value below differs from the text above, the value below is the built one.

- Section 7 level text fixes: all done (1-1 brief and nudge, 3-1, 3-2, 4-1, 4-4 hints, 5-1 brief and formula hint, 6-1, 6-6), plus the player wiki's 1-1 line. Test: `src/engine/level-text-fixes.test.ts`.
- Chapter 6 (game lead's decision: harder diagnoses): the last sentence of `c6.integrator` step 2 and the feedback demo and sentence of `c6.comparator` step 2 are dropped; the chatter demo varies the noise instead.
- Test table (section 5): "junction" counts for `c4.regheat` only as "junction temperature / limit" or Tj (it is also a point of the 2-2 bridge); "chatter" is taught by `c3.logic` (3-2 uses it for a bouncing contact); job titles are names and are not scanned; variable names in `{braces}` are not words.
- Chapter 1: series 11.1 mA (hand 11.2); tired 4.04 to 3.52 mA, 12.8 % and 11.1 to 7.86 mA, 29.5 %; sag loads 9.1, 3.9, 2.4, 1.6, 1.2 Ω.
- Chapter 2: divider 9.1 k over 3.9 k (1.44 V, 0.369 mA) and ten times bigger 91 k / 39 k; small bottom resistor 3.9 k (parallel pair 3.52 k); demo wire 6.2 Ω at 30, 60, 90 cm; black box 3.9 k / 9.1 k (Vopen 3.36 V, Rth 3.64 k); null still at 63.7 cm (jockey grid 0.5 cm); pot: rheostat 2.7 Ω, 3.9 Ω across the cell, gradient 0.0184 V/cm, balances 64.8 and 59.4 cm.
- Chapter 3: fill 39, 62, 430 µF (4.62 and 0.419 V at 0.5 s); probe pair 3.9 MΩ, OUT 2.40 to 2.01 V; debounce redesigned: with 0.68 µF the 16 k pull-up refills the capacitor so slowly that OUT crossed once for every R, so the card uses 6.8 nF with R 1.6 k, 39 k, 160 k (9, 5 and 1 crossings, tau 0.011, 0.265, 1.09 ms) on a 4.2 V rail; coil 39 mH (tau 0.244, 0.122, 0.081 ms); bank 2.7 µF (10.3 V and 4.09 V); sharing 2.7 µF at 36 V through 2.7, 16, 160 Ω (10.2 V, 1.75 to 0.50 mJ, 1.25 mJ heat).
- Chapter 4: 1N4007 0.63 V at 10 mA, 0.89 V at 1 A; Zener card title "A diode that holds a voltage"; ripple about 20 % under I / (2 f C), reservoirs 680, 820, 2700 µF; adjustable regulator 2.54, 3.92, 6.94 V; heatsink path 14 °C/W.
- Chapter 5: saturation 0.148 V; collector resistor 2.7 k (gain 15.6 and 4.25; nothing under the emitter 164, 26 % distortion); one-resistor bias 2.05, 3.85, 5.25 mA (third saturated), divider spread about 5 %; diode AND low 0.78 V on a 3.9 V rail; gm 3 % above I / 25.85 mV; flyback: 39 mH with a 120 pF stray capacitance (assumed) peaks at 1620 V without the diode, 15.2 V with it.
- Chapter 6: rails +/-14 V in the open-loop demo (output stops 1.57 V short); inverting gains 2.25, 4.69, 22.5; follower and non-inverting 0.36, 1.17, 2.05 V; gbw Rin 3.9 k (gains 4.1, 19.2, 41; corners 137, 34.6, 16.6 kHz); NTC marks at 0, 40, 80 degrees (33.6, 5.33, 1.27 k); slew input 1.2 V peak (0.039, 0.39, 0.88 V/us against 0.3); integrator offsets 0, 14, 36 mV (68.2 V/s at 36 mV).

Naledi Dlamini, Educator
