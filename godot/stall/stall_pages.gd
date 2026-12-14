class_name StallPages
extends Control
## Paper overlays on top of the bench (the bench stays visible behind a scrim; nothing is a grey modal):
##   title     the neon CIRCUITS sign at dusk and hanging painted signs: Continue / New / Settings / Cute mode
##   map       the chapter as an open notebook page with the tickets pinned as paper chits
##   notebook  Wren's notebook: the coach steps for this ticket (left) and the Codex (right)
##   settings  a pinned card with chalk toggles
## It emits `act(id, arg)`; StallScene decides what happens.

const S = preload("res://stall/stall_style.gd")
signal act(id: String, arg: String)

var mode := ""
var t := 0.0
var open_t := 0.0
var cute := true
var reduced := false
var sound := true
var volume := 0.8
var has_save := false
var done: Dictionary = {}                 ## ticket id -> true
var wallet := 0
var wallet_text := ""                     ## the engine's formatted wallet ("$4.50"); empty = "%d coins"
var pred_fields: Array = []               ## exam slip: [{id, name, unit, text, done}]
var pred_focus := 0
var pred_sel := true                       ## the focused field's text is all selected: the next key replaces it (a fresh focus, a click, Tab)
var star_rule := ""                        ## the exam's grading rule, printed on the slip before lock-in
var debrief: Dictionary = {}              ## the exam debrief after the bench (the engine's: predictions vs measured, the KCL working, charging / discharging, stars)
var tickets: Array = []                   ## [{id,title,customer,spec,price,open,done}]
var map_chapter := 1                      ## which chapter's page the map shows
var map_title := ""                       ## the engine's chapter title and blurb
var map_blurb := ""
var chapter_open: Array = [true, false, false, false, false]
var map_stars := 0                        ## stars earned on this chapter's page and the most it holds (engine chapterMap)
var map_stars_total := 0
var card_rects: Array = []                ## the map's ticket-card text as drawn: [{id, rect (page space, rotation ignored), size}] (layout_flow checks 16 px and no overlap)
var record_cards := false
var map_left_free := Rect2()               ## the part of the map's left page that holds the large sketch (between Wren's note and the star key)
var safety: Dictionary = {}                ## the mains safety card (engine ticketCard().mains): title, Wren's lines, button, firstView
var safety_t := 0.0                        ## seconds the card has been open (the first view cannot be dismissed before it has been on the desk long enough to read)   ## per chapter: has a ticket that is not locked
var pred_head := ""                        ## the slip's title line ("2-4 Exam: ... · predict first" or "Cable Fault · the crew's slip")
var coach_ticket: Dictionary = {}
var coach_steps: Array = []
var coach_cur := 0
var coach_done: Array = []                ## bool per step (for the ticks)
var coach_opt: Array = []                 ## true for an optional step (never counted against the checklist)
var coach_vis: Array = []                 ## false for conditional steps that do not apply now (e.g. the smoke note)
var tab := "coach"
var codex_i := 0
var mouse := Vector2.ZERO
var _buttons: Array = []
var _book := Rect2()                       ## the open notebook's page: clicks inside it stay inside
var _intro := 0.0
var _prev_mode := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); set_process(true)

func show_page(m: String) -> void:
	if m != mode: open_t = 0.0
	if m == "title" and mode != "title": _intro = 0.0
	if m == "safety" and mode != "safety": safety_t = 0.0
	mode = m; mouse_filter = Control.MOUSE_FILTER_STOP if m != "" else Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _process(dt: float) -> void:
	t += dt; _intro += dt; open_t = minf(1.0, open_t + dt * 4.0)
	if mode == "safety": safety_t += dt
	if mode != "": queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if mode == "": return
	if e is InputEventMouseMotion: mouse = e.position
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for b in _buttons:
			if (b.rect as Rect2).has_point(e.position): act.emit(b.id, b.get("arg", "")); accept_event(); return
		if mode == "safety": accept_event(); return   # the safety card is not closed by clicking around it, nor by Esc: only its own button
		if mode == "notebook" and _book.has_point(e.position): accept_event(); return   # reading, not closing: only the X, Esc, a click outside the book or the footer buttons close it
		if mode == "notebook" or mode == "settings": act.emit("close", "")
		accept_event()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and mode != "title" and mode != "safety": act.emit("close", ""); accept_event()
	elif e is InputEventMouseButton and e.pressed and mode == "notebook" and (e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP):
		codex_i = clampi(codex_i + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, CoachData.CODEX.size() - 1); accept_event()

func _hov(r: Rect2) -> bool: return r.has_point(mouse)

func _btn(r: Rect2, id: String, arg := "") -> bool:
	_buttons.append({"rect": r, "id": id, "arg": arg}); return _hov(r)

func _draw() -> void:
	if mode == "": return
	_buttons.clear()
	var a := ease(open_t, 0.4)
	match mode:
		"title": _title()
		"map": _map(a)
		"notebook": _notebook(a)
		"settings": _settings(a)
		"predict": _predict(a)
		"debrief": _debrief(a)
		"safety": _safety(a)

## ------------------------------------------------------------------------------------------------------------------ title

