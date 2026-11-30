class_name RepairParts
extends RefCounted
## Chapter 9 (Repairs): the customer's own parts on the three boards, drawn as what they are in the gadget. Same conventions as
## PartsLab: pin 0 at the origin, pin 1 at 6 pitches along +x (block2), y up from the board, +z towards the player. The nodes that
## move with an engine number go in `n.anim` (RepairDesk turns them): the capstan motor's pulley ("spin"), the laser's lens glow
## ("glow"). Presentation only.

const P := MeshKit.PITCH
const T := MeshKit.BOARD_T

static func has(pid: String) -> bool: return pid in ["motor-capstan", "laser-cd", "crt-tube"]

static func build(n: Part3D, pid: String) -> void:
	match pid:
		"motor-capstan": motor(n)
		"laser-cd": pickup(n)
		"crt-tube": anode(n)

## R-1: the capstan motor. A small steel can lying along its two tags, a brass pulley on the shaft at the + end (the belt to the
## flywheel leaves from it), a black end bell with the two solder tags and a strap holding it to the board.
static func motor(n: Part3D) -> void:
	var L := 6.0 * P
	var can := MeshKit.mat(Color(0.70, 0.71, 0.72), 0.28, 1.0, {"aniso": 0.5})
	var r := 0.0062; var len := 0.020; var cx := L * 0.5 + 0.001; var cy := r + 0.0012
	n._body(PartsLab._cylmesh(r, len), can, Vector3(cx, cy, 0), Vector3(0, 0, PI / 2))
	n._body(PartsLab._cylmesh(r * 0.96, 0.0035), MeshKit.m("black_plastic"), Vector3(cx + len * 0.5 + 0.0017, cy, 0), Vector3(0, 0, PI / 2))
	for k in 3:   # crimp ribs round the can
		PartsLab._cyl(n, r + 0.0002, 0.0006, can, Vector3(cx - len * 0.5 + 0.004 + k * 0.006, cy, 0), Vector3(0, 0, PI / 2), 28)
	PartsLab._box(n, Vector3(0.003, 0.0004, 0.0150), MeshKit.m("steel"), Vector3(cx, 0.0004, 0), 0.0001)   # the strap's foot
	var strap := MeshKit.tube(PackedVector3Array([Vector3(cx, 0.0004, -0.0075), Vector3(cx, cy, -r - 0.0004), Vector3(cx, cy + r + 0.0004, 0), Vector3(cx, cy, r + 0.0004), Vector3(cx, 0.0004, 0.0075)]), 0.0005, 6)
	MeshKit.add(n, strap, MeshKit.m("steel"))
	var shaft := Node3D.new(); n.add_child(shaft); shaft.position = Vector3(cx - len * 0.5, cy, 0)
	PartsLab._cyl(shaft, 0.0007, 0.006, MeshKit.m("steel"), Vector3(-0.003, 0, 0), Vector3(0, 0, PI / 2), 12)
	var pulley := Node3D.new(); shaft.add_child(pulley); pulley.position = Vector3(-0.0055, 0, 0)
	PartsLab._cyl(pulley, 0.0028, 0.0024, PartsLab._brass(), Vector3.ZERO, Vector3(0, 0, PI / 2), 20)
	PartsLab._box(pulley, Vector3(0.0026, 0.0008, 0.0010), MeshKit.mat(Color(0.25, 0.18, 0.08), 0.5, 0.6), Vector3(0, 0.0025, 0), 0.0001)   # a set screw: the turn shows
	n.anim["spin"] = pulley
	n.anim["pulley_local"] = shaft.position + pulley.position
	for i in 2:
		var x := float(i) * L
		n._lead([Vector3(x, -T, 0), Vector3(x, 0.002, 0), Vector3(cx + (len * 0.5 + 0.003) * (1.0 if i == 1 else 0.6), cy - 0.002, 0.002 * (1 - 2 * i))])
	n._labels.append(MeshKit.label(n, "3 V", 0.000045, Vector3(cx, cy + r + 0.0003, 0), Color(0.15, 0.15, 0.16), true))

