extends SceneTree
## Dev: per job, project the board, the reference parts, the scope, the meter's display and the bin at the default work view.
##   CB_TICKETS=1-1,2-3 godot --headless --path godot -s res://look2/dev/frame_measure.gd
func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	var wb := Workbench.new(); root.add_child(wb)
	for i in 20: await process_frame
	var ids: Array = OS.get_environment("CB_TICKETS").split(",") if OS.get_environment("CB_TICKETS") != "" else Array(wb.backend.ALL_TICKETS)
	for t in ids:
		wb.backend.unlock_through(t); wb.start_job(t); for i in 5: await process_frame
		wb.open_case(); for i in 3: await process_frame
		for i in 200:
			if wb.case_node.lid.transform.origin.distance_to(wb.case_node.get("_lid_open").origin) < 0.0005: break
			await process_frame
		wb.backend.build_ref(t); wb.sync_board(); wb._refresh_tray(); for i in 5: await process_frame
		for asp: float in [1920.0 / 1080.0, 1.6]:
			var wp: Array = wb.work_pose(asp)
			if wb.repair_desk: wp = wb.repair_desk.view_pose(wp)
			wb.tgt = wp[0]; wb.yaw = wp[1]; wb.pitch = wp[2]; wb.dist = wp[3]; wb.g_tgt = wb.tgt; wb.g_yaw = wb.yaw; wb.g_pitch = wb.pitch; wb.g_dist = wb.dist; wb._update_camera(1.0)
			var px := BenchFrame.tag_px(wb, asp)
			print(BenchFrame.report(wb, asp, t), "  tag em px ", str(px.map(func(v): return int(v))))
	quit()
