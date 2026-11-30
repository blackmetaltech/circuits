class_name PrimerC1
extends PrimerPaint
## Chapter 1 pictures (First Light): the loop, push, amps, ohms, the LED, series and parallel, a tired battery, shares, power, a battery's inside, nodes.
## Every `p_<pic>` draws one step's picture in the rect it is given; numbers come from the step's params, values and the demo's current setting.

func spd(ma: float) -> float: return clampf(ma * 6.0, 28.0, 240.0)

## a loop with a pack on its left edge and the given parts on top (and right / bottom): returns {path, at}
func std_loop(r: Rect2, top: Array, cells := 4, ma := 6.0, right := [], bottom := [], dots_n := 14, plen := 110.0) -> Dictionary:
	var res := rloop(r, {"left": [{"k": "pack", "cells": cells, "plus_at_a": false, "id": "pack", "len": plen}], "top": top, "right": right, "bottom": bottom}, true, dots_n, spd(ma))
	var pk: Vector2 = res.at.pack
	txt(pk + Vector2(-20, -plen * 0.5 - 14), "+", INK, 20, 0, true); txt(pk + Vector2(-20, plen * 0.5 + 14), "−", INK, 20, 0, true)
	return res

func main_rect(r: Rect2, left := 0.20, width := 0.46) -> Rect2:
	return Rect2(r.position + Vector2(r.size.x * left, 66), Vector2(r.size.x * width, r.size.y - 66 - 56))

func p_loop(r: Rect2) -> void:
	var lr := main_rect(r)
	var L := std_loop(lr, [{"k": "res", "ohms": pf("rOhm", 750.0), "id": "r"}], int(pf("cells", 4)), 6.4)
	var rp: Vector2 = L.at.r
	arrow(Vector2(rp.x - 70, lr.position.y - 30), Vector2(rp.x + 70, lr.position.y - 30), QCOL.current, 5.0); txt(Vector2(rp.x, lr.position.y - 54), "current", QCOL.current.darkened(0.2), 16, 0, true)
	vlab(rp + Vector2(0, 34), ohm(pf("rOhm", 750.0)))
	var pk: Vector2 = L.at.pack
	txt(pk + Vector2(-34, 0), "%s V" % num(pf("packV", 4.8)), QCOL.voltage.darkened(0.25), 16, 1, true)
	var ir := Rect2(r.position + Vector2(r.size.x * 0.74, r.size.y * 0.34), Vector2(r.size.x * 0.20, r.size.y * 0.36))
	rloop(ir, {"left": [{"k": "pack", "cells": 4, "plus_at_a": false, "len": 64}], "top": [{"k": "gap", "len": 56}], "bottom": [], "right": []}, false)
	txt(Vector2(ir.get_center().x, ir.end.y + 30), "wire cut: nothing flows", DIM, 16)

func p_push(r: Rect2) -> void:
	var lr := main_rect(r, 0.28, 0.42)
	var L := std_loop(lr, [{"k": "res", "ohms": pf("rOhm", 750.0), "id": "r"}], 4, 6.0)
	var pk: Vector2 = L.at.pack
	var vv := pf("packV", 4.8)
	vbar(Vector2(lr.position.x - 78, lr.end.y), lr.size.y, 1.0, QCOL.voltage, 28)
	txt(Vector2(lr.position.x - 78, lr.position.y - 22), "%s V" % num(vv), QCOL.voltage.darkened(0.3), 16, 0, true)
	var m := meter(Vector2(lr.get_center().x + 10, lr.get_center().y + 4), "%s V" % num(vv), "voltage", 18)
	leads(m, Vector2(pk.x, pk.y - 55), Vector2(pk.x, pk.y + 55))
	gnd(Vector2(lr.position.x, lr.end.y)); txt(Vector2(lr.position.x + 22, lr.end.y + 26), "GND  0 V", SLATE.darkened(0.2), 16, -1, true)

func p_amps(r: Rect2) -> void:
	var lr := main_rect(r, 0.18, 0.42); lr.size.y -= 34
	var ma := pf("ma", 6.4)
	var L := std_loop(lr, [{"k": "res", "ohms": pf("rOhm", 750.0), "id": "r"}], 4, ma)
	var rp: Vector2 = L.at.r
	var clip := Vector2(lr.end.x, lr.get_center().y)
	var m := meter(Vector2(lr.end.x + 120, lr.get_center().y), "%s mA" % num(ma), "current", 18)
	line(Vector2(m.position.x, m.get_center().y), clip, Color(0.12, 0.12, 0.12), 3.0); c.draw_rect(Rect2(clip.x - 8, clip.y - 10, 16, 20), Color(0.30, 0.31, 0.34), true)
	vlab(rp + Vector2(0, 34), ohm(pf("rOhm", 750.0)))
	var bar := Rect2(r.position.x + r.size.x * 0.12, r.end.y - 58, r.size.x * 0.76, 20)
	c.draw_rect(bar, Color(0.86, 0.82, 0.74), true)
	for i in 100: c.draw_line(Vector2(bar.position.x + bar.size.x * i / 100.0, bar.position.y), Vector2(bar.position.x + bar.size.x * i / 100.0, bar.end.y), Color(QCOL.current, 0.6), 1.5)
	c.draw_rect(bar, INK, false, 2.0)
	c.draw_rect(Rect2(bar.position.x, bar.position.y, maxf(3.0, bar.size.x * ma / 1000.0), bar.size.y), QCOL.current, true)
	txt(Vector2(bar.get_center().x, bar.position.y - 20), "1000 mA make 1 A", INK, 16, 0, true)
	txt(Vector2(bar.position.x + 8, bar.end.y + 20), "this %s mA" % num(ma), QCOL.current.darkened(0.25), 16, -1, true)

## two loops, one pack each: the small resistor lets a lot through, the big one a little
func _mini(r: Rect2, ohms: float, ma: float, label: String) -> void:
	var L := std_loop(r, [{"k": "res", "ohms": ohms, "id": "r"}], 4, ma, [], [], int(clampf(ma * 0.9, 4.0, 18.0)), 70.0)
	var rp: Vector2 = L.at.r
	vlab(rp + Vector2(0, 32), ohm(ohms))
	var m := meter(Vector2(r.get_center().x + 10, r.get_center().y), "%s mA" % num(ma), "current", 17)
	txt(Vector2(r.get_center().x, r.end.y + 34), label, DIM, 16)

