extends SceneTree
## 0.7 (owner, 11-28: "wires are passing through objects like the case of instruments or their boards etc"): every drawn wire on every
## job, sampled every millimetre along its centre line against the scene's solids (world AABBs: instrument cases, the device's shell
## walls, the board, every part body, the props, the bench). A sample inside a solid by more than 0.1 mm fails, except within 6 mm of an
## end inside the jack, post or pad it plugs into. Wires are also tested against each other (two tubes may touch, not pass through).
## States per job: the arrived board, the reference build with the scope probe and both meter leads on it, and two drag states (a wire
## being drawn across the board, a scope probe moved to a far pad). The free bench's testbed devices are covered too.
##   godot --headless --path godot -s res://tests/look2_wires_flow.gd
var fails := 0
var checks := 0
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
	var stack: Array = [wb]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).mesh.has_meta("path") and _is_wire(n):
			var mi := n as MeshInstance3D
			var loc: PackedVector3Array = mi.mesh.get_meta("path")
			var w := PackedVector3Array()
			for p in loc: w.append(mi.global_transform * p)
			out.append([_name(mi), w, float(mi.mesh.get_meta("radius")), int(mi.mesh.get_meta("ctrl", -1))])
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

func audit(tag: String) -> void:
	await _frames(2)
	var solids := CableRoute.collect(wb, [wb.cables_root])
	if OS.get_environment("WIRES_VERBOSE") != "":
		var rs: Array = wb.solids(); var nf := 0
		for x in rs: if str(x[1]).begins_with("fr4"): nf += 1
		print("    [%s] routing solids %d (fr4 %d, frame %d / cached at %d), check solids %d" % [tag, rs.size(), nf, Engine.get_process_frames(), wb._solids_at, solids.size()])
	var ws := drawn()
	var bad := 0; var first := ""
	for w in ws:
		var hits := CableRoute.penetrations(w[1], float(w[2]), solids)
		if not hits.is_empty():
			bad += 1
			if OS.get_environment("WIRES_LINE") != "" and str(w[0]) == OS.get_environment("WIRES_LINE"):
				var L: PackedVector3Array = w[1]
				print("    LINE n=%d first %s last %s" % [L.size(), str(L[0]), str(L[L.size() - 1])])
				for li in L.size(): if (L[li] as Vector3).distance_to(hits[0][0]) < 0.008: print("      #%d %s" % [li, str(L[li])])
			if OS.get_environment("WIRES_VERBOSE") != "": print("    hit [%s] %s into %s by %.2f mm at %s (%d samples) solid %s local %s" % [tag, w[0], hits[0][1], float(hits[0][2]) * 1000.0, str(hits[0][0]), hits.size(), str(hits[0][3][0]), str(hits[0][3][3])])
			if first == "": first = "%s into %s by %.1f mm at %s" % [w[0], hits[0][1], float(hits[0][2]) * 1000.0, str(hits[0][0])]
	ok(ws.size() > 0 and bad == 0, "%s: %d wires, %d go through a solid%s" % [tag, ws.size(), bad, (" (first: " + first + ")") if first != "" else ""])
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
		# 0.7 (W2): a lead is a few control points (stub ends and at most a few waypoints), never a path search
		if why == "" and lead and (int(w[3]) < 0 or int(w[3]) > MAX_CTRL): why = "%d control points (at most %d; -1: not a constructed lead)" % [int(w[3]), MAX_CTRL]
		if why == "" and lead: why = _lead_shape(w[1], float(w[2]))
		if why != "":
			ugly += 1
			if ufirst == "": ufirst = "%s: %s" % [w[0], why]
			if OS.get_environment("WIRES_VERBOSE") != "": print("    shape [%s] %s: %s (ends %s %s)" % [tag, w[0], why, str(w[1][0]), str(w[1][w[1].size() - 1])])
	ok(ugly == 0, "%s: %d wires lie smoothly, %d do not%s" % [tag, ws.size() - ugly, ugly, (" (first: " + ufirst + ")") if ufirst != "" else ""])

## part pins the scope probe is accepted on (the engine refuses a hole that is not connected to anything), far from where it is
func probe_pins(want: int) -> Array:
	var out: Array = []
	var cur = wb.backend.probes.get("ch1", null)
	var cands: Array = []
	for p in wb.backend.parts:
		for pin in p.get("pins", []): cands.append([int(pin[0]), int(pin[1])])
	cands.sort_custom(func(x, y): return (x[0] - (cur[0] if cur != null else 0)) ** 2 + (x[1] - (cur[1] if cur != null else 0)) ** 2 > (y[0] - (cur[0] if cur != null else 0)) ** 2 + (y[1] - (cur[1] if cur != null else 0)) ** 2)
	for c in cands:
		if out.size() >= want: break
		if out.has(c) or (cur != null and c[0] == cur[0] and c[1] == cur[1]): continue
		var r: Dictionary = wb.backend.set_probe("ch1", c)
		if bool(r.get("ok", false)): out.append(c)
	if cur != null: wb.backend.set_probe("ch1", cur)
	wb.sync_board()
	return out

