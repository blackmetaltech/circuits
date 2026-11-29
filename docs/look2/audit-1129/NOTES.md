# Notes for whoever picks this up (layer 0.7, audit 11-29, second pass)

Written by the second game lead when context ran low. Exact state and the exact remaining list.

## State at hand-off (branch layer-0.7, pushed)

- 4a7efb5: CableRoute.route is constructive (stubs, at most 6 nodes, cubic Bezier spans with shared tangents, waypoints over or
  round a solid, bumps over earlier leads; an XZ grid of solids; probe bodies outside the grid; a per-lead cache invalidated by
  dirty boxes; a fixed lay order with the probe cable last). wip-kinks.patch is obsolete.
- 533624c: camera rule and tests/camera_flow.gd (12/12; it fails on the old input code). In scripts/flows.sh, minimum 12.
- look2_wires_flow now also checks: bend radius >= 8 mm (3 mm chords), no turn > 90 degrees between segments, <= 6 control
  points (mesh meta "ctrl"), no zigzag on the mat, a cold routing budget (5 ms, at the "built" state) and a drag budget (2 ms over
  two real probe moves). The "probe moved" state now really moves the probe (the engine refuses an empty hole; before, it never
  moved). The flow's minimum (282) will rise once it passes: raise it with RAISE=1 after a green full run.
- Quick set 1-3,2-3,3-2,4-1,5-1,5-3,6-2 at 4a7efb5: 119 checks, 38 failed (log pattern: build/.. or rerun). 5-1 passes every solid,
  crossing and shape check. Cold routing 4-6 ms per job (was about 40 s). Collect + grid 7-24 ms per bench change (not per frame).
- Debug: CB_ROUTE_DEBUG=1 prints per-lead attempts, NODES and LINE, a brute-force hit check and a per-phase profile.
  WIRES_JOBS=a,b WIRES_VERBOSE=1 for quick runs. Every Godot run on a scratch XDG_DATA_HOME.

## Remaining, in order

1. Wire flow to green (W2 high, W1 regressed on two states, W6):
   a. Probe ground lead (1-3, 3-2, 4-1, 5-3, 6-2): bends 5.7-7.5 mm, kinks 65-139 degrees; 1-3 cuts part f1 by 0.5 mm. It is a
      20-40 mm lead between the probe collar and the ground clip; stubs are now capped at 30 % of the span. Look at its NODES with
      CB_ROUTE_DEBUG; likely the collar point sits too close to the probe body (start it 3 mm further out along -tow) and the clip
      end needs a lower, longer approach.
   b. Probe cable (3-2, 5-3 bends/kinks near the probe; 6-2 zigzag on the mat): side waypoints are made from line points shifted
      sideways by the box's extent; for a long thin wall that offset is large and lands next to the stub. Prefer "over" for walls
      lower than 6 cm, and never place a waypoint within (height difference) of the previous node horizontally.
   c. 2-3 meter lead kink 62 degrees at (-0.0045, 0.0564, 0.1159).
   d. 3-2 lead 4 into the case by 0.3 mm at mat level (y 0.0055): check _seg_hits' reduced top clearance against the case floor
      plate; the drawn line is sampled at 3 mm from the same nodes routed at 6 mm.
   e. Budgets: cold 4-6.4 ms against 5 ms; drag 4.7-13 ms against 2 ms (4-10 leads still rebuilt per move: check which with
      route_runs per key; meter leads end near the probe and are dirtied by the probe body boxes; consider dirtying only boxes
      that changed by more than 1 mm). Profile: hit test ~40 %, curve ~25 %, stubs ~15 %.
   f. Then the full flow (all jobs + testbeds), RAISE=1, and close W1/W2/W6 in BUGS.md with the numbers.
2. GPU after-shots of 5-1, 4-1, 3-2 and one testbed device under docs/look2/audit-1129/wires/. The env I tried
   (CB_L2_TICKET=5-1 CB_L2_REF=1 CB_PROBE=1 CB_OPEN=1 via scripts/shot.sh) showed the title screen: find the hook that opens a job
   in a shot (CB_L2=1 or CB_SCREEN, see core/qa/gpu-shot.sh callers and git log of before-5-1.jpg). Art-director read: "do these
   read as real bench leads"; iterate until yes.
3. make test (vitest 2 workers) and make flows (sidecar rebuilt 11-30 with the repairs engine; rebuild again if src changed).
4. Step 2, repairs front end (chapter 9: R-1 cassette, R-2 CD, R-3 CRT): nothing done. See the brief in the 11-30 task and
   docs/API-REPAIRS.md.
5. Step 3, concept primers: nothing done. Copy the pattern from grid look6 (src/level/primer.ts, godot/tests/primer_flow.gd,
   read only).
6. Step 5, look audit sweep and gate: nothing done. docs/PLAY-THIS.md not written. No hand-over.

No tag, no release, no site or version change until the owner has played.
