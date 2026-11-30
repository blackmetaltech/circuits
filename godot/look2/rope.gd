class_name Rope
extends RefCounted
## 0.7 (W1, W2): a lead on the bench is a rope. CableRoute.route builds the first guess (it starts on the right side of every solid);
## the rope then settles under gravity until it lies still: points at a fixed rest spacing (distance constraints), a bending limit
## (a minimum bend radius per lead, the thick probe cable stiffest), both ends pinned with a short strain-relief stub along the
## terminal's outward direction, pushed out of the solids (the bench's boxes grown by the wire radius and 1.5 mm; the mat is the
## floor), kept a small gap from the leads laid before it, light friction wherever it touches. Verlet with a fixed step and a fixed
## iteration count per call: no randomness, the same result every run. Work is done in short calls (Workbench._rope_tick), a few
## iterations per frame, until the rope moves less than 0.2 mm; then it rests and costs nothing.

const FLOOR := CableRoute.FLOOR
const SEG := 0.016           ## rest spacing of the points, about (m)
const LEN_SLACK := 1.03      ## the first guess is a tight path: the rope is a little longer, so that it can lie over a rim with the margin kept
const MAX_STEP := 0.0025     ## the most a point moves in one iteration (m): less than the thinnest inflated wall, so no iteration carries a point through
const ANNEAL_FROM := 48
const ANNEAL_LEN := 96
const MAT_SMOOTH := 0.4
const N_MIN := 6
const N_MAX := 40
const STUB := 0.012          ## the straight run out of a terminal (m)
const GRAV := 0.0008
const GRAV_HI := 0.004
const DAMP := 0.5
const MARGIN := 0.003        ## air kept from a solid, besides the wire's radius (the drawn curve sags up to ~1 mm off its points, and the edge fillet below needs 3.41 x this)
const EDGE_R := 0.0095       ## edges of a solid are rounded for the rope: a lead goes over a rim on a fillet of this radius (the centre line stays outside the sharp box grown by the wire radius while EDGE_R <= 3.41 x MARGIN)
const GAP := 0.0008          ## air kept between two leads
const TH_CAP := 0.5          ## the most a lead turns at one point (rad): a bend radius of about 30 mm at the usual spacing
const STICK := 0.0005         ## a touching point does not slide further than this in one iteration (static friction)
const REST_MOVE := 0.0006    ## a tick that moves no point further than this is calm; two calm ticks make a rest
const MAX_ITERS := 192       ## a rope that has not rested after this many iterations (32 calls, about 0.5 s) is frozen where it is and marked `capped`
const END_ZONE := 0.016      ## the solid an end plugs into is not collided with within this distance of it
const MAT_X := 0.328         ## the bench mat: 0.66 x 0.46 m centred at z 0.07 (workbench._esd_mat), less 2 mm
const MAT_Z0 := -0.158
const MAT_Z1 := 0.298

var key := ""
var r := 0.001
var stiff := 0.05            ## (not used since the rope pass of 11-30: a pull to the neighbours' midpoint kept the rope in tension against every solid)
var min_r := 0.012           ## the smallest bend radius the rope keeps (m)
var slack := 1.1             ## the rope is at least this much longer than the chord
var reach := true            ## a long lead is long enough to drop to the mat and run along it
var lateral := 0.0
var body := Vector3.INF
var rank := 0
var a := Vector3.ZERO
var b := Vector3.ZERO
var da := Vector3.UP         ## the leaned outward directions the stubs follow
var db := Vector3.UP
var hp := 0                  ## signature of everything but the ends
var he := 0                  ## signature of the ends
var born := false
var rest := false
var polished := true         ## the drawn line of a rope at rest has had its polish (false from the moment the rope moves)
var capped := false
var iters := 0
var calm := 0
var motion := 0.0
var gen := 0
var n := 0
var seg := SEG
var k := 1                   ## stub segments at each end (their points are pinned)
var exz := 2                 ## points at each end that may sit in the solid the end plugs into
var pts := PackedVector3Array()
var prv := PackedVector3Array()
var own: Dictionary = {}     ## the solids an end plugs into, by world box
var pre := PackedVector3Array()
var touch := PackedByteArray()
var cl_at := PackedVector3Array()
var sg_sig := -1
var moves := 0               ## how often the rope moved (the leads laid after it look at this)
var cl: Array = []           ## per point: the solids near it (built per call)
var sg: Array = []           ## per point: the segments of earlier leads near it
var th_max := 0.8
var cos_max := cos(0.8)
var bb := AABB()
var da0 := Vector3.UP        ## the directions as given (CableRoute leans them itself)
var db0 := Vector3.UP
var line := PackedVector3Array()   ## the drawn line, as last published
var seen := true
var sides := 8
var arrays: Array = []       ## the tube's mesh arrays, made with the iterations (off the main thread)
var in_grid: Dictionary = {}  ## what the next `work` reads: a snapshot taken on the main thread
var in_segs: Array = []
var in_sig := 0
var in_solids: Array = []
var in_prior: Array = []
var birth_job := false      ## the next `work` is the first guess (CableRoute.route) and the rope's start

