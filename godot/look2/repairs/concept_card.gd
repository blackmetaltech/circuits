class_name ConceptCard
extends CanvasLayer
## Chapter 9 (Repairs): the idea cards before a repair (owner: "theoretical understanding building before the stages introducing new
## concepts ... a popup with diagrams or demonstrations"). Data-driven: the engine's `primer` query gives the steps (title, words,
## the formula last, a plot and values); this file only draws. One picture per step, a moving demonstration where the idea moves
## (reels and belt, a motor whose speed follows the voltage, an emitter that follows its base, the reservoir filling and sagging,
## charge draining away). Short and skippable: Back, Next, Skip; the repair card's "How it works" opens it again. Every number on
## it comes from the engine; the cards are demonstrations with their own values, never the job's answer.

signal closed

var wb: Workbench
var data: Dictionary = {}
var step := 0
var panel: PanelContainer
var pic: Control
var title_l: Label
var count_l: Label
var text_l: Label
var formula_l: Label
var back_b: Button
var next_b: Button
var skip_b: Button
var _t := 0.0

const INK := Color(0.10, 0.10, 0.11)
const DIM := Color(0.34, 0.32, 0.30)
const PAPER := Color(0.95, 0.92, 0.85, 1.0)
const LINE := Color(0.16, 0.17, 0.19)
const ACC := Color(0.78, 0.36, 0.10)
const BLUE := Color(0.14, 0.36, 0.62)

var start_at := 0

static func open(w: Workbench, d: Dictionary, at := 0) -> ConceptCard:
	var c := ConceptCard.new(); c.wb = w; c.data = d; c.layer = 7; c.start_at = at
	w.add_child(c)
	return c

func _ready() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var shade := ColorRect.new(); shade.color = Color(0, 0, 0, 0.45); shade.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(shade)
	panel = PanelContainer.new(); add_child(panel); panel.name = "ConceptCard"
	var sb := StyleBoxFlat.new(); sb.bg_color = PAPER; sb.set_corner_radius_all(8); sb.border_width_top = 6; sb.border_color = ACC
	sb.content_margin_left = 24; sb.content_margin_right = 24; sb.content_margin_top = 16; sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); panel.add_child(v)
	var head := HBoxContainer.new(); v.add_child(head)
	var ui = wb.ui
	title_l = ui._lab(head, str(data.get("title", "How it works")), 24, INK, ui.f_semi)
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_l = ui._lab(head, "", 18, DIM, ui.f_sans)
	pic = Control.new(); pic.custom_minimum_size = Vector2(0, clampf(vs.y * 0.36, 220.0, 420.0)); pic.draw.connect(_draw_pic); v.add_child(pic)
	text_l = ui._lab(v, "", 19, INK, ui.f_sans, true)
	formula_l = ui._lab(v, "", 19, BLUE, ui.f_mono, true)
	var keys := HBoxContainer.new(); keys.add_theme_constant_override("separation", 8); keys.alignment = BoxContainer.ALIGNMENT_END; v.add_child(keys)
	skip_b = ui._key(keys, "Skip", close_card)   # Esc, Enter and the arrow keys work too (no small keycaps: 16 px floor)
	back_b = ui._key(keys, "Back", func(): go(step - 1))
	next_b = ui._key(keys, "Next", func(): go(step + 1), "", true)
	_layout()
	go(start_at)

func _layout() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var w := clampf(vs.x * 0.56, 560.0, 1100.0)
	panel.custom_minimum_size = Vector2(w, 0); panel.size = Vector2(w, 0)
	panel.position = Vector2((vs.x - w) * 0.5, maxf(16.0, vs.y * 0.08))

func steps() -> Array: return data.get("steps", []) if data.get("steps", null) is Array else []

func go(i: int) -> void:
	var st := steps()
	if i >= st.size(): close_card(); return
	step = clampi(i, 0, maxi(0, st.size() - 1))
	var s: Dictionary = st[step] if step < st.size() else {}
	count_l.text = "%d / %d" % [step + 1, st.size()]
	text_l.text = "%s. %s" % [str(s.get("title", "")), str(s.get("text", ""))] if str(s.get("title", "")) != "" else str(s.get("text", ""))
	formula_l.text = str(s.get("formula", ""))
	formula_l.visible = formula_l.text != ""
	back_b.disabled = step == 0
	next_b.text = "Start the repair" if step == st.size() - 1 else "Next"
	_t = 0.0
	pic.queue_redraw()

