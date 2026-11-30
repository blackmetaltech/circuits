class_name RepairGadget
extends DeviceCase
## Chapter 9 (Repairs): the customer's gadget around the ticket's board. It is a DeviceCase, so the bench opens, closes and hands
## it back as it does every case ("closed", "open", "handed"); everything that comes off when it is opened is under `lid`.
## No brand, no logo: generic 1990s industrial design.
##   tape  R-1 portable cassette player: charcoal body, brushed top with a smoked window over the cassette, four keys, a headphone
##         jack, a tape counter. Opened, the top lifts off: the board, the cassette with its two reels, the capstan, the pinch
##         roller, the flywheel and the belt from the motor.
##   cd    R-2 portable CD player: a round body behind the board with the disc on its spindle and the sled rails; the top (round lid
##         and the front panel with the LCD and keys) lifts off.
##   crt   R-3 small television: the set stands behind the board, the chassis board slid out in front of it in a steel tray, the
##         red EHT lead from the anode cap to the tube. Opened, the rear hood lifts off: tube bell, neck, yoke, neck board.
## live() animates what the engine's gadget query says (RepairDesk calls it): reel and flywheel speed from the motor's rpm, the disc
## and the LCD from the laser current, the picture from B+.

const KINDS := {"R-1": "tape", "R-2": "cd", "R-3": "crt"}
const Y_MAT := -0.0152        ## the mat's top in this node's frame (the node sits at the board's origin height)
var kind := ""
var inner := Vector2.ZERO
var reels: Array = []         ## tape: [left hub, right hub]
var flywheel: Node3D
var capstan: Node3D
var belt: MeshInstance3D
var counter: Label3D
var disc: Node3D
var lcd: Label3D
var screen_mat: ShaderMaterial
var tv: Node3D                ## crt: the set (cabinet front, tube, base)
var tube_anode := Vector3.ZERO   ## crt: the anode button on the bell, in this node's frame
var hv_lead: MeshInstance3D
var door: Node3D              ## tape: the cassette door over the bay; cd: the round disc lid (both hinge up at their back edge)
var _door_open_deg := 0.0
var _tape_pos := 0.0
var _disc_t := 0.0
var _roll := 0.0
var _attached := false
var works := false            ## what the last live() showed (the flow reads it)
var shown := {}               ## what is on show: reel_rps, disc_rps, lcd, picture {on, shrink, bars}

static func kind_of(ticket_id: String) -> String: return str(KINDS.get(ticket_id, ""))

func build(board_inner: Vector2, ticket_id: String, title: String, customer: String) -> void:
	kind = kind_of(ticket_id); inner = board_inner
	lid = Node3D.new(); add_child(lid)
	match kind:
		"tape": _tape()
		"cd": _cd()
		"crt": _crt()
	_ticket_tag(ticket_id, title, customer)
	lid.transform = _lid_closed

## The board cover slides off to the mat in front (towards the player, where it hides nothing); the door over the mechanism hinges up.
func set_state(s: String, animate := true) -> void:
	super.set_state(s, animate)
	if door == null: return
	var deg := _door_open_deg if s == "open" else 0.0
	if not animate or not is_inside_tree(): door.rotation.x = deg_to_rad(-deg)
	else: create_tween().tween_property(door, "rotation:x", deg_to_rad(-deg), 0.8).set_trans(Tween.TRANS_CUBIC)

## ------------------------------------------------------------------------------------------------ shared pieces

func _shell(w: float, d: float, z0: float, h: float, col: Material, r := 0.004) -> void:
	var t := 0.003
	MeshKit.add(self, MeshKit.rounded_box(Vector3(w, t, d), 0.0012), col, Vector3(0, Y_MAT + t * 0.5, z0))
	for sx in [-1, 1]: MeshKit.add(self, MeshKit.rounded_box(Vector3(t, h, d), r * 0.4), col, Vector3(sx * (w - t) * 0.5, Y_MAT + h * 0.5, z0))
	for sz in [-1, 1]: MeshKit.add(self, MeshKit.rounded_box(Vector3(w, h, t), r * 0.4), col, Vector3(0, Y_MAT + h * 0.5, z0 + sz * (d - t) * 0.5))

func _screw(parent: Node3D, p: Vector3) -> void:
	var sc := CylinderMesh.new(); sc.top_radius = 0.0018; sc.bottom_radius = 0.0018; sc.height = 0.0008; sc.radial_segments = 16
	MeshKit.add(parent, sc, MeshKit.m("steel"), p)
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.0026, 0.0004, 0.0005), 0.0001), MeshKit.mat(Color(0.1, 0.1, 0.1), 0.6), p + Vector3(0, 0.0005, 0))
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.0005, 0.0004, 0.0026), 0.0001), MeshKit.mat(Color(0.1, 0.1, 0.1), 0.6), p + Vector3(0, 0.0005, 0))

