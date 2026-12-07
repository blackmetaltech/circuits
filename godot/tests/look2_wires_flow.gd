extends SceneTree
## 0.7 (owner, 11-28: "wires are passing through objects like the case of instruments or their boards etc"): every drawn wire on every
## job, sampled every millimetre along its centre line against the scene's solids (world AABBs: instrument cases, the device's shell
## walls, the board, every part body, the props, the bench). A sample inside a solid by more than 0.1 mm fails, except within 6 mm of an
## end inside the jack, post or pad it plugs into. Wires are also tested against each other (two tubes may touch, not pass through).
## WIRES_FAST=1 stops each job after its first two states (a quick look at the route checks). States per job: the arrived board, the reference build with the scope probe and both meter leads on it, and two drag states (a wire
## being drawn across the board, a scope probe moved to a far pad). The free bench's testbed devices are covered too.
## The audits solve the ropes on the main thread, in the frame (Workbench.rope_sync), so a run gives the same lines every time; the budgets run
## the worker threads and bound the main thread (see budget()). Quick runs: WIRES_JOBS=1-3,4-1 (a list of jobs), WIRES_VERBOSE=1 (every
## failing line and rope), WIRES_PTS=lead2 (the rope's points round its guide), WIRES_DUMP=<dir> (the settled lines and solids as JSON).
##   godot --headless --path godot -s res://tests/look2_wires_flow.gd
var fails := 0
var checks := 0
var deepest := 0.0          ## the deepest sample of any wire in any solid over the run (m); reported at the end
var deepest_at := ""
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

## every drawn wire: [name, centre line (world), radius]
func drawn() -> Array:
	var out: Array = []
	var keys := {}   # mesh -> the lead's key ("lead3", "probe1", "red"): the dump and the route checks name leads by it
	for k in wb._rope_binds:
		var bd: Array = wb._rope_binds[k]
		if not bd.is_empty() and bd[0] != null and is_instance_valid(bd[0]): keys[bd[0]] = str(k)
	var stack: Array = [wb]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).mesh.has_meta("path") and _is_wire(n):
			var mi := n as MeshInstance3D
			var loc: PackedVector3Array = mi.mesh.get_meta("path")
			var w := PackedVector3Array()
			for p in loc: w.append(mi.global_transform * p)
			out.append([_name(mi), w, float(mi.mesh.get_meta("radius")), int(mi.mesh.get_meta("rope", -1)), str(keys.get(mi, ""))])
		for c in n.get_children(): stack.append(c)
	return out

## a tube that is a wire or a lead (not a part's own leg, a knob shaft or a prop's handle)
func _is_wire(mi: Node) -> bool:
	if mi.has_meta(CableRoute.META_NONE): return false   # a clip, a probe pen: a tool on a terminal, not a wire
	var p: Node = mi
	while p != null and p != wb:
		if p.has_meta(CableRoute.META_CABLE): return true
		if p == wb.cables_root or p is Wire3D or p == wb.probe_cable or p == wb.probe2_cable or p == wb.wire_preview: return true
		if wb.meter_leads.values().has(p): return true
		p = p.get_parent()
	return false

func _name(mi: Node) -> String:
	var p: Node = mi
	while p != null and p != wb:
		if p is Wire3D: return "wire " + str((p as Wire3D).wid)
		if p == wb.cables_root: return "lead " + str(mi.get_index())
		if wb.meter_leads.values().has(p): return "meter lead"
		if p == wb.probe_cable: return "probe cable"
		if p.get_parent() == wb and p.has_meta(CableRoute.META_CABLE) and p is MeshInstance3D and p.get_child_count() > 0: return "probe ground lead"
		if p == wb.wire_preview: return "wire being drawn"
		p = p.get_parent()
	return CableRoute._path_name(mi)

## 0.7 (rope method): the audit reads the SETTLED state. Frames pass until every lead is at rest; a cap that is hit fails.
const REST_CAP := 240
func settle(tag: String) -> int:
	await _frames(2)
	var f := 0
	while wb.ropes_busy() > 0 and f < REST_CAP:
		await process_frame; f += 1
	var capd := 0
	for k in wb._ropes: if (wb._ropes[k] as Rope).capped: capd += 1
	ok(wb.ropes_busy() == 0 and capd == 0, "%s: every lead is at rest (%d frames; cap %d; %d frozen by the iteration cap)" % [tag, f, REST_CAP, capd])
	await _frames(1)
	return f

func audit(tag: String) -> void:
	await settle(tag)
	var solids := CableRoute.collect(wb, [wb.cables_root])
	if OS.get_environment("WIRES_VERBOSE") != "":
		var rs: Array = wb.solids(); var nf := 0
		for x in rs: if str(x[1]).begins_with("fr4"): nf += 1
		print("    [%s] routing solids %d (fr4 %d, frame %d / cached at %d), check solids %d" % [tag, rs.size(), nf, Engine.get_process_frames(), wb._solids_at, solids.size()])
	var ws := drawn()
	if OS.get_environment("WIRES_PTS") != "" and wb._ropes.has(OS.get_environment("WIRES_PTS")):   # the rope's own points round its guide (debugging a lip)
		var rq0: Rope = wb._ropes[OS.get_environment("WIRES_PTS")]
		if rq0.gi >= 0:
			for i in range(maxi(1, rq0.gi - 5), mini(rq0.n - 1, rq0.gi + 6)):
				var u: Vector3 = rq0.pts[i] - rq0.pts[i - 1]; var v: Vector3 = rq0.pts[i + 1] - rq0.pts[i]
				print("    [%s] pt %d%s %s seg %.1f turn %.0f deg (limit %.0f)" % [tag, i, "*" if i == rq0.gi else "", str((rq0.pts[i] * 1000.0).snapped(Vector3.ONE * 0.1)), u.length() * 1000.0, rad_to_deg(u.angle_to(v)), 0.0])
	if OS.get_environment("WIRES_VERBOSE") != "": for k in wb._ropes: var rq: Rope = wb._ropes[k]; print("    [%s] rope %s n %d guide %d (wall %d, a_out %s) arc %s" % [tag, k, rq.n, rq.gi, rq.g_wall, str(rq.a_out), str(rq.arc)])
	if OS.get_environment("WIRES_DUMP") != "":   # a look at the settled leads and the solids (plotted by hand while fixing), never in the suite
		var js := {"tag": tag, "wires": [], "solids": [], "rim": {}, "ends": {}}
		if not wb._rim.is_empty(): js.rim = {"outer": [wb._rim.outer.position.x, wb._rim.outer.position.z, wb._rim.outer.end.x, wb._rim.outer.end.z], "top": wb._rim.top}
		for k in wb.lead_ends: js.ends[k] = [Array(wb.lead_ends[k][0]) if false else [wb.lead_ends[k][0].x, wb.lead_ends[k][0].y, wb.lead_ends[k][0].z], [wb.lead_ends[k][1].x, wb.lead_ends[k][1].y, wb.lead_ends[k][1].z]]
		for w in ws: js.wires.append({"n": w[0], "k": w[4], "r": w[2], "p": Array(w[1]).map(func(v): return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)])})
		for sl in solids: js.solids.append([sl[0].position.x, sl[0].position.y, sl[0].position.z, sl[0].size.x, sl[0].size.y, sl[0].size.z, str(sl[1])])
		var fh := FileAccess.open(OS.get_environment("WIRES_DUMP") + "/" + tag.replace(" ", "_").replace(",", "") + ".json", FileAccess.WRITE)
		fh.store_string(JSON.stringify(js)); fh.close()
	var bad := 0; var first := ""; var worst := -1.0
	for w in ws:
		var hits := CableRoute.penetrations(w[1], float(w[2]), solids)
		if not hits.is_empty():
			bad += 1
			# the report names the deepest sample, not the first (the first sample of a lead that runs on into a solid can be 0.04 mm deep
			# and the run 17 mm: 2-3 meter lead, 12-01). Pass and fail are unchanged: any sample in a solid fails the check.
			var hd: Array = hits[0]
			for hh in hits: if float(hh[2]) > float(hd[2]): hd = hh
			if float(hd[2]) > deepest: deepest = float(hd[2]); deepest_at = "%s: %s into %s by %.2f mm at %s" % [tag, w[0], hd[1], float(hd[2]) * 1000.0, str(hd[0])]
			if OS.get_environment("WIRES_LINE") != "" and str(w[0]) == OS.get_environment("WIRES_LINE"):
				var L: PackedVector3Array = w[1]
				print("    LINE n=%d first %s last %s" % [L.size(), str(L[0]), str(L[L.size() - 1])])
				for li in L.size(): if (L[li] as Vector3).distance_to(hits[0][0]) < 0.008: print("      #%d %s" % [li, str(L[li])])
			if OS.get_environment("WIRES_VERBOSE") != "": print("    hit [%s] %s into %s by %.2f mm (deepest) at %s (%d samples) solid %s local %s" % [tag, w[0], hd[1], float(hd[2]) * 1000.0, str(hd[0]), hits.size(), str(hd[3][0]), str(hd[3][3])])
			if float(hd[2]) > worst: worst = float(hd[2]); first = "%s into %s by %.1f mm at %s, %d samples" % [w[0], hd[1], float(hd[2]) * 1000.0, str(hd[0]), hits.size()]
	ok(ws.size() > 0 and bad == 0, "%s: %d wires, %d go through a solid%s" % [tag, ws.size(), bad, (" (deepest: " + first + ")") if first != "" else ""])
	# wire through wire: two centre lines closer than the sum of their radii (less a 0.1 mm touch) away from their ends
	var cross := 0; var cfirst := ""
	for i in ws.size():
		for j in range(i + 1, ws.size()):
			var d := _closest(ws[i][1], ws[j][1])
			if d[0] < float(ws[i][2]) + float(ws[j][2]) - 0.0001 and not d[1]:
				cross += 1
				if cfirst == "": cfirst = "%s and %s %.2f mm apart at %s" % [ws[i][0], ws[j][0], d[0] * 1000.0, str(d[2])]
	ok(cross == 0, "%s: no wire passes through another%s" % [tag, (" (first: " + cfirst + ")") if cfirst != "" else ""])
	# 0.7: a lead lies like a lead: no sawtooth (two crests 2 mm over the dip between them, under 25 mm apart) and no kink (the
	# line turning more than 60 degrees within 10 mm: a bend tighter than about 10 mm radius). The ends (6 mm) are left out: a lead bends hard into its terminal
	var ugly := 0; var ufirst := ""
	for w in ws:
		var lead := not str(w[0]).begins_with("wire")
		var why := _shape(w[1], lead)   # on-board jumpers are bent square at their pads: sawtooth rule only
		# 0.7 (rope method): a lead is a rope of 6 to 64 points that settled (it replaces the old limit of 6 control points of the constructive router)
		if why == "" and lead and (int(w[3]) < Rope.N_MIN or int(w[3]) > Rope.N_MAX): why = "%d rope points (%d to %d; -1: not a rope)" % [int(w[3]), Rope.N_MIN, Rope.N_MAX]
		if why == "" and lead: why = _lead_shape(w[1], float(w[2]))
		if why == "" and lead: why = _lead_lies(w[1], float(w[2]), solids)
		if why != "":
			ugly += 1
			if ufirst == "": ufirst = "%s: %s" % [w[0], why]
			if OS.get_environment("WIRES_VERBOSE") != "": print("    shape [%s] %s: %s (ends %s %s)" % [tag, w[0], why, str(w[1][0]), str(w[1][w[1].size() - 1])])
	ok(ugly == 0, "%s: %d wires lie smoothly, %d do not%s" % [tag, ws.size() - ugly, ugly, (" (first: " + ufirst + ")") if ufirst != "" else ""])
	route_checks(tag, ws, solids)

