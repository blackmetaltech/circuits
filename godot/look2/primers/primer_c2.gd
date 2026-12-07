class_name PrimerC2
extends PrimerC1
## Chapter 2 pictures (Divide and Measure): the divider and its load, resistance in proportion to length, the metre bridge, the box with a battery and a
## resistor inside, the potential gradient and the potentiometer.

func vres(x: float, y0: float, y1: float, ohms: float, hl := false, body := 70.0) -> void: res(Vector2(x, y0), Vector2(x, y1), ohms, body, hl)

## a divider stack: IN on top, R1 down to OUT, R2 down to GND. Returns {out: Vector2, top, bot}
func dstack(cx: float, y0: float, y1: float, rt: float, rb: float, vin_label := "", load := 0.0, tag_r := true) -> Dictionary:
	var ym := y0 + (y1 - y0) * 0.5
	line(Vector2(cx, y0), Vector2(cx, y0 + 18), QCOL.voltage, 4.0)
	vres(cx, y0 + 18, ym - 6, rt, true, 66.0); line(Vector2(cx, ym - 6), Vector2(cx, ym + 6), QCOL.voltage.lerp(SLATE, 0.5), 4.0)
	vres(cx, ym + 6, y1 - 18, rb, false, 66.0); line(Vector2(cx, y1 - 18), Vector2(cx, y1), SLATE, 4.0); gnd(Vector2(cx, y1))
	dot(Vector2(cx, y0), 7.0, QCOL.voltage); dot(Vector2(cx, ym), 7.0, INK)
	if vin_label != "": txt(Vector2(cx + 12, y0 - 20), vin_label, QCOL.voltage.darkened(0.3), 16, -1, true)
	if tag_r:
		vlab(Vector2(cx + 52, (y0 + ym) * 0.5 + 6), ohm(rt)); vlab(Vector2(cx + 52, (ym + y1) * 0.5), ohm(rb))
	txt(Vector2(cx + 14, ym - 2), "OUT", INK, 16, -1, true)
	if load > 0.0:   # the load, dotted, from OUT to GND on the right
		var lx := cx + 110.0
		line(Vector2(cx, ym), Vector2(lx, ym), DIM, 2.0); vres(lx, ym, y1 - 18, load, false, 56.0); line(Vector2(lx, y1 - 18), Vector2(lx, y1), DIM, 2.0); line(Vector2(cx, y1), Vector2(lx, y1), DIM, 2.0)
		txt(Vector2(lx + 36, (ym + y1) * 0.5), "load", DIM, 16, -1)
	return {"out": Vector2(cx, ym), "top": Vector2(cx, y0), "bot": Vector2(cx, y1)}

func p_divider(r: Rect2) -> void:
	var rt := pf("rTop", 360.0); var rb := pf("rBottom", 750.0)
	var y0 := r.position.y + 50; var y1 := r.end.y - 30; var cx := r.position.x + r.size.x * 0.58
	var d := dstack(cx, y0, y1, rt, rb, "IN  %s V" % num(pf("vin", 4.8)))
	var frac := rb / (rt + rb)
	var bx := cx - 180.0; var h := y1 - y0
	vbar(Vector2(bx, y1), h, 1.0, QCOL.voltage, 26); txt(Vector2(bx, y0 - 20), "IN", QCOL.voltage.darkened(0.3), 16, 0, true)
	vbar(Vector2(bx + 70, y1), h, frac, QCOL.voltage, 26); txt(Vector2(bx + 70, y0 - 20), "OUT", QCOL.voltage.darkened(0.3), 16, 0, true)
	var m := meter(Vector2(cx + 200, d.out.y + 20), "OUT to GND", "voltage", 16)
	leads(m, d.out + Vector2(8, 0), Vector2(cx + 8, y1 - 4))
	txt(Vector2(cx - 40, y0 + 6), "R1", INK, 16, 1); txt(Vector2(cx - 40, (d.out.y + y1) * 0.5), "R2", INK, 16, 1)

