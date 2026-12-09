class_name RepairGadget
extends DeviceCase
## Chapter 9 (Repairs): the customer's gadget on the mat, at its own size, and its board pulled out on a service tray in front of the
## bench (the board is the job's board; a flat cable joins it to the gadget). It is a DeviceCase, so the bench opens, closes and hands
## it back as it does every case ("closed", "open", "handed"): `lid` is the service tray's cover over the board; `door` is what opens
## on the gadget itself. No brand, no logo: generic 1990s industrial design, and the CC0 models have their marks painted out.
##   tape  R-1 portable cassette player (CC0 model, Poly Haven "portable_cassette_player"): lies on its back, the cassette door up;
##         opened, the door swings out and the cassette in the well shows its hubs; the capstan and pinch roller at its edge, the
##         flywheel and belt under a cut-out in the deck; headphones plugged in and lying on the mat.
##   cd    R-2 portable CD player (procedural): a round clamshell with a hinge at the back, an LCD and a key row on the front edge;
##         opened, the lid stands up and shows the disc on its spindle and the pickup on its rails in the slot.
##   crt   R-3 small television (CC0 model, Poly Haven "television_02", scaled to a 10-inch set): opened, the rear hood comes off
##         (the model is cut behind the bezel) and shows the tube's bell, neck, yoke, neck board and the anode cap with its lead.
## live() animates what the engine's gadget query says (RepairDesk calls it): reels and counter from the motor's rpm, the disc and
## the LCD from the laser current, the picture from the reservoir voltage.

const KINDS := {"R-1": "tape", "R-2": "cd", "R-3": "crt", "R-4": "boombox", "R-5": "handheld", "R-6": "vcr", "R-7": "pager"}
const Y_MAT := -0.0152        ## the mat's top in this node's frame (the node sits at the board's origin height)
const TAPE_GLTF := "res://look2/assets/models/portable_cassette_player/portable_cassette_player_2k.gltf"
const TV_GLTF := "res://look2/assets/models/television_02/television_02_2k.gltf"
## where the gadget stands on the mat, from the board's centre (this node's frame): [x, z, yaw in degrees]
const SPOT := {"tape": [-0.105, -0.135, 28.0], "cd": [-0.105, -0.140, 20.0], "crt": [-0.200, -0.215, 34.0],
	"boombox": [-0.170, -0.120, 12.0], "handheld": [-0.300, -0.140, 18.0], "vcr": [-0.150, -0.215, 10.0], "pager": [-0.200, -0.150, 20.0]}
## where the work-order tag lies, from the gadget (its own axes): the small ones keep the R-1 spot, the wide ones put it by the front corner
const TAG_AT := {"boombox": Vector3(-0.10, 0.0, 0.11), "vcr": Vector3(-0.09, 0.0, 0.13)}
const TV_SCALE := 0.62        ## the model is a 14-inch set (40 cm wide); at 0.62 it is a 10-inch portable
const TV_CUT := 0.064         ## model z behind which the hood is (the bezel and the glass are in front of it)

var kind := ""
var inner := Vector2.ZERO
var body: Node3D              ## the gadget itself (the SPOT transform)
var reels: Array = []         ## tape: [left hub, right hub]
var flywheel: Node3D
var capstan: Node3D
var belt: MeshInstance3D
var counter: Label3D
var disc: Node3D
var lcd: Label3D
var cones: Array = []          ## boombox: the two speaker cones [left, right]
var cone_z0: Array = []
var lamps: Array = []          ## boombox: the level lamps
var antenna: Node3D            ## boombox: the aerial (stands up closed, lies flat when the case is open)
var note: Node3D               ## handheld: the small note sign in the screen's corner (the beeper plays)
var glass_mat: StandardMaterial3D   ## handheld, vcr, pager: the lit glass of the window
var led_halo: MeshInstance3D       ## pager: the glow round the red lamp while it is lit
var led_mat: StandardMaterial3D     ## vcr: the tape flap lamp; pager: the red message lamp
var sprite: Node3D             ## handheld: the picture on the LCD
var pix: Array = []
var _base_pos := Vector3.ZERO
var _base_yaw := 0.0
var _wob := 0.0
var screen_mat: ShaderMaterial
var tv: Node3D                ## crt: the set (model, tube, screen) in the set's own frame
var tube_anode := Vector3.ZERO   ## crt: the anode button on the bell, in this node's frame
var hv_lead: MeshInstance3D
var door: Node3D              ## tape: the cassette door; cd: the disc lid; crt: the rear hood
var service: Node3D             ## the service tray, brought out with the board when the case opens (hidden closed)
var ribbon: MeshInstance3D
var _door_open := Transform3D()
var _door_closed := Transform3D()
var _tv_mats: Array = []      ## crt: the model's cut materials (cut on when the hood is off)
var mirror_mat: ShaderMaterial   ## crt: the bench mirror in front of the turned set shows the picture
var mirror: Node3D
var _yaw_front := 0.0
var _yaw_back := 0.0
var _cap_world := Vector3.ZERO
var _lead_yaw := INF
var _tape_pos := 0.0
var _disc_t := 0.0
var _clk := 0.0   ## the gadget's own clock (live() dt): its blinks and pulses follow pause and a fixed-step recorder, not the wall clock
var _roll := 0.0
var _attached := false
var works := false            ## what the last live() showed (the flow reads it)
var shown := {}               ## what is on show: reel_rps, disc_rps, lcd, picture {on, shrink, bars}

static func kind_of(ticket_id: String) -> String: return str(KINDS.get(ticket_id, ""))

func build(board_inner: Vector2, ticket_id: String, title: String, customer: String) -> void:
	kind = kind_of(ticket_id); inner = board_inner
	_tray()
	body = Node3D.new(); add_child(body)
	var sp: Array = SPOT.get(kind, [0.0, -0.15, 0.0])
	body.position = Vector3(sp[0], 0.0, sp[1]); body.rotation.y = deg_to_rad(sp[2])
	match kind:
		"tape": _tape()
		"cd": _cd()
		"crt": _crt()
		"boombox": GadgetForms.boombox(self)
		"handheld": GadgetForms.handheld(self)
		"vcr": GadgetForms.vcr(self)
		"pager": GadgetForms.pager(self)
	_base_pos = body.position; _base_yaw = body.rotation.y
	_ticket_tag(ticket_id, title, customer)

## The service tray's cover slides off to the mat in front; the gadget's own door, lid or hood opens.
func set_state(s: String, animate := true) -> void:
	super.set_state(s, animate)
	_show_service(s == "open")
	if OPEN_POSE.has(kind): _open_pose(s == "open", animate)
	if door == null: return
	var opened := s == "open"
	var target := _door_open if opened else _door_closed
	if kind == "crt":
		_cut(opened)
		if mirror: mirror.visible = opened
		var yaw := _yaw_back if opened else _yaw_front
		if not animate or not is_inside_tree(): body.rotation.y = yaw
		else: create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).tween_property(body, "rotation:y", yaw, 1.2)
	if not animate or not is_inside_tree():
		door.transform = target
		if kind == "crt": door.visible = not opened
	else:
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		if kind == "crt":
			door.visible = true
			tw.tween_property(door, "transform", target, 0.9)
			if opened: tw.tween_callback(func(): door.visible = false)
		else: tw.tween_property(door, "transform", target, 0.8)

## Open, the wide gadgets step into the clear band behind the tray, out from under the ticket and clear of the scope's screen: R-4 back and
## smaller (the aerial laid along the top), R-5 and R-7 right of their closed place so the back half they slide out sits in the frame too, R-6 back and smaller.
const OPEN_POSE := {"boombox": {"pos": Vector3(-0.075, 0.0, -0.105), "scale": 0.42}, "handheld": {"pos": Vector3(-0.092, 0.0, -0.026), "scale": 0.92}, "vcr": {"pos": Vector3(-0.050, 0.0, -0.190), "scale": 0.60}, "pager": {"pos": Vector3(-0.165, 0.0, -0.020), "scale": 1.0}}
func _open_pose(opened: bool, animate: bool) -> void:
	if body == null: return
	var sp: Array = SPOT[kind]; var op: Dictionary = OPEN_POSE[kind]
	var p := (op.pos as Vector3) if opened else Vector3(float(sp[0]), 0.0, float(sp[1]))
	var sc := float(op.scale) if opened else 1.0
	var ar := Basis(Vector3.BACK, deg_to_rad(-84.0)) if opened else Basis(Vector3.BACK, deg_to_rad(-80.0))   # closed it leans right, off the scope's label; open it lies along the top towards the right, clear of the scope's readout
	_base_pos = p
	if not animate or not is_inside_tree():
		body.position = p; body.scale = Vector3.ONE * sc
		if antenna: antenna.basis = ar
	else:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(body, "position", p, 0.8); tw.tween_property(body, "scale", Vector3.ONE * sc, 0.8)
		if antenna: tw.tween_property(antenna, "basis", ar, 0.8)

