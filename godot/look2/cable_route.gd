class_name CableRoute
extends RefCounted
## Leads and wires that respect the bench's solids (owner, 11-28: "wires are passing through objects like the case of instruments or their
## boards"). Two routers, one rule: a drawn wire never enters a solid.
##  - route(): an off-board lead (supply leads, scope probe cable and its ground lead, meter leads, fan leads, the MCU lead, mains leads).
##    It leaves each terminal along the terminal's outward direction until it is clear, then hangs as a rope with slack under gravity:
##    it rests on the mat and drapes over (or round) whatever is in its way. The rope keeps its length and starts from the same straight line
##    every time, so the same ends always give the same curve (no flicker while a probe follows the pointer).
##  - hop(): an on-board jumper. It runs just above the board and lifts over a part body or an earlier jumper it would otherwise cut through,
##    with short ramps, the way a hand-laid jumper is bent over an obstacle.
## Solids are oriented boxes taken from the scene (collect(): [world AABB, name, world->local transform, local AABB]; an instrument
## turned on the bench keeps a tight box in its own frame), so a model swapped in later is avoided without a per-job rule. The routed centre
## line is what the tube mesh is built from, and what tests/look2_wires_flow.gd samples against the same solids.

const FLOOR := 0.0032        ## the ESD mat's top (3 mm on the desk); off the mat a lead lies 3 mm above the wood, too little to see
const CLEAR := 0.0012        ## air kept between a lead's surface and a solid while routing (the check allows none)
const BIG := 1.0             ## a mesh wider than this is the room (walls, floor, desk); the desk is FLOOR
const META_CABLE := "cable"  ## a node (and its subtree) that is a drawn wire: not a solid
const META_GROUP := "solid_group"   ## a node whose meshes make one solid (an instrument case and what is mounted on it)
const META_NONE := "nosolid"        ## a subtree that is not in the way (light cones, labels, the room)
const META_PARTS := "solid_parts"   ## a subtree inside a solid group that is not part of the group's box: each of its meshes is its own solid

## A box in world axes (a part body, a laid jumper's segment) in the solid format.
static func world_box(bb: AABB, name: String) -> Array: return [bb, name, Transform3D.IDENTITY, bb]

## A box in the frame `xf` (local -> world) in the solid format; a scaled frame falls back to its world AABB.
static func frame_box(xf: Transform3D, local: AABB, name: String) -> Array:
	var b := xf.basis
	if absf(b.x.length() - 1.0) > 0.01 or absf(b.y.length() - 1.0) > 0.01 or absf(b.z.length() - 1.0) > 0.01:
		# a scaled mesh (the meter): the scale goes into the box and the frame keeps its rotation, so a tilted body is checked as the tilted
		# box the player sees. Before (12-01) it fell back to the world AABB of the tilted mesh, which held the meter's jacks 10-12 mm inside
		# it. Only a sheared frame (columns not at right angles) still falls back to the world box.
		var sx := b.x.length(); var sy := b.y.length(); var sz := b.z.length()
		if sx < 1e-6 or sy < 1e-6 or sz < 1e-6: return world_box(xf * local, name)
		var nx := b.x / sx; var ny := b.y / sy; var nz := b.z / sz
		if absf(nx.dot(ny)) > 0.001 or absf(ny.dot(nz)) > 0.001 or absf(nx.dot(nz)) > 0.001: return world_box(xf * local, name)
		var sc := Vector3(sx, sy, sz)
		var lp := local.position * sc; var ls := local.size * sc
		var nxf := Transform3D(Basis(nx, ny, nz), xf.origin)
		return [xf * local, name, nxf.affine_inverse(), AABB(lp, ls)]
	return [xf * local, name, xf.affine_inverse(), local]

## A tube segment a-b of radius r as an oriented box along the segment (tight for a diagonal tube, unlike its AABB).
static func seg_box(a: Vector3, b: Vector3, r: float, name: String) -> Array:
	var v := b - a; var L := v.length()
	if L < 1e-6: return world_box(AABB(a, Vector3.ZERO).grow(r), name)
	var z := v / L
	var x := z.cross(Vector3.UP)
	if x.length() < 1e-3: x = z.cross(Vector3.RIGHT)
	x = x.normalized()
	var y := z.cross(x).normalized()
	if y.y < 0.0: y = -y; x = -x
	return frame_box(Transform3D(Basis(x, y, z), a), AABB(Vector3(-r, -r, 0), Vector3(2.0 * r, 2.0 * r, L)), name)

static func inside(sol: Array, p: Vector3, grow: float) -> bool:
	if not (sol[0] as AABB).grow(grow).has_point(p): return false
	return (sol[3] as AABB).grow(grow).has_point((sol[2] as Transform3D) * p)

## [world AABB, name, inverse frame, local AABB] for every solid under `root`. `skip`: nodes left out (with their subtree).
static func collect(root: Node, skip: Array = []) -> Array:
	var out: Array = []
	_walk(root, skip, out)
	return out

static func _walk(n: Node, skip: Array, out: Array) -> void:
	if skip.has(n) or n.is_queued_for_deletion(): return
	if n.has_meta(META_CABLE) or n.has_meta(META_NONE): return
	if n is Node3D and not (n as Node3D).is_visible_in_tree(): return
	if n.has_meta(META_GROUP):
		var bb := merged(n as Node3D, skip, true)
		if bb.size != Vector3.ZERO: out.append(frame_box((n as Node3D).global_transform, bb, _path_name(n)))
		_nested_groups(n, skip, out)
		return
	if n is Part3D:   # each body mesh its own box (a tube: per segment), the tinned legs left out (they go into the pads)
		var pname := "part " + str((n as Part3D).part.get("uid", n.name))
		var st: Array = n.get_children()
		while not st.is_empty():
			var c: Node = st.pop_back()
			if c is MeshInstance3D and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh != null and not (n as Part3D)._is_lead(c) and not c.has_meta(META_NONE):
				var cm := c as MeshInstance3D
				if cm.mesh.has_meta("path"):
					var pp: PackedVector3Array = cm.mesh.get_meta("path"); var pr: float = cm.mesh.get_meta("radius")
					for i in range(0, pp.size() - 1): out.append(seg_box(cm.global_transform * pp[i], cm.global_transform * pp[i + 1], pr, pname))
				elif (cm.global_transform * cm.get_aabb()).size.length() > 0.0003: out.append(frame_box(cm.global_transform, cm.get_aabb(), pname))
			for k in c.get_children(): st.append(k)
		return
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var bb := mi.global_transform * mi.get_aabb()
		if mi.mesh.has_meta("path") and bb.size.x < BIG and bb.size.z < BIG:   # a tube (a lamp arm, an iron's holder): one box per segment, not one round the whole bend
			var lp: PackedVector3Array = mi.mesh.get_meta("path"); var rr: float = mi.mesh.get_meta("radius")
			for i in range(0, lp.size() - 1):
				out.append(seg_box(mi.global_transform * lp[i], mi.global_transform * lp[i + 1], rr, _path_name(n)))
		elif bb.size.x < BIG and bb.size.z < BIG and bb.size.y < BIG and bb.size.length() > 0.0005: out.append(frame_box(mi.global_transform, mi.get_aabb(), ("rim " + str(mi.get_meta("rim"))) if mi.has_meta("rim") else _path_name(n)))
	for c in n.get_children(): _walk(c, skip, out)

