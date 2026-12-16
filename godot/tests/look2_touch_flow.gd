extends SceneTree
## Touch on the bench (phones and tablets): finger events only (InputEventScreenTouch / ScreenDrag, as a touch screen sends them),
## the phone form forced with BM_FORCE_MOBILE. The opened case is seen from above; one finger slides the view with the bench under
## it, two fingers zoom about the point between them and turn only with Turn on; a tap on a leg begins a wire and a tap on another
## draws it, or a drag from leg to leg; a tap on a wire lights it and its Delete and Undo keys hang beside it; Undo and Redo; a
## long press; Back closes what is open, then pauses, and asks on the title; the app in the background pauses and runs again when it is back.
##   godot --headless --path godot -s res://tests/look2_touch_flow.gd          (the real engine, needs core/)
##   scripts/touch-test.sh                                                     (no core: a stand-in board, headless and drawn at phone sizes)
## TOUCH_SHOTS=<path prefix>: a drawn run saves a picture of its main steps.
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

var drawn := DisplayServer.get_name() != "headless"

func _shot(name: String) -> void:
	var pre := OS.get_environment("TOUCH_SHOTS")
	if pre == "" or not drawn: return
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pre + name + ".png")

## the interface's keys take a finger as Controls do; headless it is hidden (see _run), so a key is pressed by its signal
func _key(name: String) -> bool:
	var was: bool = wb.ui.visible
	wb.ui.visible = true; wb.changed.emit(); await _frames(2)
	var k := _find(wb.ui, name) as Button
	var found := k != null   # (the press rebuilds the interface: the key itself is gone after it)
	if found: k.pressed.emit()
	await _frames(2)
	wb.ui.visible = was
	return found

func _has_key(name: String) -> bool:
	var was: bool = wb.ui.visible
	wb.ui.visible = true; wb.changed.emit(); await _frames(2)
	var k := _find(wb.ui, name)
	wb.ui.visible = was
	return k != null

func _vp(x: int, y: int) -> Vector2i: return Vector2i(x, y)

## a place of the bench beside the board with nothing a finger would take: no key, no leg in reach, no part, on the screen
func _an_empty_place() -> Vector2:
	var vs := root.get_visible_rect().size
	var r: Rect2 = wb.ui.free_rect() if wb.ui.visible else Rect2(Vector2.ZERO, vs)
	for fy in [0.5, 0.35, 0.65, 0.2, 0.8]:
		for fx in [0.97, 0.03, 0.9, 0.1, 0.8, 0.2, 0.7, 0.3, 0.6, 0.4, 0.5]:
			var p: Vector2 = r.position + r.size * Vector2(fx, fy)
			if wb.ray_hit(p) == "" and wb.touch_target(p, wb.touch._reach() * 1.5).x < 0 and wb._pick_item(p, wb.touch._reach()).is_empty() and not wb.ui.panel_at(p): return p
	return Vector2(-1, -1)

func _wire_between(a: Vector2i, b: Vector2i) -> String:
	for w in wb.backend.wires:
		var pa := Vector2i(int(w.path[0][0]), int(w.path[0][1])); var pb := Vector2i(int(w.path[-1][0]), int(w.path[-1][1]))
		if (pa == a and pb == b) or (pa == b and pb == a): return str(w.wid)
	return ""

func _on_screen(p: Vector2) -> bool:
	var r: Rect2 = wb.ui.free_rect() if wb.ui.visible else Rect2(Vector2.ZERO, root.get_visible_rect().size)
	return r.grow(-8.0).has_point(p) and not (wb.ui.visible and wb.ui.panel_at(p))