func _key(parent: Node3D, p: Vector3, col: Color, mark: String, w := 0.011) -> void:
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(w, 0.0030, 0.0070), 0.0012), MeshKit.mat(col, 0.45, 0.0, {"clearcoat": 0.2}), p)
	if mark != "": MeshKit.label(parent, mark, 0.000060, p + Vector3(0, 0.0016, 0), Color(0.92, 0.92, 0.9) if col.get_luminance() < 0.5 else Color(0.1, 0.1, 0.1), false)

func _slots(parent: Node3D, c: Vector3, n: int, len: float, gap: float, along_x := true) -> void:
	var dark := MeshKit.mat(Color(0.02, 0.02, 0.022), 0.9)
	for i in n:
		var o := (float(i) - (n - 1) * 0.5) * gap
		MeshKit.add(parent, MeshKit.rounded_box(Vector3(len, 0.0010, 0.0018) if along_x else Vector3(0.0018, 0.0010, len), 0.0004), dark, c + (Vector3(0, 0, o) if along_x else Vector3(o, 0, 0)))

## The paper work-order tag on the mat at the front-left, tied on with string (the bench's tag, as DeviceCase draws it).
func _ticket_tag(ticket_id: String, title: String, customer: String) -> void:
	tag = Node3D.new(); add_child(tag)
	var fx := -size.x * 0.5 - 0.040; var fz := size.z * 0.5 - 0.012
	if kind == "crt": fx = -inner.x * 0.5 - 0.045; fz = inner.y * 0.5 + 0.012
	tag.position = Vector3(fx, Y_MAT + 0.0003, fz); tag.rotation.y = deg_to_rad(-8.0)
	MeshKit.add(tag, MeshKit.rounded_box(Vector3(0.066, 0.0006, 0.040), 0.001), MeshKit.mat(Color(0.62, 0.54, 0.36), 0.96, 0.0, {"normal": 0.5}))
	MeshKit.add(tag, MeshKit.rounded_box(Vector3(0.066, 0.0007, 0.008), 0.0005), MeshKit.mat(Color(0.62, 0.16, 0.10), 0.9), Vector3(0, 0.0001, -0.016))
	MeshKit.label(tag, "REPAIR  %s" % ticket_id, 0.00007, Vector3(-0.004, 0.0006, -0.016), Color(0.95, 0.92, 0.85), true)
	MeshKit.label(tag, title, 0.00013, Vector3(0.0, 0.0006, -0.001), Color(0.04, 0.04, 0.04), true)
	MeshKit.label(tag, "from %s" % customer, 0.00009, Vector3(0.0, 0.0006, 0.011), Color(0.10, 0.10, 0.10), true)

## ------------------------------------------------------------------------------------------------ R-1 cassette player

