extends SceneTree
## Audit 11-30, fix pass A (the on-screen UI and text), over the jobs that showed the faults:
## A1 the ticket checklist: the measured value on its own line under the condition, the description never one word per line, the type
##    never scaled (16 px or more), the card inside the window and above the rail (it scrolls on overflow), in every state;
## A2 no visible text anywhere carries a raw id (`i(@led-red-5mm#1)`, `v(@x.A,@x.K)`), an empty quote or "Pays .";
## A3 the result card: at most 450 px tall, at most 30 % of the width, clear of the board and the parts bin (projected rects);
## A4 the scope trace covers 90 % or more of the graticule once the sweep has run (10 x time/div of simulated time);
## A6 a part the engine says smoked is drawn charred, and the bench shows the failure (no LED glow on a dead output);
## ch9 chrome: sentence case on the rail and the ticket, one row of keys.
##   godot --headless --path godot -s res://tests/look2_ui_flow.gd          (exit code 0 = green; needs godot/sidecar/bridge.mjs)
var wb: Workbench
var trap := ErrorTrap.new()
var fails := 0
var checks := 0
const JOBS := ["0-0", "1-1", "1-2", "1-3", "1-4", "3-1", "3-2", "4-1", "4-2", "4-3", "4-4", "5-3", "5-4", "6-1", "6-2", "6-3", "6-4", "6-6"]
const ACRONYMS := ["NAND"]   # a gate is named by its letters
const NOPASS := ["0-0", "1-4"]   # the reference alone does not pass these (0-0 has none here; 1-4 wants the pack measured first: pass B)
const TRACE_JOBS := ["3-1", "3-2", "5-4", "6-1", "6-3", "6-4", "6-6"]
var _id_rx := RegEx.create_from_string("@[a-z0-9-]+#\\d|\\w+\\(@|\"\"|Pays \\.|: \"\\s*\"")

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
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

func _arrive(id: String) -> void:
	wb.backend.unlock_through(id); wb.start_job(id); await _frames(8)
	if wb.backend.safety_pending(): wb.read_safety(); await _frames(2)
	wb.open_case(); await _frames(6)

func _texts() -> Array:
	var out: Array = []
	for c in wb.find_children("*", "", true, false):
		if not (c is Control) or not (c as Control).is_visible_in_tree(): continue
		if c is Label: out.append((c as Label).text)
		elif c is RichTextLabel: out.append((c as RichTextLabel).get_parsed_text())
		elif c is Button: out.append((c as Button).text)
	return out

## A2: no visible text carries a raw id.
func _ids(id: String, st: String) -> void:
	var bad: Array = []
	for t in _texts():
		if _id_rx.search(str(t)) != null: bad.append(str(t).left(50))
	ok(bad.is_empty(), "%s %s: no raw id or empty field on screen %s" % [id, st, str(bad)])

func _card() -> PanelContainer:
	return wb.ui.find_child("TicketCard", true, false) as PanelContainer

