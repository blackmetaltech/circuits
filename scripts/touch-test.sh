#!/usr/bin/env bash
# scripts/touch-test.sh [WxH ...]: the bench's touch flow (godot/tests/look2_touch_flow.gd) without core/ and without the engine.
# Builds a throwaway project of links to godot/ with scripts/touch-stub in place of core's addon (a board that takes wires, no
# simulation), then runs the flow headless and, where Xvfb is there, drawn at each size (default 2400x1080 and 1080x2400, the phone
# form). It proves the finger code against the bench's own picking and camera; it does not prove the engine, or a real finger.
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
echo "== headless"
timeout 300 "$GODOT" --headless --path "$proj" -s res://tests/look2_touch_flow.gd 2>&1 | grep -E "^  (ok|FAIL)|^==|checks,|SCRIPT ERROR|^ +at: " | grep -v "^  ok" ; [ "${PIPESTATUS[0]}" = 0 ] || fail=1
if command -v xvfb-run >/dev/null; then
	for res in "${@:-2400x1080 1080x2400}"; do for r in $res; do
		echo "== drawn $r"
		TOUCH_SHOTS=${OUT:+$OUT/$r-} timeout 600 xvfb-run -a -s "-screen 0 2600x2600x24" "$GODOT" --path "$proj" --rendering-method gl_compatibility --rendering-driver opengl3 \
			--resolution "$r" -s res://tests/look2_touch_flow.gd 2>&1 | grep -E "^  (ok|FAIL)|^==|checks,|SCRIPT ERROR|^ +at: " | grep -v "^  ok"; [ "${PIPESTATUS[0]}" = 0 ] || fail=1
	done; done
fi
[ -n "${TOUCH_TMP:-}" ] || rm -rf "$tmp"
exit $fail