func _init(key_: String, r_: float, slack_: float, lateral_: float, body_: Vector3) -> void:
	key = key_; r = r_; slack = slack_; lateral = lateral_; body = body_

## Set the terminals. The stubs lean towards the other end when a lead leaves a terminal straight up (a clip on a post, a pin).
func set_ends(a_: Vector3, da_: Vector3, b_: Vector3, db_: Vector3) -> void:
	a = a_; b = b_; da0 = da_; db0 = db_
	da = da_.normalized() if da_.length() > 1e-6 else Vector3.UP
	db = db_.normalized() if db_.length() > 1e-6 else Vector3.UP
	var hv := Vector3(b.x - a.x, 0, b.z - a.z)
	if hv.length() > 0.02:
		hv = hv.normalized()
		if da.y > 0.95: da = (Vector3.UP + hv * 0.7).normalized()
		if db.y > 0.95: db = (Vector3.UP - hv * 0.7).normalized()

## Start from `route` (the constructive guess): resampled to the rope's points. `near`: the solids round the ends.
func birth(route_in: PackedVector3Array, near: Array) -> void:
	var chord := a.distance_to(b)
	var route := route_in
	var rl := 0.0
	for i in range(1, route.size()): rl += route[i].distance_to(route[i - 1])
	var len := maxf(rl * LEN_SLACK, chord * slack)
	if reach and chord > 0.08:   # a long lead is long enough to drop to the mat, run along it and come up again
		var hd := Vector2(b.x - a.x, b.z - a.z).length()
		len = maxf(len, ((a.y - FLOOR) + hd + (b.y - FLOOR)) * 1.04)
	n = clampi(int(round(len / SEG)) + 1, N_MIN, N_MAX)
	seg = len / float(n - 1)
	k = clampi(int(round(minf(STUB, 0.3 * chord) / seg)), 1, maxi(1, (n - 1) / 3))
	exz = int(ceil(END_ZONE / seg))
	th_max = clampf(seg / min_r, 0.2, TH_CAP); cos_max = cos(th_max)
	pts.resize(n); prv.resize(n)
	# resample the route by arc length
	var cum := PackedFloat32Array(); cum.resize(route.size())
	for i in range(1, route.size()): cum[i] = cum[i - 1] + route[i].distance_to(route[i - 1])
	var j := 0
	for i in n:
		var s := rl * float(i) / float(n - 1)
		while j < route.size() - 2 and cum[j + 1] < s: j += 1
		var l := cum[j + 1] - cum[j]
		pts[i] = route[j].lerp(route[j + 1], clampf((s - cum[j]) / l if l > 1e-9 else 0.0, 0.0, 1.0))
	pts[0] = a; pts[n - 1] = b
	_pin()
	prv = pts.duplicate()
	_own(near)
	born = true; rest = false; capped = false; iters = 0; calm = 0
	_bounds()

## The terminals moved a little (a probe dragged): the rope keeps its shape and follows; its length follows the chord.
func retarget(a_: Vector3, da_: Vector3, b_: Vector3, db_: Vector3, near: Array) -> void:
	var chord0 := a.distance_to(b)
	set_ends(a_, da_, b_, db_)
	var chord := a.distance_to(b)
	seg = clampf(seg * (chord / maxf(chord0, 1e-4)) if absf(chord - chord0) > 0.0 else seg, 0.5 * seg, 1.8 * seg)
	k = clampi(int(round(minf(STUB, 0.3 * chord) / seg)), 1, maxi(1, (n - 1) / 3))
	th_max = clampf(seg / min_r, 0.2, TH_CAP); cos_max = cos(th_max)
	_own(near)
	_pin()
	bb = bb.expand(a).expand(b)   # where its leads-before are looked up from: the new ends too
	rest = false; capped = false; iters = 0; calm = 0

func _own(near: Array) -> void:
	own = {}
	var pad := r + 0.002
	for sl in near:
		if CableRoute.inside(sl, a, pad) or CableRoute.inside(sl, b, pad): own[sl[0]] = true

