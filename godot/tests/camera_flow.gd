extends SceneTree
## 0.7 (owner on GRID, 11-29: "the zoom is wonky, like sometimes if i drag with mouse the angle changes"): the bench camera rule.
##  - the wheel zooms and never changes the angle;
##  - one drag does one thing, fixed when its button goes down (a second button during the drag changes nothing);
##  - a drag that starts on a part never moves the camera; a left drag on the bench never moves it either.
##   godot --headless --path godot -s res://tests/camera_flow.gd
var fails := 0
var checks := 0
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func pose() -> Array: return [wb.g_tgt, wb.g_yaw, wb.g_pitch, wb.g_dist]

func btn(b: int, pressed: bool, at: Vector2) -> void:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = pressed; e.position = at
	wb._unhandled_input(e)

func move(from: Vector2, to: Vector2, steps := 8) -> void:
	for i in steps:
		var e := InputEventMouseMotion.new()
		var a := from.lerp(to, float(i) / steps); var b := from.lerp(to, float(i + 1) / steps)
		e.position = b; e.relative = b - a
		wb._unhandled_input(e)

func same_angle(p: Array, q: Array) -> bool: return absf(float(p[1]) - float(q[1])) < 1e-6 and absf(float(p[2]) - float(q[2])) < 1e-6
func same_pose(p: Array, q: Array) -> bool: return same_angle(p, q) and (p[0] as Vector3).distance_to(q[0]) < 1e-6 and absf(float(p[3]) - float(q[3])) < 1e-6

## a screen point with nothing to pick under it (the bench far from the board)
func empty_spot() -> Vector2:
	var vs := wb.get_viewport().get_visible_rect().size
	for y in range(40, int(vs.y) - 40, 30):
		for x in range(40, int(vs.x) - 40, 30):
			var p := Vector2(x, y)
			if wb._pick_item(p).is_empty() and wb.ray_hit(p) == "" and not wb.ui.panel_at(p): return p
	return Vector2(-1, -1)

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	wb.start_job("1-1"); await _frames(5)
	wb.backend.build_ref("1-1"); wb.sync_board(); await _frames(8)
	var e := empty_spot()
	ok(e.x >= 0.0, "an empty spot on the screen to drag from (%s)" % str(e))
	# 1. the wheel zooms only
	var p0 := pose()
	btn(MOUSE_BUTTON_WHEEL_UP, true, e); btn(MOUSE_BUTTON_WHEEL_UP, false, e)
	var p1 := pose()
	ok(same_angle(p0, p1) and float(p1[3]) < float(p0[3]), "wheel up zooms in (%.3f -> %.3f m) and keeps the angle" % [float(p0[3]), float(p1[3])])
	btn(MOUSE_BUTTON_WHEEL_DOWN, true, e); btn(MOUSE_BUTTON_WHEEL_DOWN, false, e)
	ok(same_angle(p1, pose()), "wheel down keeps the angle")
	# 1b. H8 (hand play): the wheel over the ticket panel zoomed the camera too. Over a panel it changes nothing; the first spot under the paper is found from the paper itself.
	var card: Control = wb.ui.find_child("TicketCard", true, false)
	ok(card != null and card.is_visible_in_tree(), "the ticket paper is on the screen")
	if card != null:
		var on_card := card.get_global_rect().get_center()
		ok(wb.ui.panel_at(on_card), "the paper's centre counts as over a panel (%s)" % str(on_card))
		var q0 := pose()
		btn(MOUSE_BUTTON_WHEEL_UP, true, on_card); btn(MOUSE_BUTTON_WHEEL_UP, false, on_card); btn(MOUSE_BUTTON_WHEEL_DOWN, true, on_card); btn(MOUSE_BUTTON_WHEEL_DOWN, false, on_card)
		ok(same_pose(q0, pose()), "the wheel over the ticket panel leaves the camera (%.3f -> %.3f m)" % [float(q0[3]), float(pose()[3])])
	# 2. a right drag orbits; a middle press during it changes nothing (still an orbit, the target stays)
	p0 = pose()
	btn(MOUSE_BUTTON_RIGHT, true, e); move(e, e + Vector2(80, 0))
	btn(MOUSE_BUTTON_MIDDLE, true, e + Vector2(80, 0)); move(e + Vector2(80, 0), e + Vector2(80, 60))
	var p2 := pose()
	ok(not same_angle(p0, p2), "a right drag on the bench orbits")
	ok((p2[0] as Vector3).distance_to(p0[0]) < 1e-6, "a middle press during the orbit does not start a pan (target kept)")
	btn(MOUSE_BUTTON_MIDDLE, false, e + Vector2(80, 60)); move(e + Vector2(80, 60), e + Vector2(140, 60))
	ok(not same_angle(p2, pose()), "the orbit goes on until its own button is released")
	btn(MOUSE_BUTTON_RIGHT, false, e + Vector2(140, 60))
	var p3 := pose(); move(e, e + Vector2(60, 40))
	ok(same_pose(p3, pose()), "after the release, moving the mouse moves nothing")
	# 3. a middle drag pans and never turns
	p0 = pose()
	btn(MOUSE_BUTTON_MIDDLE, true, e); move(e, e + Vector2(50, 30)); btn(MOUSE_BUTTON_MIDDLE, false, e + Vector2(50, 30))
	ok(same_angle(p0, pose()) and (pose()[0] as Vector3).distance_to(p0[0]) > 1e-5, "a middle drag pans and keeps the angle")
	# 4. drags that start on a part never move the camera
	var on_part := Vector2(-1, -1)
	for u in wb.parts3d:
		var sp := wb.cam.unproject_position((wb.parts3d[u] as Node3D).global_position + Vector3(0, 0.003, 0))
		if not wb._pick_item(sp).is_empty(): on_part = sp; break
	ok(on_part.x >= 0.0, "a part under the pointer to drag from (%s)" % str(on_part))
	if on_part.x >= 0.0:
		for b in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			p0 = pose()
			btn(b, true, on_part); move(on_part, on_part + Vector2(90, 50)); btn(b, false, on_part + Vector2(90, 50))
			ok(same_pose(p0, pose()), "a %s drag that starts on a part leaves the camera" % ("right" if b == MOUSE_BUTTON_RIGHT else "middle"))
	# 5. a left drag on the bench leaves the camera
	btn(MOUSE_BUTTON_LEFT, true, e); p0 = pose()   # (a click may change the view; the drag after it may not)
	move(e, e + Vector2(90, 50))
	ok(same_pose(p0, pose()), "a left drag on the bench leaves the camera while it drags")
	btn(MOUSE_BUTTON_LEFT, false, e + Vector2(90, 50))
	await _bin_reachable()
	await _orbit_never_inside()
	print("camera_flow: %d checks, %d failed" % [checks, fails])
	if fails == 0: print("OK")
	quit(1 if fails > 0 else 0)