func p_resistor(r: Rect2) -> void:
	var w := r.size.x * 0.40; var h := r.size.y - 150
	_mini(Rect2(r.position + Vector2(r.size.x * 0.06, 70), Vector2(w, h)), pf("rLeft", 360.0), vf("i1"), "a small resistor: a big current")
	_mini(Rect2(r.position + Vector2(r.size.x * 0.54, 70), Vector2(w, h)), pf("rRight", 1500.0), vf("i3"), "a big resistor: a small current")

func p_ohm_volts(r: Rect2) -> void:
	var lr := main_rect(r, 0.26, 0.58); lr.size.y -= 20
	var cells := int(cf("cells", 4)); var ma := rf("ma", 1.6)
	var L := std_loop(lr, [{"k": "res", "ohms": pf("rOhm", 750.0), "id": "r"}], cells, ma, [], [], 12, 120.0)
	var pk: Vector2 = L.at.pack
	txt(pk + Vector2(-36, 0), "%s V" % num(rf("volts", 1.2)), QCOL.voltage.darkened(0.25), 16, 1, true)
	var m := meter(Vector2(lr.get_center().x, lr.get_center().y + 6), "%s mA" % num(ma), "current", 18)
	vlab(L.at.r + Vector2(0, 34), ohm(pf("rOhm", 750.0)))
	txt(Vector2(lr.get_center().x, lr.end.y + 36), "%d cell%s, 1.2 V each" % [cells, "" if cells == 1 else "s"], DIM, 16)

func p_ohm_law(r: Rect2) -> void:
	var rs := [pf("rLow", 360.0), pf("rMid", 750.0), pf("rHigh", 1500.0)]
	var cur := cf("r", rs[0]); var ma := rf("ma", 13.3)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.24, 56), Vector2(r.size.x * 0.52, r.size.y - 56 - 96))
	var L := std_loop(lr, [{"k": "res", "ohms": cur, "id": "r", "hl": true}], 4, ma)
	vlab(L.at.r + Vector2(0, 34), ohm(cur))
	meter(Vector2(lr.get_center().x, lr.get_center().y + 6), "%s mA" % num(ma), "current", 18)
	txt(L.at.pack + Vector2(-34, 0), "%s V" % num(pf("packV", 4.8)), QCOL.voltage.darkened(0.25), 16, 1, true)
	for i in 3:   # the tray
		var cx := r.position.x + r.size.x * (0.30 + 0.2 * i); var on: bool = absf(float(rs[i]) - cur) < 1e-6
		if on: rrect(Rect2(cx - 62, r.end.y - 62, 124, 54), Color(QCOL.resistance, 0.18), QCOL.resistance, 3.0, 8.0)
		res(Vector2(cx - 48, r.end.y - 44), Vector2(cx + 48, r.end.y - 44), float(rs[i]), 0.0, on)
		txt(Vector2(cx, r.end.y - 18), ohm(float(rs[i])), QCOL.resistance.darkened(0.1), 16, 0, on)

func p_led_way(r: Rect2) -> void:
	var cx := r.position.x + r.size.x * 0.20; var top := r.position.y + 28
	# the 5 mm LED drawn large: dome, flat rim on the K side, long leg A, short leg K
	var red := Color(0.86, 0.16, 0.12)
	c.draw_circle(Vector2(cx, top + 56), 42, Color(red, 0.85)); c.draw_rect(Rect2(cx - 42, top + 56, 84, 40), Color(red, 0.85), true)
	c.draw_rect(Rect2(cx - 50, top + 90, 100, 10), Color(0.80, 0.30, 0.25), true); c.draw_rect(Rect2(cx + 40, top + 56, 10, 44), Color(0.55, 0.12, 0.10), true)
	c.draw_arc(Vector2(cx, top + 56), 42, PI, TAU, 24, INK, 2.0, true); c.draw_line(Vector2(cx - 42, top + 56), Vector2(cx - 42, top + 90), INK, 2.0, true); c.draw_line(Vector2(cx + 42, top + 56), Vector2(cx + 42, top + 90), INK, 2.0, true)
	c.draw_line(Vector2(cx - 20, top + 100), Vector2(cx - 20, top + 170), INK, 4.0, true); c.draw_line(Vector2(cx + 20, top + 100), Vector2(cx + 20, top + 140), INK, 4.0, true)
	txt(Vector2(cx - 30, top + 150), "A: long leg", INK, 16, 1, true); txt(Vector2(cx + 30, top + 125), "K: short leg", INK, 16, -1, true)
	txt(Vector2(cx + 62, top + 70), "flat edge", DIM, 16, -1)
	# the symbol
	var sx := r.position.x + r.size.x * 0.50
	led(Vector2(sx - 70, top + 70), Vector2(sx + 70, top + 70), 0.0)
	txt(Vector2(sx - 70, top + 118), "A", INK, 16, 0, true); txt(Vector2(sx + 70, top + 118), "K", INK, 16, 0, true)
	arrow(Vector2(sx - 56, top + 30), Vector2(sx + 56, top + 30), QCOL.current, 4.0); txt(Vector2(sx, top + 6), "current goes this way", QCOL.current.darkened(0.2), 16, 0, true)
	# two small loops
	var w := r.size.x * 0.20; var y := r.position.y + r.size.y * 0.56; var h := r.size.y * 0.30
	var ra := Rect2(r.position.x + r.size.x * 0.66, r.position.y + 40, w, h)
	var rb := Rect2(r.position.x + r.size.x * 0.66, y + 40, w, h * 0.7)
	for k in 2:
		var rr: Rect2 = ra if k == 0 else rb
		var L := rloop(Rect2(rr.position, Vector2(rr.size.x, rr.size.y)), {"left": [{"k": "pack", "cells": 4, "plus_at_a": false, "len": 50}], "top": [{"k": "led", "glow": 0.9 if k == 0 else 0.0, "len": 56, "id": "l"}] if k == 0 else [{"k": "led", "glow": 0.0, "len": 56, "id": "l"}]}, false, 8 if k == 0 else 0, 90.0)
		txt(Vector2(rr.end.x + 12, rr.get_center().y), "lit" if k == 0 else "turned round: dark", OKC if k == 0 else RED_, 16, -1, true)
