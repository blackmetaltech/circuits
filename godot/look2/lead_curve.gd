class_name LeadCurve
extends RefCounted
## 0.7 (W1, W2; 12-01): the REST shape of a bench lead, built by construction instead of found by the rope solver. A lead at rest IS this
## curve: the same ends and the same bench always give the same curve, on any thread, in any order of frames. The rope (Rope) only moves
## a lead from one rest curve to the next while an end is dragged.
##
## How the curve is made (all deterministic, no randomness, a fixed number of steps):
##  1. End pieces: the lead leaves each terminal along the terminal's axis and turns, within END_LEN (inside the 6 mm at each end that the
##     wire checks leave out), to the direction the route needs: horizontal for a clip or pin that points up, the terminal's own heading
##     (its slope held to at most SLOPE) for a plug or a jack that points sideways.
##  2. Plan route (seen from above): A* over a 5 mm grid of the bench (AStarGrid2D). Tall solids (instrument cases, the fan stand's frame) are
##     walls, grown by INFL; low solids (the device's case walls, the board, the lid, the parts bin) may be crossed at a cost that grows with
##     their height (the lead has to lift over them); the leads laid before this one may be crossed at a cost (it goes over them). The cell
##     path is pulled tight (a straight line wherever it costs no more) and its corners are rounded with circular arcs of R_PLAN.
##  3. Height along the route: the height each point of the route must have (above every solid under the tube grown by the radius and
##     MARGIN; above the leads laid before it by their radii and GAP; the mat as the floor) is lifted to a slope of at most SLOPE, every
##     valley that does not reach the mat is filled (a lead off the mat makes one arch, never a dip), widened by half the smoothing window
##     and averaged over the window WIN. The average of a function whose slope is at most SLOPE has a curvature of at most 2 SLOPE / WIN, so
##     the profile never bends tighter than R_VERT; with the plan's R_PLAN the lead never bends tighter than about 12 mm anywhere (the
##     wire check wants 8 mm, and no 60 degrees in 10 mm, which is about 9.6 mm).
##  4. The curve is sampled every millimetre and checked against the same solids the wire check uses (every oriented box grown by the
##     radius and V_MARGIN), the leads laid before it, and the shape rules of the wire check (bend, kink, zigzag on the mat, sawtooth, a lead
##     that leaves the mat or floats). A curve with a hit is never accepted while a variant without one exists: the variants (wider walls,
##     dearer crossings, a smaller plan radius, more air) are tried in a fixed order and the first clean one is kept; when none is clean the
##     one with the least wrong is kept and `ok` is false (Workbench counts these; the flow sees them).
## The cost is a few milliseconds per lead on a worker thread, once per change of its ends or of what lies before it.

const FLOOR := CableRoute.FLOOR
const R_PLAN := 0.020        ## plan radius of a lead's turns on the mat (m)
const R_PLAN_MIN := 0.016    ## a turn squeezed between two others may be this tight, no tighter
const R_VERT := 0.015        ## the height profile never bends tighter than this
const SLOPE := 0.8           ## the steepest a lead runs up or down (rise over plan length)
const END_LEN := 0.0050      ## the end piece (terminal axis, then the turn onto the route), within the 6 mm the checks leave out
const MARGIN := 0.0012       ## air kept from a solid beyond the lead's radius while building
const V_MARGIN := 0.0004     ## a sample closer than radius + this to a solid is a hit (the wire check: radius - 0.1 mm)
const GAP := 0.0007          ## air kept between two leads while building
const V_GAP := 0.0002        ## a sample closer than the two radii + this to an earlier lead is a hit (the check: radii - 0.1 mm)
const CELL := 0.005          ## plan grid
const TALL := 0.045          ## a solid whose top is above this is a wall for the plan route (not lifted over)
const OVER := 0.05           ## a solid whose underside is above this is overhead (the route passes under it)
const INFL := 0.008          ## a tall solid's footprint is grown by this (and the radius): the rounded turn round its corner keeps clear
const DS := 0.001            ## the curve is sampled every millimetre along the route
const OWN_ZONE := 0.015      ## the solid an end plugs into is not an obstacle within this of that end (the wire check's end zone)
const END_FREE := 0.006      ## the wire checks leave out this much at each end
## 12-06 (art director's lead list): route preferences, costs on the plan grid (a cost, never a wall: a lead that has no other way still gets there).
## They read the bench's hint (Workbench._route_hint, grid.hint): the case's footprint and the work view's frame on the mat.
const FRAME_W := 30.0        ## a cell outside the work view (the control bar's edge, the frame's sides) costs this much to cross
const INSIDE_K := 6.0        ## a lead that crosses the case's wall pays this much more per metre inside it: it crosses where the way in is shortest, then drops
const PIN_FREE := 0.045      ## ... except within this of the pin it goes to: a pin near a wall does not pull the lead over the wall beside it (a kink at the wall top)
const PART_X := 4.0          ## a cell over a part's body costs this much more (the lead goes round the parts by the wall's side when it can), but not at its own end
const PART_END := 0.015      ## ... which is the part its end sits on: no extra cost within this of an end
const CROSS_X := 20.0        ## crossing a lead laid before costs this many times what the variant says: leads lie side by side, one does not cross another where a way round exists
const WALL_BAND := 0.006     ## the wall's band: inside the case's footprint, less this, is the case's inside
## 12-06 (art director's lead list): route preferences (the work view's frame, the way over the case's wall, parts, crossing a lead laid before). OFF until
## each is clean on every job: with them on, the smoothness and span rows of look2_wires_flow fail on 5-1, 6-7, 2-3 and 6-4 (docs/look2/audit-1206/BUGS.md).
## CB_LEAD_PREFS=1 switches them on (a QA / development switch, like CB_LEAD_CURVE).
static var PREFS := OS.get_environment("CB_LEAD_PREFS") == "1"
## the preferences as bits of a mask (`pref` of _try, _plan, _raster): the case's inside, the parts, the frame, crossing a lead
const P_INSIDE := 1
const P_PARTS := 2
const P_FRAME := 4
const P_CROSS := 8
const P_ALL := 15

## build() runs on the rope worker threads: it writes no static state but these two counters, under a lock
static var builds := 0       ## curves built since start
static var unclean := 0      ## of them, kept with a fault (no clean variant)
static var last_resort := 0  ## builds that had no route at all and crossed the end's own instrument (should stay 0; printed to stderr)
static var _count_lock := Mutex.new()
static var _log := OS.get_environment("CB_CURVE_LOG") != ""
static var _dbg := OS.get_environment("CB_CURVE_DEBUG")

static func _count(fault: bool) -> void:
	_count_lock.lock()
	builds += 1
	if fault: unclean += 1
	_count_lock.unlock()

## The variants tried in order: [plan wall growth, cost of crossing a lead, plan radius scale, extra air, cost of lifting]
## [5]: a lead may pass under an earlier one where there is room (else it goes over every one); [6]: the end pieces' largest turn radius
## (a tight turn at the terminal when something stands just ahead of it); [7]: valleys in the air are filled (else a lead may sag between two
## things it lies over: a short lead that would otherwise float over a board)
const VARIANTS := [
	[INFL, 3.0, 1.0, 0.0, 1.0, true, INF, true],
	[INFL, 3.0, 1.0, 0.0, 1.0, false, INF, true],
	[INFL + 0.004, 3.0, 1.0, 0.0, 1.0, true, INF, true],
	[INFL, 8.0, 1.0, 0.0, 2.5, true, INF, true],
	[INFL, 3.0, 0.8, 0.0, 1.0, true, INF, true],
	[INFL + 0.004, 8.0, 0.8, 0.0015, 2.5, false, INF, true],
	[INFL + 0.008, 3.0, 0.8, 0.0015, 1.0, true, INF, true],
	[INFL, 3.0, 1.0, 0.0, 1.0, true, 0.0015, true],
	[INFL, 3.0, 1.0, 0.0, 1.0, false, 0.0015, true],
	[INFL, 3.0, 1.0, 0.0, 1.0, true, INF, false],
	[INFL, 3.0, 1.0, 0.0, 1.0, true, 0.0015, false],
	# [8]: (the last resort's own-instrument cost, 0 here) [9]: the vertical window grown by this factor (a gentler arch: an end that leaves
	# steeply, a terminal facing up and out, makes a hump whose bend added to the plan turn was under 8 mm)
	[INFL, 3.0, 1.0, 0.0, 1.0, true, INF, true, 0.0, 1.6],
	[INFL, 3.0, 1.3, 0.0, 1.0, true, INF, true, 0.0, 1.6],
	[INFL, 8.0, 1.3, 0.0, 2.5, false, INF, true, 0.0, 2.2],
]

