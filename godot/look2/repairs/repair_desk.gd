class_name RepairDesk
extends Node
## Chapter 9 (Repairs): what the bench adds for a repair ticket. It turns the engine's gadget query into the gadget's motion (reels,
## flywheel, disc, LCD, picture), and for R-3 makes the safety a part of the job: the CRT card, the steps ticked off from the
## engine's charge query, the three discharge tools clipped from a pad to chassis, "one hand", and the refusal the engine gives
## while the set may still bite. The card on the right (at most 28 % of the width) says what the gadget does now, in the
## engine's words and numbers. Presentation and input only: every number comes from the engine.

const TOOL_TEXT := {"hv": "HV probe", "lead": "Discharge lead", "wire": "Bare wire"}
const W_FRAC := 0.22   # art read: at most ~420 px at 1920, clear of the meter and the supply terminals
var wb: Workbench
var gadget: RepairGadget
var layer: CanvasLayer
var panel: PanelContainer
var dim: ColorRect                ## Q13: behind the unread safety card (R-3), over the whole bench
var box: VBoxContainer
var gadget_q: Dictionary = {}     ## the engine's gadget query at the last frame ({} when off)
var charge: Dictionary = {}       ## the engine's charge query (R-3), {} on the other tickets
var picked := ""                  ## the discharge tool in hand, waiting for a pad
var one_hand := false             ## R-3: the player has put the other hand away (asked before any tool goes on)
var tool_node: Node3D
var _tool_sig := ""
var _acc := 0.0
var _ui_t := 0.0
var _sig := ""

func setup(w: Workbench, g: RepairGadget) -> void:
	wb = w; gadget = g
	layer = CanvasLayer.new(); layer.layer = 5; add_child(layer)
	# Q13: R-3's safety card is a reading gate. While it is unread the bench behind is dimmed and takes no clicks; the card is centred
	dim = ColorRect.new(); dim.name = "SafetyDim"; dim.color = Color(0.0, 0.0, 0.0, 0.55); dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = false; layer.add_child(dim)
	panel = PanelContainer.new(); layer.add_child(panel)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.93, 0.90, 0.82, 0.97); sb.set_corner_radius_all(6)
	sb.content_margin_left = 16; sb.content_margin_right = 16; sb.content_margin_top = 12; sb.content_margin_bottom = 14
	sb.border_width_top = 6; sb.border_color = Color(0.62, 0.16, 0.10)
	panel.add_theme_stylebox_override("panel", sb)
	box = VBoxContainer.new(); box.add_theme_constant_override("separation", 6); panel.add_child(box)
	panel.name = "RepairCard"
	_shot_hooks()
	_refresh(true)
	# the idea cards come first, once per save (the workbench opens them when the job is open: R-3's before its safety card); "How it works"
	# on the ticket (and the key I) opens them again.

var concept: PrimerCard:
	get: return wb.primer if wb != null else null

## Open the idea cards for this repair at step `at` (the engine's primer query; nothing opens when it has none).
func show_concept(at := 0) -> void: wb.show_primers(0, at)

## QA/shot hooks (run before the bench's CB_L2_REF / CB_POWER): CB_REPAIR_SAFE=1 makes R-3 safe the expert's way (the engine's
## dischargeActions: card, HV probe on the anode, lead on the capacitor, meter check); CB_REPAIR_TOOL=id,x,y clips a tool on a pad;
## CB_SCOPE=x,y clips the scope probe.
func _shot_hooks() -> void:
	if OS.get_environment("CB_REPAIR_FIX") == "1": _fix_hook(); _scope_hook(); return
	if OS.get_environment("CB_REPAIR_SOUND") == "1" and gadget.kind == "handheld": wb.backend.set_selector("sound", 1)   # R-5's fault shows with the beeper on
	if OS.get_environment("CB_REPAIR_SAFE") == "1" and is_crt():
		read_card(); one_hand = true
		for st in [["hv", [14, 7]], ["lead", [16, 4]]]:
			wb.backend._act("discharge", [st[1], st[0]])
			for i in 8: wb.backend._act("advance", [1])
			wb.backend._act("discharge", [null])
		wb.backend.set_dial("V"); wb.backend.set_probe("red", [16, 4]); wb.backend.set_probe("black", [16, 6])
		wb.backend.set_probe("red", null); wb.backend.set_probe("black", null)
	if OS.get_environment("CB_REPAIR_SAFE") == "1" and wb.backend.safety_pending() and not is_crt(): wb.read_safety()   # R-6: the mains card, read
	var t := OS.get_environment("CB_REPAIR_TOOL").split(",")
	if t.size() == 3 and is_crt():
		if wb.backend.safety_pending(): read_card()
		one_hand = true; picked = t[0]; clip_at(Vector2i(int(t[1]), int(t[2])))
	if OS.get_environment("CB_REPAIR_WRONG") == "1" and is_crt():   # shot hook: R-3's wrong fix (a 47 uF part in the 220 uF place)
		for p in wb.backend.parts:
			if str(p.partId) == "cap-el-hv":
				var paths: Array = []
				for w in wb.backend.wires: paths.append(w.path)
				wb.backend.delete_part(str(p.uid))
				wb.backend.place({"partId": "cap-el-hv", "value": 47e-6, "variant": "400V", "kind": "CE"}, 16, 4, 1)
				var now := {}
				for w in wb.backend.wires: now[str(w.path)] = true
				for pth in paths: if not now.has(str(pth)): wb.backend._act("addWire", [pth])
				wb.backend._after_edit()
				break
	_scope_hook()