func p_divider_ratio(r: Rect2) -> void:
	var big := cf("rBottom", pf("rBottom", 3900.0)) > pf("rBottom", 3900.0) + 1.0
	var rt := pf("rTopBig", 39000.0) if big else pf("rTop", 3900.0); var rb := cf("rBottom", pf("rBottom", 3900.0))
	var y0 := r.position.y + 60; var y1 := r.end.y - 40; var cx := r.position.x + r.size.x * 0.40
	var d := dstack(cx, y0, y1, rt, rb, "IN  %s V" % num(pf("vin", 4.8)))
	var m := meter(Vector2(cx + 190, d.out.y), "%s V" % num(rf("out", 2.4)), "voltage", 18); leads(m, d.out + Vector2(8, 0), Vector2(cx + 8, y1 - 4))
	var ma := rf("ma", 0.6)
	dots(PackedVector2Array([Vector2(cx, y0), Vector2(cx, y1)]), QCOL.current, 8, clampf(ma * 80.0, 20.0, 160.0))
	arrow(Vector2(cx - 60, y0 + 40), Vector2(cx - 60, y0 + 110), QCOL.current, 4.0); txt(Vector2(cx - 70, y0 + 76), "%s mA" % num(ma), QCOL.current.darkened(0.25), 17, 1, true)
	ring(Vector2(cx - 150, (y0 + y1) * 0.5 + 40.0), 36.0, QCOL.power); txt(Vector2(cx - 150, (y0 + y1) * 0.5 + 40.0), "%s mW" % num(rf("mw", 1.0)), QCOL.power.darkened(0.1), 16, 0, true)

func p_parallel_r(r: Rect2) -> void:
	var ra := pf("rA", 3900.0); var rb := pf("rB", 36000.0)
	var x0 := r.position.x + r.size.x * 0.18; var x1 := r.position.x + r.size.x * 0.62; var yt := r.position.y + 50; var yb := r.end.y - 50
	line(Vector2(x0 - 40, (yt + yb) * 0.5), Vector2(x0, (yt + yb) * 0.5), QCOL.voltage, 4.0)
	line(Vector2(x0, yt), Vector2(x0, yb), QCOL.voltage, 4.0); line(Vector2(x1, yt), Vector2(x1, yb), SLATE, 4.0); line(Vector2(x1, (yt + yb) * 0.5), Vector2(x1 + 40, (yt + yb) * 0.5), SLATE, 4.0)
	for k in 2:
		var y := lerpf(yt + 36.0, yb - 36.0, k)
		line(Vector2(x0, y), Vector2(x0 + 40, y), QCOL.voltage, 4.0); res(Vector2(x0 + 40, y), Vector2(x1 - 40, y), ra if k == 0 else rb, 90.0); line(Vector2(x1 - 40, y), Vector2(x1, y), SLATE, 4.0)
		vlab(Vector2((x0 + x1) * 0.5, y - 26), ohm(ra if k == 0 else rb))
		dots(PackedVector2Array([Vector2(x0, y), Vector2(x1, y)]), QCOL.current, 6 if k == 0 else 2, 140.0 if k == 0 else 50.0)
	arrow(Vector2(x0 - 40, (yt + yb) * 0.5 - 14), Vector2(x0 - 6, (yt + yb) * 0.5 - 14), QCOL.current, 6.0)
	tag(Vector2(r.position.x + r.size.x * 0.84, (yt + yb) * 0.5), "together: %s" % ohm(vf("rpKohm", 3.5) * 1000.0), QCOL.resistance.darkened(0.1), 18)
	txt(Vector2(r.position.x + r.size.x * 0.84, (yt + yb) * 0.5 + 34), "less than either", DIM, 16)

func p_loaded_divider(r: Rect2) -> void:
	var ld := cf("load", 0.0); var rbig := pf("rBig", 36000.0); var rsm := pf("rSmall", 3600.0)
	var y0 := r.position.y + 70; var y1 := r.end.y - 40
	for k in 2:
		var cx := r.position.x + r.size.x * (0.14 + 0.50 * k); var rr := rbig if k == 0 else rsm
		var d := dstack(cx, y0, y1, rr, rr, "", ld, false)
		vlab(Vector2(cx + 70, y0 + 40), "2 × " + ohm(rr))
		var vo := rf("outBig", 2.4) if k == 0 else rf("outSmall", 2.4)
		var m := meter(Vector2(cx - 82, d.out.y - 14), "%s V" % num(vo), "voltage", 17); leads(m, d.out + Vector2(-6, 0), Vector2(cx - 6, y1 - 4))
		var hh := y1 - y0 - 60
		vbar(Vector2(cx - 150, y1 - 20), hh, vo / maxf(pf("vin", 4.8), 0.1), QCOL.voltage, 22)
		txt(Vector2(cx, y0 - 26), "a big divider" if k == 0 else "a small divider", INK, 16, 0, true)

