class_name PrimerPaint
extends RefCounted
## The drawing kit of the concept cards (all of chapters 1 to 6 and 9): symbols, wires, moving dots, meters, bars, brackets and plots, drawn
## procedurally on one Control. Colours follow the engine's key (PRIMER_COLOURS in src/engine/primers/types.ts): one colour per quantity, on every
## picture and every plot, each with a shape that goes with it. Time, frequency and length are drawn in paper ink (axes and rulers), never as a series.
## A picture class (primer_c1.gd ...) extends this and adds one `p_<picture id>` method per picture id.

const INK := Color(0.12, 0.11, 0.10)
const DIM := Color(0.36, 0.33, 0.30)
const FAINT := Color(0.70, 0.66, 0.58)
const PAPER := Color(0.95, 0.92, 0.85)
const SLATE := Color(0.40, 0.45, 0.52)
const OKC := Color(0.14, 0.45, 0.22)
## quantity -> colour (the key's tokens, tuned for warm paper)
const QCOL := {
	"voltage": Color(0.90, 0.55, 0.04), "current": Color(0.02, 0.56, 0.72), "resistance": Color(0.50, 0.38, 0.14), "power": Color(0.78, 0.10, 0.50),
	"temperature": Color(0.78, 0.16, 0.10), "charge": Color(0.45, 0.26, 0.74), "field": Color(0.16, 0.30, 0.64), "gain": Color(0.62, 0.50, 0.0),
	"time": Color(0.36, 0.33, 0.30)}
const BAND := [Color(0.08, 0.08, 0.08), Color(0.45, 0.24, 0.10), Color(0.80, 0.12, 0.10), Color(0.95, 0.50, 0.08), Color(0.95, 0.82, 0.10),
	Color(0.15, 0.55, 0.20), Color(0.15, 0.30, 0.75), Color(0.50, 0.20, 0.65), Color(0.50, 0.50, 0.52), Color(0.95, 0.95, 0.95)]

var c: Control
var ui
var t := 0.0
var p := {}            ## the step's params (display units)
var v := {}            ## the step's values (what the text quotes)
var ctl := {}          ## demo: control id -> current value
var rd := {}           ## demo: readout id -> value of the current setting
var flags: Array = []  ## demo: flags of the current setting
var plotd := {}        ## the plot of this step (or of the current setting)
var pm := Callable()   ## the last plot's mapping (x, y) -> point; pa its area
var pa := Rect2()
var chosen_label := ""
var plot_n := 0         ## samples of the main series in the last plot drawn (primer_flow: never under 32)
var sketched := false   ## the picture drew a shape the engine did not compute, and said so (primer_flow checks the six that do)
var record: Array = []      ## text boxes drawn, filled only while recording (primer_flow's clip and overlap checks)
var recording := false
var _tr_o := Vector2.ZERO   ## the current draw transform (set by _xf / _xf0)
var _tr_a := 0.0
var rsegs: Array = []       ## the line art drawn so far in this picture, as [from, to] in picture coordinates
var rboxes: Array = []      ## the bodies drawn so far (filled shapes), as Rect2
var _dry := false           ## pass one of a picture: nothing is painted, only the art is noted so pass two can steer its labels clear of it
var _frozen := false        ## pass two: the art noted in pass one stands, this pass adds none
var _chip := false          ## the text being put sits on a paper chip
var _moved := 0.0           ## how far _place moved the label from where the drawer put it
var _placed: Array = []     ## label boxes already placed in this picture (see _place)
var demo := {}         ## the step's demo (controls, readouts, settings), {} when none


static func qcol(q) -> Color: return QCOL.get(str(q), INK)

func setup(ctrl: Control, ui_node) -> void:
	c = ctrl; ui = ui_node

func fsz(n := 16) -> int: return ui.fs(n) if ui != null else n
func font() -> Font: return ui.f_sans
func fontb() -> Font: return ui.f_semi

func has_p(k: String) -> bool: return p.has(k)
func pf(k: String, d := 0.0) -> float: return float(p.get(k, d))
func vf(k: String, d := 0.0) -> float: return float(v.get(k, d))
func cf(k: String, d := 0.0) -> float: return float(ctl.get(k, d))
func rf(k: String, d := 0.0) -> float: return float(rd.get(k, d))

## ------------------------------------------------------------------------------------------------ numbers

static func num(x: float) -> String:
	var a := absf(x)
	if a >= 100.0 or (a >= 1.0 and absf(x - roundf(x)) < 0.005): return "%d" % roundi(x)
	if a >= 10.0: return ("%.1f" % x).rstrip("0").rstrip(".")
	if a >= 1.0: return ("%.2f" % x).rstrip("0").rstrip(".")
	if a >= 0.1: return ("%.3f" % x).rstrip("0").rstrip(".")
	if a == 0.0: return "0"
	return ("%.4f" % x).rstrip("0").rstrip(".")

static func ohm(x: float) -> String:
	if x >= 1.0e6: return "%s MΩ" % num(x / 1.0e6)
	if x >= 1.0e3: return "%s kΩ" % num(x / 1.0e3)
	return "%s Ω" % num(x)

static func uf(x: float) -> String:
	if x >= 1000.0: return "%s mF" % num(x / 1000.0)
	if x < 1.0: return "%s nF" % num(x * 1000.0)
	return "%s µF" % num(x)

## ------------------------------------------------------------------------------------------------ text

## size 0 centred, left -1 (p is the left end), right 1 (p is the right end). p.y is the middle of the line.
func txt(pt: Vector2, s: String, col := INK, size := 16, align := 0, bold := false) -> void:
	if _dry: return
	var f := fontb() if bold else font(); var z := fsz(size)
	_put(_place(pt, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x, f, z, align), s, col, size, align, bold)