## CB_SCOPE=x,y clips the scope's probe on a pad. The scope draws only what its probe touches: with no probe it is a flat line, on the
## ticket as it came and after the fix alike, so a shot of a job's result needs this to show the node the job is about.
func _scope_hook() -> void:
	var sc := OS.get_environment("CB_SCOPE").split(",")
	if sc.size() == 2: wb.backend.set_probe("ch1", [int(sc[0]), int(sc[1])])
	var mt := OS.get_environment("CB_METER").split(",")   # CB_METER=rx,ry,bx,by: the meter's leads on two pads, dial on V (a shot of what the job reads)
	if mt.size() == 4: wb.backend.set_dial("V"); wb.backend.set_probe("red", [int(mt[0]), int(mt[1])]); wb.backend.set_probe("black", [int(mt[2]), int(mt[3])])

## Shot hook CB_REPAIR_FIX=1 (env only): the expert's repair with the engine's own calls, as tests/look2_repairs_flow does it. Measure the
## fault with the meter on the board as it came, make the fix, power it, run the bench test: the result state the sweep could not reach.
func _fix_hook() -> void:
	var b = wb.backend
	var meter := func(red: Array, black: Array):
		b.set_dial("V"); b.set_probe("red", red); b.set_probe("black", black)
		for i in 10: b._act("advance", [3])
		b.dmm()   # the engine notes a reading when the meter is read (measure-first)
		b.set_probe("red", null); b.set_probe("black", null)
	if is_crt() and b.safety_pending(): read_card()
	elif b.safety_pending(): wb.read_safety()
	if gadget.kind == "handheld": b.set_selector("sound", 1)   # the fault shows with the beeper on
	if not b.powered: b.set_power(true)
	for i in 10: b._act("advance", [3])
	if is_crt():
		meter.call([16, 4], [16, 6])   # the rail as it came, plugged in
		b.set_power(false)
		one_hand = true
		for st in [["hv", [14, 7]], ["lead", [16, 4]]]:
			b._act("discharge", [st[1], st[0]])
			for i in 8: b._act("advance", [1])
			b._act("discharge", [null])
		meter.call([16, 4], [16, 6])
		_swap_part("cap-el-hv", {"partId": "cap-el-hv", "value": 220e-6, "variant": "400V", "kind": "CE"}, 16, 4, 1)
	elif gadget.kind == "tape":
		meter.call([15, 8], [2, 14]); meter.call([22, 6], [2, 14])
		b.set_power(false)
		for p in b.parts: if str(p.partId) == "res-cf" and int(p.x) == 8 and int(p.y) == 3: b.set_value(str(p.uid), 680.0)
	elif gadget.kind == "boombox":
		meter.call([8, 6], [11, 15]); meter.call([20, 6], [11, 15])
		b.set_power(false)
		for p in b.parts: if str(p.partId) == "cap-el" and int(p.x) == 22 and int(p.y) == 5: b.set_value(str(p.uid), 1000e-6)
	elif gadget.kind == "handheld":
		meter.call([2, 2], [22, 2])
		b.set_power(false)
		b._act("swapVariant", ["x1", "gold"])
	elif gadget.kind == "vcr":
		meter.call([20, 2], [2, 14])
		b.set_power(false)
		_swap_part("fuse", {"partId": "fuse", "value": null, "variant": "1A", "kind": "R"}, 13, 2, 1)
		_swap_part("1n4007", {"partId": "1n4007", "value": null, "variant": "DO41", "kind": "R"}, 15, 14, 3)
	elif gadget.kind == "pager":
		meter.call([22, 2], [2, 14])
		b.set_power(false)
		for p in b.parts: if str(p.partId) == "res-cf" and int(p.x) == 9 and int(p.y) == 5: b.set_value(str(p.uid), 220.0)
	else:
		meter.call([20, 15], [2, 14]); meter.call([19, 15], [2, 14])
		b.set_power(false)
		b.add_wire([19, 15], [20, 15])
	b.set_power(true)
	for i in 30: b._act("advance", [3])
	b.run_bench()