func p_wire_length(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.08; var x1 := r.end.x - r.size.x * 0.08; var y := r.position.y + 100
	var w := x1 - x0
	drect(Rect2(x0, y + 10, w, 14), Color(0.88, 0.80, 0.62), true); drect(Rect2(x0, y + 10, w, 14), INK, false, 1.5)
	for i in 11:
		var x := x0 + w * i / 10.0; dl(Vector2(x, y + 24), Vector2(x, y + 36 if i % 5 == 0 else y + 31), DIM, 2.0)
		if i % 5 == 0: txt(Vector2(x, y + 54), "%d cm" % (i * 10), DIM, 16, 0)
	line(Vector2(x0, y), Vector2(x1, y), QCOL.resistance, 6.0)
	for k in 3:
		var cm := pf("cm%d" % (k + 1), 30.0 * (k + 1)); var x := x0 + w * cm / 100.0
		var ry: float = r.position.y + 14.0 + 0.0
		drect(Rect2(x - 5, y - 14, 10, 14), Color(0.30, 0.31, 0.34), true)
		tag(Vector2(x, y - 34 - 0.0 * k), "%s Ω" % num(vf("r%d" % int(cm))), QCOL.resistance.darkened(0.1), 17)
	# a two-core cable with a short, and the loop the current takes
	var cy := r.end.y - 100.0
	line(Vector2(x0, cy - 12), Vector2(x1 - 140, cy - 12), INK, 5.0); line(Vector2(x0, cy + 12), Vector2(x1 - 140, cy + 12), INK, 5.0)
	var sx := x1 - 140.0
	line(Vector2(sx, cy - 12), Vector2(sx, cy + 12), Color(0.8, 0.15, 0.1), 5.0)
	for k in 6: dl(Vector2(sx, cy) + Vector2(cos(k * 1.05), sin(k * 1.05)) * 12.0, Vector2(sx, cy) + Vector2(cos(k * 1.05), sin(k * 1.05)) * 26.0, QCOL.power, 2.0)
	arrow(Vector2(x0 + 60, cy - 28), Vector2(x0 + 200, cy - 28), QCOL.current, 4.0); arrow(Vector2(x0 + 200, cy + 30), Vector2(x0 + 60, cy + 30), QCOL.current, 4.0)
	txt(Vector2(x0 + 20, cy + 50), "the cable's two cores touch at a spot: out along one, back along the other", DIM, 16, -1)

func p_per_metre(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.34; var cy := r.get_center().y
	dcirc(Vector2(cx, cy), 92.0, Color(0.55, 0.40, 0.25)); dcirc(Vector2(cx, cy), 30.0, Color(0.88, 0.80, 0.62)); darc(Vector2(cx, cy), 92.0, 0, TAU, 40, INK, 3.0, true)
	for k in 6: darc(Vector2(cx, cy), 40.0 + k * 8.0, 0.4, 5.6, 24, Color(0.35, 0.24, 0.14), 3.0, true)
	var tx := r.position.x + r.size.x * 0.58
	drect(Rect2(tx, cy - 22, 300, 44), Color(0.95, 0.84, 0.30), true); drect(Rect2(tx, cy - 22, 300, 44), INK, false, 2.0)
	for i in 21: dl(Vector2(tx + 15 * i, cy - 22), Vector2(tx + 15 * i, cy - (4 if i % 5 else -2)), INK, 2.0)
	txt(Vector2(tx + 150, cy + 44), "1 m", INK, 16, 0)
	tag(Vector2(cx, cy - 118), "%s Ω per metre of loop" % num(vf("opm", 0.36)), QCOL.resistance.darkened(0.1), 18)

## a galvanometer: a dial with its zero in the middle; needle -1..1
func galv(pt: Vector2, needle: float, label := "") -> void:
	var rr := 34.0
	dcirc(pt, rr, Color(0.96, 0.94, 0.88)); darc(pt, rr, 0, TAU, 32, INK, 2.5, true)
	for k in 5: var a := PI + PI * k / 4.0; dl(pt + Vector2(cos(a), sin(a)) * (rr - 8.0), pt + Vector2(cos(a), sin(a)) * (rr - 2.0), INK, 2.0)
	var ang := -PI * 0.5 + clampf(needle, -1.0, 1.0) * 1.05
	dl(pt + Vector2(0, 8), pt + Vector2(cos(ang), sin(ang)) * (rr - 6.0) + Vector2(0, 8), QCOL.current, 3.0, true); dot(pt + Vector2(0, 8), 4.0, INK)
	if label != "": txt(pt + Vector2(0, -(rr + 20)), label, DIM, 16, 0)

func _bridge(r: Rect2, jock_cm: float, needle: float, show_ratio := false) -> Dictionary:
	var x0 := r.position.x + r.size.x * 0.10; var x1 := r.end.x - r.size.x * 0.10; var w := x1 - x0
	# the ratio page has a second row of words under the wire (the two sides), so its wire stands higher
	var yw := r.end.y - (88.0 if show_ratio else 50.0)
	var yt := r.position.y + (72.0 if show_ratio else 84.0)
	drect(Rect2(x0, yw - 4, w, 8), QCOL.resistance, true); txt(Vector2(x0, yw + 26), "A", INK, 16, 0, true); txt(Vector2(x1, yw + 26), "B", INK, 16, 0, true)
	var jx := x0 + w * jock_cm / 100.0
	# the wire's name goes to the middle, or to the side away from the jockey's tag when that is near the middle
	var wx := x0 + w * 0.5 if absf(jx - (x0 + w * 0.5)) > 100.0 else x0 + w * 0.82
	txt(Vector2(wx, yw + 26), "100 cm wire", DIM, 16, 0)
	var xc := x0 + w * 0.5
	line(Vector2(x0, yw), Vector2(x0, yt), INK, 3.0); line(Vector2(x1, yw), Vector2(x1, yt), INK, 3.0)
	line(Vector2(x0, yt), Vector2(x0 + 30, yt), INK, 3.0); res(Vector2(x0 + 30, yt), Vector2(xc - 30, yt), pf("rKnown", 360.0), 70.0, true)
	line(Vector2(xc - 30, yt), Vector2(xc + 30, yt), INK, 3.0); res(Vector2(xc + 30, yt), Vector2(x1 - 30, yt), pf("rUnknown", 750.0), 70.0); line(Vector2(x1 - 30, yt), Vector2(x1, yt), INK, 3.0)
	vlab(Vector2((x0 + xc) * 0.5, yt - 28), "R  " + ohm(pf("rKnown", 360.0))); vlab(Vector2((xc + x1) * 0.5, yt - 28), "X  ?")
	dot(Vector2(xc, yt), 6.0, INK); txt(Vector2(xc, yt + 22), "C", INK, 16, 0, true)
	var gy := (yt + yw) * 0.5 + 2.0
	line(Vector2(xc, yt), Vector2(xc, gy - 40), INK, 3.0); galv(Vector2(xc, gy), needle); line(Vector2(xc, gy + 42), Vector2(xc, gy + 56), INK, 3.0)
	line(Vector2(xc, gy + 56), Vector2(jx, gy + 56), INK, 3.0); line(Vector2(jx, gy + 56), Vector2(jx, yw), INK, 3.0)
	dpoly(PackedVector2Array([Vector2(jx, yw - 4), Vector2(jx - 9, yw - 22), Vector2(jx + 9, yw - 22)]), Color(0.30, 0.31, 0.34))
	tag(Vector2(jx, yw + 26), "l = %s cm" % num(jock_cm), INK, 16)
	var cell_y := r.end.y - 4.0
	return {"x0": x0, "x1": x1, "yw": yw, "jx": jx, "yt": yt, "gy": gy}

func p_metre_bridge(r: Rect2) -> void:
	_bridge(Rect2(r.position, r.size - Vector2(0, 0)), 50.0, 0.0)
	txt(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 14), "a cell across A and B; the jockey slides on the wire", DIM, 16)

func p_null(r: Rect2) -> void:
	var l := cf("l", 50.0); var nd := rf("needle", 0.0)
	var mx := 1.0
	for st in demo.get("settings", []): mx = maxf(mx, absf(float(st.values.needle)))
	var b := _bridge(r, l, nd / mx)
	txt(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 14), "slide the jockey until the needle sits at zero", DIM, 16)

