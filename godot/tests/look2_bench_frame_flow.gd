extends SceneTree
## 0.7 audit A5 (Sigrid, 11-30): the work view of every job, projected without rendering at 1920x1080 and 1280x800.
## The game lead decided the board wins over the full instrument outline: the case is solved to its share of the width first (look2_frame_flow holds
## 38 to 55 %), the instruments fit around it. What this flow holds:
##  - the scope's trace area (its graticule) is on screen (the cabinet's top edge may be cut);
##  - the meter's reading is readable: on the meter's own display when that is in frame, else on the chip above the rail;
##  - the meter, small and standing right of the case, overlaps no terminal, jack or lead end of the supply or the scope, nor the case or its lid;
##  - the parts bin holds parts at board scale; every paper tag is inside the frame, none below y 940 (1080p), type 15 to 22 px;
##  - the board and the circuit on it are inside the frame, clear of the ticket.
## The share of the board the parts cover is printed per job, not checked.
##   godot --headless --path godot -s res://tests/look2_bench_frame_flow.gd
var fails := 0
var checks := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

## With the meter reading something (dial on V, leads on the job's first two connectors), is the chip above the rail showing it?
func _chip_shown(wb: Workbench) -> bool:
	var ui = wb.ui
	if ui == null: return false
	ui._refresh_live()
	return ui._tip_plate != null and ui._tip_plate.visible and (ui._tip_label as Label).text.begins_with("Meter  ")

## The camera at the job's work pose for `asp` (as the flow's frame loop sets it).
func _pose(wb: Workbench, asp: float) -> void:
	var wp: Array = wb.work_pose(asp)
	if wb.repair_desk: wp = wb.repair_desk.view_pose(wp)
	wb.tgt = wp[0]; wb.yaw = wp[1]; wb.pitch = wp[2]; wb.dist = wp[3]; wb.g_tgt = wb.tgt; wb.g_yaw = wb.yaw; wb.g_pitch = wb.pitch; wb.g_dist = wb.dist; wb._update_camera(1.0)

## 12-07 art read: on the gadget jobs (R-4 to R-7) no meter lead crosses a bin tag (it was wiping out "Resistor 2 W", "220 ohm" and "2N2222").
## The leads are settled first; three places for the leads: the job's first two connectors, and every pad that holds a part pin (red there, black on the
## job's first connector), so a lead that is fine only for one pad does not pass.
func _leads_clear(wb: Workbench, t: String) -> void:
	var mcs: Array = wb.backend.ticket.board.connectors
	var pins: Array = []
	for p in wb.backend.parts:
		for q in p.pins: pins.append([int(q[0]), int(q[1])])
	pins.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var sets: Array = []
	if mcs.size() >= 2: sets.append(["connectors", mcs[0].pad, mcs[1].pad])
	if pins.size() >= 2:
		sets.append(["left pin", pins[0], pins[pins.size() / 2]])
		sets.append(["right pin", pins[pins.size() - 1], pins[pins.size() / 2]])
	wb.backend.set_dial("V")
	for st in sets:
		var r1: Dictionary = wb.backend.set_probe("red", st[1]); var r2: Dictionary = wb.backend.set_probe("black", st[2])
		for i in 600:
			await process_frame
			if i > 4 and wb.ropes_busy() == 0: break
		for asp: float in [1920.0 / 1080.0, 1.6]:
			_pose(wb, asp); root.size = Vector2i(1920, int(1920.0 / asp)); await process_frame
			var bad := BenchFrame.leads_over_tags(wb, asp)
			ok(bool(r1.get("ok", false)) and bool(r2.get("ok", false)) and bad.is_empty(), "%s %.2f: the meter's leads (%s) cross no bin tag %s" % [t, asp, st[0], str(bad)])

## 12-07 art read 4: on R-4 to R-7 the meter's body covers no bin tag at 16:9 and 1.6 (it hid the right-hand column).
func _meter_clear(wb: Workbench, t: String) -> void:
	for asp: float in [1920.0 / 1080.0, 1.6]:
		_pose(wb, asp); root.size = Vector2i(1920, int(1920.0 / asp)); await process_frame
		var bad := BenchFrame.meter_over_tags(wb, asp)
		ok(bad.is_empty(), "%s %.2f: the meter's body covers no bin tag %s" % [t, asp, str(bad)])

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	var wb := Workbench.new(); root.add_child(wb)
	for i in 20: await process_frame
	var aims := {}
	for t in wb.backend.ALL_TICKETS:
		wb.backend.unlock_through(t); wb.start_job(t); for i in 5: await process_frame
		wb.open_case(); for i in 3: await process_frame
		for i in 200:
			if wb.case_node.lid.transform.origin.distance_to(wb.case_node.get("_lid_open").origin) < 0.0005: break
			await process_frame
		wb.backend.build_ref(t); wb.sync_board(); wb._refresh_tray(); for i in 5: await process_frame
		var mcs: Array = wb.backend.ticket.board.connectors
		if mcs.size() >= 2:   # the meter has a reading: the dial on V, the leads on the first two connectors
			wb.backend.set_dial("V"); wb.backend.set_probe("red", mcs[0].pad); wb.backend.set_probe("black", mcs[1].pad); for i in 3: await process_frame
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
			var sg := BenchFrame.scope_screen_rect(wb, asp)
			ok(sg.position.x >= 0.0 and sg.position.y >= 0.0 and sg.end.x <= 1920.0 and sg.end.y <= h - 100.0, "%s: the scope's graticule is on screen (x %d-%d, y %d-%d; cabinet top y %d)" % [tag, sg.position.x, sg.end.x, sg.position.y, sg.end.y, BenchFrame.scope_rect(wb, asp).position.y])
			var lr := BenchFrame.dmm_lcd_rect(wb, asp)
			ok(BenchFrame.dmm_facing(wb) >= 0.75, "%s: the display faces the camera (%.2f)" % [tag, BenchFrame.dmm_facing(wb)])
			var chip := _chip_shown(wb)
			var reads: bool = not wb.meter_text().contains("leads not placed") and not wb.meter_text().begins_with("off")
			ok(not reads or wb.meter_display_in_view() != chip, "%s: the meter's reading (%s) is on its display in frame (%s) or on the chip (%s), not both, not neither" % [tag, wb.meter_text(), wb.meter_display_in_view(), chip])
			var over := BenchFrame.dmm_overlaps(wb, asp)
			ok(over.is_empty(), "%s: the meter overlaps no terminal, jack, lead end, the case or its lid %s" % [tag, str(over)])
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
		if t in ["R-4", "R-5", "R-6", "R-7"]: await _leads_clear(wb, t); await _meter_clear(wb, t)
	var xs := {}
	for t in aims: xs[snappedf((aims[t] as Vector3).x - wb.board_centre().x, 0.002)] = true
	ok(xs.size() >= 3, "the aim is per job: %d different aim points across %d jobs" % [xs.size(), aims.size()])
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