func _swap_part(pid: String, item: Dictionary, x: int, y: int, rot: int) -> void:
	var b = wb.backend
	var paths: Array = []
	for w in b.wires: paths.append(w.path)
	for p in b.parts: if str(p.partId) == pid and int(p.x) == x and int(p.y) == y: b.delete_part(str(p.uid)); break
	b.place(item, x, y, rot)
	var now := {}
	for w in b.wires: now[str(w.path)] = true
	for pth in paths: if not now.has(str(pth)): b._act("addWire", [pth])
	b._after_edit()

## View 2 for a repair (Workbench.set_view calls this with the bench's work pose): closed or handed back, the gadget is the hero in a
## close three-quarter view; open, the frame takes in the gadget and the board on its tray (shifted towards the gadget, pulled back).
var _scope_x0 := 0.006
func _exit_tree() -> void:   # the job is over: the scope goes back where the next job's bench expects it
	if wb != null and is_instance_valid(wb) and wb.scope and is_equal_approx(wb.scope.position.x, POCKET_SCOPE_X): wb.scope.position.x = _scope_x0
const POCKET_SCOPE_X := -0.10   ## the scope stands this far left for the pocket-size gadgets (handheld, pager): at the usual x its header was cut at the right edge of a 16:9 frame (H37)
func view_pose(wp: Array) -> Array:
	if not is_instance_valid(gadget) or gadget.body == null: return wp
	if gadget.state != "open":
		return gadget.hero_pose()
	var c := gadget.body.global_position
	var crt := is_crt()
	var wide := gadget.kind in ["boombox", "vcr"]   # a wide set behind the tray: the frame leans towards it and stands back, as for the television
	var t: Vector3 = (wp[0] as Vector3).lerp(Vector3(c.x, (wp[0] as Vector3).y, c.z), 0.36 if crt else (0.08 if gadget.kind == "vcr" else (0.08 if wide else 0.04)))
	return [t + Vector3(0, 0.05 if crt else 0.0, 0.08 if crt else 0.0), float(wp[1]) + deg_to_rad(-4.0 if crt else 0.0), float(wp[2]) + deg_to_rad(4.0 if crt else 0.0), float(wp[3]) * (1.2 if crt else (1.1 if wide else 1.1))]

func is_crt() -> bool: return gadget != null and gadget.kind == "crt"
## the repairs whose card is tall (the set's safety rows, the newer jobs' numbers): the parts bin stands right of the tray, where the card cannot reach it
func right_bin() -> bool: return gadget != null and gadget.kind in ["crt", "boombox", "handheld", "vcr", "pager"]
## R-6 (mains, not the television): its safety card is the paper ticket's own (4-1's); the repair card stands aside while it is unread
func card_on_ticket() -> bool: return wb != null and not is_crt() and wb.backend.safety_pending() and wb.case_node != null and not wb.case_closed()
func alive() -> bool: return wb != null and is_instance_valid(gadget) and wb.mode == "job"

func _process(dt: float) -> void:
	if not alive():
		if layer: layer.visible = false
		return
	layer.visible = OS.get_environment("CB_NOUI") == ""
	panel.visible = not card_on_ticket()   # 0.7 shot hook: CB_NOUI=1 also hides the repair card (marketing stills)
	if is_crt() and wb.scope and wb.scope.position.x < 0.02: wb.scope.position.x = 0.04
	if gadget.kind in ["handheld", "pager"] and wb.scope:   # closed, the scope stands in; open, it goes back to its place by the board
		if gadget.state != "open" and wb.scope.position.x > POCKET_SCOPE_X: _scope_x0 = wb.scope.position.x; wb.scope.position.x = POCKET_SCOPE_X
		elif gadget.state == "open" and is_equal_approx(wb.scope.position.x, POCKET_SCOPE_X): wb.scope.position.x = _scope_x0
	gadget.attach(wb.parts3d)
	if wb.board:
		wb.board.visible = gadget.state == "open"   # the board comes out of the gadget with the tray: closed, only the gadget is on the bench
		# the supply's leads go to the board's posts: with no board out they are put away (they spanned the bench in the air to posts that are
		# not there, R-1 and R-2 closed; art director 12-06)
		if wb.cables_root: wb.cables_root.visible = wb.board.visible
	gadget_q = wb.backend.frame.get("gadget", {}) if wb.backend.powered and wb.backend.frame.get("gadget", null) is Dictionary else {}
	gadget.live(gadget_q, wb.backend.powered, dt)
	_parts_live(dt)
	if is_crt(): _unplugged(dt)
	_ui_t += dt
	if _ui_t > 0.2: _ui_t = 0.0; _refresh()

