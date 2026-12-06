class_name PrimerC4
extends PrimerC3
## Chapter 4 pictures (Mains and Rectifiers): the alternating voltage, rms, the transformer, the diode and the bridge, the reservoir and its ripple, the
## Zener, the linear regulator and its heat, the adjustable regulator.

func sine_pts(x0: float, x1: float, yc: float, amp: float, cycles: float, phase := 0.0, n := 120) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1: var f := float(i) / n; pts.append(Vector2(lerpf(x0, x1, f), yc - amp * sin(TAU * (cycles * f + phase))))
	return pts

func axes_xy(x0: float, x1: float, yc: float, ytop: float, ybot: float) -> void:
	line(Vector2(x0, yc), Vector2(x1, yc), DIM, 2.0); line(Vector2(x0, ytop), Vector2(x0, ybot), DIM, 2.0)

## a three-legged chip body at pt with leg labels; returns {in, gnd, out} (leg ends)
func chip3(pt: Vector2, labels := ["IN", "GND", "OUT"], glow_amt := 0.0, w := 120.0, h := 90.0) -> Dictionary:
	if glow_amt > 0.0: glow(pt, w * 0.5, QCOL.temperature, glow_amt)
	rrect(Rect2(pt.x - w * 0.5, pt.y - h * 0.5, w, h), Color(0.18, 0.19, 0.22), INK, 3.0, 8.0)
	var xs := [pt.x - w * 0.42, pt.x, pt.x + w * 0.42]; var ends := {}
	for i in 3:
		line(Vector2(xs[i], pt.y + h * 0.5), Vector2(xs[i], pt.y + h * 0.5 + 34), INK, 4.0); txt(Vector2(xs[i], pt.y + h * 0.5 + 54), labels[i], INK, 16, 0, true)
	return {"in": Vector2(xs[0], pt.y + h * 0.5 + 34), "gnd": Vector2(xs[1], pt.y + h * 0.5 + 34), "out": Vector2(xs[2], pt.y + h * 0.5 + 34)}

