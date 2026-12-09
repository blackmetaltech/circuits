#!/usr/bin/env bash
# scripts/godot-xvfb.sh [godot args]: run Godot with a real (software) renderer for flows that read pixels, as a CB_GODOT stand-in for
# core/qa/run-flow.sh: drops --headless, runs under Xvfb at FLOW_RES (default 1280x720) on the Compatibility renderer (llvmpipe,
# LP_NUM_THREADS=4). There is no software Vulkan on this machine, so this is the low tier; the high tier needs the GPU (FLICKER.md).
set -u
args=()
for a in "$@"; do [ "$a" = --headless ] || args+=("$a"); done
RES=${FLOW_RES:-1280x720}
export LP_NUM_THREADS=${LP_NUM_THREADS:-4}
exec xvfb-run -a -s "-screen 0 ${RES}x24" "${CB_REAL_GODOT:-godot}" --rendering-method gl_compatibility --rendering-driver opengl3 \
  --resolution "$RES" --position 0,0 "${args[@]}"