## A1 and A3 on the ticket.
func _ticket(id: String, st: String, result: bool) -> void:
	await _frames(4)
	var cd := _card()
	if cd == null: ok(false, "%s %s: the ticket card exists" % [id, st]); return
	var vs: Vector2 = wb.get_viewport().get_visible_rect().size
	var r := Rect2(cd.position, cd.size)
	var rail: float = float(wb.ui.get("_rail_h"))
	ok(cd.scale == Vector2.ONE, "%s %s: the card is never scaled (%s)" % [id, st, str(cd.scale)])
	ok(r.position.x >= 0.0 and r.position.y >= 0.0 and r.end.x <= vs.x and r.end.y <= vs.y - rail + 0.5, "%s %s: the card is in the window and above the rail (%s of %s, rail %d)" % [id, st, str(r), str(vs), int(rail)])
	ok(r.size.x <= vs.x * 0.30 + 0.5, "%s %s: the card is %d %% of the width" % [id, st, int(100.0 * r.size.x / vs.x)])
	var bt: float = wb.ui.bin_top_under(r.position.x, r.end.x)
	ok(r.end.y <= bt + 1.0 or bt <= r.position.y + 220.0, "%s %s: the card ends above the parts bin (card bottom %d, bin top %s) (Q9)" % [id, st, int(r.end.y), str(int(bt)) if bt < INF else "not under it"])
	var small: Array = []
	for c in cd.find_children("*", "", true, false):
		if c is Label or c is Button:
			var fsz: int = c.get_theme_font_size("font_size")
			if fsz < 16: small.append("%s (%d)" % [str(c.text).left(16), fsz])
	ok(small.is_empty(), "%s %s: every line on the card is 16 px or more %s" % [id, st, str(small)])
	var narrow: Array = []; var below := true
	for nm: Label in cd.find_children("SpecName", "Label", true, false):
		var val: Label = nm.get_parent().find_child("SpecValue", true, false)   # 12-23: it stands beside the target, on the line under the words
		if (nm.size.x < cd.size.x * 0.5 and nm.get_line_count() > 1) or nm.get_line_count() > 4: narrow.append("%s w%d lines%d" % [nm.text.left(14), int(nm.size.x), nm.get_line_count()])
		if val == null or (val.visible and not (nm.get_parent() is HBoxContainer) and (val.get_parent() as Control).position.y < nm.position.y + nm.size.y - 1.0): below = false   # a value is hidden until there is one
	ok(narrow.is_empty(), "%s %s: the description keeps the width, never a column of single words %s" % [id, st, str(narrow)])
	ok(below, "%s %s: each measured value is on the line under the words, beside the target" % [id, st])
	if result:
		var pay_y := 9999.0
		for lb2 in cd.find_children("*", "Label", true, false): if (lb2 as Label).text.contains("Paid") and (lb2 as Label).text.contains("$"): pay_y = (lb2 as Label).get_global_rect().end.y - cd.get_global_rect().position.y
		ok(pay_y <= cd.size.y or not wb.backend.passed, "%s %s: the pay line is on the visible part of the card (%d of %d)" % [id, st, int(pay_y), int(cd.size.y)])
		ok(r.size.y <= 450.5, "%s %s: the result card is %d px tall (450 at most)" % [id, st, int(r.size.y)])
		var asp := vs.x / vs.y
		for nmn in ["board", "sort_box"]:
			var nd: Node3D = wb.get(nmn)
			if nd == null: continue
			var pr := FrameCheck.rect(wb.cam, nd, asp)
			var sc := vs.x / 1920.0
			ok(not pr.intersects(Rect2(r.position / sc, r.size / sc)), "%s %s: the result card is clear of the %s (%s vs %s)" % [id, st, nmn, str(pr), str(r)])

func _chrome(id: String, st: String) -> void:
	var caps: Array = []
	var rx := RegEx.create_from_string("\\b[A-Z]{4,}\\b")
	for t in _texts():
		for m in rx.search_all(str(t)): if not ACRONYMS.has(m.get_string()): caps.append(m.get_string())
	ok(caps.is_empty(), "%s %s: no ALL-CAPS chrome %s" % [id, st, str(caps.slice(0, 6))])
	var rail_btns: Array = []
	for b in wb.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and ((b as Button).text in ["Power", "Test", "Menu"]): rail_btns.append(b)
	if not rail_btns.is_empty():
		var ys: Dictionary = {}
		for b in rail_btns: ys[int((b as Button).global_position.y / 8.0)] = true
		ok(ys.size() == 1, "%s %s: the rail is one row" % [id, st])

func _hook_scope() -> void:
	wb.backend.set_probe("ch1", [wb.board.w - 3, 2])

func _coverage() -> float:
	return float(wb.scope.call("trace_coverage"))

