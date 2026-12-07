# Look audit, 12-06, round 1

Sigrid Halvorsen, art director. Branch layer-0.7 at 669c9b5. Every shot is a GPU render (RTX 4090, Forward+) at 1920x1080 through
`scripts/shot.sh`, in a throwaway save. Default work view = the job opened with the idea cards marked seen and the case open
(`CB_L2=job CB_L2_TICKET=<id> CB_PRIMERS_SEEN=all CB_OPEN=1`), nothing placed. Idea cards: `CB_PRIMER=1:1`. Result: 1-2 with the
reference build, leads, `CB_TEST_AT=5`.

Sheets: `sweep1/sheet-1.jpg` .. `sheet-6.jpg` (8 a sheet). After the fixes: `sweep1-after/`.

**Verdict before: mean 5.4 over 43 entries, none at 7.** The 11-30 breakages are gone (no collapsed checklists, no meter chip,
no ALL-CAPS toolbar, bin at board scale with quiet tags). What is left is the photograph itself: it is the same tripod for 31
chapter jobs, the scope's top bezel is cut at y 0, the supply is cut on the right, the meter is a yellow sliver at the frame
edge, and the lower right quarter is empty grey mat with the case lid lying in it as a dark slab. Squint test on 1-1: ticket,
scope screen, case. The board is third, and the meter is not in the picture at all.

## 1. Scores (before)

| Entry | Before | After | The one thing that would raise it |
|---|---|---|---|
| Title | 4.5 | 5.5 | A flat dark strip over 30 % of the width, the scene behind it is a cropped corner. Compose a hero shot of the bench right of a narrower strip. |
| 0-0 | 5 | 5.5 | Plain warm-up ticket over the standard view; same as the bench fix below. |
| 1-1 | 5.5 | 6 | Bench framing: scope top cut, meter off-frame, empty lower right. |
| 1-2 | 5.5 | 6 | As 1-1. |
| 1-3 | 6 | 6.5 | Supply lead and parts give it a subject; bench framing. |
| 1-4 | 6 | 6.5 | Orange case lit by the lamp reads well; bench framing. |
| 1-5 | 5 | 5.5 | Exam card is a long text block over an empty board; fold the problem text. |
| 2-1 | 5.5 | 6 | Bench framing; no weather station on the mat. |
| 2-2 | 6 | 6.5 | Slide wire and galvanometer are a place; bench framing. |
| 2-3 | 5.5 | 6 | Bench framing. |
| 2-4 | 5.5 | 5.5 | Exam text block; bench framing. |
| 3-1 | 5.5 | 6 | Bench framing. |
| 3-2 | 6 | 6.5 | Magenta case and the arcade button: best chapter 3 frame; bench framing. |
| 3-3 | 5.5 | 6 | Relay still a blank block; bench framing. |
| 3-4 | 5 | 5.5 | Exam text block over an empty board. |
| 4-1 | 6 | 6.5 | Isolation box gives it a place; the toolbar runs the full width with the mains and load keys. |
| 4-2 | 5.5 | 6 | Toolbar full width; bench framing. |
| 4-3 | 5.5 | 6 | Heatsinks in the bin read; bench framing. |
| 4-4 | 5 | 5.5 | Bench framing; nothing says "bench supply build". |
| 4-5 | 5 | 5.5 | Exam text block. |
| 5-1 | 6.5 | 7 | The fan makes it a place; scope top and meter still cut. |
| 5-2 | 5 | 5.5 | No LED strip on the mat; bench framing. |
| 5-3 | 5.5 | 6 | Bench framing; toolbar wide. |
| 5-4 | 5 | 5.5 | Bench framing; no synth. |
| 5-5 | 4.5 | 5 | Long exam text, empty board, nothing else. |
| 6-1 | 5.5 | 6 | Bench framing; no mic. |
| 6-2 | 5.5 | 6 | Bench framing. |
| 6-3 | 5.5 | 6 | Bench framing. |
| 6-4 | 5.5 | 6 | Bench framing. |
| 6-5 | 5.5 | 6 | Bench framing; no heater. |
| 6-6 | 5.5 | 6 | Bench framing. |
| 6-7 | 5 | 5.5 | Exam text block; bench framing. |
| R-1 | 6.5 | 7 | The player and tray are a subject; the second card still sits under the ticket. |
| R-2 | 6 | 6.5 | The camera looks down at the mat; the open lid is a large flat bright disc, the scope is cut. |
| R-3 | 5 | 5 | Safety card over a dark bench is right; the set behind is a black slab. |
| Result 1-2 | 6 | 6.5 | Lit LEDs and the stamp read; the card is scrolled so the stamp's top is cut. |
| Idea card ch1 | 5 | 5 | Flat beige modal, diagram labels about 12 px, "Card 1 of 3" and "1/3" both shown. |
| Idea card ch2 | 5 | 5 (not reshot) | As ch1. |
| Idea card ch3 | 5 | 5 (not reshot) | As ch1. |
| Idea card ch4 | 5 | 5 (not reshot) | As ch1. |
| Idea card ch5 | 5 | 5 (not reshot) | As ch1; the transistor drawing is the only picture with mass. |
| Idea card ch6 | 5 | 5 (not reshot) | As ch1. |
| Idea card R | 5.5 | 5.5 | The tape path diagram is the best of the set. |

