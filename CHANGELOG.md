# Changelog

All notable changes to CIRCUITS (called NODE until v0.1.0). The release workflow publishes the section whose heading contains `[x.y.z]`.

## Unreleased · rooms and devices (branch `claude/3d-pass`)
### Added
- Four rooms besides the workshop, each with its own light, bench top, view and things standing about: a field station on an island, a log cabin over a mountain valley, a repair stall on a night market street in the rain, and the electronics rack of an orbital station. The room changes with the chapter; Settings has a Room line that keeps one for every job.
- The testbed has twelve devices. New: camera flash timer, arcade button, adjustable supply, synth preamp, microphone preamp and function generator, each with two ways to break it. Each device stands in a room of its own.

## Unreleased · interface pass (branch `claude/ui-pass`)
The 2D interface says less at once. Nothing about the bench, the engine or the jobs changed.

### Changed
- Title: one key with a body (Continue, or Jobs on a new save) with one line under it. Testbed, Free bench, Settings and Quit are lines of a quiet list, each with one dim word. Settings is one line a setting, its value at the right.
- Ticket: the target is the hero. The band a check asks for ("10 to 20 mA") stands in large type with the measured value beside it, green or red once tested, and a drawn mark (open ring, tick, cross). Words that several checks share are said once. Body text is a step larger. The money, the stakes and "Checks itself while powered" are behind Details; How it works and Details are pinned at the foot, whole at every size (a phone cut them off).
- Result: what was paid is one large figure with the stamp beside it and one dim line that says what it is made of. The tool shelf's Buy keys are outline keys.
- Tool rail: three plates (Power and Test; the tools; Undo, Schematic, View, Menu), each key a drawing over one word. Test is the amber key while it is the next thing to press. Key legends are in the hover tips. A job's live settings (4-1: Mains, Load) stand on their own small plates and only on the jobs that have them.
- The mains safety card (4-1, R-6) is one step: a sheet over the bench with every line of it and one key. Once read, it reopens from the ticket's foot.
- Exams: the question, the boxes and Lock in are in the first view. Each unknown is one line with its box and unit; the givens are a small paragraph over it. The circuit is a thumbnail where there is room, and Drawing opens it large with every word of the brief. What is typed stays when the ticket is rebuilt.
- Tickets with many or long checks (3-2, 6-5, R-6) list them in two columns, the words and the band. A failure gives its reason in one sentence, the rest behind "Full reason".
- Phones: the ticket's links are behind a More key beside Fold, so the ticket is all content; an exam is answered on a sheet of its own; an idea card's picture takes the free height.
- The schematic is opaque, enlarged to the circuit, and a transistor's collector and emitter leads no longer run over each other.
- Idea cards: the step's title leads, Next is the one key with a body. The Saves panel wears the bench's look. The testbed card shows one list at a time, one line an item.
- The keyboard letters stand over the tool rail on the first job and while Alt is held.
- The parts box's "Drawer 1 / 11" is lettered on its plate.
- The repair card is headed by what the gadget does now; its make-it-safe list has drawn marks.
- Free bench, testbed, pause and the repair card: one key with a body at most; the rest are outline keys, links or list lines.

## [0.8.0] - 2026-12-19 · "Pocket bench"
The bench now runs on Android phones and tablets as a preview-quality port, and saves can be exported and imported. The Android build is debug-signed and has been tried by the owner on one phone only; expect rough edges.

### Added
- A new app icon: a lit green LED in a bone breadboard, on every platform.
- Saves you can move and trust: the BLACKMETAL kit is in. Settings has a "saves" button (key S on the settings page) to export every save as one `.bmsave` file, import one back (checked whole first, current saves kept), or return to an automatic snapshot. A damaged save file is repaired from a backup at start. The launch screen shows the BLACKMETAL banner, and the launcher's graphics options (`--bm-*`) are applied.

- Touch on the 3D bench, for phones and tablets (preview quality: tried by the owner on one phone; see `docs/look2/TOUCH.md`). A tap is a click and lights a part or wire; a long press on the lit one removes it. One finger moves the view; two fingers move, zoom, turn and tilt it. A part, wire end or lead in hand is aimed a little above the finger and goes down where the finger lifts; holding still with the Wire tool starts a wire. On a touch screen the keys are 48 dp or larger, a View key opens the five views, and Rotate, Value, Remove, Jockey and Volts keys show beside the board while they apply.
- Phones: the interface keeps clear of the notch and the gesture bar, type has a least size in dp, the ticket folds to its heading, and the title drops its Quit key. Android's Back closes what is open, then pauses the bench, and asks before leaving on the title. When the app goes to the background the bench pauses, an open campaign job is saved, and the frame rate is held down.
- The 3D bench's Settings has a Saves key (the same panel as the classic look's).
- A pause plate on the bench (Back, or Menu on a touch screen): Resume, sound, leave to the title.
- Continue on the title: the job (or the free bench) that was open comes back with its board, the opened case and the view. The work is saved when the app leaves the foreground, on pause, on leaving to the title, on closing the window, and every 20 seconds while the board changes.

### Fixed
- Phones: an idea card with a demo and a formula was taller than the screen, with Skip, Back and Next below the edge. The card is wider on a phone and its picture shrinks to fit.
- Phones: coming back to the app with an idea card open left the pause plate under the card, where Resume could not be pressed. The card gives way to the plate, and the bench runs again by itself when the app is back.
- Phones: a finger that was down when the app left is forgotten, so the next touch is not taken for a second finger.

### Changed
- Graphics tiers follow the renderer: SSAO, SSIL, volumetric fog and the reflection probe are only asked for on Forward+ (desktops). On the Mobile renderer the tiers are medium and low, a phone or tablet starts on low, depth of field is off and MSAA is 2x at most.
- The game's own files (progress and settings, bench builds, primer memory, look and quality) are written atomically with three backups.

## [0.7.1] - 2026-12-10 · "Flicker fix"
The bench no longer flickers while the camera moves. Nothing else changed.

### Fixed
- The parts box, the repair tag on the mat and the cassette player's door had surfaces on the same plane, so they flickered when the camera moved. They are now a fraction of a millimetre apart.
- High tier: the reflections on the mat, desk and board shimmered. They now come from one reflection probe over the bench, drawn again after a case or gadget opens or closes. The fog's grain on a still camera is gone.
- The repair gadgets' blinks and pulses (CD "no disc", television, handheld restart, pager, boombox) ran on the wall clock. They now run on the game clock, at the same rates.