func p_ratio(r: Rect2) -> void:
	var kl := pf("balanceCm", 63.7)
	var b := _bridge(r, kl, 0.0, true)
	var jx: float = b.jx; var yw: float = b.yw
	bracket(Vector2(b.x0, yw + 50), Vector2(jx, yw + 50), QCOL.resistance, "", 1); bracket(Vector2(jx, yw + 50), Vector2(b.x1, yw + 50), QCOL.resistance, "", 1)
	txt(Vector2((b.x0 + jx) * 0.5, yw + 74), "R side: %s cm" % num(kl), INK, 16, 0, true); txt(Vector2((jx + b.x1) * 0.5, yw + 74), "X side: %s cm" % num(100.0 - kl), INK, 16, 0, true)
	txt(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 14), "balanced: the needle is at zero", OKC, 16, 0, true)

func p_box(r: Rect2) -> void:
	var bx := r.position.x + r.size.x * 0.06; var by := r.position.y + 70; var bw := r.size.x * 0.34; var bh := r.size.y - 150
	rrect(Rect2(bx, by, bw, bh), Color(0.62, 0.63, 0.66), INK, 3.0, 10.0)
	txt(Vector2(bx + bw * 0.5, by - 22), "a sealed box", INK, 16, 0, true)
	dot(Vector2(bx + bw, by + bh * 0.3), 8.0, INK); dot(Vector2(bx + bw, by + bh * 0.7), 8.0, INK)
	# the ghost inside
	var gx := bx + 26; var gy := by + bh * 0.5
	pack(Vector2(gx, gy + 36), Vector2(gx, gy - 36), 2, false); res(Vector2(gx + 50, by + 30), Vector2(gx + 50, by + 90), pf("rSeries", 1000.0), 50.0); res(Vector2(gx + 110, by + 30), Vector2(gx + 110, by + 90), pf("rAcross", 1000.0), 50.0)
	drect(Rect2(bx + 8, by + 8, bw - 16, bh - 16), Color(1, 1, 1, 0.15), true)
	txt(Vector2(bx + bw * 0.5, by + bh - 20), "(parts inside)", DIM, 16, 0)
	var ax := r.position.x + r.size.x * 0.52
	arrow(Vector2(ax, by + bh * 0.5), Vector2(ax + 70, by + bh * 0.5), INK, 5.0)
	var ex := r.position.x + r.size.x * 0.66; var ey := by + bh * 0.5
	pack(Vector2(ex, ey + 40), Vector2(ex, ey - 40), 1, false); res(Vector2(ex, ey - 40), Vector2(ex + 130, ey - 40), pf("rOut", 750.0), 70.0)
	line(Vector2(ex, ey - 40), Vector2(ex, ey - 40), INK, 3.0); line(Vector2(ex, ey + 40), Vector2(ex + 130, ey + 40), INK, 3.0)
	dot(Vector2(ex + 130, ey - 40), 7.0, INK); dot(Vector2(ex + 130, ey + 40), 7.0, INK)
	txt(Vector2(ex + 70, ey - 70), "one battery + one resistor", INK, 16, 0, true); txt(Vector2(ex + 65, ey + 72), "same two terminals", DIM, 16, 0, true)