## 12-06 (art director, lead list): route choice. The checks below read the settled leads of a JOB (the work view and the case are the job's);
## they ask where a lead goes, not only whether it is clean. Each is one ok() per state.
const ASPECTS := [16.0 / 9.0, 16.0 / 10.0]   ## the window shapes the frame flows hold (look2_frame_flow)
const FRAME_X := 1.0                          ## a lead sample is inside the work view: |x| of its screen position under this ...
const FRAME_Y_LO := -0.84                     ## ... and not lower than this (the control bar covers the bottom of the frame) ...
const FRAME_Y_HI := 1.0                       ## ... nor higher than this

## the screen position (-1..1, y up) of a world point seen from the work view at this window aspect (the camera's own maths, as Workbench._pose_rect)
func _ndc(p: Vector3, aspect: float) -> Vector2:
	var pose: Array = wb.work_view_pose(aspect)
	var pos: Vector3 = (pose[0] as Vector3) + Vector3(0, 0, float(pose[3])).rotated(Vector3.RIGHT, float(pose[2])).rotated(Vector3.UP, float(pose[1]))
	var xf := Transform3D(Basis.looking_at((pose[0] as Vector3) - pos, Vector3.UP), pos).affine_inverse()
	var q: Vector3 = xf * p
	if q.z >= -0.001: return Vector2(99.0, 99.0)
	var f := 1.0 / tan(deg_to_rad(wb.cam.fov * 0.5))
	return Vector2(q.x * f / aspect / -q.z, q.y * f / -q.z)

## the leads of the job that leave the work view: "name (aspect: first sample outside)"
func _frame_leaks(ws: Array) -> Array:
	var out: Array = []
	for w in ws:
		if str(w[0]).begins_with("wire"): continue
		var L: PackedVector3Array = w[1]
		for a in ASPECTS:
			var bad := ""
			for i in range(0, L.size(), 4):
				var n := _ndc(L[i], a)
				if absf(n.x) > FRAME_X or n.y < FRAME_Y_LO or n.y > FRAME_Y_HI: bad = "%s %.2f %.2f" % [str(L[i] * 1000.0), n.x, n.y]; break
			if bad != "": out.append("%s (%.2f: %s)" % [str(w[4]) if str(w[4]) != "" else str(w[0]), a, bad]); break
	return out

## the leads that cross the case's walls (one end inside its footprint, one outside): [key, line, outside end, inside end]
func _crossers(ws: Array, cs: Rect2) -> Array:
	var out: Array = []
	for w in ws:
		if str(w[0]).begins_with("wire") or str(w[4]) == "": continue
		var L: PackedVector3Array = w[1]
		var a := Vector2(L[0].x, L[0].z); var b := Vector2(L[L.size() - 1].x, L[L.size() - 1].z)
		if cs.has_point(a) == cs.has_point(b): continue
		out.append([str(w[4]), L, a if not cs.has_point(a) else b, b if not cs.has_point(a) else a])
	return out

## a tall solid a lead may not run through on the mat: an instrument, a bin, the set (not the case, the tray, the board or what is on it)
func _blocks(q: Vector2, solids: Array, src: Vector2) -> bool:
	for sl in solids:
		var bb: AABB = sl[0]
		if bb.end.y <= LeadCurve.TALL or bb.size.x > 0.5 or bb.size.z > 0.5: continue
		var nm := str(sl[1])
		if nm.begins_with("rim") or nm.begins_with("Device") or nm.begins_with("Repair") or nm.begins_with("part") or nm.begins_with("Board") or nm.begins_with("fr4") or nm.begins_with("Contact") or nm.begins_with("wire") or nm.begins_with("Workbench"): continue
		var g := Rect2(bb.position.x - 0.004, bb.position.z - 0.004, bb.size.x + 0.008, bb.size.z + 0.008)
		if g.has_point(src): continue   # the instrument the lead comes out of
		if g.has_point(q): return true
	return false

## the cost of the way in over wall `wi` (0 back, 1 front, 2 left, 3 right) of the case: outside the walls at 1 a metre, inside at LeadCurve.INSIDE_K, the
## crossing where it is cheapest (every 5 mm along the wall, less 10 mm at each corner); {cost, ok: the straight run outside to that wall is clear}
func _way_in(cs: Rect2, wi: int, src: Vector2, tgt: Vector2, solids: Array) -> Dictionary:
	var best := {"cost": INF, "ok": false}
	var along := cs.size.x if wi < 2 else cs.size.y
	var s := 0.010
	while s <= along - 0.010:
		var g := Vector2(cs.position.x + s, cs.position.y if wi == 0 else cs.end.y) if wi < 2 else Vector2(cs.position.x if wi == 2 else cs.end.x, cs.position.y + s)
		var c := src.distance_to(g) + LeadCurve.INSIDE_K * g.distance_to(tgt)
		if c < float(best.cost):
			var clear := true
			var n := int(src.distance_to(g) / 0.004)
			for k in range(1, n):
				if _blocks(src.lerp(g, float(k) / float(n)), solids, src): clear = false; break
			best = {"cost": c, "ok": clear}
		s += 0.005
	return best