## R-4: sound arcs over each speaker on the board that plays (amber, half see-through; three arcs, the outer wider than the cone)
var _arcs: Dictionary = {}   ## part uid -> the arcs node
const ARC_AMBER := Color(0.910, 0.627, 0.251)   # #E8A040
const ARC_GLOW := Color(1.0, 0.50, 0.08)

func _make_arcs(n: Part3D) -> Node3D:
	var root := Node3D.new(); n.add_child(root); root.top_level = true   # upright in the world, facing the player, whatever the part's turn
	var m := MeshKit.mat(Color(ARC_AMBER, 0.5), 0.5, 0.0, {"alpha": 0.5, "normal": 0.0, "rough_tex": false, "emission": ARC_GLOW, "emission_energy": 0.5})
	for r in [0.0090, 0.0125, 0.0160]:   # the outer arc is wider than the cone's 20 mm
		var pts := PackedVector3Array()
		for i in 21:
			var a := deg_to_rad(-62.0 + float(i) * 124.0 / 20.0)
			pts.append(Vector3(sin(a) * r, 0.0 + cos(a) * r, 0.0))
		MeshKit.add(root, MeshKit.tube(pts, 0.0006, 6), m).set_meta(CableRoute.META_NONE, true)   # light, not an obstacle: a lead may cross it, and the part's solid box must not grow round it
	return root

## which speakers on the board show their arcs: [left, right] (what is visible on the bench, not what is wanted)
func arcs_state() -> Array:
	var out := [false, false]
	for u in _arcs:
		var a: Node3D = _arcs[u]
		if is_instance_valid(a) and a.is_visible_in_tree() and wb.parts3d.has(u): out[1 if int((wb.parts3d[u] as Part3D).part.get("x", 0)) >= 12 else 0] = true
	return out

## the motor's pulley turns with the rpm; the pickup's lens glows while the laser lases
var _clk := 0.0   ## the parts' own clock (dt): cone and arc pulses follow pause and a fixed-step recorder, not the wall clock

func _parts_live(dt: float) -> void:
	_clk += dt
	var on := not gadget_q.is_empty()
	for u in wb.parts3d:
		var n: Part3D = wb.parts3d[u]
		if n.anim.has("spin"):
			var rpm := float(gadget_q.get("value", 0.0)) if on and gadget.kind == "tape" else 0.0
			(n.anim.spin as Node3D).rotate_object_local(Vector3.RIGHT, -rpm / 60.0 * TAU * dt * 0.05)   # a fifth of a turn per second at speed: a stroboscope's view
		if n.anim.has("cone"):   # R-4: the speakers on the board move with their channel (left of column 12, right of it)
			var right := int(n.part.get("x", 0)) >= 12
			var a := clampf(float(gadget_q.get("value" if right else "extra", 0.0)) / 1.2, 0.0, 1.4) if on and gadget.kind == "boombox" else 0.0
			(n.anim.cone as Node3D).position.y = 0.0038 + sin(_clk * 44.0) * 0.0010 * a
			if gadget.kind == "boombox":
				if not _arcs.has(u) or not is_instance_valid(_arcs[u]): _arcs[u] = _make_arcs(n)
				var arcs: Node3D = _arcs[u]
				arcs.visible = a > 0.5
				# top_level keeps the part's turn at the moment it is set: upright and facing the player is set each frame, with a slow pulse
				arcs.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.0 + 0.05 * sin(_clk * 8.0))), (n.anim.cone as Node3D).global_position + Vector3(0, 0.0095, 0))
		if n.anim.has("glow"):
			var mw := float(gadget_q.get("extra", 0.0)) if on and gadget.kind == "cd" else 0.0
			(n.anim.glow as StandardMaterial3D).emission_energy_multiplier = clampf(mw / 5.0, 0.0, 1.4) * 2.0

## R-3 unplugged: the engine simulates the board as it stands (a clipped tool drains it); the meter follows
func _unplugged(dt: float) -> void:
	var c = wb.backend._q("charge")
	charge = c if c is Dictionary else {}
	_tool_model()
	if wb.backend.powered or charge.is_empty(): return
	if charge.get("tool", null) == null: return
	_acc += dt
	if _acc < EngineBench.FRAME_DT: return
	_acc = 0.0
	wb.backend._act("advance", [1])
	wb.backend._refresh_live()

## ------------------------------------------------------------------------------------------------ R-3 actions

func read_card() -> void:
	wb.read_safety()
	wb.note = "Card read. Unplug first, then the tube, then the capacitor, then the meter."
	wb.changed.emit(); _refresh(true)

