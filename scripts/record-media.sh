#!/usr/bin/env bash
# scripts/record-media.sh <clip|all>: re-record the site clips and README GIFs from this build, on the NVIDIA GPU, with Godot's movie
# writer (a fixed clock, so no dropped or doubled frames), in a 1280x720 window as the 0.7.0 clips were (the movie writer records at the
# project's 1920x1080 viewport whatever --resolution says, so a temporary godot/override.cfg sets the window size; removed on exit),
# scaled to the published size, then encoded so that
# nothing flickers that did not flicker in the game:
#   mp4 : x264 CRF 20, preset slow, yuv420p (not yuvj), a keyframe every 2 s with no scene-cut keyframes, +faststart
#   webm: VP9 constant quality (CRF 26, -b:v 0), the same keyframe interval
#   gif : 12 fps (every second frame of the 24 fps capture), ONE palette for the whole clip (palettegen stats_mode=full), ordered
#         (Bayer) dithering, which is fixed in screen space and so does not crawl, and diff_mode=rectangle (still areas stay byte-same)
# Clips (names = the files they replace):
#   job-loop  site/assets/job-loop.{mp4,webm} + job-loop-poster.jpg  3-1: the flash arrives, the case opens, 22 -> 100 uF, the test passes
#   dimmer    site/assets/dimmer.{mp4,webm} + dimmer-poster.jpg      testbed lamp dimmer: the knob turns, the strip brightens
#   wb-swap-3-1 wb-burn-1-1 wb-pick-1-1 wb-measure-2-1 wb-supply-2-3 wb-testbed-dimmer wb-testbed-fan   docs/readme/*.gif
# Check the result with scripts/flicker-meter.py (before/after numbers in docs/look2/FLICKER.md).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
W=build/media; mkdir -p "$W"
OVR=godot/override.cfg
[ -e "$OVR" ] && { echo "record-media: $OVR exists (not ours): stop"; exit 2; }
trap 'rm -f "$OVR"' EXIT
printf '[display]\nwindow/size/window_width_override=1280\nwindow/size/window_height_override=720\n' > "$OVR"

# name -> "seconds|env": the movie starts at the demo's "DEMO go" frame; seconds = clip length from there
declare -A CLIP=(
  [job-loop]="12.5|CB_L2=job CB_L2_TICKET=3-1 CB_DEMO=swap31"
  [dimmer]="9.3|CB_L2=testbed CB_TESTBED=dimmer CB_DEMO=dimmer"
  [wb-swap-3-1]="12.5|CB_L2=job CB_L2_TICKET=3-1 CB_DEMO=swap31"
  [wb-burn-1-1]="7.5|CB_L2=job CB_L2_TICKET=1-1 CB_OPEN=1 CB_DEMO=burn"
  [wb-pick-1-1]="6.4|CB_L2=job CB_L2_TICKET=1-1 CB_OPEN=1 CB_DEMO=pick"
  [wb-measure-2-1]="8.4|CB_L2=job CB_L2_TICKET=2-1 CB_OPEN=1 CB_DEMO=measure"
  [wb-supply-2-3]="7.4|CB_L2=job CB_L2_TICKET=2-3 CB_OPEN=1 CB_DEMO=supply"
  [wb-testbed-dimmer]="9.4|CB_L2=testbed CB_TESTBED=dimmer CB_DEMO=dimmer"
  [wb-testbed-fan]="7.5|CB_L2=testbed CB_TESTBED=fan CB_DEMO=testbed"
)
FPS=24

record() {   # name -> $W/<name>/f*.png from the DEMO go frame on
  local name=$1 spec=${CLIP[$1]} secs env n lead
  secs=${spec%%|*}; env=${spec#*|}
  lead=60   # frames before DEMO go (the demo waits 30 drawn frames; the movie writer starts at frame 0); trimmed below
  n=$(python3 -c "print(int($secs * $FPS) + $lead + 40)")
  # shellcheck disable=SC2086
  CAP_FPS=$FPS scripts/flicker-capture.sh gpu 1280x720 "$W/$name" "$n" $env CB_QUALITY=high
  local go
  go=$(grep -m1 -oE "DEMO go [a-z0-9]+ frame [0-9]+" "$W/$name/godot.log" | grep -oE "[0-9]+$" || true)
  [ -n "$go" ] || { echo "record-media: no DEMO go line for $name"; exit 1; }
  echo "$go" > "$W/$name/go.txt"
}

encode() {   # name -> outputs
  local name=$1 secs=${CLIP[$1]%%|*} go src
  go=$(<"$W/$name/go.txt"); src="$W/$name/f%08d.png"
  local nf; nf=$(python3 -c "print(int($secs * $FPS))")
  local cut=(-framerate $FPS -start_number "$go" -i "$src")   # the clip is cut to nf frames inside each filter (trim), so the
  # palette input of the GIF pass takes no frame limit
  case $name in
    job-loop|dimmer)
      local size=960:540; [ "$name" = dimmer ] && size=800:450
      local vf="trim=end_frame=$nf,scale=$size:flags=lanczos,format=yuv420p"
      ffmpeg -v error -y "${cut[@]}" -vf "$vf" -c:v libx264 -preset slow -crf 20 -tune film -g 48 -keyint_min 48 -sc_threshold 0 \
        -x264-params "aq-mode=3" -threads 4 -movflags +faststart -an "site/assets/$name.mp4"
      ffmpeg -v error -y "${cut[@]}" -vf "$vf" -c:v libvpx-vp9 -crf 26 -b:v 0 -g 48 -row-mt 1 -deadline good -cpu-used 2 \
        -threads 4 -an "site/assets/$name.webm"
      local poster=site/assets/$name-poster.jpg
      # the poster: the frame that best matches the current poster (the same moment of the clip), or the first frame if there is none
      if [ -f "$poster" ]; then python3 -I scripts/poster-match.py "$poster" "$W/$name" "$go" "$nf" "${size/:/x}" "$poster"
      else ffmpeg -v error -y -framerate $FPS -start_number "$go" -i "$src" -frames:v 1 -vf "scale=$size:flags=lanczos" -q:v 3 "$poster"; fi ;;
    wb-*)
      local gif=docs/readme/$name.gif pal=$W/$name/palette.png
      local vf="trim=end_frame=$nf,select=not(mod(n\,2)),setpts=N/12/TB,scale=800:450:flags=lanczos"
      ffmpeg -v error -y "${cut[@]}" -vf "$vf,palettegen=max_colors=256:stats_mode=full" "$pal"
      ffmpeg -v error -y "${cut[@]}" -i "$pal" -lavfi "$vf[x];[x][1:v]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
        -r 12 -loop 0 "$gif" ;;
  esac
  ls -la site/assets/"$name".* docs/readme/"$name".gif 2>/dev/null | awk '{print $5, $9}' || true
}

[ $# -ge 1 ] || { echo "usage: record-media.sh <clip ...|all>"; exit 2; }
names=("$@"); [ "$1" = all ] && names=(job-loop dimmer wb-swap-3-1 wb-burn-1-1 wb-pick-1-1 wb-measure-2-1 wb-supply-2-3 wb-testbed-dimmer wb-testbed-fan)
for nm in "${names[@]}"; do
  [ -n "${CLIP[$nm]:-}" ] || { echo "record-media: unknown clip $nm"; exit 2; }
  [ -n "${ENCODE_ONLY:-}" ] || record "$nm"
  encode "$nm"
done