## The service tray's box in world axes (the leads from the instruments cross its walls onto the board), or null before it is built.
func tray_box() -> Variant:
	if service == null: return null
	var o := service.global_position
	return AABB(Vector3(o.x - size.x * 0.5, o.y + Y_MAT, o.z - size.z * 0.5), size)

## The tray, the board's cable and the set's EHT lead are on the bench only while the case is open.
func _show_service(on: bool) -> void:
	if service: service.visible = on
	if ribbon: ribbon.visible = on
	if hv_lead: hv_lead.visible = on

## Where the camera looks at the gadget as it arrives (three-quarter, close): [target, yaw, pitch, distance] in world terms.
func hero_pose() -> Array:
	var c := body.global_position
	match kind:
		"crt": return [c + Vector3(0.0, 0.11, 0.0), deg_to_rad(4.0), deg_to_rad(-18.0), 0.78]
		"cd": return [c + Vector3(0.0, 0.012, 0.0), deg_to_rad(16.0), deg_to_rad(-34.0), 0.36]
		"boombox": return [c + Vector3(0.0, 0.05, 0.0), deg_to_rad(12.0), deg_to_rad(-26.0), 0.74]
		"vcr": return [c + Vector3(0.0, 0.03, 0.0), deg_to_rad(8.0), deg_to_rad(-34.0), 0.70]
		"handheld": return [c + Vector3(0.02, 0.012, 0.0), deg_to_rad(12.0), deg_to_rad(-36.0), 0.42]
		"pager": return [c + Vector3(0.0, 0.012, 0.0), deg_to_rad(14.0), deg_to_rad(-38.0), 0.38]
	return [c + Vector3(0.0, 0.012, 0.0), deg_to_rad(14.0), deg_to_rad(-34.0), 0.34]

## ------------------------------------------------------------------------------------------------ shared pieces

func _shell(w: float, d: float, z0: float, h: float, col: Material, r := 0.004, parent: Node3D = null) -> void:
	var p := self if parent == null else parent
	var t := 0.003
	MeshKit.add(p, MeshKit.rounded_box(Vector3(w, t, d), 0.0012), col, Vector3(0, Y_MAT + t * 0.5, z0))
	for sx in [-1, 1]: MeshKit.add(p, MeshKit.rounded_box(Vector3(t, h, d), r * 0.4), col, Vector3(sx * (w - t) * 0.5, Y_MAT + h * 0.5, z0))
	for sz in [-1, 1]: MeshKit.add(p, MeshKit.rounded_box(Vector3(w, h, t), r * 0.4), col, Vector3(0, Y_MAT + h * 0.5, z0 + sz * (d - t) * 0.5))

func _screw(parent: Node3D, p: Vector3) -> void:
	var sc := CylinderMesh.new(); sc.top_radius = 0.0018; sc.bottom_radius = 0.0018; sc.height = 0.0008; sc.radial_segments = 16
	MeshKit.add(parent, sc, MeshKit.m("steel"), p)
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.0026, 0.0004, 0.0005), 0.0001), MeshKit.mat(Color(0.1, 0.1, 0.1), 0.6), p + Vector3(0, 0.0005, 0))
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.0005, 0.0004, 0.0026), 0.0001), MeshKit.mat(Color(0.1, 0.1, 0.1), 0.6), p + Vector3(0, 0.0005, 0))

func _slots(parent: Node3D, c: Vector3, n: int, len: float, gap: float, along_x := true) -> void:
	var dark := MeshKit.mat(Color(0.02, 0.02, 0.022), 0.9)
	for i in n:
		var o := (float(i) - (n - 1) * 0.5) * gap
		MeshKit.add(parent, MeshKit.rounded_box(Vector3(len, 0.0010, 0.0018) if along_x else Vector3(0.0018, 0.0010, len), 0.0004), dark, c + (Vector3(0, 0, o) if along_x else Vector3(o, 0, 0)))

## A cylinder with rounded top and bottom edges (a moulded disc body): a core, two bevel rings and two caps.
func _round_disc(parent: Node3D, r: float, h: float, bev: float, m: Material, pos: Vector3) -> void:
	var core := CylinderMesh.new(); core.top_radius = r; core.bottom_radius = r; core.height = h - 2.0 * bev; core.radial_segments = 72
	MeshKit.add(parent, core, m, pos)
	for s in [-1, 1]:
		var cap := CylinderMesh.new(); cap.top_radius = r - bev; cap.bottom_radius = r - bev; cap.height = 2.0 * bev; cap.radial_segments = 72
		MeshKit.add(parent, cap, m, pos + Vector3(0, s * (h * 0.5 - bev), 0))
		var ring := TorusMesh.new(); ring.inner_radius = r - 2.0 * bev; ring.outer_radius = r; ring.rings = 72; ring.ring_segments = 10
		MeshKit.add(parent, ring, m, pos + Vector3(0, s * (h * 0.5 - bev), 0))

## A flat ring (annulus) in the XZ plane, facing up: inner radius r0, outer r1.
func _annulus(r0: float, r1: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.UP)
	for i in seg:
		var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
		var p0 := Vector3(cos(a0) * r0, 0, sin(a0) * r0); var p1 := Vector3(cos(a0) * r1, 0, sin(a0) * r1)
		var p2 := Vector3(cos(a1) * r1, 0, sin(a1) * r1); var p3 := Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		for q in [p0, p1, p2, p0, p2, p3]: st.add_vertex(q)
	return st.commit()