func close_card() -> void:
	closed.emit()
	queue_free()

func _process(dt: float) -> void:
	_t += dt
	if pic: pic.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).keycode:
			KEY_ESCAPE: close_card(); get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT: go(step + 1); get_viewport().set_input_as_handled()
			KEY_LEFT: go(step - 1); get_viewport().set_input_as_handled()

## ------------------------------------------------------------------------------------------------ pictures

func cur() -> Dictionary:
	var st := steps()
	return st[step] if step < st.size() else {}

func _draw_pic() -> void:
	var s := cur()
	var r := Rect2(Vector2.ZERO, pic.size)
	var has_plot: bool = s.get("plot", null) is Dictionary and (s.plot.get("x", []) as Array).size() > 1
	var left := Rect2(r.position, Vector2(r.size.x * (0.52 if has_plot else 1.0), r.size.y))
	match str(s.get("pic", "")):
		"capstan": _capstan(left)
		"motor_speed": _motor(left, s)
		"follower": _follower(left, s)
		"laser_iv": _laser(left, s)
		"sink": _sink(left, s)
		"rectifier": _rectifier(left)
		"ripple": _ripple(left, s)
		"stored_charge": _charge(left, s)
	if has_plot: _plot(Rect2(r.position + Vector2(r.size.x * 0.56, 0), Vector2(r.size.x * 0.44, r.size.y)), s.plot)

