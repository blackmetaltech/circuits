class_name RepairParts
extends RefCounted
## Chapter 9 (Repairs): the customer's own parts on the three boards, drawn as what they are in the gadget. Same conventions as
## PartsLab: pin 0 at the origin, pin 1 at 6 pitches along +x (block2), y up from the board, +z towards the player. The nodes that
## move with an engine number go in `n.anim` (RepairDesk turns them): the capstan motor's pulley ("spin"), the laser's lens glow
## ("glow"). Presentation only.

const P := MeshKit.PITCH
const T := MeshKit.BOARD_T

## the job being built (set by the workbench before the board is made); a part may be drawn to fit its neighbours
static var job := ""

static func has(pid: String) -> bool: return pid in ["motor-capstan", "laser-cd", "crt-tube", "speaker-8", "bat-spring", "cells-aa", "fuse", "ind-pwr"]

static func build(n: Part3D, pid: String) -> void:
	match pid:
		"motor-capstan": motor(n)
		"laser-cd": pickup(n)
		"crt-tube": anode(n)
		"speaker-8": speaker(n)
		"bat-spring": spring(n)
		"cells-aa": cells(n)
		"fuse": fuse(n)
		"ind-pwr": coil(n)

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

## R-4: the 8 ohm speaker on the board: a round steel frame, a paper cone with a dust cap (it moves with the signal: `anim.cone`), two tags.
static func speaker(n: Part3D) -> void:
	var L := 6.0 * P
	var c := Vector3(L * 0.5, 0.0, 0.0)
	var k := 1.0 if job == "R-4" else 0.45   # R-5's speaker is drawn compact: it sits among the cell holders and the cable has to pass them
	PartsLab._cyl(n, 0.0135 * k, 0.0050, MeshKit.mat(Color(0.12, 0.12, 0.13), 0.5, 0.6), c + Vector3(0, 0.0030, 0), Vector3.ZERO, 40)
	var ring := TorusMesh.new(); ring.inner_radius = 0.0095 * k; ring.outer_radius = 0.0125 * k; ring.rings = 40; ring.ring_segments = 8
	n._body(ring, MeshKit.m("rubber"), c + Vector3(0, 0.0058, 0))
	var cone := CylinderMesh.new(); cone.top_radius = 0.0040 * k; cone.bottom_radius = 0.0100 * k; cone.height = 0.0040; cone.radial_segments = 40
	var cn := Node3D.new(); n.add_child(cn); cn.position = c + Vector3(0, 0.0052, 0); n.anim["cone"] = cn
	MeshKit.add(cn, cone, MeshKit.mat(Color(0.78, 0.74, 0.62), 0.85, 0.0, {"normal": 0.4}), Vector3(0, 0.0010, 0))
	var cap := SphereMesh.new(); cap.radius = 0.0040 * k; cap.height = 0.0040 * k; cap.is_hemisphere = true; cap.radial_segments = 20; cap.rings = 6
	MeshKit.add(cn, cap, MeshKit.m("grey_plastic"), Vector3(0, 0.0030, 0))
	for i in 2: n._lead([Vector3(float(i) * L, -T, 0), Vector3(float(i) * L, 0.0020, 0), Vector3(c.x + (float(i) - 0.5) * 0.014, 0.0035, 0)])
	n._labels.append(MeshKit.label(n, "8 ohm", 0.000040, c + Vector3(0, 0.0058, 0.0118 * k), Color(0.85, 0.85, 0.82), true))

## R-5: the battery spring: a steel tab on a small plastic block with a coil spring that presses on the cell. The faulty one (drift above 1)
## has a white crust of leaked cell on the tab and the spring's first turns.
static func spring(n: Part3D) -> void:
	var L := 6.0 * P
	var gold: bool = str(n.part.get("variant", "")) == "gold"
	var metal := MeshKit.m("gold") if gold else MeshKit.m("steel")
	n._body(MeshKit.rounded_box(Vector3(0.0100, 0.0030, 0.0100), 0.0004), MeshKit.m("black_plastic"), Vector3(0, 0.0018, 0))
	PartsLab._box(n, Vector3(0.0060, 0.0006, 0.0070), metal, Vector3(0, 0.0036, 0), 0.0002)   # the tab
	var pts := PackedVector3Array()
	for i in 37: pts.append(Vector3(0.002 + float(i) / 36.0 * (L - 0.007), 0.0044 + 0.0030 * (0.5 + 0.5 * sin(float(i) * 0.5 * TAU / 3.0 * 0.0)), 0.0024 * sin(float(i) / 36.0 * 6.0 * TAU)))
	MeshKit.add(n, MeshKit.tube(pts, 0.00035, 6), metal)
	PartsLab._box(n, Vector3(0.0080, 0.0030, 0.0100), MeshKit.m("black_plastic"), Vector3(L, 0.0018, 0), 0.0004)
	PartsLab._box(n, Vector3(0.0050, 0.0006, 0.0070), metal, Vector3(L, 0.0036, 0), 0.0002)
	if float(n.part.get("drift", 1.0)) > 1.5:
		var crust := MeshKit.mat(Color(0.90, 0.89, 0.84), 0.95, 0.0, {"normal": 0.6})
		for k in 5:
			var s := SphereMesh.new(); s.radius = 0.0012 + 0.0004 * float(k % 3); s.height = s.radius * 1.4
			MeshKit.add(n, s, crust, Vector3(-0.002 + float(k) * 0.0022, 0.0042, -0.0025 + 0.0018 * float(k % 3)))
	for i in 2: n._lead([Vector3(float(i) * L, -T, 0), Vector3(float(i) * L, 0.0016, 0)])