const RED_ := Color(0.72, 0.14, 0.08)

func p_led_curve(r: Rect2) -> void:
	var volts := cf("volts", 1.8); var ma := rf("ma", 1.0)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.16, 60), Vector2(r.size.x * 0.62, r.size.y - 60 - 90))
	var L := rloop(lr, {"left": [{"k": "pack", "cells": 4, "plus_at_a": false, "id": "pack", "len": 100}], "top": [{"k": "led", "glow": clampf(ma / 30.0, 0.0, 1.5), "id": "l", "len": 90}]}, true, 10, spd(ma))
	txt(L.at.pack + Vector2(-34, 0), "adjustable", DIM, 16, 1, true)
	var lp: Vector2 = L.at.l
	bracket(Vector2(lp.x - 45, lp.y - 40), Vector2(lp.x + 45, lp.y - 40), QCOL.voltage, "%s V" % num(volts), -1)
	meter(Vector2(lr.get_center().x, lr.end.y - 44), "%s mA" % num(ma), "current", 18)
	if ma > vf("imax", 30.0): txt(Vector2(lr.get_center().x, lr.end.y + 34), "over its rating: it burns", RED_, 18, 0, true)

func plot_prepare(id: String, d: Dictionary) -> Dictionary:
	if id == "led_curve":
		var o := curve_from_settings(d, "volts", "ma")
		o["xMin"] = 1.6; o["xMax"] = 2.2; o["yMax"] = vf("imax", 30.0) * 1.35; o["marks"] = []
		return o
	return d

func plot_overlay(id: String) -> void:
	if id == "rating" and pm.is_valid(): plot_overlay_rating()
	if id == "led_curve" and pm.is_valid():
		var top: Vector2 = pm.call(plotd.x[0], vf("imax", 30.0)); var ymax: float = pa.position.y
		if top.y > ymax:
			c.draw_rect(Rect2(pa.position.x, ymax, pa.size.x, top.y - ymax), Color(RED_, 0.18), true); txt(Vector2(pa.position.x + 10, ymax + 20), "burns: over %s mA" % num(vf("imax", 30.0)), RED_, 16, -1, true)
			c.draw_line(Vector2(pa.position.x, top.y), Vector2(pa.end.x, top.y), RED_, 2.0)

func p_led_loop(r: Rect2) -> void:
	var rr := cf("r", pf("rLow", 160.0)); var vl := rf("vled", 1.98); var vr := rf("vres", 2.8); var ma := rf("ma", 17.6)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.26, 80), Vector2(r.size.x * 0.50, r.size.y - 80 - 60))
	var L := std_loop(lr, [{"k": "res", "ohms": rr, "id": "r", "hl": true}, {"k": "led", "glow": clampf(ma / 25.0, 0.0, 1.2), "id": "l", "len": 80}], 4, ma)
	var rp: Vector2 = L.at.r; var lp: Vector2 = L.at.l
	bracket(Vector2(lp.x - 36, lp.y - 40), Vector2(lp.x + 36, lp.y - 40), QCOL.voltage, "%s V" % num(vl), -1)
	bracket(Vector2(rp.x - 42, rp.y - 40), Vector2(rp.x + 42, rp.y - 40), QCOL.voltage.lightened(0.15), "the rest", -1)
	vlab(rp + Vector2(0, 32), ohm(rr))
	arrow(Vector2(lr.end.x + 24, lr.get_center().y - 40), Vector2(lr.end.x + 24, lr.get_center().y + 40), QCOL.current, 5.0)
	txt(Vector2(lr.end.x + 38, lr.get_center().y), "same current", QCOL.current.darkened(0.2), 16, -1, true)
	# the pack's bar, split in two
	var bx := lr.position.x - 82; var h := lr.size.y * 0.9; var base := Vector2(bx, lr.end.y)
	var tot := maxf(vl + vr, 0.01)
	c.draw_rect(Rect2(bx - 15, base.y - h * vr / tot, 30, h * vr / tot), Color(QCOL.voltage.lightened(0.3), 0.7), true)
	c.draw_rect(Rect2(bx - 15, base.y - h, 30, h * vl / tot), QCOL.voltage, true)
	c.draw_rect(Rect2(bx - 15, base.y - h, 30, h), INK, false, 2.0); c.draw_line(Vector2(bx - 15, base.y - h * vr / tot), Vector2(bx + 15, base.y - h * vr / tot), INK, 2.0)
	txt(Vector2(bx, base.y - h - 22), "%s V" % num(pf("packV", 4.8)), QCOL.voltage.darkened(0.3), 16, 0, true)

func p_series(r: Rect2) -> void:
	var lr := Rect2(r.position + Vector2(r.size.x * 0.12, 80), Vector2(r.size.x * 0.66, r.size.y - 80 - 64))
	var ma := vf("ma", 11.1)
	var els: Array = [{"k": "res", "ohms": pf("rOhm", 91.0), "id": "r"}]
	for i in int(pf("leds", 2.0)): els.append({"k": "led", "glow": 0.8, "id": "l%d" % i, "len": 70})
	var L := std_loop(lr, els, 4, ma)
	var ids: Array = ["r"]; for i in int(pf("leds", 2.0)): ids.append("l%d" % i)
	for id in ids:
		var p0: Vector2 = L.at[id]
		var m := meter(p0 + Vector2(0, -64), "%s mA" % num(ma), "current", 16)
		line(Vector2(p0.x, m.end.y), p0 + Vector2(0, -6), Color(0.12, 0.12, 0.12), 2.0)
	vlab(L.at.r + Vector2(0, 32), ohm(pf("rOhm", 91.0)))
	txt(Vector2(lr.get_center().x, lr.end.y + 40), "one path: the same current everywhere", DIM, 16)