func _put(pt: Vector2, s: String, col: Color, size: int, align: int, bold := false) -> void:
	var f := fontb() if bold else font(); var z := fsz(size)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var x := pt.x - w * 0.5 if align == 0 else (pt.x if align < 0 else pt.x - w)
	c.draw_string(f, Vector2(x, pt.y + z * 0.34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, col)
	if recording: _record(f, Vector2(x, pt.y + z * 0.34), s, z)

## where a label really goes. Untransformed text only. First it is kept inside the picture (nudged back when the drawer put it
## past an edge; a label wider than the picture is the drawer's to wrap onto two lines). Then, when it would land on a label drawn
## before it in this picture, it steps to the nearest free spot (down, up, right or left, at most 24 px away), so two names never
## print run together. The box is remembered for the labels after it.
func _place(pt: Vector2, w: float, f: Font, z: int, align: int) -> Vector2:
	_moved = 0.0
	if _tr_a != 0.0 or _tr_o != Vector2.ZERO or c == null: return pt
	var asc := f.get_ascent(z); var h := asc + f.get_descent(z)
	var x0 := pt.x - w * 0.5 if align == 0 else (pt.x if align < 0 else pt.x - w)
	var y0 := pt.y + z * 0.34 - asc
	var box := Rect2(clampf(x0, 2.0, maxf(2.0, c.size.x - w - 2.0)), clampf(y0, 1.0, maxf(1.0, c.size.y - 1.0 - h)), w, h)
	var near := box.grow(26.0)
	var segs: Array = []
	for s in rsegs: if Rect2(s[0], Vector2.ZERO).expand(s[1]).intersects(near, true): segs.append(s)
	var bxs: Array = []
	for bx in rboxes: if bx.intersects(near, true): bxs.append(bx)
	if not _free(box, segs, bxs):
		var start := box
		for off in _offsets():
			var nb := Rect2(start.position + off, start.size)
			if _free(nb, segs, bxs): box = nb; break
	_placed.append(box)
	_moved = box.position.distance_to(Vector2(x0, y0))
	var nx := box.position.x + (w * 0.5 if align == 0 else (0.0 if align < 0 else w))
	return Vector2(nx, box.position.y + asc - z * 0.34)

## a label's spot is free when it is inside the picture, 8 px from every label before it, no line runs through it (unless it
## sits on a paper chip) and it is not half on a part (a label wholly inside a body is fine)
func _free(box: Rect2, segs: Array, bxs: Array) -> bool:
	if box.position.x < 1.0 or box.end.x > c.size.x - 1.0 or box.position.y < 1.0 or box.end.y > c.size.y - 1.0: return false
	for q in _placed: if _overlap(box, q): return false
	var ink := box.grow(-2.0)
	if ink.size.x <= 0.0 or ink.size.y <= 0.0: return true   # an empty string has no ink to cross anything
	if not _chip:
		for s in segs: if seg_hits(s[0], s[1], ink): return false
	for bx in bxs: if ink.intersects(bx) and not bx.grow(2.0).encloses(ink): return false
	return true

## the first of several [point, align] spots where a label is free (the drawer's own choice first); the first when none is
func pick_spot(spots: Array, s: String, size := 16, lines := 1) -> Array:
	var f := font(); var z := fsz(size); var row := z * 1.8
	var w := 0.0
	for part in s.split("\n"): w = maxf(w, f.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x)
	var asc := f.get_ascent(z); var h := asc + f.get_descent(z) + row * (lines - 1)
	for sp in spots:
		var pt: Vector2 = sp[0]; var al: int = sp[1]
		var x0 := pt.x - w * 0.5 if al == 0 else (pt.x if al < 0 else pt.x - w)
		var box := Rect2(x0, pt.y - row * (lines - 1) * 0.5 + z * 0.34 - asc, w, h)
		if _free(box, rsegs, rboxes): return sp
	return []

static var _offs: Array = []
## the offsets a label may step by, nearest first, none further than 24 px
static func _offsets() -> Array:
	if _offs.is_empty():
		for dy in range(-24, 25, 4):
			for dx in range(-24, 25, 4):
				if (dx != 0 or dy != 0) and Vector2(dx, dy).length() <= 24.0: _offs.append(Vector2(dx, dy))
		_offs.sort_custom(func(a, b): return a.length() < b.length())
	return _offs

static func seg_hits(a: Vector2, b: Vector2, r: Rect2) -> bool:
	if r.has_point(a) or r.has_point(b): return true
	var c1 := r.position; var c2 := Vector2(r.end.x, r.position.y); var c3 := r.end; var c4 := Vector2(r.position.x, r.end.y)
	for e in [[c1, c2], [c2, c3], [c3, c4], [c4, c1]]:
		if Geometry2D.segment_intersects_segment(a, b, e[0], e[1]) != null: return true
	return false

static func _overlap(a: Rect2, b: Rect2) -> bool:   # closer than 8 px (each grown by 4)
	var x := minf(a.end.x, b.end.x) + 4.0 - maxf(a.position.x, b.position.x) + 4.0
	var y := minf(a.end.y, b.end.y) + 4.0 - maxf(a.position.y, b.position.y) + 4.0
	return x > 0.5 and y > 0.5

## the ink box of one string (width from the font, height ascent + descent), mapped through the current transform
func _record(f: Font, base: Vector2, s: String, z: int) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var asc := f.get_ascent(z); var des := f.get_descent(z)
	var xf := Transform2D(_tr_a, _tr_o)
	var pts := [xf * (base + Vector2(0, -asc)), xf * (base + Vector2(w, -asc)), xf * (base + Vector2(0, des)), xf * (base + Vector2(w, des))]
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts: r = r.expand(q)
	record.append({"rect": r, "text": s, "px": z, "chip": _chip, "moved": _moved})

func tw(s: String, size := 16) -> float: return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz(size)).x

## a label on a small paper chip, so it stays legible over wires
func tag(pt: Vector2, s: String, col := INK, size := 16, align := 0) -> void:
	var w := tw(s, size) + 10.0; var h := fsz(size) * 1.25
	var z := fsz(size)
	_chip = true; pt = _place(pt, w - 10.0, font(), z, align); _chip = false
	var x := pt.x - w * 0.5 if align == 0 else (pt.x - 5.0 if align < 0 else pt.x - w + 5.0)
	if _dry: return
	c.draw_rect(Rect2(x, pt.y - h * 0.5, w, h), Color(PAPER, 0.92), true)
	_chip = true; _put(pt, s, col, size, align); _chip = false

## ------------------------------------------------------------------------------------------------ drawing wrappers (record the art while recording)

func _tp(q: Vector2) -> Vector2: return Transform2D(_tr_a, _tr_o) * q

func _seg(a: Vector2, b: Vector2) -> void:
	if not _frozen: rsegs.append([_tp(a), _tp(b)])

func _box(r: Rect2) -> void:
	var r2 := Rect2(_tp(r.position), Vector2.ZERO)
	for q in [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]: r2 = r2.expand(_tp(q))
	if r2.get_area() < c.size.x * c.size.y * 0.15 and not _frozen: rboxes.append(r2)

func dl(a: Vector2, b: Vector2, col: Color, w := -1.0, aa := false) -> void:
	if not _dry: c.draw_line(a, b, col, w, aa)
	_seg(a, b)

func dpl(pts: PackedVector2Array, col: Color, w := -1.0, aa := false) -> void:
	if not _dry: c.draw_polyline(pts, col, w, aa)
	for i in range(1, pts.size()): _seg(pts[i - 1], pts[i])

func drect(r: Rect2, col: Color, filled := true, w := -1.0) -> void:
	if not _dry: c.draw_rect(r, col, filled, w)
	if filled:
		if col.a >= 0.5: _box(r)
	else:
		var tl := r.position; var tr := Vector2(r.end.x, r.position.y); var br := r.end; var bl := Vector2(r.position.x, r.end.y)
		_seg(tl, tr); _seg(tr, br); _seg(br, bl); _seg(bl, tl)