func set_one_hand(on: bool) -> void:
	one_hand = on
	wb.note = "Other hand in your pocket, off the chassis. Work with one hand." if on else "Both hands free again. Put one away before a tool goes on."
	wb.changed.emit(); _refresh(true)

## pick a tool: the next click on a pad clips it there (the ground clip goes on the chassis first)
func pick(tool_id: String) -> void:
	if wb.backend.powered: wb.note = "Unplug the set first (Power). Nothing on a plugged-in television is touched."; wb.changed.emit(); return
	if wb.backend.safety_pending(): wb.note = "Read the card first: every step, in order."; wb.changed.emit(); return
	if not one_hand: wb.note = "One hand first: put your other hand in your pocket, off the chassis."; wb.changed.emit(); return
	picked = tool_id
	wb.set_tool("discharge")
	wb.note = "%s in hand, ground clip on the chassis. Click the pad to touch it to." % TOOL_TEXT.get(tool_id, tool_id)
	wb.changed.emit(); _refresh(true)

## the click on a pad with a tool in hand (Workbench._left calls this)
func clip_at(pad: Vector2i) -> Dictionary:
	if picked == "": return {"ok": false}
	pad = _snap(pad)
	var r := wb.backend._act("discharge", [[pad.x, pad.y], picked])
	if bool(r.get("ok", false)):
		var v := _stored_at(pad)
		wb.note = "%s on. Hold it there and watch the reading fall." % TOOL_TEXT.get(picked, picked)
		if picked == "wire": wb.note = str(r.get("message", wb.note)) if str(r.get("message", "")) != "" else "A bare wire: it discharged, but with a bang. Use the lead next time."
		if v != "": wb.note += " " + v
	else:
		wb.note = str(r.get("message", "Refused.")) + " The tool is still in your hand."
		wb.backend._refresh_live(); _refresh(true)
		return r   # a refused touch keeps the tool in hand (hand play: a near miss on the anode cap dropped it)
	picked = ""; wb.set_tool("select")
	wb.backend._refresh_live(); _refresh(true)
	return r

func unclip() -> void:
	var r := wb.backend._act("discharge", [null])
	wb.note = "Tool off." if bool(r.get("ok", false)) else str(r.get("message", ""))
	wb.backend._refresh_live(); wb.changed.emit(); _refresh(true)

func _stored_at(_pad: Vector2i) -> String:
	return ""

## A click within two holes of a charged part's leg lands on that leg: the anode cap's dome stands over its pad, so a click on
## the cap meets the board a hole or two away (hand play 11-30).
func _snap(pad: Vector2i) -> Vector2i:
	var best := pad; var bd := 2.6
	for cp in charge.get("parts", []):
		for p in wb.backend.parts:
			if str(p.uid) != str(cp.uid): continue
			for pin in p.get("pins", []):
				var d := Vector2(pad).distance_to(Vector2(float(pin[0]), float(pin[1])))
				if d < bd: bd = d; best = Vector2i(int(pin[0]), int(pin[1]))
	return best

## ------------------------------------------------------------------------------------------------ the tool on the board

func _tool_model() -> void:
	var t = charge.get("tool", null)
	var sig := "" if t == null else "%s@%s" % [str(t.get("id", "")), str(t.get("pad", ""))]
	if sig == _tool_sig: return
	_tool_sig = sig
	if tool_node and is_instance_valid(tool_node): tool_node.queue_free()
	tool_node = null
	if t == null or wb.board == null: return
	var pad: Array = t.get("pad", [0, 0])
	var tip: Vector3 = wb.board.pad_world(int(pad[0]), int(pad[1])) + Vector3(0, 0.0015, 0)
	var chassis: Vector3 = gadget.to_global(Vector3(gadget.size.x * 0.5 - 0.004, RepairGadget.Y_MAT + gadget.size.y + 0.001, gadget.size.z * 0.5 - 0.004))
	tool_node = Node3D.new(); wb.add_child(tool_node); tool_node.set_meta(CableRoute.META_NONE, true)
	var id := str(t.get("id", ""))
	var black := MeshKit.mat(Color(0.04, 0.04, 0.045), 0.6)
	match id:
		"hv":   # an insulated rod with a red handle, rising from the tip towards the player; its earth lead to the chassis
			var top := tip + Vector3(-0.04, 0.11, 0.13)   # towards the player: it hid the scope when it stood up
			MeshKit.add(tool_node, MeshKit.tube(PackedVector3Array([tip, tip.lerp(top, 0.08)]), 0.0012, 10), MeshKit.m("steel"))
			MeshKit.add(tool_node, MeshKit.tube(PackedVector3Array([tip.lerp(top, 0.08), tip.lerp(top, 0.7)]), 0.0045, 14), MeshKit.mat(Color(0.88, 0.86, 0.80), 0.4))
			MeshKit.add(tool_node, MeshKit.tube(PackedVector3Array([tip.lerp(top, 0.7), top]), 0.0075, 16), MeshKit.mat(Color(0.70, 0.08, 0.06), 0.5))
			_lead_to(tip.lerp(top, 0.72), chassis, black, 0.0016)
		"lead":   # a red lead with a resistor in its sleeve, a clip at each end
			_clip(tip, MeshKit.mat(Color(0.70, 0.08, 0.06), 0.45))
			_lead_to(tip + Vector3(0, 0.008, 0), chassis, MeshKit.mat(Color(0.70, 0.08, 0.06), 0.5), 0.0014, true)
			_clip(chassis, black)
		"wire":   # a bare copper wire
			_lead_to(tip, chassis, MeshKit.m("copper"), 0.0006)

