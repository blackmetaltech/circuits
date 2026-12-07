class_name PrimerR
extends PrimerC6
## Chapter 9 (Repairs) pictures, moved here from the old repairs/concept_card.gd so the repair cards go through the one shared card:
## R-1 the tape path, the motor's speed, the emitter follower; R-2 the laser diode and the current sink; R-3 the rectifier, the ripple, stored charge.

const LINE := Color(0.16, 0.17, 0.19)
const ACC := Color(0.78, 0.36, 0.10)
const BLUE := Color(0.14, 0.36, 0.62)

func _txt(pt: Vector2, s: String, col := DIM, size := 16, center := true) -> void: txt(pt, s, col, size, 0 if center else -1)

func _wheel(ctr: Vector2, rad: float, ang: float, col := LINE, spokes := 3) -> void:
	darc(ctr, rad, 0, TAU, 48, col, 3.0, true)
	for k in spokes:
		var a := ang + TAU * k / spokes
		dl(ctr, ctr + Vector2(cos(a), sin(a)) * rad * 0.85, col, 2.0, true)

## R-1 step 1: the motor's pulley turns the flywheel by the belt; the capstan on the flywheel and the pinch roller pull the tape past
## the head at a steady speed; the take-up reel only winds.
func p_capstan(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var a := t * 2.2
	var rl := o + Vector2(w * 0.24, h * 0.30); var rr := o + Vector2(w * 0.62, h * 0.30)
	_wheel(rl, h * 0.17, -a * 0.6); _wheel(rr, h * 0.11, -a)
	dcirc(rl, h * 0.05, LINE); dcirc(rr, h * 0.05, LINE)
	var head := o + Vector2(w * 0.43, h * 0.62); var cap := o + Vector2(w * 0.70, h * 0.62)
	drect(Rect2(head - Vector2(w * 0.04, h * 0.03), Vector2(w * 0.08, h * 0.06)), Color(0.55, 0.56, 0.58))
	var tape := [rl + Vector2(-h * 0.17, 0), o + Vector2(w * 0.10, h * 0.62), head, cap, rr + Vector2(h * 0.11, 0)]
	for i in tape.size() - 1: dl(tape[i], tape[i + 1], Color(0.42, 0.24, 0.10), 3.0, true)
	dcirc(cap, 5.0, Color(0.6, 0.6, 0.62)); dcirc(cap + Vector2(0, h * 0.06), h * 0.04, Color(0.08, 0.08, 0.09))
	var fw := o + Vector2(w * 0.70, h * 0.86); var mp := o + Vector2(w * 0.20, h * 0.86)
	_wheel(fw, h * 0.09, -a * 3.0, Color(0.45, 0.46, 0.48), 4); _wheel(mp, h * 0.03, -a * 12.0, ACC, 2)
	dl(mp + Vector2(0, -h * 0.03), fw + Vector2(0, -h * 0.09), LINE, 2.0, true); dl(mp + Vector2(0, h * 0.03), fw + Vector2(0, h * 0.09), LINE, 2.0, true)
	dl(fw, cap, Color(0.6, 0.6, 0.62), 2.0, true)
	var d := fmod(t * 60.0, 24.0)   # the tape moving: ticks run along it
	for k in 6:
		var p: Vector2 = Vector2(head).lerp(cap, fmod((d + k * 24.0) / 144.0, 1.0))
		dcirc(p, 2.0, ACC)
	_txt(rl + Vector2(0, -h * 0.23), "supply reel"); _txt(rr + Vector2(0, -h * 0.17), "take-up reel")
	_txt(head + Vector2(0, -h * 0.08), "head"); _txt(cap + Vector2(w * 0.13, -h * 0.02), "capstan and pinch roller")
	_txt(mp + Vector2(0, h * 0.10), "motor"); _txt(fw + Vector2(w * 0.12, h * 0.03), "flywheel"); _txt((mp + fw) * 0.5 + Vector2(0, -h * 0.12), "belt")

## R-1 step 2: a motor's speed follows its voltage: the dot runs along the engine's curve and the rotor turns at that speed
func p_motor_speed(r: Rect2) -> void:
	var s := {"values": v, "plot": plotd}
	var o := r.position + r.size * 0.5
	var p: Dictionary = s.get("plot", {})
	var xs: Array = p.get("x", [1.0, 3.0]); var ys: Array = p.get("y", [1000.0, 3000.0])
	var k := 0.5 + 0.5 * sin(t * 0.9)
	var i0 := int(k * (xs.size() - 1)); var f := k * (xs.size() - 1) - i0; var i1 := mini(i0 + 1, xs.size() - 1)
	var v := lerpf(float(xs[i0]), float(xs[i1]), f); var rpm := lerpf(float(ys[i0]), float(ys[i1]), f)
	var rad := minf(r.size.x, r.size.y) * 0.28
	drect(Rect2(o - Vector2(rad * 1.1, rad * 1.1), Vector2(rad * 2.2, rad * 2.2)), Color(0.72, 0.73, 0.74), true)
	_motor_ang += rpm / 60.0 * TAU * 0.016 * 0.05
	_wheel(o, rad, _motor_ang, LINE, 3)
	_txt(o + Vector2(0, rad * 1.45), "%.2f V  ->  %d rpm" % [v, roundi(rpm)], INK, 18)
var _motor_ang := 0.0

func _npn(ctr: Vector2, sz: float) -> Dictionary:
	darc(ctr, sz, 0, TAU, 40, LINE, 2.0, true)
	dl(ctr + Vector2(-sz * 0.3, -sz * 0.5), ctr + Vector2(-sz * 0.3, sz * 0.5), LINE, 3.0)
	var b := ctr + Vector2(-sz * 1.4, 0); dl(b, ctr + Vector2(-sz * 0.3, 0), LINE, 2.0)
	var col := ctr + Vector2(sz * 0.5, -sz * 1.4); var em := ctr + Vector2(sz * 0.5, sz * 1.4)
	dl(ctr + Vector2(-sz * 0.3, -sz * 0.25), ctr + Vector2(sz * 0.5, -sz * 0.8), LINE, 2.0); dl(ctr + Vector2(sz * 0.5, -sz * 0.8), col, LINE, 2.0)
	dl(ctr + Vector2(-sz * 0.3, sz * 0.25), ctr + Vector2(sz * 0.5, sz * 0.8), LINE, 2.0); dl(ctr + Vector2(sz * 0.5, sz * 0.8), em, LINE, 2.0)
	return {"b": b, "c": col, "e": em}

func _res(a: Vector2, b: Vector2) -> void:
	var d := (b - a); var n := Vector2(-d.y, d.x).normalized() * 6.0
	var pts := PackedVector2Array([a])
	for i in 9: pts.append(a.lerp(b, 0.15 + 0.7 * i / 8.0) + (n if i % 2 == 1 else (-n if i % 4 == 3 else Vector2.ZERO)))
	pts.append(b)
	dpl(pts, LINE, 2.0, true)

## R-1 step 3: the emitter follower copies its base voltage, about 0.65 V lower, whatever the load draws (the values are the engine's)
func p_follower(r: Rect2) -> void:
	var s := {"values": v, "plot": plotd}
	var sz := r.size.y * 0.09
	var ctr := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.40)
	var tr := _npn(ctr, sz)
	dl(tr.c, tr.c + Vector2(0, -r.size.y * 0.15), LINE, 2.0); _txt(tr.c + Vector2(0, -r.size.y * 0.20), "supply")
	var ld: Vector2 = tr.e + Vector2(0, r.size.y * 0.30); _res(tr.e, ld); _txt(ld + Vector2(0, 14), "load")
	var val: Dictionary = s.get("values", {})
	var which := 1 if fmod(t, 6.0) < 3.0 else 2   # the two demo cases in turn: another base voltage, another load
	var vb := float(val.get("vb%d" % which, val.get("vb", 2.0))); var ve := float(val.get("ve%d" % which, vb - 0.65))
	var rl := float(val.get("rl%d" % which, 0.0))
	if rl > 0.0: _txt(ld + Vector2(0, 34), "%s ohm" % num(rl), INK, 16)
	var wob := 0.0
	_meter(tr.b + Vector2(-r.size.x * 0.10, 0), "base %.2f V" % (vb + wob), (vb + wob) / maxf(vb + 1.0, 1.0))
	_meter(tr.e + Vector2(r.size.x * 0.26, r.size.y * 0.04), "emitter %.2f V" % (ve + wob), (ve + wob) / maxf(vb + 1.0, 1.0))

