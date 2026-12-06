extends Node3D
## The customer's device on the mat (art read 12-06: "the thing the board came out of"): one small procedural prop kit, a few shapes
## and a few fittings, keyed by job, in the device's own shell and accent colours (DeviceCase.DEVICES). It lies left of the case with
## its back off: the back plate and its four screws beside it. No brand, no logo. A solid for the lead router (META_GROUP).
##   shapes: torch, box, tube (aquarium heater), car (toy car), reel (LED strip), wart (wall adapter), puck (sealed sensor)
##   fittings on a box: lcd, buttons, big_buttons, knobs, grille, keys, lens, flash, probe

const KIT := {
	"1-1": ["torch", Vector3(0.026, 0.026, 0.120), []],
	"1-2": ["box", Vector3(0.040, 0.026, 0.060), ["lens"]],
	"1-3": ["tube", Vector3(0.022, 0.022, 0.150), []],
	"1-4": ["car", Vector3(0.060, 0.030, 0.110), []],
	"2-1": ["box", Vector3(0.070, 0.024, 0.095), ["lcd", "buttons"]],
	"2-2": ["box", Vector3(0.080, 0.032, 0.080), ["glands"]],
	"2-3": ["puck", Vector3(0.060, 0.022, 0.060), []],
	"3-1": ["box", Vector3(0.060, 0.034, 0.070), ["flash"]],
	"3-2": ["box", Vector3(0.110, 0.030, 0.070), ["big_buttons"]],
	"3-3": ["box", Vector3(0.090, 0.030, 0.070), ["lcd", "buttons"]],
	"4-2": ["box", Vector3(0.120, 0.050, 0.060), ["grille", "knobs"]],
	"4-3": ["box", Vector3(0.090, 0.026, 0.070), ["lcd", "buttons"]],
	"5-2": ["reel", Vector3(0.080, 0.014, 0.080), []],
	"5-3": ["box", Vector3(0.090, 0.022, 0.065), ["buttons"]],
	"5-4": ["box", Vector3(0.130, 0.024, 0.060), ["keys", "knobs"]],
	"6-1": ["box", Vector3(0.090, 0.034, 0.060), ["knobs"]],
	"6-2": ["box", Vector3(0.070, 0.026, 0.090), ["lcd", "probe"]],
	"6-3": ["box", Vector3(0.100, 0.034, 0.060), ["knobs"]],
	"6-4": ["box", Vector3(0.100, 0.040, 0.075), ["knobs", "lcd"]],
	"6-5": ["box", Vector3(0.080, 0.030, 0.070), ["lcd", "knobs"]],
}

static func has_prop(ticket_id: String) -> bool: return KIT.has(ticket_id)

var shell: StandardMaterial3D
var accent: StandardMaterial3D

func build(ticket_id: String) -> void:
	set_meta(CableRoute.META_GROUP, true)
	var dev := DeviceCase.device_of(ticket_id)
	shell = MeshKit.mat(dev[2], 0.45, 0.0, {"normal": 0.2, "clearcoat": 0.2})
	accent = MeshKit.mat(dev[3], 0.38, 0.0, {"clearcoat": 0.3})
	var k: Array = KIT[ticket_id]
	var s: Vector3 = k[1]
	match str(k[0]):
		"torch": _torch(s)
		"tube": _tube(s)
		"car": _car(s)
		"reel": _reel(s)
		"puck": _puck(s)
		_: _box(s, k[2])