func _tape() -> void:
	var bay := 0.074
	var w := inner.x + 0.026; var d := inner.y + 0.026 + bay
	var zc := -bay * 0.5
	size = Vector3(w, 0.026, d)
	var body := MeshKit.mat(Color(0.13, 0.135, 0.145), 0.5, 0.0, {"normal": 0.12, "clearcoat": 0.15})
	_shell(w, d, zc, size.y, body)
	var zb := -inner.y * 0.5 - 0.013 - bay * 0.5   # the bay's centre
	# the deck plate in the bay, the cassette on its hubs, the capstan, the pinch roller and the flywheel
	MeshKit.add(self, MeshKit.rounded_box(Vector3(w - 0.008, 0.0016, bay - 0.004), 0.0006), MeshKit.mat(Color(0.30, 0.31, 0.32), 0.4, 0.8, {"normal": 0.3}), Vector3(0, Y_MAT + 0.010, zb))
	var cas := Node3D.new(); add_child(cas); cas.position = Vector3(-0.012, Y_MAT + 0.0172, zb)
	var shellm := MeshKit.mat(Color(0.10, 0.10, 0.11), 0.35, 0.0, {"alpha": 0.82, "clearcoat": 0.5})
	MeshKit.add(cas, MeshKit.rounded_box(Vector3(0.100, 0.0120, 0.063), 0.0020), shellm)
	MeshKit.add(cas, MeshKit.rounded_box(Vector3(0.088, 0.0005, 0.030), 0.0004), MeshKit.mat(Color(0.36, 0.33, 0.27), 0.95), Vector3(0, 0.0062, -0.016))   # the paper label (matte, under the lamp)
	MeshKit.add(cas, MeshKit.rounded_box(Vector3(0.088, 0.0006, 0.004), 0.0002), MeshKit.mat(Color(0.75, 0.20, 0.12), 0.8), Vector3(0, 0.0064, -0.026))
	MeshKit.add(cas, MeshKit.rounded_box(Vector3(0.058, 0.0006, 0.016), 0.0030), MeshKit.mat(Color(0.75, 0.8, 0.85), 0.05, 0.0, {"alpha": 0.35, "normal": 0.0, "rough_tex": false}), Vector3(0, 0.0064, 0.006))   # the window
	for i in 2:
		var hub := Node3D.new(); cas.add_child(hub); hub.position = Vector3(-0.0215 + i * 0.043, 0.0, 0.006)
		var pack := 0.0215 if i == 0 else 0.0135   # more tape on the supply reel: it has played a little
		var tp := CylinderMesh.new(); tp.top_radius = pack; tp.bottom_radius = pack; tp.height = 0.0060; tp.radial_segments = 40
		MeshKit.add(hub, tp, MeshKit.mat(Color(0.22, 0.13, 0.07), 0.55, 0.0))
		var hb := CylinderMesh.new(); hb.top_radius = 0.0065; hb.bottom_radius = 0.0065; hb.height = 0.0068; hb.radial_segments = 24
		MeshKit.add(hub, hb, MeshKit.mat(Color(0.92, 0.92, 0.9), 0.4))
		for k in 6:   # the hub's teeth: the turn shows
			var a := TAU * k / 6.0
			MeshKit.add(hub, MeshKit.rounded_box(Vector3(0.0018, 0.0070, 0.0012), 0.0002), MeshKit.mat(Color(0.05, 0.05, 0.05), 0.5), Vector3(cos(a) * 0.0042, 0, sin(a) * 0.0042), Vector3(0, -a, 0))
		reels.append(hub)
	# the capstan and pinch roller at the cassette's head edge (towards the player), the head between them
	var hz := zb + 0.0335
	capstan = Node3D.new(); add_child(capstan); capstan.position = Vector3(0.026, Y_MAT + 0.016, hz)
	PartsLab._cyl(capstan, 0.0012, 0.0110, MeshKit.m("steel"), Vector3.ZERO, Vector3.ZERO, 14)
	PartsLab._cyl(self, 0.0040, 0.0060, MeshKit.m("rubber"), Vector3(0.026, Y_MAT + 0.016, hz + 0.0055), Vector3.ZERO, 22)
	PartsLab._box(self, Vector3(0.010, 0.0080, 0.0040), MeshKit.m("brushed_alu"), Vector3(-0.012, Y_MAT + 0.016, hz + 0.0010), 0.0008)   # the play head
	flywheel = Node3D.new(); add_child(flywheel); flywheel.position = Vector3(w * 0.5 - 0.020, Y_MAT + 0.0125, zb + 0.004)
	PartsLab._cyl(flywheel, 0.0125, 0.0028, MeshKit.mat(Color(0.66, 0.66, 0.64), 0.3, 1.0, {"aniso": 0.4}), Vector3.ZERO, Vector3.ZERO, 40)
	for k in 3: PartsLab._box(flywheel, Vector3(0.0100, 0.0006, 0.0018), MeshKit.mat(Color(0.2, 0.2, 0.2), 0.6), Vector3(0, 0.0016, 0).rotated(Vector3.UP, 0) + Vector3(cos(TAU * k / 3) * 0.004, 0, sin(TAU * k / 3) * 0.004), 0.0002)
	# headphone jack on the left wall, a hold slide on the right
	PartsLab._cyl(self, 0.0034, 0.0030, MeshKit.m("brushed_alu"), Vector3(-w * 0.5 - 0.0008, Y_MAT + 0.016, zb - 0.01), Vector3(0, 0, PI / 2), 20)
	PartsLab._cyl(self, 0.0016, 0.0034, MeshKit.mat(Color(0.01, 0.01, 0.01), 0.8), Vector3(-w * 0.5 - 0.0010, Y_MAT + 0.016, zb - 0.01), Vector3(0, 0, PI / 2), 16)
	MeshKit.label(self, "PHONES", 0.000045, Vector3(-w * 0.5 - 0.0016, Y_MAT + 0.0225, zb - 0.01), Color(0.7, 0.7, 0.7), false, Vector3(0, -PI / 2, 0))
	# the top: brushed silver, a smoked window over the cassette, keys along the front, a counter, four screws
	var top := MeshKit.mat(Color(0.70, 0.71, 0.72), 0.32, 0.9, {"aniso": 0.6})
	var cd_ := inner.y + 0.026   # the board cover's depth (the bay has its own door)
	var cz := d * 0.5 - cd_ * 0.5   # the cover's centre, in the lid's frame (the lid sits at zc)
	MeshKit.add(lid, MeshKit.rounded_box(Vector3(w + 0.002, 0.0040, cd_ + 0.002), 0.0018), top, Vector3(0, 0, cz))
	# the cassette door: hinged on the bay's back edge, a big smoked window over the cassette
	door = Node3D.new(); add_child(door); door.position = Vector3(0, Y_MAT + size.y + 0.002, -d * 0.5 + zc)
	var dd := bay + 0.001
	# a frame round the window (not a plate under it: the reels must show through)
	var wx0 := -0.012 - 0.054; var wx1 := -0.012 + 0.054; var wz0 := dd * 0.5 - 0.030; var wz1 := dd * 0.5 + 0.030
	var ww := w + 0.002
	MeshKit.add(door, MeshKit.rounded_box(Vector3(ww, 0.0040, wz0), 0.0012), top, Vector3(0, 0, wz0 * 0.5))
	MeshKit.add(door, MeshKit.rounded_box(Vector3(ww, 0.0040, dd - wz1), 0.0012), top, Vector3(0, 0, (wz1 + dd) * 0.5))
	MeshKit.add(door, MeshKit.rounded_box(Vector3(wx0 + ww * 0.5, 0.0040, wz1 - wz0), 0.0012), top, Vector3((-ww * 0.5 + wx0) * 0.5, 0, dd * 0.5))
	MeshKit.add(door, MeshKit.rounded_box(Vector3(ww * 0.5 - wx1, 0.0040, wz1 - wz0), 0.0012), top, Vector3((ww * 0.5 + wx1) * 0.5, 0, dd * 0.5))
	MeshKit.add(door, MeshKit.rounded_box(Vector3(0.104, 0.0010, 0.056), 0.0035), MeshKit.mat(Color(0.30, 0.34, 0.38), 0.04, 0.0, {"alpha": 0.22, "clearcoat": 1.0, "normal": 0.0, "rough_tex": false}), Vector3(-0.012, 0.0022, dd * 0.5))

	_door_open_deg = 35.0   # low: open wider, it hid the scope's CH1 input
	var keys := [["STOP", Color(0.16, 0.16, 0.17)], ["PLAY", Color(0.20, 0.20, 0.21)], ["FF", Color(0.16, 0.16, 0.17)], ["REW", Color(0.16, 0.16, 0.17)]]
	for i in keys.size(): _key(lid, Vector3(-0.040 + i * 0.015, 0.0035, d * 0.5 - 0.012), keys[i][1], keys[i][0])
	MeshKit.add(lid, MeshKit.rounded_box(Vector3(0.022, 0.0012, 0.009), 0.0010), MeshKit.mat(Color(0.03, 0.03, 0.035), 0.3), Vector3(0.045, 0.0026, d * 0.5 - 0.012))
	counter = MeshKit.label(lid, "000", 0.000075, Vector3(0.045, 0.0034, d * 0.5 - 0.012), Color(0.92, 0.92, 0.88), true)
	_slots(lid, Vector3(0.030, 0.0022, -0.004), 7, 0.030, 0.004)
	for sx in [-1, 1]: for sz in [-1, 1]: _screw(lid, Vector3(sx * (w * 0.5 - 0.006), 0.0022, cz + sz * (cd_ * 0.5 - 0.006)))
	MeshKit.label(door, "AUTO REVERSE   TYPE I TAPE", 0.000045, Vector3(-0.012, 0.0023, dd * 0.5 + 0.034), Color(0.25, 0.25, 0.27), true)
	_lid_closed = Transform3D(Basis(), Vector3(0, Y_MAT + size.y + 0.002, zc))
	_lid_open = Transform3D(Basis(Vector3.UP, deg_to_rad(5.0)), Vector3(0.01, Y_MAT + 0.002, zc + cd_ + 0.012))

