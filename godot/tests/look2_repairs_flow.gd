extends SceneTree
## LOOK2 chapter 9, Repairs, on the bench: R-1 the cassette player, R-2 the CD player, R-3 the television. Each gadget arrives
## closed with its tag and the customer's words; it opens (the top or hood comes off) to its board and mechanism; the fault is
## measured with the bench meter and the reading matches the engine oracle (src/engine/repairs.test.ts, the level headers); a
## wrong fix leaves it broken and the gadget says the true reason; the right fix makes it work, and the gadget shows it (reels at
## speed, the disc spinning and the LCD counting, the picture full and steady). R-3: power is refused until the card is read,
## every edit is refused while it is plugged in, charged or unchecked (the refusal says why), the tools go on in the safe order,
## the meter checks the capacitor, a run charges it again. The repair card is docked at a side and covers no instrument, at most 30 % wide, text 16 px
## or more, sentence case. Chapter 9 follows 6-7 in the job list.
##   godot --headless --path godot -s res://tests/look2_repairs_flow.gd          (exit code 0 = green; needs godot/sidecar/bridge.mjs)
const ResultCheck := preload("res://tests/result_check.gd")
var wb: Workbench
var trap := ErrorTrap.new()
var fails := 0
var checks := 0
const BAD := ["real", "really", "reality", "realistic", "realism"]

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_MUTE", "1")
	OS.add_logger(trap)
	_run()

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _step(sec: float) -> void:
	for i in int(sec / 0.05): wb.backend.step(0.05); await process_frame

func _plain(txt: String) -> bool:
	var low := txt.to_lower()
	for w in BAD:
		var rx := RegEx.new(); rx.compile("\\b%s\\b" % w)
		if rx.search(low) != null: return false
	return true

func _power(on: bool) -> void:
	if wb.backend.powered != on: wb.toggle_power()
	await _step(1.0)

func _g() -> Dictionary: return wb.repair_desk.gadget_q

func _meter(red: Array, black: Array) -> float:
	wb.backend.set_dial("V"); wb.backend.set_probe("red", red); wb.backend.set_probe("black", black)
	await _step(0.3)
	var d: Dictionary = wb.backend.dmm()
	var v := float(str(d.get("text", "nan")).replace(" ", ""))
	if str(d.get("unit", "")) == "mV": v /= 1000.0
	return v

func _leads_off() -> void:
	wb.backend.set_probe("red", null); wb.backend.set_probe("black", null)

func _item(pid: String, value, variant: String, kind: String) -> Dictionary:
	return {"partId": pid, "value": value, "variant": variant, "kind": kind}

func _uid_at(pid: String, x: int, y: int) -> String:
	for p in wb.backend.parts: if str(p.partId) == pid and int(p.x) == x and int(p.y) == y: return str(p.uid)
	return ""

## The card on the right: docked to the right edge, at most 30 % of the width, every text 16 px or more, sentence case.
func _card(id: String, when: String) -> void:
	wb.repair_desk._refresh(true); await _frames(3)
	var pn: PanelContainer = wb.repair_desk.panel
	var vs: Vector2 = wb.get_viewport().get_visible_rect().size
	var right := pn.position.x + pn.size.x >= vs.x - 40.0 and pn.position.x > vs.x * 0.5
	var left := pn.position.x <= 40.0 and pn.position.x + pn.size.x < vs.x * 0.5   # Q8: the television's card sits left, clear of the scope and supply
	if wb.repair_desk.safety_modal():   # Q13: R-3's unread safety card is a centred modal over a dimmed bench (the docked card covered the meter's edge)
		var mid := absf(pn.position.x + pn.size.x * 0.5 - vs.x * 0.5) <= 1.0
		ok(pn.is_visible_in_tree() and mid and pn.size.x <= vs.x * 0.46 + 0.5 and wb.repair_desk.dim.visible,
			"%s %s: the unread safety card is centred over the dimmed bench, %.0f of %.0f px wide (%.0f %%)" % [id, when, pn.size.x, vs.x, 100.0 * pn.size.x / vs.x])
	else:
		ok(pn.is_visible_in_tree() and pn.size.x <= vs.x * 0.30 + 0.5 and (right or left),
			"%s %s: the card is docked at a side (%s), %.0f of %.0f px wide (%.0f %%)" % [id, when, "right" if right else "left", pn.size.x, vs.x, 100.0 * pn.size.x / vs.x])
	var small: Array = []; var caps: Array = []; var bad: Array = []
	for c in pn.find_children("*", "", true, false):
		var txt := ""; var sz := 99
		if c is Label: txt = (c as Label).text; sz = (c as Label).get_theme_font_size("font_size")
		elif c is Button: txt = (c as Button).text; sz = (c as Button).get_theme_font_size("font_size")
		else: continue
		if sz < 16: small.append("%s (%d)" % [txt.left(20), sz])
		var t2 := txt.lstrip("0123456789. [x]")
		if t2.length() > 0 and t2[0] != t2[0].to_upper(): caps.append(txt.left(24))
		var words := txt.split(" ")
		for wd in words: if wd.length() > 3 and wd == wd.to_upper() and wd.to_lower() != wd.to_upper() and not wd.is_valid_float() and wd != "RPM": caps.append(wd)
		if not _plain(txt): bad.append(txt.left(30))
	ok(small.is_empty(), "%s %s: every text on the card is 16 px or more %s" % [id, when, str(small)])
	ok(caps.is_empty(), "%s %s: sentence case on the card %s" % [id, when, str(caps)])
	ok(bad.is_empty(), "%s %s: no banned words on the card %s" % [id, when, str(bad)])

## A part out and a new one in at the same holes, the wires that hung only on its legs put back (as a player re-solders them).
func _swap(uid: String, item: Dictionary, x: int, y: int, rot: int) -> bool:
	var paths: Array = []
	for w in wb.backend.wires: paths.append(w.path)
	wb.backend.delete_part(uid)
	var r: Dictionary = wb.backend.place(item, x, y, rot)
	if not bool(r.ok): return false
	var now := {}
	for w in wb.backend.wires: now[str(w.path)] = true
	for pth in paths: if not now.has(str(pth)): wb.backend._act("addWire", [pth])
	wb.backend._after_edit()
	return wb.backend.wires.size() == paths.size()

func _arrive(id: String, kind: String) -> void:
	print("== ", id)
	ok(wb.ticket_id == id and wb.mode == "job", "%s is the open job" % id)
	ok(wb.case_node is RepairGadget and (wb.case_node as RepairGadget).kind == kind, "%s arrives as its gadget (%s)" % [id, kind])
	ok(wb.case_closed(), "%s arrives closed" % id)
	var al := wb.arrival_line()
	ok(Workbench.ARRIVE_LINE.has(id) and _plain(al), "the arrival line says what the customer sees: %s" % al)
	ok(wb.repair_desk != null and wb.repair_desk.panel.is_visible_in_tree(), "%s: the repair card is on the right" % id)
	var tag: Node3D = wb.case_node.tag
	ok(tag != null and tag.visible, "%s: the work-order tag is tied on" % id)
	if not (id == "R-3" and wb.backend.safety_pending()): await _card_clear(id, "closed")   # R-3: checked once its safety card is read

## Q8: the repair card on the right never covers the meter, the supply or the scope (it sat over the meter and the supply knobs).
## Headless draws on a square canvas, so the card and the instruments are placed for 16:9 and 16:10 canvases with the camera's maths.
## 12-01 (R-3 still: the card lay over the parts bin and its tags): the parts bin is held too, and the three window sizes are stood in for
## (the canvas is 1920 wide at 16:10 and 1080 high at 16:9; at 1280x800 the fonts grow to 16 real px, so the card is taller), each with the
## work view's own pose for that aspect.
func _card_clear(id: String, when: String) -> void:
	for i in 40: wb._update_camera(0.1)
	await _frames(3)
	var hit: Array = []
	var ui = wb.ui
	for win in [Vector2(1280, 800), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var vs := Vector2(1920.0, 1920.0 / win.aspect()) if win.aspect() < 1920.0 / 1080.0 else Vector2(1080.0 * win.aspect(), 1080.0)
		ui.fs_win_w = int(win.x); ui.refit(); wb.repair_desk._refresh(true); await _frames(3)
		var cr: Rect2 = wb.repair_desk.card_rect(vs)
		var poses: Array = [[wb.g_tgt, wb.g_yaw, wb.g_pitch, wb.g_dist]]
		if wb.view == 2: poses = [wb.repair_desk.view_pose(wb.work_pose(vs.aspect()))]
		# open, view 1 too (key 1: the whole bench, every instrument in frame; the R-3 still that showed the card over the bin)
		if when == "open": poses.append([wb.board_centre() + Workbench.V1_TGT, deg_to_rad(Workbench.V1_YAW), deg_to_rad(Workbench.V1_PITCH), Workbench.V1_DIST * (1.78 / clampf(vs.aspect(), 1.3, 2.4))])
		for pose in poses:
			for inst in [wb.dmm, wb.psu, wb.scope, wb.sort_box, wb.iso_box, wb.board]:
				if inst == null or not (inst as Node3D).is_visible_in_tree(): continue
				var bb := CableRoute.merged(inst, [], true); var pts: Array = []
				for i in 8: pts.append((inst as Node3D).global_transform * (bb.position + bb.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)))
				var ir: Rect2 = wb._pose_rect(pose[0], pose[1], pose[2], pose[3], vs.aspect(), pts)
				var ov := cr.intersection(ir)
				if ov.get_area() > 400.0: hit.append("%s at %s, view %s: %s by %s" % [_inst_name(inst), str(win), "work" if pose == poses[0] and wb.view == 2 else "1", str(Rect2i(cr)), str(Vector2i(ov.size))])
	# the newer repairs (R-4 on): the gadget itself is not buried under the card or the ticket: the card covers under half of it
	if wb.case_node is RepairGadget and (wb.case_node as RepairGadget).kind in ["boombox", "handheld", "vcr", "pager"]:
		var gb := CableRoute.merged(wb.case_node.body, [], true); var gpts: Array = []
		for i in 8: gpts.append(wb.case_node.body.global_transform * (gb.position + gb.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)))
		for win in [Vector2(1280, 800), Vector2(1920, 1080)]:
			var vs := Vector2(1920.0, 1920.0 / win.aspect()) if win.aspect() < 1920.0 / 1080.0 else Vector2(1080.0 * win.aspect(), 1080.0)
			ui.fs_win_w = int(win.x); ui.refit(); wb.repair_desk._refresh(true); await _frames(3)
			var pose: Array = wb.repair_desk.view_pose(wb.work_pose(vs.aspect())) if wb.view == 2 else [wb.g_tgt, wb.g_yaw, wb.g_pitch, wb.g_dist]
			var gr: Rect2 = wb._pose_rect(pose[0], pose[1], pose[2], pose[3], vs.aspect(), gpts)
			var covered := wb.repair_desk.card_rect(vs).intersection(gr).get_area() / maxf(gr.get_area(), 1.0)
			ok(covered < 0.5, "%s %s: the card covers %.0f %% of the gadget at %s (under 50 %%)" % [id, when, covered * 100.0, str(win)])
	ui.fs_win_w = 0; ui.refit(); wb.repair_desk._refresh(true); await _frames(3)
	ok(hit.is_empty(), "%s %s: the repair card covers no instrument (nor the isolation transformer) and not the parts bin at 1280x800, 1920x1080 and 2560x1440 (%s)" % [id, when, str(hit)])

func _inst_name(n: Node) -> String: return n.get_script().resource_path.get_file().get_basename() if n.get_script() else str(n.name)

