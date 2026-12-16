class_name PrimerCard
extends CanvasLayer
## The concept cards (chapters 1 to 6 and the repairs of chapter 9): a warm paper card over the bench, one picture per step, the words, a live demo
## where the idea moves, the formula last on its own line. Data-driven: the engine's `primers` query gives the cards (docs/API-PRIMERS.md); this file
## lays them out and PrimerPics draws the pictures. The player varies a control; the card only LOOKS UP the engine's answer for that setting
## (every control combination is in the card), it never computes physics. Skippable and replayable: Back, Next, Skip; "How it works" on the ticket
## (key I, pad LT) opens it again. Keys: Left/Right or A/D step, Enter next, Esc skip, Up/Down or W/S change the demo. Pad: d-pad left/right or
## LB/RB step, A next, B skip, d-pad up/down change the demo.

signal closed(finished: bool)

const PAPER := Color(0.95, 0.92, 0.85, 1.0)
const INK := Color(0.10, 0.10, 0.11)
const DIM := Color(0.34, 0.32, 0.30)
const ACC := Color(0.78, 0.36, 0.10)
const BLUE := Color(0.14, 0.30, 0.62)
const RED := Color(0.72, 0.14, 0.08)
const MAX_SHARE := 0.60   ## the card never covers more than this share of the window
const PIC_MIN := 110.0    ## the least height of the picture where the card would not fit the window otherwise (a phone)

var wb: Workbench
var cards: Array = []
var start_label := "Start the job"
var flat: Array = []        ## [[card index, step index], ...]
var at := 0                 ## index into flat
var panel: PanelContainer
var pic: Control
var painter: PrimerPics
var title_l: Label
var count_l: Label
var card_l: Label
var step_l: Label
var text_l: Label
var formula_l: Label
var demo_box: VBoxContainer
var back_b: Button
var next_b: Button
var skip_b: Button
var ctl := {}               ## demo control id -> value (this step)
var _mem := {}              ## picture id -> remembered control values
var _t := 0.0
var finished := false
var _text_h := 0.0
var _demo_h := 0.0
var _formula_h := 0.0
var _pic_h := 300.0         ## the picture's height when the card fits (_layout)
var _plot_for_marker := {}

## cards: the engine's list of Primer dictionaries. `start_card`/`start_step` are 0-based.
static func open(w: Workbench, cs: Array, start_card := 0, start_step := 0, label := "Start the job") -> PrimerCard:
	var pc := PrimerCard.new(); pc.wb = w; pc.cards = cs; pc.layer = 7; pc.start_label = label
	pc._build_flat()
	pc.at = pc.flat_index(start_card, start_step)
	w.add_child(pc)
	return pc

func _build_flat() -> void:
	flat.clear()
	for ci in cards.size():
		var st: Array = (cards[ci] as Dictionary).get("steps", [])
		for si in st.size(): flat.append([ci, si])

func flat_index(ci: int, si: int) -> int:
	for i in flat.size(): if flat[i][0] == ci and flat[i][1] == si: return i
	return 0

func cur_card() -> Dictionary: return cards[flat[at][0]] if not flat.is_empty() else {}
func cur_step() -> Dictionary:
	if flat.is_empty(): return {}
	return (cards[flat[at][0]].steps as Array)[flat[at][1]]

## ------------------------------------------------------------------------------------------------ build