func p_open_short(r: Rect2) -> void:
	for k in 2:
		var bx := r.position.x + r.size.x * (0.08 + 0.46 * k); var by := r.position.y + 80; var bw := r.size.x * 0.20; var bh := r.size.y - 180
		rrect(Rect2(bx, by, bw, bh), Color(0.62, 0.63, 0.66), INK, 3.0, 10.0)
		txt(Vector2(bx + bw * 0.5, by + bh * 0.5), "box", INK, 18, 0, true)
		var t1 := Vector2(bx + bw, by + bh * 0.25); var t2 := Vector2(bx + bw, by + bh * 0.75)
		dot(t1, 7.0, INK); dot(t2, 7.0, INK)
		if k == 0:
			var m := meter(Vector2(bx + bw + 130, by + bh * 0.5), "%s V" % num(vf("vopen", 3.4)), "voltage", 18); leads(m, t1, t2)
			txt(Vector2(bx + bw * 0.5, by + bh + 36), "nothing connected: open circuit", DIM, 16, 0)
		else:
			line(t1, t1 + Vector2(60, 0), INK, 3.0); line(t2, t2 + Vector2(60, 0), INK, 3.0)
			var m2 := meter(Vector2(bx + bw + 130, by + bh * 0.5), "%s mA" % num(vf("ishortMa", 0.9)), "current", 18)
			line(t1 + Vector2(60, 0), Vector2(m2.position.x, m2.get_center().y - 8), INK, 3.0); line(t2 + Vector2(60, 0), Vector2(m2.position.x, m2.get_center().y + 8), INK, 3.0)
			dots(PackedVector2Array([t1, t1 + Vector2(60, 0), t2 + Vector2(60, 0), t2]), QCOL.current, 4, 60.0)
			txt(Vector2(bx + bw * 0.5, by + bh + 36), "terminals shorted by the meter", DIM, 16, 0)