func _open(id: String) -> void:
	var gd0: RepairGadget = wb.case_node
	ok(not gd0.service.visible and not wb.board.visible, "%s closed: no tray and no board on the bench, only the gadget (BUGS R14: no hood)" % id)
	wb.open_case(); await _frames(70)
	ok(not wb.case_closed() and gd0.service.visible and wb.board.visible, "%s opens: the service tray and the board come out (%s)" % [id, wb.note.left(60)])
	ok(Workbench.OPEN_LINE.has(id) and _plain(wb.note), "%s: the open line says what is inside" % id)
	var generic: Array = []
	for u in wb.parts3d: if (wb.parts3d[u] as Part3D).generic: generic.append(u)
	ok(generic.is_empty(), "%s: every part on the board has a model of its own %s" % [id, str(generic)])

## ------------------------------------------------------------------------------------------------ second pass (11-30): object, views, cards

## The gadget at its own size: a pocket player is pocket-sized, the board is on the service tray beside it.
func _size(id: String, lo: Vector3, hi: Vector3) -> void:
	var gd: RepairGadget = wb.case_node
	var bb := CableRoute.merged(gd.body, [gd.antenna] if gd.antenna != null else [], true)   # in the gadget's own frame (x across, y up, z front to back); the aerial is measured on its own (_aerial)
	var ok_size := bb.size.x >= lo.x and bb.size.x <= hi.x and bb.size.y >= lo.y and bb.size.y <= hi.y and bb.size.z >= lo.z and bb.size.z <= hi.z
	ok(ok_size, "%s: the gadget is its own size, %.0f x %.0f x %.0f mm (between %s and %s)" % [id, bb.size.x * 1000, bb.size.y * 1000, bb.size.z * 1000, str(lo * 1000), str(hi * 1000)])
	# the board's tray and the gadget do not overlap: no corner of either footprint inside the other
	var tray := AABB(Vector3(-gd.size.x * 0.5, -1.0, -gd.size.z * 0.5), Vector3(gd.size.x, 2.0, gd.size.z))
	var inside := 0
	for cx in [0, 1]: for cz in [0, 1]:
		var lc := bb.position + Vector3(bb.size.x * cx, 0.0, bb.size.z * cz)
		var wc: Vector3 = gd.to_local(gd.body.to_global(lc))
		if tray.has_point(Vector3(wc.x, 0.0, wc.z)): inside += 1
		var tc: Vector3 = gd.body.to_local(gd.to_global(Vector3(tray.position.x + tray.size.x * cx, 0.0, tray.position.z + tray.size.z * cz)))
		if bb.grow(-0.001).has_point(Vector3(tc.x, bb.get_center().y, tc.z)): inside += 1
	ok(inside == 0, "%s: the board is out on its tray (%.0f x %.0f mm), the gadget beside it" % [id, gd.size.x * 1000, gd.size.z * 1000])

func _on_screen(p: Vector3) -> Vector2:
	var cam := wb.cam
	var off := Vector3(0, 0, wb.g_dist).rotated(Vector3.RIGHT, wb.g_pitch).rotated(Vector3.UP, wb.g_yaw)
	var c := Camera3D.new(); c.fov = cam.fov; wb.add_child(c); c.position = wb.g_tgt + off; c.look_at(wb.g_tgt)
	var sp := c.unproject_position(p); var behind := c.is_position_behind(p)
	c.queue_free()
	return Vector2(-1, -1) if behind else sp

## The share of the viewport that the tray, its cable and the lead cover while closed: the bounding boxes of their visible meshes
## projected with the hero camera (0 when they are hidden, as they should be closed).
func _screen_share(gd: RepairGadget) -> float:
	var vs: Vector2 = wb.get_viewport().get_visible_rect().size
	var area := 0.0
	var nodes: Array = [gd.service, gd.ribbon, gd.hv_lead, gd.lid]
	for root in nodes:
		if root == null or not is_instance_valid(root): continue
		var items: Array = root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D: items.append(root)
		for mi in items:
			if not (mi as MeshInstance3D).is_visible_in_tree() or (mi as MeshInstance3D).mesh == null: continue
			var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_aabb()
			var lo := Vector2(1e9, 1e9); var hi := Vector2(-1e9, -1e9)
			for k in 8:
				var q := _on_screen(bb.get_endpoint(k))
				if q.x < -0.5: continue
				lo = lo.min(q); hi = hi.max(q)
			if hi.x > lo.x: area += Rect2(lo, hi - lo).intersection(Rect2(Vector2.ZERO, vs)).get_area()
	return area / (vs.x * vs.y)

## Closed (or handed back): the camera's goal is the gadget, close; open: the gadget and the board both in the clear middle.
func _views(id: String, open: bool) -> void:
	var gd: RepairGadget = wb.case_node
	var vs: Vector2 = wb.get_viewport().get_visible_rect().size
	wb.set_view(2); await _frames(40 if open else 2)   # the camera glides: an open case has to be given the time it needs
	var g := _on_screen(gd.body.global_position + Vector3(0, 0.02, 0))
	var b := _on_screen(wb.board_centre())
	var mid := Rect2(vs.x * 0.22, vs.y * 0.05, vs.x * 0.56, vs.y * 0.9)
	if not open:
		var cover := _screen_share(gd)
		ok(cover < 0.02, "%s closed hero view: everything of the tray and cable covers %.1f %% of the viewport (under 2 %%)" % [id, cover * 100.0])
		var marks: Array = []
		for n in gd.find_children("*", "", true, false): if str(n.name).to_lower().contains("chevron") or str(n.name).to_lower().contains("logo") or n.has_meta("mark"): marks.append(n.name)
		ok(marks.is_empty(), "%s: no chevron, logo or mark mesh %s" % [id, str(marks)])
		ok(wb.g_tgt.distance_to(gd.body.global_position) < 0.16 and wb.g_dist < (0.9 if gd.kind in ["crt", "boombox", "vcr"] else 0.45) and mid.has_point(g), "%s closed: the gadget is the hero, in the middle of the frame (%s, camera %.2f m)" % [id, str(g.round()), wb.g_dist])
	else:
		if gd.kind in ["handheld", "pager"]:
			# R-5 and R-7 now stand forward, left of the tray, below the cards (12-07 art read: the screen and the text must be big). The headless canvas is
			# square and its middle band no test of that, so this is judged in the real 16:9 frame: the board is in the middle, the screen (R-5) or the
			# whole pager (R-7) lies inside the frame, and the card and the ticket cover under 3 % of it. The old centre-point test still holds for the rest.
			var vs9 := Vector2(1920.0, 1080.0)
			var pose9: Array = wb.repair_desk.view_pose(wb.work_pose(vs9.aspect()))
			var gp: Array = []
			if gd.kind == "handheld":
				var c9: Vector3 = gd.sprite.global_position; var h9: Vector3 = gd.body.global_transform.basis.x.normalized() * 0.031 * gd.body.scale.x
				var d9: Vector3 = gd.body.global_transform.basis.z.normalized() * 0.023 * gd.body.scale.x
				for sx in [-1, 1]: for sz in [-1, 1]: gp.append(c9 + h9 * sx + d9 * sz)
			else:
				var gb := CableRoute.merged(gd.body, [], true)
				for i in 8: gp.append(gd.body.global_transform * (gb.position + gb.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)))
			var gr9: Rect2 = wb._pose_rect(pose9[0], pose9[1], pose9[2], pose9[3], vs9.aspect(), gp)
			if gd.kind == "handheld":   # 12-07 art read: the whole gadget, not only its screen, is in the frame (it was cut by the left edge)
				var gw := CableRoute.merged(gd.body, [], true); var wp9: Array = []
				for i in 8: wp9.append(gd.body.global_transform * (gw.position + gw.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)))
				var wr9: Rect2 = wb._pose_rect(pose9[0], pose9[1], pose9[2], pose9[3], vs9.aspect(), wp9)
				ok(Rect2(Vector2.ZERO, vs9).encloses(wr9), "%s open: the whole handheld lies in the 1920x1080 frame (%s)" % [id, str(Rect2i(wr9))])
			var overlap := wb.repair_desk.card_rect(vs9).intersection(gr9).get_area() / maxf(gr9.get_area(), 1.0)
			ok(mid.grow(vs.x * 0.06).has_point(b) and Rect2(Vector2.ZERO, vs9).encloses(gr9.grow(-2.0)) and overlap < 0.03, "%s open: the board %s is in the middle and the %s %s lies in the 1920x1080 frame, %.1f %% under the card (under 3 %%)" % [id, str(b.round()), "screen" if gd.kind == "handheld" else "pager", str(Rect2i(gr9)), overlap * 100.0])
		else:
			ok(mid.has_point(g) and mid.grow(vs.x * 0.06).has_point(b), "%s open: the gadget %s and the board %s are both in the frame, clear of the ticket" % [id, str(g.round()), str(b.round())])

## The idea cards: open on arrival before anything else, one picture per step, words before the formula, Next through, Skip, replay.
func _concept(id: String, pics: Array) -> void:
	var dk: RepairDesk = wb.repair_desk
	await _frames(3)
	ok(dk.concept != null and is_instance_valid(dk.concept) and dk.concept.panel.is_visible_in_tree(), "%s: the idea cards open as the job arrives" % id)
	if dk.concept == null or not is_instance_valid(dk.concept): return
	var st: Array = dk.concept.cur_card().steps
	var got: Array = st.map(func(x): return str(x.get("pic", "")))
	ok(got == pics, "%s: the cards are %s (%s)" % [id, str(pics), str(got)])
	var bad: Array = []; var nonum: Array = []
	for i in st.size():
		var x: Dictionary = st[i]
		var t := str(x.get("text", ""))
		if t == "" or not _plain(t) or t[0] != t[0].to_upper(): bad.append(i)
		if x.get("plot", null) is Dictionary:
			for v in (x.plot.get("x", []) as Array) + (x.plot.get("y", []) as Array): if not is_finite(float(v)): nonum.append(i)
	ok(bad.is_empty() and nonum.is_empty(), "%s: every card has plain words in sentence case and finite numbers (bad %s, not finite %s)" % [id, str(bad), str(nonum)])
	ok(str(st[st.size() - 1].get("formula", "")) != "" and str(st[0].get("formula", "")) == "" or st.size() == 1, "%s: the formula comes last, words first" % id)
	var sizes: Array = []
	for c in dk.concept.panel.find_children("*", "", true, false):
		if c is Label and (c as Label).text != "" and (c as Label).get_theme_font_size("font_size") < 16: sizes.append((c as Label).text.left(20))
	ok(sizes.is_empty(), "%s: every text on the cards is 16 px or more %s" % [id, str(sizes)])
	for i in st.size(): dk.concept.go(i + 1); await _frames(2)
	await _frames(2)
	ok(dk.concept == null or not is_instance_valid(dk.concept), "%s: Next through the last card closes them" % id)
	dk.show_concept(0); await _frames(3)
	ok(dk.concept != null and is_instance_valid(dk.concept) and dk.concept.at == 0, "%s: How it works opens the cards again" % id)
	dk.concept.skip(); await _frames(2)
	ok(not is_instance_valid(dk.concept), "%s: Skip closes them" % id)

func _run() -> void:
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	wb.start_job(); await _frames(10)
	ok(Workbench.BENCH_JOBS.slice(30) == ["R-1", "R-2", "R-3", "R-4", "R-5", "R-6", "R-7"], "chapter 9 follows 6-7 in the job list, R-3 then R-4 then R-5 then R-6 then R-7")
	ok(not wb._ticket_open("R-1"), "R-1 is locked on a fresh campaign (it needs 5-1)")
	wb.backend.unlock_through("R-1")
	ok(wb._ticket_open("R-1"), "R-1 opens after the jobs before it")
	wb.start_job("R-1"); await _frames(10)
	await _r1()
	await _r2()
	await _r3()
	await _r4()
	await _r5()
	await _r6()
	await _r7()
	ok(trap.count == 0, "zero script errors in the whole session (%d: %s)" % [trap.count, str(trap.lines.slice(0, 3))])
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)

## ------------------------------------------------------------------------------------------------ R-1

