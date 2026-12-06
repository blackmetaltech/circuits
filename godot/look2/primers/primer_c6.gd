class_name PrimerC6
extends PrimerC5
## Chapter 6 pictures (Op-Amp Alley): the op-amp and its rails, negative feedback, the inverting and non-inverting stages, decibels and Bode plots,
## gain-bandwidth, slew rate, the thermistor, the comparator and hysteresis, the integrator and its drift.

## an op-amp with its rails; returns the pins. `rails` labels above and below.
func amp_with_rails(pt: Vector2, s := 50.0, rails := 0.0) -> Dictionary:
	var P := opamp(pt, s)
	if rails > 0.0:
		line(Vector2(pt.x - s * 0.2, pt.y - s * 1.9), Vector2(pt.x - s * 0.2, pt.y - s * 0.7), QCOL.voltage, 3.0); line(Vector2(pt.x - s * 0.2, pt.y + s * 0.7), Vector2(pt.x - s * 0.2, pt.y + s * 1.9), SLATE, 3.0)
		txt(Vector2(pt.x + s * 0.2, pt.y - s * 1.9), "+%s V" % num(rails), QCOL.voltage.darkened(0.3), 16, -1, true); txt(Vector2(pt.x + s * 0.2, pt.y + s * 1.9), "−%s V" % num(rails), SLATE.darkened(0.2), 16, -1, true)
	return P

