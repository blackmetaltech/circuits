#!/usr/bin/env bash
# scripts/shot.sh <WxH> <out.png|out.jpg> [VAR=VAL ...]: ONE GPU screenshot of the game through core/qa/gpu-shot.sh, in a throwaway
# save folder. Guard: the run never sees the player's own save (XDG_DATA_HOME is forced to a scratch folder; the script refuses to run
# if that folder would be the player's ~/.local/share). A .jpg target is converted from the PNG (quality 88, at most 2000 px wide).
# A job with its leads: scripts/shot.sh 1920x1080 out.jpg CB_L2=job CB_L2_TICKET=4-1 CB_L2_REF=1 CB_LEADS=1 CB_OPEN=1 CB_VIEW=2 SHOT_AT=9
#   (CB_L2=job is what opens a job; without it the shot is the title screen; a testbed device: CB_L2=testbed CB_TESTBED=<id>).
#   SHOT_DATA=<dir> (default build/shot-data, wiped per shot)  plus everything gpu-shot.sh takes (SHOT_AT, GPU_TIMEOUT, ...)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
R=${1:?usage: shot.sh WxH out.(png|jpg) [VAR=VAL ...]}; O=${2:?missing output}; shift 2
D=$(realpath -m "${SHOT_DATA:-build/shot-data}")
case "$D" in "$HOME/.local/share"|"$HOME/.local/share/"*|"$HOME"|"/") echo "shot.sh: refusing to use $D as the save folder"; exit 2;; esac
rm -rf "$D"; mkdir -p "$D"
export XDG_DATA_HOME="$D"
OUT=$(realpath -m "$O"); mkdir -p "$(dirname "$OUT")"
PNG="${OUT%.*}.png"
CB_PROJECT="$PWD" zsh core/qa/gpu-shot.sh "$R" "$PNG" CB_MUTE=1 CB_NOSAVE=1 XDG_DATA_HOME="$D" "$@"
if [[ "$OUT" == *.jpg ]]; then
  python3 -I - "$PNG" "$OUT" <<'EOF'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB')
if im.width > 2000: im = im.resize((2000, round(im.height * 2000 / im.width)), Image.LANCZOS)
im.save(sys.argv[2], quality=88, optimize=True)
EOF
  rm -f "$PNG"
fi
ls -la "$OUT" | cut -c1-120
