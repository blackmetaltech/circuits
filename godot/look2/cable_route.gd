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

## A box in world axes (a part body, a laid jumper's segment) in the solid format.
static func world_box(bb: AABB, name: String) -> Array: return [bb, name, Transform3D.IDENTITY, bb]

## A box in the frame `xf` (local -> world) in the solid format; a scaled frame falls back to its world AABB.
static func frame_box(xf: Transform3D, local: AABB, name: String) -> Array:
	var b := xf.basis
	if absf(b.x.length() - 1.0) > 0.01 or absf(b.y.length() - 1.0) > 0.01 or absf(b.z.length() - 1.0) > 0.01: return world_box(xf * local, name)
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
		elif bb.size.x < BIG and bb.size.z < BIG and bb.size.y < BIG and bb.size.length() > 0.0005: out.append(frame_box(mi.global_transform, mi.get_aabb(), _path_name(n)))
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
		if c.has_meta(META_GROUP): _walk(c, skip, out)
		elif not c.has_meta(META_CABLE): _nested_groups(c, skip, out)

## Merged world AABB of the visible meshes under `n` (cables, skipped nodes and nested solid groups left out).
static func merged(n: Node3D, skip: Array = [], local := false) -> AABB:
	var acc := AABB(); var first := true
	var to_local := n.global_transform.affine_inverse() if local else Transform3D.IDENTITY
	var stack: Array = [n]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if skip.has(c) or c.has_meta(META_CABLE) or c.has_meta(META_NONE) or c.is_queued_for_deletion(): continue
		if c != n and c.has_meta(META_GROUP): continue
		if c is Node3D and not (c as Node3D).is_visible_in_tree(): continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var bb := (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
			if bb.size.x < BIG and bb.size.z < BIG:
				if local: bb = (to_local * (c as MeshInstance3D).global_transform) * (c as MeshInstance3D).get_aabb()
				acc = bb if first else acc.merge(bb); first = false
		for k in c.get_children(): stack.append(k)
	return acc

## ------------------------------------------------------------------------------------------------ off-board leads

## The centre line of a lead from terminal a (outward direction da) to terminal b (outward db), radius r. slack: rope length over the
## straight distance between the two stub ends. Returns a dense polyline starting at a and ending at b.
static func route(a: Vector3, da: Vector3, b: Vector3, db: Vector3, solids: Array, r: float, slack := 1.12, n := 22) -> PackedVector3Array:
	var pad := r + CLEAR
	da = da.normalized() if da.length() > 1e-6 else Vector3.UP
	db = db.normalized() if db.length() > 1e-6 else Vector3.UP
	# the corridor: only solids near the lead take part
	var span := a.distance_to(b)
	var cor := AABB(a, Vector3.ZERO).expand(b).grow(maxf(0.10, span * 0.45))
	cor.size.y += 0.35
	var near: Array = []
	for sl in solids:
		if (sl[0] as AABB).grow(pad).intersects(cor): near.append(sl)
	# leave each terminal along its outward direction until clear of every solid (its own jack or post included)
	var sa := _stub(a, da, near, pad); var sb := _stub(b, db, near, pad)
	var a1: Vector3 = sa[sa.size() - 1]; var b1: Vector3 = sb[sb.size() - 1]
	var d := a1.distance_to(b1)
	var pts := PackedVector3Array()
	var rest := maxf(d * slack, d + 0.004) / float(n - 1)
	for i in n:
		var t := float(i) / float(n - 1)
		var p := a1.lerp(b1, t)
		p.y -= d * 0.25 * 4.0 * t * (1.0 - t)
		p.y = maxf(p.y, FLOOR + pad)
		pts.append(p)
	# a coarse rope settles under gravity (fast), then a dense curve through it is pushed clear point by point and segment by segment
	var g := 0.004
	# the rope leaves each stub along the stub (a lead bends with a radius, it does not fold back at its jack)
	var ta := (a1 - a).normalized() if a1.distance_to(a) > 1e-5 else da
	var tb := (b1 - b).normalized() if b1.distance_to(b) > 1e-5 else db
	for it in 60:
		for i in range(1, n - 1): pts[i].y -= g
		for k in 3: _lengths(pts, rest)
		if n > 4:
			var pa := a1 + ta * rest; var pb := b1 + tb * rest
			var ok_a := true; var ok_b := true
			for sl in near:
				if ok_a and inside(sl, pa, pad): ok_a = false
				if ok_b and inside(sl, pb, pad): ok_b = false
			if ok_a: pts[1] = pa
			if ok_b: pts[n - 2] = pb
		_collide(pts, near, pad)
	_smooth(pts)
	var dense := _resample(pts, 0.005)
	for k in 60:
		_collide(dense, near, pad)
		if not _fix_segments(dense, near, pad): break
	# 0.7: tension. A lead is stiff over a few centimetres: lumps and folds left by the rope relax towards their neighbours, each
	# round pushed clear again (the shape check in look2_wires_flow: no sawtooth, no hairpin)
	for k in 30:
		var prev := dense.duplicate()
		for i in range(2, dense.size() - 2): dense[i] = dense[i].lerp((prev[i - 1] + prev[i + 1]) * 0.5, 0.5)
		for i in range(1, dense.size() - 1): dense[i].y = maxf(dense[i].y, FLOOR + pad)
		_collide(dense, near, pad)
	for k in 30:
		_collide(dense, near, pad)
		if not _fix_segments(dense, near, pad): break
	for k in 40:   # last resort, lift only (it converges: heights only grow): a segment still cutting a solid goes over its top
		if not _lift_segments(dense, near, pad): break
	# 0.7 (shot of 5-1: the leads ran along the case rim in a sawtooth): a lead lies across the tops it rests on, it does not dip
	# between them. Lift only, so nothing clear becomes blocked except under an overhang, which the lift pass then clears again
	for k in 4:
		_drape(dense, 0.15, near, pad)   # a test lead is stiff over a few centimetres
		var lifted := false
		for j in 20:
			if not _lift_segments(dense, near, pad): break
			lifted = true
		if not lifted: break
	var out := PackedVector3Array()
	for p in sa: out.append(p)
	for i in range(1, dense.size() - 1): out.append(dense[i])
	for i in range(sb.size() - 1, -1, -1): out.append(sb[i])
	return out

## Valleys between the points that rest on a solid's top (a rim, a case edge, an instrument) are filled up to a line falling at most
## `slope` (rise over horizontal run) from each such support, so the lead bridges between supports instead of dipping between them.
## Free spans (a lead hanging from a jack to the mat) are left alone: only rested points lift their neighbours. The ends stay.
static func _drape(pts: PackedVector3Array, slope: float, near: Array, pad: float) -> void:
	var n := pts.size()
	if n < 3: return
	var sup := PackedFloat32Array(); sup.resize(n)
	var any := false
	for i in n:
		sup[i] = -INF
		if i == 0 or i == n - 1: continue
		var q := pts[i]
		for sl in near:
			var bb: AABB = sl[0]
			if q.x < bb.position.x - pad or q.x > bb.end.x + pad or q.z < bb.position.z - pad or q.z > bb.end.z + pad: continue
			if absf(q.y - (bb.end.y + pad)) < 0.0012: sup[i] = q.y; any = true; break
	if not any: return
	var h := sup.duplicate()
	for i in range(1, n):
		var run := Vector2(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z).length()
		h[i] = maxf(h[i], h[i - 1] - slope * run)
	for i in range(n - 2, -1, -1):
		var run := Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).length()
		h[i] = maxf(h[i], h[i + 1] - slope * run)
	# fill only between two supports (a valley), not the run from the last support down to a terminal or the mat
	var last := -1
	for i in n:
		if sup[i] > -INF:
			if last >= 0 and i - last > 1:
				for k in range(last + 1, i): pts[k].y = maxf(pts[k].y, h[k])
			last = i