func dcirc(pt: Vector2, rad: float, col: Color, filled := true, w := -1.0, aa := false) -> void:
	if not _dry: c.draw_circle(pt, rad, col, filled, w, aa)
	if filled and col.a >= 0.5 and rad >= 7.0: _box(Rect2(pt - Vector2(rad, rad), Vector2(rad, rad) * 2.0))

func darc(pt: Vector2, rad: float, a0: float, a1: float, n: int, col: Color, w := -1.0, aa := false) -> void:
	if not _dry: c.draw_arc(pt, rad, a0, a1, n, col, w, aa)
	var steps := maxi(n, 6)
	for i in steps: _seg(pt + Vector2.from_angle(lerpf(a0, a1, float(i) / steps)) * rad, pt + Vector2.from_angle(lerpf(a0, a1, float(i + 1) / steps)) * rad)

func dpoly(pts: PackedVector2Array, col: Color) -> void:
	if not _dry: c.draw_colored_polygon(pts, col)
	if col.a >= 0.5 and pts.size() > 0:
		var r := Rect2(pts[0], Vector2.ZERO)
		for q in pts: r = r.expand(q)
		_box(r)

## ------------------------------------------------------------------------------------------------ lines

func line(a: Vector2, b: Vector2, col := INK, w := 3.0) -> void: dl(a, b, col, w, true)

func poly(pts: PackedVector2Array, col := INK, w := 3.0) -> void:
	if pts.size() > 1: dpl(pts, col, w, true)

## the same line as dashes (the second curve of one quantity: input and output, 0.7 audit P1)
func dashed(pts: PackedVector2Array, col := INK, w := 3.0, on := 16.0, off := 10.0) -> void:
	var run := 0.0; var drawing := true
	for i in range(1, pts.size()):
		var a := pts[i - 1]; var b := pts[i]; var L := a.distance_to(b)
		if L < 0.001: continue
		var pos := 0.0
		while pos < L:
			var seg := minf(L - pos, (on if drawing else off) - run)
			if drawing: dl(a.lerp(b, pos / L), a.lerp(b, (pos + seg) / L), col, w, true)
			pos += seg; run += seg
			if run >= (on if drawing else off) - 0.001: run = 0.0; drawing = not drawing

## a curve this picture made up (a few humps, a ramp): not the engine's samples, so no numbers on its axes and a tag that says so
func sketch(pt: Vector2) -> void:
	sketched = true
	tag(pt, "sketch: the shape, not the numbers", DIM, 16, 1)

func arrow(a: Vector2, b: Vector2, col: Color, w := 4.0, head := 11.0) -> void:
	var d := (b - a)
	if d.length() < 2.0: return
	var u := d.normalized(); var n := Vector2(-u.y, u.x)
	dl(a, b - u * head * 0.6, col, w, true)
	dpoly(PackedVector2Array([b, b - u * head + n * head * 0.5, b - u * head - n * head * 0.5]), col)

func dot(pt: Vector2, r := 4.0, col := INK) -> void: dcirc(pt, r, col)

## moving dots along a polyline: n dots, `speed` px per second (negative runs backwards)
func dots(path: PackedVector2Array, col: Color, n: int, speed: float, r := 4.0) -> void:
	var total := 0.0
	for i in path.size() - 1: total += path[i].distance_to(path[i + 1])
	if total < 4.0 or n <= 0: return
	for k in n:
		var s := fposmod(speed * t + total * k / float(n), total)
		var acc := 0.0
		for i in path.size() - 1:
			var sl := path[i].distance_to(path[i + 1])
			if s <= acc + sl:
				dcirc(path[i].lerp(path[i + 1], (s - acc) / maxf(sl, 0.001)), r, col); break
			acc += sl

func rrect(r: Rect2, fill: Color, edge := INK, w := 2.0, rad := 6.0) -> void:
	var sb := StyleBoxFlat.new(); sb.bg_color = fill; sb.set_corner_radius_all(int(rad))
	sb.border_color = edge; sb.set_border_width_all(int(w) if w > 0.0 else 0); sb.anti_aliasing = true
	if not _dry: c.draw_style_box(sb, r)
	if w > 0.0:
		_seg(r.position, Vector2(r.end.x, r.position.y)); _seg(Vector2(r.end.x, r.position.y), r.end); _seg(r.end, Vector2(r.position.x, r.end.y)); _seg(Vector2(r.position.x, r.end.y), r.position)

## ------------------------------------------------------------------------------------------------ symbols (drawn along a -> b)

func _xf(a: Vector2, b: Vector2) -> float:
	_tr_o = a; _tr_a = (b - a).angle()
	c.draw_set_transform(a, (b - a).angle(), Vector2.ONE)
	return a.distance_to(b)

func _xf0() -> void:
	_tr_o = Vector2.ZERO; _tr_a = 0.0
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## colour bands for a resistor value: 2 digits and a multiplier (gold for x0.1)
func bands(ohms: float) -> Array:
	var e := int(floor(log(maxf(ohms, 0.1)) / log(10.0))) - 1
	var d := int(roundf(ohms / pow(10.0, e)))
	if d >= 100: d = int(d / 10); e += 1
	var mult: Color = Color(0.80, 0.62, 0.15) if e == -1 else BAND[clampi(e, 0, 9)]
	return [BAND[clampi(int(d / 10), 0, 9)], BAND[clampi(d % 10, 0, 9)], mult]

func res(a: Vector2, b: Vector2, ohms := 0.0, body := 0.0, hl := false) -> void:
	var L := _xf(a, b); var bl := body if body > 0.0 else minf(78.0, L * 0.6); var bh := 20.0 if body <= 0.0 else maxf(14.0, body * 0.25)
	var x0 := (L - bl) * 0.5
	dl(Vector2.ZERO, Vector2(x0, 0), INK, 3.0, true); dl(Vector2(x0 + bl, 0), Vector2(L, 0), INK, 3.0, true)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.90, 0.80, 0.60); sb.set_corner_radius_all(8); sb.set_border_width_all(2)
	sb.border_color = QCOL.resistance if hl else INK; sb.anti_aliasing = true
	if not _dry: c.draw_style_box(sb, Rect2(x0, -bh * 0.5, bl, bh))
	_box(Rect2(x0, -bh * 0.5, bl, bh))
	if ohms > 0.0:
		var bs := bands(ohms)
		for i in 3: drect(Rect2(x0 + bl * (0.2 + 0.17 * i), -bh * 0.5 + 2.0, 6.0, bh - 4.0), bs[i], true)
		drect(Rect2(x0 + bl * 0.84, -bh * 0.5 + 2.0, 4.0, bh - 4.0), Color(0.80, 0.62, 0.15), true)
	_xf0()