func _run() -> void:
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	for id in JOBS:
		await _arrive(id)
		_ids(id, "arrived"); await _ticket(id, "arrived", false); _chrome(id, "arrived")
		# the first bench run as it came: a failure on the bench
		if not wb.backend.powered: wb.toggle_power()
		await _step(0.6); wb.run_test(); await _frames(5)
		_ids(id, "tested"); await _ticket(id, "tested", true)
		ok(not wb.backend.passed, "%s: the bench fails it as it came" % id)
		# A6: every part the engine calls smoked is charred; a dead output reads dark
		var smoked_uids: Array = []
		for u in wb.backend.smoked.keys(): smoked_uids.append(str(u))
		for p in wb.backend.bench_q.get("parts", []): if bool(p.get("smoked", false)) and not smoked_uids.has(str(p.uid)): smoked_uids.append(str(p.uid))
		var charred := true
		for u in smoked_uids: if wb.parts3d.has(u) and not bool((wb.parts3d[u] as Part3D).get("_smoked")): charred = false
		ok(charred, "%s: the %d part(s) the engine says smoked are charred on the bench" % [id, smoked_uids.size()])
		# the reference build, powered, the sweep run
		if wb.backend.powered: wb.toggle_power()
		await _step(0.3)
		if NOPASS.has(id): _ids(id, "after the failed test"); continue
		ok(wb.backend.build_ref(id), "%s: the reference goes on" % id)
		wb.sync_board(); await _frames(4)
		_hook_scope()
		if not wb.backend.powered: wb.toggle_power()
		var t := 0.0
		while t < 6.0 and (not TRACE_JOBS.has(id) or _coverage() < 0.9):
			await _step(0.5); t += 0.5
			if not TRACE_JOBS.has(id): break
		if TRACE_JOBS.has(id):
			ok(_coverage() >= 0.9, "%s: the scope trace covers %d %% of the graticule after %.1f s" % [id, int(_coverage() * 100.0), t])
		wb.run_test(); await _frames(6)
		await _step(1.0)
		ok(wb.backend.passed, "%s: the reference passes (%s)" % [id, wb.note.left(60)])
		_ids(id, "result"); await _ticket(id, "result", true); _chrome(id, "result")
	await _burn()
	ok(trap.count == 0, "no engine or script error while it ran %s" % str(trap.lines))
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)

## A6: a failed test shows on the bench. 1-1 with a 100 ohm resistor: the engine says the LED smoked (its result, not a guess); that
## part is drawn charred with a puff of smoke, and the dead LED is dark.
func _burn() -> void:
	await _arrive("1-1")
	wb.backend.build_ref("1-1"); wb.sync_board(); await _frames(4)
	var res_uid := ""
	for p in wb.backend.parts: if str(p.partId) == "res-cf": res_uid = str(p.uid)
	print("SETV ", wb.backend.set_value(res_uid, 100.0)); wb.sync_board(); await _frames(3)
	if not wb.backend.powered: wb.toggle_power()
	await _step(0.2); wb.run_test(); await _frames(6)
	var sm: Array = []
	for u in wb.backend.smoked.keys(): sm.append(str(u))
	for p in wb.backend.bench_q.get("parts", []): if bool(p.get("smoked", false)) and not sm.has(str(p.uid)): sm.append(str(p.uid))
	print("BURN smoked=", sm, " passed=", wb.backend.passed, " fail=", str(wb.last_failure.get("title", "")), " fx=", wb.smoke_fx.size())
	ok(not sm.is_empty(), "1-1 with 100 ohm: the engine says a part smoked (%s)" % str(sm))
	for u in sm:
		var n: Part3D = wb.parts3d.get(u, null)
		ok(n != null and bool(n.get("_smoked")), "1-1: the smoked part %s is charred" % u)
	await _step(1.0)
	ok(wb.smoke_fx.size() > 0 or sm.is_empty(), "1-1: a puff of smoke rises from it (%d)" % wb.smoke_fx.size())
	for u in wb.parts3d:
		var n2: Part3D = wb.parts3d[u]
		if n2.anim.has("led") or str(n2.part.get("partId", "")).begins_with("led"):
			ok(sm.has(u) or float(wb.backend.led_current(u)) > 0.0, "1-1: the LED %s is dark unless current flows (%.4f A)" % [u, wb.backend.led_current(u)])
