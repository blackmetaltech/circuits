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
const LEN_SLACK := 1.0      ## the first guess is a tight path: the rope is a little longer, so that it can lie over a rim with the margin kept
const MAX_STEP := 0.0025     ## the most a point moves in one iteration (m): less than the thinnest inflated wall, so no iteration carries a point through
const ANNEAL_FROM := 48
const ANNEAL_LEN := 96
const ANNEAL_FLOOR := 0.03   # the step cap ends at this share of MAX_STEP: a rope that still trembles at 144 iterations is calmed by it
const MAT_SMOOTH := 0.4
const N_MIN := 6
const N_MAX := 40
const IN_SLACK := 1.08       ## a guided lead's inside span is its first guess and this much
const SEG_IN := 0.010        ## its points are closer (a short span with a bend)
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
var seg := SEG               ## the nominal rest length of a segment (a guided rope has its own per span, see segl)
var ka := 1                  ## stub segments at the first end (their points are pinned)
var kb := 1                  ## ... and at the last end
var exa := 2                 ## points at each end that may sit in the solid the end plugs into
var exb := 2
var segl := PackedFloat32Array()   ## rest length of every segment (n - 1)
var cum := PackedFloat32Array()    ## arc length at every point at rest
var total := 0.0
## 0.7 (W1): a lead that crosses the case's rim has a GUIDE: the one point `gi` that is held on the rim's top edge (it may slide along the edge
## between g_lo and g_hi). The two spans on either side of it are solved against what is on their own side only (in_grid_out for the points
## before the guide, in_grid_in after it), so no point can tunnel the wall: the wall is not an obstacle for either span, the case's outer
## block (outside) and the slabs outside the opening (inside) are.
var arc := false             ## a short lead (a probe's ground lead, 20 to 40 mm) is the router's one circular arc, kept as it is: a rope this short only zigzags
var arc_job := false         ## the arc is made again (an end moved)
var gi := -1
var pub_pol := false         ## the last published line was the polished one
var pubs := 0                ## how often the main thread published this rope
var ver := 0                 ## counts the changes of what a batch reads (the ends, the guide's window); a batch that took an older one is dropped
var in_ver := 0
var a_out := true            ## the first end is the one outside the case
var segb := PackedFloat32Array()   ## the rest lengths as born (a moved probe stretches them within 0.5 to 1.8 times these)
var g_p0 := Vector3.ZERO     ## the edge's start, on the wall's top centre line
var g_u := Vector3.RIGHT
var g_lo := 0.0
var g_hi := 0.0
var g_wall := -1
var g_top := 0.0
var g_n := Vector3.ZERO      ## the wall's outward direction
var g_s0 := 0.0              ## where the guide is first put (the ideal)
var g_line := -1             ## index of the guide in the drawn line
var lip_a := -1              ## the samples lip_a to lip_b of the drawn line are the lip's arc and its straight pieces (polish leaves them alone)
var lip_b := -1
var in_grid_out: Dictionary = {}
var in_grid_in: Dictionary = {}
var hist: Array = []         ## the points after each of the last calls (a rope that only trembles is at rest)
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

## 0.7 (W2, 12-01): the rest curve by construction (LeadCurve). On by default; CB_LEAD_CURVE=0 keeps the solver's own rest (the old path, for
## comparison). A lead is born ON its curve; when an end moves or a lead laid before it changes, its curve is built again and the rope's
## points go to their places on it (arc length) with a critically damped spring, the solids still pushing them out, and are put exactly on
## it once within SNAP of it (or after MOTION_CAP calls at the latest). At rest the drawn line IS the curve.
static var CURVE := OS.get_environment("CB_LEAD_CURVE") != "0"
const SPRING_W := 22.0       ## the spring's angular frequency (1/s): critically damped, about 0.3 s to settle
const SNAP := 0.0004         ## points within this of their places (and slow) are put on the curve
const MOTION_CAP := 45       ## calls (frames) after which the rope is put on its curve whatever is left (0.75 s)
var tgt_line := PackedVector3Array()   ## the rest curve (LeadCurve.build), what the leads laid after this one keep off
var tgt_pts := PackedVector3Array()    ## the rope's points' places on it
var tgt_changed := false     ## the curve changed: the leads laid after it are asked again (Workbench._rope_publish)
var tgt_prior: Array = []   ## CableRoute.prior_of(tgt_line), built with it on the worker
var curve_ok := true         ## the last curve was clean (no hit, every shape rule kept)
var curve_why := ""
var vel := PackedVector3Array()
var motion_calls := 0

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
	var rl := _plen(route)
	var len := maxf(rl * LEN_SLACK, chord * slack)
	if reach and chord > 0.08:   # a long lead is long enough to drop to the mat, run along it and come up again
		var hd := Vector2(b.x - a.x, b.z - a.z).length()
		len = maxf(len, ((a.y - FLOOR) + hd + (b.y - FLOOR)) * 1.04)
	if key.begins_with("gnd"): len = minf(len, maxf(chord * GND_SLACK, 0.02))   # a probe's ground lead hangs between its collar and its clip, it does not coil on the board
	n = clampi(int(round(len / _seg_for(len))) + 1, N_MIN, N_MAX)   # a short lead has finer points: its bends are near its own length
	seg = len / float(n - 1)
	gi = -1
	segl.resize(n - 1); segl.fill(seg)
	segb = segl.duplicate()
	pts.resize(n); prv.resize(n)
	_resample(route, rl, 0, n - 1)
	pts[0] = a; pts[n - 1] = b
	_finish_birth(near)