func p_copy(r: Rect2) -> void:
	var ld := cf("load", 0.0)
	var bx := r.position.x + r.size.x * 0.04; var by := r.position.y + 40   # two rows 130 apart: the lower row's meter (and its cords) must end inside the picture
	for k in 2:
		var y := by + k * 130.0
		var vv := rf("box", 3.4) if k == 0 else rf("copy", 3.4)
		if k == 0:
			rrect(Rect2(bx, y, 130, 110), Color(0.62, 0.63, 0.66), INK, 3.0, 8.0); txt(Vector2(bx + 65, y + 55), "box", INK, 18, 0, true)
		else:
			pack(Vector2(bx + 6, y + 80), Vector2(bx + 6, y + 30), 1, false); res(Vector2(bx + 6, y + 30), Vector2(bx + 120, y + 30), vf("rthKohm", 3.6) * 1000.0, 70.0); txt(Vector2(bx + 70, y + 8), "copy: %s" % ohm(vf("rthKohm", 3.6) * 1000.0), QCOL.resistance.darkened(0.1), 16, 0, true)
		var tx := bx + 150
		line(Vector2(bx + 130, y + 30), Vector2(tx, y + 30), INK, 3.0); line(Vector2(bx + 130, y + 80), Vector2(tx, y + 80), INK, 3.0)
		if ld > 0.0: line(Vector2(tx, y + 30), Vector2(tx + 40, y + 30), INK, 3.0); res(Vector2(tx + 40, y + 30), Vector2(tx + 40, y + 80), ld, 50.0); line(Vector2(tx, y + 80), Vector2(tx + 40, y + 80), INK, 3.0)
		var m := meter(Vector2(tx + 150, y + 55), "%s V" % num(vv), "voltage", 18); leads(m, Vector2(tx, y + 30), Vector2(tx, y + 80))
	txt(Vector2(bx + 250, by - 26), "the same meter on the box and on its copy", DIM, 16, 0)

func _wire_amber(x0: float, x1: float, y: float) -> void:
	for i in 40:
		var f := i / 40.0; drect(Rect2(lerpf(x0, x1, f), y - 5, (x1 - x0) / 40.0 + 1.0, 10), QCOL.voltage.lerp(SLATE, f), true)
	for i in 11:
		var x := lerpf(x0, x1, i / 10.0); dl(Vector2(x, y + 7), Vector2(x, y + 15 if i % 5 == 0 else y + 12), DIM, 2.0)

