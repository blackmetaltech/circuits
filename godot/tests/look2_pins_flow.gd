extends SceneTree
## H18 (hand play 12-06, 6-1; Q6, Q30): wiring an IC pin by mouse. In the default work view the pin rings sit under the chip body, clicks landed on a
## neighbouring hole, and a wire let go over nothing was dropped without a word. Per job (6-1, 5-3), reference build, the wire tool, the default view:
##   - the pointer on each pin's ring, and on the pin's leg a few pixels off the ring, names that pin before the click and starts the wire from it;
##   - letting a wire go over nothing keeps it in hand and says why; a wire the engine refuses stays in hand too.
##   godot --headless --path godot -s res://tests/look2_pins_flow.gd
var fails := 0
var checks := 0
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

## the screen point (the viewport's own units) of a pin: its ring on the board, or up its leg by `lift` metres
func _at(pad: Vector2i, lift := 0.0003) -> Vector2:
	return wb.cam.unproject_position(wb.board.pad_world(pad.x, pad.y) + wb.board.global_transform.basis.y.normalized() * lift)

func _job(t: String) -> void:
	OS.set_environment("CB_L2_TICKET", t); wb.backend.unlock_through(t); wb.start_job(t); await _frames(5)
	wb.open_case(); await create_timer(1.2).timeout; await _frames(8)
	wb.backend.build_ref(t); wb.sync_board(); await _frames(30)
	var pins: Array = []   # [pad, part, pin index]: every pin of every part with three or more (an IC, a transistor)
	for p in wb.backend.parts:
		if p.pins.size() >= 3: for i in p.pins.size(): pins.append([Vector2i(int(p.pins[i][0]), int(p.pins[i][1])), str(p.partId), i])
	ok(pins.size() >= 3, "%s: the reference build has a multi-pin part with its pins on the board (%d pins)" % [t, pins.size()])
	wb.set_tool("wire"); wb.wire_from = Vector2i(-1, -1)
	var rings_bad := 0; var legs_bad := 0; var tip_bad := 0; var start_bad := 0; var first := ""
	for pn in pins:
		var pad: Vector2i = pn[0]
		# the second point is up the pin's leg by 45 percent of a hole pitch on the screen: under half a pitch, so the leg is still the nearest thing to it
		# (a point further up lies nearer a neighbour's ring and is that neighbour's by the rule)
		var per_m := absf(_at(pad, 0.0013).y - _at(pad, 0.0003).y) / 0.001
		var up45 := clampf(0.45 * absf(_at(Vector2i(pad.x, pad.y + 1)).y - _at(pad).y) / maxf(per_m, 1.0), 0.0004, 0.006)
		for lift in [0.0003, 0.0003 + up45]:
			var at := _at(pad, lift)
			wb.wire_from = Vector2i(-1, -1); wb.hover_tip = ""
			wb._hover(at, true)
			if wb.hover_pad != pad:
				if lift < 0.001: rings_bad += 1
				else: legs_bad += 1
				if first == "": first = "%s lift %.4f at %s: hover %s, want %s" % [t, lift, str(at), str(wb.hover_pad), str(pad)]
				continue
			var tip := wb.hover_tip
			if tip == "" or not tip.contains("leg") and not tip.contains(":"): tip_bad += 1; if first == "": first = "%s pad %s tip '%s'" % [t, str(pad), tip]
			wb._left(true, at)
			if wb.wire_from != pad: start_bad += 1; if first == "": first = "%s pad %s: the wire started at %s" % [t, str(pad), str(wb.wire_from)]
			wb._left(false, at); wb.wire_from = Vector2i(-1, -1); wb._wire_click = false
	ok(rings_bad == 0, "%s: the pointer on a pin's ring picks that pin, every pin (%d pins, %d wrong; %s)" % [t, pins.size(), rings_bad, first])
	ok(legs_bad == 0, "%s: the pointer on a pin's leg (up the screen by under half a hole pitch) picks that pin, every pin (%d wrong)" % [t, legs_bad])
	ok(tip_bad == 0, "%s: the pin's name shows before the click (%d without)" % [t, tip_bad])
	ok(start_bad == 0, "%s: a click on a pin starts the wire at it (%d did not)" % [t, start_bad])
	# a wire let go over nothing is kept in hand, with a reason
	if not pins.is_empty():
		var a: Vector2i = pins[0][0]
		wb.set_tool("wire"); wb._hover(_at(a), true); wb._left(true, _at(a)); await _frames(1)
		var far := Vector2(2.0, 2.0)   # the top left corner of the window: no hole
		wb._hover(far, true); wb.note = ""; wb._left(false, far)
		ok(wb.wire_from == a and wb.note != "", "%s: a wire let go over nothing stays in hand and says why ('%s'; wire from %s)" % [t, wb.note, str(wb.wire_from)])
		wb.wire_from = Vector2i(-1, -1); wb._wire_click = false
		# a wire the engine refuses (both ends on one pad cannot be; an end on a pad outside the board) stays in hand
		wb.set_tool("wire"); wb.wire_from = a; wb.note = ""
		var before: int = wb.backend.wires.size()
		var made = wb.call("_commit_wire", a, Vector2i(a.x, a.y))
		ok(wb.backend.wires.size() == before and not bool(made), "%s: a wire from a pad to itself is refused (%d wires, said '%s')" % [t, wb.backend.wires.size(), wb.note])
		wb.wire_from = Vector2i(-1, -1)

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	wb = Workbench.new(); root.add_child(wb)
	_main()

func _main() -> void:
	await _frames(10)
	for t in ["6-1", "5-3"]: await _job(t)
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
