# Flicker (12-10)

Owner, 12-10: "a lot of flickering in many places", in the game and in the site's clips and GIFs. Owner, 12-06: "a lot of things
flicker, like the component boxes on the side". This page is what was measured, what caused it, what changed, and the check that
keeps it fixed.

## How it is measured
- **The meter:** `scripts/flicker-meter.py <frames dir | clip>`. Luma per pixel, and per frame:
  - **d2:** the mean |second difference in time|. A still pixel or a steady fade gives 0.
  - **blinks:** A-B-A blinks per 1000 pixel-frames. A pixel's two neighbours in time agree within 3 grey levels and the pixel is more
    than 6 levels off them: it left and came back in one frame. Smooth motion rarely does this; shimmer, z-fighting, dither and codec
    pumping do.
  - Also a 4x3 tile grid, the strongest period and `--heat out.png`, a heat map over the first frame.
- **Game frames:**
  - `scripts/flicker-capture.sh`: the movie writer, a fixed clock, from the real game.
  - `look2_flicker_flow`, which reads the viewport back.
- **Two phases per bench**, at a fixed 1/30 s:
  - **still:** the camera at rest.
  - **orbit:** the camera turning at 0.25 degrees a second (`CB_DRIFT`), about 0.15 px a frame at 720p, the speed of the camera easing
    to rest.
- **Why the slow orbit:** the faults below hide on a still camera and show the moment it moves. A fast orbit (3 degrees a second)
  measures mostly honest edge motion and could not tell them apart.
- **Renderers:**
  - The high tier (Forward+) runs only on the GPU: `scripts/flicker-flow-gpu.sh <WxH>`.
  - There is no software Vulkan on this machine, so the software path is the Compatibility renderer on llvmpipe under Xvfb. The game
    always runs that as the low tier.

## Causes, largest first
1. **Z-fighting: surfaces sharing a plane** (every tier; it shows only while the camera moves). The depth test picks a different
   winner per triangle each time the camera moves a fraction of a pixel.
   - **The repair tag on the mat.** Its top face and the ESD mat's top were both at y = 3.000 mm. In the 0.7.0 hero clip it blinks by up
     to 111 grey levels a frame.
   - **The parts box.** Its 3 mm floor's lip round the walls was flush with the mat top. This is the owner's "component boxes on the
     side".
   - **R-1's cassette door.** The glass lay on the frame's bevel and showed diagonal stripes.
2. **Screen-space reflections** (high tier). They shimmered on the rough mat, desk and board while the camera moved. Slow-orbit blinks
   per 1000:
   - with SSR off: 3-1 0.132 -> 0.056, free bench 0.145 -> 0.055;
   - tuning did not cure it: 128 or 256 steps, roughness quality, depth tolerance 1.0 left it unchanged, and depth tolerance 0.05 gave
     0.112.
3. **Volumetric fog temporal reprojection** (high tier). Its jitter is meant to be resolved by TAA, which has been off since 12-06, so
   it showed as grain on a still camera. Still d2: 3-1 0.040 -> 0.012, free bench 0.016 -> 0.000 without it.
4. **Wall-clock animation** in the repair gadgets. The CD "no disc" blink, the failing TV's flicker, the handheld's restart blank, the
   pager's pulse and the boombox cone and arc pulses read `Time.get_ticks_msec()`, so they stepped at random against the fixed-step
   recorder.

**Measured and not a cause** (3-1 and the free bench, GPU high, 1280x720): SSAO, SSIL, glow, the lamp's light size and shadows, the
moon's shadow, the shadow atlas (16/32 bit, quadrant subdivision), and no TAA together with no MSAA.
- 8x MSAA was slightly worse.
- TAA was much worse: still blinks 0.017 -> 0.498 on 3-1. It stays off.
- Not tested: whether the 12-06 sixteen-frame TAA blink of the parts box was the same flush floor (likely, since TAA's sub-pixel
  jitter is exactly what flips a z-fight, but not measured).

**Wanted motion, left alone:**
- the cute-mode current beads (the flow turns them off while it measures);
- R-1's reels, R-2's disc, 5-1's fan.
- The fan turns at 14 rev/s at full speed (`Fan3D.MAX_REV`, tuned for 60-144 fps), so at 30 fps it strobes; that is a sampling effect,
  not a fault.

