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


## Third pass (Kofi, 11-30): state at 351a3bf, pushed on layer-0.7

Quick set (1-3, 2-3, 3-2, 4-1, 5-1, 5-3, 6-2): 97 ok, 27 FAIL (was 81 ok, 38 FAIL). 13 of the 27 are timings, 14 are shape or penetration.

Done:
- Ground lead (chord under 15 cm): CableRoute.short_lead, one circular arc (radius >= 9 mm) bulging away from the probe body, 12 directions
  round the chord, 5 sags, 2 mm of air then 1.2 mm, the solids it plugs into crossed only within 12 mm. Falls back to the general router
  when no arc is clear and the lead is over 30 mm. Cost: about 0.1 ms per candidate arc; 1-3 needs about 100 candidates (a part f1 coil
  sits 3 mm from the collar) so it costs 5-18 ms there: the first thing to cut (try the last winning direction first).
- Half turn (CableRoute._swing): a lead that leaves a terminal more than 60 degrees away from the far end gets one node at the apex of
  a quarter turn (R 13 mm, wider if too tight), the facing side first, raised up to 25 mm over what stands there, then the other side.
  It is counted in the 6 control points. This is what the probe cable (leans to the player, scope behind) and the meter leads needed.
- A tall thin wall (device case side) is passed at its end (kind "corner"), not over its top. A span that climbs to a top gets no
  sag node (the sag node landed inside the wall). _seg_hits no longer reduces the top clearance (was the 3-2 lead 4 0.3 mm). MIN_R 11 mm.
- Workbench: sync_board splits "bench moved" from "a probe moved". A probe move rebuilds the probe's own leads only; the supply and meter
  leads are laid again after SETTLE_FRAMES (20) of stillness. The flow waits for that before it audits "probe moved".
- Shots: CB_L2=job CB_L2_TICKET=<id> opens a job (without CB_L2 the shot is the title screen); CB_LEADS=1 puts the probe and meter leads on.

Left, in the order I would take it:
1. 4-1 lead 0 (PSU lead, 7.5 mm bend at its start) and 2-3 / 5-1 residual bends: the waypoint loop (_waypoints, 8 attempts) still inserts
   "side" and "over" nodes from line points of the Bezier overshoot; on 4-1 it once climbed to 14 cm. Replace the retry loop for these
   leads by one planned detour round the instrument (its footprint corners), as the wall corner now does.
2. Visible: the swing loops out beyond the case wall (3-2, 4-1 shots); the 3-2 meter lead is a taut arc over the scope face; the 4-1
   blue lead has a hairpin near the right wall. Keep the swing inside the case footprint or let it hang down to the mat.
3. 5-1 probe moved: probe cable into the board by 0.17 mm along 199 samples (a sag node at board height); 4-1 drawing state: ground lead
   into f1 by 0.01 mm and a 6.8 mm bend (the general router took it: chord 59 mm).
4. Budgets: the drag budget cannot be met by cable + ground lead with this router (about 2-4 ms per lead when the search runs several
   attempts; 21 ms on 5-3). Options: route the cable with a cheaper first pass while the probe is being dragged, then the full one at
   the settle; or reuse the previous waypoints when the probe moved less than 2 cm. Timings above were taken at load average 60-80.
5. Then the full flow, RAISE=1 (not done: the quick set is not green, so no minimum was raised), and the items 2 to 6 of the earlier list.

### Full flow and tests at 351a3bf (machine at load 8, so these timings are real)

- look2_wires_flow (all 6 chapters + testbeds), 171 s: 459 ok, 69 FAIL of 528 checks (the 282 of pass 1 had fewer rules). Not green, so no
  minimum was raised and nothing was lowered.
  - 15 cold-routing budget misses: 5.1 to 11.1 ms per job (worst 6-2 11.1, 4-1 9.6, 6-7 9.9, 6-3 9.2); 5 ms stands.
  - 39 probe-move budget misses: 2.1 to 20.0 ms (worst 5-3 20.0, 6-1/6-3 17.7, 6-5 16.8, 4-3 15.9, 4-4 15.6, 6-6 15.4); 2 ms was a guess,
    but a probe move that costs 15-20 ms is a hitch, so it stands as a problem.
  - 15 shape / penetration / crossing: 4-1 lead 0 bend 7.5 mm (3 states) and ground lead 6.8 mm + f1 0.01 mm; 1-2 ground lead kink 67 deg
    (drawing); 2-3 meter lead 7.7 mm (moved); 4-4 ground lead 7.2 mm; 5-1 cable 7.2 mm and into the board 0.2 mm (moved); 5-2 cable 7.9 mm;
    5-5 cable 7.7 mm; ground lead and cable 0.6-1.3 mm apart on 6-1, 6-2, 6-3, 6-6 and 5-4 (wire being drawn vs ground lead 0.93 mm);
    jumper sawtooth on the wire being drawn 1-5 (7 mm), 2-1, 3-2, 3-4, 6-3 and w14 on 6-7 (the on-board hop router, not touched in this pass).
  - The testbed devices all pass (no FAIL line for them).