### Changed
- The site's job clip and dimmer clip and the README animations are recorded again from this build.
- New test look2_flicker_flow and a flicker meter (`scripts/flicker-meter.py`). `scripts/flows.sh` runs 35 flows. Method and numbers: docs/look2/FLICKER.md.

## [0.7.0] - 2026-12-08 · "New Look"
The bench has a new look: leads lie like leads, every instrument and case is redrawn, and idea cards come before new ideas. Chapter 6 and seven repair jobs on old gadgets are in.

### Added
- Chapter 6, Op-Amp Alley, on the 3D bench: 6-1 Mic Preamp, 6-2 Sensor Buffer, 6-3 Studio Preamp, 6-4 Big Swing, 6-5 Thermostat, 6-6 Ramp and the exam 6-7 Summing Amp. Next job runs from 5-5 to 6-1 and on to 6-7. The engine gains op-amp and comparator models checked against datasheet tables, and a probe whose resistance follows the temperature.
- Chapter 9, Repairs, seven jobs on old gadgets, each drawn around its own board. Each has one fault, a wrong fix that stays broken and says why, and a gadget that works again when the fix is right. In a campaign they open after chapter 6.
  - R-1 cassette player plays slow: measure the motor and fix the part that sets its speed.
  - R-2 CD player is dark: measure the laser current.
  - R-3 television: read the safety card, discharge the tube and the filter capacitor, then fix it. The bench refuses anything unsafe and says why.
  - R-4 boombox: the right speaker is silent. Trace the signal against the good left channel and find the open coupling capacitor. The cassette door and the speaker cones are drawn.
  - R-5 handheld game: it plays, then dims and restarts when the sound comes on. The battery spring has corroded and drops volts under load; choose a steel or a gold spring.
  - R-6 video recorder (mains): read the safety card; the set stays behind the isolation box. The fuse has opened, and a shorted bridge diode is the reason. A glass fuse shows a gap and soot when blown. The front display shows a clock when the set is fixed.
  - R-7 pager: it stays silent. A boost converter makes its supply from a 1.5 V cell, and an open base resistor starves the switch. The message shows on its screen when it is fixed.
- Idea cards before every job that brings in something new (46 cards for chapters 1 to 6, and cards for each repair). Each draws values from the solver and has a live demo. "How it works" (I, or LT on a pad) shows them again.
- A stored charge in the engine: a capacitor keeps its volts after power-off until a discharge tool takes them away. Capacitor heat is current squared times ESR, so a good capacitor no longer smokes on inrush at 253 V.
- The bench tool ladder: the thermal camera and the scope's second channel join the condition dial.
- Ctrl+Shift+wheel on a part, or RT with LB or RB on a pad, steps its value by ten. Shift+wheel also works on a part in your hand.
- The supply's AMPS display shows the supply's own current.
- `make run SAVE=fresh` and `SAVE=continue` play on a separate save under build/fresh-data. `make run LEVEL=<id>` opens one job without touching a save. Makefile targets: run, test, flows, build, export, shots, clean, help.
- Tests: look2_wires_flow (every lead, wire and cable sampled against every solid), look2_repairs_flow, look2_ch6_flow, look2_pins_flow, look2_ticket_flow, look2_play_fixes_flow, primer_flow, look2_wirepix_flow. `scripts/flows.sh` runs 34 flows.
- The site has chapter 6 and a macOS download tile. The wiki has chapter 6 and the seven repair jobs, each with a picture from this build.

### Changed
- Leads are ropes. A lead settles under gravity on a worker thread, lies on the mat, crosses a case wall once at a guide and does not pass through an instrument, a case or a board. A lead you move keeps its old line until the new curve is laid. Jumpers on the board hop over parts.
- The instruments, cases and mat are redrawn: scope, supply and meter with faceplates and engraved labels, a parts bin with printed tabs, a lamp over the work. Each job has its own case colour. The testbed devices each stand in their own open shell, with the name on the front wall.
- The work view puts the board first: the open case is 38 to 41 % of the width, the scope's top line is in frame, the bin's tags clear the ticket. Key 1 shows the whole bench. Zoomed in so far that the bin leaves the screen, key 2 brings it back.
- The camera: the wheel only zooms, one drag does one thing, a window resize keeps the text size, and the camera never ends up inside or behind an instrument.
- The ticket scrolls instead of shrinking and stops above the parts bin. A failed check names the part, not the probe expression. A result shows under the checks. A distortion row reads in percent, a time row in seconds, a current in its own unit.
- The title is a plate over the bench. The live auto-check is not a TEST: a failed auto run costs nothing off the tip and never switches the power on.
- 4-4 and 6-6, your own bench, have a front panel of their own. Exam tickets carry a drawn card with every given on it.
- The TIP120 model meets the datasheet's minimum gain.
- A wheel over a placed part zooms; the part's value changes with Shift+wheel, so a zoom no longer changes a resistor unseen.
- Opening the ticket that is already open starts it over; Jobs says so when it brings an unfinished board back.
- Many job texts say what is on the board, in numbers the solver prints: 1-1's open line says which wire to take out, 1-3's joined net, the 5-4 and 5-5 causes, chapter 6 and the repairs.

### Fixed
- 2-2's distance answer locked on entry and could not be changed (H1).
- 4-2 and 4-4: a valid build failed Test with "couldn't get a steady reading" on rounding noise (H2, H13).
- 5-5 named a resistor of 568 kohm for an exam whose answer is 565 kohm (H14).
- Raw numbers in failure text ("2.87e-10 V") and wrong units ("1.04 %" for seconds, "kuA", "uA") (H3, H12, H15).
- Wires drawn in 1-3, 1-4 and 1-5 did not show in 3D (H4).
- IC pin rings sat under the chip body and a click landed on the wrong hole (H18).
- View keys were swallowed by an autofocused prediction field, and results hid below the ticket's fold (H22, H23).
- The 6-7 exam printed no input values, so its predictions could not be worked out (H25).
- R-5: the corroded spring could not be fixed, and the cause text blamed GND (H29, H30). R-4's live panel was green on a wrong fix (H32). R-6's Test did nothing before a reading, and a burnt fuse had no name in its tip (H39 to H43). R-7's panel said "Silent" after the pass and read 3.95 V instead of 3.29 V once the live clock passed 1 s (H31, H53). The meter's dash row shows when it has no reading (H54). A refusal shows inside the ticket (H52).
- Schematic labels sit clear of symbols and of each other.
- A fresh part fitted over one that arrived burnt turned burnt again through undo and redo.