func led(a: Vector2, b: Vector2, glow := 0.0, col := Color(0.86, 0.16, 0.12)) -> void:
	var L := _xf(a, b); var s := 15.0; var m := L * 0.5
	if glow > 0.0:
		for k in 3: dcirc(Vector2(m, 0), s * (1.9 + 0.55 * k) * (0.6 + glow * 0.5), Color(col, 0.16 * clampf(glow, 0.0, 1.0)))
	dl(Vector2.ZERO, Vector2(m - s * 0.8, 0), INK, 3.0, true); dl(Vector2(m + s * 0.8, 0), Vector2(L, 0), INK, 3.0, true)
	var tri := PackedVector2Array([Vector2(m - s * 0.8, -s), Vector2(m - s * 0.8, s), Vector2(m + s * 0.8, 0)])
	dpoly(tri, col.lerp(Color(0.85, 0.82, 0.76), 1.0 - clampf(0.25 + glow, 0.0, 1.0)))
	dpl(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.0, true)
	dl(Vector2(m + s * 0.8, -s), Vector2(m + s * 0.8, s), INK, 3.0, true)
	for k in 2:
		var o := Vector2(m + (k * 11.0), -s - 3.0)
		dl(o, o + Vector2(10, -10), INK, 2.0, true); dl(o + Vector2(10, -10), o + Vector2(3, -9), INK, 2.0, true); dl(o + Vector2(10, -10), o + Vector2(9, -3), INK, 2.0, true)
	_xf0()

func diode(a: Vector2, b: Vector2, zener := false, col := INK) -> void:
	var L := _xf(a, b); var s := 13.0; var m := L * 0.5
	dl(Vector2.ZERO, Vector2(m - s * 0.8, 0), INK, 3.0, true); dl(Vector2(m + s * 0.8, 0), Vector2(L, 0), INK, 3.0, true)
	var tri := PackedVector2Array([Vector2(m - s * 0.8, -s), Vector2(m - s * 0.8, s), Vector2(m + s * 0.8, 0)])
	dpoly(tri, Color(0.88, 0.85, 0.78)); dpl(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), col, 2.0, true)
	dl(Vector2(m + s * 0.8, -s), Vector2(m + s * 0.8, s), col, 3.0, true)
	if zener:
		dl(Vector2(m + s * 0.8, -s), Vector2(m + s * 0.8 - 6.0, -s - 5.0), col, 3.0, true); dl(Vector2(m + s * 0.8, s), Vector2(m + s * 0.8 + 6.0, s + 5.0), col, 3.0, true)
	_xf0()

## a pack of n cells, + at b's end side when plus_at_b (default: + at a)
func pack(a: Vector2, b: Vector2, cells := 4, plus_at_a := true) -> void:
	var L := _xf(a, b); var n := maxi(cells, 1); var w := minf(L * 0.7, 20.0 + 15.0 * n); var x0 := (L - w) * 0.5; var step := w / float(n)
	dl(Vector2.ZERO, Vector2(x0, 0), INK, 3.0, true); dl(Vector2(x0 + w, 0), Vector2(L, 0), INK, 3.0, true)
	drect(Rect2(x0 - 4.0, -22.0, w + 8.0, 44.0), Color(0.82, 0.78, 0.68, 0.9), true); drect(Rect2(x0 - 4.0, -22.0, w + 8.0, 44.0), INK, false, 2.0)
	for i in n:
		var xl := x0 + step * i + step * 0.22; var xs := xl + step * 0.38
		var long_at_a := plus_at_a
		dl(Vector2(xl if long_at_a else xs, -17.0), Vector2(xl if long_at_a else xs, 17.0), INK, 3.0, true)
		dl(Vector2(xs if long_at_a else xl, -9.0), Vector2(xs if long_at_a else xl, 9.0), INK, 5.0, true)
	_xf0()

func cap(a: Vector2, b: Vector2, col := INK, polar := false) -> void:
	var L := _xf(a, b); var m := L * 0.5; var s := 18.0
	dl(Vector2.ZERO, Vector2(m - 5.0, 0), INK, 3.0, true); dl(Vector2(m + 5.0, 0), Vector2(L, 0), INK, 3.0, true)
	dl(Vector2(m - 5.0, -s), Vector2(m - 5.0, s), col, 4.0, true)
	if polar:
		var pts := PackedVector2Array()
		for i in 9: pts.append(Vector2(m + 5.0 + 6.0 * sin(PI * i / 8.0), -s + 2.0 * s * i / 8.0 ))
		dpl(pts, col, 4.0, true)
	else: dl(Vector2(m + 5.0, -s), Vector2(m + 5.0, s), col, 4.0, true)
	_xf0()

func coil(a: Vector2, b: Vector2, col := INK, turns := 4) -> void:
	var L := _xf(a, b); var w := minf(L * 0.7, 28.0 * turns); var x0 := (L - w) * 0.5; var r := w / float(turns) * 0.5
	dl(Vector2.ZERO, Vector2(x0, 0), INK, 3.0, true); dl(Vector2(x0 + w, 0), Vector2(L, 0), INK, 3.0, true)
	for i in turns: darc(Vector2(x0 + r + 2.0 * r * i, 0), r, PI, TAU, 14, col, 3.0, true)
	_xf0()

func gnd(pt: Vector2, col := SLATE) -> void:
	dl(pt, pt + Vector2(0, 8), INK, 3.0, true)
	for i in 3: dl(pt + Vector2(-14.0 + 4.5 * i, 8 + 6.0 * i), pt + Vector2(14.0 - 4.5 * i, 8 + 6.0 * i), col if i > 0 else INK, 3.0, true)

func sw(a: Vector2, b: Vector2, closed := false) -> void:
	var L := _xf(a, b); var m := L * 0.5
	dl(Vector2.ZERO, Vector2(m - 16.0, 0), INK, 3.0, true); dl(Vector2(m + 16.0, 0), Vector2(L, 0), INK, 3.0, true)
	dl(Vector2(m - 16.0, 0), Vector2(m + 16.0, 0) if closed else Vector2(m + 12.0, -16.0), INK, 3.0, true)
	dcirc(Vector2(m - 16.0, 0), 3.5, INK); dcirc(Vector2(m + 16.0, 0), 3.5, INK)
	_xf0()

## NPN or N-channel transistor at pt: returns {b, c, e} (or {g, d, s}) pin points
func npn(pt: Vector2, s := 26.0) -> Dictionary:
	dcirc(pt, s, Color(0.90, 0.87, 0.80)); darc(pt, s, 0, TAU, 40, INK, 2.0, true)
	dl(pt + Vector2(-s * 0.3, -s * 0.55), pt + Vector2(-s * 0.3, s * 0.55), INK, 4.0, true)
	var b := pt + Vector2(-s * 1.7, 0); dl(b, pt + Vector2(-s * 0.3, 0), INK, 3.0, true)
	var col := pt + Vector2(s * 0.45, -s * 1.5); var em := pt + Vector2(s * 0.45, s * 1.5)
	dl(pt + Vector2(-s * 0.3, -s * 0.25), pt + Vector2(s * 0.45, -s * 0.75), INK, 3.0, true); dl(pt + Vector2(s * 0.45, -s * 0.75), col, INK, 3.0, true)
	dl(pt + Vector2(-s * 0.3, s * 0.25), pt + Vector2(s * 0.45, s * 0.75), INK, 3.0, true); dl(pt + Vector2(s * 0.45, s * 0.75), em, INK, 3.0, true)
	var tip := pt + Vector2(s * 0.45, s * 0.75); var dir := (tip - (pt + Vector2(-s * 0.3, s * 0.25))).normalized(); var nn := Vector2(-dir.y, dir.x)
	dpoly(PackedVector2Array([tip, tip - dir * 10.0 + nn * 5.0, tip - dir * 10.0 - nn * 5.0]), INK)
	return {"b": b, "c": col, "e": em, "g": b, "d": col, "s": em}

