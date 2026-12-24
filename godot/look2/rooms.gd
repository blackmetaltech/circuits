class_name BenchRoom
extends Node3D
## The room round the bench: the desk top, the walls, what the window looks out on, the light that comes in, and the things standing about.
## The bench itself (mat, lamp, drawers, iron, instruments) is the same in every room. Workshop is the first one and is built by
## workbench.gd; the others are built here. Nothing in a room may stand on the mat or in front of the instruments.

const MK := preload("res://look2/mesh_kit.gd")
const VIEW := preload("res://look2/view.gdshader")
const DIR := "res://look2/assets/"

## id, the name on the Settings line, the lamp (colour, strength), the sky's share of the light, exposure, haze.
const ROOMS := [
	{"id": "workshop", "name": "Workshop", "lamp": Color(1.0, 0.76, 0.50), "lamp_k": 1.0, "sky": 0.35, "amb": 0.22, "expo": 1.0, "fog": 0.012, "mat": Color(1, 1, 1)},
	{"id": "lagoon", "name": "Field station", "lamp": Color(1.0, 0.90, 0.78), "lamp_k": 0.55, "sky": 1.1, "amb": 0.75, "expo": 1.0, "fog": 0.0, "mat": Color(1.25, 1.75, 1.75)},
	{"id": "cabin", "name": "Mountain cabin", "lamp": Color(1.0, 0.80, 0.55), "lamp_k": 0.7, "sky": 0.7, "amb": 0.45, "expo": 1.0, "fog": 0.006, "mat": Color(1.35, 1.5, 1.1)},
	{"id": "market", "name": "Night market", "lamp": Color(1.0, 0.80, 0.62), "lamp_k": 0.8, "sky": 0.16, "amb": 0.25, "expo": 1.05, "fog": 0.018, "mat": Color(1.0, 0.9, 1.25)},
	{"id": "station", "name": "Orbital station", "lamp": Color(0.86, 0.93, 1.0), "lamp_k": 0.7, "sky": 0.45, "amb": 0.45, "expo": 1.0, "fog": 0.0, "mat": Color(1.5, 1.6, 1.75)},
]
## Where each chapter's jobs are done when the player has not picked a room.
const BY_CHAPTER := {1: "workshop", 2: "lagoon", 3: "cabin", 4: "workshop", 5: "market", 6: "station"}

static func info(id: String) -> Dictionary:
	for r: Dictionary in ROOMS: if r.id == id: return r
	return ROOMS[0]

static func for_ticket(ticket: String) -> String:
	if ticket.begins_with("R-"): return "market"
	return str(BY_CHAPTER.get(int(ticket.get_slice("-", 0)), "workshop"))

## The window's opening in the back wall: x from, x to, sill, top.
const OPEN := {"lagoon": [-1.15, 1.35, 0.13, 1.02], "cabin": [-0.95, 0.95, 0.17, 0.92], "market": [-1.5, 1.7, 0.10, 0.98], "station": [-0.86, 0.86, 0.14, 1.0]}
const BACK := -0.495   ## the inner face of the back wall

var quality := "high"
var fancy := true   ## the desktop renderer: soft shadows from the window
static var _paints := {}
static var _props := {}

func build(id: String, q: String, desktop: bool) -> void:
	quality = q; fancy = desktop and q != "low"
	set_meta("nosolid", true)   # the leads never reach this far: the room is not in their way
	match id:
		"lagoon": _lagoon()
		"cabin": _cabin()
		"market": _market()
		"station": _station()

# ---------------------------------------------------------------------------------------------------- pieces