func _lead_to(a: Vector3, b: Vector3, m: Material, r: float, sleeve := false) -> void:
	var mid := (a + b) * 0.5 + Vector3(0, 0.03 + a.distance_to(b) * 0.15, 0)
	var pts := PackedVector3Array()
	for i in 21:
		var s := float(i) / 20.0
		pts.append(a.lerp(mid, s).lerp(mid.lerp(b, s), s))
	MeshKit.add(tool_node, MeshKit.tube(pts, r, 8), m)
	if sleeve: MeshKit.add(tool_node, MeshKit.tube(PackedVector3Array([pts[9], pts[12]]), r * 2.6, 12), MeshKit.mat(Color(0.85, 0.80, 0.55), 0.5))

func _clip(p: Vector3, m: Material) -> void:
	MeshKit.add(tool_node, MeshKit.rounded_box(Vector3(0.006, 0.006, 0.016), 0.0015), m, p + Vector3(0, 0.004, 0.006))

## ------------------------------------------------------------------------------------------------ the card on the right

## Where the card goes on a canvas of this size.
## BUGS R6: the card was docked by its bottom and grew upward, so its buttons moved when a line was added. Its top is fixed and the
## buttons come right under the headline; whatever grows (the checklist, the engine's detail) is below them.
## Q8: at 40 % it covered the meter and the supply's knobs; the mat below them on the right is clear. Its top is fixed so its buttons never move.
func card_rect(vs: Vector2) -> Rect2:
	var w := card_w(vs)
	var ph := panel.get_combined_minimum_size().y
	# Q13: the long safety card, read once, is a modal: centred on the dimmed bench (it covered the meter's edge on the right)
	if safety_modal(): return Rect2(floorf((vs.x - w) * 0.5), maxf(16.0, floorf((vs.y - ph) * 0.5)), w, ph)
	# Q35: one rule for every repair: docked left, under the ticket. On the right it covered the meter's left edge on R-1 and R-2
	# (the meter, the supply and the scope stand right of the bench; the left of the frame holds only the ticket and the mat)
	return Rect2(30.0, vs.y * 0.34, w, ph)

## Q13: R-3 with its safety card still unread
func safety_modal() -> bool:
	return is_crt() and wb != null and wb.backend.safety_pending()

## the card's width: the working card is narrow (W_FRAC); the safety card is wide, so its seven steps are short enough to read whole
func card_w(vs: Vector2) -> float:
	if safety_modal(): return floorf(clampf(vs.x * 0.44, minf(520.0, vs.x - 32.0), 860.0))
	return floorf(vs.x * W_FRAC)