func nmos(pt: Vector2, s := 26.0) -> Dictionary:
	dcirc(pt, s, Color(0.90, 0.87, 0.80)); darc(pt, s, 0, TAU, 40, INK, 2.0, true)
	var g := pt + Vector2(-s * 1.7, 0)
	dl(g, pt + Vector2(-s * 0.5, 0), INK, 3.0, true); dl(pt + Vector2(-s * 0.5, -s * 0.5), pt + Vector2(-s * 0.5, s * 0.5), INK, 3.0, true)
	for k in 3:
		var y := -s * 0.55 + s * 0.55 * k
		dl(pt + Vector2(-s * 0.25, y), pt + Vector2(s * 0.45, y), INK, 3.0, true)
	var d := pt + Vector2(s * 0.45, -s * 1.5); var so := pt + Vector2(s * 0.45, s * 1.5)
	dl(pt + Vector2(s * 0.45, -s * 0.55), d, INK, 3.0, true); dl(pt + Vector2(s * 0.45, s * 0.55), so, INK, 3.0, true)
	return {"g": g, "d": d, "s": so, "b": g, "c": d, "e": so}

## op-amp triangle at pt pointing right: returns {inp, inn, out}
func opamp(pt: Vector2, s := 54.0) -> Dictionary:
	var tri := PackedVector2Array([pt + Vector2(-s, -s), pt + Vector2(-s, s), pt + Vector2(s * 1.1, 0)])
	dpoly(tri, Color(0.90, 0.87, 0.80)); dpl(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 3.0, true)
	var ip := pt + Vector2(-s * 1.9, -s * 0.5); var im := pt + Vector2(-s * 1.9, s * 0.5); var o := pt + Vector2(s * 2.0, 0)
	dl(ip, pt + Vector2(-s, -s * 0.5), INK, 3.0, true); dl(im, pt + Vector2(-s, s * 0.5), INK, 3.0, true); dl(pt + Vector2(s * 1.1, 0), o, INK, 3.0, true)
	txt(pt + Vector2(-s * 0.72, -s * 0.5), "+", INK, 18, 0, true); txt(pt + Vector2(-s * 0.72, s * 0.5), "−", INK, 18, 0, true)
	return {"inp": ip, "inn": im, "out": o}

func thermo(pt: Vector2, h: float, frac: float) -> void:
	var w := 14.0
	drect(Rect2(pt.x - w * 0.5, pt.y - h, w, h), Color(0.86, 0.82, 0.74), true)
	var f := clampf(frac, 0.04, 1.0)
	drect(Rect2(pt.x - w * 0.5 + 3.0, pt.y - h * f, w - 6.0, h * f), QCOL.temperature, true)
	drect(Rect2(pt.x - w * 0.5, pt.y - h, w, h), INK, false, 2.0)
	dcirc(pt + Vector2(0, 6.0), 12.0, QCOL.temperature); darc(pt + Vector2(0, 6.0), 12.0, 0, TAU, 24, INK, 2.0, true)

