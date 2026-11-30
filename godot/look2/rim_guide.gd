class_name RimGuide
extends RefCounted
## 0.7 (W1, W2): a lead that goes from outside the open case to a pin inside it crosses the rim once, at a GUIDE: one rope point held on the
## top edge of one of the four walls (it may slide along the edge). This file is the geometry of that: the four wall edges, the wall a lead
## crosses (the shortest way terminal -> rim -> pin), how the guides of several leads are spread along a wall (at least two wire
## diameters apart), and the two sets of colliders the spans are solved against:
##   outside span: the case as one solid block (its outer box up to the rim) and everything that is not in the case;
##   inside span:  what is in the case (board, parts, bosses) and four slabs outside the opening (the walls, thickened outwards).
## Neither span has the thin wall as an obstacle, so a point of either span cannot be carried through it. Pure functions on the rim
## Dictionary of DeviceCase.rim_info().

const CORNER := 0.010     ## a guide stays this far from the end of a wall's edge (m)
const FAR := 0.5          ## how far the slabs and the block reach beyond the case (m)
const SAMPLES := 48
const IN_WEIGHT := 1.3
const LIP_D := 0.0070     ## the block and the slabs reach this far past the wall's faces: a lead goes up and over the wall on two legs 2 + this + its radius + 3 mm margin from the wall's centre, about 13 mm, so the bend over the top can be 10 mm radius and more (the flow wants 8 mm, and no 60 degrees in 10 mm). Rope.polish fairs the curve there

## the four wall edges: {a: start on the wall's top centre line, u: unit direction along it, len, n: outward}
static func walls(rim: Dictionary) -> Array:
	var o: AABB = rim.outer
	var t := DeviceCase.WALL_T * 0.5
	var top: float = rim.top
	var x0 := o.position.x + t; var x1 := o.end.x - t
	var z0 := o.position.z + t; var z1 := o.end.z - t
	return [
		{"a": Vector3(x0, top, z0), "u": Vector3.RIGHT, "len": x1 - x0, "n": Vector3(0, 0, -1)},
		{"a": Vector3(x0, top, z1), "u": Vector3.RIGHT, "len": x1 - x0, "n": Vector3(0, 0, 1)},
		{"a": Vector3(x0, top, z0), "u": Vector3.BACK, "len": z1 - z0, "n": Vector3(-1, 0, 0)},
		{"a": Vector3(x1, top, z0), "u": Vector3.BACK, "len": z1 - z0, "n": Vector3(1, 0, 0)},
	]

## is the point over the case (its footprint, the walls included)?
static func over(rim: Dictionary, p: Vector3) -> bool:
	var o: AABB = rim.outer
	return p.x > o.position.x and p.x < o.end.x and p.z > o.position.z and p.z < o.end.z

## the wall (and the place on its edge) a lead from `out` (a terminal outside the case) to `inn` (a pin in it) crosses: the shortest path
## terminal -> edge -> pin. `prefer`: the wall it crossed before; kept unless another is shorter by more than 15 mm (a probe dragged
## about does not make its cable jump from wall to wall). Returns {wall, s}.
static func choose(rim: Dictionary, out: Vector3, inn: Vector3, prefer := -1) -> Dictionary:
	var ws := walls(rim)
	var best := {"wall": -1, "s": 0.0, "cost": INF}
	var costs: Array = []
	for wi in ws.size():
		var w: Dictionary = ws[wi]
		var c := {"wall": wi, "s": 0.0, "cost": INF}
		var lo_s := CORNER; var hi_s: float = float(w.len) - CORNER
		for k in range(SAMPLES + 1):
			var s := lo_s + (hi_s - lo_s) * float(k) / float(SAMPLES)
			var g: Vector3 = (w.a as Vector3) + (w.u as Vector3) * s
			# the way in must not run through the far side of the case: the pin is on the inside of this wall
			var cost := out.distance_to(g) + IN_WEIGHT * g.distance_to(inn)   # the span inside is the stiff one: the wall nearer the pin is preferred
			if cost < float(c.cost): c.cost = cost; c.s = s
		costs.append(c)
		if float(c.cost) < float(best.cost): best = c
	if prefer >= 0 and float(costs[prefer].cost) <= float(best.cost) + 0.015: return costs[prefer]
	return best

