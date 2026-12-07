extends SceneTree
## 0.7.1, H47 and H51: Wren's current coach line on the paper ticket in the new look, and the first minutes of job 1-1.
##   The line sits in the ticket (a small "Coach" tag and one line of text), shows the engine's current step only, follows it as the step changes,
##   is there for campaign jobs, repairs and exams (the classic stall drew the slip for every active step), and is not there once the job is passed,
##   with the case shut, on the free bench or on the title.
##   1-1 (CRITIQUE-0.6: 1-1 took 3:40 to 5:06 for first-timers): the first line says what to do and where the parts are, the bin and the target holes
##   are on the screen at the start, and the resistor's holes are lit when it is taken from the bin.
##   godot --headless --path godot -s res://tests/look2_coach_flow.gd
var fails := 0
var checks := 0
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _open(id: String, w: int, h: int, open_case := true) -> void:
	root.size = Vector2i(w, h); await _frames(4)
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_L2_TICKET", id)
	if wb != null and is_instance_valid(wb): wb.queue_free()
	await _frames(2)
	wb = Workbench.new(); root.add_child(wb); await _frames(20)
	wb.start_job(id); await _frames(8)
	if wb.primer != null and is_instance_valid(wb.primer): wb.primer.skip(); await _frames(3)
	if wb.backend.safety_pending(): wb.read_safety(); await _frames(3)
	if open_case: wb.open_case(); await create_timer(1.2).timeout; await _frames(8)

func _scroll() -> ScrollContainer: return wb.find_child("TicketScroll", true, false) as ScrollContainer
func _line() -> Label: return wb.find_child("CoachLine", true, false) as Label
func _tag() -> Label: return wb.find_child("CoachTag", true, false) as Label
func _px(x: int, y: int) -> Vector2: return wb.cam.unproject_position(wb.board.pad_world(x, y))

## the engine's current step text
func _engine_cur() -> String:
	var cv: Dictionary = wb.backend.coach_view()
	return str(cv.steps[cv.cur].text) if int(cv.cur) >= 0 else ""

func _in_view(c: Control) -> bool:
	var sc := _scroll()
	if sc == null or c == null or not c.is_visible_in_tree(): return false
	var v := sc.get_global_rect(); var r := c.get_global_rect()
	return r.position.y >= v.position.y - 1.0 and r.end.y <= v.end.y + 1.0

func _coach_ok(tag: String) -> bool:
	var l := _line(); var t := _tag()
	ok(l != null and l.visible and l.text.strip_edges() != "", "%s: a coach line is on the ticket (%s)" % [tag, l.text.left(50) if l != null else "none"])
	ok(t != null and t.text == "Coach", "%s: with a small Coach tag" % tag)
	ok(l != null and _in_view(l), "%s: the line is inside the visible part of the ticket" % tag)
	return l != null

func _absent(tag: String) -> void:
	ok(_line() == null and _tag() == null, "%s: no coach line on the ticket" % tag)