## A flat cable along `pts` (this node's frame), `w` wide, its face up: the service cable from the gadget to the tray.
func _flat_cable(pts: PackedVector3Array, w: float, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	for i in n - 1:
		var a := pts[i]; var b := pts[i + 1]
		var d := (b - a); d.y = 0.0
		if d.length() < 1e-6: continue
		var s := Vector3(-d.z, 0, d.x).normalized() * w * 0.5
		var v := [a - s, a + s, b + s, b - s]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP); st.add_vertex(v[k])
	if m is BaseMaterial3D: (m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshKit.add(self, st.commit(), m)
	mi.set_meta(CableRoute.META_NONE, true)   # a flat cable lying on the mat, not an obstacle box across the bench
	return mi

## A path that lies on the mat from a to b, rising over the tray's rim at the end.
func _mat_path(a: Vector3, b: Vector3, lift_end := 0.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 17:
		var s := float(i) / 16.0
		var p := a.lerp(b, s)
		p.y = Y_MAT + 0.0014 + lift_end * smoothstep(0.75, 1.0, s)
		pts.append(p)
	return pts

## The paper work-order tag on the mat at the gadget's front-left, tied on with string.
func _ticket_tag(ticket_id: String, title: String, customer: String) -> void:
	tag = Node3D.new(); add_child(tag)
	var front := body.position + Vector3(-0.10, 0.0, -0.035).rotated(Vector3.UP, body.rotation.y)
	if kind == "crt": front = body.position + Vector3(-0.08, 0.0, 0.17).rotated(Vector3.UP, body.rotation.y)
	if TAG_AT.has(kind): front = body.position + (TAG_AT[kind] as Vector3).rotated(Vector3.UP, body.rotation.y)
	tag.position = Vector3(front.x, Y_MAT + 0.0003, front.z); tag.rotation.y = deg_to_rad(-8.0)
	MeshKit.add(tag, MeshKit.rounded_box(Vector3(0.066, 0.0006, 0.040), 0.001), MeshKit.mat(Color(0.36, 0.31, 0.21), 0.98, 0.0, {"normal": 0.5}))
	MeshKit.add(tag, MeshKit.rounded_box(Vector3(0.066, 0.0007, 0.008), 0.0005), MeshKit.mat(Color(0.62, 0.16, 0.10), 0.9), Vector3(0, 0.0001, -0.016))
	MeshKit.label(tag, "REPAIR  %s" % ticket_id, 0.00007, Vector3(-0.004, 0.0006, -0.016), Color(0.95, 0.92, 0.85), true)
	MeshKit.label(tag, title, 0.00013, Vector3(0.0, 0.0006, -0.001), Color(0.04, 0.04, 0.04), true)
	MeshKit.label(tag, "from %s" % customer, 0.00009, Vector3(0.0, 0.0006, 0.011), Color(0.10, 0.10, 0.10), true)

## ------------------------------------------------------------------------------------------------ the service tray (all three)

func _tray() -> void:
	var w := inner.x + 0.020; var d := inner.y + 0.020
	size = Vector3(w, 0.014, d)
	var crt := kind == "crt"
	var m := MeshKit.mat(Color(0.55, 0.56, 0.57), 0.42, 0.9, {"normal": 0.35}) if crt else MeshKit.mat(Color(0.16, 0.17, 0.18), 0.7, 0.0, {"normal": 0.25})
	# the tray is the player's own: it is brought out with the board when the case is opened, so closed there is no tray, no hood and
	# no board on the bench, only the gadget (R14: a black hood slab covered a third of the hero shot)
	service = Node3D.new(); add_child(service)
	_shell(w, d, 0.0, size.y, m, 0.0015, service)
	for sx in [-1, 1]: for sz in [-1, 1]: _screw(service, Vector3(sx * (w * 0.5 - 0.006), Y_MAT + size.y + 0.0004, sz * (d * 0.5 - 0.006)))
	MeshKit.add(service, MeshKit.rounded_box(Vector3(w * 0.8, 0.009, 0.0008), 0.0004), MeshKit.mat(Color(0.03, 0.03, 0.03), 0.7), Vector3(0, Y_MAT + size.y * 0.55, d * 0.5 + 0.0002))
	var warn := "LIVE CHASSIS: USE THE ISOLATION TRANSFORMER" if crt else ("MAINS SIDE SHUT: ISOLATION BOX" if kind == "vcr" else "SERVICE TRAY   ESD SAFE")
	MeshKit.label(service, warn, 0.000058, Vector3(0.0 if crt else w * float({"boombox": -0.22, "handheld": 0.22}.get(kind, 0.17)), Y_MAT + size.y * 0.55, d * 0.5 + 0.0009), Color(0.95, 0.90, 0.78), false, Vector3.ZERO)
	service.visible = false
	lid = Node3D.new(); add_child(lid)   # the base case's API wants a lid; this one has none to move

## ------------------------------------------------------------------------------------------------ R-1 cassette player

func _tape() -> void:
	var scn: PackedScene = load(TAPE_GLTF)
	var m: Node3D = scn.instantiate(); body.add_child(m)
	# on its back, the door up; the player's top edge away from the bench edge. Model: x across, y up the player, z out of the door.
	m.rotation.x = -PI / 2
	m.position = Vector3(0.0155, Y_MAT + 0.0166, 0.009)
	_tone(m, 0.78)   # the bench lamp is close: the pale plastic read white
	door = m.get_node_or_null("portable_cassette_player_lid")
	if door: _tint(door, Color(0.30, 0.31, 0.35))   # art read 12-06 (grey on grey): the door a smoked charcoal frame, the body stays pale
	_sink_glass(m, 0.0003)
	var cas: Node3D = m.get_node_or_null("portable_cassette_player_casette")
	if cas:   # the loose cassette goes into the well behind the door
		cas.position = Vector3(-0.001, 0.019, 0.0095)
		for i in 2:
			var hub := Node3D.new(); cas.add_child(hub); hub.position = Vector3(0.0, -0.0213 + i * 0.0426, 0.0063)
			var hb := CylinderMesh.new(); hb.top_radius = 0.0062; hb.bottom_radius = 0.0062; hb.height = 0.0010; hb.radial_segments = 24
			MeshKit.add(hub, hb, MeshKit.mat(Color(0.92, 0.92, 0.9), 0.4), Vector3.ZERO, Vector3(PI / 2, 0, 0))
			for k in 6:   # the hub's teeth: the turn shows
				var a := TAU * k / 6.0
				MeshKit.add(hub, MeshKit.rounded_box(Vector3(0.0016, 0.0011, 0.0012), 0.0002), MeshKit.mat(Color(0.05, 0.05, 0.05), 0.5), Vector3(cos(a) * 0.0040, sin(a) * 0.0040, 0.0003))
			reels.append(hub)
	if door:
		_door_closed = door.transform
		_door_open = door.transform * Transform3D(Basis(Vector3.UP, deg_to_rad(105.0)), Vector3.ZERO)
	# the deck under the cassette's tape edge: capstan, pinch roller and head (model frame: tape edge at y = -0.030)
	var deck := Node3D.new(); m.add_child(deck); deck.position = Vector3(-0.001, -0.033, 0.0105)
	capstan = Node3D.new(); deck.add_child(capstan); capstan.position = Vector3(0.022, 0, 0)
	PartsLab._cyl(capstan, 0.0010, 0.010, MeshKit.m("steel"), Vector3(0, 0, 0.002), Vector3(PI / 2, 0, 0), 14)
	PartsLab._cyl(deck, 0.0036, 0.0055, MeshKit.m("rubber"), Vector3(0.022, -0.0048, 0.002), Vector3(PI / 2, 0, 0), 22)
	PartsLab._box(deck, Vector3(0.010, 0.0040, 0.0070), MeshKit.m("brushed_alu"), Vector3(-0.004, 0.0002, 0.002), 0.0008)
	# the flywheel and the belt from the motor's pulley, under a cut-out in the deck plate beside the well (seen with the door open)
	flywheel = Node3D.new(); m.add_child(flywheel); flywheel.position = Vector3(0.022, -0.046, 0.0105)
	var fw := CylinderMesh.new(); fw.top_radius = 0.0105; fw.bottom_radius = 0.0105; fw.height = 0.0022; fw.radial_segments = 40
	MeshKit.add(flywheel, fw, MeshKit.mat(Color(0.66, 0.66, 0.64), 0.3, 1.0, {"aniso": 0.4}), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	for k in 3: MeshKit.add(flywheel, MeshKit.rounded_box(Vector3(0.0080, 0.0016, 0.0005), 0.0002), MeshKit.mat(Color(0.2, 0.2, 0.2), 0.6), Vector3(0, 0, 0.0013), Vector3(0, 0, TAU * k / 3.0))
	var pul := Vector3(-0.016, -0.046, 0.0105)
	var bl := PackedVector3Array()
	for k in 33:   # a belt round the flywheel and the motor pulley: two arcs and two straights
		var a := TAU * k / 32.0
		var r := 0.0107 if cos(a) > 0.0 else 0.0030
		var cx := 0.022 if cos(a) > 0.0 else pul.x
		bl.append(Vector3(cx + cos(a) * r, -0.046 + sin(a) * r, 0.0105))
	belt = MeshKit.add(m, MeshKit.tube(bl, 0.0005, 6, false), MeshKit.mat(Color(0.04, 0.04, 0.045), 0.7))
	PartsLab._cyl(m, 0.0030, 0.0030, PartsLab._brass(), pul, Vector3(PI / 2, 0, 0), 18)
	# a tape counter beside the door (three white digits on black)
	MeshKit.add(m, MeshKit.rounded_box(Vector3(0.016, 0.0070, 0.0012), 0.0008), MeshKit.mat(Color(0.02, 0.02, 0.025), 0.3), Vector3(-0.045, 0.060, 0.0205))
	counter = MeshKit.label(m, "000", 0.000055, Vector3(-0.045, 0.060, 0.0213), Color(0.94, 0.94, 0.9), true, Vector3.ZERO)
	_phones(m)
	# the service cable from the player's top edge to the tray's back edge
	var a := to_local(m.to_global(Vector3(-0.015, -0.055, -0.004)))
	var b := Vector3(-0.02, Y_MAT + size.y, -size.z * 0.5 + 0.004)
	ribbon = _flat_cable(_mat_path(a, b, size.y), 0.012, MeshKit.mat(Color(0.78, 0.50, 0.18), 0.45, 0.0, {"normal": 0.0}))

## darken a model's materials (the texture times a grey) so the lamp does not wash it out
func _tone(n: Node, k: float) -> void:
	for c in n.get_children(): _tone(c, k)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null: continue
			var d := src.duplicate() as StandardMaterial3D
			var a := src.albedo_color.a * (0.45 if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 1.0)   # the window: see the cassette through it
			d.albedo_color = Color(src.albedo_color.r * k, src.albedo_color.g * k, src.albedo_color.b * k, a)
			mi.set_surface_override_material(i, d)

## 12-10 flicker: the model's glass surfaces lie on the frame's bevels (the door window's edge on its frame), so the two z-fought in
## stripes whenever the camera moved (look2_flicker_flow, R-1). Each glass surface is drawn `depth` metres back along its normals.
func _sink_glass(n: Node, depth: float) -> void:
	for c in n.get_children(): _sink_glass(c, depth)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED: continue
			var d := mat.duplicate() as StandardMaterial3D
			d.grow = true; d.grow_amount = -depth
			mi.set_surface_override_material(i, d)

## multiply a model's (already toned) materials by a colour: one material is shared by body and door, so the door gets its own copies
func _tint(n: Node, c: Color) -> void:
	for ch in n.get_children(): _tint(ch, c)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_surface_override_material(i) as StandardMaterial3D
			if src == null: src = mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null: continue
			var d := src.duplicate() as StandardMaterial3D
			d.albedo_color = Color(src.albedo_color.r * c.r, src.albedo_color.g * c.g, src.albedo_color.b * c.b, src.albedo_color.a)
			d.roughness = minf(1.0, src.roughness * 1.2)
			mi.set_surface_override_material(i, d)

## headphones plugged in: a plug in the jack on the player's top edge, the lead across the mat, the band and two foam pads beside it
func _phones(m: Node3D) -> void:
	var jack := Vector3(0.022, 0.073, 0.004)   # model frame: the top edge
	PartsLab._cyl(m, 0.0026, 0.010, MeshKit.m("black_plastic"), jack + Vector3(0, 0.006, 0), Vector3.ZERO, 16)
	PartsLab._cyl(m, 0.0009, 0.004, MeshKit.m("steel"), jack + Vector3(0, 0.0005, 0), Vector3.ZERO, 12)
	var p0 := to_local(m.to_global(jack + Vector3(0, 0.011, 0)))
	var hp := to_local(body.to_global(Vector3(0.115, 0.0, -0.035)))   # where the headphones lie, right of the player
	var lead := PackedVector3Array([p0, p0 + Vector3(0.004, 0.0, -0.018), Vector3(lerpf(p0.x, hp.x, 0.4), Y_MAT + 0.0012, p0.z - 0.04), Vector3(lerpf(p0.x, hp.x, 0.8), Y_MAT + 0.0012, hp.z - 0.02), hp + Vector3(0, Y_MAT + 0.010, 0)])
	var lm := MeshKit.add(self, MeshKit.tube(MeshKit.round_corners(lead, 0.012, 5), 0.0011, 8), MeshKit.mat(Color(0.06, 0.06, 0.065), 0.6))
	lm.set_meta(CableRoute.META_NONE, true)
	var ph := Node3D.new(); add_child(ph); ph.position = Vector3(hp.x, Y_MAT, hp.z); ph.rotation.y = body.rotation.y + deg_to_rad(-30.0)
	ph.set_meta(CableRoute.META_GROUP, true)
	var foam := MeshKit.mat(Color(0.30, 0.11, 0.03), 1.0, 0.0, {"normal": 0.9, "rough_tex": false})   # the orange foam pads
	var band := MeshKit.mat(Color(0.70, 0.71, 0.73), 0.3, 1.0)
	for s in [-1, 1]:
		var cup := Vector3(s * 0.034, 0.012, 0.0)
		PartsLab._cyl(ph, 0.0125, 0.010, MeshKit.mat(Color(0.08, 0.08, 0.09), 0.45), cup, Vector3(0, 0, PI / 2), 28)
		var pad := SphereMesh.new(); pad.radius = 0.0175; pad.height = 0.016; pad.radial_segments = 28; pad.rings = 12
		MeshKit.add(ph, pad, foam, cup + Vector3(-s * 0.009, 0, 0))
	var arc := PackedVector3Array()
	for k in 17:
		var a := PI * k / 16.0
		arc.append(Vector3(-cos(a) * 0.034, 0.012 + sin(a) * 0.006, -sin(a) * 0.050))
	MeshKit.add(ph, MeshKit.tube(arc, 0.0016, 8), band)

## ------------------------------------------------------------------------------------------------ R-2 CD player

func _cd() -> void:
	var R := 0.0675; var H := 0.026
	var plastic := MeshKit.mat(Color(0.34, 0.36, 0.39), 0.34, 0.7, {"normal": 0.05, "clearcoat": 0.3})   # silver-painted ABS (darker: the lamp lifts it)
	var dark := MeshKit.mat(Color(0.05, 0.05, 0.06), 0.6)
	var y0 := Y_MAT
	var hb := H * 0.62   # the base's height; the lid is the rest
	# the base: a round moulding with bevelled edges, its well and the slot for the pickup
	_round_disc(body, R, hb, 0.003, plastic, Vector3(0, y0 + hb * 0.5, 0))
	var well := CylinderMesh.new(); well.top_radius = R - 0.005; well.bottom_radius = R - 0.005; well.height = 0.0012; well.radial_segments = 72
	MeshKit.add(body, well, MeshKit.mat(Color(0.10, 0.10, 0.11), 0.7), Vector3(0, y0 + hb - 0.0004, 0))
	MeshKit.add(body, MeshKit.rounded_box(Vector3(0.020, 0.0014, 0.046), 0.0006), dark, Vector3(0.0, y0 + hb - 0.0002, 0.030))   # the slot
	for s in [-1, 1]: PartsLab._cyl(body, 0.0010, 0.046, MeshKit.m("steel"), Vector3(s * 0.008, y0 + hb + 0.0006, 0.030), Vector3(PI / 2, 0, 0), 12)
	var pk := Node3D.new(); body.add_child(pk); pk.position = Vector3(0.0, y0 + hb + 0.0012, 0.040)   # the pickup on its sled
	PartsLab._box(pk, Vector3(0.018, 0.0030, 0.012), MeshKit.mat(Color(0.46, 0.47, 0.49), 0.45, 0.85), Vector3.ZERO, 0.0006)
	var lens := SphereMesh.new(); lens.radius = 0.0022; lens.height = 0.0022; lens.is_hemisphere = true; lens.radial_segments = 20; lens.rings = 6
	var lm := MeshKit.mat(Color(0.10, 0.08, 0.14), 0.04, 0.0, {"clearcoat": 1.0, "normal": 0.0, "rough_tex": false, "emission": Color(0.85, 0.05, 0.03), "emission_energy": 0.0})
	MeshKit.add(pk, lens, lm, Vector3(0, 0.0016, 0)); set_meta("cd_lens", lm)
	PartsLab._cyl(body, 0.0085, 0.0040, MeshKit.m("brushed_alu"), Vector3(0, y0 + hb + 0.0010, 0), Vector3.ZERO, 32)   # spindle hub
	# the disc: iridescent face (a shader), a printed label ring, the clear hub
	disc = Node3D.new(); body.add_child(disc); disc.position = Vector3(0, y0 + hb + 0.0034, 0)
	var dm := CylinderMesh.new(); dm.top_radius = 0.060; dm.bottom_radius = 0.060; dm.height = 0.0012; dm.radial_segments = 96
	var dsm := ShaderMaterial.new(); dsm.shader = load("res://look2/repairs/cd_disc.gdshader")
	MeshKit.add(disc, dm, dsm)
	var lab := CylinderMesh.new(); lab.top_radius = 0.039; lab.bottom_radius = 0.039; lab.height = 0.0013; lab.radial_segments = 64
	MeshKit.add(disc, lab, MeshKit.mat(Color(0.52, 0.50, 0.45), 0.85), Vector3(0, 0.0001, 0))
	MeshKit.add(disc, MeshKit.rounded_box(Vector3(0.060, 0.0004, 0.007), 0.0005), MeshKit.mat(Color(0.85, 0.30, 0.15), 0.7), Vector3(0, 0.0008, -0.022))   # the label's stripe: the turn shows
	var hub := CylinderMesh.new(); hub.top_radius = 0.0075; hub.bottom_radius = 0.0075; hub.height = 0.0016; hub.radial_segments = 32
	MeshKit.add(disc, hub, MeshKit.mat(Color(0.8, 0.85, 0.9), 0.05, 0.0, {"alpha": 0.5, "normal": 0.0, "rough_tex": false}), Vector3(0, 0.0004, 0))
	MeshKit.label(disc, "MIX TAPE ON DISC", 0.000070, Vector3(0, 0.0009, 0.020), Color(0.20, 0.18, 0.16), false)
	# the key row on the front rim (generic marks on the lid above each key)
	var keys := ["PLAY", "STOP", "SKIP", "VOL"]
	var key_a := [-0.52, -0.31, 0.31, 0.52]
	for i in keys.size():
		var ka: float = key_a[i]
		MeshKit.add(body, MeshKit.rounded_box(Vector3(0.011, 0.0050, 0.0030), 0.0012), MeshKit.mat(Color(0.12, 0.13, 0.15), 0.45, 0.0, {"clearcoat": 0.3}), Vector3(sin(ka) * (R + 0.0008), y0 + hb * 0.5, cos(ka) * (R + 0.0008)), Vector3(0, ka, 0))
	# the LCD on the front rim between the keys: seen with the lid open or shut
	MeshKit.add(body, MeshKit.rounded_box(Vector3(0.028, 0.0074, 0.0016), 0.0008), dark, Vector3(0, y0 + hb * 0.5, R + 0.0002))
	MeshKit.add(body, MeshKit.rounded_box(Vector3(0.025, 0.0058, 0.0006), 0.0006), MeshKit.mat(Color(0.48, 0.55, 0.42), 0.4, 0.0, {"emission": Color(0.25, 0.32, 0.18), "emission_energy": 0.25}), Vector3(0, y0 + hb * 0.5, R + 0.0010))
	lcd = MeshKit.label(body, "", 0.000050, Vector3(0, y0 + hb * 0.5, R + 0.0014), Color(0.08, 0.10, 0.07), true, Vector3.ZERO)
	PartsLab._cyl(body, 0.0024, 0.004, MeshKit.m("black_plastic"), Vector3(-R * 0.75, y0 + hb * 0.5, R - 0.030), Vector3(0, 0, PI / 2), 16)   # the headphone jack on the left
	MeshKit.label(body, "PHONES", 0.000030, Vector3(-R * 0.75 - 0.0022, y0 + hb * 0.5 + 0.005, R - 0.030), Color(0.15, 0.15, 0.17), false, Vector3(0, -PI / 2, 0))
	# the lid: hinged at the back, a domed round top with a ring and a window strip, a latch at the front
	door = Node3D.new(); body.add_child(door)
	door.position = Vector3(0, y0 + hb, -R + 0.002)
	var lid_m := Node3D.new(); door.add_child(lid_m)
	var lh := H - hb
	var cz := R - 0.002   # the lid's centre in the hinge's frame
	var shell := plastic.duplicate() as StandardMaterial3D   # the lid is a thin shell: seen from inside as well, when it stands open
	shell.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bev := 0.003
	# the lid is a hollow shell: a wall, a rounded top edge and a flat top with a clear window over the disc (the base's disc shows through)
	var wall := CylinderMesh.new(); wall.top_radius = R; wall.bottom_radius = R; wall.height = lh - bev; wall.radial_segments = 72; wall.cap_top = false; wall.cap_bottom = false
	MeshKit.add(lid_m, wall, shell, Vector3(0, (lh - bev) * 0.5, cz))
	var edge := TorusMesh.new(); edge.inner_radius = R - 2.0 * bev; edge.outer_radius = R; edge.rings = 72; edge.ring_segments = 10
	MeshKit.add(lid_m, edge, shell, Vector3(0, lh - bev, cz))
	var win_r := 0.019
	MeshKit.add(lid_m, _annulus(win_r, R - bev, 72), shell, Vector3(0, lh, cz))
	var glass := CylinderMesh.new(); glass.top_radius = win_r; glass.bottom_radius = win_r; glass.height = 0.0006; glass.radial_segments = 48
	MeshKit.add(lid_m, glass, MeshKit.mat(Color(0.16, 0.19, 0.22), 0.25, 0.0, {"alpha": 0.35, "normal": 0.0, "rough_tex": false}), Vector3(0, lh - 0.0003, cz))
	MeshKit.add(lid_m, _annulus(win_r, win_r + 0.0016, 48), MeshKit.m("steel"), Vector3(0, lh + 0.0003, cz))   # the window's bezel
	# the printed label ring round the centre: a matt printed band, a darker edge line, and the embossed words
	MeshKit.add(lid_m, _annulus(0.026, 0.038, 72), MeshKit.mat(Color(0.20, 0.27, 0.36), 0.82, 0.0, {"normal": 0.0}), Vector3(0, lh + 0.0002, cz))
	MeshKit.add(lid_m, _annulus(0.0385, 0.0405, 72), MeshKit.mat(Color(0.72, 0.70, 0.64), 0.7, 0.0, {"normal": 0.0}), Vector3(0, lh + 0.0002, cz))
	MeshKit.label(lid_m, "Compact disc", 0.000050, Vector3(0, lh + 0.0006, cz + 0.0325), Color(0.86, 0.84, 0.78), false)
	MeshKit.label(lid_m, "Digital audio", 0.000040, Vector3(0, lh + 0.0006, cz - 0.0325), Color(0.62, 0.63, 0.66), false)
	# the key marks along the rim, the open latch at the front edge
	for i in keys.size():
		var ka: float = key_a[i]
		MeshKit.label(lid_m, keys[i], 0.000034, Vector3(sin(ka) * (R - 0.006), lh + 0.0003, R - 0.002 + cos(ka) * (R - 0.006)), Color(0.75, 0.76, 0.78), false, Vector3(-PI / 2, ka, 0))
	MeshKit.add(lid_m, MeshKit.rounded_box(Vector3(0.014, 0.0040, 0.005), 0.0015), MeshKit.mat(Color(0.20, 0.42, 0.70), 0.4), Vector3(0, lh * 0.5, 2.0 * R - 0.002 + 0.0015))   # the open latch
	_cd_lid_inside(lid_m, R, lh, bev, cz, win_r)
	# the hinge at the back: two knuckles on the base, one on the lid between them, a pin through all three and a plate under each
	var hm := MeshKit.mat(Color(0.12, 0.12, 0.13), 0.55, 0.0, {"normal": 0.1})
	for s in [-1, 1]:
		PartsLab._cyl(body, 0.0045, 0.014, hm, Vector3(s * 0.020, y0 + hb, -R + 0.0005), Vector3(0, 0, PI / 2), 18)
		PartsLab._box(body, Vector3(0.014, 0.0035, 0.008), hm, Vector3(s * 0.020, y0 + hb - 0.002, -R + 0.005), 0.0008)
	PartsLab._cyl(door, 0.0045, 0.022, hm, Vector3(0, 0, -0.0035), Vector3(0, 0, PI / 2), 18)
	PartsLab._box(door, Vector3(0.022, 0.0030, 0.008), hm, Vector3(0, 0.0015, 0.0005), 0.0008)
	PartsLab._cyl(body, 0.0014, 0.064, MeshKit.m("steel"), Vector3(0, y0 + hb, -R + 0.0005), Vector3(0, 0, PI / 2), 10)
	_door_closed = door.transform
	_door_open = door.transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-100.0)), Vector3.ZERO)
	_set_lcd("")
	var a := to_local(body.to_global(Vector3(R * 0.6, y0 + 0.002, R * 0.5)))
	var b := Vector3(-0.02, Y_MAT + size.y, -size.z * 0.5 + 0.004)
	ribbon = _flat_cable(_mat_path(a, b, size.y), 0.012, MeshKit.mat(Color(0.78, 0.50, 0.18), 0.45, 0.0, {"normal": 0.0}))