- make test equivalent (vitest with 2 workers, 144 files): 1115 passed, 4 todo, 0 failed; tsc: no errors. scripts/flows.sh: every other
  flow PASS (look2_ch1/ch23/ch45/ch6/swap/testbed/tools/pad/frame/async, sfx, save, camera 12/12, boot, stall, drag, ch1-5 engine, n5,
  layout 8710, save_migrate); only look2_wires_flow FAILED.
- The jumper (wire being drawn) sawtooth and the ground-lead/cable crossing at 0.6-1.3 mm are the next cheapest fixes after the budgets.


## Rope pass (11-30, Kofi): leads settled as ropes

Method as built (godot/look2/rope.gd, plumbing in workbench.gd `_route`, `_rope_tick`, `_rope_join`):
- CableRoute.route is only the first guess. A rope is a chain of 6 to 40 points (one per 16 mm, not 8-10 mm: the cost in GDScript would not
  allow more), fixed rest length = max(route length, chord x slack, a drop-to-the-mat course for long leads). Verlet, fixed step, gravity
  strong for the first 24 iterations then light, distance constraints (3 passes), a bending limit (the two neighbours of a point stay
  2 seg cos(th/2) apart; th at most 0.5 rad, the probe cable stiffest), ends pinned with a stub (one segment) along the terminal's
  direction, points pushed out of the solids' boxes grown by radius + 1.5 mm (a point that was outside leaves by the face it came through,
  so a wall 4 mm thick does not let a lead through), floor = mat, mat edge, static friction on a touched point, and a gap of 0.8 mm kept from
  the leads laid before it, span against span (where two cross, the later one goes over). The drawn line is a Catmull-Rom curve through
  the points, a point every 4 mm, clamped to the mat.
- Cost: the iterations run on worker threads (WorkerThreadPool group task, one batch per frame, 6 iterations per rope, a snapshot of the
  leads laid before it taken on the main thread, joined at the start of the next frame, so scheduling cannot change the result). The first
  guess of one rope per frame also runs there. The main thread only publishes meshes. A rope is frozen when two calls in a row move no point
  more than 0.6 mm, or after 192 iterations (marked `capped`; the flow fails on that). A moved probe keeps its cable's shape and the rope
  follows (a jump over 6 cm lays it again); only the probe's own cable and ground lead are live during a drag.
- The flow (look2_wires_flow) audits the settled state, has the new budgets (BUGS W6), a no-floating rule, a mat-bounds rule, and
  replaced "at most 6 control points" (a property of the old router) with "6 to 40 rope points". WIRES_DUMP=<dir> writes the settled leads
  and solids as JSON for plotting.
- Result: full flow 654 checks, 301 FAIL (was 528 checks, 69 FAIL before the pass; the extra checks are the new rules, so the numbers are
  not comparable). Budgets are met on most jobs (BUGS W6); the shapes are not: 98 penetration checks (0.0-0.9 mm, the drawn curve cuts a
  rim corner), 126 shape checks (bend radius, kink), 38 lead-through-lead (a lead laid again after its probe moved), 30 audits with a
  rope that never calms. The jumper (wire being drawn) sawtooth was not touched.
- GPU shots (docs/look2/audit-1129/wires/rope-*.jpg): leads lie on the mat, go over the rim once, no hairpins, no floating diagonals
  (4-1, 3-2, 5-1, 6-2, 4-1 with the probe). Not a yes: 6-2 red lead has a small S wiggle at the rim, 5-1 one lead runs along the rim top.
  A testbed shot with meter leads was not obtained (CB_METER on the testbed said "leads not placed").
- Next, in order: (1) rope solver quality at corners: the bending limit is applied before the collision pass, so a lead pushed round a
  rim corner is tighter than the limit: apply the limit after the collision pass or make the collision margin grow where the lead turns;
  (2) the rope that never calms (find which, print its per-point motion: the lead-lead push and the floor friction fight); (3) a lead
  laid again after its probe moved crosses the probe cable (the order of births: wake the later ropes before they rest); (4) the jumper
  sawtooth in the board hop router; (5) a testbed shot with meter leads.


## Rope pass 2 (11-30, Kofi): what was done, what was found, what is left

Commits 96336fc 4c24c76 1d2ea6c 0673c40 56576ea 94b3351. look2_wires_flow is NOT green: full flow at 94b3351 713 checks (the three chapter 9
jobs are in it now), 271 failed (penetration 97, bend radius 71, kink 32, not calm 31, rest frames 15, lead through lead 14, mat zigzag 4,
drag budget 4, sawtooth 2). Quick set 1-3,2-3,3-2,4-1,5-1,5-3,6-2: 147 checks, 90 failed at a38584f, 73 now. No flow minimum was raised.