## two legs to wire: each is what a finger on it means, no wire joins them yet, and a finger between them would not take a third
func _two_legs() -> Array:
	var ts: Array = wb.connect_targets()
	for i in ts.size():
		for j in ts.size():
			if i == j: continue
			var a := Vector2i(int(ts[i][0]), int(ts[i][1])); var b := Vector2i(int(ts[j][0]), int(ts[j][1]))
			if absi(a.x - b.x) + absi(a.y - b.y) < 4 or _wire_between(a, b) != "": continue
			var pa := _pad_px(a.x, a.y); var pb := _pad_px(b.x, b.y)
			if not _on_screen(pa) or not _on_screen(pb): continue
			if wb.touch_target(pa, wb.touch._reach()) != a or wb.touch_target(pb, wb.touch._reach()) != b: continue
			if wb.touch._select_pin(pa, wb.ray_hit(pa)) != a or wb.touch._select_pin(pb, wb.ray_hit(pb)) != b: continue
			return [a, b]
	return []

## a point a finger's width off a drawn wire where a tap means the wire and no leg: [] when the wire has none
func _on_wire(wid: String) -> Array:
	for w in wb.backend.wires:
		if str(w.wid) != wid: continue
		for i in (w.path as Array).size() - 1:
			var p0 := _pad_px(int(w.path[i][0]), int(w.path[i][1])); var p1 := _pad_px(int(w.path[i + 1][0]), int(w.path[i + 1][1]))
			var n := (p1 - p0).orthogonal().normalized()
			for off in [wb.touch.PICK_DP * BenchMobile.dp() * 0.6, 0.0]:
				for t in [0.5, 0.4, 0.6, 0.3, 0.7, 0.25, 0.75]:
					for sgn in [1.0, -1.0]:
						var p: Vector2 = p0.lerp(p1, t) + n * off * sgn
						if not _on_screen(p) or wb.touch._select_pin(p, wb.ray_hit(p)).x >= 0: continue
						if str(wb._pick_item(p, wb.touch.PICK_DP * BenchMobile.dp()).get("id", "")) == wid: return [p, off]
	return []