## Spread the guides along their walls. `gs`: [{key, wall, s, r}]. Returns {key: [lo, hi, s]}: the guide's window along the edge, and where it
## sits in it. Guides on one wall keep 4 x the thicker wire's radius apart (two wire diameters), measured between centres.
static func pack(rim: Dictionary, gs: Array) -> Dictionary:
	var ws := walls(rim)
	var out := {}
	for wi in ws.size():
		var on: Array = []
		for g in gs: if int(g.wall) == wi: on.append(g)
		if on.is_empty(): continue
		on.sort_custom(func(x, y): return float(x.s) < float(y.s) or (float(x.s) == float(y.s) and str(x.key) < str(y.key)))
		var lo_lim := CORNER; var hi_lim: float = float(ws[wi].len) - CORNER
		var m := on.size()
		var pos: Array = []
		var sp: Array = [0.0]   # spacing needed between guide i-1 and i
		for i in m:
			if i > 0: sp.append(4.0 * maxf(float(on[i].r), float(on[i - 1].r)) + 0.002)
			pos.append(clampf(float(on[i].s), lo_lim, hi_lim))
		for i in range(1, m): pos[i] = maxf(pos[i], pos[i - 1] + sp[i])          # forwards: no closer than the spacing
		if m > 0 and pos[m - 1] > hi_lim:                                         # backwards: back inside the wall's end
			pos[m - 1] = hi_lim
			for i in range(m - 2, -1, -1): pos[i] = minf(pos[i], pos[i + 1] - sp[i + 1])
		for i in m:
			var lo_: float = lo_lim if i == 0 else 0.5 * (float(pos[i - 1]) + float(pos[i])) + 0.5 * sp[i]
			var hi_: float = hi_lim if i == m - 1 else 0.5 * (float(pos[i]) + float(pos[i + 1])) - 0.5 * sp[i + 1]
			lo_ = maxf(lo_, float(pos[i]) - 0.03); hi_ = minf(hi_, float(pos[i]) + 0.03)
			out[on[i].key] = [minf(lo_, pos[i]), maxf(hi_, pos[i]), pos[i]]
	return out

## The block for the outside span and the slabs for the inside span, in the solid format (world boxes).
static func block(rim: Dictionary) -> Array:
	var o: AABB = rim.outer
	var g := LIP_D
	return [CableRoute.world_box(AABB(Vector3(o.position.x - g, 0.0, o.position.z - g), Vector3(o.size.x + 2.0 * g, float(rim.top), o.size.z + 2.0 * g)), "rim block")]

static func slabs(rim: Dictionary) -> Array:
	var o: AABB = rim.outer
	var i: AABB = (rim.inner as AABB).grow(-LIP_D)   # the opening, less what the lip takes
	var top: float = rim.top
	var y0 := -0.2
	var h := top - y0
	return [
		CableRoute.world_box(AABB(Vector3(o.position.x - FAR, y0, o.position.z - FAR), Vector3(o.size.x + 2.0 * FAR, h, i.position.z - (o.position.z - FAR))), "rim slab"),
		CableRoute.world_box(AABB(Vector3(o.position.x - FAR, y0, i.end.z), Vector3(o.size.x + 2.0 * FAR, h, o.end.z + FAR - i.end.z)), "rim slab"),
		CableRoute.world_box(AABB(Vector3(o.position.x - FAR, y0, o.position.z - FAR), Vector3(i.position.x - (o.position.x - FAR), h, o.size.z + 2.0 * FAR)), "rim slab"),
		CableRoute.world_box(AABB(Vector3(i.end.x, y0, o.position.z - FAR), Vector3(o.end.x + FAR - i.end.x, h, o.size.z + 2.0 * FAR)), "rim slab"),
	]

## The two lists of solids: `static_solids` is everything the bench has (the walls and bands tagged "rim ...").
static func split(rim: Dictionary, static_solids: Array) -> Array:
	var outer: AABB = rim.outer
	var top: float = rim.top
	var for_out: Array = []; var for_in: Array = []
	for sl in static_solids:
		var nm := str(sl[1])
		if nm.begins_with("rim "): continue
		for_in.append(sl)
		var c: Vector3 = (sl[0] as AABB).get_center()
		var in_case := c.x > outer.position.x and c.x < outer.end.x and c.z > outer.position.z and c.z < outer.end.z and c.y < top + 0.05
		if not in_case: for_out.append(sl)
	for_out.append_array(block(rim))
	for_in.append_array(slabs(rim))
	return [for_out, for_in]
