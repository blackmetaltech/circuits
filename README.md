# 🔌 CIRCUITS: fix broken electronics on your own bench

**[Changelog](CHANGELOG.md)** · **[Design](docs/DESIGN.md)** · **[Status](docs/STATUS.md)** · **[The new look](docs/LOOK2.md)** · **[Wiki](https://circuits.blackmetal.tech/wiki/)**

Customers bring broken devices to your bench. Open them, measure them, swap the faulty parts, and hand them back.

> **v0.8.0.** A new look: leads lie like leads on the mat, and every case and instrument is redrawn. Six chapters (30 jobs) and seven repair jobs on old gadgets play on the 3D bench. A testbed of six devices lets you break them on purpose. Linux, Windows and macOS builds on the [releases page](https://github.com/blackmetaltech/circuits/releases/latest), and an [Android APK](https://github.com/blackmetaltech/circuits/releases/download/v0.8.0/CIRCUITS-0.8.0-android-debug.apk) (allow installing from unknown sources; it is signed with a debug key).

![A burnt LED is replaced and burns again on 9 V: the ticket bills the part plus a $1.50 courier](docs/readme/wb-burn-1-1.gif)

## Repairs on old gadgets

Four of the seven repair jobs, each with one fault. Measure before you replace anything.

![The four gadget jobs, each as it arrives, with the fault found, and fixed](docs/readme/wb-gadgets-sheet.jpg)

| | |
|---|---|
| ![](docs/readme/wb-gadget-R-7.jpg)<br>**R-7 Pager.** It stays silent. A coil makes the supply from a 1.5 V cell, and an open base resistor starves the switch. Fixed, the message shows. | ![](docs/readme/wb-gadget-R-4.jpg)<br>**R-4 Boombox.** The right speaker is silent. Trace the signal against the good left channel to the open coupling capacitor. |
| ![](docs/readme/wb-gadget-R-5.jpg)<br>**R-5 Handheld game.** It dims and restarts when the sound comes on. A corroded battery spring drops volts under load. | ![](docs/readme/wb-gadget-R-6.jpg)<br>**R-6 Video recorder.** Mains behind an isolation box. The fuse opened: find out why before you replace it. |

## On the bench

| | |
|---|---|
| ![](docs/readme/wb-flash-3-1.jpg)<br>**3-1 Flash timer, fixed.** The scope shows the charge curve crossing 63 % at one second. | ![](docs/readme/wb-testbed-dimmer.gif)<br>**Testbed: lamp dimmer.** Turn the knob and the strip current climbs from 0 mA. |
| ![](docs/readme/wb-wallwart-4-1.jpg)<br>**4-1 Wall wart.** Simulated mains behind an isolation transformer. The safety card comes first. | ![](docs/readme/wb-thermal-4-3.jpg)<br>**4-3 Hot regulator.** The thermal camera on: the regulator and the load glow warm, the spare stays cool. |
| ![](docs/readme/wb-strip-5-2.jpg)<br>**5-2 3.3 V gate.** A logic-level MOSFET drives the 12 V strip from a 3.3 V pin. | ![](docs/readme/wb-igpu-low-5-1.jpg)<br>**Low tier.** 5-1 in the Compatibility renderer at 1280x800. |
| ![](docs/readme/wb-swap-3-1.gif)<br>**3-1 Flash timer.** It arrives with a 22 µF capacitor. The wheel steps it to 100 µF, and it passes. | ![](docs/readme/wb-testbed-fan.gif)<br>**Testbed.** Pull the fan driver's flyback diode. The coil kicks to 2000 V and the transistor dies. |
| ![](docs/readme/wb-relay-3-3.jpg)<br>**3-3 Relay pull-in.** The relay never clicks. The customer is waiting, and a first-test fix earns a tip. | ![](docs/readme/wb-cable-2-2.jpg)<br>**2-2 Cable fault.** Slide the jockey until the needle sits on zero. |
| ![](docs/readme/wb-testbed-station.jpg)<br>**Testbed: weather station.** A divider brings 9 V down to 3.3 V for the ADC. Break it on purpose and watch the scope. | ![](docs/readme/wb-6-4.jpg)<br>**6-4 Big swing.** An op-amp drives a 20 V peak-to-peak sine from a 4 V signal. |
| ![](docs/readme/wb-pick-1-1.gif)<br>**Pick and place.** Take a part from the box. Drop it on the pads. | ![](docs/readme/wb-measure-2-1.gif)<br>**Measure, then fix.** 2.76 V before, 3.35 V after. |
| ![](docs/readme/wb-supply-2-3.gif)<br>**The supply keys.** VOLTAGE steps the bench supply. TEST runs the bench test. | ![](docs/readme/wb-sortbox-1-1.jpg)<br>**Passed.** Printed tabs on the parts box. |
| ![](docs/readme/wb-weather-2-1.jpg)<br>**2-1 Weather station.** It reads low. The meter's face says 2.76 V. | ![](docs/readme/wb-cute-2-1.jpg)<br>**Cute mode.** Beads ride the wires that carry current. |
| ![](docs/readme/wb-sealed-2-3.jpg)<br>**2-3 Sealed box.** Meter it, then build its twin. | ![](docs/readme/wb-hot-1-3.jpg)<br>**1-3 Hot resistor.** Power is heat. |
| ![](docs/readme/wb-tired-1-4.jpg)<br>**1-4 Tired battery.** The pack sags under load; the meter shows it. | ![](docs/readme/wb-preamp-5-4.jpg)<br>**5-4 Synth preamp.** A one-transistor stage on the scope. |
| ![](docs/readme/wb-exam-6-7.jpg)<br>**6-7 Exam.** Predict three voltages, lock them, then build. The bench marks your numbers. | ![](docs/readme/wb-title.jpg)<br>**The title.** Jobs, Testbed, Free bench. |
| ![](docs/readme/wb-1280x800-2-1.jpg)<br>**Steam Deck size** (1280x800). Every instrument in view. | |

## What you do

| | |
|---|---|
| **Take the job** | The ticket says what is broken and what the fix must meet. |
| **Open the case** | A repair comes with the customer's faulty board. Probe it first. |
| **Fix it** | Pick parts from the sorting box and wire them pad to pad. |
| **Power and test** | The bench test checks every spec with the power on. A burnt part is a rush order, out of your pay. |
| **Read why** | A failure names the cause with your circuit's own numbers. |
| **Sit exams** | Predict first, then build. Your numbers are marked against the bench. |

## The campaign

Six chapters are built (30 tickets), then seven repair jobs. Two more chapters are designed.

| Chapter | Teaches | Tickets |
|---|---|---|
| **1 First Light** | Ohm's law, series LEDs, power and heat, internal resistance, cells in series | Torch · Tail-light · Hot Resistor · Tired Battery · Exam: Two Batteries |
| **2 Divide & Measure** | Dividers, the Wheatstone bridge, the metre bridge, the potentiometer | Dimmer · Cable Fault · Bridge · Exam: Potentiometer |
| **3 Charge** | RC charging, time constants, debouncing, RL rise, capacitor energy | Flash Timer · Debounce · Relay Pull-in · Exam: Capacitor Bank |
| **4 Mains & Rectifiers** | Diodes, the bridge rectifier, ripple and C, Zener shunts, linear regulators and their heat, mains safety (simulated mains only) | Wall Wart · Zener Shunt · Hot Regulator · Bench Supply · Exam: Zener Regulator |
| **5 Switches & Gain** | The transistor as a switch (forced gain, flyback diodes), MOSFET thresholds and heat, diode-transistor logic, the common-emitter amplifier and its bias | Fan Driver · 3.3 V Gate · Gate Builder · Synth Preamp · Exam: CE Amplifier |
| **6 Op-Amp Alley** | Gain set by two resistors, a buffer for a weak sensor, bandwidth and slew, a thermostat with hysteresis, an integrator, a summing amp | Mic Preamp · Sensor Buffer · Studio Preamp · Big Swing · Thermostat · Ramp · Exam: Summing Amp |
| **Repairs** | Measure before you replace; follow a signal; voltage lost under load; why a fuse opens; stored charge and mains safety | R-1 Cassette Player · R-2 CD Player · R-3 Television · R-4 Boombox · R-5 Handheld Game · R-6 Video Recorder · R-7 Pager |
| 7 Tone & Resonance · 8 Oscillate *(designed)* | Filters, resonance, oscillators | |

Cute mode shows current as beads riding the wires. In the classic look, LEDs get faces.

## Honest by design

- A circuit simulator owns every number. The interface computes none.
- Exam targets stay hidden until you lock your predictions.
- The bench test fails with the power off. A floating circuit reads as floating.
- Mains is simulated only.

The front end is Godot 4.7. The engine is a deterministic TypeScript circuit solver, run through a Node sidecar.

## The classic look

The old 2D look is still an option under Settings on the title (chapters 1 to 5 only). The pictures above are all the new look.

## Run from source
```
git clone --recursive https://github.com/blackmetaltech/circuits   # core/ is a private submodule (cobanana-core): building needs access to it
pnpm install
pnpm bridge                              # builds the engine sidecar → godot/sidecar/bridge.mjs
godot --headless --path godot --import   # once, and after adding class_name scripts
godot --path godot                       # play
```
`make run` does all of the above and starts the game in a window (`make help` lists the other targets).
Needs Node.js 18+ and Godot 4.7.2. To just play, download a build from the [releases page](https://github.com/blackmetaltech/circuits/releases).

## Architecture
```
src/sim/mna/        circuit solver: stamps, DC, transient, device models (diode, LED, relay, switch…)
src/engine/         actions and queries, bench check, explanations, exam marking, coach steps
src/data/levels/    one file per ticket: parts bin, reference, fails, oracle numbers, deviations
godot/look2/        the 3D bench: workbench, instruments, leads, repair gadgets, idea cards
godot/stall/        the classic 2D stall: bench scene, scope, meter, notebook, part art
godot/tests/        one UI flow per chapter, driven headless
core/               cobanana-core submodule: bridge, saves, settings, layout, QA harness
```

| task | command |
|---|---|
| typecheck | `pnpm typecheck` |
| engine tests (oracles, goldens, levels) | `pnpm test` |
| regenerate goldens (deliberate rule change only) | `GOLDEN_UPDATE=1 pnpm test` |
| a UI flow | `godot --headless --path godot -s res://tests/ch5_engine_flow.gd` |
| screenshots and testers | `core/qa/README.md` |

## Saves
Settings has a "saves" button: Export saves writes everything into one `.bmsave` file (to move to another computer or keep a copy), Import saves brings one back after checking it whole and snapshotting what you have, and automatic snapshots can be restored from the same panel. The addon is `godot/addons/blackmetal` (shared kit, copied by `kit/sync.sh`; do not edit it here).

## Status and known gaps
- Hand play so far was by the build's own testers. Nobody has listened to the sounds, and pad and touch were not played by hand on the repair jobs.
- No coach lines in the new look. The meter's range knob is only reachable in view 5.
- Chapters 7 and 8 are not built.
- Details: the known gaps in [CHANGELOG.md](CHANGELOG.md) and [docs/PLAY-THIS.md](docs/PLAY-THIS.md).
