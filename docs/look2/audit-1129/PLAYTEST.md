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