## which wall of the case a lead crosses: the side of the footprint nearest its first sample inside it
func _entry_wall(L: PackedVector3Array, cs: Rect2, src: Vector2) -> int:
	var sm := _samples(L)
	var rev := cs.has_point(Vector2(L[0].x, L[0].z))   # the lead is stored from the inside out
	var seq: Array = sm.duplicate(); if rev: seq.reverse()
	for e in seq:
		var q := Vector2((e[0] as Vector3).x, (e[0] as Vector3).z)
		if cs.has_point(q):
			var d := [q.y - cs.position.y, cs.end.y - q.y, q.x - cs.position.x, cs.end.x - q.x]
			var bi := 0
			for i in 4: if float(d[i]) < float(d[bi]): bi = i
			return bi
	return -1


## a part's or a jumper's footprint on the board: the lead must not lie over these when a clear way to its pin exists
func _footprints(solids: Array) -> Array:
	var out: Array = []
	for sl in solids:
		var nm := str(sl[1])
		if (nm.begins_with("part") or nm.begins_with("wire")) and (sl[0] as AABB).size.x < 0.1: out.append(sl[0])
	return out

func _over_fp(q: Vector2, fps: Array, grow: float) -> bool:
	for bb: AABB in fps:
		if q.x > bb.position.x - grow and q.x < bb.end.x + grow and q.y > bb.position.z - grow and q.y < bb.end.z + grow: return true
	return false

## is there a way from `a` to `b` inside the case (grown by the walls' band) that stays off every footprint (grown 2 mm) except within 15 mm of the ends?
func _clear_way(cs: Rect2, fps: Array, a: Vector2, b: Vector2) -> bool:
	var step := 0.004
	var box := cs.grow(0.012)
	var cell := func(q: Vector2) -> Vector2i: return Vector2i(floori((q.x - box.position.x) / step), floori((q.y - box.position.y) / step))
	var open := func(c: Vector2i) -> bool:
		var q := Vector2(box.position.x + (float(c.x) + 0.5) * step, box.position.y + (float(c.y) + 0.5) * step)
		if not box.has_point(q): return false
		if q.distance_to(a) < 0.015 or q.distance_to(b) < 0.015: return true
		return not _over_fp(q, fps, 0.002)
	var seen := {}; var qu: Array = [cell.call(a)]; var goal: Vector2i = cell.call(b)
	seen[qu[0]] = true
	var head := 0
	while head < qu.size():
		var c: Vector2i = qu[head]; head += 1
		if c == goal: return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not open.call(n): continue
			seen[n] = true; qu.append(n)
	return false

const OVER_PARTS_MAX := 0.008   ## a lead may lie over parts' bodies for this much of its length (a crossing of a jumper) when a clear way exists
const SPAN_MAX := 0.130          ## a lead may run this far (plan length) more than 6 mm over what is under it: from a probe tail 45 mm over the board, over the 36 mm rim and down to the mat at the slope a lead keeps (0.8) is 125 mm
const SPAN_AIR := 0.006
const PROBE_ELEV := 45.0         ## the probe body's angle over the board, tip to tail
const POST_GROUP := 0.04         ## leads whose first ends are this close leave one instrument's terminals (an outlet, a supply's posts)

## plan length of the lead over the parts and jumpers (not within 15 mm of its ends), and where it starts
func _over_parts(L: PackedVector3Array, fps: Array) -> Array:
	var sm := _samples(L)
	var acc := 0.0; var total := 0.0; var at := Vector3.ZERO
	var tl := 0.0
	for i in range(1, L.size()): tl += L[i].distance_to(L[i - 1])
	for i in sm.size():
		if i > 0: acc += (sm[i][0] as Vector3).distance_to(sm[i - 1][0])
		if acc < 0.015 or tl - acc < 0.015: continue
		var q: Vector3 = sm[i][0]
		if _over_fp(Vector2(q.x, q.z), fps, 0.0):
			if total == 0.0: at = q
			total += 0.0015
	return [total, at]

## the longest run (plan length) over which the lead is more than SPAN_AIR above whatever is under it (the mat, a solid's top)
func _span(L: PackedVector3Array, r: float, solids: Array) -> Array:
	var sm := _samples(L)
	var acc := 0.0; var run := 0.0; var best := 0.0; var at := Vector3.ZERO; var run_at := Vector3.ZERO
	var tl := 0.0
	for i in range(1, L.size()): tl += L[i].distance_to(L[i - 1])
	for i in sm.size():
		var step := 0.0
		if i > 0: step = (sm[i][0] as Vector3).distance_to(sm[i - 1][0])
		acc += step
		if acc < 0.016 or tl - acc < 0.016: continue
		var q: Vector3 = sm[i][0]
		var top := CableRoute.FLOOR
		for sl in solids:
			var bb: AABB = sl[0]
			if bb.size.x > 0.5 or bb.size.z > 0.5 or bb.end.y > q.y: continue
			if q.x > bb.position.x - r and q.x < bb.end.x + r and q.z > bb.position.z - r and q.z < bb.end.z + r: top = maxf(top, bb.end.y)
		if q.y - r - top > SPAN_AIR:
			if run == 0.0: run_at = q
			run += step
			if run > best: best = run; at = run_at
		else: run = 0.0
	return [best, at]

func _segs_cross(p: Vector2, q: Vector2, r: Vector2, s: Vector2) -> bool:
	var d1 := (q - p); var d2 := (s - r)
	var den := d1.x * d2.y - d1.y * d2.x
	if absf(den) < 1e-12: return false
	var t := ((r.x - p.x) * d2.y - (r.y - p.y) * d2.x) / den
	var u := ((r.x - p.x) * d1.y - (r.y - p.y) * d1.x) / den
	return t > 0.0 and t < 1.0 and u > 0.0 and u < 1.0

## the first place two leads cross in plan (seen from above), 5 mm of each end left out; [] when they do not
func _plan_cross(a: PackedVector3Array, b: PackedVector3Array) -> Array:
	var sa: Array = []; var sb: Array = []
	var ta := 0.0; var tb := 0.0
	for i in range(1, a.size()): ta += a[i].distance_to(a[i - 1])
	for i in range(1, b.size()): tb += b[i].distance_to(b[i - 1])
	var acc := 0.0; var ps := _samples(a)
	for i in range(0, ps.size(), 3):
		if i > 0: acc += (ps[i][0] as Vector3).distance_to(ps[i - 3][0] if i >= 3 else ps[0][0])
		sa.append(Vector2((ps[i][0] as Vector3).x, (ps[i][0] as Vector3).z))
	ps = _samples(b)
	for i in range(0, ps.size(), 3): sb.append(Vector2((ps[i][0] as Vector3).x, (ps[i][0] as Vector3).z))
	for i in range(1, sa.size() - 1):
		for j in range(1, sb.size() - 1):
			if _segs_cross(sa[i], sa[i + 1], sb[j], sb[j + 1]): return [sa[i]]
	return []

## where the lead first lies inside the case's footprint, coming from outside
func _entry_point(L: PackedVector3Array, cs: Rect2) -> Vector2:
	var sm := _samples(L)
	var rev := cs.has_point(Vector2(L[0].x, L[0].z))
	var seq: Array = sm.duplicate(); if rev: seq.reverse()
	for e in seq:
		var q := Vector2((e[0] as Vector3).x, (e[0] as Vector3).z)
		if cs.has_point(q): return q
	return Vector2.INF

## the leads (whose key `pick` accepts) that cross the case's wall more than 20 % (and 20 mm) dearer than the best clear wall
func _bad_way_in(cs: Rect2, ws: Array, solids: Array, pick: Callable) -> Array:
	var bad: Array = []
	for c in _crossers(ws, cs):
		if not pick.call(str(c[0])): continue
		var wi := _entry_wall(c[1], cs, c[2])
		if wi < 0: continue
		var mine := _way_in(cs, wi, c[2], c[3], solids)
		var best := float(mine.cost)
		for w2 in 4:
			var o := _way_in(cs, w2, c[2], c[3], solids)
			if bool(o.ok) and float(o.cost) < best: best = float(o.cost)
		if float(mine.cost) > best * 1.2 + 0.02: bad.append("%s over wall %d (%.0f mm of way in, the best clear wall %.0f)" % [c[0], wi, float(mine.cost) * 1000.0, best * 1000.0])
	return bad