## A guided lead: `r1` runs from the first end to the guide, `r2` from the guide to the last end. The span on the outside of the wall is as long
## as its first guess needs (or a drop to the mat and back); the span inside is its first guess and 8 % (a gentle arc, not a long S).
func birth_guided(r1: PackedVector3Array, r2: PackedVector3Array, near: Array) -> void:
	var g := guide_at(g_s0)
	var l1 := _plen(r1); var l2 := _plen(r2)
	var len1 := _span_len(l1, a, g, a_out)
	var len2 := _span_len(l2, g, b, not a_out)
	var n2 := clampi(int(round(len2 / (SEG if not a_out else SEG_IN))) + 1, DENSE_N + 3, N_MAX - DENSE_N - 2)
	var n1 := clampi(int(round(len1 / (SEG if a_out else SEG_IN))) + 1, DENSE_N + 3, N_MAX - n2 + 1)
	n = n1 + n2 - 1
	gi = n1 - 1
	# the points are close together round the guide (DENSE apart, DENSE_N segments on each side) and may bend there as tight as the lip
	# is round (LIP_R, see _bend): a bend of 8 mm radius over a wall 4 mm thick needs points that sample it. The rest of each span is even.
	var d1 := minf(DENSE, len1 / float(DENSE_N + 3)); var d2 := minf(DENSE, len2 / float(DENSE_N + 3))
	var s1 := (len1 - float(DENSE_N) * d1) / float(n1 - 1 - DENSE_N); var s2 := (len2 - float(DENSE_N) * d2) / float(n2 - 1 - DENSE_N)
	seg = s1
	segl.resize(n - 1)
	for i in n - 1:
		if i < gi: segl[i] = d1 if i >= gi - DENSE_N else s1
		else: segl[i] = d2 if i < gi + DENSE_N else s2
	segb = segl.duplicate()
	pts.resize(n); prv.resize(n)
	_resample(r1, l1, 0, gi)
	_resample(r2, l2, gi, n - 1)
	pts[0] = a; pts[gi] = g; pts[n - 1] = b
	_finish_birth(near)

## the rest length of a span of a guided lead: outside, the first guess or a drop to the mat and back; inside, the first guess and IN_SLACK
func _span_len(route_len: float, p: Vector3, q: Vector3, outside: bool) -> float:
	var chord := p.distance_to(q)
	if not outside: return maxf(route_len * IN_SLACK, chord * 1.02)
	var l := maxf(route_len * LEN_SLACK, chord * slack)
	if reach and chord > 0.08:
		var hd := Vector2(q.x - p.x, q.z - p.z).length()
		l = maxf(l, ((p.y - FLOOR) + hd + (q.y - FLOOR)) * 1.04)
	return l

## point spacing for a rope of this length: 16 mm from 25 cm up, finer below it (6 mm at 6 cm and under)
func _seg_for(len_: float) -> float:
	return clampf(SEG * len_ / 0.25, SEG_SHORT, SEG)
const SEG_SHORT := 0.006
const DENSE := 0.004         ## spacing of the points round a guide
const DENSE_N := 3          ## how many segments of each span are that close
const LIP_R := 0.013        ## the bend radius the rope may have over the lip (the flow wants 8 mm and no 60 degrees in 10 mm: 10 mm and more)
const GND_SLACK := 1.25

func _plen(route: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, route.size()): l += route[i].distance_to(route[i - 1])
	return l

## the route's points, evenly by arc length, as pts[i0 .. i1]
func _resample(route: PackedVector3Array, rl: float, i0: int, i1: int) -> void:
	var cm := PackedFloat32Array(); cm.resize(route.size())
	for i in range(1, route.size()): cm[i] = cm[i - 1] + route[i].distance_to(route[i - 1])
	var j := 0
	var cnt := i1 - i0
	for i in range(0, cnt + 1):
		var s := rl * float(i) / float(cnt)
		while j < route.size() - 2 and cm[j + 1] < s: j += 1
		var l := cm[j + 1] - cm[j]
		pts[i0 + i] = route[j].lerp(route[j + 1], clampf((s - cm[j]) / l if l > 1e-9 else 0.0, 0.0, 1.0))

func _finish_birth(near: Array) -> void:
	_lengths()
	_stubs()
	_pin()
	prv = pts.duplicate()
	_own(near)
	born = true; rest = false; capped = false; iters = 0; calm = 0; hist = []
	_bounds()

## prefix sums of the rest lengths
func _lengths() -> void:
	cum.resize(n); cum[0] = 0.0
	for i in range(1, n): cum[i] = cum[i - 1] + segl[i - 1]
	total = cum[n - 1]

