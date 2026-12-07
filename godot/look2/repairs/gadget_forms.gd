class_name GadgetForms
extends RefCounted
## Chapter 9 (Repairs): the shapes of R-4 boombox, R-5 handheld game, R-6 video recorder and R-7 pager, built from primitives with
## MeshKit and the RepairGadget helpers (shell, screw, slots). Each builder fills the gadget's `door` (what opens: the cassette flap, the back
## half, the lid), `closed` and `opened` transforms, and the nodes live() drives. No brand, no logo; the only words are generic keys.

const Y := RepairGadget.Y_MAT

static func _pl(c: Color) -> StandardMaterial3D: return MeshKit.mat(c, 0.55, 0.0, {"normal": 0.25})

static func _screen(g: RepairGadget, parent: Node3D, size: Vector3, pos: Vector3) -> void:
	## a dark window with a pale lit glass in it (g.glass_mat: live() sets its light)
	var bz := MeshKit.mat(Color(0.02, 0.02, 0.022), 0.5)
	MeshKit.add(parent, MeshKit.rounded_box(size, 0.0008), bz, pos)
	g.glass_mat = MeshKit.mat(Color(0.06, 0.07, 0.06), 0.3, 0.0, {"normal": 0.0, "rough_tex": false, "emission": Color(0.55, 0.64, 0.45), "emission_energy": 0.0})
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(size.x - 0.006, size.y * 0.6, size.z - 0.006), 0.0003), g.glass_mat, pos + Vector3(0, size.y * 0.5, 0))

## A lamp: dark (`off`, no light) or lit (`col`, emission set by the gadget's live()); both colours ride on the material for RepairGadget._lamp().
static func _led(g: RepairGadget, parent: Node3D, pos: Vector3, col: Color, r := 0.0022, off := Color(-1, 0, 0)) -> StandardMaterial3D:
	var dark := col * 0.3 if off.r < 0.0 else off
	var m := MeshKit.mat(dark, 0.3, 0.0, {"normal": 0.0, "rough_tex": false, "emission": col, "emission_energy": 0.0})
	m.set_meta("on", col); m.set_meta("off", dark)
	PartsLab._cyl(parent, r, 0.0016, m, pos, Vector3(PI / 2, 0, 0) if g.kind in ["boombox", "vcr"] else Vector3.ZERO, 18)
	return m

## ------------------------------------------------------------------------------------------------ R-4 boombox