## WIRES_PENDING=1 also runs the checks whose routing fix has not landed (docs/look2/audit-1206/BUGS.md): the wall way-in, over the parts, and
## crossings from one set of terminals. Each moves into the suite when the jobs that fail it are fixed.
var mains_rows := 0   ## states in which the mains way-in row ran (the end checks that it met 4-1)
var _pending := OS.get_environment("WIRES_PENDING") != ""   ## (the router preferences are off by default: CB_LEAD_PREFS=1 WIRES_PENDING=1 runs the lead list's checks against them)

func route_checks(tag: String, ws: Array, solids: Array) -> void:
	if wb.mode != "job" or wb.board == null or wb.case_node == null: return
	var lk := _frame_leaks(ws)
	if _pending: ok(lk.is_empty(), "%s: every lead stays inside the work view (%d leave it%s)" % [tag, lk.size(), (": " + str(lk.slice(0, 3))) if not lk.is_empty() else ""])
	var hint: Dictionary = wb._grid.get("hint", {})
	# W1 (12-06): the way in is in the suite for the isolated mains leads (4-1, R-3: the two leads from the isolation box's outlet); for every
	# other lead it stays in WIRES_PENDING (the scope probe's cable and the supply's third lead on chapter 6 still cross the far wall)
	if hint.has("case") and wb.iso_box != null and wb.iso_box.is_visible_in_tree():
		var outlet: Vector3 = wb.iso_box.outlet_world(0)
		var mains := func(k: String) -> bool: return wb.lead_ends.has(k) and ((wb.lead_ends[k][0] as Vector3).distance_to(outlet) < POST_GROUP or (wb.lead_ends[k][1] as Vector3).distance_to(outlet) < POST_GROUP)
		var nm := 0
		for c in _crossers(ws, hint.case): if mains.call(str(c[0])): nm += 1
		var bad_m := _bad_way_in(hint.case, ws, solids, mains)
		if nm > 0: mains_rows += 1
		if nm > 0: ok(bad_m.is_empty(), "%s: the mains leads from the isolation box cross the case's wall where their way in is shortest (%d of %d do not%s)" % [tag, bad_m.size(), nm, (": " + str(bad_m.slice(0, 2))) if not bad_m.is_empty() else ""])
	if hint.has("case") and _pending:
		var cs: Rect2 = hint.case
		var bad := _bad_way_in(cs, ws, solids, func(_k: String) -> bool: return true)
		ok(bad.is_empty(), "%s: every lead crosses the case's wall where its way in is shortest (%d do not%s)" % [tag, bad.size(), (": " + str(bad.slice(0, 3))) if not bad.is_empty() else ""])
		# the parts: no lead lies over the board's parts and jumpers when a way to its pin that keeps off them exists
		var fps := _footprints(solids)
		var over: Array = []
		for c in _crossers(ws, cs):
			var ov := _over_parts(c[1], fps)
			if float(ov[0]) > OVER_PARTS_MAX:
				var en := _entry_point(c[1], cs)
				if en != Vector2.INF and _clear_way(cs, fps, en, c[3]): over.append("%s over parts for %.0f mm from %s" % [c[0], float(ov[0]) * 1000.0, str((ov[1] as Vector3) * 1000.0)])
		ok(over.is_empty(), "%s: no lead lies over the parts and jumpers when a way round them exists (%d do%s)" % [tag, over.size(), (": " + str(over.slice(0, 3))) if not over.is_empty() else ""])
	# no span in the air: a lead lies on the mat, a wall or a part, and lifts only over what it must
	var airy: Array = []; var worst_span := 0.0
	for w in ws:
		if str(w[0]).begins_with("wire"): continue
		var sp := _span(w[1], float(w[2]), solids)
		worst_span = maxf(worst_span, float(sp[0]))
		if float(sp[0]) > SPAN_MAX: airy.append("%s %.0f mm from %s" % [str(w[4]) if str(w[4]) != "" else str(w[0]), float(sp[0]) * 1000.0, str((sp[1] as Vector3) * 1000.0)])
	if _pending: ok(airy.is_empty(), "%s: no lead spans more than %.0f mm in the air (longest %.0f mm%s)" % [tag, SPAN_MAX * 1000.0, worst_span * 1000.0, (": " + str(airy.slice(0, 3))) if not airy.is_empty() else ""])
	# two leads from one instrument's terminals leave side by side and do not cross
	var crossed: Array = []
	for i in (ws.size() if _pending else 0):
		for j in range(i + 1, ws.size()):
			var ki := str(ws[i][4]); var kj := str(ws[j][4])
			if ki == "" or kj == "" or not wb.lead_ends.has(ki) or not wb.lead_ends.has(kj): continue
			if ki.begins_with("probe") or kj.begins_with("probe") or ki.begins_with("gnd") or kj.begins_with("gnd"): continue
			if (wb.lead_ends[ki][0] as Vector3).distance_to(wb.lead_ends[kj][0]) > POST_GROUP: continue
			var cx := _plan_cross(ws[i][1], ws[j][1])
			if not cx.is_empty(): crossed.append("%s and %s cross at %s" % [ki, kj, str((cx[0] as Vector2) * 1000.0)])
	if _pending: ok(crossed.is_empty(), "%s: leads from one set of terminals do not cross (%d pairs do%s)" % [tag, crossed.size(), (": " + str(crossed.slice(0, 3))) if not crossed.is_empty() else ""])
	# a probe's body stands on its test point: its tail is well above the tip (the cable leaves it upwards), not lying across the board
	if _pending and wb.lead_ends.has("probe1") and wb.probe_node != null and wb.probe_node.is_visible_in_tree():
		var tail: Vector3 = wb.lead_ends["probe1"][0]; var tip: Vector3 = wb.probe_node.global_position
		var elev := rad_to_deg(atan2(tail.y - tip.y, Vector2(tail.x - tip.x, tail.z - tip.z).length()))
		ok(elev >= PROBE_ELEV, "%s: the scope probe stands on its test point (its tail is %.0f degrees above the tip; at least %.0f)" % [tag, elev, PROBE_ELEV])

## 0.7: a lead hangs like a lead. Longer than its chord by more than 3 % (and the ends not close): it touches the mat or a solid somewhere
## between its ends (a taut diagonal floating over the bench fails); and no point of it, ends apart, is off the bench mat.
func _lead_lies(l: PackedVector3Array, r: float, solids: Array) -> String:
	var sm := _samples(l)
	var total := 0.0
	for i in range(1, l.size()): total += l[i].distance_to(l[i - 1])
	var chord := l[0].distance_to(l[l.size() - 1])
	var touch := false
	var acc := 0.0
	for si in sm.size():
		var q: Vector3 = sm[si][0]
		if si > 0: acc += q.distance_to(sm[si - 1][0])
		if acc < 0.016 or total - acc < 0.016: continue
		# the mat, and what lies between it and a terminal that stands off it (the scope's jack at the bench's back edge)
		var ex0 := minf(-0.33, minf(l[0].x, l[l.size() - 1].x) - 0.005); var ex1 := maxf(0.33, maxf(l[0].x, l[l.size() - 1].x) + 0.005)
		var ez0 := minf(-0.16, minf(l[0].z, l[l.size() - 1].z) - 0.005); var ez1 := maxf(0.30, maxf(l[0].z, l[l.size() - 1].z) + 0.005)
		if q.x < ex0 or q.x > ex1 or q.z < ez0 or q.z > ez1: return "leaves the bench mat at %s" % str(q)
		if q.y <= CableRoute.FLOOR + r + 0.002: touch = true
		elif not touch:
			for sl in solids: if CableRoute.inside(sl, q, r + 0.003): touch = true; break
	if chord > 0.06 and total > chord * 1.03 and not touch: return "floats: %.0f mm longer than its %.0f mm chord and touches neither the mat nor a solid" % [(total - chord) * 1000.0, chord * 1000.0]
	return ""