## Q23 (hand play 11-30): zoomed to the board, the parts bin left the screen and the part had to be taken first. While no tag of the bin
## is on the screen a "Parts bin" key shows; it brings back the work view, where the bin is in frame (and the key goes).
func _bin_reachable() -> void:
	if wb.case_closed(): wb.open_case(); await create_timer(1.2).timeout; await _frames(4)
	wb.set_view(2, true); for i in 30: wb._update_camera(0.1)
	await _frames(3)
	var bk := func(): return wb.ui._root.get_node_or_null("BinKey")
	ok(not wb.ui.bin_off() and bk.call() == null, "work view: the parts bin is on the screen, no Parts bin key")
	var c: Vector2 = wb.cam.unproject_position(wb.board.global_position)
	for i in 14:
		btn(MOUSE_BUTTON_WHEEL_UP, true, c); btn(MOUSE_BUTTON_WHEEL_UP, false, c)
	for i in 40: wb._update_camera(0.1)
	await _frames(3)
	ok(wb.ui.bin_off() and bk.call() != null, "zoomed to the board (%.3f m): the bin is off the screen and the Parts bin key shows" % wb.dist)
	if bk.call() != null:
		var b: Button = (bk.call() as Node).find_children("*", "Button", true, false)[0]
		b.pressed.emit()
		for i in 40: wb._update_camera(0.1)
		await _frames(3)
		ok(wb.view == 2 and not wb.ui.bin_off() and bk.call() == null, "the Parts bin key brings the work view back with the bin on the screen")

## the instrument the camera is inside or that stands between the camera and what it looks at, or ""
## (Q11: a 300 px right-drag orbit on 3-2 filled the whole view with the multimeter's case)
func inside_instrument() -> String:
	var p := wb.cam.global_position
	for inst in [wb.scope, wb.dmm, wb.psu, wb.fan]:
		if inst == null: continue
		var bb := CableRoute.merged(inst, [], true)
		var inv := (inst as Node3D).global_transform.affine_inverse()
		if bb.has_point(inv * wb.tgt): continue   # looking at the instrument itself
		if bb.has_point(inv * p) or bb.intersects_segment(inv * p, inv * wb.tgt) != null: return str((inst as Node).name)
	return ""

func settle() -> void:
	for i in 40: wb._update_camera(0.1)

## 6. Q11: orbit drags of every length and direction on 3-2, from the job's view and zoomed out, never leave the camera in a case
func _orbit_never_inside() -> void:
	wb.backend.unlock_through("3-2"); wb.start_job("3-2"); await _frames(5)
	wb.backend.build_ref("3-2"); wb.sync_board(); await _frames(8)
	var e := empty_spot()
	var bad: Array = []; var n := 0
	for zoom in [0, 4, 8]:
		for d in [Vector2(300, 0), Vector2(-300, 0), Vector2(600, 0), Vector2(-600, 0), Vector2(300, -200), Vector2(-300, 200), Vector2(900, 0), Vector2(-900, -100), Vector2(-300, -300), Vector2(-280, -300), Vector2(-470, -300), Vector2(630, -300), Vector2(-630, -250)]:
			wb.set_view(1); settle()
			for z in zoom: btn(MOUSE_BUTTON_WHEEL_DOWN, true, e); btn(MOUSE_BUTTON_WHEEL_DOWN, false, e)
			btn(MOUSE_BUTTON_RIGHT, true, e); move(e, e + d, 24); btn(MOUSE_BUTTON_RIGHT, false, e + d)
			settle(); n += 1
			var w := inside_instrument()
			if w != "": bad.append("zoom %d drag %s: inside %s" % [zoom, str(d), w])
	ok(bad.is_empty(), "3-2: %d orbit drags never put an instrument in front of the camera or the camera inside one (%s)" % [n, str(bad.slice(0, 4))])