## the belt from the motor's pulley (under the board's back edge) round the flywheel, once the board's parts are drawn
func _tape_belt(pulley_world: Vector3) -> void:
	var a := to_local(pulley_world); a.y = Y_MAT + 0.0125
	var f := flywheel.position
	var pts := PackedVector3Array()
	var dir := Vector2(f.x - a.x, f.z - a.z).normalized(); var nrm := Vector2(-dir.y, dir.x)
	for s in [1, -1]:
		pts.append(Vector3(a.x + nrm.x * 0.0026 * s, a.y, a.z + nrm.y * 0.0026 * s))
		pts.append(Vector3(f.x + nrm.x * 0.0127 * s, a.y, f.z + nrm.y * 0.0127 * s))
	var line := PackedVector3Array([pts[0], pts[1], pts[3], pts[2], pts[0]])
	belt = MeshKit.add(self, MeshKit.tube(line, 0.0006, 6), MeshKit.mat(Color(0.04, 0.04, 0.045), 0.7))

## ------------------------------------------------------------------------------------------------ R-2 CD player

func _cd() -> void:
	var w := inner.x + 0.026; var d := inner.y + 0.026
	var R := 0.066
	var zb := -d * 0.5 - R + 0.010
	size = Vector3(w, 0.024, d + 2.0 * R - 0.010)
	var body := MeshKit.mat(Color(0.50, 0.52, 0.54), 0.62, 0.0, {"normal": 0.0, "rough_tex": false, "clearcoat": 0.15})   # flat matte plastic (the art read: no mottled finish)
	_shell(w, d, 0.0, size.y, body)
	var drum := CylinderMesh.new(); drum.top_radius = R; drum.bottom_radius = R; drum.height = size.y; drum.radial_segments = 64
	MeshKit.add(self, drum, body, Vector3(0, Y_MAT + size.y * 0.5, zb))
	var well := CylinderMesh.new(); well.top_radius = R - 0.004; well.bottom_radius = R - 0.004; well.height = 0.002; well.radial_segments = 64
	MeshKit.add(self, well, MeshKit.mat(Color(0.08, 0.08, 0.09), 0.7), Vector3(0, Y_MAT + size.y - 0.0005, zb))
	# the sled rails from the spindle towards the pickup, the spindle motor and the disc
	for s in [-1, 1]:
		PartsLab._cyl(self, 0.0012, 0.070, MeshKit.m("steel"), Vector3(0.0425 + s * 0.009, Y_MAT + size.y - 0.004, zb + 0.040), Vector3(PI / 2, 0, 0), 12)
	PartsLab._cyl(self, 0.0090, 0.0040, MeshKit.m("brushed_alu"), Vector3(0, Y_MAT + size.y - 0.002, zb), Vector3.ZERO, 32)
	disc = Node3D.new(); add_child(disc); disc.position = Vector3(0, Y_MAT + size.y + 0.0012, zb)
	var dm := CylinderMesh.new(); dm.top_radius = 0.060; dm.bottom_radius = 0.060; dm.height = 0.0012; dm.radial_segments = 72
	MeshKit.add(disc, dm, MeshKit.mat(Color(0.78, 0.80, 0.84), 0.08, 1.0, {"aniso": 0.9, "clearcoat": 1.0, "normal": 0.0}))
	var lab := CylinderMesh.new(); lab.top_radius = 0.040; lab.bottom_radius = 0.040; lab.height = 0.0013; lab.radial_segments = 64
	MeshKit.add(disc, lab, MeshKit.mat(Color(0.10, 0.22, 0.32), 0.6), Vector3(0, 0.0001, 0))
	MeshKit.add(disc, MeshKit.rounded_box(Vector3(0.050, 0.0004, 0.006), 0.0005), MeshKit.mat(Color(0.95, 0.62, 0.15), 0.7), Vector3(0, 0.0009, -0.020))   # the label's stripe: the turn shows
	var hub := CylinderMesh.new(); hub.top_radius = 0.0075; hub.bottom_radius = 0.0075; hub.height = 0.0030; hub.radial_segments = 24
	MeshKit.add(disc, hub, MeshKit.m("black_plastic"), Vector3(0, 0.0012, 0))
	MeshKit.label(disc, "MIX 1994", 0.000080, Vector3(0, 0.0009, 0.020), Color(0.92, 0.90, 0.84), false)
	# the top: the round lid over the disc and the front panel over the board, one moulding; LCD and keys on the panel
	var topm := MeshKit.mat(Color(0.66, 0.67, 0.69), 0.34, 0.85, {"aniso": 0.6, "normal": 0.0})   # brushed aluminium
	var lidc := CylinderMesh.new(); lidc.top_radius = R + 0.001; lidc.bottom_radius = R + 0.001; lidc.height = 0.0050; lidc.radial_segments = 64
	door = Node3D.new(); add_child(door); door.position = Vector3(0, Y_MAT + size.y + 0.0025, zb - R)   # the disc lid, hinged at its back
	MeshKit.add(door, lidc, topm, Vector3(0, 0, R))
	MeshKit.add(lid, MeshKit.rounded_box(Vector3(w + 0.002, 0.0050, d + 0.002), 0.0020), topm)
	var ring := TorusMesh.new(); ring.inner_radius = 0.034; ring.outer_radius = 0.036; ring.rings = 48
	MeshKit.add(door, ring, MeshKit.mat(Color(0.35, 0.36, 0.38), 0.3, 0.8), Vector3(0, 0.0026, R))
	MeshKit.label(door, "ANTI-SKIP  1-BIT DAC", 0.000048, Vector3(0, 0.0028, R - 0.045), Color(0.25, 0.25, 0.28), true)
	_door_open_deg = 22.0   # low: wider hid the scope
	MeshKit.add(lid, MeshKit.rounded_box(Vector3(0.050, 0.0014, 0.016), 0.0012), MeshKit.mat(Color(0.05, 0.06, 0.05), 0.3), Vector3(-0.020, 0.0028, d * 0.5 - 0.020))
	MeshKit.add(lid, MeshKit.rounded_box(Vector3(0.046, 0.0006, 0.012), 0.0008), MeshKit.mat(Color(0.48, 0.55, 0.42), 0.4, 0.0, {"emission": Color(0.25, 0.32, 0.18), "emission_energy": 0.15}), Vector3(-0.020, 0.0036, d * 0.5 - 0.020))
	lcd = MeshKit.label(lid, "", 0.000085, Vector3(-0.020, 0.0041, d * 0.5 - 0.020), Color(0.08, 0.10, 0.07), true)
	var keys := [["PLAY", Color(0.22, 0.24, 0.26)], ["STOP", Color(0.22, 0.24, 0.26)], ["SKIP", Color(0.22, 0.24, 0.26)]]
	for i in keys.size(): _key(lid, Vector3(0.018 + i * 0.016, 0.0034, d * 0.5 - 0.020), keys[i][1], keys[i][0], 0.012)
	MeshKit.add(lid, MeshKit.rounded_box(Vector3(0.012, 0.0030, 0.020), 0.0014), MeshKit.mat(Color(0.20, 0.42, 0.70), 0.4), Vector3(0.0, 0.0030, -d * 0.5 + 0.004))   # the lid's open latch
	for sx in [-1, 1]: _screw(lid, Vector3(sx * (w * 0.5 - 0.006), 0.0028, d * 0.5 - 0.006))
	_lid_closed = Transform3D(Basis(), Vector3(0, Y_MAT + size.y + 0.0025, 0))
	_lid_open = Transform3D(Basis(Vector3.UP, deg_to_rad(-5.0)), Vector3(0.01, Y_MAT + 0.0025, d + 0.012))
	_set_lcd("")