## a box with its back off: the shell (an open tray, its inside dark), the back plate lying beside it face down, four screws
func _box(s: Vector3, fit: Array) -> void:
	var t := 0.0025
	MeshKit.add(self, MeshKit.rounded_box(Vector3(s.x, t, s.z), 0.002), shell, Vector3(0, t * 0.5, 0))   # the front, lying face down
	for sx in [-1, 1]: MeshKit.add(self, MeshKit.rounded_box(Vector3(t, s.y, s.z), 0.0012), shell, Vector3(sx * (s.x - t) * 0.5, s.y * 0.5, 0))
	for sz in [-1, 1]: MeshKit.add(self, MeshKit.rounded_box(Vector3(s.x, s.y, t), 0.0012), shell, Vector3(0, s.y * 0.5, sz * (s.z - t) * 0.5))
	var inside := MeshKit.mat(Color(0.06, 0.06, 0.065), 0.8)
	MeshKit.add(self, MeshKit.rounded_box(Vector3(s.x - 2.0 * t, 0.0006, s.z - 2.0 * t), 0.0005), inside, Vector3(0, t + 0.0003, 0))
	for sx in [-1, 1]: for sz in [-1, 1]: PartsLab._cyl(self, 0.0028, s.y - t, inside, Vector3(sx * (s.x * 0.5 - 0.006), (s.y + t) * 0.5, sz * (s.z * 0.5 - 0.006)), Vector3.ZERO, 14)   # screw bosses
	# the wires the board was unplugged from: two short leads with a connector, lying in the open shell
	var wm := [MeshKit.mat(Color(0.70, 0.10, 0.08), 0.5), MeshKit.mat(Color(0.06, 0.06, 0.06), 0.5)]
	for i in 2:
		var x0 := -s.x * 0.25 + i * 0.004
		var pts := PackedVector3Array([Vector3(x0, t + 0.002, -s.z * 0.30), Vector3(x0 + 0.010, t + 0.003, -s.z * 0.05), Vector3(x0 + 0.004, t + 0.003, s.z * 0.15)])
		MeshKit.add(self, MeshKit.tube(pts, 0.0010, 6, false), wm[i])
	PartsLab._box(self, Vector3(0.010, 0.004, 0.005), MeshKit.mat(Color(0.92, 0.90, 0.84), 0.5), Vector3(-s.x * 0.25 + 0.006, t + 0.003, s.z * 0.17), 0.0005)
	# the fittings show on the front, which lies face down: they show as the parts through the front from behind, and on the back
	# plate's label; the front's own fittings are on the edge facing the bench (the top edge of the lying box)
	var e := Vector3(0, s.y * 0.5, s.z * 0.5 + 0.0002)   # the near edge's face (towards the camera)
	for f in fit:
		match str(f):
			"lcd":
				MeshKit.add(self, MeshKit.rounded_box(Vector3(s.x * 0.45, s.y * 0.55, 0.0012), 0.0006), MeshKit.mat(Color(0.03, 0.03, 0.035), 0.4), e + Vector3(-s.x * 0.12, 0, 0.0004))
				MeshKit.add(self, MeshKit.rounded_box(Vector3(s.x * 0.40, s.y * 0.40, 0.0006), 0.0004), MeshKit.mat(Color(0.50, 0.57, 0.44), 0.4, 0.0, {"emission": Color(0.20, 0.26, 0.14), "emission_energy": 0.2}), e + Vector3(-s.x * 0.12, 0, 0.0012))
			"buttons":
				for i in 3: PartsLab._cyl(self, 0.0032, 0.003, accent, e + Vector3(s.x * 0.20 + i * 0.009 - 0.009, 0, 0.0015), Vector3(PI / 2, 0, 0), 14)
			"big_buttons":
				for i in 4: PartsLab._cyl(self, 0.0085, 0.006, accent if i % 2 == 0 else MeshKit.mat(Color(0.85, 0.12, 0.10), 0.35, 0.0, {"clearcoat": 0.5}), Vector3(-s.x * 0.33 + i * s.x * 0.22, s.y + 0.003, 0.0), Vector3.ZERO, 24)
			"knobs":
				for i in 3:
					PartsLab._cyl(self, 0.0055, 0.006, MeshKit.mat(Color(0.08, 0.08, 0.09), 0.4), e + Vector3(s.x * 0.10 + i * 0.015 - 0.015, 0, 0.003), Vector3(PI / 2, 0, 0), 20)
					MeshKit.add(self, MeshKit.rounded_box(Vector3(0.0008, 0.0040, 0.0008), 0.0002), accent, e + Vector3(s.x * 0.10 + i * 0.015 - 0.015, 0.0015, 0.0062))
			"grille":
				for i in 7: MeshKit.add(self, MeshKit.rounded_box(Vector3(s.x * 0.38, 0.0012, 0.0010), 0.0004), MeshKit.mat(Color(0.05, 0.05, 0.05), 0.7), e + Vector3(-s.x * 0.22, -s.y * 0.30 + i * s.y * 0.10, 0.0004))
			"keys":
				for i in 12:
					var black := i % 7 in [1, 3, 6]
					MeshKit.add(self, MeshKit.rounded_box(Vector3(0.0068, 0.0030, 0.020 if not black else 0.012), 0.0006), MeshKit.mat(Color(0.95, 0.94, 0.90) if not black else Color(0.06, 0.06, 0.06), 0.4), Vector3(-s.x * 0.42 + i * 0.0075, s.y + 0.0015, s.z * 0.18 - (0.004 if black else 0.0)))
			"lens":
				PartsLab._cyl(self, 0.010, 0.005, MeshKit.mat(Color(0.75, 0.06, 0.05), 0.15, 0.0, {"clearcoat": 1.0, "alpha": 0.85}), e + Vector3(0, 0, 0.0025), Vector3(PI / 2, 0, 0), 28)
			"flash":
				MeshKit.add(self, MeshKit.rounded_box(Vector3(s.x * 0.7, s.y * 0.55, 0.002), 0.001), MeshKit.mat(Color(0.88, 0.88, 0.84), 0.1, 0.0, {"clearcoat": 1.0, "normal": 0.6}), e + Vector3(0, 0, 0.001))
			"glands":
				for i in 2: PartsLab._cyl(self, 0.0060, 0.008, MeshKit.mat(Color(0.12, 0.12, 0.13), 0.6), e + Vector3(-s.x * 0.2 + i * s.x * 0.4, 0, 0.004), Vector3(PI / 2, 0, 0), 18)
			"probe":   # the pH probe on its lead, lying beside the meter
				PartsLab._cyl(self, 0.0060, 0.075, MeshKit.mat(Color(0.86, 0.88, 0.90), 0.2, 0.0, {"clearcoat": 0.8}), Vector3(s.x * 0.5 + 0.016, 0.006, 0.010), Vector3(PI / 2, 0, 0.0), 20)
				PartsLab._cyl(self, 0.0045, 0.006, MeshKit.mat(Color(0.25, 0.45, 0.70), 0.2, 0.0, {"alpha": 0.7}), Vector3(s.x * 0.5 + 0.016, 0.006, 0.050), Vector3(PI / 2, 0, 0), 16)
	# the back plate, lying beside the box, its inside up, four screws on the mat
	var bp := Node3D.new(); add_child(bp); bp.position = Vector3(-s.x * 0.5 - s.z * 0.30 - 0.010, 0, -0.004); bp.rotation.y = deg_to_rad(12.0)
	MeshKit.add(bp, MeshKit.rounded_box(Vector3(s.z * 0.55, 0.0022, s.z * 0.92), 0.0015), shell, Vector3(0, 0.0011, 0))
	MeshKit.add(bp, MeshKit.rounded_box(Vector3(s.z * 0.30, 0.0004, s.z * 0.14), 0.0004), MeshKit.mat(Color(0.80, 0.79, 0.74), 0.7), Vector3(0, 0.0024, 0.0))   # the rating label
	for i in 4: PartsLab._cyl(self, 0.0018, 0.0020, MeshKit.m("steel"), Vector3(-s.x * 0.5 + 0.004 + (i % 2) * 0.007, 0.001, s.z * 0.5 + 0.008 + float(i >> 1) * 0.006), Vector3.ZERO, 12)

