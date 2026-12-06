# Bug ledger, hand play 12-06 (layer 0.7), items H1 to H12
Severity: high = the owner sees it in normal play; medium = visible on a look; low = cosmetic or rare.
A bug is fixed only when a check that failed before passes now. The stills are from the hand play (build b1).
| # | Sev | Where | What | Check | Status |
|---|-----|-------|------|-------|--------|
| H1 | high | 2-2 | The distance answer locked on entry and could not be changed; a wrong one meant Menu, Jobs, rebuild | look2_ch23_flow: box stays, a wrong 50 fails the test, 75 passes (failed on the old slip: 0 boxes) | fixed in 649d646. Smaller change chosen: the answer (not an exam prediction) stays editable with a Change answer key, so the build is never lost. Exam predictions stay locked on purpose (predict first; Retry exists) |
| H2 | medium | 4-2 (and any job with a stalled solve) | "Couldn't get a steady reading ... wired backwards" with a last reading of 4.78 V under the 4.845 V band | src/engine/stuck-text.test.ts: table over every level's level rows, and the real 680 ohm stall on 4-2 | partly fixed in 6a877c9: the stall text now gives value and band when the last reading is out of band; the 220 ohm stall itself was not reproduced (notes below) |
| H3 | medium | 3-1, 3-3, every metric row | Time rows printed "1.04 %" and "287 µA": the unit was guessed from the words of the row name | src/engine/spec-unit.test.ts (34 cases, every level); ch23 flow prints "1.04 s" and "287 µs" | fixed in f8edf6f (the engine gives each row its unit by what is measured) |
| H4 | medium | 1-3, 1-4 (software renderer) | Wires drawn during the build not seen in 3D until Power | look2_wires_flow: wire tool, power off, on 1-3, 1-4, 2-1: a visible mesh of real extent within three frames | not reproduced headless; check added in 36d1481. Pixels on a software renderer were not looked at |
| H5 | low | idea cards | Card art clipping | | open, owner: look agent |
| H6 | low | 3-4 schematic | Tangled wires | | open, owner: look agent |
| H7 | low | idea cards | Long card runs | | open, owner: look agent |
| H8 | low | ticket panel | The wheel over the panel also zoomed the camera | camera_flow (failed without the guard: 0.846 to 0.838 m) | fixed in 85fdc6d. The jockey wheel on the 2-2 slide wire is unchanged |
| H9 | low | job views | Leads over parts | | open, owner: look agent |
| H10 | low | jobs with a gauge | The bench passes a held gauge by itself and the ticket did not say so | look2_ch1_flow (absent on 1-5, 2-3) and look2_ch23_flow (shown on 2-2) | fixed in 576ca71: "Checks itself while powered." The rule is unchanged |
| H11 | low | 1-4, any burnt part | "Fresh" fits the same rating (a burnt 1 W comes back 1 W) | look2_ch1_flow reads the tip | fixed in f18efc7: the tip says same rating, other ratings from the parts bin. Behaviour unchanged |
| H12 | low | 2-2, 5-x | Galvanometer row "1.65 kuA" and "uA"; ch5 working lines "uA" | look2_ch23_flow reads the live row (failed before: '4.82 uA') | fixed in 7c5803e |

## H12 unit sweep
Fixed: the live galvanometer row (2-2), five "uA" in the chapter 5 working and debrief lines (ch5 test regexes follow the text).
Found, not changed (clear typos, but in files other agents are editing or in developer text): "uF" in godot/look2/testbed.gd device text (1000 uF, 220 uF, 470 uF), "22 uF" in godot/look2/workbench.gd:2653 (the 3-1 arrival line). The "N ohm" spelling in briefs and coach lines is the textbook wording of those jobs, not a typo.
## H2 notes
Could not make a 220 ohm build stall: 220 ohm in 1/4, 1/2 and 1 W, both Zeners, four turns, power on and off, the INPUT and LOAD switches, all regions and modes give a steady 4.78 V and the level text ("fell to 4.78 V; it needs 4.85 V to 5.36 V"). The stall text needs a tran.noConverge; the engine does give one for 680 ohm (last reading 4.82 V), for the BZX55 with 82 or 100 ohm, and for 1/4 W 680 ohm. What was wrong in the text: when the last reading was already outside the band it said nothing about the band. It now says "The reading of OUT is under the band: it was about 4.78 V ..., and it needs 4.85 to 5.36 V", then that the bench also could not get a steady reading. A steady out-of-band reading never takes the unsteady text (the table checks every level).