## Catmull-Rom through pts, one point every `step` metres (the two ends kept)
static func _resample(pts: PackedVector3Array, step: float) -> PackedVector3Array:
	var out := PackedVector3Array([pts[0]])
	var n := pts.size()
	for i in range(0, n - 1):
		var p0 := pts[maxi(i - 1, 0)]; var p1 := pts[i]; var p2 := pts[i + 1]; var p3 := pts[mini(i + 2, n - 1)]
		var m := maxi(1, int(ceil(p1.distance_to(p2) / step)))
		for k in range(1, m + 1):
			var t := float(k) / float(m)
			var t2 := t * t; var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out[out.size() - 1] = pts[n - 1]
	return out

static func _stub(p: Vector3, dir: Vector3, near: Array, pad: float) -> PackedVector3Array:
	# the solids the terminal sits in (its jack, post or pad) may be crossed by the stub; any other solid may not: the stub then
	# turns upwards until its straight run is clear (a pen leaning over a device's wall leaves upwards, not through the wall)
	var own: Array = []
	for sl in near: if inside(sl, p, pad): own.append(sl)
	var q := p
	for attempt in 5:
		q = p + dir * 0.005
		for k in 14:
			var hit := false
			for sl in near:
				if inside(sl, q, pad): hit = true; break
			if not hit: break
			q += dir * 0.005
		var crosses := false
		var m := maxi(2, int(ceil(p.distance_to(q) / 0.001)))
		for k in range(1, m + 1):
			var t := p.lerp(q, float(k) / float(m))
			for sl in near:
				if not own.has(sl) and inside(sl, t, pad): crosses = true; break
			if crosses: break
		if not crosses: break
		dir = (dir * 0.5 + Vector3.UP).normalized()
	if q.y < FLOOR + pad: q.y = FLOOR + pad
	return PackedVector3Array([p, q])