static func _path_name(n: Node) -> String:
	var p: Node = n
	while p != null:
		var sc: Script = p.get_script()
		if sc != null and sc.get_global_name() != "": return "%s (%s)" % [sc.get_global_name(), str(n.name)]
		if not str(p.name).begins_with("@"): return "%s (%s)" % [str(p.name), str(n.name)]
		p = p.get_parent()
	return str(n.name)

static func _nested_groups(n: Node, skip: Array, out: Array) -> void:
	for c in n.get_children():
		if c.has_meta(META_GROUP) or c.has_meta(META_PARTS): _walk(c, skip, out)
		elif not c.has_meta(META_CABLE): _nested_groups(c, skip, out)

## Merged world AABB of the visible meshes under `n` (cables, skipped nodes and nested solid groups left out).
static func merged(n: Node3D, skip: Array = [], local := false) -> AABB:
	var acc := AABB(); var first := true
	var to_local := n.global_transform.affine_inverse() if local else Transform3D.IDENTITY
	var stack: Array = [n]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if skip.has(c) or c.has_meta(META_CABLE) or c.has_meta(META_NONE) or c.is_queued_for_deletion(): continue
		if c != n and (c.has_meta(META_GROUP) or c.has_meta(META_PARTS)): continue
		if c is Node3D and not (c as Node3D).is_visible_in_tree(): continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var bb := (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
			if bb.size.x < BIG and bb.size.z < BIG:
				if local: bb = (to_local * (c as MeshInstance3D).global_transform) * (c as MeshInstance3D).get_aabb()
				acc = bb if first else acc.merge(bb); first = false
		for k in c.get_children(): stack.append(k)
	return acc

## ------------------------------------------------------------------------------------------------ off-board leads (0.7, W2 and W6)

## A lead is a few control points, not a path search. It leaves each terminal straight along the terminal's outward direction (a stub),
## then runs through a handful of nodes on cubic Bezier spans that share their tangents (no corner anywhere):
##  - free spans hang with a sag that grows with their length; a long one rests on the mat between two touchdown nodes and bows a little
##    to one side there (one smooth arc seen from above, never a sawtooth);
##  - a solid in the way adds one or two waypoints, over its top edge or round its nearer side, whichever is shorter;
##  - a bend tighter than MIN_R moves the nodes outward (longer stubs, higher waypoints, touchdowns further out); it never subdivides;
##  - a lead routed earlier (`prior`) is crossed with a short smooth bump over it (or under it, when there is room above the mat).
## At most MAX_CTRL nodes besides the two terminals. Deterministic: the same ends and solids always give the same line.
const STUB := 0.014           ## the straight run out of a terminal
const MIN_R := 0.011         ## the bend radius the router keeps (the flow checks 8 mm)
const MAX_CTRL := 6           ## nodes besides the two terminals
const STEP := 0.006           ## sample spacing while routing (a 6 mm chord of a 9.5 mm bend strays 0.5 mm from it: inside CLEAR)
const DRAW_STEP := 0.003      ## sample spacing of the drawn lead
const HANDLE := 0.36          ## Bezier handle length as a share of the span's chord
static var last_ctrl := 0     ## nodes used by the last route() (stub ends, waypoints, touchdowns)
static var last_blocked := false
static var _debug := OS.get_environment("CB_ROUTE_DEBUG") != ""
static var _t0 := 0
static var _last_nodes: Array = []
static var prof := {}   ## microseconds per phase (CB_ROUTE_DEBUG)
static func _pf(k: String, t: int) -> void: prof[k] = int(prof.get(k, 0)) + Time.get_ticks_usec() - t

## A uniform grid over the bench (XZ cells) of the solids, built once per collected set: a lead's segment tests the few solids in its
## cells, not every solid on the bench (W6). Each solid is entered grown by GRID_PAD, so queries with a pad up to that need no growing.
const GRID_CELL := 0.03
const GRID_PAD := 0.004
static func grid_of(solids: Array) -> Dictionary:
	var m := {}
	for i in solids.size():
		if (solids[i][0] as AABB).end.y <= FLOOR - 0.0001: continue   # the mat itself (and anything flat under the floor level): the floor
		var bb := (solids[i][0] as AABB).grow(GRID_PAD)
		var x0 := floori(bb.position.x / GRID_CELL); var x1 := floori(bb.end.x / GRID_CELL)
		var z0 := floori(bb.position.z / GRID_CELL); var z1 := floori(bb.end.z / GRID_CELL)
		for x in range(x0, x1 + 1):
			for z in range(z0, z1 + 1):
				var k := Vector2i(x, z)
				if m.has(k): (m[k] as Array).append(i)   # an Array (by reference): a PackedInt32Array in m[k] would be appended as a copy
				else: m[k] = [i]
	return {"m": m, "s": solids}

## the solids whose (grown) boxes may meet `bb`
static func cands(grid: Dictionary, bb: AABB) -> Array:
	var m: Dictionary = grid.m; var sols: Array = grid.s
	var xs: Array = grid.get("x", [])
	if not xs.is_empty():   # solids kept out of the grid (moving ones): always asked
		var out0 := _cands_grid(m, sols, bb)
		for sl in xs: if (sl[0] as AABB).grow(GRID_PAD).intersects(bb): out0.append(sl)
		return out0
	return _cands_grid(m, sols, bb)

static func _cands_grid(m: Dictionary, sols: Array, bb: AABB) -> Array:
	var x0 := floori(bb.position.x / GRID_CELL); var x1 := floori(bb.end.x / GRID_CELL)
	var z0 := floori(bb.position.z / GRID_CELL); var z1 := floori(bb.end.z / GRID_CELL)
	if x0 == x1 and z0 == z1:
		var out: Array = []
		for i in m.get(Vector2i(x0, z0), []):
			if (sols[i][0] as AABB).grow(GRID_PAD).intersects(bb): out.append(sols[i])
		return out
	var seen := {}
	var out2: Array = []
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			for i in m.get(Vector2i(x, z), []):
				if seen.has(i): continue
				seen[i] = true
				if (sols[i][0] as AABB).grow(GRID_PAD).intersects(bb): out2.append(sols[i])
	return out2

## A short lead (a probe's ground lead, 20-40 mm between its collar and a clip) is one circular arc that bulges away from the body it hangs
## from (`body`: a point on it), the way such a lead hangs; if that side is blocked the next side is tried, then a deeper arc. The arc's
## radius is kept at 9 mm or more, and it keeps SHORT_CLEAR of air from every solid, except the ones it plugs into within OWN_ZONE of that end.
const SHORT_LEAD := 0.15
const SHORT_CLEAR := 0.002
const SHORT_CLEAR_MIN := 0.0012
static func short_lead(a: Vector3, b: Vector3, body: Vector3, grid: Dictionary, r: float) -> PackedVector3Array:
	var chord := b - a; var L := chord.length()
	var u := chord / maxf(L, 1e-6)
	var mid := (a + b) * 0.5
	var away := mid - body
	if L > 0.045: away = u.cross(Vector3.UP).cross(u)   # a long lead hangs as an arch over the bench: bulging up first
	var d0: Vector3 = away - u * away.dot(u)   # away from the body, across the chord; then 30 degree steps round the chord
	if d0.length() < 1e-4: d0 = Vector3.UP - u * Vector3.UP.dot(u)
	d0 = d0.normalized()
	var dirs: Array = []
	for st in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6]: dirs.append(d0.rotated(u, deg_to_rad(30.0 * st)))
	var pad0 := r + SHORT_CLEAR_MIN
	var own: Array = []   # the solids the lead plugs into (the post, the part beside it): crossed within OWN_ZONE of their end, as the flow's check does
	for sl in cands_of(grid, a, pad0): if inside(sl, a, pad0): own.append([sl, 0])
	for sl in cands_of(grid, b, pad0): if inside(sl, b, pad0): own.append([sl, 1])
	var near := cands(grid, AABB(a, Vector3.ZERO).expand(b).grow(L * 0.75 + 0.01))   # every candidate arc lies in here
	var best := PackedVector3Array(); var best_hits := 1 << 30
	for k in 14:
		var sag: float = L * [0.22, 0.32, 0.14, 0.42, 0.08, 0.55, 0.7][k % 7]   # the last two lift the lead over what lies under it
		var pad := r + (SHORT_CLEAR if k < 7 else SHORT_CLEAR_MIN)   # the wide margin first, then the narrowest the flow's 1 mm rule allows
		var R: float = (L * L * 0.25 + sag * sag) / (2.0 * sag)
		if R < 0.009 and L >= 0.018: continue
		for d in dirs:
			var line := _arc(a, b, d, sag, R)
			var hits := _short_hits(line, near, pad, own)   # 0 or 1: the first solid cut ends the test
			if _debug: print("      short lead k=%d dir %s hits %d (%d us)" % [k, str(d.snapped(Vector3.ONE * 0.01)), hits, Time.get_ticks_usec() - _t0])
			if hits == 0:
				last_ctrl = 2; last_blocked = false
				return line
			if hits < best_hits: best_hits = hits; best = line
	if L > 0.03: return PackedVector3Array()   # no arc is clear and the lead is long: the general router takes it
	if best.is_empty(): best = _arc(a, b, dirs[0] if not dirs.is_empty() else Vector3.UP, L * 0.22, L * 0.68)
	last_ctrl = 2; last_blocked = best_hits > 0
	return best