func _under(world: Vector3, px: Vector2, tol := 3.0) -> bool:
	return wb.cam.unproject_position(world).distance_to(px) <= tol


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
	ok(_find(wb.ui, "ViewKey") != null and labels.has("Undo") and labels.has("Redo") and labels.has("Wire") and labels.has("Menu"), "the rail has a View key, Undo and Redo beside its tool keys")
	var small := 0
	for b in wb.ui.find_children("*", "Button", true, false):
		if (b as Button).custom_minimum_size.y < BenchMobile.TARGET_DP * BenchMobile.dp() - 0.5: small += 1
	ok(small == 0, "every key is 48 dp or more (%d smaller)" % small)
	# headless text metrics blow the paper ticket up over the whole bench, and a Panel rightly swallows touches: hide the 2D
	# overlay for the bench gestures (look2_pad_flow does the same for its clicks)
	wb.ui.visible = false

	print("== the opened case, from above")
	await _tap(wb.cam.unproject_position(wb.case_node.global_position)); await _frames(5)
	ok(not wb.case_closed() and wb.touch.taps == 1, "a tap on the closed case opens it (one tap, not also a click)")
	wb.ui.visible = drawn; wb.changed.emit(); await _frames(2)
	if drawn: wb.touch.double_ms = 4000; wb.touch.long_ms = 2500   # a software renderer's frames are slower than a double tap, and a drag of six of them outlasts a long press
	var hold: float = wb.touch.long_ms / 1000.0 + 0.15
	wb.set_view(5, true); await _frames(4)
	ok(wb.view == 5 and wb.in_top_view() and is_equal_approx(wb.g_yaw, 0.0) and wb.g_pitch < deg_to_rad(-80.0), "the opened case is seen from above, north up (pitch %.0f degrees)" % rad_to_deg(wb.g_pitch))
	var fr: Rect2 = wb.ui.free_rect() if wb.ui.visible else Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var inside := true
	for q: Vector2i in [Vector2i(0, 0), Vector2i(wb.board.w - 1, 0), Vector2i(0, wb.board.h - 1), Vector2i(wb.board.w - 1, wb.board.h - 1)]:
		if not fr.has_point(_pad_px(q.x, q.y)): inside = false
	ok(inside, "the whole board is in the room the interface leaves (%s)" % str(fr))
	var hole_dp := wb.pad_pitch_px() / BenchMobile.dp()
	ok(hole_dp >= 14.0 or not drawn, "a hole is %.0f dp from the next (%.0f px, %s)" % [hole_dp, wb.pad_pitch_px(), str(root.get_visible_rect().size)])
	await _shot("1-top")
	var d0: float = wb.g_dist
	var em := InputEventMouseButton.new(); em.button_index = MOUSE_BUTTON_WHEEL_UP; em.pressed = true; em.position = _win(Vector2(960, 540)); em.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(em); await process_frame
	ok(is_equal_approx(wb.g_dist, d0), "a mouse event emulated from a finger does not reach the bench")

	print("== one finger slides the view")
	var e0 := _an_empty_place()
	ok(e0.x >= 0, "the view has an empty place to put a finger on (%s)" % str(e0))
	if e0.x < 0: _done(); return
	var step := Vector2(-140, 60) if e0.x > root.get_visible_rect().size.x * 0.5 else Vector2(140, 60)
	var g0: Vector3 = wb.touch._ground(e0)
	var t0: Vector3 = wb.g_tgt; var y0: float = wb.g_yaw; d0 = wb.g_dist; var p0: float = wb.g_pitch
	await _touch(0, e0, true); await _drag(0, e0, e0 + step)
	await _frames(2)
	ok(wb.touch.stroke == "pan" and _under(g0, e0 + step), "the place under the finger stays under it (%.1f px off)" % wb.cam.unproject_position(g0).distance_to(e0 + step))
	ok(wb.g_tgt.distance_to(t0) > 0.003 and is_equal_approx(wb.g_yaw, y0) and is_equal_approx(wb.g_dist, d0) and is_equal_approx(wb.g_pitch, p0), "it slides the view (%.0f mm) and does nothing else" % (wb.g_tgt.distance_to(t0) * 1000.0))
	ok(wb.tgt.is_equal_approx(wb.g_tgt), "nothing eases behind the finger")
	await _touch(0, e0 + step, false); await _frames(2)
	ok(wb.lit().is_empty() and wb.touch.stroke == "" and wb.tool == "select" and wb.wire_from.x < 0, "a drag is not a tap, and begins no wire")
	ok(not wb.in_top_view() and await _has_key("KeyTopview"), "the view moved: the touch bar has a Top view key")
	ok(await _key("KeyTopview") and wb.in_top_view() and wb.g_tgt.distance_to(t0) < 0.05, "Top view puts the board back")
	wb.set_view(5, true); await _frames(3)

	print("== two fingers")
	var vs := root.get_visible_rect().size
	var c := fr.get_center(); var half := minf(fr.size.x, fr.size.y) * 0.12
	var a := c - Vector2(half, 0); var b := c + Vector2(half, 0)
	ok(BenchTouch.turn_locked, "two fingers do not turn the view until Turn is on")
	d0 = wb.g_dist; y0 = wb.g_yaw; p0 = wb.g_pitch
	var gc: Vector3 = wb.touch._ground(c)
	await _touch(0, a, true); await _touch(1, b, true)
	# apart, and a little round each other as a real hand does
	await _drag2(a, a - Vector2(half, half * 0.3), b, b + Vector2(half, half * 0.3))
	await _frames(2)
	ok(wb.g_dist < d0 * 0.7, "fingers apart: the view goes closer (%.3f -> %.3f m)" % [d0, wb.g_dist])
	ok(_under(gc, c), "the zoom is about the point between the fingers (%.1f px off)" % wb.cam.unproject_position(gc).distance_to(c))
	ok(is_equal_approx(wb.g_yaw, y0) and is_equal_approx(wb.g_pitch, p0), "a pinch does not turn or tilt the view")
	await _touch(0, a - Vector2(half, half * 0.3), false); await _touch(1, b + Vector2(half, half * 0.3), false)
	ok(wb.touch.stroke == "" and wb.touch.fingers.is_empty(), "both fingers up: nothing is held")
	wb.set_view(5, true); await _frames(3)
	d0 = wb.g_dist; t0 = wb.g_tgt; gc = wb.touch._ground(c)
	var mv := Vector2(half, half * 0.6)
	await _touch(0, a, true); await _touch(1, b, true)
	await _drag2(a, a + mv, b, b + mv); await _frames(2)
	ok(absf(wb.g_dist - d0) < d0 * 0.02 and is_equal_approx(wb.g_yaw, y0) and _under(gc, c + mv), "two fingers moving together slide the view, and only slide it (%.1f px off)" % wb.cam.unproject_position(gc).distance_to(c + mv))
	await _touch(0, a + mv, false); await _touch(1, b + mv, false)
	wb.set_view(5, true); await _frames(3)
	y0 = wb.g_yaw
	await _touch(0, a, true); await _touch(1, b, true)
	await _drag2(a, c + (a - c).rotated(0.6), b, c + (b - c).rotated(0.6)); await _frames(2)
	ok(is_equal_approx(wb.g_yaw, y0), "a twist with Turn off turns nothing")
	await _touch(0, c + (a - c).rotated(0.6), false); await _touch(1, c + (b - c).rotated(0.6), false)
	ok(await _key("ViewKey") and await _key("TurnKey") and not BenchTouch.turn_locked, "the View key's plate has the Turn switch")
	wb.ui.view_menu = false
	wb.set_view(5, true); await _frames(3)
	y0 = wb.g_yaw; d0 = wb.g_dist; gc = wb.touch._ground(c)
	var ga: Vector3 = wb.touch._ground(c + (a - c).rotated(0.1))
	await _touch(0, a, true); await _touch(1, b, true)
	await _drag2(a, c + (a - c).rotated(0.7), b, c + (b - c).rotated(0.7)); await _frames(2)
	ok(absf(angle_difference(y0, wb.g_yaw)) > 0.4 and _under(gc, c, 4.0), "with Turn on a twist turns the view about the point between the fingers (%.0f degrees)" % rad_to_deg(angle_difference(y0, wb.g_yaw)))
	ok(wb.cam.unproject_position(ga).distance_to(c + (a - c).rotated(0.7)) < half * 0.25, "the bench turns with the fingers, not against them")
	await _touch(0, c + (a - c).rotated(0.7), false); await _touch(1, c + (b - c).rotated(0.7), false)
	BenchTouch.turn_locked = true
	e0 = _an_empty_place()
	if e0.x >= 0:
		await _tap(e0); await _tap(e0); await _frames(3)
		ok(is_equal_approx(wb.g_yaw, 0.0) and absf(wb.g_dist - float(wb.top_pose()[3])) < 0.001, "a double tap on an empty place: the view from above again")
	wb.set_view(5, true); await _frames(3)

	print("== a wire: tap a leg, tap another")
	var legs := _two_legs()
	ok(legs.size() == 2, "the board has two legs to wire (%s)" % str(legs))
	if legs.size() < 2: _done(); return
	var la: Vector2i = legs[0]; var lb: Vector2i = legs[1]
	var pa := _pad_px(la.x, la.y); var pb := _pad_px(lb.x, lb.y)
	var n0: int = wb.backend.wires.size(); var u0: int = wb.backend.undo_depth
	ok(wb.tool == "select", "nothing in hand: no Wire key first")
	await _tap(pa); await _frames(2)
	ok(wb.tool == "wire" and wb.wire_from == la and wb.wire_quick, "a tap on a leg begins a wire there (%s)" % wb.note)
	ok(wb.board._marks.size() == 1 and wb.board._targets.size() > 0, "the first end keeps a ring and every pad an end can go to lights")
	ok(await _has_key("KeyCancel"), "the touch bar has Cancel while the wire is begun")
	await _shot("2-wire-begun")
	var near_b := pb + Vector2(wb.touch._reach() * 0.35, 0).rotated(1.0)   # a finger is never dead on a leg
	if wb.touch_target(near_b, wb.touch._reach()) != lb: near_b = pb
	await _tap(near_b); await _frames(3)
	var wid := _wire_between(la, lb)
	ok(wb.backend.wires.size() == n0 + 1 and wid != "", "a tap near another leg draws the wire to it (%s)" % wb.note)
	ok(wb.tool == "select" and wb.wire_from.x < 0 and wb.board._marks.is_empty(), "the bench is back on Select, nothing begun")
	ok(wb.backend.undo_depth == u0 + 1, "one edit to take back")

	print("== a wire lit, Delete and Undo beside it")
	var on := _on_wire(wid)
	ok(not on.is_empty(), "the wire can be tapped clear of its legs")
	if not on.is_empty():
		await _tap(on[0]); await _frames(3)
		ok(str(wb.lit().get("id", "")) == wid and wb.tool == "select", "a tap %.0f px off the wire lights it" % float(on[1]))
		wb.ui.visible = true; wb.changed.emit(); await _frames(3)
		var sel := _find(wb.ui, "SelBar") as Control
		ok(sel != null and sel.visible and _texts(sel).has("Delete") and _texts(sel).has("Undo"), "Delete and Undo hang beside the lit wire")
		if sel != null:
			var sr := sel.get_global_rect()
			ok(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(sr) and not sr.intersects(wb.ui.sel_rect()), "they are on the screen and not over the wire (%s beside %s)" % [str(sr), str(wb.ui.sel_rect())])
		await _shot("3-wire-lit")
		wb.ui.visible = drawn
		ok(await _key("KeyDelete") and _wire_between(la, lb) == "" and wb.lit().is_empty(), "Delete removes it (%s)" % wb.note)
		wb.undo(); await _frames(3)
		ok(_wire_between(la, lb) != "", "Undo puts it back")
		wb.undo(); await _frames(3)
		ok(_wire_between(la, lb) == "" and wb.backend.wires.size() == n0, "Undo again: the wire was never drawn")
		ok(wb.backend.redo_depth > 0, "there is an edit to redo")
		wb.redo(); await _frames(3)
		ok(_wire_between(la, lb) != "", "Redo draws it again (%s)" % wb.note)
		wb.undo(); await _frames(3)
		await _tap(on[0]); await _frames(2)
		ok(wb.lit().is_empty() and wb.wire_from.x < 0, "a tap where the wire was lights nothing and begins nothing")

	print("== a wire: drag from leg to leg")
	wb.set_view(5, true); await _frames(3)
	pa = _pad_px(la.x, la.y); pb = _pad_px(lb.x, lb.y)
	t0 = wb.g_tgt
	await _touch(0, pa, true); await _frames(1)
	ok(wb.touch.stroke == "pin", "a finger down on a leg holds the leg")
	await _drag(0, pa, pa.lerp(pb, 0.5)); await _frames(1)
	ok(wb.touch.stroke == "wire" and wb.wire_from == la and wb.wire_preview != null, "dragged off it: a wire follows the finger (%s from %s, %s)" % [wb.touch.stroke, str(wb.wire_from), str(wb.wire_preview)])
	ok(wb.g_tgt.is_equal_approx(t0), "the view does not move under a wire")
	await _shot("4-wire-drag")
	await _drag(0, pa.lerp(pb, 0.5), pb); await _frames(1)
	ok(wb.hover_pad == lb, "over the other leg the end is on it")
	await _touch(0, pb, false); await _frames(3)
	ok(_wire_between(la, lb) != "" and wb.tool == "select" and wb.wire_preview == null, "lifted there: the wire is drawn")
	wb.undo(); await _frames(3)
	e0 = _an_empty_place()
	await _touch(0, pa, true); await _drag(0, pa, e0); await _touch(0, e0, false); await _frames(2)
	ok(wb.backend.wires.size() == n0 and wb.wire_from.x < 0 and wb.tool == "select", "a drag that ends on no leg draws nothing and leaves nothing begun (%s)" % wb.note)
	await _tap(pa); await _frames(1); await _tap(e0); await _frames(2)
	ok(wb.wire_from.x < 0 and wb.tool == "select" and wb.backend.wires.size() == n0, "begun by a tap, a tap on an empty place drops it")
	await _tap(pa); await _frames(1)
	ok(await _key("KeyCancel") and wb.wire_from.x < 0 and wb.tool == "select", "so does Cancel")
	var leg := pa   # a leg of a part that can be taken off, where there is one on the screen
	for p in wb.backend.parts:
		if bool(p.get("fixed", false)) or (p.pins as Array).is_empty(): continue
		var lp := _pad_px(int(p.pins[0][0]), int(p.pins[0][1]))
		if _on_screen(lp) and wb.touch._select_pin(lp, wb.ray_hit(lp)) == Vector2i(int(p.pins[0][0]), int(p.pins[0][1])) and str(wb._pick_item(lp, wb.touch.PICK_DP * BenchMobile.dp()).get("kind", "")) == "part": leg = lp; break
	var own: Dictionary = wb._pick_item(leg, wb.touch.PICK_DP * BenchMobile.dp())
	await _tap(leg); await _frames(1); await _tap(leg); await _frames(2)
	ok(wb.wire_from.x < 0 and wb.tool == "select" and str(wb.lit().get("id", "")) == str(own.get("id", "")), "a second tap on the first leg drops the wire and lights what the leg belongs to (%s)" % str(wb.lit().get("label", "nothing there")))
	if not wb.lit().is_empty(): await _tap(e0); await _frames(2)
	await _tap(pa); await _frames(1)
	t0 = wb.g_tgt
	await _touch(0, e0, true); await _drag(0, e0, e0 + step * 0.5); await _touch(0, e0 + step * 0.5, false); await _frames(2)
	ok(wb.wire_from == la and wb.g_tgt.distance_to(t0) > 0.001, "with a wire begun, a drag from an empty place still slides the view (from %s, %.1f mm, at %s)" % [str(wb.wire_from), wb.g_tgt.distance_to(t0) * 1000.0, str(e0)])
	await _touch(0, _pad_px(la.x, la.y), true); await _drag(0, _pad_px(la.x, la.y), _pad_px(la.x, la.y).lerp(_pad_px(lb.x, lb.y), 0.5))
	await _touch(1, e0, true); await _frames(2)
	ok(wb.touch.stroke == "multi" and wb.wire_from == la, "a second finger takes the gesture; the wire stays begun")
	await _touch(0, pa, false); await _touch(1, e0, false); await _frames(2)
	ok(wb.wire_from == la and wb.backend.wires.size() == n0, "lifting both fingers draws no wire")
	wb.wire_cancel(); wb.set_view(5, true); await _frames(3)

	print("== the Wire key: several wires, and an end on an empty hole")
	wb.set_tool("wire"); await _frames(2)
	wb.finger_reach = wb.touch._reach()
	var free := Vector2i(-1, -1)   # an empty hole that a finger with the Wire key means (no leg in reach, none one hole off)
	for y in wb.board.h:
		for x in wb.board.w:
			var fp := _pad_px(x, y)
			if free.x < 0 and _on_screen(fp) and not wb._pad_used(Vector2i(x, y)) and wb.touch_target(fp, wb.touch._reach()).x < 0 and wb.ray_pad(fp) == Vector2i(x, y): free = Vector2i(x, y)
	pa = _pad_px(la.x, la.y); pb = _pad_px(lb.x, lb.y)
	await _tap(pa); await _frames(1); await _tap(pb); await _frames(2)
	ok(_wire_between(la, lb) != "" and wb.tool == "wire" and wb.wire_from.x < 0, "tap, tap draws a wire and the Wire key stays down for the next")
	ok(free.x >= 0, "the board has an empty hole clear of every leg")
	if free.x >= 0:
		await _tap(_pad_px(free.x, free.y)); await _frames(1)
		ok(wb.wire_from == free, "with the Wire key a tap on an empty hole begins a wire there (%s, not %s)" % [str(wb.wire_from), str(free)])
		wb.wire_cancel()
	wb.esc(); await _frames(2)
	while wb.backend.undo_depth > u0: wb.undo()
	await _frames(2)

	print("== a meter lead")
	wb.set_tool("red"); await _frames(2)
	wb.set_view(5, true); await _frames(3)
	pa = _pad_px(la.x, la.y)
	var near_a := pa + Vector2(0, wb.touch._reach() * 0.3)
	if wb.touch_target(near_a, wb.touch._reach()) != la: near_a = pa
	await _tap(near_a); await _frames(2)
	ok(wb.tool == "black", "a tap near a leg puts the red lead on it; the black one is in hand (%s)" % wb.note)
	wb.esc(); await _frames(2)

	print("== a part from the box")
	wb.ui.ticket_folded = true; wb.changed.emit()   # (a phone's ticket lies over the box in the work view until it is folded)
	wb.set_view(2, true); await _frames(4)
	var tag := Vector2(-1, -1)
	for tc in wb.sort_box.tag_corners():
		var m := Vector3.ZERO
		for q in tc: m += q
		var tp := wb.cam.unproject_position(m / float((tc as Array).size()))
		if tag.x < 0 and Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(-8.0).has_point(tp) and not (wb.ui.visible and wb.ui.panel_at(tp)) and not wb._tray_slot_hit(wb.ray_hit(tp)).is_empty(): tag = tp
	await _shot("5-work")
	if tag.x < 0: print("  (the box has no compartment on the screen here: not checked)")
	else:
		await _tap(tag); await _frames(3)
		ok(wb.tool == "place" and wb.view == 5, "a tap on a compartment takes the part, and the view goes to the board from above (%s)" % wb.note)
		wb.esc(); await _frames(2)
	wb.ui.ticket_folded = false; wb.changed.emit(); await _frames(2)

	print("== a part: tap, long press")
	wb.set_view(5, true); await _frames(3)
	var part := _a_part()
	ok(not part.is_empty(), "the board has a part to pick")
	if part.is_empty(): _done(); return
	if wb.touch._select_pin(part[1], wb.ray_hit(part[1])).x >= 0:
		ok(true, "(the part's body is all legs at this size: a long press lights it)")
	else:
		await _tap(part[1]); await _frames(2)
		ok(str(wb.lit().get("id", "")) == str(part[0]), "a tap on a part's body lights it (%s)" % str(wb.lit().get("label", "")))
		e0 = _an_empty_place()
		await _tap(e0); await _frames(2)
		ok(wb.lit().is_empty(), "a tap on an empty place puts the light out")
	await _wait(wb.touch.double_ms / 1000.0 + 0.1)   # (not a double tap with what follows)
	var lp0: int = wb.touch.long_presses
	await _touch(0, part[1], true); await _wait(hold)
	ok(wb.touch.long_presses == lp0 + 1 and str(wb.lit().get("id", "")) == str(part[0]), "a long press on a part lights and names it first")
	await _touch(0, part[1], false); await _frames(2)
	ok(str(wb.lit().get("id", "")) == str(part[0]) and wb.wire_from.x < 0, "lifting the finger after a long press is not a tap")
	var depth0: int = wb.backend.undo_depth
	await _touch(0, part[1], true); await _wait(hold); await _touch(0, part[1], false); await _frames(2)
	ok(wb.touch.long_presses == lp0 + 2 and wb.lit().is_empty(), "a long press on the lit part is the right-click: it is taken off (%s)" % wb.note)
	if wb.backend.undo_depth > depth0: wb.undo(); await _frames(2)

	print("== Back on the bench")
	wb.ui.visible = true
	wb.ui.view_menu = true; wb.changed.emit(); await _frames(2)
	ok(_find(wb.ui, "ViewPlate") != null and _texts(_find(wb.ui, "ViewPlate")).size() == 6, "the View key opens the five views and the Turn switch")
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
		ok(not wb.pause_menu and not wb.low_power and not OS.low_processor_usage_mode, "back in front: running again, full speed (tests/look2_resume_flow.gd has the rest)")
		wb.set_pause(true); await _frames(2)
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
