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
			out.append([_name(mi), w, float(mi.mesh.get_meta("radius"))])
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
		var why := _shape(w[1], not str(w[0]).begins_with("wire"))   # on-board jumpers are bent square at their pads: sawtooth rule only
		if why != "":
			ugly += 1
			if ufirst == "": ufirst = "%s: %s" % [w[0], why]
			if OS.get_environment("WIRES_VERBOSE") != "": print("    shape [%s] %s: %s (ends %s %s)" % [tag, w[0], why, str(w[1][0]), str(w[1][w[1].size() - 1])])
	ok(ugly == 0, "%s: %d wires lie smoothly, %d do not%s" % [tag, ws.size() - ugly, ugly, (" (first: " + ufirst + ")") if ufirst != "" else ""])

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
		# drag: a wire being drawn corner to corner across the board, then the scope probe moved to the far corner
		wb.set_tool("wire"); wb.wire_from = Vector2i(1, 1); await _frames(1)
		wb.preview_wire_to(Vector2i(b.w - 2, b.h - 2))
		ok(wb.wire_preview != null, t + ": the wire being drawn is shown")
		await audit(t + " drawing a wire")
		wb.set_tool("select")
		wb.backend.set_probe("ch1", [1, b.h - 2]); wb.sync_board(); await _frames(2)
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