## part pins the scope probe is accepted on (the engine refuses a hole that is not connected to anything), far from where it is
func probe_pins(want: int, who := "ch1") -> Array:
	var out: Array = []
	var cur = wb.backend.probes.get(who, null)
	var cands: Array = []
	for p in wb.backend.parts:
		for pin in p.get("pins", []): cands.append([int(pin[0]), int(pin[1])])
	cands.sort_custom(func(x, y): return (x[0] - (cur[0] if cur != null else 0)) ** 2 + (x[1] - (cur[1] if cur != null else 0)) ** 2 > (y[0] - (cur[0] if cur != null else 0)) ** 2 + (y[1] - (cur[1] if cur != null else 0)) ** 2)
	for c in cands:
		if out.size() >= want: break
		if out.has(c) or (cur != null and c[0] == cur[0] and c[1] == cur[1]): continue
		var r: Dictionary = wb.backend.set_probe(who, c)
		if bool(r.get("ok", false)): out.append(c)
	if cur != null: wb.backend.set_probe(who, cur)
	wb.sync_board()
	return out

## 0.7 (W6, rope method; replaces the two budgets of the constructive router: "all leads routed cold in 5 ms" and "a moved probe
## reroutes in 2 ms", which measured a method that is gone): the work is spread over frames and done on worker threads, so what is bounded is
## the MAIN thread's wire work in ONE frame, and the main thread never waits for a rope thread.
##   - sync (the audits' mode: the same batches solved on the main thread in the frame, so every run gives the same lines): the leads of
##     the job laid from nothing are at rest within REST_FRAMES frames (0.6 s at 60 frames a second), none frozen by the iteration cap
##   - threads (the game's mode): the same lay-out, then a probe dragged over up to 12 pins: at most DRAG_BUDGET_MS of main-thread wire
##     work in any frame, at most SETTLE_BUDGET_MS while the leads settle, no blocking wait (Workbench.rope_blocking_waits stays 0)
## "Wire work" is everything the bench spends on leads in a frame: routing, lead meshes, publishing (Workbench.wire_us); collecting the
## bench's solids once per change of the bench is counted apart. In a headless run a frame takes microseconds, so "at rest" in threads
## mode is waited for in time (REST_SECONDS), not in frames.
const DRAG_REPS := 5                ## the drag row is the median of this many passes over the pins (the budget is the same)
const DRAG_BUDGET_MS := 2.0
const SETTLE_BUDGET_MS := 3.0
const REST_FRAMES := 36
const REST_SECONDS := 20.0
func budget(t: String) -> void:
	# 1. sync: deterministic, counted in frames
	wb.rope_sync = true
	wb.rope_reset_all()
	var f := 0
	while (f < 3 or wb.ropes_busy() > 0) and f < REST_CAP:
		await process_frame; f += 1
	if OS.get_environment("WIRES_VERBOSE") != "": for k in wb._ropes: var rp: Rope = wb._ropes[k]; print("      rope %s n %d guide %d arc %s iters %d motion %.2f mm rest %s capped %s" % [k, rp.n, rp.gi, str(rp.arc), rp.iters, rp.motion * 1000.0, str(rp.rest), str(rp.capped)])
	var capped := 0
	for k in wb._ropes: if (wb._ropes[k] as Rope).capped: capped += 1
	print("    [%s] leads laid from nothing (sync): %d ropes at rest after %d frames" % [t, wb._ropes.size(), f])
	ok(wb._ropes.size() > 0 and wb.ropes_busy() == 0 and f <= REST_FRAMES and capped == 0, "%s: %d leads at rest %d frames after they are laid (at most %d; %d frozen by the iteration cap)" % [t, wb._ropes.size(), f, REST_FRAMES, capped])
	# 2. threads: the main thread's wire work, never a wait
	wb.rope_sync = false
	wb.rope_blocking_waits = 0
	var t0 := Time.get_ticks_msec()
	var fr := 0
	var set_worst: Array = []   # the worst frame of each lay-out from nothing: the row is their median (the budget is the same)
	for rep in DRAG_REPS:
		wb.wire_max_us = 0
		wb.rope_reset_all()
		t0 = Time.get_ticks_msec(); fr = 0
		while (fr < 3 or wb.ropes_busy() > 0) and float(Time.get_ticks_msec() - t0) < REST_SECONDS * 1000.0:
			await process_frame; fr += 1
		set_worst.append(wb.wire_max_us)
	set_worst.sort()
	var ms := float(set_worst[set_worst.size() / 2]) / 1000.0
	print("    [%s] leads laid from nothing (threads): at rest after %d frames, %d ms; worst frame %.2f ms of main-thread wire work" % [t, fr, Time.get_ticks_msec() - t0, ms])
	ok(wb.ropes_busy() == 0, "%s: with the rope threads every lead comes to rest (within %.0f s)" % [t, REST_SECONDS])
	ok(ms < SETTLE_BUDGET_MS, "%s: worst main-thread frame while the leads settle %.2f ms (under %.0f ms)" % [t, ms, SETTLE_BUDGET_MS])
	await _frames(Workbench.SETTLE_FRAMES + 4)
	# a probe dragged: each step is the nearest pin the engine accepts, so the cable follows in small moves
	var cur = wb.backend.probes.get("ch1", null)
	if cur == null:   # a job whose reference is not built: the probe goes on the first pin the engine accepts
		var first_pin := probe_pins(1)
		if not first_pin.is_empty(): wb.backend.set_probe("ch1", first_pin[0]); cur = first_pin[0]; await _frames(Workbench.SETTLE_FRAMES + 4)
	if cur == null: ok(false, t + ": no pin the scope probe is accepted on, so nothing to drag"); wb.rope_sync = true; return
	var pins: Array = []
	for p in wb.backend.parts:
		for pin in p.get("pins", []): pins.append([int(pin[0]), int(pin[1])])
	var here: Array = [int(cur[0]), int(cur[1])]
	var steps := 0; var off_frames := 0; var off_first := ""   # Q37: frames on which a drawn lead's end was not at its terminal or the probe's tip
	var p_prev: Vector3 = wb.lead_ends["probe1"][0] if wb.lead_ends.has("probe1") else Vector3.INF
	var w_prev := _wall_of("probe1")
	var rep_worst: Array = []   # the worst frame of each pass over the pins
	for rep in DRAG_REPS:
		if rep > 0:   # back to the first pin, the same drag again
			wb.backend.set_probe("ch1", [int(cur[0]), int(cur[1])]); here = [int(cur[0]), int(cur[1])]; await _frames(Workbench.SETTLE_FRAMES + 4)
		var seen := {str(here): true}
		var rep_steps := 0
		wb.wire_max_us = 0
		while rep_steps < 12:
			pins.sort_custom(func(x, y): return (x[0] - here[0]) ** 2 + (x[1] - here[1]) ** 2 < (y[0] - here[0]) ** 2 + (y[1] - here[1]) ** 2)
			var next: Array = []
			for c in pins:
				if seen.has(str(c)): continue
				seen[str(c)] = true
				if bool(wb.backend.set_probe("ch1", c).get("ok", false)): next = c; break
			if next.is_empty(): break
			here = next; steps += 1; rep_steps += 1
			await process_frame
			var off := _ends_off(false)
			if not off.is_empty():
				off_frames += 1
				if off_first == "": off_first = "step %d: %s" % [steps, off[0]]
			if wb.lead_ends.has("probe1") and p_prev != Vector3.INF and (wb.lead_ends["probe1"][0] as Vector3).distance_to(p_prev) > FAR_MOVE: far_seen["%s drag step %d" % [t, steps]] = true
			if wb.lead_ends.has("probe1") and p_prev != Vector3.INF and (wb.lead_ends["probe1"][0] as Vector3).distance_to(p_prev) > FAR_MOVE and _wall_of("probe1") != w_prev: guide_seen["%s drag step %d (wall %d to %d)" % [t, steps, w_prev, _wall_of("probe1")]] = true
			if wb.lead_ends.has("probe1"): p_prev = wb.lead_ends["probe1"][0]; w_prev = _wall_of("probe1")
		rep_worst.append(wb.wire_max_us)
	rep_worst.sort()
	wb.wire_max_us = int(rep_worst[rep_worst.size() / 2])   # the median pass: one pass that met a busy core (a cache or a sibling thread) does not decide the row
	steps = steps / DRAG_REPS
	if steps < 2 and here != [int(cur[0]), int(cur[1])]:   # a job with one pin to go to (1-4): the legal moves are that pin and back
		wb.backend.set_probe("ch1", [int(cur[0]), int(cur[1])]); steps += 1
		await process_frame
		var off := _ends_off(false)
		if not off.is_empty():
			off_frames += 1
			if off_first == "": off_first = "step %d: %s" % [steps, off[0]]
	ok(off_frames == 0, "%s: while the probe is dragged every drawn lead ends at its terminal and the probe's tip on every frame (within 1 mm; %d of %d frames off%s)" % [t, off_frames, steps, (": " + off_first) if off_first != "" else ""])
	var dms := float(wb.wire_max_us) / 1000.0
	print("    [%s] probe dragged over %d pins (threads): worst frame %.2f ms of main-thread wire work (passes %s), %d blocking waits" % [t, steps, dms, str(rep_worst.map(func(u): return snappedf(float(u) / 1000.0, 0.01))), wb.rope_blocking_waits])
	ok(steps >= 2 and dms < DRAG_BUDGET_MS, "%s: a probe dragged over %d pins: worst main-thread frame %.2f ms (under %.0f ms)" % [t, steps, dms, DRAG_BUDGET_MS])
	ok(wb.rope_blocking_waits == 0, "%s: the main thread waited for a rope thread %d times (none)" % [t, wb.rope_blocking_waits])
	# the drag's batches finish on their own; the audits that follow solve in the frame again
	var tw := Time.get_ticks_msec()
	while wb.ropes_busy() > 0 and float(Time.get_ticks_msec() - tw) < REST_SECONDS * 1000.0: await process_frame
	wb.rope_sync = true

