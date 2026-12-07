extends SceneTree
## Hand play 12-08 (docs/look2/audit-1206/BUGS.md H46, H52, H54, H55 and the R-5 tile and tip text, plus two look leftovers), checked through the Godot bench the way a player reaches them.
##   H46: leaving a job through Menu and coming back in the same session shows the board as left, in a campaign (a saved game) and in a LEVEL run (CB_L2_TICKET).
##   godot --headless --path godot -s res://tests/look2_play_fixes_flow.gd
var fails := 0
var checks := 0
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _fresh() -> void:
	if wb != null and is_instance_valid(wb): wb.queue_free()
	await _frames(2)
	wb = Workbench.new(); root.add_child(wb); await _frames(20)

func _skip_cards() -> void:
	if wb.primer != null and is_instance_valid(wb.primer): wb.primer.skip(); await _frames(3)
	if wb.backend.safety_pending(): wb.read_safety(); await _frames(3)

func _loose_part() -> String:
	for p in wb.backend.parts:
		if not bool(p.get("fixed", false)) and not bool(p.get("smoked", false)) and str(p.kind) == "CE": return str(p.uid)
	for p in wb.backend.parts:
		if not bool(p.get("fixed", false)): return str(p.uid)
	return ""

## leave R-6 with one part taken off, through Menu; come back through Jobs; the board is as left once the case is open
func _h46(tag: String) -> void:
	await _skip_cards()
	wb.open_case(); await create_timer(1.2).timeout; await _frames(5)
	var uid := _loose_part()
	var n0: int = wb.backend.parts.size()
	ok(uid != "" and n0 > 0, "%s: R-6 has a part to take off (%s of %d)" % [tag, uid, n0])
	wb.backend.delete_part(uid); wb.sync_board(); await _frames(3)
	ok(wb.backend.parts.size() == n0 - 1, "%s: the part is off the board (%d parts)" % [tag, wb.backend.parts.size()])
	wb.back_to_title(); await _frames(5)
	ok(wb.mode == "title", "%s: Menu goes to the title" % tag)
	wb.start_job(); await _frames(8)   # the Jobs key: no id, as the title's key does
	await _skip_cards()
	ok(wb.ticket_id == "R-6", "%s: Jobs opens R-6 again (%s)" % [tag, wb.ticket_id])
	wb.open_case(); await create_timer(1.2).timeout; await _frames(5)
	var back := false
	for p in wb.backend.parts: if str(p.uid) == uid: back = true
	ok(wb.backend.parts.size() == n0 - 1 and not back, "%s: the board is as I left it: %d parts, the part I took off is still off" % [tag, wb.backend.parts.size()])
	ok(wb.note.contains("Your unfinished board is back."), "%s: and the bench says so (%s)" % [tag, wb.note.right(60)])

func _scroll() -> ScrollContainer: return wb.find_child("TicketScroll", true, false) as ScrollContainer

## a label of the ticket that holds `frag` and lies whole inside the visible part of the scroll box
func _msg_in_view(frag: String) -> String:
	var sc := _scroll()
	if sc == null: return "no ticket scroll"
	var view := sc.get_global_rect(); var seen := []
	for l in sc.find_children("*", "Label", true, false):
		var lb := l as Label
		if not lb.visible or not lb.text.contains(frag): continue
		var r := lb.get_global_rect()
		if r.position.y >= view.position.y - 1.0 and r.end.y <= view.end.y + 1.0: return ""
		seen.append("%d..%d (box %d..%d)" % [int(r.position.y), int(r.end.y), int(view.position.y), int(view.end.y)])
	return "not on the ticket" if seen.is_empty() else "outside the visible part: " + str(seen)

func _px(x: int, y: int) -> Vector2: return wb.cam.unproject_position(wb.board.pad_world(x, y))

func _open_job(id: String, w: int, h: int) -> void:
	root.size = Vector2i(w, h); await _frames(4)
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_L2_TICKET", id)
	await _fresh()
	wb.start_job(id); await _frames(8)
	await _skip_cards()
	wb.open_case(); await create_timer(1.2).timeout; await _frames(5)

