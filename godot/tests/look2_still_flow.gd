extends SceneTree
## 0.7 owner report (12-06): "a lot of things flicker, like the component boxes on the side". A still, powered bench must be still: after a settle
## period no node of the bench (parts, bin, board, lights, instruments, case) is freed or made again, no light or visible flag flips and returns
## (A-B-A across consecutive frames), and no part mesh swaps its material and swaps it back. Jobs 1-2, 3-1, 5-1, 6-1 and R-1, reference build,
## leads on, power on, the live simulation on its worker thread as in a real window.
##   godot --headless --path godot -s res://tests/look2_still_flow.gd
var fails := 0
var checks := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _under_wire(n: Node, wb: Workbench) -> bool:
	var p := n
	while p != null and p != wb:
		if p is Wire3D or p == wb.cables_root: return true
		p = p.get_parent()
	return false

## id -> state string, for every node of the bench but the wires and leads
func _snap(wb: Workbench) -> Dictionary:
	var out := {}
	var roots: Array = [wb.board, wb.sort_box, wb.case_node, wb.scope, wb.psu, wb.dmm, wb.fan, wb.mcu, wb.iso_box, wb.lamp]
	for u in wb.parts3d: roots.append(wb.parts3d[u])
	for r in roots:
		if r == null or not is_instance_valid(r): continue
		var all: Array = [r]; all.append_array((r as Node).find_children("*", "Node3D", true, false))
		for n in all:
			if _under_wire(n, wb): continue
			var s := ""
			if n is Node3D: s += "v%d" % int((n as Node3D).visible)
			if n is Light3D: s += " e%.4f" % (n as Light3D).light_energy
			if n is MeshInstance3D:
				var m := n as MeshInstance3D
				s += " m%d" % (m.material_override.get_instance_id() if m.material_override != null else 0)
				if m.mesh != null: s += " s%d" % (m.mesh.get_instance_id())
			out[(n as Object).get_instance_id()] = "%s %s" % [n.get_class(), s]
	return out

func _run_job(t: String) -> void:
	var wb := Workbench.new(); root.add_child(wb)
	for i in 10: await process_frame
	wb.backend.async_live = true
	OS.set_environment("CB_L2_TICKET", t); wb.backend.unlock_through(t); wb.start_job(t); for i in 5: await process_frame
	wb.open_case(); for i in 3: await process_frame
	wb.backend.build_ref(t); wb.sync_board(); wb._refresh_tray()
	wb._hook_leads_on_pins()
	for i in 4: await process_frame
	if not wb.backend.powered: wb.toggle_power()
	wb.set_process(false)   # the movie maker's clock: every frame is exactly 1/30 s, whatever the wall clock does
	for i in 60:
		await process_frame; wb._process(1.0 / 30.0); OS.delay_msec(12)   # the settle period: the lid, the first frames of the live simulation
	var frames: Array = []
	for i in 120:
		await process_frame; wb._process(1.0 / 30.0); OS.delay_msec(12)
		frames.append(_snap(wb))
	# Found on the GPU (12-06, movie maker, 1-2 powered): on the high tier TAA's 16-frame jitter cycle darkened the parts bin for one frame
	# every 16 frames while an emissive LED glowed. Nothing in the node tree moves then, so the viewport itself is checked.
	for q in ["high", "medium", "low"]:
		wb.quality = q; wb._aa()
		if q == "high": ok(not root.use_taa and root.msaa_3d == Viewport.MSAA_4X, "%s: the high tier anti-aliases with 4x MSAA and no TAA (TAA blinks a lit bench every 16 frames)" % t)
		else: ok(not root.use_taa, "%s: the %s tier uses no TAA" % [t, q])
	var first: Dictionary = frames[0]
	var gone := 0; var born := 0; var gone_ex := ""
	for f in frames:
		for id in first: if not f.has(id): gone += 1; gone_ex = str(first[id])
		for id in f: if not first.has(id): born += 1; gone_ex = str(f[id])
	ok(gone == 0 and born == 0, "%s: no bench node is freed or made again in 120 still frames (%d lost, %d new; %s)" % [t, gone, born, gone_ex])
	var abas := 0; var ex := ""
	for i in range(1, frames.size() - 1):
		for id in frames[i]:
			var a = frames[i - 1].get(id, null); var b = frames[i][id]; var c = frames[i + 1].get(id, null)
			if a != null and a == c and a != b: abas += 1; ex = "%s -> %s -> %s" % [a, b, c]
	ok(abas == 0, "%s: nothing blinks (visible, light energy, material, mesh: no A-B-A over %d nodes; %d found %s)" % [t, first.size(), abas, ex])
	wb.backend.stop_live_worker()
	wb.queue_free(); await process_frame

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	_main()

func _main() -> void:
	for t in ["1-2", "3-1", "5-1", "6-1", "R-1"]: await _run_job(t)
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
