class_name PrimerC5
extends PrimerC4
## Chapter 5 pictures (Switches and Gain): the bipolar transistor as a switch, the coil's kick and its diode, the MOSFET, logic levels and gates, bias and
## coupling, the common-emitter stage and its gain, transconductance.

func hres(a: Vector2, b: Vector2, ohms: float, label := "", body := 56.0, hl := false) -> void:
	res(a, b, ohms, body, hl)
	if label != "": vlab((a + b) * 0.5 + Vector2(0, 28), label)

func p_npn(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.28; var cy := r.get_center().y - 10
	# the black body, flat face to you, its top rounded; three legs E B C (round 4: the half-round and a polygon left pale slivers)
	var body := Color(0.12, 0.12, 0.13)
	rrect(Rect2(cx - 56, cy - 100, 112, 90), body, body, 0.0, 34.0); drect(Rect2(cx - 56, cy - 40, 112, 60), body, true)
	line(Vector2(cx - 40, cy - 66), Vector2(cx + 40, cy - 66), Color(0.30, 0.30, 0.32), 2.0)
	for i in 3:
		var x := cx - 40 + 40 * i; line(Vector2(x, cy + 20), Vector2(x, cy + 90), INK, 4.0); txt(Vector2(x, cy + 112), ["E", "B", "C"][i], INK, 18, 0, true)
	# the symbol, larger; the two currents drawn beside it, not through it (round 4: "small" and "big" sat on the symbol)
	var sx := r.position.x + r.size.x * 0.58; var sy := cy - 10
	var T := npn(Vector2(sx, sy), 50.0)
	txt(T.b + Vector2(-12, 14), "B", INK, 16, 1, true); txt(T.c + Vector2(-14, 4), "C", INK, 16, 1, true); txt(T.e + Vector2(-14, -4), "E", INK, 16, 1, true)
	arrow(T.b + Vector2(-80, -26), T.b + Vector2(-14, -26), QCOL.current, 3.0, 9.0); txt(T.b + Vector2(-47, -50), "small", QCOL.current.darkened(0.25), 16, 0, true)
	arrow(Vector2(T.c.x + 40, T.c.y + 4), Vector2(T.e.x + 40, T.e.y - 4), QCOL.current, 8.0, 16.0); txt(Vector2(T.c.x + 60, sy), "big", QCOL.current.darkened(0.25), 18, -1, true)

func p_saturation(r: Rect2) -> void:
	var rb := cf("rb", 16000.0); var ib := rf("ib", 0.1); var ic := rf("ic", 20.0); var vce := rf("vce", 6.0)
	var sat: bool = flags.has("saturated")
	var cx := r.position.x + r.size.x * 0.52; var cy := r.position.y + clampf(r.size.y * 0.5 + 58.0, 198.0, 260.0)
	var T := npn(Vector2(cx, cy), 28.0)
	var top: Vector2 = T.c + Vector2(0, -60); line(T.c, top, INK, 3.0)
	line(top, Vector2(top.x, top.y - 12), QCOL.voltage, 3.0); vres(top.x, top.y - 12, top.y - 82, pf("rLoad", 160.0), false, 54.0); txt(Vector2(top.x + 44, top.y - 47), "load " + ohm(pf("rLoad", 160.0)), QCOL.resistance.darkened(0.1), 16, -1, true)
	txt(Vector2(top.x + 10, top.y - 100), "%s V" % num(pf("vcc", 14.4)), QCOL.voltage.darkened(0.3), 16, -1, true)
	line(T.e, T.e + Vector2(0, 30), SLATE, 3.0); gnd(T.e + Vector2(0, 30))
	var bx: Variant = T.b.x - 150.0
	line(T.b, Vector2(bx + 40, T.b.y), INK, 3.0); res(Vector2(bx + 40, T.b.y), Vector2(bx - 60, T.b.y), rb, 70.0, true); txt(Vector2(bx - 10, T.b.y - 30), ohm(rb), QCOL.resistance.darkened(0.1), 16, 0, true)
	var ctl_s := "%s V" % num(pf("ctl", 3.6))   # round 2: never left of the picture on a narrow card (1280x800)
	txt(Vector2(maxf(bx - 66, r.position.x + tw(ctl_s) + 8), T.b.y), ctl_s, QCOL.voltage.darkened(0.3), 16, 1, true)
	arrow(Vector2(T.b.x - 70, T.b.y - 16), Vector2(T.b.x - 20, T.b.y - 16), QCOL.current, 2.0 + clampf(ib * 8.0, 0.0, 6.0), 9.0); txt(Vector2(T.b.x - 46, T.b.y - 38), "%s mA" % num(ib), QCOL.current.darkened(0.25), 16, 0, true)
	arrow(Vector2(T.c.x + 26, T.c.y - 40), Vector2(T.c.x + 26, T.c.y + 30), QCOL.current, 2.0 + clampf(ic / 12.0, 0.0, 8.0), 12.0); txt(Vector2(T.c.x + 40, T.c.y - 6), "%s mA" % num(ic), QCOL.current.darkened(0.25), 16, -1, true)
	bracket(Vector2(T.c.x + 120, T.c.y), Vector2(T.e.x + 120, T.e.y), QCOL.voltage, "%s V" % num(vce), 1)
	if sat: tag(Vector2(cx + 110, r.end.y - 22), "fully on: saturated", QCOL.power.darkened(0.1), 17)
	glow(Vector2(cx, cy), 34.0, QCOL.temperature, clampf(rf("watts", 0.0) / 0.8, 0.0, 1.0))

func p_base_resistor(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.08; var cy := r.get_center().y
	rrect(Rect2(x0, cy - 70, 210, 140), Color(1, 1, 1, 0.18), DIM, 2.0, 8.0); txt(Vector2(x0 + 105, cy - 92), "the control pin", INK, 16, 0, true)
	pack(Vector2(x0 + 20, cy + 40), Vector2(x0 + 20, cy - 40), 1, false); txt(Vector2(x0 + 44, cy), "%s V" % num(pf("pinV", 3.6)), QCOL.voltage.darkened(0.3), 16, -1, true)
	line(Vector2(x0 + 20, cy - 40), Vector2(x0 + 100, cy - 40), INK, 3.0); res(Vector2(x0 + 100, cy - 40), Vector2(x0 + 210, cy - 40), pf("rPin", 360.0), 70.0); txt(Vector2(x0 + 160, cy - 14), "pin: " + ohm(pf("rPin", 360.0)), QCOL.resistance.darkened(0.1), 16, 0, true)
	var ry := cy - 40.0
	line(Vector2(x0 + 210, ry), Vector2(x0 + 260, ry), INK, 3.0); res(Vector2(x0 + 260, ry), Vector2(x0 + 400, ry), 0.0, 80.0); txt(Vector2(x0 + 330, ry - 30), "base resistor", QCOL.resistance.darkened(0.1), 16, 0, true)
	var T: Variant = npn(Vector2(x0 + 500, cy + 0), 28.0); line(Vector2(x0 + 400, ry), Vector2(x0 + 400, T.b.y), INK, 3.0); line(Vector2(x0 + 400, T.b.y), T.b, INK, 3.0)
	line(T.e, T.e + Vector2(0, 30), SLATE, 3.0); gnd(T.e + Vector2(0, 30))
	txt(Vector2(x0 + 340, cy + 100), "a tenth of the load current goes in at the base", DIM, 16, 0)

func p_kick(r: Rect2) -> void:
	var dio := cf("diode", 0.0) > 0.5; var peak := rf("peak", 15.0)
	var x := r.position.x + r.size.x * 0.28; var y0 := r.position.y + 60; var y1 := r.end.y - 50
	line(Vector2(x, y0), Vector2(x, y0 + 14), QCOL.voltage, 4.0); coil(Vector2(x, y0 + 14), Vector2(x, y1 - 70), QCOL.field)
	txt(Vector2(x - 30, (y0 + y1) * 0.5 - 34), "coil %s mH," % num(pf("lMh", 100.0)), QCOL.field.darkened(0.1), 16, 1, true); txt(Vector2(x - 30, (y0 + y1) * 0.5 - 6), ohm(pf("rCoil", 160.0)), QCOL.field.darkened(0.1), 16, 1, true)
	line(Vector2(x, y1 - 70), Vector2(x, y1 - 60), INK, 3.0); sw(Vector2(x, y1 - 60), Vector2(x, y1), false); gnd(Vector2(x, y1 + 4))
	txt(Vector2(x - 24, y1 - 30), "switch", INK, 16, 1, true); txt(Vector2(x + 14, y0 - 16), "%s V" % num(pf("supplyV", 14.4)), QCOL.voltage.darkened(0.3), 16, -1, true)
	if dio:
		var dx := x + 120.0
		line(Vector2(x, y0 + 20), Vector2(dx, y0 + 20), INK, 3.0); line(Vector2(x, y1 - 80), Vector2(dx, y1 - 80), INK, 3.0)
		diode(Vector2(dx, y1 - 80), Vector2(dx, y0 + 20)); txt(Vector2(dx + 36, (y0 + y1) * 0.5 - 20), "diode", INK, 16, -1, true)
		var rad := (y1 - 80 - y0 - 20) * 0.5
		dots(PackedVector2Array([Vector2(x, y0 + 20), Vector2(dx, y0 + 20), Vector2(dx, y1 - 80), Vector2(x, y1 - 80)]), QCOL.current, 6, 60.0)
	var bx := r.position.x + r.size.x * 0.70; var h := y1 - y0 - 30
	var lo := log(1.0); var hi := log(maxf(vf("peakNoDiode", 1620.0) * 1.2, 100.0))
	var frac := (log(maxf(peak, 1.0)) - lo) / (hi - lo)
	vbar(Vector2(bx, y1), h, frac, QCOL.voltage if not dio else QCOL.voltage.lightened(0.1), 56)
	txt(Vector2(bx, y1 - h - 50), "peak at switch-off", INK, 16, 0, true); tag(Vector2(bx, y1 - h * clampf(frac, 0.0, 1.0) - 22), "%s V" % num(peak), QCOL.voltage.darkened(0.3), 18)
	txt(Vector2(bx, y1 + 26), "(bar on a log scale)", DIM, 16, 0)

func p_flyback_loop(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.40; var cy := r.get_center().y - 10.0; var w := 200.0; var h := clampf(r.size.y * 0.30, 70.0, 110.0)
	var xl := cx - w; var xr := cx + w
	line(Vector2(xl, cy - h), Vector2(xr, cy - h), INK, 3.0); line(Vector2(xl, cy + h), Vector2(xr, cy + h), INK, 3.0)
	coil(Vector2(xl, cy + h), Vector2(xl, cy - h), QCOL.field); line(Vector2(xr, cy + h), Vector2(xr, cy + h - 10), INK, 3.0)
	diode(Vector2(xr, cy + h), Vector2(xr, cy - h)); line(Vector2(xl, cy - h), Vector2(xl, cy - h), INK, 3.0)
	var k := exp(-fposmod(t, 3.0) * 1.1)
	dots(PackedVector2Array([Vector2(xl, cy - h), Vector2(xr, cy - h), Vector2(xr, cy + h), Vector2(xl, cy + h)]), Color(QCOL.current, clampf(0.3 + k, 0.3, 1.0)), 8, 30.0 + 110.0 * k)
	txt(Vector2(cx, cy), "the current keeps circling, then fades", DIM, 16, 0)
	txt(Vector2(xl - 20, cy), "coil", QCOL.field.darkened(0.1), 16, 1, true); txt(Vector2(xr + 20, cy), "diode", INK, 16, -1, true)
	tag(Vector2(cx, cy + h + 34), "the voltage stays near %s V" % num(vf("clampedPeak", 15.0)), QCOL.voltage.darkened(0.3), 16)

func p_fet(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.26; var cy := r.get_center().y - 10
	drect(Rect2(cx - 54, cy - 70, 108, 100), Color(0.12, 0.12, 0.13), true); drect(Rect2(cx - 54, cy - 70, 108, 30), Color(0.55, 0.56, 0.60), true); dcirc(Vector2(cx, cy - 56), 8.0, PAPER)
	for i in 3: var x := cx - 36 + 36 * i; line(Vector2(x, cy + 30), Vector2(x, cy + 90), INK, 4.0); txt(Vector2(x, cy + 112), ["G", "D", "S"][i], INK, 18, 0, true)
	var sx := r.position.x + r.size.x * 0.56; var T := nmos(Vector2(sx, cy), 30.0)
	txt(T.g + Vector2(-14, 0), "G", INK, 16, 1, true); txt(T.d + Vector2(16, 0), "D", INK, 16, -1, true); txt(T.s + Vector2(16, 0), "S", INK, 16, -1, true)
	drect(Rect2(sx - 30 * 0.5 - 14, cy - 20, 3, 40), Color(1, 1, 1, 0.0), true)
	txt(Vector2(sx, cy - 76), "gate: a plate, a gap", QCOL.voltage.darkened(0.3), 16, 0, true)
	arrow(T.d + Vector2(-26, 10), T.s + Vector2(-26, -10), QCOL.current, 6.0, 14.0); txt(Vector2(T.d.x + 16, cy), "D to S", QCOL.current.darkened(0.25), 16, -1, true)
	txt(Vector2(sx + 120, cy - 40), "no steady current into the gate", DIM, 16, -1)

func p_fet_curve(r: Rect2) -> void:
	var g := cf("gate", 0.0); var ma := rf("ma", 0.0); var vds := rf("vds", 14.0); var w := rf("watts", 0.0)
	var cx := r.position.x + r.size.x * 0.40; var cy := r.position.y + clampf(r.size.y * 0.5 + 58.0, 198.0, 260.0)
	var T := nmos(Vector2(cx, cy), 28.0)
	var top: Vector2 = T.d + Vector2(0, -50); line(T.d, top, INK, 3.0); vres(top.x, top.y - 10, top.y - 80, pf("rLoad", 160.0), false, 50.0); line(top, Vector2(top.x, top.y - 10), INK, 3.0)
	txt(Vector2(top.x + 40, top.y - 46), "load " + ohm(pf("rLoad", 160.0)), QCOL.resistance.darkened(0.1), 16, -1, true); txt(Vector2(top.x + 8, top.y - 100), "%s V" % num(pf("vcc", 14.4)), QCOL.voltage.darkened(0.3), 16, -1, true)
	line(T.s, T.s + Vector2(0, 30), SLATE, 3.0); gnd(T.s + Vector2(0, 30))
	tag(T.g + Vector2(-70, -26), "gate %s V" % num(g), QCOL.voltage.darkened(0.3), 16)
	arrow(Vector2(T.d.x + 26, T.d.y - 30), Vector2(T.d.x + 26, T.s.y), QCOL.current, 2.0 + clampf(ma / 40.0, 0.0, 8.0), 12.0); txt(Vector2(T.d.x + 40, cy), "%s mA" % num(ma), QCOL.current.darkened(0.25), 16, -1, true)
	glow(Vector2(cx, cy), 36.0, QCOL.temperature, clampf(w / 0.5, 0.0, 1.0)); ring(Vector2(cx, cy), 44.0, Color(QCOL.power, clampf(w / 0.2, 0.15, 1.0)))
	txt(Vector2(r.position.x + 8, r.end.y - 44), "across the FET:", QCOL.voltage.darkened(0.3), 16, -1, true); txt(Vector2(r.position.x + 8, r.end.y - 16), "%s V" % num(vds), QCOL.voltage.darkened(0.3), 16, -1, true)

func p_fet_range(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.10; var x1 := r.position.x + r.size.x * 0.62; var yb := r.end.y - 70; var yt := r.position.y + 56
	axes_xy(x0, x1, yb, yt, yb)
	var vt := [vf("vtMin", 0.8), vf("vtTyp", 2.1), vf("vtMax", 3.0)]; var names := ["minimum", "typical", "maximum"]; var cols := [QCOL.voltage.lightened(0.2), QCOL.voltage, QCOL.voltage.darkened(0.25)]
	for k in 3:
		var pts := PackedVector2Array()
		for i in 61: var f := i / 60.0; var gv := f * 5.0; pts.append(Vector2(lerpf(x0, x1, f), yb - (yb - yt) * clampf(1.0 / (1.0 + exp(-(gv - vt[k]) * 3.5)), 0.0, 1.0)))
		poly(pts, cols[k], 3.5)
		var xt: float = lerpf(x0, x1, vt[k] / 5.0); line(Vector2(xt, yb), Vector2(xt, yb + 8), INK, 2.0); txt(Vector2(xt, yb + 26), "%s V" % num(vt[k]), INK, 16, 0)
		txt(Vector2(x1 - 8, yb - 86 + k * 30), "%s: %s V" % [names[k], num(vt[k])], cols[k].darkened(0.2), 16, 1, true)
	txt(Vector2((x0 + x1) * 0.5, yb + 56), "gate voltage", DIM, 16, 0); txt(Vector2(x0 + 6, yt - 14), "current", DIM, 16, -1)
	var gx := r.position.x + r.size.x * 0.78; var gy := r.get_center().y
	var T: Variant = nmos(Vector2(gx, gy), 24.0); line(T.g, T.g + Vector2(-50, 0), INK, 3.0); res(T.g + Vector2(-50, 0), T.g + Vector2(-50, 70), 0.0, 40.0); gnd(T.g + Vector2(-50, 76)); txt(Vector2(gx, gy + 100), "a gate with a resistor to GND", DIM, 16, 0)

func _lamp(pt: Vector2, on: bool) -> void:
	dcirc(pt, 10.0, Color(0.95, 0.80, 0.25) if on else Color(0.55, 0.52, 0.46)); darc(pt, 10.0, 0, TAU, 16, INK, 2.0, true)
	if on: glow(pt, 12.0, Color(0.95, 0.80, 0.25), 0.8)

func p_truth(r: Rect2) -> void:
	var gates := ["AND", "NOT", "NAND"]
	for k in 3:
		var x := r.position.x + r.size.x * (0.05 + 0.33 * k); var y := r.position.y + 40
		txt(Vector2(x + 70, y), gates[k], INK, 20, 0, true)
		var rows: Array = [[0, 0], [0, 1], [1, 0], [1, 1]] if k != 1 else [[0], [1]]
		for i in rows.size():
			var rr: Array = rows[i]; var yy := y + 44 + i * 44.0
			for j in rr.size(): _lamp(Vector2(x + 20 + j * 34, yy), rr[j] == 1)
			var o: int = (1 if (rr[0] == 1 and rr[rr.size() - 1] == 1) else 0) if k == 0 else (1 - rr[0] if k == 1 else (0 if (rr[0] == 1 and rr[1] == 1) else 1))
			arrow(Vector2(x + 20 + rr.size() * 34, yy), Vector2(x + 20 + rr.size() * 34 + 26, yy), DIM, 2.0, 8.0); _lamp(Vector2(x + 20 + rr.size() * 34 + 48, yy), o == 1)
	txt(Vector2(r.position.x + r.size.x * 0.5, r.end.y - 14), "lit means high", DIM, 16, 0)

func p_levels_fanout(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.10; var yb := r.end.y - 40; var yt := r.position.y + 40; var h := yb - yt
	line(Vector2(x0, yb), Vector2(x0, yt), DIM, 3.0); txt(Vector2(x0 - 8, yt), "supply", DIM, 16, 1); txt(Vector2(x0 - 8, yb), "0 V", DIM, 16, 1)
	drect(Rect2(x0 + 6, yb - h * 0.3, 150, h * 0.3), Color(RED_C, 0.18), true); txt(Vector2(x0 + 82, yb - h * 0.15), "counts as low", RED_C, 16, 0, true)
	drect(Rect2(x0 + 6, yt, 150, h * 0.3), Color(OKC, 0.18), true); txt(Vector2(x0 + 82, yt + h * 0.15), "counts as high", OKC, 16, 0, true)
	txt(Vector2(x0 + 82, (yt + yb) * 0.5), "no man's land", DIM, 16, 0)
	var ox := r.position.x + r.size.x * 0.50; var oy := r.get_center().y
	rrect(Rect2(ox - 60, oy - 36, 80, 72), Color(0.30, 0.34, 0.38), INK, 2.0, 6.0); txt(Vector2(ox - 20, oy), "output", Color(0.95, 0.95, 0.97), 16, 0, true)
	var n := int(pf("branches", 3.0))
	for i in n:
		var y := oy + (i - (n - 1) * 0.5) * 70.0
		line(Vector2(ox + 20, oy), Vector2(ox + 110, y), INK, 3.0); res(Vector2(ox + 110, y), Vector2(ox + 230, y), 0.0, 60.0); line(Vector2(ox + 230, y), Vector2(ox + 260, y), INK, 3.0); gnd(Vector2(ox + 260, y))
		arrow(Vector2(ox + 130, y - 20), Vector2(ox + 190, y - 20), QCOL.current, 3.0, 9.0)
	txt(Vector2(ox + 190, oy + (n * 0.5) * 70.0 + 10), "each input draws a little: %d inputs, one output" % n, DIM, 16, 0)

func p_diode_and(r: Rect2) -> void:
	var rail := pf("rail", 3.6); var a := cf("a", 0.25); var b := cf("b", 0.25)
	var cx := r.position.x + r.size.x * 0.30; var y0 := r.position.y + 50; var yp := r.position.y + 130
	line(Vector2(cx, y0), Vector2(cx, y0 + 10), QCOL.voltage, 3.0); vres(cx, y0 + 10, yp - 10, pf("rPull", 16000.0), false, 56.0); dot(Vector2(cx, yp), 7.0, INK)
	txt(Vector2(cx + 44, y0 + 56), "pull-up " + ohm(pf("rPull", 16000.0)), QCOL.resistance.darkened(0.1), 16, -1, true); txt(Vector2(cx + 8, y0 - 16), "rail %s V" % num(rail), QCOL.voltage.darkened(0.3), 16, -1, true)
	txt(Vector2(cx - 14, yp), "P", INK, 18, 1, true)
	for k in 2:
		var y := yp + 50 + k * 50.0; var vin := a if k == 0 else b
		line(Vector2(cx, yp), Vector2(cx, y), INK, 3.0); diode(Vector2(cx, y), Vector2(cx + 140, y)); txt(Vector2(cx + 190, y), "%s %s V" % ["A" if k == 0 else "B", num(vin)], QCOL.voltage.darkened(0.3), 17, -1, true)
	line(Vector2(cx, yp), Vector2(cx + 150, yp), QCOL.voltage.lerp(SLATE, 0.5), 3.0)
	tag(Vector2(cx + 280, yp), "P = %s V" % num(rf("p", 0.8)), QCOL.voltage.darkened(0.3), 20)
	txt(Vector2(cx + 280, yp - 36), "high only if both are high", DIM, 16, 0)

func p_transistor_not(r: Rect2) -> void:
	for k in 2:
		var cx := r.position.x + r.size.x * (0.22 + 0.50 * k); var cy := r.get_center().y + 20
		var T: Variant = npn(Vector2(cx, cy), 26.0); var top: Vector2 = T.c + Vector2(0, -50)
		line(T.c, top, INK, 3.0); vres(top.x, top.y - 10, top.y - 70, pf("rail", 3.6) * 0.0 + 0.0, false, 46.0); line(top, Vector2(top.x, top.y - 10), INK, 3.0); txt(Vector2(top.x + 36, top.y - 40), "pull-up", QCOL.resistance.darkened(0.1), 16, -1, true)
		line(T.e, T.e + Vector2(0, 26), SLATE, 3.0); gnd(T.e + Vector2(0, 26))
		dot(top, 6.0, INK); line(top, top + Vector2(70, 0), INK, 3.0); txt(top + Vector2(110, 0), "out: " + ("low" if k == 0 else "high"), OKC if k == 1 else RED_C, 17, 0, true)
		if k == 0: arrow(T.b + Vector2(-60, -16), T.b + Vector2(-14, -16), QCOL.current, 3.0, 9.0); txt(T.b + Vector2(-60, -38), "base current", QCOL.current.darkened(0.25), 16, 0, true); arrow(top + Vector2(-26, 10), T.e + Vector2(-26, -10), QCOL.current, 6.0, 12.0)
		else: txt(T.b + Vector2(-60, -22), "no base current", DIM, 16, 0, true)
		txt(Vector2(cx, r.end.y - 18), "the input is high: the transistor is on" if k == 0 else "the input is low: it is off", DIM, 16, 0)

func p_drops_add(r: Rect2) -> void:
	var n := 5; var x := r.position.x + r.size.x * 0.34; var y0 := r.position.y + 40; var y1 := r.end.y - 36; var step := (y1 - y0) / n
	for i in n:
		var ya := y0 + i * step
		diode(Vector2(x, ya + 4), Vector2(x, ya + step - 4))
		bracket(Vector2(x + 70, ya + 6), Vector2(x + 70, ya + step - 6), QCOL.voltage, "%s V" % num(vf("dropAt1ma", 0.6)), 1)
	bracket(Vector2(x - 90, y0 + 4), Vector2(x - 90, y1 - 4), QCOL.voltage.darkened(0.15), "about %s V in all (%d diodes)" % [num(vf("chain", 3.0)), n], -1)

func p_bias(r: Rect2) -> void:
	for k in 2:
		var x0 := r.position.x + r.size.x * (0.06 + 0.48 * k); var w := r.size.x * 0.40; var yc := r.get_center().y; var yb := r.end.y - 50; var yt := r.position.y + 54
		var base := yc if k == 0 else yc - 50.0
		line(Vector2(x0, yb), Vector2(x0 + w, yb), DIM, 2.0); line(Vector2(x0, yb), Vector2(x0, yt), DIM, 2.0)
		var yz := yb - (yb - yt) * (0.20 if k == 0 else 0.55)
		line(Vector2(x0, yz), Vector2(x0 + w, yz), Color(DIM, 0.6), 1.5); tag(Vector2(x0 + w, yz - 14), "0.65 V: it conducts", DIM, 16, 1)
		var pts := PackedVector2Array()
		var y_zero := yb - (yb - yt) * (0.12 if k == 0 else 0.50)
		for i in 121:
			var f := i / 120.0; var v := sin(f * TAU * 2.0 + t * 0.5) * (yb - yt) * 0.28
			var yy := y_zero - v
			if k == 0 and yy > y_zero: yy = y_zero
			pts.append(Vector2(x0 + w * f, clampf(yy, yt, yb)))
		poly(pts, QCOL.voltage, 4.0)
		txt(Vector2(x0 + w * 0.5, r.position.y + 22), "centred on 0 V: the lower half is cut off" if k == 0 else "riding on a steady level: all inside", INK, 16, 0, true)

func p_coupling(r: Rect2) -> void:
	var cy := r.get_center().y; var x0 := r.position.x + r.size.x * 0.06
	var T := npn(Vector2(x0 + 410, cy), 30.0)
	cap(Vector2(x0 + 150, T.b.y), Vector2(x0 + 260, T.b.y), QCOL.charge); line(Vector2(x0 + 260, T.b.y), T.b, INK, 3.0)
	line(Vector2(x0 + 60, T.b.y), Vector2(x0 + 150, T.b.y), INK, 3.0)
	poly(sine_pts(x0 - 20, x0 + 60, T.b.y, 14.0, 1.5, 0.0, 30), QCOL.voltage, 3.0)
	cap(Vector2(x0 + 530, T.c.y + 30), Vector2(x0 + 620, T.c.y + 30), QCOL.charge); line(Vector2(T.c.x, T.c.y), Vector2(T.c.x, T.c.y + 30), INK, 3.0); line(Vector2(T.c.x, T.c.y + 30), Vector2(x0 + 530, T.c.y + 30), INK, 3.0)
	txt(Vector2(x0 + 205, T.b.y - 40), "coupling capacitor", QCOL.charge.darkened(0.1), 16, 0, true); txt(Vector2(x0 + 575, T.c.y - 6), "coupling capacitor", QCOL.charge.darkened(0.1), 16, 0, true)
	txt(Vector2(x0 + 205, T.b.y + 40), "the steady level stops here, the wiggle passes", DIM, 16, 0)
	line(T.e, T.e + Vector2(0, 26), SLATE, 3.0); gnd(T.e + Vector2(0, 26)); line(T.c, T.c + Vector2(0, -60), QCOL.voltage, 3.0)

func p_stiff_divider(r: Rect2) -> void:
	var bf := cf("bf", 100.0)
	var cx := r.position.x + r.size.x * 0.46; var cy := r.get_center().y + 30
	var T := npn(Vector2(cx, cy), 28.0)
	var top: Vector2 = T.c + Vector2(0, -50); line(T.c, top, INK, 3.0); vres(top.x, top.y - 10, top.y - 80, pf("rc", 1600.0), false, 50.0); txt(Vector2(top.x + 40, top.y - 44), "RC " + ohm(pf("rc", 1600.0)), QCOL.resistance.darkened(0.1), 16, -1, true)
	var rail_y := top.y - 80.0; line(Vector2(top.x - 180, rail_y), Vector2(top.x, rail_y), QCOL.voltage, 4.0); txt(Vector2(top.x - 188, rail_y), "%s V" % num(pf("vcc", 14.4)), QCOL.voltage.darkened(0.3), 16, 1, true)
	var bx: Variant = T.b.x - 100.0
	line(Vector2(bx, rail_y), Vector2(bx, rail_y + 10), QCOL.voltage, 3.0); vres(bx, rail_y + 10, T.b.y - 20, pf("r1", 18000.0), false, 54.0); dot(Vector2(bx, T.b.y), 6.0, INK); line(Vector2(bx, T.b.y), T.b, INK, 3.0)
	vres(bx, T.b.y + 10, T.b.y + 96, pf("r2", 3600.0), false, 54.0); line(Vector2(bx, T.b.y), Vector2(bx, T.b.y + 10), INK, 3.0); gnd(Vector2(bx, T.b.y + 104))
	txt(Vector2(bx - 40, (rail_y + T.b.y) * 0.5), "R1 " + ohm(pf("r1", 18000.0)), QCOL.resistance.darkened(0.1), 16, 1, true); txt(Vector2(bx - 40, T.b.y + 56), "R2 " + ohm(pf("r2", 3600.0)), QCOL.resistance.darkened(0.1), 16, 1, true)
	vres(T.e.x, T.e.y, T.e.y + 56, pf("re", 360.0), false, 40.0); gnd(Vector2(T.e.x, T.e.y + 64)); txt(Vector2(T.e.x + 36, T.e.y + 30), "RE " + ohm(pf("re", 360.0)), QCOL.resistance.darkened(0.1), 16, -1, true)
	tag(Vector2(r.position.x + r.size.x * 0.84, r.position.y + 70), "gain %s" % num(bf), QCOL.gain.darkened(0.1), 18)
	tag(Vector2(r.position.x + r.size.x * 0.84, r.position.y + 114), "one resistor: IC %s mA" % num(rf("oneResistor", 1.0)), QCOL.current.darkened(0.25), 16); tag(Vector2(r.position.x + r.size.x * 0.84, r.position.y + 154), "with the divider: IC %s mA" % num(rf("divider", 1.0)), QCOL.current.darkened(0.25), 16)

func p_ce_stage(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.44; var cy := r.get_center().y + 30
	var T := npn(Vector2(cx, cy), 28.0)
	var top: Vector2 = T.c + Vector2(0, -50); line(T.c, top, INK, 3.0); vres(top.x, top.y - 10, top.y - 80, 0.0, false, 50.0); txt(Vector2(top.x + 40, top.y - 44), "RC", QCOL.resistance.darkened(0.1), 16, -1, true)
	line(Vector2(top.x - 40, top.y - 80), Vector2(top.x + 40, top.y - 80), QCOL.voltage, 4.0); line(T.e, T.e + Vector2(0, 30), SLATE, 3.0); gnd(T.e + Vector2(0, 30))
	poly(sine_pts(T.b.x - 150, T.b.x - 60, T.b.y, 10.0, 1.5, 0.0, 30), QCOL.voltage, 3.0); line(T.b + Vector2(-60, 0), T.b, INK, 3.0); txt(T.b + Vector2(-100, 30), "a small wiggle", DIM, 16, 0, true)
	poly(sine_pts(top.x + 90, top.x + 220, top.y, 36.0, 1.5, 0.5, 40), QCOL.voltage, 3.5); line(top, top + Vector2(90, 0), INK, 3.0); txt(Vector2(top.x + 160, top.y + 60), "a bigger, upside-down wiggle", DIM, 16, 0, true)

func p_re_gain(r: Rect2) -> void:
	var re := cf("re", 0.0); var gain := rf("gain", 100.0); var thd := rf("thd", 1.0)
	var cx := r.position.x + maxf(r.size.x * 0.34, 270.0); var cy := r.get_center().y + 30
	var T := npn(Vector2(cx, cy), 28.0)
	var top: Vector2 = T.c + Vector2(0, -50); line(T.c, top, INK, 3.0); vres(top.x, top.y - 10, top.y - 80, pf("rc", 1600.0), false, 50.0); txt(Vector2(top.x + 40, top.y - 44), "RC " + ohm(pf("rc", 1600.0)), QCOL.resistance.darkened(0.1), 16, -1, true)
	if re > 0.0: vres(T.e.x, T.e.y, T.e.y + 54, re, true, 40.0); gnd(Vector2(T.e.x, T.e.y + 62)); txt(Vector2(T.e.x + 36, T.e.y + 28), "RE " + ohm(re), QCOL.resistance.darkened(0.1), 16, -1, true)
	else: line(T.e, T.e + Vector2(0, 30), SLATE, 3.0); gnd(T.e + Vector2(0, 30)); txt(Vector2(T.e.x + 36, T.e.y + 14), "no RE: bypassed", DIM, 16, -1, true)
	poly(sine_pts(T.b.x - 150, T.b.x - 60, T.b.y, 8.0, 1.5, 0.0, 30), QCOL.voltage, 3.0); line(T.b + Vector2(-60, 0), T.b, INK, 3.0); txt(T.b + Vector2(-158, 0), "%s mV in" % num(pf("sigMv", 10.0)), DIM, 16, 1, true)
	var amp := clampf(gain * 1.1, 6.0, 56.0); var clip: bool = flags.has("clipped")
	var pts := PackedVector2Array()
	for i in 61: var yy := sin(float(i) / 60.0 * TAU * 1.5 + 0.5) * amp; pts.append(Vector2(top.x + 110.0 + 200.0 * i / 60.0, top.y - clampf(yy, -40.0, 40.0) if clip else top.y - yy))
	poly(pts, QCOL.voltage, 3.5)
	var bx := r.position.x + 90.0
	tag(Vector2(bx, r.end.y - 84), "gain × %s" % num(gain), QCOL.gain.darkened(0.15), 20); tag(Vector2(bx, r.end.y - 54), "distortion %s %%" % num(thd), DIM, 16)
	if clip: txt(Vector2(bx, r.end.y - 24), "clipped", RED_C, 18, 0, true)

func p_input_r(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.06; var cy := r.get_center().y - 20
	pack(Vector2(x0 + 20, cy + 40), Vector2(x0 + 20, cy - 40), 1, false); txt(Vector2(x0 + 46, cy), "source", DIM, 16, -1, true)
	line(Vector2(x0 + 20, cy - 40), Vector2(x0 + 100, cy - 40), INK, 3.0); res(Vector2(x0 + 100, cy - 40), Vector2(x0 + 230, cy - 40), 0.0, 80.0); txt(Vector2(x0 + 165, cy - 70), "its own resistance", QCOL.resistance.darkened(0.1), 16, 0, true)
	line(Vector2(x0 + 230, cy - 40), Vector2(x0 + 330, cy - 40), INK, 3.0); dot(Vector2(x0 + 330, cy - 40), 6.0, INK)
	var xs := [x0 + 330, x0 + 430, x0 + 530]; var names := ["bias R1", "bias R2", "base"]
	for k in 3:
		line(Vector2(xs[k], cy - 40), Vector2(xs[k], cy - 20), INK, 3.0); res(Vector2(xs[k], cy - 20), Vector2(xs[k], cy + 80), 0.0, 60.0); line(Vector2(xs[k], cy + 80), Vector2(xs[k], cy + 104), SLATE, 3.0); txt(Vector2(xs[k] + 38, cy + 30), names[k], DIM, 16, -1, true)
	line(Vector2(xs[0], cy - 40), Vector2(xs[2], cy - 40), INK, 3.0); line(Vector2(xs[0], cy + 104), Vector2(xs[2], cy + 104), SLATE, 3.0); gnd(Vector2(xs[1], cy + 104))
	txt(Vector2(x0 + 440, cy + 150), "side by side: one resistance to GND. With the source's own it is a divider.", DIM, 16, 0)

func p_labels(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.46; var cy := r.position.y + clampf(r.size.y * 0.5 + 48.0, 188.0, 260.0)
	var T := npn(Vector2(cx, cy), 32.0)
	var top: Vector2 = T.c + Vector2(0, -60); line(T.c, top, INK, 3.0); vres(top.x, top.y - 10, top.y - 60, 0.0, false, 50.0); txt(Vector2(top.x + 40, top.y - 36), "RC", QCOL.resistance.darkened(0.1), 17, -1, true)
	line(Vector2(top.x - 180, top.y - 60), Vector2(top.x + 40, top.y - 60), QCOL.voltage, 4.0); txt(Vector2(top.x - 180, top.y - 82), "VCC", QCOL.voltage.darkened(0.3), 17, -1, true)
	var bx: Variant = T.b.x - 110.0; line(T.b, Vector2(bx, T.b.y), INK, 3.0); res(Vector2(bx, T.b.y), Vector2(bx - 100, T.b.y), 0.0, 60.0); txt(Vector2(bx - 50, T.b.y - 28), "RB", QCOL.resistance.darkened(0.1), 17, 0, true)
	line(Vector2(bx - 100, T.b.y), Vector2(bx - 100, top.y - 60), QCOL.voltage, 3.0); line(Vector2(bx - 100, top.y - 60), Vector2(top.x - 180, top.y - 60), QCOL.voltage, 3.0)
	line(T.e, T.e + Vector2(0, 30), SLATE, 3.0); gnd(T.e + Vector2(0, 30))
	arrow(Vector2(T.b.x - 70, T.b.y - 14), Vector2(T.b.x - 22, T.b.y - 14), QCOL.current, 3.0, 9.0); txt(Vector2(T.b.x - 46, T.b.y - 38), "IB", QCOL.current.darkened(0.25), 18, 0, true)
	arrow(Vector2(T.c.x + 30, T.c.y - 44), Vector2(T.c.x + 30, T.c.y + 20), QCOL.current, 5.0, 12.0); txt(Vector2(T.c.x + 44, T.c.y - 12), "IC", QCOL.current.darkened(0.25), 18, -1, true)
	bracket(Vector2(T.b.x - 130, T.b.y + 8), Vector2(T.b.x - 130, T.e.y), QCOL.voltage, "VBE", -1); bracket(Vector2(T.c.x + 110, T.c.y), Vector2(T.e.x + 110, T.e.y), QCOL.voltage, "VCE", 1)

func p_gm(r: Rect2) -> void:
	var gmv := rf("gm", 50.0); var ic := cf("ic", 1.6)
	var x0 := r.position.x + r.size.x * 0.46; var x1 := r.end.x - r.size.x * 0.04; var yb := r.end.y - 50; var yt := r.position.y + 40
	line(Vector2(x0, yb), Vector2(x1, yb), DIM, 2.0); line(Vector2(x0, yb), Vector2(x0, yt), DIM, 2.0)
	var pts := PackedVector2Array(); var f := func(u: float) -> float: return exp((u - 1.0) * 5.0)
	for i in 61: var u := i / 60.0; pts.append(Vector2(lerpf(x0, x1, u), yb - (yb - yt) * f.call(u)))
	poly(pts, QCOL.current, 4.0)
	var icmax := 3.6; var up := clampf(1.0 + log(ic / icmax) / 5.0, 0.1, 1.0)
	var p := Vector2(lerpf(x0, x1, up), yb - (yb - yt) * f.call(up)); dot(p, 8.0, INK)
	var slope: float = 5.0 * f.call(up) * (yb - yt) / (x1 - x0) * 1.0
	var d := Vector2(1.0, -slope).normalized() * 90.0; line(p - d, p + d, QCOL.gain, 3.5)
	sketch(Vector2(x1, yt - 12))
	txt(Vector2(x0 + 12, yt + 10), "collector current", DIM, 16, -1); txt(Vector2((x0 + x1) * 0.5, yb + 30), "base-emitter voltage", DIM, 16, 0)
	tag(p + Vector2(-20, -40), "gm %s mA/V" % num(gmv) if gmv < 1000.0 else "gm %s" % num(gmv), QCOL.gain.darkened(0.15), 17, 1)
	var cx := r.position.x + r.size.x * 0.24; var cy := r.get_center().y
	var T: Variant = npn(Vector2(cx, cy), 28.0); line(T.c, T.c + Vector2(0, -34), INK, 3.0); line(T.e, T.e + Vector2(0, 30), SLATE, 3.0); gnd(T.e + Vector2(0, 30))
	poly(sine_pts(T.b.x - 90, T.b.x - 40, T.b.y, 8.0, 1.0, 0.0, 24), QCOL.voltage, 3.0); line(T.b + Vector2(-40, 0), T.b, INK, 3.0); txt(Vector2(maxf(T.b.x - 40, r.position.x + 62), T.b.y + 36), "a small wiggle", DIM, 16, 0, true)
	txt(Vector2(x0 - 12, T.c.y - 42), "rests at %s mA" % num(ic), QCOL.current.darkened(0.25), 16, 1, true)