## R-5: the two cells in series, side by side, a red mark at the + end.
static func cells(n: Part3D) -> void:
	var L := 6.0 * P
	var shell := MeshKit.mat(Color(0.16, 0.30, 0.52), 0.35, 0.3, {"clearcoat": 0.3})
	for s in [-1, 1]:
		PartsLab._cyl(n, 0.0046, 0.0260, shell, Vector3(L * 0.5, 0.0054, s * 0.0052), Vector3(0, 0, PI / 2), 24)
		PartsLab._cyl(n, 0.0020, 0.0016, MeshKit.m("steel"), Vector3(L * 0.5 + 0.0136 * (1.0 if s > 0 else -1.0), 0.0054, s * 0.0052), Vector3(0, 0, PI / 2), 12)
	PartsLab._box(n, Vector3(0.0120, 0.0010, 0.0016), MeshKit.m("steel"), Vector3(L * 0.5 - 0.0050, 0.0102, 0), 0.0003)
	for i in 2: n._lead([Vector3(float(i) * L, -T, 0), Vector3(float(i) * L, 0.0030, 0), Vector3(L * 0.5 + (float(i) - 0.5) * 0.024, 0.0054, -0.0052 if i == 0 else 0.0052)])
	n._labels.append(MeshKit.label(n, "3 V", 0.000045, Vector3(L * 0.5, 0.0102, 0.0), Color(0.92, 0.92, 0.88), true))