## how many segments of each end are the straight stub, and how many points may sit in what the end plugs into
func _stubs() -> void:
	var span_a := a.distance_to(pts[gi] if gi >= 0 else b)
	var span_b := b.distance_to(pts[gi] if gi >= 0 else a)
	var cap_a := maxi(1, ((gi if gi >= 0 else n - 1)) / 3)
	var cap_b := maxi(1, ((n - 1 - gi) if gi >= 0 else n - 1) / 3)
	ka = clampi(int(round(minf(STUB, 0.3 * span_a) / segl[0])), 1, cap_a)
	kb = clampi(int(round(minf(STUB, 0.3 * span_b) / segl[n - 2])), 1, cap_b)
	exa = int(ceil(END_ZONE / segl[0])); exb = int(ceil(END_ZONE / segl[n - 2]))

## where the guide is for the position s along the rim edge: on the edge, a wire's radius and the margin above the wall's top
func guide_at(s: float) -> Vector3:
	return g_p0 + g_u * s + Vector3.UP * (r + MARGIN + 0.0002)

## The terminals moved a little (a probe dragged): the rope keeps its shape and follows; its length follows the chord.
func retarget(a_: Vector3, da_: Vector3, b_: Vector3, db_: Vector3, near: Array) -> void:
	if CURVE:   # the curve is built again for the new ends; the points follow it (_curve_work)
		set_ends(a_, da_, b_, db_)
		ver += 1
		rest = false; polished = false; capped = false; iters = 0; calm = 0
		bb = bb.expand(a).expand(b)
		return
	if arc:   # the arc is made again from the new ends (the old line stays on show until it is)
		set_ends(a_, da_, b_, db_)
		ver += 1
		_own(near)
		arc_job = true; rest = false; polished = false; capped = false; iters = 0; calm = 0
		bb = bb.expand(a).expand(b)
		return
	var ca0 := a.distance_to(pts[gi]) if gi >= 0 else a.distance_to(b)
	var cb0 := b.distance_to(pts[gi]) if gi >= 0 else ca0
	set_ends(a_, da_, b_, db_)
	ver += 1
	if gi >= 0:
		var ca := a.distance_to(pts[gi]); var cb := b.distance_to(pts[gi])
		for i in n - 1:
			if i >= gi - DENSE_N and i < gi + DENSE_N: continue   # the lip keeps its own spacing, the rest of the span follows the chord
			var rt := (ca / maxf(ca0, 1e-4)) if i < gi else (cb / maxf(cb0, 1e-4))
			segl[i] = clampf(segl[i] * rt, 0.5 * segb[i], 1.8 * segb[i])
	else:
		var chord := a.distance_to(b)
		var ns := clampf(seg * (chord / maxf(ca0, 1e-4)) if absf(chord - ca0) > 0.0 else seg, 0.5 * seg, 1.8 * seg)
		seg = ns; segl.fill(ns)
	_lengths()
	_stubs()
	_own(near)
	_pin()
	bb = bb.expand(a).expand(b)   # where its leads-before are looked up from: the new ends too
	rest = false; capped = false; iters = 0; calm = 0; hist = []

func _own(near: Array) -> void:
	own = {}
	var pad := r + 0.002
	for sl in near:
		if CableRoute.inside(sl, a, pad) or CableRoute.inside(sl, b, pad): own[sl[0]] = true

func total_length() -> float:
	return total

func _pin() -> void:
	for i in range(0, ka + 1):
		pts[i] = a + da * cum[i]
		if born and prv.size() == n: prv[i] = pts[i]
	for i in range(0, kb + 1):
		var j := n - 1 - i
		pts[j] = b + db * (total - cum[j])
		if born and prv.size() == n: prv[j] = pts[j]

## a point that the constraints may move: not a stub point and not the guide
func _mv(i: int) -> bool:
	return i > ka and i < n - 1 - kb and i != gi

## the guide is held on the rim's edge: slides along it between g_lo and g_hi
func _guide_clamp() -> void:
	if gi < 0: return
	var s := clampf((pts[gi] - g_p0).dot(g_u), g_lo, g_hi)
	pts[gi] = guide_at(s)

func _bounds() -> void:
	var m := AABB(pts[0], Vector3.ZERO)
	for p in pts: m = m.expand(p)
	bb = m

## One batch of work, run on a worker thread: the iterations, the drawn line and the tube's arrays. Reads only its own state and the
## snapshot in in_grid / in_segs (taken before the batch started), so the result does not depend on how the threads are scheduled.
func work(count: int) -> void:
	if CURVE:
		_curve_work(count)
		arrays = tube_arrays(line, r, sides)
		return
	if birth_job or arc_job:
		var was_arc := arc_job
		birth_job = false; arc_job = false
		if body != Vector3.INF and a.distance_to(b) < CableRoute.SHORT_LEAD and _try_arc():
			rest = true; polished = true
			arrays = tube_arrays(line, r, sides)
			return
		if was_arc: arc = false   # no arc is clear: the rope is born from the first guess like any other
		if g_wall >= 0 and (in_grid_out.is_empty() or in_grid_in.is_empty()): g_wall = -1   # the case is gone: a lead like any other
		if g_wall >= 0:
			var g := guide_at(g_s0)
			# the first guess meets the guide from the side its span is on, a little above the horizontal: a steeper stub made the router's
			# half turn (a loop of 13 mm radius) at the lip, which the rope then kept
			var to_out := (g_n * 0.9 + Vector3.UP * 0.3).normalized()
			var to_in := (-g_n * 0.9 + Vector3.UP * 0.3).normalized()
			var gr1 := in_grid_out if a_out else in_grid_in; var gr2 := in_grid_in if a_out else in_grid_out
			var r1 := CableRoute.route(a, da0, g, to_out if a_out else to_in, [], r, slack if a_out else 1.0, in_prior, lateral if a_out else 0.0, gr1, body if a_out else Vector3.INF)
			var r2 := CableRoute.route(g, to_in if a_out else to_out, b, db0, [], r, 1.0 if a_out else slack, in_prior, 0.0 if a_out else lateral, gr2, Vector3.INF if a_out else body)
			var near := CableRoute.cands_of(gr1, a, r + 0.004)
			near.append_array(CableRoute.cands_of(gr2, b, r + 0.004))
			birth_guided(r1, r2, near)
		else:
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