static func boombox(g: RepairGadget) -> void:
	var b := g.body
	var W := 0.28; var H := 0.115; var D := 0.105; var top := Y + H
	var plastic := MeshKit.mat(Color(0.075, 0.075, 0.088), 0.85, 0.0, {"normal": 0.25}); var steel := MeshKit.m("steel"); var dark := MeshKit.mat(Color(0.02, 0.02, 0.022), 0.85)
	MeshKit.add(b, MeshKit.rounded_box(Vector3(W, H, D), 0.008), plastic, Vector3(0, Y + H * 0.5, 0))
	for s in [-1, 1]:   # two speaker grilles on the front: rings over a paper cone with a dust cap (the cone moves)
		var c := Vector3(s * 0.088, Y + H * 0.5 - 0.004, D * 0.5)
		for r in [0.010, 0.019, 0.028, 0.036]:
			var t := TorusMesh.new(); t.inner_radius = r - 0.0008; t.outer_radius = r + 0.0008; t.rings = 40; t.ring_segments = 6
			MeshKit.add(b, t, steel, c + Vector3(0, 0, 0.0018), Vector3(PI / 2, 0, 0))
		var bz := TorusMesh.new(); bz.inner_radius = 0.037; bz.outer_radius = 0.041; bz.rings = 48; bz.ring_segments = 8
		MeshKit.add(b, bz, steel, c + Vector3(0, 0, 0.001), Vector3(PI / 2, 0, 0))
		PartsLab._cyl(b, 0.037, 0.002, dark, c + Vector3(0, 0, -0.0005), Vector3(PI / 2, 0, 0), 40)
		var cn := Node3D.new(); b.add_child(cn); cn.position = c + Vector3(0, 0, -0.006); g.cones.append(cn); g.cone_z0.append(cn.position.z)
		var cone := CylinderMesh.new(); cone.top_radius = 0.010; cone.bottom_radius = 0.034; cone.height = 0.012; cone.radial_segments = 40
		MeshKit.add(cn, cone, MeshKit.mat(Color(0.30, 0.28, 0.25), 0.85, 0.0, {"normal": 0.4}), Vector3(0, 0, -0.002), Vector3(-PI / 2, 0, 0))
		var cap := SphereMesh.new(); cap.radius = 0.010; cap.height = 0.010; cap.is_hemisphere = true; cap.radial_segments = 24; cap.rings = 8
		MeshKit.add(cn, cap, MeshKit.m("grey_plastic"), Vector3(0, 0, 0.003), Vector3(PI / 2, 0, 0))
		# one level lamp per channel, with its letter under it: green and bright while that side plays, dark red when it does not
		g.lamps.append(_led(g, b, Vector3(s * 0.020, Y + H * 0.5 + 0.026, D * 0.5 + 0.0008), Color(0.2, 0.9, 0.3), 0.0042, Color(0.353, 0.102, 0.102)))
		MeshKit.label(b, "L" if s < 0 else "R", 0.000052, Vector3(s * 0.020, Y + H * 0.5 + 0.012, D * 0.5 + 0.0012), Color(0.86, 0.86, 0.88), true, Vector3.ZERO)
	# the cassette deck on the top: a dark well, a cassette in it, the smoked flap hinged at the back (door)
	MeshKit.add(b, MeshKit.rounded_box(Vector3(0.115, 0.002, 0.066), 0.001), dark, Vector3(0, top + 0.0002, -0.006))
	MeshKit.add(b, MeshKit.rounded_box(Vector3(0.100, 0.004, 0.062), 0.001), MeshKit.mat(Color(0.25, 0.25, 0.27), 0.5), Vector3(0, top + 0.002, -0.006))
	for s in [-1, 1]: PartsLab._cyl(b, 0.0075, 0.0016, MeshKit.m("silk"), Vector3(s * 0.020, top + 0.0045, -0.006), Vector3.ZERO, 20)
	g.door = Node3D.new(); b.add_child(g.door); g.door.position = Vector3(0, top + 0.007, -0.039)
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(0.112, 0.003, 0.066), 0.0012), plastic, Vector3(0, 0, 0.033))   # opaque, in the body's own plastic (it was a pale slab): the scope's label no longer shows through it
	# the cassette door: lifted, its underside faces the player: a smoked window slot with the cassette's two hubs seen through it
	var smoke := MeshKit.mat(Color(0.03, 0.03, 0.035), 0.3, 0.0, {"normal": 0.0, "rough_tex": false})
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(0.080, 0.0008, 0.030), 0.0006), smoke, Vector3(0, -0.0017, 0.033))
	for s in [-1, 1]: PartsLab._cyl(g.door, 0.0072, 0.0008, MeshKit.m("silk"), Vector3(s * 0.022, -0.0023, 0.033), Vector3.ZERO, 20)
	for s in [-1, 1]: PartsLab._cyl(g.door, 0.0030, 0.0009, smoke, Vector3(s * 0.022, -0.0025, 0.033), Vector3.ZERO, 12)
	g._door_closed = g.door.transform
	g._door_open = g.door.transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-75.0)), Vector3.ZERO)
	# keys along the front of the top, a volume knob, the carry handle, the antenna
	for i in 4:
		var kx := -0.085 + float(i) * 0.018
		PartsLab._box(b, Vector3(0.014, 0.004, 0.010), MeshKit.mat(Color(0.55, 0.56, 0.58), 0.4), Vector3(kx, top + 0.002, D * 0.5 - 0.012), 0.0012)
	MeshKit.label(b, "PLAY", 0.000045, Vector3(-0.085, top + 0.0044, D * 0.5 - 0.012), Color(0.08, 0.08, 0.09), true)
	MeshKit.label(b, "STOP", 0.000045, Vector3(-0.067, top + 0.0044, D * 0.5 - 0.012), Color(0.08, 0.08, 0.09), true)
	PartsLab._cyl(b, 0.011, 0.008, MeshKit.m("brushed_alu"), Vector3(0.088, top + 0.004, D * 0.5 - 0.022), Vector3.ZERO, 28)
	MeshKit.label(b, "VOL", 0.00005, Vector3(0.088, top + 0.0005, D * 0.5 - 0.0045), Color(0.85, 0.86, 0.88), true)
	var hp := PackedVector3Array([Vector3(-0.095, top, 0.0), Vector3(-0.085, top + 0.040, 0.0), Vector3(0.085, top + 0.040, 0.0), Vector3(0.095, top, 0.0)])
	MeshKit.add(b, MeshKit.tube(MeshKit.round_corners(hp, 0.014, 4), 0.0055, 12), MeshKit.m("rubber"))
	g.antenna = Node3D.new(); b.add_child(g.antenna); g.antenna.position = Vector3(0.115, top, -0.040)   # the aerial: stands up closed, lies along the back when the case is open
	var ant := PackedVector3Array([Vector3.ZERO, Vector3(0.011, 0.060, -0.018)])
	MeshKit.add(g.antenna, MeshKit.tube(ant, 0.0030, 8), steel)
	MeshKit.add(g.antenna, MeshKit.tube(PackedVector3Array([ant[1], Vector3(0.018, 0.115, -0.030)]), 0.0016, 8), steel)
	PartsLab._cyl(b, 0.0045, 0.006, MeshKit.m("black_plastic"), Vector3(0.115, top + 0.001, -0.040), Vector3.ZERO, 12)
	for sx in [-1, 1]: PartsLab._cyl(b, 0.007, 0.003, MeshKit.m("rubber"), Vector3(sx * 0.11, Y - 0.001, 0.035), Vector3.ZERO, 14)   # feet

