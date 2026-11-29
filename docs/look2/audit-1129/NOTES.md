# Notes for whoever picks this up (layer 0.7, audit 11-29)

Written by the game lead when context ran low. Exact state and the exact remaining list.

## State at hand-off

- Branch layer-0.7, pushed. Wire penetration fix committed and green (look2_wires_flow 282/282, flow-min 282).
- Lead shape work in progress, NOT in the router: docs/look2/audit-1129/wip-kinks.patch (stubs join the tensioned line, the inner
  60 % of each stub held, collide/fix/lift skip held points, relax after the lift). On 5-1 it took the kinks from 8 wires to 6 and
  the worst from 87 to 70 degrees with 0 penetrations, but one job went from about 40 s to 106 s headless, which breaks the flow
  timeout and would stall the game when a probe moves. Not committed to the router for that reason. The shape check in
  godot/tests/look2_wires_flow.gd flags a sawtooth (any wire) and a kink over 60 degrees in 10 mm (off-board leads only).
- Quick loop: `WIRES_JOBS=5-1 WIRES_VERBOSE=1 <scratch-XDG godot> res://tests/look2_wires_flow.gd` prints a `shape [...]` line per
  bad wire with its ends. Always run Godot with XDG_DATA_HOME on a scratch folder.
- Repairs engine (chapter 9: R-1 cassette, R-2 CD, R-3 television) is in src/ and pushed; docs/API-REPAIRS.md. No Godot front end yet.

## Remaining, in order

1. Wire shape (W2 in BUGS.md): get 5-1 to 0 shape failures, then the quick set, then a full run. Keep penetrations at 0.
   Watch the router's cost: one job must stay under about 60 s headless.
2. After-shot of 5-1 at 1920x1080 (same env as wires/before-5-1.jpg) and one of 4-1; commit under docs/look2/audit-1129/wires/.
3. make test (vitest, 2 workers) and make flows with a rebuilt sidecar (the repairs engine is in it). Nothing else in Godot while
   either runs.
4. Godot front end for chapter 9: REFS_CH9 in godot/stall/engine_bench.gd build_ref (the refs are in docs/API-REPAIRS.md and the
   lead's report), gadget models (CC0: Poly Haven portable_cassette_player with its wordmarks painted out, Television_01; the CD
   player built procedurally), the gadget query driving the animation, the CRT safety card and discharge tools, BENCH_JOBS.
5. Step 2 look benchmark (one job to 7 or better with the art director), step 4 chapters 6 to 8, step 5 audit sweep and hand
   play at four window sizes, step 6 gate (docs/PLAY-THIS.md, factory board line).

No tag, no release, no site or version change until the owner has played.
