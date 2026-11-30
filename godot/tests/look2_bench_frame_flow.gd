extends SceneTree
## 0.7 audit A5 (Sigrid, 11-30): the work view of every job, projected without rendering at 1920x1080 and 1280x800.
##  - the scope's top edge is on screen (y >= 40 in 1920-wide canvas px);
##  - the meter stands on the mat with its display on screen, facing the camera, and the chip that stood in for it is gone;
##  - the parts bin holds parts at board scale; every paper tag is inside the frame, none below y 940 (1080p), type 16 to 22 px;
##  - the board and the circuit on it are inside the frame, clear of the ticket.
## The share of the board the parts cover is printed per job, not checked: with the scope top and the meter in frame it is 1 to 56 %.
##   godot --headless --path godot -s res://tests/look2_bench_frame_flow.gd
var fails := 0
var checks := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	var wb := Workbench.new(); root.add_child(wb)
	for i in 20: await process_frame
	var aims := {}
	for t in wb.backend.ALL_TICKETS:
		wb.backend.unlock_through(t); wb.start_job(t); for i in 5: await process_frame
		wb.open_case(); for i in 3: await process_frame
		wb.backend.build_ref(t); wb.sync_board(); wb._refresh_tray(); for i in 5: await process_frame
		# the bin: sample scale equals the board's part scale
		var same := true; var nslots := 0
		for s in wb.sort_box.slots:
			nslots += 1
			for c in (s.cell as Node3D).get_children(): if c is Part3D and not (c as Part3D).scale.is_equal_approx(Vector3.ONE): same = false
		var board_scale_ok := true
		for u in wb.parts3d: if not (wb.parts3d[u] as Node3D).scale.is_equal_approx(Vector3.ONE): board_scale_ok = false
		ok(nslots > 0 and same and board_scale_ok, "%s: bin samples are drawn at board scale (scale 1, %d bins)" % [t, nslots])
		for asp: float in [1920.0 / 1080.0, 1.6]:
			var h := 1920.0 / asp
			var wp: Array = wb.work_pose(asp)
			if wb.repair_desk: wp = wb.repair_desk.view_pose(wp)
			wb.tgt = wp[0]; wb.yaw = wp[1]; wb.pitch = wp[2]; wb.dist = wp[3]; wb.g_tgt = wb.tgt; wb.g_yaw = wb.yaw; wb.g_pitch = wb.pitch; wb.g_dist = wb.dist; wb._update_camera(1.0)
			var tag := "%s %.2f" % [t, asp]
			root.size = Vector2i(1920, int(h)); await process_frame
			var sr := BenchFrame.scope_rect(wb, asp)
			ok(sr.position.y >= 40.0, "%s: the scope's top edge is on screen (y %d)" % [tag, sr.position.y])
			var lr := BenchFrame.dmm_lcd_rect(wb, asp)
			var cx := lr.get_center().x
			ok(cx >= 1450.0 and cx <= 1800.0 and lr.position.x >= 1400.0 and lr.end.x <= 1900.0 and lr.position.y >= 40.0 and lr.end.y <= h - 140.0, "%s: the meter's display is on the mat at the right (x %d-%d, y %d-%d)" % [tag, lr.position.x, lr.end.x, lr.position.y, lr.end.y])
			ok(BenchFrame.dmm_facing(wb) >= 0.75, "%s: the display faces the camera (%.2f)" % [tag, BenchFrame.dmm_facing(wb)])
			ok(wb.meter_display_in_view(), "%s: the reading is on the meter, so no chip stands in for it" % tag)
			var tags := BenchFrame.tag_rects(wb, asp); var bad := ""
			for r: Rect2 in tags:
				if r.position.x < 20.0 or r.end.x > 1900.0 or r.end.y > h - 140.0 or r.position.y < 0.0: bad = "x %d-%d y %d-%d" % [r.position.x, r.end.x, r.position.y, r.end.y]
			ok(not tags.is_empty() and bad == "", "%s: all %d bin tags are inside the frame, none under y %d %s" % [tag, tags.size(), h - 140.0, bad])
			var tv: bool = wb.repair_desk != null and wb.repair_desk.is_crt()   # R-3: the set is the hero, so the camera stands further back (its own, lower floors)
			var pxs := BenchFrame.tag_px(wb, asp); var lo := 99.0; var hi := 0.0
			for v: float in pxs: lo = minf(lo, v); hi = maxf(hi, v)
			ok(lo >= (11.5 if tv else 15.0) and hi <= 22.0, "%s: tag type %.0f to %.0f px" % [tag, lo, hi])
			var br := BenchFrame.board_rect(wb, asp); var pr := BenchFrame.parts_rect(wb, asp)
			ok(br.position.x >= 0.0 and br.end.x <= 1900.0 and br.end.y <= h - 110.0 and not (br.position.x < 480.0 and br.position.y < 450.0), "%s: the board is inside the frame, clear of the ticket (x %d-%d, y %d-%d)" % [tag, br.position.x, br.end.x, br.position.y, br.end.y])
			ok(br.size.x >= (270.0 if tv else 340.0) and (pr.size == Vector2.ZERO or br.grow(2.0).encloses(pr)), "%s: board %d px wide (%d %% of the frame width); the circuit is %d %% of the board" % [tag, br.size.x, br.size.x / 19.2, pr.get_area() * 100.0 / br.get_area()])
			if asp > 1.7: aims[t] = wb.g_tgt
	var xs := {}
	for t in aims: xs[snappedf((aims[t] as Vector3).x - wb.board_centre().x, 0.002)] = true
	ok(xs.size() >= 3, "the aim is per job: %d different aim points across %d jobs" % [xs.size(), aims.size()])
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