## What changed
| Commit | Change |
|---|---|
| 03aa77b | The tag 0.1 mm over the mat; the cassette's glass surfaces drawn 0.3 mm back along their normals (`_sink_glass`). |
| d45356a | The parts box (and the repair bin) back where 0.7.0 had them, with a 3.4 mm floor whose top is 0.4 mm over the mat. Lifting the whole box moved its tags 2 px and broke look2_bench_frame_flow. |
| 87d72f7 | The parts-box floor inside the walls' footprint (0.4 mm in a side). It had always been 6 mm wider and deeper than the walls; raised it showed as a pale slab (art director). |
| c1a3a17 | High tier: one box-projected ReflectionProbe over the bench, rendered once, in place of SSR (a still of 3-1 differs by 0.98 grey levels on average; a few small warm glints go). The fog's temporal reprojection is off, the fog stays. |
| 143347e, 363c920 | The probe renders again after the case or gadget opens or closes (1.2 s after, when the lid has settled), by moving it 0.1 mm. Rendered only at load it kept the closed case's light on the opened case and the meter (3-1 frame 149: 1.10 grey levels over the case, up to 65). 143347e did it with 8 frames of render-every-frame, which filters less and lit the bench 2.8 levels brighter for 0.45 s; 363c920 replaced that. Now equal to a probe rendered with the case open (max 3 levels), no pulse. |
| 0211824 | The gadgets' blinks and pulses read a clock summed from `live()`'s dt; same rates. |
| 79f46b8 | look2_flicker_flow, `CB_DRIFT`, scripts/godot-xvfb.sh, scripts/flicker-flow-gpu.sh. |
| a613084, da1e167 | The site clips, posters and README GIFs re-recorded (scripts/record-media.sh, scripts/poster-match.py); again after 87d72f7 and 363c920. |
| 838f554 | The flow's orbit ceiling per renderer, R-1 apart (the testbed is covered). |

**Paused:** RepairDesk calls `gadget.live()` every frame and does not look at `Workbench.paused` (the scope's RUN/STOP, the only pause;
nothing sets `get_tree().paused`).
- So with the simulation paused, the gadget keeps animating: R-2's "no disc" keeps blinking (probed).
- 0.7.0 did the same on the wall clock, so this is unchanged. Whether a paused bench should freeze its gadget is open.

## Numbers: slow-orbit blinks per 1000 pixel-frames, 0.7.0 -> fixed
| Bench | GPU high 1280x720 | GPU high 1920x1080 | software 1280x720 | software 1920x1080 (fixed) |
|---|---|---|---|---|
| 1-1 | 0.497 -> 0.055 | 0.293 -> 0.037 | 0.252 -> 0.032 | 0.035 |
| 1-3 | 0.749 -> 0.064 | 0.725 -> 0.046 | 0.403 -> 0.038 | 0.037 |
| 3-1 | 0.334 -> 0.059 | 0.549 -> 0.046 | 0.250 -> 0.034 | 0.036 |
| R-1 | 1.142 -> 0.108 | 1.166 -> 0.093 | 0.526 -> 0.093 | 0.090 |
| free bench | 0.427 -> 0.059 | 0.207 -> 0.058 | 0.135 -> 0.030 | 0.031 |
| testbed (dimmer) | 0.296 -> 0.057 | 0.292 -> 0.044 | 0.076 -> 0.035 | 0.037 |

- **Still camera, GPU high:** d2 0.016-0.042 -> 0.000-0.018.
- **Still camera, software:** d2 0.000-0.019 in both builds.
- **Sources of these rows:**
  - "0.7.0" is master with only `CB_DRIFT` and the flow added.
  - The fixed GPU columns and the fixed software 1080p column ran before d45356a (the parts box lifted instead of the thicker
    floor); the 720p GPU run also possibly with the tag unrotated (fixed in 03aa77b before the 1080p runs).
  - The fixed software 720p column ran after d45356a.
- **Other jobs** (software 720p, fixed, sampled by hand):
  - R-3 and 6-1 are clean (0.007, 0.034).
  - R-2 (the spinning disc) and 5-1 (the fan) blink on a still camera too (0.61, 0.58): that is their wanted motion.

## The regression check
`look2_flicker_flow` is in scripts/flows.sh, run through scripts/godot-xvfb.sh: Xvfb, 1280x720, Compatibility, `LP_NUM_THREADS=4`.
- **Benches:** 1-1, 1-3, 3-1, R-1, the free bench and the testbed, each case open and powered, the live simulation on its worker.
  `FLICKER_JOBS` and `FLICKER_ONLY` choose others.
- **Ceilings,** set from the fixed build. Never raise one to make a run pass.
  - still: d2 <= 0.05, blinks <= 0.08 per 1000;
  - orbit: blinks <= 0.06 on software and <= 0.09 on the GPU high tier; R-1 <= 0.12 / 0.14, because its reels turn;
  - orbit: worst-tile d2 <= 1.0.