func p_sine(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.06; var x1 := r.position.x + r.size.x * 0.62; var yc := r.get_center().y
	axes_xy(x0, x1, yc, r.position.y + 40, r.end.y - 40)
	poly(sine_pts(x0, x1, yc, r.size.y * 0.30, 2.0), QCOL.voltage, 4.0)
	var w := (x1 - x0) / 2.0
	dot(Vector2(x0 + w * 0.25, yc - r.size.y * 0.30), 6.0, INK); dot(Vector2(x0 + w * 0.75, yc + r.size.y * 0.30), 6.0, INK)
	txt(Vector2(x0 + w * 0.25 + 12, yc - r.size.y * 0.30 - 14), "peak", INK, 16, -1); txt(Vector2(x0 + w * 0.75 + 12, yc + r.size.y * 0.30 + 16), "peak", INK, 16, -1)
	bracket(Vector2(x0 + w, yc - r.size.y * 0.30 - 30), Vector2(x0 + 2.0 * w, yc - r.size.y * 0.30 - 30), QCOL.time, "%s ms" % num(vf("periodMs", 20.0)), -1)
	txt(Vector2(x1 - 6, yc - 18), "time", DIM, 16, 1)
	var bx := r.position.x + r.size.x * 0.70
	rrect(Rect2(bx, yc - 150, 150, 60), Color(0.85, 0.82, 0.74), INK, 2.0, 6.0); txt(Vector2(bx + 75, yc - 120), "wall socket", INK, 16, 0, true)
	rrect(Rect2(bx, yc - 30, 150, 60), Color(0.55, 0.56, 0.60), INK, 2.0, 6.0); txt(Vector2(bx + 75, yc), "isolation", Color(0.95, 0.95, 0.97), 16, 0, true)
	rrect(Rect2(bx, yc + 90, 150, 60), Color(0.30, 0.34, 0.38), INK, 2.0, 6.0); txt(Vector2(bx + 75, yc + 120), "the bench", Color(0.95, 0.95, 0.97), 16, 0, true)
	arrow(Vector2(bx + 75, yc - 90), Vector2(bx + 75, yc - 34), INK, 4.0); arrow(Vector2(bx + 75, yc + 30), Vector2(bx + 75, yc + 86), INK, 4.0)

func p_rms(r: Rect2) -> void:
	var peak := rf("peak", 25.5); var vr := rf("vrms", 18.0); var w := rf("watts", 2.0)
	var wmax := 1.0
	for st in demo.get("settings", []): wmax = maxf(wmax, float(st.values.watts))
	var x0 := r.position.x + r.size.x * 0.06
	for k in 2:
		var y := r.position.y + 84 + 136.0 * k
		var sx := x0 + 20
		dcirc(Vector2(sx, y), 26.0, Color(0.92, 0.9, 0.84)); darc(Vector2(sx, y), 26.0, 0, TAU, 24, INK, 2.5, true)
		if k == 0: poly(sine_pts(sx - 16, sx + 16, y, 10.0, 1.0, 0.0, 24), QCOL.voltage, 3.0)
		else: txt(Vector2(sx, y), "DC", QCOL.voltage.darkened(0.3), 16, 0, true)
		line(Vector2(sx + 26, y), Vector2(sx + 120, y), INK, 3.0)
		glow(Vector2(sx + 190, y), 40.0, QCOL.temperature, clampf(w / wmax, 0.0, 1.0) * 0.9); res(Vector2(sx + 120, y), Vector2(sx + 260, y), pf("rOhm", 160.0), 110.0)
		txt(Vector2(sx + 190, y + 40), ohm(pf("rOhm", 160.0)), QCOL.resistance.darkened(0.1), 16, 0, true)
		txt(Vector2(sx + 190, y - 50), "a sine, peak %s V" % num(peak) if k == 0 else "steady %s V" % num(vr), QCOL.voltage.darkened(0.3), 16, 0, true)
	var bx := r.position.x + r.size.x * 0.64; var yc := r.position.y + 150
	tag(Vector2((x0 + 290 + bx) * 0.5, r.position.y + 152), "equal heat", QCOL.power.darkened(0.1), 18)
	line(Vector2(bx, r.position.y + 60), Vector2(bx, r.end.y - 30), DIM, 2.0)
	poly(sine_pts(bx, r.end.x - 20, yc, 70.0 * peak / maxf(peak, 1.0), 1.5), QCOL.voltage, 3.0)
	line(Vector2(bx, yc - 70.0 * vr / maxf(peak, 1.0)), Vector2(r.end.x - 20, yc - 70.0 * vr / maxf(peak, 1.0)), QCOL.voltage.darkened(0.3), 3.0)
	txt(Vector2(r.end.x - 24, yc - 70.0 * vr / maxf(peak, 1.0) - 16), "rms %s V" % num(vr), QCOL.voltage.darkened(0.35), 16, 1, true)
	txt(Vector2(bx + 6, yc - 78), "peak %s V" % num(peak), QCOL.voltage.darkened(0.3), 16, -1, true)
	tag(Vector2((bx + r.end.x) * 0.5, r.end.y - 40), "average heat %s W" % num(w), QCOL.power.darkened(0.1), 17)

func p_transformer(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.5; var cy := r.get_center().y + 10
	drect(Rect2(cx - 110, cy - 90, 220, 180), Color(0.55, 0.57, 0.62), true); drect(Rect2(cx - 70, cy - 50, 140, 100), PAPER, true); drect(Rect2(cx - 110, cy - 90, 220, 180), INK, false, 3.0)
	drect(Rect2(cx - 70, cy - 50, 140, 100), INK, false, 2.0)
	for i in 9: darc(Vector2(cx - 90, cy - 72 + i * 18), 14.0, -PI * 0.5, PI * 0.5, 10, Color(0.72, 0.40, 0.18), 5.0, true)
	for i in 3: darc(Vector2(cx + 90, cy - 30 + i * 30), 14.0, PI * 0.5, PI * 1.5, 10, Color(0.72, 0.40, 0.18), 5.0, true)
	txt(Vector2(cx - 90, cy + 112), "many turns", INK, 16, 0, true); txt(Vector2(cx + 90, cy + 112), "few turns", INK, 16, 0, true); txt(Vector2(cx, cy + 112 + 0), "", INK, 16)
	poly(sine_pts(r.position.x + 30, cx - 150, cy, 70.0, 1.5), QCOL.voltage, 3.0); poly(sine_pts(cx + 150, r.end.x - 30, cy, 22.0, 1.5), QCOL.voltage, 3.0)
	txt(Vector2(r.position.x + 120, cy - 100), "a big sine in", QCOL.voltage.darkened(0.3), 16, 0, true); txt(Vector2(r.end.x - 110, cy - 56), "a small sine out", QCOL.voltage.darkened(0.3), 16, 0, true)
	txt(Vector2(cx, cy - 116), "no wire joins the two sides", DIM, 16, 0)

func p_diode_iv(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.46; var cy := r.get_center().y - 20
	rrect(Rect2(cx - 90, cy - 22, 180, 44), Color(0.10, 0.10, 0.11), INK, 2.0, 10.0); drect(Rect2(cx + 50, cy - 22, 16, 44), Color(0.70, 0.71, 0.74), true)
	line(Vector2(cx - 90, cy), Vector2(cx - 140, cy), INK, 4.0); line(Vector2(cx + 90, cy), Vector2(cx + 140, cy), INK, 4.0)
	txt(Vector2(cx - 140, cy - 22), "anode", INK, 16, 0, true); txt(Vector2(cx + 140, cy - 22), "cathode", INK, 16, 0, true); txt(Vector2(cx + 58, cy + 40), "the band", DIM, 16, 0)
	diode(Vector2(cx - 70, cy + 104), Vector2(cx + 70, cy + 104)); arrow(Vector2(cx - 40, cy + 144), Vector2(cx + 40, cy + 144), QCOL.current, 4.0)

func p_diode_bridge(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.42; var s := minf(minf(r.size.y * 0.30, r.size.x * 0.17), 120.0); var cy := r.position.y + s + 44.0
	var half := int(t / 2.0) % 2   # 0: positive half, 1: negative half
	var L := Vector2(cx - s * 1.4, cy); var R := Vector2(cx + s * 1.4, cy); var T := Vector2(cx, cy - s); var B := Vector2(cx, cy + s)
	var lit := OKC
	# D1 L->T, D2 B->R ... a diamond; the lit pair is the pair that conducts in this half
	var segs := [[L, T, half == 0], [B, R, half == 0], [R, T, half == 1], [B, L, half == 1]]
	for sg in segs:
		var a: Vector2 = sg[0]; var b: Vector2 = sg[1]
		var m := (a + b) * 0.5
		if sg[2]: dcirc(m, 34.0, Color(lit, 0.20))
		diode(a, b, false, lit if sg[2] else INK)
	txt(L + Vector2(-38, 0), "AC in", QCOL.voltage.darkened(0.3), 16, 0, true); txt(R + Vector2(38, 0), "AC in", QCOL.voltage.darkened(0.3), 16, 0, true)
	txt(T + Vector2(0, -26), "+ out", QCOL.voltage.darkened(0.3), 16, 0, true); txt(B + Vector2(0, 26), "− out", SLATE.darkened(0.2), 16, 0, true)
	var lx := cx + s * 3.0
	line(T, Vector2(lx, T.y), QCOL.voltage, 3.0); line(B, Vector2(lx, B.y), SLATE, 3.0); res(Vector2(lx, T.y), Vector2(lx, B.y), pf("rOhm", 360.0), 110.0); txt(Vector2(lx + 58, cy), "load", DIM, 16, -1)
	dots(PackedVector2Array([L if half == 0 else R, T, Vector2(lx, T.y), Vector2(lx, B.y), B, R if half == 0 else L]), QCOL.current, 8, 80.0)
	txt(Vector2(cx, r.end.y - 14), "positive half: two diodes work" if half == 0 else "negative half: the other two work: the load still sees the same way round", DIM, 16, 0)

func p_reservoir(r: Rect2) -> void:
	var mean := rf("mean", 20.0); var rip := rf("ripple", 0.7); var uf_v := cf("uf", 680.0)
	var x0 := r.position.x + r.size.x * 0.06; var x1 := r.end.x - r.size.x * 0.06; var yb := r.end.y - 80; var yt := r.position.y + 60
	axes_xy(x0, x1, yb, yt, yb)
	var vmax := 1.0
	for st in demo.get("settings", []): vmax = maxf(vmax, float(st.values.mean) + float(st.values.ripple))
	var pk := (mean + rip * 0.5) / vmax; var lo := (mean - rip * 0.5) / vmax
	var pts := PackedVector2Array(); var humps := 5
	for i in 201:
		var f := i / 200.0; var ph := fposmod(f * humps, 1.0)
		var v: float = pk - (pk - lo) * (clampf(ph / 0.9, 0.0, 1.0)) if ph > 0.1 else lerpf(lo, pk, ph / 0.1)
		pts.append(Vector2(lerpf(x0, x1, f), lerpf(yb, yt, v)))
	poly(pts, QCOL.voltage, 4.0)
	line(Vector2(x0, lerpf(yb, yt, mean / vmax)), Vector2(x1, lerpf(yb, yt, mean / vmax)), Color(QCOL.voltage, 0.4), 2.0)
	bracket(Vector2(x1 + 4, lerpf(yb, yt, pk)), Vector2(x1 + 4, lerpf(yb, yt, lo)), QCOL.voltage, "", 1)
	txt(Vector2(x1 - 6, lerpf(yb, yt, pk) - 22), "ripple %s V" % num(rip), QCOL.voltage.darkened(0.3), 17, 1, true)
	txt(Vector2(x0 + 8, lerpf(yb, yt, mean / vmax) + 22), "mean %s V" % num(mean), QCOL.voltage.darkened(0.3), 16, -1, true)
	cap(Vector2(x0 + 30, yb + 24), Vector2(x0 + 100, yb + 24), QCOL.charge); txt(Vector2(x0 + 112, yb + 24), "the capacitor: %s" % ("none" if uf_v <= 0.0 else uf(uf_v)), QCOL.charge.darkened(0.1), 17, -1, true)
	sketch(Vector2(x1, yt - 24))
	txt(Vector2((x0 + x1) * 0.5, yb + 56), "time: a hump every %s ms" % num(1000.0 / maxf(vf("mainsHz", 50.0) * 2.0, 1.0)), DIM, 16, 0)

func p_rating_margin(r: Rect2) -> void:
	# round 4 (art read 12-06: three lines at the top of an empty card): the output as a column filled from 0 V, the 10 % rise
	# above it, and the capacitor as a can as tall as its rating, so the margin is the gap between the column and the can's top
	var cx := r.position.x + r.size.x * 0.36; var yb := r.end.y - 40; var yt := r.position.y + 40; var h := yb - yt
	var pk := vf("noLoadPeak", 24.2); var hi := vf("noLoadPeakHigh", 26.7); var top := hi * 1.18
	var f := func(v: float) -> float: return yb - h * v / top
	var y1: float = f.call(pk); var y2: float = f.call(hi); var y3: float = f.call(hi * 1.12)
	line(Vector2(cx - 150, yb), Vector2(cx + 390, yb), DIM, 2.0); txt(Vector2(cx - 156, yb), "0 V", DIM, 16, 1)
	drect(Rect2(cx - 40, y1, 80, yb - y1), QCOL.voltage, true)
	drect(Rect2(cx - 40, y2, 80, y1 - y2), Color(QCOL.voltage, 0.35), true)
	drect(Rect2(cx - 40, y2, 80, yb - y2), INK, false, 2.0)
	line(Vector2(cx - 120, y1), Vector2(cx + 40, y1), QCOL.voltage.darkened(0.2), 3.0); txt(Vector2(cx - 126, y1), "no-load peak %s V" % num(pk), QCOL.voltage.darkened(0.3), 16, 1, true)
	line(Vector2(cx - 40, y2), Vector2(cx + 60, y2), Color(QCOL.voltage, 0.6), 2.0); txt(Vector2(cx + 66, y2 + 2), "mains 10 %% high: %s V" % num(hi), QCOL.voltage.darkened(0.3), 16, -1, true)
	var kx := cx + 340.0   # the electrolytic can: sleeve, its minus stripe, the vent cross on top
	rrect(Rect2(kx - 34, y3, 68, yb - y3), Color(0.16, 0.24, 0.42), Color(0.08, 0.10, 0.16), 2.0, 8.0)
	drect(Rect2(kx - 30, y3 + 10, 16, yb - y3 - 20), Color(0.78, 0.80, 0.84), true)
	for i in 5: txt(Vector2(kx - 22, y3 + 30 + i * (yb - y3 - 50) / 4.0), "−", Color(0.16, 0.24, 0.42), 16, 0, true)
	line(Vector2(cx - 40, y3), Vector2(kx - 34, y3), RED_C, 3.0); txt(Vector2(kx + 40, y3), "capacitor rating", RED_C, 16, -1, true)

func p_zener_iv(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.46; var cy := r.get_center().y - 20
	rrect(Rect2(cx - 90, cy - 20, 180, 40), Color(0.80, 0.85, 0.82, 0.8), INK, 2.0, 16.0); drect(Rect2(cx + 56, cy - 20, 14, 40), Color(0.10, 0.10, 0.11), true)
	line(Vector2(cx - 90, cy), Vector2(cx - 140, cy), INK, 4.0); line(Vector2(cx + 90, cy), Vector2(cx + 140, cy), INK, 4.0)
	txt(Vector2(cx + 63, cy + 40), "the band", DIM, 16, 0)
	diode(Vector2(cx - 60, cy + 110), Vector2(cx + 60, cy + 110), true)
	txt(Vector2(cx, cy + 156), "the cathode goes to the higher voltage", DIM, 16, 0)

func p_zener_feed(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.30; var y0 := r.position.y + 50; var y1 := r.end.y - 36; var ym := y0 + (y1 - y0) * 0.38
	var vin := cf("vin", 10.8); var ld := cf("load", 0.0)
	line(Vector2(cx, y0), Vector2(cx, y0 + 12), QCOL.voltage, 4.0); vres(cx, y0 + 12, ym - 8, pf("rOhm", 360.0), true, 56.0); dot(Vector2(cx, ym), 7.0, INK)
	txt(Vector2(cx + 12, y0 - 18), "IN  %s V" % num(vin), QCOL.voltage.darkened(0.3), 16, -1, true); vlab(Vector2(cx + 48, (y0 + ym) * 0.5), ohm(pf("rOhm", 360.0)))
	line(Vector2(cx, ym), Vector2(cx + 130, ym), INK, 3.0)
	for k in 2:
		var x := cx + 130.0 * k; line(Vector2(x, ym), Vector2(x, ym + 20), INK, 3.0)
		if k == 0: diode(Vector2(x, ym + 20), Vector2(x, y1 - 30), true)
		else: res(Vector2(x, ym + 20), Vector2(x, y1 - 30), 0.0, 60.0)
		line(Vector2(x, y1 - 30), Vector2(x, y1), SLATE, 3.0)
	line(Vector2(cx, y1), Vector2(cx + 130, y1), SLATE, 3.0); gnd(Vector2(cx, y1))
	txt(Vector2(cx - 22, (ym + y1) * 0.5), "Zener", INK, 16, 1, true); txt(Vector2(cx + 150, (ym + y1) * 0.5), "load %s mA" % num(ld), DIM, 16, -1, true)
	var iz := rf("iZ", 5.0); var ir := rf("iR", 5.0)
	arrow(Vector2(cx - 40, y0 + 24), Vector2(cx - 40, y0 + 24 + clampf(ir * 3.0, 14.0, 90.0)), QCOL.current, 3.0 + clampf(ir * 0.15, 0.0, 6.0), 9.0); txt(Vector2(cx - 50, y0 + 60), "%s mA" % num(ir), QCOL.current.darkened(0.25), 16, 1, true)
	arrow(Vector2(cx - 14, ym + 30), Vector2(cx - 14, ym + 30 + clampf(iz * 3.0, 10.0, 90.0)), QCOL.current, 3.0 + clampf(iz * 0.15, 0.0, 6.0), 9.0)
	var bx := r.position.x + r.size.x * 0.78   # right of the 'load' label, so the meter and the two tags have clear paper
	meter(Vector2(bx, y0 + 32), "OUT %s V" % num(rf("out", 4.7)), "voltage", 18)
	tag(Vector2(bx, y0 + 114), "Zener %s mA, %s W" % [num(iz), num(rf("pZ", 0.1))], QCOL.power.darkened(0.1), 16); tag(Vector2(bx, y0 + 152), "resistor heat %s W" % num(rf("pR", 0.2)), QCOL.power.darkened(0.1), 16)
	var pz := rf("pZ", 0.1); glow(Vector2(cx, (ym + y1) * 0.5), 30.0, QCOL.temperature, clampf(pz / 0.5, 0.0, 1.0))

func p_worst_cases(r: Rect2) -> void:
	for k in 2:
		var cx := r.position.x + r.size.x * (0.22 + 0.50 * k); var y0 := r.position.y + 60; var y1 := r.end.y - 70; var ym := y0 + (y1 - y0) * 0.38
		line(Vector2(cx, y0), Vector2(cx, y0 + 12), QCOL.voltage, 4.0); vres(cx, y0 + 12, ym - 8, 0.0, false, 50.0); dot(Vector2(cx, ym), 6.0, INK)
		line(Vector2(cx, ym), Vector2(cx + 100, ym), INK, 3.0)
		line(Vector2(cx, ym), Vector2(cx, ym + 16), INK, 3.0); diode(Vector2(cx, ym + 16), Vector2(cx, y1 - 20), true); line(Vector2(cx, y1 - 20), Vector2(cx, y1), SLATE, 3.0)
		line(Vector2(cx + 100, ym), Vector2(cx + 100, ym + 16), INK, 3.0); res(Vector2(cx + 100, ym + 16), Vector2(cx + 100, y1 - 20), 0.0, 50.0); line(Vector2(cx + 100, y1 - 20), Vector2(cx + 100, y1), SLATE, 3.0); line(Vector2(cx, y1), Vector2(cx + 100, y1), SLATE, 3.0)
		var thick := 3.0 if k == 0 else 9.0
		arrow(Vector2(cx - 26, ym + 30), Vector2(cx - 26, ym + 100), QCOL.current, thick, 12.0)
		if k == 1: glow(Vector2(cx, (ym + y1) * 0.5), 34.0, QCOL.temperature, 0.9)
		txt(Vector2(cx + 50, y1 + 36), "lowest input, biggest load: a thin Zener arrow" if k == 0 else "highest input, no load: a thick Zener arrow, hot", INK, 16, 0, true)

func p_linreg(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.40; var chh := 64.0
	var cy := r.position.y + clampf(r.size.y * 0.40, 82.0, 150.0)
	var L := chip3(Vector2(cx, cy), ["IN", "GND", "OUT"], 0.7, 120.0, chh)
	# the two bars stand at the foot of the picture, each named under itself, clear of the chip's pins and their names
	var by := r.end.y - 40.0; var hb := clampf(r.size.y - 120.0, 70.0, 130.0)
	vbar(Vector2(L["in"].x - 80, by), hb, 1.0, QCOL.voltage, 30); vbar(Vector2(L["out"].x + 80, by), hb, 0.5, QCOL.voltage, 30)
	txt(Vector2(L["in"].x - 80, by + 22), "IN", QCOL.voltage.darkened(0.3), 16, 0, true); txt(Vector2(L["out"].x + 80, by + 22), "OUT", QCOL.voltage.darkened(0.3), 16, 0, true)
	var al := clampf(r.end.y - 10.0 - (L["in"].y + 30.0), 20.0, 50.0)
	arrow(Vector2(L["in"].x, L["in"].y + 30), Vector2(L["in"].x, L["in"].y + 30 + al), QCOL.current, 5.0); arrow(Vector2(L["out"].x, L["out"].y + 30 + al), Vector2(L["out"].x, L["out"].y + 30), QCOL.current, 5.0)
	txt(Vector2(cx + 150, cy - 10), "the difference is burnt as heat in the chip", QCOL.temperature.darkened(0.15), 16, -1, true)
	txt(Vector2(cx, cy - chh * 0.5 - 24), "the same current in and out", QCOL.current.darkened(0.25), 16, 0, true)

func p_theta(r: Rect2) -> void:
	var th := cf("theta", 60.0); var tc := rf("chipC", 100.0); var air := pf("airC", 30.0)
	var ths := [pf("thetaBare", 60.0), pf("thetaSmall", 30.0), pf("thetaLarge", 12.0)]; var names := ["bare", "small heatsink", "large heatsink"]
	var tmax := 160.0
	for k in 3:
		var cx := r.position.x + r.size.x * (0.18 + 0.30 * k); var cy := r.position.y + clampf(r.size.y * 0.40, 92.0, 190.0)
		var on := absf(float(ths[k]) - th) < 0.51
		if on: rrect(Rect2(cx - 90, cy - 66, 180, 190), Color(QCOL.temperature, 0.08), QCOL.temperature, 2.0, 10.0)
		var fins: Variant = [0, 3, 6][k]
		if fins > 0:
			drect(Rect2(cx - 45 - fins * 4, cy + 20, 90 + fins * 8, 14), Color(0.62, 0.64, 0.68), true)
			for i in fins + 2: drect(Rect2(cx - 45 - fins * 4 + i * (90 + fins * 8) / (fins + 1.0) - 3, cy + 34, 6, 20 + fins * 2), Color(0.62, 0.64, 0.68), true)
		rrect(Rect2(cx - 36, cy - 30, 72, 50), Color(0.18, 0.19, 0.22), INK, 2.0, 6.0)
		if on: glow(Vector2(cx, cy - 6), 40.0, QCOL.temperature, clampf((tc - air) / 140.0, 0.0, 1.0))
		txt(Vector2(cx, cy + 82), names[k], INK, 16, 0, true); txt(Vector2(cx, cy + 110), "%s °C/W" % num(float(ths[k])), QCOL.resistance.darkened(0.1), 16, 0, true)
		thermo(Vector2(cx + 70, cy + 40), clampf(r.size.y * 0.35, 80.0, 110.0), (clampf(tc, air, tmax) - air) / (tmax - air) if on else 0.05)
	tag(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 24), "chip %s °C in %s °C air" % [num(tc), num(air)], QCOL.temperature.darkened(0.15), 18)

func p_predrop(r: Rect2) -> void:
	var cy := r.get_center().y
	var x0 := r.position.x + r.size.x * 0.08
	line(Vector2(x0, cy), Vector2(x0 + 60, cy), QCOL.voltage, 4.0); glow(Vector2(x0 + 150, cy), 50.0, QCOL.temperature, 0.5); res(Vector2(x0 + 60, cy), Vector2(x0 + 240, cy), 0.0, 120.0); line(Vector2(x0 + 240, cy), Vector2(x0 + 300, cy), INK, 4.0)
	txt(Vector2(x0 + 150, cy + 54), "power resistor: takes part of the drop", DIM, 16, 0, true)
	var L := chip3(Vector2(x0 + 400, cy), ["IN", "GND", "OUT"], 0.5, 110.0, 80.0)
	thermo(Vector2(x0 + 560, cy + 70), 130.0, 0.92); txt(Vector2(x0 + 560, cy + 104), "limit %s °C" % num(vf("shutdownC", 150.0)), QCOL.temperature.darkened(0.15), 16, 0, true)
	txt(Vector2(x0 + 400, cy - 80), "the chip shares the heat", DIM, 16, 0)

func p_adj_reg(r: Rect2) -> void:
	_adj(r, pf("r1", 240.0), 0.0, "", -1.0)

func p_adj_set(r: Rect2) -> void:
	_adj(r, pf("r1", 240.0), cf("r2", 750.0), "OUT %s V" % num(rf("out", 3.9)), rf("out", 3.9))

func _adj(r: Rect2, r1: float, r2: float, outlabel: String, vout: float) -> void:
	var cx := r.position.x + r.size.x * 0.32; var cy := r.position.y + 90
	var L := chip3(Vector2(cx, cy), ["IN", "ADJ", "OUT"], 0.0, 130.0, 80.0)
	var adj: Vector2 = L["gnd"]; var out: Vector2 = L["out"]; var inn: Vector2 = L["in"]
	var ox := out.x + 120.0
	line(out, Vector2(out.x, out.y + 8), INK, 3.0); line(out, Vector2(ox, out.y), QCOL.voltage, 3.0)
	line(Vector2(ox, out.y), Vector2(ox, out.y + 20), QCOL.voltage, 3.0); vres(ox, out.y + 20, out.y + 100, r1, true, 60.0)
	line(Vector2(ox, out.y + 100), Vector2(ox, out.y + 126), INK, 3.0); line(Vector2(adj.x, adj.y), Vector2(adj.x, out.y + 126), INK, 3.0); line(Vector2(adj.x, out.y + 126), Vector2(ox, out.y + 126), INK, 3.0)
	dot(Vector2(ox, out.y + 126), 6.0, INK); line(Vector2(ox, out.y + 126), Vector2(ox, out.y + 146), INK, 3.0)
	var y2 := out.y + 146.0; var y3 := minf(r.end.y - 24, y2 + 90)
	vres(ox, y2, y3, r2 if r2 > 0.0 else 750.0, false, 60.0); gnd(Vector2(ox, y3 + 6))
	vlab(Vector2(ox + 56, out.y + 60), "R1 " + ohm(r1)); vlab(Vector2(ox + 56, (y2 + y3) * 0.5), "R2 " + ohm(r2 if r2 > 0.0 else 750.0))
	bracket(Vector2(ox - 56, out.y + 20), Vector2(ox - 56, out.y + 100), QCOL.voltage, "%s V" % num(vf("vref", 1.25)) if v.has("vref") else "1.25 V", -1)
	dots(PackedVector2Array([Vector2(ox, out.y + 16), Vector2(ox, y3)]), QCOL.current, 6, 70.0)
	txt(Vector2(inn.x - 20, inn.y + 30), "IN", DIM, 16, 1)
	if outlabel != "": tag(Vector2(ox + 20, out.y - 16), outlabel, QCOL.voltage.darkened(0.3), 18, -1); txt(Vector2(ox + 20, out.y + 18), "with IN at %s V" % num(pf("vin", 12.0)), DIM, 16, -1)

func p_minload(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.30; var cy := r.get_center().y - 30
	var L := chip3(Vector2(cx, cy), ["IN", "ADJ", "OUT"], 0.0, 130.0, 80.0)
	var out: Vector2 = L["out"]
	line(out, Vector2(out.x + 150, out.y), QCOL.voltage, 3.0); arrow(Vector2(out.x + 30, out.y - 18), Vector2(out.x + 120, out.y - 18), QCOL.current, 4.0)
	txt(Vector2(out.x + 150, out.y - 44), "a little current must flow out of OUT", QCOL.current.darkened(0.25), 16, 0, true)
	txt(Vector2(out.x + 40, cy + 66), "the chip needs a minimum load: %s mA" % num(vf("minLoadMa", 3.5)), QCOL.current.darkened(0.25), 18, -1, true)
	txt(Vector2(out.x + 40, cy + 98), "its ADJ pin leaks %s µA, which adds to R2's current" % num(vf("iadjUa", 50.0)), DIM, 16, -1)