func _ready() -> void:
	var ui = wb.ui
	var vs := get_viewport().get_visible_rect().size
	# 12-06 round 2 (Sigrid): a sheet of paper laid on the bench, not a web pop-up: the bench stays visible round it (a lighter shade),
	# square paper corners, a cast shadow offset down and right as from the lamp, two strips of masking tape at the top, a thin rule
	# under the heading, the heading typed like the repair ticket
	var shade := ColorRect.new(); shade.color = Color(0, 0, 0, 0.30); shade.set_anchors_preset(Control.PRESET_FULL_RECT); shade.name = "Shade"; add_child(shade)
	panel = PanelContainer.new(); panel.name = "PrimerCard"; add_child(panel)
	var sb := StyleBoxFlat.new(); sb.bg_color = PAPER; sb.set_corner_radius_all(2)
	sb.border_width_bottom = 2; sb.border_width_right = 1; sb.border_color = PAPER.darkened(0.14)
	sb.shadow_color = Color(0, 0, 0, 0.55); sb.shadow_size = 14; sb.shadow_offset = Vector2(5, 9)
	sb.content_margin_left = 26; sb.content_margin_right = 26; sb.content_margin_top = 18; sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	panel.draw.connect(_draw_paper)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); panel.add_child(v)
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation", 14); v.add_child(head)
	title_l = ui._lab(head, "", 25, RED, ui.f_type); title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; title_l.name = "CardTitle"
	card_l = ui._lab(head, "", 17, DIM, ui.f_sans); card_l.name = "CardCount"; card_l.visible = false   # Q4: one counter only (StepCount)
	count_l = ui._lab(head, "", 17, DIM, ui.f_type); count_l.name = "StepCount"
	var rule := ColorRect.new(); rule.color = Color(RED, 0.55); rule.custom_minimum_size = Vector2(0, 2); rule.name = "HeadRule"; v.add_child(rule)
	pic = Control.new(); pic.name = "Picture"; pic.draw.connect(_draw_pic); v.add_child(pic)
	painter = PrimerPics.new(); painter.setup(pic, ui)
	step_l = ui._lab(v, "", 21, INK, ui.f_semi); step_l.name = "StepTitle"
	text_l = ui._lab(v, "", 19, INK, ui.f_sans, true); text_l.name = "StepText"
	demo_box = VBoxContainer.new(); demo_box.name = "Demo"; demo_box.add_theme_constant_override("separation", 6); v.add_child(demo_box)
	formula_l = ui._lab(v, "", 22, BLUE, ui.f_mono, true); formula_l.name = "Formula"
	var keys := HBoxContainer.new(); keys.add_theme_constant_override("separation", 10); keys.alignment = BoxContainer.ALIGNMENT_END; v.add_child(keys)
	skip_b = ui._key(keys, "Skip", skip, "Esc"); skip_b.name = "Skip"
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; keys.add_child(sp)
	back_b = ui._key(keys, "Back", func(): go(at - 1), "\u2190"); back_b.name = "Back"
	next_b = ui._key(keys, "Next", next, "\u2192", true); next_b.name = "Next"
	for b in [skip_b, back_b]: _paper_key(b)
	_layout(vs)
	go(at)
	get_viewport().size_changed.connect(func(): _layout(get_viewport().get_visible_rect().size); _reserve())
	ui.resized_fonts.connect(func(): if is_inside_tree(): _layout(get_viewport().get_visible_rect().size); go(at))   # Q12: fonts changed size

## masking tape at the two top corners, over the paper's edge (drawn on the panel, under its text)
func _draw_paper() -> void:
	var w := panel.size.x
	var tape := Color(0.86, 0.80, 0.62, 0.82)
	for side: float in [-1.0, 1.0]:
		var cx: float = w * 0.5 + side * (w * 0.5 - 46.0)
		panel.draw_set_transform(Vector2(cx, 2.0), deg_to_rad(-side * 8.0), Vector2.ONE)
		panel.draw_rect(Rect2(-38.0, -11.0, 76.0, 22.0), tape, true)
		panel.draw_rect(Rect2(-38.0, -11.0, 76.0, 22.0), Color(0.55, 0.48, 0.32, 0.35), false, 1.0)
	panel.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## A phone's type is larger for the same window (BenchUI.fs), so its card is wider: fewer lines, a lower card.
func card_width(vs: Vector2) -> float:
	if BenchMobile.form() == "phone":
		var sm := BenchMobile.safe_margins()
		return clampf((vs.x - float(sm.left) - float(sm.right)) * 0.74, 640.0, 1800.0)
	return clampf(vs.x * 0.64, 640.0, 1200.0)

func _layout(vs: Vector2) -> void:
	var w := card_width(vs)
	panel.custom_minimum_size = Vector2(w, 0); panel.size = Vector2(w, 0)
	_pic_h = clampf(vs.y * 0.36, 230.0, 400.0)
	pic.custom_minimum_size = Vector2(0, _pic_h)
	_reserve()
	panel.size = Vector2(w, 0)
	_place.call_deferred()