func _r1() -> void:
	await _arrive("R-1", "tape")
	var gd: RepairGadget = wb.case_node
	await _concept("R-1", ["capstan", "motor_speed", "follower"])
	await _size("R-1", Vector3(0.08, 0.025, 0.10), Vector3(0.12, 0.06, 0.16))
	await _views("R-1", false)
	ok(gd.ribbon != null and gd.counter != null, "R-1: the flat cable from the player to the tray and the tape counter are there")
	await _card("R-1", "as it came")
	await _power(true)
	ok(not _g().is_empty() and not bool(_g().works) and absf(float(_g().value) - 1922.0) < 15.0, "R-1 closed and playing: the engine says it plays slow (%s rpm)" % str(_g().get("value", "")))
	ok(gd.shown.get("reel_rps", 0.0) > 0.0 and gd.shown.reel_rps < 1.1 * 0.9, "R-1: the reels turn, visibly slow (%.2f rev/s against 1.10 at speed)" % float(gd.shown.get("reel_rps", 0.0)))
	await _card("R-1", "playing slow")
	await _open("R-1")
	await _frames(40)
	ok(gd.door != null and gd.door.transform.basis.get_euler().length() > 1.0, "R-1 open: the cassette door stands open")
	await _views("R-1", true)
	await _card_clear("R-1", "open")   # 12-01 (Q35): the open work view and view 1 on R-1 too
	var c0 := str(gd.counter.text); await wb.get_tree().create_timer(2.0).timeout
	ok(str(gd.counter.text) != c0, "R-1: the tape counter moves while it plays (%s -> %s)" % [c0, gd.counter.text])
	ok(gd.reels.size() == 2 and gd.flywheel != null and gd.capstan != null and gd.belt != null, "R-1: the cassette's two reels, the capstan, the flywheel and the belt are there")
	var m: Part3D = wb.parts3d.get("f1", null)
	ok(m != null and m.anim.has("spin"), "R-1: the capstan motor has a pulley that turns")
	# BUGS R7: a fix before any reading is refused at TEST, and a reading after the fix does not count; undo, measure, then fix
	await _power(false)
	wb.backend.set_value(_uid_at("res-cf", 8, 3), 680.0)
	await _power(true); await _step(1.0)
	await _meter([8, 3], [8, 3]); _leads_off()
	wb.run_test(); await _frames(5)
	var said := "%s %s %s" % [wb.note, str(wb.last_failure), str(wb.backend.last_note)]
	ok(not wb.backend.passed and said.contains("Measure the fault first"), "R-1 (BUGS R7): fixed before measuring, then leads on one node: TEST refuses (%s)" % said.left(160))
	await _power(false)
	wb.undo(); await _frames(3)
	ok(absf(float(_g().get("value", 0.0)) - 2400.0) > 200.0 or _g().is_empty(), "R-1: undo puts the board back as it came")
	await _power(true)
	var vb: float = await _meter([15, 8], [2, 14])
	ok(absf(vb - 3.369) < 0.02, "R-1: the meter on Q1's base reads %.3f V (oracle 3.369 V; healthy 3.77 V)" % vb)
	var vm: float = await _meter([22, 6], [2, 14])
	ok(absf(vm - 2.602) < 0.02, "R-1: the meter on MOT reads %.3f V (oracle 2.602 V; 2.94 to 3.06 V needed)" % vm)
	_leads_off()
	# wrong fix: a new transistor
	await _power(false)
	ok(_swap(_uid_at("2n2222a", 14, 8), _item("2n2222a", null, "TO92", "NPN"), 14, 8, 0), "R-1: a new 2N2222A goes in, wired as the old one")
	await _power(true)
	ok(not bool(_g().works) and str(_g().note).contains("slow"), "R-1 wrong fix: still slow, and it says so: %s" % str(_g().note))
	ok(not wb.backend.passed, "R-1 wrong fix: the bench does not pass")
	# right fix: a fresh 680 ohm for R1
	await _power(false)
	var r1 := _uid_at("res-cf", 8, 3)
	var rv: Dictionary = wb.backend.set_value(r1, 680.0)
	ok(bool(rv.get("ok", false)), "R-1: R1 is replaced by a new 680 ohm (%s)" % str(rv.get("message", "")))
	await _power(true); await _step(1.5)
	ok(bool(_g().works) and absf(float(_g().value) - 2400.0) < 72.0, "R-1 right fix: the motor turns %s rpm and the engine says it works" % str(_g().get("value", "")))
	ok(absf(gd.shown.reel_rps - 1.1) < 0.05, "R-1 right fix: the reels turn at speed (%.2f rev/s)" % gd.shown.reel_rps)
	if not wb.backend.passed: wb.run_test(); await _frames(5)
	ok(wb.backend.passed, "R-1: the bench passes (%s)" % wb.note.left(70))
	ok(ResultCheck.mismatches(wb).is_empty(), "R-1: the result equals the engine benchResult %s" % str(ResultCheck.mismatches(wb)))
	await _card("R-1", "fixed")
	wb.hand_back(); await _frames(70)
	await _step(0.5)
	ok(wb.case_node.state == "handed" and gd.works and gd.shown.reel_rps > 1.0, "R-1 goes back closed and playing at speed")
	var nb := _find_button("Next job")
	ok(nb != null, "the ticket offers Next job")
	if nb: nb.pressed.emit()
	await _frames(10)
	ok(wb.ticket_id == "R-2", "Next job after R-1 opens R-2 (%s)" % wb.ticket_id)

func _card_button(text: String) -> Vector2:
	for c in wb.repair_desk.panel.find_children("*", "Button", true, false): if (c as Button).text == text: return (c as Button).global_position
	return Vector2(-1, -1)

func _find_button(prefix: String) -> Button:
	for b in wb.find_children("*", "Button", true, false): if (b as Button).text.begins_with(prefix) and (b as Button).is_visible_in_tree(): return b
	return null

## ------------------------------------------------------------------------------------------------ R-2

func _r2() -> void:
	await _arrive("R-2", "cd")
	var gd: RepairGadget = wb.case_node
	await _concept("R-2", ["laser_iv", "sink"])
	await _size("R-2", Vector3(0.125, 0.02, 0.125), Vector3(0.15, 0.04, 0.15))
	await _views("R-2", false)
	await _power(true)
	ok(not bool(_g().works) and float(_g().value) < 1.0, "R-2: the laser gets %s mA: dark" % str(_g().get("value", "")))
	ok(str(gd.shown.get("lcd", "")) in ["no disc", ""] and gd.shown.get("disc_rps", 1.0) == 0.0, "R-2: the LCD says no disc and the disc stands still")
	await _open("R-2")
	await _frames(40)
	ok(gd.door.transform.basis.get_euler().length() > 1.2, "R-2 open: the lid stands up on its hinge")
	await _views("R-2", true)
	await _card_clear("R-2", "open")   # 12-01 (Q35): the open work view and view 1 on R-2 too
	ok(gd.disc != null and wb.parts3d.has("f1") and (wb.parts3d.f1 as Part3D).anim.has("glow"), "R-2: the disc on its spindle and the laser pickup are there")
	var vleg: float = await _meter([20, 15], [2, 14])
	ok(absf(vleg - 1.417) < 0.03, "R-2: the meter on Re's ground leg reads %.3f V (oracle 1.417 V; it should be 0 V)" % vleg)
	var vtr: float = await _meter([19, 15], [2, 14])
	ok(absf(vtr) < 0.01, "R-2: one pad along, on the ground trace, it reads %.3f V: the joint between is open" % vtr)
	_leads_off()
	await _power(false)
	ok(_swap(_uid_at("2n3904", 18, 10), _item("2n3904", null, "TO92", "NPN"), 18, 10, 0), "R-2: a new 2N3904 goes in, wired as the old one")
	await _power(true)
	ok(not bool(_g().works) and float(_g().value) < 1.0 and str(_g().note) != "", "R-2 wrong fix: still dark: %s" % str(_g().note))
	await _power(false)
	var rw: Dictionary = wb.backend.add_wire([19, 15], [20, 15])
	ok(bool(rw.get("ok", false)), "R-2: the joint is made again (a wire from the trace to Re's leg)")
	await _power(true); await _step(1.0)
	ok(bool(_g().works) and absf(float(_g().value) - 44.98) < 0.5 and bool(_g().get("spindle", false)), "R-2 right fix: %s mA (oracle 44.98), the spindle turns" % str(_g().get("value", "")))
	ok(float(gd.shown.get("disc_rps", 0.0)) > 0.0 and str(gd.shown.get("lcd", "")).begins_with("01"), "R-2 right fix: the disc spins and the LCD counts (%s)" % str(gd.shown.get("lcd", "")))
	if not wb.backend.passed: wb.run_test(); await _frames(5)
	ok(wb.backend.passed, "R-2: the bench passes (%s)" % wb.note.left(70))
	ok(ResultCheck.mismatches(wb).is_empty(), "R-2: the result equals the engine benchResult %s" % str(ResultCheck.mismatches(wb)))
	await _card("R-2", "fixed")
	wb.hand_back(); await _frames(70)
	var nb := _find_button("Next job")
	if nb: nb.pressed.emit()
	await _frames(10)
	ok(wb.ticket_id == "R-3", "Next job after R-2 opens R-3 (%s)" % wb.ticket_id)

## ------------------------------------------------------------------------------------------------ R-3

func _refused(what: String, expect: String) -> void:
	var cap := _uid_at("cap-el-hv", 16, 4)
	wb.backend.delete_part(cap)
	var still := _uid_at("cap-el-hv", 16, 4) != ""
	ok(still and str(wb.backend.last_note).contains(expect), "R-3 %s: deleting the capacitor is refused, and says why: %s" % [what, str(wb.backend.last_note)])

func _drain(uid: String, frames: int) -> void:
	for i in frames:
		wb.repair_desk._acc = 1.0; wb.repair_desk._unplugged(0.0); await process_frame

func _part_v(uid: String) -> float:
	for p in wb.repair_desk.charge.get("parts", []): if str(p.uid) == uid: return float(p.v)
	return -1.0