func total_length() -> float:
	return seg * float(n - 1)

func _pin() -> void:
	for i in range(0, k + 1):
		pts[i] = a + da * (seg * float(i))
		pts[n - 1 - i] = b + db * (seg * float(i))
		if born and prv.size() == n: prv[i] = pts[i]; prv[n - 1 - i] = pts[n - 1 - i]

func _bounds() -> void:
	var m := AABB(pts[0], Vector3.ZERO)
	for p in pts: m = m.expand(p)
	bb = m

## One batch of work, run on a worker thread: the iterations, the drawn line and the tube's arrays. Reads only its own state and the
## snapshot in in_grid / in_segs (taken before the batch started), so the result does not depend on how the threads are scheduled.
func work(count: int) -> void:
	if birth_job:
		birth_job = false
		var rt := CableRoute.route(a, da0, b, db0, in_solids, r, slack, in_prior, lateral, in_grid, body)
		var near := CableRoute.cands_of(in_grid, a, r + 0.004)
		near.append_array(CableRoute.cands_of(in_grid, b, r + 0.004))
		birth(rt, near)
		polished = false
		line = drawn()
	elif not rest:
		step(count, in_grid, in_segs, in_sig)
		polished = false
		line = drawn()
	elif not polished:   # a later call, once the hand is still (Workbench.POLISH_STILL): the settled line is polished
		line = polish(drawn(), in_grid)
		polished = true
	arrays = tube_arrays(line, r, sides)

## `near`: the solids that may meet the rope; `segs`: [p, q, radius] of the leads laid before it, near it. Returns nothing; see `motion`.
func step(count: int, grid: Dictionary, segs: Array, sig := 0) -> void:
	var p0 := pts.duplicate()
	# per point, the few solids and segments of earlier leads that can reach it during these iterations; kept until the point has
	# moved 8 mm from where they were collected (or the earlier leads moved)
	var rr := r + MARGIN + 0.012
	if cl.size() != n or sig != sg_sig:
		cl.resize(n); sg.resize(n); cl_at.resize(n); touch.resize(n)
		for i in n: cl[i] = null
		sg_sig = sig
	for i in range(k, n - k):
		var p := pts[i]
		if cl[i] == null or p.distance_squared_to(cl_at[i]) >= 0.000064:
			cl_at[i] = p
			var cands := CableRoute.cands(grid, AABB(p, Vector3.ZERO).grow(rr))
			if i <= exz or i >= n - 1 - exz:   # near an end: the solid it plugs into is not an obstacle
				var kept: Array = []
				for sl in cands: if not own.has(sl[0]): kept.append(sl)
				cands = kept
			cl[i] = cands
		var q: Array = []   # the leads laid before this one, near this point (they may have moved since the last call)
		for s in segs:
			var m: Vector3 = s[3]
			if absf(p.x - m.x) < s[4] and absf(p.y - m.y) < s[4] and absf(p.z - m.z) < s[4]: q.append(s)
		sg[i] = q
	for _i in count:
		it_in_tick = _i
		_iter()
	motion = 0.0
	for i in n: motion = maxf(motion, pts[i].distance_to(p0[i]))
	iters += count
	if motion < REST_MOVE: calm += 1
	else: calm = 0; moves += 1
	if calm >= 2: rest = true
	elif iters >= MAX_ITERS: rest = true; capped = true
	_bounds()

var it_in_tick := 0

func _iter() -> void:
	var lo := k + 1; var hi := n - 2 - k
	pre = pts.duplicate()
	var g := Vector3(0, -(GRAV_HI if iters + it_in_tick < 24 else GRAV), 0)   # strong at first (a lead falls quickly), light later (little stretch left)
	for i in range(lo, hi + 1):   # Verlet: the last step, damped, and gravity
		var p := pts[i]
		pts[i] = p + (p - prv[i]) * DAMP + g
		prv[i] = p
	_pin()
	# the order: the solids, the other leads, then the rope's own length and bend (the last word: the rope keeps its shape; the air kept
	# from a solid, MARGIN, is what absorbs what the last constraints move back into it)
	_collide(lo, hi)
	_apart()
	for i in range(lo, hi + 1):   # static friction: a point that touched the mat or a solid stays where it was unless something pulls it harder
		if not touch[i]: continue
		var d := Vector3(pts[i].x - pre[i].x, 0, pts[i].z - pre[i].z)
		if d.length() < STICK: pts[i] = Vector3(pre[i].x, pts[i].y, pre[i].z); prv[i] = pts[i]
	for pass_i in 3:
		if pass_i % 2 == 0:
			for i in range(0, n - 1): _dist(i)
		else:
			for i in range(n - 2, -1, -1): _dist(i)
		_bend(lo, hi)
	for i in range(0, n - 1): _dist(i)
	_bend(lo, hi)
	var cap := MAX_STEP * clampf(1.0 - float(iters + it_in_tick - ANNEAL_FROM) / float(ANNEAL_LEN), 0.1, 1.0)   # the allowed step shrinks over time: two constraints that alternate end in a rest, not a cycle
	for i in range(lo, hi + 1):   # a point moves at most MAX_STEP in one iteration: it cannot jump through a thin plate or wall between two collision passes
		var dd := pts[i] - pre[i]
		var dl := dd.length()
		if dl > cap: pts[i] = pre[i] + dd * (cap / dl)
	_clamp_free(lo, hi)