func _title() -> void:
	var w := size.x; var h := size.y
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.02, 0.06, 0.2), true)
	S.vgrad(self, Rect2(0, h * 0.28, w, h * 0.72), Color(0.02, 0.01, 0.04, 0.0), Color(0.02, 0.01, 0.04, 0.62), 12)
	S.vgrad(self, Rect2(0, 0, w, h * 0.45), Color(0, 0, 0, 0.0), Color(0.05, 0.02, 0.1, 0.0), 2)
	# the neon sign, hung in front of the window: tubes in a frame, letters light up one by one, one flickers
	var cx := w * 0.5; var cy := h * 0.19
	var f := S.hand(); var fs := int(h * 0.19)
	var word := "CIRCUITS"; var cols := [S.PHOS, S.CYAN, S.MAGENTA, S.AMBER]
	while fs > 40 and S.tw(f, word, fs) > w * 0.5: fs -= 4   # eight letters: the sign is sized to fit the window, never wider than half of it
	var total := S.tw(f, word, fs); var x := cx - total * 0.5
	var board := Rect2(x - 70, cy - fs * 0.88, total + 140, fs * 1.38)
	draw_line(Vector2(board.position.x + 40, board.position.y), Vector2(board.position.x + 40, 0), Color(0.05, 0.05, 0.08), 4.0)
	draw_line(Vector2(board.end.x - 40, board.position.y), Vector2(board.end.x - 40, 0), Color(0.05, 0.05, 0.08), 4.0)
	S.shadow(self, board, 18, Vector2(0, 14), 0.5)
	S.rr(self, board, 16, Color(0.03, 0.03, 0.06, 0.96)); S.rr_line(self, board, 16, Color(0.28, 0.3, 0.4), 3.0)
	S.rr_line(self, board.grow(-12), 10, Color(S.CYAN, 0.28), 2.0)
	var lx := x
	for i in word.length():
		var ch := word[i]; var cw := S.tw(f, ch, fs)
		var on_t := 0.5 + float(i) * 0.4
		var k := 0.0
		if _intro > on_t:
			var since := _intro - on_t
			k = 1.0 if since > 0.9 else (0.25 + 0.75 * float(int(since * 22.0) % 2))
			if since > 0.9 and i == 5 and fposmod(t, 6.5) > 6.0: k = 0.3 + 0.7 * float(int(t * 26.0) % 2)   # the U stutters now and then
			k *= 0.95 + 0.05 * sin(t * 46.0 + i)
		else: k = 0.06
		var col: Color = cols[i % cols.size()]
		S.glow(self, Vector2(lx + cw * 0.5, cy - fs * 0.22), fs * 0.95, Color(col, 0.28 * k))
		for p in 3:
			draw_string_outline(f, Vector2(lx, cy + fs * 0.18), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, [14, 8, 4][p], Color(col, [0.12, 0.25, 0.55][p] * k))
		draw_string(f, Vector2(lx, cy + fs * 0.18), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(col.lerp(Color.WHITE, 0.8), k))
		lx += cw
	# two lines under the sign: the stall's name, then the tagline with real air between them (the lines are sized from the font, not from guessed pixels)
	var l1 := "Stall 14  ·  Lantern Lane"; var l2 := "Every resistor is a promise about heat."
	var y1 := board.end.y + 20.0 + f.get_ascent(32)
	var y2 := y1 + f.get_descent(32) + 14.0 + f.get_ascent(22)
	var plate := Rect2(cx - S.tw(f, l1, 32) * 0.5 - 26.0, board.end.y + 10.0, S.tw(f, l1, 32) + 52.0, y2 + f.get_descent(22) + 14.0 - board.end.y - 10.0)
	S.rr(self, plate, 14, Color(0.03, 0.02, 0.05, 0.62))   # a dark plate so the two lines read over the perfboard
	S.text(self, f, l1, Vector2(cx - S.tw(f, l1, 32) * 0.5, y1), 32, Color(1, 0.9, 0.7, 0.9))
	S.text(self, f, l2, Vector2(cx - S.tw(f, l2, 22) * 0.5, y2), 22, Color(1, 0.9, 0.7, 0.6))
	# hanging painted signs
	var items: Array = []
	if has_save: items.append(["continue", "Continue", Color("#2f6b45")])
	items.append(["new", "New game", Color("#a24a2a")])
	items.append(["settings", "Settings", Color("#35597a")])
	items.append(["cute", "Cute mode:  %s" % ("on" if cute else "off"), Color("#8a4a78")])
	if get_tree() and get_tree().root.get_child_count() > 0 and get_tree().root.get_child(get_tree().root.get_child_count() - 1).has_method("set_look"):
		items.append(["workbench", "New look: 3D bench", Color("#6a5a2a")])   # the look switch back to the LOOK2 workbench (chapter 1)
	var sw := 420.0; var sh := 72.0 if items.size() <= 4 else 60.0; var gap := 34.0 if items.size() <= 4 else 20.0
	var y0 := h * 0.5
	for i in items.size():
		var it: Array = items[i]
		var sway := sin(t * 1.1 + float(i) * 1.7) * 0.012
		var r := Rect2(cx - sw * 0.5, y0 + float(i) * (sh + gap), sw, sh)
		var hv := _btn(r.grow(8), it[0])
		var c := r.get_center()
		draw_set_transform(Vector2(c.x, r.position.y - 40), sway, Vector2.ONE)
		var q := Rect2(Vector2(-sw * 0.5, 40), r.size)
		draw_line(Vector2(-sw * 0.4, 0), Vector2(-sw * 0.38, 44), Color("#c9b78a"), 3.0); draw_line(Vector2(sw * 0.4, 0), Vector2(sw * 0.38, 44), Color("#c9b78a"), 3.0)
		S.shadow(self, q, 8, Vector2(6, 10), 0.5)
		S.rr(self, q, 10, Color("#3b2a20").lerp(it[2], 0.25)); S.rr(self, q.grow(-4), 8, (it[2] as Color).darkened(0.2).lerp(Color("#3b2a20"), 0.25 if not hv else 0.0))
		for g in 6: draw_line(q.position + Vector2(10, 12 + g * 10), q.position + Vector2(q.size.x - 10, 12 + g * 10 + sin(float(g)) * 2.0), Color(0, 0, 0, 0.12), 1.5)
		S.text(self, f, it[1], q.position + Vector2(q.size.x * 0.5 - S.tw(f, it[1], 36) * 0.5, 50), 36, Color("#f6ecd0") if not hv else Color("#fff2b8"))
		S.pin(self, q.position + Vector2(18, 16), Color("#cfa13a")); S.pin(self, q.position + Vector2(q.size.x - 18, 16), Color("#cfa13a"))
		if hv: S.rr_line(self, q.grow(4), 12, Color("#ffd98a", 0.85), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var ver := "v%s" % str(ProjectSettings.get_setting("application/config/version", "0.2.0"))   # the version, from the project (one place)
	S.text(self, f, ver, Vector2(w - 24.0 - S.tw(f, ver, 20), h - 24), 20, Color(1, 0.9, 0.7, 0.55))
	if cute:   # Rezzy peeks in from the corner so Cute mode says "yes" on the title too
		S.text(self, f, "~ Rezzy is on shift ~", Vector2(24, h - 24), 20, Color(1, 0.9, 0.7, 0.55))

## ------------------------------------------------------------------------------------------------------------------ chapter map

func _open_book(r: Rect2, a: float) -> void:
	if r.size.x < 200.0 or r.size.y < 200.0: return   # the window is mid-resize (the page has no room yet): nothing to draw this frame
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.03, 0.02, 0.03, 0.55 * a), true)
	S.shadow(self, r, 14, Vector2(10, 18), 0.6 * a)
	S.rr(self, r.grow(12), 16, Color("#26453c")); S.rr(self, r.grow(8), 14, Color("#2f5a4d"))
	var half := r.size.x * 0.5
	S.paper(self, Rect2(r.position, Vector2(half - 2, r.size.y)), 0.0, S.PAPER, true)
	S.paper(self, Rect2(r.position + Vector2(half + 2, 0), Vector2(half - 2, r.size.y)), 0.0, S.PAPER, true)
	S.vgrad(self, Rect2(r.position.x + half - 36, r.position.y, 36, r.size.y), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), 1)
	for i in 14:   # the gutter shades toward the spine
		var k := float(i) / 14.0
		draw_rect(Rect2(r.position.x + half - 2 - 40 * (1 - k), r.position.y, 40.0 / 14.0 + 1, r.size.y), Color(0, 0, 0, 0.05 * k), true)
		draw_rect(Rect2(r.position.x + half + 2 + 40 * (1 - k) - 3, r.position.y, 40.0 / 14.0 + 1, r.size.y), Color(0, 0, 0, 0.05 * k), true)
	for i in 12:   # spiral rings
		var y := r.position.y + 40.0 + float(i) * (r.size.y - 80.0) / 11.0
		S.rr(self, Rect2(r.position.x + half - 14, y - 6, 28, 12), 6, Color("#9a9fa6")); draw_circle(Vector2(r.position.x + half - 8, y), 3, Color("#2a2d33")); draw_circle(Vector2(r.position.x + half + 8, y), 3, Color("#2a2d33"))