func _refresh(force := false) -> void:
	if panel == null or not is_instance_valid(wb.ui): return
	var vs: Vector2 = wb.get_viewport().get_visible_rect().size
	var w := card_w(vs)
	panel.custom_minimum_size = Vector2(w, 0); panel.size = Vector2(w, 0)
	panel.position = card_rect(vs).position
	dim.visible = safety_modal(); dim.position = Vector2.ZERO; dim.size = vs
	var s := _state_sig()
	if not force and s == _sig: return
	_sig = s
	for c in box.get_children(): c.queue_free()
	var ui = wb.ui
	var ink := Color(0.10, 0.10, 0.11); var dim := Color(0.32, 0.30, 0.28); var red := Color(0.62, 0.14, 0.08); var green := Color(0.12, 0.42, 0.18)
	var head := HBoxContainer.new(); box.add_child(head)
	# interface pass 12-23: the ticket over this card has the job's name; the card is headed by what the gadget does now
	var st := _status()
	var sheet: bool = is_crt() and wb.backend.safety_pending()
	var tl: Label = ui._lab(head, str(wb.backend.ticket.get("title", "Repair")) if sheet else st[0], 24, ink if sheet else (green if st[2] else (red if st[0] != "Off" else dim)), ui.f_semi, not sheet)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui._link(head, "How it works", func(): show_concept(0), true).size_flags_vertical = Control.SIZE_SHRINK_CENTER   # a way to more, not the card's action: a text link
	if is_crt() and wb.backend.safety_pending():
		var cc: Dictionary = wb.backend.card.get("crt", {}) if wb.backend.card.get("crt", null) is Dictionary else {}
		ui._lab(box, str(cc.get("title", "Before you open a television: read this")), 24, red, ui.f_semi, true)
		ui._lab(box, "This bench is a simulation. Mains and high-voltage work needs training.", 18, red, null, true)
		var i := 1
		for ln in cc.get("lines", []):
			ui._lab(box, "%d. %s" % [i, str(ln)], 18, ink, null, true); i += 1
		ui._key(box, str(cc.get("button", "I have read every step")), read_card, "", true)
		return
	# what the gadget does now
	if is_crt(): _safety_rows(ui, ink, dim, red, green)
	if st[1] != "": ui._lab(box, st[1], 18, ink, null, true)
	if gadget.kind == "boombox": _levels(ui, ink)

## The cell the live reading is taken on (the Cell switch of the pager job): "1.5 V", "1.1 V".
func _cell_text() -> String:
	for sd in wb.backend.selectors:
		if str(sd.get("id", "")) == "cell": return str((sd.options as Array)[int(sd.index)])
	return "1.5 V"

## [headline, detail, works]
func _status() -> Array:
	var g := gadget_q
	if not wb.backend.powered or g.is_empty():
		var what := {"tape": "Press Power to play it.", "cd": "Press Power to play a disc.", "crt": "Plug it in with Power to see the picture.",
			"boombox": "Press Power to play a tape.", "handheld": "Press Power to play. Switch the sound on to hear the beeper.", "vcr": "Plug it in with Power to wake the display.", "pager": "Press Power to send it a message."}
		return ["Off", str(what.get(gadget.kind, "")) if not is_crt() or charge.get("touch", false) or wb.backend.passed else "Unplugged.", false]
	var works := bool(g.get("works", false))
	var nums := ""
	match str(g.get("kind", "")):
		"tape": nums = "Motor %d rpm (%d %% of speed); it should turn %d to %d rpm." % [roundi(float(g.value)), roundi(float(g.ratio) * 100.0), roundi(float(g.lo)), roundi(float(g.hi))]
		"cd": nums = "Laser %.1f mA; it reads the disc from %d to %d mA." % [float(g.value), roundi(float(g.lo)), roundi(float(g.hi))]
		# R10 (11-30): the ripple to three digits, as the engine's test rows give it ("5.83 V", was "6 V")
		"crt": nums = "DC rail lowest %d V, ripple %s V peak to peak; the line stage needs 250 V all the time, ripple at most %d V." % [roundi(float(g.value)), EngineBench._g(float(g.get("extra", 0.0)), 3), roundi(float(g.hi))]
		# H32: the live panel plays 1 kHz; the Test also plays 100 Hz, which a small coupling capacitor fails while it passes the treble
		"boombox": nums = "At 1 kHz each side should give %s to %s V peak to peak. The Test also plays 100 Hz bass, and a small capacitor can fail that." % [EngineBench._g(float(g.lo), 2), EngineBench._g(float(g.hi), 2)]
		"handheld": nums = "It needs at least 2.4 V at the lowest and 2.6 V on average."
		# H44: the working note already gives the reading; the dead rail's -0.265 V is solver noise round 0
		"vcr": nums = ("The set needs %s to %s V." if works else "The 5 V rail reads %s V; the set needs %s to %s V.") % ([EngineBench._g(float(g.lo), 2), EngineBench._g(float(g.hi), 2)] if works else [("about 0" if float(g.value) < 0.5 else EngineBench._g(float(g.value), 3)), EngineBench._g(float(g.lo), 2), EngineBench._g(float(g.hi), 2)])
		# H31: one band, the ticket's (2.0 to 3.6 V; 3.6 printed to one digit read "4"), and the cell the reading is for
		"pager": nums = "Output %s V on the %s cell, ripple %s; the chip needs %s to %s V." % [EngineBench._g(float(g.value), 3), _cell_text(), NodeApi.format_value(float(g.get("extra", 0.0)), "BAT"), EngineBench._g(float(g.lo), 2), EngineBench._g(float(g.hi), 2)]
	var head := {"tape": ["Plays at speed", "Plays slow"], "cd": ["Reads the disc", "No disc"], "crt": ["Steady picture", "Picture fails"],
		"boombox": ["Both speakers play", "One side is quiet"], "handheld": ["Plays steadily", "Dims and restarts"], "vcr": ["Display lights", "Dead"], "pager": ["Beeps on a message", "Silent"]}
	var hk: Array = head.get(gadget.kind, ["Works", "Does not work"])
	# Q25: the bench runs its test by itself once the gadget holds its range (EngineBench auto_bench); say so before it happens
	var auto := "" if works or wb.backend.passed else " Once it is right, the bench passes it by itself."
	return [str(hk[0] if works else hk[1]), "%s %s%s" % [str(g.get("note", "")), nums, auto], works]