static func _arc(a: Vector3, b: Vector3, d: Vector3, sag: float, R: float) -> PackedVector3Array:
	var L := a.distance_to(b)
	var u := (b - a) / maxf(L, 1e-6)
	var mid := (a + b) * 0.5
	var c := mid + d * (sag - R)
	var phi := asin(clampf(L / (2.0 * R), 0.0, 1.0))
	var n := maxi(4, int(ceil(2.0 * phi * R / DRAW_STEP)))
	var line := PackedVector3Array([a])
	for i in range(1, n):
		var th := -phi + 2.0 * phi * float(i) / float(n)
		line.append(c + (u * sin(th) + d * cos(th)) * R)
	line.append(b)
	for i in range(1, line.size() - 1):
		var q := line[i]; q.y = maxf(q.y, FLOOR + 0.0015); line[i] = q
	return line

const OWN_ZONE := 0.012
static func _short_hits(line: PackedVector3Array, near: Array, pad: float, own: Array) -> int:
	var n := 0
	var s := 0.0
	var total := 0.0
	for i in range(1, line.size()): total += line[i].distance_to(line[i - 1])
	for i in range(1, line.size() - 1):
		s += line[i].distance_to(line[i - 1])
		var sb := AABB(line[i], Vector3.ZERO).expand(line[i + 1]).grow(pad)
		for sl in near:
			if not (sl[0] as AABB).intersects(sb): continue
			var mine := false
			for o in own:
				if is_same(o[0], sl) and (s < OWN_ZONE if int(o[1]) == 0 else total - s < OWN_ZONE): mine = true
			if not mine and _seg_hits(sl, line[i], line[i + 1], pad):
				n += 1
				if _debug: print("        hit %s at %s s=%.1f mm, solid box %s" % [str(sl[1]), str(line[i]), s * 1000.0, str(sl[0])])
				return n
	return n