func _map(a: float) -> void:
	var w := size.x; var h := size.y
	var r := Rect2(w * 0.5 - 880, h * 0.5 - 450 + (1.0 - a) * 30, 1760, 900)
	r = r.intersection(Rect2(20, 20, w - 40, h - 40))
	_open_book(r, a)
	var half := r.size.x * 0.5; var f := S.hand()
	var lp := r.position + Vector2(56, 70)
	var ttl := map_title if map_title != "" else "First Light"
	S.text(self, f, "Chapter %d" % map_chapter, lp, 28, S.INK_RED)
	S.text(self, f, ttl, lp + Vector2(0, 64), 64 if S.tw(f, ttl, 64) < half - 130.0 else 48, S.INK)
	var note := "Wren left me the stall, a scope, a shoebox and this notebook. Customers come to the counter with something dead. Fix it, don't burn it.\n\nPin a ticket, build, power on, and watch the band."
	if map_chapter == 2: note = map_blurb + "\n\nA voltage divider is only as good as what hangs on it. A bridge asks nothing of the cable but a balance. Measure first, then build."
	elif map_chapter == 3: note = map_blurb + "\n\nNothing here settles at once. A capacitor fills at a pace set by R times C, and a coil rises at L over R: watch the curve form, and keep it inside the amber tube."
	elif map_chapter == 4: note = map_blurb + "\n\nThe rain is loud on the awnings tonight. Volts you can feel are volts you respect: on the mains tickets the bench is simulated and the dangerous side is fenced off in red."
	elif map_chapter == 5: note = map_blurb + "\n\nA transistor is a valve with a tiny handle: shove it hard and it is a switch, ease it and it is an amplifier."
	S.text(self, f, note, lp + Vector2(0, 124), 24, Color(S.INK, 0.85), HORIZONTAL_ALIGNMENT_LEFT, half - 130)
	# the chapter's idea, sketched large in the free part of the left page, between the note and the star key
	var note_end := lp.y + 124.0 + S.wrapped_h(f, note, 24, half - 130.0)
	var sk_top := note_end + 16.0; var sk_bot := r.end.y - 232.0
	map_left_free = Rect2(r.position.x + 56.0, sk_top, half - 130.0, sk_bot - sk_top)
	var kk := clampf((sk_bot - sk_top) / 190.0, 0.8, 1.9)
	var dc := Vector2(r.position.x + half * 0.5 + 10.0, (sk_top + sk_bot) * 0.5)
	draw_set_transform(dc, 0.0, Vector2(kk, kk))
	if map_chapter == 2: _doodle_divider(Vector2.ZERO)
	elif map_chapter == 3: _doodle_rc(Vector2.ZERO)
	elif map_chapter == 4: _doodle_rectifier(Vector2.ZERO)
	elif map_chapter == 5: _doodle_switch(Vector2.ZERO)
	else: _doodle_led(Vector2(0, -20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	S.text(self, f, "stars earned:  %d of %d" % [map_stars, map_stars_total], r.position + Vector2(56, r.size.y - 112), 26, S.INK_RED)
	S.text(self, f, ("in the tin:  %s" % wallet_text) if wallet_text != "" else ("coins in the tin:  %d" % wallet), r.position + Vector2(56, r.size.y - 60), 28, S.INK)
	# the chits, pinned on the right page
	var rp := Rect2(r.position.x + half + 30, r.position.y + 40, half - 60, r.size.y - 80)
	S.text(self, f, "tickets on the spike", rp.position + Vector2(10, 30), 26, Color(S.INK, 0.7))
	var cw := rp.size.x * 0.46; var ch := 232.0
	card_rects.clear()
	for i in tickets.size():
		var tk: Dictionary = tickets[i]
		var col := i % 2; var row := i / 2
		var pos := rp.position + Vector2(10 + col * (cw + 22) + (i % 3) * 5, 56 + row * (ch + 30) + (col * 14))
		var cr := Rect2(pos, Vector2(cw, ch))
		var open: bool = tk.open
		var hv := _btn(cr, "ticket", str(tk.id)) if open else false
		var lift := -6.0 if hv else 0.0
		var rot: float = [-2.4, 1.8, -1.2, 2.6, -2.0][i % 5]
		var tint := Color("#fff5d6") if open else Color("#d9d2bd")
		S.paper(self, Rect2(cr.position + Vector2(0, lift), cr.size), rot, tint)
		draw_set_transform(cr.get_center() + Vector2(0, lift), deg_to_rad(rot), Vector2.ONE)
		var q := Rect2(-cr.size * 0.5, cr.size)
		if record_cards: card_rects.append({"id": str(tk.id), "card": q})
		S.pin(self, q.position + Vector2(q.size.x * 0.5, 12), Color("#d23a2e") if open else Color("#7a7f86"))
		var cid := str(tk.id)
		_ct(cid, f, "%s%s" % [str(tk.id), "  EB" if bool(tk.get("eb", false)) else ""], q.position + Vector2(14, 44.0 if S.handheld else 48.0), 18, S.INK_RED)
		var tsz := 32   # a long title shrinks to fit the chit instead of running into the corner tags
		var tw_max: float = q.size.x - 28.0 - (140.0 if tk.done else 0.0)   # a FIXED stamp sits at the right: the title stops before it
		while tsz > 18 and S.tw(f, str(tk.title), tsz) > tw_max: tsz -= 2
		_ct(cid, f, str(tk.title), q.position + Vector2(14, 86.0 if S.handheld else 84.0), tsz, S.INK if open else Color(S.INK, 0.5))
		_ct(cid, f, "for %s" % str(tk.customer), q.position + Vector2(14, 122.0 if S.handheld else 112.0), 20, Color(S.INK, 0.8 if open else 0.4))
		if not S.handheld: _ct(cid, f, str(tk.spec), q.position + Vector2(14, 134), 16, Color(S.INK, 0.9 if open else 0.4), q.size.x - 26)   # (handheld: the spec is on the ticket chit; here the text is big instead)
		var pay := str(tk.get("pay_text", ""))
		var hb := 34.0   # the 'best cost' / replay line sits this far above the fee line
		if open and pay != "": _ct(cid, f, pay.replace(" per new star", " a star") if S.handheld else pay, q.position + Vector2(14, q.size.y - 10), 16, Color(S.INK, 0.6))
		var fee: String = str(tk.get("price_text", "")) if str(tk.get("price_text", "")) != "" else "%d coins" % int(tk.price)
		if not tk.done: _ct(cid, f, fee, q.position + Vector2(q.size.x - 20 - S.tw(f, fee, 17), 48), 17, Color(S.INK, 0.7))   # (a fixed chit's fee is on its 'fee + per new star' line; the stamp sits here)
		if int(tk.get("stars", 0)) > 0 or tk.done:
			var smax := int(tk.get("stars_max", 2)); var got := int(tk.get("stars", 0))
			_ct(cid, f, "*".repeat(got) + ".".repeat(maxi(0, smax - got)), q.position + Vector2(118, 52), 30, S.INK_RED)
		if tk.done and hv: _ct(cid, f, "tap to replay" if S.handheld else "tap to replay: better stars, lower cost", q.position + Vector2(14, q.size.y - 10 - hb), 16, S.INK_RED)
		elif tk.done and str(tk.get("best_text", "")) != "": _ct(cid, f, str(tk.best_text), q.position + Vector2(14, q.size.y - 10 - hb), 16, Color(S.INK, 0.7))
		if tk.done:
			draw_set_transform(cr.get_center() + (Vector2(cr.size.x * 0.28, -cr.size.y * 0.17) if not S.handheld else Vector2(cr.size.x * 0.24, cr.size.y * 0.0)), deg_to_rad(-12), Vector2.ONE)
			S.rr_line(self, Rect2(-52, -20, 104, 40), 6, Color(0.1, 0.55, 0.2, 0.9), 3.5); S.text(self, f, "FIXED", Vector2(-36, 10), 26, Color(0.1, 0.55, 0.2, 0.9))
		elif not open:
			_ct(cid, f, "locked", q.position + Vector2(q.size.x - 20 - S.tw(f, "locked", 18), q.size.y - 10), 18, Color(S.INK, 0.5))   # bottom right: nothing else lives there on a locked chit
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if hv: S.rr_line(self, Rect2(cr.position + Vector2(-3, lift - 3), cr.size + Vector2(6, 6)), 4, Color("#ffd98a", 0.85), 3.0)
	# what the stars on a chit mean
	var lx0 := r.position.x + 70.0; var ly0 := r.end.y - 222.0   # the star key sits on the left page, above the star total and the tin
	S.text(self, f, "stars on a chit", Vector2(lx0, ly0), 20, S.INK_RED)
	S.text(self, f, "*  met the spec", Vector2(lx0, ly0 + 28), 20, Color(S.INK, 0.8))
	S.text(self, f, "**  and under the cost par", Vector2(lx0, ly0 + 54), 20, Color(S.INK, 0.8))
	S.text(self, f, "***  an exam: every prediction within 1 %", Vector2(lx0, ly0 + 80), 20, Color(S.INK, 0.8))
	for ci in 5:   # the chapters: tabs on the page's right edge (a page nobody has opened yet is dim)
		var tr := Rect2(r.end.x - 22, r.position.y + 60 + ci * 66, 44, 56)
		var chv := _btn(tr, "chapter", str(ci + 1))
		var curc := ci + 1 == map_chapter; var openc: bool = ci < chapter_open.size() and bool(chapter_open[ci])
		S.rr(self, tr, 8, [Color("#d9663f"), Color("#4a7fb5"), Color("#6aa05a"), Color("#8c6ab5"), Color("#c9a02f")][ci].lightened(0.15 if chv or curc else -0.12).darkened(0.0 if openc else 0.35))
		S.text(self, f, str(ci + 1), tr.position + Vector2(24, 36), 26, Color("#fff8e0", 1.0 if openc else 0.55))
	# back to the title
	var br := Rect2(r.end.x - 230, r.end.y - 62, 190, 44)
	var bh := _btn(br, "goto:title")
	S.text(self, f, "<  back to the sign", br.position + Vector2(0, 30), 22, S.INK if bh else Color(S.INK, 0.6))

## One line (or a wrapped block, when `w` > 0) of a map ticket card: drawn like S.text, and recorded in card coordinates for the layout audit.
func _ct(id: String, f: Font, txt: String, pos: Vector2, size: int, col: Color, w := -1.0) -> void:
	S.text(self, f, txt, pos, size, col, HORIZONTAL_ALIGNMENT_LEFT, w)
	if record_cards:
		var sz := maxi(size, S.min_font)
		var width := w if w > 0.0 else S.tw(f, txt, size)
		var hh := (S.wrapped_h(f, txt, size, w) - 0.25 * float(sz)) if w > 0.0 else 0.98 * float(sz)   # the ink box: 0.78 em above the baseline, 0.2 below
		card_rects.append({"id": id, "rect": Rect2(pos.x, pos.y - 0.78 * float(sz), minf(width, w) if w > 0.0 else width, hh), "size": sz, "text": txt})

## Chapter 1's doodle: an LED with rays. Chapter 2's: a divider with its load, and a bridge.
func _doodle_led(dc: Vector2) -> void:
	draw_arc(dc, 40, PI, TAU, 16, Color(S.INK, 0.8), 3.0); draw_line(dc + Vector2(-40, 0), dc + Vector2(40, 0), Color(S.INK, 0.8), 3.0)
	draw_line(dc + Vector2(-14, 0), dc + Vector2(-14, 56), Color(S.INK, 0.8), 3.0); draw_line(dc + Vector2(14, 0), dc + Vector2(14, 44), Color(S.INK, 0.8), 3.0)
	for i in 5: var ang := PI * (1.15 + 0.175 * i); draw_line(dc + Vector2(cos(ang), sin(ang)) * 56, dc + Vector2(cos(ang), sin(ang)) * 80, Color(S.AMBER.darkened(0.1)), 4.0)

## Chapter 3's doodle: a charging curve with its 63 % line and one time constant marked.
func _doodle_rc(dc: Vector2) -> void:
	var o := dc + Vector2(-90, 50); var ink := Color(S.INK, 0.8)
	draw_line(o, o + Vector2(0, -130), ink, 3.0); draw_line(o, o + Vector2(190, 0), ink, 3.0)
	var pts := PackedVector2Array()
	for i in 41: var x := float(i) / 40.0; pts.append(o + Vector2(x * 180.0, -118.0 * (1.0 - exp(-x * 4.0))))
	draw_polyline(pts, S.AMBER.darkened(0.1), 4.0, true)
	var y63 := o.y - 118.0 * 0.632; var x1 := o.x + 45.0
	draw_dashed_line(Vector2(o.x, y63), Vector2(x1, y63), ink, 2.0, 6.0); draw_dashed_line(Vector2(x1, y63), Vector2(x1, o.y), ink, 2.0, 6.0)
	S.text(self, S.hand(), "63 %", Vector2(o.x - 54, y63 + 8), 20, S.INK_RED); S.text(self, S.hand(), "RC", Vector2(x1 - 12, o.y + 24), 20, S.INK_RED)

## Chapter 4's doodle: a sine, a diode, and the smoothed hump the capacitor makes of it.
func _doodle_rectifier(dc: Vector2) -> void:
	var ink := Color(S.INK, 0.8); var o := dc + Vector2(-110, 30)
	var pts := PackedVector2Array()
	for i in 41: var x := float(i) / 40.0; pts.append(o + Vector2(x * 96.0, -34.0 * sin(x * TAU * 1.5)))
	draw_polyline(pts, ink, 3.0, true)
	var d := dc + Vector2(14, 30)
	draw_line(d + Vector2(-26, 0), d + Vector2(-12, 0), ink, 3.0); draw_colored_polygon(PackedVector2Array([d + Vector2(-12, -16), d + Vector2(-12, 16), d + Vector2(12, 0)]), Color(S.INK, 0.8)); draw_line(d + Vector2(12, -16), d + Vector2(12, 16), ink, 4.0); draw_line(d + Vector2(12, 0), d + Vector2(26, 0), ink, 3.0)
	var q := PackedVector2Array(); var base := dc + Vector2(60, 40)
	for i in 41: var x := float(i) / 40.0; var ph := fposmod(x * 3.0, 1.0); q.append(base + Vector2(x * 96.0, -44.0 + 14.0 * ph - (0.0 if ph < 0.35 else 0.0)))
	draw_polyline(q, S.AMBER.darkened(0.1), 4.0, true)
	S.text(self, S.hand(), "~", o + Vector2(36, 34), 26, S.INK_RED); S.text(self, S.hand(), "ripple", base + Vector2(10, 38), 20, S.INK_RED)

## Chapter 5's doodle: a transistor with a small base current steering a big collector current through a load.
func _doodle_switch(dc: Vector2) -> void:
	var ink := Color(S.INK, 0.8)
	var b := dc + Vector2(-20, 0)
	draw_line(b + Vector2(-70, 0), b, ink, 3.0); draw_line(b, b + Vector2(0, 0), ink, 3.0); draw_line(b + Vector2(0, -34), b + Vector2(0, 34), ink, 5.0)
	draw_line(b + Vector2(0, -16), b + Vector2(40, -50), ink, 3.0); draw_line(b + Vector2(0, 16), b + Vector2(40, 50), ink, 3.0)
	draw_colored_polygon(PackedVector2Array([b + Vector2(40, 50), b + Vector2(24, 46), b + Vector2(34, 34)]), ink)
	draw_line(b + Vector2(40, -50), b + Vector2(40, -86), ink, 3.0); ExamFigure._zig(self, b + Vector2(40, -86), b + Vector2(40, -140), 10.0, Color(S.INK_RED, 0.9), 3.0)
	draw_line(b + Vector2(40, 50), b + Vector2(40, 84), ink, 3.0); draw_line(b + Vector2(20, 84), b + Vector2(60, 84), ink, 3.0)
	S.text(self, S.hand(), "5 V pin", b + Vector2(-130, -10), 22, ink); S.text(self, S.hand(), "small", b + Vector2(-122, 18), 20, S.INK_RED)
	S.text(self, S.hand(), "big", b + Vector2(62, -108), 20, S.INK_RED); S.text(self, S.hand(), "fan", b + Vector2(62, -84), 22, ink)

func _doodle_divider(dc: Vector2) -> void:
	var ink := Color(S.INK, 0.8)
	var top := dc + Vector2(-60, -70); var mid := dc + Vector2(-60, 0); var bot := dc + Vector2(-60, 70)
	draw_line(top + Vector2(0, -16), top, ink, 3.0); ExamFigure._zig(self, top, mid, 10.0, ink, 3.0); ExamFigure._zig(self, mid, bot, 10.0, ink, 3.0)
	draw_line(bot, bot + Vector2(0, 14), ink, 3.0); draw_line(bot + Vector2(-16, 14), bot + Vector2(16, 14), ink, 3.0)
	draw_line(mid, mid + Vector2(70, 0), ink, 3.0); draw_circle(mid, 5, ink)
	ExamFigure._zig(self, mid + Vector2(70, 0), mid + Vector2(70, 70), 10.0, Color(S.INK_RED, 0.9), 3.0)   # the load, in red ink
	draw_line(mid + Vector2(70, 70), bot, ink, 3.0)
	S.text(self, S.hand(), "Vout", mid + Vector2(78, -12), 24, ink)
	var g := dc + Vector2(120, -20)   # a small galvanometer between two arms
	draw_circle(g, 24, Color(S.INK, 0.0)); draw_arc(g, 24, 0.0, TAU, 20, ink, 3.0); S.text(self, S.hand(), "G", g + Vector2(-8, 9), 26, ink)
	draw_line(g + Vector2(0, 24), g + Vector2(0, 60), ink, 3.0); draw_line(g + Vector2(0, -24), g + Vector2(0, -60), ink, 3.0)
	draw_line(g + Vector2(-60, -60), g + Vector2(60, -60), ink, 3.0); draw_line(g + Vector2(-60, 60), g + Vector2(60, 60), ink, 3.0)

## ------------------------------------------------------------------------------------------------------------------ Wren's notebook

func _notebook(a: float) -> void:
	var w := size.x; var h := size.y
	var r := Rect2(w * 0.5 - 740, h * 0.5 - 410 + (1.0 - a) * 30, 1480, 820)
	r = r.intersection(Rect2(20, 20, w - 40, h - 40))
	_book = r
	_open_book(r, a * 0.8)
	var xr := Rect2(r.end.x - 78, r.position.y + 10, 60, 60)   # a close button you can see (and hit with a thumb)
	var xh := _btn(xr, "close")
	S.rr(self, xr, 30, Color(S.INK_RED, 0.9 if xh else 0.7))
	draw_line(xr.get_center() + Vector2(-12, -12), xr.get_center() + Vector2(12, 12), Color("#fff8e0"), 5.0); draw_line(xr.get_center() + Vector2(-12, 12), xr.get_center() + Vector2(12, -12), Color("#fff8e0"), 5.0)
	var half := r.size.x * 0.5; var f := S.hand()
	# left page: this ticket's coach steps with ticks; the current one is circled
	var lp := r.position + Vector2(60, 66)
	var tk := coach_ticket
	S.text(self, f, "TICKET %s" % str(tk.get("id", "")), lp + Vector2(0, -6), 20, S.INK_RED)
	var head := "%s,  for %s" % [str(tk.get("title", "")), str(tk.get("customer", ""))]
	var hsz := 44   # a long title shrinks to the page instead of running over the spine
	while hsz > 24 and S.tw(f, head, hsz) > half - 120.0: hsz -= 2
	S.text(self, f, head, lp + Vector2(0, 40), hsz, S.INK)
	S.text(self, f, str(tk.get("brief", "")), lp + Vector2(0, 80), 22, Color(S.INK, 0.8), HORIZONTAL_ALIGNMENT_LEFT, half - 120)
	var y := lp.y + 80.0 + S.wrapped_h(f, str(tk.get("brief", "")), 22, half - 120.0) + 46.0   # the steps start under however long the brief is
	for i in coach_steps.size():
		var st: Dictionary = coach_steps[i]
		if st.get("target", "") == "none" or (i < coach_vis.size() and not coach_vis[i]): continue
		var opt: bool = i < coach_opt.size() and coach_opt[i]
		var txt := str(st.text); var fs := 22
		if opt and not (i < coach_done.size() and coach_done[i]): txt = "(optional) " + txt
		var hh := S.wrapped_h(f, txt, fs, half - 170) + 8.0
		if y + hh > r.end.y - 90: break
		var isd: bool = i < coach_done.size() and coach_done[i]
		var cur := i == coach_cur
		draw_rect(Rect2(lp.x - 8, y - 22, 5, hh), Color(S.AMBER, 0.0 if not cur else 0.9), true)
		var bx := Vector2(lp.x + 14, y - 6)
		if opt and not isd:   # an optional step is a dotted ring, not an empty box: leaving it blank is fine
			draw_arc(bx, 11.0, 0, TAU, 16, Color(S.INK, 0.5), 2.0)
		else:
			draw_rect(Rect2(bx - Vector2(12, 12), Vector2(24, 24)), Color(S.INK, 0.12), true); S.rr_line(self, Rect2(bx - Vector2(12, 12), Vector2(24, 24)), 3, Color(S.INK, 0.8), 2.0)
		if isd: draw_polyline(PackedVector2Array([bx + Vector2(-8, 0), bx + Vector2(-2, 8), bx + Vector2(12, -12)]), S.INK_RED, 4.0, true)
		S.text(self, f, txt, Vector2(lp.x + 46, y), fs, Color(S.INK, 1.0 if cur else (0.5 if isd else 0.78)), HORIZONTAL_ALIGNMENT_LEFT, half - 170)
		y += hh + 14.0
	# right page: Codex
	var rp := r.position + Vector2(half + 60, 66)
	S.text(self, f, "CODEX", rp + Vector2(0, -6), 20, S.INK_RED)
	var e: Dictionary = CoachData.CODEX[clampi(codex_i, 0, CoachData.CODEX.size() - 1)]
	S.text(self, f, str(e.title), rp + Vector2(0, 46), 38, S.INK, HORIZONTAL_ALIGNMENT_LEFT, half - 120)
	var eq := Rect2(rp + Vector2(0, 100), Vector2(half - 120, 66))
	S.rr(self, eq, 6, Color(S.INK, 0.07)); S.rr_line(self, eq, 6, Color(S.INK, 0.35), 2.0)
	S.text(self, S.mono(), str(e.eq), eq.position + Vector2(24, 44), 36, S.INK)
	S.text(self, f, str(e.body), rp + Vector2(0, 214), 24, Color(S.INK, 0.9), HORIZONTAL_ALIGNMENT_LEFT, half - 120)
	var n_tabs := CoachData.CODEX.size()
	var vis_tabs := mini(n_tabs, 26)   # a window of the index tabs that follows the open page (40 pages do not fit side by side), so every number stays readable
	var first_tab := clampi(codex_i - vis_tabs / 2, 0, n_tabs - vis_tabs)
	var tab_dy := minf(66.0, (r.size.y - 130.0) / float(maxi(vis_tabs, 1)))
	for k in vis_tabs:   # index tabs down the right edge
		var i := first_tab + k
		var tr := Rect2(r.end.x - 22, r.position.y + 60 + k * tab_dy, 44, minf(56.0, tab_dy - 2.0))
		var hv := _btn(tr, "codex", str(i))
		var cur2 := i == codex_i
		S.rr(self, tr, 8, [Color("#d9663f"), Color("#e0b43f"), Color("#4f9a6a"), Color("#4a7fb5"), Color("#9a5fb0")][i % 5].lightened(0.1 if hv or cur2 else -0.1))
		S.text(self, f, str(i + 1), tr.position + Vector2(24, tr.size.y * 0.5 + 8.0), 24 if tr.size.y > 40.0 else 20, Color("#fff8e0"))
	# footer buttons, handwritten
	var fy := r.end.y - 58.0
	var items := [["close", "back to the bench", 0.0], ["goto:map", "ticket pages", 0.0], ["goto:title", "title", 0.0], ["settings", "settings", 0.0]]
	var x := r.position.x + 60.0
	for it in items:
		var wd := S.tw(f, it[1], 24) + 36.0
		var br := Rect2(x, fy - 26, wd, 42)
		var hv := _btn(br, it[0])
		S.rr(self, br, 20, Color(S.INK, 0.14 if hv else 0.06)); S.rr_line(self, br, 20, Color(S.INK, 0.7 if hv else 0.35), 2.0)
		S.text(self, f, it[1], br.position + Vector2(18, 29), 24, S.INK)
		x += wd + 16.0

## ------------------------------------------------------------------------------------------------------------------ exam slip (predict before building)

func _predict(a: float) -> void:
	var w := size.x; var h := size.y; var f := S.hand()
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.01, 0.02, 0.45 * a), true)
	var fig: Dictionary = coach_ticket.get("figure", {}) if coach_ticket.get("figure", null) is Dictionary else {}
	var wide := not fig.is_empty()
	var sz := Vector2(1120, 1010 if S.handheld else 820) if wide else Vector2(720, 640 if S.handheld else 520)   # a handheld's 16 px text needs the height: four questions never overlap
	sz = Vector2(minf(sz.x, w - 24.0), minf(sz.y, h - 24.0))
	var r := Rect2(w * 0.5 - sz.x * 0.5, h * 0.5 - sz.y * 0.5 + (1.0 - a) * 24, sz.x, sz.y)
	S.paper(self, r, -0.8, S.PAPER)
	draw_set_transform(r.get_center(), deg_to_rad(-0.8), Vector2.ONE)
	var q := Rect2(-r.size * 0.5, r.size)
	S.pin(self, q.position + Vector2(q.size.x * 0.5, 16))
	var head := pred_head if pred_head != "" else "%s  \u00b7  predict first" % str(coach_ticket.get("title", "Exam"))
	S.text(self, f, head, q.position + Vector2(36, 70), 40 if S.tw(f, head, 40) < q.size.x - 72.0 else 30, S.INK)
	var col_w := (q.size.x * 0.46) if wide else (q.size.x - 72.0)
	# the problem, as printed on the exam card: its words, and (right) its figure
	S.text(self, f, str(coach_ticket.get("brief", "")), q.position + Vector2(36, 106), 19, Color(S.INK, 0.85), HORIZONTAL_ALIGNMENT_LEFT, col_w)
	if wide:
		var fr := Rect2(q.position.x + q.size.x * 0.52, q.position.y + 96, q.size.x * 0.44, q.size.y - (296.0 if S.handheld else 262.0))   # (a handheld's 16 px marking text needs one more line)
		S.rr_line(self, fr, 6, Color(S.INK, 0.35), 2.0)
		S.text(self, f, "Fig. 1", fr.position + Vector2(10, 22), 16, Color(S.INK, 0.6))
		var pot := str(fig.get("kind", "node")) == "pot"
		var caps := str(fig.get("kind", "node")) == "caps"
		var zen := str(fig.get("kind", "node")) == "zener"
		ExamFigure.draw(self, fr.grow(-10), fig, S.INK, ["Q, U", "V, energy lost"] if caps else (["gradient, EMF, r"] if pot else (["Iz", "RL(min)", "Pz"] if zen else (["IB", "IC", "VCE", "Av"] if str(fig.get("kind", "node")) == "amp" else ["V(%s)" % str(fig.get("node", "A")), "I(E2)"]))))
		S.text(self, f, "exact capacitors, ideal source" if caps else ("ideal driver cell, exact rheostat" if pot else ("textbook transistor, exact resistors" if str(fig.get("kind", "node")) == "amp" else "ideal sources, exact resistors")), Vector2(fr.position.x + 10, fr.end.y - 8), 14, Color(S.INK, 0.5))
		if star_rule != "": S.text(self, f, "Marking: " + star_rule, Vector2(fr.position.x, fr.end.y + 24), 15, Color(S.INK_RED, 0.9), HORIZONTAL_ALIGNMENT_LEFT, fr.size.x)
	var brief_h := S.wrapped_h(f, str(coach_ticket.get("brief", "")), 19, col_w)
	var y := maxf(q.position.y + (q.size.y * 0.5 - 40.0 if wide else 200.0), q.position.y + 106.0 + brief_h + 30.0)   # the first question starts under however long the problem is
	var need := 0.0
	for pf0 in pred_fields: need += S.wrapped_h(f, str(pf0.name), 19, col_w) + 78.0
	var gap_k := clampf((q.end.y - (44.0 if wide else 96.0) - y) / maxf(need, 1.0), 0.6, 1.0)   # a handheld's bigger text leaves less room: squeeze the rows a little so the buttons never sit on the last question
	if gap_k < 1.0: y = maxf(q.position.y + 106.0 + brief_h + 22.0, y - (1.0 - gap_k) * 60.0)
	for i in pred_fields.size():
		var pf: Dictionary = pred_fields[i]
		S.text(self, f, str(pf.name), Vector2(q.position.x + 36, y), 19, Color(S.INK, 0.85), HORIZONTAL_ALIGNMENT_LEFT, col_w)
		var lh := S.wrapped_h(f, str(pf.name), 19, col_w)
		var box := Rect2(q.position.x + 36, y + lh - 8, minf(320.0, col_w - 90.0), 50)
		var hv := _btn(Rect2(r.get_center() + box.position, box.size), "pred_focus", str(i))
		var cur := i == pred_focus
		S.rr(self, box, 8, Color(S.INK, 0.08)); S.rr_line(self, box, 8, Color(S.INK, 0.85 if cur else (0.5 if hv else 0.3)), 3.0 if cur else 2.0)
		var txt := str(pf.text)
		if cur and pred_sel and txt != "": S.rr(self, Rect2(box.position + Vector2(10, 8), Vector2(S.tw(S.mono(), txt, 30) + 8.0, 36)), 4, Color("#7aa7e8", 0.55))   # selected: typing replaces it
		S.text(self, S.mono(), txt, box.position + Vector2(14, 36), 30, S.INK)
		var sg := Rect2(box.end.x - 52, box.position.y + 5, 44, 40)   # an on-screen +/- key: a finger on a handheld has no minus key
		var sh := _btn(Rect2(r.get_center() + sg.position, sg.size), "pred_sign", str(i))
		S.rr(self, sg, 8, Color(S.INK, 0.3 if sh else 0.14)); S.text(self, f, "+/-", sg.position + Vector2(5, 30), 22, S.INK)
		if cur and not pred_sel and fmod(t, 1.0) < 0.6: draw_rect(Rect2(box.position.x + 16 + S.tw(S.mono(), txt, 30), box.position.y + 10, 3, 30), S.INK, true)
		S.text(self, f, str(pf.unit), box.position + Vector2(box.size.x + 12, 36), 28, S.INK)
		if pf.get("done", false): S.text(self, f, "recorded", box.position + Vector2(box.size.x + 52, 36), 18, S.INK_RED)
		y += maxf((lh + 78.0) * gap_k, lh + 64.0)   # squeezed, but never tighter than a label plus its box: the next label never prints over this field
	var bx0 := q.position.x + (q.size.x * 0.52 if wide else 36.0)   # a wide slip keeps its buttons under the figure, so the questions can use the whole left column
	var ok_r := Rect2(bx0, q.end.y - 78, 200, 50)
	var oh := _btn(Rect2(r.get_center() + ok_r.position, ok_r.size), "pred_submit")
	S.rr(self, ok_r, 25, S.INK if oh else Color(S.INK, 0.85)); S.text(self, f, "lock in", ok_r.position + Vector2(46, 36), 30, S.PAPER)
	var cl := Rect2(bx0 + 226.0, q.end.y - 78, 150, 50)
	var ch := _btn(Rect2(r.get_center() + cl.position, cl.size), "pred_close")
	S.rr_line(self, cl, 25, Color(S.INK, 0.7 if ch else 0.4), 2.0); S.text(self, f, "later", cl.position + Vector2(44, 36), 26, S.INK)
	var hint := "type digits (+/- flips the sign), Tab switches line, Enter locks in.  \"later\" keeps the slip on the bench."
	S.text(self, f, hint, Vector2(q.position.x + 36, q.end.y - 12), 14, Color(S.INK, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## ------------------------------------------------------------------------------------------------------------------ exam debrief (after the bench)

func _stars_text(n: int, mx := 3) -> String: return "*".repeat(n) + ".".repeat(maxi(0, mx - n))

func _debrief(a: float) -> void:
	var w := size.x; var h := size.y; var f := S.hand()
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.01, 0.02, 0.5 * a), true)
	var sz := Vector2(minf(1160.0, w - 24.0), minf(800.0 if not S.handheld else 1000.0, h - 24.0))   # (a handheld's 16 px text is bigger: the marked slip may grow)
	var r := Rect2(w * 0.5 - sz.x * 0.5, h * 0.5 - sz.y * 0.5 + (1.0 - a) * 24, sz.x, sz.y)
	S.paper(self, r, -0.6, S.PAPER)
	draw_set_transform(r.get_center(), deg_to_rad(-0.6), Vector2.ONE)
	var q := Rect2(-r.size * 0.5, r.size)
	S.pin(self, q.position + Vector2(q.size.x * 0.5, 16))
	var d := debrief
	S.text(self, f, "Marked  \u00b7  %s" % str(coach_ticket.get("title", "Exam")), q.position + Vector2(36, 66), 38, S.INK)
	var stars := int(coach_ticket.get("stars", 0))
	S.text(self, f, _stars_text(stars), Vector2(q.end.x - 36 - S.tw(f, "***", 44), q.position.y + 70), 44, S.INK_RED)
	var half := q.size.x * 0.5
	# left: predicted vs measured
	var lx := q.position.x + 36; var lw := half - 56.0; var y := q.position.y + 112.0
	S.text(self, f, "Your numbers against the bench", Vector2(lx, y), 24, S.INK_RED); y += 36.0
	for row in d.get("rows", []):
		var okr: bool = bool(row.get("ok", false))
		var col := Color("#1d7a3a") if okr else Color("#b3261e")
		S.text(self, f, str(row.name), Vector2(lx, y), 18, Color(S.INK, 0.8), HORIZONTAL_ALIGNMENT_LEFT, lw); y += S.wrapped_h(f, str(row.name), 18, lw) + 4.0
		var line := "you said %s %s   measured %s %s" % [EngineBench._g(float(row.entered), 4), str(row.unit), EngineBench._g(float(row.truth), 4), str(row.unit)]
		S.text(self, S.mono(), line, Vector2(lx, y + 4), 20, S.INK); y += 32.0
		var gp := float(row.gapPct)
		S.text(self, f, "%s%.1f %% off: %s" % ["+" if gp > 0.0 else "", gp, str(row.gradeText)] + ("   - spot on" if okr else "   - not yet"), Vector2(lx, y), 22, col); y += 40.0
	y += 4.0
	S.text(self, f, str(d.get("starsText", "")), Vector2(lx, y), 19, S.INK, HORIZONTAL_ALIGNMENT_LEFT, lw); y += S.wrapped_h(f, str(d.get("starsText", "")), 19, lw) + 12.0
	if y + S.wrapped_h(f, str(coach_ticket.get("star_rule", "")), 16, lw) < q.end.y - 96.0: S.text(self, f, str(coach_ticket.get("star_rule", "")), Vector2(lx, y), 16, Color(S.INK, 0.6), HORIZONTAL_ALIGNMENT_LEFT, lw)   # (the buttons sit at the bottom: the marking rule gives way on a short page)
	# right: the KCL working
	var rx := q.position.x + half + 10.0; var rw := half - 46.0; var ry := q.position.y + 112.0
	S.text(self, f, "The potentiometer, worked out" if str(d.get("node", "A")) == "wire" else ("The capacitor bank, worked out" if str(d.get("node", "A")) == "bank" else ("The Zener regulator, worked out" if str(d.get("node", "A")) == "zener" else ("The amplifier, worked out" if str(d.get("node", "A")) == "amp" else "KCL at node %s: currents in = currents out" % str(d.get("node", "A"))))), Vector2(rx, ry), 24, S.INK_RED, HORIZONTAL_ALIGNMENT_LEFT, rw); ry += 40.0
	# what fits above the buttons: the equation line and the closing remark go first when the (handheld's bigger) text would run off the paper
	var avail := q.end.y - 96.0 - ry
	var eq_h := S.wrapped_h(S.mono(), str(d.get("equation", "")), 20, rw) + 10.0
	var work_h := 0.0
	for ln0 in d.get("working", []): work_h += S.wrapped_h(f, str(ln0), 18, rw) + 6.0
	var cur_h := 0.0
	for c0 in d.get("currents", []): cur_h += S.wrapped_h(f, str(c0.text), 18, rw) + 8.0
	var ans_h := 24.0 + S.wrapped_h(S.mono(), str(d.get("answer", "")), 26 if S.tw(S.mono(), str(d.get("answer", "")), 26) < rw else 20, rw) + 8.0
	var show_eq := eq_h + work_h + ans_h + cur_h <= avail
	var show_cur := work_h + ans_h + cur_h <= avail
	if show_eq: S.text(self, S.mono(), str(d.get("equation", "")), Vector2(rx, ry), 20, S.INK, HORIZONTAL_ALIGNMENT_LEFT, rw); ry += eq_h
	for ln in d.get("working", []):
		S.text(self, f, str(ln), Vector2(rx, ry), 18, Color(S.INK, 0.85), HORIZONTAL_ALIGNMENT_LEFT, rw); ry += S.wrapped_h(f, str(ln), 18, rw) + 6.0
	var ans_fs := 26 if S.tw(S.mono(), str(d.get("answer", "")), 26) < rw else 20
	S.text(self, S.mono(), str(d.get("answer", "")), Vector2(rx, ry + 8), ans_fs, Color("#1d7a3a"), HORIZONTAL_ALIGNMENT_LEFT, rw); ry += 24.0 + S.wrapped_h(S.mono(), str(d.get("answer", "")), ans_fs, rw)
	if show_cur:
		for c in d.get("currents", []):
			S.text(self, f, str(c.text), Vector2(rx, ry), 18, S.INK, HORIZONTAL_ALIGNMENT_LEFT, rw); ry += S.wrapped_h(f, str(c.text), 18, rw) + 8.0
	var retry := bool(d.get("retry", false))
	var ok_r := Rect2((q.end.x - 200.0) if retry else -80.0, q.end.y - 74, 160, 50)
	var oh := _btn(Rect2(r.get_center() + ok_r.position, ok_r.size), "debrief_close")
	S.rr(self, ok_r, 25, S.INK if oh else Color(S.INK, 0.85)); S.text(self, f, "got it", ok_r.position + Vector2(40, 36), 30, S.PAPER)
	if retry:   # a pass under 3 stars: sit the exam again (predict again, bench again)
		var rt_r := Rect2(q.position.x + 36.0, q.end.y - 74, minf(520.0, q.size.x - 280.0), 50)
		var rh := _btn(Rect2(r.get_center() + rt_r.position, rt_r.size), "debrief_retry")
		S.rr_line(self, rt_r, 25, Color(S.INK_RED, 1.0 if rh else 0.8), 3.0); S.text(self, f, "try again for more stars", rt_r.position + Vector2(28, 36), 28, S.INK_RED)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## ------------------------------------------------------------------------------------------------------------------ settings