func _set_lcd(t: String) -> void:
	if lcd: lcd.text = t

## ------------------------------------------------------------------------------------------------ R-3 television

func _crt() -> void:
	# the chassis tray round the slid-out board: a low steel pan with folded edges
	var w := inner.x + 0.026; var d := inner.y + 0.026
	size = Vector3(w, 0.018, d)
	var steel := MeshKit.mat(Color(0.55, 0.56, 0.57), 0.42, 0.9, {"normal": 0.35})
	_shell(w, d, 0.0, size.y, steel, 0.0015)
	for sx in [-1, 1]: for sz in [-1, 1]: _screw(self, Vector3(sx * (w * 0.5 - 0.006), Y_MAT + size.y + 0.0004, sz * (d * 0.5 - 0.006)))
	MeshKit.add(self, MeshKit.rounded_box(Vector3(w * 0.8, 0.010, 0.0008), 0.0004), MeshKit.mat(Color(0.03, 0.03, 0.03), 0.7), Vector3(0, Y_MAT + size.y * 0.55, d * 0.5 + 0.0002))
	MeshKit.label(self, "LIVE CHASSIS: USE THE ISOLATION TRANSFORMER", 0.000058, Vector3(0, Y_MAT + size.y * 0.55, d * 0.5 + 0.0009), Color(0.95, 0.90, 0.78), false, Vector3.ZERO)
	# the line output transformer on the tray, right of the board
	var fb := Node3D.new(); add_child(fb); fb.position = Vector3(w * 0.5 + 0.026, Y_MAT, -0.010)
	PartsLab._box(fb, Vector3(0.034, 0.004, 0.034), MeshKit.m("fr4"), Vector3(0, 0.002, 0), 0.0006)
	PartsLab._cyl(fb, 0.0135, 0.030, MeshKit.m("black_epoxy"), Vector3(0, 0.019, 0), Vector3.ZERO, 32)
	PartsLab._cyl(fb, 0.0100, 0.006, MeshKit.m("black_epoxy"), Vector3(0, 0.037, 0), Vector3.ZERO, 24)
	PartsLab._cyl(fb, 0.0030, 0.010, MeshKit.mat(Color(0.62, 0.07, 0.05), 0.55), Vector3(0, 0.026, -0.012), Vector3(PI / 2, 0, 0), 14)   # the EHT exit
	PartsLab._cyl(fb, 0.0022, 0.003, MeshKit.mat(Color(0.25, 0.26, 0.28), 0.5), Vector3(0.006, 0.041, 0.004), Vector3.ZERO, 12)   # focus and screen trimmers
	PartsLab._cyl(fb, 0.0022, 0.003, MeshKit.mat(Color(0.25, 0.26, 0.28), 0.5), Vector3(-0.006, 0.041, 0.004), Vector3.ZERO, 12)
	MeshKit.label(fb, "LINE OUTPUT", 0.000060, Vector3(0, 0.020, 0.0138), Color(0.85, 0.85, 0.82), false, Vector3.ZERO)
	# the set: behind and left of the board, turned a little towards the player
	tv = Node3D.new(); add_child(tv)
	tv.position = Vector3(-0.235, Y_MAT, -0.235); tv.rotation.y = deg_to_rad(48.0)   # left of the scope, clear of its screen
	var cab := MeshKit.mat(Color(0.20, 0.21, 0.22), 0.55, 0.0, {"normal": 0.15})
	var W := 0.200; var H := 0.172; var D := 0.190; var fz := D * 0.5
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(W, 0.012, D), 0.003), cab, Vector3(0, 0.006, 0))   # base
	# the front bezel: four bars round the screen and the control strip below it
	var sw := 0.150; var sh := 0.112; var sy := 0.012 + 0.024 + sh * 0.5
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(W, 0.024, 0.026), 0.003), cab, Vector3(0, 0.012 + 0.012, fz - 0.013))
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(W, H - 0.036 - sh, 0.026), 0.003), cab, Vector3(0, sy + sh * 0.5 + (H - 0.036 - sh) * 0.5, fz - 0.013))
	for sx in [-1, 1]: MeshKit.add(tv, MeshKit.rounded_box(Vector3((W - sw) * 0.5, sh, 0.026), 0.003), cab, Vector3(sx * (sw * 0.5 + (W - sw) * 0.25), sy, fz - 0.013))
	var bez := MeshKit.mat(Color(0.06, 0.06, 0.065), 0.6)
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(sw + 0.006, sh + 0.006, 0.004), 0.004), bez, Vector3(0, sy, fz - 0.026))
	var face := PlaneMesh.new(); face.size = Vector2(sw, sh); face.subdivide_width = 24; face.subdivide_depth = 18
	screen_mat = ShaderMaterial.new(); screen_mat.shader = load("res://look2/repairs/crt_screen.gdshader")
	var fm := MeshKit.add(tv, face, null, Vector3(0, sy, fz - 0.024), Vector3(PI / 2, 0, 0))
	fm.material_override = screen_mat
	for i in 3: PartsLab._cyl(tv, 0.0055, 0.006, MeshKit.mat(Color(0.65, 0.66, 0.68), 0.35, 0.8), Vector3(0.060 + i * 0.020, 0.024, fz + 0.002), Vector3(PI / 2, 0, 0), 20)
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(0.016, 0.009, 0.004), 0.0015), MeshKit.mat(Color(0.12, 0.12, 0.13), 0.4), Vector3(-0.090, 0.024, fz + 0.001))   # the power key
	_slots(tv, Vector3(-0.035, 0.024, fz + 0.0005), 1, 0.060, 0.0)
	# the tube: the bell behind the face, the neck, the yoke on the neck, the neck board, the anode button on top of the bell
	var tubem := MeshKit.mat(Color(0.10, 0.11, 0.12), 0.25, 0.3, {"clearcoat": 0.4})
	var bell := CylinderMesh.new(); bell.top_radius = 0.022; bell.bottom_radius = 0.080; bell.height = 0.090; bell.radial_segments = 4; bell.rings = 1
	var bmi := MeshKit.add(tv, bell, MeshKit.mat(Color(0.12, 0.13, 0.14), 0.35, 0.0, {"normal": 0.5}), Vector3(0, sy, fz - 0.026 - 0.045), Vector3(-PI / 2, PI / 4, 0))
	bmi.rotation = Vector3(-PI / 2, 0, 0); bmi.rotate_object_local(Vector3.UP, PI / 4)
	PartsLab._cyl(tv, 0.0130, 0.056, MeshKit.mat(Color(0.75, 0.80, 0.78), 0.05, 0.0, {"alpha": 0.6, "clearcoat": 1.0, "normal": 0.0, "rough_tex": false}), Vector3(0, sy, fz - 0.137), Vector3(PI / 2, 0, 0), 24)
	var yoke := CylinderMesh.new(); yoke.top_radius = 0.018; yoke.bottom_radius = 0.028; yoke.height = 0.024; yoke.radial_segments = 32
	MeshKit.add(tv, yoke, MeshKit.mat(Color(0.62, 0.30, 0.12), 0.45, 0.7), Vector3(0, sy, fz - 0.112), Vector3(PI / 2, 0, 0))
	PartsLab._box(tv, Vector3(0.045, 0.045, 0.003), MeshKit.m("fr4"), Vector3(0, sy, fz - 0.168), 0.0006)
	PartsLab._cyl(tv, 0.010, 0.012, MeshKit.m("black_plastic"), Vector3(0, sy, fz - 0.162), Vector3(PI / 2, 0, 0), 20)
	tube_anode = tv.position + Vector3(0, sy + 0.040, fz - 0.080).rotated(Vector3.UP, tv.rotation.y)
	var cup := SphereMesh.new(); cup.radius = 0.010; cup.height = 0.010; cup.is_hemisphere = true; cup.radial_segments = 24; cup.rings = 8
	MeshKit.add(tv, cup, MeshKit.mat(Color(0.62, 0.07, 0.05), 0.55), Vector3(0, sy + 0.040, fz - 0.080))
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(0.008, 0.050, 0.004), 0.001), MeshKit.mat(Color(0.70, 0.68, 0.64), 0.5, 1.0, {"normal": 0.6}), Vector3(0.048, sy + 0.008, fz - 0.050))   # the aquadag earth spring
	# the rear hood (the lid): top, sides and back in one moulding, vents in the top and the back
	var hood := Node3D.new(); lid.add_child(hood)
	var hz := -0.020
	MeshKit.add(hood, MeshKit.rounded_box(Vector3(W, 0.004, D - 0.026), 0.002), cab, Vector3(0, H * 0.5, hz))
	for sx in [-1, 1]: MeshKit.add(hood, MeshKit.rounded_box(Vector3(0.004, H, D - 0.026), 0.002), cab, Vector3(sx * (W - 0.004) * 0.5, 0, hz))
	MeshKit.add(hood, MeshKit.rounded_box(Vector3(W, H, 0.004), 0.002), cab, Vector3(0, 0, hz - (D - 0.026) * 0.5))
	_slots(hood, Vector3(0, H * 0.5 + 0.0022, hz - 0.03), 9, 0.150, 0.008)
	MeshKit.label(hood, "DANGER  HIGH VOLTAGE INSIDE", 0.000080, Vector3(0, 0.03, hz - (D - 0.026) * 0.5 - 0.0025), Color(0.9, 0.75, 0.15), false, Vector3(0, PI, 0))
	var tvb := Transform3D(Basis(Vector3.UP, tv.rotation.y), tv.position)
	_lid_closed = tvb * Transform3D(Basis(), Vector3(0, 0.012 + H * 0.5 - 0.001, -0.0))
	_lid_open = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), tv.position + Vector3(-0.26, 0.012 + H * 0.5 - 0.001, -0.06))   # set down well to the left, clear of the open set
	_screen(0.0, 1.0, 0.0)