## 0.7 (W6): all leads of the job routed from cold (no cached lead) in under 5 ms, and a moved scope probe reroutes in under 2 ms.
## The solids are collected once before the clock starts (they are cached per frame in play); that cost is printed, not asserted.
const ROUTE_BUDGET_MS := 5.0
const DRAG_BUDGET_MS := 2.0
func budget(t: String) -> void:
	if not wb.has_method("route_all_cold"):
		ok(false, t + ": the bench can time its lead routing (route_all_cold)"); return
	var r: Dictionary = wb.route_all_cold()
	print("    [%s] routing: %d leads in %.2f ms (solids %d collected in %.2f ms)" % [t, int(r.leads), float(r.ms), int(r.solids), float(r.collect_ms)])
	ok(int(r.leads) > 0 and float(r.ms) < ROUTE_BUDGET_MS, "%s: %d leads routed in %.2f ms (under %.0f ms)" % [t, int(r.leads), float(r.ms), ROUTE_BUDGET_MS])
	var b: Board3D = wb.board
	# a probe moved one pad, then another: the routing of every frame until the bench is still again, per move
	var worst := 0.0; var runs := 0
	var pins := probe_pins(2)
	ok(pins.size() == 2, "%s: two part pins the probe may go on (%s)" % [t, str(pins)])
	for pad in pins:
		wb.route_usec = 0; wb.route_runs = 0
		var rr: Dictionary = wb.backend.set_probe("ch1", pad)
		wb.sync_board()
		await _frames(3)
		if OS.get_environment("WIRES_VERBOSE") != "": print("    [%s] probe to %s: %s, probes %s, %d leads" % [t, str(pad), str(rr), str(wb.backend.probes.get("ch1")), wb.route_runs])
		worst = maxf(worst, float(wb.route_usec) / 1000.0); runs += wb.route_runs
	print("    [%s] probe drag: %d leads rerouted over two moves, worst move %.2f ms of routing" % [t, runs, worst])
	ok(runs > 0 and worst < DRAG_BUDGET_MS, "%s: a moved probe reroutes in %.2f ms (under %.0f ms)" % [t, worst, DRAG_BUDGET_MS])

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

const MAX_CTRL := 6         ## control points of a lead besides its two terminals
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

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_MUTE", "1")
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	wb.start_job("1-1"); await _frames(5)   # starts the campaign (a new game), so the unlocks below are kept
	var jobs: Array = Workbench.BENCH_JOBS
	if OS.get_environment("WIRES_JOBS") != "": jobs = Array(OS.get_environment("WIRES_JOBS").split(","))   # a quick run while fixing (the suite runs all)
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
		await budget(t)   # the busiest state: every lead of the job is on the bench
		# drag: a wire being drawn corner to corner across the board, then the scope probe moved to the far corner
		wb.set_tool("wire"); wb.wire_from = Vector2i(1, 1); await _frames(1)
		wb.preview_wire_to(Vector2i(b.w - 2, b.h - 2))
		ok(wb.wire_preview != null, t + ": the wire being drawn is shown")
		await audit(t + " drawing a wire")
		wb.set_tool("select")
		# 0.7: onto a part pin far away (an empty hole is refused by the engine, so this state never moved the probe before)
		var far := probe_pins(1)
		if not far.is_empty(): wb.backend.set_probe("ch1", far[0])
		wb.sync_board(); await _frames(2)
		ok(not far.is_empty() and str(wb.backend.probes.get("ch1")) == str(far[0]), t + ": the probe moved to a far pin %s" % str(far))
		await _frames(Workbench.SETTLE_FRAMES + 4)   # the supply leads and the other probe's leads are laid again once the probe has been still
		await audit(t + " probe moved")
	# the free bench's testbed devices
	for d in ([] if OS.get_environment("WIRES_JOBS") != "" else Testbed.DEVICES):
		wb.start_free(); await _frames(4)
		if Testbed.load_device(wb, str(d.id)):
			await _frames(6)
			await audit("testbed " + str(d.id))
	print("look2_wires_flow: %d checks, %d failed" % [checks, fails])
	if fails == 0: print("OK")
	quit(1 if fails > 0 else 0)
