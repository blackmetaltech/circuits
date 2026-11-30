# Look audit, sweep 1 (11-30)

Sigrid Halvorsen, art director. Source: `docs/look2/audit-1129/sweep1/` (8 contact sheets, 1920x1080 full shots).
Reference: `wires/rope-4-1.jpg`. The manager called it about a 7. I score it a 6: the board is framed and the cables are honest, but the scope top is cropped, the meter sits off the right edge and the bin labels are shouting. Every score below is on that scale.

**Verdict: no job reaches 7. Mean 5.1. It is one handsome bench photographed 34 times from the same tripod. Every chapter job shares the same box, the same empty perfboard, the same card and the same cropped instruments. Seven result cards are broken outright.**

Full shots I opened: every chapter 1 result (1-1..1-5, 0-0), 1-1-open, 2-3-mid, 2-4-result, 3-1-result, 3-2-result, 4-2-result, 4-3-mid, 5-1-result, 5-3-result, 6-4-result, R-1-mid, R-3-mid, testbed-torch-mid, title. Everything else I judged from the sheet tiles.
What I did not do: run the game, measure text with a tool (pixel sizes are read off the 1920x1080 shots, about ±2 px), or check orbit, resize or other resolutions.

## 1. Per job

"rnc" means result not captured: the result shot shows no real pass (known shot-hook gap). I scored what is shown.

| Job | Score | Biggest fault → the one change |
|---|---|---|
| 1-1 Torch | 6 | Circuit is a 200x80 px cluster in the top-left corner of an empty board, and the bin LED is twice the size of the board LED → frame the camera on the placed parts and put bin parts at true scale. |
| 1-2 Tail-light | 6 | Result card runs to y 835 and covers the parts bin (x 40-470) → cap the result card at 450 px tall and keep it off the bin. |
| 1-3 Hot Resistor | 5.5 | Card text is cut off mid-sentence ("a $2.00 tip from Mr.", y 615), and the probe hides the IN/OUT/GND strips → let the card size to its text, and route the probe clear of the labels. |
| 1-4 Tired Battery (rnc) | 4.5 | The failure exists only as red text in the card. The bench is silent, and "OLD" is printed on the battery → show the failure on the bench (sagging meter reading, dim load). |
| 1-5 Exam: Two Batteries | 5.5 | 830 px wall of text. The board is fine but small → collapse the problem text behind "Show the working" once marked. |
| 2-1 Sensor Reference | 5.5 | Generic box and an empty board. Nothing says "weather station" → put the customer's device (station head, ADC board) on the mat. |
| 2-2 Cable Fault | 6 | Galvanometer and bridge give it character, but the shot is still the same tripod → put the cable drum or lane on the mat and frame the slide wire. |
| 2-3 Black Box | 5 | ALL-CAPS HUD chip "METER V ---- POWER IS OFF" (x 800-1120, y 935-985) stands in for the meter, which is off-frame → bring the meter into frame and delete the chip. |
| 2-4 Exam: Potentiometer | 5.5 | Result card is 920 px tall (y 22-940). The nice slide wire gets 8 % of the frame → shorter card, closer camera on the wire. |
| 3-1 Flash Timer | 5 | Scope trace stops at x 975 (a quarter of the graticule) at 4.26 V, so the 6.32 V crossing that gets marked is never on screen. The bin caps are 3x board scale → draw the full 10 divisions. |
| 3-2 Debounce | 2.5 | Result card collapsed to 240 px wide with one word per line, about 11 px text running off the bottom of the screen → fix the checklist layout (cause 4). |
| 3-3 Relay Pull-in | 5.5 | Relay is a blank blue block, and the valve/controller is absent → model the relay (coil, contacts) and put the valve on the mat. |
| 3-4 Exam: Capacitor Bank | 5 | Wall-of-text card on a nearly empty board → as 1-5. |
| 4-1 Wall Wart (rnc) | 6 | Two-row toolbar (y 955-1065, full width) covers the bin labels ("1N4148" peeks out under it) → keep the toolbar to one row (cause 8). |
| 4-2 Zener Shunt | 4 | Checklist collapses to an 85 px column (x 95-180, y 330-715) → cause 4. |
| 4-3 Hot Regulator | 4 | Bin heatsinks are 250 px against 90 px on the board, and the "LM7805" labels are cut by the frame edge and the toolbar. The result card also collapses → true-scale bin, and fix cause 4. |
| 4-4 Bench Supply | 4.5 | Checklist column collapse (result) → cause 4. |
| 4-5 Exam: Zener Regulator | 5 | Wall-of-text card and an empty board → as 1-5. |
| 5-1 Fan Driver | 6 | Best chapter shot: a real fan and a driver board make a place. But the fan stand blocks the scope buttons (x 1300-1620, y 0-450) → move the fan to the left mat. |
| 5-2 3.3 V Gate | 5 | The LED strip the customer complains about is nowhere on the bench → put the strip on the mat and light it on pass. |
| 5-3 Gate Builder | 3 | Card shrunk (13 px text) and collapsed to one word per line, plus the "METER V LEADS NOT PLACED" chip → cause 4, delete the chip. |
| 5-4 Synth Preamp | 4 | Column collapse, and the trace fills only the left quarter → causes 4 and 5. |
| 5-5 Exam: CE Amplifier | 5 | Wall of text, generic exam box → as 1-5. |
| 6-1 Mic Preamp | 5.5 | Trace covers only the left quarter. No mic on the bench → full sweep, put a mic on the mat. |
| 6-2 Sensor Buffer | 4 | Column collapse (result) → cause 4. |
| 6-3 Studio Preamp | 5.5 | Short trace. Card overlaps the bin label "220 kΩ" → causes 5 and 3. |
| 6-4 Big Swing | 6 | Clean card, honest cables. The 50 kHz sine shows half a cycle at 5 µs/div (it should show 2.5 cycles) → draw the full 50 µs sweep. |
| 6-5 Thermostat | 5.5 | No heater or thermistor visible. The result is a flat line → put the incubator element on the mat and glow it while the relay is on. |
| 6-6 Ramp | 5.5 | Short trace, and the generator the customer mentions is absent → full sweep, show the function generator. |
| 6-7 Exam: Summing Amp | 5 | Wall of text, two-row inputs on the toolbar → as 1-5. |
| R-1 Cassette Player (rnc) | 6.5 | Real gadget, service tray, closer camera: the right direction. A second card (x 1482-1905, y 435-548) covers the supply output → fold the device state into the ticket. |
| R-2 CD Player (rnc) | 6.5 | The disc glow reads well. Same second card. The scope top is clipped by the lid → one card, and lift the camera 5°. |
| R-3 Television (rnc) | 5.5 | The TV hood and stand hide half the scope (x 1080-1340). The device card covers the supply and meter (x 1482-1905, y 435-815). Chip at y 935-985 → move the scope left of the TV, one card, no chip. |
| Testbed torch | 5.5 | "METER 8.97 V" chip, the probe cable hangs in the air (x 1210-1240, y 590-760), the red lead loops over the "LUMO" lettering. No result card (known) → lay the probe on the board, meter in frame. |
| Testbed dimmer | 5.5 | Same as the torch. The lamp strip it dims is not visible → show the strip. |
| Title | 4 | Older-style flat grey slab 576 px wide, empty from y 470 to 940. The meter floats with no focal gadget. Says "v0.6.0" on the 0.7 branch → narrower drawer over a scene with an opened gadget on the mat, and the correct version. |
| 0-0 Torch warm-up (rnc) | 3 | Debug text on screen: `i(@led-red-5mm#1)`, `Lio: ""`, "Pays . Build cost" → fill the strings or hide the job. |