## ------------------------------------------------------------------------------------------------ the rest curve (CURVE)

func _stiff() -> float:
	if key.begins_with("probe"): return 1.5
	if key == "lead_parked": return 1.3
	return 1.0

func _curve_target() -> void:
	# a probe's ground lead hangs from a collar that turns: it leaves it downwards and takes the heading its route needs (the collar's
	# own lean pointed it into the part under test on R-1)
	var res := LeadCurve.build(a, da0, b, db0, r, in_grid, in_prior, _stiff(), key, key.begins_with("gnd"))
	var nl: PackedVector3Array = res.line
	tgt_changed = tgt_changed or nl != tgt_line
	tgt_line = nl
	if tgt_changed: tgt_prior = CableRoute.prior_of(tgt_line, r)   # (here, on the worker: it was 0.2 to 1 ms of main-thread work per changed curve)
	curve_ok = bool(res.ok); curve_why = str(res.why)

func _curve_work(count: int) -> void:
	if birth_job or arc_job:
		birth_job = false; arc_job = false
		gi = -1; g_line = -1; lip_a = -1; lip_b = -1; arc = false
		_curve_target()
		var L := LeadCurve.length(tgt_line)
		n = clampi(int(round(L / SEG)) + 1, N_MIN, N_MAX)
		seg = L / float(n - 1)
		segl.resize(n - 1); segl.fill(seg); segb = segl.duplicate()
		_lengths(); ka = 1; kb = 1
		tgt_pts = LeadCurve.points(tgt_line, n)
		pts = tgt_pts.duplicate(); prv = pts.duplicate()
		vel.resize(n); vel.fill(Vector3.ZERO)
		line = tgt_line
		born = true; rest = true; polished = true; capped = false; iters = 0; calm = 0; hist = []; motion = 0.0; motion_calls = 0
		tgt_changed = true; moves += 1
		_bounds()
		return
	if rest:
		polished = true
		return
	if iters == 0:   # a new episode: an end moved, or a lead laid before this one changed
		_curve_target()
		tgt_pts = LeadCurve.points(tgt_line, n)
		if vel.size() != n: vel.resize(n); vel.fill(Vector3.ZERO)
		motion_calls = 0
		var L2 := LeadCurve.length(tgt_line)
		seg = L2 / float(n - 1); segl.fill(seg); _lengths()
	var p0 := pts.duplicate()
	var dt := 1.0 / 240.0
	for _s in 4:
		for i in range(1, n - 1):
			var acc := (tgt_pts[i] - pts[i]) * (SPRING_W * SPRING_W) - vel[i] * (2.0 * SPRING_W)
			vel[i] += acc * dt
			pts[i] += vel[i] * dt
	pts[0] = tgt_pts[0]; pts[n - 1] = tgt_pts[n - 1]
	# the solids still push the moving points out (the mat is the floor)
	var rr := r + MARGIN
	var fl := FLOOR + r + 0.0003
	if not in_grid.is_empty():
		for i in range(2, n - 2):   # (the points next to the ends sit in what the ends plug into)
			var q := pts[i]
			if q.y < fl: q.y = fl
			for sl in CableRoute.cands(in_grid, AABB(q, Vector3.ZERO).grow(rr)):
				q = _push(sl, q, rr, p0[i])
			pts[i] = q
	motion = 0.0; var err := 0.0; var vmax := 0.0
	for i in n:
		motion = maxf(motion, pts[i].distance_to(p0[i]))
		err = maxf(err, pts[i].distance_to(tgt_pts[i]))
		vmax = maxf(vmax, vel[i].length())
	iters += count; motion_calls += 1
	if motion > REST_MOVE: moves += 1
	if (err < SNAP and vmax < 0.02) or motion_calls >= MOTION_CAP:
		pts = tgt_pts.duplicate(); prv = pts.duplicate(); vel.fill(Vector3.ZERO)
		line = tgt_line
		rest = true; polished = true; capped = false
	else:
		line = drawn()
	_bounds()