Mean before 5.4, after 5.8 (43 entries). At 7 or more: before 0, after 2 (5-1, R-1). Idea cards ch2-ch6 were not reshot (their card covers the change); they keep their before score.

Smallest text measured on screen: idea-card diagram labels about 12 px; toolbar key hints ("Space", "Esc") about 13 px; ticket
secondary lines about 15 px; card body 18 px. Scope and supply legends are 8-10 px but diegetic.

## 2. What changed in round 1

- **Flicker (owner bug, high), 9e74bcf.** Captured 300 consecutive GPU frames (movie maker, 30 fps) of a still bench. Unpowered 1-1:
  no flicker once settled. Powered 1-2: a one-frame darkening every 16 frames, worst in the parts bin (its inside walls lit red by the
  LEDs; 0.85 % of the bin region per blink). Cause: TAA on the high tier (16 frames is its jitter cycle); no node, light or material
  changed. Fix: high tier is 4x MSAA, no TAA. Check: `look2_still_flow` (no node freed or re-made, nothing A-B-A, no tier uses TAA);
  failed 5 of 25 before, passes after. Blink total in the bin 0.511 before, 0.000 after. Not covered: orbiting and zooming (TAA is off
  for every camera move too, but no frames were captured while moving); the window churn of a shot run (title, job load, lid,
  camera settling) is the harness, not a bug.
- **Bench framing (all bench jobs), 8de1f2b.** Work view square on (yaw 2 deg, was 8) and flatter (pitch -24, was -27), case at 0.455
  of the width (was 0.485), still 40 % wide. Supply back and right, meter at 0.55 of its size on the mat right of the case with its
  display in frame, open lid further out front right, bin 8 mm right. Scope readouts, both supply displays and the meter are now in
  frame on every chapter job and the repairs; the lower right is no longer an empty slab.
- **Title, 8de1f2b.** A plate the size of its keys set in from the corner (was a full-height strip); the bench shows around it.

## 3. Shared causes, widest first (before)

1. **Bench framing (all 34 bench entries).** The camera is solved for the case at 40 % of the width; the instruments are left
   where they were. The scope stands 29 cm back, so its top is cut; the supply is past the right edge; the meter stands at
   x 0.24 m, just outside the frame. The front right is empty mat. Fix: compose the set, not the camera. Bring the scope and the
   supply forward and in, and stand the meter on the mat right of the case where the frame already looks.
2. **Owner bug: periodic flicker while powered.** See section 4.
3. **Idea cards are a web modal.** One flat card style for every chapter; small diagram labels.
4. **Exam tickets are a block of text** (1-5, 2-4, 3-4, 4-5, 5-5, 6-7).
5. **The customer's device is missing on most chapter jobs** (only 5-1 and the repairs have one).
6. **Title** is a strip and a crop.

**Not pushed:** 8de1f2b breaks one check of the wires team's look2_wires_flow (green on origin at 850/850): "2-3 drawing a wire: lead 4:
bend of 6.5 mm radius (at least 8 mm)". Bisected to the supply's new spot (0.26, -0.29, -26); with the old spot the bend is gone but
the meter then covers the supply's black post (look2_bench_frame_flow). Needs a supply spot both accept, or the wires team's fairing.
A second, load-dependent check ("worst main-thread frame ... under 2 ms") failed on a different job in each run at load 7.5.