func p_gradient(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.28; var x1 := r.end.x - r.size.x * 0.06; var yw := r.end.y - 70
	_wire_amber(x0, x1, yw)
	txt(Vector2(x0, yw + 34), "A", INK, 16, 0, true); txt(Vector2(x1, yw + 34), "B", INK, 16, 0, true); txt(Vector2((x0 + x1) * 0.5, yw + 34), "ticks every 10 cm", DIM, 16, 0)
	var yt := r.position.y + 70
	line(Vector2(x0, yw), Vector2(x0, yt), INK, 3.0); line(Vector2(x1, yw), Vector2(x1, yt), INK, 3.0)
	var cxm := r.position.x + r.size.x * 0.12
	line(Vector2(x0, yt), Vector2(cxm + 50, yt), QCOL.voltage, 3.0)
	pack(Vector2(cxm - 5, yt + 70), Vector2(cxm - 5, yt - 0), 2, false)
	res(Vector2(cxm + 55, yt), Vector2(cxm + 155, yt), pf("rheostat", 3.6), 80.0); dl(Vector2(cxm + 80, yt - 34), Vector2(cxm + 120, yt - 6), INK, 3.0, true)
	line(Vector2(cxm + 155, yt), Vector2(x1, yt), INK, 3.0)
	txt(Vector2(cxm + 105, yt - 46), "rheostat", QCOL.resistance.darkened(0.1), 16, 0, true); txt(Vector2(cxm + 14, yt + 44), "driver %s V" % num(pf("driverV", 2.4)), QCOL.voltage.darkened(0.3), 16, -1, true)
	var jx := lerpf(x0, x1, 0.62)
	var m := meter(Vector2((x0 + x1) * 0.5, yw - 80), "A to l", "voltage", 17); leads(m, Vector2(x0, yw - 6), Vector2(jx, yw - 6))
	dpoly(PackedVector2Array([Vector2(jx, yw - 6), Vector2(jx - 8, yw - 20), Vector2(jx + 8, yw - 20)]), Color(0.30, 0.31, 0.34))
	txt(Vector2((x0 + x1) * 0.5, yt + 22), "the same volts in every centimetre: %s V/cm" % num(vf("gradient", 0.018)), QCOL.voltage.darkened(0.35), 16, 0, true)

func p_pot_balance(r: Rect2) -> void:
	var l := cf("l", 50.0)
	var x0 := r.position.x + r.size.x * 0.10; var x1 := r.end.x - r.size.x * 0.10; var yw := r.end.y - 60
	_wire_amber(x0, x1, yw)
	txt(Vector2(x0, yw + 34), "A", INK, 16, 0, true); txt(Vector2(x1, yw + 34), "B", INK, 16, 0, true)
	var jx := lerpf(x0, x1, l / 100.0)
	dpoly(PackedVector2Array([Vector2(jx, yw - 6), Vector2(jx - 9, yw - 22), Vector2(jx + 9, yw - 22)]), Color(0.30, 0.31, 0.34)); tag(Vector2(jx, yw + 34), "%s cm" % num(l), INK, 16)
	var yt := r.position.y + 50
	pack(Vector2(x0 - 14, yw - 60), Vector2(x0 - 14, yt + 40), 2, false); txt(Vector2(x0 + 6, yt + 8), "driver %s V" % num(pf("driverV", 2.4)), QCOL.voltage.darkened(0.3), 16, -1, true)
	line(Vector2(x0 - 14, yw - 60), Vector2(x0 - 14, yw), SLATE, 3.0); line(Vector2(x0 - 14, yw), Vector2(x0, yw), SLATE, 3.0)
	# the test cell, its + to A, − through the galvanometer to the jockey; the switch puts a resistor across it
	var tx := r.position.x + r.size.x * 0.48
	pack(Vector2(tx, yt + 110), Vector2(tx, yt + 50), 1, false); txt(Vector2(tx + 36, yt + 80), "test cell %s V" % num(pf("cellV", 1.2)), QCOL.voltage.darkened(0.3), 16, -1, true)
	line(Vector2(tx, yt + 50), Vector2(x0, yt + 50), INK, 3.0); line(Vector2(x0, yt + 50), Vector2(x0, yw), INK, 3.0)
	galv(Vector2(tx - 90, yt + 112), 0.0, "galvanometer"); line(Vector2(tx, yt + 110), Vector2(tx - 55, yt + 118), INK, 3.0); line(Vector2(tx - 125, yt + 118), Vector2(jx, yt + 118), INK, 3.0); line(Vector2(jx, yt + 118), Vector2(jx, yw - 22), INK, 3.0)
	txt(Vector2(tx + 12, yt - 4), "the jockey finds the point", DIM, 16, -1); txt(Vector2(tx + 12, yt + 24), "where the needle rests", DIM, 16, -1)

func p_pot_lengths(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.08; var x1 := r.end.x - r.size.x * 0.08; var w := x1 - x0
	var l1 := vf("l1", 64.8); var l2 := vf("l2", 59.4)
	for k in 2:
		var y := r.position.y + 90 + k * 130.0; var ll := l1 if k == 0 else l2
		_wire_amber(x0, x1, y)
		var jx := x0 + w * ll / 100.0
		bracket(Vector2(x0, y - 30), Vector2(jx, y - 30), QCOL.voltage, "", -1)
		txt(Vector2(x0 + (jx - x0) * 0.5, y - 62), ("balanced on the test cell alone: %s cm" if k == 0 else "balanced with the resistor across it: %s cm") % num(ll), INK, 16, 0, true)
		dpoly(PackedVector2Array([Vector2(jx, y - 6), Vector2(jx - 8, y - 20), Vector2(jx + 8, y - 20)]), Color(0.30, 0.31, 0.34))
	txt(Vector2(r.position.x + r.size.x * 0.5, r.end.y - 20), "volts along the wire are in proportion to length", DIM, 16, 0)