func glow(pt: Vector2, r: float, col: Color, amount: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	for k in 4: dcirc(pt, r * (1.0 + 0.35 * k), Color(col, 0.20 * a * (1.0 - 0.2 * k)))

## a ring round a part: the power colour
func ring(pt: Vector2, rx: float, col := QCOL.power) -> void:
	darc(pt, rx, 0, TAU, 36, col, 3.0, true)

## a small meter: dark case, a read-out in the quantity's colour
func meter(pt: Vector2, s: String, q := "voltage", size := 18) -> Rect2:
	# round 4 (art read 12-06): a bare dark tag read as a tooltip, its label slid off it to dodge its own lead. Now a small handheld
	# meter like the bench's: a yellow holster, a dark window with the reading (centred on pt), the dial, the COM and V jacks at its foot
	var fb := fontb(); var z := fsz(size)
	var tww := fb.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var lw := maxf(tww + 18.0, 64.0); var lh := z * 1.45
	if c != null and c.size.x > 0.0:   # keep the whole body inside the picture, 4 px in
		pt = Vector2(clampf(pt.x, lw * 0.5 + 12.0, maxf(lw * 0.5 + 12.0, c.size.x - lw * 0.5 - 12.0)), clampf(pt.y, lh * 0.5 + 12.0, maxf(lh * 0.5 + 12.0, c.size.y - lh * 0.5 - 54.0)))
	var lcd := Rect2(pt.x - lw * 0.5, pt.y - lh * 0.5, lw, lh)
	var r := Rect2(lcd.position.x - 8.0, lcd.position.y - 8.0, lw + 16.0, lh + 58.0)
	rrect(r, Color(0.86, 0.62, 0.14), Color(0.30, 0.22, 0.08), 2.0, 10.0)
	rrect(r.grow(-4.0), Color(0.15, 0.15, 0.16), Color(0.15, 0.15, 0.16), 0.0, 7.0)
	rrect(lcd, Color(0.05, 0.06, 0.06), Color(0.32, 0.33, 0.36), 1.0, 3.0)
	_box(r)
	var dial := Vector2(pt.x, lcd.end.y + 19.0); var jy := r.end.y - 11.0
	if not _dry:
		c.draw_circle(dial, 11.0, Color(0.07, 0.07, 0.08)); c.draw_arc(dial, 11.0, 0.0, TAU, 28, Color(0.40, 0.40, 0.42), 1.5, true)
		c.draw_line(dial, dial + Vector2(-6.0, -8.0), Color(0.85, 0.85, 0.82), 2.0, true)
		c.draw_circle(Vector2(r.position.x + 14.0, jy), 4.5, Color(0.02, 0.02, 0.02))
		c.draw_circle(Vector2(r.end.x - 14.0, jy), 4.5, Color(0.78, 0.15, 0.12))
		_put(pt, s, Color(QCOL.get(q, INK)).lightened(0.35), size, 0, true)
		_placed.append(lcd)
	return r

## clip leads from a meter's jacks to two points (red, black). A cord drops from its jack, runs out past the meter's side when its
## clip is above the meter's foot, and reaches the clip from the side: it never runs back over the meter (round 4).
func leads(m: Rect2, red: Vector2, black: Vector2) -> void:
	var jy := m.end.y - 11.0
	_cord(m, Vector2(m.end.x - 14.0, jy), red, Color(0.78, 0.15, 0.12), 30.0)
	_cord(m, Vector2(m.position.x + 14.0, jy), black, Color(0.10, 0.10, 0.10), 20.0)

func _cord(m: Rect2, j: Vector2, to: Vector2, col: Color, drop: float) -> void:
	var sx := signf(to.x - m.get_center().x); if sx == 0.0: sx = -1.0
	var low := m.end.y + drop
	var pts := PackedVector2Array([j, Vector2(j.x, low)])
	var inside := to.x > m.position.x - 6.0 and to.x < m.end.x + 6.0
	if to.y < low and not inside: pts.append(Vector2((m.position.x - 22.0) if sx < 0.0 else (m.end.x + 22.0), low))
	var dx := absf(to.x - pts[pts.size() - 1].x)
	if dx > 24.0: pts.append(Vector2(to.x - sx * minf(30.0, dx * 0.5), to.y))
	pts.append(to)
	for _k in 3:   # Chaikin: round the corners, keep the ends
		var q := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			q.append(pts[i].lerp(pts[i + 1], 0.25)); q.append(pts[i].lerp(pts[i + 1], 0.75))
		q.append(pts[pts.size() - 1]); pts = q
	dpl(pts, col, 2.5, true)
	dot(to, 5.0, col)

## a vertical bar of height h whose filled share is frac, at base (bottom centre)
func vbar(base: Vector2, h: float, frac: float, col: Color, w := 26.0) -> void:
	drect(Rect2(base.x - w * 0.5, base.y - h, w, h), Color(0.86, 0.82, 0.74), true)
	drect(Rect2(base.x - w * 0.5, base.y - h * clampf(frac, 0.0, 1.0), w, h * clampf(frac, 0.0, 1.0)), col, true)
	drect(Rect2(base.x - w * 0.5, base.y - h, w, h), INK, false, 2.0)

## a dimension bracket between two points with a label at the middle (side: -1 left/up, 1 right/down)
func bracket(a: Vector2, b: Vector2, col: Color, label := "", side := 1.0, size := 16) -> void:
	var d := (b - a).normalized(); var n := Vector2(-d.y, d.x) * side * 10.0
	line(a, b, col, 3.0); line(a - n, a + n, col, 3.0); line(b - n, b + n, col, 3.0)
	if label != "":
		var mid := (a + b) * 0.5 + n * 2.4
		tag(mid, label, col.darkened(0.15), size, 0 if absf(d.y) < 0.5 else (1 if side < 0 else -1))

## ------------------------------------------------------------------------------------------------ the circuit loop

## A rectangle loop. `edges`: {"left": [...], "top": [...], "right": [...], "bottom": [...]} of {k: kind, ohms, glow, cells, label, ...}.
## The loop runs clockwise: up the left edge to the top, across, down the right, back along the bottom. Returns the path and each element's centre.
func rloop(r: Rect2, edges: Dictionary, tint := true, dots_n := 0, speed := 80.0, cur_col := QCOL.current) -> Dictionary:
	var bl := Vector2(r.position.x, r.end.y); var tl := r.position; var tr := Vector2(r.end.x, r.position.y); var br := r.end
	var sides := [["left", bl, tl], ["top", tl, tr], ["right", tr, br], ["bottom", br, bl]]
	var path := PackedVector2Array([bl]); var centres := {}
	var hi := Color(QCOL.voltage, 0.9); var lo := SLATE
	for sd in sides:
		var key: String = sd[0]; var a: Vector2 = sd[1]; var b: Vector2 = sd[2]
		var els: Array = edges.get(key, [])
		var col: Color = INK
		if tint: col = hi if key in ["top"] or (key == "right" and edges.get("tint_right", true)) else (lo if key == "bottom" else hi.lerp(lo, 0.35))
		var L := a.distance_to(b); var d := (b - a) / maxf(L, 1.0)
		var n := els.size()
		var seg_start := a
		for i in n:
			var e: Dictionary = els[i]
			var ln: float = float(e.get("len", 84.0 if str(e.get("k", "")) != "pack" else 110.0))
			var mid := a + d * (L * (i + 1) / float(n + 1))
			var s0 := mid - d * ln * 0.5; var s1 := mid + d * ln * 0.5
			line(seg_start, s0, col, 4.0); path.append(s0)
			_el(e, s0, s1); centres[str(e.get("id", "%s%d" % [key, i]))] = mid
			path.append(s1); seg_start = s1
		line(seg_start, b, col, 4.0); path.append(b)
	if dots_n > 0: dots(path, cur_col, dots_n, speed)
	return {"path": path, "at": centres}

func _el(e: Dictionary, a: Vector2, b: Vector2) -> void:
	match str(e.get("k", "res")):
		"res": res(a, b, float(e.get("ohms", 0.0)), 0.0, bool(e.get("hl", false)))
		"led": led(a, b, float(e.get("glow", 0.0)), e.get("col", Color(0.86, 0.16, 0.12)))
		"pack": pack(a, b, int(e.get("cells", 4)), bool(e.get("plus_at_a", true)))
		"cap": cap(a, b, e.get("col", INK), bool(e.get("polar", false)))
		"coil": coil(a, b, e.get("col", INK))
		"diode": diode(a, b, false)
		"zener": diode(a, b, true)
		"sw": sw(a, b, bool(e.get("closed", false)))
		"gap": line(a, a.lerp(b, 0.30), INK, 4.0); line(b, b.lerp(a, 0.30), INK, 4.0)
		_: pass

## ------------------------------------------------------------------------------------------------ plots

## The engine's curve: axes (paper ink), the series in its quantity's colour, marks, optional moving marker {x, y}. Sets pm and pa for overlays.
func plot(r: Rect2, d: Dictionary, marker := {}) -> void:
	var xs: Array = d.get("x", []); var ys: Array = d.get("y", [])
	if xs.size() < 2 or ys.size() != xs.size(): return
	var lx := bool(d.get("logX", false)); var ly := bool(d.get("logY", false))
	var z := fsz(16)
	# does the x word fit between the two end numbers? when not, the plot leaves a second row under itself for it
	var ex0 := float(xs.min()) if not d.has("xMin") else float(d.xMin); var ex1 := float(xs.max()) if not d.has("xMax") else float(d.xMax)
	var xl_extra := 0.0
	if r.size.x - z * 4.6 - 12.0 < tw(str(d.get("xLabel", "")), 16) + tw(num(ex0), 16) + tw(num(ex1), 16) + 24.0: xl_extra = 30.0
	var a := Rect2(r.position + Vector2(z * 4.6, z * 2.3), r.size - Vector2(z * 4.6 + 12.0, z * 2.3 + z * 1.8 + xl_extra))   # room above for the y word, one row below for the x numbers and word
	var allx: Array = []; var ally: Array = []
	for q in xs: allx.append(float(q))
	for q in ys: ally.append(float(q))
	var more: Array = d.get("more", [])
	var own := false
	for m in more:
		if bool(m.get("ownScale", false)): own = true
		else: for q in m.get("y", []): ally.append(float(q))   # a series on its own scale does not stretch the main one
	if own: a.size.x -= z * 4.0
	for m in d.get("marks", []): ally.append(float(m.get("y", 0.0)))
	var x0 := float(allx.min()); var x1 := float(allx.max()); var y0 := float(ally.min()); var y1 := float(ally.max())
	if d.has("yMax"): y1 = maxf(y1, float(d.yMax))
	if d.has("xMin"): x0 = float(d.xMin)
	if d.has("xMax"): x1 = float(d.xMax)
	if not ly and y0 > 0.0 and y0 < y1 * 0.5: y0 = 0.0
	if not ly and y0 < 0.0 and y1 < 0.0: y1 = 0.0
	if not lx and x0 > 0.0 and x0 < x1 * 0.5 and str(d.get("xQuantity", "")) != "time": pass
	if x1 <= x0: x1 = x0 + 1.0
	if y1 <= y0: y1 = y0 + 1.0
	if ly: y0 = maxf(y0, 1e-12)
	if lx: x0 = maxf(x0, 1e-12)
	var f := func(xv: float, yv: float) -> Vector2:
		var fx: float = (log(maxf(xv, 1e-12)) - log(x0)) / (log(x1) - log(x0)) if lx else (xv - x0) / (x1 - x0)
		var fy: float = (log(maxf(yv, 1e-12)) - log(y0)) / (log(y1) - log(y0)) if ly else (yv - y0) / (y1 - y0)
		return Vector2(a.position.x + fx * a.size.x, a.end.y - clampf(fy, -0.2, 1.2) * a.size.y * (1.0 if not ly else 1.0))
	pm = f; pa = a
	# the axis words and numbers first: they stay where they are, the curve labels and marks drawn after them make room (see _place)
	var xl_s := str(d.get("xLabel", "")); var xl_w := tw(xl_s, 16); var xl_y := a.end.y + z * 1.15
	var lim_l := a.position.x + tw(num(x0), 16) + 12.0; var lim_r := a.end.x - tw(num(x1), 16) - 12.0
	var xl_x := a.get_center().x
	if lim_r - lim_l >= xl_w: xl_x = clampf(xl_x, lim_l + xl_w * 0.5, lim_r - xl_w * 0.5)   # between the two end numbers
	else: xl_y += 30.0   # no room between them: the word goes on a row of its own (the plot left it room)
	txt(Vector2(xl_x, xl_y), xl_s, DIM, 16)
	txt(Vector2(r.position.x + 2.0, r.position.y + z * 0.7), str(d.get("yLabel", "")), DIM, 16, -1)
	txt(Vector2(a.position.x, a.end.y + z * 1.15), num(x0), DIM, 16, -1); txt(Vector2(a.end.x, a.end.y + z * 1.15), num(x1), DIM, 16, 1)
	txt(Vector2(a.position.x - 6.0, a.position.y + 2.0), num(y1), DIM, 16, 1); txt(Vector2(a.position.x - 6.0, a.end.y - 10.0), num(y0), DIM, 16, 1)

	drect(a, Color(1, 1, 1, 0.28), true)
	for i in 5:
		var gy := a.position.y + a.size.y * i / 4.0; c.draw_line(Vector2(a.position.x, gy), Vector2(a.end.x, gy), Color(FAINT, 0.5), 1.0)
	line(Vector2(a.position.x, a.end.y), a.end, DIM, 2.0); line(Vector2(a.position.x, a.end.y), a.position, DIM, 2.0)
	if y0 < 0.0 and y1 > 0.0 and not ly: var zy: Vector2 = f.call(x0, 0.0); line(zy, Vector2(a.end.x, zy.y), DIM, 2.0)
	var col: Color = QCOL.get(str(d.get("yQuantity", "")), INK)
	plot_n = xs.size()
	var pts := PackedVector2Array()
	for i in xs.size(): pts.append(f.call(float(xs[i]), float(ys[i])))
	poly(pts, col, 4.0)
	var ends: Array = []   # [label, colour, dashed] of every labelled series: a small key at the plot's top left
	if str(d.get("label", "")) != "" and pts.size() > 0: ends.append([str(d.label), col.darkened(0.1), false])
	var seen_q := {str(d.get("yQuantity", "")): 1}
	for m in more:
		var pts2 := PackedVector2Array(); var my: Array = m.get("y", [])
		var q := str(m.get("quantity", ""))
		var c2: Color = QCOL.get(q, INK)
		var fm: Callable = f
		if bool(m.get("ownScale", false)):   # its own vertical scale, numbers on the right edge in its own colour (the 5-4 input is millivolts, the output volts)
			var o0 := INF; var o1 := -INF
			for q2 in my: o0 = minf(o0, float(q2)); o1 = maxf(o1, float(q2))
			if o1 <= o0: o1 = o0 + 1.0
			var aa := a
			fm = func(xv: float, yv: float) -> Vector2:
				return Vector2(aa.position.x + (xv - x0) / (x1 - x0) * aa.size.x, aa.end.y - (yv - o0) / (o1 - o0) * aa.size.y * 0.9 - aa.size.y * 0.05)
			line(Vector2(a.end.x, a.end.y), Vector2(a.end.x, a.position.y), c2, 2.0)
			txt(Vector2(a.end.x + 6.0, a.position.y + 2.0), num(o1), c2.darkened(0.2), 16, -1); txt(Vector2(a.end.x + 6.0, a.end.y - 12.0), num(o0), c2.darkened(0.2), 16, -1)
		for i in mini(xs.size(), my.size()): pts2.append(fm.call(float(xs[i]), float(my[i])))
		var dash: bool = seen_q.has(q)
		if dash: dashed(pts2, c2.darkened(0.3), 4.0)   # a second curve of one quantity: dashed and darker, not the same line twice
		else: poly(pts2, c2, 4.0)
		seen_q[q] = 1
		if pts2.size() > 0: ends.append([str(m.get("label", "")), c2.darkened(0.3) if dash else c2.darkened(0.1), dash])
	if not marker.is_empty():
		var q2: Vector2 = f.call(float(marker.x), float(marker.y))
		q2 = Vector2(clampf(q2.x, a.position.x, a.end.x), clampf(q2.y, a.position.y, a.end.y))
		c.draw_line(Vector2(q2.x, a.end.y), q2, Color(col, 0.5), 2.0); c.draw_line(Vector2(a.position.x, q2.y), q2, Color(col, 0.5), 2.0)
		dot(q2, 8.0, col); dot(q2, 4.0, PAPER)
	if ends.size() > 1:   # a key, so two curves of one colour are told apart by line and name, wherever they run
		var kw := 0.0
		for e in ends: kw = maxf(kw, 42.0 + tw(str(e[0]), 16))
		var kx := a.position.x + 12.0
		for kx2 in [a.position.x + 12.0, a.end.x - kw - 12.0]:   # the left corner, else the right one when the marker or a mark sits there
			var ok_spot := true
			for i in ends.size():
				var ky2 := a.position.y + fsz(16) * (1.1 + 1.8 * i)
				for bx in rboxes: if Rect2(kx2, ky2 - 10.0, kw, 20.0).intersects(bx): ok_spot = false
			kx = kx2
			if ok_spot: break
		for i in ends.size():
			var e: Array = ends[i]; var ky := a.position.y + fsz(16) * (1.1 + 1.8 * i)
			c.draw_rect(Rect2(kx - 6.0, ky - fsz(16) * 0.7, 40.0 + tw(str(e[0]), 16) + 14.0, fsz(16) * 1.4), Color(PAPER, 0.88), true)
			if bool(e[2]): dashed(PackedVector2Array([Vector2(kx, ky), Vector2(kx + 34.0, ky)]), e[1], 4.0, 8.0, 5.0)
			else: line(Vector2(kx, ky), Vector2(kx + 34.0, ky), e[1], 4.0)
			_chip = true; txt(Vector2(kx + 42.0, ky), str(e[0]), e[1], 16, -1); _chip = false
	for mk in d.get("marks", []):
		var q: Vector2 = f.call(float(mk.get("x", 0.0)), float(mk.get("y", 0.0)))
		dot(q, 6.0, INK); dot(q, 3.5, PAPER)
		var right := q.x < a.get_center().x
		var lab := str(mk.get("label", "")); var dy := fsz(16) * 1.15
		var ring: Array = []
		for rad in [40.0, 56.0, 72.0, 90.0]:
			for ang in range(0, 360, 30):
				var dv: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(float(ang))) * rad
				ring.append([q + dv, -1 if dv.x > 6.0 else (1 if dv.x < -6.0 else 0)])
		var spots: Array = [[q + Vector2(12.0 if right else -12.0, -dy), -1 if right else 1], [q + Vector2(-12.0 if right else 12.0, -dy), 1 if right else -1],
			[q + Vector2(12.0 if right else -12.0, dy), -1 if right else 1], [q + Vector2(-12.0 if right else 12.0, dy), 1 if right else -1],
			[q + Vector2(14.0 if right else -14.0, -dy * 2.0), -1 if right else 1], [q + Vector2(-14.0 if right else 14.0, -dy * 2.0), 1 if right else -1],
			[q + Vector2(14.0 if right else -14.0, dy * 2.0), -1 if right else 1], [q + Vector2(-14.0 if right else 14.0, dy * 2.0), 1 if right else -1],
			[q + Vector2(16.0 if right else -16.0, 0.0), -1 if right else 1], [q + Vector2(-16.0 if right else 16.0, 0.0), 1 if right else -1],
			[q + Vector2(16.0 if right else -16.0, -dy * 3.0), -1 if right else 1], [q + Vector2(-16.0 if right else 16.0, -dy * 3.0), 1 if right else -1],
			[q + Vector2(16.0 if right else -16.0, dy * 3.0), -1 if right else 1], [q + Vector2(-16.0 if right else 16.0, dy * 3.0), 1 if right else -1]]
		var pick := pick_spot(spots, lab)
		var words := lab.split(" "); var cut: int = words.size() / 2; var l1 := " ".join(words.slice(0, cut)); var l2 := " ".join(words.slice(cut)); var two := false
		if pick.is_empty() and words.size() > 1:   # no room for one line: two lines at the same spots
			pick = pick_spot(spots, l1 + "\n" + l2, 16, 2); two = not pick.is_empty()
		if pick.is_empty(): pick = pick_spot(ring, lab)
		if pick.is_empty():   # a row above or below the mark, slid along it until one spot is clear
			var row: Array = []
			for ry in [-dy * 1.5, dy * 1.5, -dy * 2.0, dy * 2.0, -dy * 3.0, dy * 3.0]:
				for rx in range(-280, 81, 16): row.append([q + Vector2(float(rx), ry), -1])
			pick = pick_spot(row, lab)
		if pick.is_empty() and words.size() > 1:
			pick = pick_spot(ring, l1 + "\n" + l2, 16, 2); two = not pick.is_empty()
		if pick.is_empty(): pick = spots[0]
		if two:
			var rowh := fsz(16) * 1.8
			txt(pick[0] + Vector2(0, -rowh * 0.5), l1, INK, 16, pick[1]); txt(pick[0] + Vector2(0, rowh * 0.5), l2, INK, 16, pick[1])
		else: txt(pick[0], lab, INK, 16, pick[1])

