class_name Wire3D
extends Node3D
## LOOK2 jumper wire from the engine's Manhattan pad path: solid-core PVC insulated wire running just above the board with rounded
## bends, stripped tinned ends that dip into the end pads, and a solder fillet on each end. Fixed (ticket) wires are bare tinned bus wire.

const P := MeshKit.PITCH
const COLS := [Color(0.62, 0.07, 0.05), Color(0.04, 0.04, 0.045), Color(0.85, 0.66, 0.08), Color(0.08, 0.22, 0.55), Color(0.08, 0.42, 0.18), Color(0.85, 0.85, 0.82)]

var wid := ""
var _mi: MeshInstance3D
var _path_pts := PackedVector3Array()   ## the wire's centre line, for the Cute-mode current beads
var _cum: Array[float] = []
var _beads: Array[MeshInstance3D] = []
var _phase := 0.0
const BEAD_GAP := 3.0 * P                ## one bead every three pads
var _mat: StandardMaterial3D

static func palette(i: int) -> Color: return COLS[posmod(i, COLS.size())]

## obstacles: board-local AABBs (part bodies, the jumpers laid before this one): the wire lifts over them (CableRoute.hop).
## bodies: the part bodies alone. 0.7: an end whose pad sits under a part body (a transformer's pins under its core) cannot be reached
## from the top without going through the part, so that stretch runs on the solder side: down through the pad, under the board, and
## up through the first pad along the path that is clear.
func build(path: Array, color: Color, fixed: bool, board: Board3D, lift := 0.0, obstacles: Array = [], bodies: Array = []) -> void:
	set_meta(CableRoute.META_CABLE, true)
	for c in get_children(): c.queue_free()
	if path.size() < 2: return
	var r := 0.0004 if fixed else 0.0007
	_r = r
	var y := 0.0016 + lift
	var under := -(MeshKit.BOARD_T + r + 0.0003)
	# every pad the wire passes, in order
	var cells: Array = [Vector2i(int(path[0][0]), int(path[0][1]))]
	for i in range(1, path.size()):
		var b := Vector2i(int(path[i][0]), int(path[i][1]))
		while cells[cells.size() - 1] != b:
			var c: Vector2i = cells[cells.size() - 1]
			cells.append(c + Vector2i(signi(b.x - c.x), signi(b.y - c.y)))
	var cov := func(c: Vector2i) -> bool:
		var q := board.pad_local(c.x, c.y)
		for o: AABB in bodies:
			if o.position.y < 0.006 and q.x > o.position.x - r and q.x < o.end.x + r and q.z > o.position.z - r and q.z < o.end.z + r: return true
		return false
	var n := cells.size()
	var h0 := 0
	while h0 < n - 1 and cov.call(cells[h0]): h0 += 1
	var t0 := n - 1
	while t0 > h0 and cov.call(cells[t0]): t0 -= 1
	if h0 == n - 1 and cov.call(cells[n - 1]): h0 = n; t0 = n - 1   # every pad covered: the whole wire on the solder side
	_under_ends = [h0 > 0, t0 < n - 1]
	# the top-side run, from cells[h0] to cells[t0], as corner points
	var pts := PackedVector3Array()
	if h0 <= t0:
		for i in range(h0, t0 + 1):
			var keep := i == h0 or i == t0
			if not keep:
				var d0: Vector2i = cells[i] - cells[i - 1]; var d1: Vector2i = cells[i + 1] - cells[i]
				keep = d0 != d1
			if keep: pts.append(board.pad_local(cells[i].x, cells[i].y) + Vector3(0, y, 0))
	var body := PackedVector3Array()
	if pts.size() >= 2:
		# soft arc on long runs (slack): lift the middle of each long straight segment a little
		var soft := PackedVector3Array(); soft.append(pts[0])
		for i in range(1, pts.size()):
			var a := pts[i - 1]; var b := pts[i]
			var L := a.distance_to(b)
			if L > 6 * P and not fixed:
				for k in range(1, 6):
					var t := float(k) / 6.0
					soft.append(a.lerp(b, t) + Vector3(0, sin(t * PI) * minf(L * 0.03, 0.0014), 0))
			soft.append(b)
		body = MeshKit.round_corners(soft, 0.0022, 4)
		if not obstacles.is_empty(): body = CableRoute.hop(body, obstacles, r)
	if fixed:
		_mat = MeshKit.m("tin")
	else:
		_mat = MeshKit.mat(color, 0.42, 0.0, {"clearcoat": 0.25, "normal": 0.1})
	# solder-side stretches: straight under the board, pad to pad
	_path_pts = PackedVector3Array()
	for run in [[0, h0], [t0, n - 1]]:
		var a0: int = run[0]; var a1: int = mini(run[1], n - 1)
		if a1 <= a0 or (run[0] == 0 and h0 == 0) or (run[0] == t0 and t0 == n - 1): continue
		var up := PackedVector3Array()
		for i in range(a0, a1 + 1):
			var keep := i == a0 or i == a1
			if not keep:
				keep = (cells[i] - cells[i - 1]) != (cells[i + 1] - cells[i])
			if keep: up.append(board.pad_local(cells[i].x, cells[i].y) + Vector3(0, under, 0))
		if up.size() >= 2:
			var ul := MeshKit.round_corners(up, 0.0016, 3)
			MeshKit.add(self, MeshKit.tube(ul, r, 10), _mat)
			_path_pts.append_array(ul)
	# insulation stops short of the ends; tinned conductor dips into the pads
	if body.size() >= 2:
		var ins := body
		if not fixed:
			ins = body.duplicate()
			ins[0] = body[0].move_toward(body[1], 0.0016)
			ins[ins.size() - 1] = body[body.size() - 1].move_toward(body[body.size() - 2], 0.0016)
		_mi = MeshKit.add(self, MeshKit.tube(ins, r, 10), _mat)
		_path_pts.append_array(body)
	_cum = [0.0]
	for i in range(1, _path_pts.size()): _cum.append(_cum[i - 1] + _path_pts[i - 1].distance_to(_path_pts[i]))
	_beads.clear()
	# each pad the wire goes through: the tinned end in the hole and a solder fillet on top
	var holes: Array = [0, n - 1]
	if h0 > 0 and h0 < n: holes.append(h0)
	if t0 < n - 1 and t0 >= 0 and t0 != h0: holes.append(t0)
	for e in holes:
		var top := board.pad_local(cells[e].x, cells[e].y) + Vector3(0, y, 0)
		var bot := top - Vector3(0, y + MeshKit.BOARD_T, 0)
		var end_on_top: bool = (e == 0 or e == n - 1) and e >= h0 and e <= t0 and pts.size() >= 2
		if end_on_top:   # a plain end: the tinned wire bends down into the hole
			var nxt: Vector2i = cells[1] if e == 0 else cells[n - 2]
			var nb := top.move_toward(board.pad_local(nxt.x, nxt.y) + Vector3(0, y, 0), 0.0016)
			MeshKit.add(self, MeshKit.tube(MeshKit.round_corners(PackedVector3Array([nb, top, bot]), 0.0008, 3), 0.00035, 6), MeshKit.m("tin"))
		else:            # through the hole between the two sides (or up into a covered end from below)
			MeshKit.add(self, MeshKit.tube(PackedVector3Array([Vector3(top.x, under, top.z), Vector3(top.x, y if (e == h0 or e == t0) and e != 0 and e != n - 1 else 0.0003, top.z)]), 0.00035, 6), MeshKit.m("tin"))
		var fillet := CylinderMesh.new(); fillet.top_radius = 0.0004; fillet.bottom_radius = 0.0016; fillet.height = 0.0009; fillet.radial_segments = 14
		MeshKit.add(self, fillet, MeshKit.m("solder"), Vector3(top.x, 0.00045, top.z))
	if _mi == null and get_child_count() > 0: _mi = get_child(0) as MeshInstance3D

