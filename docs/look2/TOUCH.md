# Touch, phones and tablets (the 3D bench)

Status: the first APK was played on a phone (0.7.1 preview). The owner's words: the tutorial was nice, the breadboard controls
awful: "no easy way to connect two things with wire or select and delete a wire", "easier to view the board from above while
working, but two finger is weird, and rotation and translation are not canonical touch". This page is the answer to that. It is
checked from source on a desktop (Xvfb, the Compatibility renderer, a stand-in for the engine). **The new controls have not been
on a phone yet.** The list at the end says what a device has to settle.

Code: `godot/look2/touch_layer.gd` (gestures), `godot/look2/mobile.gd` (what the bench asks the BLACKMETAL kit), the last section of
`godot/look2/bench_ui.gd` (the touch form of the interface) and `Workbench.top_pose`, `wire_begin`, `wire_end`, `touch_target` in
`godot/look2/workbench.gd`.
Flow: `godot/tests/look2_touch_flow.gd` (finger events only, the phone form forced). Without `core/`: `scripts/touch-test.sh`.

## Try it on a desktop

| | |
|---|---|
| `BM_FORCE_MOBILE=phone` or `tablet` | the phone or tablet form in a window (`--resolution 2400x1080`, `2560x1600`) |
| `BM_SAFE_AREA=120,0,0,60` | an imitated notch and gesture bar (left, top, right, bottom, window pixels) |
| `CB_TOUCH=1` | the touch keys with a mouse, without the phone layout |
| `scripts/touch-test.sh` | the touch flow with no `core/`: headless, then drawn at 2400x1080 and 1080x2400 (`OUT=dir` keeps pictures) |

A real touch screen on a desktop switches the touch keys on at the first finger.

## The view

An opened case is seen **from above, north up** (view 5 on a touch screen, `Workbench.top_pose`): the board as large as the room
right of the ticket and above the rail allows, about 18 dp from hole to hole on a 2400x1080 phone. The view then moves the way a
map does:

| Fingers | |
|---|---|
| one, from an empty place | slides the view. The point of the bench under the finger stays under it |
| two | **one** thing until a finger lifts. Apart or together, or moving together: zoom about the point between them, and slide with them. Round each other: turn about that point, **only with Turn on** (the View key's plate; off by default) |
| double tap on an empty place | the view as its key set it (from above, after the case is opened) |
| the touch bar's **Top view** key | shown whenever the view is not the one from above: back to it, north up |

Nothing eases behind a finger (the camera's goal and its eased pose are set together). The two-finger gesture is named once both
fingers have reported and the pair has moved a slop and a half, from what it did most; what was waited for is caught up, so the
bench stays under both fingers. There is no two-finger tilt any more (it fought with the two-finger slide): the slanted poses are
the View key's Whole bench, Work, Scope and Device. A finger may zoom in to 7 cm (a hole is then about 45 dp); the wheel stops at 12.

The parts box is left of the case. On a phone it is partly under the ticket from above: slide the view, fold the ticket, or use
Work (or the Parts bin key, which shows while no compartment is on the screen). A part tapped out of the box in the Work view
takes the view to the board from above.

## Wires

No tool first. With nothing in hand (Select):

| | |
|---|---|
| tap a leg, a connector or a wire end | a wire begins there. Every pad an end can go to gets a ring, the first end a wide amber one, the tip says "Wire from V12: tap the other end", the touch bar shows **Cancel** |
| tap another | the wire is drawn, and the bench is back on Select |
| or drag from the first to the second, and lift | the same in one stroke. Between legs the wire follows the finger; a drag that ends on no leg drops the wire |
| tap anywhere else, or Cancel | drops it |
| tap the first leg again | drops it and lights the part or wire that leg belongs to (a small part is all legs under a finger) |

A finger means the **nearest leg within 24 dp** (a 48 dp target round every leg, connector and wire end; `PIN_DP`). On the leg
itself (half a hole) it is always the leg; further out a part body or a wire under the finger wins and is lit instead. A drag
that starts on a leg is a wire; a drag that starts anywhere else slides the view: the two never mix, and with a wire begun a
drag from an empty place still slides the view, and two fingers still zoom, so the other end can be far away.

The rail's **Wire** key is still there for several wires in a row (it stays down) and for an end on an empty hole (a tap on a
hole with no leg in reach). Meter leads and scope probes go on the same way: tap a leg, or drag to it and lift.

There is no aim offset for wires and leads any more (the 44 dp offset of the first build put the end on a hole the finger was not
on) and no hold-to-start. A part in hand still sits 44 dp above the finger, so the finger does not hide the ghost.

## Select, Delete, Undo, Redo

| | |
|---|---|
| tap a wire or a part body | lights it (plainly amber). A wire is at least 20 dp wide under a finger (`PICK_DP`), however far the view is |
| **Delete, Undo** (and Value - / + for a part with values) | hang beside the lit thing: above it, else below, right, left; they follow it while the view moves |
| tap an empty place | puts the light out |
| long press 0.45 s | on a part or wire: lights it; on the lit one: removes it |
| the rail's **Undo** and **Redo** | Redo is new (the engine's redo stack; Ctrl+Y or Ctrl+Shift+Z on a keyboard). It is grey with nothing to redo |