## rope: no segment longer than `rest` (a slack rope may bunch, it may not stretch); the two ends are pinned
static func _lengths(pts: PackedVector3Array, rest: float) -> void:
	var n := pts.size()
	for i in range(0, n - 1):
		var a := pts[i]; var b := pts[i + 1]
		var v := b - a; var L := v.length()
		if L <= rest or L < 1e-9: continue
		var corr := v * ((L - rest) / L)
		if i == 0: pts[i + 1] = b - corr
		elif i + 1 == n - 1: pts[i] = a + corr
		else: pts[i] = a + corr * 0.5; pts[i + 1] = b - corr * 0.5

static func _smooth(pts: PackedVector3Array) -> void:
	var c := pts.duplicate()
	for i in range(2, pts.size() - 2): pts[i] = c[i] * 0.5 + (c[i - 1] + c[i + 1]) * 0.25

## push every free point out of the (already grown) solids and above the mat. A point leaves by the top unless a side is much nearer
## (a lead hanging beside a tall case slides off its side, a lead crossing a low board goes over it); never down under a solid (that
## threaded leads between a part's body and the board).
static func _collide(pts: PackedVector3Array, near: Array, pad: float) -> void:
	for i in range(1, pts.size() - 1):
		var p := pts[i]
		for pass_i in 3:
			var moved := false
			for sl in near:
				if not inside(sl, p, pad): continue
				p = _push_out(p, sl, pad)
				moved = true
			if not moved: break
		p.y = maxf(p.y, FLOOR + pad)
		pts[i] = p

