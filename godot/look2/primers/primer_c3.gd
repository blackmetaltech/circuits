class_name PrimerC3
extends PrimerC2
## Chapter 3 pictures (Charge): plates and charge, filling, the time constant, a probe as a load, thresholds and bounce, the coil and the relay,
## capacitors in a row and side by side, stored energy.

## a capacitor drawn as two facing plates at centre pt (width w, gap g), n violet + signs on the top plate and n - signs on the bottom
func plates(pt: Vector2, w: float, gap: float, n := 0, thick := 8.0, col := QCOL.charge) -> void:
	drect(Rect2(pt.x - w * 0.5, pt.y - gap * 0.5 - thick, w, thick), INK, true); drect(Rect2(pt.x - w * 0.5, pt.y + gap * 0.5, w, thick), INK, true)
	for k in n:
		var x := pt.x - w * 0.5 + w * (k + 0.5) / float(maxi(n, 1))
		var up := 28.0 if (k % 2 == 1 and w / float(maxi(n, 1)) < 26.0) else 0.0   # signs closer than 26 px stagger onto a second row, none dropped
		txt(Vector2(x, pt.y - gap * 0.5 - thick - 14 - up), "+", col, 20, 0, true); txt(Vector2(x, pt.y + gap * 0.5 + thick + 14 + up), "−", col.lerp(QCOL.field, 0.5), 20, 0, true)

