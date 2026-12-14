#!/usr/bin/env bash
# scripts/flows.sh [out_dir] : the Godot flows that CI runs (the "All Godot flows" step: new look, classic stall flows, saves), one at a time, each through the
# shared runner core/qa/run-flow.sh. The runner fails a flow on a script error in its log (SCRIPT ERROR, Parse Error, "Error calling ..."), a missing
# OK line, a timeout, or a check count under the minimum in flow-min.txt. RAISE=1 scripts/flows.sh raises the minimums after a green run (never lowers).
# Add a new flow HERE (and run RAISE=1 once): CI calls this script, so a flow listed only in a workflow file is not covered by the minimums.
# Prints one PASS/FAIL line per flow, exits 1 if any failed (all flows still run, so one report shows every failure).
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.."
O=${1:-${TMPDIR:-/tmp}/circuits-flows}; mkdir -p "$O"
# never the player's save folder: a scratch data folder for every Godot run (run-flow.sh also isolates each flow)
export XDG_DATA_HOME="$(realpath -m "$O")/data"; mkdir -p "$XDG_DATA_HOME"
raise=(); [ -n "${RAISE:-}" ] && raise=(--raise)
bad=0
for spec in look2_ch1_flow:600 look2_ch23_flow:900 look2_ch45_flow:900 look2_ch6_flow:900 look2_repairs_flow:600 look2_play_fixes_flow:400 look2_swap_flow:400 look2_testbed_flow:600 look2_tools_flow:300 look2_pad_flow:30 look2_touch_flow:600 look2_frame_flow:300 look2_bench_frame_flow:600 look2_still_flow:600 look2_ui_flow:900 look2_async_flow:300 sfx_flow:120 look2_save_flow:300 look2_wires_flow:1400 look2_pins_flow:300 look2_ticket_flow:300 camera_flow:120 resize_flow:300 primer_flow:600 \
  boot_flow:600 stall_flow:600 drag_flow:600 ch1_engine_flow:600 ch2_engine_flow:600 ch3_engine_flow:600 ch4_engine_flow:600 ch5_engine_flow:600 n5_flow:600 layout_flow:600 save_migrate_flow:300; do
  core/qa/run-flow.sh -o "$O" -T "${spec#*:}" "${raise[@]}" "${spec%%:*}" || bad=1
done
# the flicker budget reads pixels, so it renders: Xvfb + the software Compatibility renderer (the low tier), 1280x720, LP_NUM_THREADS=4
CB_GODOT="$PWD/scripts/godot-xvfb.sh" core/qa/run-flow.sh -o "$O" -T 1200 "${raise[@]}" look2_flicker_flow || bad=1
[ $bad -eq 0 ] && echo "ALL FLOWS PASS" || echo "FAILED"
exit $bad