## A short lead is the router's circular arc (CableRoute.short_lead); the rope's points are only its bookkeeping (6 to 40 of them).
func _try_arc() -> bool:
	var al := CableRoute.short_lead(a, b, body, in_grid, r)
	if al.size() < 3: return false
	var pl := _plen(al)
	n = clampi(int(round(pl / SEG)) + 1, N_MIN, N_MAX)
	seg = pl / float(n - 1)
	gi = -1; g_wall = -1
	segl.resize(n - 1); segl.fill(seg); segb = segl.duplicate()
	pts.resize(n); prv.resize(n)
	_resample(al, pl, 0, n - 1)
	prv = pts.duplicate()
	_lengths(); ka = 1; kb = 1
	line = al
	arc = true; born = true; iters = 0; calm = 0; hist = []; motion = 0.0; capped = false
	_bounds()
	return true

## the colliders of point i: the rope's own side of the rim
func _grid_of(i: int) -> Dictionary:
	if gi < 0 or in_grid_out.is_empty() or in_grid_in.is_empty(): return in_grid   # (no rim any more: the case it was guided on is gone)
	return in_grid_out if (i < gi) == a_out else in_grid_in

## `near`: the solids that may meet the rope; `segs`: [p, q, radius] of the leads laid before it, near it. Returns nothing; see `motion`.
func step(count: int, grid: Dictionary, segs: Array, sig := 0) -> void:
	var p0 := pts.duplicate()
	# per point, the few solids and segments of earlier leads that can reach it during these iterations; kept until the point has
	# moved 8 mm from where they were collected (or the earlier leads moved)
	var rr := r + MARGIN + look_ahead(count)   # the colliders a point can meet in this call (it moves at most MAX_STEP an iteration)
	if cl.size() != n or sig != sg_sig:
		cl.resize(n); sg.resize(n); cl_at.resize(n); touch.resize(n)
		for i in n: cl[i] = null
		sg_sig = sig
	for i in range(ka, n - kb):
		var p := pts[i]
		if cl[i] == null or p.distance_squared_to(cl_at[i]) >= 0.000064:
			cl_at[i] = p
			var cands := CableRoute.cands(_grid_of(i), AABB(p, Vector3.ZERO).grow(rr))
			if i <= exa or i >= n - 1 - exb:   # near an end: the solid it plugs into is not an obstacle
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
	var scale := float(count) / 6.0   # the rest tests are per iteration: a call of 12 iterations may move twice as far as one of 6
	if motion < REST_MOVE * scale: calm += 1
	else: calm = 0; moves += 1
	if calm >= 2: rest = true
	else:
		# a rope that only trembles (two constraints that trade a fraction of a millimetre) is at rest too: the last HIST calls
		# stay within TREMOR of each other, so it is put at their mean and frozen
		var hn := maxi(2, int(round(float(HIST * 6) / float(count))))   # the last 36 iterations, whatever the calls' size
		hist.append(pts.duplicate())
		while hist.size() > hn: hist.pop_front()
		if hist.size() == hn and _trembles(): rest = true
		elif iters >= MAX_ITERS: rest = true; capped = true
	if rest and calm < 2 and not capped: _snap_to_mean()
	_bounds()

## how far a point may get in a call, as far as the candidate lists look ahead (a call of 6 iterations: 12 mm)
static func look_ahead(count: int) -> float: return MAX_STEP * float(count) * 0.8
const HIST := 6
const TREMOR := 0.0003
func _trembles() -> bool:
	for i in n:
		var lo_: Vector3 = hist[0][i]; var hi_: Vector3 = hist[0][i]
		for h in hist:
			var q: Vector3 = h[i]
			lo_ = Vector3(minf(lo_.x, q.x), minf(lo_.y, q.y), minf(lo_.z, q.z))
			hi_ = Vector3(maxf(hi_.x, q.x), maxf(hi_.y, q.y), maxf(hi_.z, q.z))
		if (hi_ - lo_).length() >= TREMOR: return false
	return true

func _snap_to_mean() -> void:
	for i in n:
		if i <= ka or i >= n - 1 - kb or i == gi: continue
		var m := Vector3.ZERO
		for h in hist: m += (h[i] as Vector3)
		pts[i] = m / float(hist.size()); prv[i] = pts[i]

var it_in_tick := 0

