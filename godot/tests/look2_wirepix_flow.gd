extends SceneTree
## H4 (hand play 12-06): wires the player draws were not seen in the 3D view on the software / Compatibility renderer (the LOW tier). The headless
## check in look2_wires_flow proves the mesh exists; this one looks at PIXELS. It needs a real renderer, so it is NOT in scripts/flows.sh (the strict
## runner is headless, the dummy renderer draws nothing). Run it with `make wirepix` (Xvfb, gl_compatibility, llvmpipe).
## Per job: the reference build in the close board view; each jumper is hidden in turn, and the pixels within BAND px of its route must change (so it is on
## screen), power off and on.
##   WP_JOBS=1-3,1-5,2-1   WP_OUT=<dir> for the images (default user://wirepix)   WP_MIN=<fraction of the path that must change>
var fails := 0
var checks := 0
var wb: Workbench
const BAND := 2

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _shot() -> Image:
	await _frames(2)
	return root.get_texture().get_image()

## [samples with a changed pixel within BAND px, samples] along projected segments [[a, b], ...] (world points); changed = colour differs by more than 0.28 summed
func _changed(a: Image, b: Image, segs: Array) -> Array:
	var n := 0; var hit := 0
	var sz := a.get_size()
	var k := Vector2(sz) / root.get_visible_rect().size   # the window is stretched from the 1920x1200 design size
	for sg in segs:
		var p0 := wb.cam.unproject_position(sg[0]) * k; var p1 := wb.cam.unproject_position(sg[1]) * k
		var steps := maxi(1, int(p0.distance_to(p1)))
		for s in steps:
			var q := p0.lerp(p1, float(s) / float(steps))
			if q.x < BAND or q.y < BAND or q.x >= sz.x - BAND or q.y >= sz.y - BAND: continue
			n += 1
			var found := false
			for dx in range(-BAND, BAND + 1):
				for dy in range(-BAND, BAND + 1):
					var ca := a.get_pixel(int(q.x) + dx, int(q.y) + dy); var cb := b.get_pixel(int(q.x) + dx, int(q.y) + dy)
					if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.28: found = true
			if found: hit += 1
	return [hit, n]

## the wire's route pad by pad as segments, a little above the board, leaving out every step that touches a pad under a part body: a part hides
## what is under it from above, whatever the wire does, so those steps cannot be judged
func _route(w: Dictionary) -> Array:
	var bodies := wb.board_obstacles(true)
	var covered := func(c: Vector2i) -> bool:
		var q := wb.board.pad_local(c.x, c.y)
		for o: AABB in bodies:
			if o.position.y < 0.006 and q.x > o.position.x - 0.0007 and q.x < o.end.x + 0.0007 and q.z > o.position.z - 0.0007 and q.z < o.end.z + 0.0007: return true
		return false
	var cells: Array = []
	var path: Array = w.path
	for i in path.size():
		var c := Vector2i(int(path[i][0]), int(path[i][1]))
		if i == 0: cells.append(c); continue
		var cur: Vector2i = cells[cells.size() - 1]
		while cur != c:
			cur += Vector2i(signi(c.x - cur.x), signi(c.y - cur.y))
			cells.append(cur)
	var segs: Array = []
	for i in range(1, cells.size()):
		if covered.call(cells[i - 1]) or covered.call(cells[i]): continue
		segs.append([wb.board.pad_world(cells[i - 1].x, cells[i - 1].y) + Vector3(0, 0.0016, 0), wb.board.pad_world(cells[i].x, cells[i].y) + Vector3(0, 0.0016, 0)])
	return segs

## every jumper of the reference build, hidden one at a time: the pixels along its route must change (the wire is on screen), power off and on
func _job(t: String, outdir: String) -> void:
	OS.set_environment("CB_L2_TICKET", t); wb.backend.unlock_through(t); wb.start_job(t); await _frames(5)
	ok(wb.ticket_id == t, "%s: the job opened (%s)" % [t, wb.ticket_id])
	wb.open_case(); await create_timer(1.2).timeout; await _frames(8)
	wb.backend.build_ref(t); wb.sync_board(); wb.set_view(5, true); await _frames(30)
	# the leads of the instruments and the probe cables lie over the board in this view (H9, the look agent's): hidden here so the jumpers are judged on their own
	for lead in [wb.cables_root, wb.probe_cable, wb.probe2_cable] + wb.meter_leads.values(): if lead != null and is_instance_valid(lead): (lead as Node3D).visible = false
	var need := float(OS.get_environment("WP_MIN")) if OS.get_environment("WP_MIN") != "" else 0.4
	for state in ["off", "on"]:
		if state == "on" and not wb.backend.powered: wb.toggle_power()
		if state == "off" and wb.backend.powered: wb.toggle_power()
		await _frames(20)
		var base := await _shot()
		base.save_png("%s/%s-%s.png" % [outdir, t, state])
		for w in wb.backend.wires:
			if bool(w.get("fixed", false)): continue
			var n: Wire3D = wb.wires3d.get(w.wid, null)
			if n == null: ok(false, "%s %s: the wire has a Wire3D" % [t, w.wid]); continue
			n.visible = false
			var hid := await _shot()
			n.visible = true
			hid.save_png("%s/%s-%s-no-%s.png" % [outdir, t, state, w.wid])
			var segs := _route(w)
			var r := _changed(base, hid, segs)
			if r[1] < 8:   # every step of the route touches a pad under a part body: the part hides it from above, whatever the wire does
				print("  skip %s power %s, wire %s %s: under part bodies from this view (%d samples)" % [t, state, w.wid, str(w.path), r[1]]); continue
			var frac := float(r[0]) / maxf(1.0, float(r[1]))
			ok(frac >= need, "%s power %s, wire %s %s: pixels change along its route on %s (%d of %d samples, %.0f%%, need %.0f%%)" % [t, state, w.wid, str(w.path), RenderingServer.get_current_rendering_method(), r[0], r[1], frac * 100.0, need * 100.0])

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	wb = Workbench.new(); root.add_child(wb)
	_main()

func _main() -> void:
	await _frames(10)
	print("renderer: ", RenderingServer.get_current_rendering_method(), " tier: ", wb.quality, " adapter: ", RenderingServer.get_video_adapter_name())
	var outdir := OS.get_environment("WP_OUT") if OS.get_environment("WP_OUT") != "" else "user://wirepix"
	DirAccess.make_dir_recursive_absolute(outdir)
	var jobs := ["1-3", "1-5", "2-1"]
	if OS.get_environment("WP_JOBS") != "": jobs = Array(OS.get_environment("WP_JOBS").split(","))
	for t in jobs: await _job(t, outdir)
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