## R-2: the optical pickup on its sled. A die-cast block across the two guide rails, the objective lens on top (a dark lens in a
## black boot with two focus coils beside it), the laser diode can at the back with its flex strip down to the board. The lens
## glows a faint deep red while the diode lases (780 nm is at the edge of sight: a dim red is what a person sees).
static func pickup(n: Part3D) -> void:
	var L := 6.0 * P
	var cast := MeshKit.mat(Color(0.46, 0.47, 0.49), 0.45, 0.85, {"normal": 0.25})
	n._body(MeshKit.rounded_box(Vector3(L - 0.004, 0.0060, 0.0160), 0.0008), cast, Vector3(L * 0.5, 0.0042, 0))
	PartsLab._box(n, Vector3(0.012, 0.0030, 0.011), MeshKit.m("black_plastic"), Vector3(L * 0.5 - 0.004, 0.0085, 0), 0.0008)   # the lens boot
	for s in [-1, 1]: PartsLab._box(n, Vector3(0.0035, 0.0028, 0.0060), MeshKit.m("copper"), Vector3(L * 0.5 - 0.004, 0.0085, s * 0.0070), 0.0005)   # focus coils
	var lens := SphereMesh.new(); lens.radius = 0.0024; lens.height = 0.0024; lens.is_hemisphere = true; lens.radial_segments = 24; lens.rings = 8
	var lm := MeshKit.mat(Color(0.10, 0.08, 0.14), 0.04, 0.0, {"clearcoat": 1.0, "normal": 0.0, "rough_tex": false, "emission": Color(0.85, 0.05, 0.03), "emission_energy": 0.0})
	MeshKit.add(n, lens, lm, Vector3(L * 0.5 - 0.004, 0.0100, 0))
	n.anim["glow"] = lm
	PartsLab._cyl(n, 0.0028, 0.0050, MeshKit.mat(Color(0.75, 0.62, 0.30), 0.3, 1.0), Vector3(L - 0.006, 0.0065, 0), Vector3(0, 0, PI / 2), 18)   # the diode can
	MeshKit.add(n, MeshKit.rounded_box(Vector3(0.0040, 0.0004, 0.0090), 0.0002), MeshKit.mat(Color(0.85, 0.50, 0.10), 0.5, 0.0), Vector3(L - 0.0020, 0.0040, 0))   # flex strip
	for s in [-1, 1]:   # the sled's two bushings round the guide rails
		PartsLab._cyl(n, 0.0018, 0.0060, MeshKit.m("black_plastic"), Vector3(L * 0.5, 0.0030, s * 0.0090), Vector3(PI / 2, 0, 0), 14)
	for i in 2:
		var x := float(i) * L
		n._lead([Vector3(x, -T, 0), Vector3(x, 0.0012, 0)])
	n._labels.append(MeshKit.label(n, "780 nm", 0.000040, Vector3(L * 0.5 + 0.006, 0.0073, 0.0050), Color(0.12, 0.12, 0.13), true))

## R-3: the tube's anode on the board: the red rubber cap of the EHT lead, pressed on the anode button, with the thick red lead
## leaving it towards the tube (RepairGadget draws the rest of the lead to the tube's bell). The pad under the cap is where the HV
## probe goes ("under the anode cap"). Pin 1 is the tube's outer coating (aquadag), its earth strap a braided wire.
static func anode(n: Part3D) -> void:
	var L := 6.0 * P
	var red := MeshKit.mat(Color(0.62, 0.07, 0.05), 0.55, 0.0, {"normal": 0.2})
	var cup := SphereMesh.new(); cup.radius = 0.0075; cup.height = 0.0075; cup.is_hemisphere = true; cup.radial_segments = 28; cup.rings = 10
	n._body(cup, red, Vector3(0, 0.0012, 0))
	PartsLab._cyl(n, 0.0080, 0.0012, red, Vector3(0, 0.0012, 0), Vector3.ZERO, 28)   # the cap's skirt
	PartsLab._cyl(n, 0.0020, 0.0040, red, Vector3(0, 0.0085, 0), Vector3.ZERO, 16)   # where the lead enters
	var lead := MeshKit.tube(MeshKit.round_corners(PackedVector3Array([Vector3(0, 0.0100, 0), Vector3(0, 0.0160, 0), Vector3(-0.004, 0.0190, -0.006), Vector3(-0.012, 0.0200, -0.012)]), 0.004, 4), 0.0018, 12)
	n._body(lead, red)
	n.anim["lead_end_local"] = Vector3(-0.012, 0.0200, -0.012)
	# the coating's earth: a braided strap to pin 1, soldered
	n._body(MeshKit.rounded_box(Vector3(L - 0.010, 0.0008, 0.0030), 0.0003), MeshKit.mat(Color(0.72, 0.70, 0.66), 0.45, 1.0, {"normal": 0.6}), Vector3(L * 0.5 + 0.004, 0.0006, 0))
	PartsLab._cyl(n, 0.0022, 0.0020, MeshKit.m("solder"), Vector3(L, 0.0010, 0), Vector3.ZERO, 14)
	n._lead([Vector3(L, -T, 0), Vector3(L, 0.0012, 0)])
	n._lead([Vector3(0, -T, 0), Vector3(0, 0.0012, 0)])
	n._labels.append(MeshKit.label(n, "25 kV", 0.000050, Vector3(L * 0.5 + 0.004, 0.0016, 0.0042), Color(0.95, 0.88, 0.80), true))