## 1-1: the line at the start, the screen, the rings, and the line after the first step
func _first_job(w: int, h: int) -> void:
	var tag := "1-1 %dx%d" % [w, h]
	await _open("1-1", w, h)
	if not _coach_ok(tag + " at the start"): return
	var l0 := _line().text
	ok(l0.contains("sorting box") and l0.to_lower().contains("wire") and l0.to_lower().contains("resistor"), "%s: the first line says what to do and where the parts are (%s)" % [tag, l0])
	ok(not l0.contains("Ctrl+Z"), "%s: it does not send the player to undo a part that arrived burnt (%s)" % [tag, l0.left(60)])
	ok(l0.length() <= 230, "%s: it is short (%d characters)" % [tag, l0.length()])
	# the bin and the target holes are on the screen, clear of the ticket card, in the view the job opens in
	var vr := root.get_visible_rect().grow(-24.0)
	ok(not (wb.ui as BenchUI).bin_off(), "%s: the parts bin is on the screen at the start" % tag)
	var card := wb.find_child("TicketCard", true, false) as Control
	for pad in [[2, 5], [6, 5]]:
		var p := _px(pad[0], pad[1])
		ok(vr.has_point(p) and (card == null or not card.get_global_rect().has_point(p)), "%s: the target hole %s is on the screen and not under the ticket (%s)" % [tag, str(pad), str(p)])
	# taking the resistor lights the two holes it belongs in, and says so
	var tile := {}
	for it in wb.drawer(): if str(it.partId) == "res-cf": tile = it; break
	ok(not tile.is_empty(), "%s: the resistor is in the bin" % tag)
	wb.pick_part(tile); await _frames(3)
	ok(wb.board._marks.size() == 2, "%s: the resistor's two holes are lit while it is in hand (%d)" % [tag, wb.board._marks.size()])
	ok(wb.note.to_lower().contains("lit"), "%s: and the note says to use the lit holes (%s)" % [tag, wb.note.left(70)])
	wb.esc(); await _frames(3)
	ok(wb.board._marks.is_empty(), "%s: Esc puts it back and the rings go" % tag)
	# the wire still runs through the holes: the note says so; with the wire out, the resistor goes in and the line moves on
	wb.pick_part(tile); await _frames(2)
	ok(wb.note.contains("wire") and wb.note.contains("take it out"), "%s: with the straight wire still in, the note says to take it out first (%s)" % [tag, wb.note.left(80)])
	wb.esc(); await _frames(2)
	for wr in wb.backend.wires.duplicate(): if wr.path == [[2, 5], [8, 5]]: wb.backend.delete_wire(str(wr.wid))
	wb.sync_board(); await _frames(4)
	var l_mid := _line().text if _line() != null else ""
	ok(l_mid == l0, "%s: taking the wire out is not the step: the line stays (%s)" % [tag, l_mid.left(40)])
	wb.pick_part(tile); await _frames(2)
	wb._left(true, _px(2, 5)); wb._left(false, _px(2, 5)); await _frames(8); await create_timer(0.4).timeout; await _frames(8)
	ok(wb.board._marks.is_empty(), "%s: placing it clears the rings" % tag)
	var has_res := false
	for p in wb.backend.parts: if str(p.partId) == "res-cf": has_res = true
	ok(has_res, "%s: the resistor is on the board" % tag)
	if _line() == null: ok(false, "%s: the line is still there after the first step" % tag); return
	var l1 := _line().text
	ok(l1 != l0 and not l1.contains("sorting box"), "%s: the line changed after the first step (%s)" % [tag, l1.left(60)])
	ok(BenchUI.nb_units(BenchUI._two_sentences(_engine_cur())) == l1, "%s: and it is the engine's current step (%s | %s)" % [tag, l1.left(40), _engine_cur().left(40)])

## R-6: the line at the start (a burnt fuse and diode), then the capacitor warning step once those are replaced and the power is on
func _r6(w: int, h: int) -> void:
	var tag := "R-6 %dx%d" % [w, h]
	await _open("R-6", w, h)
	if not _coach_ok(tag + " at the start"): return
	for uid in wb.backend.arrived_burnt.keys(): wb.backend.replace_burnt(str(uid))
	wb.sync_board(); await _frames(5)
	wb.toggle_power(); await _frames(10); await create_timer(0.5).timeout; await _frames(5)
	var cur := _engine_cur()
	ok(cur.contains("reservoir"), "%s: the engine's step is the capacitor warning (%s)" % [tag, cur.left(60)])
	if not _coach_ok(tag + " capacitor step"): return
	var l := _line().text
	ok(l.contains("reservoir") and l.replace("\u00a0", " ").contains("0 V"), "%s: the capacitor warning is on the ticket: meter across the reservoir, wait for 0 V (%s)" % [tag, l])

func _repairs() -> void:
	for id in ["R-1", "R-2", "R-3", "R-4", "R-5", "R-7"]:
		await _open(id, 1280, 800)
		_coach_ok(id)

func _exam() -> void:
	for id in ["1-5", "4-5"]:
		await _open(id, 1280, 800)
		_coach_ok(id + " exam")

func _hidden() -> void:
	# case shut: the card is the arrival line and the Open the case key
	await _open("1-1", 1280, 800, false)
	_absent("1-1 with the case shut")
	# passed: the stamp and the way out, not the coach
	await _open("1-1", 1280, 800)
	wb.backend.build_ref("1-1"); wb.sync_board(); await _frames(10)
	wb.run_test(); await _frames(10); await create_timer(0.8).timeout; await _frames(10)
	ok(wb.backend.passed, "1-1: the reference build passes")
	_absent("1-1 passed")
	# the key views 3 and 4 fold the ticket to its heading
	await _open("1-1", 1280, 800)
	wb.set_view(3, true); await _frames(8)
	_absent("1-1 in the scope view")
	# the title and the free bench have no job
	if wb != null and is_instance_valid(wb): wb.queue_free()
	await _frames(2)
	OS.unset_environment("CB_L2_TICKET")
	wb = Workbench.new(); root.add_child(wb); await _frames(20)
	_absent("the title")
	wb.start_free(); await _frames(10)
	_absent("the free bench")

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	_main()

func _main() -> void:
	await _frames(10)
	for sz in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		await _first_job(sz.x, sz.y)
		await _r6(sz.x, sz.y)
	await _repairs()
	await _exam()
	await _hidden()
	OS.unset_environment("CB_L2_TICKET")
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