var _under_ends := [false, false]
var _r := 0.0007
## This wire's tube as board-local boxes, one per segment, for the jumpers laid after it.
func seg_boxes() -> Array:
	var out: Array = []
	for i in range(0, _path_pts.size() - 1): out.append(AABB(_path_pts[i], Vector3.ZERO).expand(_path_pts[i + 1]).grow(_r))
	return out

func set_highlight(on: bool) -> void:
	if _mi == null: return
	if on:
		var h: StandardMaterial3D = _mat.duplicate(); h.emission_enabled = true; h.emission = Color(0.91, 0.64, 0.24); h.emission_energy_multiplier = 0.6
		if BenchMobile.touch_ui():   # a tap lit it and it stays lit while its Delete key waits: plainly amber, whatever its own colour (a pale wire barely showed)
			h.albedo_color = Color(0.96, 0.68, 0.22); h.emission_energy_multiplier = 1.4
		_mi.material_override = h
	else: _mi.material_override = _mat

## Cute mode (phase C, D-cute-bench): amber beads ride the wire at the engine's own dot speed (pads/s, `liveFrame` wires[].speed),
## in the direction of conventional current (the sign of i, path start to end). No current, no beads: a dead wire looks dead.
func set_flow(amps: float, speed_pads: float, dt: float, on: bool) -> void:
	var live := on and absf(amps) > 1e-9 and _cum.size() >= 2
	if not live:
		for b in _beads: b.visible = false
		return
	var total: float = _cum[_cum.size() - 1]
	var n := maxi(1, int(total / BEAD_GAP))
	if _beads.size() != n:
		for b in _beads: b.queue_free()
		_beads.clear()
		var sm := SphereMesh.new(); sm.radius = 0.0013; sm.height = 0.0026; sm.radial_segments = 10; sm.rings = 5
		var bm := MeshKit.mat(Color(1.0, 0.80, 0.30), 0.4, 0.0, {"emission": Color(1.0, 0.70, 0.20), "emission_energy": 1.2, "normal": 0.0, "rough_tex": false})
		for i in n: _beads.append(MeshKit.add(self, sm, bm, Vector3.ZERO))
	_phase = fposmod(_phase + signf(amps) * speed_pads * P * dt, BEAD_GAP)
	for i in n:
		var d := fposmod(_phase + i * total / n, total)
		_beads[i].position = _at(d) + Vector3(0, 0.0008, 0); _beads[i].visible = true

func _at(d: float) -> Vector3:
	for i in range(1, _cum.size()):
		if d <= _cum[i]:
			var seg: float = maxf(_cum[i] - _cum[i - 1], 1e-9)
			return _path_pts[i - 1].lerp(_path_pts[i], (d - _cum[i - 1]) / seg)
	return _path_pts[_path_pts.size() - 1]