func _iter() -> void:
	var lo := ka + 1; var hi := n - 2 - kb
	pre = pts.duplicate()
	var g := Vector3(0, -(GRAV_HI if iters + it_in_tick < 24 else GRAV), 0)   # strong at first (a lead falls quickly), light later (little stretch left)
	for i in range(lo, hi + 1):   # Verlet: the last step, damped, and gravity
		if i == gi: continue
		var p := pts[i]
		pts[i] = p + (p - prv[i]) * DAMP + g
		prv[i] = p
	_pin()
	_guide_clamp()
	# the order: the solids, the other leads, then the rope's own length and bend (the last word: the rope keeps its shape; the air kept
	# from a solid, MARGIN, is what absorbs what the last constraints move back into it)
	_collide(lo, hi)
	_apart()
	for i in range(lo, hi + 1):   # static friction: a point that touched the mat or a solid stays where it was unless something pulls it harder
		if not touch[i] or i == gi: continue
		var d := Vector3(pts[i].x - pre[i].x, 0, pts[i].z - pre[i].z)
		if d.length() < STICK: pts[i] = Vector3(pre[i].x, pts[i].y, pre[i].z); prv[i] = pts[i]
	for pass_i in 3:
		if pass_i % 2 == 0:
			for i in range(0, n - 1): _dist(i)
		else:
			for i in range(n - 2, -1, -1): _dist(i)
		_guide_clamp()
		_bend(lo, hi)
	for i in range(0, n - 1): _dist(i)
	_guide_clamp()
	_bend(lo, hi)
	if gi >= 0:   # the lip: the bend limit has the last word there (the length constraint pulls the guide's neighbours in; they are pushed out again)
		for _k in 4:
			_bend(maxi(ka, gi - DENSE_N - 1), mini(n - 1 - kb, gi + DENSE_N + 1))
	var cap := MAX_STEP * clampf(1.0 - float(iters + it_in_tick - ANNEAL_FROM) / float(ANNEAL_LEN), ANNEAL_FLOOR, 1.0)   # the allowed step shrinks over time: two constraints that alternate end in a rest, not a cycle
	for i in range(lo, hi + 1):   # a point moves at most MAX_STEP in one iteration: it cannot jump through a thin plate or wall between two collision passes
		if i == gi: continue
		var dd := pts[i] - pre[i]
		var dl := dd.length()
		if dl > cap: pts[i] = pre[i] + dd * (cap / dl)
	_clamp_free(lo, hi)
	_guide_clamp()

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
		if i == gi: continue
		var q := pts[i]
		if q.y < fl: q.y = fl
		if i > exa and i < n - 1 - exb:
			q.x = clampf(q.x, bx0, bx1); q.z = clampf(q.z, bz0, bz1)
		pts[i] = q

func _dist(i: int) -> void:
	var j := i + 1
	var d := pts[j] - pts[i]
	var l := d.length()
	if l < 1e-9: return
	var wi := 0.0 if i <= ka else 1.0
	var wj := 0.0 if j >= n - 1 - kb else 1.0
	var w := wi + wj
	if w == 0.0: return
	var c := d * ((l - segl[i]) / l / w)
	pts[i] += c * wi
	pts[j] -= c * wj

## the bending limit: the two neighbours of a point stay at least (the two segments) cos(th_max / 2) apart (a bend radius of min_r or more),
## and a little smoothing
func _bend(lo: int, hi: int) -> void:
	var i0 := ka if lo == ka + 1 else lo   # (the whole rope is asked for with lo = ka + 1, hi = n - 2 - kb)
	var i1 := n - kb if hi == n - 2 - kb else hi + 1
	for i in range(i0, i1):   # the end of a stub is a corner too: its free neighbour is what moves
		var sl := segl[i - 1] + segl[i]
		var mr := minf(min_r, LIP_R) if (gi >= 0 and absi(i - gi) <= DENSE_N) else min_r
		var th := clampf(0.5 * sl / mr, 0.2, TH_CAP)
		var dmin := sl * cos(th * 0.5)
		var pa := pts[i - 1]; var pc := pts[i + 1]
		var d := pc - pa
		var l := d.length()
		if l < dmin and l > 1e-9:
			var push := d * ((dmin - l) / l)
			var fa := _mv(i - 1)
			var fc := _mv(i + 1)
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
		if i == gi: continue   # the guide is held on the rim; it does not collide
		var p := pts[i]
		var q := p
		var free_end := i > exa and i < n - 1 - exb   # beyond the end zones: the mat edge counts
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
			var w0 := (1.0 - t) if _mv(i) else 0.0
			var w1 := t if _mv(i + 1) else 0.0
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
	for i in range(ka, n - 1 - kb):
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
					if not _mv(idx[m]) or (m == 0 and ia == i) or (m == 3 and ib == i + 1): w[m] = 0.0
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
	if gi >= 0 and g_line >= 0: l_in = _lip_arc(l_in)   # the lip is one smooth piece (see there)
	var m := l_in.size()
	if m < 8 or (grid.is_empty() and gi < 0): return l_in
	var l := l_in.duplicate()
	var bbx := AABB(l[0], Vector3.ZERO)
	for q in l: bbx = bbx.expand(q)
	var near: Array
	var near_o: Array = []; var near_i: Array = []   # a guided lead: each side of the guide has its own colliders
	if gi >= 0 and not in_grid_out.is_empty() and not in_grid_in.is_empty():
		near_o = CableRoute.cands(in_grid_out, bbx.grow(r + MARGIN + 0.004)); near_i = CableRoute.cands(in_grid_in, bbx.grow(r + MARGIN + 0.004))
		near = near_o + near_i
	else: near = CableRoute.cands(grid, bbx.grow(r + MARGIN + 0.004)) if not grid.is_empty() else []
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
			var src: Array = near if gi < 0 else (near_o if (i < g_line) == a_out else near_i)
			for sl in (src if i != g_line else []):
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
			if i >= lip_a and i <= lip_b and lip_a >= 0: continue   # the lip is an arc made to fit
			if q.y < fl - 0.0001: worse = true
			if not worse:
				for sl in cs[i]:
					if _push(sl, q, rr - 0.0004, ref[i]) != q: worse = true; break
			if not worse and i > lo and i < hi and not _at_lip(i):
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
			if i == g_line or (lip_a >= 0 and i >= lip_a and i <= lip_b): continue   # the guide stays on the rim, the lip is as made
			var q := l[i]
			if i > lo and i < hi and not _at_lip(i):   # round off a tight bend: towards the middle of the neighbours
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
## the drawn samples round the guide are left as the solver made them (rounding one side of a fixed guide made a corner of it)
func _at_lip(i: int) -> bool:
	return g_line >= 0 and absi(i - g_line) <= LIP_SAMPLES