## where a free point of this rope may be, from above: the mat, and what lies between it and a terminal that stands off it (the scope's
## jack at the bench's back edge): the lead runs from there to the mat
func mat_box() -> AABB:
	var x0 := minf(-MAT_X, minf(a.x, b.x) - 0.004); var x1 := maxf(MAT_X, maxf(a.x, b.x) + 0.004)
	var z0 := minf(MAT_Z0, minf(a.z, b.z) - 0.004); var z1 := maxf(MAT_Z1, maxf(a.z, b.z) + 0.004)
	return AABB(Vector3(x0, 0.0, z0), Vector3(x1 - x0, 1.0, z1 - z0))

## the floor and the mat's edge are not negotiable: the last thing done to a point
func _clamp_free(lo: int, hi: int) -> void:
	var fl := FLOOR + r + 0.0003
	var mb := mat_box()
	var bx0 := mb.position.x; var bx1 := mb.end.x; var bz0 := mb.position.z; var bz1 := mb.end.z
	for i in range(lo, hi + 1):
		var q := pts[i]
		if q.y < fl: q.y = fl
		if i > exz and i < n - 1 - exz:
			q.x = clampf(q.x, bx0, bx1); q.z = clampf(q.z, bz0, bz1)
		pts[i] = q

func _dist(i: int) -> void:
	var j := i + 1
	var d := pts[j] - pts[i]
	var l := d.length()
	if l < 1e-9: return
	var wi := 0.0 if i <= k else 1.0
	var wj := 0.0 if j >= n - 1 - k else 1.0
	var w := wi + wj
	if w == 0.0: return
	var c := d * ((l - seg) / l / w)
	pts[i] += c * wi
	pts[j] -= c * wj

## the bending limit: the two neighbours of a point stay at least 2 seg cos(th_max / 2) apart (a bend radius of min_r or more),
## and a little smoothing
func _bend(lo: int, hi: int) -> void:
	var dmin := 2.0 * seg * cos(th_max * 0.5)
	for i in range(k, n - k):   # the end of a stub is a corner too: its free neighbour is what moves
		var pa := pts[i - 1]; var pc := pts[i + 1]
		var d := pc - pa
		var l := d.length()
		if l < dmin and l > 1e-9:
			var push := d * ((dmin - l) / l)
			var fa := i - 1 > k
			var fc := i + 1 < n - 1 - k
			if fa and fc: pts[i - 1] = pa - push * 0.5; pts[i + 1] = pc + push * 0.5
			elif fa: pts[i - 1] = pa - push
			elif fc: pts[i + 1] = pc + push

## the floor, the mat's edge and the solids' faces (pushed out along the nearest face); friction where it touches
func _collide(lo: int, hi: int) -> void:
	_collide_pts(lo, hi, true)
	_collide_spans(lo, hi)
	_collide_pts(lo, hi, false)   # the span pushes moved points: the points are the last word (a point is never inside a solid at the end of an iteration)

func _collide_pts(lo: int, hi: int, first: bool) -> void:
	var rr := r + MARGIN
	var fl := FLOOR + r + 0.0003
	var mbx := mat_box()
	for i in range(lo, hi + 1):
		var p := pts[i]
		var q := p
		var free_end := i > exz and i < n - 1 - exz   # beyond the end zones: the mat edge counts
		if q.y < fl: q.y = fl
		if free_end:
			q.x = clampf(q.x, mbx.position.x, mbx.end.x); q.z = clampf(q.z, mbx.position.z, mbx.end.z)
		for sl in cl[i]: q = _push(sl, q, rr, pre[i])
		if first: touch[i] = 1 if q != p else 0
		if q != p:
			pts[i] = q
			prv[i] = q   # friction: a touching point stops
			if not first: touch[i] = 1

