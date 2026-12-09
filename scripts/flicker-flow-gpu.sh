#!/usr/bin/env bash
# scripts/flicker-flow-gpu.sh <WxH> [VAR=VAL ...]: look2_flicker_flow on the NVIDIA GPU (Forward+, the high tier) in a real window on
# the display, under the shared GPU window lock (as core/qa/gpu-shot.sh). Not part of flows.sh (it needs the display). Frames go to
# build/flicker/gpu-<WxH> (FLICKER_OUT), the log to build/flicker/gpu-<WxH>.log.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
RES=${1:?WxH}; shift
OUT=$(realpath -m "build/flicker/gpu-$RES"); LOG=$(realpath -m "build/flicker/gpu-$RES.log"); rm -rf "$OUT"; mkdir -p "$OUT"
DATA=$(mktemp -d "${TMPDIR:-/tmp}/cb-flicker-data.XXXXXX")
exec 9>/tmp/cb-gpu-display.lock
flock -w 600 9 || { echo "flicker-flow-gpu: GPU window lock busy"; exit 3; }
cd godot
env DISPLAY=:0.0 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/nvidia_icd.json __NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only \
  XDG_DATA_HOME="$DATA" FLICKER_OUT="$OUT" SDL_GAMECONTROLLER_IGNORE_DEVICES=0x045e/0x028e SDL_JOYSTICK_IGNORE_DEVICES=0x045e/0x028e "$@" \
  timeout "${CAP_TIMEOUT:-900}" godot --path . --rendering-method forward_plus --resolution "$RES" --position 0,0 \
  -s res://tests/look2_flicker_flow.gd >"$LOG" 2>&1 || true
rm -rf "$DATA"
grep -m1 -E "^renderer" "$LOG"; grep -E "^FLICKER|SCRIPT ERROR|checks," "$LOG"