## The mains safety card: Wren's hand on a card pinned in front of the bench. The first time it cannot be dismissed until it has been on the desk for six seconds (and then only by its button); later it can be closed at once.
func _safety(a: float) -> void:
	var w := size.x; var h := size.y; var f := S.hand()
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.02, 0.03, 0.62 * a), true)
	var cw := minf(1000.0, w - 80.0)
	var lines: Array = safety.get("lines", [])
	var fs := maxi(24, S.min_font)
	var body_h := 0.0
	for ln in lines: body_h += S.wrapped_h(f, str(ln), fs, cw - 110.0) + 16.0
	var ch := minf(h - 40.0, 150.0 + body_h + 110.0)
	var r := Rect2(w * 0.5 - cw * 0.5, h * 0.5 - ch * 0.5 + (1.0 - a) * 24.0, cw, ch)
	S.shadow(self, r, 12, Vector2(10, 16), 0.6 * a)
	S.paper(self, r, -0.6, Color("#fbf3d8"))
	draw_rect(Rect2(r.position.x + 20, r.position.y + 20, r.size.x - 40, 56), Color("#b3261c"), true)   # the red band: simulated mains
	S.text(self, f, str(safety.get("ribbon", "")).to_upper(), r.position + Vector2(36, 58), 26, Color("#fff4dc"))
	S.text(self, f, str(safety.get("title", "")), r.position + Vector2(40, 124), 42, S.INK)
	var y := r.position.y + 176.0
	for ln in lines:
		S.text(self, f, str(ln), Vector2(r.position.x + 56, y), fs, S.INK, HORIZONTAL_ALIGNMENT_LEFT, cw - 110.0)
		y += S.wrapped_h(f, str(ln), fs, cw - 110.0) + 16.0
	var first := bool(safety.get("firstView", true))
	var ready := (not first) or safety_t >= 6.0
	var br := Rect2(r.end.x - 330.0, r.end.y - 78.0, 290.0, 54.0)
	if ready:
		var hv := _btn(br, "safety_ok")
		S.rr(self, br, 10, Color("#2f6b3c") if hv else Color("#3f8a4f")); S.text(self, f, str(safety.get("button", "I have read it")), br.position + Vector2(24, 37), 28, Color("#f6fff0"))
	else:
		S.rr(self, br, 10, Color(0.5, 0.5, 0.5, 0.5)); S.text(self, f, "reading time... %d" % int(ceilf(6.0 - safety_t)), br.position + Vector2(24, 37), 26, Color(1, 1, 1, 0.8))
	S.text(self, f, "mains safety and isolation  (Codex, page 24)", Vector2(r.position.x + 56, r.end.y - 44.0), 20, Color(S.INK, 0.6))