## H52: the answer to a refused click is in view, not below the ticket's fold
func _h52(w: int, h: int) -> void:
	var tag := "%dx%d" % [w, h]
	await _open_job("R-6", w, h)
	wb.run_test(); await _frames(10); await create_timer(0.6).timeout; await _frames(8)
	ok(wb.note.begins_with("Measure it first"), "R-6 %s: Test before a reading is refused with the measure-first rule (%s)" % [tag, wb.note.left(40)])
	var m := _msg_in_view("Measure it first")
	ok(m == "", "R-6 %s: the refusal is whole inside the visible ticket (%s)" % [tag, m])
	var cl := wb.find_child("CoachLine", true, false) as Label   # 0.7.1: the coach line is on the ticket and does not push the refusal out of view
	ok(cl != null and cl.text != "", "R-6 %s: the coach line is on the ticket with the refusal, and the refusal above is still whole in view (the line scrolls up when the box is short)" % tag)
	await _open_job("R-7", w, h)
	var tile := {}
	for it in wb.drawer(): if str(it.partId) == "res-cf": tile = it; break
	wb.pick_part(tile); await _frames(2)
	wb._left(true, _px(12, 12)); wb._left(false, _px(12, 12)); await _frames(8); await create_timer(0.4).timeout; await _frames(8)
	ok(wb.note.contains("holds at most 5 parts"), "R-7 %s: a tile dropped on a full board is refused (%s)" % [tag, wb.note.left(50)])
	m = _msg_in_view("holds at most 5 parts")
	ok(m == "", "R-7 %s: the 5-part message is whole inside the visible ticket (%s)" % [tag, m])
	cl = wb.find_child("CoachLine", true, false) as Label
	ok(cl != null and cl.text != "", "R-7 %s: the coach line is on the ticket with the 5-part message, which is still whole in view" % tag)
	# and with a failure already on the ticket: Test (refused first), then the same drop
	wb.run_test(); await _frames(8); await create_timer(0.4).timeout; await _frames(5)
	wb.pick_part(tile); await _frames(2)
	wb._left(true, _px(12, 12)); wb._left(false, _px(12, 12)); await _frames(8); await create_timer(0.4).timeout; await _frames(8)
	m = _msg_in_view("holds at most 5 parts")
	ok(m == "", "R-7 %s: also when a refusal from Test is already on the ticket (%s)" % [tag, m])

func _step(sec: float) -> void:
	for i in int(sec / 0.05): wb.backend.step(0.05); await process_frame

## H54 (hand play 12-08, R-6): the meter showed only "V" with no digits. The dash row of a meter with no reading ("----") was read as one minus sign and no digits; and the ohms
## across the burnt fuse and across a whole one read with digits and the right unit.
func _h54() -> void:
	var Seg = load("res://look2/instruments3d.gd")
	var p: Dictionary = Seg.parse_seg("----")
	ok(p.ch.size() == 4 and p.ch.all(func(c): return c == "-") and not p.neg, "meter: no reading draws four dashes, not a bare minus (%s)" % str(p))
	p = Seg.parse_seg("-0.50")
	ok(p.neg and p.ch == ["0", "5", "0"], "meter: a negative reading still draws its minus sign and its digits (%s)" % str(p))
	p = Seg.parse_seg("2.18")
	ok(not p.neg and p.ch == ["2", "1", "8"], "meter: a plain reading is unchanged (%s)" % str(p))
	await _open_job("R-6", 1280, 800)
	var fz := {}
	for q in wb.backend.parts: if str(q.partId) == "fuse": fz = q
	var a: Array = fz.pins[0]; var b: Array = fz.pins[1]
	wb.backend.set_dial("V"); wb.backend.set_probe("red", a); wb.backend.set_probe("black", b); await _step(0.4)
	ok(wb.dmm._lcd.text == "----" and Seg.parse_seg(wb.dmm._lcd.text).ch.size() == 4, "R-6: volts across the fuse with the set off is a dash row the screen can draw (%s)" % wb.dmm._lcd.text)
	wb.backend.set_dial("Ω"); await _step(0.4)
	var d: Dictionary = wb.backend.dmm()
	ok(str(d.unit) == "kΩ" and str(d.text) == "2.18" and wb.dmm._lcd.text == "2.18", "R-6: ohms across the blown fuse, case safe, read digits and a unit (%s %s)" % [d.text, d.unit])
	wb.backend.set_probe("red", b); wb.backend.set_probe("black", a); await _step(0.4)
	d = wb.backend.dmm()
	ok(str(d.unit) == "Ω" and absf(float(d.value) - 523.0) < 25.0, "R-6: leads the other way round read about 523 Ω (%s %s)" % [d.text, d.unit])
	wb.backend.build_ref("R-6"); wb.sync_board(); await _frames(5)
	for q in wb.backend.parts: if str(q.partId) == "fuse": fz = q
	wb.backend.set_probe("red", fz.pins[0]); wb.backend.set_probe("black", fz.pins[1]); await _step(0.4)
	d = wb.backend.dmm()
	ok(str(d.unit) == "mΩ" and str(d.text) == "150" and wb.dmm._lcd.text == "150", "R-6: ohms across a whole fuse read 150 mΩ (%s %s)" % [d.text, d.unit])

