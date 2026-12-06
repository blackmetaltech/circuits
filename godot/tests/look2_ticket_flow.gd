extends SceneTree
## H22, H23 (hand play 12-06): the ticket and its fields.
##   H23 (4-4, 5-4): after a Test the result rows (the checks with their values) sat below the fold of the ticket. After a Test the ticket scrolls so that every
##       result row, or its first one when the card is taller than the room, is inside the visible part of the scroll box.
##   H22 (4-5, 5-1, 5-5): an exam's prediction field took focus by itself and swallowed the view keys (1 to 5). A field takes focus only when it is clicked;
##       Escape, or a click on the bench, gives it back; the view keys work whenever no field is being typed in.
##   godot --headless --path godot -s res://tests/look2_ticket_flow.gd
var fails := 0
var checks := 0
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _open(t: String) -> void:
	OS.set_environment("CB_L2_TICKET", t); wb.backend.unlock_through(t); wb.start_job(t); await _frames(5)
	if wb.primer != null and is_instance_valid(wb.primer): wb.primer.skip(); await _frames(3)
	wb.open_case(); await create_timer(1.2).timeout; await _frames(10)

func _scroll() -> ScrollContainer:
	var sc = wb.find_child("TicketScroll", true, false)
	return sc as ScrollContainer

func _key(code: Key) -> void:
	var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = true
	Input.parse_input_event(e); await _frames(2)
	var u := InputEventKey.new(); u.keycode = code; u.physical_keycode = code; u.pressed = false
	Input.parse_input_event(u); await _frames(2)

func _lines(t: String) -> void:
	wb.backend.build_ref(t); wb.sync_board(); await _frames(10)

## the value rows of the ticket that show a result, and whether each lies inside the scroll box's visible rectangle
func _hidden_rows() -> Array:
	var sc := _scroll()
	var out: Array = []
	if sc == null: return ["no ticket scroll"]
	var view := sc.get_global_rect()
	for lb in sc.find_children("SpecValue", "Label", true, false):
		var l := lb as Label
		if not l.visible or l.text == "": continue
		var r := l.get_global_rect()
		if r.end.y > view.end.y + 1.0 or r.position.y < view.position.y - 1.0: out.append("%s (row %d..%d, box %d..%d)" % [l.text.left(24), int(r.position.y), int(r.end.y), int(view.position.y), int(view.end.y)])
	return out

func _results(t: String) -> void:
	await _open(t)
	await _lines(t)
	wb.run_test(); await _frames(10); await create_timer(0.6).timeout; await _frames(10)
	var sc := _scroll()
	var rows := sc.find_children("SpecValue", "Label", true, false).filter(func(l): return (l as Label).visible and (l as Label).text != "") if sc != null else []
	ok(rows.size() >= 1, "%s: the Test put values on the ticket (%d rows)" % [t, rows.size()])
	var hid := _hidden_rows()
	ok(hid.is_empty(), "%s: after a Test every result row is inside the ticket's visible part (%s)" % [t, str(hid.slice(0, 3))])
	# a second Test (a wrong build) keeps them in view too
	wb.backend.delete_part(str(wb.backend.parts[0].uid)) if not wb.backend.parts.is_empty() else null
	wb.sync_board(); await _frames(5); wb.run_test(); await _frames(10); await create_timer(0.6).timeout; await _frames(10)
	hid = _hidden_rows()
	ok(hid.is_empty(), "%s: and after a second Test on a changed board (%s)" % [t, str(hid.slice(0, 3))])

func _field(t: String) -> void:
	await _open(t)
	var owner := root.gui_get_focus_owner()
	ok(not (owner is LineEdit), "%s: no prediction field has taken the focus by itself (%s)" % [t, str(owner)])
	wb.set_view(2, true)
	await _key(KEY_5)
	ok(wb.view == 5, "%s: the view key 5 works on a fresh ticket (view %d)" % [t, wb.view])   # (headless, a key event reaches the bench even with a field focused, so the focus owner above is what proves H22)
	var le = wb.find_children("*", "LineEdit", true, false).filter(func(l): return (l as LineEdit).is_visible_in_tree())
	if le.is_empty(): print("  (%s has no prediction field at this step)" % t); return
	ok(true, "%s: the exam has a prediction field (%d)" % [t, le.size()])
	(le[0] as LineEdit).grab_focus(); await _frames(2)
	ok(root.gui_get_focus_owner() == le[0], "%s: a click on the field gives it the focus" % t)
	await _key(KEY_ESCAPE)
	ok(not (root.gui_get_focus_owner() is LineEdit), "%s: Escape gives the focus back" % t)
	await _key(KEY_3)
	ok(wb.view == 3, "%s: and then the view key works again (view %d)" % [t, wb.view])
	le = wb.find_children("*", "LineEdit", true, false).filter(func(l): return (l as LineEdit).is_visible_in_tree())
	if le.is_empty(): return
	(le[0] as LineEdit).grab_focus(); await _frames(2)
	var mb := InputEventMouseButton.new(); mb.button_index = MOUSE_BUTTON_LEFT; mb.pressed = true; mb.position = Vector2(960, 900)
	Input.parse_input_event(mb); await _frames(2)
	mb = InputEventMouseButton.new(); mb.button_index = MOUSE_BUTTON_LEFT; mb.pressed = false; mb.position = Vector2(960, 900)
	Input.parse_input_event(mb); await _frames(2)
	ok(not (root.gui_get_focus_owner() is LineEdit), "%s: a click on the bench gives the focus back" % t)

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	wb = Workbench.new(); root.add_child(wb)
	_main()

func _main() -> void:
	await _frames(10)
	root.size = Vector2i(1280, 800); await _frames(4)
	for t in ["4-5", "5-1", "5-5"]: await _field(t)
	for t in ["4-4", "5-4"]: await _results(t)
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
