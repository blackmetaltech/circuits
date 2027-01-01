#!/usr/bin/env bash
# scripts/flicker-capture.sh <gpu|soft> <WxH> <out_dir> <frames> [VAR=VAL ...]: record <frames> consecutive frames of the game with
# Godot's movie writer (fixed 1/30 s clock, every frame a PNG in <out_dir>), for scripts/flicker-meter.py.
#   gpu : Forward+ on the NVIDIA GPU through PRIME on the real display, under the shared GPU window lock (as core/qa/gpu-shot.sh);
#         CAP_DISPLAY=:N uses that private X display instead (no lock), e.g. an Xvfb
#   soft: the Compatibility renderer on llvmpipe under Xvfb, LP_NUM_THREADS=4 (the only software path: there is no lavapipe here,
#         and the game always picks the low tier on Compatibility)
# Every run uses a throwaway save folder. Example (3-1, still bench, case open, powered, high tier):
#   scripts/flicker-capture.sh gpu 1280x720 build/flicker/3-1 150 CB_L2=job CB_L2_TICKET=3-1 CB_OPEN=1 CB_POWER=1 CB_QUALITY=high
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
MODE=${1:?gpu|soft}; RES=${2:?WxH}; OUT=$(realpath -m "${3:?out_dir}"); N=${4:?frames}; shift 4
rm -rf "$OUT"; mkdir -p "$OUT"
DATA=$(mktemp -d "${TMPDIR:-/tmp}/cb-flicker-data.XXXXXX")
LOG="$OUT/godot.log"
common=(env XDG_DATA_HOME="$DATA" CB_NOSAVE=1 CB_NOAUTOSAVE=1 CB_MUTE=1 CB_PRIMERS_SEEN=all
  SDL_GAMECONTROLLER_IGNORE_DEVICES=0x045e/0x028e SDL_JOYSTICK_IGNORE_DEVICES=0x045e/0x028e "$@")
movie=(--write-movie "$OUT/f.png" --fixed-fps "${CAP_FPS:-30}" --quit-after "$N" --resolution "$RES" --position 0,0)
cd godot
if [ "$MODE" = gpu ]; then
  if [ -z "${CAP_DISPLAY:-}" ]; then exec 9>/tmp/cb-gpu-display.lock; flock -w 600 9 || { echo "flicker-capture: GPU window lock busy"; exit 3; }; fi
  DISPLAY=${CAP_DISPLAY:-:0.0} VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/nvidia_icd.json __NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only \
    timeout "${CAP_TIMEOUT:-300}" "${common[@]}" godot --path . --rendering-method forward_plus "${movie[@]}" >"$LOG" 2>&1 || true
  grep -qE "Forward\+ - Using Device.*NVIDIA" "$LOG" || { echo "flicker-capture: NOT Forward+ on NVIDIA"; grep -m3 -E "Vulkan|OpenGL|Using Device" "$LOG"; rm -rf "$DATA"; exit 2; }
else
  LP_NUM_THREADS=4 timeout "${CAP_TIMEOUT:-900}" xvfb-run -a -s "-screen 0 ${RES}x24" "${common[@]}" \
    godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 "${movie[@]}" >"$LOG" 2>&1 || true
fi
rm -rf "$DATA"
n=$(ls "$OUT"/*.png 2>/dev/null | wc -l)
grep -E "SCRIPT ERROR|Parse Error" "$LOG" | head -3 || true
echo "flicker-capture: $n frames in $OUT ($(grep -m1 -oE 'Using Device.*' "$LOG" | cut -c1-60))"