func _torch(s: Vector3) -> void:   # a pocket torch lying on its side, its tail cap off and the battery out beside it
	var r := s.x * 0.5
	PartsLab._cyl(self, r * 0.82, s.z * 0.70, shell, Vector3(0, r, -s.z * 0.10), Vector3(PI / 2, 0, 0), 28)
	PartsLab._cyl(self, r, s.z * 0.26, shell, Vector3(0, r, s.z * 0.33), Vector3(PI / 2, 0, 0), 32)   # the head
	PartsLab._cyl(self, r * 0.86, 0.002, MeshKit.mat(Color(0.85, 0.86, 0.80), 0.05, 0.0, {"clearcoat": 1.0, "emission": Color(0.25, 0.22, 0.10), "emission_energy": 0.1}), Vector3(0, r, s.z * 0.465), Vector3(PI / 2, 0, 0), 32)   # the lens
	PartsLab._cyl(self, r * 0.88, 0.006, accent, Vector3(0, r, s.z * 0.19), Vector3(PI / 2, 0, 0), 32)   # the grip ring
	PartsLab._box(self, Vector3(0.006, 0.004, 0.012), accent, Vector3(0, r * 1.75, s.z * 0.05), 0.001)   # the switch
	PartsLab._cyl(self, r * 0.84, 0.014, shell, Vector3(0.020, r * 0.84, -s.z * 0.55), Vector3(PI / 2, 0.4, 0), 24)   # the tail cap, off
	PartsLab._box(self, Vector3(0.017, 0.026, 0.048), MeshKit.mat(Color(0.12, 0.12, 0.13), 0.5), Vector3(0.036, 0.013, -s.z * 0.25), 0.002)   # the PP3 out
	PartsLab._box(self, Vector3(0.0172, 0.008, 0.012), MeshKit.mat(Color(0.82, 0.62, 0.18), 0.35, 0.6), Vector3(0.036, 0.013, -s.z * 0.25 - 0.016), 0.0015)