## ------------------------------------------------------------------------------------------------ R-5 handheld

const SPRITE := ["..X..X..", "...XX...", "..XXXX..", ".XX..XX.", "XXXXXXXX", "X.XXXX.X", "X.X..X.X", "...XX..."]
const NOTE := ["..XXX", "..X.X", "..X..", ".XX..", ".XX.."]   ## the small note sign in the screen's corner: the beeper is playing

## R-5: a wide landscape body in dark teal: the screen in the middle, a round thumb pad on the left, three small square keys in a row on the
## right and straight horizontal speaker slots under them. No brand, no logo. The back half slides out to the left.
static func handheld(g: RepairGadget) -> void:
	var b := g.body
	var W := 0.150; var D := 0.074; var Hf := 0.016; var Hb := 0.012; var top := Y + Hb + Hf
	var teal := MeshKit.mat(Color(0.050, 0.150, 0.165), 0.85, 0.0, {"normal": 0.08}); var back_m := MeshKit.mat(Color(0.040, 0.120, 0.135), 0.85, 0.0, {"normal": 0.08})
	MeshKit.add(b, MeshKit.rounded_box(Vector3(W, Hf, D), 0.007), teal, Vector3(0, Y + Hb + Hf * 0.5, 0))
	_screen(g, b, Vector3(0.062, 0.0016, 0.046), Vector3(0, top + 0.0004, -0.002))
	var px := 0.0034; g.sprite = Node3D.new(); b.add_child(g.sprite); g.sprite.position = Vector3(0, top + 0.0022, -0.002)
	var pm := MeshKit.mat(Color(0.05, 0.07, 0.04), 0.5, 0.0, {"normal": 0.0, "rough_tex": false})
	for r in 8: for c in 8:
		if SPRITE[r][c] == "X": g.pix.append(MeshKit.add(g.sprite, MeshKit.rounded_box(Vector3(px * 0.9, 0.0006, px * 0.9), 0.0001, 1), pm, Vector3((c - 3.5) * px, 0, (r - 3.5) * px)))
	g.note = Node3D.new(); b.add_child(g.note); g.note.position = Vector3(0.0215, top + 0.0022, -0.0185)
	for r in 5: for c in 5:
		if NOTE[r][c] == "X": MeshKit.add(g.note, MeshKit.rounded_box(Vector3(0.0017, 0.0006, 0.0017), 0.0001, 1), pm, Vector3((c - 2.0) * 0.0019, 0, (r - 2.0) * 0.0019))
	g.note.visible = false
	var dk := MeshKit.mat(Color(0.075, 0.085, 0.09), 0.55); var key := MeshKit.mat(Color(0.22, 0.24, 0.25), 0.55)
	PartsLab._cyl(b, 0.0135, 0.0022, dk, Vector3(-0.054, top + 0.0006, 0.004), Vector3.ZERO, 36)   # the round thumb pad: a dark seat and the pad in it
	PartsLab._cyl(b, 0.0100, 0.0034, key, Vector3(-0.054, top + 0.0012, 0.004), Vector3.ZERO, 36)
	PartsLab._cyl(b, 0.0042, 0.0036, dk, Vector3(-0.054, top + 0.0014, 0.004), Vector3.ZERO, 24)   # the dimple under the thumb
	for i in 3: PartsLab._box(b, Vector3(0.0078, 0.0028, 0.0078), key, Vector3(0.044 + float(i) * 0.0115, top + 0.0010, 0.008), 0.0016)   # three small square keys in a row
	g._slots(b, Vector3(0.056, top + 0.0004, 0.027), 3, 0.022, 0.0040)   # the beeper's slots: straight and horizontal
	# the back half: slides out to the left on opening, its inside up: two cells, the spring contact at the + end with a white crust, the open door
	g.door = Node3D.new(); b.add_child(g.door); g.door.position = Vector3(0, Y + Hb * 0.5, 0)
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(W, Hb, D), 0.006), back_m)
	var bt := Hb * 0.5
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(0.108, 0.0016, 0.060), 0.0006), MeshKit.mat(Color(0.05, 0.05, 0.055), 0.7), Vector3(0.004, bt, 0))
	var cm := MeshKit.mat(Color(0.11, 0.19, 0.34), 0.7, 0.2)   # a printed blue wrap on mid-grey metal, no clearcoat: under the lamp it no longer clips to white
	for s in [-1, 1]: PartsLab._cyl(g.door, 0.0062, 0.050, cm, Vector3(0.004, bt + 0.0036, s * 0.0085), Vector3(0, 0, PI / 2), 22)
	var sp := PackedVector3Array()
	for i in 25: sp.append(Vector3(0.0330 + float(i) * 0.0003, bt + 0.0040 + 0.0030 * cos(float(i) * 1.1), 0.0085 + 0.0030 * sin(float(i) * 1.1)))
	MeshKit.add(g.door, MeshKit.tube(sp, 0.0004, 6), MeshKit.m("steel"))   # the spring contact
	PartsLab._box(g.door, Vector3(0.0016, 0.0030, 0.016), MeshKit.m("steel"), Vector3(0.0375, bt + 0.0030, 0.0), 0.0003)
	for k in 4:
		var cr := SphereMesh.new(); cr.radius = 0.0013 + 0.0003 * float(k % 2); cr.height = cr.radius * 1.4
		MeshKit.add(g.door, cr, MeshKit.mat(Color(0.92, 0.91, 0.86), 0.95, 0.0, {"normal": 0.6}), Vector3(0.0378, bt + 0.0050, -0.004 + float(k) * 0.0034))
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(0.026, 0.0018, 0.044), 0.0006), back_m, Vector3(-0.050, bt + 0.0040, 0), Vector3(0, 0, deg_to_rad(50.0)))   # the battery door, folded up
	g._screw(g.door, Vector3(-0.056, bt + 0.0010, 0.0))
	g._door_closed = g.door.transform
	g._door_open = Transform3D(g.door.transform.basis, g.door.transform.origin + Vector3(0, 0, D + 0.014))   # out to the front: the scope lead runs to the right of the gadget, so the back half does not slide into it