## The lid's inside (art read 12-06: the open lid faced the bench as a flat bright disc): unpainted dark ABS under the silver paint,
## moulded ribs from the window to the wall, a rib ring, the window's bezel from behind, the latch hook, a laser caution sticker by the
## hinge and wear: a rubbed ring where the lid meets the base. Outside, a few scuffs on the paint.
func _cd_lid_inside(lid_m: Node3D, R: float, lh: float, bev: float, cz: float, win_r: float) -> void:
	var raw := MeshKit.mat(Color(0.075, 0.078, 0.085), 0.72, 0.0, {"normal": 0.35})
	var ann := MeshKit.add(lid_m, _annulus(win_r + 0.0008, R - bev * 0.6, 72), raw, Vector3(0, lh - 0.0009, cz), Vector3(PI, 0, 0))
	ann.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var iw := CylinderMesh.new(); iw.top_radius = R - 0.0007; iw.bottom_radius = R - 0.0007; iw.height = lh - bev; iw.radial_segments = 72
	iw.cap_top = false; iw.cap_bottom = false; iw.flip_faces = true
	MeshKit.add(lid_m, iw, raw, Vector3(0, (lh - bev) * 0.5, cz)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rib := MeshKit.mat(Color(0.11, 0.115, 0.125), 0.6, 0.0, {"normal": 0.2})
	for k in 8:   # radial ribs
		var a := TAU * (k + 0.5) / 8.0
		var rm := 0.5 * (win_r + 0.003 + R - 0.006)
		MeshKit.add(lid_m, MeshKit.rounded_box(Vector3(0.0012, 0.0022, R - 0.006 - win_r - 0.003), 0.0004), rib, Vector3(sin(a) * rm, lh - 0.0021, cz + cos(a) * rm), Vector3(0, a, 0))
	var ring := TorusMesh.new(); ring.inner_radius = 0.0445; ring.outer_radius = 0.0465; ring.rings = 64; ring.ring_segments = 6
	MeshKit.add(lid_m, ring, rib, Vector3(0, lh - 0.0016, cz))
	MeshKit.add(lid_m, _annulus(win_r, win_r + 0.0022, 48), MeshKit.m("steel"), Vector3(0, lh - 0.0012, cz), Vector3(PI, 0, 0))   # the window's bezel from behind
	MeshKit.add(lid_m, _annulus(R - 0.0045, R - 0.0010, 72), MeshKit.mat(Color(0.20, 0.205, 0.215), 0.45, 0.2, {"normal": 0.5}), Vector3(0, 0.0006, cz), Vector3(PI, 0, 0))   # the rubbed seat ring
	MeshKit.add(lid_m, MeshKit.rounded_box(Vector3(0.006, 0.0035, 0.0030), 0.0008), rib, Vector3(0, 0.0008, 2.0 * R - 0.0045))   # the latch hook
	var st := Node3D.new(); lid_m.add_child(st); st.position = Vector3(0.0, lh - 0.0011, cz - R * 0.62); st.rotation = Vector3(PI, 0, 0)
	MeshKit.add(st, MeshKit.rounded_box(Vector3(0.030, 0.0003, 0.011), 0.0006), MeshKit.mat(Color(0.46, 0.38, 0.10), 0.75, 0.0, {"normal": 0.1}))   # caution sticker (dull: the lamp lit it like a lamp)
	MeshKit.add(st, MeshKit.rounded_box(Vector3(0.030, 0.00035, 0.0025), 0.0004), MeshKit.mat(Color(0.08, 0.08, 0.08), 0.6), Vector3(0, 0.0, -0.0042))
	MeshKit.label(st, "CLASS 1 LASER PRODUCT", 0.000026, Vector3(0, 0.0003, 0.0015), Color(0.08, 0.08, 0.08), false)
	var scuff := MeshKit.mat(Color(0.60, 0.62, 0.66), 0.55, 0.6, {"alpha": 0.45, "normal": 0.0, "rough_tex": false})
	for sc in [[0.030, 0.010, 0.6, 0.016], [-0.024, 0.030, -0.3, 0.010], [0.012, -0.040, 1.2, 0.012], [-0.044, -0.012, 0.2, 0.008]]:   # scuffs on the paint
		MeshKit.add(lid_m, MeshKit.rounded_box(Vector3(float(sc[3]), 0.0001, 0.0007), 0.0002), scuff, Vector3(float(sc[0]), lh + 0.00035, cz + float(sc[1])), Vector3(0, float(sc[2]), 0))

func _set_lcd(t: String) -> void:
	if lcd: lcd.text = t

## ------------------------------------------------------------------------------------------------ R-3 television

func _crt() -> void:
	# the line output transformer on the chassis tray, right of the board
	var w := size.x
	var fb := Node3D.new(); add_child(fb); fb.position = Vector3(w * 0.5 + 0.026, Y_MAT, -0.010)
	PartsLab._box(fb, Vector3(0.034, 0.004, 0.034), MeshKit.m("fr4"), Vector3(0, 0.002, 0), 0.0006)
	PartsLab._cyl(fb, 0.0135, 0.030, MeshKit.m("black_epoxy"), Vector3(0, 0.019, 0), Vector3.ZERO, 32)
	PartsLab._cyl(fb, 0.0100, 0.006, MeshKit.m("black_epoxy"), Vector3(0, 0.037, 0), Vector3.ZERO, 24)
	PartsLab._cyl(fb, 0.0030, 0.010, MeshKit.mat(Color(0.62, 0.07, 0.05), 0.55), Vector3(0, 0.026, -0.012), Vector3(PI / 2, 0, 0), 14)   # the EHT exit
	PartsLab._cyl(fb, 0.0022, 0.003, MeshKit.mat(Color(0.25, 0.26, 0.28), 0.5), Vector3(0.006, 0.041, 0.004), Vector3.ZERO, 12)   # focus and screen trimmers
	PartsLab._cyl(fb, 0.0022, 0.003, MeshKit.mat(Color(0.25, 0.26, 0.28), 0.5), Vector3(-0.006, 0.041, 0.004), Vector3.ZERO, 12)
	MeshKit.label(fb, "LINE OUTPUT", 0.000060, Vector3(0, 0.020, 0.0138), Color(0.85, 0.85, 0.82), false, Vector3.ZERO)
	# the set: the CC0 model at a 10-inch size; everything of the set is in its own (model) frame under `tv`
	tv = Node3D.new(); body.add_child(tv); tv.position = Vector3(0, Y_MAT, 0); tv.scale = Vector3.ONE * TV_SCALE
	var scn: PackedScene = load(TV_GLTF)
	var m: Node3D = scn.instantiate(); tv.add_child(m)
	_cut_materials(m, false)
	# the hood: a second copy of the model, cut the other way (only what is behind the bezel); it is lifted off when opened
	door = Node3D.new(); tv.add_child(door)
	var hood: Node3D = scn.instantiate(); door.add_child(hood)
	_cut_materials(hood, true)
	_door_closed = Transform3D()
	_door_open = Transform3D(Basis(), Vector3(-0.05, 0.22, -0.30))
	door.visible = false   # closed: the whole model shows; the hood copy only appears while it comes off
	# the screen's picture: a curved quad just in front of the model's glass (the glass bulges about 1 cm)
	var face := PlaneMesh.new(); face.size = Vector2(0.226, 0.170); face.subdivide_width = 24; face.subdivide_depth = 18
	screen_mat = ShaderMaterial.new(); screen_mat.shader = load("res://look2/repairs/crt_screen.gdshader")
	screen_mat.set_shader_parameter("bulge", 0.0085)
	var fm := MeshKit.add(tv, face, null, Vector3(-0.002, 0.259, 0.1155), Vector3(PI / 2, 0, 0))
	fm.material_override = screen_mat
	# the tube behind the glass: the bell (a funnel), the neck, the yoke on the neck, the neck board, the anode button and its cap
	var tz := 0.100   # the back of the glass
	var glassm := MeshKit.mat(Color(0.24, 0.28, 0.27), 0.12, 0.25, {"clearcoat": 1.0, "clearcoat_rough": 0.05, "normal": 0.0})   # grey-green funnel glass
	var bell := CylinderMesh.new(); bell.top_radius = 0.026; bell.bottom_radius = 0.150; bell.height = 0.150; bell.radial_segments = 4; bell.rings = 3
	var bmi := MeshKit.add(tv, bell, glassm, Vector3(-0.002, 0.259, tz - 0.075))
	bmi.rotation = Vector3(-PI / 2, 0, 0); bmi.rotate_object_local(Vector3.UP, PI / 4)
	bmi.scale = Vector3(1.0, 1.0, 0.76)   # the funnel follows the 4:3 face
	var aqua := MeshKit.mat(Color(0.11, 0.11, 0.115), 0.48, 0.2, {"normal": 0.35})   # the outer coating (aquadag): graphite, a dull sheen
	var bell2 := CylinderMesh.new(); bell2.top_radius = 0.030; bell2.bottom_radius = 0.120; bell2.height = 0.100; bell2.radial_segments = 24; bell2.rings = 2
	MeshKit.add(tv, bell2, aqua, Vector3(-0.002, 0.259, tz - 0.105), Vector3(-PI / 2, 0, 0))
	PartsLab._cyl(tv, 0.0145, 0.100, MeshKit.mat(Color(0.75, 0.80, 0.78), 0.05, 0.0, {"alpha": 0.55, "clearcoat": 1.0, "normal": 0.0, "rough_tex": false}), Vector3(-0.002, 0.259, tz - 0.205), Vector3(PI / 2, 0, 0), 24)
	var yoke := CylinderMesh.new(); yoke.top_radius = 0.026; yoke.bottom_radius = 0.042; yoke.height = 0.040; yoke.radial_segments = 32
	MeshKit.add(tv, yoke, MeshKit.mat(Color(0.62, 0.30, 0.12), 0.40, 0.75), Vector3(-0.002, 0.259, tz - 0.170), Vector3(PI / 2, 0, 0))
	PartsLab._cyl(tv, 0.040, 0.008, MeshKit.m("black_plastic"), Vector3(-0.002, 0.259, tz - 0.150), Vector3(PI / 2, 0, 0), 32)   # the yoke's clamp ring
	PartsLab._box(tv, Vector3(0.042, 0.042, 0.003), MeshKit.m("fr4"), Vector3(-0.002, 0.259, tz - 0.268), 0.0008)   # the neck board
	PartsLab._cyl(tv, 0.016, 0.016, MeshKit.m("black_plastic"), Vector3(-0.002, 0.259, tz - 0.254), Vector3(PI / 2, 0, 0), 20)   # the tube socket
	var cap_at := Vector3(-0.002, 0.259 + 0.088, tz - 0.090)
	tube_anode = to_local(tv.to_global(cap_at))
	var cup := SphereMesh.new(); cup.radius = 0.016; cup.height = 0.016; cup.is_hemisphere = true; cup.radial_segments = 24; cup.rings = 8
	MeshKit.add(tv, cup, MeshKit.mat(Color(0.62, 0.07, 0.05), 0.55), cap_at)
	# the earth braid on the coating, and the chassis frame under the tube
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(0.006, 0.120, 0.003), 0.001), MeshKit.mat(Color(0.70, 0.68, 0.64), 0.5, 1.0, {"normal": 0.6}), Vector3(0.090, 0.230, tz - 0.080), Vector3(0, 0, 0.5))
	MeshKit.add(tv, MeshKit.rounded_box(Vector3(0.37, 0.006, 0.27), 0.002), MeshKit.mat(Color(0.30, 0.31, 0.32), 0.45, 0.8, {"normal": 0.3}), Vector3(0, 0.014, -0.070))
	_chassis_board(Vector3(0, 0.019, -0.075))
	_set_lamp()
	_yaw_front = body.rotation.y; _yaw_back = _yaw_front + deg_to_rad(122.0)   # opened, the set is turned round: its open back to the bench
	_mirror()
	_screen(0.0, 1.0, 0.0)
	var a := to_local(tv.to_global(Vector3(0.150, 0.02, 0.0)))
	var b := Vector3(-size.x * 0.5 + 0.004, Y_MAT + size.y, -size.z * 0.5 + 0.02)
	ribbon = _flat_cable(_mat_path(a, b, size.y), 0.010, MeshKit.mat(Color(0.12, 0.12, 0.13), 0.6, 0.0, {"normal": 0.0}))
	_mains_lead()