Done (in rope.gd unless said):
- Collider: box edges are fillets (EDGE_R 9.5 mm; thin walls get rr + half the thickness), MARGIN 3 mm so the fillet stays outside the sharp box
  grown by the wire radius; a point that was outside last iteration leaves a thin wall on the side it came from; the drawn spans are collided at a
  quarter, half and three quarters (the push shared by the span's two points). Order per iteration: solids, other leads, friction, length, bend, a
  step cap (2.5 mm, shrinking after iteration 48), floor and mat edge. The mat box widens to a terminal off the mat (the scope's jack).
- Removed the pull to the neighbours' midpoint (STIFF): it kept every rope taut against the solids; 'never calms' fell a lot.
- Polish of the settled drawn line (rope.polish, after the hand is still for 4 frames): samples inside the margin pushed out, bends under the lead's
  radius rounded, runs on the mat faired in the plane. About 5 ms on a worker thread per rope.
- Flow: the drag check runs on a one-pin job (1-4); the leaves-the-mat box includes the two terminals (the scope's jack stands 5 cm off the mat, so
  no line could satisfy the old box within the 16 mm the rule leaves at the end; the no-floating rule is untouched).
- Jumper: CableRoute.hop closes dips within 26 mm and bridges crests within 32 mm; slack arc at most 1.4 mm (sawtooth gone except one spike on 1-5).
- Hooks (workbench.gd): CB_LEADS=1 on a testbed device (leads go on part pins: CB_METER placed nothing because the engine refuses an empty hole),
  CB_FRAMETIME prints wire work and wait for the rope threads, CB_DRAG_PROBE=1 moves the CH1 probe every 0.2 s.

Found and not fixed (the next lead starts here):
1. The probe cable and some leads still go THROUGH the 4 mm case wall at low height (penetration, 97 of 271). The first guess goes over the rim (often
   16 cm up, over an instrument); under gravity the rope falls on both sides of the wall and the points on the two sides are pulled together by
   the length constraint through the wall's 12 mm inflated band (per-iteration traces on 1-3 lead2 and 4-1). Ideas: make the rope longer where the
   first guess goes over a wall (rest length from the path at the margin, not the tight path), or hold the rope over the rim with a fixed point
   on the rim top until it has fallen on both sides, or collide spans as segments against the inflated box and push both end points along the
   span's own side of the wall (not the nearest face).
2. The case's rim is one box the size of the whole case top (the AABB of a ring mesh): leads must stay over the entire case. Splitting the ring into
   four bars would stop leads being forced to the top and is probably right (it is the audit's geometry too).
3. 'Never calms' (31): ropes at the iteration cap drift 1-2 mm per call (not a limit cycle: the step cap did not stop it).
4. Frame time: 5-3 windowed with a probe dragged, see BUGS W6; the batch cost is the span collision (3 samples) and the polish; reducing
   ROPE_ITERS while a probe is dragged, or splitting the 40-point ropes over two frames, is the cheapest next step.
5. GPU look: 6-2 and the testbed shot are not as good as rope-4-1.jpg (see BUGS W2); revert 96336fc and 0673c40 if the pass-1 look is preferred
   (the flow, jumper and hook commits stand alone).

## Rope pass 3 (11-30, Kofi): rim guides, no waiting for the rope threads

Commits 1cb8856 (guides and threads), bfd7dca (flow), then three fixes the flows caught, the flow minimum (781) and these notes. The
brief was two structural changes instead of a fifth round of tuning; this is what was built, what it did, and what it did not.

Built:
- A. Rim guides (look2/rim_guide.gd, Rope, Workbench._route). DeviceCase tags its four walls and four accent bands ("rim", rim_info()); the
  case was already floor + four wall boxes in the solids (the audit's "one box the size of the top" is not what the grid holds: the
  walls are 4 mm boxes, the lid on the mat is the big one). A lead with exactly one end over the case (footprint) has a guide: one rope
  point held on the top edge of the wall it crosses, a wire radius plus 3 mm above the wall, free to slide along the edge inside a window
  (RimGuide.choose: shortest terminal -> edge -> pin with the inside leg weighted 1.3, so the wall nearer the pin wins a tie; kept from
  one move of the probe to the next unless another is 15 mm shorter; RimGuide.pack: guides of one wall at least 4 x the thicker radius
  + 2 mm apart, each with its own window). The rope is two spans that share the guide and are solved against their own side only:
  Rope._grid_of(i) gives the outside span the case as one block (outer box up to the rim, 3.2 mm fatter than the walls) and everything
  that is not in the case, and the inside span the board, parts, bosses and four slabs outside the opening. The thin wall is in neither
  list. Block and slab edges are the rope's 9.5 mm fillets, and being 3.2 mm past the wall faces their fillets are one circle round the
  wall top: the lip. The first guess of each span is CableRoute.route on its own side (a steep stub at the guide made the router's half-turn
  loop, which the rope kept: the stubs at the guide are now 18 degrees above the horizontal). Inside span: first guess x 1.08. Points are
  4 mm apart for three segments each side of the guide and bend there as tight as 13 mm radius (Rope.LIP_R); the rest of each span is
  16 mm (outside) or 10 mm (inside). The probe's tail (where its cable starts) and the meter pen tail stay over the board, the probe
  picks the yaw that leaves 3 cm to the rim. A guide on a case that is gone is a plain lead (the rim is part of a rope's signature).
  Not guided: ground leads (both ends in the case), leads to a testbed device without a case, the chapter 9 gadgets (RepairGadget tags no
  walls; their shell is another agent's work in look2/repairs/, so leads into a gadget are ordinary ropes against its solids).
- B. Threads. The frame never waits. _rope_collect() publishes a batch only if is_group_task_completed; a batch in the air is left to
  finish and is published by the first frame that finds it complete. While one is in the air nothing touches a rope: _route queues its
  call (latest ends win) and replays it at the publish, _rope_bind notes the key and the mesh is shown at the publish, the tick launches
  nothing. A batch whose inputs changed after it took them is dropped (Rope.ver / in_ver). Workbench.rope_sync solves the same batches on
  the main thread in the frame: the flow's audits run in it (the same lines every run); the flow's budget() runs the threads and asserts
  main-thread wire work and rope_blocking_waits == 0, and reads workbench.gd to assert that wait_for_group_task_completion is called
  only in _rope_collect (after the completion test) and _rope_finish (teardown and the test hook only). Frame-path savings: a moved
  probe keeps its cable's mesh, and a bench lay-out builds a lead's mesh from its two ends (the rope's arrays replace it at once).
- C. Shape. The lip bend (above) and a 3 per cent floor on the step cap. By eye, on 6-2 and 4-1 with and without the polish (rounding
  and fairing of 96336fc and 0673c40, switched off for the shot only): with it the runs on the mat are straighter and the S wiggles
  fewer; 4-1's mains leads are straight with it and slightly wavy without. Kept.
- D. Rest. Max motion under 0.6 mm for two calls, or the last six calls inside a 0.3 mm box: the rope is put at their mean and frozen.
  The step cap now ends at 3 per cent (was 10) of 2.5 mm, which is what took the ropes that moved 0.8 mm a call to rest at 144 iterations.
  A lead laid again wakes the later leads whose boxes overlap (_rope_wake_after, unchanged). Never calms 31 -> 0.
- Short leads: a probe's ground lead is the router's one arc when one is clear (as before pass 2), else a rope of 6 mm points and
  at most 1.25 x its chord.

Numbers (this machine, load 3 to 9):
- Full look2_wires_flow, 781 checks (713 at the start of the pass; the new ones are the budgets' second stage and the two source checks),
  189 failed (271). By first fault: bend radius 58 (71), kink 52 (32), ground lead into a part 23 (12), lead through lead 14 (14),
  rest frames 14 (15), probe cable into the board 11 (new line: it was inside the case-wall count), ground lead into the board 4,
  mat zigzag 4 (4), sawtooth 2, floats 2, lead into the MCU 2, lead into the bench 1, lead into the case wall 1, frame budget 1, never
  calms 0 (31). Penetration in all: 43 (97), of them into the case wall 1 (probe cable 51 + lead 20 = 71). The best full run of the
  pass (before the last change of stub directions) was 173 failed; the change removed the small loop at the rim and cost 16 checks in
  the rest-frames and kink counts. The chapter 9 jobs fail only the generic rules (mat zigzag, ground-lead kink, bend, lead through
  lead: 13 checks in the last run); no lead goes into a RepairGadget solid in it.
- Quick set 1-3,2-3,3-2,4-1,5-1,5-3,6-2: 163 checks, 46 failed (147 and 73 at the end of pass 2; 90 at its start).
- Budgets with the threads (every job, final run): main-thread wire work while the leads settle 0.44 to 3.07 ms (limit 3: 5-1 misses by
  0.07), while a probe is dragged over up to 12 pins 0.48 to 1.23 ms (limit 2), blocking waits 0 on every job; rest within 36 frames in
  sync mode: 14 checks fail, the slowest job needs 55.
- Windowed 5-3 (RTX 4090, forward+, CB_FRAMETIME=8 CB_DRAG_PROBE=1, 1511 frames): 1 frame over 16.7 ms (it had under 2 ms of wire
  work), was 32 of 833; worst main-thread wire work 2.72 ms (limit 2: not met in the worst frame, most frames are far below), was
  3.6 ms + a 21 ms wait; blocking waits 0. The worst frames are the lay-out of the supply leads after the probe has been still for
  20 frames (_cables, 1.5 to 2.5 ms) in a frame that also publishes a batch (0.4 to 0.7 ms).
- GPU shots docs/look2/audit-1129/wires/guide-4-1, 3-2, 5-1, 6-2, 1-3, testbed-torch (CB_LEADS=1, ropes on the threads).

Shots, judged against rope-4-1.jpg (the look the manager approved):
- 4-1: about as good: the mains leads lie straight on the mat and cross the right wall once; inside they arch over the transformer
  (tall, the inside span is the first guess over the part), the probe cable makes a wide arc across the board. Not better.
- 3-2, 5-1, 6-2, 1-3: better than final-6-2.jpg (no long S across the board, no hook at the rim from the guide); the PSU lead
  crosses the back rim once in an arch. One small defect on all four: where the lead meets its clip close to the wall it goes steeply
  down and then up the clip, a V about 8 mm wide next to the rim (visible at full size on 3-2 at the red lead). It is the clip's
  upward stub against a lead that has just come over the lip; it is not a loop in the rope.
- testbed torch (probe and both meter leads): busy: the probe cable's inside span and the red meter lead loop on the board.
  Not a yes.
- Not a yes on the whole: rope-4-1.jpg had no probe; with the probe on, the inside spans are long (8 per cent over a first guess that
  hops over parts) and read as loops.

What is left, in order:
1. Bend radius (58) and kink (52): they are at the guide (the rope's points are 4 mm apart and the 3 mm chords of the audit see the
   turn of 13 mm radius over a 4 mm wall as 60 degrees in 10 mm) and on the first metres of a probe's ground lead. Both want the lip
   to be an explicit arc in the drawn line (replace the Catmull-Rom samples within 15 mm of the guide by a circular arc tangent to both
   spans), not more rope points. The dense points and the lip bend rule moved 1-3 from 9 to 7 failing checks and the full count by
   about 10, not more.
2. Ground leads (23 into parts, ~25 kinks): 30 to 150 mm leads between the probe's collar and a clip. The arc of pass 2 is used when one is
   clear; the rope is the fallback and zigzags at 6 mm points. A better start is a plane arc through the collar and the clip bent away
   from the parts under it, kept stiff.
3. Probe cable into the board (11): the inside span dips to the board between a probe's tail and the guide when the first guess runs
   over a part; give the span a minimum height over what lies under it.
4. Rest within 36 frames (14 jobs need 37 to 55 sync frames; the threads take about the same count of batches). More iterations per
   batch (ROPE_ITERS 6) would do it on the worker threads at no cost to the frame; not tried.
5. Drag budget: 2.7 ms worst frame against 2: split _cables() over two frames after the probe has been still, or re-lay only the
   supply leads whose boxes the probe's old and new body touched.
6. Chapter 9: no guides (RepairGadget tags no walls); a lead into a gadget is an ordinary rope against the gadget's solids. When the
   gadget's shell is final, tag its opening edge as "rim" and the same code applies.

## Repairs (chapter 9), 11-30 (Ingrid, game lead): state and what is left

Code: `godot/look2/repairs/` (RepairGadget extends DeviceCase; RepairDesk: gadget motion, the card on the right, R-3 safety and
discharge tools; RepairParts: capstan motor, optical pickup, anode cap; crt_screen.gdshader: test card, shrink, hum bars).
Hooks marked "chapter 9" in workbench.gd (job list, gadget as case, discharge tool on a pad click, first_open_ticket and
_ticket_open for "R-"), parts3d.gd (one dispatch line), engine_bench.gd (tickets, FLAVOUR, REFS_CH9, a refused delete says why).
Shot hooks: CB_REPAIR_SAFE=1 (the engine's dischargeActions), CB_REPAIR_TOOL=id,x,y, CB_SCOPE=x,y. Engine data checked once by
the domain engineer (8234b06: R-3 brief "just unplugged", tube step warns of charge soaking back, R-2 hand calculation).

Done: R-1, R-2, R-3 open from the job list after 6-7 (and CB_L2=job CB_L2_TICKET=R-n). Each arrives closed with its tag and
customer words, opens (cover to the front mat, door hinges up), measures on the bench meter at the engine's numbers, a wrong fix
stays broken with the engine's reason, the right fix works and the gadget shows it (reel speed from rpm, disc and LCD from the
laser current, the test card from B+). R-3: power refused before the card, every edit refused while plugged in, charged or
unchecked, one hand, HV probe / lead / bare wire from a pad to chassis, the meter check, a run charges it again (tube back to
25 kV). look2_repairs_flow 115 checks (flow-min 115). Shots and contact sheet in repairs/. Hand play in PLAYTEST.md.

Art read (Sigrid, on the first shot set): R-1 5/10, R-2 4/10, R-3 4/10 against rope-4-1 at 7.

### Pass 2, 11-30 (Ingrid): state at the commit after 8c2c908, pushed on layer-0.7

Done:
- Models: CC0 Poly Haven portable cassette player and television (docs/ASSETS.md, marks painted out, textures VRAM-compressed);
  CD clamshell procedural (nothing CC0 fitted). Pocket sizes checked in the flow. Board on a service tray beside the gadget,
  under a smoked hood while closed. Gadget shells stay router solids.
- Staging: closed = hero three-quarter camera on the gadget (RepairDesk.view_pose); open = gadget and board. Working: reels and
  counter turn; disc spins, LCD counts, lens glows; test card. Wrong fix: hum bars (screen and mirror); R-3 set turns round,
  mirror shows the picture. CB_REPAIR_WRONG shot hook.
- Leftovers: R4-R9 fixed (BUGS); title says six chapters "then old gadgets to repair".
- Domain points 4-9 and R7 in the engine (Anjali, 996b47e, 27c811a), primer query (6088feb).
- Idea cards: ConceptCard (repairs/concept_card.gd), data from `primer`; R-1 capstan/motor speed/follower, R-2 laser/sink,
  R-3 rectifier/ripple/stored charge before the safety card. Skippable, Back/Next, "How it works" replays.
- look2_repairs_flow 165 checks (flow-min 165). Shots, contact-sheet.jpg (pass 1 kept as contact-sheet-pass1.jpg), hand play
  of R-3 in PLAYTEST.md.

Art read pass 2 (Sigrid): R-1 6, R-2 5, R-3 6, idea cards 5. Target 7 not met. After it: card panel opaque, mirror glass matte
(the lamp washed the picture out), hum bars darker, EHT lead darker. Not re-scored.

Left, in order:
1. Art to 7 (BUGS R14): hood is a black slab in closed shots (make it tinted glass or move the tray out of the hero frame);
   cassette player grey on grey and lying on its back hides belt clip (tint, stand it up, door on the bottom hinge, brown tape
   between hubs); CD lid underside, sled and lens visible, disc metallic with rainbow only at glancing angles, LCD pale green;
   tube bell graphite black with a glass band, longer thin glass neck; UI over the tray in R-3 open; cards: a cutaway of the
   gadget's own part.
2. Engine text: R10 (average 348 V vs lowest 313 V), R11 ("BPLUS" on the ticket), R12 (0.000083 V), domain engineer.
3. R13 hover glitch after the discharge tool; R-2 solver does not settle at Re 10 and 12 ohm (Anjali).
4. Leads arc over closed covers (R3): wire routing, not repairs.
5. Wiki page and assets/jobs/R-*.jpg stills; site still says "six chapters" (site changes not in this brief).
6. Hand play of R-1 and R-2 by mouse this pass; pad and touch; other resolutions. Kenney and Quaternius not searched.

## Wires close-out (11-30, Kofi)

Commits 346676e (lip), 2ed95b9 (iterations), c716888 (ground arcs, wake, 16 iterations), 3211128 (look-ahead). Full look2_wires_flow: 781 checks, 164
failed (188 at the start, 189 after pass 3). Not green, flow-min not raised. By first fault: bend radius 54 (58), kink 38 (52), ground lead into a
part 26 (23), mat zigzag 20 (4), probe cable into the board 11 (11), lead through lead 9 (14), ground lead into the board 2 (4), floats 2, sawtooth 1,
case wall 1 (1), rest frames 0 (14), frame budgets 0 (1), never calms 0. Other flows: camera_flow 12, look2_testbed_flow 43, look2_repairs_flow 165, all pass.

Done:
- Lip. The first idea, an explicit arc tangent to both spans, did not work: the spans' tangent lines at 14 to 38 mm from the guide are skew and meet low, so an
  arc of 11 mm radius dipped into the wall (tried three ways, dropped). What worked: the legs of the lead over the wall stood 9 mm from its centre (4 mm wall
  face 2 + block 3.2 + wire 1.1 + margin 3), so the bend over the top could not be gentler than about 8 mm. RimGuide.LIP_D is 7 mm now (legs 13 mm out;
  5 gave 44 failed on the quick set, 7 gave 40, 10 gave 42). At rest Rope._lip_arc resamples the curve within 16 to 34 mm of the guide every 2.5 mm and fairs it
  (smoothing spline, end samples pinned, within 2.2 mm of the rope's own, clear of the wall top, face and band). It gave only a few checks on its own; the wider
  legs did most of it.
- Ground leads: two higher arcs (0.55 and 0.7 of the length) before the rope fallback. Small gain (ground lead into a part 5 -> 4 on the quick set).
- Lead through lead: a rope first published polished wakes the ropes after it. 14 -> 9.
- Rest: 16 iterations a batch on the worker threads, the rest tests per iteration (REST_MOVE and the 36-iteration tremor window scale with the call), and the
  collider look-ahead scales with the call (0.8 x 2.5 mm x iterations). The last one was a regression found by the flow: 12 and 16 iterations let a lead through
  the 3 mm wall of a repair gadget until the look-ahead followed. 19 to 32 frames on the quick set, none frozen.

Not done, with numbers:
- Mat zigzag rose from 4 to 20 (jobs 1-3 to 6-x, lead 0 and lead 4 from the supply, same place on the mat). The lead leaves a back-facing terminal, curves, then
  turns the other way to meet the guide: two changes of bend, an S. Fix to try: a turn cost in RimGuide.choose (prefer the wall whose normal lines up with
  terminal -> guide), or lengthen the stub. Not tried.
- Probe ground leads: 26 into a part, kinks and bends at 22 to 26 mm height, mostly in the "drawing a wire" state, where the jumpers on the board close every arc.
  1-3 f1 and 4-1 f2 are the lead's own plug-in part (a coil of 100 boxes; the router's own zone is 12 mm, the flow's 6 mm).
- Probe cable into the board 11 (0.2 to 0.8 mm at 18.7 to 18.9 mm height, 12 samples, "drawing a wire" and "probe moved"). Not tried: minimum height of the
  inside span.
- Item 6 and 7 of the list (testbed torch lead 0 into the case wall 0.6 mm, the V at the clip, the testbed meter lead loops, MCU leads) not touched.
- Shots wires/close-3-2.jpg and close-testbed-torch.jpg: no lead through a case or the board; 3-2 has a small loop at the red lead near the rim and the probe
  cable winds round the button; the torch shot still has loops on the board (red meter lead, lower left) and the probe cable runs down the front of the case.
  Not a yes.


### Lead decision after the close-out (Ingrid, 11-30)
One helper pass, as briefed. look2_wires_flow 781 checks, 164 failed (188). No lead crosses a case or the board by eye; the
penetrations left are under 1 mm. W1 low, W2 medium (visible: a loop on the red lead at the rim on 3-2, the red meter lead
loop on the testbed board, mat zigzag 4 -> 20 from the wider lip). The flow stays red and the gate report says so; nothing
was lowered. Repairs, primers and the sweep come first. If context is left after the playtest: one narrow pass on the mat
zigzag (turn cost in RimGuide.choose) and the two visible loops, nothing else.

## Hand-over pass (Ingrid, 11-30): FROZEN for the history rewrite. Exact state and what is left

Done and pushed (layer-0.7):
- Wires close-out, one pass: look2_wires_flow 188 -> 164 failed of 781, then 180 after the board-first camera (leads touch the
  smaller meter's jack). Not green, minimum not raised. W1 low (residue under 1 mm), W2 medium (loop on the 3-2 red lead at the
  rim, red meter lead loop on the testbed board, mat zigzag 4 -> 20 from the wider lip).
- Repairs: R10-R15 fixed (worst-condition result rows, RAIL not BPLUS, 0 V under 1 mV, capacitor heat i^2 ESR), R13 fixed; hood
  slab gone (tray and board hidden while closed), CD lid detailed. R14 art open. R16, R17 low.
- Idea cards: docs/PRIMERS.md (educator), engine `primers [id]` for 1-1..6-7 (46 cards, 39 demos, dense plot samples), shared
  card godot/look2/primers/ for chapters 1-6 and 9, primer_flow. Level text fixes (1-1 LED line, 5-1 base current, 6-1, 6-6,
  four hints that gave the answer). P1, P2 fixed; P3 low open (seen ids beside the save, not in it).
- Look audit: sweep1 (110 shots, sheets), AUDIT.md mean 5.1, no job >= 7 (art director scores rope-4-1 a 6). Fix pass A (A1,
  A2 high fixed; result card <= 450 px, ALL-CAPS gone, burn shows on the bench, shot hooks) and pass B (bin to scale, tags,
  board-first camera: case 41 % of the width, floor 38 % restored after a lowered-floor commit was reverted). Not re-scored
  (no second art round, by brief). A3 partly (card top-left, repairs keep a second card for the safety tools), A5 partly.
- QA (Bao, stopped mid-pass): all 33 jobs reach a pass in the flows; tests/result_check.gd checks each result against the
  engine's benchResult. Q1 high fixed (burnt LED came back on undo/redo). Makefile LEVEL= opens the job. 1464 teardown errors
  in ch1 gone. Q10 card label overlap fixed.
- Gate at 93d74f8: tsc clean, vitest 158 files, 1274 passed, 4 todo, 0 failed (2 workers). docs/PLAY-THIS.md drafted.

Left, in this order:
1. Q12 (high until disproved): a window resize 1920 -> 1280x800 shrinks the cards to about 11 px text. Seen on Xvfb, which has
   no window manager: confirm on the real display with a windowed run (scratch save) and fix with a check if real.
2. Finish the hand play: 2-3, 3-2, 4-1 (safety card), 5-3, 6-2 and the 1-1 pass by mouse; R-2 and R-3 replay; read the
   2560x1440 shot; run CLASSIC=1 once; pad by hand if the harness can.
3. Medium: Q8 gadget card over the instruments, Q9 3-2 ticket card covers the bin, Q11 a short orbit drag puts the camera inside
   the meter. Low: Q4-Q7, R16, R17, P3. Open: W2, A3, A5, R14 (art).
4. Gate: tsc and vitest again after 494e7b0 and 9fb8eff (the QA helper's full run timed out under load); scripts/flows.sh end to
   end (look2_wires_flow will fail, 180 of 781: report it); RAISE only flows that are green (look2_ui_flow is at 558, its runs
   give 650); a fresh-save start through the title with a scratch data folder (make run SAVE=fresh).
5. docs/PLAY-THIS.md: fill "Known rough" (wires flow red, art mean 5.1 and no job at 7, the open mediums above, pad not hand
   played, chapters 7-8 not built), and check LEVEL=R-1 there against the Makefile fix.
6. factory board/circuits.md line and the BOARD.md CIRCUITS row; push. No tag, no release, no site change until the owner plays.

## Hand-over pass, evening 11-30 (Ingrid, fresh lead after the history rewrite): state and what is left

Done and pushed (layer-0.7):
- Rebuilt the sidecar on the rewritten tree; tsc clean; vitest 158 files, 1275 passed, 4 todo, 0 failed (2 workers).
- Q12 (high) confirmed on the real window (xdotool resize on :0, card text about 12 px) and fixed at the root: fonts set
  through fs() keep their design size and a debounced size_changed handler applies fs() again (resize_flow, 12 checks).
- Q11 camera spring-arm guard (camera_flow 13); Q8 repair card placement (RepairDesk.card_rect, checked against the
  instruments at 16:9 and 16:10); Q9 ticket stops above the bin and scrolls, stray dash lines gone (look2_ui_flow 702);
  Q15 idea-card Next stays in one place (found by hand; primer_flow 115). Q13, Q14, Q16 logged; Q17 not a bug.
- look2_ui_flow minimum: it was already 650 before this pass (raised in an earlier commit); now 702 with the Q9 checks.
- Sizes: title, 3-2 opened, the 1-1 idea card, the 1-1 result and R-2 opened at 1280x800, 1920x1080, 2560x1440 and 3840x2160
  on the GPU (20 shots, read as sheets): no overlap or clipping except Q14 (scrollbar over the price, low).
- Hand play: fresh save from the title through the 1-1 idea cards onto the bench, case opened, a part placed, by real mouse on
  the GPU window. NOT played to a pass: 2-3, 3-2, 4-1, 5-3, 6-2, 1-1, R-2, R-3 (the playtester on the Xvfb desk passed none at
  about a minute per command). See PLAYTEST.md.

- Gate: scripts/flows.sh end to end: 28 of 30 passed; look2_repairs_flow failed on an R6 regression from my Q8 placement
  (fixed, 185 green on rerun); look2_wires_flow red as expected, plus a thread-wait regression from 436aa5f (Q18, fixed: both
  thread checks pass). Wires rerun: 180 of 781 failed, all geometry residue (W1, W2), no script or teardown errors. Flows
  after the Q18 edit reran on the final code (look2_ch1, look2_testbed, boot: pass). A fresh scratch save starts through the
  title by mouse; LOW=1 (Compatibility, AMD iGPU) renders the title with no script errors.

To do, not in this pass:
- Android: the native library must be rebuilt for the renamed Java package (tech.blackmetal.engine) before any Android build.
- Hand play every job to its result by mouse (gate item 2); the GPU-window harness used here (xdotool on :0, window capture at
  half size) is faster than the Xvfb desk; keys need the window focused.
- Open: W1 low, W2 medium (wires flow red), Q13 medium (R-3 safety card over the meter edge), A3, A5, R14 art; low Q4-Q7, Q14,
  Q16 (unconfirmed), R16, R17, P3. Chapters 7-8 not built. Art mean 5.1 against 7.

## Night pass 12-01 (Ingrid, game lead): what changed, what did not

Shipped on layer-0.7 (cfc5677..658dffc, pushed):
- Q13 R-3 safety card: a centred modal over a dimmed bench until read (repairs flow 185 -> 188 with size and dim checks; GPU stills at
  1280x800, 1920x1080, 2560x1440 in fixes/q13-*).
- Q23 Parts bin key when the bin is off the screen (camera_flow 13 -> 16); Q24 role tips for test points, rails and mains pads; Q25 the repair
  card says the bench passes by itself.
- From hand play: Q27 chips and op-amps drawn in the schematic, Q28 R-3 ticket stops above the working card, Q29 the hand key says the action.
- Hand play by input events on desk slot f: 2-3, 4-1, 5-3, 6-2, R-2, R-3 each to a pass (PLAYTEST.md, handplay3/). With 1-1, R-1, 3-2
  before, nine jobs are hand-played to a pass.
- Flows run tonight, all PASS: look2_repairs_flow 188, look2_ui_flow 702, look2_bench_frame_flow 562, resize_flow 12, camera_flow 16.
  Not run: the full scripts/flows.sh, vitest, tsc (no engine change tonight).

Not done (W2, medium, open): no rope change shipped. Wires flow 179 of 781 failed before, 180 after on the shipped head (rope code
unchanged; the classes move by a few run to run). The fair-route experiment made it 184 and was parked on local branch
w2-fair-route-experiment. Art read 3/10 on the shipped leads. Next, in order: the solver's thin-wall tunnelling (5-1 SortBox), the router
going round low parts instead of over them, stubs that leave pins low and toward their way, a turn cost at the rim guide; then a second camera
angle per case to separate "behind" from "through".

## Wires rest curve, branch wires-rest-curve (12-01, systems)

Leads' rest shapes are built (LeadCurve), the rope only moves between them (CB_LEAD_CURVE=0 keeps the old solver). Two rounds.
- Full wires flow: 180 failed on layer-0.7; 51 after round 1; 25 after round 2 (penetration 9, wire through wire 1, shape 15, budget 0).
- Other flows on the branch head: look2_ui_flow 702, camera_flow 16, look2_repairs_flow 188, look2_bench_frame_flow 562, resize_flow 12,
  look2_swap_flow 30, primer_flow 118, look2_ch45_flow 258, all pass; vitest 158 files, 1275 tests pass.
- Isolation box moved off the meter (R-3, 4-1 leads went 13.9 mm through it); the last-resort route never runs now.
- Not merged into layer-0.7: the merge rule asks for no penetration deeper than 1 mm. The meter leads on 2-3 and 5-3 go 3 mm and (2-3
  red) 17 mm into the meter's collision boxes, because the jacks sit 9.5 and 11.8 mm inside those boxes. Next: fit the meter's colliders
  to its tilted body, then merge.
- By eye still wrong: R-3 blue mains lead wraps the tray front; 3-2 probe cable loop outside the left wall; 5-1 MCU lead curl at the rim;
  R-1 black lead resting on the jumpers across the board.
- Round 3: the meter's colliders fit its tilted body (no lead end is buried in any box now; faces flush, rounded edges leave 2.6-4.1 mm);
  the wires flow names the deepest penetration sample. Full flow 26 of 781 failed, deepest penetration 0.58 mm (a wire being drawn into
  the bench mesh), budget 0, no last-resort route. All other flows and vitest pass. Merged into layer-0.7.