func _place() -> void:
	# wait one frame: an autowrap label that has just become visible (the formula) is measured at width 1 until the container has
	# laid it out, so the panel's minimum height is several times too tall for that first moment. Docking by that value put 3-2's
	# card 2 over the toolbar (hand play 11-30).
	await get_tree().process_frame
	if not is_inside_tree(): return
	var vs := get_viewport().get_visible_rect().size
	# what the notch, the rounded corners and the system's bars leave (a phone); the whole window on a desktop
	var sm := BenchMobile.safe_margins()
	var top := 12.0 + float(sm.top); var bottom := vs.y - 12.0 - float(sm.bottom)
	pic.custom_minimum_size = Vector2(0, _pic_h)
	panel.reset_size()
	panel.size = Vector2(panel.size.x, 0)
	# First phone play: "cannot press button next": with a phone's larger type and 48 dp keys a card with a demo and a formula was
	# taller than the screen, and its keys were below the edge. The picture gives up what the card is too tall by, down to PIC_MIN.
	if panel.size.y > bottom - top:
		pic.custom_minimum_size = Vector2(0, maxf(PIC_MIN, _pic_h - (panel.size.y - (bottom - top))))
		panel.reset_size()
		panel.size = Vector2(panel.size.x, 0)
	# docked by its bottom edge: Back and Next stay at one place on every card, whatever its height (hand play 11-30)
	var y := maxf(top, vs.y * 0.86 - panel.size.y)
	if y + panel.size.y > bottom: y = bottom - panel.size.y   # still too tall: the heading goes off the top, the keys never off the bottom
	panel.position = Vector2(float(sm.left) + (vs.x - float(sm.left) - float(sm.right) - panel.size.x) * 0.5, y)