static func route(a: Vector3, da: Vector3, b: Vector3, db: Vector3, solids: Array, r: float, slack := 1.1, prior: Array = [], lateral := 0.0, grid: Dictionary = {}, body := Vector3.INF) -> PackedVector3Array:
	var pad := r + CLEAR
	var rest := FLOOR + pad
	_t0 = Time.get_ticks_usec()
	if grid.is_empty(): grid = grid_of(solids)
	if body != Vector3.INF and a.distance_to(b) < SHORT_LEAD:
		var sl0 := short_lead(a, b, body, grid, r)
		if not sl0.is_empty(): return sl0
	da = da.normalized() if da.length() > 1e-6 else Vector3.UP
	db = db.normalized() if db.length() > 1e-6 else Vector3.UP
	if _debug: print("    route %s -> %s (%d us)" % [str(a), str(b), Time.get_ticks_usec() - _t0])
	# a lead leaving a terminal straight up (a clip on a post, a pin) leans towards the other end as it rises, as a lead does
	var hv := Vector3(b.x - a.x, 0, b.z - a.z)
	if hv.length() > 0.02:
		hv = hv.normalized()
		if da.y > 0.95: da = (Vector3.UP + hv * 0.7).normalized()
		if db.y > 0.95: db = (Vector3.UP - hv * 0.7).normalized()
	var smax := maxf(0.3 * a.distance_to(b), 0.004)   # two stubs never meet: a short lead (a probe's ground lead) gets short stubs
	var la := minf(STUB, smax); var lb := minf(STUB, smax); var xf := 1.5
	var stubs := {}   # stub length -> stub (a: +length, b: -length), kept across attempts
	var own_a: Array = []; var own_b: Array = []   # the solids each terminal sits in (its jack, post, module)
	for sl in cands_of(grid, a, pad): if inside(sl, a, pad): own_a.append(sl)
	for sl in cands_of(grid, b, pad): if inside(sl, b, pad): own_b.append(sl)
	var swr := SWING_R   # the radius of the half turn a lead makes when it leaves its terminal away from the other end
	var wps: Array = []   # [position, "over"|"side", the solid it passes]
	var arched := false
	var best := PackedVector3Array(); var best_r := -INF; var best_n := 0; var best_hit := true
	var best_args: Array = []
	for attempt in 8:
		var tq := Time.get_ticks_usec()
		if not stubs.has(la): stubs[la] = _stub(a, da, grid, pad, la)
		if not stubs.has(-lb): stubs[-lb] = _stub(b, db, grid, pad, lb)
		var sa: PackedVector3Array = stubs[la]; var sb: PackedVector3Array = stubs[-lb]
		_pf("stub", tq); tq = Time.get_ticks_usec()
		var a1: Vector3 = sa[1]; var b1: Vector3 = sb[1]
		var ta := (a1 - a).normalized(); var tb := (b - b1).normalized()
		var swa := _swing(a1, ta, b1 - a1, swr, false, grid, pad) if a1.distance_to(b1) > SWING_MIN else []
		var swb := _swing(b1, tb, a1 - b1, swr, true, grid, pad) if a1.distance_to(b1) > SWING_MIN else []
		var res := _curve(a, a1, ta, b1, tb, b, wps, slack, lateral, rest, xf, STEP, swa, swb)
		_pf("curve", tq); tq = Time.get_ticks_usec()
		var hit := _first_hit(res.line, grid, pad)
		_pf("hit", tq); tq = Time.get_ticks_usec()
		if not hit.is_empty() and int(hit[1]) < res.line.size() / 3 and own_a.has(hit[0]) and la < minf(0.04, smax):
			la = minf(la * 1.5, maxf(smax, 0.04) if smax > 0.04 else smax); continue   # back into the terminal's own body just past the stub: a longer stub, not a waypoint
		if not hit.is_empty() and int(hit[1]) > res.line.size() * 2 / 3 and own_b.has(hit[0]) and lb < minf(0.04, smax):
			lb = minf(lb * 1.5, maxf(smax, 0.04) if smax > 0.04 else smax); continue
		if not hit.is_empty():
			var w := _waypoints(res, hit, grid, pad, rest)
			if not w.is_empty() and wps.size() + w.size() + 2 + swa.size() / 2 + swb.size() / 2 <= MAX_CTRL:
				var at: int = hit[1]
				var ins := 0
				var sidx := int(res.sup_of[at]) - (1 if not swa.is_empty() else 0)
				while ins < wps.size() and sidx > ins: ins += 1   # into the support span that was hit
				for q in w: wps.insert(ins, q); ins += 1
				_settle(wps)
			elif not arched:   # no room for more: one high arch over everything between the stubs
				arched = true
				var top := maxf(a1.y, b1.y)
				var span_bb := AABB(a1, Vector3.ZERO).expand(b1); span_bb.position.y = -1.0; span_bb.size.y = 3.0
				for sl in cands(grid, span_bb):
					if _seg_box_xz(a1, b1, (sl[0] as AABB).grow(pad)): top = maxf(top, (sl[0] as AABB).end.y + pad + 0.002)
				wps = [[a1.lerp(b1, 0.3) * Vector3(1, 0, 1) + Vector3(0, top, 0), "over", null], [a1.lerp(b1, 0.7) * Vector3(1, 0, 1) + Vector3(0, top, 0), "over", null]]
			else:
				for wq in wps: if str(wq[1]) == "over": wq[0] += Vector3(0, 0.008, 0)
			if _debug: print("      route attempt %d: hit %s, waypoints %d (%d us)" % [attempt, str(hit[0][1]), wps.size(), Time.get_ticks_usec() - _t0])
			if best.is_empty(): best = res.line; best_n = res.ctrl
			continue
		var mr := _min_radius(res.line, 0.006)
		_pf("radius", tq)
		if float(mr[0]) > best_r or best_hit:
			best = res.line; best_r = mr[0]; best_n = res.ctrl; best_hit = false
			best_args = [a, a1, ta, b1, tb, b, wps.duplicate(true), slack, lateral, rest, xf, swa, swb]
		if _debug: print("      route attempt %d: kinds %s rmin %.1f mm in span %d (%d us)" % [attempt, str(res.kinds), float(mr[0]) * 1000.0, int(res.span_of[int(mr[1])]), Time.get_ticks_usec() - _t0])
		if float(mr[0]) >= MIN_R: break
		# too tight: the nodes of the tight span move outward (a waypoint higher or further out, touchdowns further out, longer stubs)
		var sp: int = res.span_of[int(mr[1])]
		var src: Array = res.src
		if (not swa.is_empty() or not swb.is_empty()) and swr < SWING_R * 2.2 and (int(src[sp]) in [-4, -5] or int(src[sp + 1]) in [-4, -5] or sp <= 1 or sp >= src.size() - 3):
			swr *= 1.25; continue   # a half turn that is too tight: a wider one
		var moved := false
		for j in [sp, sp + 1]:
			var k: int = src[j]
			if k >= 0:
				var wq: Array = wps[k]
				if str(wq[1]) == "over": wq[0] += Vector3(0, 0.006, 0)
				elif wq[2] != null:
					var c := (wq[2][0] as AABB).get_center(); var o := Vector3(wq[0].x - c.x, 0, wq[0].z - c.z)
					wq[0] += o.normalized() * 0.005 if o.length() > 1e-6 else Vector3.ZERO
				moved = true
		if moved: _settle(wps); continue
		if str(res.kinds[sp]) == "rest" or str(res.kinds[sp]) == "low" or str(res.kinds[sp + 1]) == "rest" or str(res.kinds[sp + 1]) == "low": xf *= 1.4
		if int(src[sp]) == -4 or int(src[sp + 1]) == -4 or int(src[sp]) == -5 or int(src[sp + 1]) == -5: swr *= 1.3
		if int(src[sp]) == -1: la = minf(la * 1.4, minf(0.026, smax))
		if int(src[sp + 1]) == -2: lb = minf(lb * 1.4, minf(0.026, smax))
	var line := best
	if not best_args.is_empty():   # the drawn lead: the same nodes, sampled finer
		var ba := best_args
		line = _curve(ba[0], ba[1], ba[2], ba[3], ba[4], ba[5], ba[6], ba[7], ba[8], ba[9], ba[10], DRAW_STEP, ba[11], ba[12]).line
	var tb0 := Time.get_ticks_usec()
	if not prior.is_empty() and not best_hit: line = _bumps(line, prior, r, rest, grid, pad)
	_pf("bumps", tb0); prof["attempts"] = int(prof.get("attempts", 0)) + 1
	if _debug:
		print("      NODES %s" % str(_last_nodes))
		print("      LINE %s" % str(line))
		for i in range(1, line.size() - 2):
			for sl in solids:
				if _seg_hits(sl, line[i], line[i + 1], pad):
					print("      BRUTE hit seg %d of %d %s-%s into %s; grid cands %d has it %s" % [i, line.size(), str(line[i]), str(line[i + 1]), str(sl[1]), cands(grid, AABB(line[i], Vector3.ZERO).expand(line[i + 1]).grow(pad)).size(), str(cands(grid, AABB(line[i], Vector3.ZERO).expand(line[i + 1]).grow(pad)).has(sl))])
					break
	last_ctrl = best_n; last_blocked = best_hit
	return line