func _collide_spans(lo: int, hi: int) -> void:
	var rr := r + MARGIN
	# the drawn spans: the Catmull-Rom curve bulges off the chord, so it is collided at a quarter, a half and three quarters of
	# every span (the audit samples the curve, not the points); the push is shared between the span's two points
	for i in range(lo - 1, hi + 1):
		var l: Array = cl[i] if i >= lo else cl[i + 1]
		if l.is_empty(): continue
		var ia := maxi(i - 1, 0); var ib := mini(i + 2, n - 1)
		for tv in [0.5, 0.25, 0.75]:
			var t: float = tv
			var m := _cr(pts[ia], pts[i], pts[i + 1], pts[ib], t)
			var mr := _cr(pre[ia], pre[i], pre[i + 1], pre[ib], t)   # where it was
			var q2 := m
			for sl in l: q2 = _push(sl, q2, rr, mr)
			if q2 == m: continue
			var d := q2 - m
			var w0 := (1.0 - t) if i >= lo else 0.0
			var w1 := t if i + 1 <= hi else 0.0
			var ws := w0 * w0 + w1 * w1
			if ws < 1e-6: continue
			if w0 > 0.0: pts[i] += d * (w0 / ws)
			if w1 > 0.0: pts[i + 1] += d * (w1 / ws)

## `ref`: where the point was one iteration ago. A point that was outside the solid leaves it by the face it came through (a wall a
## few millimetres thick does not let the lead through, however far the iteration moved it); one that was inside leaves by the nearest face.
static func _push(sl: Array, p: Vector3, rr: float, ref: Vector3) -> Vector3:
	var wb: AABB = sl[0]
	if p.x < wb.position.x - rr or p.x > wb.end.x + rr or p.y < wb.position.y - rr or p.y > wb.end.y + rr or p.z < wb.position.z - rr or p.z > wb.end.z + rr: return p
	var inv: Transform3D = sl[2]
	var lp := inv * p
	var g: AABB = (sl[3] as AABB).grow(rr)
	if not g.has_point(lp): return p
	# rounded edges: the surface is the box's faces at rr with the edges and corners rounded (radius `re`, at most what the box's
	# thinnest side allows); outside the core box the point is pushed out radially, inside it by a face (below)
	var lb: AABB = sl[3]
	var re := minf(EDGE_R, rr + 0.5 * minf(lb.size.x, minf(lb.size.y, lb.size.z)))
	var sh := re - rr
	var lo_c := lb.position + Vector3.ONE * sh
	var hi_c := lb.end - Vector3.ONE * sh
	var cp := Vector3(clampf(lp.x, lo_c.x, hi_c.x), clampf(lp.y, lo_c.y, hi_c.y), clampf(lp.z, lo_c.z, hi_c.z))
	var dv := lp - cp
	var dn := dv.length()
	var lr := inv * ref
	if dn > 1e-7:
		if dn >= re: return p
		var rv := lr - Vector3(clampf(lr.x, lo_c.x, hi_c.x), clampf(lr.y, lo_c.y, hi_c.y), clampf(lr.z, lo_c.z, hi_c.z))
		var rn := rv.length()
		if rn >= re * 0.999 and rn > 1e-7: dv = rv; dn = rn   # it was outside last iteration: it leaves on the side it came from (a thin wall does not let it through)
		return inv.affine_inverse() * (cp + dv * (re / dn + 0.00001))
	var ax := 1; var sg := 1.0
	var out_x := maxf(g.position.x - lr.x, lr.x - g.end.x)
	var out_y := maxf(g.position.y - lr.y, lr.y - g.end.y)
	var out_z := maxf(g.position.z - lr.z, lr.z - g.end.z)
	if out_x > 0.0 or out_y > 0.0 or out_z > 0.0:   # it came from outside: back out by the face it was furthest in front of
		if out_y >= out_x and out_y >= out_z: ax = 1; sg = 1.0 if lr.y > g.end.y else -1.0
		elif out_x >= out_z: ax = 0; sg = 1.0 if lr.x > g.end.x else -1.0
		else: ax = 2; sg = 1.0 if lr.z > g.end.z else -1.0
	else:
		var best := lp.y - g.position.y; sg = -1.0
		var d := g.end.y - lp.y
		if d < best: best = d; ax = 1; sg = 1.0
		d = lp.x - g.position.x
		if d < best: best = d; ax = 0; sg = -1.0
		d = g.end.x - lp.x
		if d < best: best = d; ax = 0; sg = 1.0
		d = lp.z - g.position.z
		if d < best: best = d; ax = 2; sg = -1.0
		d = g.end.z - lp.z
		if d < best: best = d; ax = 2; sg = 1.0
	var face := (g.position if sg < 0.0 else g.end)
	if ax == 0: lp.x = face.x + sg * 0.0001
	elif ax == 1: lp.y = face.y + sg * 0.0001
	else: lp.z = face.z + sg * 0.0001
	return inv.affine_inverse() * lp