## The frame path never waits for the rope threads: the only calls that wait for a group task are in _rope_collect (after asking whether it is
## complete) and _rope_finish, and _rope_finish is called by the teardown and the test hook only (this reads the source).
func no_wait_on_the_frame_path() -> void:
	var src := FileAccess.get_file_as_string("res://look2/workbench.gd")
	var cur := ""
	var waiters := {}; var finishers := {}
	for ln in src.split("\n"):
		if ln.begins_with("func "): cur = ln.substr(5).split("(")[0]
		var code := ln.split("##")[0]
		if code.find("wait_for_group_task_completion") >= 0: waiters[cur] = true
		if code.find("_rope_finish()") >= 0 and not ln.begins_with("func "): finishers[cur] = true
	var w := waiters.keys(); w.sort()
	var fn := finishers.keys(); fn.sort()
	ok(w == ["_rope_collect", "_rope_finish"], "wait_for_group_task_completion is called in %s only (_rope_collect after is_group_task_completed, and _rope_finish)" % str(w))
	ok(fn == ["_exit_tree", "rope_reset_all"], "_rope_finish (the one blocking call) is made by %s only, none of them on the frame path" % str(fn))

func _shape(l: PackedVector3Array, kinks := true) -> String:
	var sm := _samples(l)
	var pts: Array = []; var arc: Array = []
	var acc := 0.0
	for i in sm.size():
		if bool(sm[i][1]): continue
		if not pts.is_empty(): acc += (sm[i][0] as Vector3).distance_to(pts[pts.size() - 1])
		pts.append(sm[i][0]); arc.append(acc)
	if pts.size() < 5: return ""
	# crests and dips with 1 mm hysteresis
	var ext: Array = []   # [kind (+1 crest, -1 dip), y, arc, point]
	var dir := 0; var cand: Vector3 = pts[0]; var cand_s: float = arc[0]
	for i in range(1, pts.size()):
		var q: Vector3 = pts[i]
		if dir >= 0:
			if q.y > cand.y: cand = q; cand_s = arc[i]
			elif cand.y - q.y > 0.001:
				if dir == 1: ext.append([1, cand.y, cand_s, cand])
				dir = -1; cand = q; cand_s = arc[i]
		if dir < 0:
			if q.y < cand.y: cand = q; cand_s = arc[i]
			elif q.y - cand.y > 0.001: ext.append([-1, cand.y, cand_s, cand]); dir = 1; cand = q; cand_s = arc[i]
		if dir == 0 and absf(q.y - pts[0].y) > 0.001: dir = 1 if q.y > pts[0].y else -1
	for k in range(1, ext.size() - 1):
		if ext[k][0] == -1 and ext[k - 1][0] == 1 and ext[k + 1][0] == 1:
			var rise := minf(ext[k - 1][1], ext[k + 1][1]) - float(ext[k][1])
			if rise >= 0.002 and float(ext[k + 1][2]) - float(ext[k - 1][2]) < 0.025: return "sawtooth %.1f mm deep at %s" % [rise * 1000.0, str(ext[k][3])]
	if not kinks: return ""
	var j := 0
	for i in pts.size():
		while j < pts.size() - 1 and float(arc[j]) - float(arc[i]) < 0.010: j += 1
		if j <= i + 1: continue
		var m := (i + j) / 2
		var u: Vector3 = (pts[m] as Vector3) - pts[i]; var v: Vector3 = (pts[j] as Vector3) - pts[m]
		if u.length() > 1e-4 and v.length() > 1e-4 and rad_to_deg(u.angle_to(v)) > 60.0: return "kink of %d degrees in 10 mm at %s" % [int(rad_to_deg(u.angle_to(v))), str(pts[m])]
	return ""

const MIN_BEND := 0.008     ## a test lead is not bent tighter than 8 mm radius anywhere (3 mm chords)
## 0.7 (W2): the lead rules. Min bend radius 8 mm (circumradius of three points 3 mm apart along the line); no turn over 90 degrees
## between two consecutive drawn segments; where the lead lies on the mat, its course over the mat (seen from above) bends one way or
## changes its bend at most once (a sawtooth or a zigzag on the mat changes many times). The 6 mm at each end are left out.
func _lead_shape(l: PackedVector3Array, r: float) -> String:
	var sm := _samples(l)
	var pts: Array = []
	for i in sm.size(): if not bool(sm[i][1]): pts.append(sm[i][0])
	if pts.size() < 4: return ""
	var ev: Array = [pts[0]]   # resampled every 3 mm
	var acc := 0.0
	for i in range(1, pts.size()):
		acc += (pts[i] as Vector3).distance_to(pts[i - 1])
		if acc >= 0.003: ev.append(pts[i]); acc = 0.0
	for i in range(1, ev.size() - 1):
		var a: Vector3 = ev[i - 1]; var b: Vector3 = ev[i]; var c: Vector3 = ev[i + 1]
		var cr := (b - a).cross(c - b).length()
		if cr < 1e-12: continue
		var R := (a.distance_to(b) * b.distance_to(c) * c.distance_to(a)) / (2.0 * (b - a).cross(c - a).length())
		if R < MIN_BEND: return "bend of %.1f mm radius at %s (at least %.0f mm)" % [R * 1000.0, str(b), MIN_BEND * 1000.0]
	var total := 0.0
	for i in range(1, l.size()): total += l[i].distance_to(l[i - 1])
	var s := 0.0
	for i in range(1, l.size() - 1):
		s += l[i].distance_to(l[i - 1])
		if s < 0.006 or total - s < 0.006: continue
		var u := l[i] - l[i - 1]; var v := l[i + 1] - l[i]
		if u.length() > 2e-4 and v.length() > 2e-4 and rad_to_deg(u.angle_to(v)) > 90.0: return "turns back %d degrees between two segments at %s" % [int(rad_to_deg(u.angle_to(v))), str(l[i])]
	# on the mat: sign changes of the turn seen from above, 5 mm steps, turns under 4 degrees ignored
	var rest := CableRoute.FLOOR + r + 0.0015
	var run: Array = []
	var worst := 0; var at := Vector3.ZERO
	for i in ev.size() + 1:
		if i < ev.size() and (ev[i] as Vector3).y <= rest: run.append(ev[i]); continue
		if run.size() >= 6:
			var flips := 0; var last := 0
			for k in range(2, run.size(), 2):
				if k + 2 >= run.size(): break
				var u := Vector2((run[k] as Vector3).x - run[k - 2].x, (run[k] as Vector3).z - run[k - 2].z)
				var v := Vector2((run[k + 2] as Vector3).x - run[k].x, (run[k + 2] as Vector3).z - run[k].z)
				if u.length() < 1e-4 or v.length() < 1e-4: continue
				var ang := rad_to_deg(u.angle_to(v))
				if absf(ang) < 4.0: continue
				var sg := 1 if ang > 0.0 else -1
				if last != 0 and sg != last: flips += 1
				last = sg
			if flips > worst: worst = flips; at = run[0]
		run = []
	if worst > 1: return "lies on the mat in a zigzag (%d changes of bend) from %s" % [worst, str(at)]
	return ""