func _meter(p: Vector2, label: String, frac: float) -> void:
	var w := 18.0; var h := 70.0
	drect(Rect2(p - Vector2(w * 0.5, h), Vector2(w, h)), Color(0.82, 0.80, 0.74), true)
	drect(Rect2(p - Vector2(w * 0.5, h * clampf(frac, 0.0, 1.0)), Vector2(w, h * clampf(frac, 0.0, 1.0))), ACC, true)
	drect(Rect2(p - Vector2(w * 0.5, h), Vector2(w, h)), LINE, false, 1.5)
	_txt(p + Vector2(0, 16), label, INK, 16)

## R-2 step 1: the laser diode: dark under its threshold, lasing in a narrow band, burnt above its maximum
func p_laser_iv(r: Rect2) -> void:
	var s := {"values": v, "plot": plotd}
	var ctr := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.42)
	var sz := r.size.y * 0.12
	var tri := PackedVector2Array([ctr + Vector2(-sz, -sz), ctr + Vector2(-sz, sz), ctr + Vector2(sz * 0.8, 0)])
	dpoly(tri, Color(0.82, 0.80, 0.74)); dpl(tri + PackedVector2Array([tri[0]]), LINE, 2.0)
	dl(ctr + Vector2(sz * 0.8, -sz), ctr + Vector2(sz * 0.8, sz), LINE, 3.0)
	var k := 0.5 + 0.5 * sin(t * 0.8)   # the current sweeps from zero past the band
	var glow := clampf((k - 0.35) / 0.2, 0.0, 1.0) * (1.0 if k < 0.9 else 0.0)
	for i in 3: dl(ctr + Vector2(sz * 1.1, -sz * 0.5 + i * sz * 0.5), ctr + Vector2(sz * 2.4, -sz * 0.9 + i * sz * 0.9), Color(0.85, 0.08, 0.05, glow), 3.0, true)
	var word := "dark" if k < 0.35 else ("reads the disc" if k < 0.9 else "too much: it burns out")
	_txt(ctr + Vector2(0, sz * 2.0), word, INK if k < 0.9 else Color(0.62, 0.14, 0.08), 18)