## 2. Shared causes, ranked by how many jobs each drags down

1. **Same tripod, no focal point (34 bench jobs).** The camera is identical for every chapter job, so the board fills 30 % of the frame and the parts fill 3-10 % (1-1-result: parts at x 880-1100, y 600-680). Squint test: card, scope, empty green board, in that order. The repair is never first.
   Change: aim a per-job camera at the bounding box of the job's placed parts plus the ground and probe points, so the parts cover ≥ 40 % of the board area on screen. Give each chapter job its customer's device on the mat (fan, strip, mic, valve, station) the way 5-1 and R-1..R-3 do. Those are the top scores for exactly this reason.

2. **Instruments cropped; meter off-frame, replaced by a chip (34 bench jobs).** The scope's top bezel is cut at y 0: "1 ms/div" sits at y 0-30 in every shot. The meter shows only as a yellow sliver at x 1720-1920, y 450-1000. Its reading is pushed into an ALL-CAPS HUD chip at x 800-1120, y 935-985 (2-3-mid, 5-3-result, R-3-mid, testbed-*-mid).
   Change: lower the camera or pull it back until the scope top edge is at y ≥ 40. Move the meter onto the mat at about x 1450-1800, LCD facing the camera. Delete the meter chip and read the value on the meter's LCD.

3. **Parts bin out of scale; labels shout (about 33 jobs).** Bin parts are 2-3x the scale of the same parts on the board: LED 90 px against 40 px (1-1-result), heatsinks 250 px against 90 px (4-3-mid), 220 µF caps (3-1-result). The labels are white cards with 30-40 px type and are cut by the frame (4-3 "M7805", 5-1 "N2222A", testbed "10 Ω" at y 1040-1080). This is text slapped on 3D.
   Change: true-scale bin contents. Labels become small paper tags with 18-20 px type. Pull the bin up and right so that no tag sits below y 940 or left of x 20.