## 4. Seen in the after sweep, not fixed

- The sweep's first 2-1 shot opened in the schematic view (reshot: normal). Not reproduced; watch for it. In that schematic the label
  "ADC input" is crossed by its own box, and the heading "SCHEMATIC (mirrors the board...)" is in capitals.
- 2-2: a hover tip "OUTPUT: power on or off (Space)" (capitals) shows where the real pointer sat over the window.
- Idea cards: "Card 1 of 3" and "1/3" side by side read as a duplicate; diagram labels about 14 px.

## 5. Round 2, in order

1. Give the board the light: the instruments are now the brightest things; the open case is fourth in the squint test. A warm key
   into the case (or the lamp aimed at the board) and a slightly darker instrument shelf.
2. The customer's device on the mat for chapter jobs (strip 5-2, mic 6-1, heater 6-5, station 2-1, synth 5-4): 5-1 and R-1 are the
   only 7s and both have one.
3. Idea cards: one counter, labels 16 px or more, a card style with some material (paper on the bench, not a web modal).
4. R-3: the set is a black slab behind the safety card; R-2: the open lid is a large flat bright disc.
5. Exam tickets (1-5, 2-4, 3-4, 4-5, 5-5, 6-7): a text block over an empty board; fold the givens into a drawn card.
6. Title: a subject in the lamp pool (a gadget on the mat), and the version from the build.

Checked: every job, the title, 0-0, one card per chapter, a result, at 1920x1080 on the 4090. Not checked: 1280x800 and 2560x1440 by
eye (the frame flows check both 16:9 and 16:10), orbit and zoom by eye, pad and touch.

Sigrid Halvorsen, Art Director

# Round 2, 12-06

Branch layer-0.7 at 78f9512. Same method as round 1 (GPU, 1920x1080, throwaway save, `scripts/shot.sh`). Sheets:
`sweep2/sheet-1.jpg` .. `sheet-6.jpg`. R-3 with its safety card read: `CB_REPAIR_SAFE=1` (existing shot hook), `sweep2/R-3-safe.jpg`.

**Verdict: mean 6.5 over 43 entries (round 1 ended at 5.8), 13 at 7 or more (was 2).** The board now reads at arm's length
and sits in a warm pool of light; the meter is whole, the ticket covers no display. What holds the rest under 7 is the same
list as before: exam tickets are text blocks, most chapter jobs have no customer's gadget on the mat, R-3 is still a dark slab
behind a card, and the leads lie across the work.

## 1. What landed