## R-2 step 2: the current sink: a fixed base voltage, a resistor in the emitter: the current is set there, the laser's own voltage aside
func p_sink(r: Rect2) -> void:
	var s := {"values": v, "plot": plotd}
	var sz := r.size.y * 0.09
	var ctr := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.45)
	var tr := _npn(ctr, sz)
	var top: Vector2 = tr.c + Vector2(0, -r.size.y * 0.18)
	dl(tr.c, top, LINE, 2.0); _txt(top + Vector2(0, -12), "laser from the supply")
	var g: Vector2 = tr.e + Vector2(0, r.size.y * 0.22); _res(tr.e, g); _txt(g + Vector2(26, -r.size.y * 0.1), "emitter resistor", DIM, 16, false)
	dl(g + Vector2(-12, 0), g + Vector2(12, 0), LINE, 3.0)
	var d := fmod(t * 40.0, 20.0)
	for k in 5:
		var p: Vector2 = top.lerp(g, fmod((d + k * 20.0) / 100.0, 1.0))
		dcirc(p + Vector2(10, 0), 3.0, ACC)
	var val: Dictionary = s.get("values", {})
	if val.has("re"):
		_txt(g + Vector2(26, -r.size.y * 0.04), "%s ohm" % num(float(val.re)), INK, 16, false)
		var lines: Array = []
		for i in range(1, 4):
			if val.has("ma%d" % i): lines.append("%s mA" % num(float(val["ma%d" % i])))
		if not lines.is_empty(): _txt(r.position + Vector2(8, r.size.y - 12), "Current at three laser voltages: " + ", ".join(lines), INK, 16, false)