4. **Checklist layout collapses (7 jobs: 3-2, 4-2, 4-3, 4-4, 5-3, 5-4, 6-2).** When the measured-value string is long ("4.85 V, 13 V, 30 mA test"), the description column is squeezed to 85-120 px and wraps one word per line (4-2-result x 95-180, y 330-715). In 3-2 and 5-3 the whole card also scales down to 240-310 px wide with 11-13 px text and runs off-screen (3-2-result y 190-1080).
   Change: put the measured value on its own line under the condition, never in a side column, or give it a fixed 30 % column with wrap. Never scale the card's font. Overflow scrolls.

5. **Scope trace drawn over a quarter of the screen (7 jobs: 3-1, 3-2, 5-4, 6-1, 6-3, 6-4, 6-6).** The trace ends at about x 975 of a graticule that runs x 875-1245 (3-1-result, 6-4-result). In 3-1 the marked 6.32 V crossing is never on screen. In 6-4, 50 kHz at 5 µs/div shows half a cycle instead of 2.5. This is a dishonest instrument.
   Change: the trace covers all 10 divisions, so the sweep span is 10 × time/div of simulated time.

6. **Result card is a wall of text over the bin (about 18 results, worst 1-2, 1-5, 2-4, 3-4, 4-5, 5-5, 6-7).** Cards reach 830-920 px tall at 22-24 % width and cover the parts bin (x 40-470, y 640-940).
   Change: the result card shows stamp, checks with values, and one pay line, in ≤ 450 px of height. Exam problem text and the working fold behind "Show the working". The card is never over the bin or the board: move the bin to x ≥ 500, or dock the card.

7. **A failed test is invisible on the bench (1-4, 0-0, R-1, R-2, R-3 results).** "Last test failed" is red text in the card, and the bench looks identical to the open shot. Where does the eye go when something fails? Nowhere.
   Change: a failed test shows on the bench: dead or dim LED, smoking part, red "Failed" stamp mirroring "Passed", flat trace, the meter showing the wrong reading.

8. **The toolbar wraps to two rows (4-1, 4-2, 5-3 and every job with extra inputs).** It becomes full width at y 955-1065 and covers bin tags (4-2-result: "20..." at x 0-60, y 955).
   Change: one row only. Job inputs (mains, load, input A/B, gain) move onto the bench supply's knobs or a small drawer above the toolbar's right end.

9. **ALL-CAPS chrome (all jobs).** "REPAIR TICKET", "VIEWS 1-5", "MAINS", "LOAD", "INPUT A", "THRESHOLD", "TRANSISTOR GAIN", "TESTBED", "SIMULATED MAINS: DO NOT TRY THIS AT HOME", "METER V ...".
   Change: sentence case everywhere ("Repair ticket 1-1", "Views 1-5", "Load"). The "Passed" stamp may stay stamped but in mixed case.

10. **Two cards in repairs (R-1, R-2, R-3).** The device card at x 1482-1905, y 435-815 covers the supply output and the meter.
   Change: fold the device state into the ticket, or show it on the device itself (cassette counter, CD display, TV screen).

11. **Broken or old strings (0-0, 1-3, title).** `i(@led-red-5mm#1)`, `Lio: ""`, "Pays . Build cost" (0-0-result y 115-340). "a $2.00 tip from Mr." truncated (1-3-result y 615). "v0.6.0" on the title.
   Change: fill the strings, stop clipping the last card line, and read the version from the build.

12. **Text under 16 px.** Card secondary lines ("Each failed test takes...", "Why: ...") are about 15 px (1-4-result y 480-610). The collapsed cards in 3-2 and 5-3 are 11-13 px. The scope and supply legends ("1MΩ 16pF", "7" DIGITAL") are 8-10 px. Those legends are diegetic and I let them pass, but the card lines are not.
   Change: card minimum 16 px for every line, 18 px body.

## 3. Means

| Chapter | Jobs | Mean |
|---|---|---|
| 1 | 1-1..1-5 | 5.5 |
| 2 | 2-1..2-4 | 5.5 |
| 3 | 3-1..3-4 | 4.5 |
| 4 | 4-1..4-5 | 4.7 |
| 5 | 5-1..5-5 | 4.6 |
| 6 | 6-1..6-7 | 5.3 |
| Repairs | R-1..R-3 | 6.2 |
| Testbed | torch, dimmer | 5.5 |
| Other | title 4, 0-0 3 | 3.5 |
| **Overall** | 37 entries | **5.1** |

Jobs at ≥ 7: none. Nearest: R-1 and R-2 at 6.5. Causes 1, 2 and 4 alone would lift most chapter jobs by 1 to 1.5 points. Cause 1 is the only one that answers "could this screen be from any other job?", and today the answer is yes for all 31.

Sigrid Halvorsen, Art Director