## keep a small gap from the leads laid before this one: every span of this rope (as it is drawn: two halves, to the curve's middle)
## against every span of theirs. Where two cross, the closest points are at the same height and the push is up: this lead lies over
## the other.
func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t; var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)

func _apart() -> void:
	for i in range(k, n - 1 - k):
		var q: Array = sg[i]
		if not (sg[i + 1] as Array).is_empty(): q = q + sg[i + 1]
		if q.is_empty(): continue
		var ia := maxi(i - 1, 0); var ib := mini(i + 2, n - 1)
		var sp: Array = []   # the span as drawn: five points of its curve
		for j in 5: sp.append(_cr(pts[ia], pts[i], pts[i + 1], pts[ib], float(j) * 0.25))
		for j in 4:
			var a0: Vector3 = sp[j]; var a1: Vector3 = sp[j + 1]
			var ul := (a1 - a0).normalized()
			for s in q:
				var cp := Geometry3D.get_closest_points_between_segments(a0, a1, s[0], s[1])
				var d: Vector3 = cp[0] - cp[1]
				var need: float = r + float(s[2]) + GAP
				var dl := d.length()
				if dl >= need: continue
				var dir := d / dl if dl > 1e-6 else Vector3.UP
				if absf(ul.dot((s[1] - s[0]).normalized())) < 0.75: dir = Vector3.UP   # crossing: this lead goes over the other
				var push := dir * ((need - dl) * 0.8 if dir != Vector3.UP else (need - minf(dl, need * 0.5) + 0.0003) * 0.8)
				var seglen := a0.distance_to(a1)
				var t := (float(j) + (clampf(cp[0].distance_to(a0) / seglen, 0.0, 1.0) if seglen > 1e-9 else 0.5)) * 0.25
				var t2 := t * t; var t3 := t2 * t
				var w := [0.5 * (-t + 2.0 * t2 - t3), 0.5 * (2.0 - 5.0 * t2 + 3.0 * t3), 0.5 * (t + 4.0 * t2 - 3.0 * t3), 0.5 * (-t2 + t3)]
				var idx := [ia, i, i + 1, ib]
				var ws := 0.0
				for m in 4:
					if idx[m] <= k or idx[m] >= n - 1 - k or (m == 0 and ia == i) or (m == 3 and ib == i + 1): w[m] = 0.0
					ws += w[m] * w[m]
				if ws < 1e-6: continue
				for m in 4:
					if w[m] != 0.0: pts[idx[m]] += push * (w[m] / ws)
				# the span moved: its drawn points follow
				for jj in range(j + 1, 5): sp[jj] = _cr(pts[ia], pts[i], pts[i + 1], pts[ib], float(jj) * 0.25)
				a1 = sp[j + 1]