func _settings(a: float) -> void:
	var w := size.x; var h := size.y; var f := S.hand()
	draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.01, 0.02, 0.5 * a), true)
	var r := Rect2(w * 0.5 - 330, h * 0.5 - 300 + (1.0 - a) * 24, 660, 600)
	S.paper(self, r, -1.0, S.PAPER)
	draw_set_transform(r.get_center(), deg_to_rad(-1.0), Vector2.ONE)
	var q := Rect2(-r.size * 0.5, r.size)
	S.pin(self, q.position + Vector2(q.size.x * 0.5, 16))
	S.text(self, f, "Settings", q.position + Vector2(36, 80), 52, S.INK)
	var rows := [["cute", "Cute mode", cute, "critters for current, faces on LEDs, Rezzy reacts"], ["reduced", "Reduced motion", reduced, "less shimmer, rain and smoke"], ["sound", "Sound", sound, "relay click, chime, ka-ching"]]
	var y := q.position.y + 150.0
	for rw in rows:
		var rr := Rect2(q.position.x + 30, y - 34, q.size.x - 60, 74)
		var tr_abs := Rect2(r.get_center() + rr.position, rr.size)   # buttons live in screen space (rotation is tiny; the hit boxes are generous)
		var hv := _btn(tr_abs, "toggle:" + rw[0])
		S.text(self, f, rw[1], Vector2(rr.position.x + 10, y + 6), 32, S.INK)
		S.text(self, f, rw[3], Vector2(rr.position.x + 10, y + 34), 17, Color(S.INK, 0.6))
		var sw := Rect2(rr.end.x - 120, y - 16, 100, 44)
		S.rr(self, sw, 22, Color("#3f8f5a") if rw[2] else Color("#8a8d92")); draw_circle(Vector2(sw.end.x - 22 if rw[2] else sw.position.x + 22, sw.get_center().y), 17, Color("#f6ecd0"))
		S.text(self, f, "on" if rw[2] else "off", Vector2(sw.position.x + (14 if rw[2] else 52), sw.position.y + 31), 22, Color("#f6ecd0"))
		if hv: S.rr_line(self, rr, 10, Color(S.INK, 0.35), 2.0)
		y += 100.0
	var vr := Rect2(q.position.x + 40, y - 20, q.size.x - 80, 40)
	S.text(self, f, "Volume", vr.position + Vector2(0, 8), 28, S.INK)
	var bar := Rect2(vr.position.x + 150, vr.position.y + 6, 260, 14)
	S.rr(self, bar, 7, Color(S.INK, 0.2)); S.rr(self, Rect2(bar.position, Vector2(bar.size.x * volume, bar.size.y)), 7, S.INK)
	var mb := Rect2(r.get_center() + Vector2(vr.position.x + 440, vr.position.y), Vector2(44, 44)); var pb := Rect2(mb.position + Vector2(56, 0), Vector2(44, 44))
	_btn(mb, "vol-"); _btn(pb, "vol+")
	S.text(self, f, "-", vr.position + Vector2(452, 28), 40, S.INK); S.text(self, f, "+", vr.position + Vector2(504, 30), 40, S.INK)
	var done_r := Rect2(r.get_center() + Vector2(-80, q.end.y - 84), Vector2(160, 52))
	var dh := _btn(done_r, "close")
	S.rr(self, Rect2(Vector2(-80, q.end.y - 84), Vector2(160, 52)), 26, S.INK if dh else Color(S.INK, 0.85)); S.text(self, f, "done", Vector2(-34, q.end.y - 46), 32, S.PAPER)
	var sh := _btn(Rect2(r.get_center() + Vector2(100, q.end.y - 84), Vector2(180, 52)), "saves")   # export / import / snapshots (BLACKMETAL kit)
	S.rr_line(self, Rect2(Vector2(100, q.end.y - 84), Vector2(180, 52)), 26, S.INK if sh else Color(S.INK, 0.6), 2.0); S.text(self, f, "saves", Vector2(150, q.end.y - 46), 32, S.INK)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
