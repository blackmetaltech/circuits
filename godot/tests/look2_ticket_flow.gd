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
	OS.set_environment("CB_L2_TICKET", t); wb.backend.unlock_through(t)
	wb.start_job(t); await _frames(5)
	wb.backend.open_ticket(t); wb.sync_board(); wb.changed.emit(); await _frames(3)   # a restart: an exam's locked numbers (kept since round 2, C1) from an earlier check do not carry into this one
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

## H25 (hand play 12-06, 6-7): the card must show what the predictions are worked from before Lock in; Lock in asks once and says answers cannot be changed; a locked exam can be sat again in one click.
func _fields() -> Array:
	return wb.find_children("*", "LineEdit", true, false).filter(func(l): return (l as LineEdit).is_visible_in_tree())

func _btn(nm: String) -> Button:
	return wb.find_child(nm, true, false) as Button

func _exam(t: String, w: int, h: int) -> void:
	root.size = Vector2i(w, h); await _frames(4)
	await _open(t)
	var tag := "%s %dx%d" % [t, w, h]
	var brief := wb.find_child("ExamBrief", true, false) as Label
	var sc := _scroll()
	ok(brief != null and brief.visible and brief.text.length() > 80, "%s: the exam card text is on the ticket" % tag)
	if brief == null or sc == null: return
	var view := sc.get_global_rect(); var br := brief.get_global_rect()
	ok(br.position.y >= view.position.y - 1.0 and br.end.y <= view.end.y + 1.0, "%s: all of the card text is inside the visible part (text %d..%d, box %d..%d)" % [tag, int(br.position.y), int(br.end.y), int(view.position.y), int(view.end.y)])
	var li := _btn("LockIn")
	ok(li != null and li.get_global_rect().position.y >= br.end.y - 1.0, "%s: Lock in comes after the card text" % tag)
	var note := wb.find_child("LockNote", true, false) as Label
	ok(note != null and note.text.contains("cannot change"), "%s: the ticket says answers cannot be changed before Lock in" % tag)
	var ask := wb.find_child("LockAsk", true, false) as Control
	ok(ask != null and not ask.visible, "%s: no question until Lock in is pressed" % tag)
	if li == null or ask == null: return
	li.pressed.emit(); await _frames(3)   # the ticket is rebuilt by the note: look the nodes up again
	ask = wb.find_child("LockAsk", true, false) as Control; li = _btn("LockIn")
	ok(not ask.visible and not wb.backend.predictions_done(), "%s: Lock in with empty boxes asks nothing and locks nothing" % tag)
	var fl := _fields()
	for f in fl: (f as LineEdit).text = "1"
	li.pressed.emit(); await _frames(3)
	var q := ask.find_children("*", "Label", true, false).filter(func(l): return (l as Label).text == "Lock in these answers? You cannot change them.")
	ok(ask.visible and q.size() == 1 and not li.visible, "%s: Lock in asks 'Lock in these answers? You cannot change them.'" % tag)
	ok(not wb.backend.predictions_done(), "%s: nothing is locked while it asks" % tag)
	(_btn("LockNo")).pressed.emit(); await _frames(2)
	ok(not ask.visible and li.visible and (_fields()[0] as LineEdit).text == "1", "%s: Keep editing goes back, the numbers stay" % tag)
	li.pressed.emit(); await _frames(2); (_btn("LockYes")).pressed.emit(); await _frames(6)
	ok(wb.backend.predictions_done(), "%s: Yes locks the answers" % tag)

func _retry(t: String) -> void:
	root.size = Vector2i(1280, 800); await _frames(4)
	await _open(t); await _lines(t)
	for pr in wb.backend.ticket.get("predictions", []): wb.backend.predict(str(pr.id), 1.0)   # a wrong guess, locked
	wb.sync_board(); await _frames(3)
	wb.run_test(); await _frames(10); await create_timer(1.0).timeout; await _frames(10)
	ok(wb.backend.passed and wb.backend.predictions_done(), "%s: right build, wrong numbers: the exam passes with its predictions locked" % t)
	var tb := _btn("TryAgain")
	ok(tb != null and tb.is_visible_in_tree(), "%s: the result offers Try again, one click" % t)
	if tb == null: return
	tb.pressed.emit(); await _frames(8)
	ok(not wb.backend.predictions_done() and not wb.backend.passed, "%s: Try again clears the predictions and the pass; the board stays (%d parts)" % [t, wb.backend.parts.size()])
	ok(_fields().size() >= 1 and _btn("LockIn") != null, "%s: the boxes are open again and Lock in is back" % t)