What the bench says (a wire drawn, refused as a short, dropped, an undo) shows on the tip plate at the top right for 3.5 s: a
phone's ticket is folded or far from the hand.

## The other gestures

| Finger | |
|---|---|
| tap | a click: bench keys (OUTPUT, TEST, the dial), a box compartment (the part is in hand), the closed case |
| drag from a box compartment | carries the part to the board; it goes in where the finger lifts |
| drag on the slide wire | the jockey |
| a part in hand: touch and drag, lift | aims 44 dp above the finger, puts it down (off the board it stays in hand) |

A second finger ends what the first was doing without a click (a begun wire stays begun). The drags and the lift of a finger that
went down on the bench are taken before the interface (`_input`), so a slide does not stop where the finger crosses a key
(equilibrium's `docs/TOUCH-LESSONS.md`, fact 3).

The touch bar, a column at the right edge shown while each applies: Cancel (a wire begun), Top view (the view moved), Rotate and
Value - / + (a part in hand), Jockey and Step (a slide wire), Volts - / + (after a tap on the supply's VOLTAGE knob). The views
and the Turn switch are behind the rail's View key. The rail's Menu key pauses.

## Phone form

- Keys are 48 dp or more and carry no keyboard legend. Type is 11 dp or more (a phone reports physical pixels, so the desktop's
  "16 window pixels" floor says nothing there).
- Everything stands inside `BM.safe_margins()`; the bench itself runs under the notch. The margins are read again when they change.
- On a phone the ticket has a Fold tab, and the title shows its keys without their lines. No Quit key and no classic 2D look on a
  phone or tablet (the classic stall has no touch input).
- Back: closes the quit question, the pause plate, the idea cards, the view keys, the schematic, puts the tool down, and with
  nothing open pauses. On the title it asks before leaving. It never quits by itself.
- App in the background (`BM.focus_lost`, phones and tablets only): the bench pauses behind the pause plate, an open campaign job is
  saved, `OS.low_processor_usage_mode` is on until the app is back.

## Graphics on the Mobile renderer

`project.godot` already selects `rendering_method.mobile="mobile"`. SSAO, SSIL, volumetric fog and the reflection probe are asked
for only on Forward+ (`Workbench.desktop_renderer()`); the Mobile renderer has the tiers medium and low, a phone starts on low
(one lamp shadow, 3D at 75 %, no depth of field), MSAA is 2x at most. Glow, the AgX tone map and the HDRI sky stay.

## Different from DESIGN §6.2

DESIGN §6.2 was written for the 2D stall. On the 3D bench: no action ring (the keys hang beside the lit thing, and the touch bar
has the rest), no loupe (the nearest leg in 24 dp is taken, the tip names it, and a pinch zooms about the fingers; a loupe is the
next thing to add if legs still prove hard to hit), no two-finger twist to rotate a part (Rotate is a key), one-finger drag never
moves a placed part (the bench has no part move for the mouse either).

## What is checked, and how

`scripts/touch-test.sh`: 86 checks, headless and drawn by a software renderer at 2400x1080 and 1080x2400, with real
`InputEventScreenTouch` / `InputEventScreenDrag` events and the bench's own picking and camera. `scripts/touch-stub` stands in for
core's addon: a board (ticket 5-1's reference build from `look2/fixtures`) that takes wires, removals, undo and redo, and no
simulation. So it proves: the point under one finger and between two stays there (to 3 px), a pinch neither turns nor tilts, the
turn switch, tap-tap and drag wires and each way to drop one, the 24 dp reach, a tap 12 dp off a wire lighting it, Delete, Undo
and Redo, the keys beside the lit wire being on screen and off it, a part from the box. It does not prove anything the engine
decides (a refused short, a wire's routed path with corners, the words of its notes) or anything about a real finger.
The game is locked to landscape; 1080x2400 is run only to see that nothing depends on the shape.

## Not verified, needs a device

- Everything by hand: whether 24 dp is the right reach on a crowded board (too wide and a slide over the board begins a wire, too
  narrow and legs are missed), the slop before two fingers are named, the catch-up at that moment, the long-press time, the
  44 dp offset of a part in hand, whether Delete and Undo beside the lit thing get in the way.
- Small parts whose body is all legs at 18 dp a hole (an LED, a TO-92): a tap begins a wire; lighting them takes the second tap on
  the same leg, a long press, or a pinch in first. A device will say whether that is found.
- The engine with these paths: `redo`, a wire refused as a short while begun by a tap, wires whose path has corners.
- The Mobile renderer itself (Vulkan Mobile, and the Compatibility fallback on old GPUs): the look of the low and medium tiers,
  glow cost, the HDRI sky (an HDR texture: ASTC HDR support differs between GPUs), frame time with the lead ropes.
- The engine on a phone: it is a Node sidecar (`godot/sidecar/bridge.mjs`, nodejs-mobile on Android through core's `CbBridge`);
  nothing in this pass touches or tests it. iOS has no such path yet.
- The save on `focus_lost` writes a campaign with a half-built board; that was not run against the real engine.
- The idea cards, the repair cards and the exam slips at phone size (they use the same keys and type floor, but were not rendered).
- Real safe-area values, the screen keyboard over the prediction fields, and the kit's saves panel on a phone (Settings has a
  Saves key now; export and import go through the system's file picker, which a desktop cannot show).