func _tube(s: Vector3) -> void:   # an aquarium heater: a glass tube with a coil inside and a cap with its dial
	var r := s.x * 0.5
	PartsLab._cyl(self, r, s.z * 0.75, MeshKit.mat(Color(0.75, 0.82, 0.84), 0.05, 0.0, {"alpha": 0.45, "clearcoat": 1.0, "normal": 0.0, "rough_tex": false}), Vector3(0, r, -s.z * 0.12), Vector3(PI / 2, 0, 0), 28)
	PartsLab._cyl(self, r * 0.45, s.z * 0.55, MeshKit.mat(Color(0.55, 0.35, 0.18), 0.5, 0.6), Vector3(0, r, -s.z * 0.12), Vector3(PI / 2, 0, 0), 16)   # the coil
	PartsLab._cyl(self, r * 1.05, s.z * 0.22, shell, Vector3(0, r, s.z * 0.37), Vector3(PI / 2, 0, 0), 28)   # the cap
	PartsLab._cyl(self, r * 0.6, 0.006, accent, Vector3(0, r, s.z * 0.49), Vector3(PI / 2, 0, 0), 24)   # the dial
	for i in 2: PartsLab._cyl(self, 0.0045, 0.020, MeshKit.mat(Color(0.30, 0.31, 0.32), 0.6), Vector3(-0.014 + i * 0.028, 0.0045, -s.z * 0.10), Vector3(PI / 2, 0, 0), 14)   # suction cups