## A lead that leaves a terminal pointing away from the far end (a probe leaning towards the player, its scope behind the bench) first makes a
## half turn of radius `r` to the side that faces the far end: one node at the apex, tangent across; never a hairpin at the stub.
const SWING_R := 0.013
const SWING_MIN := 0.08
static func _swing(p1: Vector3, t: Vector3, to_far: Vector3, r: float, at_b: bool, grid: Dictionary, pad: float) -> Array:
	var th := Vector3(t.x, 0, t.z); var tf := Vector3(to_far.x, 0, to_far.z)
	if th.length() < 0.3 or tf.length() < 1e-4: return []
	th = th.normalized(); tf = tf.normalized()
	# at the a end the lead travels along t (out of the terminal); at the b end it travels along t into the terminal: it has to approach against it
	# (to_far points from b1 to a1 at the b end: the lead arrives along t, which should then point from a to b, against to_far)
	if (th.dot(tf) >= 0.5) if not at_b else (th.dot(tf) <= -0.5): return []
	var nrm := Vector3(-th.z, 0, th.x)
	var side: Vector3 = nrm if nrm.dot(tf) >= 0.0 else -nrm
	# the side that faces the far end first, raised over what stands in the half turn (up to 25 mm); only then the other side
	var fw: Vector3 = th if not at_b else -th
	for sd in [side, -side]:
		for h in [0.0, 0.008, 0.016, 0.025]:
			var lift := Vector3(0, h, 0)
			var apex: Vector3 = p1 + fw * r + sd * r + lift
			var clear := true
			for q in [apex, p1 + sd * r * 0.7 + fw * r * 0.3 + lift * 0.3, p1 + sd * r * 0.3 + fw * r * 0.7 + lift * 0.7, apex + sd * r * 0.5]:
				for sl in cands_of(grid, q, pad):
					if inside(sl, q, pad): clear = false; break
				if not clear: break
			if clear: return [apex, sd if not at_b else -sd]
	return []

## over-the-top waypoints: a lead lies across tops, it does not dip between them: a lower top near a higher one is lifted to a 45 degree
## line from it, and two tops closer than 14 mm become one
static func _settle(wps: Array) -> void:
	for it in 2:
		for i in range(1, wps.size()):
			_lift_to(wps[i], wps[i - 1])
		for i in range(wps.size() - 2, -1, -1):
			_lift_to(wps[i], wps[i + 1])
	var i := 0
	while i < wps.size() - 1:
		var p: Vector3 = wps[i][0]; var q: Vector3 = wps[i + 1][0]
		if str(wps[i][1]) == "over" and str(wps[i + 1][1]) == "over" and Vector2(p.x - q.x, p.z - q.z).length() < 0.014:
			wps[i][0] = Vector3((p.x + q.x) * 0.5, maxf(p.y, q.y), (p.z + q.z) * 0.5)
			wps.remove_at(i + 1)
		else: i += 1

static func _lift_to(w: Array, o: Array) -> void:
	if str(w[1]) != "over" or str(o[1]) != "over": return
	var p: Vector3 = w[0]; var q: Vector3 = o[0]
	var h := Vector2(p.x - q.x, p.z - q.z).length()
	if p.y < q.y - h: w[0] = Vector3(p.x, q.y - h, p.z)

## The nodes and the sampled line. wps: [[position, "over"|"side", solid], ...] between the stub ends.
static func _curve(a: Vector3, a1: Vector3, ta: Vector3, b1: Vector3, tb: Vector3, b: Vector3, wps: Array, slack: float, lateral: float, rest: float, xf: float, step := STEP, swa: Array = [], swb: Array = []) -> Dictionary:
	var sup: Array = [[a1, "stub", -1, ta]]
	if not swa.is_empty(): sup.append([swa[0], "swing", -4, swa[1]])
	for k in wps.size(): sup.append([wps[k][0], wps[k][1], k, Vector3.ZERO])
	if not swb.is_empty(): sup.append([swb[0], "swing", -5, swb[1]])
	sup.append([b1, "stub", -2, tb])
	# free spans sag (spans between two tops do not, nor short spans that start or end steeply: they bend already). The longest spans
	# get their nodes first (the budget)
	var extra := {}
	var budget := MAX_CTRL - sup.size()
	var order: Array = []
	for i in sup.size() - 1: order.append([-(sup[i][0] as Vector3).distance_to(sup[i + 1][0]), i])
	order.sort()
	for o in order:
		if budget <= 0: break
		var i: int = o[1]
		if str(sup[i][1]) == "over" and str(sup[i + 1][1]) == "over": continue
		var c := (sup[i][0] as Vector3).distance_to(sup[i + 1][0])
		if c < 0.1 and (absf((sup[i][3] as Vector3).y) > 0.6 or absf((sup[i + 1][3] as Vector3).y) > 0.6): continue
		if str(sup[i][1]) == "over" or str(sup[i + 1][1]) == "over": continue   # a span that climbs to a top is not given a low point (it could land in the solid it climbs over)
		var e := _sag(sup[i][0], sup[i + 1][0], slack, lateral, rest, xf, ta if i == 0 else Vector3.ZERO, budget)
		if not e.is_empty(): extra[i] = e; budget -= e.size()
	var nodes: Array = []   # [position, kind, source (-1 stub a, -2 stub b, k waypoint k, -3 sag node), support span]
	for i in sup.size():
		nodes.append([sup[i][0], sup[i][1], sup[i][2], i, sup[i][3]])
		if extra.has(i): for e in extra[i]: nodes.append([e[0], e[1], -3, i])
	var n := nodes.size()
	var tans: Array = []
	for i in n:
		var t: Vector3
		if i == 0: t = ta
		elif i == n - 1: t = tb
		elif str(nodes[i][1]) == "swing": t = nodes[i][4]
		else:
			t = (nodes[i + 1][0] as Vector3) - (nodes[i - 1][0] as Vector3)
			if str(nodes[i][1]) != "side": t.y = 0.0   # over a top, at the low point and on the mat a lead runs level
			if t.length() < 1e-6: t = (nodes[i + 1][0] as Vector3) - (nodes[i][0] as Vector3)
			t = t.normalized()
		tans.append(t)
	var line := PackedVector3Array([a])
	var span_of: Array = [0]; var sup_of: Array = [0]
	for i in n - 1:
		var p0: Vector3 = nodes[i][0]; var p1: Vector3 = nodes[i + 1][0]
		var c := p0.distance_to(p1)
		var h0: Vector3 = p0 + (tans[i] as Vector3) * c * HANDLE; var h1: Vector3 = p1 - (tans[i + 1] as Vector3) * c * HANDLE
		var m := maxi(2, int(ceil(c / step)))
		for k in range(0 if i == 0 else 1, m + 1):
			var t := float(k) / float(m); var u := 1.0 - t
			var q := p0 * (u * u * u) + h0 * (3.0 * u * u * t) + h1 * (3.0 * u * t * t) + p1 * (t * t * t)
			q.y = maxf(q.y, rest - CLEAR + 0.0003)   # a span that swings a little under the floor level rests on the mat
			line.append(q)
			span_of.append(i); sup_of.append(int(nodes[i][3]))
	line.append(b); span_of.append(n - 2); sup_of.append(sup.size() - 2)
	var kinds: Array = []; var src: Array = []
	for nd in nodes: kinds.append(nd[1]); src.append(nd[2])
	if _debug:
		_last_nodes = []
		for i in n: _last_nodes.append([str(nodes[i][1]), (nodes[i][0] as Vector3).snapped(Vector3.ONE * 0.0001), (tans[i] as Vector3).snapped(Vector3.ONE * 0.01)])
	return {"line": line, "span_of": span_of, "sup_of": sup_of, "kinds": kinds, "src": src, "ctrl": n}