- **3cbab72, the set and the light.** Work view: the open case is 46 % of the width at 0.485 (was 40 % at 0.455). The meter
  stands in by the case, wholly in frame at 16:9 and 16:10 on every job (right edge 1888 px at most); the supply moved right and
  back, its posts above the meter; the scope 2.5 cm forward. This also unblocked 8de1f2b (2-3's 6.5 mm lead bend is gone; the
  meter covers no supply post). 4-1's isolation transformer stands back right with its outlet facing the board; the open lid
  lies in front of the case, out of frame. Light: a narrow warm core in the lamp lands on the case; the wide lamp (4.2 to 1.0),
  the fill and the sky ambient come down; bin tags and meter holster duller. Squint test on 1-1, 1-4, 2-2, 3-2, 5-1, R-1: case
  and board first, instrument displays second, ticket third; mat and bin quiet. On R-1 the cassette player is brightest, which
  is right (it is the customer's).
- **b09913c and 78f9512, idea cards.** Paper on the bench: square corners, lamp shadow, masking tape, typed red heading over a
  rule, a lighter shade. One counter, "Page 4 of 7". primer_flow now fails first on a label clipped, within 8 px of another,
  crossed by a line, half on a part, pushed over 24 px, or under 16 px at 1080p (1920x1080 and 1280x800); before the fixes 162
  crossed, 50 on a part, 78 pushed, 112 too close at 1080p alone. Checked by eye at 1280x800: 3-4, 4-3 ("IN GND OUT" apart),
  2-2, 6-2, 6-4, 2-1, 3-3, 5-1.

Flows: wires 859 (isolated run; its frame-time rows missed under load in shared runs, geometry rows never), bench_frame 562,
frame 72, ch45 258 (run three times), repairs, ui, still, layout, resize, camera, ch23, ch6, pad, ticket, pins, primer 137.
look2_ch1 fails "Enter in a box locks the predictions in" after the merge of origin's H25 exam change; it failed "the worked
answer shows on request" on HEAD before any of this round. Neither touches a file of this round; the programmer on play bugs
owns it.

## 2. Scores, round 2

| Entry | R1 after | R2 | The one thing that would raise it |
|---|---|---|---|
| Title | 5.5 | 5.5 | Not touched: a subject in the lamp pool. |
| 0-0 | 5.5 | 6.5 | Nothing on the board to look at. |
| 1-1 | 6 | 6.5 | Black case swallows the light; a torch on the mat. |
| 1-2 | 6 | 7 | |
| 1-3 | 6.5 | 7 | |
| 1-4 | 6.5 | 7.5 | |
| 1-5 | 5.5 | 6 | Exam text block. |
| 2-1 | 6 | 7 | The weather station on the mat. |
| 2-2 | 6.5 | 7 | |
| 2-3 | 6 | 6.5 | The sealed box reads as a black lump. |
| 2-4 | 5.5 | 6 | Exam text block. |
| 3-1 | 6 | 6.5 | Black case; probe body across the board. |
| 3-2 | 6.5 | 7.5 | |
| 3-3 | 6 | 7 | |
| 3-4 | 5.5 | 6 | Exam text block. |
| 4-1 | 6.5 | 7 | |
| 4-2 | 6 | 6.5 | Toolbar full width. |
| 4-3 | 6 | 7 | |
| 4-4 | 5.5 | 6.5 | Nothing says bench supply. |
| 4-5 | 5.5 | 6 | Exam text block. |
| 5-1 | 7 | 7.5 | |
| 5-2 | 5.5 | 6.5 | The LED strip on the mat. |
| 5-3 | 6 | 7 | |
| 5-4 | 5.5 | 6.5 | The synth on the mat. |
| 5-5 | 5 | 5.5 | Exam text block over an empty board. |
| 6-1 | 6 | 7 | |
| 6-2 | 6 | 6.5 | Mic or sensor on the mat. |
| 6-3 | 6 | 6.5 | Black case under the pool. |
| 6-4 | 6 | 6.5 | The blue lead runs out of the frame bottom right. |
| 6-5 | 6 | 6.5 | The heater on the mat. |
| 6-6 | 6 | 6.5 | |
| 6-7 | 5.5 | 6 | Exam text block. |
| R-1 | 7 | 7 | Black lead across the board. |
| R-2 | 6.5 | 6.5 | Open lid still a flat bright disc behind the tray. |
| R-3 | 5 | 5 | Safety card over a black slab (round 3). |
| Result 1-2 | 6.5 | 6.5 | The card's heading is cut at the top. |
| Card ch1 | 5 | 6.5 | Buttons are still web pills. |
| Card ch2 | 5 | 6.5 | |
| Card ch3 | 5 | 6.5 | |
| Card ch4 | 5 | 6 | Diagram sparse for the space. |
| Card ch5 | 5 | 6 | "small" and B crowd the transistor symbol. |
| Card ch6 | 5 | 6.5 | |
| Card R | 5.5 | 6.5 | |

Mean 6.5 (280.5 / 43). At 7 or more: 13. Smallest text on screen: bin tags 15 px, card labels 16 px at 1080p, toolbar key
hints about 13 px (not touched).

## 3. Leads by eye (for the wires engineer): 5/10

Shapes are legal; they lie on the work. In router terms:
1. **R-3 red HV lead**: drops from out of the top of the frame behind the tube to the probe. Exit the probe's tail to the back
   left and lie on the bench behind the set; never hang from above the frame.
2. **R-3 discharge lead (coral)**: humps up over the screen's lower edge, then falls across the board onto the filter cap. Exit
   the probe toward the board's back edge, run behind the components, drop onto the cap from the back.
3. **R-3 blue mains lead**: brown and blue cross in a hook at the outlet. Blue exits its socket straight for the L/N pins and
   passes in front of (below) the brown.
4. **4-1 blue flex**: short and direct from the outlet now; it crosses the transformer part on the board. Approach the L/N
   pins from the board's left edge.
5. **3-2 scope probe cable**: leaves the case over the left wall in a loop over the bin, then crosses the whole board around
   the arcade button. Come from CH1 over the back wall and drop to the probe tip; never on the front half of the board.
6. **5-1 yellow lead**: a high arc from the microcontroller over the left wall, then along the back row. Cross the left wall low
   at the point nearest PIN and drop straight.
7. **R-1 black lead**: lies across the board over the jumper and resistors before reaching GND. Drop over the tray's back-left
   edge onto GND from behind.
8. **Supply leads over R-1/R-2**: span the tray area in the air. Run along the mat on the right, behind the meter, and climb
   only at the board's edge.
9. **3-1 probe body**: lies across the board with its cable along the back wall over the IN resistor. Stand the body on OUT;
   cable over the back wall.
10. **6-4 blue lead**: runs out of the frame bottom right. Keep it on the mat inside the case's right side.
11. **1-4 red lead over the 5 W resistor**: not seen this round (the shot hook did not build the board); not checked.

## 4. Not done, round 3

The customer's device on the mat (chapter jobs), R-3's slab, R-2's lid, exam tickets as drawn cards, the title subject, card
buttons as drawn keys, the 3-4 schematic tangle and 2-1's "ADC input" label crossed by its box (not reached). Not checked:
1280x800 and 2560x1440 by eye for the bench (the flows check 16:9 and 16:10), orbit and zoom by eye, pad and touch; the low
tier now has two shadowed lamp lights (the core's shadow is off on low).

Sigrid Halvorsen, Art Director

# Round 3, 12-06

Same method (GPU, 1920x1080, throwaway save, `scripts/shot.sh`), a full fresh sweep of all 43 entries after the fixes:
`sweep3/sheet-1.jpg` .. `sheet-6.jpg`; R-3 with its safety card read (`CB_REPAIR_SAFE=1`); low tier `sweep3/low-1-1.jpg`,
`low-5-1.jpg` (`CB_QUALITY=low`).

**Verdict: mean 6.9 over 43 entries (296 / 43; round 2 ended at 6.5), 30 at 7 or more (was 13).** The bench now has a
customer in it: a gadget on the mat for most chapter jobs, a subject in the title's lamp pool, a television you can read.
What holds the last 13 under 7 is placement (the device prop sits under the ticket on 2-2, 6-1, 6-2, 6-5), two sparse
idea cards, the long 6-7 exam card, and leads (not judged here).

## 1. What landed

- **5eae2dd, R-3 and R-2.** R-3: grey-green funnel glass, graphite coating with a sheen, the cabinet's inside lifted, a brown
  phenolic main board on the chassis floor, a shadowless clamp lamp over the turned set. The bench mirror had a lit diffuse
  and read as a tan card; it is dark glass. R-2: the open lid's inside is unpainted dark ABS with ribs, a rib ring, the window
  bezel, latch hook, a caution sticker and a rubbed seat ring; scuffs on the paint.
- **917a714, exam cards.** The givens on a lighter paper card with tape and a typed red heading, one statement (or one value)
  to a line, then the circuit sketched in ink (the exam slip's figure at 300 px, hand labels 16 px). Two figure labels moved
  off their own drawing (5-5 RB value, 3-4 capacitor values). ExamBrief keeps every given (ticket flow, exam-givens test green).
- **e7a48ef, title and the customer's device.** Title: R-1's cassette player opened with its board on a service tray in the
  lamp pool, and a soft wide fill. Chapter jobs: one procedural prop kit (box with lcd, buttons, knobs, grille, keys; torch,
  heater tube, toy car, LED reel, sealed puck) in the device's colours, back off, left of the case behind the bin; a solid for
  the router. No prop on exams, 4-1, 4-4, 5-1, 6-6. Wires and bench_frame stayed green.
- **d3f394d, R-1, card keys, 6-2.** R-1's door is a smoked charcoal frame apart from the pale body. Idea cards: Skip and Back
  are drawn keys on the paper with their shortcut caps (Esc, arrows); Next stays the amber key. 6-2 page 1: "a stage draws
  current" moved off the sensor box's edge.
- **Low tier:** 1-1 and 5-1 read (flatter light, the case interior darker); look2_frame green (72).

Not landed:
- **Q7, the title's version.** It still reads v0.6.0. `src/version-sync.test.ts` ties package.json, project.godot and the
  presets to the newest CHANGELOG heading and to the site button, wiki status and README banner. So showing 0.7.0 needs a
  `[0.7.0]` heading and the site at 0.7.0, which the release rule forbids before the owner plays. A sync script and test were
  written and set aside. Decision for the manager: a `[0.7.0] - unreleased` heading, with the site checks reading the newest
  *released* heading, or a dev suffix on the title.
- **primer_flow catching 6-2 first.** With 2-3 px of paper required beside a label, the check catches 6-2 and 31 other
  labels that touch a line at 1080p (meter labels, plate signs). Placement could clear most of them but pushed others past
  24 px. Reverted. The 6-2 label was fixed by hand.
- **Schematics** (3-4 tangle, 2-1 "ADC input" label, 5-4 load block over the OUT/GND tags) and the ch4/ch5 card diagrams:
  not reached.

## 2. Scores, round 3 (fresh sweep)

| Entry | R2 | R3 | The one thing that would raise it |
|---|---|---|---|
| Title | 5.5 | 7 | The version from the build (Q7). |
| 0-0 | 6.5 | 6.5 | Nothing on the board to look at. |
| 1-1 | 6.5 | 7 | |
| 1-2 | 7 | 7 | The bike light sits under the ticket. |
| 1-3 | 7 | 7 | |
| 1-4 | 7.5 | 6.5 | The toy car's body glows orange in the lamp: tone it down. |
| 1-5 | 6 | 7 | |
| 2-1 | 7 | 7.5 | |
| 2-2 | 7 | 6.5 | The junction box is under the ticket. |
| 2-3 | 6.5 | 7 | |
| 2-4 | 6 | 7 | |
| 3-1 | 6.5 | 7 | The flash window reads as a lamp. |
| 3-2 | 7.5 | 7 | The button box's back plate is louder than the box. |
| 3-3 | 7 | 7.5 | |
| 3-4 | 6 | 7 | |
| 4-1 | 7 | 7 | |
| 4-2 | 6.5 | 6.5 | The radio crowds the bin. |
| 4-3 | 7 | 7 | |
| 4-4 | 6.5 | 6.5 | Nothing says bench supply. |
| 4-5 | 6 | 7 | |
| 5-1 | 7.5 | 7.5 | |
| 5-2 | 6.5 | 7 | |
| 5-3 | 7 | 7 | |
| 5-4 | 6.5 | 7 | |
| 5-5 | 5.5 | 7 | |
| 6-1 | 7 | 6.5 | The preamp is under the ticket. |
| 6-2 | 6.5 | 6.5 | The pH meter is under the ticket. |
| 6-3 | 6.5 | 7 | |
| 6-4 | 6.5 | 6.5 | The blue lead runs out of the frame (wires). |
| 6-5 | 6.5 | 6.5 | The thermostat is under the ticket. |
| 6-6 | 6.5 | 6.5 | Nothing of your own generator on the mat. |
| 6-7 | 6 | 6.5 | The card is long; the figure is below the fold. Shorter text. |
| R-1 | 7 | 7.5 | |
| R-2 | 6.5 | 7 | |
| R-3 | 5 | 7 | |
| Result 1-2 | 6.5 | 7 | |
| Card ch1 | 6.5 | 7 | |
| Card ch2 | 6.5 | 7 | |
| Card ch3 | 6.5 | 7 | |
| Card ch4 | 6 | 6.5 | The diagram is sparse for the space. |
| Card ch5 | 6 | 6 | "small" and "big" crowd the transistor symbol. |
| Card ch6 | 6.5 | 7 | |
| Card R | 6.5 | 7 | |

Mean 6.9 (296 / 43). At 7 or more: 30. Smallest text: toolbar key hints about 13 px and bin tags 15 px (not touched);
exam figure hand labels 16 px.

## 3. Left for round 4

1. Prop placement: move the prop right of the ticket's shadow (about 0.04 m further right and 0.02 m back) on jobs whose
   ticket is long (2-2, 6-1, 6-2, 6-5, 1-2); tone the 1-4 car body and the 3-1 flash window.
2. Q7 decision (above).
3. The schematics (3-4, 2-1, 5-4), the ch4 and ch5 cards.
4. 6-7 exam card: trim the prose so the figure is in view.
5. Not checked: 1280x800 and 2560x1440 by eye for the props and exam cards (the flows check the frame and the givens),
   orbit and zoom, pad and touch.

Sigrid Halvorsen, Art Director

# Round 4 (sweep4, after b475760)

**Verdict: mean 7.0 over 43 entries (300 / 43; round 3 ended at 6.9), 37 at 7 or more (was 30).** With the prop off the
mat, every ticket, bin and case reads cleanly and nothing sits under the ticket. The cost: the customer's gadget is gone,
so a chapter job is now told apart only by the case colour and the ticket. What holds the last 6 under 7: two
"your own bench" jobs with nothing of their own, a case that glows in the lamp, the long 6-7 card, a small ch5 drawing,
and 0-0.

Checked: the six contact sheets, then full size the 13 entries under 7 in round 3. Entries at 7 or more that look the same
on the sheets keep their round 3 score. Not checked: schematic views (not in the sweep), 1280x800 and 2560x1440, orbit,
pad, touch.

## Scores, round 4 (changed or re-judged entries)

| Entry | R3 | R4 | Note |
|---|---|---|---|
| 0-0 | 6.5 | 6.5 | Unchanged. Empty board, nothing to look at. |
| 1-4 | 6.5 | 6.5 | The car is gone, but the orange case now glows in the lamp instead. |
| 2-2 | 6.5 | 7 | Ticket and slide wire clear. |
| 4-2 | 6.5 | 7 | The bin is clear; the four tags read. |
| 4-4 | 6.5 | 6.5 | Unchanged. Nothing says bench supply; the board is mostly empty. |
| 6-1 | 6.5 | 7 | Clear. The red case is hot in the lamp, but holds. |
| 6-2 | 6.5 | 7 | Clear. |
| 6-4 | 6.5 | 7 | The blue lead stays in frame, to the supply. |
| 6-5 | 6.5 | 7 | Clear. |
| 6-6 | 6.5 | 6.5 | Unchanged. Nothing of your own generator. |
| 6-7 | 6.5 | 6.5 | Unchanged. The figure is still cut off at the card's bottom. |
| Card ch4 | 6.5 | 7 | Sine with peaks and the 20 ms span, plus socket, isolation, bench. Fills the card. |
| Card ch5 | 6 | 6.5 | "small" and "big" are clear of the symbol. The drawing is small in a big empty card. |

Smallest text: toolbar key hints about 13 px and bin tags 15 px (not touched).

## Left for round 5 (ordered by gain)

1. 6-7 exam card: put the figure above the prose, or cut the prose to 7 lines (one line for the three inputs:
   "V1 1.0 V via 10 k, V2 2.0 V via 5 k, V3 -0.5 V via 20 k"; drop "The op-amp is the textbook one..." to a footnote),
   so the whole figure shows at 1080p without scrolling.
2. 4-4 and 6-6, your own bench: give the case a front panel of its own. 4-4: a hand-labelled "3.3 V" strip and two
   binding posts (red, black) on the case front. 6-6: a "RAMP" strip and one jack. Same paper and ink as the tickets.
3. Case colour in the lamp (1-4 orange, 6-1 red, also 3-2 magenta, 3-3 lime): lower the case colour's value to about
   60 % and raise roughness to about 0.8, so the lit inner wall stops blowing out. The rim colour can stay strong.
4. The customer's gadget: decide whether it comes back. If yes, at the back right, between the case and the supply,
   scale about 0.6, and only on jobs where it clears the ticket, the bin and the meter at 1080p and 1280x800.
5. Card ch5: scale the transistor drawing (part and symbol) up about 1.5 times and centre it in the top half.
6. 0-0: a dim pencil outline on the board of where the LED and resistor go, so the warm-up has a target.
7. Toolbar key hints: 13 px to 16 px; bin tags 15 px to 16 px.
8. Not checked: schematic views, 1280x800 and 2560x1440, orbit and zoom, pad and touch.

Sigrid Halvorsen, Art Director