## a card keeps one height whatever the step: reserve the room of the longest text, the demo rows and the formula
func _reserve() -> void:
	var ui = wb.ui
	var w := card_width(get_viewport().get_visible_rect().size) - 52.0
	var z: int = ui.fs(19)
	var th := 0.0; var dh := 0.0; var fh := 0.0
	for cd in [cur_card()]:
		for s in (cd as Dictionary).get("steps", []):
			var sz: Vector2 = ui.f_sans.get_multiline_string_size(str(s.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, w, z)
			th = maxf(th, sz.y)
			if str(s.get("formula", "")) != "": fh = maxf(fh, float(ui.fs(22)) * 1.5)
	# the demo rows are measured, not guessed: each step's demo is built once and its height read (an estimate was short by about
	# 9 px, so Next moved under the pointer between the steps of a card: hand play 11-30)
	if not flat.is_empty():
		demo_box.custom_minimum_size = Vector2.ZERO
		var keep := at; var ci: int = flat[at][0]
		for j in flat.size():
			if flat[j][0] != ci or not ((cards[ci].steps as Array)[flat[j][1]].get("demo", null) is Dictionary): continue
			at = j; _init_demo(cur_step()); _build_demo()
			dh = maxf(dh, demo_box.get_combined_minimum_size().y)
		at = keep
		_init_demo(cur_step()); _build_demo()
	text_l.custom_minimum_size = Vector2(0, th + 6.0)
	demo_box.custom_minimum_size = Vector2(0, dh); formula_l.custom_minimum_size = Vector2(0, fh)
	_text_h = th; _demo_h = dh; _formula_h = fh

## ------------------------------------------------------------------------------------------------ steps

func go(i: int) -> void:
	if i >= flat.size(): finish(); return
	at = clampi(i, 0, maxi(0, flat.size() - 1))
	var cd := cur_card(); var s := cur_step()
	var ci: int = flat[at][0]; var si: int = flat[at][1]
	title_l.text = str(cd.get("title", "How it works"))
	card_l.text = ""
	count_l.text = "Page %d of %d" % [at + 1, flat.size()]   # Q4: one counter over every page of every card (was "Card 2 of 3" beside "1 / 3")
	step_l.text = str(s.get("title", ""))
	text_l.text = str(s.get("text", ""))
	formula_l.text = str(s.get("formula", "")); formula_l.visible = formula_l.custom_minimum_size.y > 0.0
	back_b.disabled = at == 0
	next_b.text = start_label if at == flat.size() - 1 else "Next"
	_t = 0.0
	_reserve()
	_place.call_deferred()
	_init_demo(s)
	_build_demo()
	pic.queue_redraw()

func next() -> void:
	if at >= flat.size() - 1: finish()
	else: go(at + 1)

func finish() -> void:
	finished = true
	closed.emit(true)
	queue_free()

func skip() -> void:
	closed.emit(false)
	queue_free()

## ------------------------------------------------------------------------------------------------ demo (looks up the engine's settings)

func demo() -> Dictionary:
	var d = cur_step().get("demo", null)
	return d if d is Dictionary else {}

func _init_demo(s: Dictionary) -> void:
	ctl = {}
	var d = s.get("demo", null)
	if not (d is Dictionary): return
	var key := str(s.get("pic", ""))
	var mem: Dictionary = _mem.get(key, {})
	for cn in (d as Dictionary).controls:
		ctl[str(cn.id)] = float(mem.get(str(cn.id), cn.get("initial", 0.0)))

func set_control(id: String, value: float) -> void:
	var d := demo()
	if d.is_empty(): return
	for cn in d.controls:
		if str(cn.id) != id: continue
		if str(cn.kind) == "range":
			var stp := float(cn.step); var mn := float(cn.min)
			value = clampf(mn + roundf((value - mn) / stp) * stp, mn, float(cn.max))
		else:
			var best := float(cn.options[0])
			for o in cn.options: if absf(float(o) - value) < absf(best - value): best = float(o)
			value = best
	ctl[id] = value
	_mem[str(cur_step().get("pic", ""))] = ctl.duplicate()
	_build_demo(); pic.queue_redraw()

## the control-up/down step: next or previous option, or one grid step of a slider
func nudge(dir: int, which := 0) -> void:
	var d := demo()
	if d.is_empty() or which >= (d.controls as Array).size(): return
	var cn: Dictionary = d.controls[which]; var id := str(cn.id); var cv := float(ctl.get(id, cn.get("initial", 0.0)))
	if str(cn.kind) == "range":
		var stp := float(cn.step)
		var big := stp * maxf(1.0, roundf((float(cn.max) - float(cn.min)) / stp / 20.0))   # about twenty keypresses end to end
		set_control(id, cv + dir * big)
	else:
		var opts: Array = cn.options; var k := 0
		for i in opts.size(): if absf(float(opts[i]) - cv) < 1e-9: k = i
		set_control(id, float(opts[clampi(k + dir, 0, opts.size() - 1)]))

func _close_enough(a: float, b: float) -> bool: return absf(a - b) <= 1e-6 * maxf(1.0, absf(a))

## the engine's setting for the control values now shown ({} when none matches: a card fault)
func setting() -> Dictionary:
	var d := demo()
	if d.is_empty(): return {}
	for st in d.settings:
		var hit := true
		for k in (st.at as Dictionary).keys():
			if not ctl.has(str(k)) or absf(float(st.at[k]) - float(ctl[str(k)])) > 1e-6 * maxf(1.0, absf(float(st.at[k]))) + 1e-9: hit = false; break
		if hit: return st
	return {}

func readouts_text() -> Array:
	var out: Array = []
	var d := demo(); var st := setting()
	if d.is_empty() or st.is_empty(): return out
	for r in d.readouts:
		out.append("%s %s %s" % [str(r.label), PrimerPaint.num(float(st.values.get(str(r.id), 0.0))), str(r.unit)])
	return out

func _fmt_ctl(cn: Dictionary, x: float) -> String:
	var u := str(cn.get("unit", ""))
	if u == "Ω": return PrimerPaint.ohm(x)
	if u == "µF" or u == "uF": return PrimerPaint.uf(x)
	if x == 0.0 and str(cn.get("id", "")) == "load": return "no load"
	if u == "cells" or u == "LEDs": return "%s %s" % [PrimerPaint.num(x), (u.trim_suffix("s") if x == 1.0 else u)]
	return "%s %s" % [PrimerPaint.num(x), u]

func _build_demo() -> void:
	for ch in demo_box.get_children(): demo_box.remove_child(ch); ch.queue_free()
	var d := demo()
	if d.is_empty(): return
	var ui = wb.ui
	for cn in d.controls:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); demo_box.add_child(row)
		var id := str(cn.id); var q := str(cn.get("quantity", ""))
		var cv := float(ctl.get(id, 0.0))
		var unit := str(cn.get("unit", ""))
		if unit == "diode":   # a switch: 0 off, 1 on
			var on := cv > 0.5
			var b: Button = ui._key(row, "%s: %s" % [str(cn.label), "on" if on else "off"], func(): set_control(id, 0.0 if on else 1.0), "", false, on)
			b.name = "Ctl_" + id
			continue
		var lab: Label = ui._lab(row, "%s" % str(cn.label), 19, INK, ui.f_semi); lab.custom_minimum_size = Vector2(ui.fs(19) * 9.0, 0)
		if str(cn.kind) == "range":
			var sl := HSlider.new(); sl.name = "Ctl_" + id; sl.min_value = float(cn.min); sl.max_value = float(cn.max); sl.step = float(cn.step); sl.value = cv
			sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sl.custom_minimum_size = Vector2(260, ui.fs(18) * 1.7)
			_style_slider(sl, PrimerPaint.qcol(q))
			sl.value_changed.connect(func(x: float): if absf(x - float(ctl.get(id, 0.0))) > 1e-9: set_control(id, x))
			sl.focus_mode = Control.FOCUS_NONE
			row.add_child(sl)
			ui._lab(row, _fmt_ctl(cn, cv), 19, PrimerPaint.qcol(q).darkened(0.25), ui.f_semi).custom_minimum_size = Vector2(ui.fs(19) * 5.5, 0)
		else:
			for o in cn.options:
				var ov := float(o)
				var b2: Button = ui._key(row, _fmt_ctl(cn, ov), func(): set_control(id, ov), "", false, absf(ov - cv) < 1e-9)
				b2.name = "Ctl_%s_%s" % [id, PrimerPaint.num(ov)]
	var st := setting()
	# H19 (hand play 12-06, 5-1 card 2): a row of readouts as wide as the card widened the card by up to 70 px at some settings of the slider, and Next moved with
	# it. The readouts wrap instead; the card keeps its width.
	var rrow := HFlowContainer.new(); rrow.add_theme_constant_override("h_separation", 22); rrow.add_theme_constant_override("v_separation", 2); rrow.name = "Readouts"; demo_box.add_child(rrow)
	var bad: bool = false
	for fl in st.get("flags", []): if str(fl) in ["over_rating", "burns"]: bad = true
	for r in d.readouts:
		var val := float(st.get("values", {}).get(str(r.id), 0.0))
		var col: Color = RED if bad else PrimerPaint.qcol(r.get("quantity", "")).darkened(0.3)
		var l: Label = ui._lab(rrow, "%s %s %s" % [str(r.label), PrimerPaint.num(val), str(r.unit)], 20, col, ui.f_semi); l.name = "Rd_" + str(r.id)
	for fl in st.get("flags", []):
		var words := str((d.get("labels", {}) as Dictionary).get(str(fl), str(fl)))
		var fl_l: Label = ui._lab(rrow, words, 20, RED, ui.f_semi); fl_l.name = "Flag_" + str(fl)

