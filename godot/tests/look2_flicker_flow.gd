extends SceneTree
## Flicker budget (owner, 12-10: "a lot of flickering in many places"). look2_still_flow proves no node blinks; this flow looks at the
## pixels. It RENDERS (not headless): scripts/flows.sh runs it under Xvfb on the software Compatibility renderer (the low tier) through
## scripts/godot-xvfb.sh; FLICKER_GPU runs of the same script are possible on a real window (see docs/look2/FLICKER.md).
## For each bench (1-1, 1-3, 3-1, the repair R-1, the free bench, the testbed): case open, powered where it has power, the live
## simulation on its worker thread, a fixed 1/30 s clock. Two phases of 45 frames, each read back from the viewport:
##   still  the camera settled and not moving: nothing may change at all
##   orbit  the camera turning slowly (ORBIT_DEG, the speed of a camera easing to rest): the picture moves smoothly, but no pixel may blink. The
##          0.7 tag and sort box z-fought the ESD mat only while the camera moved (a still camera hid it).
## scripts/flicker-meter.py measures each phase: aba = A-B-A blinks per 1000 pixel-frames (a pixel leaves and comes back in one
## frame), d2 = mean |second difference| of luma. The ceilings below were set from the fixed build's numbers (docs/look2/FLICKER.md)
## and are never raised to make a run pass.
##   scripts/godot-xvfb.sh --path godot -s res://tests/look2_flicker_flow.gd
const STILL_D2_MAX := 0.05     ## still camera, d2 (fixed build, software: 0.000-0.027)
const STILL_ABA_MAX := 0.08    ## still camera, blinks per 1000 pixel-frames (fixed: 0-0.048, the highest R-1, whose cassette reels turn)
const ORBIT_DEG := 0.25        ## the orbit, degrees a second: about 0.15 px a frame at 720p, so smooth edges barely change and a z-fight or shimmer stands out
## slow orbit, blinks per 1000 pixel-frames, per renderer; R-1 apart (its cassette reels turn). Fixed build / 0.7.0, 1280x720:
##   software: 0.030-0.038, R-1 0.093 / 0.076-0.403, R-1 0.526      GPU high: 0.055-0.064, R-1 0.108 / 0.207-0.749, R-1 1.142
const ORBIT_ABA_MAX := {"gl_compatibility": 0.06, "forward_plus": 0.09}
const ORBIT_ABA_MAX_R1 := {"gl_compatibility": 0.12, "forward_plus": 0.14}
const ORBIT_TILE_MAX := 1.0    ## slow orbit, d2 of the worst of 4x3 tiles (fixed: at most 0.711)
var fails := 0
var checks := 0
var tmp := ""

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _meter(dir: String) -> Dictionary:
	var out: Array = []
	var script := ProjectSettings.globalize_path("res://").path_join("../scripts/flicker-meter.py").simplify_path()
	var rc := OS.execute("python3", ["-I", script, dir, "--json"], out, true)
	if rc != 0 or out.is_empty(): print("  meter failed rc=%d %s" % [rc, str(out)]); return {}
	var j = JSON.parse_string(str(out[0]).strip_edges())
	return j if j is Dictionary else {}