## The rest curve of a lead from `a` (leaving along `da`) to `b` (leaving along `db`), radius `r`. `grid`: CableRoute.grid_of the bench's
## solids (with the moving ones under "x"); `priors`: CableRoute.prior_of of the leads laid before it; `stiff`: the plan radius scale (the
## scope's probe cable is stiffer). Returns {line: the curve from a to b, ok: no hit and every shape rule kept, why: the first fault}.
## `hang`: the first end is a collar that turns (a probe's ground lead): a lead long enough for a route leaves it downwards, with the heading
## its route needs (the collar's own lean pointed it into the part under test on R-1); a short one keeps the collar's heading.
static func build(a: Vector3, da: Vector3, b: Vector3, db: Vector3, r: float, grid: Dictionary, priors: Array, stiff := 1.0, name := "", hang := false) -> Dictionary:
	var own := _own(grid, a, b, r)
	if Vector2(b.x - a.x, b.z - a.z).length() < 2.6 * WIN_OF(stiff): return _short(a, da, b, db, r, grid, own, priors, name)
	var ph := _prior_hash(priors)
	var best := {}; var best_rank := 99
	# a hanging collar leaves downwards first; when that has no clean curve (the collar sits on a pin a few mm over the board: the turn
	# into the route is squeezed, 2-2, 2-4), its own heading, then straight up
	var heads := [Vector3.DOWN, da, Vector3.UP] if hang else [da]
	for d0 in heads:
		for vi in VARIANTS.size():
			var v: Array = VARIANTS[vi]
			var res := _try(a, d0, b, db, r, grid, own, priors, ph, stiff, v, name)
			var rank := 0 if str(res.why) == "" else (3 if str(res.why).begins_with("hit") else (2 if str(res.why).begins_with("lead") else 1))
			if best.is_empty() or rank < best_rank: best = res; best_rank = rank
			if rank == 0: break
		if best_rank == 0: break
	# W2 (12-07): no clean curve, not even faired: the same loop with the strict pull (an end in a wall's growth never lets the route through
	# the wall: R-6's ground lead climbed over the regulator's tab). Kept only when it ends clean or ranks better, so a lead that is clean
	# today never changes. Bounded: at most heads x VARIANTS more tries and one more fair, for such leads only.
	if best_rank == 1:   # only a shape fault is left: fair the curve (5.)
		var fb := fair(best.line, r, grid, own, priors, str(best.why).begins_with("shape: floats"))
		if not fb.is_empty(): best = {"line": fb, "why": ""}; best_rank = 0
	if best_rank > 0:
		var sbest := {}; var srank := 99
		for d0 in heads:
			for vi in VARIANTS.size():
				var res := _try(a, d0, b, db, r, grid, own, priors, ph, stiff, VARIANTS[vi], name, 0, true)
				var rank := 0 if str(res.why) == "" else (3 if str(res.why).begins_with("hit") else (2 if str(res.why).begins_with("lead") else 1))
				if rank < srank: sbest = res; srank = rank
				if rank == 0: break
			if srank == 0: break
		if srank == 1:
			var fs := fair(sbest.line, r, grid, own, priors, str(sbest.why).begins_with("shape: floats"))
			if not fs.is_empty(): sbest = {"line": fs, "why": ""}; srank = 0
		if srank < best_rank: best = sbest; best_rank = srank
	da = Vector3.DOWN if hang else da
	# last resort, only when no variant has a route at all (R-3, 4-1: the isolation box's outlet sits inside the meter's box): the instrument an
	# end plugs into may be crossed at a high cost per cell, so the lead leaves it the shortest way and then lies like any other (it is
	# reported, not clean). A straight line through the air is never kept.
	if str(best.why) == "hit: no route":
		_count_lock.lock(); last_resort += 1; _count_lock.unlock()
		printerr("LeadCurve: LAST RESORT (no route at all; crossing the end's own instrument) for %s %s -> %s" % [name, str(a), str(b)])
		for vi in [0, 2]:
			var v2: Array = (VARIANTS[vi] as Array).duplicate(); v2.append(40.0)
			var res2 := _try(a, da, b, db, r, grid, own, priors, ph, stiff, v2, name)
			if str(res2.why) != "hit: no route": best = res2; break
	# (a curve with only a shape fault left was faired above (5.), before the strict loop)
	if best_rank == 0 and not PREFS:
		var alt := _preferred(a, heads, b, db, r, grid, own, priors, ph, stiff, name, best.line)
		if not alt.is_empty(): best = alt
	_count(best_rank > 0)
	if _dbg == "all": print("BUILD %s %s -> %s rank %d why '%s' n %d" % [name, str(a), str(b), best_rank, str(best.why), best.line.size()])
	if best_rank > 0:
		if _log: print("LeadCurve: no clean curve for %s %s (%s) -> %s (%s): %s" % [name, str(a), str(da), str(b), str(db), str(best.why)])
	return {"line": best.line, "ok": best_rank == 0, "why": best.why}

## W1 (12-06): route preferences that can never make a lead worse. The clean curve build() found without them is the baseline; a
## preferred curve is built beside it only when the baseline breaks a rule below, and kept only when it is clean by the same verify (every
## hit, lead and shape rule the wire check has) AND keeps that rule clearly better. Else the baseline stays, unchanged. The rules:
## - the way in: a lead from outside the case to a pin in it runs inside the walls no further than it must (4-1: the mains flex ran across
##   the board over the transformer). Tried with the case's inside cost, then with the parts' cost on top.
## At most PREF_TRIES variants per mask, so a lead's worst case is bounded (the baseline's loop plus 2 x PREF_TRIES tries).
const PREF_TRIES := 14
static func _preferred(a: Vector3, heads: Array, b: Vector3, db: Vector3, r: float, grid: Dictionary, own: Array, priors: Array, ph: Dictionary, stiff: float, name: String, base: PackedVector3Array) -> Dictionary:
	var hint: Dictionary = grid.get("hint", {})
	if not hint.has("case"): return {}
	var cs: Rect2 = hint.case
	var pa := Vector2(a.x, a.z); var pb := Vector2(b.x, b.z)
	if cs.has_point(pa) == cs.has_point(pb): return {}
	var pin := pa if cs.has_point(pa) else pb
	var src := pb if cs.has_point(pa) else pa
	var wc: Array = []
	for w in 4: wc.append(_way_in(cs, w, src, pin))
	var lo: float = wc.min()
	var bw := _entry_wall(base, cs, src)
	if bw < 0 or float(wc[bw]) <= lo * 1.2 + 0.02: return {}
	var best := {}; var best_c: float = wc[bw]; var why := ""
	for mask in [P_INSIDE | P_CROSS, P_INSIDE | P_PARTS | P_CROSS, P_INSIDE, P_INSIDE | P_PARTS]:
		for d0 in heads:
			for vi in PREF_TRIES:
				var res := _try(a, d0, b, db, r, grid, own, priors, ph, stiff, VARIANTS[vi], name, mask)
				if str(res.why) != "":
					if why == "": why = str(res.why)
					continue
				var cw := _entry_wall(res.line, cs, src)
				if cw >= 0 and float(wc[cw]) < best_c: best = {"line": res.line, "why": ""}; best_c = wc[cw]
				break
		if not best.is_empty(): break
	if _dbg == "all" or _dbg == "pref" or (_dbg != "" and _dbg == name): print("PREF %s wall %d (%.0f mm, best %.0f) -> %s (first fault: %s)" % [name, bw, float(wc[bw]) * 1000.0, lo * 1000.0, ("%.0f mm" % (best_c * 1000.0)) if not best.is_empty() else "baseline kept", why])
	return best

## the cost of the way in over wall `w` (0 back, 1 front, 2 left, 3 right) of the case: outside the walls at 1 a metre, inside at INSIDE_K,
## the crossing where it is cheapest (every 5 mm along the wall, less 10 mm at each corner). The wire check's own measure
## (tests/look2_wires_flow.gd _way_in) without its look for instruments in the way: a preferred curve must lower it on the wall it crosses.
static func _way_in(cs: Rect2, w: int, src: Vector2, tgt: Vector2) -> float:
	var best := INF
	var along := cs.size.x if w < 2 else cs.size.y
	var s := 0.010
	while s <= along - 0.010:
		var g := Vector2(cs.position.x + s, cs.position.y if w == 0 else cs.end.y) if w < 2 else Vector2(cs.position.x if w == 2 else cs.end.x, cs.position.y + s)
		best = minf(best, src.distance_to(g) + INSIDE_K * g.distance_to(tgt))
		s += 0.005
	return best

## which wall a lead crosses: the side of the footprint nearest its first sample inside it, coming from `src` (as the wire check)
static func _entry_wall(l: PackedVector3Array, cs: Rect2, src: Vector2) -> int:
	var sm := _samples(l, 0.0015)
	if Vector2(l[0].x, l[0].z).distance_to(src) > Vector2(l[l.size() - 1].x, l[l.size() - 1].z).distance_to(src): sm.reverse()
	for e in sm:
		var q := Vector2((e[0] as Vector3).x, (e[0] as Vector3).z)
		if cs.has_point(q):
			var d := [q.y - cs.position.y, cs.end.y - q.y, q.x - cs.position.x, cs.end.x - q.x]
			var bi := 0
			for i in 4: if float(d[i]) < float(d[bi]): bi = i
			return bi
	return -1

## A short lead (a probe's ground lead, 10 to 60 mm): too short for a route and a profile. A cubic curve from each terminal along its axis,
## bulged up and to either side by a few sizes, in a fixed order (shortest first); the first that keeps clear of every solid and earlier lead
## and every shape rule is kept.
const SHORT_H := [0.35, 0.5]
const SHORT_BULGE := [0.0, 0.003, 0.006, 0.010, 0.015, 0.022]
static func _short(a: Vector3, da: Vector3, b: Vector3, db: Vector3, r: float, grid: Dictionary, own: Array, priors: Array, name: String) -> Dictionary:
	var ch := a.distance_to(b)
	var u := (b - a).normalized() if ch > 1e-6 else Vector3.RIGHT
	var side := u.cross(Vector3.UP)
	side = side.normalized() if side.length() > 1e-4 else Vector3.FORWARD
	var dirs := [Vector3.ZERO, Vector3.UP, (Vector3.UP + side).normalized(), (Vector3.UP - side).normalized(), side, -side]
	var best := PackedVector3Array(); var best_why := ""; var best_rank := 99
	# the first end's own heading first; then lifted (it leaves straight up: a probe's collar on a pin beside a taller part, 4-1 to 4-4)
	var starts := [da.normalized(), Vector3.UP] if da.normalized().dot(Vector3.UP) < 0.95 else [da.normalized()]
	for s0 in starts:
		for m in SHORT_BULGE:
			for dv in dirs:
				if float(m) == 0.0 and dv != Vector3.ZERO: continue
				if float(m) > 0.0 and dv == Vector3.ZERO: continue
				for h in SHORT_H:
					var hl := float(h) * ch
					var c1 := a + (s0 as Vector3) * hl + (dv as Vector3) * float(m)
					var c2 := b + db.normalized() * hl + (dv as Vector3) * float(m)
					var n := maxi(12, int(ceil(ch * 1.6 / 0.0015)))
					var l := PackedVector3Array()
					for i in n + 1:
						var t := float(i) / float(n); var t1 := 1.0 - t
						l.append(a * (t1 * t1 * t1) + c1 * (3.0 * t1 * t1 * t) + c2 * (3.0 * t1 * t * t) + b * (t * t * t))
					var fl := FLOOR + r + 0.0003
					for i in range(1, l.size() - 1): if l[i].y < fl: l[i].y = fl
					var why := verify(l, r, grid, own, priors)
					var rank := 0 if why == "" else (3 if why.begins_with("hit") else (2 if why.begins_with("lead") else 1))
					if rank < best_rank: best = l; best_why = why; best_rank = rank
					if rank == 0: _count(false); return {"line": l, "ok": true, "why": ""}
	if best_rank == 1:
		var fr := fair(best, r, grid, own, priors, best_why.begins_with("shape: floats"))
		if not fr.is_empty(): _count(false); return {"line": fr, "ok": true, "why": ""}
	_count(true)
	if _log: print("LeadCurve: no clean short curve for %s %s -> %s: %s" % [name, str(a), str(b), best_why])
	return {"line": best, "ok": false, "why": best_why}