## The nodes a free span from p0 to p1 adds: none (short), a low point (it hangs), or two touchdowns (it rests on the mat between them).
static func _sag(p0: Vector3, p1: Vector3, slack: float, lateral: float, rest: float, xf: float, lead_dir: Vector3, budget: int) -> Array:
	var c := p0.distance_to(p1)
	var hz := Vector2(p1.x - p0.x, p1.z - p0.z); var D := hz.length()
	if c < 0.035 or D < 0.02: return []
	var s := c * sqrt(3.0 * maxf(slack - 1.0, 0.02) / 8.0)
	var t := clampf(0.5 - (p1.y - p0.y) / (8.0 * s), 0.2, 0.8)
	var ymin := lerpf(p0.y, p1.y, t) - 4.0 * s * t * (1.0 - t)
	var u := hz / D; var nrm := Vector2(-u.y, u.x)
	if ymin > rest + 0.003:
		var q := p0.lerp(p1, t); q.y = ymin
		var o := nrm * lateral
		return [[q + Vector3(o.x, 0, o.y), "low"]]
	var x0 := maxf(xf * (p0.y - rest), 0.02); var x1 := maxf(xf * (p1.y - rest), 0.02)
	if budget < 2 or x0 + x1 + 0.02 > D:
		var f := clampf(x0 / (x0 + x1), 0.25, 0.75)
		var q := p0.lerp(p1, f); q.y = rest
		var o := nrm * lateral
		return [[q + Vector3(o.x, 0, o.y), "rest"]]
	# on the mat the spare length bows the lead to one side: the side the lead already leans to as it leaves its terminal
	var side := 1.0
	var ld := Vector2(lead_dir.x, lead_dir.z)
	if ld.length() > 0.2: side = 1.0 if u.cross(ld) < 0.0 else -1.0
	elif lateral != 0.0: side = signf(lateral)
	var bow := nrm * (side * minf(0.05 * D, 0.015) + lateral)
	var t1 := Vector2(p0.x, p0.z) + u * x0 + bow; var t2 := Vector2(p1.x, p1.z) - u * x1 + bow
	return [[Vector3(t1.x, rest, t1.y), "rest"], [Vector3(t2.x, rest, t2.y), "rest"]]

## [solid, segment index] of the first segment that cuts a solid (the two stubs are left out: _stub cleared them). The grid is asked
## once per run of 8 segments.
static func _first_hit(line: PackedVector3Array, grid: Dictionary, pad: float) -> Array:
	var i := 1
	var last := line.size() - 2
	while i < last:
		var e := mini(i + 8, last)
		var cb := AABB(line[i], Vector3.ZERO)
		for k in range(i + 1, e + 1): cb = cb.expand(line[k])
		var cs := cands(grid, cb.grow(pad))
		if not cs.is_empty():
			for k in range(i, e):
				var p := line[k]; var q := line[k + 1]
				var sb := AABB(p, Vector3.ZERO).expand(q).grow(pad)
				for sl in cs:
					if (sl[0] as AABB).intersects(sb) and _seg_hits(sl, p, q, pad): return [sl, k]
		i = e
	return []

static func _seg_hits(sl: Array, p: Vector3, q: Vector3, g: float) -> bool:
	var inv: Transform3D = sl[2]
	var bb := (sl[3] as AABB).grow(g)
	var lp := inv * p
	if bb.has_point(lp): return true
	return bb.intersects_segment(lp, inv * q) != null

static func _seg_box_xz(p: Vector3, q: Vector3, bb: AABB) -> bool:
	var b2 := AABB(Vector3(bb.position.x, -1.0, bb.position.z), Vector3(bb.size.x, 2.0, bb.size.z))
	return b2.has_point(Vector3(p.x, 0, p.z)) or b2.intersects_segment(Vector3(p.x, 0, p.z), Vector3(q.x, 0, q.z)) != null

## One or two waypoints that take the line past the solid it hit, made from the line's own points just before and after the solid (so
## the lead keeps its course and never doubles back): lifted over the solid's top, or stepped out round its nearer side, whichever
## makes the shorter lead.
static func _waypoints(res: Dictionary, hit: Array, grid: Dictionary, pad: float, rest: float) -> Array:
	var line: PackedVector3Array = res.line
	var n := line.size()
	var sl: Array = hit[0]
	var i0: int = hit[1]
	var i1 := i0
	for i in range(i0 + 1, n - 2):
		if _seg_hits(sl, line[i], line[i + 1], pad): i1 = i
	var bb := (sl[0] as AABB).grow(pad + 0.002)
	var j0 := maxi(i0 - 2, 1); var j1 := mini(i1 + 3, n - 2)
	var p0 := line[j0]; var p1 := line[j1]
	var prev := line[1]; var nxt := line[n - 2]
	var cands: Array = []
	var top := bb.end.y + 0.0005
	if Vector2(p1.x - p0.x, p1.z - p0.z).length() < 0.014:
		var m := (p0 + p1) * 0.5
		cands.append([[Vector3(m.x, maxf(top, m.y), m.z), "over", sl]])
	else:
		cands.append([[Vector3(p0.x, maxf(top, p0.y), p0.z), "over", sl], [Vector3(p1.x, maxf(top, p1.y), p1.z), "over", sl]])
	# round the nearer side, at the height the line had there
	var d := Vector3(p1.x - p0.x, 0, p1.z - p0.z)
	if d.length() > 1e-4 and minf(p0.y, p1.y) < bb.end.y - 0.004:
		d = d.normalized()
		var nrm := Vector3(-d.z, 0, d.x)
		var c := bb.get_center()
		var mid := line[(i0 + i1) / 2]
		var sg := 1.0 if nrm.dot(Vector3(mid.x - c.x, 0, mid.z - c.z)) >= 0.0 else -1.0
		var off := 0.0
		for cx in [bb.position.x, bb.end.x]:
			for cz in [bb.position.z, bb.end.z]:
				off = maxf(off, sg * nrm.dot(Vector3(cx - mid.x, 0, cz - mid.z)))
		off += 0.003
		if off < 0.12:
			var o := nrm * sg * off
			cands.append([[Vector3(p0.x + o.x, maxf(rest, p0.y), p0.z + o.z), "side", sl], [Vector3(p1.x + o.x, maxf(rest, p1.y), p1.z + o.z), "side", sl]])
	# round a corner of the solid's footprint (a long wall: past its end, not over its top nor round its whole length), at the height the line had
	if minf(p0.y, p1.y) < bb.end.y - 0.004 and bb.size.y > 0.02 and minf(bb.size.x, bb.size.z) < 0.02 + 2.0 * (pad + 0.002):
		var cc := bb.get_center()
		for cx in [bb.position.x, bb.end.x]:
			for cz in [bb.position.z, bb.end.z]:
				var ov := Vector3(cx - cc.x, 0, cz - cc.z)
				ov = ov.normalized() if ov.length() > 1e-6 else Vector3.RIGHT
				var cp := Vector3(cx, 0, cz) + ov * 0.004
				cp.y = maxf(rest, (p0.y + p1.y) * 0.5)
				cands.append([[cp, "corner", sl]])
	var best: Array = []; var best_len := INF
	for cnd in cands:
		var ok := true
		for w in cnd:
			for s2 in cands_of(grid, w[0], pad):
				if s2 != sl and inside(s2, w[0], pad): ok = false; break
			if not ok: break
		if not ok: continue
		if cnd.size() == 1 and str(cnd[0][1]) == "corner":
			if _seg_hits(sl, prev, cnd[0][0], pad) or _seg_hits(sl, cnd[0][0], nxt, pad): continue
		var L := 0.0; var last := prev
		for w in cnd: L += last.distance_to(w[0]); last = w[0]
		L += last.distance_to(nxt)
		if L < best_len: best_len = L; best = cnd
	return best