func _r3() -> void:
	await _arrive("R-3", "crt")
	var gd: RepairGadget = wb.case_node
	var dk: RepairDesk = wb.repair_desk
	await _frames(3)
	ok(dk.concept != null and is_instance_valid(dk.concept) and wb.backend.safety_pending() and dk.concept.layer > dk.layer.layer, "R-3: the idea cards come before the safety card (over it, the card still to read)")
	await _concept("R-3", ["rectifier", "ripple", "stored_charge"])
	await _size("R-3", Vector3(0.22, 0.20, 0.18), Vector3(0.28, 0.28, 0.25))
	await _views("R-3", false)
	await _frames(5)
	ok(wb.backend.safety_pending(), "R-3: the card has to be read first")
	var lines := 0; var sim := false
	for c in dk.panel.find_children("*", "Label", true, false):
		if (c as Label).text.contains("simulation") and (c as Label).text.contains("training"): sim = true
		if (c as Label).text.substr(0, 2) in ["1.", "2.", "3.", "4.", "5.", "6.", "7."]: lines += 1
	ok(sim and lines == 7, "R-3: the card says it is a simulation that needs training, and shows all 7 steps (%d)" % lines)
	# Q13: the unread safety card is a modal: centred, on the screen, over a dim that covers the bench and takes the clicks
	var mis: Array = []
	for vs in [Vector2(1280, 800), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var cr: Rect2 = dk.card_rect(vs)
		if absf(cr.get_center().x - vs.x * 0.5) > 1.0 or cr.position.x < 16.0 or cr.end.x > vs.x - 16.0 or cr.position.y < 16.0: mis.append("%s: %s" % [str(vs), str(Rect2i(cr))])
	ok(mis.is_empty(), "R-3: the unread safety card is centred and on the screen at 1280x800, 1920x1080 and 2560x1440 %s" % str(mis))
	ok(dk.dim.visible and dk.dim.mouse_filter == Control.MOUSE_FILTER_STOP and dk.dim.size == wb.get_viewport().get_visible_rect().size, "R-3: the bench behind the unread safety card is dimmed and takes no clicks")
	await _card("R-3", "card")
	wb.toggle_power(); await _frames(2)
	ok(not wb.backend.powered, "R-3: Power is refused before the card is read (%s)" % wb.note.left(60))
	_refused("before anything", "Unplug" if wb.backend.powered else "Stop")
	dk.read_card(); await _frames(3)
	ok(not wb.backend.safety_pending(), "R-3: the card is read")
	ok(not dk.dim.visible, "R-3: once the card is read the dim is gone and the bench takes clicks again")
	await _card_clear("R-3", "after the safety card")
	# BUGS R7: the fault is measured on the board as it came in, plugged in (the stored-charge check later does not count)
	await _power(true); await _step(1.0)
	var vrail: float = await _meter([16, 4], [16, 6])
	ok(vrail > 200.0 and not bool(_g().works), "R-3: plugged in as it came, the meter reads %.0f V on the rail and the picture fails" % vrail)
	_leads_off(); await _power(false); dk._unplugged(0.0)
	await _open("R-3")
	ok(gd.tv != null and gd.screen_mat != null and gd.hv_lead != null, "R-3: the set, its screen and the EHT lead from the anode cap are there")
	await _frames(80)
	await _views("R-3", true)
	await _card_clear("R-3", "open")   # 12-01: the open work view, where the card lay over the bin on R-3
	var neck := _on_screen(gd.tv.to_global(Vector3(0, 0.259, -0.105)))
	var vs3: Vector2 = wb.get_viewport().get_visible_rect().size
	var away := absf(wrapf(gd.body.rotation.y - gd._yaw_front, -PI, PI))
	ok(away > deg_to_rad(100.0) and not gd.door.visible and Rect2(Vector2(vs3.x * 0.22, 0), Vector2(vs3.x * 0.56, vs3.y)).has_point(neck), "R-3 open: the hood is off and the set turned round (%.0f deg): the tube's neck is in the frame at %s" % [rad_to_deg(away), str(neck.round())])
	ok(gd.mirror != null and gd.mirror.visible, "R-3 open: the bench mirror stands in front of the screen")
	# BUGS R5: the tray names each 220 uF bin's voltage rating
	wb._refresh_tray()
	await _frames(3)
	var tabs: Array = []
	for l in wb.sort_box._labels: tabs.append((l as Label3D).text.replace("\n", " "))
	var rated := 0
	for v in ["250 V", "400 V", "450 V"]: for t in tabs: if str(t).contains("220") and str(t).contains(v): rated += 1
	ok(rated == 3, "R-3: the parts tray names each 220 uF bin's rating: %s" % str(tabs))
	dk.pick("hv")
	ok(dk.picked == "" and wb.note.begins_with("One hand"), "R-3: no tool goes on before one hand is put away: %s" % wb.note)
	dk.set_one_hand(true)
	dk.pick("lead"); var rl: Dictionary = dk.clip_at(Vector2i(14, 7))
	ok(not bool(rl.get("ok", true)), "R-3: the 500 V discharge lead is refused on the 25 kV anode: %s" % wb.note)
	dk._refresh(true); await _frames(3)
	var hv0 := _card_button("HV probe")
	dk.pick("hv"); var rh: Dictionary = dk.clip_at(Vector2i(14, 7))
	ok(bool(rh.get("ok", false)), "R-3: the HV probe goes under the anode cap (%s)" % wb.note)
	await _frames(2); dk._unplugged(0.0)
	ok(dk.tool_node != null, "R-3: the HV probe is drawn on the board")
	await _drain("f7", 3)
	ok(_part_v("f7") < 50.0, "R-3: the tube falls under 50 V (%.2f V; tau 2 ms)" % _part_v("f7"))
	dk._refresh(true); await _frames(3)
	var hv1 := _card_button("HV probe")
	ok(hv0.x >= 0.0 and hv0.distance_to(hv1) < 1.0, "R-3 (BUGS R6): the card's buttons stay put as a step ticks (%s -> %s)" % [str(hv0), str(hv1)])
	dk.unclip()
	_refused("tube done, capacitor charged", "Stop")
	dk.pick("lead"); ok(bool(dk.clip_at(Vector2i(16, 4)).get("ok", false)), "R-3: the discharge lead goes on the capacitor's +")
	await _drain("x1", 1)
	var v1 := _part_v("x1")
	ok(v1 > 50.0 and v1 < 80.0, "R-3: one frame on the lead: 300 V -> %.1f V (oracle 66.1 V)" % v1)
	await _drain("x1", 4)
	ok(_part_v("x1") < 1.0, "R-3: the capacitor falls under 1 V (%.3f V)" % _part_v("x1"))
	dk.unclip()
	_refused("discharged, not checked", "meter")
	var vc: float = await _meter([16, 4], [16, 6])
	dk._unplugged(0.0)
	ok(absf(vc) < 50.0 and bool(dk.charge.get("touch", false)), "R-3: the meter across the capacitor reads %.2f V: checked, safe to work" % vc)
	_leads_off()
	await _card("R-3", "made safe")
	# wrong fix: a 47 uF part (ripples 26.9 V)
	var cap := _uid_at("cap-el-hv", 16, 4)
	ok(_swap(cap, _item("cap-el-hv", 47e-6, "400V", "CE"), 16, 4, 1) and _uid_at("cap-el-hv", 16, 4) != cap, "R-3: once safe and checked, the old capacitor comes out and a 47 uF 400 V part goes in (%s)" % wb.backend.last_note)
	await _power(true); await _step(1.0)
	ok(not bool(_g().works) and str(_g().note).contains("ripple"), "R-3 wrong fix: hum bars, and the true reason: %s" % str(_g().note))
	ok(float(gd.shown.picture.bars) > 0.3, "R-3 wrong fix: the picture shows hum bars, plain to see (%.2f)" % float(gd.shown.picture.bars))
	ok(gd.mirror_mat != null and float(gd.mirror_mat.get_shader_parameter("bars")) > 0.3, "R-3 wrong fix: the mirror shows the same hum bars")
	await _power(false); dk._unplugged(0.0)
	_refused("after a run", "Stop")
	ok(_part_v(_uid_at("cap-el-hv", 16, 4)) > 200.0, "R-3: the run charged it again (%.0f V)" % _part_v(_uid_at("cap-el-hv", 16, 4)))
	ok(_part_v("f7") > 20000.0, "R-3: the picture ran, so the tube is back at %.0f V" % _part_v("f7"))
	dk.pick("hv"); dk.clip_at(Vector2i(14, 7)); await _drain("", 3); dk.unclip()
	dk.pick("lead"); dk.clip_at(Vector2i(16, 4)); await _drain("", 6); dk.unclip()
	await _meter([16, 4], [16, 6]); _leads_off(); dk._unplugged(0.0)
	ok(bool(dk.charge.get("touch", false)), "R-3: discharged and checked again")
	# hand play 11-30: a right-click on the capacitor took a wire beside it. The pointer on the can's upper side picks the can.
	var cm: Part3D = wb.parts3d.get(_uid_at("cap-el-hv", 16, 4), null)
	if cm:
		wb.set_view(2, true); await _frames(30)
		var cbb := CableRoute.merged(cm)
		var sp := wb.cam.unproject_position(cbb.get_center() + Vector3(0, cbb.size.y * 0.35, 0))
		var it := wb._pick_item(sp)
		ok(str(it.get("kind", "")) == "part" and str(it.get("id", "")) == _uid_at("cap-el-hv", 16, 4), "R-3: the pointer on the capacitor's can picks the capacitor, not a wire (%s)" % str(it))
	# BUGS R13: the capacitor lit under the pointer, a discharge tool picked, one Esc: the hover and Shift+wheel were dead until a second Esc
	# (Esc blocked the stale lit part, not one the pointer was on). After one Esc the readout comes back and Shift+wheel steps the value.
	var cap_uid := _uid_at("cap-el-hv", 16, 4)
	var cnode: Part3D = wb.parts3d.get(cap_uid, null)
	if cnode:
		var cb2 := CableRoute.merged(cnode)
		var csp := wb.cam.unproject_position(cb2.get_center() + Vector3(0, cb2.size.y * 0.35, 0))
		var csp_win: Vector2 = wb.get_viewport().get_final_transform() * csp
		var aside: Vector2 = wb.get_viewport().get_final_transform() * (csp + Vector2(0, -260))
		wb.set_tool("select"); wb._esc_block = ""
		var mv := InputEventMouseMotion.new(); mv.position = csp_win; Input.parse_input_event(mv); await _frames(2)
		ok(str(wb._pick_hl.get("id", "")) == cap_uid, "R-3 (R13): the pointer on the capacitor lights it")
		dk.one_hand = true; dk.pick("lead")
		ok(wb.tool == "discharge", "R-3 (R13): the discharge lead is in hand")
		var mv0 := InputEventMouseMotion.new(); mv0.position = aside; Input.parse_input_event(mv0); await _frames(2)   # the pointer goes to the card for the tool
		wb.esc(); await _frames(2)
		ok(wb.tool == "select", "R-3 (R13): one Esc puts the tool down")
		var mv1 := InputEventMouseMotion.new(); mv1.position = csp_win; Input.parse_input_event(mv1); await _frames(2)
		ok(str(wb._pick_hl.get("id", "")) == cap_uid and wb.hover_tip.contains("Shift+wheel"), "R-3 (R13): after one Esc the capacitor's readout is back (%s)" % wb.hover_tip.left(60))
		await create_timer(0.4).timeout
		var val0 := float(wb.backend.parts.filter(func(q): return str(q.uid) == cap_uid)[0].value)
		var wh := InputEventMouseButton.new(); wh.button_index = MOUSE_BUTTON_WHEEL_UP; wh.pressed = true; wh.shift_pressed = true; wh.position = csp_win
		Input.parse_input_event(wh); await _frames(2)
		var val1 := float(wb.backend.parts.filter(func(q): return str(q.uid) == cap_uid)[0].value)
		ok(val1 != val0, "R-3 (R13): after one Esc Shift+wheel on the capacitor steps its value (%.0f -> %.0f uF)" % [val0 * 1e6, val1 * 1e6])
		dk.one_hand = false
	ok(_swap(_uid_at("cap-el-hv", 16, 4), _item("cap-el-hv", 220e-6, "400V", "CE"), 16, 4, 1), "R-3: a new 220 uF 400 V part goes in")
	await _power(true); await _step(1.5)
	ok(bool(_g().works) and float(_g().value) > 300.0, "R-3 right fix: B+ never under %s V; the engine says the picture is steady" % str(_g().get("value", "")))
	ok(float(gd.shown.picture.on) > 0.9 and float(gd.shown.picture.shrink) == 1.0, "R-3 right fix: the picture is full size and bright")
	if not wb.backend.passed: wb.run_test(); await _frames(5)
	ok(wb.backend.passed, "R-3: the bench passes (%s)" % wb.note.left(70))
	ok(ResultCheck.mismatches(wb).is_empty(), "R-3: the result equals the engine benchResult %s" % str(ResultCheck.mismatches(wb)))
	await _card("R-3", "fixed")
	wb.hand_back(); await _frames(70)
	var nb3 := _find_button("Next job")
	ok(nb3 != null, "the ticket offers Next job after R-3")
	if nb3: nb3.pressed.emit()
	await _frames(10)
	ok(wb.ticket_id == "R-4", "Next job after R-3 opens R-4 (%s)" % wb.ticket_id)

## ------------------------------------------------------------------------------------------------ "it works" indicators (art read 12-07)

func Workbench_pose(gd: RepairGadget) -> Dictionary: return RepairGadget.OPEN_POSE[gd.kind]
func _e(m: StandardMaterial3D) -> float: return m.emission_energy_multiplier if m != null and m.emission_enabled else 0.0
func _pix_on(gd: RepairGadget) -> int:
	var n := 0
	for px in gd.pix: if (px as MeshInstance3D).is_visible_in_tree(): n += 1
	return n
## the fuse on the board: "open" (broken element in the glass), "intact" (whole wire) or "" (no fuse on the board)
func _fuse_state() -> String:
	for u in wb.parts3d:
		var n: Part3D = wb.parts3d[u]
		if str(n.part.get("partId", "")) != "fuse": continue
		var o: Node3D = n.anim.get("fuse_open", null); var w: Node3D = n.anim.get("fuse_ok", null)
		if o == null or w == null: return "?"
		return "open" if o.visible and not w.visible else ("intact" if w.visible and not o.visible else "both")
	return ""

## ------------------------------------------------------------------------------------------------ R-4

func _bar(name: String) -> float:
	var b = wb.repair_desk.panel.find_child(name, true, false)
	return float((b as ProgressBar).value) if b is ProgressBar else -1.0

func _r4() -> void:
	await _arrive("R-4", "boombox")
	var gd: RepairGadget = wb.case_node
	await _concept("R-4", ["dc_blind", "coupling", "pushpull"])
	await _size("R-4", Vector3(0.26, 0.15, 0.09), Vector3(0.34, 0.26, 0.14))
	await _views("R-4", false)
	var ab := CableRoute.merged(gd.antenna, [], true)
	var aerial_len := maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
	ok(gd.antenna != null and aerial_len >= 0.09 and aerial_len <= 0.14 and minf(ab.size.x, ab.size.z) <= 0.05, "R-4: the aerial is its own rod, %.0f mm long and at most 50 mm across (measured apart from the body)" % (aerial_len * 1000.0))
	ok(gd.cones.size() == 2 and gd.lamps.size() == 2 and gd.door != null, "R-4: two speaker cones, a level lamp for each and the cassette flap are there")
	await _card("R-4", "as it came")
	await _power(true); await _step(1.0)
	ok(not _g().is_empty() and not bool(_g().works) and float(_g().value) < 0.1 and float(_g().extra) > 1.1 and str(_g().note).contains("silent"), "R-4 closed and playing: the right side is silent, %s V against %s V on the left (%s)" % [str(_g().get("value", "")), str(_g().get("extra", "")), str(_g().get("note", ""))])
	await _step(0.3)
	ok(float(gd.shown.get("cone_l", 0.0)) > 0.8 and float(gd.shown.get("cone_r", 1.0)) < 0.1, "R-4 as it came: the left cone moves (%.2f), the right one stands still (%.2f)" % [float(gd.shown.get("cone_l", 0.0)), float(gd.shown.get("cone_r", 1.0))])
	ok(_e(gd.lamps[0]) > 2.9 and _e(gd.lamps[1]) < 0.1 and bool(gd.shown.get("led_l", false)) and not bool(gd.shown.get("led_r", true)), "R-4 as it came: the L lamp is green and bright (%.1f), the R lamp is dark (%.1f)" % [_e(gd.lamps[0]), _e(gd.lamps[1])])
	await _card("R-4", "playing, one side quiet")
	ok(_bar("LevelLeft") > 1.0 and _bar("LevelRight") >= 0.0 and _bar("LevelRight") < 0.1, "R-4: the card's level bars show the left channel up (%.2f) and the right one down (%.2f)" % [_bar("LevelLeft"), _bar("LevelRight")])
	await _open("R-4")
	await _frames(40)
	ok(gd.door.transform.basis.get_euler().length() > 1.2, "R-4 open: the cassette flap stands up")
	await _views("R-4", true)
	await _card_clear("R-4", "open")
	var spk := 0
	for u in wb.parts3d: if (wb.parts3d[u] as Part3D).anim.has("cone"): spk += 1
	ok(spk == 2, "R-4: both speakers are on the board, each with a cone that moves (%d)" % spk)
	# DC volts cannot tell the channels apart (oracle: API-REPAIRS R-4)
	var al: float = await _meter([8, 6], [11, 15])
	var ar: float = await _meter([20, 6], [11, 15])
	var sr: float = await _meter([23, 7], [11, 15])
	ok(absf(al - 6.02) < 0.05 and absf(ar - 6.00) < 0.05, "R-4: the meter reads %.2f V on AMPL and %.2f V on AMPR (oracle 6.02 and 6.00): DC cannot tell the channels apart" % [al, ar])
	ok(absf(sr - 0.04) < 0.05, "R-4: the meter on SPKR reads %.3f V (oracle 0.04 V)" % sr)
	_leads_off()
	ok(absf(float(_g().value) - 0.078) < 0.01 and absf(float(_g().extra) - 1.2) < 0.1, "R-4: the bench's scope numbers: SPKR %.3f V peak to peak (oracle 0.078), SPKL %.2f V (oracle 1.2)" % [float(_g().value), float(_g().extra)])
	# the scope's bottom strip keeps its unit: the longest readings fit their half of the strip (art read 12-07: "min -607 m", the V cut off)
	var strip_ok := true; var longest := ""
	for ln in ["max -607.0 mV", "min -607.0 mV", "max 38.9 mV", "min -260 mV", "max -12.34 V", "min -999.9 mV"]:
		var fs: int = wb.scope._screen.strip_fs(ln)
		var w: float = wb.scope._screen._ui.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > 380.0 or fs < 24: strip_ok = false; longest = "%s (%d px font, %.0f px wide)" % [ln, fs, w]
	ok(strip_ok, "scope strip: even the longest negative mV reading fits its half of the strip with its unit at 24 px or more %s" % longest)
	ok(wb.repair_desk.arcs_state() == [true, false], "R-4 open as it came: sound arcs over the left speaker only on the board %s" % str(wb.repair_desk.arcs_state()))
	await _schematic_labels("R-4")
	# H33 (hand play 12-07): the pointer on the lower part of the tall capacitor's body picked the 1 ohm resistor behind it; the body is what the player points at
	var cap33 := _uid_at("cap-el", 22, 5)
	var cb33 := CableRoute.merged(wb.parts3d[cap33] as Node3D)
	var bad33 := []
	for fr in [0.1, 0.25, 0.4, 0.5]:
		var pt33 := cb33.get_center() - Vector3(0, cb33.size.y * fr, 0)
		var sp33 := wb.cam.unproject_position(pt33)
		var hit33 := wb._pick_item(sp33)
		if str(hit33.get("id", "")) != cap33: bad33.append("%.2f -> %s" % [fr, str(hit33.get("id", "none"))])
	# every pixel whose ray goes through the capacitor's body box and the box is the nearest thing hit: the pick is the capacitor
	var r33 := Rect2(); var first33 := true
	for cx in [-1, 1]: for cy in [-1, 1]: for cz in [-1, 1]:
		var sp := wb.cam.unproject_position(cb33.get_center() + cb33.size * 0.5 * Vector3(cx, cy, cz))
		r33 = Rect2(sp, Vector2.ZERO) if first33 else r33.expand(sp); first33 = false
	var grid_bad := []; var grid_n := 0
	var ts33 := 12
	for gi in ts33 + 1: for gj in ts33 + 1:
		var pxy := r33.position + Vector2(r33.size.x * float(gi) / ts33, r33.size.y * float(gj) / ts33)
		var o33 := wb.cam.project_ray_origin(pxy); var d33 := wb.cam.project_ray_normal(pxy)
		if cb33.grow(-0.002).intersects_ray(o33, d33) == null: continue
		# a part whose own body the ray meets nearer than the capacitor's really is in front of it: leave those pixels out
		var tcap := o33.distance_to(cb33.grow(-0.002).intersects_ray(o33, d33))
		var front := false
		for pp in wb.backend.parts:
			if str(pp.uid) == cap33 or not wb.parts3d.has(str(pp.uid)): continue
			var bbp := CableRoute.merged(wb.parts3d[str(pp.uid)] as Node3D)
			if bbp.size != Vector3.ZERO and bbp.intersects_ray(o33, d33) != null and o33.distance_to(bbp.intersects_ray(o33, d33)) < tcap + 0.0005: front = true
		if front: continue
		grid_n += 1
		var h33 := wb._pick_item(pxy)
		if str(h33.get("kind", "")) == "part" and str(h33.get("id", "")) != cap33: grid_bad.append("%d,%d -> %s" % [gi, gj, str(h33.get("id", "none"))])
	ok(grid_n > 10 and grid_bad.is_empty(), "R-4 (H33): all %d sampled pixels on the capacitor's body pick the capacitor %s" % [grid_n, str(grid_bad.slice(0, 6))])
	ok(bad33.is_empty(), "R-4 (H33): the pointer anywhere down the capacitor's body picks the capacitor, not a part behind it %s" % str(bad33))
	# wrong fix 1: a fresh resistor in the stage: the dried capacitor stays
	await _power(false)
	ok(_swap(_uid_at("res-cf", 13, 1), _item("res-cf", 680, "0.25W", "R"), 13, 1, 1), "R-4: a fresh 680 ohm goes into the stage")
	await _power(true); await _step(1.0)
	ok(not bool(_g().works) and str(_g().note).contains("silent"), "R-4 wrong fix (a resistor): the right side is still silent, and it says so: %s" % str(_g().get("note", "")))
	# wrong fix 2: a 47 uF capacitor: plays at 1 kHz, loses the bass
	await _power(false)
	var cap := _uid_at("cap-el", 22, 5)
	ok(bool(wb.backend.set_value(cap, 47e-6).get("ok", false)), "R-4: a 47 uF capacitor goes in for the dried one")
	await _power(true); await _step(1.0)
	wb.run_test(); await _frames(5)
	var said := "%s %s %s" % [wb.note, str(wb.last_failure), str(wb.backend.last_note)]
	ok(not wb.backend.passed and said.contains("100 Hz"), "R-4 wrong fix (47 uF): the bench fails the 100 Hz row and says so (%s)" % said.left(140))
	# H38 (hand play 12-07): a hover rebuilds the UI; the ticket must keep the scroll the player gave it
	wb.ui.show_details = true; wb.changed.emit(); await _frames(6)   # 12-23: without Details open the ticket is now short enough to need no scroll
	var sc38 := wb.ui.find_child("TicketScroll", true, false) as ScrollContainer
	if sc38 != null and sc38.get_v_scroll_bar().max_value > sc38.size.y + 40.0:
		sc38.scroll_vertical = 30; await _frames(2)
		var before38 := sc38.scroll_vertical
		wb.hover_tip = "x"; wb.changed.emit(); await _frames(6)
		var sc38b := wb.ui.find_child("TicketScroll", true, false) as ScrollContainer
		ok(before38 > 0 and sc38b != null and absi(sc38b.scroll_vertical - before38) <= 2, "R-4 (H38): after a hover rebuild the ticket keeps its scroll (%d, was %d)" % [sc38b.scroll_vertical if sc38b != null else -1, before38])
	else:
		ok(false, "R-4 (H38): the ticket after a failed test scrolls (max %.0f, height %.0f)" % [sc38.get_v_scroll_bar().max_value if sc38 != null else -1.0, sc38.size.y if sc38 != null else -1.0])
	wb.ui.show_details = false; wb.changed.emit(); await _frames(3)
	# H32 (hand play 12-07): 220 uF plays at 1 kHz (the panel is green) and fails the 100 Hz row; the panel line names its tone and the Test's bass
	await _power(false)
	ok(bool(wb.backend.set_value(cap, 220e-6).get("ok", false)), "R-4: a 220 uF capacitor goes in")
	await _power(true); await _step(1.5)
	var st4: Array = wb.repair_desk._status()
	ok(bool(st4[2]) and str(st4[1]).contains("At 1 kHz") and str(st4[1]).contains("The Test also plays 100 Hz"), "R-4 220 uF: the panel is green and says it reads 1 kHz and that the Test also plays 100 Hz (%s)" % str(st4[1]).right(110))
	wb.run_test(); await _frames(5)
	var said2 := "%s %s %s" % [wb.note, str(wb.last_failure), str(wb.backend.last_note)]
	ok(not wb.backend.passed and said2.contains("100 Hz"), "R-4 220 uF: the Test fails the 100 Hz row (%s)" % said2.left(100))
	# right fix: 1000 uF
	await _power(false)
	ok(bool(wb.backend.set_value(cap, 1000e-6).get("ok", false)), "R-4: a fresh 1000 uF 16 V capacitor goes in")
	await _power(true); await _step(1.5)
	ok(bool(_g().works) and float(_g().value) >= 0.9 and float(_g().value) <= 1.5 and absf(float(_g().ratio) - 1.0) < 0.15, "R-4 right fix: the right side swings %s V, the engine says it works (ratio %s)" % [str(_g().get("value", "")), str(_g().get("ratio", ""))])
	ok(_e(gd.lamps[0]) > 2.9 and _e(gd.lamps[1]) > 2.9 and wb.repair_desk.arcs_state() == [true, true], "R-4 right fix: both lamps are green and bright (%.1f, %.1f) and both speakers show sound arcs %s" % [_e(gd.lamps[0]), _e(gd.lamps[1]), str(wb.repair_desk.arcs_state())])
	ok(float(gd.shown.cone_r) > 0.7 and absf(float(gd.shown.cone_r) - float(gd.shown.cone_l)) < 0.15, "R-4 right fix: both cones move with equal swing (left %.2f, right %.2f)" % [float(gd.shown.cone_l), float(gd.shown.cone_r)])
	if not wb.backend.passed: wb.run_test(); await _frames(5)
	ok(wb.backend.passed, "R-4: the bench passes (%s)" % wb.note.left(70))
	ok(ResultCheck.mismatches(wb).is_empty(), "R-4: the result equals the engine benchResult %s" % str(ResultCheck.mismatches(wb)))
	await _card("R-4", "fixed")
	ok(_bar("LevelLeft") > 1.0 and _bar("LevelRight") > 0.8, "R-4 fixed: both level bars are up (%.2f, %.2f)" % [_bar("LevelLeft"), _bar("LevelRight")])
	wb.hand_back(); await _frames(70)
	await _step(0.5)
	ok(wb.case_node.state == "handed" and gd.works and float(gd.shown.cone_r) > 0.7, "R-4 goes back closed and playing on both sides")
	var nb4 := _find_button("Next job")
	ok(nb4 != null, "the ticket offers Next job after R-4")
	if nb4: nb4.pressed.emit()
	await _frames(10)
	ok(wb.ticket_id == "R-5", "Next job after R-4 opens R-5 (%s)" % wb.ticket_id)
	# H37 (hand play 12-07): after Next job the handheld sat off centre, because the camera aimed with the old job's open set; the new gadget's closed pose is the goal
	await _frames(30)
	var wp37: Array = wb.work_view_pose(get_root().get_visible_rect().size.aspect())
	ok(wb.case_closed() and (wb.g_tgt as Vector3).distance_to(wp37[0]) < 0.003 and absf(wb.g_dist - float(wp37[3])) < 0.01, "R-5 after Next job: the camera is on the closed handheld's own pose (aim off by %.1f mm, distance %.3f against %.3f)" % [(wb.g_tgt as Vector3).distance_to(wp37[0]) * 1000.0, wb.g_dist, float(wp37[3])])

## ------------------------------------------------------------------------------------------------ R-5 .. R-7 helpers

## Ohms across two pads with the power off (the meter on its ohm range); -1 when it reads over range.
func _ohms(red: Array, black: Array) -> float:
	wb.backend.set_dial("Ω"); wb.backend.set_probe("red", red); wb.backend.set_probe("black", black)
	await _step(0.3)
	var d: Dictionary = wb.backend.dmm()
	var txt := str(d.get("text", "")).replace(" ", "")
	if not txt.is_valid_float(): return -1.0
	var k := {"mΩ": 1e-3, "Ω": 1.0, "kΩ": 1e3, "MΩ": 1e6}
	return float(txt) * float(k.get(str(d.get("unit", "Ω")), 1.0))

## every explanation text the bench has for the present state: the failed bench rows' texts and the smoked part's
func _why_text() -> String:
	wb.run_test()
	var t := str(wb.last_failure.get("text", "")) + " " + str(wb.note)
	for f in wb.backend.last_result.get("failures", []): t += " " + str(f)
	for e in wb.backend.frame.get("events", []):
		if e.get("failureId", null) != null:
			var ex = wb.backend._q("explain", [int(e.failureId)])
			if ex is Dictionary: t += " " + str(ex)
	return t

func _sound(on: bool) -> void:
	wb.set_selector("sound", 1 if on else 0); await _step(1.0)

## ------------------------------------------------------------------------------------------------ R-5

func _r5() -> void:
	await _arrive("R-5", "handheld")
	await _frames(3)
	ok(wb.scope.position.x < -0.09, "R-5 closed (H37/H38): the scope stands in towards the handheld so its header is whole in a 16:9 frame (x %.3f)" % wb.scope.position.x)
	var gd: RepairGadget = wb.case_node
	await _concept("R-5", ["series_drop", "where_lost"])
	await _size("R-5", Vector3(0.13, 0.025, 0.06), Vector3(0.17, 0.04, 0.09))   # a wide landscape body (12-07 redesign)
	await _views("R-5", false)
	ok(gd.pix.size() > 20 and gd.glass_mat != null and gd.door != null, "R-5: the LCD sprite (%d pixels), its glass and the back half are there" % gd.pix.size())
	await _card("R-5", "as it came")
	await _power(true); await _step(1.0)
	ok(not _g().is_empty() and bool(_g().works) and str(gd.shown.get("lcd", "")) == "on", "R-5 sound off: it plays, the picture is on (%s)" % str(gd.shown.get("lcd", "")))
	await _sound(true)
	ok(not bool(_g().works) and absf(float(_g().value) - 2.34) < 0.05 and absf(float(_g().extra) - 2.30) < 0.05, "R-5 sound on: average %s V, lowest %s V (oracle 2.34 and 2.30), it fails" % [str(_g().get("value", "")), str(_g().get("extra", ""))])
	ok(str(gd.shown.get("lcd", "")) in ["reset", "dim"] and float(gd.shown.get("lcd_bright", 1.0)) < 0.8, "R-5 sound on: the picture dims or resets (%s, light %.2f)" % [str(gd.shown.get("lcd", "")), float(gd.shown.get("lcd_bright", 1.0))])
	# exact per phase: the engine says whether the game restarts; only then may a frame be blank, and a blank frame is dark, any other is dim
	var rs: bool = bool(_g().get("resets", false)); var blank_now: bool = bool(gd.shown.get("blank", false))
	ok(blank_now == false or rs, "R-5 sound on, failing: a blank frame only while the engine reports the restart phase (resets %s, blank %s)" % [str(rs), str(blank_now)])
	ok((_pix_on(gd) == 0) == blank_now and (blank_now or _pix_on(gd) > 20) and not bool(gd.shown.get("note", true)), "R-5 sound on, failing: the picture shows dimmed except in the blank frame, and no note sign (%d pixels, blank %s)" % [_pix_on(gd), str(blank_now)])
	ok(absf(_e(gd.glass_mat) - (0.0 if blank_now else 0.9 * 0.25)) < 0.05, "R-5 sound on, failing: the screen is %s (%.2f)" % ["blank" if blank_now else "dim", _e(gd.glass_mat)])
	var seen_blank := false; var seen_dim := false
	var t_end := Time.get_ticks_msec() + 2600
	while Time.get_ticks_msec() < t_end:   # a restart cycle is 0.5 s of wall time: both phases must show when the engine reports restarts, and only dim when it does not
		await process_frame
		if bool(gd.shown.get("blank", false)): seen_blank = true
		else: seen_dim = seen_dim or absf(_e(gd.glass_mat) - 0.9 * 0.25) < 0.05
	ok(seen_dim and (seen_blank == rs), "R-5 sound on, failing: over a restart cycle the screen is dim%s (dim seen %s, blank seen %s, resets %s)" % [" and blank in turn" if rs else " throughout", str(seen_dim), str(seen_blank), str(rs)])
	var heads49 := []
	for lb in wb.ui.find_children("*", "Label", true, false): if (lb as Label).text.ends_with(" ticket R-5"): heads49.append((lb as Label).text)
	ok(heads49 == ["Repair ticket R-5"], "R-5 (H49): the repair ticket is headed 'Repair ticket' %s" % str(heads49))
	await _card("R-5", "sound on, failing")
	await _open("R-5"); await _frames(40)
	var pose5: Array = wb.repair_desk.view_pose(wb.work_pose(1920.0 / 1080.0))
	var sc_c: Vector3 = gd.sprite.global_position; var sc_h: Vector3 = gd.body.global_transform.basis.x.normalized() * 0.031 * gd.body.scale.x
	var sc_r: Rect2 = wb._pose_rect(pose5[0], pose5[1], pose5[2], pose5[3], 1920.0 / 1080.0, [sc_c - sc_h, sc_c + sc_h])
	ok(sc_r.size.x >= 180.0, "R-5 open: the LCD is %.0f px wide at 1920x1080 (at least 180 px, whole screen in view)" % sc_r.size.x)
	ok(gd.door.transform.origin.distance_to(gd._door_closed.origin) > 0.05, "R-5 open: the back half is out beside the game, the cells and the spring contact up")
	await _views("R-5", true)
	await _card_clear("R-5", "open")
	var vs0: float = await _meter([2, 2], [22, 2])
	ok(absf(vs0 - 0.59) < 0.03, "R-5: across the spring with the sound on the meter reads %.3f V (oracle 0.59 V)" % vs0)
	var vdd: float = await _meter([22, 2], [2, 14])
	ok(absf(vdd - 2.41) < 0.05, "R-5: VDD to ground with the sound on reads %.3f V (oracle 2.41 V)" % vdd)
	_leads_off()
	# wrong fix: a wire across the spring: the supply is fine, but the bench measures the spring itself
	await _power(false)
	ok(bool(wb.backend.add_wire([11, 2], [17, 2]).get("ok", false)), "R-5: a wire is put across the spring")
	await _power(true); await _sound(true)
	wb.run_test(); await _frames(5)
	var said := "%s %s %s" % [wb.note, str(wb.last_failure), str(wb.backend.last_note)]
	ok(not wb.backend.passed and said.to_lower().contains("spring"), "R-5 wrong fix (a jumper): the bench still fails, and names the spring (%s)" % said.left(140))
	await _power(false)
	wb.undo(); await _frames(3)
	await _r5_by_hand()
	# right fix: a gold spring
	await _power(false)
	var rv: Dictionary = wb.backend._act("swapVariant", ["x1", "gold"])
	ok(bool(rv.get("ok", false)), "R-5: the spring is swapped for a gold one (%s)" % str(rv.get("message", "")))
	await _power(true); await _sound(true); await _step(1.0)
	ok(bool(_g().works) and absf(float(_g().value) - 2.94) < 0.05, "R-5 right fix: average %s V with the sound on, the engine says it works" % str(_g().get("value", "")))
	ok(str(gd.shown.get("lcd", "")) == "on" and float(gd.shown.lcd_bright) > 0.95, "R-5 right fix: the picture holds at full light through the beeps")
	ok(_pix_on(gd) > 20 and _e(gd.glass_mat) > 0.85 and bool(gd.shown.get("note", false)), "R-5 right fix: the screen is bright (%.2f), with the picture (%d pixels) and the note sign" % [_e(gd.glass_mat), _pix_on(gd)])
	if not wb.backend.passed: wb.run_test(); await _frames(5)
	ok(wb.backend.passed, "R-5: the bench passes (%s)" % wb.note.left(70))
	ok(ResultCheck.mismatches(wb).is_empty(), "R-5: the result equals the engine benchResult %s" % str(ResultCheck.mismatches(wb)))
	await _card("R-5", "fixed")
	wb.hand_back(); await _frames(70); await _step(0.5)
	ok(wb.case_node.state == "handed" and gd.works, "R-5 goes back closed, the picture on")
	var nb5 := _find_button("Next job")
	ok(nb5 != null, "the ticket offers Next job after R-5")
	if nb5: nb5.pressed.emit()
	await _frames(10)
	ok(wb.ticket_id == "R-6", "Next job after R-5 opens R-6 (%s)" % wb.ticket_id)

## H29 (hand play 12-07): R-5 played the way a player does it, with the pointer: right-click the spring off, pick the spring contact from the bin, put it down
## where the old one was, wire its two legs to the stubs left behind, Test. The tile and the placed part must name the part and say 0.05 ohm.
func _px(x: int, y: int) -> Vector2: return wb.cam.unproject_position(wb.board.pad_world(x, y))

func _r5_by_hand() -> void:
	await _power(false)
	var n0: int = wb.backend.parts.size(); var w0: int = wb.backend.wires.size()
	var mid := _px(14, 2)
	wb._set_pick_hl(wb._pick_item(mid)); await _frames(2)
	ok(wb.hover_tip.begins_with("Battery spring contact"), "R-5 by hand: the pointer on the old spring names it (%s)" % wb.hover_tip)
	wb._right_click(mid); await _frames(3)
	ok(wb.backend.parts.size() == n0 - 1 and wb.note.contains("2 wires"), "R-5 by hand: right-click removes the spring and says its two wires went too (%s)" % wb.note.left(90))
	ok(wb._vacated.size() == 2 and wb.board._marks.size() == 2, "R-5 by hand (H42): the two holes the old spring stood on are marked (%d marks)" % wb.board._marks.size())
	var tile := {}
	var names := []
	for fam in wb.tray_families():
		names.append(str(fam.name))
		if str(fam.items[0].partId) == "bat-spring" and str(fam.items[0].variant) == "steel": tile = fam.items[0]
	ok(not tile.is_empty() and "Battery spring contact steel" in names and "Battery spring contact gold" in names and not names.any(func(n): return str(n).begins_with("Resistor")), "R-5 by hand: the bin has two tiles named for the spring, steel and gold, and no 'Resistor 2 W' (%s)" % str(names))
	ok(str(tile.get("note", "")) == "0.05 Ω", "R-5 by hand: the tile says what it is, %s" % str(tile.get("note", "")))
	wb.pick_part(tile); await _frames(2)
	ok(wb.note.begins_with("Battery spring contact in hand"), "R-5 by hand: picking it says what is in hand (%s)" % wb.note.left(60))
	ok(wb.ray_pad(_px(11, 2)) == Vector2i(11, 2), "R-5 by hand: the pointer finds the hole the old spring stood on")
	wb._left(true, _px(11, 2)); await _frames(3)
	ok(wb.backend.parts.size() == n0 and wb.note.to_lower().contains("wire each leg"), "R-5 by hand: the spring is put down in the same place, and the note says to wire each leg (%s)" % wb.note.left(80))
	ok(wb._vacated.is_empty() and wb.board._marks.is_empty() and not wb.note.contains("not on the marked holes"), "R-5 by hand (H42): put on the marked holes, the marks go and no warning is given")
	var uid := _uid_at("bat-spring", 11, 2)
	var pl := {}
	for p in wb.backend.parts: if str(p.uid) == uid: pl = p
	ok(uid != "" and str(pl.get("label", "")) == "Battery spring contact (steel), marked 0.05 Ω", "R-5 by hand: the placed part is labelled with its name and what is marked on it (0.05 Ω), not '2 W' (%s)" % str(pl.get("label", "")))
	await _power(true); await _sound(true)
	wb.run_test(); await _frames(5)
	var open_txt := "%s %s" % [wb.note, str(wb.last_failure)]
	ok(not wb.backend.passed and open_txt.contains("CELLS") and open_txt.contains("VDD") and not open_txt.contains("GND pad"), "R-5 by hand: tested before wiring, it names the open CELLS to VDD path, not GND (%s)" % open_txt.left(120))
	await _power(false)
	wb.set_tool("wire")
	for pr in [[Vector2i(9, 2), Vector2i(11, 2)], [Vector2i(17, 2), Vector2i(19, 2)]]:
		wb._left(true, _px(pr[0].x, pr[0].y)); wb._left(false, _px(pr[0].x, pr[0].y)); await _frames(1)
		wb._left(true, _px(pr[1].x, pr[1].y)); wb._left(false, _px(pr[1].x, pr[1].y)); await _frames(2)
	wb.set_tool("select")
	ok(wb.backend.wires.size() == w0, "R-5 by hand: the two legs are wired again (%d wires, started with %d)" % [wb.backend.wires.size(), w0])
	await _power(true); await _sound(true)
	wb.run_test(); await _frames(5)
	ok(wb.backend.passed, "R-5 by hand: Test passes with the fresh spring (%s)" % wb.note.left(70))
	await _power(false)
	for k in 4: wb.undo(); await _frames(2)
	ok(_uid_at("bat-spring", 11, 2) == "x1" and wb.backend.wires.size() == w0, "R-5 by hand: undo brings the old spring and its wires back")

## H34, H35 (hand play 12-07): the schematic's labels sat on the transistor, on each other and ran off the right edge. Open Tab on the job and check every label.
func _schematic_labels(id: String) -> void:
	wb.ui.schem = true; wb.ui._rebuild(); await _power(true); await _frames(4)
	var sv: Control = null
	for c in wb.ui.find_children("*", "Control", true, false): if c.get("label_rects") != null: sv = c
	var rects: Array = sv.label_rects if sv != null else []
	var over := []; var off := []
	for i in rects.size():
		var r: Rect2 = rects[i]
		if r.position.x < 0.0 or r.end.x > sv.size.x: off.append(str(r))
		for j in range(i + 1, rects.size()): if r.intersects(rects[j]): over.append("%d,%d" % [i, j])
	ok(rects.size() > 3 and over.is_empty() and off.is_empty(), "%s schematic (H34, H35): %d labels, none on another (%s), none past the edge (%s)" % [id, rects.size(), str(over), str(off)])
	wb.ui.schem = false; wb.ui._rebuild(); await _frames(2)

## ------------------------------------------------------------------------------------------------ R-6

func _r6() -> void:
	await _arrive("R-6", "vcr")
	ok(wb.scope.position.x > -0.02, "R-6: the scope is back at its usual place after R-5 (x %.3f)" % wb.scope.position.x)
	var gd: RepairGadget = wb.case_node
	var dk: RepairDesk = wb.repair_desk
	await _concept("R-6", ["fuse_opens", "ohms_off"])
	await _size("R-6", Vector3(0.28, 0.06, 0.18), Vector3(0.36, 0.14, 0.26))
	await _views("R-6", false)
	ok(wb.backend.safety_pending(), "R-6: the mains card has to be read first")
	wb.toggle_power(); await _frames(2)
	ok(not wb.backend.powered and wb.note.begins_with("Read the safety card"), "R-6: Power is refused before the card is read (%s)" % wb.note.left(60))
	await _card("R-6", "closed")
	await _open("R-6"); await _frames(40)
	ok(dk.card_on_ticket() and not dk.panel.visible, "R-6: the mains card is on the paper ticket; the repair card stands aside while it is unread")
	ok(wb.iso_box != null and wb.iso_box.visible, "R-6: the isolation box is on the bench")
	wb.read_safety(); await _frames(5)
	ok(not wb.backend.safety_pending() and dk.panel.is_visible_in_tree(), "R-6: the card is read, the repair card is back")
	ok(gd.door.transform.origin.distance_to(gd._door_closed.origin) > 0.1, "R-6 open: the lid is off, beside the recorder")
	# H39 (hand play 12-07): Test before any reading did nothing and said nothing; it must always answer
	wb.note = ""; wb.run_test(); await _frames(3)
	ok(wb.note.begins_with("Measure it first") and not wb.backend.passed, "R-6 (H39): Test before a reading says what to do first (%s)" % wb.note.left(80))
	wb.note = ""; wb.backend.set_dial("V"); wb.backend.set_probe("red", [20, 2]); wb.backend.set_probe("black", [2, 14]); await _frames(3)
	wb.run_test(); await _frames(3)
	ok(wb.note.begins_with("Measure it first") and wb.note.contains("switch it on"), "R-6 (H39): a volts reading of the switched-off set does not count, and Test says to switch it on (%s)" % wb.note.left(80))
	_leads_off()
	await _views("R-6", true)
	await _card_clear("R-6", "open")
	ok(not bool(wb.backend.place(_item("res-cf", 100, "0.25W", "R"), 2, 2, 0).get("ok", true)), "R-6: nothing can be placed on the mains side (the red square)")
	# H41: the two fuse tiles are told apart by their rating; H40: a burnt part's tip names it and says what right-click does
	var fnames := []
	for fam in wb.tray_families(): if str(fam.items[0].partId) == "fuse": fnames.append(str(fam.name))
	ok("Fuse 0.4 A" in fnames and "Fuse 1 A" in fnames, "R-6 (H41): the two fuse tiles carry their rating %s" % str(fnames))
	var burnt_tip := ""
	for p in wb.backend.parts:
		if bool(p.get("smoked", false)) and str(p.partId) == "fuse":
			var pm := (_px(int(p.pins[0][0]), int(p.pins[0][1])) + _px(int(p.pins[1][0]), int(p.pins[1][1]))) * 0.5
			wb._set_pick_hl({}); wb._set_pick_hl(wb._pick_item(pm)); burnt_tip = wb.hover_tip
	ok(burnt_tip.begins_with("Fuse 1 A, burnt: right-click fits a new one"), "R-6 (H40): the burnt fuse's tip names it and says what right-click does (%s)" % burnt_tip.left(70))
	# H45: a stale tip goes when the pointer is on bare table
	wb._set_pick_hl({}); wb.hover_tip = "Fuse 1 A, $0.08 each: click picks it"
	var mm45 := InputEventMouseMotion.new(); mm45.position = Vector2(get_root().get_visible_rect().size.x * 0.5, 4.0)
	wb._unhandled_input(mm45); await _frames(2)
	ok(wb.hover_tip == "", "R-6 (H45): the tray tip does not stay when the pointer is off the tray (%s)" % wb.hover_tip.left(30))
	await _power(true); await _step(1.0)
	ok(not _g().is_empty() and not bool(_g().works) and float(_g().value) < 0.5, "R-6 as it came: the 5 V rail reads %s V, dead (%s)" % [str(_g().get("value", "")), str(_g().get("note", ""))])
	ok(str(gd.shown.get("display", "x")) == "" and not bool(gd.shown.get("led", true)), "R-6 as it came: the display is dark and the tape lamp is off")
	ok(gd.lcd.text == "" and not bool(gd.shown.get("display_lit", true)), "R-6 as it came: no clock digits on the front display")
	var fz := 0.0
	for u in wb.parts3d:
		var fn: Part3D = wb.parts3d[u]
		if str(fn.part.get("partId", "")) == "fuse": fz = CableRoute.merged(fn, [], true).size.y
	ok(fz >= 0.028, "R-6: the fuse stands %.0f mm tall (at least 28 mm: twice the first drawing, side-on to the bench camera)" % (fz * 1000.0))
	ok(_fuse_state() == "open", "R-6 as it came: the fuse on the board shows its broken element (%s)" % _fuse_state())
	var raw: float = await _meter([20, 2], [2, 14])
	ok(absf(raw) < 0.6, "R-6: the meter on RAW reads %.2f V (oracle about 0 V)" % raw)
	_leads_off(); await _power(false)
	# each bridge diode read across its own two pins, the set unplugged: exactly one reads as a short (the engine's D3), the others as diodes
	var shorts := 0; var goods := 0; var reads: Array = []
	for p in wb.backend.parts:
		if str(p.partId) != "1n4007": continue
		var pn: Array = p.get("pins", [])
		var ra: float = await _ohms([int(pn[0][0]), int(pn[0][1])], [int(pn[1][0]), int(pn[1][1])])
		var rb2: float = await _ohms([int(pn[1][0]), int(pn[1][1])], [int(pn[0][0]), int(pn[0][1])])
		reads.append("%.2f/%.2f" % [ra, rb2])
		if ra >= 0.0 and ra < 5.0 and rb2 >= 0.0 and rb2 < 5.0: shorts += 1
		elif ra > 100.0 and (rb2 > 100.0 or rb2 < 0.0): goods += 1
	ok(shorts == 1 and goods == 3, "R-6: of the four bridge diodes one reads as a short both ways and three read as diodes (%d short, %d good: %s ohm)" % [shorts, goods, str(reads)])
	_leads_off()
	# wrong fix 1: the fuse only: the shorted diode is still there
	ok(_swap(_uid_at("fuse", 13, 2), _item("fuse", null, "1A", "FUSE"), 13, 2, 1), "R-6: a new 1 A fuse goes in")
	await _power(true); await _step(1.0)
	ok(not bool(_g().works) and not bool(gd.shown.get("led", true)), "R-6 wrong fix (the fuse only): still dead (%s)" % str(_g().get("note", "")))
	# H43: the burnt diode's own explanation reaches the ticket; the generic "arrived burnt" line does not hold the slot
	wb.run_test(); await _frames(5)
	ok(str(wb.last_failure.get("text", "")).contains("1N4007") and str(wb.last_failure.get("text", "")).contains("Replace it, and the fuse") and not str(wb.last_failure.get("title", "")).contains("arrived burnt"), "R-6 (H43): fuse only, Test names the burnt diode and the fuse (%s)" % str(wb.last_failure.get("text", "")).left(80))
	await _power(false)
	# the diode too, with a 0.4 A fuse: it opens on the switch-on pulses
	ok(_swap(_uid_at("1n4007", 15, 14), _item("1n4007", null, "DO41", "D"), 15, 14, 3), "R-6: a new 1N4007 goes in for D3")
	ok(_swap(_uid_at("fuse", 13, 2), _item("fuse", null, "0.4A", "FUSE"), 13, 2, 1), "R-6: a 0.4 A fuse goes in for the 1 A one")
	await _power(true); await _step(1.0)
	ok(not bool(_g().works) and _why_text().contains("0.4 A"), "R-6 wrong fix (0.4 A fuse): the rail is dead again, and the explanation says the fuse is rated 0.4 A (%s)" % _why_text().left(160))
	await _power(false)
	ok(_swap(_uid_at("fuse", 13, 2), _item("fuse", null, "1A", "FUSE"), 13, 2, 1), "R-6: the 1 A fuse goes back")
	await _power(true); await _step(1.5)
	ok(bool(_g().works) and absf(float(_g().value) - 5.0) < 0.15, "R-6 right fix: the 5 V rail reads %s V, the engine says it works" % str(_g().get("value", "")))
	var st6: Array = wb.repair_desk._status()
	ok(str(st6[1]).count("the 5 V rail reads") + str(st6[1]).count("The 5 V rail reads") == 1, "R-6 (H44): the panel says the rail reading once (%s)" % str(st6[1]).left(120))
	ok(str(gd.shown.get("display", "")).begins_with("12") and bool(gd.shown.get("led", false)), "R-6 right fix: the display shows the clock (%s) and the tape lamp is on" % str(gd.shown.get("display", "")))
	ok(gd.lcd.text == "12:00" and bool(gd.shown.get("display_lit", false)) and gd.lcd.modulate.g > 1.5, "R-6 right fix: the front display shows a lit 12:00 (%s, light %.1f)" % [gd.lcd.text, gd.lcd.modulate.g])
	ok(_fuse_state() == "intact", "R-6 right fix: the new fuse on the board has a whole element (%s)" % _fuse_state())
	if not wb.backend.passed: wb.run_test(); await _frames(5)
	ok(wb.backend.passed, "R-6: the bench passes (%s)" % wb.note.left(70))
	ok(ResultCheck.mismatches(wb).is_empty(), "R-6: the result equals the engine benchResult %s" % str(ResultCheck.mismatches(wb)))
	await _card("R-6", "fixed")
	wb.hand_back(); await _frames(70); await _step(0.5)
	ok(wb.case_node.state == "handed" and gd.works, "R-6 goes back closed, the display lit")
	var nb6 := _find_button("Next job")
	ok(nb6 != null, "the ticket offers Next job after R-6")
	if nb6: nb6.pressed.emit()
	await _frames(10)
	ok(wb.ticket_id == "R-7", "Next job after R-6 opens R-7 (%s)" % wb.ticket_id)

## ------------------------------------------------------------------------------------------------ R-7

func _r7() -> void:
	await _arrive("R-7", "pager")
	var gd: RepairGadget = wb.case_node
	await _concept("R-7", ["inductor_energy", "boost"])
	await _size("R-7", Vector3(0.07, 0.015, 0.045), Vector3(0.10, 0.035, 0.07))
	await _views("R-7", false)
	await _card("R-7", "as it came")
	await _power(true); await _step(1.0)
	ok(not _g().is_empty() and not bool(_g().works) and absf(float(_g().value) - 1.23) < 0.05, "R-7 as it came: OUT is %s V, the pager is silent (%s)" % [str(_g().get("value", "")), str(_g().get("note", ""))])
	ok(str(gd.shown.get("lcd", "x")) == "" and not bool(gd.shown.get("wobble", true)), "R-7 as it came: the LCD is blank and the body does not move")
	ok(gd.led_halo != null and not gd.led_halo.visible, "R-7 as it came: no glow round the red lamp")
	ok(_e(gd.glass_mat) < 0.05 and _e(gd.led_mat) < 0.05, "R-7 as it came: the LCD has no backlight (%.2f) and the red lamp is off (%.1f)" % [_e(gd.glass_mat), _e(gd.led_mat)])
	var st7a: Array = wb.repair_desk._status()
	ok(not str(st7a[1]).contains("0.0000") and str(st7a[1]).contains("ripple ") and str(st7a[1]).contains("V;"), "R-7 as it came (H35): the ripple is printed with a unit prefix, not as 0.000004 V (%s)" % str(st7a[1]).right(80))
	await _card("R-7", "silent")
	await _open("R-7"); await _frames(40)
	ok(gd.door.transform.origin.distance_to(gd._door_closed.origin) > 0.05, "R-7 open: the back half is off, the cell, coil and board in sight")
	await _views("R-7", true)
	await _card_clear("R-7", "open")
	await _schematic_labels("R-7")
	# H35: a part with no value (the transistor) has an empty label; the tip must still name it
	var tipped35 := []
	for p in wb.backend.parts:
		if bool(p.get("fixed", false)) or str(p.get("label", "x")) != "": continue   # the parts with an empty label (no value): transistor, diode
		var mid35 := (_px(int(p.pins[0][0]), int(p.pins[0][1])) + _px(int(p.pins[p.pins.size() - 1][0]), int(p.pins[p.pins.size() - 1][1]))) * 0.5
		wb._set_pick_hl({}); wb._set_pick_hl(wb._pick_item(mid35))
		tipped35.append(wb.hover_tip.left(40))
	ok(not tipped35.is_empty() and tipped35.all(func(t): return not str(t).begins_with(":") and str(t) != ""), "R-7 (H35): the tip on a part with an empty label names it %s" % str(tipped35))
	ok(wb._part_label({"partId": "2n2222a", "label": "", "name": "NPN transistor"}) == "NPN transistor" and wb._part_label({"partId": "x", "label": ""}) == "x", "R-7 (H35): an empty label falls back to the part's name, then its id")
	var vo: float = await _meter([22, 2], [2, 14])
	ok(absf(vo - 1.23) < 0.05, "R-7: the meter on OUT reads %.3f V (oracle 1.23 V)" % vo)
	_leads_off(); await _power(false)
	var rb: float = await _ohms([9, 5], [9, 9])
	ok(rb > 5e6 or rb < 0.0, "R-7: the base resistor reads %.0f ohm, far over its 220 (oracle 22 M)" % rb)
	_leads_off()
	# wrong fix: 47 k: the base current is far too small
	var rbu := _uid_at("res-cf", 9, 5)
	ok(bool(wb.backend.set_value(rbu, 47000.0).get("ok", false)), "R-7: a 47 k resistor goes in for the base")
	await _power(true); await _step(1.0)
	ok(not bool(_g().works) and not bool(gd.shown.get("wobble", true)), "R-7 wrong fix (47 k): still silent (%s V)" % str(_g().get("value", "")))
	await _power(false)
	ok(bool(wb.backend.set_value(rbu, 220.0).get("ok", false)), "R-7: a fresh 220 ohm goes in")
	await _power(true); await _step(1.5)
	ok(bool(_g().works) and absf(float(_g().value) - 3.30) < 0.1, "R-7 right fix: OUT is %s V, the engine says it beeps" % str(_g().get("value", "")))
	ok(str(gd.shown.get("lcd", "")) == "MSG 1" and bool(gd.shown.get("wobble", false)), "R-7 right fix: the LCD shows the message (%s) and the body shakes" % str(gd.shown.get("lcd", "")))
	ok(gd.led_halo.visible and _e(gd.led_mat) > 3.5, "R-7 right fix: the red lamp glows with a halo round it (lamp %.1f)" % _e(gd.led_mat))
	var em_mm: float = gd.lcd.pixel_size * float(gd.lcd.font_size) * 1000.0
	ok(em_mm >= 10.0 and gd.lcd.text == "MSG 1", "R-7 right fix: the 'MSG 1' text is %.1f mm tall (at least 10 mm: about 16 px at the open pose, the old 7.7 mm read 10 px)" % em_mm)
	ok(float(Workbench_pose(gd).scale) >= 1.0, "R-7 open: the pager stands forward at full size (scale %.2f)" % float(Workbench_pose(gd).scale))
	ok(absf(_e(gd.glass_mat) - 1.5) < 0.1 and _e(gd.led_mat) > 2.9, "R-7 right fix: the LCD is backlit (%.2f) and the red lamp is on (%.1f)" % [_e(gd.glass_mat), _e(gd.led_mat)])
	if not wb.backend.passed: wb.run_test()
	for _w in 900:   # the bench settles 30 ms per step on this job: a Test takes seconds, not frames
		if wb.backend.passed: break
		await process_frame
	ok(wb.backend.passed, "R-7: the bench passes (%s)" % wb.note.left(70))
	# H31: after the pass the panel is green and alive, with the ticket's own band (2 to 3.6 V) and the cell it reads on
	var st7: Array = wb.repair_desk._status()
	ok(bool(st7[2]) and str(st7[0]) == "Beeps on a message", "R-7 after the pass: the device panel is green and says it beeps (%s)" % str(st7[0]))
	ok(str(st7[1]).contains("the chip needs 2 to 3.6 V") and str(st7[1]).contains("1.5 V cell") and not str(st7[1]).contains("to 4 V"), "R-7 after the pass: one band (the ticket's 2 to 3.6 V) and the cell are named (%s)" % str(st7[1]).right(70))
	ok(ResultCheck.mismatches(wb).is_empty(), "R-7: the result equals the engine benchResult %s" % str(ResultCheck.mismatches(wb)))
	await _card("R-7", "fixed")
	wb.hand_back(); await _frames(70); await _step(0.5)
	ok(wb.case_node.state == "handed" and gd.works, "R-7 goes back closed, beeping")
