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

| Entry | Score | The one thing that would raise it |
|---|---|---|
| Title | 4.5 | A flat dark strip over 30 % of the width, the scene behind it is a cropped corner. Compose a hero shot of the bench right of a narrower strip. |
| 0-0 | 5 | Plain warm-up ticket over the standard view; same as the bench fix below. |
| 1-1 | 5.5 | Bench framing: scope top cut, meter off-frame, empty lower right. |
| 1-2 | 5.5 | As 1-1. |
| 1-3 | 6 | Supply lead and parts give it a subject; bench framing. |
| 1-4 | 6 | Orange case lit by the lamp reads well; bench framing. |
| 1-5 | 5 | Exam card is a long text block over an empty board; fold the problem text. |
| 2-1 | 5.5 | Bench framing; no weather station on the mat. |
| 2-2 | 6 | Slide wire and galvanometer are a place; bench framing. |
| 2-3 | 5.5 | Bench framing. |
| 2-4 | 5.5 | Exam text block; bench framing. |
| 3-1 | 5.5 | Bench framing. |
| 3-2 | 6 | Magenta case and the arcade button: best chapter 3 frame; bench framing. |
| 3-3 | 5.5 | Relay still a blank block; bench framing. |
| 3-4 | 5 | Exam text block over an empty board. |
| 4-1 | 6 | Isolation box gives it a place; the toolbar runs the full width with the mains and load keys. |
| 4-2 | 5.5 | Toolbar full width; bench framing. |
| 4-3 | 5.5 | Heatsinks in the bin read; bench framing. |
| 4-4 | 5 | Bench framing; nothing says "bench supply build". |
| 4-5 | 5 | Exam text block. |
| 5-1 | 6.5 | The fan makes it a place; scope top and meter still cut. |
| 5-2 | 5 | No LED strip on the mat; bench framing. |
| 5-3 | 5.5 | Bench framing; toolbar wide. |
| 5-4 | 5 | Bench framing; no synth. |
| 5-5 | 4.5 | Long exam text, empty board, nothing else. |
| 6-1 | 5.5 | Bench framing; no mic. |
| 6-2 | 5.5 | Bench framing. |
| 6-3 | 5.5 | Bench framing. |
| 6-4 | 5.5 | Bench framing. |
| 6-5 | 5.5 | Bench framing; no heater. |
| 6-6 | 5.5 | Bench framing. |
| 6-7 | 5 | Exam text block; bench framing. |
| R-1 | 6.5 | The player and tray are a subject; the second card still sits under the ticket. |
| R-2 | 6 | The camera looks down at the mat; the open lid is a large flat bright disc, the scope is cut. |
| R-3 | 5 | Safety card over a dark bench is right; the set behind is a black slab. |
| Result 1-2 | 6 | Lit LEDs and the stamp read; the card is scrolled so the stamp's top is cut. |
| Idea card ch1 | 5 | Flat beige modal, diagram labels about 12 px, "Card 1 of 3" and "1/3" both shown. |
| Idea card ch2 | 5 | As ch1. |
| Idea card ch3 | 5 | As ch1. |
| Idea card ch4 | 5 | As ch1. |
| Idea card ch5 | 5 | As ch1; the transistor drawing is the only picture with mass. |
| Idea card ch6 | 5 | As ch1. |
| Idea card R | 5.5 | The tape path diagram is the best of the set. |

Mean 5.4 (43 entries). At 7 or more: 0.

Smallest text measured on screen: idea-card diagram labels about 12 px; toolbar key hints ("Space", "Esc") about 13 px; ticket
secondary lines about 15 px; card body 18 px. Scope and supply legends are 8-10 px but diegetic.

## 2. Shared causes, widest first

1. **Bench framing (all 34 bench entries).** The camera is solved for the case at 40 % of the width; the instruments are left
   where they were. The scope stands 29 cm back, so its top is cut; the supply is past the right edge; the meter stands at
   x 0.24 m, just outside the frame. The front right is empty mat. Fix: compose the set, not the camera. Bring the scope and the
   supply forward and in, and stand the meter on the mat right of the case where the frame already looks.
2. **Owner bug: periodic flicker while powered.** See section 4.
3. **Idea cards are a web modal.** One flat card style for every chapter; small diagram labels.
4. **Exam tickets are a block of text** (1-5, 2-4, 3-4, 4-5, 5-5, 6-7).
5. **The customer's device is missing on most chapter jobs** (only 5-1 and the repairs have one).
6. **Title** is a strip and a crop.

Sigrid Halvorsen, Art Director