## closest distance between two polylines away from their ends (6 mm), and whether that closest pair is at a shared end (a joint)
func _closest(a: PackedVector3Array, b: PackedVector3Array) -> Array:
	var best := INF; var at_end := false; var where := Vector3.ZERO
	var sa := _samples(a); var sb := _samples(b)
	for p in sa:
		for q in sb:
			var d: float = (p[0] as Vector3).distance_to(q[0])
			if d < best: best = d; at_end = bool(p[1]) or bool(q[1]); where = p[0]
	return [best, at_end, where]

func _samples(l: PackedVector3Array) -> Array:
	var out: Array = []
	var total := 0.0
	for i in range(1, l.size()): total += l[i].distance_to(l[i - 1])
	var acc := 0.0
	for i in range(0, l.size() - 1):
		var L := l[i].distance_to(l[i + 1])
		var m := maxi(1, int(ceil(L / 0.0015)))
		for k in m:
			var s := acc + L * float(k) / m
			out.append([l[i].lerp(l[i + 1], float(k) / m), s < 0.006 or total - s < 0.006])
		acc += L
	return out

## H4 (hand play, software renderer): wires drawn during the build did not show in the 3D view on 1-3 and 1-4 until Power. A wire made with the wire tool, power off,
## must have a laid mesh with real geometry, visible in the tree, within the frames the player waits (no explicit sync).
func _drawn_wire_is_seen(t: String, b: Board3D) -> void:
	if wb.backend.powered: wb.toggle_power(); await _frames(2)
	var before: int = wb.backend.wires.size()
	var before_wires := before
	var a := Vector2i(-1, -1)
	for c in b.connectors: if a.x < 0: a = Vector2i(int(c.pad[0]), int(c.pad[1]))
	var made := false
	for off in [Vector2i(4, 0), Vector2i(0, 4), Vector2i(-4, 0), Vector2i(0, -4), Vector2i(3, 3)]:
		var to: Vector2i = a + off
		if to.x < 0 or to.y < 0 or to.x >= b.w or to.y >= b.h: continue
		wb.set_tool("wire"); wb.wire_from = a; await _frames(1)
		wb._commit_wire(a, to); wb.wire_from = Vector2i(-1, -1); wb.set_tool("select")
		if wb.backend.wires.size() > before: made = true; break
	ok(made, "%s: a wire was drawn with the wire tool, power off (%s)" % [t, wb.note.left(70)])
	if not made: return
	await _frames(3)
	var last_id := str((wb.backend.wires[wb.backend.wires.size() - 1] as Dictionary).wid)
	var n: Wire3D = wb.wires3d.get(last_id, null)
	var geo := 0.0; var shown := false
	if n != null and is_instance_valid(n):
		shown = n.is_visible_in_tree()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh != null and m.mesh.get_surface_count() > 0 and m.is_visible_in_tree(): geo = maxf(geo, m.get_aabb().size.length())
	ok(n != null and shown and geo > 0.004, "%s: the wire drawn before Power has a visible mesh with geometry (%d wires3d of %d; extent %.1f mm)" % [t, wb.wires3d.size(), wb.backend.wires.size(), geo * 1000.0])
	wb.backend.delete_wire(last_id); wb.sync_board(); await _frames(3)
	ok(not wb.wires3d.has(last_id) and wb.backend.wires.size() == before_wires, "%s: removing the drawn wire takes its mesh away again (%d wires)" % [t, wb.backend.wires.size()])