## The bench mirror: a service technician turns the set round to work at its back and watches the picture in a mirror stood in front
## of the screen. It stands on the mat right of the set, angled to the bench camera; its glass shows the picture flipped.
func _mirror() -> void:
	mirror = Node3D.new(); add_child(mirror)
	mirror.position = body.position + Vector3(0.140, Y_MAT, 0.085)
	mirror.rotation.y = deg_to_rad(-22.0)
	mirror.set_meta(CableRoute.META_GROUP, true)
	var frame := MeshKit.mat(Color(0.10, 0.10, 0.11), 0.5, 0.3)
	var W := 0.120; var H := 0.090; var y0 := 0.010
	for s in [-1, 1]: MeshKit.add(mirror, MeshKit.rounded_box(Vector3(0.008, H + 0.016, 0.010), 0.002), frame, Vector3(s * (W * 0.5 + 0.004), y0 + H * 0.5, 0))
	for s in [-1, 1]: MeshKit.add(mirror, MeshKit.rounded_box(Vector3(W + 0.016, 0.008, 0.010), 0.002), frame, Vector3(0, y0 + H * 0.5 + s * (H * 0.5 + 0.004), 0))
	MeshKit.add(mirror, MeshKit.rounded_box(Vector3(W, H, 0.004), 0.001), MeshKit.mat(Color(0.02, 0.02, 0.025), 0.4), Vector3(0, y0 + H * 0.5, -0.004))
	var g := PlaneMesh.new(); g.size = Vector2(W, H); g.subdivide_width = 8; g.subdivide_depth = 6
	mirror_mat = ShaderMaterial.new(); mirror_mat.shader = load("res://look2/repairs/crt_screen.gdshader")
	mirror_mat.set_shader_parameter("mirror", true); mirror_mat.set_shader_parameter("bulge", 0.0)
	var gm := MeshKit.add(mirror, g, null, Vector3(0, y0 + H * 0.5, 0.0), Vector3(PI / 2, 0, 0)); gm.material_override = mirror_mat
	PartsLab._cyl(mirror, 0.006, y0, MeshKit.m("brushed_alu"), Vector3(0, y0 * 0.5, -0.004), Vector3.ZERO, 16)   # the stand
	PartsLab._cyl(mirror, 0.040, 0.006, MeshKit.mat(Color(0.12, 0.12, 0.13), 0.5), Vector3(0, 0.003, -0.004), Vector3.ZERO, 32)
	mirror.visible = false