## ------------------------------------------------------------------------------------------------ one variant

static func _try(a: Vector3, da: Vector3, b: Vector3, db: Vector3, r: float, grid: Dictionary, own: Array, priors: Array, ph: Dictionary, stiff: float, v: Array, name := "", pref := 0, strict := false) -> Dictionary:
	var chord := Vector2(b.x - a.x, b.z - a.z)
	var to_b := chord.normalized() if chord.length() > 1e-5 else Vector2(1, 0)
	# a short lead (a probe's ground lead) has a short window and a gentler slope (the same bound on its bend)
	var plan_len := chord.length()
	var vs: float = float(v[9]) if v.size() > 9 else 1.0
	var win := WIN_OF(stiff) * vs
	var slope := SLOPE
	var rv := R_VERT * stiff * vs
	# a shorter lead has a shorter window (at most a fifth of its length, so it can sag onto what is under it) and so a gentler slope:
	# the same bound on its bend
	win = clampf(plan_len * 0.2, 0.006, win)
	slope = minf(SLOPE, win / (2.0 * rv))
	var rmx: float = float(v[6])
	var ea := _end_piece(a, da, to_b, slope, -INF, rmx)
	var eb := _end_piece(b, db, -to_b, slope, -INF, rmx)
	var short := plan_len < 2.6 * WIN_OF(stiff)
	var rp := R_PLAN * stiff * float(v[2]) if not short else maxf(0.008, minf(R_PLAN * stiff, plan_len * 0.25))
	var rp_min := minf(R_PLAN_MIN * stiff, rp)
	# a free end (a clip or pin pointing up) takes the route's heading: the route starts at the terminal itself, and the end piece, made
	# along the route's first metres, replaces the samples it covers
	var T0 := Vector2(a.x, a.z) if bool(ea.free) else Vector2(ea.o.x, ea.o.z)
	var T1 := Vector2(b.x, b.z) if bool(eb.free) else Vector2(eb.o.x, eb.o.z)
	var plan := _plan(T0, ea.u, bool(ea.free), T1, eb.u, bool(eb.free), a, b, r, grid, own, priors, v, rp, rp_min, short, pref, strict)
	if plan.is_empty(): return {"line": _straight(a, b), "why": "hit: no route"}
	var P: PackedVector2Array = plan.pts
	if bool(ea.free):
		ea = _end_piece(a, da, _heading(P, false), slope, -INF, rmx)
		P = _trim(P, Vector2(ea.o.x, ea.o.z), false)
	if bool(eb.free):
		eb = _end_piece(b, db, _heading(P, true), slope, -INF, rmx)
		P = _trim(P, Vector2(eb.o.x, eb.o.z), true)
	if P.size() < 3: return {"line": _straight(a, b), "why": "hit: too short"}
	# the height each route sample needs: first without the leads laid before (where that line passes under one of them with room, it stays
	# under), then with them
	var ceil_: Array = []   # (no ceiling over the board: the wire being drawn hops over the leads, Workbench.preview_wire_to)
	var U := _req(P, r, grid, own, {}, float(v[3]), null, ceil_)
	if not ph.is_empty():
		var Y0 := _shape_profile(U, ea, eb, win, slope, r, bool(v[7]))
		U = _req(P, r, grid, own, ph, float(v[3]), Y0 if bool(v[5]) else null, ceil_)
	# an end leaves at a slope that clears what lies ahead of it (the end piece turns onto it, inside the free 6 mm): the smallest slope, found
	# by halving, at which the built profile keeps over the requirement near that end
	for e in 2:
		var at_b := e == 1
		var cur: Dictionary = eb if at_b else ea
		if _clears(U, ea, eb, win, slope, r, at_b, bool(v[7])): continue
		var lo := float(cur.k); var hi := slope
		var ehi := _end_piece(b if at_b else a, db if at_b else da, cur.u, slope, hi, rmx)
		if not _clears(U, ea if at_b else ehi, ehi if at_b else eb, win, slope, r, at_b, bool(v[7])): lo = hi
		else:
			for _i in 8:
				var mid := 0.5 * (lo + hi)
				var em := _end_piece(b if at_b else a, db if at_b else da, cur.u, slope, mid, rmx)
				if _clears(U, ea if at_b else em, em if at_b else eb, win, slope, r, at_b, bool(v[7])): hi = mid
				else: lo = mid
		var enew := _end_piece(b if at_b else a, db if at_b else da, cur.u, slope, hi, rmx)
		var o0: Vector3 = cur.o
		P = _shift_end(P, Vector2(enew.o.x - o0.x, enew.o.z - o0.z), at_b)
		if at_b: eb = enew
		else: ea = enew
	var prof := _shape_profile(U, ea, eb, win, slope, r, bool(v[7]))
	if _dbg != "" and name == _dbg:
		var su := ""
		for k in range(0, U.size(), 4): su += "%d:%.1f/%.1f " % [k, U[k] * 1000.0, prof[k] * 1000.0]
		print("CURVEDBG v%s ka %.2f kb %.2f ya %.1f yb %.1f win %.0f K %d free %s %s\n  %s" % [str(v), float(ea.k), float(eb.k), (ea.o as Vector3).y * 1000.0, (eb.o as Vector3).y * 1000.0, win * 1000.0, U.size(), str(ea.free), str(eb.free), su])
	var line := PackedVector3Array()
	var pa: PackedVector3Array = ea.pts
	for i in pa.size() - 1: line.append(pa[i])
	var Y: PackedFloat32Array = prof
	var step := 2   # a drawn point every 2 mm (the checks resample it finer)
	for k in range(0, P.size(), step): line.append(Vector3(P[k].x, Y[k], P[k].y))
	if (P.size() - 1) % step != 0: line.append(Vector3(P[P.size() - 1].x, Y[P.size() - 1], P[P.size() - 1].y))
	var pb: PackedVector3Array = eb.pts
	for i in range(pb.size() - 2, -1, -1): line.append(pb[i])
	line = _dedupe(line)
	var why := verify(line, r, grid, own, priors)
	if why == "" and bool(plan.squeezed): why = "shape: a plan turn tighter than 12 mm"
	return {"line": line, "why": why}

static func WIN_OF(stiff: float) -> float: return 2.0 * SLOPE * R_VERT * stiff

## the plan heading out of an end of the route (away from that end), from its first 4 mm
static func _heading(P: PackedVector2Array, at_end: bool) -> Vector2:
	var m := P.size()
	var k := mini(4, m - 1)
	var d := (P[k] - P[0]) if not at_end else (P[m - 1 - k] - P[m - 1])
	return d.normalized() if d.length() > 1e-6 else Vector2(1, 0)

## the route without the samples an end piece covers (up to the point nearest `o`, which it then starts or ends at exactly)
static func _trim(P: PackedVector2Array, o: Vector2, at_end: bool) -> PackedVector2Array:
	var m := P.size()
	var best := 0; var bd := INF
	for k in mini(m, 20):
		var idx := k if not at_end else m - 1 - k
		var d := P[idx].distance_to(o)
		if d < bd: bd = d; best = idx
	var out: PackedVector2Array = P.slice(best) if not at_end else P.slice(0, best + 1)
	if not at_end: out[0] = o
	else: out[out.size() - 1] = o
	return out