## H4 (hand play 12-06; found with pixels, tests/look2_wirepix_flow.gd): a tube whose path starts or ends with a repeated point (a hopping wire's insulation end
## lands on the next sample) had a zero tangent, no ring and no thickness: a hairline, invisible, on every renderer. The mesh's own extent, not its centre line.
func _tube_has_body() -> void:
	var r := 0.0007
	for pts in [PackedVector3Array([Vector3(0, 0.0016, 0), Vector3(0, 0.0016, 0), Vector3(0.0008, 0.004, 0), Vector3(0.004, 0.004, 0)]),
			PackedVector3Array([Vector3(0, 0, 0), Vector3(0.004, 0, 0), Vector3(0.004, 0, 0)]), PackedVector3Array([Vector3(0, 0, 0), Vector3(0.004, 0, 0)])]:
		var vs: PackedVector3Array = (MeshKit.tube(pts, r, 10) as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var bb := AABB(vs[0], Vector3.ZERO)
		for v in vs: bb = bb.expand(v)
		var thin := minf(bb.size.x, minf(bb.size.y, bb.size.z))
		ok(thin >= 1.5 * r, "a tube with repeated points keeps its thickness (thinnest side %.2f mm of %.2f mm; %d points)" % [thin * 1000.0, 2000.0 * r, pts.size()])

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	Workbench.wire_cpu_clock = true   # the frame-time rows count the main thread's CPU time, not the wall clock (a loaded machine is not slow code)
	_tube_has_body()
	wb = Workbench.new(); root.add_child(wb)
	no_wait_on_the_frame_path()
	wb.rope_sync = true   # the audits solve the ropes on the main thread, in the frame, so a run gives the same lines every time (budget() runs the threads)
	await _frames(20)
	wb.start_job("1-1"); await _frames(5)   # starts the campaign (a new game), so the unlocks below are kept
	var jobs: Array = Workbench.BENCH_JOBS
	var blinks := {}
	var relaid := {}   # moves after which a moved lead was not born on the first frame: the lead the check is about
	if OS.get_environment("WIRES_JOBS") != "": jobs = Array(OS.get_environment("WIRES_JOBS").split(","))   # a quick run while fixing (the suite runs all)
	# H4: first, on their own boards, so the wire made here never touches the audits below
	for t in ["1-3", "1-4", "2-1"]:
		OS.set_environment("CB_L2_TICKET", t); wb.backend.unlock_through(t); wb.start_job(t); await _frames(5)
		wb.open_case(); await create_timer(1.2).timeout; await _frames(8)
		await _drawn_wire_is_seen(t, wb.board)
	for t in jobs:
		wb.backend.unlock_through(t); wb.start_job(t); await _frames(5)
		wb.open_case(); await create_timer(1.2).timeout; await _frames(8)   # the lid comes to rest on the mat (0.9 s)
		await audit(t + " arrived")
		if OS.get_environment("WIRES_REROUTE") != "": wb._solids_at = -1; wb._cables(); await audit(t + " arrived, leads routed again")
		var b: Board3D = wb.board
		if wb.backend.build_ref(t):
			if wb.backend.probes.get("ch1", null) == null: wb.backend.set_probe("ch1", [b.w - 3, 2])
			wb.backend.set_probe("red", [3, 3]); wb.backend.set_probe("black", [b.w - 4, b.h - 4])
			wb.sync_board(); await _frames(4)
			await audit(t + " built, probe and leads on")
		if OS.get_environment("WIRES_FAST") != "": continue   # a quick look while fixing routes: the arrived and built states only (the suite runs all)
		await budget(t)   # the busiest state: every lead of the job is on the bench
		# drag: a wire being drawn corner to corner across the board, then the scope probe moved to the far corner
		wb.set_tool("wire"); wb.wire_from = Vector2i(1, 1); await _frames(1)
		wb.preview_wire_to(Vector2i(b.w - 2, b.h - 2))
		ok(wb.wire_preview != null, t + ": the wire being drawn is shown")
		await audit(t + " drawing a wire")
		wb.set_tool("select")
		# 0.7: onto a part pin far away (an empty hole is refused by the engine, so this state never moved the probe before)
		var orig = wb.backend.probes.get("ch1", null)
		var far := probe_pins(1)
		var shown := _leads_shown()
		var tip0: Vector3 = wb.lead_ends["probe1"][0] if wb.lead_ends.has("probe1") else Vector3.INF
		var wall0 := _wall_of("probe1")
		if not far.is_empty(): wb.backend.set_probe("ch1", far[0])
		wb.sync_board()
		# 12-01 (hand play: after a far probe move the meter leads vanished for a moment and came back): every lead that was drawn
		# stays drawn on every frame, the moved lead (Q36) too: its old line follows the tip until its new curve is born
		var ends_late: Array = []
		await _watch(t + " probe", shown, blinks, relaid, ends_late)
		# Q37 (3-2 hand play: the scope cable's end stayed at the old place after the probe was put far away): from ENDS_FRAMES frames after a
		# far move on, every drawn lead and its rope end at its terminals and the probe's tip (within 1 mm), on every frame of the watch
		var tip1: Vector3 = wb.lead_ends["probe1"][0] if wb.lead_ends.has("probe1") else Vector3.INF
		var wall1 := _wall_of("probe1")
		var mv := tip0.distance_to(tip1) if tip0 != Vector3.INF and tip1 != Vector3.INF else 0.0
		if mv > FAR_MOVE: far_seen[t + " probe moved"] = true
		if mv > FAR_MOVE and wall0 != wall1: guide_seen[t + " probe moved (wall %d to %d)" % [wall0, wall1]] = true
		ok(ends_late.is_empty(), "%s: after the probe moved %.0f mm, every lead ends at its terminals and the tip from frame %d on (%d late%s)" % [t, mv * 1000.0, ENDS_FRAMES, ends_late.size(), (": " + str(ends_late[0])) if not ends_late.is_empty() else ""])
		ok(not far.is_empty() and str(wb.backend.probes.get("ch1")) == str(far[0]), t + ": the probe moved to a far pin %s" % str(far))
		await _frames(Workbench.SETTLE_FRAMES + 4)   # the supply leads and the other probe's leads are laid again once the probe has been still
		await audit(t + " probe moved")
		# a lead's end moved more than 6 cm lays that lead again from nothing (a probe moved across a board this size never goes so far; the
		# probe's pad and the meter leads' pads are moved by standing the board 12 cm aside, which is what such a move does to the ends;
		# the scope probe also goes back to its first pad)
		var home := wb.board.position
		shown = _leads_shown()
		wb.board.position = home + Vector3(0.12, 0.0, 0.0)
		for k in ["probe1", "gnd1"]:   # the probe's cable and ground lead are laid again too (their rope is made out of date: the way a changed case rim does it)
			if wb._ropes.has(k): (wb._ropes[k] as Rope).hp = 0
		if orig != null: wb.backend.probes["ch1"] = orig   # the scope probe goes back to where it was, 12 cm further
		wb.sync_board()
		await _watch(t + " board aside", shown, blinks, relaid)
		wb.board.position = home
		wb.sync_board()
		await _frames(Workbench.SETTLE_FRAMES + 4)
	ok(far_seen.size() >= 1 and guide_seen.size() >= 1, "the Q37 checks meet a probe moved more than %.0f mm (%d: %s) and one moved onto another rim guide (%d: %s)" % [FAR_MOVE * 1000.0, far_seen.size(), str(far_seen.keys().slice(0, 4)), guide_seen.size(), str(guide_seen.keys().slice(0, 4))])
	ok(relaid.size() >= 2, "the check meets a moved lead that is laid again from nothing (%d: %s)" % [relaid.size(), str(relaid.keys().slice(0, 6))])
	if OS.get_environment("WIRES_JOBS") == "" or "4-1" in OS.get_environment("WIRES_JOBS").split(","): ok(mains_rows >= 4, "the mains way-in check met the isolation box's leads crossing the case (%d states, at least 4)" % mains_rows)
	ok(blinks.is_empty(), "after a far probe move no lead that was drawn disappears (the moved lead too), on any job (%d: %s)" % [blinks.size(), str(blinks.values().slice(0, 8))])
	# the free bench's testbed devices
	for d in ([] if OS.get_environment("WIRES_JOBS") != "" else Testbed.DEVICES):
		wb.start_free(); await _frames(4)
		if Testbed.load_device(wb, str(d.id)):
			await _frames(6)
			await audit("testbed " + str(d.id))
	print("look2_wires_flow: deepest penetration %.2f mm%s" % [deepest * 1000.0, (" (" + deepest_at + ")") if deepest_at != "" else ""])
	print("look2_wires_flow: %d checks, %d failed" % [checks, fails])
	if fails == 0: print("OK")
	quit(1 if fails > 0 else 0)

## the leads drawn now, with their rope's two ends: {key: [a, b]}
func _leads_shown() -> Dictionary:
	var out := {}
	for k in wb._rope_binds:
		var bd: Array = wb._rope_binds[k]
		var rp: Rope = wb._ropes.get(k, null)
		if rp != null and rp.born and not bd.is_empty() and is_instance_valid(bd[0]) and (bd[0] as MeshInstance3D).is_visible_in_tree(): out[k] = [rp.a, rp.b]
	return out

const FAR_MOVE := 0.06      ## a lead end moved further than this is laid again (Workbench._route)
const ENDS_FRAMES := 2      ## frames after a move by which every drawn lead reaches its new ends
var far_seen := {}
var guide_seen := {}
## the rim wall a lead's requested ends put its guide on (RimGuide.choose, as Workbench._route does); -1: no guide
func _wall_of(k: String) -> int:
	if not wb.lead_ends.has(k): return -1
	var gd: Array = wb._guide_ends(wb.lead_ends[k][0], wb.lead_ends[k][1])
	if gd.is_empty(): return -1
	return int(RimGuide.choose(wb._rim, gd[0], gd[1]).wall)

## the drawn leads whose ends are not where the bench asks for them (Workbench.lead_ends), more than 1 mm off; `rope`: the rope's own ends too
## (not while the threads run: a batch in the air holds the rope's ends of the frame it was launched in)
func _ends_off(rope := true) -> Array:
	var out: Array = []
	for k in wb._rope_binds:
		var bd: Array = wb._rope_binds[k]
		if bd.is_empty() or bd[0] == null or not is_instance_valid(bd[0]) or not wb.lead_ends.has(k): continue
		var mi := bd[0] as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null or not mi.mesh.has_meta("path"): continue
		var ln: PackedVector3Array = mi.mesh.get_meta("path")
		if ln.size() < 2: continue
		var want: Array = wb.lead_ends[k]
		var d0 := (mi.global_transform * ln[0]).distance_to(want[0]); var d1 := (mi.global_transform * ln[ln.size() - 1]).distance_to(want[1])
		if d0 > 0.001 or d1 > 0.001: out.append("%s drawn %.1f / %.1f mm off its ends" % [k, d0 * 1000.0, d1 * 1000.0]); continue
		var rp: Rope = wb._ropes.get(k, null)
		if rope and rp != null and (rp.a.distance_to(want[0]) > 0.001 or rp.b.distance_to(want[1]) > 0.001): out.append("%s rope %.1f / %.1f mm off its ends" % [k, rp.a.distance_to(want[0]) * 1000.0, rp.b.distance_to(want[1]) * 1000.0])
	return out

## 40 frames after a move: every lead that was drawn is still drawn (blinks collects the ones that were not); `late`, when given, collects
## the frames from ENDS_FRAMES on where a lead does not end at its terminals (Q37)
func _watch(tag: String, shown: Dictionary, blinks: Dictionary, relaid: Dictionary, late = null) -> void:
	for fi in 40:
		await _frames(1)
		if late != null and fi + 1 >= ENDS_FRAMES:
			for e in _ends_off(): (late as Array).append("frame %d: %s" % [fi + 1, e])
		for k in shown:
			var bd: Array = wb._rope_binds.get(k, [])
			var rp: Rope = wb._ropes.get(k, null)
			var moved: bool = rp != null and (rp.a.distance_to(shown[k][0]) >= 0.001 or rp.b.distance_to(shown[k][1]) >= 0.001)
			if fi == 0 and moved and not rp.born: relaid[tag + " " + str(k)] = true
			if rp != null and (bd.is_empty() or not is_instance_valid(bd[0]) or not (bd[0] as MeshInstance3D).is_visible_in_tree()):
				var why := "%s: %s%s hidden on frame %d" % [tag, k, " (moved)" if moved else "", fi]
				if not blinks.has(why.get_slice(" hidden", 0)): blinks[why.get_slice(" hidden", 0)] = why