func _car(s: Vector3) -> void:   # a toy car, its body shell lifted off and lying beside the chassis
	PartsLab._box(self, Vector3(s.x * 0.92, 0.008, s.z), MeshKit.mat(Color(0.10, 0.10, 0.11), 0.6), Vector3(0, 0.010, 0), 0.002)   # the chassis
	for sx in [-1, 1]: for sz in [-1, 1]: PartsLab._cyl(self, 0.010, 0.008, MeshKit.m("rubber"), Vector3(sx * s.x * 0.5, 0.010, sz * s.z * 0.32), Vector3(0, 0, PI / 2), 24)
	PartsLab._box(self, Vector3(0.020, 0.012, 0.030), MeshKit.mat(Color(0.30, 0.30, 0.32), 0.5, 0.6), Vector3(0, 0.020, -s.z * 0.30), 0.002)   # the motor
	var b := Node3D.new(); add_child(b); b.position = Vector3(s.x + 0.012, 0, 0.010); b.rotation.y = deg_to_rad(-14.0)
	PartsLab._box(b, Vector3(s.x * 0.95, s.y * 0.55, s.z * 0.95), shell, Vector3(0, s.y * 0.28, 0), 0.008)
	PartsLab._box(b, Vector3(s.x * 0.70, s.y * 0.40, s.z * 0.45), shell, Vector3(0, s.y * 0.70, -s.z * 0.05), 0.008)
	PartsLab._box(b, Vector3(s.x * 0.62, s.y * 0.30, 0.002), MeshKit.mat(Color(0.12, 0.16, 0.20), 0.1, 0.0, {"clearcoat": 1.0}), Vector3(0, s.y * 0.70, s.z * 0.18), 0.001)
	PartsLab._box(b, Vector3(s.x * 0.96, 0.006, 0.010), accent, Vector3(0, s.y * 0.35, s.z * 0.40), 0.002)

func _reel(s: Vector3) -> void:   # an LED strip on its reel, a length unrolled across the mat
	PartsLab._cyl(self, s.x * 0.5, 0.003, MeshKit.mat(Color(0.88, 0.88, 0.86), 0.6), Vector3(0, 0.0015, 0), Vector3.ZERO, 40)
	PartsLab._cyl(self, s.x * 0.36, s.y, MeshKit.mat(Color(0.92, 0.92, 0.90), 0.5), Vector3(0, s.y * 0.5, 0), Vector3.ZERO, 40)
	PartsLab._cyl(self, s.x * 0.16, s.y + 0.001, MeshKit.mat(Color(0.20, 0.20, 0.22), 0.6), Vector3(0, s.y * 0.5, 0), Vector3.ZERO, 24)
	PartsLab._box(self, Vector3(0.010, 0.0012, 0.120), MeshKit.mat(Color(0.92, 0.92, 0.90), 0.5), Vector3(s.x * 0.36, 0.0006, s.x * 0.5 + 0.050), 0.0003)
	for i in 8: PartsLab._box(self, Vector3(0.005, 0.0015, 0.005), MeshKit.mat(Color(0.95, 0.95, 0.80), 0.3, 0.0, {"emission": Color(0.5, 0.5, 0.4), "emission_energy": 0.0}), Vector3(s.x * 0.36, 0.0014, s.x * 0.5 + 0.000 + i * 0.0145), 0.0006)

func _puck(s: Vector3) -> void:   # a sealed sensor module: a round potted puck with its gland and lead
	PartsLab._cyl(self, s.x * 0.5, s.y, shell, Vector3(0, s.y * 0.5, 0), Vector3.ZERO, 40)
	PartsLab._cyl(self, s.x * 0.36, 0.002, accent, Vector3(0, s.y + 0.001, 0), Vector3.ZERO, 40)
	PartsLab._cyl(self, 0.006, 0.012, MeshKit.mat(Color(0.12, 0.12, 0.13), 0.6), Vector3(0, s.y * 0.5, s.x * 0.5 + 0.005), Vector3(PI / 2, 0, 0), 18)
	var pts := PackedVector3Array([Vector3(0, s.y * 0.5, s.x * 0.5 + 0.011), Vector3(0.010, 0.003, s.x * 0.5 + 0.030), Vector3(0.040, 0.003, s.x * 0.5 + 0.040)])
	MeshKit.add(self, MeshKit.tube(pts, 0.0022, 8, false), MeshKit.mat(Color(0.06, 0.06, 0.06), 0.5))
