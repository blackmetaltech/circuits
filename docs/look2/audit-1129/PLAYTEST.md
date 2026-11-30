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