## 0.7 (W1, W2): the last word on the DRAWN line of a rope at rest, which is what the audit and the eye see (the solver collides the rope's
## points and the Catmull-Rom curve at three places per span; the curve still cuts a rim corner now and then and bends tighter than
## the points do where the rope was pushed round it). Samples that sit inside a solid's margin are pushed out of it (the same rounded
## collider), samples where the line bends tighter than POLISH_R are moved towards the middle of their neighbours, a few rounds, only
## round the places that need it, so an untroubled lead costs one pass. The 12 mm at each end, the stub, stay as they are.
const POLISH_R := 0.012
const POLISH_ROUNDS := 12
func polish(l_in: PackedVector3Array, grid: Dictionary) -> PackedVector3Array:
	var m := l_in.size()
	if m < 8 or grid.is_empty(): return l_in
	var l := l_in.duplicate()
	var bbx := AABB(l[0], Vector3.ZERO)
	for q in l: bbx = bbx.expand(q)
	var near := CableRoute.cands(grid, bbx.grow(r + MARGIN + 0.004))
	var arc := PackedFloat32Array(); arc.resize(m)
	for i in range(1, m): arc[i] = arc[i - 1] + l[i].distance_to(l[i - 1])
	var total := arc[m - 1]
	var rr := r + MARGIN
	var plug: Dictionary = {}   # the solids the two ends plug into: not obstacles near the ends
	for sl in near:
		if CableRoute.inside(sl, l[0], r + 0.002) or CableRoute.inside(sl, l[m - 1], r + 0.002): plug[sl[0]] = true
	var lo := 0
	while lo < m and arc[lo] < 0.012: lo += 1
	var hi := m - 1
	while hi > 0 and total - arc[hi] < 0.012: hi -= 1
	if hi - lo < 3: return l_in
	var fl := FLOOR + r + 0.0003
	var mbx := mat_box()
	var pr := maxf(POLISH_R, minf(min_r * 0.7, 0.032))   # the radius it is rounded to: the lead's own (the probe cable 31 mm, a meter lead 14 mm)
	var bad := PackedByteArray(); bad.resize(m)
	var ref := l.duplicate()
	var cs: Array = []   # per sample: the solids that can reach it (a sample moves a few millimetres at most)
	var any_near := false
	for i in range(m):
		var c: Array = []
		if i >= lo and i <= hi:
			var pb := AABB(l[i], Vector3.ZERO).grow(rr + 0.012)
			for sl in near:
				if not (sl[0] as AABB).intersects(pb): continue
				if plug.has(sl[0]) and (arc[i] < 0.016 or total - arc[i] < 0.016): continue
				c.append(sl)
		cs.append(c)
		if not c.is_empty(): any_near = true
	for round_i in POLISH_ROUNDS:
		var any := false
		for i in range(m): bad[i] = 0
		for i in range(lo, hi + 1):   # who needs attention
			var q := l[i]
			var worse := false
			if q.y < fl - 0.0001: worse = true
			if not worse:
				for sl in cs[i]:
					if _push(sl, q, rr - 0.0004, ref[i]) != q: worse = true; break
			if not worse and i > lo and i < hi:
				var a := l[i - 1]; var c2 := l[i + 1]
				var cr := (q - a).cross(c2 - q).length()
				if cr > 1e-12 and (a.distance_to(q) * q.distance_to(c2) * c2.distance_to(a)) / (2.0 * cr) < pr: worse = true
			if worse: bad[i] = 1; any = true
		if not any: break
		var nxt := l.duplicate()
		for i in range(lo, hi + 1):
			var near_bad := false
			for j in range(maxi(lo, i - 2), mini(hi, i + 2) + 1): if bad[j] != 0: near_bad = true; break
			if not near_bad: continue
			var q := l[i]
			if i > lo and i < hi:   # round off a tight bend: towards the middle of the neighbours
				var a := l[i - 1]; var c2 := l[i + 1]
				var cr := (q - a).cross(c2 - q).length()
				if cr > 1e-12 and (a.distance_to(q) * q.distance_to(c2) * c2.distance_to(a)) / (2.0 * cr) < pr: q = q.lerp((a + c2) * 0.5, 0.5)
				else: q = q.lerp((a + c2) * 0.5, 0.15)
			if q.y < fl: q.y = fl
			if i > lo and i < hi:
				q.x = clampf(q.x, mbx.position.x, mbx.end.x); q.z = clampf(q.z, mbx.position.z, mbx.end.z)
			for sl in cs[i]: q = _push(sl, q, rr, l[i])
			nxt[i] = q
		ref = l
		l = nxt
	_fair_mat_runs(l, lo, hi, fl, cs, rr)
	return l

## a lead that lies on the mat is drawn fair: each run on the mat is smoothed in the plane (ends of the run kept), so the slack is one
## arc and not a wobble round whatever the rope settled against; a run where a sample would go into a solid or within a gap of
## another lead stays as it was.
func _fair_mat_runs(l: PackedVector3Array, lo: int, hi: int, fl: float, cs: Array, rr: float) -> void:
	var m := l.size()
	var i := lo
	while i <= hi:
		if l[i].y > fl + 0.0008: i += 1; continue
		var j := i
		while j + 1 <= hi and l[j + 1].y <= fl + 0.0008: j += 1
		if j - i >= 6:
			var orig := l.slice(i, j + 1)
			for _it in 60:
				for q in range(i + 1, j):
					var tw := clampf(float(mini(q - i, j - q)) / 8.0, 0.0, 1.0) * 0.5   # eases in from the ends of the run: no corner where it meets the rest of the lead
					var mid := (l[q - 1] + l[q + 1]) * 0.5
					l[q].x = lerpf(l[q].x, mid.x, tw); l[q].z = lerpf(l[q].z, mid.z, tw)
			var fine := true
			for q in range(i + 1, j):
				var p := l[q]
				for sl in cs[q]:
					if _push(sl, p, rr - 0.0004, orig[q - i]) != p: fine = false; break
				if not fine: break
				for sg in in_segs:
					var cp := Geometry3D.get_closest_points_between_segments(p, p + Vector3(0.0001, 0, 0), sg[0], sg[1])
					if (cp[0] - cp[1]).length() < r + float(sg[2]) + GAP: fine = false; break
				if not fine: break
			if not fine:
				for q in range(i + 1, j): l[q] = orig[q - i]
		i = j + 1