static func _push_out(pw: Vector3, sl: Array, pad: float) -> Vector3:
	var inv: Transform3D = sl[2]
	var bb: AABB = (sl[3] as AABB).grow(pad)
	var p := inv * pw
	var xf := inv.affine_inverse()
	var e := bb.end
	var low := bb.size.y < 0.06 and inv.basis.y.normalized().y > 0.9   # a low upright solid (a board, a wall, a part): over the top
	# the six faces: [distance to the face, the point moved onto it, the face's outward normal in local axes]
	var cand := [[e.y - p.y, Vector3(p.x, e.y + 1e-4, p.z), Vector3.UP], [p.y - bb.position.y, Vector3(p.x, bb.position.y - 1e-4, p.z), Vector3.DOWN],
		[p.x - bb.position.x, Vector3(bb.position.x - 1e-4, p.y, p.z), Vector3.LEFT], [e.x - p.x, Vector3(e.x + 1e-4, p.y, p.z), Vector3.RIGHT],
		[p.z - bb.position.z, Vector3(p.x, p.y, bb.position.z - 1e-4), Vector3.FORWARD], [e.z - p.z, Vector3(p.x, p.y, e.z + 1e-4), Vector3.BACK]]
	var best := INF; var q := Vector3(p.x, e.y + 1e-4, p.z)
	for c in cand:
		var wn: Vector3 = (xf.basis * (c[2] as Vector3)).normalized()
		if wn.y < -0.3: continue                    # never out through a face that looks down (under a part, into the board)
		var d: float = float(c[0])
		if wn.y > 0.7: d *= 0.5                     # a face that looks up is preferred: a lead drapes over things
		elif low: continue                          # a low solid is crossed over its top, never round its side
		if d < best: best = d; q = c[1]
	return xf * q

## dense test between points: a segment that cuts a corner lifts its two ends; true when anything moved
static func _fix_segments(pts: PackedVector3Array, near: Array, pad: float) -> bool:
	var moved := false
	for i in range(0, pts.size() - 1):
		var a := pts[i]; var b := pts[i + 1]
		var m := maxi(2, int(ceil(a.distance_to(b) / 0.001)))
		var fixed_here := false
		for k in range(1, m):
			var q := a.lerp(b, float(k) / float(m))
			for sl in near:
				if inside(sl, q, pad):
					var delta := _push_out(q, sl, pad) - q   # move the whole segment the way its cutting point leaves the solid
					if i > 0: pts[i] += delta
					if i + 1 < pts.size() - 1: pts[i + 1] += delta
					fixed_here = true; break
			if fixed_here: break
		moved = moved or fixed_here
	return moved

static func _lift_segments(pts: PackedVector3Array, near: Array, pad: float) -> bool:
	var moved := false
	for i in range(0, pts.size() - 1):
		var a := pts[i]; var b := pts[i + 1]
		var m := maxi(2, int(ceil(a.distance_to(b) / 0.0008)))
		for k in range(0, m + 1):
			var q := a.lerp(b, float(k) / float(m))
			var hit := false
			for sl in near:
				if inside(sl, q, pad):
					var top := (sl[0] as AABB).end.y + pad + 2e-4
					if i > 0: pts[i].y = maxf(pts[i].y, top)
					if i + 1 < pts.size() - 1: pts[i + 1].y = maxf(pts[i + 1].y, top)
					if i > 0 or i + 1 < pts.size() - 1: moved = true
					hit = true; break
			if hit: break
	return moved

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
	for it in 8:
		var need := h.duplicate()
		var changed := false
		for i in n:
			if keep > 0.0 and (cum[i] < keep or total - cum[i] < keep): continue
			var p := Vector3(dense[i].x, h[i], dense[i].z)
			for bb: AABB in obstacles:
				var g := bb.grow(r + 0.0006)
				if p.x >= g.position.x and p.x <= g.end.x and p.z >= g.position.z and p.z <= g.end.z and p.y <= g.end.y and p.y + r >= g.position.y - 0.0006:
					need[i] = maxf(need[i], g.end.y + 0.0003)
		# ramps: a wire bends up at most at `slope` (45 degrees for a laid jumper), so each raised span starts and ends with a climb
		for i in range(1, n): need[i] = maxf(need[i], need[i - 1] - slope * (cum[i] - cum[i - 1]))
		for i in range(n - 2, -1, -1): need[i] = maxf(need[i], need[i + 1] - slope * (cum[i + 1] - cum[i]))
		for i in n:
			if keep > 0.0 and (cum[i] < keep * 0.5 or total - cum[i] < keep * 0.5): need[i] = dense[i].y
			if need[i] > h[i] + 1e-6: changed = true
		h = need
		if not changed: break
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