func p_opamp(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.34; var cy := r.get_center().y
	var P := amp_with_rails(Vector2(cx, cy), 56.0, pf("rails", 12.0))
	txt(P.inp + Vector2(-12, 0), "+", INK, 20, 1, true); txt(P.inn + Vector2(-12, 0), "−", INK, 20, 1, true); txt(P.out + Vector2(14, 0), "output", INK, 16, -1, true)
	var bx := r.position.x + r.size.x * 0.76; var h := r.size.y - 100; var top := r.position.y + 50; var rail := pf("rails", 12.0)
	drect(Rect2(bx - 30, top, 60, h), Color(0.86, 0.82, 0.74), true); drect(Rect2(bx - 30, top + h * 0.09, 60, h * 0.82), Color(QCOL.voltage, 0.5), true); drect(Rect2(bx - 30, top, 60, h), INK, false, 2.0)
	line(Vector2(bx - 44, top), Vector2(bx + 44, top), QCOL.voltage, 4.0); line(Vector2(bx - 44, top + h), Vector2(bx + 44, top + h), SLATE, 4.0)
	txt(Vector2(bx + 52, top), "+%s V rail" % num(rail), QCOL.voltage.darkened(0.3), 16, -1, true); txt(Vector2(bx + 52, top + h), "−%s V rail" % num(rail), SLATE.darkened(0.2), 16, -1, true)
	txt(Vector2(bx - 40, top + h * 0.5 - 14), "the output", INK, 16, 1); txt(Vector2(bx - 40, top + h * 0.5 + 14), "reaches here", INK, 16, 1)

func p_open_loop(r: Rect2) -> void:
	var diff := cf("diff", 0.0); var out := rf("out", 0.0); var rail := pf("rails", 12.0)
	var cx := r.position.x + r.size.x * 0.40; var cy := r.get_center().y
	var P := amp_with_rails(Vector2(cx, cy), 50.0, rail)
	line(P.inn, P.inn + Vector2(-40, 0), INK, 3.0); line(P.inp, P.inp + Vector2(-40, 0), INK, 3.0)
	tag(Vector2(r.position.x + 150, r.position.y + 24), "+ is %s µV above −" % num(diff), QCOL.voltage.darkened(0.3), 16)
	var bx: Variant = P.out.x + 60; var top: Variant = cy - 130; var h: Variant = 260.0
	drect(Rect2(bx - 22, top, 44, h), Color(0.86, 0.82, 0.74), true); drect(Rect2(bx - 22, top, 44, h), INK, false, 2.0)
	var y: float = cy - out / rail * h * 0.5
	drect(Rect2(bx - 22, minf(y, cy), 44, absf(y - cy)), QCOL.voltage, true); line(Vector2(bx - 30, cy), Vector2(bx + 30, cy), INK, 2.0)
	tag(Vector2(bx + 90, y), "OUT %s V" % num(out), RED_C if flags.has("clipped") else QCOL.voltage.darkened(0.3), 18)
	if flags.has("clipped"): txt(Vector2(bx + 90, y + 28), "stuck at the rail", RED_C, 16, 0, true)

func _fb_loop(P: Dictionary, top_y: float, label := "Rf", ohms := 0.0, hl := true) -> void:
	var a: Vector2 = P.inn + Vector2(-30, 0); var b: Vector2 = P.out + Vector2(-26, 0)
	line(P.inn, a, INK, 3.0); line(a, Vector2(a.x, top_y), INK, 3.0); line(Vector2(a.x, top_y), Vector2(a.x + 40, top_y), INK, 3.0)
	res(Vector2(a.x + 40, top_y), Vector2(b.x - 40, top_y), ohms, 90.0, hl); line(Vector2(b.x - 40, top_y), Vector2(b.x, top_y), INK, 3.0); line(Vector2(b.x, top_y), b, INK, 3.0); dot(b, 5.0, INK)
	txt(Vector2((a.x + b.x) * 0.5, top_y - 24), label + (" " + ohm(ohms) if ohms > 0.0 else ""), QCOL.resistance.darkened(0.1), 16, 0, true)

func p_neg_fb(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.46; var cy := r.get_center().y + 34
	var P := opamp(Vector2(cx, cy), 56.0)
	line(P.inp, P.inp + Vector2(-50, 0), INK, 3.0); gnd(P.inp + Vector2(-50, 0)); _fb_loop(P, cy - 120.0)
	line(P.inn, P.inn, INK, 3.0)
	var ring := Vector2(cx + 150, cy - 30)
	for k in 3:
		var a := -PI * 0.5 + k * TAU / 3.0
		var p0 := ring + Vector2(cos(a), sin(a)) * 40.0; var p1 := ring + Vector2(cos(a + 1.5), sin(a + 1.5)) * 40.0
		arrow(p0, p1, QCOL.voltage, 3.0, 9.0)
	var words := ["output up", "− input up", "output brought down"]
	txt(ring + Vector2(60, -40), "1  " + words[0], INK, 16, -1, true); txt(ring + Vector2(60, 0), "2  " + words[1], INK, 16, -1, true); txt(ring + Vector2(60, 40), "3  " + words[2], INK, 16, -1, true)
	txt(Vector2(cx - 150, r.end.y - 20), "the output corrects itself until − matches +", DIM, 16, 0)

func _inv(r: Rect2, rin: float, rfv: float, cap_instead := false, hl := true) -> Dictionary:
	var cx := r.position.x + maxf(r.size.x * 0.58, 300.0); var cy := r.get_center().y + 34
	var P := opamp(Vector2(cx, cy), 52.0)
	line(P.inp, P.inp + Vector2(-40, 0), INK, 3.0); gnd(P.inp + Vector2(-40, 0))
	var a: Vector2 = P.inn + Vector2(-30, 0)
	line(P.inn, a, INK, 3.0); res(a + Vector2(-120, 0), a, rin, 90.0); vlab(a + Vector2(-60, 30), "Rin " + ohm(rin)); line(a + Vector2(-170, 0), a + Vector2(-120, 0), INK, 3.0); txt(a + Vector2(-176, 0), "in", INK, 16, 1, true)
	var top_y: Variant = cy - clampf(r.size.y * 0.42, 80.0, 112.0); var b: Vector2 = P.out + Vector2(-26, 0)
	line(a, Vector2(a.x, top_y), INK, 3.0); line(Vector2(a.x, top_y), Vector2(a.x + 30, top_y), INK, 3.0)
	if cap_instead: cap(Vector2(a.x + 30, top_y), Vector2(b.x - 30, top_y), QCOL.charge); txt(Vector2((a.x + b.x) * 0.5, top_y - 26), "capacitor", QCOL.charge.darkened(0.1), 16, 0, true)
	else: res(Vector2(a.x + 30, top_y), Vector2(b.x - 30, top_y), rfv, 90.0, hl); vlab(Vector2((a.x + b.x) * 0.5, top_y - 28), "Rf " + (ohm(rfv) if rfv > 0.0 else ""))
	line(Vector2(b.x - 30, top_y), Vector2(b.x, top_y), INK, 3.0); line(Vector2(b.x, top_y), b, INK, 3.0); dot(b, 5.0, INK); dot(a, 5.0, INK)
	var cur: Vector2 = a + Vector2(-96, 18)
	return {"P": P, "a": a, "top": top_y, "b": b}

## the picture's rect without the strip the captions at its foot need (the amplifier is drawn in what is left)
func _above(r: Rect2, strip: float) -> Rect2: return Rect2(r.position, Vector2(r.size.x, r.size.y - strip))

func p_inverting(r: Rect2) -> void:
	var rfv := cf("rf", 36.0) * 1000.0; var gain := rf("gain", -2.0)
	var S := _inv(r, pf("rIn", 16000.0), rfv)
	var a: Vector2 = S.a
	arrow(a + Vector2(-146, -16), a + Vector2(-80, -16), QCOL.current, 4.0, 11.0)
	arrow(Vector2(a.x + 40, S.top - 18), Vector2(a.x + 110, S.top - 18), QCOL.current, 4.0, 11.0)
	tag(Vector2(r.position.x + r.size.x * 0.20, r.end.y - 34), "gain %s" % num(gain), QCOL.gain.darkened(0.15), 20)
	tag(Vector2(r.position.x + r.size.x * 0.52, r.end.y - 34), "out peak %s V" % num(rf("outPeak", 0.1)), QCOL.voltage.darkened(0.3), 16)
	txt(Vector2(r.position.x + r.size.x * 0.70, r.end.y - 34), "no current enters the − pin", DIM, 16, -1)

func p_rin_source(r: Rect2) -> void:
	var cy := r.get_center().y; var x0 := r.position.x + r.size.x * 0.06
	pack(Vector2(x0 + 20, cy + 50), Vector2(x0 + 20, cy - 50), 1, false); txt(Vector2(x0 + 50, cy), "source", DIM, 16, -1, true)
	line(Vector2(x0 + 20, cy - 50), Vector2(x0 + 90, cy - 50), INK, 3.0); res(Vector2(x0 + 90, cy - 50), Vector2(x0 + 230, cy - 50), pf("rSource", 360.0), 90.0); vlab(Vector2(x0 + 160, cy - 80), "own " + ohm(pf("rSource", 360.0)))
	line(Vector2(x0 + 230, cy - 50), Vector2(x0 + 270, cy - 50), INK, 3.0); res(Vector2(x0 + 270, cy - 50), Vector2(x0 + 410, cy - 50), pf("rIn", 16000.0), 90.0, true); vlab(Vector2(x0 + 340, cy - 80), "Rin " + ohm(pf("rIn", 16000.0)))
	line(Vector2(x0 + 410, cy - 50), Vector2(x0 + 470, cy - 50), INK, 3.0); txt(Vector2(x0 + 490, cy - 50), "to the − pin", DIM, 16, -1, true)
	bracket(Vector2(x0 + 90, cy - 18), Vector2(x0 + 410, cy - 18), QCOL.resistance, "together they are Rin", 1)
	tag(Vector2(x0 + 330, cy + 90), "gain %s with it, %s without" % [num(vf("gainWith", -4.6)), num(vf("gainWithout", -4.7))], QCOL.gain.darkened(0.15), 17)

func p_source_r(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.28; var cy := r.position.y + clampf(r.size.y * 0.68, 146.0, 240.0)
	# from the top: the sensor's name, the box with the bracket's words and line, the resistor with its name under it, the battery
	rrect(Rect2(cx - 150, cy - 122, 300, 190), Color(1, 1, 1, 0.12), DIM, 2.0, 10.0); txt(Vector2(cx, cy - 138), "a sensor", INK, 16, 0, true)
	pack(Vector2(cx - 120, cy + 40), Vector2(cx - 120, cy - 40), 1, false); txt(Vector2(cx - 96, cy + 20), "%s V" % num(pf("emf", 0.36)), QCOL.voltage.darkened(0.3), 16, -1, true)
	res(Vector2(cx - 120, cy - 40), Vector2(cx + 100, cy - 40), pf("rInside", 360000.0), 120.0, true); txt(Vector2(cx - 10, cy - 12), "inside " + ohm(pf("rInside", 360000.0)), QCOL.resistance.darkened(0.1), 16, 0, true)
	line(Vector2(cx + 100, cy - 40), Vector2(cx + 150, cy - 40), INK, 3.0); line(Vector2(cx - 120, cy + 40), Vector2(cx + 150, cy + 40), SLATE, 3.0); dot(Vector2(cx + 150, cy - 40), 6.0, INK); dot(Vector2(cx + 150, cy + 40), 6.0, INK)
	bracket(Vector2(cx - 120, cy - 78), Vector2(cx + 100, cy - 78), QCOL.voltage, "big drop inside", -1)
	var bx := maxf(r.position.x + r.size.x * 0.72, cx + 345.0)
	arrow(Vector2(cx + 162, cy + 6), Vector2(cx + 222, cy + 6), QCOL.current, 4.0, 11.0)
	txt(Vector2(cx + 218, cy - 44), "a stage", QCOL.current.darkened(0.25), 16, 0, true); txt(Vector2(cx + 218, cy - 18), "draws current", QCOL.current.darkened(0.25), 16, 0, true)
	var by := r.end.y - 38.0; var hb := clampf(by - (r.position.y + 40.0), 90.0, 150.0)
	vbar(Vector2(bx - 60, by), hb, 1.0, QCOL.voltage, 26); vbar(Vector2(bx + 120, by), hb, clampf(vf("sensorUnderLoad", 0.0) / maxf(pf("emf", 0.36), 0.01), 0.02, 1.0), QCOL.voltage, 26)
	txt(Vector2(bx - 60, by + 22), "EMF", INK, 16, 0, true); txt(Vector2(bx + 120, by + 22), "terminals", INK, 16, 0, true)
	tag(Vector2(bx + 30, r.position.y + 16), "at the terminals: %s V" % num(vf("sensorUnderLoad", 0.0)), QCOL.voltage.darkened(0.3), 17)

func p_noninv(r: Rect2) -> void:
	var rfv := cf("rf", 0.0) * 1000.0
	var cx := r.position.x + r.size.x * 0.56; var cy := r.get_center().y + 34
	var P := opamp(Vector2(cx, cy), 52.0)
	var emf := pf("emf", 0.36)
	pack(Vector2(P.inp.x - 190, P.inp.y + 40), Vector2(P.inp.x - 190, P.inp.y - 40), 1, false); line(Vector2(P.inp.x - 190, P.inp.y - 40), Vector2(P.inp.x - 150, P.inp.y - 40), INK, 3.0); res(Vector2(P.inp.x - 150, P.inp.y - 40), Vector2(P.inp.x - 90, P.inp.y - 40), pf("rInside", 360000.0), 56.0)
	line(Vector2(P.inp.x - 90, P.inp.y - 40), Vector2(P.inp.x - 40, P.inp.y - 40), INK, 3.0); line(Vector2(P.inp.x - 40, P.inp.y - 40), P.inp, INK, 3.0); line(P.inp, P.inp + Vector2(-40, 0), INK, 3.0); gnd(Vector2(P.inp.x - 190, P.inp.y + 40))
	txt(Vector2(P.inp.x - 190, P.inp.y - 70), "sensor %s V" % num(emf), QCOL.voltage.darkened(0.3), 16, 0, true)
	var b: Vector2 = P.out + Vector2(-26, 0); var a: Vector2 = P.inn + Vector2(-30, 0)
	line(P.inn, a, INK, 3.0); dot(a, 5.0, INK); dot(b, 5.0, INK)
	var top := cy - 116.0
	if rfv <= 0.0: line(a, Vector2(a.x, top), INK, 3.0); line(Vector2(a.x, top), Vector2(b.x, top), INK, 3.0); line(Vector2(b.x, top), b, INK, 3.0); txt(Vector2((a.x + b.x) * 0.5, top - 22), "a wire: the output is tied to −", DIM, 16, 0, true)
	else:
		line(a, Vector2(a.x, top), INK, 3.0); line(Vector2(a.x, top), Vector2(a.x + 30, top), INK, 3.0); res(Vector2(a.x + 30, top), Vector2(b.x - 30, top), rfv, 80.0, true); line(Vector2(b.x - 30, top), Vector2(b.x, top), INK, 3.0); line(Vector2(b.x, top), b, INK, 3.0); vlab(Vector2((a.x + b.x) * 0.5, top - 28), "Rf " + ohm(rfv))
		line(a, Vector2(a.x, a.y + 44), INK, 3.0); res(Vector2(a.x, a.y + 44), Vector2(a.x, a.y + 104), pf("rg", 16000.0), 40.0); gnd(Vector2(a.x, a.y + 108)); vlab(Vector2(a.x + 44, a.y + 76), "Rg " + ohm(pf("rg", 16000.0)))
	tag(Vector2(P.out.x + 60, cy - 50), "out %s V" % num(rf("out", 0.36)), QCOL.voltage.darkened(0.3), 18); tag(Vector2(P.inp.x - 190, minf(cy + 110, r.end.y - 16.0)), "sensor pin %s V: it is not loaded" % num(rf("sensor", 0.36)), QCOL.voltage.darkened(0.3), 16, -1)

func p_db(r: Rect2) -> void:
	var rows := [[60, "×1000", vf("db1000", 60.0)], [40, "×100", vf("db100", 40.0)], [20, "×10", vf("db10", 20.0)], [0, "×1", vf("db1", 0.0)], [-3, "×0.71", vf("dbDown", -3.0)]]
	var x0 := r.position.x + r.size.x * 0.22; var h := (r.size.y - 60.0) / 5.0
	for i in 5:
		var y := r.position.y + 30 + i * h; var w := 90.0 + 70.0 * (4 - i) if i < 4 else 70.0
		rrect(Rect2(x0, y, 300, h - 8), Color(QCOL.gain, 0.18), QCOL.gain.darkened(0.2), 2.5, 6.0)
		txt(Vector2(x0 + 24, y + (h - 8) * 0.5), "%s" % rows[i][1], QCOL.gain.darkened(0.3), 22, -1, true); txt(Vector2(x0 + 280, y + (h - 8) * 0.5), "%s dB" % num(float(rows[i][2])), QCOL.gain.darkened(0.3), 20, 1, true)
	txt(Vector2(x0 + 320, r.position.y + 30 + 1.5 * h), "every ten times more: 20 dB more", DIM, 16, -1)
	txt(Vector2(x0 + 320, r.position.y + 30 + 4.5 * h), "half the power: 3 dB down", DIM, 16, -1)

func p_bode(r: Rect2) -> void:
	var S := _inv(_above(r, 96.0), pf("rIn", 16000.0), pf("rF", 75000.0))
	tag(Vector2(r.position.x + r.size.x * 0.4, r.end.y - 76), "flat at %s dB, then down" % num(vf("flatDb", 25.7)), QCOL.gain.darkened(0.15), 16)
	txt(Vector2(r.position.x + r.size.x * 0.4, r.end.y - 46), "20 dB for every ten times the frequency", QCOL.gain.darkened(0.3), 16, 0, true)
	txt(Vector2(r.position.x + r.size.x * 0.4, r.end.y - 14), "3 dB down at %s kHz" % num(vf("cornerHz", 259000.0) / 1000.0), DIM, 16, 0)

func p_gbw(r: Rect2) -> void:
	var rfv := cf("rf", 75.0) * 1000.0
	var S := _inv(_above(r, 56.0), pf("rIn", 16000.0), rfv)
	tag(Vector2(r.position.x + r.size.x * 0.20, r.end.y - 46), "gain %s" % num(rf("gain", 4.0)), QCOL.gain.darkened(0.15), 20); tag(Vector2(r.position.x + r.size.x * 0.52, r.end.y - 46), "corner %s kHz" % num(rf("corner", 100.0)), QCOL.time, 17)
	txt(Vector2(r.position.x + r.size.x * 0.50, r.end.y - 14), "gain × bandwidth stays near %s kHz" % num(vf("gbwHz", 700000.0) / 1000.0), DIM, 16, 0)

func p_noise_gain(r: Rect2) -> void:
	var S := _inv(_above(r, 50.0), pf("rIn", 16000.0), pf("rf", 75000.0))
	var a: Vector2 = S.a; var b: Vector2 = S.b
	bracket(Vector2(a.x - 130, S.top + 40), Vector2(b.x, S.top + 40), QCOL.gain, "", 1)
	tag(Vector2(r.position.x + r.size.x * 0.34, r.end.y - 40), "the op-amp counts 1 + Rf / Rin = %s" % num(vf("noiseGain", 42.0)), QCOL.gain.darkened(0.15), 17)
	txt(Vector2(r.position.x + r.size.x * 0.34, r.end.y - 6), "though the signal gain is only %s" % num(vf("gain3", 41.0)), DIM, 16, 0)

func p_slew(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.06; var x1 := r.end.x - r.size.x * 0.06; var yc := r.get_center().y; var amp := r.size.y * 0.30
	axes_xy(x0, x1, yc, r.position.y + 30, r.end.y - 40)
	var want := sine_pts(x0, x1, yc, amp, 1.5, 0.0, 120)
	for i in range(0, want.size() - 1, 2): line(want[i], want[i + 1], Color(DIM, 0.7), 2.0)
	var out := PackedVector2Array(); var yv := 0.0; var dt := 1.0 / 120.0; var lim := 0.06
	for i in 121:
		var tgt := sin(TAU * 1.5 * i / 120.0) * amp
		yv += clampf(tgt - yv, -amp * lim * 1.0, amp * lim * 1.0); out.append(Vector2(lerpf(x0, x1, i / 120.0), yc - yv))
	poly(out, QCOL.voltage, 4.0)
	sketch(Vector2(x1, r.end.y - 20))
	tag(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 18), "dashed: the sine asked for", DIM, 16); tag(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 46), "solid: what the output manages (straight ramps)", QCOL.voltage.darkened(0.3), 16)

func p_slew_demo(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.50; var cy := r.get_center().y + 20
	var P := opamp(Vector2(cx, cy), 46.0)
	line(P.inp, P.inp + Vector2(-60, 0), INK, 3.0); poly(sine_pts(P.inp.x - 140, P.inp.x - 66, P.inp.y, 8.0, 2.0, 0.0, 30), QCOL.voltage, 3.0)
	var a: Vector2 = P.inn + Vector2(-30, 0); var b: Vector2 = P.out + Vector2(-24, 0); var top := cy - 98.0
	line(P.inn, a, INK, 3.0); line(a, Vector2(a.x, top), INK, 3.0); res(Vector2(a.x + 20, top), Vector2(b.x - 20, top), pf("rf", 36000.0), 70.0); line(Vector2(a.x, top), Vector2(a.x + 20, top), INK, 3.0); line(Vector2(b.x - 20, top), Vector2(b.x, top), INK, 3.0); line(Vector2(b.x, top), b, INK, 3.0)
	line(a, Vector2(a.x, a.y + 40), INK, 3.0); res(Vector2(a.x, a.y + 40), Vector2(a.x, a.y + 100), pf("rg", 16000.0), 36.0); gnd(Vector2(a.x, a.y + 104))
	vlab(Vector2((a.x + b.x) * 0.5, top + 26), "Rf " + ohm(pf("rf", 36000.0))); vlab(Vector2(a.x + 52, a.y + 70), "Rg " + ohm(pf("rg", 16000.0)))
	var slew: bool = flags.has("slewing")
	# round 2: the readings stack at the top left, clear of Rg and of each other on a short picture (1280x800)
	tag(Vector2(r.position.x + 12, r.position.y + 14), "asked: %s V/µs" % num(rf("asked", 0.04)), QCOL.voltage.darkened(0.3), 16, -1); tag(Vector2(r.position.x + 12, r.position.y + 42), ("the chip gives: %s V/µs, it cannot keep up" if slew else "the chip gives: %s V/µs") % num(rf("slope", 0.04)), RED_C if slew else QCOL.voltage.darkened(0.3), 16, -1)


func p_ntc_curve(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.36; var cy := r.get_center().y
	res(Vector2(cx - 90, cy), Vector2(cx + 90, cy), 0.0, 130.0, true); dl(Vector2(cx - 50, cy + 28), Vector2(cx + 50, cy - 28), INK, 3.0, true); txt(Vector2(cx + 56, cy - 40), "t°", INK, 16, -1, true)
	txt(Vector2(cx, cy + 54), "a thermistor: its resistance falls as it warms", INK, 16, 0, true)
	thermo(Vector2(cx - 120, cy - 70), 90.0, 0.5)
	var ws := [["0 °C", vf("r0Kohm", 33.6)], ["40 °C", vf("r40Kohm", 5.3)], ["80 °C", vf("r80Kohm", 1.3)]]
	for i in 3: txt(Vector2(cx - 112 + i * 112, cy + 100), "%s: %s kΩ" % [ws[i][0], num(float(ws[i][1]))], QCOL.resistance.darkened(0.1), 16, 0, true)

func p_ntc_divider(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.34; var y0 := r.position.y + 50; var y1 := r.end.y - 36; var ym := (y0 + y1) * 0.5
	line(Vector2(cx, y0), Vector2(cx, y0 + 14), QCOL.voltage, 4.0); txt(Vector2(cx + 12, y0 - 18), "%s V" % num(pf("rail", 5.0)), QCOL.voltage.darkened(0.3), 16, -1, true)
	res(Vector2(cx, y0 + 14), Vector2(cx, ym - 8), 0.0, 66.0, true); dl(Vector2(cx - 22, ym - 50), Vector2(cx + 22, y0 + 40), INK, 3.0, true); txt(Vector2(cx + 50, (y0 + ym) * 0.5), "thermistor", QCOL.resistance.darkened(0.1), 16, -1, true)
	dot(Vector2(cx, ym), 6.0, INK); txt(Vector2(cx + 12, ym - 2), "OUT", INK, 16, -1, true); vres(cx, ym + 8, y1 - 16, pf("rFixed", 10000.0), false, 66.0); txt(Vector2(cx - 40, (ym + y1) * 0.5 + 6), "fixed " + ohm(pf("rFixed", 10000.0)), QCOL.resistance.darkened(0.1), 16, 1, true)
	line(Vector2(cx, y1 - 16), Vector2(cx, y1), SLATE, 3.0); gnd(Vector2(cx, y1))
	var bx := r.position.x + r.size.x * 0.72; var h := y1 - y0 - 10
	thermo(Vector2(bx - 60, y1 - 10), h * 0.8, 0.5 + 0.4 * sin(t * 0.8)); txt(Vector2(bx - 60, y1 + 24), "warmer", QCOL.temperature.darkened(0.15), 16, 0, true)
	vbar(Vector2(bx + 50, y1), h, 0.5 + 0.4 * sin(t * 0.8), QCOL.voltage, 36); txt(Vector2(bx + 50, y1 + 24), "OUT rises", QCOL.voltage.darkened(0.3), 16, 0, true)

func p_comparator(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.40; var cy := r.get_center().y + 20
	var P := opamp(Vector2(cx, cy), 52.0)
	line(P.inp, P.inp + Vector2(-50, 0), INK, 3.0); line(P.inn, P.inn + Vector2(-50, 0), INK, 3.0)
	var ox: Vector2 = P.out + Vector2(0, 0)
	rrect(Rect2(cx - 26, cy - 22, 70, 44), Color(1, 1, 1, 0.12), DIM, 1.5, 6.0)
	var tn := Vector2(cx + 8, cy + 6); dcirc(tn, 14.0, Color(0.9, 0.87, 0.8)); darc(tn, 14.0, 0, TAU, 16, INK, 2.0, true); line(tn + Vector2(0, 14), tn + Vector2(0, 40), SLATE, 3.0); gnd(tn + Vector2(0, 40))
	txt(ox + Vector2(-10, 52), "open collector", DIM, 16, 0, true)
	var px := ox.x + 100
	line(ox, Vector2(px, ox.y), INK, 3.0); dot(Vector2(px, ox.y), 6.0, INK); line(Vector2(px, ox.y), Vector2(px, ox.y - 20), INK, 3.0); vres(px, ox.y - 20, ox.y - 100, pf("rPullup", 3900.0), false, 50.0); line(Vector2(px - 30, ox.y - 100), Vector2(px + 30, ox.y - 100), QCOL.voltage, 4.0)
	txt(Vector2(px + 40, ox.y - 62), "pull-up " + ohm(pf("rPullup", 3900.0)), QCOL.resistance.darkened(0.1), 16, -1, true); txt(Vector2(px + 14, ox.y - 118), "%s V" % num(pf("rail", 5.0)), QCOL.voltage.darkened(0.3), 16, -1, true)
	txt(Vector2(px + 20, ox.y + 12), "OUT", INK, 16, -1, true)

func p_chatter(r: Rect2) -> void:
	var noise := cf("noise", 25.0); var sw_n := rf("switches", 3.0)
	var x0 := r.position.x + r.size.x * 0.08; var x1 := r.end.x - r.size.x * 0.08; var yb := r.end.y - 70; var yt := r.position.y + 50
	var ymid := (yt + yb) * 0.5
	line(Vector2(x0, ymid), Vector2(x1, ymid), INK, 1.5); txt(Vector2(x1, ymid - 14), "threshold", DIM, 16, 1)
	var pts := PackedVector2Array(); var cross := 0; var last := 0
	var nmax := 70.0
	for i in 161:
		var f := i / 160.0; var base := (f - 0.5) * 0.35; var wob := sin(f * 61.0 + 1.0) * 0.5 + sin(f * 133.0) * 0.5
		var v := base * 0.6 + wob * noise / nmax * 0.30
		pts.append(Vector2(lerpf(x0, x1, f), ymid - v * (yb - yt) * 1.6))
	poly(pts, QCOL.voltage, 3.0)
	sketch(Vector2(x1, yb + 54))
	txt(Vector2((x0 + x1) * 0.5, yb + 26), "a slow input with %s mV of noise" % num(noise), DIM, 16, 0)
	tag(Vector2((x0 + x1) * 0.5, r.position.y + 24), "the output switches %s times" % num(sw_n), RED_C if sw_n > 2.0 else OKC, 20)

func p_hysteresis(r: Rect2) -> void:
	var x0 := r.position.x + r.size.x * 0.10; var x1 := r.position.x + r.size.x * 0.66; var yb := r.end.y - 70; var yt := r.position.y + 56
	axes_xy(x0, x1, yb, yt, yb)
	var lo := vf("lower", 1.97); var up := vf("upper", 2.22); var span := up + (up - lo) * 3.0; var base := lo - (up - lo) * 3.0
	var xl := lerpf(x0 + 30, x1 - 30, (lo - base) / (span - base)); var xu := lerpf(x0 + 30, x1 - 30, (up - base) / (span - base))
	drect(Rect2(xl, yt, xu - xl, yb - yt), Color(QCOL.voltage, 0.12), true)
	line(Vector2(x0, yb - 10), Vector2(xu, yb - 10), QCOL.voltage, 4.0); line(Vector2(xu, yb - 10), Vector2(xu, yt + 10), QCOL.voltage, 4.0); line(Vector2(xu, yt + 10), Vector2(x1, yt + 10), QCOL.voltage, 4.0)
	line(Vector2(x1, yt + 10), Vector2(xl, yt + 10), Color(QCOL.voltage, 0.55), 4.0); line(Vector2(xl, yt + 10), Vector2(xl, yb - 10), Color(QCOL.voltage, 0.55), 4.0); line(Vector2(xl, yb - 10), Vector2(x0, yb - 10), Color(QCOL.voltage, 0.55), 4.0)
	arrow(Vector2(xu - 60, yb - 10), Vector2(xu - 20, yb - 10), QCOL.voltage, 3.0, 9.0); arrow(Vector2(xu, yb - 60), Vector2(xu, yb - 100), QCOL.voltage, 3.0, 9.0); arrow(Vector2(xl + 60, yt + 10), Vector2(xl + 20, yt + 10), QCOL.voltage, 3.0, 9.0)
	txt(Vector2(xu + 10, (yt + yb) * 0.5), "rising: switches at %s V" % num(up), QCOL.voltage.darkened(0.3), 16, -1, true); txt(Vector2(maxf(xl, x0 + 70.0), yt - 10), "falling: at %s V" % num(lo), QCOL.voltage.darkened(0.3), 16, 0, true)
	sketch(Vector2(r.end.x - 4, r.position.y + 20))
	txt(Vector2((xl + xu) * 0.5, yb + 28), "gap %s V" % num(vf("gap", 0.25)), QCOL.voltage.darkened(0.3), 16, 0, true); txt(Vector2((x0 + x1) * 0.5, yb + 54), "input", DIM, 16, 0)

func p_integrator(r: Rect2) -> void:
	var S := _inv(_above(r, 56.0), pf("rIn", 16000.0), 0.0, true)
	var x0 := r.position.x + r.size.x * 0.02; var w := r.size.x * 0.18
	tag(Vector2(r.position.x + r.size.x * 0.20, r.end.y - 46), "steady in: a steadily falling ramp out", QCOL.voltage.darkened(0.3), 16, -1)
	txt(Vector2(r.position.x + r.size.x * 0.20, r.end.y - 14), "a square in: a triangle out. Ramp %s V/s" % num(vf("rampRate", 1000.0)), DIM, 16, -1)

func p_drift(r: Rect2) -> void:
	var off := cf("offset", 14.0); var rate := rf("rate", -26.0); var endv := rf("endV", -5.0)
	var S := _inv(_above(r, 50.0), pf("rIn", 16000.0), 0.0, true)
	arrow(S.a + Vector2(-70, -4), S.a + Vector2(-70, -34), QCOL.voltage, 3.0, 9.0); txt(S.a + Vector2(-82, -50), "%s mV of offset" % num(off), QCOL.voltage.darkened(0.3), 16, 1, true)   # above the resistor: its name sits below it
	var x0 := r.position.x + r.size.x * 0.06; var x1 := r.position.x + r.size.x * 0.42; var yc := r.end.y - 70.0
	tag(Vector2(r.position.x + r.size.x * 0.34, r.end.y - 40), "ramp %s V/s, after the run %s V" % [num(rate), num(endv)], RED_C if flags.has("clipped") else QCOL.voltage.darkened(0.3), 16)
	if flags.has("clipped"): txt(Vector2(r.position.x + r.size.x * 0.34, r.end.y - 10), "it drifts to the rail", RED_C, 16, 0, true)