func p_parallel(r: Rect2) -> void:
	var lr := Rect2(r.position + Vector2(r.size.x * 0.14, 50), Vector2(r.size.x * 0.34, r.size.y - 50 - 70))
	var n := int(pf("branches", 2.0)); var ib := vf("ibMa", 8.2); var it := vf("itotMa", 16.4)
	# the pack on the left, a bus on top (amber) and a bus on the bottom (slate); the branches stand between
	var bl := Vector2(lr.position.x, lr.end.y); var tl := lr.position
	var busx0 := lr.position.x; var busx1 := r.position.x + r.size.x * 0.84
	line(Vector2(busx0, lr.position.y), Vector2(busx1, lr.position.y), QCOL.voltage, 4.0); line(Vector2(busx0, lr.end.y), Vector2(busx1, lr.end.y), SLATE, 4.0)
	line(Vector2(busx0, lr.position.y), Vector2(busx0, lr.get_center().y - 55), QCOL.voltage, 4.0); line(Vector2(busx0, lr.get_center().y + 55), Vector2(busx0, lr.end.y), SLATE, 4.0)
	pack(Vector2(busx0, lr.get_center().y + 55), Vector2(busx0, lr.get_center().y - 55), 4, false)
	txt(Vector2(busx0 - 24, lr.get_center().y - 70), "+", INK, 20, 0, true)
	for k in n:
		var x := lerpf(r.position.x + r.size.x * 0.44, busx1 - 30, (k + 0.5) / float(n))
		line(Vector2(x, lr.position.y), Vector2(x, lr.position.y + 30), QCOL.voltage, 4.0); line(Vector2(x, lr.end.y - 30), Vector2(x, lr.end.y), SLATE, 4.0)
		res(Vector2(x, lr.position.y + 30), Vector2(x, lr.position.y + 106), pf("rOhm", 360.0), 52.0)
		line(Vector2(x, lr.position.y + 106), Vector2(x, lr.position.y + 126), INK, 4.0)
		led(Vector2(x, lr.position.y + 126), Vector2(x, lr.end.y - 30), 0.7)
		var br := PackedVector2Array([Vector2(x, lr.position.y + 4), Vector2(x, lr.end.y - 4)]); dots(br, QCOL.current, 6, spd(ib) * 0.5)
		arrow(Vector2(x + 26, lr.position.y + 44), Vector2(x + 26, lr.position.y + 96), QCOL.current, 3.0, 9.0); txt(Vector2(x + 34, lr.position.y + 70), "%s mA" % num(ib), QCOL.current.darkened(0.2), 16, -1, true)
	arrow(Vector2(busx0 + 18, lr.position.y - 18), Vector2(busx0 + 120, lr.position.y - 18), QCOL.current, 7.0, 15.0)
	txt(Vector2(busx0 + 70, lr.position.y - 42), "%s mA from the battery" % num(it), QCOL.current.darkened(0.2), 16, 0, true)
	txt(Vector2(lr.get_center().x + 60, lr.end.y + 34), "both branches get the whole push", DIM, 16)

func p_rules(r: Rect2) -> void:
	var y0 := r.position.y + 100; var h := r.size.y - 150
	var lx := r.position.x + r.size.x * 0.06; var w := r.size.x * 0.40
	txt(Vector2(lx + w * 0.5, r.position.y + 14), "in a row", INK, 18, 0, true); txt(Vector2(r.position.x + r.size.x * 0.75, r.position.y + 14), "side by side", INK, 18, 0, true)
	var ys := y0 + h * 0.18
	for k in 3:
		var a := Vector2(lx + w * k / 3.0 + 6, ys); var b := Vector2(lx + w * (k + 1) / 3.0 - 6, ys)
		res(a, b, [360.0, 750.0, 160.0][k], 0.0)
		bracket(Vector2(a.x, ys - 38), Vector2(b.x, ys - 38), QCOL.voltage, "", -1)
	bracket(Vector2(lx + 6, ys - 80), Vector2(lx + w - 6, ys - 80), QCOL.voltage.darkened(0.1), "V = V1 + V2 + V3", -1)
	for k in 3:
		var x := lx + w * (k + 0.5) / 3.0
		arrow(Vector2(x - 30, ys + 52), Vector2(x + 30, ys + 52), QCOL.current, 3.0, 9.0)
	txt(Vector2(lx + w * 0.5, ys + 90), "one current through all", QCOL.current.darkened(0.2), 16, 0, true)
	var rx := r.position.x + r.size.x * 0.58; var rw := r.size.x * 0.34
	line(Vector2(rx, ys - 40), Vector2(rx + rw, ys - 40), QCOL.voltage, 4.0); line(Vector2(rx, ys + 120), Vector2(rx + rw, ys + 120), SLATE, 4.0)
	for k in 3:
		var x := rx + rw * (k + 0.5) / 3.0
		res(Vector2(x, ys - 40), Vector2(x, ys + 120), [360.0, 750.0, 160.0][k], 60.0)
		arrow(Vector2(x + 24, ys - 22), Vector2(x + 24, ys + 8), QCOL.current, 3.0, 8.0)
	arrow(Vector2(rx - 40, ys - 40), Vector2(rx - 6, ys - 40), QCOL.current, 8.0, 15.0)
	txt(Vector2(rx + rw * 0.5, ys + 160), "one push across all: I = I1 + I2 + I3", DIM, 16)

func p_tired(r: Rect2) -> void:
	for k in 2:
		var x := r.position.x + r.size.x * (0.08 + 0.46 * k)
		var lr := Rect2(Vector2(x + 56, r.position.y + 72), Vector2(r.size.x * 0.30, r.size.y - 72 - 80))
		var volts := pf("freshV", 4.8) if k == 0 else pf("tiredV", 4.4)
		var ma := volts / maxf(pf("rOhm", 750.0), 1.0) * 1000.0
		var L := rloop(lr, {"left": [{"k": "pack", "cells": 4, "plus_at_a": false, "id": "pack", "len": 90}], "top": [{"k": "res", "ohms": pf("rOhm", 750.0), "len": 76, "id": "r"}, {"k": "led", "glow": clampf(ma / 8.0, 0.0, 1.0), "len": 66, "id": "l"}]}, true, 8, spd(ma))
		var bh := lr.size.y * 0.8; var base := Vector2(x + 10, lr.end.y)
		vbar(base, bh, volts / 4.8, QCOL.voltage, 26)
		txt(Vector2(base.x, base.y - bh - 22), "%s V" % num(volts), QCOL.voltage.darkened(0.3), 16, 0, true)
		txt(Vector2(lr.get_center().x + 10, lr.end.y + 30), "fresh" if k == 0 else "tired", INK, 18, 0, true)
		meter(Vector2(lr.get_center().x + 6, lr.get_center().y + 6), "%s V" % num(volts), "voltage", 17)