## R-6: the fuse stands upright between its two pads (art read 12-07: lying along the board it was seen end-on, a ~40 px orange disc, and its
## glass and wire were never seen). A clear glass cartridge 13 mm across and 32 mm tall with brass caps, a whole silver wire inside. Once it has
## opened (the part is smoked) the glass stays clear but a soot smear clouds the middle and the wire is broken: two blackened stubs and a gap.
## The glass, wire and smear keep their own look when the rest of a burnt part is charred. Leads: the bottom cap's from the first pad, the top
## cap's down the side to the second.
static func fuse(n: Part3D) -> void:
	var L := 6.0 * P
	var capm := MeshKit.mat(Color(0.74, 0.77, 0.82), 0.30, 0.55, {"emission": Color(0.70, 0.73, 0.78), "emission_energy": 0.15, "normal": 0.0, "rough_tex": false})   # silver end caps: amber read as jelly, not metal (art read 12-07)
	var cx := L * 0.5; var zc := 0.0; var gr := 0.0036; var cap := 0.0055; var y0 := 0.0020; var glen := 0.0210
	var gy := y0 + cap + glen * 0.5; var ytop := y0 + 2.0 * cap + glen
	var glass := MeshKit.mat(Color(0.80, 0.90, 0.95, 0.20), 0.08, 0.0, {"alpha": 0.20, "normal": 0.0, "rough_tex": false})
	var keep: Array = []   # these keep their own look when the rest of a burnt part is charred
	keep.append(n._body(PartsLab._cylmesh(gr, glen), glass, Vector3(cx, gy, zc)))
	keep.append(PartsLab._cyl(n, gr + 0.0004, cap, capm, Vector3(cx, y0 + cap * 0.5, zc), Vector3.ZERO, 24))
	keep.append(PartsLab._cyl(n, gr + 0.0004, cap, capm, Vector3(cx, ytop - cap * 0.5, zc), Vector3.ZERO, 24))
	var tin := MeshKit.mat(Color(0.80, 0.83, 0.88), 0.35, 0.0, {"emission": Color(0.72, 0.76, 0.84), "emission_energy": 0.7, "normal": 0.0, "rough_tex": false})   # a bright silver wire: a metal one reflects the dark bench and vanishes in the glass, so it is lit from within
	var wy0 := y0 + cap; var wy1 := ytop - cap
	var ok_wire := Node3D.new(); n.add_child(ok_wire)   # whole: one straight bright wire from cap to cap
	MeshKit.add(ok_wire, MeshKit.tube(PackedVector3Array([Vector3(cx, wy0, zc), Vector3(cx, wy1, zc)]), 0.0010, 8), tin)
	var open_el := Node3D.new(); n.add_child(open_el)   # opened: two burnt stubs with a gap, soot round the gap
	var burnt := MeshKit.mat(Color(0.04, 0.035, 0.03), 0.8, 0.2)
	for sd in [-1, 1]:   # each stub: bright wire out of its cap, blackened over its last 2 mm; the two stubs leave a 5 mm gap (about 24 px at 1080p)
		var wy: float = wy0 if sd < 0 else wy1; var up: float = 1.0 if sd < 0 else -1.0
		MeshKit.add(open_el, MeshKit.tube(PackedVector3Array([Vector3(cx, wy, zc), Vector3(cx + up * 0.0003, wy + up * 0.0060, zc)]), 0.0010, 8), tin)
		MeshKit.add(open_el, MeshKit.tube(PackedVector3Array([Vector3(cx + up * 0.0003, wy + up * 0.0060, zc), Vector3(cx + up * 0.0006, wy + up * 0.0080, zc + 0.0003)]), 0.0010, 8), burnt)
	var soot := MeshKit.mat(Color(0.02, 0.02, 0.025, 0.70), 0.95, 0.0, {"alpha": 0.70, "normal": 0.0, "rough_tex": false})
	MeshKit.add(open_el, PartsLab._cylmesh(gr * 0.96, 0.0075), soot, Vector3(cx, gy, zc))   # the soot band on the glass round the gap (see-through: the gap shows)
	for k in [ok_wire, open_el]: for c in (k as Node3D).get_children(): c.set_meta("keep_look", true)
	for c in keep: (c as Node).set_meta("keep_look", true)
	n.anim["fuse_ok"] = ok_wire; n.anim["fuse_open"] = open_el
	var show := func(is_open: bool): ok_wire.visible = not is_open; open_el.visible = is_open
	show.call(false)
	n.set_meta("on_burn", show); n.set_meta("no_scorch", true)
	n._labels.append(MeshKit.label(n, "1 A", 0.000050, Vector3(cx, 0.0006, 0.0100), Color(0.92, 0.92, 0.88), true))
	n._lead([Vector3(0, -T, 0), Vector3(0, y0 + cap * 0.5, 0), Vector3(cx - gr - 0.0004, y0 + cap * 0.5, zc)])
	var zb := -(gr + 0.0005)   # the top cap's lead climbs beside the glass, not in front of the wire (it hid the wire and its gap), and stays inside the glass's own width so no jumper has to hop the part
	n._lead([Vector3(L, -T, 0), Vector3(L, 0.0012, zb), Vector3(L, ytop - cap * 0.5, zb), Vector3(cx, ytop - cap * 0.5, zb), Vector3(cx, ytop - cap * 0.5, zc - gr - 0.0004)])

## R-7: the boost coil: a ferrite drum with a copper winding lying along its two leads.
static func coil(n: Part3D) -> void:
	var L := 4.0 * P
	n._body(PartsLab._cylmesh(0.0050, 0.0100), MeshKit.mat(Color(0.20, 0.19, 0.18), 0.6, 0.0, {"normal": 0.4}), Vector3(L * 0.5, 0.0060, 0), Vector3(0, 0, PI / 2))
	for k in 6:
		var t := TorusMesh.new(); t.inner_radius = 0.0049; t.outer_radius = 0.0060; t.rings = 24; t.ring_segments = 8
		MeshKit.add(n, t, MeshKit.m("copper"), Vector3(L * 0.5 - 0.0035 + float(k) * 0.0014, 0.0060, 0), Vector3(0, 0, PI / 2))
	for s in [-1, 1]: PartsLab._cyl(n, 0.0062, 0.0008, MeshKit.mat(Color(0.20, 0.19, 0.18), 0.6), Vector3(L * 0.5 + s * 0.0058, 0.0060, 0), Vector3(0, 0, PI / 2), 20)
	for i in 2: n._lead([Vector3(float(i) * L, -T, 0), Vector3(float(i) * L, 0.0030, 0), Vector3(L * 0.5 + (float(i) - 0.5) * 0.012, 0.0030, 0)])
	n._labels.append(MeshKit.label(n, "47 uH", 0.000040, Vector3(L * 0.5, 0.0112, 0.0), Color(0.92, 0.92, 0.88), true))