## the rope as the line that is drawn: a Catmull-Rom curve through its points, a point about every 4 mm
func drawn() -> PackedVector3Array:
	var out := PackedVector3Array()
	var sub := maxi(2, int(ceil(seg / 0.004)))   # a point about every 4 mm, so a bend is drawn as the curve it is
	for i in range(0, n - 1):
		var p0 := pts[maxi(i - 1, 0)]; var p1 := pts[i]; var p2 := pts[i + 1]; var p3 := pts[mini(i + 2, n - 1)]
		for s in sub:
			var t := float(s) / float(sub)
			var t2 := t * t; var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
	out.append(pts[n - 1])
	var fl := FLOOR + r
	for i in out.size(): if out[i].y < fl and i > 0 and i < out.size() - 1: out[i].y = fl   # the curve overshoots between two points on the mat
	return out

## a tube along `line` (a rope's drawn line) as packed arrays: much cheaper than SurfaceTool, since a lead is redrawn while it settles.
## The centre line is kept in the mesh's meta for the wire check (tests/look2_wires_flow.gd).
static func tube_arrays(line: PackedVector3Array, radius: float, sides := 8) -> Array:
	var m := line.size()
	if m < 2: return []
	var ring := sides + 1
	var verts := PackedVector3Array(); verts.resize(m * ring + 2)
	var norms := PackedVector3Array(); norms.resize(m * ring + 2)
	var uvs := PackedVector2Array(); uvs.resize(m * ring + 2)
	var idx := PackedInt32Array()
	var cs := PackedFloat32Array(); var sn := PackedFloat32Array()
	for s in ring: cs.append(cos(TAU * float(s) / float(sides))); sn.append(sin(TAU * float(s) / float(sides)))
	var t0 := (line[1] - line[0]).normalized()
	var nrm := t0.cross(Vector3.UP)
	if nrm.length() < 0.1: nrm = t0.cross(Vector3.RIGHT)
	nrm = nrm.normalized()
	var dist := 0.0
	for i in m:
		var tg: Vector3
		if i == 0: tg = (line[1] - line[0]).normalized()
		elif i == m - 1: tg = (line[i] - line[i - 1]).normalized()
		else: tg = ((line[i] - line[i - 1]).normalized() + (line[i + 1] - line[i]).normalized()).normalized()
		nrm = (nrm - tg * nrm.dot(tg)).normalized()
		var bin := tg.cross(nrm)
		if i > 0: dist += line[i].distance_to(line[i - 1])
		var base := i * ring
		for s in ring:
			var dir := nrm * cs[s] + bin * sn[s]
			verts[base + s] = line[i] + dir * radius; norms[base + s] = dir; uvs[base + s] = Vector2(float(s) / float(sides), dist / (TAU * radius))
	for i in m - 1:
		for s in sides:
			var q0 := i * ring + s; var q1 := q0 + 1; var q2 := q0 + ring + 1; var q3 := q0 + ring
			idx.append_array(PackedInt32Array([q0, q2, q1, q0, q3, q2]))
	# end caps
	var c0 := m * ring; var c1 := c0 + 1
	verts[c0] = line[0]; norms[c0] = (line[0] - line[1]).normalized(); uvs[c0] = Vector2(0.5, 0.5)
	verts[c1] = line[m - 1]; norms[c1] = (line[m - 1] - line[m - 2]).normalized(); uvs[c1] = Vector2(0.5, 0.5)
	for s in sides:
		idx.append_array(PackedInt32Array([c0, s + 1, s]))
		idx.append_array(PackedInt32Array([c1, (m - 1) * ring + s, (m - 1) * ring + s + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_TEX_UV] = uvs; arr[Mesh.ARRAY_INDEX] = idx
	return arr

static func tube(line: PackedVector3Array, radius: float, sides := 8) -> ArrayMesh:
	var am := ArrayMesh.new()
	var arr := tube_arrays(line, radius, sides)
	if arr.is_empty(): return am
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.set_meta("path", line); am.set_meta("radius", radius)
	return am