## R-3 step 1: the rectifier and the reservoir: mains in, one-way pulses, the capacitor filling at each peak and feeding the load
func p_rectifier(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var y0 := o.y + h * 0.30; var y1 := o.y + h * 0.78
	var pts_in := PackedVector2Array(); var pts_out := PackedVector2Array(); var pts_cap := PackedVector2Array()
	var v := 1.0
	for i in 121:
		var x := float(i) / 120.0; var ph := (x * 3.0 + t * 0.25) * TAU
		pts_in.append(Vector2(o.x + w * 0.05 + x * w * 0.4, y0 - sin(ph) * h * 0.12))
		var rect := absf(sin(ph))
		pts_out.append(Vector2(o.x + w * 0.55 + x * w * 0.4, y1 - rect * h * 0.30))
		v = maxf(rect, v - 0.012)
		pts_cap.append(Vector2(o.x + w * 0.55 + x * w * 0.4, y1 - v * h * 0.30))
	dpl(pts_in, BLUE, 2.0, true); dpl(pts_out, Color(0.6, 0.6, 0.62), 2.0, true); dpl(pts_cap, ACC, 3.0, true)
	_txt(Vector2(o.x + w * 0.25, y0 - h * 0.22), "mains: both ways"); _txt(Vector2(o.x + w * 0.75, y1 - h * 0.40), "pulses one way, and the capacitor")
	dl(Vector2(o.x + w * 0.47, y0), Vector2(o.x + w * 0.53, y1 - h * 0.1), LINE, 2.0); dl(Vector2(o.x + w * 0.53, y1 - h * 0.1), Vector2(o.x + w * 0.515, y1 - h * 0.16), LINE, 2.0)

## R-3 step 2: the ripple: the dip between peaks, from the engine's plot (the curve on the right); here the sag drawn for each case
func p_ripple(r: Rect2) -> void:
	var s := {"values": v, "plot": plotd}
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
			var x := float(i) / 100.0; var ph := (x * 3.0 + t * 0.25) * TAU
			v = maxf(absf(sin(ph)) * 0.0 + 1.0 if fmod(x * 6.0 + t * 0.5, 1.0) < 0.06 else v - drop * 0.02, 1.0 - drop)
			pts.append(Vector2(o.x + w * 0.05 + x * w * 0.6, y - v * h * 0.12))
		dpl(pts, ACC, 2.5, true)
		_txt(Vector2(o.x + w * 0.68, y - h * 0.06), "%s µF: %s V" % [num(float(val["uf%d" % j])), num(float(val["ripple%d" % j]))], INK, 16, false)

## R-3 step 3: stored charge: after the plug is out the capacitor keeps its voltage; it drains only through what is across it
func p_stored_charge(r: Rect2) -> void:
	var s := {"values": v, "plot": plotd}
	var ctr := r.position + Vector2(r.size.x * 0.40, r.size.y * 0.45)
	var hh := r.size.y * 0.30
	dl(ctr + Vector2(-hh * 0.6, -8), ctr + Vector2(hh * 0.6, -8), LINE, 4.0); dl(ctr + Vector2(-hh * 0.6, 8), ctr + Vector2(hh * 0.6, 8), LINE, 4.0)
	dl(ctr + Vector2(0, -8), ctr + Vector2(0, -hh), LINE, 2.0); dl(ctr + Vector2(0, 8), ctr + Vector2(0, hh), LINE, 2.0)
	var plug := ctr + Vector2(-hh * 1.2, -hh)
	drect(Rect2(plug - Vector2(14, 10), Vector2(28, 20)), Color(0.2, 0.2, 0.22)); _txt(plug + Vector2(0, 22), "unplugged")
	var k := fmod(t * 0.25, 1.0)
	for i in 4:   # the charge stays: plus marks on the top plate, a slow fade only
		var a := 1.0 - 0.15 * k
		_txt(ctr + Vector2(-hh * 0.45 + i * hh * 0.3, -22), "+", Color(0.62, 0.14, 0.08, a), 18)
		_txt(ctr + Vector2(-hh * 0.45 + i * hh * 0.3, 26), "-", Color(0.14, 0.36, 0.62, a), 18)
	_txt(ctr + Vector2(hh * 1.2, 0), "still charged", Color(0.62, 0.14, 0.08), 18)


## ------------------------------------------------------------------------------------------------ R-4 .. R-7 pictures
## Same conventions as above; every number is the step's own (`v`, from the engine's primer data). Labels keep clear of lines and bars.

func _vf(key: String) -> float: return float(v.get(key, 0.0))

## R-4 step 1: a swing on a steady level: the meter reads the level with or without the swing; the scope reads the swing.
func p_dc_blind(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var y0 := o.y + h * 0.36; var amp := h * 0.12
	dl(Vector2(o.x + w * 0.08, y0), Vector2(o.x + w * 0.92, y0), Color(0.55, 0.55, 0.58), 1.5, true)
	var pts := PackedVector2Array()
	for i in 101:
		var x := float(i) / 100.0
		pts.append(Vector2(o.x + w * (0.08 + 0.84 * x), y0 - sin((x * 3.0 + t * 0.3) * TAU) * amp))
	dpl(pts, ACC, 3.0, true)
	_txt(Vector2(o.x + w * 0.5, o.y + h * 0.10), "a swing on a steady level")
	if v.has("meterWith"):
		_txt(Vector2(o.x + w * 0.5, o.y + h * 0.66), "Meter: %s V with it, %s V without" % [num(_vf("meterWith")), num(_vf("meterWithout"))], INK, 16)
		_txt(Vector2(o.x + w * 0.5, o.y + h * 0.82), "Scope: %s V with it, %s V without" % [num(_vf("scopeWith")), num(_vf("scopeWithout"))], INK, 16)

## R-4 step 2: a capacitor in series with the load passes the high pitch and holds back the low one (the bars are the share that arrives).
func p_coupling(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var y := o.y + h * 0.28; var cx := o.x + w * 0.30; var b := Vector2(o.x + w * 0.62, y); var g := Vector2(b.x, y + h * 0.20)
	dl(Vector2(o.x + w * 0.08, y), Vector2(cx - 6, y), LINE, 2.0, true); dl(Vector2(cx - 6, y - 14), Vector2(cx - 6, y + 14), LINE, 3.0); dl(Vector2(cx + 6, y - 14), Vector2(cx + 6, y + 14), LINE, 3.0)
	dl(Vector2(cx + 6, y), b, LINE, 2.0, true); _res(b, g); dl(g + Vector2(-12, 0), g + Vector2(12, 0), LINE, 3.0)
	_txt(Vector2(cx, o.y + h * 0.08), "capacitor"); _txt(Vector2(b.x + 16, y + h * 0.10), "load", DIM, 16, false)
	var rows := [["25 Hz", "share25Hz"], ["3200 Hz", "share3200Hz"]]
	for k in 2:
		var yy := o.y + h * (0.62 + 0.16 * k); var share := clampf(_vf(rows[k][1]), 0.0, 1.0)
		_txt(Vector2(o.x + w * 0.06, yy), rows[k][0], INK, 16, false)
		drect(Rect2(Vector2(o.x + w * 0.30, yy - 8), Vector2(maxf(share, 0.01) * w * 0.40, 16)), ACC)
		_txt(Vector2(o.x + w * 0.30 + share * w * 0.40 + 8, yy), "%s %%" % num(share * 100.0), INK, 16, false)

## R-4 step 3: the push-pull stage: one transistor pulls the output up on the positive half, the other pulls it down on the negative half.
func p_pushpull(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var ph := sin(t * TAU * 0.35)
	var top := Rect2(Vector2(o.x + w * 0.10, o.y + h * 0.12), Vector2(w * 0.34, h * 0.16)); var bot := Rect2(Vector2(o.x + w * 0.10, o.y + h * 0.52), Vector2(w * 0.34, h * 0.16))
	drect(top, ACC if ph > 0.0 else Color(0.85, 0.83, 0.78)); drect(bot, ACC if ph < 0.0 else Color(0.85, 0.83, 0.78))
	_txt(top.get_center(), "pulls up", INK, 16); _txt(bot.get_center(), "pulls down", INK, 16)
	var out := Vector2(o.x + w * 0.62, o.y + h * 0.40)
	dl(Vector2(top.end.x, top.get_center().y), Vector2(out.x, top.get_center().y), LINE, 2.0, true); dl(Vector2(out.x, top.get_center().y), Vector2(out.x, bot.get_center().y), LINE, 2.0, true)
	dl(Vector2(bot.end.x, bot.get_center().y), Vector2(out.x, bot.get_center().y), LINE, 2.0, true); dcirc(out, 6.0, INK)
	dl(out, out + Vector2(w * 0.22, 0), LINE, 2.0, true)
	if v.has("supplyV"): _txt(Vector2(o.x + w * 0.5, o.y + h * 0.86), "Supply %s V: the output idles at %s V" % [num(_vf("supplyV")), num(_vf("supplyV") * 0.5)], INK, 16)

## R-5 step 1: a cell has resistance inside it: the more current, the less reaches the load (two bars, the engine's numbers).
func p_series_drop(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var y := o.y + h * 0.20
	dl(Vector2(o.x + w * 0.06, y - 10), Vector2(o.x + w * 0.06, y + 10), LINE, 3.0); dl(Vector2(o.x + w * 0.09, y - 18), Vector2(o.x + w * 0.09, y + 18), LINE, 3.0)
	dl(Vector2(o.x + w * 0.09, y), Vector2(o.x + w * 0.16, y), LINE, 2.0, true); _res(Vector2(o.x + w * 0.16, y), Vector2(o.x + w * 0.40, y))
	dl(Vector2(o.x + w * 0.40, y), Vector2(o.x + w * 0.52, y), LINE, 2.0, true); drect(Rect2(Vector2(o.x + w * 0.52, y - 14), Vector2(w * 0.14, 28)), Color(0.85, 0.83, 0.78))
	_txt(Vector2(o.x + w * 0.59, y), "load", INK, 16); _txt(Vector2(o.x + w * 0.28, y - 28), "inside the cell", DIM, 16)
	var base := o.y + h * 0.80; var cell := maxf(_vf("cellV"), 0.1); var last := 1
	while v.has("ma%d" % (last + 1)): last += 1
	for k in 2:
		var i := 1 if k == 0 else last; var x := o.x + w * (0.22 + 0.34 * k); var hh := clampf(_vf("rail%d" % i) / cell, 0.0, 1.0) * h * 0.34
		drect(Rect2(Vector2(x, base - hh), Vector2(w * 0.14, hh)), ACC if k == 1 else BLUE)
		_txt(Vector2(x + w * 0.07, base - hh - 14), "%s V" % num(_vf("rail%d" % i)), INK, 16); _txt(Vector2(x + w * 0.07, base + 16), "%s mA" % num(_vf("ma%d" % i)), INK, 16)

## R-5 step 2: where the volts go: the same current through two resistances in a row; each one's drop is its own bar.
func p_where_lost(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var y := o.y + h * 0.22
	dl(Vector2(o.x + w * 0.06, y), Vector2(o.x + w * 0.20, y), LINE, 2.0, true); _res(Vector2(o.x + w * 0.20, y), Vector2(o.x + w * 0.42, y))
	dl(Vector2(o.x + w * 0.42, y), Vector2(o.x + w * 0.54, y), LINE, 2.0, true); _res(Vector2(o.x + w * 0.54, y), Vector2(o.x + w * 0.76, y)); dl(Vector2(o.x + w * 0.76, y), Vector2(o.x + w * 0.92, y), LINE, 2.0, true)
	_txt(Vector2(o.x + w * 0.31, y - 26), "%s ohm" % num(_vf("firstOhm")), INK, 16); _txt(Vector2(o.x + w * 0.65, y - 26), "%s ohm" % num(_vf("secondOhm")), INK, 16)
	var big := maxf(maxf(_vf("firstDrop"), _vf("secondDrop")), 0.001); var base := o.y + h * 0.76
	for k in 2:
		var d := _vf("firstDrop" if k == 0 else "secondDrop"); var x := o.x + w * (0.20 + 0.34 * k); var hh := d / big * h * 0.34
		drect(Rect2(Vector2(x, base - hh), Vector2(w * 0.14, maxf(hh, 2.0))), ACC if k == 0 else BLUE)
		_txt(Vector2(x + w * 0.07, base - hh - 14), "%s V" % num(d), INK, 16)
	_txt(Vector2(o.x + w * 0.5, o.y + h * 0.92), "the same %s mA through both" % num(_vf("pathMa")), INK, 16)

## R-6 step 1: a fuse opens sooner the more current runs through it (a bar per current, from the engine's times).
func p_fuse_opens(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	_txt(Vector2(o.x + w * 0.5, o.y + h * 0.07), "%s A fuse: the time it takes to open" % num(_vf("ratedA")), INK, 16)
	var n := 0
	while v.has("amps%d" % n): n += 1
	var top := maxf(_vf("openMs0"), 0.001)
	for i in n:
		var yy := o.y + h * (0.22 + 0.15 * i); var ms := _vf("openMs%d" % i)
		_txt(Vector2(o.x + w * 0.04, yy), "%s A" % num(_vf("amps%d" % i)), INK, 16, false)
		var len := clampf(ms / top, 0.03, 1.0) * w * 0.40
		drect(Rect2(Vector2(o.x + w * 0.24, yy - 8), Vector2(len, 16)), ACC)
		_txt(Vector2(o.x + w * 0.24 + len + 8, yy), "%s ms" % num(ms), INK, 16, false)

## R-6 step 2: ohms with the power off: the meter sends a small test current through the part and reads what it takes.
func p_ohms_off(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var c := Vector2(o.x + w * 0.5, o.y + h * 0.28); var sz := h * 0.10
	var tri := PackedVector2Array([c + Vector2(-sz, -sz), c + Vector2(-sz, sz), c + Vector2(sz, 0)])
	dpoly(tri, Color(0.82, 0.80, 0.74)); dpl(tri + PackedVector2Array([tri[0]]), LINE, 2.0)
	dl(c + Vector2(sz, -sz), c + Vector2(sz, sz), LINE, 3.0); dl(c + Vector2(-sz * 3.0, 0), c + Vector2(-sz, 0), LINE, 2.0, true); dl(c + Vector2(sz, 0), c + Vector2(sz * 3.0, 0), LINE, 2.0, true)
	var k := fmod(t * 0.5, 1.0)
	dcirc(c + Vector2(lerpf(-sz * 3.0, sz * 3.0, k), 0), 4.0, ACC)
	if v.has("testMa"):
		_txt(Vector2(o.x + w * 0.5, o.y + h * 0.58), "Test current %s mA" % num(_vf("testMa")), INK, 16)
		_txt(Vector2(o.x + w * 0.5, o.y + h * 0.72), "A good diode: %s ohm one way" % num(_vf("goodForwardOhm")), INK, 16)
		_txt(Vector2(o.x + w * 0.5, o.y + h * 0.86), "and open the other way", INK, 16)

## R-7 step 1: the boost circuit as a sketch (cell, coil, switch, diode, OUT); the card's graph beside it plots the coil's current, so this one
## shows where the current runs: cell, coil, switch to ground while the switch is on. Then the energy the coil holds at the end of the ramp.
func p_inductor_energy(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var yt := o.y + h * 0.34; var yb := o.y + h * 0.70
	var xc := o.x + w * 0.14; var x1 := o.x + w * 0.26; var x2 := o.x + w * 0.46; var xs := o.x + w * 0.54; var xd := o.x + w * 0.70; var xo := o.x + w * 0.86
	# the cell: two plates, the long one is +
	dl(Vector2(xc, yt), Vector2(xc, yt + h * 0.10), LINE, 2.0, true); dl(Vector2(xc - 14, yt + h * 0.10), Vector2(xc + 14, yt + h * 0.10), LINE, 3.0, true)
	dl(Vector2(xc - 8, yt + h * 0.15), Vector2(xc + 8, yt + h * 0.15), LINE, 3.0, true); dl(Vector2(xc, yt + h * 0.15), Vector2(xc, yb), LINE, 2.0, true)
	# the top rail and the coil: four loops between x1 and x2, in the colour of the current that climbs in it
	dl(Vector2(xc, yt), Vector2(x1, yt), LINE, 2.0, true)
	var lw := (x2 - x1) / 4.0
	for k in 4: darc(Vector2(x1 + lw * (float(k) + 0.5), yt), lw * 0.5, PI, TAU, 16, ACC, 3.0, true)
	dl(Vector2(x2, yt), Vector2(xd - 16, yt), LINE, 2.0, true)
	# the switch to ground under the node between the coil and the diode (open lever drawn closed: the current runs through it)
	dl(Vector2(xs, yt), Vector2(xs, yt + h * 0.12), LINE, 2.0, true); dl(Vector2(xs, yt + h * 0.12), Vector2(xs + 11, yt + h * 0.22), LINE, 2.0, true)
	dl(Vector2(xs, yt + h * 0.26), Vector2(xs, yb), LINE, 2.0, true)
	dcirc(Vector2(xs, yt), 4.0, LINE)
	# the diode towards OUT, the capacitor from OUT to ground
	dl(Vector2(xs, yt), Vector2(xd - 16, yt), LINE, 2.0, true)
	dpl(PackedVector2Array([Vector2(xd - 16, yt - 11), Vector2(xd + 10, yt), Vector2(xd - 16, yt + 11), Vector2(xd - 16, yt - 11)]), LINE, 2.0, true)
	dl(Vector2(xd + 10, yt - 11), Vector2(xd + 10, yt + 11), LINE, 2.0, true); dl(Vector2(xd + 10, yt), Vector2(xo, yt), LINE, 2.0, true)
	dl(Vector2(xo, yt), Vector2(xo, yt + h * 0.14), LINE, 2.0, true); dl(Vector2(xo - 13, yt + h * 0.14), Vector2(xo + 13, yt + h * 0.14), LINE, 3.0, true)
	dl(Vector2(xo - 13, yt + h * 0.19), Vector2(xo + 13, yt + h * 0.19), LINE, 3.0, true); dl(Vector2(xo, yt + h * 0.19), Vector2(xo, yb), LINE, 2.0, true)
	dcirc(Vector2(xo, yt), 4.0, LINE)
	dl(Vector2(xc, yb), Vector2(xo, yb), LINE, 2.0, true)
	_txt(Vector2(xc, yb + h * 0.07), "cell", DIM, 16); _txt(Vector2((x1 + x2) * 0.5, yt - h * 0.12), "coil", DIM, 16); _txt(Vector2(xs, yb + h * 0.07), "switch", DIM, 16)
	_txt(Vector2(xd - 3, yt - h * 0.12), "diode", DIM, 16); _txt(Vector2(xo, yt - h * 0.12), "OUT", DIM, 16)
	_txt(Vector2(o.x + w * 0.5, o.y + h * 0.92), "Stored at the end: %s \u00b5J" % num(_vf("energyUj")), INK, 16)

## R-7 step 2: a boost converter: the longer the switch is on, the higher the output stands above the supply (one bar per duty).
func p_boost(r: Rect2) -> void:
	var o := r.position; var w := r.size.x; var h := r.size.y
	var base := o.y + h * 0.72; var top := maxf(_vf("out3"), maxf(_vf("supplyV"), 0.1))
	var cols: Array = [[_vf("supplyV"), "in", BLUE]]
	for i in 4: cols.append([_vf("out%d" % i), "%s %%" % num(_vf("duty%d" % i)), ACC])
	for k in cols.size():
		var x := o.x + w * (0.07 + 0.18 * k); var hh := clampf(float(cols[k][0]) / top, 0.0, 1.0) * h * 0.50
		drect(Rect2(Vector2(x, base - hh), Vector2(w * 0.11, maxf(hh, 2.0))), cols[k][2])
		_txt(Vector2(x + w * 0.055, base - hh - 14), "%s V" % num(float(cols[k][0])), INK, 16); _txt(Vector2(x + w * 0.055, base + 16), str(cols[k][1]), INK, 16)
	_txt(Vector2(o.x + w * 0.5, o.y + h * 0.10), "on-time of the switch, and the output", DIM, 16)
	_txt(Vector2(o.x + w * 0.5, o.y + h * 0.92), "Switching at %s kHz" % num(_vf("switchKhz")), INK, 16)
