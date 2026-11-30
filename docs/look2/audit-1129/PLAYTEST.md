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