## ------------------------------------------------------------------------------------------------ R-6 video recorder

static func vcr(g: RepairGadget) -> void:
	var b := g.body
	var W := 0.32; var D := 0.22; var H := 0.075; var top := Y + H
	var body_m := _pl(Color(0.12, 0.12, 0.13)); var steel := MeshKit.m("steel"); var dark := MeshKit.mat(Color(0.02, 0.02, 0.022), 0.85)
	g._shell(W, D, 0.0, H, body_m, 0.004, b)
	# the front: a display window (clock), the tape slot with its flap and an LED beside it, a row of keys
	# the display: a dark window; the clock lights in vacuum-fluorescent cyan-green once the set is alive (g.lcd; g.glass_mat is the faint glow behind it)
	MeshKit.add(b, MeshKit.rounded_box(Vector3(0.080, 0.020, 0.002), 0.0006), MeshKit.mat(Color(0.02, 0.02, 0.022), 0.5), Vector3(-0.085, Y + H * 0.62, D * 0.5 + 0.0005))
	g.glass_mat = MeshKit.mat(Color(0.012, 0.022, 0.02), 0.25, 0.0, {"normal": 0.0, "rough_tex": false, "emission": Color(0.373, 1.0, 0.816), "emission_energy": 0.0})
	MeshKit.add(b, MeshKit.rounded_box(Vector3(0.074, 0.015, 0.0012), 0.0003), g.glass_mat, Vector3(-0.085, Y + H * 0.62, D * 0.5 + 0.0012))
	g.lcd = MeshKit.label(b, "", 0.00017, Vector3(-0.085, Y + H * 0.62, D * 0.5 + 0.0022), Color(0.373, 1.0, 0.816), true, Vector3.ZERO)
	g.lcd.shaded = false
	MeshKit.add(b, MeshKit.rounded_box(Vector3(0.150, 0.014, 0.002), 0.0006), dark, Vector3(0.050, Y + H * 0.62, D * 0.5 + 0.0005))
	PartsLab._box(b, Vector3(0.140, 0.011, 0.0022), MeshKit.mat(Color(0.20, 0.21, 0.23), 0.4), Vector3(0.050, Y + H * 0.62 + 0.0004, D * 0.5 + 0.0016), 0.0006)   # the flap
	g.led_mat = _led(g, b, Vector3(0.140, Y + H * 0.30, D * 0.5 + 0.0012), Color(0.2, 0.95, 0.35))
	for i in 5: PartsLab._box(b, Vector3(0.016, 0.007, 0.003), MeshKit.mat(Color(0.30, 0.31, 0.33), 0.45), Vector3(-0.125 + float(i) * 0.022, Y + H * 0.30, D * 0.5 + 0.0016), 0.001)
	MeshKit.label(b, "PLAY", 0.000040, Vector3(-0.125, Y + H * 0.30 - 0.0075, D * 0.5 + 0.0016), Color(0.80, 0.81, 0.83), true, Vector3.ZERO)
	# inside, seen with the lid off: the tape deck, the mains shield (red band: not opened) and the supply board with fuse, bridge and reservoir
	PartsLab._box(b, Vector3(0.150, 0.004, 0.100), MeshKit.mat(Color(0.45, 0.46, 0.48), 0.4, 0.9), Vector3(-0.060, Y + 0.020, 0.040), 0.0008)
	for s in [-1, 1]: PartsLab._cyl(b, 0.011, 0.005, MeshKit.m("black_plastic"), Vector3(-0.060 + s * 0.032, Y + 0.0245, 0.050), Vector3.ZERO, 24)
	PartsLab._cyl(b, 0.016, 0.014, steel, Vector3(-0.060, Y + 0.0290, 0.020), Vector3(0.3, 0, 0), 28)
	PartsLab._box(b, Vector3(0.075, 0.045, 0.060), MeshKit.mat(Color(0.55, 0.56, 0.58), 0.4, 0.9), Vector3(-0.110, Y + 0.0270, -0.070), 0.001)
	PartsLab._box(b, Vector3(0.077, 0.006, 0.062), MeshKit.mat(Color(0.70, 0.10, 0.08), 0.5), Vector3(-0.110, Y + 0.0500, -0.070), 0.001)
	PartsLab._box(b, Vector3(0.110, 0.002, 0.075), MeshKit.m("fr4"), Vector3(0.085, Y + 0.0070, -0.062), 0.0005)
	PartsLab._cyl(b, 0.0115, 0.026, MeshKit.mat(Color(0.10, 0.18, 0.45), 0.4), Vector3(0.115, Y + 0.0215, -0.075), Vector3.ZERO, 24)   # the reservoir
	for i in 4: PartsLab._cyl(b, 0.0022, 0.009, MeshKit.m("black_epoxy"), Vector3(0.060 + float(i) * 0.011, Y + 0.0120, -0.040), Vector3(0, 0, PI / 2), 10)   # the bridge
	PartsLab._cyl(b, 0.0030, 0.020, MeshKit.m("glass"), Vector3(0.060, Y + 0.0105, -0.088), Vector3(0, 0, PI / 2), 12)   # the fuse
	for s in [-1, 1]: PartsLab._cyl(b, 0.0031, 0.003, PartsLab._brass(), Vector3(0.060 + s * 0.0085, Y + 0.0105, -0.088), Vector3(0, 0, PI / 2), 12)
	PartsLab._box(b, Vector3(0.012, 0.010, 0.004), MeshKit.m("black_plastic"), Vector3(0.090, Y + 0.0130, -0.040), 0.0006)   # the regulator
	# the lid: a plate with vents and six screws; it comes off to the left and rests on the mat
	g.door = Node3D.new(); b.add_child(g.door); g.door.position = Vector3(0, top + 0.002, 0)
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(W, 0.004, D), 0.002), body_m)
	g._slots(g.door, Vector3(0.060, 0.0022, 0.040), 6, 0.110, 0.012, false)
	for sx in [-1, 0, 1]: for sz in [-1, 1]: g._screw(g.door, Vector3(sx * (W * 0.5 - 0.012), 0.0024, sz * (D * 0.5 - 0.012)))
	g._door_closed = g.door.transform
	g._door_open = Transform3D(Basis(Vector3.UP, deg_to_rad(8.0)), g.door.transform.origin + Vector3(-(W + 0.03), -H - 0.002, 0.0))