## The set's main board on its chassis floor (in the set's frame): brown phenolic, single-sided, the way 1980s sets were built: the
## tuner can, the mains filter cap, the line output heat sink, a row of small caps and a wire-wound resistor. It reads through the open
## back under the bell; the job's own board (the power supply section) is the one on the tray.
func _chassis_board(at: Vector3) -> void:
	var cb := Node3D.new(); tv.add_child(cb); cb.position = at
	var phen := MeshKit.mat(Color(0.52, 0.36, 0.18), 0.65, 0.0, {"normal": 0.25})
	PartsLab._box(cb, Vector3(0.330, 0.004, 0.230), phen, Vector3.ZERO, 0.001)
	PartsLab._box(cb, Vector3(0.070, 0.026, 0.050), MeshKit.m("tin"), Vector3(-0.115, 0.015, 0.060), 0.001)   # the tuner can
	var cap := MeshKit.mat(Color(0.10, 0.20, 0.40), 0.45, 0.0, {"clearcoat": 0.4})
	PartsLab._cyl(cb, 0.017, 0.048, cap, Vector3(0.105, 0.026, -0.060), Vector3.ZERO, 28)   # the mains filter cap
	PartsLab._cyl(cb, 0.0172, 0.003, MeshKit.m("brushed_alu"), Vector3(0.105, 0.0515, -0.060), Vector3.ZERO, 28)
	for i in 4: PartsLab._cyl(cb, 0.006, 0.014, cap if i % 2 == 0 else MeshKit.mat(Color(0.08, 0.08, 0.09), 0.5), Vector3(0.030 + i * 0.016, 0.009, 0.050), Vector3.ZERO, 16)
	var hs := Node3D.new(); cb.add_child(hs); hs.position = Vector3(-0.060, 0.002, -0.070)   # the line output transistor's heat sink
	for i in 6: PartsLab._box(hs, Vector3(0.002, 0.034, 0.050), MeshKit.m("anodised"), Vector3(-0.015 + i * 0.006, 0.017, 0), 0.0004)
	PartsLab._box(cb, Vector3(0.036, 0.010, 0.010), MeshKit.mat(Color(0.86, 0.84, 0.78), 0.7), Vector3(0.030, 0.007, -0.010), 0.001)   # wire-wound resistor
	for i in 5: PartsLab._box(cb, Vector3(0.010, 0.003, 0.003), MeshKit.mat(Color(0.55, 0.42, 0.30), 0.6), Vector3(-0.020 + i * 0.008, 0.004, 0.020), 0.0006)

