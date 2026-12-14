# Touch, phones and tablets (the 3D bench)

Status: written and checked from source on a desktop (Xvfb, the Compatibility renderer, an engine stand-in). **Not yet built for
Android or iOS, and never played with a finger.** The list at the end says what a device has to settle.

Code: `godot/look2/touch_layer.gd` (gestures), `godot/look2/mobile.gd` (what the bench asks the BLACKMETAL kit), the last section of
`godot/look2/bench_ui.gd` (the touch form of the interface) and of `godot/look2/workbench.gd` (Back, pause, focus).
Flow: `godot/tests/look2_touch_flow.gd` (finger events only, the phone form forced).

## Try it on a desktop

| | |
|---|---|
| `BM_FORCE_MOBILE=phone` or `tablet` | the phone or tablet form in a window (`--resolution 2400x1080`, `2560x1600`) |
| `BM_SAFE_AREA=120,0,0,60` | an imitated notch and gesture bar (left, top, right, bottom, window pixels) |
| `CB_TOUCH=1` | the touch keys with a mouse, without the phone layout |

A real touch screen on a desktop switches the touch keys on at the first finger.

## Gestures

| Finger | Nothing in hand (Select) | A part, wire end or lead in hand |
|---|---|---|
| tap | a click: bench keys, a box compartment, the closed case. On a part or wire: lights it | (lift, below) |
| drag | moves the view. From a box compartment: carries the part to the board. On the slide wire: the jockey | aims: the ghost and the ring sit 44 dp above the finger |
| lift | | puts it down where it aims (off the board: it stays in hand) |
| long press 0.45 s | on a part or wire: lights it; on the lit one: removes it (the right-click) | |
| hold still 0.25 s | | Wire tool, on a hole: the wire starts there; drag and lift at the other end |
| double tap | on the empty bench: the view as its key set it | |
| two fingers | drag moves, pinch zooms, twist turns; both fingers side by side moving up or down tilt | the same; what is in hand stays |

A wire can also be drawn tap, tap (each tap may be a drag to aim). A second finger ends what the first was doing without a click.

Keys that only a keyboard, the wheel or the right button had are on the touch bar, a column at the right edge shown while each
applies: Rotate and Value - / + (a part in hand), Value - / + and Remove (a lit part or wire), Jockey and Step (a slide wire), Volts
- / + (after a tap on the supply's VOLTAGE knob). The five views are behind the rail's View key. The rail's Menu key pauses.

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

DESIGN §6.2 was written for the 2D stall. On the 3D bench: no action ring (the touch bar has its keys), no loupe (the aim offset
and pinch zoom do its job; a loupe is the first thing to add if holes prove hard to hit), no two-finger twist to rotate a part
(the twist turns the view; Rotate is a key), one-finger drag never moves a placed part (the bench has no part move for the mouse
either).

## Not verified, needs a device

- Everything by hand: the 44 dp aim offset, the long-press and hold times, pinch and twist feel, tilt against pan.
- The Mobile renderer itself (Vulkan Mobile, and the Compatibility fallback on old GPUs): the look of the low and medium tiers,
  glow cost, the HDRI sky (an HDR texture: ASTC HDR support differs between GPUs), frame time with the lead ropes.
- The engine on a phone: it is a Node sidecar (`godot/sidecar/bridge.mjs`, nodejs-mobile on Android through core's `CbBridge`);
  nothing in this pass touches or tests it. iOS has no such path yet.
- The save on `focus_lost` writes a campaign with a half-built board; that was not run against the real engine.
- The idea cards, the repair cards and the exam slips at phone size (they use the same keys and type floor, but were not rendered).
- Real safe-area values, the screen keyboard over the prediction fields, and the kit's saves panel on a phone (Settings has a
  Saves key now; export and import go through the system's file picker, which a desktop cannot show).
