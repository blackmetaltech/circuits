extends Node3D
## The title's subject (art read 12-06: "nothing in the lamp light"): R-1's cassette player opened on the mat, its board out on the
## service tray beside it, in the lamp pool. Only on the title; the bench frees it when a job, the free bench or the testbed opens.
## A wide, soft fill (no shadow) over the bench comes with it, so the bench reads around the menu plate.

const INNER := Vector2(0.084, 0.060)   ## the little board on the tray (inside size)

func build() -> void:
	var g := RepairGadget.new(); add_child(g)
	g.build(INNER, "R-1", "Cassette player", "")
	if g.tag: g.tag.visible = false   # no ticket on the title
	g.set_state("open", false)
	_board(g)
	var f := SpotLight3D.new(); add_child(f); f.name = "TitleFill"
	f.light_color = Color(1.0, 0.86, 0.70); f.light_energy = 1.4; f.spot_range = 2.2; f.spot_angle = 52.0; f.spot_attenuation = 0.6
	f.shadow_enabled = false; f.light_specular = 0.25
	var p := Vector3(0.10, 0.95, 0.55)
	f.transform = Transform3D(Basis.looking_at(Vector3(0.05, -0.02, -0.10) - p, Vector3.UP), p)

## a small audio board on the tray: an amplifier chip, the motor driver's transistors, caps, resistors and the volume pot
func _board(g: RepairGadget) -> void:
	var b := Node3D.new(); g.add_child(b); b.position = Vector3(0, RepairGadget.Y_MAT + g.size.y + 0.0008, 0)
	PartsLab._box(b, Vector3(INNER.x, 0.0016, INNER.y), MeshKit.m("fr4"), Vector3.ZERO, 0.0005)
	var top := 0.0008
	PartsLab._box(b, Vector3(0.019, 0.0035, 0.0065), MeshKit.m("black_epoxy"), Vector3(-0.012, top + 0.0018, -0.010), 0.0004)   # the amplifier chip
	for i in 8: for s in [-1, 1]: PartsLab._box(b, Vector3(0.0006, 0.0012, 0.0016), MeshKit.m("tin"), Vector3(-0.0208 + i * 0.00254, top + 0.0006, -0.010 + s * 0.0040), 0.0001)
	var blue := MeshKit.mat(Color(0.08, 0.16, 0.36), 0.45, 0.0, {"clearcoat": 0.4})
	var blk := MeshKit.mat(Color(0.06, 0.06, 0.07), 0.45, 0.0, {"clearcoat": 0.4})
	for i in 3:
		var r := 0.0040 if i == 0 else 0.0030
		PartsLab._cyl(b, r, 0.009 - i * 0.0015, blue if i != 1 else blk, Vector3(0.016 + i * 0.0095, top + (0.009 - i * 0.0015) * 0.5, -0.014), Vector3.ZERO, 20)
		PartsLab._cyl(b, r + 0.0001, 0.0006, MeshKit.m("brushed_alu"), Vector3(0.016 + i * 0.0095, top + 0.009 - i * 0.0015, -0.014), Vector3.ZERO, 20)
	var bands := [Color(0.55, 0.32, 0.12), Color(0.08, 0.08, 0.08), Color(0.70, 0.10, 0.08), Color(0.80, 0.62, 0.25)]
	for i in 5:   # resistors: tan bodies with colour bands
		var rx := -0.026 + i * 0.0065
		var rp := Node3D.new(); b.add_child(rp); rp.position = Vector3(rx, top + 0.0013, 0.010)
		PartsLab._cyl(rp, 0.0011, 0.0060, MeshKit.mat(Color(0.80, 0.68, 0.50), 0.6), Vector3.ZERO, Vector3(PI / 2, 0, 0), 12)
		for k in 3: PartsLab._cyl(rp, 0.00115, 0.0006, MeshKit.mat(bands[(i + k) % bands.size()], 0.5), Vector3(0, 0, -0.0016 + k * 0.0012), Vector3(PI / 2, 0, 0), 12)
	for i in 2: PartsLab._box(b, Vector3(0.0046, 0.0036, 0.0016), MeshKit.m("black_epoxy"), Vector3(0.010 + i * 0.007, top + 0.0018, 0.008), 0.0003)   # TO-92 transistors
	PartsLab._box(b, Vector3(0.010, 0.0050, 0.010), MeshKit.mat(Color(0.12, 0.30, 0.18), 0.5), Vector3(0.030, top + 0.0025, 0.012), 0.0006)   # the volume pot
	PartsLab._cyl(b, 0.0018, 0.0060, MeshKit.m("brushed_alu"), Vector3(0.030, top + 0.008, 0.012), Vector3.ZERO, 16)
	PartsLab._box(b, Vector3(0.014, 0.0040, 0.0040), MeshKit.mat(Color(0.92, 0.90, 0.84), 0.5), Vector3(-0.004, top + 0.0020, 0.024), 0.0004)   # the header the cable plugs into