func p_margin(r: Rect2) -> void:
	var leds := int(cf("leds", 1.0))
	var rr := pf("r1", 750.0) if leds == 1 else pf("r2", 91.0)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.06, 70), Vector2(r.size.x * 0.46, r.size.y - 70 - 60))
	var els: Array = [{"k": "res", "ohms": rr, "id": "r", "len": 70}]
	for i in leds: els.append({"k": "led", "glow": 0.7, "id": "l%d" % i, "len": 62})
	std_loop(lr, els, 4, 6.0, [], [], 8, 90.0)
	txt(Vector2(lr.get_center().x, lr.end.y + 34), "%d LED%s with %s" % [leds, "" if leds == 1 else "s in a row", ohm(rr)], DIM, 16)
	# two bars: fresh and tired
	var fresh := rf("fresh", 4.0); var tired := rf("tired", 3.5); var drop := rf("drop", 12.0)
	var bx := r.position.x + r.size.x * 0.66; var base_y := r.end.y - 70; var h := r.size.y - 150; var mx := maxf(fresh, 0.001)
	vbar(Vector2(bx, base_y), h, 1.0, QCOL.current.lightened(0.15), 60); c.draw_rect(Rect2(bx - 30, base_y - h, 60, h * (1.0 - tired / mx)), Color(0.86, 0.82, 0.74), true)
	c.draw_rect(Rect2(bx - 30, base_y - h, 60, h), INK, false, 2.0)
	var bx2 := bx + 110; vbar(Vector2(bx2, base_y), h, tired / mx, QCOL.current, 60)
	txt(Vector2(bx, base_y + 24), "fresh", INK, 16, 0, true); txt(Vector2(bx2, base_y + 24), "tired", INK, 16, 0, true)
	txt(Vector2(bx, base_y - h - 20), "%s mA" % num(fresh), QCOL.current.darkened(0.25), 16, 0, true); txt(Vector2(bx2, base_y - h - 20), "%s mA" % num(tired), QCOL.current.darkened(0.25), 16, 0, true)
	txt(Vector2(bx + 55, base_y - h - 56), "%s %% less" % num(drop), RED_, 18, 0, true)

func p_share(r: Rect2) -> void:
	var rt := cf("rTop", 160.0); var rb := pf("rBottom", 750.0)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.20, 40), Vector2(r.size.x * 0.34, r.size.y - 40 - 40))
	var vt := rf("vTop", 1.0); var vb := rf("vBottom", 3.0); var ma := rf("ma", 5.0)
	# a vertical stack: pack at left, two resistors one above the other on the right
	var xr := lr.end.x; var xl := lr.position.x
	var pk := Vector2(xl, lr.get_center().y)
	pack(Vector2(xl, lr.end.y - 30), Vector2(xl, lr.position.y + 30), 4, false)
	line(Vector2(xl, lr.position.y + 30), Vector2(xl, lr.position.y), QCOL.voltage, 4.0); line(Vector2(xl, lr.position.y), Vector2(xr, lr.position.y), QCOL.voltage, 4.0)
	line(Vector2(xl, lr.end.y - 30), Vector2(xl, lr.end.y), SLATE, 4.0); line(Vector2(xl, lr.end.y), Vector2(xr, lr.end.y), SLATE, 4.0)
	var ys := [lr.position.y + (lr.size.y) * 0.18, lr.position.y + lr.size.y * 0.82]
	var tot := vt + vb
	var ymid := lr.get_center().y
	line(Vector2(xr, lr.position.y), Vector2(xr, ys[0] - 4), QCOL.voltage, 4.0)
	res(Vector2(xr, ys[0] - 4), Vector2(xr, ymid - 4), rt, 80.0, true); res(Vector2(xr, ymid + 4), Vector2(xr, ys[1] + 4), rb, 80.0)
	line(Vector2(xr, ys[1] + 4), Vector2(xr, lr.end.y), SLATE, 4.0)
	line(Vector2(xr, ymid - 4), Vector2(xr, ymid + 4), INK, 4.0)
	var path := PackedVector2Array([Vector2(xl, lr.end.y), Vector2(xl, lr.position.y), Vector2(xr, lr.position.y), Vector2(xr, lr.end.y), Vector2(xl, lr.end.y)]); dots(path, QCOL.current, 12, spd(ma))
	vlab(Vector2(xr + 66, (ys[0] + ymid) * 0.5), ohm(rt)); vlab(Vector2(xr + 66, (ymid + ys[1]) * 0.5), ohm(rb))
	# amber brackets in proportion
	bracket(Vector2(xr + 150, lr.position.y + 6), Vector2(xr + 150, ymid - 4), QCOL.voltage, "%s V" % num(vt), 1)
	bracket(Vector2(xr + 150, ymid + 4), Vector2(xr + 150, lr.end.y - 6), QCOL.voltage, "%s V" % num(vb), 1)
	txt(Vector2(xl - 36, pk.y), "%s V" % num(pf("packV", 4.8)), QCOL.voltage.darkened(0.3), 16, 1, true)
	txt(Vector2(lr.get_center().x + 10, ymid), "%s mA" % num(ma), QCOL.current.darkened(0.25), 17, 0, true)

func p_total(r: Rect2) -> void:
	var rt := pf("rTop", 360.0); var rb := pf("rBottom", 750.0); var rs := pf("rSum", rt + rb)
	var y := r.position.y + 90
	var x0 := r.position.x + r.size.x * 0.06
	res(Vector2(x0, y), Vector2(x0 + 130, y), rt); res(Vector2(x0 + 130, y), Vector2(x0 + 260, y), rb)
	txt(Vector2(x0 + 65, y + 36), ohm(rt), QCOL.resistance.darkened(0.1), 16, 0, true); txt(Vector2(x0 + 195, y + 36), ohm(rb), QCOL.resistance.darkened(0.1), 16, 0, true)
	arrow(Vector2(x0 + 290, y), Vector2(x0 + 360, y), INK, 4.0)
	res(Vector2(x0 + 380, y), Vector2(x0 + 640, y), rs, 130.0, true); txt(Vector2(x0 + 510, y + 36), ohm(rs), QCOL.resistance.darkened(0.1), 17, 0, true)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.30, 170), Vector2(r.size.x * 0.34, r.size.y - 170 - 30))
	var L := std_loop(lr, [{"k": "res", "ohms": rs, "id": "r", "len": 100}], 4, vf("ma", 4.3), [], [], 10, 90.0)
	meter(Vector2(lr.get_center().x, lr.get_center().y + 8), "%s mA" % num(vf("ma", 4.3)), "current", 18)
	txt(L.at.pack + Vector2(-32, 0), "%s V" % num(pf("packV", 4.8)), QCOL.voltage.darkened(0.3), 16, 1, true)