func _style_slider(sl: HSlider, col: Color) -> void:
	var tr := StyleBoxFlat.new(); tr.bg_color = Color(0.70, 0.66, 0.58); tr.set_corner_radius_all(4); tr.content_margin_top = 4; tr.content_margin_bottom = 4
	var fill := StyleBoxFlat.new(); fill.bg_color = col; fill.set_corner_radius_all(4); fill.content_margin_top = 4; fill.content_margin_bottom = 4
	sl.add_theme_stylebox_override("slider", tr); sl.add_theme_stylebox_override("grabber_area", fill); sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	for y in 28:
		for x in 28:
			var dd := Vector2(x - 13.5, y - 13.5).length()
			img.set_pixel(x, y, Color(0.10, 0.10, 0.11) if dd < 13.5 and dd > 10.5 else (col if dd <= 10.5 else Color(0, 0, 0, 0)))
	var tex := ImageTexture.create_from_image(img)
	sl.add_theme_icon_override("grabber", tex); sl.add_theme_icon_override("grabber_highlight", tex)

## ------------------------------------------------------------------------------------------------ pictures

func _process(dt: float) -> void:
	_t += dt
	if pic: pic.queue_redraw()

func _draw_pic() -> void:
	var s := cur_step()
	if s.is_empty() or painter == null: return
	var r := Rect2(Vector2.ZERO, pic.size)
	painter.t = _t; painter.plot_n = 0; painter.sketched = false
	painter.p = s.get("params", {}); painter.v = s.get("values", {}); painter.ctl = ctl
	var st := setting(); var d := demo()
	painter.rd = st.get("values", {}) if not st.is_empty() else {}
	painter.flags = st.get("flags", []) if not st.is_empty() else []
	painter._rd_unit = {}; painter._ctl_unit = {}
	if not d.is_empty():
		for rr in d.readouts: painter._rd_unit[str(rr.id)] = str(rr.unit)
		for cn in d.controls: painter._ctl_unit[str(cn.id)] = str(cn.get("unit", ""))
	var plot = st.get("plot", null) if not st.is_empty() else null
	if not (plot is Dictionary): plot = s.get("plot", null)
	painter.demo = d
	painter.plotd = plot if plot is Dictionary and (plot.get("x", []) as Array).size() > 1 else {}
	if not painter.plotd.is_empty(): painter.plotd = painter.plot_prepare(str(s.get("pic", "")), painter.plotd)
	var has_plot: bool = not painter.plotd.is_empty()
	var left := Rect2(r.position, Vector2(r.size.x * (0.55 if has_plot else 1.0), r.size.y))
	painter.draw_pic(str(s.get("pic", "")), left.grow_individual(-4, -4, -4, -4))
	if has_plot:
		var pr := Rect2(r.position + Vector2(r.size.x * 0.58, 4), Vector2(r.size.x * 0.42, r.size.y - 8))
		painter.plot(pr, painter.plotd, painter.plot_marker())
		if painter.has_method("plot_overlay"): painter.call("plot_overlay", str(s.get("pic", "")))
	painter._xf0()