func _font() -> Font: return wb.ui.f_sans
func _txt(p: Vector2, t: String, col := DIM, size := 16, center := true) -> void:
	var f := _font(); var fsz: int = wb.ui.fs(size)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	pic.draw_string(f, p - Vector2(w * 0.5 if center else 0.0, -fsz * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

func _wheel(c: Vector2, rad: float, ang: float, col := LINE, spokes := 3) -> void:
	pic.draw_arc(c, rad, 0, TAU, 48, col, 3.0, true)
	for k in spokes:
		var a := ang + TAU * k / spokes
		pic.draw_line(c, c + Vector2(cos(a), sin(a)) * rad * 0.85, col, 2.0, true)

## R-1 step 1: the motor's pulley turns the flywheel by the belt; the capstan on the flywheel and the pinch roller pull the tape past
## the head at a steady speed; the take-up reel only winds.
func _capstan(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var a := _t * 2.2
	var rl := o + Vector2(w * 0.24, h * 0.30); var rr := o + Vector2(w * 0.62, h * 0.30)
	_wheel(rl, h * 0.17, -a * 0.6); _wheel(rr, h * 0.11, -a)
	pic.draw_circle(rl, h * 0.05, LINE); pic.draw_circle(rr, h * 0.05, LINE)
	var head := o + Vector2(w * 0.43, h * 0.62); var cap := o + Vector2(w * 0.70, h * 0.62)
	pic.draw_rect(Rect2(head - Vector2(w * 0.04, h * 0.03), Vector2(w * 0.08, h * 0.06)), Color(0.55, 0.56, 0.58))
	var tape := [rl + Vector2(-h * 0.17, 0), o + Vector2(w * 0.10, h * 0.62), head, cap, rr + Vector2(h * 0.11, 0)]
	for i in tape.size() - 1: pic.draw_line(tape[i], tape[i + 1], Color(0.42, 0.24, 0.10), 3.0, true)
	pic.draw_circle(cap, 5.0, Color(0.6, 0.6, 0.62)); pic.draw_circle(cap + Vector2(0, h * 0.06), h * 0.04, Color(0.08, 0.08, 0.09))
	var fw := o + Vector2(w * 0.70, h * 0.86); var mp := o + Vector2(w * 0.20, h * 0.86)
	_wheel(fw, h * 0.09, -a * 3.0, Color(0.45, 0.46, 0.48), 4); _wheel(mp, h * 0.03, -a * 12.0, ACC, 2)
	pic.draw_line(mp + Vector2(0, -h * 0.03), fw + Vector2(0, -h * 0.09), LINE, 2.0, true); pic.draw_line(mp + Vector2(0, h * 0.03), fw + Vector2(0, h * 0.09), LINE, 2.0, true)
	pic.draw_line(fw, cap, Color(0.6, 0.6, 0.62), 2.0, true)
	var d := fmod(_t * 60.0, 24.0)   # the tape moving: ticks run along it
	for k in 6:
		var p: Vector2 = Vector2(head).lerp(cap, fmod((d + k * 24.0) / 144.0, 1.0))
		pic.draw_circle(p, 2.0, ACC)
	_txt(rl + Vector2(0, -h * 0.23), "supply reel"); _txt(rr + Vector2(0, -h * 0.17), "take-up reel")
	_txt(head + Vector2(0, -h * 0.08), "head"); _txt(cap + Vector2(w * 0.13, -h * 0.02), "capstan and pinch roller")
	_txt(mp + Vector2(0, h * 0.10), "motor"); _txt(fw + Vector2(w * 0.12, h * 0.03), "flywheel"); _txt((mp + fw) * 0.5 + Vector2(0, -h * 0.12), "belt")

## R-1 step 2: a motor's speed follows its voltage: the dot runs along the engine's curve and the rotor turns at that speed
func _motor(r: Rect2, s: Dictionary) -> void:
	var o := r.position + r.size * 0.5
	var p: Dictionary = s.get("plot", {})
	var xs: Array = p.get("x", [1.0, 3.0]); var ys: Array = p.get("y", [1000.0, 3000.0])
	var k := 0.5 + 0.5 * sin(_t * 0.9)
	var i0 := int(k * (xs.size() - 1)); var f := k * (xs.size() - 1) - i0; var i1 := mini(i0 + 1, xs.size() - 1)
	var v := lerpf(float(xs[i0]), float(xs[i1]), f); var rpm := lerpf(float(ys[i0]), float(ys[i1]), f)
	var rad := minf(r.size.x, r.size.y) * 0.28
	pic.draw_rect(Rect2(o - Vector2(rad * 1.1, rad * 1.1), Vector2(rad * 2.2, rad * 2.2)), Color(0.72, 0.73, 0.74), true)
	_motor_ang += rpm / 60.0 * TAU * get_process_delta_time() * 0.05
	_wheel(o, rad, _motor_ang, LINE, 3)
	_txt(o + Vector2(0, rad * 1.45), "%.2f V  ->  %d rpm" % [v, roundi(rpm)], INK, 18)
var _motor_ang := 0.0

func _npn(c: Vector2, sz: float) -> Dictionary:
	pic.draw_arc(c, sz, 0, TAU, 40, LINE, 2.0, true)
	pic.draw_line(c + Vector2(-sz * 0.3, -sz * 0.5), c + Vector2(-sz * 0.3, sz * 0.5), LINE, 3.0)
	var b := c + Vector2(-sz * 1.4, 0); pic.draw_line(b, c + Vector2(-sz * 0.3, 0), LINE, 2.0)
	var col := c + Vector2(sz * 0.5, -sz * 1.4); var em := c + Vector2(sz * 0.5, sz * 1.4)
	pic.draw_line(c + Vector2(-sz * 0.3, -sz * 0.25), c + Vector2(sz * 0.5, -sz * 0.8), LINE, 2.0); pic.draw_line(c + Vector2(sz * 0.5, -sz * 0.8), col, LINE, 2.0)
	pic.draw_line(c + Vector2(-sz * 0.3, sz * 0.25), c + Vector2(sz * 0.5, sz * 0.8), LINE, 2.0); pic.draw_line(c + Vector2(sz * 0.5, sz * 0.8), em, LINE, 2.0)
	return {"b": b, "c": col, "e": em}

func _res(a: Vector2, b: Vector2) -> void:
	var d := (b - a); var n := Vector2(-d.y, d.x).normalized() * 6.0
	var pts := PackedVector2Array([a])
	for i in 9: pts.append(a.lerp(b, 0.15 + 0.7 * i / 8.0) + (n if i % 2 == 1 else (-n if i % 4 == 3 else Vector2.ZERO)))
	pts.append(b)
	pic.draw_polyline(pts, LINE, 2.0, true)

## R-1 step 3: the emitter follower copies its base voltage, about 0.65 V lower, whatever the load draws (the values are the engine's)
func _follower(r: Rect2, s: Dictionary) -> void:
	var sz := r.size.y * 0.09
	var c := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.40)
	var t := _npn(c, sz)
	pic.draw_line(t.c, t.c + Vector2(0, -r.size.y * 0.15), LINE, 2.0); _txt(t.c + Vector2(0, -r.size.y * 0.20), "supply")
	var ld: Vector2 = t.e + Vector2(0, r.size.y * 0.30); _res(t.e, ld); _txt(ld + Vector2(0, 14), "load")
	var val: Dictionary = s.get("values", {})
	var which := 1 if fmod(_t, 6.0) < 3.0 else 2   # the two demo cases in turn: another base voltage, another load
	var vb := float(val.get("vb%d" % which, val.get("vb", 2.0))); var ve := float(val.get("ve%d" % which, vb - 0.65))
	var rl := float(val.get("rl%d" % which, 0.0))
	if rl > 0.0: _txt(ld + Vector2(0, 34), "%s ohm" % _num(rl), INK, 16)
	var wob := 0.0
	_meter(t.b + Vector2(-r.size.x * 0.10, 0), "base %.2f V" % (vb + wob), (vb + wob) / maxf(vb + 1.0, 1.0))
	_meter(t.e + Vector2(r.size.x * 0.26, r.size.y * 0.04), "emitter %.2f V" % (ve + wob), (ve + wob) / maxf(vb + 1.0, 1.0))

func _meter(p: Vector2, label: String, frac: float) -> void:
	var w := 18.0; var h := 70.0
	pic.draw_rect(Rect2(p - Vector2(w * 0.5, h), Vector2(w, h)), Color(0.82, 0.80, 0.74), true)
	pic.draw_rect(Rect2(p - Vector2(w * 0.5, h * clampf(frac, 0.0, 1.0)), Vector2(w, h * clampf(frac, 0.0, 1.0))), ACC, true)
	pic.draw_rect(Rect2(p - Vector2(w * 0.5, h), Vector2(w, h)), LINE, false, 1.5)
	_txt(p + Vector2(0, 16), label, INK, 16)

## R-2 step 1: the laser diode: dark under its threshold, lasing in a narrow band, burnt above its maximum
func _laser(r: Rect2, s: Dictionary) -> void:
	var c := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.42)
	var sz := r.size.y * 0.12
	var tri := PackedVector2Array([c + Vector2(-sz, -sz), c + Vector2(-sz, sz), c + Vector2(sz * 0.8, 0)])
	pic.draw_colored_polygon(tri, Color(0.82, 0.80, 0.74)); pic.draw_polyline(tri + PackedVector2Array([tri[0]]), LINE, 2.0)
	pic.draw_line(c + Vector2(sz * 0.8, -sz), c + Vector2(sz * 0.8, sz), LINE, 3.0)
	var k := 0.5 + 0.5 * sin(_t * 0.8)   # the current sweeps from zero past the band
	var glow := clampf((k - 0.35) / 0.2, 0.0, 1.0) * (1.0 if k < 0.9 else 0.0)
	for i in 3: pic.draw_line(c + Vector2(sz * 1.1, -sz * 0.5 + i * sz * 0.5), c + Vector2(sz * 2.4, -sz * 0.9 + i * sz * 0.9), Color(0.85, 0.08, 0.05, glow), 3.0, true)
	var word := "dark" if k < 0.35 else ("reads the disc" if k < 0.9 else "too much: it burns out")
	_txt(c + Vector2(0, sz * 2.0), word, INK if k < 0.9 else Color(0.62, 0.14, 0.08), 18)

## R-2 step 2: the current sink: a fixed base voltage, a resistor in the emitter: the current is set there, the laser's own voltage aside
func _sink(r: Rect2, s: Dictionary) -> void:
	var sz := r.size.y * 0.09
	var c := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.45)
	var t := _npn(c, sz)
	var top: Vector2 = t.c + Vector2(0, -r.size.y * 0.18)
	pic.draw_line(t.c, top, LINE, 2.0); _txt(top + Vector2(0, -12), "laser from the supply")
	var g: Vector2 = t.e + Vector2(0, r.size.y * 0.22); _res(t.e, g); _txt(g + Vector2(26, -r.size.y * 0.1), "emitter resistor", DIM, 16, false)
	pic.draw_line(g + Vector2(-12, 0), g + Vector2(12, 0), LINE, 3.0)
	var d := fmod(_t * 40.0, 20.0)
	for k in 5:
		var p: Vector2 = top.lerp(g, fmod((d + k * 20.0) / 100.0, 1.0))
		pic.draw_circle(p + Vector2(10, 0), 3.0, ACC)
	var val: Dictionary = s.get("values", {})
	if val.has("re"):
		_txt(g + Vector2(26, -r.size.y * 0.04), "%s ohm" % _num(float(val.re)), INK, 16, false)
		var lines: Array = []
		for i in range(1, 4):
			if val.has("ma%d" % i): lines.append("%s mA" % _num(float(val["ma%d" % i])))
		if not lines.is_empty(): _txt(r.position + Vector2(8, r.size.y - 12), "Current at three laser voltages: " + ", ".join(lines), INK, 16, false)