static func cands_of(grid: Dictionary, p: Vector3, pad: float) -> Array: return cands(grid, AABB(p, Vector3.ZERO).grow(pad))

## where a line from p going along dir (horizontal) leaves the box's footprint
static func _xz_exit(p: Vector3, dir: Vector3, bb: AABB) -> Vector3:
	var t := INF
	if absf(dir.x) > 1e-6: t = minf(t, maxf((bb.position.x - p.x) / dir.x, (bb.end.x - p.x) / dir.x))
	if absf(dir.z) > 1e-6: t = minf(t, maxf((bb.position.z - p.z) / dir.z, (bb.end.z - p.z) / dir.z))
	if t == INF or t < 0.0: t = 0.0
	return p + dir * t

## [smallest circumradius of three consecutive samples, the middle sample's index], the `skip` metres at each end left out
static func _min_radius(line: PackedVector3Array, skip: float) -> Array:
	var total := 0.0
	for i in range(1, line.size()): total += line[i].distance_to(line[i - 1])
	var best := INF; var at := 0; var s := 0.0
	for i in range(1, line.size() - 1):
		s += line[i].distance_to(line[i - 1])
		if s < skip or total - s < skip: continue
		var a := line[i - 1]; var b := line[i]; var c := line[i + 1]
		var cr := (b - a).cross(c - a).length()
		if cr < 1e-12: continue
		var R := a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (2.0 * cr)
		if R < best: best = R; at = i
	return [best, at]

static func _stub(p: Vector3, dir: Vector3, grid: Dictionary, pad: float, length: float) -> PackedVector3Array:
	var reach := length + 0.05
	var near := cands(grid, AABB(p, Vector3.ZERO).expand(p + dir * reach).expand(p + (dir * 0.5 + Vector3.UP).normalized() * reach).grow(pad))
	# the solids the terminal sits in (its jack, post or pad) may be crossed by the stub; any other solid may not: the stub then
	# turns upwards until its straight run is clear (a pen leaning over a device's wall leaves upwards, not through the wall)
	var own: Array = []
	for sl in near: if inside(sl, p, pad): own.append(sl)
	var q := p
	for attempt in 5:
		q = p + dir * length
		for k in 12:   # a terminal deep in its own solid: out until clear
			var hit := false
			for sl in own:
				if inside(sl, q, pad): hit = true; break
			if not hit: break
			q += dir * 0.004
		var crosses := false
		for sl in near:
			if own.has(sl): continue
			if _seg_hits(sl, p, q, pad): crosses = true; break
		if not crosses: break
		dir = (dir * 0.5 + Vector3.UP).normalized()
	return PackedVector3Array([p, q])

## Crossing the leads routed before this one: where the line comes closer to one than the two radii (and 0.6 mm), a smooth bump
## takes it over (or under, when there is room above the mat). The bump is a height profile, not extra nodes.
static func _bumps(line: PackedVector3Array, prior: Array, r: float, rest: float, grid: Dictionary, pad: float) -> PackedVector3Array:
	var n := line.size()
	if n < 6: return line
	var arc := PackedFloat32Array(); arc.resize(n); arc[0] = 0.0
	for i in range(1, n): arc[i] = arc[i - 1] + line[i].distance_to(line[i - 1])
	var total := arc[n - 1]
	var out := line.duplicate()
	var bumped := false
	for round_i in 2:
		var need := PackedFloat32Array(); need.resize(n)
		var any := false
		var lch: Array = prior_of(out, r)[3]   # this line in runs of 8 samples: only runs whose boxes meet are compared sample by sample
		for pr in prior:
			var pl: PackedVector3Array = pr[0]; var rp: float = pr[1]
			var gap := r + rp + 0.0006
			var pg := (pr[2] as AABB).grow(gap)
			for lc in lch:
				if not (lc[0] as AABB).intersects(pg): continue
				var lcg := (lc[0] as AABB).grow(gap)
				for ch in pr[3]:
					if not (ch[0] as AABB).intersects(lcg): continue
					for i in range(maxi(int(lc[1]), 1), mini(int(lc[2]) + 1, n - 1)):
						if arc[i] < 0.008 or total - arc[i] < 0.008: continue
						var q := out[i]
						for j in range(int(ch[1]), int(ch[2])):
							var c := Geometry3D.get_closest_point_to_segment(q, pl[j], pl[j + 1])
							var dv := q - c
							if dv.length() >= gap: continue
							var h := Vector2(dv.x, dv.z).length()
							var lift := sqrt(maxf(gap * gap - h * h, 0.0))
							var dy := 0.0
							if q.y >= c.y - 0.0005 or c.y - lift < rest: dy = c.y + lift - q.y
							else: dy = c.y - lift - q.y
							if absf(dy) > absf(need[i]): need[i] = dy
							any = true
		if not any: break
		var prof := PackedFloat32Array(); prof.resize(n)
		for i in n:
			if need[i] == 0.0: continue
			var W := 0.012 + 3.0 * absf(need[i])
			for j in n:
				var dist := absf(arc[j] - arc[i])
				if dist > 0.003 + W: continue
				var w := 1.0 if dist <= 0.003 else 0.5 * (1.0 + cos(PI * (dist - 0.003) / W))
				var v := need[i] * w
				if absf(v) > absf(prof[j]): prof[j] = v
		for j in range(1, n - 1):
			var q := out[j]; q.y = maxf(q.y + prof[j], rest); out[j] = q
		bumped = true
	if not bumped: return line
	if not _first_hit(out, grid, pad).is_empty(): return line   # a bump into a solid: keep the line (the check will say)
	return out

## ------------------------------------------------------------------------------------------------ on-board jumpers