func _tex(base: String, tint: Color, scale: float, rough := 0.6, pine := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = tint; m.roughness = rough
	m.albedo_texture = load(DIR + ("tex/pine_diff_1k.jpg" if pine else "tex/%s_diff_%s.jpg" % [base, "2k" if base.begins_with("wood") else "1k"]))
	m.normal_enabled = true; m.normal_texture = load(DIR + "tex/%s_nor_gl_%s.jpg" % [base, "2k" if base.begins_with("wood") else "1k"])
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE * scale
	return m

func _box(size: Vector3, m: Material, at: Vector3, r := 0.003, rot := Vector3.ZERO) -> MeshInstance3D: return MK.add(self, MK.rounded_box(size, r, 2), m, at, rot)

func _cyl(a: Vector3, b: Vector3, r: float, m: Material, sides := 20) -> MeshInstance3D: return MK.add(self, MK.tube(PackedVector3Array([a, b]), r, sides), m)

## Floor, ceiling, side and front walls, and the back wall round its opening.
func _shell(wall: Material, floor_m: Material, ceil_m: Material, id: String, back: Material = null) -> void:
	var o: Array = OPEN[id]; var bm := back if back != null else wall
	_box(Vector3(5, 0.02, 5), floor_m, Vector3(0, -0.79, 0.5)); _box(Vector3(5, 0.05, 5), ceil_m, Vector3(0, 2.2, 0.5))
	_box(Vector3(0.05, 3, 5), wall, Vector3(-2.2, 0.7, 0.5)); _box(Vector3(0.05, 3, 5), wall, Vector3(2.2, 0.7, 0.5)); _box(Vector3(5, 3, 0.05), wall, Vector3(0, 0.7, 2.6))
	var z := BACK - 0.05
	for q: Array in [[-2.5, float(o[0]), -0.8, 2.2], [float(o[1]), 2.5, -0.8, 2.2], [float(o[0]), float(o[1]), -0.8, float(o[2])], [float(o[0]), float(o[1]), float(o[3]), 2.2]]:
		_box(Vector3(q[1] - q[0], q[3] - q[2], 0.10), bm, Vector3((q[0] + q[1]) * 0.5, (q[2] + q[3]) * 0.5, z), 0.001)

func _frame(id: String, m: Material, w := 0.05, bars := 0, cross := 0.0) -> void:
	var o: Array = OPEN[id]; var cx := (float(o[0]) + float(o[1])) * 0.5; var cy := (float(o[2]) + float(o[3])) * 0.5; var sx := float(o[1]) - float(o[0]); var sy := float(o[3]) - float(o[2])
	for s in [-1, 1]: _box(Vector3(w, sy + w * 2, 0.13), m, Vector3(cx + s * (sx + w) * 0.5, cy, BACK - 0.045)); _box(Vector3(sx + w * 2, w, 0.13), m, Vector3(cx, cy + s * (sy + w) * 0.5, BACK - 0.045))
	for i in bars: _box(Vector3(w * 0.6, sy, 0.05), m, Vector3(float(o[0]) + sx * float(i + 1) / (bars + 1), cy, BACK - 0.06))
	if cross > 0.0: _box(Vector3(sx, w * 0.5, 0.045), m, Vector3(cx, float(o[2]) + sy * cross, BACK - 0.06))

func _view(pic: String, gain: float, at := Vector3(0.1, 0.25, -2.4), size := Vector2(8.0, 4.0), rain := 0.0) -> void:
	var q := QuadMesh.new(); q.size = size; var m := ShaderMaterial.new(); m.shader = VIEW
	m.set_shader_parameter("view", load(DIR + "views/%s.jpg" % pic)); m.set_shader_parameter("gain", gain); m.set_shader_parameter("rain", rain)
	var mi := MK.add(self, q, m, at); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = "View"

func _sun(col: Color, energy: float, rot: Vector3, soft := 0.6) -> void:
	var l := DirectionalLight3D.new(); l.light_color = col; l.light_energy = energy; l.rotation_degrees = rot; l.shadow_enabled = fancy; l.light_angular_distance = soft if quality == "high" else 0.0; l.directional_shadow_max_distance = 6.0
	l.shadow_blur = 1.2; add_child(l)

func _glow(at: Vector3, col: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new(); l.light_color = col; l.light_energy = energy; l.omni_range = reach; l.position = at; l.light_specular = 0.5; add_child(l)

## A model from tools/forge/room_props.py: its surfaces are named by their paint (c_RRGGBB_rough_metal[_glow]).
func _prop(name_: String, at: Vector3, turn := 0.0, k := 1.0) -> Node3D:
	if not _props.has(name_): _props[name_] = load(DIR + "rooms/%s.glb" % name_)
	var n: Node3D = (_props[name_] as PackedScene).instantiate(); add_child(n); n.position = at; n.rotation_degrees.y = turn; n.scale = Vector3.ONE * k
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, paint(mi.mesh.surface_get_material(i).resource_name))
	return n

static func paint(key: String) -> StandardMaterial3D:
	if _paints.has(key): return _paints[key]
	var w := key.split("_"); var c := Color.html(w[1]); var o := {"normal": 0.12}; var r := float(w[2]) / 100.0
	if r < 0.25: o["clearcoat"] = 0.7
	if r < 0.10: o["alpha"] = 0.28; o["rough_tex"] = false   # glass
	if w.size() > 4: o["emission"] = c; o["emission_energy"] = float(w[4])
	var m := MK.mat(c, r, float(w[3]) / 100.0, o); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paints[key] = m; return m

func _desk(top: Material, leg: Material, thick := 0.045) -> void:
	_box(Vector3(1.9, thick, 0.85), top, Vector3(0, -thick * 0.5, -0.05), 0.006)
	for sx in [-0.9, 0.9]: for sz in [-0.42, 0.32]: _box(Vector3(0.06, 0.73, 0.06), leg, Vector3(sx, -0.41, sz), 0.004)

# ---------------------------------------------------------------------------------------------------- the rooms

## A marine field station on GRID's island: white boards, big window, the lighthouse on the point.
func _lagoon() -> void:
	var white := MK.mat(Color(0.80, 0.83, 0.82), 0.7, 0.0, {"normal": 0.25}); var trim := MK.mat(Color(0.86, 0.87, 0.85), 0.45); var teal := MK.mat(Color(0.12, 0.36, 0.38), 0.5)
	_shell(white, _tex("wood_table_001", Color(0.7, 0.68, 0.64), 0.5, 0.6, true), trim, "lagoon"); _frame("lagoon", trim, 0.05, 2); _view("lagoon", 0.92, Vector3(-0.75, -0.52, -2.4), Vector2(7.4, 3.7))
	_desk(MK.mat(Color(0.74, 0.76, 0.75), 0.38, 0.0, {"normal": 0.05, "clearcoat": 0.3}), teal, 0.036)
	_box(Vector3(1.904, 0.012, 0.854), _tex("wood_table_001", Color(0.9, 0.85, 0.78), 1.2, 0.5, true), Vector3(0, -0.042, -0.05), 0.003)
	for i in 18:   # the boards of the wall
		_box(Vector3(5, 0.006, 0.004), MK.mat(Color(0.45, 0.50, 0.50), 0.9), Vector3(0, -0.70 + i * 0.16, BACK + (0.0 if not (0.13 < -0.70 + i * 0.16 and -0.70 + i * 0.16 < 1.02) else -0.2)), 0.001)
	_box(Vector3(2.6, 0.022, 0.12), trim, Vector3(0.1, 0.12, BACK + 0.02), 0.004)   # the sill
	_prop("plant", Vector3(-0.98, 0.0, -0.33), 20.0, 1.15); _prop("microscope", Vector3(-0.80, 0.0, -0.10), 34.0); _prop("jars", Vector3(0.02, 0.131, BACK + 0.03), -6.0, 0.8); _prop("books", Vector3(0.86, 0.0, -0.02), -38.0, 0.9)
	_prop("plant", Vector3(0.62, 0.131, BACK + 0.02), 140.0, 0.6)
	_sun(Color(1.0, 0.95, 0.86), 1.5, Vector3(-36, 152, 0)); _glow(Vector3(0.0, 0.75, -0.2), Color(0.72, 0.88, 1.0), 0.35, 2.4)

## A log cabin over the valley of GRID's first mountain levels, in the morning.
func _cabin() -> void:
	var log_m := _tex("wood_table_001", Color(0.62, 0.48, 0.36), 0.8, 0.8, true); var plank := _tex("wood_table_001", Color(0.92, 0.84, 0.74), 0.9, 0.5, true); var dark := _tex("wood_table_001", Color(0.55, 0.42, 0.32), 0.8, 0.7)
	_shell(log_m, dark, log_m, "cabin"); _frame("cabin", dark, 0.055, 1, 0.62); _view("valley", 0.85, Vector3(-0.5, -0.64, -2.4), Vector2(6.4, 3.2))
	_desk(plank, dark, 0.055)
	var o: Array = OPEN["cabin"]
	for i in 15:   # logs, stopped at the window
		var y := -0.62 + i * 0.17
		if y + 0.08 > float(o[2]) - 0.05 and y - 0.08 < float(o[3]) + 0.05:
			_cyl(Vector3(-2.3, y, BACK - 0.01), Vector3(float(o[0]) - 0.055, y, BACK - 0.01), 0.088, log_m); _cyl(Vector3(float(o[1]) + 0.055, y, BACK - 0.01), Vector3(2.3, y, BACK - 0.01), 0.088, log_m)
		else: _cyl(Vector3(-2.3, y, BACK - 0.01), Vector3(2.3, y, BACK - 0.01), 0.088, log_m)
		for s in [-1, 1]: _cyl(Vector3(s * 2.19, y + 0.085, -0.6), Vector3(s * 2.19, y + 0.085, 2.6), 0.088, log_m)
	_box(Vector3(2.02, 0.03, 0.16), plank, Vector3(0, 0.155, BACK + 0.03), 0.006)
	var red := MK.mat(Color(0.50, 0.07, 0.06), 0.95, 0.0, {"normal": 0.7, "uv_scale": 6.0})   # curtains
	for s in [-1, 1]:
		for k in 5: _cyl(Vector3(s * (1.0 - k * 0.035), 0.95, BACK + 0.05 + 0.012 * (k % 2)), Vector3(s * (1.02 - k * 0.022), 0.20, BACK + 0.05 + 0.012 * (k % 2)), 0.022, red, 12)
	_cyl(Vector3(-1.12, 0.955, BACK + 0.055), Vector3(1.12, 0.955, BACK + 0.055), 0.009, MK.m("anodised"), 12)
	_prop("kettle", Vector3(-0.80, 0.0, -0.20), 160.0); _prop("lantern", Vector3(-0.72, 0.0, 0.10), 20.0, 0.9); _prop("books", Vector3(0.52, 0.17, BACK + 0.05), 0.0, 0.62); _prop("logs", Vector3(-1.45, -0.78, -0.25), 90.0, 1.4)
	_sun(Color(1.0, 0.84, 0.62), 1.7, Vector3(-30, 214, 0)); _glow(Vector3(-0.70, 0.12, 0.10), Color(1.0, 0.62, 0.28), 0.35, 0.8)

## A repair stall on a night market street in the rain.
func _market() -> void:
	var steel := MK.mat(Color(0.32, 0.33, 0.36), 0.35, 0.9, {"normal": 0.2}); var red := MK.mat(Color(0.30, 0.035, 0.035), 0.42, 0.1, {"clearcoat": 0.35}); var dark := MK.mat(Color(0.07, 0.065, 0.08), 0.7, 0.3)
	_shell(dark, MK.mat(Color(0.05, 0.05, 0.06), 0.25), dark, "market"); _frame("market", red, 0.06); _view("neon", 1.15, Vector3(0.1, 0.42, -2.6), Vector2(8.4, 4.2), 1.0)
	_desk(steel, MK.m("anodised"), 0.03); _box(Vector3(1.91, 0.035, 0.03), red, Vector3(0, -0.018, 0.385), 0.006)
	for i in 34: _cyl(Vector3(-2.17, -0.6, -0.45 + i * 0.07), Vector3(-2.17, 2.1, -0.45 + i * 0.07), 0.026, steel, 8); _cyl(Vector3(2.17, -0.6, -0.45 + i * 0.07), Vector3(2.17, 2.1, -0.45 + i * 0.07), 0.026, steel, 8)
	_box(Vector3(3.3, 0.02, 0.10), red, Vector3(0.1, 0.09, BACK + 0.01), 0.004)
	var awn := [MK.mat(Color(0.55, 0.06, 0.07), 0.8), MK.mat(Color(0.72, 0.66, 0.55), 0.8)]
	for i in 22: _box(Vector3(0.146, 0.004, 0.36), awn[i % 2], Vector3(-1.45 + i * 0.148, 0.99, BACK - 0.20), 0.001, Vector3(0.42, 0, 0)); _box(Vector3(0.146, 0.07, 0.004), awn[i % 2], Vector3(-1.45 + i * 0.148, 0.882, BACK - 0.37), 0.001)
	for i in 5:   # paper lanterns on a line
		var x := -1.2 + i * 0.62; var y := 0.80 - 0.03 * float(i % 2); var c := Color(1.0, 0.42, 0.20) if i % 2 == 0 else Color(1.0, 0.72, 0.34)
		var sp := SphereMesh.new(); sp.radius = 0.062; sp.height = 0.105; sp.radial_segments = 24; sp.rings = 12
		MK.add(self, sp, MK.mat(c.darkened(0.2), 0.8, 0.0, {"emission": c, "emission_energy": 1.7, "normal": 0.0}), Vector3(x, y, BACK - 0.10))
		for s in [-1, 1]: _cyl(Vector3(x, y + s * 0.048, BACK - 0.10), Vector3(x, y + s * 0.060, BACK - 0.10), 0.026, dark, 16)
		_cyl(Vector3(x, y + 0.06, BACK - 0.10), Vector3(x, 1.0, BACK - 0.10), 0.0015, dark, 6)
	# a neon bolt and a wave on the left wall end, and a tube along the counter
	_neon([Vector3(-1.72, 0.80, 0), Vector3(-1.80, 0.60, 0), Vector3(-1.70, 0.62, 0), Vector3(-1.78, 0.40, 0)], Color(0.20, 0.95, 1.0))
	_neon([Vector3(-1.5, 0.112, 0.03), Vector3(1.7, 0.112, 0.03)], Color(1.0, 0.16, 0.52))
	_prop("noodles", Vector3(-0.76, 0.0, 0.06), 24.0); _prop("robot", Vector3(-0.80, 0.0, -0.20), 38.0, 1.1); _prop("jars", Vector3(0.0, 0.10, BACK + 0.0), 0.0, 0.7)
	_glow(Vector3(-0.8, 0.45, -0.42), Color(0.18, 0.80, 1.0), 0.9, 1.5); _glow(Vector3(0.75, 0.30, -0.42), Color(1.0, 0.16, 0.50), 1.1, 1.5); _glow(Vector3(0.0, 0.95, 0.2), Color(1.0, 0.55, 0.30), 0.35, 2.0)

func _neon(pts: Array, c: Color) -> void:
	var p := PackedVector3Array(); for q: Vector3 in pts: p.append(q + Vector3(0, 0, BACK + 0.02))
	var m := MK.mat(c.lerp(Color.WHITE, 0.35), 0.4, 0.0, {"emission": c, "emission_energy": 4.0, "normal": 0.0}); var mi := MK.add(self, MK.tube(p, 0.006, 10), m); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The electronics rack of a station in low orbit: padded white walls, blue handrails, the Earth in the window.
func _station() -> void:
	var white := MK.mat(Color(0.72, 0.74, 0.76), 0.55, 0.0, {"normal": 0.2}); var grey := MK.mat(Color(0.38, 0.40, 0.43), 0.5, 0.2); var alu := MK.mat(Color(0.62, 0.64, 0.67), 0.36, 0.85, {"aniso": 0.5}); var led := MK.mat(Color(0.9, 0.95, 1.0), 0.5, 0.0, {"emission": Color(0.86, 0.93, 1.0), "emission_energy": 2.4})
	_shell(grey, grey, grey, "station"); _view("orbit", 1.0, Vector3(0.05, 0.35, -2.4), Vector2(7.0, 3.5))
	_desk(MK.mat(Color(0.56, 0.58, 0.60), 0.42, 0.35, {"normal": 0.06}), alu, 0.03); _box(Vector3(1.91, 0.034, 0.012), MK.mat(Color(0.10, 0.28, 0.62), 0.5), Vector3(0, -0.016, 0.378), 0.003)
	# the window: an eight-sided rim with bolts, let into padded panels
	var o: Array = OPEN["station"]; var c := Vector3((o[0] + o[1]) * 0.5, (o[2] + o[3]) * 0.5, BACK + 0.012); var hx: float = (o[1] - o[0]) * 0.5; var hy: float = (o[3] - o[2]) * 0.5; var cut := 0.22; var rim := PackedVector3Array()
	for q: Vector2 in [Vector2(-hx + cut, -hy), Vector2(hx - cut, -hy), Vector2(hx, -hy + cut), Vector2(hx, hy - cut), Vector2(hx - cut, hy), Vector2(-hx + cut, hy), Vector2(-hx, hy - cut), Vector2(-hx, -hy + cut)]: rim.append(c + Vector3(q.x, q.y, 0))
	for i in 8:
		var a := rim[i]; var b := rim[(i + 1) % 8]; _cyl(a, b, 0.030, alu, 16)
		for k in 4: var p := a.lerp(b, (k + 0.5) / 4.0); _cyl(p + Vector3(0, 0, 0.026), p + Vector3(0, 0, 0.034), 0.007, MK.m("steel"), 6)
	for sx in [-1, 1]:
		for sy in [-1, 1]:   # the corners behind the cut rim
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var e := c + Vector3(sx * (hx + 0.02), sy * (hy + 0.02), -0.02); var t := [e, e - Vector3(sx * (cut + 0.02), 0, 0), e - Vector3(0, sy * (cut + 0.02), 0)]
			if sx * sy > 0: t.reverse()
			for v: Vector3 in t: st.set_normal(Vector3(0, 0, 1)); st.set_uv(Vector2(v.x, v.y)); st.add_vertex(v)
			var wm := white.duplicate() as StandardMaterial3D; wm.cull_mode = BaseMaterial3D.CULL_DISABLED; MK.add(self, st.commit(), wm)
	for y in 7:   # quilted panels either side and over the window
		for x in 15:
			var p := Vector3(-2.05 + x * 0.293, -0.35 + y * 0.30, BACK)
			if absf(p.x - c.x) < hx + 0.12 and p.y > float(o[2]) - 0.14 and p.y < float(o[3]) + 0.12: continue
			_box(Vector3(0.284, 0.291, 0.05), white, p, 0.022)
	for y in 7: for z in 9: for s in [-1, 1]: _box(Vector3(0.05, 0.291, 0.33), white, Vector3(s * 2.16, -0.35 + y * 0.30, -0.30 + z * 0.34), 0.022)
	_prop("handrail", Vector3(0.0, 0.055, BACK + 0.028), 0.0, 1.1).rotation_degrees.x = 90.0
	for s in [-1, 1]:
		var h := _prop("handrail", Vector3(s * 1.05, 0.52, BACK + 0.028), 0.0, 1.0); h.rotation_degrees = Vector3(90, 0, 90)
		_box(Vector3(0.05, 0.9, 0.012), led, Vector3(s * 1.22, 0.62, BACK + 0.030), 0.004)
	_box(Vector3(1.5, 0.05, 0.012), led, Vector3(0, 1.14, BACK + 0.030), 0.004)
	_prop("stowbag", Vector3(-0.80, 0.0, -0.22), 24.0, 1.2); _prop("stowbag", Vector3(-0.78, 0.0, 0.08), 60.0, 0.9)
	var cab := MK.mat(Color(0.12, 0.30, 0.62), 0.6)
	for k in 3: MK.add(self, MK.tube(MK.round_corners(PackedVector3Array([Vector3(1.36 + k * 0.03, 1.6, BACK + 0.05), Vector3(1.36 + k * 0.03, 0.30 - k * 0.03, BACK + 0.05), Vector3(0.98, 0.30 - k * 0.03, BACK + 0.05), Vector3(0.98, 0.02, BACK + 0.05)]), 0.05), 0.008, 10), [cab, MK.m("rubber"), white][k])
	_sun(Color(1.0, 0.98, 0.95), 1.3, Vector3(-34, 222, 0), 0.3); _glow(Vector3(0.0, 0.30, -0.42), Color(0.45, 0.68, 1.0), 0.6, 1.6); _glow(Vector3(0, 1.1, -0.1), Color(0.9, 0.95, 1.0), 0.5, 2.6)