## R-5 (hand play 12-08, H52 c and d): the bin's tile faces name the spring and its metal (they read "Battery spring ."), and the part on the board never states the healthy value of
## a corroded contact: its tip and its schematic label say what is marked on it.
func _r5_tiles() -> void:
	await _open_job("R-5", 1280, 800)
	var faces := []
	for l in wb.sort_box._labels: faces.append(str((l as Label3D).text))
	ok(faces.has("Spring, steel") and faces.has("Spring, gold"), "R-5: the bin tile faces read Spring, steel and Spring, gold (%s)" % str(faces))
	ok(not faces.any(func(f): return str(f).ends_with(".") or str(f).contains(" .")), "R-5: no tile face ends in a stray dot (%s)" % str(faces))
	var sp := {}
	for p in wb.backend.parts: if str(p.partId) == "bat-spring": sp = p
	ok(not sp.is_empty() and str(sp.label).contains("marked 0.05 Ω") and not str(sp.label).ends_with(", 0.05 Ω"), "R-5: the corroded spring is tipped with what is marked on it, not as 0.05 Ω outright (%s)" % str(sp.get("label", "")))

## C1 (first-timer 12-08): the numbers locked on exam 1-5 are still locked after Menu and Jobs again
func _c1(tag: String) -> void:
	await _skip_cards()
	wb.start_job("1-5"); await _frames(8)
	await _skip_cards()
	wb.open_case(); await create_timer(1.2).timeout; await _frames(5)
	ok(not wb.backend.predictions_done(), "%s: 1-5 opens with nothing locked" % tag)
	for pr in wb.backend.ticket.get("predictions", []): wb.backend.predict(str(pr.id), 1.25)
	ok(wb.backend.predictions_done(), "%s: 1-5 numbers locked" % tag)
	wb.back_to_title(); await _frames(5)
	wb.start_job("1-5"); await _frames(8)
	await _skip_cards()
	ok(wb.ticket_id == "1-5" and wb.backend.predictions_done(), "%s: 1-5 again: the locked numbers are still locked" % tag)
	var vals := []
	for pr in wb.backend.ticket.get("predictions", []): vals.append(pr.get("entered", null))
	ok(vals.size() == 2 and vals.all(func(v): return v != null and absf(float(v) - 1.25) < 1e-6), "%s: with the numbers entered (%s)" % [tag, str(vals)])

func _main() -> void:
	await _frames(10)
	# campaign: a saved game with R-6 open
	OS.unset_environment("CB_NOSAVE"); OS.unset_environment("CB_L2_TICKET")
	await _fresh()
	wb.backend.new_game(); wb.backend.unlock_through("R-6"); wb.backend.save_game()
	wb._campaign = false
	wb.start_job("R-6"); await _frames(8)
	await _h46("campaign")
	OS.unset_environment("CB_NOSAVE"); OS.unset_environment("CB_L2_TICKET")
	await _fresh()
	wb.backend.new_game(); wb.backend.unlock_through("1-5"); wb.backend.save_game()   # 1-5 is open, not passed (unlock_through marks the jobs before it)
	wb._campaign = false
	await _c1("campaign")
	# LEVEL run: CB_L2_TICKET, nothing saved
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_L2_TICKET", "R-6")
	await _fresh()
	wb.start_job("R-6"); await _frames(8)
	await _h46("LEVEL run")
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_L2_TICKET", "1-5")
	await _fresh()
	await _c1("LEVEL run")
	OS.set_environment("CB_L2_TICKET", "R-6")
	await _fresh()
	for sz in [Vector2i(1280, 800), Vector2i(1920, 1080)]: await _h52(sz.x, sz.y)
	await _h54()
	await _r5_tiles()
	OS.unset_environment("CB_L2_TICKET")
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)

func _initialize() -> void:
	OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	_main()
