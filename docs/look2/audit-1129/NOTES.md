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