## A clamp lamp over the turned set (repairs only, no shadow): the open back, the bell and the yoke catch light at the work view.
func _set_lamp() -> void:
	var l := SpotLight3D.new(); add_child(l); l.name = "SetLamp"
	l.light_color = Color(1.0, 0.90, 0.76); l.light_energy = 1.7; l.spot_range = 0.95; l.spot_angle = 34.0; l.spot_attenuation = 0.9
	l.shadow_enabled = false; l.light_specular = 0.8
	var c := body.position + Vector3(0.0, Y_MAT + 0.15, 0.0)
	var p := c + Vector3(0.18, 0.42, 0.30)
	l.transform = Transform3D(Basis.looking_at(c - p, Vector3.UP), p)

## the set's mains lead from its back, lying on the mat (unplugged: the plug lies at the end)
func _mains_lead() -> void:
	var a := to_local(tv.to_global(Vector3(0.12, 0.05, -0.226)))
	var e := to_local(tv.to_global(Vector3(0.30, 0.0, -0.36)))
	var pts := PackedVector3Array([a, a + Vector3(0, -0.01, -0.01), Vector3(lerpf(a.x, e.x, 0.5), Y_MAT + 0.003, lerpf(a.z, e.z, 0.5) - 0.02), Vector3(e.x, Y_MAT + 0.003, e.z)])
	var lm := MeshKit.add(self, MeshKit.tube(MeshKit.round_corners(pts, 0.03, 5), 0.0028, 10), MeshKit.mat(Color(0.12, 0.12, 0.13), 0.55))
	lm.set_meta(CableRoute.META_NONE, true)
	var plug := Node3D.new(); add_child(plug); plug.position = Vector3(e.x, Y_MAT + 0.007, e.z)
	PartsLab._box(plug, Vector3(0.026, 0.014, 0.034), MeshKit.m("black_plastic"), Vector3.ZERO, 0.003)
	for s in [-1, 1]: PartsLab._cyl(plug, 0.002, 0.018, MeshKit.m("brushed_alu"), Vector3(s * 0.0095, 0, -0.025), Vector3(PI / 2, 0, 0), 12)

## Every surface of the model gets a ShaderMaterial copy of its PBR material that can discard what is behind (or in front of) the
## cut: the set loses its hood without a second mesh.
func _cut_materials(n: Node, hood: bool) -> void:
	for c in n.get_children(): _cut_materials(c, hood)
	if not (n is MeshInstance3D): return
	var mi := n as MeshInstance3D
	for s in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(s) as StandardMaterial3D
		var sm := ShaderMaterial.new(); sm.shader = load("res://look2/repairs/cut_pbr.gdshader")
		if src:
			sm.set_shader_parameter("albedo_tex", src.albedo_texture); sm.set_shader_parameter("normal_tex", src.normal_texture)
			sm.set_shader_parameter("orm_tex", src.roughness_texture)
		sm.set_shader_parameter("cut_z", TV_CUT); sm.set_shader_parameter("keep_front", not hood); sm.set_shader_parameter("cut_on", hood)
		mi.set_surface_override_material(s, sm)
		if not hood: _tv_mats.append(sm)

func _cut(on: bool) -> void:
	for sm in _tv_mats: (sm as ShaderMaterial).set_shader_parameter("cut_on", on)

func _screen(on: float, shrink: float, bars: float) -> void:
	if screen_mat == null: return
	screen_mat.set_shader_parameter("on", on); screen_mat.set_shader_parameter("shrink", shrink); screen_mat.set_shader_parameter("bars", bars)
	screen_mat.set_shader_parameter("roll", _roll)
	if mirror_mat:
		for k in ["on", "shrink", "bars"]: mirror_mat.set_shader_parameter(k, {"on": on, "shrink": shrink, "bars": bars}[k])
		mirror_mat.set_shader_parameter("roll", _roll)
	shown["picture"] = {"on": on, "shrink": shrink, "bars": bars}