## ------------------------------------------------------------------------------------------------ input

func _input(e: InputEvent) -> void:
	if not visible: return   # behind the pause plate
	if e is InputEventKey and e.pressed and not e.echo:
		var kc: int = (e as InputEventKey).keycode if (e as InputEventKey).keycode != KEY_NONE else (e as InputEventKey).physical_keycode
		var used := true
		match kc:
			KEY_ESCAPE: skip()
			KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT, KEY_D: next()
			KEY_LEFT, KEY_A: go(at - 1)
			KEY_UP, KEY_W: nudge(1)
			KEY_DOWN, KEY_S: nudge(-1)
			_: used = false
		get_viewport().set_input_as_handled()   # a modal card: no other key reaches the bench behind it
		if used: pass

## the pad (PadCursor forwards its buttons here while the card is open)
func pad_button(idx: int) -> void:
	match idx:
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER: go(at - 1)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A: next()
		JOY_BUTTON_B, JOY_BUTTON_START: skip()
		JOY_BUTTON_DPAD_UP: nudge(1)
		JOY_BUTTON_DPAD_DOWN: nudge(-1)

## Art read 12-06 ("buttons are still web pills"): on the paper the secondary keys are drawn keys, a cream keycap with an ink
## outline and a deep skirt, the shortcut in a small cap inside (Esc, the arrows); Next stays the amber key.
func _paper_key(b: Button) -> void:
	var face := Color(0.93, 0.90, 0.82)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := (b.get_theme_stylebox(st) as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.bg_color = face.darkened(0.06) if st == "hover" else (face.darkened(0.12) if st == "disabled" else face)
		sb.border_color = Color(0.30, 0.26, 0.20) if st != "disabled" else Color(0.55, 0.50, 0.42)
		sb.border_width_top = 2; sb.border_width_left = 2; sb.border_width_right = 2
		b.add_theme_stylebox_override(st, sb)
	var ink := Color(0.16, 0.13, 0.10)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.41, 0.35))
	for c in b.get_children():
		if c is PanelContainer:
			var csb := ((c as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
			csb.bg_color = Color(0, 0, 0, 0.06); csb.border_color = Color(0.30, 0.26, 0.20, 0.6)
			(c as PanelContainer).add_theme_stylebox_override("panel", csb)
			for l in c.get_children(): if l is Label: (l as Label).add_theme_color_override("font_color", Color(0.25, 0.21, 0.16))