## Lift a jumper's centre line (board-local points, y above the board top) over `obstacles` (board-local AABBs: part bodies and earlier
## jumpers' tubes, already grown by their own radius). r: this wire's radius. The ends (the first and last `keep` metres, where the tinned
## end goes into its pad) stay down. Returns a dense polyline.
static func hop(pts: PackedVector3Array, obstacles: Array, r: float, keep := 0.0018, slope := 1.0) -> PackedVector3Array:
	if pts.size() < 2: return pts
	var dense := PackedVector3Array()
	for i in range(0, pts.size() - 1):
		var a := pts[i]; var b := pts[i + 1]
		var m := maxi(1, int(ceil(a.distance_to(b) / 0.0008)))
		for k in m: dense.append(a.lerp(b, float(k) / float(m)))
	dense.append(pts[pts.size() - 1])
	var n := dense.size()
	var cum: Array[float] = [0.0]
	for i in range(1, n): cum.append(cum[i - 1] + Vector2(dense[i].x - dense[i - 1].x, dense[i].z - dense[i - 1].z).length())
	var total: float = cum[n - 1]
	# the height each sample must clear; a sample lifted over one obstacle may now meet a raised one above it (a part on tall legs),
	# so the heights are found again until nothing changes (they only grow)
	var h := PackedFloat32Array(); h.resize(n)
	for i in n: h[i] = dense[i].y
	var span := AABB(dense[0], Vector3.ZERO)
	for q in dense: span = span.expand(q)
	span = span.grow(r + 0.001); span.position.y = -1.0; span.size.y = 2.0
	var local_obs: Array = []
	for bb: AABB in obstacles: if bb.intersects(span): local_obs.append(bb)
	obstacles = local_obs
	# Each pass sweeps the samples in order and then back: a sample is lifted over a box when the height it already has (its own, or the ramp
	# from its neighbour) is inside the box's height range, so a ramp that comes down across a box is lifted as a whole in one sweep. (The
	# loop that lifted every sample from the heights of the last pass moved the plateau on by one sample a pass, 12-06: a wire hopping over a
	# long lead came down through it after the 8 passes, 1-4 and 2-3 "wire being drawn").
	var ends_down := func(i: int) -> bool: return keep > 0.0 and (cum[i] < keep * 0.5 or total - cum[i] < keep * 0.5)
	for it in 16:
		var changed := false
		for dir: int in [1, -1]:
			var i: int = 0 if dir == 1 else n - 1
			while i >= 0 and i < n:
				if ends_down.call(i): h[i] = dense[i].y; i += dir; continue
				var cur := h[i]
				var nb: int = i - dir
				if nb >= 0 and nb < n: cur = maxf(cur, h[nb] - slope * (cum[i] - cum[nb] if dir == 1 else cum[nb] - cum[i]))
				if not (keep > 0.0 and (cum[i] < keep or total - cum[i] < keep)):
					for _k in 2:
						var lifted_here := false
						for bb: AABB in obstacles:
							var g := bb.grow(r + 0.0006)
							if dense[i].x >= g.position.x and dense[i].x <= g.end.x and dense[i].z >= g.position.z and dense[i].z <= g.end.z and cur <= g.end.y and cur + r >= g.position.y - 0.0006 and cur < g.end.y + 0.0003:
								cur = g.end.y + 0.0003; lifted_here = true
						if not lifted_here: break
				if cur > h[i] + 1e-6: h[i] = cur; changed = true
				i += dir
		if not changed: break
	# 0.7 (W2): a wire lifted over two things close together bridges the gap between them (a bent wire does not dip 3 mm between two
	# parts 2 cm apart: the sawtooth rule in look2_wires_flow)
	var lifted := false
	for i in n: if h[i] > dense[i].y + 1e-6: lifted = true; break
	if lifted:
		var crests: Array = []   # the highest sample of each raised run
		var i := 0
		while i < n:
			if h[i] <= dense[i].y + 1e-6: i += 1; continue
			var best := i
			while i < n and h[i] > dense[i].y + 1e-6:
				if h[i] > h[best]: best = i
				i += 1
			crests.append(best)
		for c in range(crests.size() - 1):
			var ca: int = crests[c]; var cb: int = crests[c + 1]
			if cum[cb] - cum[ca] < 0.032:
				var lo := minf(h[ca], h[cb])
				for q in range(ca + 1, cb): h[q] = maxf(h[q], lo)
		# and a dip inside one raised run (over two parts of different heights) is closed the same way: no sample lower than both the
		# highest points within 15 mm before and after it
		# repeated until nothing changes (at most 8 passes, each only raises): one pass left a notch where a sample just past one crest
		# could not yet see the next one that its neighbours a few mm on could (R-1: a 6.3 mm sawtooth on the wire being drawn, 12-01)
		for _pass in 8:
			var hc := h.duplicate()
			var raised := false
			for i2 in n:
				if keep > 0.0 and (cum[i2] < keep or total - cum[i2] < keep): continue
				var lm := 0.0; var rm := 0.0
				var j2 := i2 - 1
				while j2 >= 0 and cum[i2] - cum[j2] < 0.026: lm = maxf(lm, h[j2]); j2 -= 1
				j2 = i2 + 1
				while j2 < n and cum[j2] - cum[i2] < 0.026: rm = maxf(rm, h[j2]); j2 += 1
				var f := minf(lm, rm)
				if f > hc[i2] + 1e-6: hc[i2] = f; raised = true
			h = hc
			if not raised: break
	var out := PackedVector3Array()
	for i in n:
		var q := dense[i]
		q.y = maxf(q.y, h[i])
		out.append(q)
	# thin the straight runs back out (keep every point where the height changes)
	var thin := PackedVector3Array([out[0]])
	for i in range(1, n - 1):
		if absf(out[i].y - out[i - 1].y) > 1e-6 or absf(out[i + 1].y - out[i].y) > 1e-6 or i % 6 == 0: thin.append(out[i])
	thin.append(out[n - 1])
	return thin

## A routed lead as a prior for the leads routed after it: [line, radius, its AABB, chunks of 8 segments as [AABB, first, end]].
static func prior_of(line: PackedVector3Array, r: float) -> Array:
	var bb := AABB(line[0], Vector3.ZERO)
	var chunks: Array = []
	var i := 0
	while i < line.size() - 1:
		var e := mini(i + 8, line.size() - 1)
		var cb := AABB(line[i], Vector3.ZERO)
		for k in range(i, e + 1): cb = cb.expand(line[k])
		chunks.append([cb, i, e]); bb = bb.merge(cb)
		i = e
	return [line, r, bb, chunks]

## A routed line as solids for the lines routed after it: one box per segment, grown by its radius (a later lead drapes over it).
static func boxes_of(line: PackedVector3Array, r: float, name: String) -> Array:
	var out: Array = []
	for i in range(0, line.size() - 1):
		out.append(seg_box(line[i], line[i + 1], r, name))
	return out

## ------------------------------------------------------------------------------------------------ the check

## Samples (every `step` m) of a drawn centre line that sit inside a solid by more than `tol`, as [point, solid name, depth]. A solid that
## holds one of the two ends (the jack, post or pad the lead plugs into) is allowed within `end_zone` of that end.
static func penetrations(line: PackedVector3Array, r: float, solids: Array, step := 0.001, tol := 0.0001, end_zone := 0.015) -> Array:
	var hits: Array = []
	if line.size() < 2: return hits
	var a := line[0]; var b := line[line.size() - 1]
	var own: Array = []
	for sl in solids:
		if inside(sl, a, r + 0.002) or inside(sl, b, r + 0.002): own.append(sl)
	var total := 0.0
	for i in range(1, line.size()): total += line[i].distance_to(line[i - 1])
	var acc := 0.0
	for i in range(0, line.size() - 1):
		var p0 := line[i]; var p1 := line[i + 1]
		var L := p0.distance_to(p1)
		var m := maxi(1, int(ceil(L / step)))
		for k in m:
			var t := float(k) / float(m)
			var q := p0.lerp(p1, t)
			var s_at := acc + L * t
			var in_end := s_at < end_zone or total - s_at < end_zone
			for sl in solids:
				if not inside(sl, q, r - tol): continue
				if in_end and own.has(sl): continue
				var g := (sl[3] as AABB).grow(r - tol); var ql: Vector3 = (sl[2] as Transform3D) * q
				var depth := minf(minf(minf(ql.x - g.position.x, g.end.x - ql.x), minf(ql.z - g.position.z, g.end.z - ql.z)), minf(ql.y - g.position.y, g.end.y - ql.y))
				hits.append([q, str(sl[1]), depth, sl])
				break
		acc += L
	return hits
