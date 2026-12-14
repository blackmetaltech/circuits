extends SceneTree
## Touch on the bench (phones and tablets): finger events only (InputEventScreenTouch / ScreenDrag, as a touch screen sends them),
## the phone form forced with BM_FORCE_MOBILE, on the real engine. A tap lights a part and a long press on the lit part removes it,
## one finger moves the view, two fingers move, zoom, turn and tilt it, a part or wire in hand is aimed above the finger, a hold with
## the Wire tool starts a wire; Back closes what is open, then pauses, and asks on the title; the app in the background pauses.
##   godot --headless --path godot -s res://tests/look2_touch_flow.gd
var wb: Workbench
var trap := ErrorTrap.new()
var fails := 0
var checks := 0

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	OS.set_environment("BM_FORCE_MOBILE", "phone")
	OS.add_logger(trap)
	_run()

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _wait(s: float) -> void:
	await create_timer(s).timeout
	await process_frame

## events carry window positions; the bench works in canvas positions
func _win(p: Vector2) -> Vector2: return root.get_final_transform() * p

func _touch(i: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = _win(pos); e.pressed = down
	Input.parse_input_event(e); await process_frame

func _drag(i: int, from: Vector2, to: Vector2, steps := 6) -> void:
	for k in steps:
		var e := InputEventScreenDrag.new(); e.index = i
		e.position = _win(from.lerp(to, float(k + 1) / steps)); e.relative = root.get_final_transform().basis_xform((to - from) / steps)
		Input.parse_input_event(e); await process_frame

## two fingers moving together, as a hand moves them
func _drag2(a0: Vector2, a1: Vector2, b0: Vector2, b1: Vector2, steps := 8) -> void:
	for k in steps:
		for f: Array in [[0, a0, a1], [1, b0, b1]]:
			var e := InputEventScreenDrag.new(); e.index = int(f[0])
			e.position = _win((f[1] as Vector2).lerp(f[2], float(k + 1) / steps)); e.relative = root.get_final_transform().basis_xform(((f[2] as Vector2) - (f[1] as Vector2)) / steps)
			Input.parse_input_event(e)
		await process_frame

func _tap(pos: Vector2) -> void:
	await _touch(0, pos, true); await _touch(0, pos, false)

func _pad_px(x: int, y: int) -> Vector2: return wb.cam.unproject_position(wb.board.to_global(wb.board.pad_local(x, y)))

## a part the pointer can pick: [id, canvas position], or [] when the board has none
func _a_part() -> Array:
	for p in wb.backend.parts:
		if (p.pins as Array).size() < 2: continue
		var a: Array = p.pins[0]; var b: Array = p.pins[-1]
		var px: Vector2 = (_pad_px(int(a[0]), int(a[1])) + _pad_px(int(b[0]), int(b[1]))) * 0.5
		var it: Dictionary = wb._pick_item(px)
		if str(it.get("kind", "")) == "part" and str(it.get("id", "")) == str(p.uid): return [str(p.uid), px]
	return []

## a hole with nothing on it or near it
func _a_free_pad() -> Vector2i:
	for y in range(wb.board.h - 1, -1, -1):
		for x in range(wb.board.w - 1, -1, -1):
			var px := _pad_px(x, y)
			if wb.ray_pad(px) == Vector2i(x, y) and wb._pick_item(px).is_empty() and not wb._pad_used(Vector2i(x, y)): return Vector2i(x, y)
	return Vector2i(-1, -1)

func _find(n: Node, name: String) -> Node: return n.find_child(name, true, false)

func _texts(n: Node, out: Array = []) -> Array:
	if n is Button: out.append((n as Button).text)
	for c in n.get_children(): _texts(c, out)
	return out

func _run() -> void:
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	var bm := root.get_node_or_null("BM")
	ok(wb.mode == "title" and wb.touch != null and BenchMobile.form() == "phone", "the title is up, the touch layer exists, the form is a phone")
	ok(wb.quality == "low" or OS.get_environment("CB_QUALITY") != "", "a phone starts on the low tier (%s)" % wb.quality)
	ok(wb.quality_tiers().has("high") == Workbench.desktop_renderer(), "the high tier is offered only on Forward+ (%s)" % str(wb.quality_tiers()))
	ok(not wb.env.ssil_enabled and not wb.env.volumetric_fog_enabled and not wb.env.ssao_enabled and not wb.cam_attr.dof_blur_far_enabled, "the low tier asks for no SSAO, SSIL, volumetric fog or depth of field")

	print("== Back on the title")
	wb.on_back(); await _frames(2)
	ok(wb.quit_ask and _find(wb.ui, "Stay") != null, "Back on the title asks before leaving")
	wb.on_back(); await _frames(2)
	ok(not wb.quit_ask and wb.mode == "title", "Back again stays")
	ok(not _texts(wb.ui).has("Quit") and not _texts(wb.ui).has("Classic 2D look"), "a phone's title has no Quit key")
	wb.ui.title_settings = true; wb.changed.emit(); await _frames(2)
	wb.on_back(); await _frames(2)
	ok(not wb.ui.title_settings and not wb.quit_ask, "Back in Settings goes to the title's keys")

	print("== the touch form of the rail")
	wb.start_job("1-1"); await _frames(10)
	ok(wb.mode == "job" and wb.case_closed(), "1-1 is on the bench, its case closed")
	var labels := _texts(wb.ui)
	ok(_find(wb.ui, "ViewKey") != null and labels.has("Undo") and labels.has("Wire") and labels.has("Menu"), "the rail has a View key beside its tool keys")
	var small := 0
	for b in wb.ui.find_children("*", "Button", true, false):
		if (b as Button).custom_minimum_size.y < BenchMobile.TARGET_DP * BenchMobile.dp() - 0.5: small += 1
	ok(small == 0, "every key is 48 dp or more (%d smaller)" % small)
	# headless text metrics blow the paper ticket up over the whole bench, and a Panel rightly swallows touches: hide the 2D
	# overlay for the bench gestures (look2_pad_flow does the same for its clicks)
	wb.ui.visible = false

	print("== a tap, and the mouse copy of a finger")
	await _tap(wb.cam.unproject_position(wb.case_node.global_position)); await _frames(5)
	ok(not wb.case_closed() and wb.touch.taps == 1, "a tap on the closed case opens it (one tap, not also a click)")
	wb.set_view(5, true); await _frames(3)
	var d0: float = wb.g_dist
	var em := InputEventMouseButton.new(); em.button_index = MOUSE_BUTTON_WHEEL_UP; em.pressed = true; em.position = _win(Vector2(960, 540)); em.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(em); await process_frame
	ok(is_equal_approx(wb.g_dist, d0), "a mouse event emulated from a finger does not reach the bench")
	var part := _a_part()
	var free := _a_free_pad()
	ok(not part.is_empty() and free.x >= 0, "the board has a part to pick and a free hole")
	if part.is_empty() or free.x < 0: _done(); return
	await _tap(part[1]); await _frames(2)
	ok(str(wb.lit().get("id", "")) == str(part[0]), "a tap on a part lights it (%s)" % str(wb.lit().get("label", "")))
	wb.ui.visible = true; wb.changed.emit(); await _frames(2)
	var bar := _find(wb.ui, "TouchBar")
	ok(bar != null and _texts(bar).has("Remove"), "the touch bar offers Remove for the lit part")
	wb.ui.visible = false
	await _tap(_pad_px(free.x, free.y)); await _frames(2)
	ok(wb.lit().is_empty(), "a tap on a free hole puts the light out")

	print("== long press")
	await _touch(0, part[1], true); await _wait(0.6)
	ok(wb.touch.long_presses == 1 and str(wb.lit().get("id", "")) == str(part[0]), "a long press on a part lights and names it first")
	await _touch(0, part[1], false); await _frames(2)
	ok(str(wb.lit().get("id", "")) == str(part[0]), "lifting the finger after a long press is not a tap")
	var depth0: int = wb.backend.undo_depth
	await _touch(0, part[1], true); await _wait(0.6); await _touch(0, part[1], false); await _frames(2)
	ok(wb.touch.long_presses == 2 and wb.lit().is_empty(), "a long press on the lit part is the right-click: it is taken off (%s)" % wb.note)
	if wb.backend.undo_depth > depth0: wb.undo(); await _frames(2)

	print("== one finger moves the view")
	var fp := _pad_px(free.x, free.y)
	var t0: Vector3 = wb.g_tgt; var y0: float = wb.g_yaw; d0 = wb.g_dist
	await _touch(0, fp, true); await _drag(0, fp, fp + Vector2(160, 0)); await _touch(0, fp + Vector2(160, 0), false)
	ok(wb.g_tgt.distance_to(t0) > 0.005 and is_equal_approx(wb.g_yaw, y0) and is_equal_approx(wb.g_dist, d0), "a one-finger drag moves the view (%.0f mm), and only moves it" % (wb.g_tgt.distance_to(t0) * 1000.0))
	ok(wb.lit().is_empty() and wb.touch.stroke == "", "a drag is not a tap")

	print("== two fingers")
	var a := Vector2(800, 540); var b := Vector2(1100, 540)
	d0 = wb.g_dist; y0 = wb.g_yaw; var p0: float = wb.g_pitch
	await _touch(0, a, true); await _touch(1, b, true)
	await _drag2(a, a - Vector2(150, 0), b, b + Vector2(150, 0))
	ok(wb.g_dist < d0 * 0.8, "fingers apart: the view goes closer (%.3f -> %.3f m)" % [d0, wb.g_dist])
	await _touch(0, a - Vector2(150, 0), false); await _touch(1, b + Vector2(150, 0), false)
	ok(wb.touch.stroke == "" and wb.touch.fingers.is_empty(), "both fingers up: nothing is held")
	y0 = wb.g_yaw
	await _touch(0, Vector2(800, 540), true); await _touch(1, Vector2(1100, 540), true)
	await _drag2(Vector2(800, 540), Vector2(820, 420), Vector2(1100, 540), Vector2(1080, 660))
	ok(absf(angle_difference(y0, wb.g_yaw)) > 0.3, "a twist turns the view (%.0f degrees)" % rad_to_deg(angle_difference(y0, wb.g_yaw)))
	await _touch(0, Vector2(820, 420), false); await _touch(1, Vector2(1080, 660), false)
	wb.set_view(2, true); await _frames(3)
	p0 = wb.g_pitch; d0 = wb.g_dist; y0 = wb.g_yaw
	await _touch(0, Vector2(800, 400), true); await _touch(1, Vector2(1100, 400), true)
	await _drag2(Vector2(800, 400), Vector2(800, 520), Vector2(1100, 400), Vector2(1100, 520))
	ok(absf(wb.g_pitch - p0) > 0.2 and is_equal_approx(wb.g_dist, d0) and is_equal_approx(wb.g_yaw, y0), "two fingers side by side, both down: the view tilts (%.0f degrees), and only tilts" % rad_to_deg(wb.g_pitch - p0))
	await _touch(0, Vector2(800, 520), false); await _touch(1, Vector2(1100, 520), false)

	print("== a wire in hand")
	wb.set_view(5, true); await _frames(3)
	free = _a_free_pad()
	var off := Vector2(0, BenchTouch.AIM_DP * BenchMobile.dp())
	wb.set_tool("wire"); await _frames(2)
	var w1 := _pad_px(free.x, free.y)
	var from: Vector2i = wb.ray_pad(w1)   # with a wire in hand the ring snaps to a leg close by: the bench says which hole this point means
	await _touch(0, w1 + off, true)
	ok(wb.touch.stroke == "aim" and from.x >= 0 and wb.hover_pad == from, "with the Wire tool the ring sits above the finger, on the hole it aims at")
	await _wait(0.4)
	ok(wb.touch.stroke == "wire" and wb.wire_from == from, "held still on a hole: the wire starts there")
	var w2 := _pad_px(free.x - 3 if free.x >= 3 else free.x + 3, free.y)
	var to: Vector2i = wb.ray_pad(w2)
	await _drag(0, w1 + off, w2 + off)
	ok(to != from and wb.hover_pad == to, "the wire's free end follows the finger's aim")
	await _touch(1, Vector2(300, 300), true); await _frames(2)
	ok(wb.touch.stroke == "multi" and wb.wire_from == from, "a second finger takes the gesture; the wire stays in hand")
	await _touch(0, w2 + off, false); await _touch(1, Vector2(300, 300), false); await _frames(2)
	ok(wb.tool == "wire" and wb.wire_from == from, "lifting both fingers ends no wire")
	wb.esc(); await _frames(2)

	print("== Back on the bench")
	wb.ui.visible = true
	wb.ui.view_menu = true; wb.changed.emit(); await _frames(2)
	ok(_find(wb.ui, "ViewPlate") != null and _texts(_find(wb.ui, "ViewPlate")).size() == 5, "the View key opens the five views")
	wb.on_back(); await _frames(2)
	ok(not wb.ui.view_menu and not wb.pause_menu, "Back closes the views first")
	wb.set_tool("wire"); wb.on_back(); await _frames(2)
	ok(wb.tool == "select" and not wb.pause_menu, "Back puts the tool down")
	wb.on_back(); await _frames(2)
	ok(wb.pause_menu and _find(wb.ui, "Resume") != null, "Back with nothing open pauses")
	wb.ui.visible = false
	var taps0: int = wb.touch.taps
	await _tap(part[1]); await _frames(2)
	ok(wb.touch.taps == taps0 and wb.lit().is_empty(), "nothing reaches the bench behind the pause plate")
	wb.ui.visible = true
	wb.on_back(); await _frames(2)
	ok(not wb.pause_menu and wb.mode == "job", "Back again resumes; the job is still open")

	print("== the app in the background")
	if bm != null and bm.has_signal("focus_lost"):
		bm.emit_signal("focus_lost"); await _frames(2)
		ok(wb.pause_menu and wb.low_power and OS.low_processor_usage_mode, "in the background: paused, the processor let go")
		bm.emit_signal("focus_gained"); await _frames(2)
		ok(wb.pause_menu and not wb.low_power and not OS.low_processor_usage_mode, "back in front: still paused until Resume, full speed again")
		var leave := _find(wb.ui, "Leave") as Button
		ok(leave != null, "the pause plate has a way to the title")
		if leave != null: leave.pressed.emit(); await _frames(3)
		ok(wb.mode == "title" and not wb.pause_menu, "Leave to the title closes the job")
	else:
		ok(false, "the BLACKMETAL kit (BM autoload) is not in the tree")
	_done()

func _done() -> void:
	ok(trap.count == 0, "zero script errors (%d: %s)" % [trap.count, str(trap.lines.slice(0, 3))])
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
