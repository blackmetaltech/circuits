#!/usr/bin/env bash
# scripts/resume-test.sh [WxH ...]: leaving and coming back (godot/tests/look2_resume_flow.gd) without core/ and without the engine.
# Builds a throwaway project of links to godot/ with scripts/touch-stub in place of core's addon (a board that takes wires, keeps
# a save and parks an unfinished board the way the engine does; no simulation), then runs the flow headless and, where Xvfb is
# there, drawn at each size (default 2400x1080 and 1600x720, phones on their side). It proves the bench's side: the concept card
# fits and takes a finger, the pause plate can be reached, what is asked to be saved and when, and what Continue brings back. It
# does not prove the engine's save file, or a phone ending the app.
#   OUT=dir   also saves a picture of each drawn run's steps there
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=${TOUCH_TMP:-$(mktemp -d)}
proj=$tmp/proj; rm -rf "$proj"; mkdir -p "$proj/addons"
for f in "$here"/godot/*; do [ "$(basename "$f")" = addons ] || ln -s "$f" "$proj/"; done
cp -r "$here/godot/addons/blackmetal" "$proj/addons/blackmetal"   # (a copy: the import writes .uid files beside scripts)
mkdir "$proj/addons/cobanana"; cp "$here"/scripts/touch-stub/*.gd "$proj/addons/cobanana/"
export XDG_DATA_HOME=$tmp/data BM_NOSPLASH=1
GODOT=${GODOT:-godot}
"$GODOT" --headless --path "$proj" --import >"$tmp/import.log" 2>&1
fail=0
show() { grep -E "^  (ok|FAIL)|^==|checks,|SCRIPT ERROR|^ +at: " "$1" | grep -v "^  ok"; grep -q "checks, 0 failed" "$1" || fail=1; }
echo "== headless"
timeout -k 5 600 "$GODOT" --headless --path "$proj" -s res://tests/look2_resume_flow.gd >"$tmp/run.log" 2>&1; show "$tmp/run.log"
if command -v xvfb-run >/dev/null; then
	for res in "${@:-2400x1080 1600x720}"; do for r in $res; do
		echo "== drawn $r"
		RESUME_SHOTS=${OUT:+$OUT/$r-} timeout -k 5 900 xvfb-run -a -s "-screen 0 2600x2600x24" "$GODOT" --path "$proj" --rendering-method gl_compatibility --rendering-driver opengl3 \
			--resolution "$r" -s res://tests/look2_resume_flow.gd >"$tmp/run.log" 2>&1; show "$tmp/run.log"
	done; done
fi
[ -n "${TOUCH_TMP:-}" ] || rm -rf "$tmp"
exit $fail