### Known gaps
- No coach UI in the new look: the coach lines are not shown on any ticket (H51).
- The meter's range knob can only be reached in view 5 (H55).
- On R-5 and R-7 the "SERVICE TRAY" label is partly covered and the toolbar runs over the meter's buttons.
- On R-6 the scope's ground lead sometimes logs "no clean curve" while you drag it.
- Pad and touch were not hand-tested on the gadget jobs R-4 to R-7.
- No sound pass: nobody has listened to the new sounds, the R-5 beeper included.
- Chapters 7 and 8 are not built.
- The look sweep scored 43 views at a mean of 7.0 in round 4; 4-4, 6-6 and 6-7 were under 7 then, and round 5 changed them without a new score.

## [0.6.0] - 2026-11-23 · "One Bench"
All five chapters play on the 3D bench. The wallet buys something. The testbed has six devices.

### Added
- Chapters 4 and 5 on the bench: 4-1 Wall Wart (mains behind an isolation transformer; the safety card comes first), 4-2 radio rail, 4-3 Hot Regulator with a thermal camera (T), 4-4 your own 3.3 V rail, 4-5 exam, 5-2 LED strip, 5-3 NAND from parts, 5-4 synth preamp, 5-5 exam. Next job runs from 1-1 to 5-5. The classic 2D look is an option on the title.
- The condition dial ($15.00): the live bench runs any of a ticket's test conditions, such as 1-2's tired battery, so you can check before you test. Free on the testbed and the free bench.
- Testbed: a phone charger stage, a lamp dimmer (turn the knob with the wheel) and a relay timer, next to the torch, the weather station input and the fan driver. Each has two breaks.
- The relay clicks when it pulls in or drops out.
- A wire end on a bare pad is named (first, second or neither end) and ringed red on the board.
- With a wire tool, a click one hole off a leg snaps to the leg, and the rings show through tall parts such as 1-3's heater.
- A pad legend shows while the pad's ring is on screen.
- Tests: look2_ch45_flow (247 checks), look2_async_flow (7), testbed06.test (6), tip.test (10); look2_testbed_flow 36, look2_ch1_flow 129, look2_frame_flow 72. CI now also runs the classic stall flows.

- A macOS build: one universal app (Apple silicon and Intel), checked on a Mac runner. It is signed ad hoc, not notarised: the first launch needs right-click, Open.
- A new site at circuits.blackmetal.tech: a whole job in a clip, how a job goes, the six devices, the chapters, the free bench and the downloads.
- The wiki has a picture of each job and each testbed device. It says what is in the game now and what is planned and not built (chapters 6 to 8).