## H26 (hand play 12-06, 5-4): the failure's "Why:" text was cut off at the bottom of the ticket after a Test. After a failed Test the whole failure (title, cause, why) is inside the
## visible part of the ticket, at 1280x800 and at 1920x1080.
func _why(t: String, w: int, h: int, drop_idx: int) -> void:
	root.size = Vector2i(w, h); await _frames(4)
	await _open(t); await _lines(t)
	wb.backend.delete_part(str(wb.backend.parts[drop_idx].uid)); wb.sync_board(); await _frames(5)
	wb.run_test(); await _frames(10); await create_timer(0.8).timeout; await _frames(10)
	var sc := _scroll(); var tag := "%s %dx%d (part %d out)" % [t, w, h, drop_idx]
	var why := wb.find_child("FailWhy", true, false) as Label
	var cause := wb.find_child("FailText", true, false) as Label
	var title := wb.find_child("FailTitle", true, false) as Label
	ok(sc != null and cause != null and title != null, "%s: the failure is on the ticket" % tag)
	if sc == null or cause == null: return
	var view := sc.get_global_rect()
	for pair in [["cause", cause], ["why", why]]:
		var l := pair[1] as Label
		if l == null or not l.visible: continue
		var r := l.get_global_rect()
		ok(r.position.y >= view.position.y - 1.0 and r.end.y <= view.end.y + 1.0, "%s: the %s text is whole inside the visible part (text %d..%d, box %d..%d)" % [tag, pair[0], int(r.position.y), int(r.end.y), int(view.position.y), int(view.end.y)])

## 0.7.1: a passed job shows the PASSED stamp and the way out inside the visible ticket, and no coach line (the stall hid its slip once the job was fixed)
func _passed(t: String, w: int, h: int) -> void:
	root.size = Vector2i(w, h); await _frames(4)
	await _open(t); await _lines(t)
	wb.run_test(); await _frames(10); await create_timer(0.8).timeout; await _frames(10)
	var tag := "%s %dx%d" % [t, w, h]
	ok(wb.backend.passed, "%s: the reference build passes" % tag)
	var sc := _scroll(); var st := wb.find_child("PassStamp", true, false) as Control
	ok(st != null and sc != null, "%s: the PASSED stamp is on the ticket" % tag)
	if st == null or sc == null: return
	var view := sc.get_global_rect(); var r := st.get_global_rect()
	ok(r.position.y >= view.position.y - 1.0 and r.end.y <= view.end.y + 1.0, "%s: the stamp is whole inside the visible part (%d..%d, box %d..%d)" % [tag, int(r.position.y), int(r.end.y), int(view.position.y), int(view.end.y)])
	var hb := sc.find_children("*", "Button", true, false).filter(func(b): return (b as Button).text == "Close up and hand back")
	ok(hb.size() == 1 and (hb[0] as Control).get_global_rect().end.y <= view.end.y + 1.0, "%s: and so is the way out" % tag)
	ok(wb.find_child("CoachLine", true, false) == null, "%s: no coach line on a passed ticket" % tag)

## C4 (first-timer 12-08, 1-3): after a failed Test the ticket scrolls so that the coach line (which carries the cause) and the failure both stay in view when they fit
## in the box together. When they do not, the failure stays whole (H26, _why) and the coach line, which says the same cause, may scroll off.
func _failed(t: String, w: int, h: int, drop_idx: int) -> void:
	root.size = Vector2i(w, h); await _frames(4)
	await _open(t); await _lines(t)
	wb.backend.delete_part(str(wb.backend.parts[drop_idx].uid)); wb.sync_board(); await _frames(5)
	wb.run_test(); await _frames(10); await create_timer(0.8).timeout; await _frames(10)
	var tag := "%s %dx%d (part %d out)" % [t, w, h, drop_idx]
	var sc := _scroll(); var cl := wb.find_child("CoachLine", true, false) as Control
	var ft := wb.find_child("FailTitle", true, false) as Control; var fx := wb.find_child("FailText", true, false) as Control
	ok(sc != null and cl != null and ft != null and fx != null, "%s: the coach line and the failure are on the ticket" % tag)
	if sc == null or cl == null or ft == null or fx == null: return
	var view := sc.get_global_rect()
	var inside := func(c: Control) -> bool:
		var r := c.get_global_rect(); return r.position.y >= view.position.y - 1.0 and r.end.y <= view.end.y + 1.0
	var row := cl.get_parent() as Control
	var last := wb.find_child("FailWhy", true, false) as Control
	if last == null or not last.is_visible_in_tree(): last = fx
	var span := last.get_global_rect().end.y - row.get_global_rect().position.y
	if span <= view.size.y - 8.0: ok(inside.call(row), "%s: the coach line is whole inside the visible part (%d..%d, box %d..%d)" % [tag, int(row.get_global_rect().position.y), int(row.get_global_rect().end.y), int(view.position.y), int(view.end.y)])
	ok(inside.call(ft) and inside.call(last), "%s: the whole failure is in view" % tag)


func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	wb = Workbench.new(); root.add_child(wb)
	_main()

func _main() -> void:
	await _frames(10)
	root.size = Vector2i(1280, 800); await _frames(4)
	for t in ["4-5", "5-1", "5-5"]: await _field(t)
	for t in ["4-4", "5-4"]: await _results(t)
	for sz in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		for t in ["1-5", "2-4", "3-4", "4-5", "5-5", "6-7"]: await _exam(t, sz.x, sz.y)
	for sz in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		for t in ["1-1", "1-2", "3-2"]: await _passed(t, sz.x, sz.y)
		await _failed("1-3", sz.x, sz.y, 1)
	for t in ["5-5", "6-7"]: await _retry(t)
	for sz in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		for i in [3, 4, 5]: await _why("5-4", sz.x, sz.y, i)
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