func p_plates(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.46; var cy := r.get_center().y
	var n := 2 + int(fposmod(t * 1.2, 5.0))   # the + signs gather, one more at a time
	plates(Vector2(cx, cy), 200.0, 70.0, n, 10.0)
	var yt := cy - 35.0 - 10.0; var yb := cy + 35.0 + 10.0
	var bx := r.position.x + r.size.x * 0.12
	line(Vector2(cx, yt), Vector2(cx, yt - 50), INK, 3.0); line(Vector2(cx, yt - 50), Vector2(bx, yt - 50), QCOL.voltage, 3.0); line(Vector2(bx, yt - 50), Vector2(bx, cy - 40), QCOL.voltage, 3.0)
	pack(Vector2(bx, cy + 40), Vector2(bx, cy - 40), 2, false)
	line(Vector2(bx, cy + 40), Vector2(bx, yb + 50), SLATE, 3.0); line(Vector2(bx, yb + 50), Vector2(cx, yb + 50), SLATE, 3.0); line(Vector2(cx, yb + 50), Vector2(cx, yb), INK, 3.0)
	dots(PackedVector2Array([Vector2(bx, cy - 40), Vector2(bx, yt - 50), Vector2(cx, yt - 50), Vector2(cx, yt)]), QCOL.current, 4, 60.0)
	dots(PackedVector2Array([Vector2(cx, yb), Vector2(cx, yb + 50), Vector2(bx, yb + 50), Vector2(bx, cy + 40)]), QCOL.current, 4, 60.0)
	txt(Vector2(cx + 120, cy), "no current across the gap", DIM, 16, -1)
	txt(Vector2(bx - 28, cy), "%s V" % num(pf("packV", 4.8)), QCOL.voltage.darkened(0.3), 16, 1, true)
	var sx := r.position.x + r.size.x * 0.84
	cap(Vector2(sx - 40, cy - 70), Vector2(sx + 40, cy - 70), QCOL.charge); txt(Vector2(sx, cy - 28), "symbol", DIM, 16, 0)
	var ey := cy + 50.0
	rrect(Rect2(sx - 22, ey, 44, 70), Color(0.30, 0.34, 0.50), INK, 2.0, 8.0); drect(Rect2(sx + 12, ey + 4, 8, 62), Color(0.80, 0.82, 0.88), true)
	line(Vector2(sx - 8, ey + 70), Vector2(sx - 8, ey + 100), INK, 3.0); line(Vector2(sx + 8, ey + 70), Vector2(sx + 8, ey + 90), INK, 3.0); txt(Vector2(sx - 32, ey + 36), "electrolytic", DIM, 16, 1)

func p_fill(r: Rect2) -> void:
	var cuf := cf("c", 39.0); var vend := rf("vEnd", 1.0)
	var cx := r.position.x + r.size.x * 0.34; var cy := r.get_center().y
	var vmax := 5.0
	for st in demo.get("settings", []): vmax = maxf(vmax, float(st.values.vEnd))
	var n := clampi(int(round(vend / vmax * 8.0)), 1, 8)
	plates(Vector2(cx, cy), 190.0, 60.0, n, 10.0)
	line(Vector2(cx, cy - 40), Vector2(cx, cy - 100), INK, 3.0); line(Vector2(cx, cy + 40), Vector2(cx, cy + 100), SLATE, 3.0)
	arrow(Vector2(cx - 40, cy - 112), Vector2(cx + 40, cy - 112), QCOL.current, 5.0); txt(Vector2(cx, cy - 138), "a steady %s mA in" % num(pf("ma", 5.0)), QCOL.current.darkened(0.25), 16, 0, true)
	txt(Vector2(cx, cy + 128), uf(cuf), QCOL.charge.darkened(0.1), 18, 0, true)
	var bx := r.position.x + r.size.x * 0.70; var h := r.size.y - 130; var base := Vector2(bx, r.end.y - 50)
	vbar(base, h, vend / vmax, QCOL.voltage, 40); txt(Vector2(bx, base.y - h - 22), "after %s s" % num(vf("seconds", 0.5)), QCOL.time.darkened(0.0), 16, 0, true)
	tag(Vector2(bx, base.y + 28), "%s V" % num(vend), QCOL.voltage.darkened(0.3), 18)

func p_electrolytic(r: Rect2) -> void:
	for k in 2:
		var cx := r.position.x + r.size.x * (0.26 + 0.40 * k); var top := r.position.y + 54
		var bulge := k == 1
		rrect(Rect2(cx - 50, top + 10, 100, 130), Color(0.20, 0.26, 0.46), INK, 3.0, 12.0)
		drect(Rect2(cx + 22, top + 14, 22, 122), Color(0.82, 0.84, 0.90), true)
		for i in 5: txt(Vector2(cx + 33, top + 30 + i * 24), "−", INK, 18, 0, true)
		if bulge:
			dpoly(PackedVector2Array([Vector2(cx - 50, top + 12), Vector2(cx - 38, top - 10), Vector2(cx, top - 22), Vector2(cx + 38, top - 10), Vector2(cx + 50, top + 12)]), Color(0.20, 0.26, 0.46))
			dl(Vector2(cx - 22, top + 6), Vector2(cx + 4, top - 18), INK, 3.0); dl(Vector2(cx + 4, top - 18), Vector2(cx - 4, top - 6), INK, 3.0); dl(Vector2(cx - 4, top - 6), Vector2(cx + 22, top - 20), INK, 3.0)
			txt(Vector2(cx, top + 172), "too much voltage: it bulges and splits", Color(0.72, 0.14, 0.08), 16, 0, true)
		else:
			txt(Vector2(cx - 12, top + 76), "%s V" % num(pf("ratedV", 35.0)), Color(0.92, 0.92, 0.95), 18, 0, true)
			txt(Vector2(cx, top + 176), "rated %s V: never more" % num(pf("ratedV", 35.0)), INK, 16, 0, true)
		line(Vector2(cx - 22, top + 140), Vector2(cx - 22, top + 160 + (14 if not bulge else 14)), INK, 3.0); line(Vector2(cx + 22, top + 140), Vector2(cx + 22, top + 150), INK, 3.0)
		if not bulge: txt(Vector2(cx - 30, top + 206), "+ long leg", INK, 16, 1); txt(Vector2(cx + 30, top + 206), "short leg −", INK, 16, -1)

## source, R, OUT, C to ground, drawn as a stack at cx; returns the OUT point
func rc_stack(cx: float, y0: float, y1: float, rr: float, cf_uf: float, vin_label := "", flow := 1.0) -> Vector2:
	var ym := y0 + (y1 - y0) * 0.50
	line(Vector2(cx, y0), Vector2(cx, y0 + 12), QCOL.voltage, 4.0); vres(cx, y0 + 12, ym - 10, rr, true, 60.0)
	line(Vector2(cx, ym - 10), Vector2(cx, ym), INK, 4.0); dot(Vector2(cx, ym), 6.0, INK)
	line(Vector2(cx, ym), Vector2(cx, ym + 12), INK, 4.0); cap(Vector2(cx, ym + 12), Vector2(cx, y1 - 18), QCOL.charge)
	line(Vector2(cx, y1 - 18), Vector2(cx, y1), SLATE, 4.0); gnd(Vector2(cx, y1)); dot(Vector2(cx, y0), 7.0, QCOL.voltage)
	if vin_label != "": txt(Vector2(cx + 12, y0 - 20), vin_label, QCOL.voltage.darkened(0.3), 16, -1, true)
	vlab(Vector2(cx + 50, (y0 + ym) * 0.5), ohm(rr)); txt(Vector2(cx + 38, (ym + y1) * 0.5), uf(cf_uf), QCOL.charge.darkened(0.1), 16, -1, true)
	txt(Vector2(cx + 12, ym - 4), "OUT", INK, 16, -1, true)
	if flow != 0.0:
		var k := exp(-fposmod(t, 4.0) * 0.8)   # the current is big at first and fades
		dots(PackedVector2Array([Vector2(cx, y0 + 10), Vector2(cx, ym + 20)]), QCOL.current, 6, 140.0 * k + 8.0)
		arrow(Vector2(cx - 36, y0 + 30), Vector2(cx - 36, y0 + 30 + 60.0 * k + 8.0), QCOL.current, 3.0 + 3.0 * k, 9.0)
	return Vector2(cx, ym)

func p_rc_curve(r: Rect2) -> void:
	var o := rc_stack(r.position.x + r.size.x * 0.40, r.position.y + 50, r.end.y - 30, pf("rOhm", 36000.0), pf("cUf", 10.0), "IN  %s V" % num(pf("vin", 4.8)))
	txt(Vector2(o.x - 60, r.end.y - 18), "a big current at first, less later", DIM, 16, 1)

func p_tau(r: Rect2) -> void:
	var rr := cf("r", 36000.0)
	var o := rc_stack(r.position.x + r.size.x * 0.22, r.position.y + 50, r.end.y - 30, rr, pf("cUf", 10.0), "IN  %s V" % num(pf("vin", 4.8)))
	var tau := rf("tau", 0.36); var tmax := 1.0
	for st in demo.get("settings", []): tmax = maxf(tmax, float(st.values.tau) * 3.0)
	var x0 := r.position.x + r.size.x * 0.50; var x1 := r.end.x - r.size.x * 0.08; var y := r.get_center().y + 20
	line(Vector2(x0, y), Vector2(x1, y), DIM, 3.0)
	for i in 4: line(Vector2(x0 + (x1 - x0) * i / 3.0, y - 6), Vector2(x0 + (x1 - x0) * i / 3.0, y + 6), DIM, 2.0)
	txt(Vector2((x0 + x1) * 0.5, y + 40), "time (s)", DIM, 16, 0)
	var tx := x0 + (x1 - x0) * clampf(tau / tmax, 0.0, 1.0)
	bracket(Vector2(x0, y - 40), Vector2(tx, y - 40), QCOL.time, "", -1); dot(Vector2(tx, y), 8.0, QCOL.voltage)
	txt(Vector2(tx, y - 74), "τ = %s s" % num(tau), INK, 18, 0, true)
	tag(Vector2(tx, y + 80), "%s V after τ" % num(rf("vTau", 3.0)), QCOL.voltage.darkened(0.3), 16)

func p_probe(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.44; var cy := r.get_center().y
	line(Vector2(r.position.x + r.size.x * 0.10, cy), Vector2(cx - 90, cy), QCOL.voltage, 4.0); dot(Vector2(cx - 90, cy), 7.0, QCOL.voltage); txt(Vector2(cx - 120, cy - 26), "OUT", INK, 16, 0, true)
	rrect(Rect2(cx - 80, cy - 46, 200, 92), Color(0.20, 0.22, 0.25), INK, 3.0, 10.0); txt(Vector2(cx + 20, cy - 70), "scope clip", INK, 16, 0, true)
	res(Vector2(cx - 50, cy), Vector2(cx + 100, cy), 0.0, 90.0)
	line(Vector2(cx + 120, cy), Vector2(cx + 190, cy), DIM, 3.0); gnd(Vector2(cx + 190, cy))
	for i in 8: dl(Vector2(cx - 50 + i * 20, cy + 24), Vector2(cx - 40 + i * 20, cy + 24), DIM, 2.0)
	txt(Vector2(cx + 20, cy + 74), "inside: %s MΩ to GND" % num(vf("rinMohm", 10.0)), QCOL.resistance.darkened(0.1), 18, 0, true)

func p_probe_load(r: Rect2) -> void:
	var rr := cf("r", 36000.0)
	var cx := r.position.x + r.size.x * 0.30; var y0 := r.position.y + 50; var y1 := r.end.y - 36
	var d := dstack(cx, y0, y1, rr, rr, "IN  %s V" % num(pf("vin", 4.8)))
	var ym: float = d.out.y
	line(Vector2(cx, ym), Vector2(cx + 120, ym), DIM, 2.0); res(Vector2(cx + 120, ym), Vector2(cx + 120, y1 - 14), 0.0, 60.0); line(Vector2(cx + 120, y1 - 14), Vector2(cx + 120, y1), DIM, 2.0); line(Vector2(cx, y1), Vector2(cx + 120, y1), DIM, 2.0)
	txt(Vector2(cx + 120, y1 + 26), "the probe: 10 MΩ", QCOL.resistance.darkened(0.1), 16, 0, true)
	var x0 := r.position.x + r.size.x * 0.66
	var w := rf("off", 2.4); var won := rf("on", 2.0)
	var vm := maxf(w, 0.1) * 1.15; var h := y1 - y0 - 40
	vbar(Vector2(x0, y1), h, w / vm, QCOL.voltage, 36); vbar(Vector2(x0 + 130, y1), h, won / vm, QCOL.voltage, 36)
	txt(Vector2(x0, y1 + 26), "probe off", INK, 16, 0, true); txt(Vector2(x0 + 130, y1 + 26), "probe on", INK, 16, 0, true)
	txt(Vector2(x0, y1 - h - 18), "%s V" % num(w), QCOL.voltage.darkened(0.3), 17, 0, true); txt(Vector2(x0 + 130, y1 - h - 18), "%s V" % num(won), QCOL.voltage.darkened(0.3), 17, 0, true)

func p_threshold(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.10; var x1 := r.position.x + r.size.x * 0.78; var yb := r.end.y - 50; var yt := r.position.y + 40
	var rail := pf("rail", 5.0); var th := pf("threshold", 2.5)
	var yth := yb - (yb - yt) * th / rail
	drect(Rect2(x0, yt, x1 - x0, yth - yt), Color(OKC, 0.10), true); drect(Rect2(x0, yth, x1 - x0, yb - yth), Color(RED_C, 0.08), true)
	line(Vector2(x0, yb), Vector2(x1, yb), DIM, 2.0); line(Vector2(x0, yb), Vector2(x0, yt), DIM, 2.0)
	for i in 14 + 1: dl(Vector2(x0 + (x1 - x0) * i / 15.0, yth), Vector2(x0 + (x1 - x0) * i / 15.0 + 10, yth), INK, 2.0)
	txt(Vector2(x0 + 6, yt + 16), "%s V rail" % num(rail), DIM, 16, -1)
	var pts := PackedVector2Array()
	for i in 121:
		var f := i / 120.0; var ph := f * 9.0 + t * 0.35
		var v := 0.5 + 0.42 * sin(ph) * cos(ph * 0.43 + 1.0)
		pts.append(Vector2(lerpf(x0, x1, f), yb - (yb - yt) * clampf(v, 0.05, 0.97)))
	poly(pts, QCOL.voltage, 4.0)
	txt(Vector2(x1 - 8, yth - 20), "half the rail: %s V" % num(th), INK, 16, 1)
	txt(Vector2(x0 + 60, (yt + yth) * 0.5), "high: 1", OKC, 18, 0, true); txt(Vector2(x0 + 60, (yth + yb) * 0.5), "low: 0", RED_C, 18, 0, true)
	rrect(Rect2(x1 + 50, yth - 36, 70, 72), Color(0.20, 0.22, 0.25), INK, 3.0, 6.0); txt(Vector2(x1 + 85, yth), "chip", Color(0.9, 0.9, 0.92), 16, 0, true)
const RED_C := Color(0.72, 0.14, 0.08)

## the bounce pattern: 1 until the press, then rapid jumps, then 0
func _bounce(f: float, press := 0.30) -> float:
	if f < press: return 1.0
	var u := (f - press) / 0.22
	if u >= 1.0: return 0.0
	return 1.0 if int(u * 7.0) % 2 == 0 else 0.0

func p_pullup_bounce(r: Rect2) -> void:
	var rail := pf("rail", 5.0)
	var xl := r.position.x + r.size.x * 0.10; var yr := r.position.y + 28
	line(Vector2(xl, yr), Vector2(xl + 300, yr), QCOL.voltage, 5.0); txt(Vector2(xl + 310, yr), "rail %s V" % num(rail), QCOL.voltage.darkened(0.3), 16, -1, true)
	var xp := xl + 120.0
	vres(xp, yr, yr + 76, pf("pullUp", 3900.0), false, 56.0); vlab(Vector2(xp + 60, yr + 40), "pull-up " + ohm(pf("pullUp", 3900.0)))
	dot(Vector2(xp, yr + 76), 6.0, INK); line(Vector2(xp, yr + 76), Vector2(xp + 90, yr + 76), INK, 3.0); txt(Vector2(xp + 98, yr + 76), "input", INK, 16, -1, true)
	line(Vector2(xp, yr + 76), Vector2(xp, yr + 94), INK, 3.0); sw(Vector2(xp, yr + 94), Vector2(xp, yr + 160), false); line(Vector2(xp, yr + 160), Vector2(xp, yr + 176), SLATE, 3.0); gnd(Vector2(xp, yr + 176))
	txt(Vector2(xp - 24, yr + 128), "button", INK, 16, 1, true)
	var tx0 := r.position.x + r.size.x * 0.48; var tx1 := r.end.x - r.size.x * 0.05; var yt := r.position.y + 100; var yb := r.end.y - 50
	line(Vector2(tx0, yb), Vector2(tx1, yb), DIM, 2.0); line(Vector2(tx0, yb), Vector2(tx0, yt), DIM, 2.0)
	var pts := PackedVector2Array()
	for i in 241: var f := i / 240.0; pts.append(Vector2(lerpf(tx0, tx1, f), lerpf(yb, yt, _bounce(f))))
	poly(pts, QCOL.voltage, 3.5)
	txt(Vector2((tx0 + tx1) * 0.5, yb + 26), "time", DIM, 16, 0); txt(Vector2(tx0 + 8, yt - 14), "input voltage", DIM, 16, -1)
	var pf0 := lerpf(tx0, tx1, 0.30)
	tag(Vector2(pf0 + 40, yt + 30), "the press: a burst of jumps", RED_C, 16, -1)

func p_debounce(r: Rect2) -> void:
	var rr := cf("r", 1600.0); var tau := rf("tau", 0.01)
	var xl := r.position.x + r.size.x * 0.06; var yr := r.position.y + 30
	line(Vector2(xl, yr), Vector2(xl + 200, yr), QCOL.voltage, 4.0)
	var xp := xl + 40.0; vres(xp, yr, yr + 60, pf("pullUp", 3900.0), false, 44.0); dot(Vector2(xp, yr + 60), 5.0, INK)
	line(Vector2(xp, yr + 60), Vector2(xp + 40, yr + 60), INK, 3.0); res(Vector2(xp + 40, yr + 60), Vector2(xp + 130, yr + 60), rr, 70.0, true); dot(Vector2(xp + 130, yr + 60), 5.0, INK)
	vlab(Vector2(xp + 85, yr + 34), ohm(rr)); cap(Vector2(xp + 130, yr + 60), Vector2(xp + 130, yr + 126), QCOL.charge); txt(Vector2(xp + 150, yr + 92), "%s nF" % num(pf("cNf", 100.0)), QCOL.charge.darkened(0.1), 16, -1, true)
	sw(Vector2(xp, yr + 60), Vector2(xp, yr + 126), false); gnd(Vector2(xp, yr + 140)); line(Vector2(xp, yr + 126), Vector2(xp, yr + 140), SLATE, 3.0)
	line(Vector2(xp, yr + 140), Vector2(xp + 130, yr + 140), SLATE, 3.0); gnd(Vector2(xp + 130, yr + 140))
	var tx0 := r.position.x + r.size.x * 0.46; var tx1 := r.end.x - r.size.x * 0.04; var yt := r.position.y + 60; var yb := r.end.y - 60
	line(Vector2(tx0, yb), Vector2(tx1, yb), DIM, 2.0); line(Vector2(tx0, yb), Vector2(tx0, yt), DIM, 2.0)
	var raw := PackedVector2Array(); var flt := PackedVector2Array(); var v := 1.0
	var w := (tx1 - tx0)
	var tspan := 0.9   # the picture's time window, in seconds
	var k := clampf(tspan / 240.0 / maxf(tau, 0.001), 0.0, 1.0)
	for i in 241:
		var f := i / 240.0; var b := _bounce(f)
		v += (b - v) * (1.0 - exp(-tspan / 240.0 / maxf(tau, 0.0005)))
		raw.append(Vector2(tx0 + w * f, lerpf(yb, yt, b))); flt.append(Vector2(tx0 + w * f, lerpf(yb, yt, v)))
	poly(raw, Color(QCOL.voltage, 0.35), 2.0); poly(flt, QCOL.voltage, 4.0)
	line(Vector2(tx0, lerpf(yb, yt, 0.5)), Vector2(tx1, lerpf(yb, yt, 0.5)), INK, 1.5)
	txt(Vector2(tx1, lerpf(yb, yt, 0.5) - 14), "threshold", DIM, 16, 1)
	txt(Vector2((tx0 + tx1) * 0.5, yb + 22), "time: the faint line is the raw bounce,", DIM, 16, 0); txt(Vector2((tx0 + tx1) * 0.5, yb + 50), "the bold line is what the chip sees", DIM, 16, 0)
	sketch(Vector2(tx1, yt - 22))

func p_two_paths(r: Rect2) -> void:
	for k in 2:
		var x0 := r.position.x + r.size.x * (0.04 + 0.50 * k); var w := r.size.x * 0.40; var yr := r.position.y + 54; var yb := r.end.y - 80
		line(Vector2(x0, yr), Vector2(x0 + w, yr), QCOL.voltage, 4.0); txt(Vector2(x0, yr - 22), "rail", QCOL.voltage.darkened(0.3), 16, -1, true)
		var xp := x0 + w * 0.2; var xc := x0 + w * 0.75
		vres(xp, yr, yr + 70, pf("pullUp", 3900.0), false, 50.0); vlab(Vector2(xp + 50, yr + 36), "pull-up")
		dot(Vector2(xp, yr + 70), 5.0, INK)
		line(Vector2(xp, yr + 70), Vector2(xc - 70, yr + 70), INK, 3.0); res(Vector2(xc - 70, yr + 70), Vector2(xc, yr + 70), 0.0, 52.0); txt(Vector2(xc - 35, yr + 46), "R", INK, 16, 0, true)
		cap(Vector2(xc, yr + 70), Vector2(xc, yb - 10), QCOL.charge); line(Vector2(xc, yb - 10), Vector2(xc, yb), SLATE, 3.0); line(Vector2(xp, yb), Vector2(xc, yb), SLATE, 3.0); gnd(Vector2(xc, yb))
		sw(Vector2(xp, yr + 70), Vector2(xp, yb), k == 0); gnd(Vector2(xp, yb))
		var path := PackedVector2Array([Vector2(xc, yr + 80), Vector2(xc, yr + 70), Vector2(xp, yr + 70), Vector2(xp, yb)]) if k == 0 else PackedVector2Array([Vector2(xp, yr + 6), Vector2(xp, yr + 70), Vector2(xc, yr + 70), Vector2(xc, yr + 110)])
		dots(path, QCOL.current, 6, 60.0)
		txt(Vector2(x0 + w * 0.5, yb + 40), "pressed: the capacitor empties through R" if k == 0 else "released: it fills through the pull-up and R", INK, 16, 0, true)

func p_relay(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.34; var cy := r.get_center().y + 20
	drect(Rect2(cx - 14, cy - 60, 28, 120), Color(0.50, 0.52, 0.56), true); drect(Rect2(cx - 14, cy - 60, 28, 120), INK, false, 2.0)
	for i in 8: darc(Vector2(cx, cy - 50 + i * 14), 26.0, -0.4, 3.5, 14, Color(0.72, 0.40, 0.18), 5.0, true)
	for k in 3:
		var rr := 54.0 + k * 22.0; darc(Vector2(cx, cy), rr, -PI * 0.5, PI * 0.5, 20, Color(QCOL.field, 0.55), 2.5, true); darc(Vector2(cx, cy), rr, PI * 0.5, PI * 1.5, 20, Color(QCOL.field, 0.55), 2.5, true)
	var pull := 0.5 + 0.5 * sin(t * 1.6)
	var hinge := Vector2(cx + 150, cy - 96); var tip := Vector2(cx - 10, cy - 96 + 10.0 * pull)
	dl(hinge, tip, Color(0.55, 0.56, 0.58), 12.0, true); dcirc(hinge, 6.0, INK); dcirc(tip, 6.0, Color(0.85, 0.7, 0.3))
	drect(Rect2(cx - 24, cy - 96 + 24, 28, 8), Color(0.85, 0.7, 0.3), true)
	txt(Vector2(cx + 150, cy - 130), "iron arm", INK, 16, 0, true); txt(Vector2(cx + 100, cy + 70), "magnetic field", QCOL.field.lightened(0.0), 16, -1, true)
	dots(PackedVector2Array([Vector2(cx - 120, cy + 70), Vector2(cx - 40, cy + 70), Vector2(cx - 26, cy + 40), Vector2(cx - 26, cy - 40), Vector2(cx - 40, cy - 70), Vector2(cx - 120, cy - 70)]), QCOL.current, 8, 70.0)
	txt(Vector2(cx - 130, cy), "current in the coil", QCOL.current.darkened(0.2), 16, 1, true)
	txt(Vector2(cx - 40, cy + 108), "copper wire on an iron core", DIM, 16, 0)
	txt(Vector2(r.position.x + r.size.x * 0.76, cy - 40), "the arm is pulled down: the contacts close", INK, 16, 0)

func p_rl_rise(r: Rect2) -> void:
	var sup := cf("supply", 4.8); var ifin := rf("ifinal", 30.0)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.20, 60), Vector2(r.size.x * 0.52, r.size.y - 60 - 70))
	var L := rloop(lr, {"left": [{"k": "pack", "cells": 4, "plus_at_a": false, "len": 90, "id": "s"}], "top": [{"k": "coil", "len": 150, "id": "l"}, {"k": "res", "ohms": 0.0, "len": 90, "id": "ra"}]}, true, 8, clampf(ifin * 3.0, 30.0, 200.0))
	txt(L.at.s + Vector2(-34, 0), "%s V" % num(sup), QCOL.voltage.darkened(0.3), 16, 1, true)
	var lp: Vector2 = L.at.l
	for k in 3: darc(lp + Vector2(0, 10), 40.0 + k * 14.0, 0.2, PI - 0.2, 16, Color(QCOL.field, clampf(ifin / 40.0, 0.2, 0.8)), 2.5, true)
	txt(lp + Vector2(0, -34), "%s mH" % num(pf("lMh", 100.0)), QCOL.field.darkened(0.0), 16, 0, true)
	txt(lp + Vector2(0, 80), "winding %s" % ohm(pf("rWinding", 160.0)), QCOL.resistance.darkened(0.1), 16, 0, true)
	ring(lp, 60.0, QCOL.power)
	if rf("rAdd", 0.0) > 0.0: txt(L.at.ra + Vector2(0, -26), "+ %s in series" % ohm(rf("rAdd", 0.0)), QCOL.resistance.darkened(0.1), 16, 0, true)
	txt(Vector2(lr.get_center().x, lr.end.y + 36), "the field builds slowly: current rises to %s mA" % num(ifin), DIM, 16, 0)

func _capv(x: float, y: float, h: float, ca: String, n: int, col := QCOL.charge) -> void:   # a vertical capacitor symbol with signs
	cap(Vector2(x, y), Vector2(x, y + h), col)
	for k in n: txt(Vector2(x - 36 - 0.0, y + h * 0.5 - 30 + k * 0.0), "", INK, 16, 0)
	txt(Vector2(x + 34, y + h * 0.5), ca, col.darkened(0.1), 16, -1, true)

func p_cap_parallel(r: Rect2) -> void:
	var cy := r.get_center().y
	var x0 := r.position.x + r.size.x * 0.06
	line(Vector2(x0, cy - 90), Vector2(x0 + 260, cy - 90), QCOL.voltage, 4.0); line(Vector2(x0, cy + 90), Vector2(x0 + 260, cy + 90), SLATE, 4.0)
	for k in 2:
		var x := x0 + 60 + 140 * k; var cc := pf("c1", 3.3) if k == 0 else pf("c2", 6.8)
		line(Vector2(x, cy - 90), Vector2(x, cy - 30), QCOL.voltage, 4.0); line(Vector2(x, cy + 30), Vector2(x, cy + 90), SLATE, 4.0)
		plates(Vector2(x, cy), 70.0 + cc * 4.0, 40.0, 2 + k, 8.0); txt(Vector2(x, cy + 120), uf(cc), QCOL.charge.darkened(0.1), 17, 0, true)
	arrow(Vector2(x0 + 290, cy), Vector2(x0 + 360, cy), INK, 5.0)
	var ex := r.position.x + r.size.x * 0.62
	plates(Vector2(ex + 80, cy), 220.0, 40.0, 5, 8.0); line(Vector2(ex + 80, cy - 90), Vector2(ex + 80, cy - 30), QCOL.voltage, 4.0); line(Vector2(ex + 80, cy + 30), Vector2(ex + 80, cy + 90), SLATE, 4.0)
	txt(Vector2(ex + 80, cy + 120), "one bigger capacitor: %s" % uf(pf("c1", 3.3) + pf("c2", 6.8)), QCOL.charge.darkened(0.1), 17, 0, true)

func p_cap_series(r: Rect2) -> void:
	var vin := pf("vin", 14.4); var c1 := pf("c1", 3.3); var c2 := pf("c2", 6.8)
	var x := r.position.x + r.size.x * 0.34; var y0 := r.position.y + 40; var y1 := r.end.y - 30
	line(Vector2(x, y0), Vector2(x, y0 + 20), QCOL.voltage, 4.0)
	var ym := (y0 + y1) * 0.5
	cap(Vector2(x, y0 + 20), Vector2(x, ym - 6), QCOL.charge); dot(Vector2(x, ym), 6.0, INK); cap(Vector2(x, ym + 6), Vector2(x, y1 - 20), QCOL.charge); line(Vector2(x, y1 - 20), Vector2(x, y1), SLATE, 4.0); gnd(Vector2(x, y1))
	txt(Vector2(x + 40, (y0 + ym) * 0.5), uf(c1), QCOL.charge.darkened(0.1), 17, -1, true); txt(Vector2(x + 40, (ym + y1) * 0.5), uf(c2), QCOL.charge.darkened(0.1), 17, -1, true)
	var h1 := (ym - y0 - 30) ; var h2 := (y1 - ym - 30)
	bracket(Vector2(x - 90, y0 + 20), Vector2(x - 90, ym - 6), QCOL.voltage, "%s V" % num(vf("v1", 10.0)), -1)
	bracket(Vector2(x - 90, ym + 6), Vector2(x - 90, y1 - 20), QCOL.voltage, "%s V" % num(vf("v2", 4.0)), -1)
	txt(Vector2(x + 150, ym - 15), "the same charge on each", DIM, 16, -1); txt(Vector2(x + 150, ym + 15), "the smaller capacitor takes the bigger share", DIM, 16, -1)   # two lines, right of the capacitor names
	txt(Vector2(x - 130, y0 - 6), "%s V" % num(vin), QCOL.voltage.darkened(0.3), 16, 1, true)

func p_cap_rules(r: Rect2) -> void:
	var cy := r.position.y + r.size.y * 0.46
	txt(Vector2(r.position.x + r.size.x * 0.25, r.position.y + 24), "side by side", INK, 18, 0, true); txt(Vector2(r.position.x + r.size.x * 0.75, r.position.y + 24), "in a row", INK, 18, 0, true)
	plates(Vector2(r.position.x + r.size.x * 0.17, cy), 80.0, 40.0, 2, 8.0); plates(Vector2(r.position.x + r.size.x * 0.33, cy), 80.0, 40.0, 2, 8.0)
	txt(Vector2(r.position.x + r.size.x * 0.25, cy + 66), "plates add: C = C1 + C2", QCOL.charge.darkened(0.1), 16, 0, true); txt(Vector2(r.position.x + r.size.x * 0.25, cy + 96), "more charge for the same push", DIM, 16, 0)
	var x := r.position.x + r.size.x * 0.75
	plates(Vector2(x, cy - 34), 90.0, 36.0, 0, 8.0); plates(Vector2(x, cy + 36), 90.0, 36.0, 0, 8.0)
	txt(Vector2(x, cy + 82), "the gaps add: less capacitance", QCOL.charge.darkened(0.1), 16, 0, true)

func p_half_cv2(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.42; var cy := r.get_center().y
	var rad := minf(120.0, (r.size.y - 84.0) * 0.5); var k := rad / 120.0   # the ring and the plates shrink so the two words fit above and below
	plates(Vector2(cx, cy), 160.0 * k, 56.0 * k, 4, 10.0 * k); ring(Vector2(cx, cy), rad, QCOL.power)
	txt(Vector2(cx, r.end.y - 14), uf(pf("cUf", 6.8)), QCOL.charge.darkened(0.1), 18, 0, true)
	txt(Vector2(cx, r.position.y + 14), "energy stored: grows with the square of the volts", QCOL.power.darkened(0.1), 16, 0, true)

func p_share_charge(r: Rect2) -> void:
	var rr := cf("r", 160.0)
	var y := r.get_center().y; var x := r.position.x + r.size.x * 0.10
	var vb := vf("before", 1.75); var va := vf("after", 0.5)
	var n1 := 6; var n2 := 0
	var shared := clampf(rf("vShared", 10.0) / maxf(pf("v1", 36.0), 0.1), 0.0, 1.0)
	var k1 := int(round(6.0 * shared)); var k2 := 6 - k1
	plates(Vector2(x + 30, y), 90.0, 44.0, k1, 8.0); txt(Vector2(x + 30, y + 90), uf(pf("c1", 3.3)), QCOL.charge.darkened(0.1), 16, 0, true)
	plates(Vector2(x + 450, y), 130.0, 44.0, k2, 8.0); txt(Vector2(x + 450, y + 90), uf(pf("c2", 6.8)), QCOL.charge.darkened(0.1), 16, 0, true)
	line(Vector2(x + 30, y - 30), Vector2(x + 30, y - 70), INK, 3.0); line(Vector2(x + 450, y - 30), Vector2(x + 450, y - 70), INK, 3.0)
	line(Vector2(x + 30, y - 70), Vector2(x + 130, y - 70), INK, 3.0); sw(Vector2(x + 130, y - 70), Vector2(x + 220, y - 70), true); res(Vector2(x + 220, y - 70), Vector2(x + 340, y - 70), rr, 70.0, true); line(Vector2(x + 340, y - 70), Vector2(x + 450, y - 70), INK, 3.0)
	line(Vector2(x + 30, y + 30), Vector2(x + 30, y + 60), SLATE, 3.0); line(Vector2(x + 450, y + 30), Vector2(x + 450, y + 60), SLATE, 3.0); line(Vector2(x + 30, y + 60), Vector2(x + 450, y + 60), SLATE, 3.0)
	vlab(Vector2(x + 280, y - 104), ohm(rr)); txt(Vector2(x + 175, y - 104), "switch", INK, 16, 0)
	# the words stand between the two wires, in four short lines, clear of the capacitor names below
	txt(Vector2(x + 240, y - 44), "the charge spreads over both:", QCOL.voltage.darkened(0.3), 16, 0, true); txt(Vector2(x + 240, y - 16), "%s V each" % num(rf("vShared", 10.0)), QCOL.voltage.darkened(0.3), 16, 0, true)
	txt(Vector2(x + 240, y + 12), "heat in the resistor:", QCOL.power.darkened(0.1), 16, 0, true); txt(Vector2(x + 240, y + 40), "%s mJ" % num(rf("heat", 1.0)), QCOL.power.darkened(0.1), 16, 0, true)