## ------------------------------------------------------------------------------------------------ R-7 pager

static func pager(g: RepairGadget) -> void:
	var b := g.body
	var W := 0.080; var D := 0.052; var Hf := 0.010; var Hb := 0.010; var top := Y + Hb + Hf
	var shell := _pl(Color(0.10, 0.13, 0.22)); var back_m := _pl(Color(0.08, 0.10, 0.17))
	MeshKit.add(b, MeshKit.rounded_box(Vector3(W, Hf, D), 0.004), shell, Vector3(0, Y + Hb + Hf * 0.5, 0))
	_screen(g, b, Vector3(0.046, 0.0014, 0.018), Vector3(0.006, top + 0.0003, -0.009))
	g.lcd = MeshKit.label(b, "", 0.00016, Vector3(0.006, top + 0.0022, -0.0075), Color(0.05, 0.07, 0.02), true)   # "MSG 1" 21 px tall at the open pose (the old 0.00012 gave 10 px)
	g.led_mat = _led(g, b, Vector3(0.032, top + 0.0006, -0.0225), Color(1.0, 0.10, 0.08), 0.0022, Color(0.25, 0.04, 0.04))   # the red message lamp on the top edge
	var hm := MeshKit.mat(Color(1.0, 0.12, 0.08, 0.35), 0.5, 0.0, {"alpha": 0.35, "normal": 0.0, "rough_tex": false, "emission": Color(1.0, 0.15, 0.08), "emission_energy": 2.5})
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	g.led_halo = PartsLab._cyl(b, 0.0075, 0.0004, hm, Vector3(0.032, top + 0.0018, -0.0225), Vector3.ZERO, 28)   # the glow round the lit lamp
	g.led_halo.set_meta(CableRoute.META_NONE, true); g.led_halo.visible = false
	for i in 3: PartsLab._box(b, Vector3(0.010, 0.0024, 0.0060), MeshKit.mat(Color(0.55, 0.56, 0.58), 0.45), Vector3(-0.012 + float(i) * 0.016, top + 0.0008, 0.014), 0.0010)
	g._slots(b, Vector3(-0.028, top + 0.0004, -0.004), 3, 0.010, 0.0030, false)   # the beeper's slots
	PartsLab._box(b, Vector3(0.022, 0.0016, 0.006), MeshKit.m("steel"), Vector3(0.0, top - 0.0004, -D * 0.5 + 0.0020), 0.0004)   # the belt clip's hook over the top edge
	g.door = Node3D.new(); b.add_child(g.door); g.door.position = Vector3(0, Y + Hb * 0.5, 0)   # the back half: out to the left, inside up
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(W, Hb, D), 0.004), back_m)
	var bt := Hb * 0.5
	MeshKit.add(g.door, MeshKit.rounded_box(Vector3(0.056, 0.0016, 0.020), 0.0006), MeshKit.mat(Color(0.05, 0.05, 0.055), 0.7), Vector3(-0.006, bt, 0.014))
	PartsLab._cyl(g.door, 0.0070, 0.050, MeshKit.mat(Color(0.62, 0.64, 0.66), 0.3, 0.8), Vector3(-0.006, bt + 0.0034, 0.014), Vector3(0, 0, PI / 2), 22)   # the single cell
	PartsLab._box(g.door, Vector3(0.036, 0.0018, 0.028), MeshKit.m("fr4"), Vector3(0.0, bt + 0.0006, -0.012), 0.0004)   # the board
	PartsLab._cyl(g.door, 0.0050, 0.0090, MeshKit.mat(Color(0.20, 0.19, 0.18), 0.6), Vector3(-0.010, bt + 0.0060, -0.012), Vector3(0, 0, PI / 2), 16)   # the coil, the tallest part
	PartsLab._box(g.door, Vector3(0.0050, 0.0040, 0.0040), MeshKit.m("black_epoxy"), Vector3(0.004, bt + 0.0030, -0.012), 0.0008)   # the transistor
	PartsLab._cyl(g.door, 0.0016, 0.0050, MeshKit.m("black_epoxy"), Vector3(0.011, bt + 0.0030, -0.012), Vector3(0, 0, PI / 2), 10)   # the diode
	PartsLab._cyl(g.door, 0.0026, 0.0060, MeshKit.mat(Color(0.10, 0.18, 0.45), 0.4), Vector3(0.017, bt + 0.0040, -0.012), Vector3.ZERO, 14)   # the small electrolytic
	PartsLab._cyl(g.door, 0.0085, 0.0020, PartsLab._brass(), Vector3(0.028, bt + 0.0010, -0.010), Vector3.ZERO, 24)   # the beeper disc
	g._door_closed = g.door.transform
	g._door_open = Transform3D(g.door.transform.basis, g.door.transform.origin + Vector3(0, 0, D + 0.014))   # out to the front, like R-5's: the pager stands close to the tray now, so the back half does not slide into it