func _screen(on: float, shrink: float, bars: float) -> void:
	if screen_mat == null: return
	screen_mat.set_shader_parameter("on", on); screen_mat.set_shader_parameter("shrink", shrink); screen_mat.set_shader_parameter("bars", bars)
	screen_mat.set_shader_parameter("roll", _roll)
	shown["picture"] = {"on": on, "shrink": shrink, "bars": bars}

## the red EHT lead from the anode cap on the board up and over to the anode button on the bell
func _crt_lead(cap_world: Vector3) -> void:
	var a := to_local(cap_world)
	var b := tube_anode + Vector3(0, 0.004, 0)
	# up out of the cap, down over the tray's back rim, along the mat, then up the bell to the anode: a heavy lead that lies, not a bow
	var rim := Vector3(a.x - 0.01, Y_MAT + size.y + 0.006, -size.z * 0.5 - 0.002)
	var mat_pt := Vector3(lerpf(a.x, b.x, 0.55), Y_MAT + 0.003, lerpf(rim.z, b.z, 0.5))
	var foot := Vector3(b.x + 0.03, Y_MAT + 0.02, b.z + 0.05)
	var ctrl := PackedVector3Array([a, a + Vector3(0, 0.012, -0.006), rim + Vector3(0, 0.004, 0), rim + Vector3(0, -0.008, -0.012), mat_pt, foot, b + Vector3(0.006, 0.01, 0.006), b])
	var pts := MeshKit.round_corners(ctrl, 0.012, 5)
	hv_lead = MeshKit.add(self, MeshKit.tube(pts, 0.0022, 10), MeshKit.mat(Color(0.62, 0.07, 0.05), 0.55, 0.0, {"normal": 0.2}))
	hv_lead.set_meta(CableRoute.META_NONE, true)   # a lead of the set, not an obstacle box (its box would span half the bench)