## R-4: a level bar per channel, from the engine's swing on each speaker (the bar is full at the top of the range)
func _levels(ui, ink: Color) -> void:
	var g := gadget_q
	for ch in [["Left", "extra"], ["Right", "value"]]:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); box.add_child(row)
		ui._lab(row, str(ch[0]), 16, ink, null)
		var bar := ProgressBar.new(); bar.name = "Level" + str(ch[0]); bar.min_value = 0.0; bar.max_value = float(g.get("hi", 1.5)); bar.show_percentage = false
		bar.value = float(g.get(ch[1], 0.0)) if not g.is_empty() else 0.0
		bar.custom_minimum_size = Vector2(120, 16); bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)

## One line of the make-it-safe list: the ticket's drawn mark (an open ring, or a green tick) and the words.
func _tick_row(ui, ok: bool, text: String, col: Color) -> void:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); box.add_child(row)
	var m := BenchUI.Mark.new(); m.state = 1 if ok else 0; m.custom_minimum_size = Vector2.ONE * ui.fs(20); m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; m.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(m)
	ui._lab(row, text, 17, col, null, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _safety_rows(ui, ink: Color, dim: Color, red: Color, green: Color) -> void:
	var ch := charge
	if ch.is_empty(): return
	ui._lab(box, "Make it safe", 18, ink, ui.f_semi)
	var tube := {}; var cap := {}
	for p in ch.get("parts", []):
		if str(p.uid) == "f7": tube = p
		else: cap = p
	var hand := HBoxContainer.new(); hand.add_theme_constant_override("separation", 6); box.add_child(hand)
	ui._ghost(hand, "Hand in pocket" if not one_hand else "Take hand out", func(): set_one_hand(not one_hand), true, one_hand)   # hand play 12-01: "One hand" / "Both hands" read as the state, not the action
	var row := HFlowContainer.new(); row.add_theme_constant_override("h_separation", 6); row.add_theme_constant_override("v_separation", 6); box.add_child(row)
	var t = ch.get("tool", null)
	for id in ["hv", "lead", "wire"]:
		ui._ghost(row, str(TOOL_TEXT[id]), func(): pick(id), true, picked == id or (t != null and str(t.get("id", "")) == id))
	ui._ghost(hand, "Take the tool off", unclip, true).disabled = t == null   # always there (disabled with no tool on), so nothing moves
	_tick_row(ui, bool(ch.get("unplugged", false)), "Unplugged (Power off)", ink)
	_tick_row(ui, one_hand, "One hand: the other off the chassis", ink)
	if not tube.is_empty(): _tick_row(ui, bool(tube.safe), "Tube anode discharged: %s" % str(tube.text), ink if bool(tube.safe) else red)
	if not cap.is_empty():
		_tick_row(ui, bool(cap.safe), "Filter capacitor discharged: %s" % str(cap.text), ink if bool(cap.safe) else red)
		_tick_row(ui, bool(cap.checked), "Checked with the meter, under %d V" % int(ch.get("safeV", 50)), ink)
	if bool(ch.get("touch", false)): ui._lab(box, "Safe to work on. Every run charges it again.", 16, green, ui.f_semi, true)
	elif str(ch.get("why", "")) != "": ui._lab(box, str(ch.why), 16, dim, null, true)

func _state_sig() -> String:
	var g := gadget_q
	var s := "%s|%s|%s|%s|%s|%s" % [wb.backend.powered, wb.backend.safety_pending(), bool(g.get("works", false)), roundi(float(g.get("value", 0.0)) / (5.0 if gadget.kind == "crt" else (10.0 if gadget.kind in ["tape", "cd"] else 0.05))), one_hand, picked]
	if gadget.kind == "boombox": s += "|%s" % roundi(float(g.get("extra", 0.0)) / 0.05)
	if is_crt(): s += "|%s|%s|%s" % [str(charge.get("tool", null)), str(charge.get("touch", false)), str(charge.get("parts", []).map(func(p): return [p.text, p.checked]))]
	return s
