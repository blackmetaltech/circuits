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