static func _straight(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 9: out.append(a.lerp(b, float(i) / 8.0))
	return out

static func _dedupe(l: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in l:
		if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.0002: out.append(p)
	if out[out.size() - 1] != l[l.size() - 1]: out[out.size() - 1] = l[l.size() - 1]
	return out

## the solids an end plugs into (the wire check leaves them alone within 15 mm of that end)
static func _own(grid: Dictionary, a: Vector3, b: Vector3, r: float) -> Array:
	var out: Array = []
	for p in [a, b]:
		for sl in CableRoute.cands(grid, AABB(p, Vector3.ZERO).grow(r + 0.003)):
			if CableRoute.inside(sl, p, r + 0.002) and not out.has(sl): out.append(sl)
	return out

## ------------------------------------------------------------------------------------------------ 1. end pieces

## From terminal `p` along its axis `d`, then turning onto the route's heading. {pts: p first, o: the piece's end, u: plan heading,
## k: slope at o, free: the plan heading was not the terminal's own (a terminal pointing up or down: it follows the route)}
static func _end_piece(p: Vector3, d: Vector3, toward: Vector2, slope: float, k_min := -INF, rmax := INF) -> Dictionary:
	d = d.normalized() if d.length() > 1e-6 else Vector3.UP
	var dp := Vector2(d.x, d.z)
	var u: Vector2; var k: float; var free := false
	if dp.length() > 0.3:
		u = dp.normalized(); k = clampf(maxf(d.y / dp.length(), k_min), -slope, slope)
	else:
		u = toward.normalized() if toward.length() > 1e-6 else Vector2(1, 0); k = clampf(maxf(0.0, k_min), -slope, slope); free = true
	var t := Vector3(u.x, k, u.y).normalized()
	var ang := d.angle_to(t)
	var pts := PackedVector3Array([p])
	if ang < 0.03:
		pts.append(p + t * 0.002)
		return {"pts": pts, "o": pts[1], "u": u, "k": k, "free": free, "rmax": rmax}
	var e0 := 0.0003
	var q0 := p + d * e0
	pts.append(q0)
	var R := minf((END_LEN - e0) / ang, rmax)   # (a tight turn right at the terminal where something stands just ahead of it)
	var nv := t - d * t.dot(d)
	nv = nv.normalized() if nv.length() > 1e-6 else Vector3.UP
	var steps := maxi(3, int(ceil(ang / 0.2)))
	for i in range(1, steps + 1):
		var th := ang * float(i) / float(steps)
		pts.append(q0 + (d * sin(th) + nv * (1.0 - cos(th))) * R)
	var rest := END_LEN - e0 - R * ang
	if rest > 0.0003: pts.append(pts[pts.size() - 1] + t * rest)
	return {"pts": pts, "o": pts[pts.size() - 1], "u": u, "k": k, "free": free, "rmax": rmax}

## ------------------------------------------------------------------------------------------------ 2. plan route

## The bench region the plan grid covers (x, z) and the box a lead's centre line keeps to (the wire check's mat, stretched to the ends)
const BX0 := -0.40
const BZ0 := -0.32
const BNX := 160
const BNZ := 130

static func _mat_rect(a: Vector3, b: Vector3, r: float) -> Rect2:
	var x0 := minf(-0.33, minf(a.x, b.x) - 0.005) + r + 0.001; var x1 := maxf(0.33, maxf(a.x, b.x) + 0.005) - r - 0.001
	var z0 := minf(-0.16, minf(a.z, b.z) - 0.005) + r + 0.001; var z1 := maxf(0.30, maxf(a.z, b.z) + 0.005) - r - 0.001
	return Rect2(x0, z0, x1 - x0, z1 - z0)

static func _cell(p: Vector2) -> Vector2i: return Vector2i(floori((p.x - BX0) / CELL), floori((p.y - BZ0) / CELL))
static func _cpos(c: Vector2i) -> Vector2: return Vector2(BX0 + (float(c.x) + 0.5) * CELL, BZ0 + (float(c.y) + 0.5) * CELL)

## {pts: plan samples every DS from the A piece's end to the B piece's end, squeezed: a turn had to be tighter than R_PLAN_MIN} or {}
static func _plan(P0: Vector2, u0: Vector2, free0: bool, P1: Vector2, u1: Vector2, free1: bool, a: Vector3, b: Vector3, r: float, grid: Dictionary, own: Array, priors: Array, v: Array, rp: float, rp_min: float, short: bool, pref := 0, strict := false) -> Dictionary:
	if short:   # a short lead: no grid (its two ends face each other); a straight run, rounded into its two end headings
		var V := PackedVector2Array([P0])
		var lead := minf(rp, P0.distance_to(P1) * 0.3)
		if not free0: V.append(P0 + u0 * lead)
		if not free1: V.append(P1 + u1 * lead)
		V.append(P1)
		var f := _fillet(V, rp, rp_min * 0.5)
		return {"pts": _resample2(f.pts, DS), "squeezed": false}
	var rect := _mat_rect(a, b, r)
	var ras := _raster(grid, own, priors, r, rect, P0, P1, v, u0 if not free0 else Vector2.ZERO, u1 if not free1 else Vector2.ZERO, pref)
	var got := _astar(ras, P0, u0, free0, P1, u1, free1, rp, strict)
	if got.is_empty(): return {}
	var V3: PackedVector2Array = got
	var f2 := _fillet(V3, rp, 0.012)
	return {"pts": _resample2(f2.pts, DS), "squeezed": bool(f2.squeezed)}

## the control polygon of the plan route over a raster (A*, pulled tight, simplified), or [] when the grid has no way through
static func _astar(ras: Dictionary, P0: Vector2, u0: Vector2, free0: bool, P1: Vector2, u1: Vector2, free1: bool, rp: float, strict := false) -> PackedVector2Array:
	var lead0 := rp   # the straight out of an end piece with a heading of its own: a 90 degree turn fits after it
	var Q0 := P0 + u0 * lead0 if not free0 else P0
	var Q1 := P1 + u1 * lead0 if not free1 else P1
	var W: PackedFloat32Array = ras.w
	var c0 := _cell(Q0); var c1 := _cell(Q1)
	var pre: Array = []   # a lead whose heading points away from where it goes turns round first, on the side it has to go
	if not free0 and u0.dot((Q1 - Q0).normalized()) < -0.17:
		var side := Vector2(-u0.y, u0.x)
		if side.dot(Q1 - Q0) < 0.0: side = -side
		var Wp := Q0 + side * (2.0 * rp)
		if _free_line(ras, Q0, Wp): pre = [Q0, Wp]; c0 = _cell(Wp)
	var post: Array = []
	if not free1 and u1.dot((Q0 - Q1).normalized()) < -0.17:
		var side2 := Vector2(-u1.y, u1.x)
		if side2.dot(Q0 - Q1) < 0.0: side2 = -side2
		var Wq := Q1 + side2 * (2.0 * rp)
		if _free_line(ras, Q1, Wq): post = [Wq, Q1]; c1 = _cell(Wq)
	var cr: Rect2i = ras.cr
	if not cr.has_point(c0) or not cr.has_point(c1): return PackedVector2Array()
	# the route's own start and end cells are open (an end may sit in a wall's growth). W2 (12-07), `strict`: they are opened in the raster
	# too, not only in the A* grid. The pull costs its lines over the raster; with a wall cell at the start every running total is INF, so
	# any line passes and the route can be pulled straight through a wall (R-6: a probe's collar 6 mm from the regulator's tab, the ground
	# lead went through the tab). Not strict is the baseline (build() tries strict only when the baseline has no clean curve): leads that
	# start in a wall's growth and are clean today (R-4's probe cable beside the meter) keep their curves.
	if strict:
		for c in [c0, c1]:
			if W[c.y * BNX + c.x] < 0.0: W[c.y * BNX + c.x] = 1.0
		ras.w = W
	var ag := AStarGrid2D.new()
	ag.region = cr
	ag.cell_size = Vector2(1, 1)
	ag.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	ag.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	ag.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	ag.update()
	for z in range(cr.position.y, cr.end.y):
		for x in range(cr.position.x, cr.end.x):
			var w := W[z * BNX + x]
			if w < 0.0: ag.set_point_solid(Vector2i(x, z), true)
			elif w != 1.0: ag.set_point_weight_scale(Vector2i(x, z), w)
	for c in [c0, c1]: ag.set_point_solid(c, false)   # (open in the A* grid either way)
	var path := ag.get_id_path(c0, c1)
	if path.is_empty(): return PackedVector2Array()
	var cp := PackedVector2Array()
	for c in path: cp.append(_cpos(c))
	cp[0] = pre[1] if not pre.is_empty() else Q0
	cp[cp.size() - 1] = post[0] if not post.is_empty() else Q1
	var pulled := _simplify(ras, _pull(ras, cp, strict), rp)
	# a free end (a clip or a pin pointing up) has no heading of its own: a waypoint crowding it is dropped where the straight line past it
	# costs about the same (else the first turn would be squeezed against the end)
	if free0:
		while pulled.size() > 2 and pulled[0].distance_to(pulled[1]) < 2.5 * rp and _line_cost(ras, pulled[0], pulled[2]) <= 1.15 * (_line_cost(ras, pulled[0], pulled[1]) + _line_cost(ras, pulled[1], pulled[2])): pulled.remove_at(1)
	if free1:
		while pulled.size() > 2 and pulled[pulled.size() - 1].distance_to(pulled[pulled.size() - 2]) < 2.5 * rp and _line_cost(ras, pulled[pulled.size() - 3], pulled[pulled.size() - 1]) <= 1.15 * (_line_cost(ras, pulled[pulled.size() - 3], pulled[pulled.size() - 2]) + _line_cost(ras, pulled[pulled.size() - 2], pulled[pulled.size() - 1])): pulled.remove_at(pulled.size() - 2)
	var V2 := PackedVector2Array([P0])
	if not pre.is_empty(): V2.append(Q0); V2.append(pre[1])
	elif not free0: V2.append(Q0)
	for i in pulled.size():
		if i == 0: continue
		if i == pulled.size() - 1: continue
		V2.append(pulled[i])
	if not post.is_empty(): V2.append(post[0])
	if not free1: V2.append(Q1)
	V2.append(P1)
	var V3 := PackedVector2Array()   # no two waypoints on top of each other
	for p in V2: if V3.is_empty() or V3[V3.size() - 1].distance_to(p) > 0.0005: V3.append(p)
	return V3

## The plan grid for one lead: per cell -1 (a wall) or the cost of passing it (1 on the free mat). {w, cr: the cells inside the lead's box}
## `e0`, `e1`: the plan headings the ends leave along (zero for a free end). A tall solid an end plugs into is open only inside its own
## box and along that heading: the route leaves its clearance band before it turns (2-3, 5-3: a meter lead turned along the meter's
## face and grazed it 20 mm from the jack, past the 15 mm the checks leave out).
static func _raster(grid: Dictionary, own: Array, priors: Array, r: float, rect: Rect2, P0: Vector2, P1: Vector2, v: Array, e0 := Vector2.ZERO, e1 := Vector2.ZERO, pref := 0) -> Dictionary:
	if PREFS: pref = P_ALL
	var own_cost: float = float(v[8]) if v.size() > 8 else 0.0
	var W := PackedFloat32Array(); W.resize(BNX * BNZ); W.fill(1.0)
	var c0 := _cell(rect.position); var c1 := _cell(rect.end)
	var cr := Rect2i(maxi(c0.x + 1, 0), maxi(c0.y + 1, 0), 0, 0)
	cr.end = Vector2i(mini(c1.x, BNX), mini(c1.y, BNZ))
	var infl: float = float(v[0]) + r
	var lift_w: float = float(v[4])
	var hint: Dictionary = grid.get("hint", {}) if pref != 0 else {}
	var wb := AABB(Vector3(rect.position.x - 0.02, -0.05, rect.position.y - 0.02), Vector3(rect.size.x + 0.04, 0.4, rect.size.y + 0.04))
	var sols := CableRoute.cands(grid, wb)
	for sl in sols:
		var bw: AABB = sl[0]
		if bw.end.y <= FLOOR + 0.0004 or bw.position.y >= OVER: continue
		if bw.size.x > CableRoute.BIG or bw.size.z > CableRoute.BIG: continue
		var tall := bw.end.y > TALL
		var mine := own.has(sl)
		var kin := own_cost > 0.0 and tall and (mine or _group_of(sl, own))
		# a tall part on the board (the arcade button on 3-2) is kept at a visible distance: 6 mm more around it, at its climbing cost (a
		# cost, not a wall: a lead that has no other way still crosses it); not near an end (a probe's collar sits among the parts)
		var pc0 := Vector2(bw.get_center().x, bw.get_center().z)
		var tall_part := not tall and str(sl[1]).begins_with("part") and bw.size.y > 0.010 and pc0.distance_to(P0) > 0.03 and pc0.distance_to(P1) > 0.03
		var gr := infl if tall else (r + MARGIN + (0.006 if tall_part else 0.0))
		var lb: AABB = (sl[3] as AABB).grow(gr)
		var inv: Transform3D = sl[2]
		var yc := bw.get_center().y
		var x0 := maxi(floori((bw.position.x - gr - BX0) / CELL), cr.position.x); var x1 := mini(floori((bw.end.x + gr - BX0) / CELL), cr.end.x - 1)
		var z0 := maxi(floori((bw.position.z - gr - BZ0) / CELL), cr.position.y); var z1 := mini(floori((bw.end.z + gr - BZ0) / CELL), cr.end.y - 1)
		var is_part := str(sl[1]).begins_with("part")
		var cost := 1.0 + 3.0 * lift_w * maxf(bw.end.y - FLOOR, 0.0) / 0.01
		# a floor (the board, a case's bottom, the lid lying on the mat: wide and thin) is where a lead lies, not something it climbs
		if bw.size.y < 0.006 and bw.size.x > 0.06 and bw.size.z > 0.06: cost = 1.15
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var pc := _cpos(Vector2i(x, z))
				var lp := inv * Vector3(pc.x, yc, pc.y)
				if lp.x < lb.position.x or lp.x > lb.end.x or lp.z < lb.position.z or lp.z > lb.end.z: continue
				var i := z * BNX + x
				if W[i] < 0.0: continue
				var near_end := mine and (pc.distance_to(P0) < 0.03 or pc.distance_to(P1) < 0.03)   # the solid an end plugs into is open near it
				if near_end and tall:
					var lp0: AABB = sl[3]
					var inside := lp.x >= lp0.position.x and lp.x <= lp0.end.x and lp.z >= lp0.position.z and lp.z <= lp0.end.z
					near_end = inside or _on_ray(pc, P0, e0) or _on_ray(pc, P1, e1)
				if near_end: continue
				if kin: W[i] = maxf(W[i], own_cost)
				elif tall: W[i] = -1.0
				else:
					var cx := cost
					if is_part and (pref & P_PARTS) != 0 and pc.distance_to(P0) > PART_END and pc.distance_to(P1) > PART_END: cx += PART_X
					W[i] = maxf(W[i], cx)
	# a lead from outside the case to a pin in it (the instruments stand outside): what is inside the walls costs more per metre, so the lead
	# stays on the mat for as long as it can and crosses where the way in is shortest, then drops
	if hint.has("case") and (pref & P_INSIDE) != 0:
		var cs: Rect2 = hint.case
		if cs.has_point(P0) != cs.has_point(P1):
			var core := cs.grow(-WALL_BAND)
			var pin_in := P0 if cs.has_point(P0) else P1
			for z in range(cr.position.y, cr.end.y):
				for x in range(cr.position.x, cr.end.x):
					var i3 := z * BNX + x
					if W[i3] < 0.0: continue
					if core.has_point(Vector2(BX0 + (float(x) + 0.5) * CELL, BZ0 + (float(z) + 0.5) * CELL)) and Vector2(BX0 + (float(x) + 0.5) * CELL, BZ0 + (float(z) + 0.5) * CELL).distance_to(pin_in) > PIN_FREE: W[i3] *= INSIDE_K
	# the work view's frame: a lead does not run out of the picture (the 6-4 supply's third lead ran out of the bottom right)
	if hint.has("frame_lo") and (pref & P_FRAME) != 0:
		var flo: PackedFloat32Array = hint.frame_lo; var fhi: PackedFloat32Array = hint.frame_hi
		for z in range(cr.position.y, cr.end.y):
			var lo_x := flo[z]; var hi_x := fhi[z]
			for x in range(cr.position.x, cr.end.x):
				var xc := BX0 + (float(x) + 0.5) * CELL
				if xc >= lo_x and xc <= hi_x: continue
				var i4 := z * BNX + x
				if W[i4] >= 0.0: W[i4] += FRAME_W
	# the leads laid before: crossing one costs (it goes over it); where it lies high (over a case) the cost is the same
	var pw: float = float(v[1]) * (CROSS_X if (pref & P_CROSS) != 0 else 1.0)
	for pr in priors:
		var L: PackedVector3Array = pr[0]
		var rr: float = float(pr[1]) + r + GAP
		for k in range(0, L.size(), 2):
			var q := L[k]
			var cq := _cell(Vector2(q.x, q.z))
			var n := int(ceil(rr / CELL))
			for dz in range(-n, n + 1):
				for dx in range(-n, n + 1):
					var c := cq + Vector2i(dx, dz)
					if c.x < cr.position.x or c.y < cr.position.y or c.x >= cr.end.x or c.y >= cr.end.y: continue
					if _cpos(c).distance_to(Vector2(q.x, q.z)) > rr + CELL * 0.5: continue
					var i2 := c.y * BNX + c.x
					if W[i2] >= 0.0 and W[i2] < 1.0 + pw: W[i2] = W[i2] + pw
	return {"w": W, "cr": cr}

## a box of the same instrument (the name before the mesh's own) as one of `own` (not the board, a part or a wire)
static func _group_of(sl: Array, own: Array) -> bool:
	var g := str(sl[1]).split(" (")[0]
	if g.begins_with("part") or g.begins_with("fr4") or g.begins_with("wire") or g.begins_with("rim") or g.begins_with("Workbench"): return false
	for o in own: if str(o[1]).split(" (")[0] == g: return true
	return false

## within a cell of the 30 mm ray from `o` along `e` (no ray when `e` is zero: a free end keeps its whole solid open)
static func _on_ray(p: Vector2, o: Vector2, e: Vector2) -> bool:
	if e == Vector2.ZERO: return p.distance_to(o) < 0.03
	var t := clampf((p - o).dot(e), 0.0, 0.03)
	return p.distance_to(o + e * t) < CELL * 1.2

static func _wat(ras: Dictionary, p: Vector2) -> float:
	var c := _cell(p)
	var cr: Rect2i = ras.cr
	if c.x < cr.position.x or c.y < cr.position.y or c.x >= cr.end.x or c.y >= cr.end.y: return -1.0
	return (ras.w as PackedFloat32Array)[c.y * BNX + c.x]

static func _free_line(ras: Dictionary, p: Vector2, q: Vector2) -> bool:
	var n := maxi(1, int(ceil(p.distance_to(q) / (CELL * 0.5))))
	for i in n + 1:
		if _wat(ras, p.lerp(q, float(i) / float(n))) < 0.0: return false
	return true

## the cost of a straight line over the grid (INF through a wall)
static func _line_cost(ras: Dictionary, p: Vector2, q: Vector2) -> float:
	var L := p.distance_to(q)
	var n := maxi(1, int(ceil(L / (CELL * 0.5))))
	var c := 0.0
	for i in n:
		var w := _wat(ras, p.lerp(q, (float(i) + 0.5) / float(n)))
		if w < 0.0: return INF
		c += w * L / float(n)
	return c

## The cell path pulled tight: from each kept point, the furthest point of the path that a straight line reaches at no more cost.
static func _pull(ras: Dictionary, cp: PackedVector2Array, strict := false) -> PackedVector2Array:
	var m := cp.size()
	var acc := PackedFloat32Array(); acc.resize(m)
	for i in range(1, m): acc[i] = acc[i - 1] + _line_cost(ras, cp[i - 1], cp[i])
	var out := PackedVector2Array([cp[0]])
	var i := 0
	while i < m - 1:
		var best := i + 1
		var j := i + 2
		while j < m:
			var lc := _line_cost(ras, cp[i], cp[j])
			if (not strict or lc < INF) and lc <= acc[j] - acc[i] + CELL * 0.25: best = j   # strict: never a line through a wall (W2)
			elif j - best > 10: break
			j += 1
		out.append(cp[best])
		i = best
	return out

## Fewer turns: a waypoint is dropped where the straight line past it stays off the walls and costs at most 8 % more, or where it sits
## closer to its neighbour than a turn needs (`rp`) and the line past it costs at most 25 % more; the cheapest drop first, until none is left.
static func _simplify(ras: Dictionary, V: PackedVector2Array, rp: float) -> PackedVector2Array:
	var out := V.duplicate()
	for _guard in 64:
		var best := -1; var best_r := INF
		for i in range(1, out.size() - 1):
			var c0 := _line_cost(ras, out[i - 1], out[i]) + _line_cost(ras, out[i], out[i + 1])
			var c1 := _line_cost(ras, out[i - 1], out[i + 1])
			if c1 == INF: continue
			var crowd := minf(out[i].distance_to(out[i - 1]), out[i].distance_to(out[i + 1])) < rp
			var ratio := c1 / maxf(c0, 1e-9)
			if ratio <= 1.08 or (crowd and ratio <= 1.25):
				if ratio < best_r: best_r = ratio; best = i
		if best < 0: break
		out.remove_at(best)
	return out

## A polyline's corners rounded with circular arcs of radius R (smaller where two turns share a short leg, not below rmin: `squeezed`).
## {pts: dense points along it, squeezed}
static func _fillet(V: PackedVector2Array, R: float, rmin: float) -> Dictionary:
	var m := V.size()
	if m < 3: return {"pts": V, "squeezed": false}
	var rad := PackedFloat32Array(); rad.resize(m); rad.fill(R)
	var tn := PackedFloat32Array(); tn.resize(m)
	var th := PackedFloat32Array(); th.resize(m)
	for i in range(1, m - 1):
		var a := (V[i] - V[i - 1]).normalized(); var b := (V[i + 1] - V[i]).normalized()
		th[i] = a.angle_to(b)
	rad[0] = 0.0; rad[m - 1] = 0.0
	var squeezed := false
	for _pass in 6:
		for i in range(1, m - 1): tn[i] = rad[i] * tan(absf(th[i]) * 0.5)
		var fine := true
		for j in m - 1:
			var L := V[j].distance_to(V[j + 1])
			var need := tn[j] + tn[j + 1]
			if need > L + 1e-7:
				fine = false
				var s := L / need
				if j > 0: rad[j] *= s
				if j + 1 < m - 1: rad[j + 1] *= s
		if fine: break
	for i in range(1, m - 1):
		tn[i] = rad[i] * tan(absf(th[i]) * 0.5)
		if absf(th[i]) > 0.02 and rad[i] < rmin - 1e-6: squeezed = true
	var out := PackedVector2Array([V[0]])
	for j in m - 1:
		var dir := (V[j + 1] - V[j]).normalized()
		var s0 := V[j] + dir * tn[j]
		var s1 := V[j + 1] - dir * tn[j + 1]
		if out[out.size() - 1].distance_to(s0) > 1e-6: out.append(s0)
		out.append(s1)
		if j + 1 < m - 1 and absf(th[j + 1]) > 1e-4 and rad[j + 1] > 1e-6:   # the arc round V[j + 1]
			var nb := (V[j + 2] - V[j + 1]).normalized()
			var sg := signf(th[j + 1])
			var nrm := Vector2(-dir.y, dir.x) * sg
			var C := s1 + nrm * rad[j + 1]
			var ang0 := (s1 - C).angle()
			var steps := maxi(2, int(ceil(absf(th[j + 1]) * rad[j + 1] / 0.0005)))
			for k in range(1, steps + 1):
				var an := ang0 + th[j + 1] * float(k) / float(steps)
				out.append(C + Vector2(cos(an), sin(an)) * rad[j + 1])
	return {"pts": out, "squeezed": squeezed}

## points along a polyline every `step` (the last point kept)
static func _resample2(pl: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array([pl[0]])
	var need := step
	var acc := 0.0
	for i in range(1, pl.size()):
		var p := pl[i - 1]; var q := pl[i]
		var L := p.distance_to(q)
		if L < 1e-9: continue
		while acc + L >= need:
			out.append(p.lerp(q, (need - acc) / L))
			need += step
		acc += L
	if out[out.size() - 1].distance_to(pl[pl.size() - 1]) > step * 0.3: out.append(pl[pl.size() - 1])
	else: out[out.size() - 1] = pl[pl.size() - 1]
	return out

## ------------------------------------------------------------------------------------------------ 3. height along the route

## the samples of the leads laid before, hashed by 10 mm cells (the 6 mm at their ends left out, as the check does)
static func _prior_hash(priors: Array) -> Dictionary:
	var h := {}
	for pr in priors:
		var L: PackedVector3Array = pr[0]
		var tot := 0.0
		for i in range(1, L.size()): tot += L[i].distance_to(L[i - 1])
		var acc := 0.0
		for i in L.size():
			if i > 0: acc += L[i].distance_to(L[i - 1])
			if acc < END_FREE or tot - acc < END_FREE: continue
			var n := 1
			if i + 1 < L.size(): n = maxi(1, int(ceil(L[i].distance_to(L[i + 1]) / 0.0015)))
			for k in n:
				var q := L[i].lerp(L[i + 1], float(k) / float(n)) if i + 1 < L.size() else L[i]
				var c := Vector2i(floori(q.x / 0.01), floori(q.z / 0.01))
				if not h.has(c): h[c] = []
				(h[c] as Array).append([q, float(pr[1])])
	return h

## The height each route sample must have: over the solids under the tube (grown by the radius and air), over the leads laid before by
## the two radii and GAP (except where `under`, a first profile without them, already passes under one with room), the mat as the floor,
## and over the board at least `ceil_` (a jumper may be drawn anywhere on the board later). The ends' own solids are left out near them.
static func _req(P: PackedVector2Array, r: float, grid: Dictionary, own: Array, ph: Dictionary, air: float, under, ceil_: Array) -> PackedFloat32Array:
	var K := P.size()
	var S := float(K - 1) * DS
	var fl := FLOOR + r + 0.0004
	var U := PackedFloat32Array(); U.resize(K); U.fill(fl)
	var gr := r + MARGIN + air
	var k0 := 0
	while k0 < K:
		var k1 := mini(k0 + 12, K)
		var bb := AABB(Vector3(P[k0].x, -0.05, P[k0].y), Vector3.ZERO)
		for k in range(k0, k1): bb = bb.expand(Vector3(P[k].x, 0.3, P[k].y))
		var cs := CableRoute.cands(grid, bb.grow(gr))
		for sl in cs:
			var bw: AABB = sl[0]
			if bw.position.y >= OVER or bw.end.y <= FLOOR + 0.0004: continue
			var mine := own.has(sl)
			var inv: Transform3D = sl[2]
			var lb: AABB = (sl[3] as AABB).grow(gr)
			for k in range(k0, k1):
				var s := float(k) * DS
				if mine and (s < OWN_ZONE or S - s < OWN_ZONE): continue
				var x := P[k].x; var z := P[k].y
				if x < bw.position.x - gr or x > bw.end.x + gr or z < bw.position.z - gr or z > bw.end.z + gr: continue
				var hi := _vspan_top(inv, lb, x, z)
				if hi > U[k]: U[k] = hi
		k0 = k1
	for c in ceil_:   # [board footprint (Rect2), height]
		var rc: Rect2 = c[0]
		for k in K:
			var s1 := float(k) * DS
			if s1 < OWN_ZONE or S - s1 < OWN_ZONE: continue
			if rc.has_point(P[k]) and float(c[1]) > U[k]: U[k] = float(c[1])
	if not ph.is_empty():
		for k in K:
			var s2 := float(k) * DS
			if s2 < END_FREE or S - s2 < END_FREE: continue
			var x := P[k].x; var z := P[k].y
			var cx := floori(x / 0.01); var cz := floori(z / 0.01)
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var lst = ph.get(Vector2i(cx + dx, cz + dz), null)
					if lst == null: continue
					for e in lst:
						var q: Vector3 = e[0]
						var D := float(e[1]) + r + GAP + air
						if under != null and q.y - (under as PackedFloat32Array)[k] >= D + 0.001: continue   # it passes under that lead
						var d := Vector2(q.x - x, q.z - z).length()
						if d >= D: continue
						var top := q.y + sqrt(D * D - d * d)
						if top > U[k]: U[k] = top
	return U

## Over a board, the height a jumper drawn later may reach (the tallest thing standing on the board, a jumper's hop over it, two jumpers
## stacked), as [footprint, the lowest a lead of radius r keeps over it]
static func _board_ceiling(grid: Dictionary, r: float) -> Array:
	var out: Array = []
	var sols: Array = grid.s
	for sl in sols:
		if not str(sl[1]).begins_with("fr4"): continue
		var fb: AABB = sl[0]
		var top := fb.end.y
		for o in sols:
			var ob: AABB = o[0]
			if ob.position.y < fb.end.y - 0.004 or ob.position.y > fb.end.y + 0.004 or ob.size.x > 0.05 or ob.size.z > 0.05: continue
			var c := ob.get_center()
			if c.x < fb.position.x or c.x > fb.end.x or c.z < fb.position.z or c.z > fb.end.z: continue
			if str(o[1]).begins_with("wire "): continue
			top = maxf(top, ob.end.y)
		var h := minf(top + 0.0016 + 0.0030 + 0.0007 + r + GAP, 0.052)
		out.append([Rect2(fb.position.x, fb.position.z, fb.size.x, fb.size.z), h])
	return out

## the profile built with these end pieces keeps over the requirement within three windows of one end
static func _clears(U: PackedFloat32Array, ea: Dictionary, eb: Dictionary, win: float, slope: float, r: float, at_b: bool, fill := true) -> bool:
	var Y := _shape_profile(U, ea, eb, win, slope, r, fill)
	var K := U.size()
	var n := mini(K, int(round(3.0 * win / DS)))
	for i in n:
		var k := i if not at_b else K - 1 - i
		if Y[k] < U[k] - 0.00002: return false
	return true

## the route moved at one end by `d` (an end piece made again): the move fades out over 40 mm
static func _shift_end(P: PackedVector2Array, d: Vector2, at_end: bool) -> PackedVector2Array:
	if d.length() < 1e-7: return P
	var m := P.size()
	var n := mini(40, m - 1)
	for i in n + 1:
		var w := 1.0 - float(i) / float(n)
		var idx := i if not at_end else m - 1 - i
		P[idx] += d * w
	return P

## The profile over the requirement U: the end lines, dilation by half the window, slope at most `slope`, valleys in the air filled, the
## average over the window (narrower near the ends, where the end lines are straight).
static func _shape_profile(U: PackedFloat32Array, ea: Dictionary, eb: Dictionary, win: float, slope: float, r: float, fill := true) -> PackedFloat32Array:
	var K := U.size()
	var S := float(K - 1) * DS
	var ya: float = (ea.o as Vector3).y; var ka: float = ea.k
	var yb: float = (eb.o as Vector3).y; var kb: float = eb.k
	var nh := int(round(win * 0.5 / DS))
	# widened by the window's own half width (narrower near the ends, where the window is: there the profile is the straight end line)
	var O := PackedFloat32Array(); O.resize(K)
	for k in K:
		var h0 := mini(nh, mini(k, K - 1 - k))
		var m := U[k]
		for j in range(k - h0, k + h0 + 1): if U[j] > m: m = U[j]
		O[k] = m
	var G := PackedFloat32Array(); G.resize(K)
	for k in K:
		var s := float(k) * DS
		var la := ya + ka * minf(s, win) - slope * maxf(s - win, 0.0)
		var lb2 := yb + kb * minf(S - s, win) - slope * maxf(S - s - win, 0.0)
		G[k] = maxf(O[k], maxf(la, lb2))
	for k in range(1, K): G[k] = maxf(G[k], G[k - 1] - slope * DS)
	for k in range(K - 2, -1, -1): G[k] = maxf(G[k], G[k + 1] - slope * DS)
	if fill: _fill_valleys(G, O, int(round(win * 0.25 / DS)))
	var cs2 := PackedFloat64Array(); cs2.resize(K + 1)
	for k in K: cs2[k + 1] = cs2[k] + G[k]
	var Y := PackedFloat32Array(); Y.resize(K)
	for k in K:
		var h := mini(nh, mini(k, K - 1 - k))
		Y[k] = float((cs2[k + h + 1] - cs2[k - h]) / float(2 * h + 1))
	Y[0] = ya; Y[K - 1] = yb
	return Y

## the top of the height range a vertical line at (x, z) spends inside the local box `lb` (-INF if it misses it)
static func _vspan_top(inv: Transform3D, lb: AABB, x: float, z: float) -> float:
	var p0 := inv * Vector3(x, 0.0, z)
	var dv := (inv * Vector3(x, 1.0, z)) - p0
	var t0 := -INF; var t1 := INF
	for ax in 3:
		var o := p0[ax]; var dd := dv[ax]
		var lo := lb.position[ax]; var hi := lb.end[ax]
		if absf(dd) < 1e-9:
			if o < lo or o > hi: return -INF
			continue
		var ta := (lo - o) / dd; var tb := (hi - o) / dd
		if ta > tb: var tt := ta; ta = tb; tb = tt
		t0 = maxf(t0, ta); t1 = minf(t1, tb)
		if t0 > t1: return -INF
	if t0 >= OVER: return -INF   # overhead: under it
	return t1

static func _maxfilter(U: PackedFloat32Array, h: int) -> PackedFloat32Array:
	var K := U.size()
	var out := PackedFloat32Array(); out.resize(K)
	# van Herk / Gil-Werman would be O(K); K is a few hundred, h about a dozen: plain is fine
	for k in K:
		var m := U[k]
		for j in range(maxi(0, k - h), mini(K, k + h + 1)): if U[j] > m: m = U[j]
		out[k] = m
	return out

## Fill every valley that hangs in the air: within each run that rests on nothing (the mat, a solid or a lead under it; runs that rest for
## less than `join` samples are one run)
## the profile is the lower of the running maxima from the left and from the right (rain filling a trough).
static func _fill_valleys(G: PackedFloat32Array, sup: PackedFloat32Array, join: int) -> void:
	var K := G.size()
	var on := PackedByteArray(); on.resize(K)
	for k in K: on[k] = 1 if G[k] <= sup[k] + 0.0002 else 0   # resting on what is under it (the mat, a solid, a lead)
	# short touches of the mat inside a run do not split it
	var k := 0
	while k < K:
		if on[k] == 0: k += 1; continue
		var j := k
		while j + 1 < K and on[j + 1] == 1: j += 1
		if k > 0 and j < K - 1 and j - k + 1 < join:
			for q in range(k, j + 1): on[q] = 0
		k = j + 1
	k = 0
	while k < K:
		if on[k] == 1: k += 1; continue
		var j2 := k
		while j2 + 1 < K and on[j2 + 1] == 0: j2 += 1
		var L := PackedFloat32Array(); L.resize(j2 - k + 1)
		var mx := -INF
		for q in range(k, j2 + 1): mx = maxf(mx, G[q]); L[q - k] = mx
		mx = -INF
		for q in range(j2, k - 1, -1):
			mx = maxf(mx, G[q])
			G[q] = minf(L[q - k], mx)
		k = j2 + 1

## ------------------------------------------------------------------------------------------------ 4. the check

## "" or the first fault: a hit on a solid ("hit ..."), on an earlier lead ("lead ..."), or a shape rule of the wire check ("shape ...")
static func verify(line: PackedVector3Array, r: float, grid: Dictionary, own: Array, priors: Array) -> String:
	var sm := _samples(line, 0.001)
	var total: float = sm[sm.size() - 1][1]
	var n := sm.size()
	var i0 := 0
	while i0 < n:
		var i1 := mini(i0 + 16, n)
		var bb := AABB(sm[i0][0], Vector3.ZERO)
		for i in range(i0, i1): bb = bb.expand(sm[i][0])
		var cs := CableRoute.cands(grid, bb.grow(r + 0.002))
		if not cs.is_empty():
			for i in range(i0, i1):
				var q: Vector3 = sm[i][0]; var s: float = sm[i][1]
				var in_end := s < OWN_ZONE or total - s < OWN_ZONE
				for sl in cs:
					if in_end and own.has(sl): continue
					if CableRoute.inside(sl, q, r + V_MARGIN): return "hit %s at %s" % [str(sl[1]), str(q)]
		i0 = i1
	for pr in priors:
		var L: PackedVector3Array = pr[0]
		var bbp: AABB = pr[2]
		var need := r + float(pr[1]) + V_GAP
		var ps := _samples(L, 0.0015)
		var ptot: float = ps[ps.size() - 1][1]
		var h := {}
		for e in ps:
			if float(e[1]) < END_FREE or ptot - float(e[1]) < END_FREE: continue
			var q2: Vector3 = e[0]
			var c := Vector3i(floori(q2.x / 0.006), floori(q2.y / 0.006), floori(q2.z / 0.006))
			if not h.has(c): h[c] = []
			(h[c] as Array).append(q2)
		for e in sm:
			var s2: float = e[1]
			if s2 < END_FREE or total - s2 < END_FREE: continue
			var q3: Vector3 = e[0]
			if not bbp.grow(need + 0.002).has_point(q3): continue
			var c3 := Vector3i(floori(q3.x / 0.006), floori(q3.y / 0.006), floori(q3.z / 0.006))
			for dz in range(-1, 2):
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var lst = h.get(c3 + Vector3i(dx, dy, dz), null)
						if lst == null: continue
						for p2 in lst:
							if q3.distance_to(p2) < need: return "lead: %.2f mm from an earlier lead at %s" % [q3.distance_to(p2) * 1000.0, str(q3)]
	return shape(line, r, grid)

## [point, arc length] every `step` along a polyline
static func _samples(l: PackedVector3Array, step: float) -> Array:
	var out: Array = []
	var acc := 0.0
	for i in range(0, l.size() - 1):
		var L := l[i].distance_to(l[i + 1])
		var m := maxi(1, int(ceil(L / step)))
		for k in m: out.append([l[i].lerp(l[i + 1], float(k) / float(m)), acc + L * float(k) / float(m)])
		acc += L
	out.append([l[l.size() - 1], acc])
	return out

## The wire check's shape rules for a lead (tests/look2_wires_flow.gd: _shape, _lead_shape, _lead_lies), so a variant that breaks one is
## not kept. The ends (6 mm) are left out as there.
static func shape(l: PackedVector3Array, r: float, grid: Dictionary) -> String:
	var sm := _samples(l, 0.0015)
	var total: float = sm[sm.size() - 1][1]
	var pts: Array = []; var arc: Array = []
	for e in sm:
		var s: float = e[1]
		if s < END_FREE or total - s < END_FREE: continue
		pts.append(e[0]); arc.append(s)
	if pts.size() < 5: return ""
	# sawtooth: two crests 2 mm over the dip between them, under 25 mm apart (1 mm hysteresis)
	var ext: Array = []
	var dir := 0; var cand: Vector3 = pts[0]; var cand_s: float = arc[0]
	for i in range(1, pts.size()):
		var q: Vector3 = pts[i]
		if dir >= 0:
			if q.y > cand.y: cand = q; cand_s = arc[i]
			elif cand.y - q.y > 0.001:
				if dir == 1: ext.append([1, cand.y, cand_s])
				dir = -1; cand = q; cand_s = arc[i]
		if dir < 0:
			if q.y < cand.y: cand = q; cand_s = arc[i]
			elif q.y - cand.y > 0.001: ext.append([-1, cand.y, cand_s]); dir = 1; cand = q; cand_s = arc[i]
		if dir == 0 and absf(q.y - (pts[0] as Vector3).y) > 0.001: dir = 1 if q.y > (pts[0] as Vector3).y else -1
	for k in range(1, ext.size() - 1):
		if ext[k][0] == -1 and ext[k - 1][0] == 1 and ext[k + 1][0] == 1:
			var rise := minf(ext[k - 1][1], ext[k + 1][1]) - float(ext[k][1])
			if rise >= 0.002 and float(ext[k + 1][2]) - float(ext[k - 1][2]) < 0.025: return "shape: sawtooth"
	# kink: more than 60 degrees within 10 mm
	var j := 0
	for i in pts.size():
		while j < pts.size() - 1 and float(arc[j]) - float(arc[i]) < 0.010: j += 1
		if j <= i + 1: continue
		var m := (i + j) / 2
		var u: Vector3 = (pts[m] as Vector3) - pts[i]; var v: Vector3 = (pts[j] as Vector3) - pts[m]
		if u.length() > 1e-4 and v.length() > 1e-4 and rad_to_deg(u.angle_to(v)) > 60.0: return "shape: kink at %s" % str(pts[m])
	# bend radius 8 mm (3 mm resampling)
	var ev: Array = [pts[0]]
	var acc := 0.0
	for i in range(1, pts.size()):
		acc += (pts[i] as Vector3).distance_to(pts[i - 1])
		if acc >= 0.003: ev.append(pts[i]); acc = 0.0
	for i in range(1, ev.size() - 1):
		var a: Vector3 = ev[i - 1]; var b: Vector3 = ev[i]; var c: Vector3 = ev[i + 1]
		var cr := (b - a).cross(c - a).length()
		if cr < 1e-12: continue
		if (a.distance_to(b) * b.distance_to(c) * c.distance_to(a)) / (2.0 * cr) < 0.0085: return "shape: bend at %s" % str(b)
	# turning back over 90 degrees between two drawn segments
	var s3 := 0.0
	for i in range(1, l.size() - 1):
		s3 += l[i].distance_to(l[i - 1])
		if s3 < END_FREE or total - s3 < END_FREE: continue
		var u2 := l[i] - l[i - 1]; var v2 := l[i + 1] - l[i]
		if u2.length() > 2e-4 and v2.length() > 2e-4 and rad_to_deg(u2.angle_to(v2)) > 90.0: return "shape: turns back"
	# on the mat, seen from above: the bend changes its sense at most once (5 mm steps, turns under 4 degrees ignored)
	var rest := FLOOR + r + 0.0015
	var run: Array = []
	for i in ev.size() + 1:
		if i < ev.size() and (ev[i] as Vector3).y <= rest: run.append(ev[i]); continue
		if run.size() >= 6:
			var flips := 0; var last := 0
			for k in range(2, run.size(), 2):
				if k + 2 >= run.size(): break
				var u3 := Vector2((run[k] as Vector3).x - run[k - 2].x, (run[k] as Vector3).z - run[k - 2].z)
				var v3 := Vector2((run[k + 2] as Vector3).x - run[k].x, (run[k + 2] as Vector3).z - run[k].z)
				if u3.length() < 1e-4 or v3.length() < 1e-4: continue
				var ang := rad_to_deg(u3.angle_to(v3))
				if absf(ang) < 4.0: continue
				var sg := 1 if ang > 0.0 else -1
				if last != 0 and sg != last: flips += 1
				last = sg
			if flips > 1: return "shape: zigzag on the mat at %s" % str(run[0])
		run = []
	# on the bench mat, and not a taut line in the air
	var a0 := l[0]; var b0 := l[l.size() - 1]
	var ex0 := minf(-0.33, minf(a0.x, b0.x) - 0.005); var ex1 := maxf(0.33, maxf(a0.x, b0.x) + 0.005)
	var ez0 := minf(-0.16, minf(a0.z, b0.z) - 0.005); var ez1 := maxf(0.30, maxf(a0.z, b0.z) + 0.005)
	var touch := false
	for e in sm:
		var s4: float = e[1]
		if s4 < 0.016 or total - s4 < 0.016: continue
		var q4: Vector3 = e[0]
		if q4.x < ex0 or q4.x > ex1 or q4.z < ez0 or q4.z > ez1: return "shape: leaves the mat at %s" % str(q4)
		if q4.y <= FLOOR + r + 0.002: touch = true
		elif not touch:
			for sl in CableRoute.cands(grid, AABB(q4, Vector3.ZERO).grow(r + 0.004)):
				# (a lead lying on a laid jumper is not resting: the wire check does not count jumpers as what holds a lead up)
				if not str(sl[1]).begins_with("wire ") and CableRoute.inside(sl, q4, r + 0.003): touch = true; break
	var chord := a0.distance_to(b0)
	if chord > 0.06 and total > chord * 1.03 and not touch: return "shape: floats"
	return ""

## ------------------------------------------------------------------------------------------------ 5. fairing

const FAIR_STEP := 0.002     ## fairing points every 2 mm
const FAIR_ROUND := 0.012    ## the edges of a box are rounded to this radius (the lead's own radius and air come on top)
const FAIR_FIXED := 0.003    ## the first and last 3 mm are the end pieces: they keep their heading
const FAIR_CHECK := [5, 10, 20, 40, 80, 160, 320, 600]   ## rounds after which the curve is verified even with points still flagged (the ends allow no more)
const FAIR_MAX := 600        ## at most this many rounds
const FAIR_GRAVITY := 0.0003  ## a curve that floats is let down this much a round (the mat and the solids hold it up again)

## A curve that kept only a shape fault (a bend a little under 8.5 mm, a kink, a float: no variant of the builder was clean) is faired:
## each round finds the points where the line bends tighter than FAIR_R (a circle through the points 4 mm either side) or turns more than
## FAIR_TURN in 10 mm, moves those points and the three on either side half way to the mean of their neighbours, then pushes the moved points
## out of the solids (as boxes with rounded edges), off the leads laid before, and above the mat. The rest of the curve is not touched. The
## end pieces are held. When no point is flagged the curve is verified; the first clean one is kept. `sag`: a curve that floats is let
## down FAIR_GRAVITY a round everywhere (the mat and the solids hold it up). Deterministic and bounded (FAIR_MAX rounds of a few
## hundred points). Returns the faired line, or [] when none is clean.
const FAIR_R := 0.0095       ## a point where the line bends tighter than this is smoothed
const FAIR_TURN := 52.0      ## ... or where it turns more than this (degrees) within 10 mm
static func fair(line: PackedVector3Array, r: float, grid: Dictionary, own: Array, priors: Array, sag_first := false) -> PackedVector3Array:
	var sag := sag_first
	var sm := _samples(line, FAIR_STEP)
	var n := sm.size()
	if n < 12: return PackedVector3Array()
	var total: float = sm[n - 1][1]
	var P := PackedVector3Array(); P.resize(n)
	for i in n: P[i] = sm[i][0]
	var lo := 0; var hi := n - 1
	while lo < n - 1 and float(sm[lo][1]) < FAIR_FIXED: lo += 1
	while hi > 0 and total - float(sm[hi][1]) < FAIR_FIXED: hi -= 1
	if hi - lo < 4: return PackedVector3Array()
	var ph := _prior_hash(priors)
	var fl := FLOOR + r + 0.0003
	var gr := r + V_MARGIN + 0.0004
	var tail := 0   # rounds run on after a clean count that did not verify
	for round_ in FAIR_MAX:
		var flag := PackedByteArray(); flag.resize(n)
		var nf := 0
		for i in range(maxi(lo, 2), mini(hi, n - 3) + 1):
			var A := P[i - 2]; var B := P[i]; var C := P[i + 2]
			var cr := (B - A).cross(C - A).length()
			var bad := false
			if cr > 1e-12 and (A.distance_to(B) * B.distance_to(C) * C.distance_to(A)) / (2.0 * cr) < FAIR_R: bad = true
			if not bad and i >= 3 and i + 3 < n:
				var u := P[i] - P[i - 3]; var v := P[i + 3] - P[i]
				if u.length() > 1e-4 and v.length() > 1e-4 and rad_to_deg(u.angle_to(v)) > FAIR_TURN: bad = true
			if bad: flag[i] = 1; nf += 1
		if (nf == 0 and not sag) or tail > 0 or FAIR_CHECK.has(round_ + 1) or (sag and round_ % 20 == 19):
			var cand := PackedVector3Array()
			for i in n: if cand.is_empty() or cand[cand.size() - 1].distance_to(P[i]) > 0.0002: cand.append(P[i])
			if cand[cand.size() - 1] != P[n - 1]: cand[cand.size() - 1] = P[n - 1]
			var why := verify(cand, r, grid, own, priors)
			if why == "": return cand
			if _log:
				print("  fair after %d rounds: %s" % [round_, why])
				if round_ == 23 and _dbg == "fair": for i in range(n): print("    P %d s=%.1f %s flag %d" % [i, float(sm[i][1]) * 1000.0, str((P[i] * 1000.0).snapped(Vector3.ONE * 0.1)), flag[i]])
			if not why.begins_with("shape"): return PackedVector3Array()
			if why == "shape: floats" and not sag: sag = true; tail = 0   # smoothing lifted it off what held it: let it down
			elif not sag:
				if tail >= 20: return PackedVector3Array()
				tail += 1
		var Q := P.duplicate()
		var touched := PackedByteArray(); touched.resize(n)
		for i in range(lo, hi + 1):
			var near := sag
			if not near:
				for j in range(maxi(i - 5, 0), mini(i + 5, n - 1) + 1): if flag[j] == 1: near = true; break
			if not near: continue
			var a := maxi(i - 3, 0); var b := mini(i + 3, n - 1)
			var m := Vector3.ZERO
			for j in range(a, b + 1): m += P[j]
			m /= float(b - a + 1)
			Q[i] = P[i].lerp(m, 0.7)
			if sag: Q[i].y -= FAIR_GRAVITY
			touched[i] = 1
		for i in range(lo, hi + 1):
			if touched[i] == 0: continue
			var q := Q[i]
			if q.y < fl: q.y = fl
			var s: float = sm[i][1]
			var in_end := s < OWN_ZONE or total - s < OWN_ZONE
			for _pass in 2:
				var moved := false
				for sl in CableRoute.cands(grid, AABB(q, Vector3.ZERO).grow(gr + 0.002)):
					if in_end and own.has(sl): continue
					if not CableRoute.inside(sl, q, gr): continue
					var xf: Transform3D = sl[2]
					var g: AABB = (sl[3] as AABB).grow(gr)
					if str(sl[1]).begins_with("wire "):   # a laid jumper: the lead goes over it, never under or beside
						var top := _vspan_top(xf, g, q.x, q.z)
						if top > q.y: q.y = top + 0.0001; moved = true
						continue
					var ql: Vector3 = xf * q
					# the box is pushed out of as a box with rounded edges (FAIR_ROUND, less on a thin box): a lead draped over a corner
					# keeps a bend of at least that radius instead of a point
					var rho := minf(FAIR_ROUND, 0.5 * minf(g.size.x, minf(g.size.y, g.size.z)))
					var sh := g.grow(-rho)
					var c := Vector3(clampf(ql.x, sh.position.x, sh.end.x), clampf(ql.y, sh.position.y, sh.end.y), clampf(ql.z, sh.position.z, sh.end.z))
					var dd := ql - c
					var dist := dd.length()
					if dist >= rho: continue
					if dist > 1e-7: ql = c + dd / dist * (rho + 0.0001)
					else:
						var d := [ql.x - g.position.x, g.end.x - ql.x, ql.y - g.position.y, g.end.y - ql.y, ql.z - g.position.z, g.end.z - ql.z]
						var k := 0
						for e in range(1, 6): if float(d[e]) < float(d[k]): k = e
						match k:
							0: ql.x = g.position.x - 0.0001
							1: ql.x = g.end.x + 0.0001
							2: ql.y = g.position.y - 0.0001
							3: ql.y = g.end.y + 0.0001
							4: ql.z = g.position.z - 0.0001
							5: ql.z = g.end.z + 0.0001
					q = xf.affine_inverse() * ql
					moved = true
				if not moved: break
			# and off the leads laid before it (up and over: the nearest sample's direction)
			if not ph.is_empty() and s >= END_FREE and total - s >= END_FREE:
				for _pass in 2:
					var moved2 := false
					var cx := floori(q.x / 0.01); var cz := floori(q.z / 0.01)
					for dz in range(-1, 2):
						for dx in range(-1, 2):
							var lst = ph.get(Vector2i(cx + dx, cz + dz), null)
							if lst == null: continue
							for e in lst:
								var o: Vector3 = e[0]
								var D := float(e[1]) + r + V_GAP + 0.0005
								var dv := q - o
								var dl := dv.length()
								if dl >= D: continue
								q = o + (dv / dl if dl > 1e-6 else Vector3.UP) * D
								moved2 = true
					if not moved2: break
			if q.y < fl: q.y = fl
			Q[i] = q
		P = Q
	return PackedVector3Array()

## the curve as `n` points evenly along it (the rope's points at rest)
static func points(line: PackedVector3Array, n: int) -> PackedVector3Array:
	var cm := PackedFloat32Array(); cm.resize(line.size())
	for i in range(1, line.size()): cm[i] = cm[i - 1] + line[i].distance_to(line[i - 1])
	var tot := cm[cm.size() - 1]
	var out := PackedVector3Array(); out.resize(n)
	var j := 0
	for i in n:
		var s := tot * float(i) / float(n - 1)
		while j < line.size() - 2 and cm[j + 1] < s: j += 1
		var L := cm[j + 1] - cm[j]
		out[i] = line[j].lerp(line[j + 1], clampf((s - cm[j]) / L if L > 1e-9 else 0.0, 0.0, 1.0))
	out[0] = line[0]; out[n - 1] = line[line.size() - 1]
	return out

static func length(line: PackedVector3Array) -> float:
	var t := 0.0
	for i in range(1, line.size()): t += line[i].distance_to(line[i - 1])
	return t