func p_watts(r: Rect2) -> void:
	var ohms := pf("rOhm", 130.0); var w := vf("watts", 0.177); var ma := vf("ma", 36.9)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.20, 62), Vector2(r.size.x * 0.40, r.size.y - 62 - 84))
	var L := std_loop(lr, [{"k": "res", "ohms": ohms, "id": "r", "len": 100}], 4, ma)
	var rp: Vector2 = L.at.r
	var frac := clampf(w / 0.25, 0.0, 1.6)
	glow(rp, 38.0, QCOL.temperature, frac * 0.7); ring(rp, 48.0, QCOL.power)
	res(rp - Vector2(50, 0), rp + Vector2(50, 0), ohms, 0.0)
	thermo(Vector2(lr.end.x + 90, lr.end.y - 8), lr.size.y * 0.75, 0.15 + 0.6 * clampf(frac, 0.0, 1.0))
	txt(Vector2(lr.end.x + 90, lr.end.y + 40), "warm", QCOL.temperature.darkened(0.15), 16, 0, true)
	var ry := r.end.y - 28
	txt(Vector2(r.position.x + r.size.x * 0.20, ry), "%s V" % num(vf("volts", 4.8)), QCOL.voltage.darkened(0.3), 20, 0, true)
	txt(Vector2(r.position.x + r.size.x * 0.40, ry), "%s mA" % num(ma), QCOL.current.darkened(0.25), 20, 0, true)
	txt(Vector2(r.position.x + r.size.x * 0.60, ry), "%s W" % num(w), QCOL.power.darkened(0.1), 20, 0, true)

func p_rating(r: Rect2) -> void:
	var ohms := cf("r", 360.0); var w := rf("watts", 0.064); var tc := rf("degC", 47.0); var rated := pf("ratedW", 0.25)
	var cx := r.position.x + r.size.x * 0.45; var cy := r.position.y + r.size.y * 0.46
	var over := w > rated
	glow(Vector2(cx, cy), 56.0, QCOL.temperature, clampf((tc - 25.0) / 160.0, 0.0, 1.0))
	res(Vector2(cx - 100, cy), Vector2(cx + 100, cy), ohms, 140.0, true)
	if over: ring(Vector2(cx, cy), 82.0, QCOL.power)
	txt(Vector2(cx, cy - 104), "rated %s W" % num(rated), INK, 18, 0, true)
	txt(Vector2(cx, cy + 104), "%s: %s W, %s °C" % [ohm(ohms), num(w), num(tc)], QCOL.temperature.darkened(0.2), 18, 0, true)
	thermo(Vector2(r.position.x + r.size.x * 0.12, r.end.y - 70), r.size.y * 0.50, clampf((tc - 25.0) / 160.0, 0.0, 1.0))
	if over: txt(Vector2(cx, cy + 136), "over its rating", RED_, 18, 0, true)

func plot_overlay_rating() -> void:
	if pm.is_valid():
		var a: Vector2 = pm.call(pf("ratedW", 0.25), plotd.y[0]); c.draw_line(Vector2(a.x, pa.position.y), Vector2(a.x, pa.end.y), DIM, 2.0)

func p_share_heat(r: Rect2) -> void:
	var rated := [pf("ratedA", 0.25), pf("ratedB", 0.5), pf("ratedC", 1.0)]; var ts := [vf("ta"), vf("tb"), vf("tc")]
	for k in 3:
		var cx := r.position.x + r.size.x * (0.08 + 0.17 * k) + 50; var cy := r.position.y + r.size.y * 0.42
		glow(Vector2(cx, cy), 28.0 + 6.0 * k, QCOL.temperature, clampf((ts[k] - 25.0) / 140.0, 0.0, 1.0))
		res(Vector2(cx - 44 - 6 * k, cy), Vector2(cx + 44 + 6 * k, cy), 360.0, 60.0 + 20.0 * k)
		txt(Vector2(cx, cy + 56), "%s W" % num(rated[k]), INK, 16, 0, true); txt(Vector2(cx, cy + 82), "%s °C" % num(ts[k]), QCOL.temperature.darkened(0.2), 17, 0, true)
	var bx := r.position.x + r.size.x * 0.66
	line(Vector2(bx, r.position.y + 70), Vector2(bx + 220, r.position.y + 70), QCOL.voltage, 4.0); line(Vector2(bx, r.position.y + 250), Vector2(bx + 220, r.position.y + 250), SLATE, 4.0)
	for k in 2:
		var x := bx + 60 + 100 * k
		glow(Vector2(x, r.position.y + 160), 24.0, QCOL.temperature, 0.25)
		line(Vector2(x, r.position.y + 70), Vector2(x, r.position.y + 100), QCOL.voltage, 4.0); res(Vector2(x, r.position.y + 100), Vector2(x, r.position.y + 220), 360.0, 70.0); line(Vector2(x, r.position.y + 220), Vector2(x, r.position.y + 250), SLATE, 4.0)
	txt(Vector2(bx + 110, r.position.y + 285), "two side by side share the heat", DIM, 16, 0)
	txt(Vector2(r.position.x + r.size.x * 0.35, r.position.y + 28), "same power, three sizes", DIM, 16, 0)