const LIP_SAMPLES := 8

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
	g_line = -1
	for i in range(0, n - 1):
		if i == gi: g_line = out.size()
		var sub := maxi(2, int(ceil(segl[i] / 0.004)))   # a point about every 4 mm, so a bend is drawn as the curve it is
		var p0 := pts[maxi(i - 1, 0)]; var p1 := pts[i]; var p2 := pts[i + 1]; var p3 := pts[mini(i + 2, n - 1)]
		for s in sub:
			var t := float(s) / float(sub)
			var t2 := t * t; var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
	out.append(pts[n - 1])
	var fl := FLOOR + r
	for i in out.size(): if out[i].y < fl and i > 0 and i < out.size() - 1: out[i].y = fl   # the curve overshoots between two points on the mat
	lip_a = -1; lip_b = -1
	return out

## The lip. A rope's points are 4 mm apart, and the drawn curve over a 4 mm wall bends at 6 to 8 mm radius where the points are not on a
## clean arc. At rest (in polish) the curve within D of the guide is resampled every 2.5 mm and faired: a smoothing spline (the points held
## near where the rope put them, the second differences held small), the two samples at each end pinned so the piece joins the curve with its
## direction. The smoothing is raised until the bend is gentle enough, as long as the faired piece stays within LIP_DEV of the rope's own
## (which is clear of everything by its margin) and over the wall's top and clear of its face and band.
const LIP_D_TRY := [0.016, 0.024, 0.034]
const LIP_LAMBDA := [1.0, 3.0, 10.0, 30.0, 100.0, 300.0, 1000.0]   ## how much a bend costs against moving a point (smoothing over about lam^(1/4) points)
const LIP_H := 0.0025
const LIP_LIFT := [0.0, 0.002, 0.004, 0.006]   ## the faired piece may be wanted this much higher over the guide (a bump of that height, 9 mm each side)
const LIP_BUMP := 0.010
const LIP_DEV := 0.0022
const LIP_R_GOOD := 0.0108               ## a faired piece this gentle is taken at once

## smallest bend radius (3 points) of a polyline
static func _min_radius(pl: PackedVector3Array) -> float:
	var best := 1.0
	for i in range(1, pl.size() - 1):
		var a := pl[i - 1]; var b := pl[i]; var c := pl[i + 1]
		var cr := (b - a).cross(c - a).length()
		if cr < 1e-12: continue
		var rr := (a.distance_to(b) * b.distance_to(c) * c.distance_to(a)) / (2.0 * cr)
		if rr < best: best = rr
	return best

## the polyline every 3 mm (as the flow measures it), then its smallest bend radius
static func _chain_radius(chain: PackedVector3Array) -> float:
	var rs := PackedVector3Array([chain[0]]); var ac := 0.0
	for q in range(1, chain.size()):
		ac += chain[q].distance_to(chain[q - 1])
		if ac >= 0.003: rs.append(chain[q]); ac = 0.0
	return _min_radius(rs)

## distance from the wire's centre to the wall, in the plane across it: the wall's box and the band on its face (0.8 mm proud, 2 to 6 mm under the top)
func _wall_gap(q: Vector3, gp: Vector3) -> float:
	var nn := absf((q - gp).dot(g_n)); var y := q.y
	var hx := DeviceCase.WALL_T * 0.5
	var top := g_top
	var gap := 0.0
	if y > top and nn > hx: gap = Vector2(nn - hx, y - top).length()
	elif y <= top and nn > hx: gap = nn - hx
	elif y > top and nn <= hx: gap = y - top
	var gb := maxf(nn - (hx + 0.0008), 0.0)
	var yb := 0.0
	if y > top - 0.002: yb = y - (top - 0.002)
	elif y < top - 0.006: yb = (top - 0.006) - y
	return minf(gap, Vector2(gb, yb).length())

## min (I w + lam D2'D2) x = w x0 by banded elimination (bandwidth 2); pinned points have weight 1e6
static func _fair(x0: PackedVector3Array, pin: PackedByteArray, lam: float) -> PackedVector3Array:
	var n_ := x0.size()
	var A: Array = []
	for i in n_: A.append(PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0]))   # row i: columns i-2 .. i+2 stored at 0..4
	var bv := PackedVector3Array(); bv.resize(n_)
	for i in n_:
		var w := 1.0e6 if pin[i] != 0 else 1.0
		A[i][2] += w; bv[i] = x0[i] * w
	for i in range(1, n_ - 1):   # the row of D2 at i: x[i-1] - 2 x[i] + x[i+1]
		var cols := [i - 1, i, i + 1]; var cf := [1.0, -2.0, 1.0]
		for a in 3:
			for b in 3:
				A[cols[a]][cols[b] - cols[a] + 2] += lam * cf[a] * cf[b]
	for k in n_:
		var pv: float = A[k][2]
		for i in range(k + 1, mini(k + 3, n_)):
			var f: float = A[i][k - i + 2] / pv
			if f == 0.0: continue
			for j in range(k, mini(k + 3, n_)): A[i][j - i + 2] -= f * A[k][j - k + 2]
			bv[i] -= bv[k] * f
	var x := PackedVector3Array(); x.resize(n_)
	for i in range(n_ - 1, -1, -1):
		var acc := bv[i]
		for j in range(i + 1, mini(i + 3, n_)): acc -= x[j] * float(A[i][j - i + 2])
		x[i] = acc / float(A[i][2])
	return x