### Changed
- The title is a strip at the left with the bench behind it: Jobs, Testbed, Free bench. The showcase, the classic look, graphics, Cute and Sound are under Settings.
- Jobs and the testbed open into a closer work view: the case fills the lower half, the scope and supply screens the top. Key 1 still shows the whole bench.
- The thermal camera dims the room.
- The tool rail wraps to a second row instead of shrinking its text. Each key shows its shortcut as a keycap.
- The tip is 40 % of the fee, and each failed test takes a quarter of it. On 1-1 a failed test costs nothing. Nobody waits on 4-4, your own bench.
- Build cost moved off the money line: in Learner mode parts never leave the wallet.
- The 9 V battery sits two rows back, so its leads and pads show. Connector tabs near the edge sit in front of the pad and say + or minus.
- With a wire, lead or probe in hand, the pad name follows the cursor. From an untouched view the camera goes top-down; after you zoom or orbit it stays where you put it.
- A current keeps its sign where the sign matters (the galvanometer either side of balance) and shows its size where the band is all negative (1-2's battery).
- Right-click on a burnt part fits a fresh one in the same holes; its wires stay.
- The wheel changes a part's value only after the pointer rests on it, so a zoom that sweeps over a part leaves it alone.
- A testbed break lands paused, so Step shows the frame in which a part burns.
- The live simulation runs on a worker thread. 5-1 at 1920x1080 on an RTX 4090: worst frame 10.4 ms (15.1 ms on the main thread).
- The mains safety card is four short lines.
- 1-1's open line says what to do: fit a resistor in series with the LED.
- A failure line says right-click fits a fresh part. It said Ctrl+Z, which does not replace a part that arrived burnt.

### Fixed
- An unexplained $1.53 charge after Ctrl+Z: undo turned the customer's burnt LED into a fresh one, it burned again, and you paid for it.
- 1-2 showed three different currents for three LEDs in series, and a negative battery current.
- A relay switching a load on its contacts burned at pull-in (the engine billed it a power spike).
- Below 1280 px wide the ticket ran off the bottom and the tool rail ran off both sides.
- The failure text kept the first failed test's numbers through later tests.
- The hover tip kept a part's old value after a wheel step, and carried into the next job.
- The scope printed "us/div" for µs/div.
- After a pad was unplugged, the mouse lost hover until restart.
- Two testbed break texts were wrong: with 47 k the relay timer never pulls in at all (the break is now 470 uF, about 4.2 s), and a shorted emitter resistor saturates the transistor.
- 1-3 as it arrives said "v(out) ... not on the board yet". It now says the link wire joins OUT straight to IN and what to do.
- The testbed's phone charger ran 4-1's bench test by itself and said "Paid $15.00". The testbed never runs a ticket's test now.
- The wheel over the dimmer's knob zoomed the camera instead of turning it.
- The testbed showed parts of the free bench's 5-1 board on other devices: on the dimmer, a fan where the LED strip is, the microcontroller lead hanging off the bench, and 5-2's threshold keys.

### Known
- No human has played, listened to or held a pad on this build.
- The TIP120 model's gain is under the datasheet minimum (about 700 at 0.5 A against 1000).
- In the work view the meter is cropped at the right; its reading shows on the tip.

## [0.5.0] - 2026-11-23 · "Whole Chapters"
Chapters 1 to 3 now play on the 3D bench, with nothing left in the classic look. A testbed lets you break known devices on purpose. A customer waits, and guessing costs the tip.

### Added
- 2-2 Cable Fault, 2-4 Exam: Potentiometer, 3-1 Flash Timer, 3-2 Debounce, 3-3 Relay Pull-in and 3-4 Exam: Capacitor Bank on the bench, in campaign order. Each has its own case and parts: a slide wire with a jockey you move, a galvanometer, an arcade button, a relay that pulls in, capacitors with charge gauges.
- 3-1 and 3-3 arrive faulty. The flash's ready-light comes on at 0.22 s on a 22 µF capacitor. The relay never pulls in through 560 ohm.
- The wheel over a part on the board changes its value in place, and its wires stay. That is how 3-1 and 3-3 are fixed.
- Testbed (title menu): load the pocket torch, the weather station input or the fan driver with its working board. Break it on purpose, then pause (K) and step (L) time.
- A waiting customer: a pass on the first bench test earns a $2.00 tip, and each failed test takes $0.50 off. The ticket shows what the next pass would earn.
- With a wire, meter or scope tool in hand, every pad an end can go to shows a ring, and the pad under the cursor says what it is ("GND: ground, the supply's minus"). A playtester lost 20 minutes looking for the battery's ground lead.
- Tests: look2_ch23_flow (123 checks), look2_swap_flow (13), look2_testbed_flow (21), sfx_flow (42), tip.test (6), all in CI.

### Fixed
- The gamepad's A button pressed nothing on the title or in menus. A now accepts and B cancels.
- A testbed break that burns a part now shows the engine's explanation. Opening a new board clears the last scope capture and the smoke.
- The wiki said the workbench had no gamepad support. It now lists the pad, the value wheel, the jockey keys and the testbed.

### Known
- Below 1280 px wide, a long failure line can run off the bottom of the ticket.
- The testbed's torch burns in the first frame, so Step cannot show the current rising.

### Changed
- The scope's screen text is 16 px on screen at 1280x800. The sorting-box tabs drop the price line (it is on the hover tip). Numbers and their units no longer wrap apart on the ticket.
- The frame test also checks that the meter covers none of the supply's controls and that the scope and supply stand apart (55 checks).
- Sound: clicks are filtered noise instead of hiss, each cue has a short room tail, and repeats vary a little in pitch. No human has listened yet.
- Gamepad: the ring slows over anything it can act on, and the pad rumbles on power, a pass and a burn. No human has held a pad on it yet.
- Docs linked from the README no longer use the banned selling word. The app ids and the Windows publisher name are blackmetal.tech.

## [0.4.2] - 2026-11-23 · "Plain Words"
A text patch. The game, the site, the wiki and the release notes drop the selling phrases the owner banned (bible 09). They say what you do, and each sentence keeps its fact.

### Changed
- The tagline is "Fix broken electronics on your own bench."
- The parts' notes name the part instead: "A 1N4733A (7 ohm) moves a little", "An X7R ceramic capacitor loses capacitance as the voltage rises".
- The 4-5 and 5-5 debriefs open with "Beyond the textbook:" and name the 1N4733A and the silicon junction.

### Added
- `src/copy-plain-words.test.ts`: fails on the banned selling word and its forms in the locale strings, the in-game Godot strings, the README, this changelog, the site and the wiki.

## [0.4.1] - 2026-11-23 · "In Frame"
A patch: the default view shows every instrument, the meter's own face carries the reading, and the parts box has printed tabs. New GIFs from this build.

### Changed
- The default view (key 1) frames the device, the scope, the bench supply and the meter at 1920x1080 and at 1280x800. The meter leans back on its kickstand so the supply's displays stay in view.
- The meter reading is on the meter's face, in upright digits; before, the italic lean split them into two rows (2.76 read as 776 over C.16). The plate above the tool rail is a small mirror of it. A meter that is on with nothing to read shows 0.00 or OL.
- The sorting box has printed tabs on its compartments: the value large, the price small. It has only as many rows as the ticket needs.
- A plain CIRCUITS splash replaces the engine's logo at start.
- The low tier uses 2x MSAA. Its FXAA did nothing on the Compatibility renderer, so it had no anti-aliasing. Measured on a Ryzen 9900X iGPU at 1280x800, powered: 1-1 8.4 ms average (p95 9.7), 2-1 11.7 ms (p95 13.8).
- README and site: new GIFs of the sorting box, the supply keys, a measure-then-fix and a burn with its rush bill; shorter text.

### Added
- `godot/tests/look2_frame_flow.gd` (30 checks, in CI): the default view keeps every instrument in frame at both sizes.

### Tested
- Full local vitest: 124 files, 956 passed, 4 todo, 0 failed (352 s). Godot flows: look2_ch1 119, pad 13, save 4, frame 30, ch1_engine 164, ch2_engine 97, all 0 failed.

## [0.4.0] - 2026-11-23 · "On the Bench"
The bench controls live on the instruments, burnt parts hurt, and chapter 2's weather station and sealed box play on the bench. First passes at sound, gamepad and a Cute mode in the new look. Saves from 0.3.0 load unchanged.

### Added
- Chapter 2 on the bench: after the 1-5 exam come 2-1 (Kaya's weather station, which arrives reading low because its divider was sized without the ADC on it) and 2-3 (Tomo's sealed sensor module: measure it, then build its twin). Both have their own case, models and arrival lines. 2-2 and the 2-4 exam stay in the classic stall for now; the title says so.
- 2-1 and 2-3 refuse the bench until you have metered the device: measure first, then change things.
- A VOLTAGE knob on the bench supply: the mouse wheel over it sets the volts (0.1 V, Shift 0.01 V, Ctrl 1 V).
- A sorting box on the bench holds the ticket's parts, one compartment each, with a paper label (name, value, price); click to pick, wheel to change the value. Power and Test are keys on the bench supply (OUTPUT and TEST). The paper ticket is the only paper.
- The exam is marked on the ticket after a pass: what you said, what the bench measured, how far off; "Show the working" reveals the worked answer.
- Sound in the new look: procedural cues for the power switch, placing, wiring, removing, burns, a failed test, a pass and the pay. Sound on/off on the title. No human has listened to them yet.
- Gamepad (first pass): the left stick drives a cursor ring, A and B click, the bumpers turn the wheel, X powers, Y tests, the D-pad picks tools and views. Not yet tried with a physical controller.
- Cute mode in the new look, on by default: amber beads ride every wire that carries current, at the engine's speed and in the direction of the current. C or the title toggles it.
- `scripts/gpu-desk.sh`: hand play on a GPU-backed window at full frame rate, one window at a time.
- Tests: `godot/tests/look2_pad_flow.gd` (13 checks); `look2_ch1_flow.gd` now runs through 2-3 (115 checks); `src/sim/bench/ticket-cost.test.ts`.

### Changed
- A part you burn on a customer's job is a rush replacement: its price plus a US$1.50 courier, out of the pay. The ticket says so the moment it burns.
- Removing a part says which wires went with it, and Ctrl+Z puts them back. A wire end or meter lead aimed at a pad with no leg shows red before the click.
- The bench's flop limit covers the whole bench, not each test condition (systems review of the linear cost constants).
- The hover tip and meter reading sit on their own plate above the tool rail.
- A Windows (x64) build is published with the release, built from the tag and smoke-run under wine (not yet on a Windows machine). No macOS build this release: the CI export lacked the macOS template binary, and that failure also stopped CI's Windows build; the release workflow now treats macOS as best-effort.

### Fixed
- A part that arrived burnt (the torch's LED) was announced as a fresh burn, "LED burnt: too much current", when you powered a circuit you had wired right. The ticket now says the customer burnt it and how to swap it. Both looks.
- Clicking one pad and then another now draws a wire; only dragging worked.
- The 2-1 ticket showed the measured voltage as "3.27 W". Units now come from the engine.
- A long hover tip widened the tool rail past the window and pushed Power and Test off the left edge at 1280x800.
- The sorting box label read "Resistortrimmer" for the trimmer.

### Known gaps
- No human has played the new look, heard its sounds or held a gamepad on it. The hand play was an agent persona on a GPU window at full frame rate.
- 2-2 and the 2-4 exam, and chapters 3 to 5, are still in the classic look.
- At 1280x800 the left sorting-box labels clip at the window edge, and the bench supply's VOLTAGE knob is out of frame in the default view (key 4 shows it).
- Wire ends on legs hidden under tall parts are still hard to hit; replacing a part means re-wiring it.
- The schematic (Tab) shows node voltages, which gives the 2-1 reading away before the meter does.

## [0.3.0] - 2026-11-23 · "Workbench"
A new look: a 3D repair bench. Chapter 1 and the 5-1 fan repair play in it; chapters 2 to 5 stay in the classic 2D stall behind a labelled switch on both title screens. Saves from 0.2.0 load unchanged.

### Added
- The workbench: a lamp-lit desk with an oscilloscope, bench supply, multimeter and parts drawers, 3D parts (resistors with colour bands, LEDs that light, a PP3 battery, an aquarium heater, transistors, diodes), wires with stripped ends, a scope trace that runs live, smoke and scorch when a part burns. Camera views on keys 1 to 5; right drag orbits, wheel zooms.
- Repair tickets: 1-1 torch, 1-2 bike light, 1-3 heater, 1-4 toy car and 5-1 fan arrive as the customer's faulty device in a case. Open it, probe the old work, fix it, close it and hand it back. The customer's words and thanks are on the paper ticket.
- Burnt parts cost money: a part you burn is billed at its price and comes out of the job's pay (the ticket shows the bill). Parts that arrived burnt are free.
- Free bench: any part from the catalogue on an open board, the supply, scope and meter; save and load builds in three slots.
- Instrument-style controls: a paper repair ticket, a bench control plate with LCD readouts, a parts tray of labelled 3D renders, and a tool rail of keycaps.
- Quality tiers: high (RTX class: shadows, SSR, SSIL, fog, TAA and 4x MSAA), medium, low (integrated GPUs: Compatibility renderer, 75 % 3D scale, FXAA). Measured at 1920x1080 on an RTX 4090, high: chapter 1 powered 5.4 to 5.8 ms; 5-1 unpowered 7.5 ms, 5-1 powered and switching at 100 Hz 23 to 28 ms (the live simulation, not the GPU; measured with other work loading the machine). Ryzen 9900X iGPU, low, 1280x800, 1-1: 15.0 ms avg, 18.9 ms p95. A Graphics row on the title picks the tier and remembers it.
- Saves: chapter 1 progress and the wallet are saved after each job in the new look and continue next time; the new look and the classic stall share one save.
- A Quit key on the new-look title.
- The site (circuits.blackmetal.tech) shows the workbench, and a player wiki is generated from the game's own text (`src/wiki.ts`; a test fails when it is stale): every ticket, its specs, its parts and what a repair arrives with, plus the controls.
- Tests: `src/engine/repair.test.ts`, `src/engine/bench-memo.test.ts`, `src/look2-textures.test.ts`, `src/wiki.test.ts`, `godot/tests/look2_ch1_flow.gd` (chapter 1 end to end in the new look, 74 checks), `godot/tests/look2_save_flow.gd` (save and continue). CI runs both flows; the release smoke check now also opens 1-1 on the workbench.

### Changed
- Level search is about 17x faster on 5-1 and 2x on 4-4: the bench result is memoised exactly, and a board missing a part the specs measure fails without simulating. The whole test suite runs in about 7 minutes on 4 workers (was about 30).
- A bench on an incomplete board names only the missing parts (no rating lines, no smoke). The two 0-0 idle trajectory goldens were regenerated for this, in their own commit.
- Every 3D texture is mipmapped and VRAM-compressed; the screen-space roughness limiter is on.

### Fixed
- The meter read "-305 V" for -305 mV (the prefix was dropped) in both looks.
- From the hand plays: a click on a part's body as drawn finds it (clicks used to land 10 to 14 px low); wires and meter leads snap to the leg you aim at; the 1-5 exam can be answered on the ticket (one box per prediction, Lock in) and the ticket states the problem; the hand-back key sits under the PASSED stamp (key H); a bench verdict clears when the board changes; the tray arrows change the part in hand; resistor tiles show their wattage; the meter says why it has no reading.
- From the art and fun reviews: burnt parts are drawn as cold char on every surface (a burnt resistor kept its colour bands); the burn bill shows the moment a part burns; power and meter readouts no longer share one line on the free bench; the case tag and plates no longer glow under the lamp; the arrival tag leaves the desk once the case is open; the work camera shows more of the room.

### Known gaps
- Chapters 2 to 5 are not yet in the new look (classic only; 5-1 is the one showcase).
- No sound in the new look. No gamepad in the new look.
- The meter shows the instant value on a switching node (a bench meter averages).
- Four hand plays by an agent persona (1-1 to 1-4 won in one session, the 1-5 exam with 3 stars in the next); no human has played the new look.
- Wires onto legs under tall bodies (the exam's sources) can take several tries; removing a part removes its wires without saying so; the exam's marked working is shown only in the classic stall.
- The bench control plate, parts tray and tool rail still sit as a band of panels across the bottom of the screen (the art review's top finding); they should become objects on the bench.
- The burn bill is small next to the pay (a $0.04 transistor against a $10 job): it informs but does not yet hurt.
- 5-1 switching at 100 Hz costs 23 to 28 ms a frame on a fast desktop: the live simulation needs work before chapter 5 moves to the new look.

## [0.2.0] - 2026-11-22 · "Switches & Gain"
Chapter 5 (five tickets) and the fixes from the 0.1 play-test and screenshot review. Saves from 0.1.0 load unchanged (chapter 5 is simply unlocked by chapter 4).

### Added
- Chapter 5 "Switches & Gain", 23 tickets in all: 5-1 Fan Driver (a 5 V pin drives a 12 V fan through a transistor: forced gain, base resistor, the turn-off kick and the flyback diode), 5-2 3.3 V Gate (a MOSFET lighting a 12 V strip; the bench runs the threshold at its minimum, typical and maximum, then a reset with the pin floating), 5-3 Gate Builder (a NAND from diodes and one transistor, with 0.4 V logic lows, fan-out and a 1 mA sink), 5-4 Synth Preamp (a common-emitter stage, gain 8.5 to 11 at transistor gains of 100, 200 and 300), 5-5 EB: CE Amplifier (predict IB, IC, VCE and the gain, then build it; the slip works the card out, checks the silicon junction with the engine's own Ebers-Moll law and swaps beta for 300).
- Engine: a driven pin source (`SupplyDef` kind `pin`: level, output resistance, 100 Hz switching, a sine), tolerance conditions (`*tol`: Vt, beta at their datasheet minimum, typical and maximum), per-condition specs (`BenchPlan.only`) with the live switches knowing which condition they stand for, a winding resistance on the inductor (the fan), the textbook NPN, the LED strip and amplifier-input fixtures. A voltage kick on a transistor that was conducting a sample before is a failure that burns it.
- Plain-words explainers with the engine's own arithmetic for every designed failure of chapter 5 (first miss the cause, repeat the working); eight Codex pages (a transistor as a switch first); a 40-page notebook with a sliding index window.
- Front end: the fan (blades turn with the winding current), the LED strip, TO-220 transistors and FETs, C / B / E legs written under every transistor, customers' gadgets for chapters 4 and 5, the CE exam figure, a larger hand-drawn sketch and the star total on the chapter page.
- Tests: `src/engine/ch5.test.ts` (31), `godot/tests/ch5_engine_flow.gd` (46 checks through the stall UI), `godot/tests/drag_flow.gd` (one-frame drags), layout_flow now also audits the notebook's ticket cards, the customer and every coach slip; docs/API-CH5.md; chapter 5 screens in docs/screens/ch5.

### Changed
- The customer is fully readable (face and the paper or gadget in the hands) at 1920x1080 and 1280x800 and clear of every control.
- Map page ticket cards are 16 px or more with no overlap (the "locked" tag has its own corner); the chapter page's left side holds Wren's note, a large sketch of the chapter's idea, the star key and the stars earned.
- The coach slip never covers the perfboard: a long step writes on a slightly wider paper, then in a smaller hand (never under the text floor); a handheld slip sits lower.
- The scope's lead cables lie under the ticket chit instead of across its text.
- Version shown on the title: v0.2.0.

### Fixed
- After a burn and an undo the coach points at what limits the current (ticket 1-1: the resistor) instead of the power switch; after a 5-1 burn it points at the flyback diode. `burned` is a coach condition.
- A fast press-move-release in the shoebox always places the part: the press now finds its own row (it used to rely on an earlier motion event) and a single motion sample that leaves the box lifts the part even when it is steeper than the scroll rule.
- The headless smoke check (`CB_SMOKE=1`) waits by wall clock for the engine (up to 30 s), stops the engine before quitting and has a 90 s hard stop. The exported 0.2.0 build smoke-runs in about 2 s here (also with six busy loops and piped output), so no hang was reproduced; what could hang before was waiting a fixed number of frames, which headless runs unthrottled.
- A bench or live transient that keeps rejecting steps now ends in a convergence failure (a random 5-1 board made the 100 Hz transient crawl for minutes in the level search).
- The "burned" coach line names a voltage spike or heat as well as current for transistors and FETs.
- The 1-2 coach step is shorter so no step needs more than a handheld slip can hold.

### Known gaps
- Phone layout, a physical gamepad, a human listening to the audio, and Windows and macOS builds were not checked. The chapter 5 parts 2N2222A and BC547B are unverified catalogue rows (the manufacturer's site refuses scripted fetches), listed with the other campaign blockers.
- 5-4's THD is checked by the formal bench only (the scope's LOCK uses the gain). A notebook with 40 Codex pages shows 26 index tabs at a time.
- The three-star tolerance run on build tickets is still not built.

## [0.1.0] - 2026-11-22 · "Four chapters on Lantern Lane"
The first release: the stall, the circuit engine and chapters 1 to 4 (18 tickets). The game was called NODE until this release.

### Added
- Chapters 1 to 4: First Light, Divide & Measure, Charge, Mains & Rectifiers (Wall Wart, Zener Shunt, Hot Regulator, Bench Supply, Exam: Zener Regulator), with a mains safety card, an isolation transformer, a thermal camera and heatsink variants.
- `godot/tests/layout_flow.gd`: a layout audit of all 18 tickets at 1920x1080 and 1280x800 (bubble clear of GO, instruments, tin, exam card and perfboard; chit paper holds its text; coin total inside the window; shoebox names fit; reference designs on screen).
- `godot/tests/save_migrate_flow.gd` and `SaveMigrate`: a save folder from the NODE era is carried over on first start.
- `CB_SMOKE=1` headless check (title, then ticket 1-1: prints SMOKE OK); `scripts/release-local.sh`; the release workflow skips publishing when a release for the tag already exists.
- The version (v0.1.0) is shown on the title screen.

### Changed
- Renamed NODE to CIRCUITS: neon title sign, Godot project name and window title, package name, export presets, app id `tech.blackmetal.circuits`, README, docs, site. The repo slug `node-circuits` (engine id, saves, QA harness) and the local folder keep the old name for now.
- Layout: long messages on a handheld are a wide four-line card with its page counter in its own row (none needs more than two pages); the speech bubble sits above the customer's head in a band that touches nothing; the customer sits lower; the coin total stays inside the window; the key hints moved to the top of the board (desktop only); the board view zooms to the used region on seven small tickets; every chit grows to hold its spec (fee line dropped when it would not fit); no text under 16 px on screen; shoebox names step down in size, then use a short name.
- The V+ and GND brass bars on one row no longer cover each other's engraved names.
- The FIXED stamp hangs below the last line instead of over it.

### Fixed (play-test rounds before the release)
### Play-test round C3-1 (diploma student, chapters 2 and 3)
- Wires (rule unchanged and now shown): a wire joins ONLY at its two ends. A wire passing over or alongside another never joins it. `bench()` carries `crossings` (hop-overs, drawn as an arch over a gap) and `joins` (two or more ends on one hole: a silver solder dot); `addWire` / `wire` say "passes over another one: they do NOT touch", "runs alongside", "two wires end on the same hole: joined". Tests: `src/engine/c31.test.ts`.
- 2-2 / 2-4 null detectors (`LevelDef.nullCheck`, `src/engine/nullcheck.ts`): the jockey is swept on a copy of the board; a bench pass needs a true sign change of the galvanometer current. A dead bridge (zero everywhere, or one sign everywhere) fails with "The bridge has no balance ..." plus the likely miswiring (cell not across A-B, galvanometer not on the jockey / C); `scope().gauge` gets `slide: 'dead'`, `deadText`, and LOCK stays off; the coach says the same. "Balances at l" is only printed when a null exists. The slip's formula (`ticketCard().answers[].formula`) and the failure working follow the side R is wired on (`X = R (100 - l) / l` or `X = R l / (100 - l)`).
- 3-2: the "never crossed 2.5 V" text is computed from the scope's own sweep (the level OUT fell to, where it stood at the release) and explains the release path: the capacitor recharges through R plus the 10 k pull-up.
- 3-3: tau = L / R teaching (a bigger R rises faster but needs more volts) in the slow explainers and the pass note.
- Scope: RC / LR tickets (`TraceDef.mark63`) draw a dashed 63 % level and a time cursor with its readout (`trace.mark63 {level, final, t}`); the CH1 clip and DMM leads land with a magnet (1.7 pads, 2.3 on a handheld).
- Stall: chit moved clear of the scope readout, the customer bubble grows to fit its sentence, FIXED stamp stays on the chit, tray "more parts below" on an opaque strip, legible scope knob labels on a handheld, exam fields keep every key (echo-flagged or unicode-less), polar capacitor note fixed (the stripe leg is MINUS and goes to the LOWER voltage).
### Chapter 3 "Charge" (tickets 3-1 .. 3-4)
- Four tickets: 3-1 Flash Timer (an RC timer to 6.32 V at 1 s, with the scope probe's 10 Mohm as the hidden lesson), 3-2 Debounce (an RC filter for a bouncing arcade button, four bounce patterns, one crossing per press and per release), 3-3 Relay Pull-in (L/R with a 12 V and a 24 V rail: speed costs watts), 3-4 EB Capacitor Bank (series / parallel, Q = CV, U = 1/2 CV squared, charge sharing and the 12 mJ that heats the switch, with an energy ledger).
- The scope shows the transient as it happens: one sweep from power-on that forms over about three seconds of play and holds, against an amber TUBE (an exp ribbon or allowed windows) that turns green on LOCK; failing samples go red; a working TIME knob (click, wheel, `,` `.`) restarts the sweep on the new scale; a fading ghost of the last sweep; engine-side `scope().trace`, `src/engine/trace.ts`.
- Engine: capacitors / coils expand into the netlist, a time-controlled switch device (the bouncing contact, the charge-sharing switch), contact bounce patterns as bench conditions, fixed rails, an `energy` metric, capacitor vent rules that accumulate across live frames, plain-words explainers for the RC probe loading, the debounce filter, the coil and the capacitor exam, a relay armature and capacitor voltage in the live frame. Details and every deviation from DESIGN §2.8 are in `docs/API-CH3.md` and the level file headers.
- Stall: code-drawn electrolytic (stripe, a vent top that domes with the voltage and pops), relay with a clicking armature, charged can with a level gauge, exact capacitor, pull-up, logic chip, arcade button and knife switch on the board; nine new codex pages; chapter tab 3; the customer's line follows the passed state (the carry-over from chapter 2).
- Tests: `src/engine/ch3.test.ts`, `godot/tests/ch3_engine_flow.gd`, screens in `docs/screens/ch3/`.
### Chapter 2 "Divide & Measure" (tickets 2-1 .. 2-4)
- Four tickets on the engine and the stall, built to the chapter-1 standard (tickets with prices, plain-word fails, coach steps with anchors, exam slip with graded predictions and a debrief, codex pages, stars and fees): 2-1 Sensor Reference (a divider that has to count its 10 kohm ADC load), 2-2 Cable Fault (a metre bridge: slide wire, jockey, galvanometer, resistance box; the answer is a distance in metres), 2-3 Black Box (copy a sealed module with one source and a series resistance, tested at four loads), 2-4 EB Slide-wire Potentiometer (gradient, EMF, internal resistance; two balance marks).
- Engine: `match` and `answer` checks, bench-only test loads, per-condition jockey positions, `LOAD` fixtures, a `slide3` footprint, `accuracy` metric, `a|b` unlock lists (chapter 2 opens after 1-4 or the 1-5 exam), galvanometer needle in the live frame, coach conditions `link` / `shared` / `answered` / `jockey` / `shorted` / `supplyset`. Details and every deviation from DESIGN §2.8 are in `docs/API-CH2.md` and the level file headers.
- Stall: code-drawn slide wire with a jockey you drag (and nudge with keys, arrows and the wheel, 0.1 mm), galvanometer, sealed module, ADC chip, cable reel, resistance-box plug, rheostat, trimmer, dry cell; the bench supply gets voltage keys on 2-3; a crew slip for the 2-2 distance; the notebook map has chapter tabs; six new codex pages.
- Tests: `src/engine/ch2.test.ts`, `godot/tests/ch2_engine_flow.gd`.
### Novice play-test round N4 (impatient 13-year-old, handheld 1280x800)
- 1-5 is about the prediction, not the wiring: E1 and E2 arrive with their minus ends already soldered to the GND pad (`fixedWires`, ids fw1 / fw2, not removable: right-click says "soldered in place"); the player places R1 R2 R3 and draws 6 wires. The A and GND pads are engraved on their brass bars in large dark letters (GND with a ground symbol, A with a cyan ring); the sources read "E1 10 V" / "E2 5 V".
- The bench never tests a dark bench: GO with the power switch off switches it on (engine `runBench(true)` -> `autoPowered`; click, toast "the power was off: I switched it on"), tested in vitest and in the Godot flow.
- Wires: a Dijkstra fallback router crosses wires (hop-overs) and goes around legs and wire ends, so "no clean route ... draw it in two steps" is gone; pads take any number of wires; the two refusals no route can fix (same two pads already joined; an end under another wire's middle) have their own plain sentences. A drag that starts on a part's lead (between its leg and its body) always draws a wire; only the body drags the part. Finger-sized reach on handheld.
- Burn text is frozen at the instant of the burn (`live.notes`): adding a resistor afterwards no longer rewrites the note with the new resistor and the old milliamps (the "604 mA with a 220 ohm" note). Ctrl+Z (and replace) after a burn brings the part back fresh with the power OFF, so "Burned again" only fires once the power is on again. Undo / redo toasts are plain words ("Undid: placed the 470 Ω ¼ W resistor."); "Ctrl+2" typo fixed.
- Shoebox: one list of rows (value + watt rating on one line, price and stock under it), scrolled by wheel, drag and swipe (with inertia), thin track and fades; no paging tabs.
- Teaching: 1-3 says the heater is a fixed 50 ohm element needing 7.85 to 8.4 V and a required coach step has the player measure it with the DMM; the 1/4 W burn note explains P = I²R in the series resistor; the 1-2 tired-battery fail explains why a smaller resistor helps.
- Handheld (window under 1500 px wide, or CB_LAYOUT=handheld): all ticket, tray, part, notebook and toast text is raised to 16 screen px (`StallStyle.min_font`), bigger chit, 54 px tray rows, fatter leg and lead-tip reach, larger rocker hit area. Notebook: one tap opens it, Esc / the X / a click outside closes it, a click inside the book does not; Esc on the bench no longer opens it.
### Novice play-test round N3
- 1-5 "reads 0.00005 V": a circuit whose return net never reaches the GND pad is a floating island; the DMM reads between its two leads (6.67 V) while the bench measures from GND (only leakage). The bench now says "your circuit isn't tied to the GND pad" instead of a meaningless number (and hides the prediction truth), the meter notes a floating circuit, and the 1-5 coach has a "tie it to GND" step. Invariant tests: bench V(A) == DMM(A, GND) within 1e-6 relative on every 1-5 build.
- 1-4: the battery holder's terminals take the meter leads (red + / black GND side); the lead tips have a generous grab disc; the coach words match. The customer smiles and the car moves only on a passed bench (a held live band is a neutral "let's see" face).
- DMM LCD: four fixed digit cells (9.000 V, 5.320 V, 14.96 mA, 4.700 ohm), ghost segments aligned. Power: ON / OFF lamp word on the holder and a "Power off." toast.
- Plain words everywhere: no hole coordinates, wire ids or "wire(s)"; proper singular / plural. Tray: a "more" tab on the fold while parts hide below; the 1-2 bench-test tag no longer sits on the battery label. Codex: the critters' speed shows how much current flows (speed follows log current, spacing fixed: verified, DESIGN 5.2).
### Novice play-test round N2
- 1-5 exam: the printed problem slip draws the circuit (E1 10 V + R1 2 ohm, E2 5 V + R2 3 ohm into node A, R3 6 ohm to ground, A labelled); the slip stays on the bench as a card you can tap to reopen after "later"; the supply panel lists the textbook sources instead of a 0.0 V bench display; a CH1 clip anywhere on node A counts as clipped on A (it read 0 V on any pad but the brass one).
- Every message names parts ("the LED", "the 100 Ω ¼ W resistor", "LED 2"), never p1/p3. Burn text follows the live circuit and the teaching cadence (first burn: cause + KVL; repeat: worked formula); the 1-1 codex now teaches the LED's 2 V drop (14.9 mA, not 19).
- Coach names a burnt part; measuring steps are optional (1-1, 1-2, 1-3, 1-5) or required (1-4: the bench says "Measure it first"). FIXED tickets reopen to replay; the chit explains the payout. Shoebox scroll arrows. Title spacing. Script errors on the empty-ticket title/notebook path are gone (boot_flow test with an error trap).
### Added
- Project scaffolded from cobanana-core: engine, Godot front-end, CI, Android build.

### Known gaps
- Saves: a NODE-era save folder is copied to the new name on first start (nothing deleted); a copy that already exists is never overwritten.
- After Ctrl+Z of a burn the coach goes back to "flip the power switch" instead of staying on "add a limiting part".
- A very fast press-move-release (one frame) can drop a part drag; slow drags work. Seen under heavy load only.
- The scope lead and supply cable can lie across the chit text; a long coach slip (six lines) covers the bottom board rows; map chit text is under 16 px.
- No phone build, no gamepad pass, nobody has listened to the audio, no Windows or macOS build was run. Tolerance star not built. Chapter 4 has had no fresh tester.