## the red EHT lead from the anode cap on the board, over the tray's back rim, across the mat and up into the set to the tube's anode
func _crt_lead(cap_world: Vector3) -> void:
	_lead_yaw = body.rotation.y
	tube_anode = to_local(tv.to_global(Vector3(-0.002, 0.259 + 0.088, 0.010)))
	var a := to_local(cap_world)
	var b := tube_anode + Vector3(0, 0.004, 0)
	var rim := Vector3(a.x - 0.01, Y_MAT + size.y + 0.006, -size.z * 0.5 - 0.002)
	var mat_pt := Vector3(lerpf(a.x, b.x, 0.55), Y_MAT + 0.003, lerpf(rim.z, b.z, 0.5))
	var side := to_local(tv.to_global(Vector3(-0.20, 0.20, -0.02)))   # in over the set's open side
	var ctrl := PackedVector3Array([a, a + Vector3(0, 0.012, -0.006), rim + Vector3(0, 0.004, 0), rim + Vector3(0, -0.008, -0.012), mat_pt, Vector3(side.x, Y_MAT + 0.02, side.z), side, b + Vector3(-0.01, 0.02, 0.0), b])
	var pts := MeshKit.round_corners(ctrl, 0.012, 5)
	hv_lead = MeshKit.add(self, MeshKit.tube(pts, 0.0022, 10), MeshKit.mat(Color(0.40, 0.05, 0.04), 0.75, 0.0, {"normal": 0.2}))
	hv_lead.visible = state == "open"
	hv_lead.set_meta(CableRoute.META_NONE, true)   # a lead of the set, not an obstacle box (its box would span half the bench)

## ------------------------------------------------------------------------------------------------ after the board is drawn

## The EHT lead (crt) joins the set to the board's anode cap; called once the board's part models exist.
func attach(parts: Dictionary) -> void:
	if _attached: return
	if kind == "crt":
		var t: Part3D = parts.get("f7", null)
		if t == null or not t.anim.has("lead_end_local"): return
		_cap_world = t.to_global(t.anim.lead_end_local)
		_crt_lead(_cap_world)
	_attached = true

## crt: the EHT lead is laid again when the set has been turned (it follows the anode button)
func _follow_lead() -> void:
	if not _attached or kind != "crt" or absf(body.rotation.y - _lead_yaw) < 0.002: return
	if hv_lead and is_instance_valid(hv_lead): hv_lead.queue_free()
	_crt_lead(_cap_world)

## ------------------------------------------------------------------------------------------------ live

## g: the engine's gadget query ({} when off); powered: the bench is on. Presentation only.
func live(g: Dictionary, powered: bool, dt: float) -> void:
	_clk += dt
	var on := powered and not g.is_empty()
	works = on and bool(g.get("works", false))
	var ratio := float(g.get("ratio", 0.0)) if on else 0.0
	match kind:
		"tape":
			var rps := 1.1 * clampf(ratio, 0.0, 1.5)   # the take-up hub turns about once a second at speed
			_tape_pos += rps * dt
			for i in reels.size(): (reels[i] as Node3D).rotation.z = -_tape_pos * TAU * (0.62 if i == 0 else 1.0)
			if flywheel: flywheel.rotation.z = -_tape_pos * TAU * 4.0
			if capstan: capstan.rotation.z = -_tape_pos * TAU * 18.0
			if counter: counter.text = "%03d" % (int(_tape_pos * 2.0) % 1000)
			shown["reel_rps"] = rps
		"cd":
			var spins := on and bool(g.get("spindle", false))
			var rps := 4.0 if spins else 0.0
			_disc_t += dt * (1.0 if spins else 0.0)
			if disc: disc.rotation.y = -_disc_t * rps * TAU
			if not on: _set_lcd("")
			elif spins: _set_lcd("01  %d:%02d" % [int(_disc_t) / 60, int(_disc_t) % 60])
			else: _set_lcd("no disc" if fmod(_clk, 1.0) < 0.6 else "")
			var lm: StandardMaterial3D = get_meta("cd_lens", null)
			if lm: lm.emission_energy_multiplier = (clampf(float(g.get("extra", 0.0)) / 5.0, 0.0, 1.4) * 2.5) if on else 0.0
			shown["disc_rps"] = rps
			shown["lcd"] = lcd.text if lcd else ""
		"crt":
			_follow_lead()
			_roll = fmod(_roll + dt * 0.35, 1.0)
			if not on or float(g.get("value", 0.0)) <= 0.0 and float(g.get("amount", 0.0)) <= 0.0: _screen(0.0, 1.0, 0.0)
			else:
				var amount := float(g.get("amount", 0.0)); var ripple := float(g.get("extra", 0.0))
				var shrink := 1.0 if works else lerpf(0.55, 0.92, clampf(amount, 0.0, 1.0))
				var bars := 0.0 if works else clampf(ripple / 35.0, 0.0, 0.85)   # 26 V of ripple: dark bars plain to see; in spec: none
				var flick := 1.0 if works else (0.55 + 0.45 * absf(sin(_clk * 13.0)))
				_screen(flick * (1.0 if works else 0.8), shrink, bars)
		"boombox":
			var amp := [clampf(float(g.get("extra", 0.0)) / 1.2, 0.0, 1.4), clampf(float(g.get("value", 0.0)) / 1.2, 0.0, 1.4)] if on else [0.0, 0.0]
			_wob += dt * TAU * 7.0
			for i in cones.size():
				(cones[i] as Node3D).position.z = float(cone_z0[i]) + sin(_wob) * 0.004 * float(amp[i])
				_lamp(lamps[i], float(amp[i]) > 0.5)
			shown["cone_l"] = amp[0]; shown["cone_r"] = amp[1]
			shown["led_l"] = float(amp[0]) > 0.5; shown["led_r"] = float(amp[1]) > 0.5
		"handheld":
			var avg := float(g.get("value", 0.0)) if on else 0.0
			var low := float(g.get("extra", 0.0)) if on else 0.0
			var reset := on and bool(g.get("resets", false))
			var bright := 0.0 if not on else (1.0 if works else 0.25)   # failing: the screen runs at a quarter light and shows no picture
			var blank := reset and fmod(_clk, 0.5) < 0.12   # the game restarts: a blank frame every 0.5 s between the tries
			_wob += dt * (1.0 if on and not blank else 0.0)
			if sprite: sprite.position.x = (int(_wob / 0.4) % 3 - 1) * 0.0030
			var picture := on and not blank   # failing: the picture shows at a quarter light (art read 12-07), gone for the blank frame of each restart
			for px in pix: (px as MeshInstance3D).visible = picture
			if note: note.visible = picture and works   # the note sign: the beeper plays only while the game holds
			_glass(bright * (0.0 if blank else 1.0), Color(0.55, 0.64, 0.45))
			shown["lcd"] = "off" if not on else ("reset" if reset else ("on" if works else "dim")); shown["lcd_bright"] = bright; shown["low"] = low
			shown["sprite"] = picture; shown["note"] = picture and works; shown["blank"] = blank   # blank: this frame is the gap between two restarts (only when the engine says the game resets)
		"vcr":
			_wob += dt
			_glass(0.02 if works else 0.0, Color(0.373, 1.0, 0.816), 2.5)   # the faint glow behind the digits
			if led_mat: led_mat.emission_energy_multiplier = 2.4 if works else 0.0
			if lcd:
				lcd.text = "12:00" if works else ""
				lcd.modulate = Color(0.373, 1.0, 0.816) * 3.0 if works else Color(0.373, 1.0, 0.816)
			shown["display"] = lcd.text if lcd else ""; shown["led"] = works; shown["display_lit"] = works
		"pager":
			_glass(1.0 if works else 0.0, Color(0.784, 0.878, 0.439), 1.5)   # backlit yellow-green once the message comes
			if lcd: lcd.text = "MSG 1" if works else ""
			if led_mat: _lamp(led_mat, works, 4.0)
			if led_halo: led_halo.visible = works; led_halo.scale = Vector3.ONE * (1.0 + 0.12 * sin(_clk * 12.0))   # the beep pulse
			_wob += dt
			var sh := 0.0006 if works else 0.0
			body.position = _base_pos + Vector3(sin(_wob * 83.0) * sh, 0.0, cos(_wob * 97.0) * sh)
			body.rotation.y = _base_yaw + (sin(_wob * 71.0) * 0.02 if works else 0.0)
			shown["wobble"] = works; shown["lcd"] = lcd.text if lcd else ""
	shown["works"] = works

## the lit glass of a small window: `k` 0 (dark glass) to 1 (full light)
func _glass(k: float, c: Color, energy := 0.9) -> void:
	if glass_mat == null: return
	glass_mat.emission_enabled = true; glass_mat.emission = c; glass_mat.emission_energy_multiplier = energy * k
	if kind == "vcr": return   # the display window stays black; only the digits and a faint glow light
	glass_mat.albedo_color = Color(0.06, 0.07, 0.06).lerp(c, 0.8 * k)

## a lamp from _led(): lit in its own colour with `energy`, or dark in its off colour with no light
func _lamp(m: StandardMaterial3D, on: bool, energy := 3.0) -> void:
	m.emission_enabled = true
	m.emission_energy_multiplier = energy if on else 0.0
	m.albedo_color = m.get_meta("on") if on else m.get_meta("off")