func p_emf(r: Rect2) -> void:
	var cx := r.get_center().x; var cy := r.get_center().y + 10
	var box := Rect2(cx - 190, cy - 70, 380, 140)
	c.draw_rect(box, Color(1, 1, 1, 0.2), true)
	var o := box.position
	var d := 12.0
	for i in int(box.size.x / d): if i % 2 == 0: c.draw_line(Vector2(o.x + i * d, o.y), Vector2(o.x + i * d + 8, o.y), DIM, 2.0); c.draw_line(Vector2(o.x + i * d, box.end.y), Vector2(o.x + i * d + 8, box.end.y), DIM, 2.0)
	for i in int(box.size.y / d): if i % 2 == 0: c.draw_line(Vector2(o.x, o.y + i * d), Vector2(o.x, o.y + i * d + 8), DIM, 2.0); c.draw_line(Vector2(box.end.x, o.y + i * d), Vector2(box.end.x, o.y + i * d + 8), DIM, 2.0)
	var a := Vector2(box.position.x + 80, cy); var b := Vector2(box.position.x + 190, cy)
	pack(a, b, 1, false); txt(Vector2((a.x + b.x) * 0.5, cy - 40), "ideal cell: %s V" % num(pf("emf", 4.8)), QCOL.voltage.darkened(0.3), 16, 0, true)
	res(b, Vector2(box.end.x - 30, cy), pf("rInside", 1.6), 90.0); vlab(Vector2((b.x + box.end.x - 30) * 0.5, cy + 36), "inside: " + ohm(pf("rInside", 1.6)))
	line(Vector2(box.position.x, cy), a, INK, 3.0); line(Vector2(box.end.x - 30, cy), Vector2(box.end.x + 40, cy), INK, 3.0)
	dot(Vector2(box.position.x, cy), 6.0, INK); dot(Vector2(box.end.x, cy), 6.0, INK)
	line(Vector2(box.position.x, cy), Vector2(box.position.x - 60, cy), INK, 3.0)
	var m := meter(Vector2(cx, box.end.y + 52), "%s V" % num(vf("emf", 4.8)), "voltage", 18)
	leads(m, Vector2(box.end.x, cy + 4), Vector2(box.position.x, cy + 4))
	txt(Vector2(cx, box.position.y - 24), "a battery, opened up. Nothing connected: no current.", DIM, 16)

func p_sag(r: Rect2) -> void:
	var ld := cf("load", 9.1); var emf := pf("emf", 4.8); var ri := pf("rInside", 1.6)
	var amps := rf("amps", 0.4); var vt := rf("terminalV", 4.1); var lost := rf("lostV", 0.7)
	var top := r.position.y + 54; var h := r.size.y - 100
	# the bar: what the terminals give (amber) and what the inside takes (brass), words beside it
	var bx := r.position.x + 40.0; var bw := 34.0
	c.draw_rect(Rect2(bx - bw * 0.5, top, bw, h), Color(0.86, 0.82, 0.74), true)
	c.draw_rect(Rect2(bx - bw * 0.5, top + h * lost / emf, bw, h * vt / emf), QCOL.voltage, true)
	c.draw_rect(Rect2(bx - bw * 0.5, top, bw, h * lost / emf), Color(QCOL.resistance, 0.6), true)
	c.draw_rect(Rect2(bx - bw * 0.5, top, bw, h), INK, false, 2.0)
	txt(Vector2(r.position.x + 4, top - 22), "EMF %s V" % num(emf), QCOL.voltage.darkened(0.3), 16, -1, true)
	txt(Vector2(bx + bw * 0.5 + 10, top + h * lost / emf * 0.5), "lost inside %s V" % num(lost), QCOL.resistance.darkened(0.1), 16, -1, true)
	txt(Vector2(bx + bw * 0.5 + 10, top + h * lost / emf + h * vt / emf * 0.5), "at the terminals %s V" % num(vt), QCOL.voltage.darkened(0.35), 16, -1, true)
	# the battery opened up (dashed), and the load across its terminals
	var box := Rect2(r.position.x + r.size.x * 0.56, top + 30, 110, h - 60)
	for i in int(box.size.y / 12.0):
		if i % 2 == 0:
			c.draw_line(Vector2(box.position.x, box.position.y + i * 12), Vector2(box.position.x, box.position.y + i * 12 + 8), DIM, 2.0); c.draw_line(Vector2(box.end.x, box.position.y + i * 12), Vector2(box.end.x, box.position.y + i * 12 + 8), DIM, 2.0)
	var mx := box.get_center().x; var ty := top; var by := top + h
	pack(Vector2(mx, box.position.y + 76), Vector2(mx, box.position.y + 8), 1, false)
	res(Vector2(mx, box.end.y - 8), Vector2(mx, box.end.y - 84), ri, 56.0)
	txt(Vector2(box.position.x - 6, box.end.y - 46), "inside", QCOL.resistance.darkened(0.1), 16, 1, true)
	line(Vector2(mx, ty), Vector2(mx, box.position.y + 8), INK, 4.0); line(Vector2(mx, box.position.y + 76), Vector2(mx, box.end.y - 84), INK, 4.0); line(Vector2(mx, box.end.y - 8), Vector2(mx, by), INK, 4.0)
	var lx := box.end.x + 70.0
	line(Vector2(mx, ty), Vector2(lx, ty), QCOL.voltage, 4.0); line(Vector2(mx, by), Vector2(lx, by), SLATE, 4.0)
	res(Vector2(lx, ty), Vector2(lx, by), ld, 100.0, true)
	tag(Vector2(lx, by + 26), "load " + ohm(ld), QCOL.resistance.darkened(0.1), 16)
	dots(PackedVector2Array([Vector2(mx, by), Vector2(mx, ty), Vector2(lx, ty), Vector2(lx, by), Vector2(mx, by)]), QCOL.current, 10, clampf(amps * 60.0, 25.0, 200.0))
	txt(Vector2(lx, ty - 22), "%s A" % num(amps), QCOL.current.darkened(0.25), 17, 0, true)

func p_max_power(r: Rect2) -> void:
	# the plot carries the hump; here the pack and a load as a small picture
	var cx := r.get_center().x; var cy := r.get_center().y
	var a := Vector2(cx - 150, cy); var b := Vector2(cx - 40, cy)
	pack(a, b, 1, false); txt(Vector2((a.x + b.x) * 0.5, cy - 44), "%s V" % num(pf("emf", 4.8)), QCOL.voltage.darkened(0.3), 16, 0, true)
	res(b, Vector2(b.x + 110, cy), pf("rInside", 1.6), 80.0); txt(Vector2(b.x + 55, cy + 34), "inside " + ohm(pf("rInside", 1.6)), QCOL.resistance.darkened(0.1), 16, 0, true)
	ring(Vector2(cx + 150, cy), 40.0, QCOL.power); res(Vector2(cx + 110, cy), Vector2(cx + 190, cy), 0.0, 60.0)
	txt(Vector2(cx + 150, cy + 58), "the load", QCOL.power.darkened(0.1), 16, 0, true)
	txt(Vector2(cx, cy - 100), "the most power: %s W" % num(vf("pmax", 3.6)), QCOL.power.darkened(0.1), 18, 0, true)