func _frames(wb: Workbench, n: int, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for i in n:
		wb._process(1.0 / 30.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("f%04d.png" % i))
		OS.delay_msec(4)

func _bench(name: String, setup: Callable) -> void:
	if OS.get_environment("FLICKER_ONLY") != "" and not name in OS.get_environment("FLICKER_ONLY").split(","): return
	var wb := Workbench.new(); root.add_child(wb)
	for i in 10: await process_frame
	await setup.call(wb)
	wb.set_process(false)   # the flow's own clock: every frame is exactly 1/30 s
	# cute mode's current beads ride the wires at the engine's speed: wanted motion, not flicker, so they are off for the measurement
	# (the cassette reels of R-1 turn and stay: their motion is smooth and under the still ceiling)
	wb.cute = false
	wb.set_view(2, true)
	for i in 90: wb._process(1.0 / 30.0); await process_frame   # settle: the lid, the leads, the camera, the first live frames
	var d_still := tmp.path_join(name + "-still"); var d_orbit := tmp.path_join(name + "-orbit")
	await _frames(wb, 45, d_still)
	wb._drift = ORBIT_DEG
	for i in 30: wb._process(1.0 / 30.0); await process_frame   # the orbit up to speed
	await _frames(wb, 45, d_orbit)
	wb._drift = 0.0
	var s := _meter(d_still); var o := _meter(d_orbit)
	print("FLICKER %s %s still d2 %s aba %s | orbit d2 %s aba %s worst tile %s d1 %s" % [name, RenderingServer.get_current_rendering_method(), s.get("d2_mean"), s.get("aba"), o.get("d2_mean"), o.get("aba"), o.get("worst_tile", {}).get("d2"), o.get("d1_mean")])
	ok(not s.is_empty() and not o.is_empty(), "%s: the meter read both phases" % name)
	if not s.is_empty() and not o.is_empty():
		ok(float(s.d2_mean) <= STILL_D2_MAX and float(s.aba) <= STILL_ABA_MAX, "%s: a still camera shows a still picture (d2 %.3f <= %.2f, blinks %.3f <= %.2f per 1000)" % [name, float(s.d2_mean), STILL_D2_MAX, float(s.aba), STILL_ABA_MAX])
		ok(float(o.d1_mean) > 0.05, "%s: the orbit phase really moved the picture (d1 %.3f)" % [name, float(o.d1_mean)])
		var rm := RenderingServer.get_current_rendering_method()
		var cap: float = float((ORBIT_ABA_MAX_R1 if name == "R-1" else ORBIT_ABA_MAX).get(rm, 0.06))
		ok(float(o.aba) <= cap, "%s: nothing blinks while the camera turns (%.3f <= %.2f blinks per 1000 pixel-frames, %s)" % [name, float(o.aba), cap, rm])
		ok(float(o.worst_tile.d2) <= ORBIT_TILE_MAX, "%s: no patch shimmers while the camera turns (worst tile d2 %.3f <= %.2f)" % [name, float(o.worst_tile.d2), ORBIT_TILE_MAX])
	if wb.backend.has_method("stop_live_worker"): wb.backend.stop_live_worker()
	wb.queue_free(); await process_frame; await process_frame

## The high tier runs only on a GPU, so its two flicker causes are held here as settings (their pixel numbers: FLICKER.md, GPU runs).
func _high_tier_settings() -> void:
	OS.set_environment("CB_QUALITY", "high")
	var wb := Workbench.new(); root.add_child(wb)
	for i in 3: await process_frame
	ok(wb.quality == "high" and not wb.env.ssr_enabled, "high tier: no screen-space reflections (they shimmered on the mat and board while the camera moved)")
	ok(wb.find_children("*", "ReflectionProbe", true, false).size() >= 1, "high tier: the bench reflections come from a probe rendered once")
	ok(wb.env.volumetric_fog_enabled and not wb.env.volumetric_fog_temporal_reprojection_enabled, "high tier: volumetric fog without temporal reprojection (its jitter showed as grain without TAA)")
	# art director 12-10: the probe rendered once at load kept the closed case; it must render again after the case opens
	await _job(wb, "3-1")
	var seen_always := false
	for i in 240:   # up to 4 s of frames: the refresh waits for the lid (1.2 s) and renders for 8 frames
		await process_frame
		if wb.reflections and wb.reflections.update_mode == ReflectionProbe.UPDATE_ALWAYS: seen_always = true
		if seen_always and wb.reflections.update_mode == ReflectionProbe.UPDATE_ONCE: break
	ok(seen_always and wb.reflections.update_mode == ReflectionProbe.UPDATE_ONCE, "high tier: the probe renders again after the case opens, then goes back to once")
	OS.set_environment("CB_QUALITY", "")
	if wb.backend.has_method("stop_live_worker"): wb.backend.stop_live_worker()
	wb.queue_free(); await process_frame

func _job(wb: Workbench, t: String) -> void:
	OS.set_environment("CB_L2_TICKET", t); wb.backend.unlock_through(t); wb.start_job(t)
	for i in 5: await process_frame
	wb.open_case(); for i in 3: await process_frame
	wb.backend.build_ref(t); wb.sync_board(); wb._refresh_tray(); wb._hook_leads_on_pins()
	for i in 4: await process_frame
	if not wb.backend.powered: wb.toggle_power()

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	_main()

func _main() -> void:
	if DisplayServer.get_name() == "headless":
		print("look2_flicker_flow renders: run it through scripts/godot-xvfb.sh (flows.sh does)"); print("FAIL headless"); quit(1); return
	tmp = OS.get_environment("FLICKER_OUT") if OS.get_environment("FLICKER_OUT") != "" else ProjectSettings.globalize_path("user://flicker")
	print("renderer ", RenderingServer.get_current_rendering_method(), " on ", RenderingServer.get_video_adapter_name(), " size ", root.get_visible_rect().size)
	var jobs := ["1-1", "1-3", "3-1", "R-1"]
	if OS.get_environment("FLICKER_JOBS") != "": jobs = Array(OS.get_environment("FLICKER_JOBS").split(","))   # e.g. FLICKER_JOBS=R-2,R-3
	await _high_tier_settings()
	for t in jobs: await _bench(t, func(wb): await _job(wb, t))
	await _bench("free", func(wb): wb.start_free(); for i in 5: await process_frame)
	await _bench("testbed", func(wb):
		Testbed.load_device(wb, "dimmer"); for i in 5: await process_frame
		if not wb.backend.powered: wb.toggle_power())
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
