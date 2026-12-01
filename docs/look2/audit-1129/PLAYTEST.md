# Hand play, audit 11-29 (layer 0.7)

## Repairs, 11-30 (Ingrid, game lead): real mouse on the desk harness (tester f, 1920x1080, Xvfb, throwaway save, CB_NOSAVE=1)

**R-1 cassette player** (start CB_L2=job CB_L2_TICKET=R-1). Clicked Power on the rail: the counter ran and the card said
"Plays slow: 1922 rpm (80 %)". Clicked Open the case: the cover slid to the front, the door over the cassette hinged up, the
camera stayed. Meter leads: the view went top-down; red on MOT, black on GND: the meter read 2.6 V. The wheel over R1 zoomed the
camera; its tip said "Shift+wheel changes the value". Shift+wheel down then up set R1 to 680 ohm again (a fresh part): the bench
passed by itself, paid $22.75, the card turned green "Plays at speed: 2400 rpm". Close up and hand back: closed and playing. Next
job opened R-2. Passed end to end by mouse.

**R-2 CD player.** Power, Open the case, Wire tool, two clicks from the ground trace to Re's leg: "Reads the disc, 45 mA", the
pickup lens glowed red. The bench refused with "Measure it first" because I had fixed before measuring (the game's rule); meter
on Re's leg and GND, then Test: passed, $25.50. Hand back: the LCD counted "01 1:03". Passed end to end by mouse.

**R-3 television.** Power before the card: refused. The card on the right: 7 steps and the simulation line; "I have read every
step". Open the case (the hood comes off). Clicked One hand, HV probe, then the anode cap: the first try (hole beside the cap)
was refused and dropped the tool (bug R2, fixed and replayed: the click now lands on the anode). HV probe on: tube 25 kV -> 0 V.
Take the tool off; Discharge lead; a click a hole off was refused and the tool stayed in hand; the next click took it: 300 V ->
0 V. The engine then said "Check the capacitor with the meter first"; meter red on +, black on -: 0 V, all five steps ticked,
"Safe to work on". I then tried to take the capacitor out with a right-click and removed a wire instead (the cap's body sits
over its wires); I stopped there. **Not hand played:** the capacitor swap, the 47 uF wrong fix and the run after it. Those are
covered by look2_repairs_flow (same engine calls), not by a mouse.

Not tried: pad, touch, other resolutions, quit and resume mid-repair, the bare wire tool by hand.

## Repairs pass 2, 11-30 (Ingrid, game lead): R-3 start to finish by real mouse (tester f, 1920x1080, Xvfb, CB_NOSAVE=1)

Every step a click, key or wheel through `core/qa/desk.sh f`; stills in repairs/handplay-R-3-*.jpg.

1. Ticket opens on the idea card "How a mains supply stores its charge", 1/3, over the safety card (s1). Rectifier picture
   animates; rail plot 0-323 V from the engine. Next, Next: ripple (68, 120, 470 µF: 12.35, 7.02, 1.80 V), then stored charge
   (470 µF at 314 V, 23.2 J, about 24 h on leakage). "Start the repair" closes it. The safety card is now in view.
2. Space before the card: refused, nothing happens to the set. "I have read every step", Space: the set plays the test card,
   shrunk; card says "Picture fails ... DC rail lowest 217 V, ripple 106 V" (s5).
3. Open the case: the hood comes off, the set turns round; tube bell, yoke, neck board and anode cap face me, the mirror shows
   the picture. Tray labels read 220 µF 250 V / 400 V / 450 V.
4. Meter leads on the capacitor, plugged in: METER 252 V. A reading of the fault as it came (R7).
5. Space (unplug), One hand, HV probe, click on the anode cap: "Tube anode discharged: 0 V"; filter still 247 V, the card
   says stop (s9). Take the tool off, Discharge lead, click the cap, tool off: 0 V, meter 0 V, "Safe to work on" (s10).
6. Hover the cap: "220 MF 400 V: Shift+wheel changes the value, right-click removes it". Right-click: the capacitor and the
   two wires only its legs held are removed; no other wire touched (BUGS R8 fixed). Ctrl+Z puts them back.
7. Wrong fix: Shift+wheel down to 47 µF. Space: "The picture holds, but the DC rail ripples 26.5 V: hum bars" (s16).
   Bars show on the mirror; faint at this size before the mirror material change in this pass.
8. Space off: the card re-arms by itself, "tube still holds 25 kV, and the 47 µF ... 307 V" (s17). Discharge both again.
9. Once, after the tool came off and one Esc, hovering the cap gave no readout and Shift+wheel did nothing (BUGS R13). A
   second Esc brought hover back. Shift+wheel up to 220 µF.
10. Space, Enter: PASSED, paid $43.00, steady test card in the mirror (s23). Test rows: ripple 5.87 V, average 348 V. The
    card says lowest 313 V, ripple 6 V for the same run (BUGS R10: the average does not fit). Ticket text shows "BPLUS" (R11).

Verdict: R-3 can be finished by mouse alone, in order, and the safety holds every time. Three engine text items and one input
glitch logged. Not done: R-1 and R-2 by mouse this pass, pad, touch, other resolutions.

## QA bug hunt 11-30 (Bao Tran, desk slot f, 1920x1080 Xvfb, throwaway save)
- 1-1 from the title (fresh): Jobs, idea cards 3x3 (numbers match the engine: 4.8 V / 750 ohm = 6.4 mA, 360 ohm 13.3 mA, 1.5 kohm 3.2 mA), Skip, Open the case. Fail 1: Test with the burnt LED = "This LED arrived burnt" (good). Fail 2: fresh LED straight on 9 V = "LED burnt: too much current, 604 mA vs 30 mA max", charred LED, glow. Undo restores a fresh LED, power off. Then a wire and Ctrl+Z turned the fresh LED black again: bug Q1 (fixed, test in repair.test.ts, replayed: LED stays pink). Wire end on an LED leg landed two rows low: Q6. Not finished: the 1-1 pass by mouse (resistor in series).
- R-1 (LEVEL=R-1 opened it): Test first: "Measure it first"; Power, meter on MOT/GND 2.6 V, plays slow 80 %; Shift+wheel on the lower resistor three times 1.2 -> 1.8 kohm; Test: PASSED, paid $22.75 (flow pays $22.75), motor 2433 rpm (band 2328-2472), MOT 3.03 V.
- Not hand played: 2-3, 3-2 (shots only), 4-1, 5-3, 6-2, R-2, R-3 this pass (R-2, R-3 by hand 11-30 earlier, above). Pad: look2_pad_flow 18/18, no hand play (desk cannot send pad events).

## Hand play 11-30 evening (playtester, desk slot f, 1920x1080 Xvfb, throwaway save)
Short, partial pass. The harness call round trip was slow (each desk command came back about a minute late), so I did not reach a pass on any job. No SCRIPT ERROR in the game log for 2-3, 3-2 or 4-1.
- 2-3 (Black Box), about 10 minutes, not passed. Clicked Open the case, Power, took the 220 ohm from the bin and clicked a board hole. First click hit a hole that a box wire already runs through: the ticket says "A wire already runs through that hole. A wire only connects at its two ends, so a pin cannot sit on its middle." (clear). A second click placed a 220 ohm resistor. Pressed Test with nothing measured: the card says "Last test failed. Measure the sealed box first: put the meter leads on its BOX pad and the GND pad before you bench it" (good). The long fail text scrolls inside the ticket (scrollbar shown), the "Why:" line is cut at the card bottom until scrolled, which works. Did not get to measure, set 1100 and 33 ohm, or pass. Shot: $CB_QA/f/shots/b7.png.
- Camera notes on 2-3: Shift+wheel over the part zoomed the camera instead of changing the value (the desk harness sends no held Shift on wheel, I sent it by hand with xdotool; the camera zoomed, the value did not change, so I could not set 1100 ohm). After six wheel-ups the parts bin was cut off at the bottom left of the screen and the near case wall filled the lower half of the view, hiding the board front edge: $CB_QA/f/shots/b6.png and $CB_QA/f/shots/b4.png. Zoom needs a limit or the bin should stay reachable.
- 3-2 (Debounce), opened the case only, about 3 minutes, not passed. The ticket card is long when the case is open: it scrolls, last visible line "Case open. The button and the pull-up are" is cut by the card bottom; four checkbox lines fit. The pink lid of the sealed box lies over the right of the bench and cuts the case view at the right edge, the bin (4.7 uF, 1N4148, 220 kohm, 220 nF) is clear. Shot: $CB_QA/f/shots/c2.png.
- 4-1 (Wall Wart), only looked at the closed bench, not passed. Card says "read the safety card first"; I did not get the safety card because my click on Open the case missed (the card is taller here, the button sits at about y 326, not 288). The bottom rail on 4-1 is wider (Mains 207/230/253 V, Load 100 mA/none, Thermal) and its text is small, about 14 px at this size: $CB_QA/f/shots/c3.png. The rail has no key hints on this ticket (the others show Space, Enter and so on).
- 5-3, 6-2, 1-1 and R-2: not played (out of time).

## Hand play 11-30 evening (Ingrid, game lead): real mouse on the GPU window (display :0, 1920x1080, Forward+ on the 4090, scratch data folder)

**Fresh save from the title.** The title showed Jobs, Testbed, Free bench, Settings, Quit. Jobs opened 1-1 with its idea cards
first: 3 cards, 9 steps. The demos work and their numbers are right (4 cells: 4.8 V and 6.4 mA through 750 ohm; 160 ohm: 2.82 V
across it, 17.6 mA). Next moved under the pointer twice, by about 9 px inside card 2 and by 40 px between cards, so clicks
missed (Q15, fixed and checked in primer_flow). Start the job: the torch on the bench, the ticket top left. Open the case:
the board, the 9 V battery and the bin with "LED red" and "220 ohm". A click on the bin took the resistor into the hand (the
hint said where to put it); the wheel zoomed; a click on a hole placed it ("its legs touch nothing yet: wire each leg"). Keys
sent by xdotool did not reach the window (focus), so the view keys were not tried. Not wired to a pass: I stopped here to keep
the size sweep and the gate in this pass. No script errors in the log.

**Not hand-played this pass:** 2-3, 3-2, 4-1, 5-3 and 6-2 to a pass, 1-1 to its pass, R-2 and R-3. The flows reach a pass on all
33 jobs and check each result against the engine (look2_ch*_flow, look2_repairs_flow, tests/result_check.gd), but that is not
hand play. The playtester's attempt on the Xvfb desk (section above) passed none: about a minute per desk command.

## Hand play 11-30 night, pass 2 (playtester): 1-1, R-1 and 3-2 each to a pass, by input events on desk slot f

Setup: `core/qa/desk.sh f` on Xvfb :266 at 1920x1080 (Compatibility renderer on llvmpipe, so not the Forward+ look), throwaway data
folder under the QA runtime dir, no save of the owner touched. Every part was taken from the bin, placed, wired, powered and tested
by mouse and key events. Shift+wheel was sent with raw `xdotool keydown shift` + wheel click, because `desk.sh wheel` holds no Shift.
I read the level files (`1-1.ts`, `3-2.ts`) to plan the input list; no hook placed anything. R-1 and 3-2 were opened with the LEVEL
hook (`CB_L2=job CB_L2_TICKET=...`), so those two did not come through the campaign. Stills: `docs/look2/audit-1129/handplay2/`.
No SCRIPT ERROR in the game log of any run. Each desk command itself took well under a second; the cost was the tool round trip.

| Job | Result | Inputs | Wall time | Final reading |
|---|---|---|---|---|
| 1-1 Torch (fresh save, title, Jobs, 3 idea cards) | PASSED, paid $6.25, "Collected by Lio" | about 35 (7 of them my own camera/view exploration) | about 4.5 min | LED 15.0 mA (band 10-20) |
| R-1 Cassette Player (LEVEL=R-1) | PASSED, paid $22.75 | 11 | about 2.5 min | motor 2433 rpm, MOT 3.03 V |
| 3-2 Debounce (LEVEL=3-2) | PASSED, paid $15.25 (2 stars, $3.25 tip) | about 32 | about 4 min | all four specs ticked |

**1-1 as played.** Title: Jobs (1 click). Idea cards: 8 Next clicks across 3 cards and 9 steps; I also clicked the 750 ohm demo button
(card 2 showed 6.4 mA, matching the text). "Start the job", then "Open the case" on the ticket. The burnt LED sat on the board with a
wire to the battery plus. Right-click on it: "Fresh part in the same holes, wires kept. The power is off." (14). Right-click on the wire
from the hole to the LED A leg: removed (hover tip named it exactly). Bin: click "220 ohm", the wheel zoomed while it was in hand,
click on the hole by the VP pad placed it. Shift+wheel on the placed part: 220 -> 470 -> 1 k -> (clamped); one Shift+wheel down gave
"Value of the 470 ohm 1/4 W resistor set." Wire tool (W): click the resistor's right leg, click the LED's A leg: "Wire added." Esc, Space:
the LED glowed, ticket "15.0 mA". Enter: PASSED, "Close up and hand back" led to "Collected by Lio. Paid $6.25" and a Next job button.

**R-1 as played.** Three Next clicks, "Start the repair", Space: "Plays slow: 80.1 % ... Motor 1922 rpm", "Open the case": door up, board on
the service tray. Wheel zoomed to the board; M, click the motor-side ring, click the GND ring: "Meter 2.6 V". Shift+wheel up on the
lower resistor (the tip said 1.3 kohm; 1.5 kohm gave 2152 rpm, 90 %); two more notches, 1.8 kohm: the bench passed by itself with no
Test press, card "Plays at speed: 2433 rpm (101 %)", PASSED $22.75 with the $4.75 tip.

**3-2 as played.** Two idea cards (4 steps), "Start the job", "Open the case". Plan from the ref: R from SW to OUT, C from OUT to GND.
Bin 220 k, placed, then Shift+wheel down 6 times to 68 k; bin 220 nF placed beside the OUT pad. Wire tool for the rest. Schematic
(Tab) showed SW - 68 k - OUT and 220 nF from OUT to GND before I tested. Enter: PASSED, "OUT falls through 2.5 V exactly once... 1.0 V,
bounce pattern 1 test", all four ticks, $15.25.

### Where I was confused or the game did not do what a player expects
1. **3-2, idea card 2 of 2 is drawn far too tall** (blank area under the text, runs below the screen edge over the toolbar). The Start
   button is reachable at y 720 but the card looks broken. `3-2-32-card2-tall.jpg`. New, medium (layout).
2. **3-2, the first resistor is hidden behind the arcade button** in the default work view; I could not see the leg to wire. I had to
   rotate (right-drag), pan (middle-drag) and zoom (wheel) before I could click the pin rings (the first right-drag went the wrong way
   and lowered the camera to the case rim: `3-2-34-resistor-behind-button.jpg`, `3-2-35-topdown.jpg`). Nothing on the ticket says
   how to see the board from above. Medium.
3. **Wires are barely visible from above** at that zoom; I only trusted them after the Tab schematic (`3-2-36-schematic.jpg`), which is
   the best thing in the game for this. A player would press it; it is easy to miss that it is there.
4. **Zooming to the board pushes the bin out of the screen** (1-1 and 3-2: the bin is cut off at the left or bottom). I had to take the
   part first (key 2 for the work view), then zoom with it in hand, or click the sliver of bin at the screen edge (worked, by luck).
5. **1-1: the LED A leg is under the LED dome.** I clicked a spot beside the dome that the pin ring showed; it worked, but the ring is
   what made it possible, not the picture. Also the wire to remove runs under the resistor's target holes: I had to know to remove it
   (nothing on the ticket says so; the hover tip "Wire from a hole to Red LED 5 mm, A + leg: right-click removes it" is what told me).
6. **1-1: the only resistors are 100/220/470/1k and I took 220 first**; the in-hand tip says "wheel changes the value" but the wheel
   zooms in hand (Shift+wheel on the placed part is the real way). The 4th notch past 1 k did nothing. I only knew Shift+wheel from
   PLAY-THIS.md. Medium for a first-time player.
7. **R-1: no tip on meter pins**, so I picked the motor-side ring by guess (it gave 2.6 V, as in earlier notes). The first value tip read
   1.3 kohm where Bao's log says 1.2; I cannot tell which is right from the picture, the engine's own notes were not checked.
8. **R-1 passes the moment the value is right, with no Test press** (the bench runs by itself while powered). Good, but a player who
   waits to press Test is told nothing first; the card turns green and PASSED appears. Fine, not a defect.
9. **3-2 idea card demo uses other numbers than the job**: card says rail 4.2 V, half the rail 2.1 V, pull-up 16 kohm; the ticket has 5 V,
   2.5 V and 10 kohm. A player copying the card's number gets confused. Low.
10. **1-1: the bench supply on the right still reads 12.00 V and 0.015 A** while the ticket says the torch has a 9 V battery. The current
    on the supply display is the LED current. I did not find out whether the supply is feeding the circuit or only mirroring it. Low.
11. Desk stills are Compatibility/llvmpipe (log has "VK_KHR_surface not found" at start, then a GL fallback); the GPU look was not seen here.

### Not done
Pad and touch; other window sizes; the Test key on R-1 (passed without it); the fail paths in this pass (burn, too-small resistor, wrong
value); resume mid-job; 1-1 and 3-2 only reached by the title/LEVEL as described, 3-2 and R-1 not through the campaign order.

## Hand play 12-01 night, pass 3 (playtester): 2-3, 4-1, 5-3, 6-2, R-2 and R-3 each to a pass, by input events on desk slot f

Setup: `core/qa/desk.sh f`, Xvfb, Compatibility renderer on llvmpipe (not the Forward+ look), throwaway data folder, no save of the owner
touched. Jobs opened with the LEVEL hook (`CB_L2=job CB_L2_TICKET=...`), not through the campaign. Inputs planned from
`src/data/levels/<job>.ts`; no hook placed a part, wire or lead. R-3, 4-1 and 2-3 at 1920x1080; from the middle of 5-3 on, the manager's
CPU rule: `LP_NUM_THREADS=4` at 1280x800 (Godot about 300 % CPU, was about 1040 %). No SCRIPT ERROR in any log. Stills: `handplay3/`.

| Job | Result | Inputs | Wall time | Final reading |
|---|---|---|---|---|
| R-3 Television | PASSED, $43.00 (2 stars, $10 tip) | about 125 | about 25 min | rail 315 V, ripple 5.87 V at 253 V |
| 4-1 Wall Wart | PASSED, $19.00 | about 75 | about 8 min | 765 mA, 253 V, 100 mA test |
| 2-3 Black Box | PASSED, $13.75 | about 35 | about 3 min | OUT 8 V, box 8 V, 1.1 k + 33 ohm |
| 5-3 Gate Builder | PASSED, $22.75 (second attempt) | about 140 | about 19 min | 4.1 V into 10 k, A low B high |
| 6-2 Sensor Buffer | PASSED, $22.75 | about 40 | about 2 min | passed on Test |
| R-2 CD Player | PASSED, $25.50 | about 30 | about 2 min | laser 45.0 mA; meter 1.42 V on the open joint first |

- **R-3:** the safety card opens centred over a dimmed bench (Q13, new tonight); "I have read every step" closes it. Test before measuring is
  refused ("Measure the fault first..."). Make it safe: one hand, HV probe, discharge lead, rows tick from 25 kV / 300 V to safe. Scope on
  RAIL: 323 V max, 217 V min. The 400 V capacitor in, wired, powered, Test: PASSED.
- **4-1:** three idea cards, the mains card on the ticket read, bridge of 4 x 1N4007 and a 1 mF 25 V capacitor; the first schematic showed OUT
  floating, the missing wires added, PASSED.
- **2-3:** box measured (8 V open), supply set to 8.00 V, 1.1 k and 33 ohm placed and wired, PASSED.
- **5-3:** first attempt failed with 326 mV both inputs low and a correct reason ("Something is turning the transistor on a little..."): the
  tester had wired the A pad for VCC (Q30). Second attempt PASSED.
- **6-2:** inverting build changed to non-inverting, both resistors 10 k, PASSED on Test. The schematic had no op-amp (Q27).
- **R-2:** 1.42 V on Re's open leg, ground joint wired, laser 45.0 mA, PASSED.

Findings: none high. Medium: Q27 schematic without the op-amp, Q28 R-3 working card over the ticket, Q29 hand key wording (all three fixed
in 8a9ee6e, GPU stills in `fixes/`); Q30 (5-3 pad misclick, low, the game was right). Low: Q31-Q34 (BUGS.md). Seen working: Q24 hover tips on
test points, Q25 the repair card's auto-pass line; the Parts bin key (Q23) appeared on 2-3 but was not clicked.

Not done: fail paths (wrong capacitor voltage on R-3, the discharge lead on the anode, the bare wire, 1N4148 on 4-1); the Parts bin key by
click; pad, touch, other sizes; resume or quit mid-job; the GPU look (desk stills are llvmpipe). Fixes Q27-Q29 were checked by GPU still
and flows, not replayed by hand.

## Hand play 12-01 morning, pass 4 (playtester): 1-1, 3-2 and R-3 to a pass on the merged build (c02966d), by input events on desk slot f

Why: merge c02966d replaced the leads' rest shape (curves built by construction, rope only for motion) and refit the instrument
colliders; nobody had played it. Setup: `core/qa/desk.sh f`, Xvfb, Compatibility renderer on llvmpipe (not the GPU look),
`LP_NUM_THREADS=4`, 1280x800, `CB_WIRE_TRACE=1`, throwaway data folder (emptied before 1-1), no save of the owner touched. 1-1 from the
title through Jobs and the three idea cards; 3-2 and R-3 by the level hook. Inputs planned from `src/data/levels/`; no hook placed a part,
wire or lead. Per job at least three re-placements of the scope probe and three of the meter leads, one far and back. Stills: `handplay4/`.
No SCRIPT ERROR in any log.

| Job | Result | Inputs | Final reading |
|---|---|---|---|
| 1-1 Torch (fresh save, title, Jobs, idea cards) | PASSED, $6.25 | about 75 | LED 15.0 mA; meter 7.03 V across the 470 ohm |
| 3-2 Debounce | PASSED, $15.25 | about 70 | 1.0 V, bounce pattern 1 test; four ticks |
| R-3 Television | PASSED, $43.00 (2 stars, $10 tip) | about 85 | scope on RAIL 323 / 217 V; after the swap 313 V lowest, ripple 5.88 V; meter 315 V |

- Wire work per frame: 13-15 trace lines per job over 2 ms, worst 4.84 ms (a probe re-placement); none near a visible hitch. (The trace's
  `sync` field is the whole board sync, not wire work.)
- Leads settle with no snap and none hangs in the air once settled. Clicks beside leads land on the hole or part (1-1 hole beside the red
  lead, wire start beside the black tip, R-3 right-click on the capacitor beside the meter tip). Hover tips on parts and wires name the right
  thing.
- Medium, Q36: after a placement the moved cable is missing for about 0.6 s on llvmpipe and, on R-3, the meter cables vanished too
  (`R-3-03-probe-rail-0s6-meter-cables-missing.jpg`, back at 3.1 s in `R-3-04`); 1-1 shows a kinked rope at 0.6 s that settles by 2.6 s.
  Fixed for the leads that did not move (6280fb7, check failed first); the moved cable itself is still drawn only once its curve is built.
- Medium, Q37 (not proven): on 3-2 after a far re-placement across the button the scope cable's end stayed at the button's skirt
  (`3-2-03`, `3-2-04`, `3-2-05`). Medium-low, Q38 (not proven): a ring under the meter's reading bar took no click. Low, Q39: wording of
  the same-node tip, the burnt-LED tip, no tip on a lead.

Not done: close up and hand back on 3-2 and R-3; fail paths; other sizes; the GPU look; pad and touch. The R-3 layout change made after
this play (isolation box left of the tray, bin right; 633c55c) was checked by flows and GPU stills (`wires/morning-R-3-v1.jpg`,
`morning-R-3-v2.jpg`), not replayed by hand.