func p_node(r: Rect2) -> void:
	var o := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.52)
	dot(o, 11.0, INK)
	var a := vf("a", 3.7); var b := vf("b", 1.2); var cc := vf("c", 4.9)
	var ends := [[Vector2(-210, -80), a, true], [Vector2(-210, 100), b, true], [Vector2(210, 10), cc, false]]
	for e in ends:
		var p2: Vector2 = o + e[0]; line(o, p2, INK, 4.0)
		var u := (p2 - o).normalized()
		var mid := o + u * (p2.distance_to(o) * 0.5)
		var a0 := o + u * (p2.distance_to(o) * 0.3) if not e[2] else p2 - u * 30.0
		var a1 := o + u * (p2.distance_to(o) * 0.75) if not e[2] else o + u * 30.0
		if e[2]: arrow(p2 - u * 30.0, o + u * 24.0, QCOL.current, 5.0, 13.0)
		else: arrow(o + u * 24.0, p2 - u * 30.0, QCOL.current, 5.0, 13.0)
		txt(mid + Vector2(0, -26), "%s mA" % num(float(e[1])), QCOL.current.darkened(0.25), 18, 0, true)
	txt(o + Vector2(0, 40), "a node", INK, 16, 0)

func p_node_solve(r: Rect2) -> void:
	var xl := r.position.x + r.size.x * 0.10; var ya := r.position.y + r.size.y * 0.28
	var yg := r.end.y - 50
	var pk_a := Vector2(xl, yg - 20); var pk_b := Vector2(xl, ya + 10)
	pack(pk_a, pk_b, 4, false); line(pk_b, Vector2(xl, ya), QCOL.voltage, 4.0)
	var na := Vector2(r.position.x + r.size.x * 0.50, ya)
	line(Vector2(xl, ya), Vector2(xl + 20, ya), QCOL.voltage, 4.0)
	res(Vector2(xl + 20, ya), Vector2(na.x - 20, ya), pf("r1", 160.0), 90.0); vlab(Vector2((xl + na.x) * 0.5, ya - 30), ohm(pf("r1", 160.0)))
	line(Vector2(na.x - 20, ya), na, QCOL.voltage.lightened(0.1), 4.0); dot(na, 8.0, INK)
	var xa := na.x - 90; var xb := na.x + 90
	for k in 2:
		var x := na.x - 110 + 220 * k; var rr := pf("r2", 360.0) if k == 0 else pf("r3", 750.0)
		line(na, Vector2(x, ya), QCOL.voltage, 4.0); line(Vector2(x, ya), Vector2(x, ya + 30), QCOL.voltage, 4.0)
		res(Vector2(x, ya + 30), Vector2(x, yg - 50), rr, 90.0); line(Vector2(x, yg - 50), Vector2(x, yg), SLATE, 4.0)
		vlab(Vector2(x + 70, (ya + yg) * 0.5), ohm(rr)); arrow(Vector2(x - 26, ya + 54), Vector2(x - 26, ya + 104), QCOL.current, 3.0, 9.0)
		txt(Vector2(x - 34, ya + 80), "%s mA" % num(vf("io1") if k == 0 else vf("io2")), QCOL.current.darkened(0.25), 16, 1, true)
	line(Vector2(xl, yg), Vector2(na.x + 110, yg), SLATE, 4.0); line(Vector2(xl, yg), pk_a, SLATE, 4.0); gnd(Vector2(xl, yg))
	arrow(Vector2(xl + 60, ya - 8), Vector2(xl + 130, ya - 8), QCOL.current, 4.0, 11.0); txt(Vector2(xl + 100, ya - 56), "%s mA" % num(vf("iin")), QCOL.current.darkened(0.25), 17, 0, true)
	tag(na + Vector2(0, -54), "A = %s V" % num(vf("va")), QCOL.voltage.darkened(0.3), 18, 0)

func p_charging(r: Rect2) -> void:
	var sup := cf("supply", 0.6); var cell := pf("cellV", 1.2); var ma := rf("ma", 0.0)
	var lr := Rect2(r.position + Vector2(r.size.x * 0.18, 70), Vector2(r.size.x * 0.58, r.size.y - 70 - 80))
	var L := rloop(lr, {"left": [{"k": "pack", "cells": 4, "plus_at_a": false, "len": 90, "id": "s"}], "top": [{"k": "res", "ohms": pf("rOhm", 16.0), "id": "r", "len": 80}], "right": [{"k": "pack", "cells": 1, "plus_at_a": true, "len": 64, "id": "c"}]}, true, 0)
	txt(L.at.s + Vector2(-34, 0), "supply %s V" % num(sup), QCOL.voltage.darkened(0.3), 16, 1, true); txt(L.at.c + Vector2(34, 0), "cell %s V" % num(cell), QCOL.voltage.darkened(0.3), 16, -1, true)
	vlab(L.at.r + Vector2(0, 32), ohm(pf("rOhm", 16.0)))
	var cpos: Vector2 = L.at.c
	var into := ma > 0.0005
	var out := ma < -0.0005
	var path := PackedVector2Array([Vector2(lr.position.x, lr.end.y), lr.position, Vector2(lr.end.x, lr.position.y), lr.end, Vector2(lr.position.x, lr.end.y)])
	if absf(ma) > 0.0005: dots(path, QCOL.current, 10, spd(absf(ma)) * (1.0 if into else -1.0))
	var ay := cpos.y
	if into: arrow(cpos + Vector2(-30, -50), cpos + Vector2(-30, 10), QCOL.current, 6.0, 14.0)
	elif out: arrow(cpos + Vector2(-30, 10), cpos + Vector2(-30, -50), QCOL.current, 6.0, 14.0)
	var word := "charging" if into else ("giving current" if out else "no current")
	txt(Vector2(lr.get_center().x, lr.get_center().y + 10), word, QCOL.current.darkened(0.25), 22, 0, true)
	txt(Vector2(lr.get_center().x, lr.get_center().y + 44), "%s mA" % num(ma), QCOL.current.darkened(0.25), 18, 0, true)