func _lip_arc(out: PackedVector3Array) -> PackedVector3Array:
	var m := out.size()
	if g_line < 0 or g_line >= m: return out
	var gp := out[g_line]
	var need := r + 0.0004
	var best := PackedVector3Array(); var best_rmin := 0.0; var best_ap := -1; var best_a := 0; var best_b := 0
	for D in LIP_D_TRY:
		var i0 := g_line; var acc := 0.0
		while i0 > 1 and acc < D: acc += out[i0].distance_to(out[i0 - 1]); i0 -= 1
		var i1 := g_line; acc = 0.0
		while i1 < m - 2 and acc < D: acc += out[i1].distance_to(out[i1 + 1]); i1 += 1
		if g_line - i0 < 2 or i1 - g_line < 2 or i0 <= 3 or i1 >= m - 4: continue   # the stub out of a terminal is not touched
		# resample i0..i1 every LIP_H
		var rs := PackedVector3Array([out[i0]]); var gi_rs := -1
		var seg_acc := 0.0; var nxt := LIP_H
		var gdist := 0.0
		for q in range(i0, g_line): gdist += out[q].distance_to(out[q + 1])
		var tot := 0.0
		for q in range(i0, i1): tot += out[q].distance_to(out[q + 1])
		var kk := maxi(8, int(round(tot / LIP_H)))
		var step := tot / float(kk)
		var cum := 0.0; var qi := i0
		rs = PackedVector3Array([out[i0]])
		for z in range(1, kk + 1):
			var target := step * float(z)
			while qi < i1 - 1 and cum + out[qi].distance_to(out[qi + 1]) < target:
				cum += out[qi].distance_to(out[qi + 1]); qi += 1
			var L := out[qi].distance_to(out[qi + 1])
			rs.append(out[qi].lerp(out[qi + 1], clampf((target - cum) / maxf(L, 1e-9), 0.0, 1.0)))
		var np_ := rs.size()
		var pin := PackedByteArray(); pin.resize(np_)
		for z in np_: pin[z] = 1 if (z < 2 or z >= np_ - 2) else 0
		rs[np_ - 1] = out[i1]
		var before := out.slice(maxi(0, i0 - 2), i0); var after := out.slice(i1 + 1, mini(m, i1 + 3))
		var gz := 0
		for z in np_: if rs[z].distance_to(gp) < rs[gz].distance_to(gp): gz = z
		var arcz := PackedFloat32Array(); arcz.resize(np_)
		for z in range(1, np_): arcz[z] = arcz[z - 1] + rs[z].distance_to(rs[z - 1])
		for lift in LIP_LIFT:
			var want := rs.duplicate()
			for z in range(2, np_ - 2):
				var dz := absf(arcz[z] - arcz[gz])
				if dz < LIP_BUMP * 1.6: want[z].y += float(lift) * pow(cos(clampf(dz / (LIP_BUMP * 1.6), 0.0, 1.0) * PI * 0.5), 2.0)
			for lam in LIP_LAMBDA:
				var f := _fair(want, pin, float(lam))
				var ok_ := true
				for z in range(2, np_ - 2):
					var dv := f[z] - rs[z]
					if dv.y > float(lift) + LIP_DEV: ok_ = false; break
					dv.y = maxf(dv.y, 0.0) if dv.y > 0.0 else dv.y
					if (dv.y if dv.y < 0.0 else 0.0) < -LIP_DEV or Vector2(dv.x, dv.z).length() > LIP_DEV or _wall_gap(f[z], gp) < need: ok_ = false; break
				if not ok_: continue
				var chain := PackedVector3Array(); chain.append_array(before); chain.append_array(f); chain.append_array(after)
				var rm := _chain_radius(chain) - float(lift) * 0.02
				if best.is_empty() or rm > best_rmin + 0.0002:
					var cand := out.slice(0, i0)
					var ap := 0; var dmin := 1.0
					for z in np_:
						if f[z].distance_to(gp) < dmin: dmin = f[z].distance_to(gp); ap = cand.size()
						cand.append(f[z])
					var ib := cand.size()
					cand.append_array(out.slice(i1 + 1))
					best = cand; best_rmin = rm; best_ap = ap; best_a = i0; best_b = ib - 1
		if best_rmin >= LIP_R_GOOD: break
	if best.is_empty(): return out
	g_line = best_ap
	lip_a = best_a; lip_b = best_b
	return best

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