- **Settings checks** for the high tier, which only a GPU renders: no SSR, a reflection probe, fog without temporal reprojection, and
  the probe asked to render again after the case opens (staying render-once). Minimum 34 checks.
- 0.7.0 fails it on every bench on software (1-1 0.252, 1-3 0.403, 3-1 0.250, R-1 0.526, free 0.135, testbed 0.076).
  - The testbed is caught only since the ceiling went per renderer: the first single ceiling of 0.12 let its 0.076 pass. Run on the
    0.7.0 tree: `FAIL testbed: nothing blinks while the camera turns (0.076 <= 0.06 ...)`.

## Last full run
`scripts/flows.sh` after every change here: 35 of 35 flows pass (look2_flicker_flow 34, look2_bench_frame_flow 662,
look2_still_flow 25, look2_repairs_flow 494, look2_wires_flow 974).

## Pictures
- [flicker/hero-before-after.jpg](flicker/hero-before-after.jpg): the hero clip, frame 17, 0.7.0 and fixed. Below them, the tag in
  frames 17 and 18: in 0.7.0 it sinks into the mat for a frame; fixed, it stays.
- [flicker/ssr-vs-probe.jpg](flicker/ssr-vs-probe.jpg): 3-1, high tier, screen-space reflections and the probe that replaced them,
  for the art director's read.

## Site clips and README GIFs
`scripts/record-media.sh <clip|all>` re-records them from this build:
- **Capture:** the GPU, high tier, a 1280x720 window as the 0.7.0 clips had, the movie writer at 24 fps.
- **mp4:** x264 CRF 18, keyframe every 2 s, no scene-cut keyframes.
- **webm:** VP9 constant quality.
- **GIFs:** 12 fps, one palette per clip, ordered dithering, unchanged areas kept byte-same between frames.

A-B-A blinks per 1000 pixel-frames, 0.7.0 -> re-recorded (`scripts/flicker-meter.py`). A clip with a camera move is also given
after the move, because the move itself is motion and reads about the same in both.

| File | Whole clip | Still or after the move | Size KB |
|---|---|---|---|
| job-loop.mp4 (hero) | 1.255 -> 1.055 | start, frames 0-30: 2.679 -> 0.009 (worst tile 14.57 -> 0.10); frames 60-299: 0.140 -> 0.028 | 311 -> 1349 |
| job-loop.webm | 1.248 -> 1.019 | start, frames 0-30: 2.569 -> 0.017; frames 60-299: 0.128 -> 0.030 | 367 -> 1035 |
| dimmer.mp4 | 1.009 -> 1.187 | from frame 70: 0.139 -> 0.134 | 176 -> 773 |
| dimmer.webm | 1.029 -> 1.120 | from frame 70: 0.180 -> 0.154 | 247 -> 632 |
| wb-swap-3-1.gif | 6.024 -> 1.851 | | 3124 -> 2669 |
| wb-burn-1-1.gif | 8.366 -> 4.056 | from frame 36: 3.977 -> 1.124 | 2601 -> 2582 |
| wb-pick-1-1.gif | 9.728 -> 4.266 | from frame 45: 5.065 -> 0.379 | 2398 -> 2387 |
| wb-measure-2-1.gif | 3.277 -> 0.149 | | 1171 -> 412 |
| wb-supply-2-3.gif | 2.823 -> 0.099 | | 1108 -> 232 |
| wb-testbed-dimmer.gif | 6.724 -> 2.362 | from frame 36: 2.950 -> 0.507 | 2921 -> 2856 |
| wb-testbed-fan.gif | 5.988 -> 1.874 | | 1686 -> 863 |

- **Hero:** the 0.7.0 clip's still start blinked mostly on the repair tag (z-fight) and the low bitrate (about 200 kbit/s). In the
  new one the case region steps once by 1 grey level at clip frame 67 (the probe takes in the opened case) and holds.
- **Dimmer:** the video barely flickered before; what moves in it now is the knob, the strip brightening and the camera's move.
- **GIFs:** the old ones had a palette per frame and error-diffusion dither, which changes every frame; the mostly still ones
  (measure, supply) shrink to a fifth now that unchanged areas are not re-sent.
- **Posters:** the frame closest to the old poster (`scripts/poster-match.py`), so the poster keeps its moment.
- **Stills:** the site stills and README stills were looked at in a contact sheet, and `step-arrives.jpg` (the tag) and
  `step-fix.jpg` (the parts box) at full size. They were shot with a settled camera, which hides the z-fight, and look clean. The wiki
  stills (site/wiki/assets) were not looked at one by one.