## a step's plot may be reshaped by its picture before it is drawn (a curve built from the demo's own settings, a wider range)
func plot_prepare(_id: String, d: Dictionary) -> Dictionary: return d

## a curve made of the demo's settings: x from a control, y from a readout (both are the engine's numbers)
func curve_from_settings(base: Dictionary, ctl_id: String, rd_id: String) -> Dictionary:
	var out := base.duplicate(true); var xs: Array = []; var ys: Array = []
	for st in demo.get("settings", []):
		xs.append(float(st.at[ctl_id])); ys.append(float(st.values[rd_id]))
	out["x"] = xs; out["y"] = ys
	return out

## per-picture additions on top of the plot (shaded ranges, rating lines); the chapter classes override it
func plot_overlay(_id: String) -> void: pass

## ------------------------------------------------------------------------------------------------ small compositions the pictures share

## the demo or step plot, with the marker at the demo's current setting
func plot_marker() -> Dictionary:
	if plotd.is_empty(): return {}
	var xs: Array = plotd.get("x", [])
	if xs.is_empty(): return {}
	var xl := _unit_of(str(plotd.get("xLabel", ""))); var yl := _unit_of(str(plotd.get("yLabel", "")))
	var mx = null; var my = null
	for k in rd.keys(): pass
	for k in rd.keys():
		if mx == null and _rd_unit.get(k, "") == xl and xl != "": mx = float(rd[k])
		if my == null and _rd_unit.get(k, "") == yl and yl != "": my = float(rd[k])
	if mx == null:
		for k in ctl.keys(): if _ctl_unit.get(k, "") == xl and xl != "": mx = float(ctl[k]); break
	if mx == null or my == null: return {}
	return {"x": mx, "y": my}

var _rd_unit := {}
var _ctl_unit := {}

static func _unit_of(label: String) -> String:
	var i := label.rfind("("); var j := label.rfind(")")
	return label.substr(i + 1, j - i - 1) if i >= 0 and j > i else ""

## label under a part: its value in the quantity colour
func vlab(pt: Vector2, s: String, q := "resistance", size := 16) -> void: txt(pt, s, QCOL.get(q, INK).darkened(0.1), size, 0, true)