## ------------------------------------------------------------------------------------------------ after the board is drawn

## The belt (tape) and the EHT lead (crt) join the gadget to the board's parts; called once their models exist.
func attach(parts: Dictionary) -> void:
	if _attached: return
	match kind:
		"tape":
			var m: Part3D = parts.get("f1", null)
			if m == null or not m.anim.has("pulley_local"): return
			_tape_belt(m.to_global(m.anim.pulley_local))
		"crt":
			var t: Part3D = parts.get("f7", null)
			if t == null or not t.anim.has("lead_end_local"): return
			_crt_lead(t.to_global(t.anim.lead_end_local))
	_attached = true

## ------------------------------------------------------------------------------------------------ live

## g: the engine's gadget query ({} when off); powered: the bench is on. Presentation only.
func live(g: Dictionary, powered: bool, dt: float) -> void:
	var on := powered and not g.is_empty()
	works = on and bool(g.get("works", false))
	var ratio := float(g.get("ratio", 0.0)) if on else 0.0
	match kind:
		"tape":
			var rps := 1.1 * clampf(ratio, 0.0, 1.5)   # the take-up hub turns about once a second at speed
			_tape_pos += rps * dt
			for i in reels.size(): (reels[i] as Node3D).rotation.y = -_tape_pos * TAU * (0.62 if i == 0 else 1.0)
			if flywheel: flywheel.rotation.y = -_tape_pos * TAU * 4.0
			if capstan: capstan.rotation.y = -_tape_pos * TAU * 18.0
			if counter: counter.text = "%03d" % (int(_tape_pos * 2.0) % 1000)
			shown["reel_rps"] = rps
		"cd":
			var spins := on and bool(g.get("spindle", false))
			var rps := 4.0 if spins else 0.0
			_disc_t += dt * (1.0 if spins else 0.0)
			if disc: disc.rotation.y = -_disc_t * rps * TAU
			if not on: _set_lcd("")
			elif spins: _set_lcd("01  %d:%02d" % [int(_disc_t) / 60, int(_disc_t) % 60])
			else: _set_lcd("no disc" if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.6 else "")
			shown["disc_rps"] = rps
			shown["lcd"] = lcd.text if lcd else ""
		"crt":
			_roll = fmod(_roll + dt * 0.35, 1.0)
			if not on or float(g.get("value", 0.0)) <= 0.0 and float(g.get("amount", 0.0)) <= 0.0: _screen(0.0, 1.0, 0.0)
			else:
				var amount := float(g.get("amount", 0.0)); var ripple := float(g.get("extra", 0.0))
				var shrink := 1.0 if works else lerpf(0.55, 0.92, clampf(amount, 0.0, 1.0))
				var bars := clampf(ripple / 120.0, 0.0, 0.85)
				var flick := 1.0 if works else (0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.013)))
				_screen(flick * (1.0 if works else 0.8), shrink, bars)
	shown["works"] = works
