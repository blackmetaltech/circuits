# Bug ledger, audit 11-29 (layer 0.7)

Severity: high = the owner sees it in normal play; medium = visible on a look; low = cosmetic or rare.
No allow-lists: a bug is open until its check passes.

| # | Sev | Where | What | Evidence | Status |
|---|-----|-------|------|----------|--------|
| W1 | high | every bench job | Wires and leads passed through instrument cases, the board, part bodies and each other (owner report) | look2_wires_flow on 59d0081: 168 of 282 checks failed (wires/before-check.txt); wires/before-5-1.jpg | fixed in 975ff18, 78fe2ba (282/282); REOPENED by 4a7efb5 on two states: 1-3 probe ground lead into part f1 0.5 mm, 3-2 lead 4 into the case 0.3 mm |
| W2 | high | 5-1 and others | After W1, leads looked wrong even when clear: a sawtooth along the case rim, hairpins at the meter, a zigzag MCU lead on the mat | wires/after-5-1-step1.jpg; shape check in look2_wires_flow | open, partly fixed (d6cfc25). Quick set 1-3,2-3,3-2,3-4,4-2,5-3,6-2: 17 shape failures with the 150 degree hairpin rule; with the 60 degree kink rule, 5-1 has 8 wires that fail on the committed router (6 with wip-kinks.patch). 4a7efb5 (constructive router): 5-1 clean; ground lead and probe cable still fail on 1-3, 3-2, 4-1, 5-3, 6-2, a meter lead on 2-3 |
| W3 | medium | 5-1 | Scope's parked probe lay under the fan grille and inside the fan base | look2_wires_flow 5-1 | fixed in 78fe2ba (parked left of the scope) |
| W4 | medium | 5-3 | Probe body hung over the GND post; its ground lead ran through the probe | look2_wires_flow 5-3 | fixed in 78fe2ba (probe leans to a clear side) |
| W5 | medium | any job | A locked job id (stale deep link) built half a bench: no case, the board on the bench floor, a script error | look2_wires_flow with 4-2 as the first job | fixed in 78fe2ba (falls back to the first open job) |
| W6 | medium | every job | The router is slow: one job about 40 s headless in the flow, so moving a probe reroutes for a noticeable moment in play (not measured in a window yet). A full flow run takes about 11 minutes | build/flows/look2_wires_flow.log | open, partly fixed (4a7efb5): cold routing 4-6.4 ms per job against a 5 ms budget; a probe move 4.7-13 ms against 2 ms |
| C1 | high | bench camera | A second button during a drag switched the drag (orbit to pan); a right drag that started on a part orbited (owner rule from GRID) | tests/camera_flow.gd fails on the old input code | fixed in 4a7efb5, test 533624c (12/12) |
| W7 | medium | every job | look2_wires_flow's "probe moved" state never moved the probe (the engine refuses an empty hole), so drag states were never checked | engine reply in the flow log | fixed in the flow (4a7efb5): moves onto a far part pin and asserts it moved |