func _num(x: float) -> String:
	if absf(x) >= 100.0 or (absf(x) >= 1.0 and absf(x - roundf(x)) < 0.005): return "%d" % roundi(x)
	if absf(x) >= 1.0: return "%.2f" % x
	return "%.3f" % x

## R-3 step 1: the rectifier and the reservoir: mains in, one-way pulses, the capacitor filling at each peak and feeding the load
func _rectifier(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var y0 := o.y + h * 0.30; var y1 := o.y + h * 0.78
	var pts_in := PackedVector2Array(); var pts_out := PackedVector2Array(); var pts_cap := PackedVector2Array()
	var v := 1.0
	for i in 121:
		var x := float(i) / 120.0; var ph := (x * 3.0 + _t * 0.25) * TAU
		pts_in.append(Vector2(o.x + w * 0.05 + x * w * 0.4, y0 - sin(ph) * h * 0.12))
		var rect := absf(sin(ph))
		pts_out.append(Vector2(o.x + w * 0.55 + x * w * 0.4, y1 - rect * h * 0.30))
		v = maxf(rect, v - 0.012)
		pts_cap.append(Vector2(o.x + w * 0.55 + x * w * 0.4, y1 - v * h * 0.30))
	pic.draw_polyline(pts_in, BLUE, 2.0, true); pic.draw_polyline(pts_out, Color(0.6, 0.6, 0.62), 2.0, true); pic.draw_polyline(pts_cap, ACC, 3.0, true)
	_txt(Vector2(o.x + w * 0.25, y0 - h * 0.22), "mains: both ways"); _txt(Vector2(o.x + w * 0.75, y1 - h * 0.40), "pulses one way, and the capacitor")
	pic.draw_line(Vector2(o.x + w * 0.47, y0), Vector2(o.x + w * 0.53, y1 - h * 0.1), LINE, 2.0); pic.draw_line(Vector2(o.x + w * 0.53, y1 - h * 0.1), Vector2(o.x + w * 0.515, y1 - h * 0.16), LINE, 2.0)

## R-3 step 2: the ripple: the dip between peaks, from the engine's plot (the curve on the right); here the sag drawn for each case
func _ripple(r: Rect2, s: Dictionary) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var val: Dictionary = s.get("values", {})
	var big := 1.0
	for j in range(1, 4): big = maxf(big, float(val.get("ripple%d" % j, 1.0)))
	for j in range(1, 4):
		if not val.has("uf%d" % j): continue
		var y := o.y + h * (0.24 + 0.3 * (j - 1))
		var drop := float(val["ripple%d" % j]) / big * 0.5   # the sag drawn to scale between the three
		var pts := PackedVector2Array(); var v := 1.0
		for i in 101:
			var x := float(i) / 100.0; var ph := (x * 3.0 + _t * 0.25) * TAU
			v = maxf(absf(sin(ph)) * 0.0 + 1.0 if fmod(x * 6.0 + _t * 0.5, 1.0) < 0.06 else v - drop * 0.02, 1.0 - drop)
			pts.append(Vector2(o.x + w * 0.05 + x * w * 0.6, y - v * h * 0.12))
		pic.draw_polyline(pts, ACC, 2.5, true)
		_txt(Vector2(o.x + w * 0.68, y - h * 0.06), "%s µF: %s V" % [_num(float(val["uf%d" % j])), _num(float(val["ripple%d" % j]))], INK, 16, false)

## R-3 step 3: stored charge: after the plug is out the capacitor keeps its voltage; it drains only through what is across it
func _charge(r: Rect2, s: Dictionary) -> void:
	var c := r.position + Vector2(r.size.x * 0.40, r.size.y * 0.45)
	var hh := r.size.y * 0.30
	pic.draw_line(c + Vector2(-hh * 0.6, -8), c + Vector2(hh * 0.6, -8), LINE, 4.0); pic.draw_line(c + Vector2(-hh * 0.6, 8), c + Vector2(hh * 0.6, 8), LINE, 4.0)
	pic.draw_line(c + Vector2(0, -8), c + Vector2(0, -hh), LINE, 2.0); pic.draw_line(c + Vector2(0, 8), c + Vector2(0, hh), LINE, 2.0)
	var plug := c + Vector2(-hh * 1.2, -hh)
	pic.draw_rect(Rect2(plug - Vector2(14, 10), Vector2(28, 20)), Color(0.2, 0.2, 0.22)); _txt(plug + Vector2(0, 22), "unplugged")
	var k := fmod(_t * 0.25, 1.0)
	for i in 6:   # the charge stays: plus marks on the top plate, a slow fade only
		var a := 1.0 - 0.15 * k
		_txt(c + Vector2(-hh * 0.5 + i * hh * 0.2, -22), "+", Color(0.62, 0.14, 0.08, a), 18)
		_txt(c + Vector2(-hh * 0.5 + i * hh * 0.2, 26), "-", Color(0.14, 0.36, 0.62, a), 18)
	_txt(c + Vector2(hh * 1.2, 0), "still charged", Color(0.62, 0.14, 0.08), 18)

## The engine's curve: axes with their names, the line, and the marks (threshold, maximum, a demo point)
func _plot(r: Rect2, p: Dictionary) -> void:
	var xs: Array = p.get("x", []); var ys: Array = p.get("y", [])
	if xs.size() < 2 or ys.size() != xs.size(): return
	var pad := Vector2(56, 34)
	var a := Rect2(r.position + Vector2(pad.x, 10), r.size - Vector2(pad.x + 10, pad.y + 10))
	var x0 := float(xs.min()); var x1 := float(xs.max()); var y0 := minf(0.0, float(ys.min())); var y1 := float(ys.max()) * 1.08
	if x1 <= x0 or y1 <= y0: return
	var to := func(x: float, y: float) -> Vector2: return Vector2(a.position.x + (x - x0) / (x1 - x0) * a.size.x, a.end.y - (y - y0) / (y1 - y0) * a.size.y)
	pic.draw_line(Vector2(a.position.x, a.end.y), a.end, LINE, 2.0); pic.draw_line(Vector2(a.position.x, a.end.y), a.position, LINE, 2.0)
	var pts := PackedVector2Array()
	for i in xs.size(): pts.append(to.call(float(xs[i]), float(ys[i])))
	pic.draw_polyline(pts, ACC, 3.0, true)
	for i in xs.size(): pic.draw_circle(pts[i], 3.0, ACC)
	for m in p.get("marks", []):
		var q: Vector2 = to.call(float(m.get("x", 0.0)), float(m.get("y", 0.0)))
		pic.draw_circle(q, 5.0, BLUE); _txt(q + Vector2(0, -16), str(m.get("label", "")), BLUE, 16)
	_txt(Vector2(a.get_center().x, r.end.y - 10), str(p.get("xLabel", "")), DIM, 16)
	_txt(Vector2(a.position.x + 8, a.position.y + 4), str(p.get("yLabel", "")), DIM, 16, false)
	_txt(Vector2(a.position.x, a.end.y + 14), _num(x0), DIM, 16); _txt(Vector2(a.end.x, a.end.y + 14), _num(x1), DIM, 16)
	_txt(Vector2(a.position.x - 30, a.position.y + 26), _num(y1 / 1.08), DIM, 16)
