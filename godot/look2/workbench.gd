class_name Workbench
extends Node3D
## LOOK2 vertical slice: the tech wizard's workbench in 3D on top of the unchanged engine (EngineBench drives the sidecar exactly as
## the old stall did). Jobs: ticket 5-1 Fan Driver. Free bench: the engine's sandbox mode on the same bench.
## Env: CB_L2=title|job|free (start screen; a job needs CB_L2_TICKET=<id>), CB_L2_REF=1 (reference build), CB_LEADS=1 (probe and meter leads on), CB_L2_NODIODE=1 (reference without the flyback diode),
## CB_POWER=1, CB_METER=rx,ry,bx,by, CB_PIN=0|1|2, CB_VIEW=1..4, CB_SCHEM=1, CB_QUALITY=high|medium|low, CB_FRAMETIME=<seconds> (prints FRAMETIME and quits), CB_DRAG_PROBE=1 (moves the CH1 probe every 0.2 s), CB_WIRE_TRACE=1 (prints each frame with over 2 ms of wire work and where it went).

signal changed

const P := MeshKit.PITCH
const TICKET := "5-1"   ## the chapter-5 showcase slice
## The bench campaign: all six chapters in the engine's order (D-bench-ch23, D-bench-ch45, chapter 6 in 0.7). The classic stall is an option.
const BENCH_JOBS := ["1-1", "1-2", "1-3", "1-4", "1-5", "2-1", "2-2", "2-3", "2-4", "3-1", "3-2", "3-3", "3-4",
	"4-1", "4-2", "4-3", "4-4", "4-5", "5-1", "5-2", "5-3", "5-4", "5-5",
	"6-1", "6-2", "6-3", "6-4", "6-5", "6-6", "6-7",
	"R-1", "R-2", "R-3", "R-4", "R-5", "R-6", "R-7"]   # chapter 9, Repairs (look2/repairs/): the engine unlocks R-1 after 5-1, then R-2, then R-3
const CH1 := BENCH_JOBS   # old name, kept for the flows
var ticket_id := "1-1"

var backend: EngineBench
var sfx: StallSfx
var pad: PadCursor
var cute := true                     ## Cute mode (D-cute-bench): current beads on live wires; on by default, C or the title toggles it
var mode := "title"                  ## title | job | free
var quality := "high"
var board: Board3D
var board_root: Node3D
var parts3d := {}                    ## uid -> Part3D
var wires3d := {}                    ## wid -> Wire3D
var contacts3d := {}                 ## contact id -> Contact3D (3-2's arcade button, 3-4's knife switch)
var _jockey_drag := false
var _jockey_tip_ms := 0
var _sig_parts := ""
var _sig_wires := ""
var scope: Node3D
var dmm: Node3D
var psu: Node3D
var mcu: Node3D
var fan: Node3D
var cam: Camera3D
var cam_attr: CameraAttributesPractical
var env: Environment
var ui: Control                      ## BenchUI
var lamp: SpotLight3D
var probe_node: Node3D
var probe_cable: MeshInstance3D
var meter_leads := {}
var cables_root: Node3D
var smoke_fx: Array = []
var capture_until := 0.0
var last_failure := {}              ## {title, text, hint} shown in the UI
var case_node: DeviceCase                ## the customer's device around the board (jobs only)
var title_still: Node3D                  ## the title's subject in the lamp pool (only on the title)
var repair_desk: RepairDesk              ## chapter 9 hook: the gadget's motion, R-3's safety card and discharge tools (null off a repair)
var handed := false
var primer: PrimerCard                  ## the concept cards while they are open (null otherwise)
var tool := "select"                 ## select | place | wire | probe | red | black
var place_item: Dictionary = {}
var place_rot := 0
var ghost: Part3D
var wire_from := Vector2i(-1, -1)
var _wire_click := false              ## the wire's first end was a click (not a drag): the next click on another pad ends it
var wire_preview: MeshInstance3D
var hover_pad := Vector2i(-1, -1)
var testbed_device := ""   ## 0.5: the free bench's loaded device (Testbed.DEVICES id), "" for an open board
var testbed_paused := false
var thermal := false                 ## chapter 4's thermal camera is on (T): parts in false colour from the engine's temperatures
var _showcase := false               ## 5-1 opened from the title as the showcase (it unlocks tickets the player has not reached)
var iso_box: Node3D                  ## 4-1's isolation transformer on the bench (mains tickets only)
var note := ""
var paused := false
var _ft: Array = []
var _ft_t := 0.0

# camera rig
var tgt := Vector3.ZERO
var yaw := 0.0
var pitch := -0.9
var dist := 0.5
var g_tgt := Vector3.ZERO
var g_yaw := 0.0
var g_pitch := -0.9
var g_dist := 0.5
var view := 2
var _drag := ""
var _tray_press := false   ## 0.7: the left button went down on a tray slot; a release over a hole places the part (drag from the tray)
var _last_mouse := Vector2.ZERO

func _ready() -> void:
	quality = _pick_quality()
	_env()
	_room()
	_camera()
	board_root = Node3D.new(); board_root.name = "board_root"; add_child(board_root)
	cables_root = Node3D.new(); add_child(cables_root); cables_root.set_meta(CableRoute.META_CABLE, true)
	_instruments()
	sort_box = SortBox.new(); add_child(sort_box); sort_box.position = SORT_BOX_AT; sort_box.rotation_degrees.y = 6.0; sort_box.visible = false
	changed.connect(_refresh_tray)
	sfx = StallSfx.new(); add_child(sfx)   # phase C: the classic stall's procedural cues, on the bench's own events (no asset files; no human has listened yet)
	sfx.enabled = OS.get_environment("CB_MUTE") == "" and _load_sound_pref()
	var cfc := ConfigFile.new(); if cfc.load("user://look2.cfg") == OK: cute = bool(cfc.get_value("look", "cute", true))
	if OS.get_environment("CB_CUTE") != "": cute = OS.get_environment("CB_CUTE") == "1"
	ui = load("res://look2/bench_ui.gd").new(); ui.bench = self
	var cl := CanvasLayer.new(); cl.add_child(ui); add_child(cl)
	cl.visible = OS.get_environment("CB_NOUI") == ""   # 0.7: CB_NOUI=1 hides the ticket and rail, for site stills (Sigrid: "a control hint is not a selling line")
	pad = PadCursor.new(); pad.bench = self; cl.add_child(pad)   # phase C: the gamepad drives a cursor ring and the bench's own keys
	touch = BenchTouch.new(); touch.bench = self; touch.name = "Touch"; add_child(touch)   # fingers: tap, drag, long press, pinch (look2/touch_layer.gd)
	var bm := BenchMobile.bm()
	if bm != null and bm.has_signal("back_requested"):   # the BLACKMETAL kit: Android's Back, and the app leaving and coming back
		bm.connect("back_requested", on_back); bm.connect("focus_lost", _on_focus_lost); bm.connect("focus_gained", _on_focus_gained)
	backend = EngineBench.new()
	# 0.6: the live simulation on a worker thread in a real window (5-1 held frames for 23-28 ms on the main thread). Headless test
	# flows step synchronously so their reads follow their steps; CB_SYNC_LIVE=1 forces the old path for comparison.
	backend.async_live = DisplayServer.get_name() != "headless" and OS.get_environment("CB_SYNC_LIVE") != "1"
	backend.event.connect(_on_event)
	set_view(2, true)
	var start := OS.get_environment("CB_L2")
	if start == "job": start_job()
	elif start == "free": start_free()
	elif start == "testbed":   # QA/shot hook: CB_TESTBED=torch|station|fan, CB_BREAK=<break id>, CB_POWER=1
		Testbed.load_device(self, OS.get_environment("CB_TESTBED") if OS.get_environment("CB_TESTBED") != "" else "torch")
		if OS.get_environment("CB_BREAK") != "": Testbed.apply_break(self, OS.get_environment("CB_BREAK"))
		if OS.get_environment("CB_PIN") != "": backend.set_selector("pin", int(OS.get_environment("CB_PIN")))
		if OS.get_environment("CB_METER") != "":
			var mt := OS.get_environment("CB_METER").split(",")
			if mt.size() == 4: backend.set_dial("V"); backend.set_probe("red", [int(mt[0]), int(mt[1])]); backend.set_probe("black", [int(mt[2]), int(mt[3])])
		if OS.get_environment("CB_LEADS") == "1": _hook_leads_on_pins()   # the engine refuses an empty hole, so the leads go on part pins it accepts
		if OS.get_environment("CB_POWER") == "1": toggle_power()   # 0.7: the key's own path (its note changes too)
		if OS.get_environment("CB_VIEW") != "": set_view(int(OS.get_environment("CB_VIEW")), true)
		if OS.get_environment("CB_DEMO") != "": _demo(OS.get_environment("CB_DEMO"))
	else: mode = "title"; _title_still(true); changed.emit()
	if OS.get_environment("CB_MAXFPS") != "": Engine.max_fps = int(OS.get_environment("CB_MAXFPS"))   # software-rendered harness runs: cap the CPU
	if OS.get_environment("CB_FRAMETIME") != "":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_aa()
	if quality == "low": _low_tier()
	if OS.get_environment("CB_SCALE3D") != "":   # render the 3D scene at N x the window (frame-time proxy for 2560x1440 on a 1080p screen)
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; get_viewport().scaling_3d_scale = float(OS.get_environment("CB_SCALE3D"))

## ------------------------------------------------------------------------------------------------ quality tiers

const QUALITY_FILE := "user://quality.txt"

## The title's Graphics keys: remember the tier and rebuild the bench with it (the detected tier is the default).
func set_quality_saved(q: String) -> void:
	if OS.get_environment("CB_NOSAVE") == "":
		BmSave.write_text(QUALITY_FILE, q)
	if get_parent() and get_parent().has_method("set_look"): get_parent().call_deferred("set_look", "workbench")

func _pick_quality() -> String:
	var q := OS.get_environment("CB_QUALITY")
	if q in ["high", "medium", "low"]: return q
	var method := RenderingServer.get_current_rendering_method()
	if method == "gl_compatibility": return "low"
	if FileAccess.file_exists(QUALITY_FILE):
		var saved := FileAccess.get_file_as_string(QUALITY_FILE).strip_edges()
		if saved == "high" and not desktop_renderer(): saved = "medium"   # a save carried over from a desktop: the phone has no high tier
		if saved in ["high", "medium", "low"]: return saved
	if not desktop_renderer() or BenchMobile.is_mobile(): return "low"   # a phone or tablet starts on the low tier; Settings offers medium
	var dev := RenderingServer.get_video_adapter_name().to_lower()
	if dev.contains("nvidia") or dev.contains("rtx") or dev.contains("radeon rx"): return "high"
	return "medium"

## True on Forward+ (desktops). The Mobile renderer (Android, iOS: project.godot `rendering_method.mobile`) and Compatibility have no
## SSAO, SSIL or volumetric fog, and the high tier is those three plus the reflection probe: without Forward+ there is no high tier,
## and the environment never asks for an effect the renderer does not have.
static func desktop_renderer() -> bool: return RenderingServer.get_current_rendering_method() == "forward_plus"

## The tiers Settings offers on this renderer.
func quality_tiers() -> Array: return ["high", "medium", "low"] if desktop_renderer() else ["medium", "low"]

## Anti-aliasing per tier: high = 4x MSAA, no TAA (12-06: with TAA, a powered bench blinked every 16 frames, the length of its jitter cycle, the parts bin worst: look2_still_flow); medium = 2x MSAA; low = 2x MSAA on Compatibility, FXAA elsewhere.
func _aa() -> void:
	var vp := get_viewport()
	match quality:
		"high": vp.msaa_3d = Viewport.MSAA_4X; vp.use_taa = false; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		"medium": vp.msaa_3d = Viewport.MSAA_2X; vp.use_taa = false; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_:
			# FXAA does not exist in the Compatibility renderer the low tier runs on (0.4.1: it warned and did nothing, so the low tier
			# had no AA at all); there it gets 2x MSAA, which Compatibility supports
			if RenderingServer.get_current_rendering_method() == "gl_compatibility": vp.msaa_3d = Viewport.MSAA_2X; vp.use_taa = false
			else: vp.msaa_3d = Viewport.MSAA_DISABLED; vp.use_taa = false; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	if BenchMobile.is_mobile() and vp.msaa_3d > Viewport.MSAA_2X: vp.msaa_3d = Viewport.MSAA_2X   # a phone's GPU: 2x at most (the kit's rule for the launcher profile)
	if OS.get_environment("CB_AA") == "none": vp.msaa_3d = Viewport.MSAA_DISABLED; vp.use_taa = false   # measurement hook

## Low tier (integrated GPUs, Deck class, the Compatibility renderer): one soft lamp shadow at a small atlas, no moon shadow,
## no depth of field, 3D drawn at 75 % and scaled up. The emissive screens, LEDs, glow and the warm/cool colour plan stay.
func _low_tier() -> void:
	var vp := get_viewport()
	vp.positional_shadow_atlas_size = 1024; vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 0.75
	for n in find_children("*", "DirectionalLight3D", true, false): (n as DirectionalLight3D).shadow_enabled = false
	if lamp: lamp.light_size = 0.0; lamp.shadow_blur = 1.0
	if lamp_core: lamp_core.shadow_enabled = false; lamp_core.light_size = 0.0
	env.glow_intensity = 0.4; env.adjustment_enabled = false

## ------------------------------------------------------------------------------------------------ environment and light

func _env() -> void:
	var we := WorldEnvironment.new(); env = Environment.new()
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pano = pm
	pm.panorama = load("res://look2/assets/hdri/artist_workshop_1k.hdr"); pm.energy_multiplier = 0.35
	sky.sky_material = pm; env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.22
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.0
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.1; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 0.95
	var fwd := desktop_renderer()
	if quality != "low" and fwd:
		env.ssao_enabled = true; env.ssao_radius = 0.12; env.ssao_intensity = 1.6; env.ssao_power = 1.4; env.ssao_detail = 0.8
	if quality == "high" and fwd:
		env.ssil_enabled = true; env.ssil_radius = 0.4; env.ssil_intensity = 0.8
		# 12-10 flicker (owner: "a lot of flickering in many places"; docs/look2/FLICKER.md): screen-space reflections shimmered on the
		# rough mat, desk and board whenever the camera moved (blinks per 1000 pixel-frames on a slow orbit 0.132 -> 0.056 without them;
		# more steps, roughness quality, depth tolerance did not cure it). The reflections come from one box-projected probe over the
		# bench instead, rendered once: the same look (mean 0.98 grey levels apart), nothing to shimmer.
		env.ssr_enabled = false
		var rp := ReflectionProbe.new(); rp.name = "BenchReflections"; rp.size = Vector3(2.0, 1.4, 1.6); rp.position = Vector3(0, 0.35, 0.05)
		rp.box_projection = true; rp.update_mode = ReflectionProbe.UPDATE_ONCE; rp.enable_shadows = true; rp.mesh_lod_threshold = 0.0
		add_child(rp); reflections = rp
		env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.012; env.volumetric_fog_albedo = Color(0.9, 0.85, 0.8); env.volumetric_fog_length = 6.0
		env.volumetric_fog_ambient_inject = 0.0
		# 12-10 flicker: the fog's temporal reprojection is meant to be resolved by TAA; without TAA (off since 12-06) its jitter showed as
		# grain on a still camera (still-frame second difference 0.040 -> 0.012). Each frame's fog is now computed on its own.
		env.volumetric_fog_temporal_reprojection_enabled = false
	we.environment = env; add_child(we)

var reflections: ReflectionProbe   ## the high tier's bench reflections (rendered once; again after the case opens or closes)

## The probe renders once, so it kept the bench as it was when it rendered: opened, the case's inside and the meter stayed lit as if
## the lid were on (art director 12-10; up to 65 grey levels). After the case or the gadget changes state and its lid or door has
## settled (their tweens run 0.8-0.9 s), the probe is moved by a tenth of a millimetre, which is how a render-once probe is told to
## render again (at its own quality; switching it to render-every-frame for a few frames lit the bench 3 levels brighter for 0.45 s).
var reflections_renders := 0   ## how many times refresh_reflections() asked the probe to render again (look2_flicker_flow)
func refresh_reflections(after := 1.2) -> void:
	if reflections == null: return
	await get_tree().create_timer(after).timeout
	if not is_instance_valid(reflections): return
	reflections.position.y += 0.0001 if reflections_renders % 2 == 0 else -0.0001
	reflections_renders += 1

## The room round the bench (look2/rooms.gd). The workshop is the first one and is built here; the bench on it is the same everywhere.
var room_root: Node3D          ## everything that changes with the room
var room_id := ""
var room_pick := ""            ## the Settings choice: "" is a room for each chapter
var mat_top: StandardMaterial3D
var pano: PanoramaSkyMaterial

func _room() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://look2.cfg") == OK: room_pick = str(cf.get_value("look", "room", ""))
	if OS.get_environment("CB_ROOM") != "": room_pick = OS.get_environment("CB_ROOM")
	_esd_mat()
	_lamp()
	_drawers()
	_props()
	set_room(room_pick if room_pick != "" else "workshop")

## Settings: a room for every job, or "" for each chapter's own.
func pick_room(id: String) -> void:
	room_pick = id
	if OS.get_environment("CB_NOSAVE") == "":
		var cf := ConfigFile.new(); cf.load("user://look2.cfg"); cf.set_value("look", "room", id); BmSave.write_text("user://look2.cfg", cf.encode_to_text())
	set_room(id if id != "" else "workshop")
	changed.emit()

## The room of the job on the bench (or the one picked).
func _room_for_job() -> void: set_room(room_pick if room_pick != "" else (BenchRoom.for_ticket(ticket_id) if mode == "job" else (str(Testbed.device(testbed_device).get("room", "workshop")) if testbed_device != "" else "workshop")))

func set_room(id: String) -> void:
	var r := BenchRoom.info(id); id = str(r.id)
	if id == room_id: return
	room_id = id
	if room_root != null: room_root.queue_free()
	if id == "workshop": room_root = Node3D.new(); add_child(room_root); _workshop()
	else:
		var br := BenchRoom.new(); room_root = br; add_child(br); br.build(id, quality, desktop_renderer())
	room_root.name = "Room"
	for l: SpotLight3D in [lamp, lamp_core]: l.light_energy = (1.0 if l == lamp else 4.5) * float(r.lamp_k); l.light_color = (r.lamp as Color) if l == lamp else (r.lamp as Color).lerp(Color.WHITE, 0.4 if id != "workshop" else 0.0)
	if id == "workshop": lamp_core.light_color = Color(1.0, 0.86, 0.68)
	pano.energy_multiplier = float(r.sky); env.ambient_light_energy = float(r.amb); env.tonemap_exposure = float(r.expo); mat_top.albedo_color = r.mat
	if quality == "high" and desktop_renderer(): env.volumetric_fog_enabled = float(r.fog) > 0.0; env.volumetric_fog_density = maxf(float(r.fog), 0.001)
	refresh_reflections(0.1)

func _workshop() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = load("res://look2/assets/tex/wood_table_001_diff_2k.jpg")
	wood.normal_enabled = true; wood.normal_texture = load("res://look2/assets/tex/wood_table_001_nor_gl_2k.jpg")
	wood.orm_texture = null
	wood.roughness_texture = load("res://look2/assets/tex/wood_table_001_arm_2k.jpg"); wood.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	wood.ao_enabled = true; wood.ao_texture = load("res://look2/assets/tex/wood_table_001_arm_2k.jpg"); wood.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	wood.uv1_scale = Vector3(0.7, 0.7, 0.7); wood.uv1_triplanar = true; wood.uv1_world_triplanar = true
	wood.albedo_color = Color(0.95, 0.9, 0.85); wood.normal_scale = 1.4
	# desk
	MeshKit.add(room_root, MeshKit.rounded_box(Vector3(1.9, 0.045, 0.85), 0.006, 2), wood, Vector3(0, -0.0225, -0.05))
	for sx in [-0.9, 0.9]:
		for sz in [-0.42, 0.32]:
			MeshKit.add(room_root, MeshKit.rounded_box(Vector3(0.06, 0.73, 0.06), 0.004), MeshKit.m("anodised"), Vector3(sx, -0.41, sz))
	# room: walls, floor, ceiling (the camera never sees a void)
	var plaster := StandardMaterial3D.new()
	plaster.albedo_texture = load("res://look2/assets/tex/painted_plaster_wall_diff_1k.jpg"); plaster.albedo_color = Color(0.62, 0.60, 0.56)
	plaster.normal_enabled = true; plaster.normal_texture = load("res://look2/assets/tex/painted_plaster_wall_nor_gl_1k.jpg")
	plaster.roughness = 0.9; plaster.uv1_triplanar = true; plaster.uv1_world_triplanar = true; plaster.uv1_scale = Vector3(0.6, 0.6, 0.6)
	var floor_m := MeshKit.mat(Color(0.10, 0.09, 0.085), 0.8, 0.0, {"normal": 0.4, "triplanar": true, "uv_scale": 4.0})
	MeshKit.add(room_root, MeshKit.rounded_box(Vector3(5, 0.02, 5), 0.002), floor_m, Vector3(0, -0.79, 0.5))
	MeshKit.add(room_root, MeshKit.rounded_box(Vector3(5, 3, 0.05), 0.002), plaster, Vector3(0, 0.7, -0.52))
	MeshKit.add(room_root, MeshKit.rounded_box(Vector3(0.05, 3, 5), 0.002), plaster, Vector3(-2.2, 0.7, 0.5))
	MeshKit.add(room_root, MeshKit.rounded_box(Vector3(0.05, 3, 5), 0.002), plaster, Vector3(2.2, 0.7, 0.5))
	MeshKit.add(room_root, MeshKit.rounded_box(Vector3(5, 3, 0.05), 0.002), plaster, Vector3(0, 0.7, 2.6))
	MeshKit.add(room_root, MeshKit.rounded_box(Vector3(5, 0.05, 5), 0.002), plaster, Vector3(0, 2.2, 0.5))
	# window at the back right: night sky, moonlight rim
	var win := MeshKit.add(room_root, QuadMesh.new(), _night_sky_mat(), Vector3(1.15, 0.62, -0.494))
	(win.mesh as QuadMesh).size = Vector2(0.9, 0.7)
	for f in [[Vector3(1.15, 0.97, -0.49), Vector3(0.96, 0.035, 0.04)], [Vector3(1.15, 0.27, -0.49), Vector3(0.96, 0.035, 0.06)], [Vector3(0.68, 0.62, -0.49), Vector3(0.035, 0.74, 0.04)], [Vector3(1.62, 0.62, -0.49), Vector3(0.035, 0.74, 0.04)], [Vector3(1.15, 0.62, -0.49), Vector3(0.02, 0.7, 0.03)]]:
		MeshKit.add(room_root, MeshKit.rounded_box(f[1], 0.004), MeshKit.mat(Color(0.16, 0.15, 0.14), 0.7), f[0])
	var moon := DirectionalLight3D.new(); moon.light_color = Color(0.55, 0.65, 0.9); moon.light_energy = 0.12; moon.rotation_degrees = Vector3(-30, 140, 0); moon.shadow_enabled = quality != "low"
	room_root.add_child(moon)
	_pegboard()
	_shelf()

func _night_sky_mat() -> StandardMaterial3D:
	var g := Gradient.new(); g.set_color(0, Color(0.02, 0.03, 0.07)); g.set_color(1, Color(0.10, 0.12, 0.22))
	var t := GradientTexture2D.new(); t.gradient = g; t.fill_from = Vector2(0, 0); t.fill_to = Vector2(0, 1)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = t
	m.emission_enabled = true; m.emission_texture = t; m.emission_energy_multiplier = 1.0
	return m

func _esd_mat() -> void:
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	var base := Color(0.13, 0.18, 0.22)
	img.fill(base)
	var n := FastNoiseLite.new(); n.frequency = 0.08
	for y in 512:
		for x in 512:
			var c := base * (0.975 + 0.025 * n.get_noise_2d(x, y))
			if x % 64 == 0 or y % 64 == 0: c = c.lightened(0.035)
			var sc := n.get_noise_2d(x * 0.25 + 900.0, y * 3.0)
			if sc > 0.5: c = c.lightened((sc - 0.5) * 0.35)   # scuffs and wipe marks
			var edge := minf(minf(x, 511 - x), minf(y, 511 - y)) / 40.0
			if edge < 1.0: c = c.darkened((1.0 - edge) * 0.25)   # worn, darker edges
			for b in [[140, 300, 5.0], [380, 120, 4.0], [260, 420, 3.0]]:   # old solder burn spots
				var d := Vector2(x, y).distance_to(Vector2(b[0], b[1]))
				if d < float(b[2]): c = c.lerp(Color(0.05, 0.04, 0.035), 0.7 * (1.0 - d / float(b[2])))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()   # minified without mips the mat print sparkles
	var tex := ImageTexture.create_from_image(img)
	var m := MeshKit.mat(Color.WHITE, 0.78, 0.0, {"normal": 0.25})
	m.albedo_texture = tex; m.uv1_scale = Vector3(1, 1, 1); mat_top = m
	var mat_mesh := MeshKit.rounded_box(Vector3(0.66, 0.003, 0.46), 0.0012, 2)
	MeshKit.add(self, mat_mesh, m, Vector3(0, 0.0015, 0.07))
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3(3.2, 3.2, 3.2)
	MeshKit.label(self, "ESD SAFE WORK SURFACE   10⁶-10⁹ Ω", 0.00012, Vector3(-0.12, 0.0032, 0.29), Color(0.55, 0.62, 0.68, 0.7))
	for i in 31:   # printed ruler along the front edge, 1 cm ticks
		var t := BoxMesh.new(); t.size = Vector3(0.0006, 0.0002, 0.006 if i % 5 == 0 else 0.003)
		MeshKit.add(self, t, MeshKit.mat(Color(0.55, 0.62, 0.68), 0.7), Vector3(0.0 + i * 0.01, 0.0031, 0.296))
	# grounding snap and coiled cord
	var snap := CylinderMesh.new(); snap.top_radius = 0.006; snap.bottom_radius = 0.006; snap.height = 0.004
	MeshKit.add(self, snap, MeshKit.m("steel"), Vector3(0.31, 0.004, -0.14))
	var pts := PackedVector3Array()
	for i in 60:
		var t := float(i) / 59.0
		pts.append(Vector3(0.31 + t * 0.25, 0.006 + 0.004 * sin(t * 50.0), -0.14 - t * 0.2 + 0.004 * cos(t * 50.0)))
	MeshKit.add(self, MeshKit.tube(pts, 0.0018, 6), MeshKit.mat(Color(0.05, 0.08, 0.12), 0.5))

var lamp_core: SpotLight3D
func _lamp() -> void:
	var base_p := Vector3(-0.62, 0, -0.28)
	var dark := MeshKit.m("anodised")
	var b := CylinderMesh.new(); b.top_radius = 0.07; b.bottom_radius = 0.075; b.height = 0.025; b.radial_segments = 40
	MeshKit.add(self, b, dark, base_p + Vector3(0, 0.0125, 0))
	var j1 := base_p + Vector3(0, 0.03, 0); var j2 := base_p + Vector3(0.08, 0.42, 0.06); var j3 := Vector3(-0.22, 0.48, 0.0)
	for seg in [[j1, j2], [j2, j3]]:
		var off := Vector3(0, 0, 0.012)
		for o in [off, -off]:
			MeshKit.add(self, MeshKit.tube(PackedVector3Array([seg[0] + o, seg[1] + o]), 0.0045, 10), MeshKit.m("brushed_alu"))
	for j in [j1, j2]:
		var hub := CylinderMesh.new(); hub.top_radius = 0.014; hub.bottom_radius = 0.014; hub.height = 0.036
		MeshKit.add(self, hub, dark, j, Vector3(PI / 2, 0, 0))
	var shade := CylinderMesh.new(); shade.top_radius = 0.025; shade.bottom_radius = 0.075; shade.height = 0.11; shade.radial_segments = 40
	var shade_node := Node3D.new(); shade_node.position = j3; add_child(shade_node)
	shade_node.look_at_from_position(j3, Vector3(-0.02, 0, 0.08))
	var sm := MeshKit.mat(Color(0.12, 0.13, 0.12), 0.45, 0.6); sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	MeshKit.add(shade_node, shade, sm, Vector3(0, 0, -0.04), Vector3(-PI / 2, 0, 0))
	var bulb := SphereMesh.new(); bulb.radius = 0.022; bulb.height = 0.044
	MeshKit.add(shade_node, bulb, MeshKit.mat(Color(1, 0.9, 0.75), 0.3, 0.0, {"emission": Color(1.0, 0.82, 0.6), "emission_energy": 8.0}), Vector3(0, 0, -0.06))
	lamp = SpotLight3D.new(); lamp.light_color = Color(1.0, 0.76, 0.50); lamp.light_energy = 1.0; lamp.spot_range = 1.6; lamp.spot_angle = 30.0; lamp.spot_angle_attenuation = 1.2
	lamp.shadow_enabled = true; lamp.light_size = 0.04 if quality == "high" else 0.0; lamp.shadow_blur = 1.5; lamp.light_volumetric_fog_energy = 0.6
	shade_node.add_child(lamp); lamp.position = Vector3(0, 0, -0.07)
	# 12-06 round 2 (Sigrid): the lamp's hot core lands on the case, so the work is the brightest thing in the frame and the bin,
	# the mat and the instruments fall off around it (squint test: case first, instruments second)
	lamp_core = SpotLight3D.new(); lamp_core.light_color = Color(1.0, 0.86, 0.68); lamp_core.light_energy = 4.5; lamp_core.spot_range = 1.6
	lamp_core.spot_angle = 15.0; lamp_core.spot_angle_attenuation = 1.6; lamp_core.shadow_enabled = quality != "low"; lamp_core.light_size = lamp.light_size
	lamp_core.light_specular = 0.4; shade_node.add_child(lamp_core); lamp_core.position = Vector3(0, 0, -0.07)
	# a soft overall fill from the lamp bouncing off the wall
	var fill := OmniLight3D.new(); fill.light_color = Color(1.0, 0.85, 0.7); fill.light_energy = 0.15; fill.omni_range = 2.0; fill.position = Vector3(-0.3, 0.9, -0.3); add_child(fill)
	# bounce: the lamp pool on the oak and mat throws warm light back up under the instruments
	var bounce := OmniLight3D.new(); bounce.light_color = Color(1.0, 0.70, 0.45); bounce.light_energy = 0.55; bounce.omni_range = 0.55; bounce.omni_attenuation = 1.6
	bounce.position = Vector3(-0.08, 0.035, 0.0); bounce.shadow_enabled = false; bounce.light_specular = 0.0; add_child(bounce)

func _drawers() -> void:
	var cab := Node3D.new(); cab.position = Vector3(0.66, 0, -0.33); cab.rotation_degrees.y = -12; add_child(cab)
	var body_m := MeshKit.mat(Color(0.15, 0.16, 0.17), 0.5, 0.7)
	MeshKit.add(cab, MeshKit.rounded_box(Vector3(0.36, 0.30, 0.16), 0.004), body_m, Vector3(0, 0.15, 0))
	var labels := ["10R-91R", "100R-910R", "1K-9K1", "10K-91K", "100K-1M", "CER", "ELEC", "FILM", "1N4007", "1N4148", "ZENER", "LED", "NPN", "PNP", "MOSFET", "TO-220", "OPAMP", "555", "REG", "MISC"]
	var front := MeshKit.mat(Color(0.75, 0.80, 0.85), 0.25, 0.0, {"alpha": 0.55, "clearcoat": 0.8})
	for r in 5:
		for c in 4:
			var i := r * 4 + c
			var p := Vector3(-0.135 + c * 0.09, 0.27 - r * 0.056, 0.081)
			MeshKit.add(cab, MeshKit.rounded_box(Vector3(0.082, 0.048, 0.006), 0.002), front, p)
			MeshKit.add(cab, MeshKit.rounded_box(Vector3(0.03, 0.007, 0.008), 0.002), MeshKit.m("black_plastic"), p + Vector3(0, -0.012, 0.006))
			var card := MeshKit.rounded_box(Vector3(0.05, 0.014, 0.001), 0.0005)
			MeshKit.add(cab, card, MeshKit.mat(Color(0.92, 0.91, 0.86), 0.7), p + Vector3(0, 0.009, 0.0035))
			MeshKit.label(cab, labels[i], 0.00011, p + Vector3(0, 0.009, 0.0042), Color(0.1, 0.1, 0.1), true, Vector3.ZERO)
			# parts visible through the translucent front
			var bits := MeshKit.rounded_box(Vector3(0.06, 0.012, 0.03), 0.004)
			MeshKit.add(cab, bits, MeshKit.mat(Color.from_hsv(fmod(i * 0.137, 1.0), 0.35, 0.45), 0.6), p + Vector3(0, -0.016, -0.03))

func _props() -> void:
	# soldering station: base with a red temperature display, iron in its holder, brass sponge
	var st := Node3D.new(); st.position = Vector3(0.56, 0, -0.03); st.rotation_degrees.y = -30; add_child(st)
	MeshKit.add(st, MeshKit.rounded_box(Vector3(0.13, 0.085, 0.15), 0.008), MeshKit.m("anodised"), Vector3(0, 0.0425, 0))
	MeshKit.add(st, MeshKit.rounded_box(Vector3(0.06, 0.022, 0.002), 0.002), MeshKit.m("screen_glass"), Vector3(0, 0.058, 0.0755))
	MeshKit.label(st, "330°", 0.00028, Vector3(0, 0.058, 0.0772), Color(1.0, 0.25, 0.12), true, Vector3.ZERO).modulate = Color(3.0, 0.6, 0.3)
	var holder := MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3(0.11, 0.0, -0.02), Vector3(0.11, 0.06, 0.03)]), 0.012, 16), MeshKit.m("steel"))
	holder.name = "holder"
	MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3(0.11, 0.04, 0.0), Vector3(0.11, 0.13, 0.08)]), 0.009, 14), MeshKit.m("black_plastic"))
	MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3(0.11, 0.13, 0.08), Vector3(0.11, 0.16, 0.105)]), 0.002, 8), MeshKit.m("steel"))
	var cable := PackedVector3Array([Vector3(0.11, 0.0, -0.025), Vector3(0.05, 0.004, -0.08), Vector3(0.0, 0.02, -0.075)])
	MeshKit.add(st, MeshKit.tube(MeshKit.round_corners(cable, 0.03), 0.003, 8), MeshKit.m("rubber"))
	var sponge := CylinderMesh.new(); sponge.top_radius = 0.025; sponge.bottom_radius = 0.025; sponge.height = 0.02
	MeshKit.add(st, sponge, MeshKit.mat(Color(0.75, 0.6, 0.3), 0.4, 1.0, {"normal": 1.0}), Vector3(0.11, 0.01, -0.08))
	# solder spool
	var spool := Node3D.new(); spool.position = Vector3(0.47, 0, -0.17); add_child(spool)
	for yy in [0.002, 0.042]:
		var fl := CylinderMesh.new(); fl.top_radius = 0.03; fl.bottom_radius = 0.03; fl.height = 0.004
		MeshKit.add(spool, fl, MeshKit.mat(Color(0.75, 0.2, 0.12), 0.5), Vector3(0, yy, 0))
	var core := CylinderMesh.new(); core.top_radius = 0.022; core.bottom_radius = 0.022; core.height = 0.036
	MeshKit.add(spool, core, MeshKit.m("solder"), Vector3(0, 0.022, 0))
	# mug: thrown in one piece, a foot, a wall, a rounded lip, and the hollow inside
	var mug := Node3D.new(); mug.position = Vector3(-0.42, 0, 0.30); add_child(mug)
	var prof := PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.030, 0.004), Vector2(0.032, 0.0), Vector2(0.036, 0.0), Vector2(0.0395, 0.004), Vector2(0.041, 0.012), Vector2(0.041, 0.0965), Vector2(0.0403, 0.0990), Vector2(0.0388, 0.1), Vector2(0.0373, 0.0990), Vector2(0.0366, 0.0965), Vector2(0.0364, 0.014), Vector2(0.032, 0.008), Vector2(0.0, 0.007)])
	MeshKit.add(mug, MeshKit.lathe(prof, 48), MeshKit.mat(Color(0.18, 0.2, 0.22), 0.35, 0.0, {"clearcoat": 0.6}))
	var tea := CylinderMesh.new(); tea.top_radius = 0.0368; tea.bottom_radius = 0.0368; tea.height = 0.002
	MeshKit.add(mug, tea, MeshKit.mat(Color(0.18, 0.09, 0.04), 0.1), Vector3(0, 0.080, 0))
	var handle := PackedVector3Array()
	for i in 13:
		var a := -PI / 2 + PI * float(i) / 12.0
		handle.append(Vector3(0.042 + 0.022 * cos(a), 0.05 + 0.028 * sin(a), 0))
	MeshKit.add(mug, MeshKit.tube(handle, 0.006, 10), MeshKit.mat(Color(0.18, 0.2, 0.22), 0.35, 0.0, {"clearcoat": 0.6}))
	# tweezers
	for s in [-1, 1]:
		MeshKit.add(self, MeshKit.tube(PackedVector3Array([Vector3(0.18, 0.004, 0.27), Vector3(0.30, 0.004 + 0.0, 0.27 + s * 0.006)]), 0.0016, 6), MeshKit.m("steel"))

func _shelf() -> void:
	var sh := Node3D.new(); sh.position = Vector3(0.62, 0.40, -0.43); room_root.add_child(sh)
	MeshKit.add(sh, MeshKit.rounded_box(Vector3(0.6, 0.018, 0.16), 0.003), MeshKit.mat(Color(0.30, 0.22, 0.15), 0.6, 0.0, {"normal": 0.4}))
	var items := [["RADIO", Vector3(0.16, 0.10, 0.08), Color(0.42, 0.30, 0.20)], ["SYNTH", Vector3(0.18, 0.05, 0.10), Color(0.15, 0.16, 0.18)], ["CHARGER", Vector3(0.06, 0.07, 0.05), Color(0.85, 0.85, 0.83)], ["LED STRIP", Vector3(0.09, 0.04, 0.09), Color(0.20, 0.22, 0.25)]]
	var x := -0.26
	for it in items:
		var sz: Vector3 = it[1]
		x += sz.x * 0.5
		MeshKit.add(sh, MeshKit.rounded_box(sz, 0.006), MeshKit.mat(it[2], 0.5), Vector3(x, 0.009 + sz.y * 0.5, 0))
		var tag := MeshKit.rounded_box(Vector3(0.05, 0.022, 0.001), 0.001)
		MeshKit.add(sh, tag, MeshKit.mat(Color(0.93, 0.90, 0.80), 0.8), Vector3(x, 0.03, sz.z * 0.5 + 0.002))
		MeshKit.label(sh, it[0], 0.00009, Vector3(x, 0.03, sz.z * 0.5 + 0.0028), Color(0.1, 0.1, 0.1), true, Vector3.ZERO)
		x += sz.x * 0.5 + 0.03

func _pegboard() -> void:
	var pb := Node3D.new(); pb.position = Vector3(-0.3, 0.46, -0.49); room_root.add_child(pb)
	var pbm := MeshKit.mat(Color(0.22, 0.2, 0.17), 0.8, 0.0, {"normal": 0.3})
	MeshKit.add(pb, MeshKit.rounded_box(Vector3(1.2, 0.6, 0.012), 0.002), pbm)
	var holes := MultiMesh.new(); holes.transform_format = MultiMesh.TRANSFORM_3D
	var hm := CylinderMesh.new(); hm.top_radius = 0.0035; hm.bottom_radius = 0.0035; hm.height = 0.002; hm.radial_segments = 8
	holes.mesh = hm; holes.instance_count = 47 * 23
	var i := 0
	for yy in 23:
		for xx in 47:
			holes.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.575 + xx * 0.025, -0.275 + yy * 0.025, 0.0062))); i += 1
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = holes; mmi.material_override = MeshKit.mat(Color(0.02, 0.02, 0.02), 0.9); pb.add_child(mmi)
	# hanging wire spools and cutters
	var cols := [Color(0.62, 0.07, 0.05), Color(0.05, 0.05, 0.05), Color(0.85, 0.66, 0.08), Color(0.08, 0.22, 0.55), Color(0.08, 0.42, 0.18)]
	for k in cols.size():
		var sp := CylinderMesh.new(); sp.top_radius = 0.035; sp.bottom_radius = 0.035; sp.height = 0.03; sp.radial_segments = 28
		MeshKit.add(pb, sp, MeshKit.mat(cols[k], 0.45, 0.0, {"normal": 0.6}), Vector3(-0.5 + k * 0.085, 0.18, 0.03), Vector3(PI / 2, 0, 0))
		var hub := CylinderMesh.new(); hub.top_radius = 0.012; hub.bottom_radius = 0.012; hub.height = 0.034
		MeshKit.add(pb, hub, MeshKit.m("black_plastic"), Vector3(-0.5 + k * 0.085, 0.18, 0.03), Vector3(PI / 2, 0, 0))
	for k in 3:
		var x := 0.12 + k * 0.12
		for s in [-1, 1]:
			MeshKit.add(pb, MeshKit.tube(PackedVector3Array([Vector3(x, 0.15, 0.02), Vector3(x + s * 0.012, 0.03, 0.02), Vector3(x + s * 0.02, -0.06, 0.02)]), 0.006, 8), MeshKit.mat(Color(0.7, 0.15, 0.1) if k != 1 else Color(0.1, 0.25, 0.6), 0.5))
		MeshKit.add(pb, MeshKit.tube(PackedVector3Array([Vector3(x, 0.15, 0.02), Vector3(x, 0.22, 0.02)]), 0.004, 8), MeshKit.m("steel"))

## ------------------------------------------------------------------------------------------------ instruments (Kofi's classes, looked up by name so the bench runs without them)

func _new_class(cname: String) -> Node3D:
	for c in ProjectSettings.get_global_class_list():
		if str(c["class"]) == cname:
			var s = load(str(c["path"]))
			if s != null: return s.new()
	return null

## 0.7 (audit A5): the meter stands right of the case, under the supply's terminals and clear of the case lid at 0.65 of its size: at full size it covered the
## red post and the OUTPUT and TEST keys, or the lid, wherever the board-first camera left room (look2_bench_frame_flow scans it).
const DMM_SCALE := 0.55
## 12-07 art read (R-4..R-7): the meter stands 6 cm nearer the camera and 4 cm left of the repair view's place: its jacks are then in front of the
## parts bin's front wall, so no lead has to cross the bin's tags (look2_bench_frame_flow). Further right cut its display off; further back it overlapped the posts.
const DMM_GADGET := Vector3(-0.06, 0.0, 0.14)
const DMM_GADGET_SCALE := 0.42   ## and a little smaller there, so its display stays in frame this near the camera
const DMM_AT := Vector3(0.13, 0, 0.087)   ## 12-06 round 2: in by the case, wholly in frame; a repair's set view moves it 2 cm in (_layout_for_ticket)
func _instruments() -> void:
	scope = _new_class("Scope3D"); psu = _new_class("Psu3D"); dmm = _new_class("Dmm3D"); mcu = _new_class("Mcu3D"); fan = _new_class("Fan3D")
	# 12-06 round 2: the supply further right and back (its posts above the meter), the meter in by the case, wholly in frame at 16:9 and 16:10
	var spots := [[scope, Vector3(-0.31, 0, -0.25), 14.0], [psu, Vector3(0.297, 0, -0.312), -32.0], [dmm, DMM_AT, -24.0], [mcu, Vector3(-0.19, 0.003, 0.13), 90.0], [fan, Vector3(0.11, 0.003, -0.11), -18.0]]
	for s in spots:
		if s[0] == null: continue
		var n: Node3D = s[0]; add_child(n); n.position = s[1]; n.rotation_degrees.y = s[2]
		if n == dmm: n.scale = Vector3.ONE * DMM_SCALE
		if n != fan and n != dmm: n.set_meta(CableRoute.META_GROUP, true)   # 0.7: an instrument's case and what is mounted on it are one solid for the leads (the meter, tilted on its stand, keeps a box per part)

func _call(n: Object, m: String, args := []) -> Variant:
	if n != null and n.has_method(m): return n.callv(m, args)
	return null

## ------------------------------------------------------------------------------------------------ camera

func _camera() -> void:
	cam = Camera3D.new(); cam.fov = 38.0; cam.near = 0.01; cam.far = 20.0; add_child(cam)
	cam_attr = CameraAttributesPractical.new()
	# depth of field is a desktop effect: the Mobile renderer has it, but at a phone's fill rate it costs more than the whole bench
	var dof := desktop_renderer() and not BenchMobile.is_mobile()
	cam_attr.dof_blur_far_enabled = quality != "low" and dof; cam_attr.dof_blur_near_enabled = quality == "high" and dof; cam_attr.dof_blur_amount = 0.06
	cam.attributes = cam_attr

func board_centre() -> Vector3:
	if board == null: return Vector3(0, 0.02, 0.07)
	return board.to_global(Vector3((board.w - 1) * P * 0.5, 0, (board.h - 1) * P * 0.5))

## World bounds of what is in use on the board (parts, wires, connectors), so the wiring view frames the circuit, not the empty pads.
func _used_bounds() -> AABB:
	if board == null: return AABB(Vector3(-0.07, 0.02, 0.02), Vector3(0.14, 0.01, 0.1))
	var pts: Array = []
	for c in board.connectors: pts.append(c.pad)
	for p in backend.parts: for q in p.pins: pts.append(q)
	for w in backend.wires: for q in w.path: pts.append(q)
	if pts.is_empty(): return AABB(board_centre(), Vector3.ZERO).grow(0.05)
	var bb := AABB(board.pad_world(int(pts[0][0]), int(pts[0][1])), Vector3.ZERO)
	for q in pts: bb = bb.expand(board.pad_world(int(q[0]), int(q[1])))
	return bb.grow(0.012)

const V1_TGT := Vector3(0.02, 0.03, -0.06)
const V1_YAW := 4.0
const V1_PITCH := -30.0
const V1_DIST := 0.62
func set_view(v: int, snap := false) -> void:
	view = v
	match v:
		1:   # 0.4.1 (Sigrid): device, scope, supply and meter all in frame at 16:9 and 16:10; tests/look2_frame_flow.gd holds it
			var asp1 := get_viewport().get_visible_rect().size.aspect()
			g_tgt = board_centre() + Vector3(V1_TGT.x, V1_TGT.y, V1_TGT.z); g_yaw = deg_to_rad(V1_YAW); g_pitch = deg_to_rad(V1_PITCH); g_dist = V1_DIST * (1.78 / clampf(asp1, 1.3, 2.4))
		5 when BenchMobile.touch_ui() and board != null:
			var tp := top_pose()
			g_tgt = tp[0]; g_yaw = tp[1]; g_pitch = tp[2]; g_dist = tp[3]
		5:
			var bb := _used_bounds()
			# the board sits above the tray: aim below its centre and pull back on narrow (16:10) windows
			var asp := get_viewport().get_visible_rect().size.aspect()
			g_tgt = bb.get_center() + Vector3(-0.022, 0.0, 0.032); g_yaw = 0.0; g_pitch = deg_to_rad(-62.0); g_dist = clampf(bb.size.length() * 2.6 * (1.78 / maxf(asp, 1.2)), 0.22, 0.42)
		2:
			if mode == "title" or board == null: g_tgt = Vector3(0.02, 0.04, -0.03); g_yaw = deg_to_rad(16.0); g_pitch = deg_to_rad(-26.0); g_dist = 0.92   # the title's backdrop
			else:
				# 0.6 work view (Sigrid: the case was a quarter of the frame and the meter the biggest thing on screen): the open case
				# about 45 % of the width, set right of the paper ticket. Visible width = 2 tan(19 deg) x aspect x distance.
				var wp := work_view_pose(get_viewport().get_visible_rect().size.aspect())
				g_tgt = wp[0]; g_yaw = wp[1]; g_pitch = wp[2]; g_dist = wp[3]
		3: g_tgt = (scope.global_position + Vector3(-0.06, 0.075, 0)) if scope else Vector3(-0.3, 0.08, -0.25); g_yaw = deg_to_rad(14.0); g_pitch = deg_to_rad(-10.0); g_dist = 0.48
		4: g_tgt = (fan.global_position + Vector3(0, 0.07, 0)) if fan else Vector3(0.03, 0.07, -0.24); g_yaw = deg_to_rad(-20.0); g_pitch = deg_to_rad(-14.0); g_dist = 0.42
	if snap: tgt = g_tgt; yaw = g_yaw; pitch = g_pitch; dist = g_dist
	_view_pose = [g_tgt, g_yaw, g_pitch, g_dist]
	if ui: ui.call_deferred("_rebuild")

## The working view of a touch screen (view 5 there, and where an opened case goes): the board from straight above, north up, as
## large as the room the interface leaves (right of the ticket, above the rail, inside the safe area). A finger then moves it
## flat: one finger slides it, two zoom about the point between them (look2/touch_layer.gd). [target, yaw, pitch, distance]
const TOP_PITCH := -86.0
const TOUCH_DIST_MIN := 0.07   ## a finger may come this close (a hole is then about 45 dp on a phone); the wheel stops at 0.12
const TOUCH_DIST_MAX := 1.6
func top_pose() -> Array:
	var vs := get_viewport().get_visible_rect().size
	var sx := (board.w + 2) * P; var sz := (board.h + 3) * P   # the board and the connectors' tags round it
	var free: Rect2 = ui.free_rect(sx / sz) if ui != null and ui.has_method("free_rect") else Rect2(Vector2.ZERO, vs)
	var t := tan(deg_to_rad(cam.fov * 0.5))
	var d := clampf(maxf(sz / (2.0 * t * free.size.y / vs.y), sx / (2.0 * t * vs.aspect() * free.size.x / vs.x)), TOUCH_DIST_MIN, TOUCH_DIST_MAX)
	var k := 2.0 * t * d / vs.y   # metres under one canvas pixel
	var off := free.get_center() - vs * 0.5
	return [board_centre() - Vector3(off.x * k, 0.0, off.y * k), 0.0, deg_to_rad(TOP_PITCH), d]

## True while the camera stands where the top view put it (the touch bar's Top view key shows when it does not).
func in_top_view() -> bool: return view == 5 and not _cam_moved()

## View 2's camera goal for a window aspect: [target, yaw, pitch, distance] (look2_frame_flow measures the case with it).
## 0.7 (audit A5, game lead: the board comes first): the distance is solved per job so the open case is CASE_SHARE of the width; the aim is
## solved so the case sits at CASE_X of the width with its front edge and the bin's tags above CASE_FLOOR of the height, then leans up to 12 mm
## toward the job's connectors and parts. The instruments fit around that: the scope's top edge and the meter's display may be cut (the
## meter chip then carries the reading); look2_bench_frame_flow holds what stays.
const CASE_SHARE := 0.46   # 12-06 round 2 (Sigrid): 0.40 left the board small in a wide mat; the set moved in to keep the meter whole in frame
const CASE_X := 0.485
const CASE_FLOOR := 0.895
## View 2's pose for a window aspect, the chapter 9 hook included (the gadget as the hero while closed; board and gadget once open).
func work_view_pose(aspect: float) -> Array:
	var wp := work_pose(aspect)
	if repair_desk: wp = repair_desk.view_pose(wp)
	return wp

const WORK_YAW := 2.0
const WORK_PITCH := -24.0
func work_pose(aspect: float) -> Array:
	var a := clampf(aspect, 1.3, 2.4)
	# 12-06 (Sigrid, audit-1206): from 8 deg and -27 deg the scope's top, the supply's displays and the meter's display all fell off the
	# frame; square on and 3 deg flatter, with the case a little left, the whole set (scope, supply, meter) stands in the picture
	var yaw := deg_to_rad(WORK_YAW); var pitch := deg_to_rad(WORK_PITCH)
	var d := 0.65 * sqrt(1.78 / a)
	var tg := (board_centre() if board != null else Vector3(0, 0.02, 0.07)) + Vector3(0.02, 0.02, -0.14)
	if board == null or case_node == null: return [tg, yaw, pitch, d]
	var pts := _case_corners()
	var tags: Array = []
	if sort_box != null: for c in sort_box.tag_corners(): tags.append_array(c)
	var w := 1920.0; var h := 1920.0 / aspect
	for it in 8:
		var r := _pose_rect(tg, yaw, pitch, d, aspect, pts)
		d = clampf(d * r.size.x / (CASE_SHARE * w), 0.3, 1.2)
		r = _pose_rect(tg, yaw, pitch, d, aspect, pts)
		var bottom := r.end.y
		if not tags.is_empty(): bottom = maxf(bottom, _pose_rect(tg, yaw, pitch, d, aspect, tags).end.y)
		var mpp := 2.0 * d * tan(deg_to_rad(19.0)) / h   # metres per canvas px at the aim
		var right := Vector3.RIGHT.rotated(Vector3.UP, yaw)
		var fwd := Vector3(0, 0, 1).rotated(Vector3.UP, yaw)   # towards the viewer on the mat: moves the picture up when the aim goes that way
		tg += right * ((r.get_center().x - CASE_X * w) * mpp * 0.9)
		tg += fwd * ((bottom - CASE_FLOOR * h) * mpp / sin(-pitch) * 0.9)
	var lean := clampf((_work_centre().x - board_centre().x) * 0.4, -0.012, 0.012)
	tg.x += lean
	return [tg, yaw, pitch, d]

## The open case's outline corners (world): its footprint and wall height.
func _case_corners() -> Array:
	var out: Array = []
	var c := case_node.global_position; var sz := case_node.size
	for i in 8: out.append(c + Vector3(sz.x * (0.5 if i & 1 else -0.5), -0.0165 + (sz.y if i & 2 else 0.0), sz.z * (0.5 if i & 4 else -0.5)))
	return out

## Canvas-px rect (1920 wide) of world points seen from a camera pose of the work view (the camera's own maths, without a camera).
func _pose_rect(tg: Vector3, yaw: float, pitch: float, dist: float, aspect: float, pts: Array) -> Rect2:
	var pos := tg + Vector3(0, 0, dist).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	var xf := Transform3D(Basis.looking_at(tg - pos, Vector3.UP), pos).affine_inverse()
	var f := 1.0 / tan(deg_to_rad(cam.fov * 0.5 if cam != null else 19.0))
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	for q: Vector3 in pts:
		var p: Vector3 = xf * q
		if p.z >= -0.001: continue
		var px := Vector2((p.x * f / aspect / -p.z * 0.5 + 0.5) * 1920.0, (0.5 - p.y * f / -p.z * 0.5) * 1920.0 / aspect)
		lo = lo.min(px); hi = hi.max(px)
	return Rect2(lo, hi - lo)

## World centre of what the job is about on the board: its connectors and the parts placed on them (pads, on the board's plane).
func _work_centre() -> Vector3:
	if board == null: return Vector3.ZERO
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	var pts: Array = []
	for c in board.connectors: pts.append(c.pad)
	for p in backend.parts: for q in p.pins: pts.append(q)
	for q in pts:
		var w := board.pad_world(int(q[0]), int(q[1])); lo = lo.min(Vector2(w.x, w.z)); hi = hi.max(Vector2(w.x, w.z))
	if pts.is_empty(): return board_centre()
	return Vector3((lo.x + hi.x) * 0.5, board_centre().y, (lo.y + hi.y) * 0.5)

var _inst_bb := {}   ## instrument instance id -> its box in its own frame (grown a little), for the camera guard
## Q11: an orbit or zoom never puts the camera inside an instrument. If the line from the target to the camera enters a case, the
## camera stops just in front of it (a spring arm); the goal pose is kept, so turning back restores the distance.
func clear_of_instruments(from: Vector3, want: Vector3) -> Vector3:
	var best := want
	for inst in [scope, dmm, psu, fan]:
		if inst == null or not is_instance_valid(inst) or not (inst as Node3D).is_visible_in_tree(): continue
		var id := (inst as Node).get_instance_id()
		if not _inst_bb.has(id): _inst_bb[id] = CableRoute.merged(inst, [], true).grow(0.012)
		var bb: AABB = _inst_bb[id]
		if bb.size == Vector3.ZERO: continue
		var inv := (inst as Node3D).global_transform.affine_inverse()
		var a := inv * from; var b := inv * best
		if bb.has_point(a): continue   # the target itself is on the instrument (its own view): nothing to clear
		var hit = bb.intersects_segment(a, b)
		if hit == null: continue
		var w: Vector3 = (inst as Node3D).global_transform * (hit as Vector3)
		best = from + (w - from) * 0.96
	return best

var _drift := float(OS.get_environment("CB_DRIFT")) if OS.get_environment("CB_DRIFT") != "" else 0.0   ## QA/measurement hook: a slow orbit, degrees a second

func _update_camera(dt: float) -> void:
	if _drift != 0.0: g_yaw += deg_to_rad(_drift) * dt
	var k := 1.0 - exp(-dt * 6.0)
	tgt = tgt.lerp(g_tgt, k); yaw = lerp_angle(yaw, g_yaw, k); pitch = lerpf(pitch, g_pitch, k); dist = lerpf(dist, g_dist, k)
	var off := Vector3(0, 0, dist).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	cam.position = clear_of_instruments(tgt, tgt + off)
	cam.look_at(tgt)
	cam_attr.dof_blur_far_distance = dist + 0.18; cam_attr.dof_blur_far_transition = maxf(0.3, dist * 0.8)
	cam_attr.dof_blur_near_distance = maxf(0.05, dist - 0.2); cam_attr.dof_blur_near_transition = 0.1

## ------------------------------------------------------------------------------------------------ modes

func _nosave() -> bool: return OS.has_environment("CB_NOSAVE") or OS.get_environment("CB_L2_TICKET") != ""

func start_job(id := "") -> void:
	backend.auto_bench = true
	if not _campaign:
		# one save with the classic stall: chapter 1 progress and the wallet carry between the two looks
		if not _nosave() and backend.has_save(): backend.load_game()
		else: backend.new_game(); PrimerSeen.reset()
		_campaign = true
	if id == "": id = OS.get_environment("CB_L2_TICKET") if OS.get_environment("CB_L2_TICKET") != "" else first_open_ticket()
	mode = "job"; ticket_id = id; _paid_text = ""; paid_info = {}
	# 5-1 from the title is the showcase: it unlocks the tickets before it, so it never saves. From the campaign it is a job.
	_showcase = id == TICKET and OS.get_environment("CB_L2_TICKET") == "" and not _ticket_open(id)
	if _showcase or OS.get_environment("CB_L2_TICKET") != "": backend.unlock_through(id)
	if not backend.open_ticket(id):   # 0.7: a locked id (a stale deep link) built half a bench: no case, the board on the bench floor
		id = first_open_ticket(); ticket_id = id
		if not backend.open_ticket(id): push_error("start_job: no ticket opens"); return
	RepairParts.job = id   # the repair parts are drawn for this job (the speaker is smaller on R-5, where it stands among the cell holders)
	_after_open()
	if OS.get_environment("CB_L2_REF") == "1" or OS.get_environment("CB_L2_NODIODE") == "1":
		backend.build_ref(id)
		if OS.get_environment("CB_L2_NODIODE") == "1":
			for p in backend.parts: if str(p.partId) == "1n4007": backend.delete_part(str(p.uid))
	var cs := OS.get_environment("CB_L2_CASE")
	if cs == "" and (OS.get_environment("CB_L2_REF") == "1" or OS.get_environment("CB_L2_NODIODE") == "1" or OS.get_environment("CB_L2_GHOST") != ""): cs = "open"
	if cs in ["open", "handed"] and case_node: case_node.set_state("open", false)
	if OS.get_environment("CB_PROBE") != "" and id == TICKET:
		backend.set_probe("ch1", [16, 8]); backend.set_dial("V"); backend.set_probe("red", [16, 2]); backend.set_probe("black", [22, 2])
	if OS.get_environment("CB_LEADS") == "1" and board != null:   # shot hook: the scope probe and both meter leads on the board, as tests/look2_wires_flow puts them
		backend.set_probe("ch1", [board.w - 3, 2]); backend.set_probe("red", [3, 3]); backend.set_probe("black", [board.w - 4, board.h - 4])
	if OS.get_environment("CB_METER") != "":   # QA/shot hook: CB_METER=rx,ry,bx,by puts the red and black leads on two pads, dial on V
		var m := OS.get_environment("CB_METER").split(",")
		if m.size() == 4: backend.set_dial("V"); backend.set_probe("red", [int(m[0]), int(m[1])]); backend.set_probe("black", [int(m[2]), int(m[3])])
	if OS.get_environment("CB_PIN") != "": backend.set_selector("pin", int(OS.get_environment("CB_PIN")))
	# shot hooks for the result states the sweep could not reach (audit 11-30; env only, normal play never sets them):
	# CB_SAFETY=1 reads the mains safety card (4-1); CB_L2_RES=<ohms> sets the first resistor (a wrong value: the part smokes);
	# CB_MEASURE=1 takes the reading a job wants first (the meter on the first two connectors, power on, a second of sim).
	if OS.get_environment("CB_SAFETY") == "1" and backend.safety_pending(): backend.read_safety()
	if OS.get_environment("CB_L2_RES") != "":
		for rp in backend.parts: if str(rp.partId) == "res-cf": backend.set_value(str(rp.uid), float(OS.get_environment("CB_L2_RES"))); break
	if OS.get_environment("CB_MEASURE") == "1":
		var mcs: Array = backend.ticket.board.connectors
		if mcs.size() >= 2:
			if not backend.powered: backend.set_power(true)
			backend.set_dial("V"); backend.set_probe("red", mcs[0].pad); backend.set_probe("black", mcs[1].pad)
			for mi in 10: backend._act("advance", [3])
	if OS.get_environment("CB_POWER") == "1": backend.set_power(true)
	if OS.get_environment("CB_THERMAL") == "1": toggle_thermal()   # shot hook: chapter 4's thermal camera on
	if OS.get_environment("CB_POWER_AT") != "":   # QA/clip hook: switch the bench on after N seconds (the clip shows the moment)
		get_tree().create_timer(float(OS.get_environment("CB_POWER_AT"))).timeout.connect(func(): toggle_power())
	if OS.get_environment("CB_OPEN") == "1": open_case(); set_view(int(OS.get_environment("CB_VIEW")) if OS.get_environment("CB_VIEW") != "" else 2, true)   # shot hook
	if OS.get_environment("CB_DEMO") != "": _demo(OS.get_environment("CB_DEMO"))
	if OS.get_environment("CB_OPEN_AT") != "":    # QA/clip hook: open the case after N seconds
		get_tree().create_timer(float(OS.get_environment("CB_OPEN_AT"))).timeout.connect(func(): open_case())
	if OS.get_environment("CB_TEST_AT") != "":    # shot hook (audit 11-30 sweep1): power on if off, then TEST, after N seconds
		get_tree().create_timer(float(OS.get_environment("CB_TEST_AT"))).timeout.connect(_shot_test)
	if OS.get_environment("CB_VIEW_AT") != "":    # QA/clip hook: "view@seconds,view@seconds" camera moves
		for part in OS.get_environment("CB_VIEW_AT").split(","):
			var vv := int(part.get_slice("@", 0)); var tt := float(part.get_slice("@", 1))
			get_tree().create_timer(tt).timeout.connect(func(): set_view(vv))
	if OS.get_environment("CB_VIEW") != "": set_view(int(OS.get_environment("CB_VIEW")), true)
	else: set_view(2)   # 0.6: the work view (key 1 shows the whole bench)
	sync_board(); changed.emit()
	if OS.get_environment("CB_L2_GHOST") != "": _ghost_demo.call_deferred()
	if cs == "handed": get_tree().create_timer(2.5).timeout.connect(func(): hand_back())
	maybe_open_primers()

func case_closed() -> bool: return case_node != null and case_node.state != "open"

func open_case() -> void:
	if case_node == null or case_node.state == "open": return
	case_node.set_state("open"); note = str(OPEN_LINE.get(ticket_id, "Case open. The board is on the bench.")) + (" Your unfinished board is back." if backend.resumed else ""); if sfx: sfx.play("clack")
	set_view(5 if BenchMobile.touch_ui() else 2); changed.emit()   # a finger works on the board from above (TOUCH.md)

## After a pass: the lid goes back on and the fan goes home running.
func hand_back() -> void:
	if case_node == null: return
	# save after a campaign job (not after the 5-1 showcase, which unlocks tickets the player has not reached)
	if not _nosave() and not _showcase and CH1.has(ticket_id) and backend.passed:
		backend.save_game()
		# the job is done: Continue goes to the next open one, not back into this board
		_session_text = JSON.stringify({"v": 1, "mode": "job", "ticket": "", "title": "", "case": "closed", "view": 2, "cam": []})
		BmSave.write_text(SESSION_FILE, _session_text)
	set_tool("select")
	if probe_node: probe_node.visible = false
	if probe_cable: probe_cable.visible = false
	if probe2_node: probe2_node.visible = false
	if probe2_cable: probe2_cable.visible = false
	backend.set_probe("ch1", null)
	case_node.set_state("handed"); handed = true; if sfx: sfx.play("page", 0.7)
	if not backend.powered: backend.set_power(true)
	if ticket_id == TICKET: backend.set_selector("pin", 0)
	note = "%s: \"%s\"" % [str(backend.ticket.get("customer", "")), str(backend.ticket.get("thanks", ""))]
	set_view(2); changed.emit()

## QA hook (CB_L2_GHOST=1): a 2N2222A picked from the drawer, its placement preview over pads 14-16 of row I, as the player sees it mid-drag.
func _ghost_demo() -> void:
	for it in drawer():
		if str(it.partId) == "2n2222a": pick_part(it); break
	await get_tree().process_frame
	qa_hover_lock = true
	for i in 30: await get_tree().process_frame   # the camera glides into the wiring view first
	_hover(cam.unproject_position(board.pad_world(14, 8)), true)
	hover_pad = Vector2i(14, 8)

func start_free() -> void:
	mode = "free"; _campaign = false; testbed_device = ""; testbed_paused = false; backend.auto_bench = true
	backend._act("newGame", [1, "sandbox"])
	backend.open_ticket(TICKET)
	backend.clear_fault()   # the free bench is an open board, not the fan repair
	_after_open()
	if OS.get_environment("CB_L2_FREEPARTS") == "1":   # QA hook: a few arbitrary catalogue parts on the open board (sandbox: no bin, no limits)
		for q in [["led-green-5mm", null, 4, 11, 0], ["ne555", null, 9, 9, 0], ["cap-el", 100e-6, 6, 13, 0], ["lm7805", null, 15, 11, 0], ["res-cf", 4700, 3, 9, 0], ["led-blue-5mm", null, 19, 7, 0]]:
			var it := {"partId": q[0], "value": q[1], "variant": "", "kind": ""}
			for d in drawer():
				if str(d.partId) == q[0]: it.variant = d.variant; it.kind = d.kind; break
			backend.place(it, q[2], q[3], q[4])
		backend.add_wire([7, 9], [9, 9]); backend.add_wire([4, 11], [3, 11])
	if OS.get_environment("CB_POWER") == "1": backend.set_power(true)
	set_view(int(OS.get_environment("CB_VIEW")) if OS.get_environment("CB_VIEW") != "" else 1, OS.get_environment("CB_VIEW") != ""); sync_board(); changed.emit()

## ------------------------------------------------------------------------------------------------ concept cards

## The cards that open before this job: the engine's `primers` query (a list), or chapter 9's single `primer` card as a one-card list.
func primers_for(id: String) -> Array:
	var d = backend._q("primers", [id])
	if d is Array and not (d as Array).is_empty(): return d
	var d2 = backend._q("primer", [id])
	if d2 is Dictionary and not ((d2 as Dictionary).get("steps", []) as Array).is_empty(): return [d2]
	return []

func has_primers() -> bool: return mode == "job" and not primers_for(ticket_id).is_empty()

## Opens the cards: at card `ci`, step `si` (0-based). The "How it works" key and button call it with no arguments.
func show_primers(ci := 0, si := 0) -> void:
	if mode != "job": return
	var cards := primers_for(ticket_id)
	if cards.is_empty(): return
	if primer and is_instance_valid(primer): primer.queue_free()
	PrimerSeen.mark(cards)
	primer = PrimerCard.open(self, cards, ci, si, "Start the repair" if ticket_id.begins_with("R-") else "Start the job")
	primer.closed.connect(func(_f: bool): changed.emit())
	changed.emit()


## QA hook (CB_PRIMER_SHEET=<dir>): every step of the job's cards as a cropped PNG of the card, demo steps at the first and the last option of their first
## control (dir/<card>-<step>[-a|-b].png); then quits. Needs a window (a GPU shot), never headless.
func _primer_sheet(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	show_primers()
	await get_tree().process_frame
	var pc := primer
	for i in pc.flat.size():
		pc.go(i); pc._place()
		var variants: Array = [""]
		var dm := pc.demo()
		if not dm.is_empty():
			var cn: Dictionary = dm.controls[0]
			var lo := float(cn.min) if str(cn.kind) == "range" else float(cn.options[0])
			var hi := float(cn.max) if str(cn.kind) == "range" else float(cn.options[cn.options.size() - 1])
			variants = ["-a:%s" % str(lo), "-b:%s" % str(hi)]
		for vv in variants:
			if vv != "": pc.set_control(str(dm.controls[0].id), float(vv.get_slice(":", 1)))
			for k in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var rr := Rect2i(pc.panel.global_position - Vector2(6, 6), pc.panel.size + Vector2(12, 12))
			var name := "%02d-%02d%s" % [pc.flat[i][0] + 1, pc.flat[i][1] + 1, vv.get_slice(":", 0)]
			img.get_region(rr.intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_png("%s/%s.png" % [dir, name])
	get_tree().quit()

func primer_open() -> bool: return primer != null and is_instance_valid(primer)

## When a job opens: cards this save has not shown yet open before the work. QA hooks: CB_PRIMER=<card>:<step>[:<control>=<value>] (1-based) opens them at
## that step in a shot; CB_PRIMERS_SEEN=all skips them (flows that test something else); CB_SMOKE skips the gate cards (the release smoke starts on a fresh profile).
func maybe_open_primers() -> void:
	if OS.get_environment("CB_PRIMER_SHEET") != "": _primer_sheet.call_deferred(OS.get_environment("CB_PRIMER_SHEET")); return
	var hook := OS.get_environment("CB_PRIMER")
	if hook != "":
		var parts := hook.split(":")
		show_primers(maxi(0, int(parts[0]) - 1), maxi(0, int(parts[1]) - 1 if parts.size() > 1 else 0))
		if parts.size() > 2 and primer:
			var kv := parts[2].split("=")
			if kv.size() == 2: primer.set_control(kv[0], float(kv[1]))
		return
	if OS.has_environment("CB_SMOKE"): return   # the release smoke opens 1-1 on a fresh profile: a gate card would stand over the bench (EQUILIBRIUM macOS, 12-06)
	var cards := primers_for(ticket_id)
	if cards.is_empty() or not PrimerSeen.any_new(cards): return
	show_primers()

func back_to_title() -> void:
	autosave(true)   # the board as it is: Continue brings it back (the ticket is still open in what is written)
	if primer_open(): primer.queue_free()
	primer = null
	backend.set_power(false); backend.close_ticket()
	if _showcase: _campaign = false; _showcase = false   # the showcase's unlocks are not the player's: the next Jobs reloads the save
	mode = "title"; tool = "select"; _clear_ghost()
	if ui: ui.title_settings = false   # the title opens on its main keys
	for c in board_root.get_children(): c.queue_free()
	board = null; parts3d.clear(); wires3d.clear(); _sig_parts = ""; _sig_wires = ""
	_title_still(true)
	set_view(2); changed.emit()

## the title's still life (an opened cassette player and its board on a tray) is on the bench only on the title
func _title_still(on: bool) -> void:
	if not on:
		if title_still: title_still.queue_free(); title_still = null
		return
	if title_still: return
	title_still = load("res://look2/title_still.gd").new(); add_child(title_still)
	title_still.position = Vector3(-0.045, 0.003 + 0.012 + MeshKit.BOARD_T, 0.015); title_still.rotation.y = deg_to_rad(-6.0)
	title_still.build()

func _after_open() -> void:
	_title_still(false)
	_room_for_job()
	hover_tip = ""; _pick_hl = {}; _pad_tip_shown = false   # 0.6: the last ticket's tip stayed on the rail into the next job
	for c in board_root.get_children(): c.queue_free()
	parts3d.clear(); wires3d.clear(); _sig_parts = ""; _sig_wires = ""; last_failure = {}
	capture_until = 0.0; _call(scope, "clear_capture")   # 0.5 (Noor): the testbed's 2000 V capture stayed on the scope into the next job
	for sfx_node in smoke_fx: if is_instance_valid(sfx_node): sfx_node.queue_free()
	smoke_fx.clear()
	board = Board3D.new(); board_root.add_child(board)
	board.build(int(backend.ticket.board.w), int(backend.ticket.board.h), backend.ticket.board.connectors, backend.parts.filter(func(q): return bool(q.get("fixed", false))).map(func(q): return q.get("pins", [])))
	var c := Vector3((board.w - 1) * P * 0.5, 0, (board.h - 1) * P * 0.5)
	board.position = Vector3(-0.02, 0.003 + 0.012 + MeshKit.BOARD_T, 0.07) - c
	board.set_keepout(backend.bench_q.get("keepOut", []), str(backend.mains.get("keepOut", "")))   # 4-1: the mains side of the board
	if thermal: _thermal_room(false)
	thermal = false; backend.camera = false
	_contacts()
	if case_node: case_node.queue_free(); case_node = null
	handed = false
	if repair_desk: repair_desk.queue_free(); repair_desk = null   # chapter 9 hook
	if mode == "job":
		case_node = RepairGadget.new() if RepairGadget.kind_of(str(backend.ticket.get("id", ""))) != "" else DeviceCase.new()   # chapter 9 hook: a repair's gadget is its case
		board_root.add_child(case_node)
		case_node.build(Vector2((board.w + 3) * P, (board.h + 3) * P), str(backend.ticket.get("id", "")), str(backend.ticket.get("title", "")), str(backend.ticket.get("customer", "")))
		case_node.global_position = board.to_global(c)
		case_node.set_state("closed", false)
		case_node.state_changed.connect(func(_s): refresh_reflections())
		refresh_reflections(0.2)   # a new job's case and parts: the probe sees the bench the job starts with
		if case_node is RepairGadget: repair_desk = RepairDesk.new(); add_child(repair_desk); repair_desk.setup(self, case_node)   # chapter 9 hook
	_layout_for_ticket()
	_cables()

## The bench-driven contacts of the ticket (its `contact` supplies) stand on the board between their two pads.
func _contacts() -> void:
	contacts3d.clear()
	for sd in backend.card.get("supplies", []):
		if str(sd.get("kind", "")) != "contact": continue
		var pa := Vector2(-1, -1); var pb := Vector2(-1, -1)
		for c in backend.ticket.board.connectors:
			if str(c.id) == str(sd.plus): pa = Vector2(float(c.pad[0]), float(c.pad[1]))
			if str(c.id) == str(sd.minus): pb = Vector2(float(c.pad[0]), float(c.pad[1]))
		if pa.x < 0 or pb.x < 0: continue
		var ct := Contact3D.new(); board.add_child(ct)
		ct.build(str(sd.id), board.pad_local(int(pa.x), int(pa.y)), board.pad_local(int(pb.x), int(pb.y)))
		contacts3d[str(sd.id)] = ct

## The bench is set for the job: the fan and the microcontroller only come out for 5-1; the scope stands behind the board,
## clear of the repair ticket on the left, so nothing on screen covers its trace.
func _layout_for_ticket() -> void:
	# the fan and the microcontroller only come out for 5-1, the open free bench (its board is 5-1's) and the testbed's fan driver
	var fan_job := (mode == "free" and testbed_device in ["", "fan"]) or (mode != "free" and ticket_id == TICKET)
	if fan: fan.visible = fan_job
	if mcu: mcu.visible = fan_job
	if scope: scope.position = Vector3(-0.05, 0, -0.25) if fan_job else Vector3(0.006, 0, -0.265); scope.rotation_degrees.y = 6.0 if fan_job else 0.0
	if dmm: dmm.position = DMM_AT + (Vector3(0.035, 0, -0.03) if repair_desk != null and repair_desk.right_bin() else (Vector3(-0.02, 0, -0.01) if repair_desk != null else Vector3.ZERO)) + (DMM_GADGET if repair_desk != null and repair_desk.right_bin() and not repair_desk.is_crt() else Vector3.ZERO)
	if dmm: dmm.scale = Vector3.ONE * (DMM_GADGET_SCALE if repair_desk != null and repair_desk.right_bin() and not repair_desk.is_crt() else DMM_SCALE)
	if fan: fan.position = Vector3(0.085, 0.003, -0.15)   # 0.7: on the mat (3 mm). D-bench-ch45: at 0.17 it stood in front of the bench supply's display
	if iso_box == null and not backend.mains.is_empty(): iso_box = IsoBox.new(); add_child(iso_box); iso_box.set_meta(CableRoute.META_GROUP, true)
	if iso_box:
		iso_box.visible = not backend.mains.is_empty() and mode != "free"
		# 0.7 (W2): behind the meter (0.30, -0.085, turned -30) its outlet faced into the meter 2 mm away, and the supply, the scope and the
		# meter closed every way out: the L and N leads went through the meter. Now on free mat in the work view, the outlet facing a clear
		# run to the board: on a case job right of the case (between it and the meter, behind the lid), the outlet facing front over the
		# lid; on a repair (no lid, the gadget's tray reaches further right) in front of the tray, the outlet facing it
		# 12-01 (R-3 still: in front of the meter it stood large in the foreground, vent side to the camera, over the meter's jacks): on a
		# repair it stands left of the tray, its plate and outlet turned to the camera and towards the L and N pads on the board's left edge
		if repair_desk != null: iso_box.position = REPAIR_ISO_AT + (REPAIR_ISO_VCR if repair_desk.gadget != null and repair_desk.gadget.kind == "vcr" else Vector3.ZERO); iso_box.rotation_degrees.y = REPAIR_ISO_YAW
		else: iso_box.position = Vector3(0.18, 0.0, -0.095); iso_box.rotation_degrees.y = -35.0
	# the parts bin: front left of the case; on the television (its card docks on the left, under the ticket) front right, where the card
	# cannot reach it
	if sort_box:
		var crt_job := repair_desk != null and repair_desk.right_bin()   # the television and the newer repairs: a tall card on the left, the bin on the right
		sort_box.position = (REPAIR_BIN_AT + ((REPAIR_BIN_GADGET if repair_desk.gadget.kind != "handheld" else REPAIR_BIN_GADGET * 0.4) if not repair_desk.is_crt() else Vector3.ZERO)) if crt_job else SORT_BOX_AT; sort_box.rotation_degrees.y = ((REPAIR_BIN_YAW if repair_desk.is_crt() else REPAIR_BIN_GADGET_YAW) if crt_job else 6.0)
		sort_box.front_z = (REPAIR_BIN_AT.z + (REPAIR_BIN_GADGET.z if not repair_desk.is_crt() else 0.0)) if crt_job else SortBox.FRONT_Z; sort_box.position.z = sort_box.front_z - (sort_box.rows * SortBox.CD + SortBox.WALL) * 0.5
	if mcu: mcu.position = Vector3(-0.21, 0.003, -0.08); mcu.rotation_degrees.y = 20.0   # Sigrid: behind-left of the case, not in the foreground over the rail

## Drawer rows: the ticket's shoebox (job) or the whole catalogue (free bench), grouped by kind.
func drawer() -> Array:
	if mode == "job": return backend.bin()
	var out: Array = []
	var pr = backend._q("parts", [false])
	if not (pr is Array): return out
	var i := 0
	for d in pr:
		var vals: Array = d.get("values", []) if d.get("values", null) is Array else []
		var fp := str(d.get("footprint", ""))
		if fp == "" or not NodeApi.FOOTPRINTS.has(fp) or (d.get("variants", []) as Array).is_empty(): continue
		var va: Dictionary = d.variants[0]
		var pick: Array = [null] if vals.is_empty() else [vals[0], vals[vals.size() / 2]] if vals.size() > 1 else [vals[0]]
		for v in pick:
			out.append({"i": i, "partId": str(d.id), "value": v, "variant": str(va.id), "label": ("%s  %s" % [NodeApi.format_value(float(v), str(d.kind)), str(d.name) if str(d.name).length() <= 22 else str(d.name).substr(0, 22)]) if v != null else str(d.name), "kind": str(d.kind), "footprint": fp, "price_text": str(va.get("priceText", "")), "tag": str(d.name) if v != null else "", "left": -1})
			i += 1
	return out

## A small 3D render of a part for the tray (rendered once in its own world, cached by part and value).
var _icons := {}
func part_icon(item: Dictionary) -> Texture2D:
	var key := "%s|%s" % [str(item.partId), str(item.get("value", ""))]
	if _icons.has(key): return _icons[key]
	var vp := SubViewport.new(); vp.size = Vector2i(144, 144); vp.own_world_3d = true; vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE; vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var part := Part3D.make({"partId": item.partId, "kind": item.kind, "value": item.value, "variant": item.variant, "label": item.label, "footprint": item.footprint, "uid": "icon"})
	vp.add_child(part)
	var c := part._centre() + Vector3(0, 0.006, 0)
	var fp: Array = NodeApi.FOOTPRINTS.get(str(item.footprint), [[0, 0], [2, 0]])
	var span := 0.0
	for o in fp: span = maxf(span, Vector2(float(o[0]), float(o[1])).length() * P)
	var cam3 := Camera3D.new(); cam3.projection = Camera3D.PROJECTION_ORTHOGONAL; cam3.size = maxf(0.024, span + 0.012)
	vp.add_child(cam3); cam3.position = c + Vector3(0.05, 0.06, 0.07); cam3.look_at(c)
	var l := DirectionalLight3D.new(); l.light_color = Color(1.0, 0.9, 0.8); l.light_energy = 1.6; l.rotation_degrees = Vector3(-50, 30, 0); vp.add_child(l)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.6, 0.7); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_AGX; we.environment = e; vp.add_child(we)
	_icons[key] = vp.get_texture()
	return _icons[key]

## Tray families: one tile per part, with its values (resistors) stepped on the tile.
func tray_families() -> Array:
	var fams: Array = []
	var by := {}
	for it in drawer():
		var k := str(it.partId) + "|" + str(it.variant)
		if not by.has(k): by[k] = {"name": _fam_name(it), "items": []}; fams.append(by[k])
		by[k].items.append(it)
	return fams

func _fam_name(it: Dictionary) -> String:
	if str(it.kind) == "R":
		if str(it.partId) == "trimmer": return "Trimmer"
		if str(it.get("note", "")) != "": return (str(it.label) + ((" " + str(it.tag)) if str(it.get("tag", "")) != "" else ""))   # H29: a fixed-resistance part keeps its own name
		var t := str(it.get("tag", "")).replace("Resistor", "").strip_edges()
		return "Resistor" + ((" " + t) if t != "" else "")
	var l := str(it.label)
	if str(it.kind) == "FUSE" and str(it.get("tag", "")) != "": return "%s %s" % [l, str(it.tag)]   # H41: 0.4 A and 1 A tiles are told apart by the rating
	return l if it.get("value", null) == null else str(it.get("tag", l))

## ------------------------------------------------------------------------------------------------ board sync

func sync_board() -> void:
	if board == null: return
	_rope_collect()
	var sp := ""
	var shown: Array = backend._all_parts if not backend._all_parts.is_empty() else backend.parts   # the 3D bench shows the PP3 too (the classic stall drew it in its supply view)
	for p in shown: sp += "%s:%s:%d:%d:%d|" % [p.uid, p.partId, p.x, p.y, p.rot]
	if sp != _sig_parts:
		_sig_parts = sp; _solids_at = -1; _static_ok = false
		var keep := {}
		for p in shown:
			var key := "%s:%s:%d:%d:%d" % [p.uid, p.partId, p.x, p.y, p.rot]   # partId too: 5-1's fixed fan and 5-2's strip are both uid f1
			keep[str(p.uid)] = true
			if parts3d.has(p.uid) and str(parts3d[p.uid].get_meta("key", "")) == key: continue
			if parts3d.has(p.uid): parts3d[p.uid].queue_free()
			var n := Part3D.make(p)
			n.set_meta("key", key)
			board.add_child(n)
			n.position = board.pad_local(int(p.x), int(p.y))
			n.rotation.y = -float(p.rot) * PI / 2.0
			parts3d[p.uid] = n
		for u in parts3d.keys(): if not keep.has(u): parts3d[u].queue_free(); parts3d.erase(u)
	var sw := ""
	for w in backend.wires: sw += "%s:%s|" % [w.wid, str(w.path)]
	sw += "#" + _sig_parts   # 0.7: a jumper's hops follow the parts: a part placed or moved re-lays the jumpers over it
	if sw != _sig_wires:
		_sig_wires = sw
		for k in wires3d: wires3d[k].queue_free()
		wires3d.clear()
		var i := 0
		# 0.7: a jumper lifts over the part bodies and the jumpers laid before it (CableRoute.hop), never through them
		var obst := board_obstacles()
		var bodies := board_obstacles(true)
		for w in backend.wires:
			var n := Wire3D.new(); board.add_child(n)
			n.wid = str(w.wid)
			n.build(w.path, Wire3D.palette(i + 2), bool(w.get("fixed", false)), board, 0.0, obst, bodies)
			obst.append_array(n.seg_boxes())
			wires3d[w.wid] = n; i += 1
		_solids_at = -1; _static_ok = false
	# 0.7: the leads are routed again when anything on the board, a probe, the lid or the board itself moves (never every frame):
	# the probes and the meter leads first, then the supply leads over them
	if case_node and is_instance_valid(case_node) and case_node.lid:
		var lk := str(case_node.lid.global_position.snapped(Vector3.ONE * 0.001)) + case_node.state
		if lk != _lid_last: _lid_last = lk; _lid_still = 0
		else: _lid_still += 1
		if _lid_still == 3: _lid_stable = lk
	var isig := ""
	for inst in [scope, psu, dmm, fan, mcu, iso_box]: if inst != null: isig += "%s%s" % [str(inst.global_transform.origin.snapped(Vector3.ONE * 0.0005)), "v" if inst.visible else "h"]
	if scope and scope.has_method("parked_visible"): isig += "p" if scope.parked_visible() else "n"   # the parked probe is a still solid
	var ssig := "%s|%s|%s|%s|%s" % [_sig_parts, _sig_wires, _lid_stable, str(board.global_transform), isig]
	var lsig := ssig + "|" + str(backend.probes)
	var moved := lsig != _lead_probe_sig
	_lead_probe_sig = lsig
	var bench_moved := ssig != _static_sig
	if bench_moved: _static_sig = ssig; _static_ok = false   # the bench itself moved, not only a probe
	if moved: _solids_at = -1; _probe_move_frame = Engine.get_process_frames()
	# 0.7 (W6): a probe on the move rebuilds only its own cable and ground lead (and a meter lead being moved); the supply leads and the
	# other probe's leads are laid again once the probes have been still for SETTLE_FRAMES (they were laid round a probe body that has moved)
	var settled := false
	if bench_moved: _settle_left = -1
	elif moved: _settle_left = SETTLE_FRAMES
	elif _settle_left > 0:
		_settle_left -= 1
		if _settle_left == 0: _settle_gen += 1; _solids_at = -1; settled = true
	_lead_route_sig = ssig + "|" + str(_settle_gen)
	var tw := _wnow(); var ca0 := _collect_acc
	if bench_moved or settled: _cables()   # in the order of _route_rank
	_meter_leads(); _probes()
	wire_us += _wnow() - tw - (_collect_acc - ca0)
	_refresh_targets()   # 0.5: the target rings follow the board

var _lead_route_sig := ""   ## what the leads' own signatures read: the bench and the settle count, never a probe's pad
var _lead_probe_sig := ""   ## the bench and every probe: a change is a sync with a move
var _settle_left := -1
var _settle_gen := 0
const SETTLE_FRAMES := 20
var _lid_last := ""
var _lid_still := 0
var _lid_stable := ""
## 0.7: what a jumper on the board must lift over (board-local AABBs): every part body and the board's own posts, nuts and tabs.
func board_obstacles(bodies_only := false) -> Array:
	var inv := board.global_transform.affine_inverse()
	var out: Array = []
	for u in parts3d:
		var pn: Part3D = parts3d[u]
		if is_instance_valid(pn) and not pn.is_queued_for_deletion():
			for bb in pn.body_boxes(): out.append(inv * bb)
	for k in contacts3d:   # 3-2's button, 3-4's knife switch: board-mounted, not parts
		var cn: Node = contacts3d[k]
		if not is_instance_valid(cn): continue
		var st: Array = [cn]
		while not st.is_empty():
			var c: Node = st.pop_back()
			if c is MeshInstance3D and (c as MeshInstance3D).is_visible_in_tree() and (c as MeshInstance3D).mesh != null and not c.has_meta(CableRoute.META_NONE):
				out.append(inv * ((c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()))
			for kk in c.get_children(): st.append(kk)
	if bodies_only: return out
	for c in board.get_children():
		if c is MeshInstance3D and c.visible and not c.has_meta(CableRoute.META_NONE) and not c.has_meta(CableRoute.META_CABLE) and (c as MeshInstance3D).mesh != null:
			var bb: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).get_aabb()
			if bb.size.x < 0.03 and bb.size.z < 0.03: out.append(bb)   # posts, nuts, tabs (not the board itself)
	return out

func _probes() -> void:
	_probe_draw(1); _probe_draw(2)

## 0.7: one scope probe on the board per channel (CH1 yellow ring, CH2 cyan, D-tools-07), with its ground clip and its cable to the scope.
var probe2_node: Node3D
var probe2_cable: MeshInstance3D
var _probe_sig := {}
func _probe_draw(ch: int) -> void:
	var pad = backend.probes.get("ch%d" % ch, null)
	# 0.7: drawn again only when the probe, the board or what stands on it changes (it was rebuilt every frame; it is routed now)
	var psig := "%s|%s|%s" % [str(pad), _lead_route_sig, str(board.global_position) if board else ""]
	if _probe_sig.get(ch, "") == psig: return
	_probe_sig[ch] = psig
	var node: Node3D = probe_node if ch == 1 else probe2_node
	var cable: MeshInstance3D = probe_cable if ch == 1 else probe2_cable
	if ch == 1 and scope and scope.has_method("set_parked"):
		scope.set_parked(pad == null)   # 0.7: the probe is on the board or parked, not both
		if pad != null: _rope_drop("lead_parked")   # its cable is put away with it
	if pad == null:
		if node: node.visible = false
		if cable: cable.visible = false
		if node and node.has_meta("gnd"): (node.get_meta("gnd") as Node3D).visible = false
		_rope_drop("probe%d" % ch); _rope_drop("gnd%d" % ch)
		return
	var rc := Color(0.95, 0.8, 0.1) if ch == 1 else Color(0.2, 0.75, 0.95)
	if node == null:
		node = Node3D.new(); add_child(node)
		var pm := MeshKit.mat(Color(0.14, 0.145, 0.155), 0.55)
		MeshKit.add(node, MeshKit.tube(PackedVector3Array([Vector3(0.001, 0.0125, 0.003), Vector3(0.012, 0.0175, 0.045)]), 0.0022, 16), pm)
		MeshKit.add(node, MeshKit.tube(PackedVector3Array([Vector3(0.0001, 0.0123, 0.0004), Vector3(0.0012, 0.0129, 0.0048)]), 0.0029, 16), pm)   # finger guard
		MeshKit.add(node, MeshKit.tube(PackedVector3Array([Vector3(0, 0.003, 0), Vector3(0, 0.0135, -0.002)]), 0.0014, 10), MeshKit.mat(Color(0.25, 0.26, 0.28), 0.5)).set_meta(CableRoute.META_NONE, true)
		var hook := PackedVector3Array()
		for i in 10: hook.append(Vector3(0.0012 * sin(i * 0.6), 0.003 - i * 0.0004, 0.0012 * cos(i * 0.6) - 0.0012))
		MeshKit.add(node, MeshKit.tube(hook, 0.00035, 6), MeshKit.m("steel")).set_meta(CableRoute.META_NONE, true)   # the hook on the pad: a tool's contact, not in the way
		var ring := TorusMesh.new(); ring.inner_radius = 0.0021; ring.outer_radius = 0.0028
		MeshKit.add(node, ring, MeshKit.mat(rc, 0.4, 0.0, {"emission": rc, "emission_energy": 0.4}), Vector3(0.009, 0.0165, 0.034), Vector3(1.46, deg_to_rad(-15.0), 0))
		if ch == 1: probe_node = node
		else: probe2_node = node
	node.visible = true
	var top := board.pad_world(int(pad[0]), int(pad[1]))
	node.global_position = top
	# 0.7: the probe leans towards the player unless a post stands under that lean (5-3: its body lay over the GND post and clip);
	# then it leans to the first side that is clear
	var yaw := 0.0
	if _rim.is_empty() and case_node != null and mode == "job": solids()   # the case's rim (the probe's tail stays inside it)
	var best_margin := -1.0
	# W2 (12-07): a gadget's open case has no rim; its tray has two milder rules, so the probe still leans to the player wherever it did
	# before unless that is what breaks its cable. (1) The tail stands out over the tray's low wall by at most TRAY_OUT (by at most half
	# the probe on the side the scope stands: the cable leaves that way and climbs nothing). (2) A lean whose cable leaves its tail heading
	# back on itself (more than 150 degrees from the way to the scope) with less than TRAY_ROOM of tray beside its tail for that turn is kept
	# only when no clear lean is left (a probe leaning to the player always turns its cable back; it needs room to). R-6, U1 pin 1, the tray's
	# back right corner, posts on its left: leaning to the player, the cable had to turn back in the 13 mm between the probe and the meter
	# (a 74 degree kink); leaning right put the tail into the meter's clearance (no route). It now leans back, to the scope.
	var tray = case_node.tray_box() if _rim.is_empty() and case_node != null and is_instance_valid(case_node) and mode == "job" and case_node.has_method("tray_box") else null
	var bnc: Vector3 = _call(scope, "bnc_world", [ch]) if scope and scope.has_method("bnc_world") else Vector3(-0.2, 0.03, -0.17)
	var scope_side := 0   # the tray's side (0 back, 1 front, 2 left, 3 right) the scope's socket lies beyond
	var nrm := [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]
	for k in 4: if (nrm[k] as Vector2).dot(Vector2(bnc.x - top.x, bnc.z - top.z)) > (nrm[scope_side] as Vector2).dot(Vector2(bnc.x - top.x, bnc.z - top.z)): scope_side = k
	var back_yaw := NAN   # (2): the first clear lean that turns its cable back on itself
	for cand in [0.0, -0.7, 0.7, -1.4, 1.4, PI]:
		var tail := top + Vector3(0.012, 0, 0.045).rotated(Vector3.UP, cand)
		var clear := true
		var margin := 1.0
		if not _rim.is_empty():   # 0.7 (W1): the probe's tail, where its cable starts, is over the board, well inside the rim (its cable has to climb it)
			var inn: AABB = _rim.inner
			margin = minf(minf(tail.x - inn.position.x, inn.end.x - tail.x), minf(tail.z - inn.position.z, inn.end.z - tail.z))
			if margin < 0.008: clear = false
		elif tray is AABB:   # W2 (1)
			var tb: AABB = tray
			var ms := [tail.z - tb.position.z, tb.end.z - tail.z, tail.x - tb.position.x, tb.end.x - tail.x]
			for k in 4: if float(ms[k]) < (-0.0225 if k == scope_side else -TRAY_OUT): clear = false
		for c in board.connectors:
			var pp := board.pad_world(int(c.pad[0]), int(c.pad[1]))
			if pp.distance_to(top) < 0.002: continue
			var t := clampf((pp - top).dot(tail - top) / (tail - top).length_squared(), 0.0, 1.0)
			var q := top.lerp(tail, t)
			if Vector2(pp.x - q.x, pp.z - q.z).length() < 0.013: clear = false; break   # the post and its clip, with room for the ground lead
		if clear and tray is AABB:   # W2 (2)
			var hd := Vector2(0.012, 0.045).rotated(-cand).normalized()
			var ws := Vector2(bnc.x - tail.x, bnc.z - tail.z).normalized()
			var tb2: AABB = tray   # the room beside the tail, across the way to the scope
			var room := minf(tail.x - tb2.position.x, tb2.end.x - tail.x) if scope_side < 2 else minf(tail.z - tb2.position.z, tb2.end.z - tail.z)
			if hd.dot(ws) < -0.866 and room < TRAY_ROOM:
				if is_nan(back_yaw): back_yaw = cand
				clear = false
		if clear and margin > best_margin:   # the first way that leaves 3 cm to the rim, else the way that leaves the most
			yaw = cand; best_margin = margin
			if margin >= 0.03: break
	if best_margin < 0.0 and not is_nan(back_yaw): yaw = back_yaw
	node.rotation.y = yaw
	var rot := func(v: Vector3) -> Vector3: return v.rotated(Vector3.UP, yaw)
	_solids_at = -1   # the probe body was just made or moved this frame: the cached solids do not have it where it now is
	var from: Vector3 = top + rot.call(Vector3(0.012, 0.0175, 0.045))
	var from_dir: Vector3 = rot.call(Vector3(0.012, 0.005, 0.045).normalized())   # the probe body's axis: the cable leaves its tail
	var to: Vector3 = _call(scope, "bnc_world", [ch]) if scope and scope.has_method("bnc_world") else Vector3(-0.2, 0.03, -0.17)
	var to_dir: Vector3 = _call(scope, "front_dir") if scope and scope.has_method("front_dir") else Vector3.BACK
	var cab_line := _route("probe%d" % ch, from, from_dir, to, to_dir, 0.0013, 1.08)
	if cable == null or not is_instance_valid(cable) or cable.is_queued_for_deletion():   # a moved probe keeps its cable's mesh: the rope redraws it (0.7, W6)
		cable = MeshKit.add(self, _lead_tube(cab_line, 0.0013), MeshKit.mat(Color(0.12, 0.12, 0.13), 0.55))
		cable.set_meta(CableRoute.META_CABLE, true)
	_rope_bind("probe%d" % ch, cable, 0.0013)
	# the thin ground lead is routed after the cable, so it drapes over it rather than the cable starting inside it
	var gm_old: MeshInstance3D = node.get_meta("gnd") if node.has_meta("gnd") and is_instance_valid(node.get_meta("gnd")) else null   # the lead's mesh and its clip are kept: a moved probe only moves them
	var gdone := false
	for c in board.connectors:
		if str(c.role) == "ground":
			var g := board.pad_world(int(c.pad[0]), int(c.pad[1])) + Vector3(0, 0.012, 0)
			# the ground clip bites the side of the ground post below the supply's clip on its top (two clips, one post), on the side
			# that faces the probe, and the lead leaves the clip's tail towards the probe (0.7, W2: both ends faced +x, so a short lead
			# had to turn round on itself)
			var col: Vector3 = top + rot.call(Vector3(0.0045, 0.0085, 0.006))
			var tow := Vector3(col.x - g.x, 0, col.z - g.z)
			tow = tow.normalized() if tow.length() > 0.002 else Vector3.RIGHT
			var gp := g + tow * 0.0045 + Vector3(0, -0.006, 0)
			# the ground lead leaves the probe's collar near the tip, under the finger guard, towards the ground post and down
			var gl := _route("gnd%d" % ch, col, (-tow + Vector3(0, -0.3, 0)).normalized(), gp + tow * 0.004, (tow + Vector3(0, 0.3, 0)).normalized(), 0.0007, 1.1, 0.0, top + rot.call(Vector3(0.006, 0.0145, 0.024)))
			var gm: MeshInstance3D = gm_old
			if gm == null:
				gm = MeshKit.add(self, _lead_tube(gl, 0.0007, 6), MeshKit.m("black_plastic"))
				gm.set_meta(CableRoute.META_CABLE, true)
				var gc0 := MeshKit.add(gm, MeshKit.rounded_box(Vector3(0.007, 0.002, 0.0025), 0.0006), MeshKit.m("black_plastic"), gp)
				gc0.set_meta(CableRoute.META_NONE, true)
			else: gm.visible = true   # kept: the rope redraws it
			var gc := gm.get_child(0) as Node3D
			gc.position = gp; gc.rotation.y = atan2(-tow.z, tow.x)
			_rope_bind("gnd%d" % ch, gm, 0.0007, 6)
			node.set_meta("gnd", gm); gdone = true; break
	if not gdone and gm_old != null: gm_old.queue_free(); node.remove_meta("gnd")
	if ch == 1: probe_cable = cable
	else: probe2_cable = cable

const TRAY_ROOM := 0.015  ## ... and a lean whose cable turns back on itself needs this much tray beside its tail for the turn (W2)
const TRAY_OUT := 0.010   ## a probe's tail stands out over a gadget's tray wall by at most this (W2), but on the scope's side
var _lead_sig := ""
func _meter_leads() -> void:
	var sig := "%s|%s|%s" % [str(backend.probes.get("red", null)), str(backend.probes.get("black", null)), _lead_route_sig]
	if sig == _lead_sig: return
	_lead_sig = sig
	for k in meter_leads: if is_instance_valid(meter_leads[k]): meter_leads[k].queue_free()
	meter_leads.clear()
	for k in ["red", "black"]: if _ropes.has(k): (_ropes[k] as Rope).seen = false
	if board == null or dmm == null: return
	for which in ["red", "black"]:
		var pad = backend.probes.get(which, null)
		if pad == null: continue
		var n := Node3D.new(); add_child(n); meter_leads[which] = n; n.set_meta(CableRoute.META_CABLE, true)
		var top := board.pad_world(int(pad[0]), int(pad[1]))
		var col := Color(0.62, 0.07, 0.05) if which == "red" else Color(0.04, 0.04, 0.045)
		var m := MeshKit.mat(col, 0.45, 0.0, {"clearcoat": 0.3})
		var lean := Vector3(0.004, 0.012, 0.03)   # the pen leans towards the player; a pad close to the front wall leans it the other way (its tail is over the board, not the rim)
		if not _rim.is_empty() and top.z + 0.03 > (_rim.inner as AABB).end.z - 0.008: lean.z = -0.03
		var pen := MeshKit.add(n, MeshKit.tube(PackedVector3Array([top + Vector3(0, 0.002, 0), top + lean]), 0.0017, 12), m)
		pen.set_meta(CableRoute.META_NONE, true)   # the probe pen itself: a tool held on the pad, not a wire
		var k := 0 if which == "red" else 1
		var jack: Vector3 = _call(dmm, "jack_world", [k]) if dmm.has_method("jack_world") else dmm.global_position + dmm.global_transform.basis * Vector3(-0.02 if which == "red" else 0.02, 0.02, 0.06)
		var jd: Vector3 = _call(dmm, "jack_dir") if dmm.has_method("jack_dir") else dmm.global_transform.basis.z
		var tail := top + lean
		var mlead := MeshKit.add(n, _lead_tube(_route(which, tail, Vector3(0.004, 0.010, 0.028 * signf(lean.z)), jack, jd, 0.0011, 1.1, 0.004 if which == "red" else -0.004), 0.0011), m)
		_rope_bind(which, mlead, 0.0011)
	for k in ["red", "black"]: if _ropes.has(k) and not (_ropes[k] as Rope).seen: _rope_drop(k)

func _catenary(a: Vector3, b: Vector3, sag: float, n := 24) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		p.y = maxf(0.004, p.y - sag * 4.0 * t * (1.0 - t))
		out.append(p)
	return out

## 0.7: the bench's solids for the lead router (CableRoute.collect), once per frame; `skip`: nodes left out (the lead being built).
var _solids: Array = []
var _solids_at := -1
var _routed := {}   ## lead key -> [line, radius, AABB, chunks] (CableRoute.prior_of): a lead routed later crosses over the leads already there
var _grid := {}          ## CableRoute.grid_of(_solids), built when a lead first needs it after the solids were collected
var _dirty_floor := -1   ## a lead laid before this generation is stale
var _route_ver := {}     ## lead key -> how often its line changed (the leads after it read it)
var route_usec := 0      ## routing time since the last reset (route_all_cold, route_probe_drag)
var route_runs := 0      ## leads actually routed (cache misses) since the last reset
func solids(skip: Array = [], _except_key := "") -> Array:
	var f := Engine.get_process_frames()
	if f != _solids_at or _solids.is_empty():
		_solids_at = f
		# 0.7 (W6): the bench's still solids are collected (and indexed) only when the bench changed; the probe bodies, which follow the
		# pointer while a probe is dragged, every time
		if not _static_ok or _static.is_empty():
			_bin.append_array([_static, _grid, _grid_out, _grid_in])   # (the old index is freed on a worker, see _bin)
			if _bin.size() > BIN_MAX and _rope_gid < 0: _bin.clear()
			var dyn_nodes: Array = [cables_root]
			for pn in [probe_node, probe2_node]: if pn != null: dyn_nodes.append(pn)
			_static = CableRoute.collect(self, dyn_nodes)
			# the board's jumpers are solids for the off-board leads (a lead lies over them, not through them)
			if board != null:
				for k in wires3d:
					if is_instance_valid(wires3d[k]):
						for bb in (wires3d[k] as Wire3D).seg_boxes(): _static.append(CableRoute.world_box(board.global_transform * bb, "wire " + str(k)))
			_grid = CableRoute.grid_of(_static)
			_rim_colliders()
			_grid["hint"] = _route_hint()
			_mark_dirty()
			_static_ok = true
		var dyn: Array = []
		for pn in [probe_node, probe2_node]:
			if pn != null and is_instance_valid(pn) and (pn as Node3D).is_visible_in_tree(): dyn.append_array(CableRoute.collect(pn))
		var changed := dyn.size() != _dyn.size()
		if not changed:
			for i in dyn.size(): if dyn[i][0] != _dyn[i][0]: changed = true; break
		if changed:
			_gen += 1
			for sl in _dyn: _dirty.append([_gen, sl[0]])
			for sl in dyn: _dirty.append([_gen, sl[0]])
		_dyn = dyn
		_grid["x"] = dyn
		if not _grid_out.is_empty(): _grid_out["x"] = dyn; _grid_in["x"] = dyn   # a probe's body is a solid on both sides of the rim
		_solids = _static + dyn
	return _solids if skip.is_empty() else CableRoute.collect(self, [cables_root] + skip)

## 12-06 (art director's lead list): what the lead curves need to know about the bench besides its solids, read from the grid's "hint" by
## LeadCurve: {case: Rect2, the footprint of the case or tray the leads from the instruments cross into; case_top; frame_lo, frame_hi:
## per row of the plan grid (LeadCurve.BZ0, CELL) the x range of the mat that the work view shows at every window shape the frame flows
## hold, less a margin}. Nothing here changes while the bench stands still, so the same bench always gives the same curves.
const FRAME_ASPECTS := [16.0 / 9.0, 16.0 / 10.0]
const FRAME_MARGIN := Vector2(0.94, 0.78)   ## the share of the frame's half width kept, and the lowest screen y (above the control bar)
func _route_hint() -> Dictionary:
	var h := {}
	if mode != "job" or case_node == null or not is_instance_valid(case_node) or board == null: return h
	var box := AABB(); var have := false
	if not _rim.is_empty(): box = _rim.outer; have = true
	elif case_node.has_method("tray_box"):
		var tb = case_node.tray_box()
		if tb is AABB: box = tb; have = true
	if have:
		h["case"] = Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		h["case_top"] = box.end.y
	var rows := LeadCurve.BNZ
	var lo := PackedFloat32Array(); lo.resize(rows); lo.fill(-INF)
	var hi := PackedFloat32Array(); hi.resize(rows); hi.fill(INF)
	var y_mat := CableRoute.FLOOR + 0.002
	for asp in FRAME_ASPECTS:
		var pose: Array = work_view_pose(asp)
		var pos: Vector3 = (pose[0] as Vector3) + Vector3(0, 0, float(pose[3])).rotated(Vector3.RIGHT, float(pose[2])).rotated(Vector3.UP, float(pose[1]))
		var bs := Basis.looking_at((pose[0] as Vector3) - pos, Vector3.UP)
		var f := 1.0 / tan(deg_to_rad(cam.fov * 0.5))
		var poly := PackedVector2Array()
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var sx: float = c.x * FRAME_MARGIN.x
			var sy: float = -FRAME_MARGIN.y if c.y < 0.0 else 0.97
			var ray := (bs * Vector3(sx * asp / f, sy / f, -1.0)).normalized()
			if ray.y > -0.02: ray = Vector3(ray.x, -0.02, ray.z).normalized()   # (a ray at the horizon meets the mat far away)
			var t := (y_mat - pos.y) / ray.y
			var q := pos + ray * t
			poly.append(Vector2(q.x, q.z))
		for r in rows:
			var zc := LeadCurve.BZ0 + (float(r) + 0.5) * LeadCurve.CELL
			var xa := INF; var xb := -INF
			for i in 4:
				var p0 := poly[i]; var p1 := poly[(i + 1) % 4]
				if (p0.y - zc) * (p1.y - zc) > 0.0 or is_equal_approx(p0.y, p1.y): continue
				var xx := p0.x + (p1.x - p0.x) * (zc - p0.y) / (p1.y - p0.y)
				xa = minf(xa, xx); xb = maxf(xb, xx)
			if xa > xb: lo[r] = INF; hi[r] = -INF
			else: lo[r] = maxf(lo[r], xa); hi[r] = minf(hi[r], xb)
	h["frame_lo"] = lo; h["frame_hi"] = hi
	return h

## 0.7 (W1): the case's rim and the two sets of colliders of a guided lead (RimGuide); {} when the bench has no case with a rim
var _rim := {}
var _grid_out := {}
var _grid_in := {}
var _rim_sig := 0
func _rim_colliders() -> void:
	_rim = {}; _grid_out = {}; _grid_in = {}; _rim_sig = 0
	if case_node == null or not is_instance_valid(case_node) or mode != "job": return
	_rim = case_node.rim_info()
	if _rim.is_empty(): return
	_rim_sig = hash([(_rim.outer as AABB).position, (_rim.outer as AABB).size, float(_rim.top)])
	var sp := RimGuide.split(_rim, _static)
	_grid_out = CableRoute.grid_of(sp[0]); _grid_in = CableRoute.grid_of(sp[1])

var _static: Array = []   ## the still solids (everything but the probe bodies), indexed in _grid
var _static_ok := false
var _static_sig := ""
var _dyn: Array = []      ## the probe bodies' solids, checked besides the grid

## 0.7 (W6): what changed since the last collect, as boxes (a solid moved, came or went). A cached lead is kept unless one of these boxes
## comes near it, so a moved probe rebuilds only the leads near the probe's old and new place.
var _solid_map := {}        ## solid name (with its count) -> its world AABB, at the last collect
var _dirty: Array = []      ## [generation, AABB] since the oldest cached lead
var _gen := 0
func _mark_dirty() -> void:
	_gen += 1
	var m := {}
	for sl in _static:
		var k := str(sl[1])
		var j := 0
		while m.has(k + "#" + str(j)): j += 1
		m[k + "#" + str(j)] = sl[0]
	if _dirty.size() > 300: _dirty.clear(); _dirty_floor = _gen   # too much changed: every lead laid before now is laid again
	for k in m:
		if not _solid_map.has(k): _dirty.append([_gen, m[k]])
		elif _solid_map[k] != m[k]: _dirty.append([_gen, m[k]]); _dirty.append([_gen, _solid_map[k]])
	for k in _solid_map: if not m.has(k): _dirty.append([_gen, _solid_map[k]])
	_solid_map = m

## the fixed order the leads are laid in (and built in, sync_board): each lead crosses over the ones before it
static func _route_rank(key: String) -> int:
	# the leads that stay put first, the probes' leads last: a probe dragged over the board rebuilds only its own cable and ground lead
	match key:
		"lead_parked": return 40
		"red": return 50
		"black": return 51
		"gnd1": return 60
		"gnd2": return 61
		"probe1": return 70
		"probe2": return 71
	return 10 + int(key.trim_prefix("lead")) if key.begins_with("lead") else 99

## 0.7 (W1, W2, W6): a lead is a Rope. CableRoute.route makes its first guess when the rope is born (a frame or two after the bench
## asks for it, a couple of births per frame); the rope then settles a few iterations a frame until it lies still, and is frozen and
## kept until an end, a solid near it or a lead laid before it changes. A moved probe keeps its cable's shape and the rope follows.
## `_route` returns the rope's drawn line as it is now; the lead's mesh is bound (`_rope_bind`) and redrawn by `_rope_tick` while it moves.
var _ropes := {}            ## lead key -> Rope
var _rope_order: Array = [] ## the keys in the fixed lay order (_route_rank)
var _rope_binds := {}       ## lead key -> [MeshInstance3D or null, radius, sides, Callable or null]
## 12-06: the clock of the wire-work rows (wire_us, wire_max_us, route_usec). The flow sets `wire_cpu_clock`: the main thread's own CPU time
## (/proc/thread-self/schedstat, ns on the CPU), so a loaded machine that takes the core away for 40 ms does not count as 40 ms of wire work; the same
## budgets (2 / 3 ms) then measure what the code spends, not what the machine does. The game keeps the wall clock (no file read per call).
static var wire_cpu_clock := false
static func _wnow() -> int:
	if wire_cpu_clock:
		var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
		if f != null:
			var t := f.get_line().split(" ")
			if t.size() >= 1 and str(t[0]).is_valid_int(): return int(int(t[0]) / 1000)
	return Time.get_ticks_usec()
var wire_us := 0            ## wire work (routing, ropes, lead meshes) in the frame being processed
var wire_max_us := 0        ## the most any frame spent on wire work since the flow reset it
var rope_rest_frames := -1  ## frames from the last bench lay-out until every rope was at rest (-1: not yet)
var _rope_since := -1
const ROPE_BIRTHS := 1      ## constructive routes per frame
const ROPE_ITERS := 16      ## rope iterations per call
const ROPE_WORK := 900      ## point-iterations per frame, all ropes
var lead_ends := {}          ## lead key -> [a, b]: the ends the bench last asked for (the drawn lead reaches them; tests/look2_wires_flow, Q37)
func _route(key: String, a: Vector3, da: Vector3, b: Vector3, db: Vector3, r: float, slack: float, lateral := 0.0, body := Vector3.INF) -> PackedVector3Array:
	var t0 := _wnow()
	lead_ends[key] = [a, b]
	if _rope_gid >= 0:
		# a batch is running on the worker threads: nothing here touches the ropes meanwhile (and nothing waits for them); the call is
		# replayed, with the latest ends, when the batch is published. Until then the lead keeps the line it was last drawn with.
		_route_pending[key] = [a, da, b, db, r, slack, lateral, body]
		var rp0: Rope = _ropes.get(key, null)
		if rp0 != null: rp0.seen = true
		route_usec += _wnow() - t0
		return _last_line.get(key, PackedVector3Array([a, b]))
	if _static_ok == false or _solids_at < 0:   # the rim colliders come with the bench's solids (collecting them is counted apart from the wire work)
		var tcs := _wnow(); solids(); _collect_acc += _wnow() - tcs
	var rank := _route_rank(key)
	var hp := hash([key, snappedf(r, 1e-5), snappedf(slack, 1e-4), snappedf(lateral, 1e-5), _rim_sig])   # (the case's rim: a lead guided on another case, or on none, is laid again) the leads laid before it are the rope's business (it keeps off them)
	var he := hash([a.snapped(Vector3.ONE * 1e-5), da.snapped(Vector3.ONE * 1e-4), b.snapped(Vector3.ONE * 1e-5), db.snapped(Vector3.ONE * 1e-4)])
	var rp: Rope = _ropes.get(key, null)
	if rp != null and (rp.hp != hp or not _rope_fresh(rp)): rp = null
	if rp != null and rp.he != he:
		# the ends moved (a probe dragged): the rope follows if it was a small move, else it is laid again
		var gd := _guide_ends(a, b)
		var ch: Dictionary = RimGuide.choose(_rim, gd[0], gd[1], rp.g_wall) if not gd.is_empty() else {}
		var same_guide := (rp.g_wall >= 0) == (not gd.is_empty()) and (gd.is_empty() or (int(ch.wall) == rp.g_wall and bool(gd[2]) == rp.a_out))
		if rp.born and same_guide and a.distance_to(rp.a) < 0.06 and b.distance_to(rp.b) < 0.06 and absf(a.distance_to(b) - rp.a.distance_to(rp.b)) < 0.06:
			rp.retarget(a, da, b, db, [] if Rope.CURVE else _rope_near(a, b, r, rp)); rp.he = he; _rope_wake_after(rp)   # (Rope.CURVE: the curve is built again on the worker; the solids near the ends are not read, and looking them up was 0.1 ms a frame per moved lead)
			if not gd.is_empty(): _guides[key]["s"] = float(ch.s); _guides_pack()
		elif not rp.born and same_guide:
			rp.set_ends(a, da, b, db); rp.he = he; rp.ver += 1
			if not gd.is_empty(): _guides[key]["s"] = float(ch.s); _guides_pack()
		else:
			# Q37 (12-01): moved more than 6 cm or onto another rim guide: laid again. (This `else` was on the line above, after a one-line
			# `if`, and bound to that `if`: such a lead kept its old ends.) Its old line stays on show, carried to the new ends, until it is born
			_let_go(rp); rp = null
	if rp == null:
		rp = Rope.new(key, r, slack, lateral, body)
		rp.rank = rank; rp.hp = hp; rp.he = he
		rp.set_ends(a, da, b, db)
		var kind := key.rstrip("0123456789")
		match kind:
			"probe": rp.stiff = 0.06; rp.min_r = 0.045; rp.reach = true
			"gnd": rp.stiff = 0.03; rp.min_r = 0.011; rp.reach = false
			"red", "black": rp.stiff = 0.04; rp.min_r = 0.02; rp.reach = true
			"lead_parked": rp.stiff = 0.05; rp.min_r = 0.025; rp.reach = false
			_: rp.stiff = 0.04; rp.min_r = 0.016; rp.reach = true
		_ropes[key] = rp; _rope_order.clear()
		_route_ver[key] = int(_route_ver.get(key, 0)) + 1
		_routed.erase(key); _guides.erase(key); _last_line.erase(key)
		var gd2 := _guide_ends(a, b)
		if not gd2.is_empty():
			var ch2: Dictionary = RimGuide.choose(_rim, gd2[0], gd2[1])
			var wl: Dictionary = RimGuide.walls(_rim)[int(ch2.wall)]
			rp.g_wall = int(ch2.wall); rp.g_p0 = wl.a; rp.g_u = wl.u; rp.g_n = wl.n; rp.g_top = float(_rim.top); rp.g_s0 = float(ch2.s); rp.a_out = bool(gd2[2])
			rp.g_lo = float(ch2.s); rp.g_hi = float(ch2.s)
			_guides[key] = {"key": key, "wall": rp.g_wall, "s": float(ch2.s), "r": r}
			_guides_pack()
		_rope_since = Engine.get_process_frames(); rope_rest_frames = -1
	rp.seen = true
	route_usec += _wnow() - t0
	_last_ctrl = rp.n
	return rp.line if rp.born else PackedVector3Array([a, b])

var _collect_acc := 0       ## microseconds spent collecting the bench's solids inside _route (taken off the frame's wire work)
var _route_pending := {}   ## lead key -> the arguments of a _route call made while a batch was running
var _last_line := {}       ## lead key -> the line it was last published with
var _guides := {}          ## lead key -> {key, wall, s (the ideal place on the wall's edge), r}

## [the end outside the case, the end inside it, the first end is the outside one] for a lead that crosses the rim, else []
func _guide_ends(a: Vector3, b: Vector3) -> Array:
	if _rim.is_empty(): return []
	var ao := RimGuide.over(_rim, a); var bo := RimGuide.over(_rim, b)
	if ao == bo: return []
	return [b, a, false] if ao else [a, b, true]

## the guides of the leads on a wall are spread along it (RimGuide.pack); a rope that is already laid and whose window moved is set going again
func _guides_pack() -> void:
	var gs: Array = []
	for k in _guides: if _ropes.has(k): gs.append(_guides[k])
	var res := RimGuide.pack(_rim, gs)
	for k in res:
		var rp: Rope = _ropes[k]
		var w: Array = res[k]
		var moved := absf(rp.g_lo - float(w[0])) > 0.0005 or absf(rp.g_hi - float(w[1])) > 0.0005
		rp.g_lo = float(w[0]); rp.g_hi = float(w[1])
		if not rp.born: rp.g_s0 = float(w[2])
		elif moved: rp.rest = false; rp.capped = false; rp.iters = 0; rp.calm = 0; rp.hist = []; rp.ver += 1

## a rope laid before a solid near it changed is laid again (a probe's own cable and ground lead follow their probe instead)
func _rope_fresh(rp: Rope) -> bool:
	if rp.born and rp.gen < _dirty_floor and not rp.key.begins_with("probe") and not rp.key.begins_with("gnd"): return false
	if not rp.born or rp.key.begins_with("probe") or rp.key.begins_with("gnd") or not _routed.has(rp.key): return true
	var near: AABB = rp.bb.grow(0.01)
	for d in _dirty:
		if int(d[0]) <= rp.gen or not (d[1] as AABB).intersects(near): continue
		var dbx: AABB = (d[1] as AABB).grow(0.01)
		for ch in _routed[rp.key][3]:
			if (ch[0] as AABB).intersects(dbx): return false
	return true

func _rope_near(a: Vector3, b: Vector3, r: float, rp: Rope = null) -> Array:
	var ga := _grid; var gb := _grid
	if rp != null and rp.g_wall >= 0: ga = _grid_out if rp.a_out else _grid_in; gb = _grid_in if rp.a_out else _grid_out
	var near := CableRoute.cands_of(ga, a, r + 0.004)
	near.append_array(CableRoute.cands_of(gb, b, r + 0.004))
	return near

## a lead's mesh: redrawn whenever its rope moves. `extra` is called with the line too (the scope's parked cable keeps its own mesh)
func _rope_bind(key: String, mi: MeshInstance3D, r: float, sides := 8, extra := Callable()) -> void:
	var old: Array = _rope_binds.get(key, [])
	var same: bool = not old.is_empty() and mi != null and old[0] == mi
	_rope_binds[key] = [mi, r, sides, extra, int(old[4]) if same else -1]   # [4]: the publication of the rope this mesh shows
	var rp: Rope = _ropes.get(key, null)
	# 12-01 (hand play: the meter leads vanished for a moment when the probe was moved far): a lead laid again with the same two ends
	# keeps showing its old line until the new one is born, also on the new mesh the bench lay-out gives it (only a lead whose ends
	# moved is hidden while it is laid)
	var keep := false
	if mi != null and rp != null and not rp.born and not old.is_empty() and old[0] != null and is_instance_valid(old[0]):
		var om := old[0] as MeshInstance3D
		if om.visible and _drawn_ends_are(om, rp):
			keep = true
			if not same: mi.mesh = om.mesh
		elif om.visible and om.mesh != null and om.mesh.has_meta("path") and (om.mesh.get_meta("path") as PackedVector3Array).size() >= 2:
			# 12-01 (Q36): a lead whose end was moved (a probe or a meter lead put somewhere else) keeps its old line until the new curve is
			# born, with the moved end carried to where the tip now is (the line is stretched, each point by its share of the way along)
			keep = true
			mi.mesh = _carried(om.mesh, rp.a, rp.b, r, sides)
	if _rope_gid >= 0:   # a batch is in the air: its ropes are not read now, the mesh is shown when the batch is published
		_bind_pending[key] = true
		if mi != null and not same: mi.visible = keep
		_ends_follow(key, mi, r, sides)
		return
	if mi != null: mi.visible = (rp != null and rp.born) or keep
	if rp != null and rp.born and (not same or rp.pubs != int(old[4])): _rope_apply(rp)
	_ends_follow(key, mi, r, sides)

## Q37 (12-01): a drawn lead whose ends are not where the bench last asked for them (a probe dragged while its rope's new line is worked out on
## the threads, or laid again after a far move) shows its line carried to those ends (_carried, at most 14 points) until the rope publishes
## a line that ends there: the cable stays on the probe's tip on every frame.
func _ends_follow(key: String, mi: MeshInstance3D, r: float, sides: int) -> void:
	if mi == null or not is_instance_valid(mi) or not mi.visible or mi.mesh == null or not mi.mesh.has_meta("path") or not lead_ends.has(key): return
	var ln: PackedVector3Array = mi.mesh.get_meta("path")
	if ln.size() < 2: return
	var w: Array = lead_ends[key]
	if ln[0].distance_to(w[0]) < 0.0005 and ln[ln.size() - 1].distance_to(w[1]) < 0.0005: return
	mi.mesh = _carried(mi.mesh, w[0], w[1], r, sides)

## the line a mesh shows, with its two ends carried to `a` and `b` (the rope's new ends, or the ones the bench last asked for): a point `s` of the way along the line moves by the
## share (1 - s) of the first end's shift and s of the last end's. A stand-in for the lead while its new curve is laid.
func _carried(old_mesh: Mesh, a: Vector3, b: Vector3, r: float, sides: int) -> ArrayMesh:
	var ln: PackedVector3Array = old_mesh.get_meta("path")
	var n := ln.size()
	var cum := PackedFloat32Array(); cum.resize(n)
	for i in range(1, n): cum[i] = cum[i - 1] + ln[i].distance_to(ln[i - 1])
	var total := maxf(cum[n - 1], 1e-6)
	var d0 := a - ln[0]; var d1 := b - ln[n - 1]
	# a stand-in for a few frames: at most 14 points on 6 sides keep it cheap on the main thread (a probe dragged over pins builds one per step)
	var step := maxi(1, int(ceil(float(n - 1) / 13.0)))
	var out := PackedVector3Array()
	var i := 0
	while true:
		var t := cum[i] / total
		out.append(ln[i] + d0 * (1.0 - t) + d1 * t)
		if i == n - 1: break
		i = mini(i + step, n - 1)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Rope.tube_arrays(out, r, mini(sides, 6)))
	am.set_meta("path", out); am.set_meta("radius", r); am.set_meta("rope", old_mesh.get_meta("rope", 0))
	return am

## the mesh shows a line from the rope's own `a` to its `b` (within a millimetre)
func _drawn_ends_are(mi: MeshInstance3D, rp: Rope) -> bool:
	if mi.mesh == null or not mi.mesh.has_meta("path"): return false
	var ln: PackedVector3Array = mi.mesh.get_meta("path")
	return ln.size() >= 2 and ln[0].distance_to(rp.a) < 0.001 and ln[ln.size() - 1].distance_to(rp.b) < 0.001

var _bind_pending := {}   ## lead key -> a mesh was bound to it while a batch was in the air
func _rope_apply(rp: Rope) -> void:
	var bd: Array = _rope_binds.get(rp.key, [])
	if bd.is_empty() or rp.line.size() < 2: return
	bd[4] = rp.pubs
	var mi = bd[0]
	if mi != null and is_instance_valid(mi):
		var am := ArrayMesh.new()
		var arr: Array = rp.arrays if not rp.arrays.is_empty() and rp.sides == int(bd[2]) else Rope.tube_arrays(rp.line, float(bd[1]), int(bd[2]))
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.set_meta("path", rp.line); am.set_meta("radius", float(bd[1])); am.set_meta("rope", rp.n)
		(mi as MeshInstance3D).mesh = am
		(mi as MeshInstance3D).visible = true
		_ends_follow(rp.key, mi, float(bd[1]), int(bd[2]))   # a line from a batch that took older ends (the latest are asked again after it)
	if (bd[3] as Callable).is_valid(): (bd[3] as Callable).call(rp.line, rp.n)

func _rope_drop(key: String) -> void:
	lead_ends.erase(key)
	if _ropes.has(key): _let_go(_ropes[key])
	_ropes.erase(key); _rope_binds.erase(key); _routed.erase(key); _rope_order.clear(); _route_pending.erase(key); _last_line.erase(key); _bind_pending.erase(key)
	if _guides.erase(key) and not _rim.is_empty(): _guides_pack()

## ropes laid after `rp` and near it are set moving again (they are pushed away from what lies before them)
func _rope_wake_after(rp: Rope) -> void:
	for k in _rope_sorted():
		var o: Rope = _ropes[k]
		# (Rope.CURVE: a lead still on its way to an older curve is asked again too, or it would come to rest on a curve built round the old one)
		if o.rank > rp.rank and o.born and (o.rest or Rope.CURVE) and o.bb.intersects(rp.bb.grow(0.012)): o.rest = false; o.iters = 0; o.calm = 0

func _rope_sorted() -> Array:
	if _rope_order.is_empty() and not _ropes.is_empty():
		_rope_order = _ropes.keys()
		_rope_order.sort_custom(func(x, y): return _route_rank(x) < _route_rank(y) or (_route_rank(x) == _route_rank(y) and str(x) < str(y)))
	return _rope_order

func ropes_busy() -> int:
	_rope_collect()
	var c := 1 if _rope_gid >= 0 or not _route_pending.is_empty() else 0
	for k in _ropes: if not (_ropes[k] as Rope).born or not (_ropes[k] as Rope).rest or not (_ropes[k] as Rope).polished: c += 1
	return c

var _rope_gid := -1
var _rope_jobs: Array = []
## Q37 (12-01): what a rope or the bench lets go of (grid snapshots, solids, priors) is put here and freed by the next rope batch on a worker.
## Freeing an old grid when a rope was given a new snapshot took 1.3 ms of a drag frame on 5-1. Bounded: over BIN_MAX entries with no batch
## to take them, they are freed here (a bench that changes while every lead is at rest).
var _bin: Array = []
const BIN_MAX := 64
func _let_go(rp: Rope) -> void:
	_bin.append_array([rp.in_grid, rp.in_grid_out, rp.in_grid_in, rp.in_solids, rp.in_prior, rp.in_segs])
	if _bin.size() > BIN_MAX and _rope_gid < 0: _bin.clear()
var collect_us := 0         ## the bench's solids collected (once per change of the bench): counted apart from the wire work

## 0.7 (B): the frame never waits for the rope threads. A batch is launched when none is running, solved on worker threads from a
## snapshot of its inputs, and published (meshes, lines) by the first frame that finds it complete. A frame that finds it still running
## does nothing with the ropes and shows the line of the last completed solve (nothing touches a rope while it is in the air: `_route`
## queues its calls, the tick launches nothing). `rope_sync` (the flows' audits) solves the same batch on the main thread in the same
## frame, which gives the same result every run.
var rope_sync := false
var rope_blocking_waits := 0   ## how often something waited for a batch that was not complete: only teardown and tests do, so 0 in play

## Publish the batch the workers have finished; do nothing if it is still running.
func _rope_collect() -> void:
	if _rope_gid < 0: return
	if not WorkerThreadPool.is_group_task_completed(_rope_gid): return
	WorkerThreadPool.wait_for_group_task_completion(_rope_gid)   # complete: this only releases the task, it does not block
	_rope_gid = -1
	_rope_publish()

var _rope_teardown := false   ## set by _exit_tree: _rope_finish waits for the batch but publishes nothing
## Wait for the running batch and publish it. Not for the frame path: teardown, and the tests' hooks that need a settled state.
func _rope_finish() -> void:
	if _rope_gid < 0: return
	if not WorkerThreadPool.is_group_task_completed(_rope_gid): rope_blocking_waits += 1
	WorkerThreadPool.wait_for_group_task_completion(_rope_gid)
	_rope_gid = -1
	if _rope_teardown: return   # the scene is leaving the tree; publishing routes against it (the 1464 teardown errors)
	_rope_publish()

func _rope_publish() -> void:
	var t0 := _wnow()
	for rp in _rope_jobs:
		if _ropes.get(rp.key, null) != rp: continue
		if not rp.born: continue
		if rp.in_ver != rp.ver: continue   # its inputs changed after the batch took them: the result is dropped
		_last_line[rp.key] = rp.line
		rp.pubs += 1
		if Rope.CURVE:   # the leads laid after it keep off its rest curve (not off where it is on its way there), and are asked again when it changes
			if rp.tgt_changed: _routed[rp.key] = rp.tgt_prior if not rp.tgt_prior.is_empty() else CableRoute.prior_of(rp.tgt_line, rp.r)
			_rope_apply(rp)
			if rp.tgt_changed:
				if wire_preview != null: _preview_stale = true   # the wire being drawn hopped over where this lead was: it is drawn again below
				rp.tgt_changed = false; _rope_wake_after(rp)
			continue
		_routed[rp.key] = CableRoute.prior_of(rp.line, rp.r)
		_rope_apply(rp)
		if rp.motion > 0.0005 or rp.iters == 0: _rope_wake_after(rp)
		elif rp.polished and not rp.pub_pol: _rope_wake_after(rp)   # its line was faired and polished at rest: the leads laid after it are asked again
		rp.pub_pol = rp.polished
	_rope_jobs = []
	if _preview_stale and wire_preview != null and wire_from.x >= 0 and tool == "wire" and _preview_pad.x >= 0: preview_wire_to(_preview_pad)
	_preview_stale = false
	for k in _bind_pending:   # meshes bound while the batch ran, to ropes the batch did not touch
		var rb: Rope = _ropes.get(k, null)
		if rb != null and rb.born and rb.line.size() >= 2 and _rope_binds.has(k): _rope_apply(rb)
	_bind_pending = {}
	wire_us += _wnow() - t0
	if not _route_pending.is_empty():   # what was asked while the batch ran
		var pend := _route_pending
		_route_pending = {}
		for k in pend:
			var q: Array = pend[k]
			_route(k, q[0], q[1], q[2], q[3], q[4], q[5], q[6], q[7])

## Every frame: the first guess of one unborn rope (the next in the lay order), then every rope that is not at rest is given a few
## iterations on the worker threads (fixed order, fixed counts, a snapshot of the leads laid before it).
func _rope_tick() -> void:
	if _ropes.is_empty() or _rope_gid >= 0: return
	var order := _rope_sorted()
	var busy := false
	for k in order:
		if not (_ropes[k] as Rope).born or not (_ropes[k] as Rope).rest or not (_ropes[k] as Rope).polished: busy = true; break
	if not busy:
		if _rope_since >= 0 and rope_rest_frames < 0: rope_rest_frames = Engine.get_process_frames() - _rope_since
		return
	var tc := _wnow()
	solids()
	collect_us = _wnow() - tc
	var t0 := _wnow()
	var births := 0
	var jobs: Array = []
	var snap := _grid.duplicate()   # the dynamic solids are replaced, never changed in place, so a shallow copy is a snapshot
	var snap_out := _grid_out.duplicate(); var snap_in := _grid_in.duplicate()
	for k in order:
		var rp: Rope = _ropes[k]
		if not rp.born:
			if births >= ROPE_BIRTHS: break
			births += 1
			var cor := AABB(rp.a, Vector3.ZERO).expand(rp.b).grow(maxf(0.06, rp.a.distance_to(rp.b) * 0.4)); cor.size.y += 0.25
			var prior: Array = []
			if Rope.CURVE: prior = _curve_priors(rp)   # the rest curve keeps off every lead laid before it, wherever its route goes
			else:
				for kk in _routed: if _route_rank(kk) < rp.rank and (_routed[kk][2] as AABB).intersects(cor): prior.append(_routed[kk])
			_let_go(rp)
			rp.in_solids = _solids; rp.in_prior = prior; rp.in_grid = snap
			rp.birth_job = true; rp.gen = _gen
			rp.sides = int((_rope_binds.get(rp.key, [null, 0.0, 8])[2]))
			jobs.append(rp)
		elif not rp.rest: _let_go(rp); jobs.append(rp)
		elif not rp.polished and Engine.get_process_frames() - _probe_move_frame >= POLISH_STILL: _let_go(rp); rp.in_grid = snap; jobs.append(rp)   # at rest: its drawn line is polished, once the hand is still
	if not jobs.is_empty():
		for rp in jobs:
			rp.in_grid_out = snap_out; rp.in_grid_in = snap_in
			rp.in_ver = rp.ver
			if rp.birth_job: continue
			rp.in_grid = snap; rp.in_segs = _rope_priors(rp) if not Rope.CURVE else []
			if Rope.CURVE: rp.in_prior = _curve_priors(rp)
			var sg := 0
			for kk in _rope_sorted():
				if kk == rp.key: break
				sg = hash([sg, (_ropes[kk] as Rope).moves, (_ropes[kk] as Rope).born])
			rp.in_sig = sg
			rp.sides = int((_rope_binds.get(rp.key, [null, 0.0, 8])[2]))
		_rope_jobs = jobs
		var bin := _bin
		_bin = []
		if rope_sync:
			for rp in jobs: (rp as Rope).work(ROPE_ITERS)
			bin.clear()
			_rope_publish()
		else:
			var task := func(i: int) -> void:
				if i == 0: bin.clear()   # what the ropes let go of (nothing in this batch reads it)
				(jobs[i] as Rope).work(ROPE_ITERS)
			_rope_gid = WorkerThreadPool.add_group_task(task, jobs.size(), -1, false, "ropes")
	wire_us += _wnow() - t0

## (Rope.CURVE) the rest curves of every lead laid before `rp` (CableRoute.prior_of), in the lay order
func _curve_priors(rp: Rope) -> Array:
	var out: Array = []
	for k in _rope_sorted():
		if k == rp.key: break
		if _routed.has(k) and _route_rank(k) < rp.rank: out.append(_routed[k])
	return out

## [p, q, radius] of every segment of the born ropes laid before `rp` that lie near it
func _rope_priors(rp: Rope) -> Array:
	var segs: Array = []
	var box := rp.bb.grow(2.5 * Rope.look_ahead(ROPE_ITERS) + rp.r)   # the rope may move a few centimetres in one call
	var rch := Rope.look_ahead(ROPE_ITERS)
	for k in _rope_sorted():
		var o: Rope = _ropes[k]
		if o == rp: break
		if not o.born or not o.bb.intersects(box): continue
		var ln := o.line
		var st := 2
		for i in range(0, ln.size() - st, st):
			var p := ln[i]; var q := ln[mini(i + st, ln.size() - 1)]
			if box.has_point(p) or box.has_point(q): segs.append([p, q, o.r, (p + q) * 0.5, 0.5 * p.distance_to(q) + o.r + rp.r + Rope.GAP + rch])
	return segs

var _last_ctrl := 0
var _clip_meshes: Array = []
## a lead's tube (the rope's drawn line); its mesh carries how many points the rope has (tests/look2_wires_flow checks it)
func _lead_tube(line: PackedVector3Array, r: float, sides := 8) -> Mesh:
	# the mesh a lead is bound with is replaced by the rope's own arrays at once (_rope_bind), so only its two ends are built here (W6: a
	# bench lay-out re-binds every lead, and a whole tube per lead was most of its cost)
	var m := Rope.tube(PackedVector3Array([line[0], line[line.size() - 1]]) if line.size() > 2 else line, r, sides)
	m.set_meta("rope", _last_ctrl)
	return m

## Timing hooks for tests/look2_wires_flow: every rope of the bench thrown away and laid again (the busiest state: all leads of the job),
## and the frames it takes until every rope lies still.
func rope_reset_all() -> void:
	_rope_finish()
	_solids_at = -1; _static_ok = false
	_ropes.clear(); _rope_binds.clear(); lead_ends.clear(); _routed.clear(); _rope_order.clear(); _dirty.clear(); _guides.clear(); _route_pending.clear(); _last_line.clear(); _bind_pending.clear()
	_probe_sig.clear(); _lead_sig = ""
	_rope_since = Engine.get_process_frames(); rope_rest_frames = -1
	var t0 := _wnow(); var ca0 := _collect_acc
	_cables(); _meter_leads(); _probes()
	wire_max_us = maxi(wire_max_us, _wnow() - t0 - (_collect_acc - ca0))   # the lay-out is one frame's wire work as well

## QA/shot hook (CB_LEADS=1 on a testbed device): the scope probe and both meter leads on pins of parts the engine accepts (an empty hole
## is refused, which is why CB_METER on a testbed device placed nothing). Pins far apart first; the first three that are accepted.
func _hook_leads_on_pins() -> void:
	var pins: Array = []
	for p in backend.parts:
		for pin in p.get("pins", []): pins.append([int(pin[0]), int(pin[1])])
	if pins.size() < 3: return
	pins.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	var want := [pins[0], pins[pins.size() - 1], pins[pins.size() / 2]]
	backend.set_dial("V")
	var slots := ["red", "black", "ch1"]
	for i in 3:
		var r: Dictionary = backend.set_probe(slots[i], want[i])
		if not bool(r.get("ok", false)): print("hook: ", slots[i], " refused on ", want[i])

## Leads from the instruments to the ticket's connectors (supply to V12 and GND, the MCU pin to PIN, the fan to its terminal).
func _cables() -> void:
	for c in cables_root.get_children(): c.queue_free()
	if board == null: return
	var post := func(id: String) -> Vector3:
		for c in board.connectors:
			if str(c.id) == id: return board.pad_world(int(c.pad[0]), int(c.pad[1])) + Vector3(0, 0.012, 0)
		return Vector3.INF
	var red := MeshKit.mat(Color(0.6, 0.06, 0.05), 0.45, 0.0, {"clearcoat": 0.3}); var blk := MeshKit.mat(Color(0.04, 0.04, 0.045), 0.45, 0.0, {"clearcoat": 0.3})
	for k in _ropes: if str(k).begins_with("lead") and k != "lead_parked": (_ropes[k] as Rope).seen = false
	_solids_at = -1
	var nlead := [0]
	# 0.7 (owner: leads went through the instrument cases and the boards): each lead leaves its terminal along the terminal's own
	# direction and hangs over the solids (CableRoute); `ad` is that direction at the instrument end, the board end leaves upwards
	var add := func(a: Vector3, b: Vector3, m: Material, sag: float, ad := Vector3.UP) -> void:
		if a == Vector3.INF or b == Vector3.INF: return
		nlead[0] += 1
		var lk := "lead%d" % nlead[0]
		_rope_bind(lk, MeshKit.add(cables_root, _lead_tube(_route(lk, a, ad, b + Vector3(0, 0.012, 0), Vector3.UP, 0.0011, 1.06 + sag), 0.0011), m), 0.0011)
		# minigrabber clip: dark body, coloured collar, steel hook onto the post (a tool on the post, not a wire)
		if _clip_meshes.is_empty():   # one set of meshes for every clip (they are built at the origin, a lead puts them on its post)
			_clip_meshes = [MeshKit.tube(PackedVector3Array([Vector3(0, 0.012, 0), Vector3(0, 0.003, 0)]), 0.0017, 12), MeshKit.tube(PackedVector3Array([Vector3(0, 0.0115, 0), Vector3(0, 0.0095, 0)]), 0.0019, 12), MeshKit.tube(PackedVector3Array([Vector3(0, 0.003, 0), Vector3(0.0012, 0.001, 0)]), 0.0003, 6)]
		for clip in [MeshKit.add(cables_root, _clip_meshes[0], MeshKit.m("black_plastic"), b), MeshKit.add(cables_root, _clip_meshes[1], m, b), MeshKit.add(cables_root, _clip_meshes[2], MeshKit.m("steel"), b)]:
			clip.set_meta(CableRoute.META_NONE, true)
	var pr: Vector3 = _call(psu, "post_world", [0]) if psu and psu.has_method("post_world") else Vector3(0.28, 0.04, -0.17)
	var pb: Vector3 = _call(psu, "post_world", [1]) if psu and psu.has_method("post_world") else Vector3(0.31, 0.04, -0.17)
	# the bench supply's leads go to the ticket's own supply connectors (5-1: V12/GND, 1-3: IN/GND); a battery ticket uses no supply
	var plus := ""; var minus := ""; var neg := ""
	var benches: Array = []
	for sd in backend.card.get("supplies", []): if str(sd.get("kind", "")) == "bench": benches.append(sd)
	if not benches.is_empty(): plus = str(benches[0].get("plus", "")); minus = str(benches[0].get("minus", ""))
	# chapter 6: a second bench rail whose plus is the first one's minus is the -V rail of a dual supply (COM in the middle)
	if benches.size() > 1 and str(benches[1].get("plus", "")) == minus and mode != "free" and psu != null: neg = str(benches[1].get("minus", ""))
	if scope and scope.has_method("parked_ends") and scope.parked_visible():
		var pe: Array = scope.parked_ends()
		_route("lead_parked", pe[0], pe[1], pe[2], pe[3], 0.0017, 1.05)
		_rope_bind("lead_parked", null, 0.0017, 8, func(l: PackedVector3Array, np: int) -> void: scope.set_parked_line(l, np))
	else: _rope_drop("lead_parked")
	if plus == "" and ticket_id == TICKET: plus = "V12"; minus = "GND"
	if mode == "free": plus = "V12"; minus = "GND"
	if psu and psu.has_method("set_dual"): psu.set_dual(neg != "")
	if neg != "": pb = _call(psu, "post_world", [1])
	var pd: Vector3 = _call(psu, "post_dir") if psu and psu.has_method("post_dir") else Vector3.BACK
	if plus != "":
		add.call(pr, post.call(plus), red, 0.06, pd)
		add.call(pb, post.call(minus), blk, 0.05, pd)
	if neg != "": add.call(_call(psu, "post_world", [2]), post.call(neg), MeshKit.mat(Color(0.05, 0.16, 0.48), 0.45, 0.0, {"clearcoat": 0.3}), 0.055, pd)
	if iso_box and iso_box.visible:   # 4-1: the isolated mains leads (brown live, blue neutral) from the transformer's outlet to L and N
		for sd in backend.card.get("supplies", []):
			if str(sd.get("kind", "")) != "mains": continue
			add.call(iso_box.outlet_world(0), post.call(str(sd.plus)), MeshKit.mat(Color(0.36, 0.20, 0.10), 0.5), 0.05, iso_box.outlet_dir())
			add.call(iso_box.outlet_world(1), post.call(str(sd.minus)), MeshKit.mat(Color(0.10, 0.26, 0.62), 0.5), 0.05, iso_box.outlet_dir())
	if mcu and mcu.visible:
		var mp: Vector3 = _call(mcu, "pin_world") if mcu.has_method("pin_world") else Vector3(-0.17, 0.02, 0.1)
		add.call(mp, post.call("PIN"), MeshKit.mat(Color(0.85, 0.66, 0.08), 0.45), 0.02)
	# the desk fan's two leads, from the back of its frame: to the board when it is wired in, else to their bare ends on the mat
	if fan and fan.visible and fan.has_method("lead_start_world"):
		var pins: Array = []
		for p in backend.parts: if str(p.partId).begins_with("fan"): pins = p.pins
		for i in 2:
			var a: Vector3 = fan.lead_start_world(i)
			if pins.size() >= 2:
				add.call(a, board.pad_world(int(pins[i][0]), int(pins[i][1])) + Vector3(0, 0.011, 0), fan.lead_mat(i), 0.03, fan.lead_start_dir())
			else:
				var e: Vector3 = fan.lead_end_world(i)
				nlead[0] += 1
				var fk := "lead%d" % nlead[0]
				_rope_bind(fk, MeshKit.add(cables_root, _lead_tube(_route(fk, a, fan.lead_start_dir(), e, -fan.lead_dir(), 0.0012, 1.15, 0.004 * (float(i) - 0.5)), 0.0012), fan.lead_mat(i)), 0.0012)
				var tipm := MeshKit.add(cables_root, MeshKit.tube(PackedVector3Array([e, e + fan.lead_dir() * 0.007]), 0.00075, 8), MeshKit.mat(Color(0.86, 0.52, 0.34), 0.3))
				tipm.set_meta(CableRoute.META_NONE, true)
	for k in _ropes.keys(): if str(k).begins_with("lead") and k != "lead_parked" and not (_ropes[k] as Rope).seen: _rope_drop(k)

## ------------------------------------------------------------------------------------------------ live loop

func _exit_tree() -> void:
	if _rope_gid >= 0:   # teardown: wait for the batch through the one blocking call, publish nothing
		_rope_teardown = true; _rope_finish(); _rope_jobs = []; _route_pending = {}
	if backend != null and is_instance_valid(backend): backend.stop_live_worker()

func _process(dt: float) -> void:
	_update_camera(dt)
	if OS.get_environment("CB_FRAMETIME") != "": _frametime(dt)
	if mode == "title":
		g_yaw += dt * 0.05
		return
	if not paused and not pause_menu: backend.step(dt)
	_auto_t += dt
	if _auto_t >= autosave_every: autosave()
	if hover_tip != "" and not BenchMobile.touched and ui != null and ui.panel_at(get_viewport().get_mouse_position()): hover_tip = ""; changed.emit()   # H45: the pointer is on a panel or key: no tip from the board is still true
	wire_us = 0
	var tp0 := _wnow()
	_rope_collect()
	var tp1 := _wnow()
	sync_board()
	var tp2 := _wnow()
	_rope_tick()
	var tp3 := _wnow()
	wire_max_us = maxi(wire_max_us, wire_us)
	if OS.get_environment("CB_WIRE_TRACE") != "" and wire_us > 2000: print("WIRETRACE frame %d wire %d us: collect %d sync %d tick %d (solids %d, route %d)" % [Engine.get_process_frames(), wire_us, tp1 - tp0, tp2 - tp1, tp3 - tp2, collect_us, route_usec])
	if OS.get_environment("CB_FRAMETIME") != "" and _ft_t > 3.0:   # QA hook: what the wires cost on the main thread, per frame, over the measured seconds
		_ft_wire = maxi(_ft_wire, wire_us)
		if dt > 0.0167 and wire_us >= 2000: _ft_slow_wire += 1   # a slow frame where the wires cost 2 ms or more of it
		if OS.get_environment("CB_DRAG_PROBE") == "1": _drag_probe(dt)
	_live(dt)

var _ft_wire := 0
var _probe_move_frame := -100   ## the last frame a probe or the bench moved: a lead at rest is polished once the hand has been still for POLISH_STILL frames
const POLISH_STILL := 4
var _ft_slow_wire := 0
var _drag_t := 0.0
var _drag_pins: Array = []
var _drag_i := 0
## QA hook (CB_DRAG_PROBE=1 with CB_FRAMETIME): the scope probe moves to the next pin the engine accepts every 0.2 s, as a hand would drag it
func _drag_probe(dt: float) -> void:
	_drag_t += dt
	if _drag_t < 0.2: return
	_drag_t = 0.0
	if _drag_pins.is_empty():
		for p in backend.parts:
			for pin in p.get("pins", []): _drag_pins.append([int(pin[0]), int(pin[1])])
		_drag_pins.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	for _k in _drag_pins.size():
		_drag_i = (_drag_i + 1) % _drag_pins.size()
		if bool(backend.set_probe("ch1", _drag_pins[_drag_i]).get("ok", false)): break

func _live(dt: float) -> void:
	_flow(dt)
	var f: Dictionary = backend.frame
	# the engine's board list says which parts are burnt (a repair's arrived-burnt part stays charred with the power off)
	var burnt := {}
	for bp in backend.bench_q.get("parts", []): if bool(bp.get("smoked", false)): burnt[str(bp.uid)] = true
	for p in f.get("parts", []):
		var n: Part3D = parts3d.get(str(p.uid), null)
		if n == null: continue
		if thermal: n.set_thermal(float(p.get("temp", 25.0)))
		else: n.set_thermal(-1.0); n.set_heat(backend._heat(p))
		if n.anim.has("strip"): n.set_strip(absf(float(p.get("i", backend.part_current(str(p.uid))))) / 0.3)   # 5-2: the strip's 0.3 A is full brightness
		n.set_smoked(bool(p.get("smoked", false)) or backend.smoked.has(str(p.uid)) or burnt.has(str(p.uid)))
		if p.has("led"): n.set_led(float(p.led.get("mA", 0.0)), float(p.led.get("bloom", 0.0)))
		if p.has("galvo"): n.set_needle(float(p.galvo.get("needle", 0.0)), float(p.galvo.get("uA", 0.0)))
		if p.has("relay"):
			var op := bool(p.relay.get("operated", false))
			# 0.6: the armature is heard when it pulls in or drops out (the relay timer, 3-3); nobody has listened to it yet
			if sfx and op != bool(_relay_was.get(str(p.uid), false)): sfx.play("clack", 1.25 if op else 0.9)
			_relay_was[str(p.uid)] = op
			n.set_relay(op, float(p.relay.get("mA", 0.0)))
		if p.has("cap") and n.anim.has("level"):
			var vf := float(p.cap.get("vfull", 0.0))
			if vf > 0.0: n.set_level(float(p.cap.get("v", 0.0)) / vf)
	if not backend.powered:   # power off: every LED goes dark (the frame stops listing them, which left the last glow on)
		for u in parts3d:
			var pn: Part3D = parts3d[u]
			pn.set_led(0.0, 0.0)
			if pn.anim.has("needle"): pn.set_needle(0.0, 0.0)
			if pn.anim.has("armature"): pn.set_relay(false, 0.0)
			if pn.anim.has("level"): pn.set_level(1.0)   # a capacitor that arrives charged
	for sp in backend.parts:   # the jockey is the engine's number, with the power off too
		if str(sp.kind) == "SLIDE" and parts3d.has(str(sp.uid)): (parts3d[str(sp.uid)] as Part3D).set_jockey(float(sp.pos) if sp.get("pos", null) != null else 0.5)
	var closed := {}
	for ct in f.get("contacts", []): closed[str(ct.id)] = bool(ct.closed)
	for cid in contacts3d: (contacts3d[cid] as Contact3D).set_closed(bool(closed.get(cid, false)) and backend.powered, dt)
	for u in parts3d: if not backend.powered: (parts3d[u] as Part3D).set_smoked(burnt.has(u) or backend.smoked.has(u))
	# the fan: speed from its own current (200 mA = full speed)
	var fi := 0.0
	for p in f.get("parts", []):
		if str(p.uid) == "f1" and (p.get("pins", []) as Array).size() > 0: fi = absf(float(p.pins[0].i))
	_call(fan, "set_speed", [clampf(fi / 0.2, 0.0, 1.0) if backend.powered else 0.0])
	# supply, MCU, meter
	var amps := 0.0
	# 0.7: the supply's own output current from the engine (it showed fixed part f1's current, so 6-1's ±12 V read 0.000 A);
	# on a dual rail the display is the + rail's
	var sups: Array = f.get("supplies", [])
	if not sups.is_empty(): amps = float(sups[0].get("i", 0.0))
	else:
		for n2 in f.get("parts", []): if str(n2.uid) == "f1": amps = fi
	# 11-30 hand play: a job with no bench supply (1-1 runs on its 9 V battery) showed the supply at 12.00 V and the battery's current;
	# the supply is off then: 0.00 V, 0.000 A. A job with one shows its set volts.
	var has_sup: bool = backend.bench_q.get("instruments", {}).get("supply", null) is Dictionary
	_call(psu, "set_output", [backend.powered and has_sup]); _call(psu, "set_values", [backend.supply_volts() if has_sup else 0.0, amps if backend.powered and has_sup else 0.0])
	var sel := pin_mode()
	_call(mcu, "set_powered", [backend.powered]); _call(mcu, "set_pin_mode", [sel])
	var d := backend.dmm()
	_call(dmm, "set_reading", [str(d.get("text", "")), str(d.get("unit", "")), str(d.get("mode", "OFF"))]); _call(dmm, "set_dial", [backend.dial])
	# scope: live samples at the CH1 probe; frozen capture after a failure
	_call(scope, "set_powered", [true])
	var now := Time.get_ticks_msec() / 1000.0
	if now > capture_until:
		var v: Array = backend.scope_q.get("v", []) if backend.powered and backend.probes.get("ch1", null) != null else []
		var vpd: Array = backend.bench_q.get("instruments", {}).get("scope", {}).get("voltsPerDiv", [5.0, 5.0]) if backend.bench_q.get("instruments", {}).get("scope", null) is Dictionary else [5.0, 5.0]
		_call(scope, "set_samples", [v, float(backend.scope_q.get("dt", 7.8125e-5)), float(vpd[0]), float(backend.scope_q.get("timePerDiv", 0.002))])
		var v2: Array = backend.scope2_q.get("v", []) if backend.powered and backend.probes.get("ch2", null) != null else []
		_call(scope, "set_samples2", [v2, float(vpd[1]) if vpd.size() > 1 else float(vpd[0])])
		_call(scope, "set_status", ["RUN" if backend.powered else "STOP"])
		var lines: Array = []
		if not v.is_empty():
			var mx := -1e9; var mn := 1e9
			for x in v: mx = maxf(mx, float(x)); mn = minf(mn, float(x))
			# 0.7: "max 0.463 V" overran the strip and lost its V; under a volt the strip reads in mV ("max 463 mV")
			var mv := maxf(absf(mx), absf(mn)) < 1.0
			lines = ["max %s %s" % [EngineBench._g(mx * (1000.0 if mv else 1.0), 3), "mV" if mv else "V"], "min %s %s" % [EngineBench._g(mn * (1000.0 if mv else 1.0), 3), "mV" if mv else "V"]]
			if sel == "100 Hz": lines.append("Freq 100 Hz")
		_call(scope, "set_measure", [lines])
	for s in smoke_fx:
		if is_instance_valid(s): pass

func pin_mode() -> String:
	for s in backend.selectors:
		if str(s.id) == "pin": return str((s.options as Array)[int(s.index)])
	return "high"

func _frametime(dt: float) -> void:
	_ft_t += dt
	if _ft_t > 3.0: _ft.append(dt)
	if _ft_t > 3.0 + float(OS.get_environment("CB_FRAMETIME")):
		_ft.sort()
		var s := 0.0
		for x in _ft: s += x
		# 0.6: p99 and the worst frame too: the live simulation runs every 1/30 s, so at a high frame rate p95 hid its frames
		print("FRAMETIME wire work on the main thread: worst frame %.2f ms, blocking waits for the rope threads %d, frames over 16.7 ms %d of %d (%d of them with 2 ms or more of wire work)\nFRAMETIME avg %.2f ms  p95 %.2f ms  p99 %.2f ms  max %.2f ms  live %s  frames %d  size %s x%s  tier %s  method %s  gpu %s" % [float(_ft_wire) / 1000.0, rope_blocking_waits, _ft.filter(func(x): return x > 0.0167).size(), _ft.size(), _ft_slow_wire, 1000.0 * s / _ft.size(), 1000.0 * _ft[int(_ft.size() * 0.95)], 1000.0 * _ft[int(_ft.size() * 0.99)], 1000.0 * _ft[_ft.size() - 1], "worker" if backend.async_live else "main", _ft.size(), str(get_viewport().get_visible_rect().size), str(get_viewport().scaling_3d_scale), quality, RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
		get_tree().quit()

## ------------------------------------------------------------------------------------------------ engine events

## One cue per bench event: the rocker clicks, a part thunks into its holes, a wire zips, a burnt resistor pops and an LED cracks,
## a failed test buzzes low, a pass chimes and the pay rings up. Recipes in StallSfx.RECIPES.
func _sound(name: String, data: Dictionary) -> void:
	if sfx == null: return
	match name:
		"power": sfx.play("click")
		"placed": sfx.play("thunk")
		"wired": sfx.play("zip", 0.7)
		"deleted": sfx.play("clack", 0.8)
		"smoked": if not bool(data.get("arrived", false)): sfx.play("crack" if str(data.get("kind", "")) == "LED" else "pop")
		"bench_failed": sfx.play("bad", 0.8)
		"paid":
			sfx.play("chime")
			if int(data.get("pay", 0)) > 0: get_tree().create_timer(0.45).timeout.connect(func(): sfx.play("kaching", 0.8))

func _flow(dt: float) -> void:
	var on := cute and backend.powered and mode != "title"
	var fw := {}
	if on:
		for w in backend.frame.get("wires", []): fw[str(w.wid)] = w
	for id in wires3d:
		var w: Dictionary = fw.get(id, {})
		(wires3d[id] as Wire3D).set_flow(float(w.get("i", 0.0)), float(w.get("speed", 0.0)), dt, on and not w.is_empty())

func set_cute(on: bool) -> void:
	cute = on
	if not _nosave():
		var cf := ConfigFile.new(); cf.load("user://look2.cfg"); cf.set_value("look", "cute", on); BmSave.write_text("user://look2.cfg", cf.encode_to_text())
	note = "Cute mode on: beads ride every wire that carries current, at the engine's speed." if on else "Cute mode off."
	changed.emit()

func set_sound(on: bool) -> void:
	sfx.enabled = on
	if not _nosave():
		var cf := ConfigFile.new(); cf.load("user://look2.cfg"); cf.set_value("audio", "sound", on); BmSave.write_text("user://look2.cfg", cf.encode_to_text())
	if on: sfx.play("tick")
	changed.emit()

func _load_sound_pref() -> bool:
	var cf := ConfigFile.new()
	return cf.load("user://look2.cfg") != OK or bool(cf.get_value("audio", "sound", true))

func _on_event(name: String, data: Dictionary) -> void:
	_sound(name, data)
	match name:
		"smoked" when bool(data.get("arrived", false)):
			# the customer's burn, seen on the first powered frame: no smoke, no blame, and the way out
			var nm: String = {"LED": "LED", "R": "resistor"}.get(str(data.get("kind", "")), "part")
			last_failure = {"title": "This %s arrived burnt" % nm, "text": "It was already burnt when the %s came in. A burnt part passes no current, whatever you wire around it. Right-click it to take it out, then fit a new one from the sorting box." % str(DeviceCase.device_of(ticket_id)[1]).get_slice("  ", 0).to_lower(), "arrived": true, "uid": str(data.uid)}
			changed.emit()
		"smoked":
			var n: Part3D = parts3d.get(str(data.uid), null)
			if n: _smoke_at(n.global_transform * n._centre())
			var b = backend._q("bench")   # the burn bill changes the moment a part burns: show it now, not at the next edit
			if b is Dictionary: backend.bench_q = b
			var vce := 0.0; var vceo := 0.0
			var ex = null
			for e in backend.frame.get("events", []):
				if str(e.part) == str(data.uid) and e.get("failureId", null) != null: ex = backend._q("explain", [int(e.failureId)])
			if ex is Dictionary:
				var vars: Dictionary = ex.get("vars", {})
				vce = float(vars.get("vPeak", vars.get("vce", 0.0))); vceo = float(vars.get("vceo", 0.0))
			if vce > 0.0:
				_call(scope, "show_capture", [vce, vceo, 0.3]); capture_until = Time.get_ticks_msec() / 1000.0 + 1e6
			last_failure = {"title": _fail_title(str(data.get("kind", "")), vce), "text": str(data.get("text", "")), "uid": str(data.uid)}
			var cv := backend.coach_view()
			var cur := int(cv.get("cur", -1))
			if cur >= 0 and board:
				var tg := str(cv.steps[cur].get("target", ""))
				if tg.begins_with("pad:"):
					var xy := tg.substr(4).split(","); board.set_marks([[int(xy[0]), int(xy[1])]], Color(0.95, 0.4, 0.3))
			changed.emit()
		"bench_failed":
			# 0.6 (Tess on 1-2): the first failure's numbers stayed on the ticket through later tests ("LED 1: 3.71 mA" at 12 mA).
			# Each failed test replaces the text; a burn's own explanation (it carries the part) stays until it is dealt with.
			if last_failure.is_empty() or not last_failure.has("uid") or bool(last_failure.get("arrived", false)): last_failure = {"title": "Last test failed", "text": str(data.get("text", ""))}
			changed.emit()
		"paid":
			var st := int(data.get("stars", 0))
			if int(data.get("pay", 0)) > 0 or paid_info.is_empty(): paid_info = data.duplicate()   # the ticket's pay figure (BenchUI._pay_figure); a repeat pass keeps the first pay
			if int(data.get("pay", 0)) > 0 or _paid_text == "":   # a repeat pass pays nothing: keep the first pay on the ticket
				_paid_text = str(data.get("pay_text", "")) if int(data.get("pay", 0)) > 0 else "nothing more (already paid)"
				if int(data.get("burnt", 0)) > 0: _paid_text += " after %s for burnt parts" % burn_cost_text()
			if int(data.get("pay", 0)) > 0:
				var extras: Array = []
				if st > 0: extras.append("%d new star%s" % [st, "" if st == 1 else "s"])
				if int(data.get("tip", 0)) > 0: extras.append("a %s tip from %s, who waited" % [str(data.get("tip_text", "")), str(backend.ticket.get("customer", "the customer"))])
				var tail := ""
				if extras.size() == 1: tail = " and " + str(extras[0])
				elif extras.size() == 2: tail = ", " + str(extras[0]) + " and " + str(extras[1])
				note = "Bench test passed. Paid %s: the %s fee%s." % [str(data.get("pay_text", "")), str(backend.ticket.get("price_text", "")), tail]
			else: note = "Bench test passed again. This job is already paid."   # was "Paid : the $4.00 fee" with the amount missing
			last_failure = {}; changed.emit()
		"wired":
			# Rui (0.6 replay): "it says the wire connects nothing, but which end?" The bare end gets a red ring until the next edit.
			if board: board.set_marks(data.get("dangling", []), Color(0.95, 0.3, 0.25))
			if not last_failure.is_empty(): last_failure = {}; capture_until = 0.0
			changed.emit()
		"placed", "deleted":
			if board: board.set_marks([])
			if not last_failure.is_empty(): last_failure = {}; capture_until = 0.0
			changed.emit()
		"power", "lock":
			# an edit or a power change makes the last bench verdict stale: clear it so the ticket never shows an old failure (Noor, 1-5)
			if name in ["wired", "placed", "deleted"] and not last_failure.is_empty(): last_failure = {}; capture_until = 0.0   # not on power: a burn explanation stays readable after switching off
			changed.emit()

func _fail_title(kind: String, vce: float) -> String:
	if vce > 0.0: return "Q1 failed: collector over-voltage at turn-off"
	if kind == "R": return "Resistor burnt: too much power"
	if kind == "LED": return "LED burnt: too much current"
	return "A part burnt"

func _smoke_at(p: Vector3) -> void:
	# a thin grey wisp, not a cloud: many small, faint sprites in one rising column that widens and drifts with the room air
	var ps := GPUParticles3D.new(); ps.amount = 260; ps.lifetime = 5.0; ps.explosiveness = 0.0; ps.randomness = 0.4; ps.fixed_fps = 0
	ps.visibility_aabb = AABB(Vector3(-0.2, -0.05, -0.2), Vector3(0.4, 0.5, 0.4))
	ps.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.0012
	pm.direction = Vector3(0, 1, 0); pm.spread = 6.0; pm.initial_velocity_min = 0.016; pm.initial_velocity_max = 0.022
	pm.gravity = Vector3(0.0045, 0.006, -0.0015); pm.damping_min = 0.001; pm.damping_max = 0.002
	pm.angle_min = -180.0; pm.angle_max = 180.0; pm.angular_velocity_min = -12.0; pm.angular_velocity_max = 12.0
	pm.scale_min = 0.8; pm.scale_max = 1.2
	var sc := Curve.new(); sc.add_point(Vector2(0, 0.12)); sc.add_point(Vector2(0.35, 0.6)); sc.add_point(Vector2(1, 2.2)); var sct := CurveTexture.new(); sct.curve = sc; pm.scale_curve = sct
	var g := Gradient.new()   # set both arrays at once: set_color(i) after add_point indexes the sorted list and left the end white
	g.offsets = PackedFloat32Array([0.0, 0.06, 0.45, 1.0]); g.colors = PackedColorArray([Color(0.28, 0.28, 0.30, 0.0), Color(0.30, 0.30, 0.32, 0.32), Color(0.40, 0.41, 0.43, 0.14), Color(0.46, 0.47, 0.49, 0.0)])
	var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	pm.turbulence_enabled = false   # turbulence clumps particles into beads at this scale
	pm.tangential_accel_min = -0.002; pm.tangential_accel_max = 0.002
	ps.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.016, 0.016)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	m.billboard_keep_scale = true; m.roughness = 1.0; m.proximity_fade_enabled = true; m.proximity_fade_distance = 0.01
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # smoke must not catch the warm lamp and turn into cream puffs
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var a2 := clampf(1.0 - d, 0.0, 1.0); a2 = a2 * a2 * a2
			img.set_pixel(x, y, Color(1, 1, 1, a2))
	m.albedo_texture = ImageTexture.create_from_image(img); q.material = m
	ps.draw_pass_1 = q
	add_child(ps); ps.global_position = p + Vector3(0, 0.010, 0)
	ps.preprocess = 2.0
	var ember := OmniLight3D.new(); ember.light_color = Color(1.0, 0.35, 0.05); ember.light_energy = 1.4; ember.omni_range = 0.09; ps.add_child(ember)
	smoke_fx.append(ps)
	get_tree().create_timer(9.0).timeout.connect(func(): if is_instance_valid(ps): ps.emitting = false)
	get_tree().create_timer(14.0).timeout.connect(func(): if is_instance_valid(ps): ps.queue_free())

## ------------------------------------------------------------------------------------------------ input

## H18 (hand play 12-06, 6-1: "pin rings under the chip body, clicks on the wrong hole"): for the tools that end on a leg, the pointer takes the leg or connector
## whose ring, or whose leg standing up from the ring, is nearest to it ON THE SCREEN, within a few pixels. An IC's body is drawn over the holes behind its
## legs, so the hole under the pointer in the board plane is often a neighbour's. Rings win a tie with legs. The radius stays under half a hole pitch on
## screen, so a bare hole the player aims at is still a bare hole.
const PIN_PICK_PX := 14.0
const PIN_LEG_H := 0.004
## The leg, connector (and, with `ends`, wire end) nearest the pointer. A mouse reaches 14 px or 0.4 pad; a finger passes its own
## `reach` in canvas pixels (the touch layer: 24 dp, a 48 dp target round every pin, the nearest one winning).
func _pin_near(mp: Vector2, reach := -1.0, ends := false) -> Vector2i:
	var up := board.global_transform.basis.y.normalized()
	if reach < 0.0: reach = minf(PIN_PICK_PX, 0.4 * pad_pitch_px())
	var best := Vector2i(-1, -1); var best_d := reach
	var cands: Array = connect_targets()
	if ends:
		for w in backend.wires:
			var wp: Array = w.path
			if wp.size() >= 2: cands.append(wp[0]); cands.append(wp[wp.size() - 1])
	for t in cands:
		var c := Vector2i(int(t[0]), int(t[1]))
		var w := board.pad_world(c.x, c.y)
		var r0 := cam.unproject_position(w + up * 0.0003)
		var d := mp.distance_to(r0)
		var r1 := cam.unproject_position(w + up * PIN_LEG_H)
		var sg := r1 - r0
		var u := clampf((mp - r0).dot(sg) / maxf(sg.length_squared(), 0.0001), 0.0, 1.0)
		d = minf(d, mp.distance_to(r0 + sg * u) + 3.0)
		if d < best_d: best_d = d; best = c
	return best

## Canvas pixels between two neighbouring holes at the middle of the board, as the camera stands now.
func pad_pitch_px() -> float:
	if board == null or cam == null: return 1.0
	var cx := int(board.w / 2); var cy := int(board.h / 2)
	return maxf(cam.unproject_position(board.pad_world(cx + 1, cy)).distance_to(cam.unproject_position(board.pad_world(cx, cy))), 1.0)

## A finger's reach in canvas pixels while the touch layer asks (0: a mouse). With it a wire end, lead or probe goes to the nearest
## leg, connector or wire end inside the reach; `finger_pins_only` (a wire begun from Select) then takes nothing else, so a finger
## that misses every pin ends no wire on an empty hole.
var finger_reach := 0.0
var finger_pins_only := false
## The leg, connector or wire end a finger at `mp` means, or (-1, -1).
func touch_target(mp: Vector2, reach: float) -> Vector2i:
	return _pin_near(mp, reach, true) if board != null else Vector2i(-1, -1)

func ray_pad(mp: Vector2) -> Vector2i:
	if board == null: return Vector2i(-1, -1)
	if tool in ["wire", "red", "black", "probe", "probe2"]:
		var near := _pin_near(mp) if finger_reach <= 0.0 else _pin_near(mp, finger_reach, true)
		if near.x >= 0: return near
		if finger_reach > 0.0 and finger_pins_only: return Vector2i(-1, -1)
	var o := cam.project_ray_origin(mp); var d := cam.project_ray_normal(mp)
	var hit = board.plane_world().intersects_ray(o, d)
	if hit == null: return Vector2i(-1, -1)
	var pad: Vector2i = board.pad_at_world(hit)
	# wires and leads go onto legs: a player aims at the leg as drawn, which stands above its pad. If the board-level pad is empty
	# and the ray at leg height lands on a pad with a leg or a wire end, take that one (Noor: clicks landed "one row short").
	if tool in ["wire", "red", "black", "probe", "probe2"] and not _pad_used(pad):
		for h in [0.003, 0.006, 0.010, 0.014, 0.020, 0.028]:   # 0.6: up to a tall body's top (1-3's heater)
			var hit2 = _plane_at(h).intersects_ray(o, d)
			if hit2 == null: continue
			var pad2: Vector2i = board.pad_at_world(hit2 - board.global_transform.basis.y.normalized() * h)
			if _pad_used(pad2): return pad2
		# 0.6 (Rui, Asha: neither found 1-3's heater leg): one hole off a leg or a connector, the end snaps to it
		# 0.7 (Leo): with two targets one hole off (OUT and GND), the snap picked GND and shorted the supply. Snap only to a lone neighbour.
		var best := Vector2i(-1, -1); var n_near := 0
		for t in connect_targets():
			var tp := Vector2i(int(t[0]), int(t[1]))
			if absi(tp.x - pad.x) <= 1 and absi(tp.y - pad.y) <= 1: n_near += 1; best = tp
		if n_near == 1: return best
	return pad

## The board plane raised by h metres (a part body or a leg top sits above the pads).
func _plane_at(h: float) -> Plane:
	var n: Vector3 = board.global_transform.basis.y.normalized()
	return Plane(n, board.global_position + n * h)

var _pad_tip_shown := false
const ROLE_TEXT := {"source": "where the supply's plus comes in", "supply": "where the supply's plus comes in", "ground": "ground, the supply's minus", "load": "a terminal of the device",
	"rail": "a supply rail", "probe": "test point, measure here", "mains": "mains side, keep out"}   # Q24: R-1's MOT said only "a terminal of the board"

## What is at a pad, in a few words: a connector and its role, a part's leg, or a wire end. "" for an empty hole.
func pad_tip(pad: Vector2i) -> String:
	var q: Dictionary = backend.bench_q
	for c in q.get("connectors", []):
		var cp: Array = c.get("pad", [])
		if cp.size() == 2 and int(cp[0]) == pad.x and int(cp[1]) == pad.y: return "%s: %s" % [str(c.get("id", "")), str(ROLE_TEXT.get(str(c.get("role", "")), "a terminal of the board"))]
	for p in q.get("parts", []):
		for pin in p.get("pins", []):
			var pp: Array = pin.get("pad", [])
			if pp.size() == 2 and int(pp[0]) == pad.x and int(pp[1]) == pad.y:
				var lab := str(pin.get("label", "")); if lab == "": lab = str(pin.get("name", ""))
				return "%s, %s leg" % [str(p.get("name", "part")), lab] if lab != "" else "%s leg" % str(p.get("name", "part"))
	if _pad_used(pad): return "A wire end"
	return ""

## The pads an end can go to: every leg, connector and wire end on the board.
func connect_targets() -> Array:
	var out: Array = []; var seen := {}
	var q: Dictionary = backend.bench_q
	for c in q.get("connectors", []):
		var cp: Array = c.get("pad", []); if cp.size() == 2 and not seen.has(str(cp)): seen[str(cp)] = true; out.append(cp)
	for p in q.get("parts", []):
		for pin in p.get("pins", []):
			var pp: Array = pin.get("pad", []); if pp.size() == 2 and not seen.has(str(pp)): seen[str(pp)] = true; out.append(pp)
	return out

func _refresh_targets() -> void:
	if board: board.set_targets(connect_targets() if tool in ["wire", "red", "black", "probe", "probe2"] else [])

func _pad_used(pad: Vector2i) -> bool:
	if pad.x < 0: return false
	for p in backend._all_parts:
		for q in p.pins: if int(q[0]) == pad.x and int(q[1]) == pad.y: return true
	for w in backend.wires:
		var path: Array = w.path
		if path.is_empty(): continue
		for e in [path[0], path[path.size() - 1]]: if int(e[0]) == pad.x and int(e[1]) == pad.y: return true
	return false

func ray_hit(mp: Vector2) -> String:
	var o := cam.project_ray_origin(mp); var d := cam.project_ray_normal(mp)
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 5.0, 2)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty(): return ""
	var c: Object = r.collider
	while c != null and not c.has_meta("hit") and c is Node and (c as Node).get_parent() != null: c = (c as Node).get_parent()
	return str(c.get_meta("hit")) if c != null and c.has_meta("hit") else ""

var _view_pose: Array = []   ## the camera goal set_view left (target, yaw, pitch, distance)

## True when the player has zoomed, orbited or panned since the last view key.
func _cam_moved() -> bool:
	if _view_pose.size() < 4: return false
	return g_tgt.distance_to(_view_pose[0]) > 0.002 or absf(g_yaw - float(_view_pose[1])) > 0.01 or absf(g_pitch - float(_view_pose[2])) > 0.01 or absf(g_dist - float(_view_pose[3])) > 0.002

func set_tool(t: String, keep_view := false) -> void:
	# 0.6 (Tess, 15 minutes on 1-1): in the wide views the battery hid its own leads. A wire, lead or probe tool picked there moves
	# the camera to the top-down board view (key 5); keys 1-4 still go back.
	# Rui (0.6 replay): the jump threw away his zoom; it happens only while the camera still sits where the view key put it.
	if not keep_view and t in ["wire", "red", "black", "probe", "probe2"] and tool != t and view in [1, 2] and not _cam_moved() and mode in ["job", "free"] and board != null and not case_closed():
		set_view(5)
	tool = t
	# BUGS R13: the hover highlight is only kept up in select mode; a part lit before a tool was picked stayed "lit" under it, and the
	# next Esc then blocked that stale part, so the part's readout and Shift+wheel were dead until a second Esc
	if t != "select" and not _pick_hl.is_empty(): _set_pick_hl({})
	if t != "place": _clear_ghost()
	if t == "select" and BenchMobile.touch_ui() and _pick_hl.is_empty() and hover_tip != "": hover_tip = ""; _pad_tip_shown = false   # no pointer rests anywhere: the last leg's name is not true any more
	if wire_from.x >= 0 and board: board.set_marks([])   # (the ring on a begun wire's first end)
	wire_from = Vector2i(-1, -1); _wire_click = false; wire_quick = false; finger_pins_only = false; _clear_wire_preview()   # any tool change (W again, Esc) drops a half-drawn wire
	_refresh_targets()
	changed.emit()

## 0.7 (Leo, 0.6 final): Esc put the tool down but left the part under the pointer lit, and the wheel still changed its value.
## Esc now also drops that highlight; the part lights again only after the pointer has left it.
var _esc_block := ""
func esc() -> void:
	var had := tool
	set_tool("select")
	_esc_block = str(_pick_hl.get("id", ""))
	_set_pick_hl({})
	note = "Nothing in hand." if had != "select" or _esc_block != "" else note
	changed.emit()

func pick_part(item: Dictionary) -> void:
	place_item = item; place_rot = 0; set_tool("place")
	_clear_ghost()
	ghost = Part3D.make({"partId": item.partId, "kind": item.kind, "value": item.value, "variant": item.variant, "label": item.label, "footprint": item.footprint, "uid": "ghost"})
	ghost.set_ghost(1); ghost.visible = false
	if board: board.add_child(ghost)
	# 0.7 (Leo): a drag from the tray left a ghost and no word on what to do with it
	var many := false
	for f in tray_families(): if _fam_key(f) == str(item.partId) + "|" + str(item.variant) and f.items.size() > 1: many = true
	note = "%s in hand: click a hole on the board to put it down. R turns it, %sEsc puts it back." % [str(item.get("label", "Part")).get_slice("  ", 0), "Shift+wheel changes its value (Ctrl+Shift: x10), " if many else ""]
	_tray_press = true

func _clear_ghost() -> void:
	if ghost: ghost.queue_free(); ghost = null

## The engine's sentence when a wire from a to b would join a source's plus straight to its minus; "" when it would not.
func short_text(a: Vector2i, b: Vector2i) -> String:
	if a == b or a.x < 0 or b.x < 0 or not backend.has_method("_q"): return ""
	var r = backend._q("wireShort", [[a.x, a.y], [b.x, b.y]])
	return str(r.get("text", "")) if r is Dictionary and bool(r.get("short", false)) else ""

## Draw the wire unless it would short a source: then refuse with the reason (the end stays where it was).
func _commit_wire(a: Vector2i, b: Vector2i) -> bool:
	var sh := short_text(a, b)
	if sh != "": note = "Not wired. " + sh; _refused(); return false
	var rw := backend.add_wire([a.x, a.y], [b.x, b.y])
	note = str(rw.get("note", rw.get("msg", "")))
	if not bool(rw.get("ok", false)):   # H18: a refused wire never goes without a word
		if note == "": note = "Not wired. A wire needs two different holes." if a == b else "Not wired. The bench would not take that wire."
		_refused(); return false
	return true

## A finger's wire (look2/touch_layer.gd). It begins on a leg, connector or wire end: every pad an end can go to lights, the first
## end keeps a ring, the note says what to do and the touch bar shows Cancel. `quick`: begun from Select (no Wire key first); the
## bench is back on Select when the wire is drawn or dropped.
var wire_quick := false
func wire_begin(pad: Vector2i, quick := false) -> void:
	if pad.x < 0 or board == null: return
	if tool != "wire": set_tool("wire", true)
	else: board.set_marks([])
	wire_quick = quick; finger_pins_only = quick
	wire_from = pad; _wire_click = true; _clear_wire_preview()
	board.set_marks([[pad.x, pad.y]], Color(0.96, 0.62, 0.16), true)
	note = "Wire from %s. Tap the other end, or drag to it." % _end_name(pad)
	hover_tip = ""; changed.emit()

## The other end. False when there is none to draw or the bench refused it (a short: the note says why, the wire stays in hand).
func wire_end(pad: Vector2i) -> bool:
	if wire_from.x < 0 or pad.x < 0 or pad == wire_from: return false
	if not _commit_wire(wire_from, pad): changed.emit(); return false
	_wire_done(); return true

func wire_cancel(why := "Wire dropped.") -> void:
	if wire_from.x < 0: return
	note = why; _wire_done()

func _wire_done() -> void:
	var quick := wire_quick
	wire_from = Vector2i(-1, -1); _wire_click = false; _clear_wire_preview(); hover_tip = ""; _pad_tip_shown = false
	if board: board.set_marks([]); board.set_hover(0, 0, false)
	if quick: set_tool("select", true)
	else: changed.emit()

## The wire being drawn, from wire_from to `pad` (the pointer's pad).
var _preview_pad := Vector2i(-1, -1)   ## the pad the wire being drawn goes to (it is drawn again when a lead it hops over changes: _rope_publish)
var _preview_stale := false
func preview_wire_to(pad: Vector2i) -> void:
	_clear_wire_preview()
	_preview_pad = pad; _preview_stale = false
	var a := board.pad_world(wire_from.x, wire_from.y) + Vector3(0, 0.002, 0); var b := board.pad_world(pad.x, pad.y) + Vector3(0, 0.002, 0)
	if a.distance_to(b) > 0.001:
		# 0.7: the wire being drawn arcs over the board's parts and laid wires; it does not cut through them
		var inv := board.global_transform.affine_inverse()
		var obst := board_obstacles()
		for k in wires3d: if is_instance_valid(wires3d[k]): obst.append_array((wires3d[k] as Wire3D).seg_boxes())
		# the leads lying over the board, with 3 mm more air: the hop's ramps (slope 4 along the wire) fall fast where it crosses a lead at a
		# slant, and came within 1.5 mm of a probe cable's centre (12-01, W2)
		for k in _routed: for sl in CableRoute.boxes_of(_routed[k][0], float(_routed[k][1]), str(k)): obst.append(inv * (sl[0] as AABB).grow(0.003))
		var near_board := board.global_transform * AABB(Vector3(-0.03, -0.02, -0.03), Vector3(board.w * P + 0.06, 0.1, board.h * P + 0.06))
		for sl in solids(): if (sl[0] as AABB).intersects(near_board) and not str(sl[1]).begins_with("fr4") and not str(sl[1]).begins_with("part ") and not str(sl[1]).begins_with("wire "): obst.append(inv * (sl[0] as AABB))   # probes, posts, the case
		var la := inv * a; var lb := inv * b
		var mid := (la + lb) * 0.5 + Vector3(0, 0.006, 0)
		# a guide in the air: no end stays down (an end pad may sit under a part), it rises steeply and clears what is in between
		var line := CableRoute.hop(MeshKit.round_corners(PackedVector3Array([la, mid, lb]), 0.01, 6), obst, 0.0011, 0.0, 4.0)
		var w := PackedVector3Array()
		for q in line: w.append(board.global_transform * q)
		wire_preview = MeshKit.add(self, MeshKit.tube(w, 0.0011, 8), MeshKit.mat(Color(0.91, 0.64, 0.24), 0.4, 0.0, {"alpha": 0.7, "emission": Color(0.91, 0.64, 0.24), "emission_energy": 0.6}))
		wire_preview.set_meta(CableRoute.META_CABLE, true)

## The wire being drawn while the finger is between legs: from wire_from to a point of the bench, a plain arc (no routing).
func preview_wire_free(b: Vector3) -> void:
	_clear_wire_preview(); _preview_pad = Vector2i(-1, -1); _preview_stale = false
	if wire_from.x < 0 or board == null: return
	var a := board.pad_world(wire_from.x, wire_from.y) + Vector3(0, 0.002, 0)
	b.y = a.y
	if a.distance_to(b) < 0.001: return
	var line := MeshKit.round_corners(PackedVector3Array([a, (a + b) * 0.5 + Vector3(0, 0.008, 0), b]), 0.01, 6)
	wire_preview = MeshKit.add(self, MeshKit.tube(line, 0.0011, 8), MeshKit.mat(Color(0.91, 0.64, 0.24), 0.4, 0.0, {"alpha": 0.8, "emission": Color(0.91, 0.64, 0.24), "emission_energy": 0.9}))
	wire_preview.set_meta(CableRoute.META_CABLE, true)

func _clear_wire_preview() -> void:
	if wire_preview: wire_preview.queue_free(); wire_preview = null

var _drag_button := 0   ## the button that started the current drag (only its release ends it)
func _unhandled_input(e: InputEvent) -> void:
	if mode == "title": return
	if pause_menu:   # the pause plate is up: nothing reaches the bench; Esc is Back
		if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_ESCAPE: on_back(); get_viewport().set_input_as_handled()
		return
	# a finger also arrives as a mouse (Godot's emulation, which the keys of the interface need); on the bench the touch layer reads
	# the finger itself, so its mouse copy is dropped here
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventMouse: finger_reach = 0.0   # a real mouse on a touch laptop: its own reach again
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT: get_viewport().gui_release_focus()   # H22: a click on the bench gives a text field's focus back
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ui != null and ui.panel_at(mb.position): return   # H8: the wheel over a panel never reaches the camera
		var over_tray := {} if not (mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]) else _tray_slot_hit(ray_hit(mb.position))
		var over_volt := mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ray_hit(mb.position) == "psu_volt"
		var over_wire := mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not over_volt and ray_hit(mb.position) == "slidewire"
		if over_wire:
			if mb.pressed: jockey_step((1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0) * (0.1 if mb.shift_pressed else (10.0 if mb.ctrl_pressed else backend.jockey_step_mm())))
		elif over_volt:
			if mb.pressed: supply_step((1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1) * (0.01 if mb.shift_pressed else (1.0 if mb.ctrl_pressed else 0.1)))
		elif not over_tray.is_empty():
			if mb.pressed:
				var fam: Dictionary = over_tray.fam
				var tdir := 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1
				var titems: Array = fam.items
				tray_step(_fam_key(fam), titems, decade_index(titems.map(func(x): return float(x.value) if x.get("value", null) != null else 0.0), tray_index(fam), tdir) if mb.shift_pressed and mb.ctrl_pressed else tray_index(fam) + tdir)
		# 0.7 (Tess 0.6, Mina, Tomás 0.7: each zoomed with the pointer on the part they had just placed and turned 220 Ω into 1 kΩ
		# without seeing it): the plain wheel always zooms; Shift+wheel steps a part's value. The pad's LB / RB step it while the ring shows.
		elif mb.pressed and tool == "place" and mb.shift_pressed and _step_in_hand(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1, mb.ctrl_pressed): pass
		elif mb.pressed and tool == "select" and _wheel_value(mb.position, 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1, not (mb.shift_pressed or (pad != null and pad.active)), mb.shift_pressed and mb.ctrl_pressed): pass
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed: g_dist = clampf(g_dist * 0.9, 0.12, 1.6)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed: g_dist = clampf(g_dist * 1.1, 0.12, 1.6)
		# 0.7 (owner on GRID: "if i drag with mouse the angle changes"): one drag does one thing, fixed when the button goes down: a
		# second button during a drag changes nothing, and a drag that starts on a part or a wire never moves the camera
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			if mb.pressed:
				if _drag == "": _drag = "hold" if not _pick_item(mb.position).is_empty() else "pan"; _drag_button = MOUSE_BUTTON_MIDDLE
			elif _drag_button == MOUSE_BUTTON_MIDDLE: _drag = ""; _drag_button = 0
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if _drag == "": _drag = "item_pending" if not _pick_item(mb.position).is_empty() else "orbit_pending"; _drag_button = MOUSE_BUTTON_RIGHT; _last_mouse = mb.position
			elif _drag_button == MOUSE_BUTTON_RIGHT:
				if _drag == "orbit_pending" or _drag == "item_pending": _right_click(mb.position)
				_drag = ""; _drag_button = 0
		elif mb.button_index == MOUSE_BUTTON_LEFT: _left(mb.pressed, mb.position)
		_last_mouse = mb.position
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if _jockey_drag: _jockey_to(mm.position); return
		if _drag == "orbit_pending" and mm.position.distance_to(_last_mouse) > 4.0: _drag = "orbit"
		if _drag == "item_pending" and mm.position.distance_to(_last_mouse) > 4.0: _drag = "hold"   # started on a part: the camera stays
		if _drag == "orbit":
			g_yaw -= mm.relative.x * 0.005; g_pitch = clampf(g_pitch - mm.relative.y * 0.004, deg_to_rad(-88), deg_to_rad(-5))
		elif _drag == "pan":
			var right := cam.global_transform.basis.x; var fwd := Vector3(cam.global_transform.basis.z.x, 0, cam.global_transform.basis.z.z).normalized()
			g_tgt += (-right * mm.relative.x + fwd * -mm.relative.y) * g_dist * 0.0015
			g_tgt = g_tgt.clamp(Vector3(-0.8, 0.0, -0.4), Vector3(0.8, 0.4, 0.5))
		_hover(mm.position)
		var hid := ray_hit(mm.position) if _drag == "" else ""
		var tsl := _tray_slot_hit(hid)
		if not tsl.is_empty():
			var t2 := "%s %s, %s each: click picks it%s" % [str(tsl.fam.name), str(tsl.item.label).get_slice("  ", 0) if tsl.item.get("value", null) != null else str(tsl.item.get("note", "")), str(tsl.item.get("price_text", "")), ", wheel here changes the value" if (tsl.fam.items as Array).size() > 1 else ""]
			if t2 != hover_tip: hover_tip = t2; changed.emit()
		elif hid == "slidewire":
			var t5 := "JOCKEY %.1f mm: drag on the wire, wheel steps %s mm (Shift 0.1, Ctrl 10), J changes the step" % [backend.jockey_mm(), String.num(backend.jockey_step_mm())]
			if t5 != hover_tip: hover_tip = t5; changed.emit()
		elif hid == "psu_output" or hid == "psu_test" or hid == "tray_page" or hid == "psu_volt":
			var t3: String = {"psu_output": "OUTPUT: power on or off (Space)", "psu_test": "TEST: run the bench test (Enter)", "tray_page": "Next drawer of parts",
				"psu_volt": "VOLTAGE %.2f V: wheel 0.1 V, Shift 0.01 V, Ctrl 1 V" % backend.supply_volts()}[hid]
			if t3 != hover_tip: hover_tip = t3; changed.emit()
		elif tool == "select" and _drag == "" and not case_closed():
			var pit := _pick_item(mm.position)
			if _esc_block != "" and str(pit.get("id", "")) == _esc_block: pit = {}
			else: _esc_block = ""
			_set_pick_hl(pit)
			if pit.is_empty() and hover_tip != "" and _pick_hl.is_empty(): hover_tip = ""; changed.emit()   # H45: a tray or tool tip stayed when the pointer left it for the table
		elif hover_tip != "" and _pick_hl.is_empty(): hover_tip = ""; changed.emit()
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := e as InputEventKey
		var kc: int = k.keycode if k.keycode != KEY_NONE else k.physical_keycode   # some X input tools send only the physical code
		match kc:
			KEY_1: set_view(1)
			KEY_2: set_view(2)
			KEY_3: set_view(3)
			KEY_4: set_view(4)
			KEY_5: set_view(5)
			KEY_TAB: ui.toggle_schematic()
			KEY_W: set_tool("wire")
			KEY_P: set_tool("probe2" if k.shift_pressed and has_tool("scope-ch2") else "probe")
			KEY_M: set_tool("red")
			KEY_ESCAPE: esc()
			KEY_R: rotate_in_hand()
			KEY_O: open_case()
			KEY_LEFT: jockey_step(-(0.1 if k.shift_pressed else (10.0 if k.ctrl_pressed else backend.jockey_step_mm())))
			KEY_RIGHT: jockey_step(0.1 if k.shift_pressed else (10.0 if k.ctrl_pressed else backend.jockey_step_mm()))
			KEY_J: jockey_cycle()
			KEY_K: if mode == "free": Testbed.set_running(self, testbed_paused)   # 0.5 testbed: pause / run the simulation
			KEY_L: if mode == "free" and testbed_paused: Testbed.step_once(self)   # one frame forward while paused
			KEY_C: set_cute(not cute)
			KEY_T: toggle_thermal()
			KEY_H: if backend.passed and not handed: hand_back()
			KEY_I: show_primers()
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT: step_in_hand(1 if kc == KEY_BRACKETRIGHT else -1)
			KEY_SPACE: toggle_power()
			KEY_ENTER, KEY_KP_ENTER: run_test()
			KEY_Z:
				if k.ctrl_pressed and k.shift_pressed: redo()
				elif k.ctrl_pressed: undo()
			KEY_Y:
				if k.ctrl_pressed: redo()
			KEY_PERIOD: if paused: backend._act("advance", [1]); backend._refresh_live(); backend._rebuild_model()
		get_viewport().set_input_as_handled()

var qa_hover_lock := false
func _hover(mp: Vector2, qa := false) -> void:
	if qa_hover_lock and not qa: return
	var pad := ray_pad(mp)
	hover_pad = pad
	if board == null: return
	var ok := pad.x >= 0
	# a wire end or a meter lead on a pad with no leg connects nothing: the marker turns red before the click, not after (Noor)
	var dead := tool in ["wire", "red", "black"] and ok and not _pad_used(pad)
	board.set_hover(pad.x, pad.y, ok and tool in ["wire", "probe", "probe2", "red", "black", "place"], Color(0.9, 0.18, 0.12) if dead else (Color(0.91, 0.64, 0.24) if tool != "probe" else Color(0.95, 0.85, 0.2)))
	if tool in ["wire", "red", "black", "probe", "probe2"] and ok:
		# 0.5 (Noor): every pad says what is there, a connector, a leg or a wire end, before the click
		var t4 := "No leg here: this end would connect nothing" if dead else pad_tip(pad)
		if t4 != hover_tip and (t4 != "" or _pad_tip_shown): hover_tip = t4; _pad_tip_shown = t4 != ""; changed.emit()
	if tool == "place" and ghost:
		ghost.visible = ok
		if ok:
			ghost.position = board.pad_local(pad.x, pad.y); ghost.rotation.y = -place_rot * PI / 2.0
			ghost.set_ghost(1 if backend.can_place(place_item, pad.x, pad.y, place_rot) == "" else 2)
	if tool == "wire" and wire_from.x >= 0 and ok:
		preview_wire_to(pad)
		# 0.7 (Leo): an end that would short the supply turns the ring red and says so before the release
		var sh := short_text(wire_from, pad)
		if sh != "":
			board.set_hover(pad.x, pad.y, true, Color(0.9, 0.18, 0.12))
			var t6 := "Not here: " + sh
			if t6 != hover_tip: hover_tip = t6; _pad_tip_shown = true; changed.emit()

func _left(pressed: bool, mp: Vector2) -> void:
	if case_closed() and not handed:
		if pressed: open_case()
		return
	if pressed and tool == "select" and ray_hit(mp) == "slidewire" and not backend.slide_part().is_empty():
		_jockey_drag = true; _jockey_to(mp); return
	if not pressed and _jockey_drag:
		_jockey_drag = false; changed.emit(); return
	var pad := ray_pad(mp)
	if not pressed and _tray_press:
		_tray_press = false
		if tool == "place" and pad.x >= 0:   # 0.7 (Leo): a drag from the tray to the board places the part where it is let go
			var rd := backend.place(place_item, pad.x, pad.y, place_rot)
			note = str(rd.get("msg", "")); if rd.ok: set_tool("select"); _after_place(rd)
			else: _refused()
			changed.emit()
		return
	if pressed:
		_tray_press = false
		var hit := ray_hit(mp)
		if pad.x < 0 and hit != "": _hit(hit); return
		match tool:
			"place":
				if pad.x >= 0:
					var r := backend.place(place_item, pad.x, pad.y, place_rot)
					note = str(r.get("msg", "")); if r.ok: set_tool("select"); _after_place(r)
					else: _refused()
			"wire":
				if pad.x >= 0:
					if _wire_click and wire_from.x >= 0 and pad != wire_from:   # click, then click: the second click ends the wire
						if _commit_wire(wire_from, pad): wire_from = Vector2i(-1, -1); _wire_click = false; _clear_wire_preview()   # H18: a refused wire stays in hand
					else: wire_from = pad; _wire_click = false
				elif _wire_click and wire_from.x >= 0: note = "That is not a hole. Click a hole to finish the wire, or press Esc to drop it."
			"discharge":   # chapter 9 hook (R-3): the picked discharge tool goes on this pad
				if pad.x >= 0 and repair_desk: repair_desk.clip_at(pad)
			"probe", "probe2":
				if pad.x >= 0: var r2 := backend.set_probe("ch1" if tool == "probe" else "ch2", [pad.x, pad.y]); note = str(r2.get("msg", "")); set_tool("select")
			"red", "black":
				if pad.x >= 0:
					if backend.dial == "OFF": backend.set_dial("V")
					var r3 := backend.set_probe(tool, [pad.x, pad.y]); note = str(r3.get("msg", ""))
					set_tool("black" if tool == "red" else "select")
		changed.emit()
	else:
		if tool == "wire" and wire_from.x >= 0:
			if pad.x >= 0 and pad != wire_from:
				if not _commit_wire(wire_from, pad):   # H18: refused, so it stays in hand (the note says why) and the next click may try another hole
					_wire_click = true; changed.emit(); return
			elif pad.x < 0:   # H18: let go over nothing: the wire stays in hand
				_wire_click = true; note = "That end is not on a hole. Click a hole to finish the wire, or press Esc to drop it."; changed.emit(); return
			elif pad == wire_from:
				# released where it started: a click, not a drag (Noor clicked twice and nothing happened, 0.4 hand play). Stay armed.
				_wire_click = true; note = "Wire from here: click the other end, or drag. Esc cancels."; changed.emit(); return
			wire_from = Vector2i(-1, -1); _wire_click = false; _clear_wire_preview(); changed.emit()

func _right_click(mp: Vector2, lit_item := {}) -> void:
	if tool != "select": esc(); return
	var it: Dictionary = lit_item if not lit_item.is_empty() else _pick_item(mp)   # the touch keys act on what is lit, wherever the finger is now
	# 0.7 (Leo): right-click took whatever was under the pointer. It removes only what is lit (the tip names it first).
	if it.is_empty() or str(it.get("id", "")) != str(_pick_hl.get("id", "")): return
	if it.kind == "part" and backend.replace_burnt(str(it.id)):
		# 0.7 (Leo): the burn explanation stayed on the ticket after the fresh part was in; it is about a part that is gone
		last_failure = {}; capture_until = 0.0
		note = str(backend.last_note); _set_pick_hl({}); changed.emit(); return
	if it.kind == "part":
		var nm := str(it.label)
		var gone_pins: Array = []
		for gp in backend.parts: if str(gp.uid) == str(it.id): gone_pins = (gp.pins as Array).duplicate(true)
		backend.delete_part(str(it.id))
		_vacated = gone_pins
		if board and not gone_pins.is_empty(): board.set_marks(gone_pins, Color(0.95, 0.7, 0.2))   # H42: the holes the old part stood on, until a new one goes in
		# the engine's own sentence: it names the wires that went with the part (they hung only on its legs); never silent (Noor)
		note = str(backend.last_note) if str(backend.last_note) != "" else "Removed the %s." % nm
		if note.contains("along with"): note += " Ctrl+Z puts them back."
	else:
		var wn := wire_name(str(it.id))
		backend.delete_wire(str(it.id)); note = "Removed the wire %s. Ctrl+Z puts it back." % wn
	_set_pick_hl({}); changed.emit()

## What the pointer is over on the board, in board pad units: the nearest removable part (its body runs between its first and
## last leg) within 0.7 pad, else the nearest wire within 0.45 pad. Used for right-click removal and its hover highlight.
## A finger passes `finger_px`, its reach in canvas pixels: both distances grow to that (1.5 pad at most), so a wire seen from far
## above is still as wide as a fingertip.
func _pick_item(mp: Vector2, finger_px := 0.0) -> Dictionary:
	if board == null: return {}
	var part_reach := 0.7; var wire_reach := 0.45
	if finger_px > 0.0:
		var fr := finger_px / pad_pitch_px()
		part_reach = clampf(fr, 0.7, 1.5); wire_reach = clampf(fr, 0.45, 1.5)
	var o := cam.project_ray_origin(mp); var dir := cam.project_ray_normal(mp)
	# a part's body stands above its pads: test the ray at several heights so a click on the body as drawn finds it
	# (at board level alone the hit fell behind the part and the player had to click 10 to 14 px low)
	var best := {}; var bd := part_reach
	var body_t := {}; var tall := {}; var tall_t := -1.0   # the ray's distance to each part's drawn body, and the nearest tall one (H33)
	var qs: Array = []
	for h in [0.0, 0.002, 0.004, 0.006, 0.008, 0.010, 0.013, 0.018, 0.024]:   # 0.6: up to a panel knob's top
		var hit = _plane_at(h).intersects_ray(o, dir)
		if hit == null: continue
		var l: Vector3 = board.to_local(hit - board.global_transform.basis.y.normalized() * h)
		qs.append([h, Vector2(l.x / P, l.z / P)])
	if qs.is_empty(): return {}
	for p in backend.parts:
		if bool(p.get("fixed", false)): continue
		var pins: Array = p.pins
		for hq in qs:
			var q: Vector2 = hq[1]
			for i in maxi(1, pins.size() - 1):
				var a := Vector2(float(pins[i][0]), float(pins[i][1])); var b := Vector2(float(pins[mini(i + 1, pins.size() - 1)][0]), float(pins[mini(i + 1, pins.size() - 1)][1]))
				var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))
				if d < bd: bd = d; best = {"kind": "part", "id": str(p.uid), "label": _part_label(p)}
		# chapter 9 hand play (R-3): a right-click on the tall filter capacitor's can removed a wire beside it, because the can is wider
		# than 0.7 pad round its legs and taller than the test heights. A ray through the part's drawn body takes the part.
		# H33 (R-4): the same ray also passes a low part standing behind the can, and that part's legs won on distance: the body the ray hits first wins.
		var pm = parts3d.get(str(p.uid), null)
		if pm != null and is_instance_valid(pm):
			var bb := CableRoute.merged(pm as Node3D)
			if bb.size != Vector3.ZERO:
				var hp = bb.grow(0.001).intersects_ray(o, dir)
				if hp != null:
					var tq := o.distance_to(hp)
					body_t[str(p.uid)] = tq
					if bb.size.y > 0.006 and (tall_t < 0.0 or tq < tall_t): tall_t = tq; tall = {"kind": "part", "id": str(p.uid), "label": _part_label(p)}
	if not tall.is_empty() and str(best.get("id", "")) != str(tall.id):
		if best.is_empty() or not body_t.has(str(best.get("id", ""))) or float(body_t[str(best.id)]) >= tall_t - 0.001:
			best = tall; bd = minf(bd, 0.3)
	# a wire beside a part wins when the cursor is nearer the wire (Noor: right-click on a wire next to a resistor removed the resistor)
	var part_d := bd
	bd = minf(wire_reach, part_d - 0.05) if not best.is_empty() else wire_reach
	for w in backend.wires:
		if bool(w.get("fixed", false)): continue
		var path: Array = w.path
		for hq in qs:
			if float(hq[0]) > 0.002: continue   # wires lie on the board
			var q: Vector2 = hq[1]
			for i in path.size() - 1:
				var d2 := q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(float(path[i][0]), float(path[i][1])), Vector2(float(path[i + 1][0]), float(path[i + 1][1]))))
				if d2 < bd: bd = d2; best = {"kind": "wire", "id": str(w.wid)}
	return best

## What a tip calls a part: its label, else its name, else its id (a transistor has no value, so its label is empty: the tip said ": right-click removes it", H35).
func _part_label(p: Dictionary) -> String:
	for k in ["label", "name"]: if str(p.get(k, "")) != "": return str(p.get(k))
	return str(p.partId)

var _vacated: Array = []   ## the holes of the part just taken off (H42)
## H42: a part put down after one was taken off: the marks go, and a note says when its legs are not on the marked holes.
func _after_place(r: Dictionary) -> void:
	if _vacated.is_empty() or not bool(r.get("ok", false)): return
	var np: Dictionary = backend.part_by(str(r.get("uid", "")))
	var same := not np.is_empty() and (np.pins as Array).size() == _vacated.size()
	if same: for i in _vacated.size(): if int(np.pins[i][0]) != int(_vacated[i][0]) or int(np.pins[i][1]) != int(_vacated[i][1]): same = false
	if not same and not np.is_empty(): note += " Its legs are not on the marked holes where the old part stood."
	_vacated = []; if board: board.set_marks([])

var _pick_hl := {}
var _pick_hl_ms := 0
var _relay_was := {}   ## 0.6: the last armature state per relay uid (for its click)
var pot_alpha := {}   ## 0.6: the wiper position the wheel set on each panel pot (uid -> 0..1 from end A)
func _set_pick_hl(it: Dictionary) -> void:
	if str(it.get("id", "")) == str(_pick_hl.get("id", "")): return
	if str(it.get("id", "")) != "": _pick_hl_ms = Time.get_ticks_msec()
	for d in [_pick_hl, it]:
		if d.is_empty(): continue
		var on: bool = d == it
		var n = parts3d.get(str(d.id), null) if d.kind == "part" else wires3d.get(str(d.id), null)
		if n and is_instance_valid(n) and n.has_method("set_highlight"): n.set_highlight(on)
	_pick_hl = it
	var has_vals := false
	if not it.is_empty() and str(it.kind) == "part":
		for p in backend.parts: if str(p.uid) == str(it.id) and p.get("value", null) != null and not bool(p.get("fixed", false)): has_vals = true
	var what := str(it.get("label", "")) if str(it.get("kind", "")) == "part" else "Wire %s" % wire_name(str(it.get("id", "")))
	var burnt_p := false
	if not it.is_empty() and str(it.kind) == "part":
		for p in backend.parts: if str(p.uid) == str(it.id) and bool(p.get("smoked", false)): burnt_p = true
	hover_tip = ("%s: %sright-click removes it" % [what, "Shift+wheel changes the value (Ctrl+Shift: x10), " if has_vals else ""]) if not it.is_empty() else ""
	if burnt_p: hover_tip = "%s, burnt: right-click fits a new one of the same kind (it is billed); right-click again takes it out" % what   # H40
	changed.emit()
var hover_tip := ""

## 0.7: a wire named by its two ends ("from the battery + to the resistor's leg 1"), so a removal says what went.
func wire_name(wid: String) -> String:
	for w in backend.wires:
		if str(w.wid) != wid: continue
		var path: Array = w.path
		if path.size() < 2: break
		var a := _end_name(Vector2i(int(path[0][0]), int(path[0][1]))); var b := _end_name(Vector2i(int(path[-1][0]), int(path[-1][1])))
		return "from %s to %s" % [a, b]
	return ""

func _end_name(pad: Vector2i) -> String:
	var t := pad_tip(pad)
	if t == "" or t == "A wire end": return "a hole"
	return t.get_slice(":", 0)

## ------------------------------------------------------------------------------------------------ the sorting box (the parts tray)

const SORT_BOX_AT := Vector3(-0.154, 0.0, 0.127)   ## front left of the case, below the ticket at 1280x800
const REPAIR_BIN_AT := Vector3(0.115, 0.0, 0.09)  ## R-3: right of the tray, z = the box's front edge (its repair card docks on the left; clear of the probe cable's run)
const REPAIR_BIN_YAW := -6.0
## 12-07 art read 4: on the gadget jobs (not the television) the bin stands this far left and back so the nearer meter does not cover its right-hand column of tags.
const REPAIR_BIN_GADGET := Vector3(-0.025, 0.0, 0.0)
const REPAIR_BIN_GADGET_YAW := -6.0   ## and turned so its right side stands back
const REPAIR_ISO_AT := Vector3(-0.14, 0.0, -0.01)## R-3: the isolation transformer left of the tray
const REPAIR_ISO_VCR := Vector3(-0.15, 0.0, 0.180)   ## R-6: left of the tray, in front of it, below the repair card (12-07: further back it stood over the recorder's display and tape slot, and on the right it covered the bin's tags)
const REPAIR_ISO_YAW := 30.0
var sort_box: SortBox
var tray_idx := {}          ## family key -> value index shown in its compartment
var _tray_sig := ""

func _fam_key(fam: Dictionary) -> String: return str(fam.items[0].partId) + "|" + str(fam.items[0].variant)

func _tray_default(items: Array) -> int:
	for i in items.size(): if str(items[i].label).begins_with("220 "): return i
	return items.size() / 2

func tray_index(fam: Dictionary) -> int: return int(tray_idx.get(_fam_key(fam), _tray_default(fam.items)))

## Step a family's value; if a part of that family is in hand, the part in hand changes too.
func tray_step(fam_key: String, items: Array, i: int) -> void:
	tray_idx[fam_key] = posmod(i, items.size())
	var it: Dictionary = items[tray_idx[fam_key]]
	if tool == "place" and str(place_item.get("partId", "")) == str(it.partId) and str(place_item.get("variant", "")) == str(it.variant): pick_part(it)
	else: changed.emit()

func _refresh_tray() -> void:
	if sort_box == null: return
	var show := mode == "free" or (mode == "job" and not case_closed() and not handed)
	sort_box.visible = show
	if not show: return
	var fams := tray_families()
	var sig := "%d|%s|%s|%s|%s" % [sort_box.page, str(fams.map(func(f): return _fam_key(f) + str(tray_index(f)) + str(f.items.size()))), str(place_item.get("partId", "")), str(place_item.get("value", "")), tool]
	if sig == _tray_sig: return
	_tray_sig = sig
	sort_box.fill(fams, tray_index, place_item if tool == "place" else {})

func _tray_slot_hit(id: String) -> Dictionary:
	var s := SortBox.slot_of(id)
	return sort_box.slots[s] if sort_box and s >= 0 and s < sort_box.slots.size() else {}

func _hit(id: String) -> void:
	match id:
		"psu_output": toggle_power()
		"mcu_pin": cycle_pin()
		"scope_probe": set_tool("probe")
		"dmm_dial":
			var order := ["OFF", "V", "mA", "Ω"]
			backend.set_dial(order[(order.find(backend.dial) + 1) % order.size()])
		"scope_run": paused = not paused; backend.set_running(not paused)
		"fan": set_view(4)
		"psu_test": run_test()
		"tray_page": sort_box.page = (sort_box.page + 1) % maxi(1, sort_box.pages)
		_:
			var sl := _tray_slot_hit(id)
			if not sl.is_empty(): pick_part(sl.item)
	changed.emit()

func toggle_power() -> void:
	if not backend.powered and _safety_first(): return
	if not backend.smoked.is_empty() and not backend.powered: pass
	backend.set_power(not backend.powered)
	if not backend.powered: capture_until = 0.0; _call(scope, "clear_capture")
	# 0.7 (CRITIQUE-0.6): the testbed's load note said "Space powers it." after it was powered
	if mode == "free" and testbed_device != "": note = "Powered. Space switches it off." if backend.powered else "Off. Space powers it."
	changed.emit()

func cycle_pin() -> void:
	for s in backend.selectors:
		if str(s.id) == "pin": backend.set_selector("pin", (int(s.index) + 1) % (s.options as Array).size())
	changed.emit()

func set_pin(i: int) -> void:
	backend.set_selector("pin", i); changed.emit()

## 4-1 (mains): the engine keeps power and the bench off until the safety card is read; the ticket says so instead of nothing.
func _safety_first() -> bool:
	if mode != "job" or not backend.safety_pending(): return false
	note = "Read the safety card on the ticket first. The bench stays off until you have."
	changed.emit()
	return true

func read_safety() -> void:
	backend.read_safety()
	note = "Card read. The isolation transformer feeds L and N. Build only on the 12 V side, outside the red square."
	if sfx: sfx.play("page", 0.7)
	changed.emit()

## Chapter 4's thermal camera (the ticket offers it): T or the rail key. The parts show the engine's temperatures in false colour.
func toggle_thermal() -> void:
	if not backend.camera_ok or mode != "job": return
	thermal = not thermal; backend.camera = thermal
	_thermal_room(thermal)
	note = "Thermal camera on. Dark blue is room temperature, white is 150 C." if thermal else "Thermal camera off."
	changed.emit()

## Sigrid (0.6): with the camera on, the room dims and greys so the false colours read as an instrument's picture. Not a full grey:
## the adjustment is global, so the parts' own heat colours would grey out too.
var _env_was := {}
func _thermal_room(on: bool) -> void:
	if env == null: return
	if on:
		_env_was = {"en": env.adjustment_enabled, "b": env.adjustment_brightness, "s": env.adjustment_saturation}
		env.adjustment_enabled = true; env.adjustment_brightness = 0.7; env.adjustment_saturation = 1.0
	elif not _env_was.is_empty():
		env.adjustment_enabled = bool(_env_was.en); env.adjustment_brightness = float(_env_was.b); env.adjustment_saturation = float(_env_was.s); _env_was = {}

## The camera's reading: the hottest part and its temperature (the engine's number), for the tip plate.
func thermal_text() -> String:
	if not backend.powered: return "Thermal camera: power is off, everything is at room temperature"
	var best := {}; var bt := -1e9
	for p in backend.frame.get("parts", []):
		if float(p.get("temp", -1e9)) > bt: bt = float(p.get("temp", -1e9)); best = p
	if best.is_empty(): return "Thermal camera"
	var nm := str(backend.part_by(str(best.uid)).get("label", best.get("partId", "")))
	return "Thermal camera: hottest is %s at %.0f C" % [nm if nm != "" else str(best.uid), bt]

## H52: the click was refused and `note` says why: the ticket shows that line and scrolls to it (bench_ui.reveal_message).
func _refused() -> void:
	if ui and ui.has_method("reveal_message"): ui.reveal_message()

func run_test() -> void:
	if _safety_first(): return
	if backend.passed and mode == "job":
		# 0.7 (Mina): the bench had passed by itself as she pressed TEST, and the first word she read was "Already"; say what was paid
		note = ("Passed. Paid %s. " % _paid_text if _paid_text != "" else "Passed and paid. ") + "Close up and hand it back (H)."; changed.emit(); return
	if bool(backend.ticket.get("eb", false)) and not backend.predictions_done():
		note = "Predict first: write your numbers on the ticket and press Lock in."; changed.emit(); return
	if ui: ui.forget_result()
	var rr: Dictionary = backend.run_bench()
	# H39: the engine refuses a Test before a reading ("Measure it first ..."); that refusal was only kept in the failure slot, which a burnt part's own text holds on R-6, so Test seemed to do nothing
	if not bool(rr.get("ok", true)) and str(rr.get("message", "")) != "":
		note = str(rr.message); _refused()
	changed.emit()

func _shot_test() -> void:   # CB_TEST_AT hook: the bench's own power key, then its own TEST
	if not backend.powered: toggle_power()
	run_test()

func undo() -> void:
	var r := backend.undo(); note = str(r.get("msg", ""))
	_after_history()

## The edit Undo took back, again (Ctrl+Y, Ctrl+Shift+Z, the rail's Redo key on a touch screen).
func redo() -> void:
	var r := backend.redo(); note = str(r.get("msg", ""))
	_after_history()

func _after_history() -> void:
	if BenchMobile.touch_ui():   # a finger's wire and a tap's light do not follow the pointer: they end here
		if wire_from.x >= 0: wire_cancel(note)
		if not _pick_hl.is_empty(): _set_pick_hl({})   # what was lit may be gone
	if board: board.set_marks([])
	capture_until = 0.0; _call(scope, "clear_capture"); last_failure = {}
	changed.emit()


## ------------------------------------------------------------------------------------------------ phase B: jobs, ticket text, free-bench saves

var _campaign := false

## What the customer says when the case is opened, per ticket.
const OPEN_LINE := {
	"1-1": "Case open. A wire runs from the battery's + straight to the LED. Right-click that wire to take it out, then put a resistor in its place.",   # 0.7 (Mina): she added a resistor and the old wire kept feeding the LED
	"1-2": "Case open. Three LEDs in series on one resistor. Measure the current before you change anything.",
	"1-3": "Case open. A link wire puts the full 12 V on the heater element. It needs 8 V.",
	"1-4": "Case open. The load resistor is burnt. Measure the pack before you choose a new one.",
	"1-5": "Exam rig open. Predict first, then build and probe.",
	"2-1": "Case open. 5.6 k over 3.3 k into the ADC. Measure OUT with the meter before you swap anything.",
	"2-2": "Case open. The cable reel is the loop X, the slide wire is the bridge. Wire them to the cell and the galvanometer, then slide the jockey until the needle sits on zero.",
	"2-3": "Case open. The sealed box sits at the lower left. Meter it: volts open, then amps short. Then set the supply: key 4 shows its VOLTAGE knob.",
	"2-4": "Exam rig open. Predict first, then build the potentiometer and slide the jockey to the balance.",
	"3-1": "Case open. 10 k and 22 µF make the timer. Watch OUT on the scope before you change anything.",
	"3-2": "Case open. The button and the pull-up are soldered on, with no filter between SW and OUT. Look at OUT on the scope first.",
	"3-3": "Case open. The relay coil is on the 24 V rail behind 560 ohm. Look at the coil current on the scope before you change anything.",
	"3-4": "Exam rig open. Predict first, then build both cards and let the bench measure them.",
	"4-1": "Case open. The transformer is soldered in; its mains side sits in the red square. Build the bridge and the capacitor on the 12 V side.",
	"4-2": "Case open. IN to OUT is empty. A resistor from IN to OUT and a Zener from OUT to GND, banded end on OUT.",
	"4-3": "Case open. The regulator goes between IN and OUT. Switch on the thermal camera (T) and watch it heat before you choose a heatsink.",
	"4-4": "Your own board. An LM317, two resistors, and 3.30 V on OUT at every load.",
	"4-5": "Exam rig open. Predict first, then build and probe.",
	"5-1": "Case open. Q1 is burnt, and nothing across the fan catches its turn-off kick.",
	"5-2": "Case open. The strip is soldered on. GATE comes from a 3.3 V pin: the FET has to switch fully on from that.",
	"5-3": "Empty board. Diodes, a transistor and resistors: make Y low only when A and B are both high.",
	"5-4": "Case open. IN from the synth, OUT to the amplifier. One transistor, gain about ten.",
	"5-5": "Exam rig open. Predict first, then build and probe.",
	"6-1": "Case open. A TL072 on +-12 V. Look where the 470 k feedback resistor lands: pin 3 is the + input.",
	"6-2": "Case open. The probe feeds 10 k into pin 2, and the probe itself sits behind 100 k.",
	"6-3": "Case open. One LM358 stage at a gain of 100. The second op-amp in the chip (pins 5 to 7) is unused.",
	"6-4": "Case open. An LM741 drives the cleaner. Clip the scope on OUT and look at the shape.",
	"6-5": "Case open. The NTC probe sits on the 5 V pad. An LM393 compares it with half of 5 V, with nothing from OUT back to pin 3.",
	"6-6": "Your own generator. 11 k in, 22 nF from OUT to pin 2, and nothing else across the capacitor.",
	"6-7": "Exam rig open. Predict first, then build and probe.",
	"R-1": "Door open: the cassette on its hubs, the capstan and the pinch roller. The board is out on the service tray. Play it and measure.",
	"R-2": "Lid up: the disc on its spindle and the laser on its sled. The board with the laser's current source is on the tray. Measure before you replace anything.",
	"R-3": "Hood off: the tube, its neck and yoke, the anode cap. The chassis board with the filter capacitor is on the tray. It still holds a charge.",
	"R-4": "Deck open, board out on the tray. Both speakers are on the board: trace the signal on the left and on the right, and compare.",
	"R-5": "Back off: two cells and the spring contact at the plus end. The board is out on the tray. Switch the sound on and measure under load.",
	"R-6": "Lid off: the fuse, the four diodes and the big capacitor on the supply board, out on the tray. The mains side stays shut.",
	"R-7": "Back off: the cell, the coil, the transistor and the diode, out on the tray. Watch OUT and the switching node.",
}
const ARRIVE_LINE := {
	"1-1": "Lio put the torch on the counter. It does not light.",
	"1-2": "Ash left the bike light. It is too dim to be seen at night.",
	"1-3": "Mr. Brook brought the heater in a bucket. The fish were too warm.",
	"1-4": "Bo's car crawls. The battery pack came with it.",
	"1-5": "The exam rig is on the bench. No customer: this one is graded.",
	"2-1": "Kaya's weather station reads low. Someone sized its divider without the ADC on it.",
	"2-2": "The crew's telephone cable has shorted under the lane. They need to know where to dig.",
	"2-3": "Tomo's sealed sensor box died. Nobody makes it any more: measure it, then build its twin.",
	"2-4": "The exam rig is on the bench: a slide-wire potentiometer. No customer: this one is graded.",
	"3-1": "{c}'s camera flash lights its ready-light after a fraction of a second, long before the flash has charged.",
	"3-2": "{c}'s arcade button counts one press as several. The game sees a burst of presses.",
	"3-3": "{c}'s irrigation controller does not click. The relay never pulls in, so the valves stay shut.",
	"3-4": "The exam rig is on the bench: two capacitor cards. No customer: this one is graded.",
	"4-1": "{c}'s wall adapter hums and the radio on it crackles. It plugs into the mains: read the safety card first.",
	"4-2": "{c}'s radio wants a steady 5.1 V. Its supply wanders between 13 and 17 V.",
	"4-3": "{c}'s 3D-printer controller keeps cutting out. Its 5 V regulator gets too hot and shuts down.",
	"4-4": "Your bench needs a 3.3 V rail for the next jobs. You build this one for yourself.",
	"4-5": "The exam rig is on the bench: a Zener regulator. No customer: this one is graded.",
	"5-1": "The fan came in with its driver board. Open the case to work on it.",
	"5-2": "{c}'s LED strip needs 12 V, and the board that switches it only speaks 3.3 V.",
	"5-3": "{c}'s robotics club has run out of logic chips. They need a NAND gate built from parts.",
	"5-4": "{c}'s synth is too quiet for the amplifier. It needs a preamp with a gain of about ten.",
	"5-5": "The exam rig is on the bench: a common-emitter amplifier. No customer: this one is graded.",
	"6-1": "{c}'s mic preamp is dead: its output is stuck at a rail and the mic does nothing.",
	"6-2": "{c}'s pH meter reads about a tenth of the right value, and below zero.",
	"6-3": "{c}'s mic preamp sounds dull. The treble is gone above a few kHz.",
	"6-4": "{c}'s ultrasonic cleaner barely hums. Its piezo gets a small triangle instead of a big sine.",
	"6-5": "{c}'s incubator relay chatters on and off around 50 C.",
	"6-6": "Your function generator's triangle output sits down at the rail, flattened.",
	"6-7": "The exam rig is on the bench: a summing amplifier. No customer: this one is graded.",
	"R-1": "{c}'s cassette player plays slow: voices sound tired. Press Power to hear it, then open it.",
	"R-2": "{c}'s CD player was dropped. It says no disc and the disc never spins.",
	"R-3": "{c}'s television: the picture shrinks and rolls. It ran a minute ago, so it is still charged. Read the safety card first.",
	"R-4": "{c}'s boombox plays on the left and is silent on the right. Press Power to hear it, then open it.",
	"R-5": "{c}'s handheld game plays until the sound comes on, then it dims and restarts. Press Power, then switch the sound on.",
	"R-6": "{c}'s video recorder is dead: no display, no motor. It plugs into the mains: read the safety card first.",
	"R-7": "{c}'s pager does not beep when a message comes. Press Power to send one, then open it.",
}
## The slide wire's jockey (2-2, 2-4): a press or drag on the wire puts it under the pointer, the wheel, the arrow keys (and LB / RB
## on the pad, over the wire) step it by the engine's step (10, 1 or 0.1 mm; J or the right stick key changes it).
func jockey_to_mm(mm: float) -> bool:
	if backend.slide_part().is_empty(): return false
	var r: Dictionary = backend.set_jockey(snappedf(mm, 0.1))
	if not bool(r.ok): note = str(r.msg)
	return bool(r.ok)

func jockey_step(dmm: float) -> bool:
	var ok := jockey_to_mm(backend.jockey_mm() + dmm)
	if ok:
		hover_tip = "JOCKEY %.1f mm" % backend.jockey_mm()
		if sfx: sfx.play("tick")
		changed.emit()
	return ok

func jockey_cycle() -> void:
	if backend.slide_part().is_empty(): return
	backend.cycle_jockey_step()
	hover_tip = "Jockey step %s mm" % String.num(backend.jockey_step_mm()); changed.emit()

func _jockey_to(mp: Vector2) -> void:
	var sp: Dictionary = backend.slide_part()
	if sp.is_empty() or board == null: return
	var hit = _plane_at(0.0050).intersects_ray(cam.project_ray_origin(mp), cam.project_ray_normal(mp))   # the wire's own height: the pointer is over the wire, not over the board below it
	if hit == null: return
	var lp: Vector3 = board.to_local(hit)
	var a := Vector2(float(sp.pins[0][0]), float(sp.pins[0][1])); var b := Vector2(float(sp.pins[2][0]), float(sp.pins[2][1]))
	var t := clampf((Vector2(lp.x / P, lp.z / P) - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	jockey_to_mm(t * 1000.0)
	if Time.get_ticks_msec() - _jockey_tip_ms > 120:   # the paper ticket rebuilds on every change: not on every mouse move
		_jockey_tip_ms = Time.get_ticks_msec(); hover_tip = "JOCKEY %.1f mm" % backend.jockey_mm(); changed.emit()

## The VOLTAGE knob: steps the bench supply (0 - 15 V, 0.01 V resolution) and says the new setting on the tip line.
func supply_step(dv: float) -> bool:
	if backend.supply_volts() <= 0.0 and not backend.bench_q.get("instruments", {}).has("supply"): return false
	var r: Dictionary = backend.set_supply(backend.supply_volts() + dv)
	hover_tip = ("VOLTAGE %.2f V" % backend.supply_volts()) if r.ok else str(r.msg)
	if r.ok and sfx: sfx.play("tick")
	changed.emit()
	return bool(r.ok)

func arrival_line() -> String: return str(ARRIVE_LINE.get(ticket_id, "The device is on the bench. Open the case to work on it.")).replace("{c}", str(backend.ticket.get("customer", "The customer")))

## The first bench job not yet passed (the campaign's next job), else 1-1.
func first_open_ticket() -> String:
	if not _campaign: return CH1[0]
	var done := {}
	for ch in [1, 2, 3, 4, 5, 6, 9]:   # 9: Repairs
		for row in backend.progress(ch).get("tickets", []): if bool(row.get("done", false)): done[str(row.id)] = true
	for id in CH1: if not done.has(id): return id
	return CH1[0]

## The ticket is open (unlocked) in the engine's chapter map.
func _ticket_open(id: String) -> bool:
	if not _campaign: return false
	for row in backend.progress(9 if id.begins_with("R-") else int(id.get_slice("-", 0))).get("tickets", []): if str(row.id) == id: return bool(row.get("open", false))
	return false

func next_job() -> void:
	if _showcase: back_to_title(); return   # the showcase stands alone
	var i := CH1.find(ticket_id)
	var nx: String = CH1[i + 1] if i >= 0 and i + 1 < CH1.size() else ""
	backend.set_power(false); backend.close_ticket()
	if nx == "": back_to_title(); return
	start_job(nx)

var _paid_text := ""
var paid_info := {}   ## the engine's "paid" event of this job, for the ticket's result: {pay, pay_text, stars, tip, tip_text, burnt}
## The exam slip's Lock in: every field must be a number; the engine records them and the hidden band appears.
func predictions_valid(fields: Array) -> bool:
	for fl in fields:
		var tx := str(fl[1]).strip_edges().replace(",", ".")
		if not tx.is_valid_float(): note = "'%s' is not a number. Write a number in each box." % tx if tx != "" else "Write a number in each box first."; changed.emit(); return false
	return true

## H25: sit the exam again (one click on the result): the predictions are cleared, the board stays.
func retry_exam() -> void:
	if backend.retry_exam(): note = "Answers cleared. Write them again, then test again."; sync_board()
	changed.emit()

func lock_predictions(fields: Array) -> void:
	for fl in fields:
		var tx := str(fl[1]).strip_edges().replace(",", ".")
		if not tx.is_valid_float(): note = "'%s' is not a number. Write a number in each box." % tx if tx != "" else "Write a number in each box first."; changed.emit(); return
	for fl in fields:
		var r: Dictionary = backend.predict(str(fl[0]), float(str(fl[1]).strip_edges().replace(",", ".")))
		if not r.ok: note = str(r.msg); changed.emit(); return
	note = "Answer saved. Change it any time before the test passes." if not (backend.ticket.get("answers", []) as Array).is_empty() else "Predictions locked in. Now build it and measure."
	changed.emit()

func paid_text() -> String: return _paid_text if _paid_text != "" else "nothing"

func burn_cost_text() -> String:
	var c = backend.bench_q.get("burnCostText", null)
	return str(c) if c != null else "$0.00"

func set_selector(id: String, i: int) -> void:
	backend.set_selector(id, i); changed.emit()

## 0.6 condition dial (D-money-06): buy it once with the wallet, then run the live bench in any of the ticket's test conditions.
func buy_dial() -> void:
	var r: Dictionary = backend._act("buyUpgrade", ["condition-dial"])
	note = str(r.get("message", "")); backend.refresh_wallet(); backend._refresh_board()
	if sfx and r.get("ok", false): sfx.play("coin")
	changed.emit()

## 0.7 tool ladder (D-tools-07): the bench tools the wallet buys, cheapest first, from the engine ([] on the classic backend).
## Cached per mode, ticket and wallet (the rail asks on every rebuild).
var _tools_key := ""
var _tools: Array = []
func tools() -> Array:
	if not backend.has_method("_q"): return []
	var key := "%s|%s|%d|%d" % [mode, ticket_id, backend.wallet_minor, _tools_buys]
	if key != _tools_key:
		var r = backend._q("tools", [])
		_tools = r if r is Array else []; _tools_key = key
	return _tools
var _tools_buys := 0

func has_tool(id: String) -> bool:
	for t in tools(): if str(t.id) == id: return bool(t.owned)
	return false

func buy_tool(id: String) -> void:
	var r: Dictionary = backend._act("buyUpgrade", [id])
	_tools_buys += 1
	note = str(r.get("message", "")); backend.refresh_wallet(); backend._refresh_board()
	if r.get("ok", false):
		if sfx: sfx.play("coin")
		if id == "thermal-camera" and mode == "job": backend.camera_ok = true
	changed.emit()

func set_condition(id: String) -> void:
	var r: Dictionary = backend._act("setCondition", [id if id != "" else null])
	note = str(r.get("message", "")); backend._refresh_board(); backend._refresh_live(); backend._rebuild_model()
	changed.emit()

## The meter's own LCD text, or what to do to get one.
## Is the meter's glass inside the window and turned toward the camera (so its reading can be read on the meter)?
func meter_display_in_view() -> bool:
	if cam == null or dmm == null or not dmm.is_visible_in_tree() or not dmm.has_method("lcd_corners"): return false
	var vr := get_viewport().get_visible_rect().size
	for q: Vector3 in dmm.lcd_corners():
		if cam.is_position_behind(q): return false
		var p := cam.unproject_position(q)
		if p.x < 0.0 or p.y < 0.0 or p.x > vr.x or p.y > vr.y - 80.0: return false
	return dmm.jack_dir().dot((cam.global_position - dmm.lcd_centre()).normalized()) > 0.3

func meter_text() -> String:
	var d: Dictionary = backend.dmm()
	if str(d.get("mode", "OFF")) == "OFF": return "off  (M for leads)"
	if backend.probes.get("red") == null or backend.probes.get("black") == null: return "%s  leads not placed" % str(d.get("mode", ""))
	if str(d.get("text", "")) == "----":   # say why there is no reading (Noor saw "----" and nothing else)
		if not backend.powered: return "%s ----  power is off" % str(d.get("mode", ""))
		var why := str(d.get("note", ""))
		return "%s ----  %s" % [str(d.get("mode", "")), why if why != "" else "a lead is on an empty pad"]
	return "%s %s" % [str(d.get("text", "----")), str(d.get("unit", ""))]

## One line of live numbers for the bench control plate.
func readout_text() -> String:
	if not backend.powered: return "POWER OFF"
	if ticket_id == TICKET and mode == "job":
		var fan_v: float = backend.volt_at([16, 2]) - backend.volt_at([22, 2])
		return "FAN %s" % (BenchUI.si(fan_v, "V") if pin_mode() != "100 Hz" else "switching")
	var sv: Dictionary = backend.scope_view
	if str(sv.get("text", "")) != "": return "%s  %s" % [str(sv.get("label", "")).to_upper(), _sig3(sv)]
	return "POWER ON"

## Live values per spec id while powered: the gauge spec from the engine's gauge, and 5-1's three from the fan and pin.
func live_specs() -> Dictionary:
	var out := {}
	if not backend.powered: return out
	if ticket_id == TICKET and mode == "job":
		var fan_v: float = backend.volt_at([16, 2]) - backend.volt_at([22, 2])
		var has_i: bool = str(backend.scope_view.get("text", "")) != ""
		if pin_mode() == "high": out["fanhi"] = BenchUI.si(fan_v, "V")
		if pin_mode() == "low": out["fanlo"] = BenchUI.si(fan_v, "V")
		if has_i: out["ipin"] = BenchUI.si(float(backend.scope_view.get("value", 0.0)) / 1000.0, "A")
		return out
	var g = backend.card.get("gauge", null)
	if g is Dictionary and str(backend.scope_view.get("text", "")) != "":
		out[str(g.spec)] = _sig3(backend.scope_view)
		var gu := str(g.get("unit", ""))
		if gu == "uA": out[str(g.spec)] = "%s µA" % EngineBench._g(float(backend.scope_view.get("value", 0.0)), 3)   # H12: band_si put the k of 1650 in front of the engine's "uA": "1.65 kuA"
		elif gu != "": out[str(g.spec)] = band_si(str(g.spec), BenchUI.si_value("%s %s" % [str(backend.scope_view.get("value", 0.0)), str(backend.scope_view.get("unit", gu))], gu), gu)
	# 0.6 (Noor on 1-2): LED 1 showed the live gauge while LEDs 2 and 3 showed the last test (the tired battery), so a series
	# chain read as three different currents. Every current spec on a part now reads the live frame, as the gauge does, and a
	# current is shown as its size: the battery's "-19.6 mA" (current into its plus terminal) reads "19.6 mA" delivered.
	for s in backend.card.get("specs", []):
		var pr := str(s.get("probe", ""))
		var m := _re_ipart().search(pr)
		if m == null or out.has(str(s.id)): continue
		var uid := _nth_part(m.get_string(1), int(m.get_string(2)))
		if uid == "": continue
		var fp: Dictionary = backend._frame_part(uid)
		if fp.is_empty(): continue
		var amps := backend.led_current(uid) if fp.has("led") else (float(fp.pins[0].i) if fp.has("pins") and (fp.pins as Array).size() > 0 else 0.0)
		out[str(s.id)] = band_si(str(s.id), _shown_current(str(s.id), amps), "A")
	return out

## 0.7 (Leo, 1-2): 13.97 mA read "14 mA" and failed a 14-20 mA band. When rounding would put the shown number on the other side
## of a band edge from the true value, show one or two more digits ("13.97 mA").
func band_si(id: String, v: float, unit: String) -> String:
	var t := BenchUI.si(v, unit)
	var lo = null; var hi = null
	for src in [backend.card, backend.ticket]:
		for tg in (src as Dictionary).get("targets", []):
			if str(tg.get("id", "")) == id: lo = tg.get("lo", null); hi = tg.get("hi", null)
	if lo == null or hi == null: return t
	var flip := float(hi) <= 0.0   # a band at or below zero is shown as a size (_shown_current)
	var inside := func(x: float) -> bool: return (-x if flip else x) >= float(lo) and (-x if flip else x) <= float(hi)
	var truth: bool = inside.call(v)
	for extra in [1, 2]:
		if inside.call(BenchUI.si_value(t, unit)) == truth: return t
		t = BenchUI.si(v, unit, extra)
	return t

## Ravi (0.6): a current shows as its size only when the spec's whole band is at or below zero (1-2's battery: -25 mA .. 0, current
## into its plus terminal while it delivers). A band that crosses zero keeps the sign, because the sign is the lesson there (2-2's
## galvanometer either side of balance, 5-2's strip when off).
func _shown_current(id: String, amps: float) -> float:
	for src in [backend.card, backend.ticket]:
		for tg in (src as Dictionary).get("targets", []):
			if str(tg.get("id", "")) == id and tg.get("hi", null) != null: return -amps if float(tg.hi) <= 0.0 else amps
	return amps

static var _re_ip: RegEx
static func _re_ipart() -> RegEx:
	if _re_ip == null: _re_ip = RegEx.create_from_string("^\\s*i\\(@([a-z0-9-]+)#(\\d+)\\)\\s*$")
	return _re_ip

## The engine's `@partId#n`: the n-th part of that kind in board order (fixed parts included), as src/sim/rig.ts resolves it.
func _nth_part(pid: String, n: int) -> String:
	var k := 0
	for p in backend._all_parts:
		if str(p.get("partId", "")) == pid:
			k += 1
			if k == n: return str(p.uid)
	return ""

## The scope's gauge value with three significant digits ("14.9551 mA" -> "15.0 mA").
static func _sig3(sv: Dictionary) -> String:
	var v := float(sv.get("value", 0.0)); var u := str(sv.get("unit", ""))
	var a := absf(v); var d := 2 if a < 10.0 else (1 if a < 100.0 else 0)
	return "%s %s" % [String.num(v, d), u]

## A measured bench value in the spec's unit (from the spec name: current, power, voltage).
func spec_text(id: String, v: float) -> String:
	var nm := ""; var eu := ""
	for s in backend.ticket.get("specs", []): if str(s.id) == id: nm = str(s.get("name", "")).to_lower(); eu = str(s.get("unit", ""))
	var g = backend.card.get("gauge", null)
	if eu == "" and g is Dictionary and str(g.get("spec", "")) == id: eu = str(g.get("unit", ""))
	if eu == "%": return "%s %%" % EngineBench._g(v, 3)   # H3: the engine says what the row measures; a time is s, a count has no unit
	if eu == "count": return str(int(roundf(v)))
	if eu == "A": v = _shown_current(id, v)   # Ravi: the size only where the band is all at or below zero (1-2's battery)
	if eu != "" and id != "ipin": return band_si(id, v, eu)   # the engine's own unit (level probe or gauge): 2-1 printed "3.27 W" when "with" matched " w"
	var words := nm.replace(",", " ").replace("(", " ").replace(")", " ").split(" ", false)
	# 0.7 (6-4 on the low tier): a distortion row printed its 0.0101 % as "10.1 mV"; a band in percent prints in percent
	if "%" in words or "distortion" in words: return "%s %%" % EngineBench._g(v, 3)
	var unit := "V"
	if "current" in words or "ma" in words or id.begins_with("i"): unit = "A"
	elif "power" in words or "w" in words or "watts" in words: unit = "W"
	if id == "ipin": unit = "A"
	return BenchUI.si(v, unit)

## Free bench builds: three slots, saved by the engine (parts, values, wires) under the user data folder.
func _build_path(slot: int) -> String: return "user://bench_build_%d.json" % slot
func has_build(slot: int) -> bool: return FileAccess.file_exists(_build_path(slot))
func _build_data() -> Dictionary:
	var parts: Array = []
	for p in backend.parts:
		if bool(p.get("fixed", false)): continue
		parts.append({"partId": str(p.partId), "value": p.get("value", null), "variant": str(p.get("variant", "")), "kind": str(p.get("kind", "")), "x": int(p.x), "y": int(p.y), "rot": int(p.get("rot", 0))})
	var wires: Array = []
	for w in backend.wires:
		if not bool(w.get("fixed", false)): wires.append({"path": w.path})   # (a fixed wire is the board's own: it is there already when a build is loaded)
	return {"v": 1, "parts": parts, "wires": wires}
func save_build(slot: int) -> void:
	var bd := _build_data(); var parts: Array = bd.parts; var wires: Array = bd.wires
	if not BmSave.write_text(_build_path(slot), JSON.stringify(bd)): note = "Could not save build %d." % slot; changed.emit(); return
	note = "Saved build %d: %d parts, %d wires." % [slot, parts.size(), wires.size()]; changed.emit()
func load_build(slot: int) -> void:
	if not has_build(slot): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(_build_path(slot)))
	if not d is Dictionary: note = "Build %d is not readable." % slot; changed.emit(); return
	backend.set_power(false)
	for p in backend.parts.duplicate():
		if not bool(p.get("fixed", false)): backend.delete_part(str(p.uid))
	for w in backend.wires.duplicate(): backend.delete_wire(str(w.wid))
	var placed := 0; var wired := 0
	for p in d.get("parts", []):
		var r := backend.place({"partId": str(p.partId), "value": p.get("value", null), "variant": str(p.get("variant", "")), "kind": str(p.get("kind", ""))}, int(p.x), int(p.y), int(p.get("rot", 0)))
		if bool(r.get("ok", true)): placed += 1
	for w in d.get("wires", []):
		var path: Array = w.path
		var r2 := backend.add_wire(path[0], path[path.size() - 1])
		if bool(r2.get("ok", true)): wired += 1
	note = "Loaded build %d: %d parts, %d wires." % [slot, placed, wired]
	sync_board(); changed.emit()

## ------------------------------------------------------------------------------------------------ 0.4.1 README clips (QA only)

## CB_DEMO=<name>: a timed sequence through the bench's own methods, for the README GIFs (recorded from a GPU window).
##   pick     1-1: pick the 220 ohm from the sorting box, the ghost rides to the pads, it is placed
##   supply   2-3: the VOLTAGE knob steps the supply up to 8 V, OUTPUT, then TEST
##   measure  2-1: meter leads on OUT (2.76 V), the divider rebuilt, the meter reads 3.35 V, TEST passes
##   burn     1-1: power names the arrived-burnt LED; Ctrl+Z fits a fresh one; power again: it burns, and the rush bill lands
func _demo(name: String) -> void:
	var f0 := Engine.get_frames_drawn()
	while Engine.get_frames_drawn() < f0 + 30: await get_tree().process_frame   # past the splash and the first shader compiles
	print("DEMO go ", name, " frame ", Engine.get_frames_drawn())   # the recorder starts capturing on this line (0.7: the frame number is printed, to cut a movie-writer file there)
	var at := func(t: float, f: Callable): get_tree().create_timer(t + 1.0).timeout.connect(f)
	match name:
		"pick":
			var fam: Dictionary = {}
			at.call(1.0, func():
				for s in sort_box.slots: if str(s.item.partId).begins_with("res"): fam = s
				if not fam.is_empty(): pick_part(fam.item))
			at.call(1.5, func(): set_view(5))
			for i in 6: at.call(2.4 + i * 0.25, func(): _hover(cam.unproject_position(board.pad_world(2 + i, 9)), true))
			at.call(4.2, func():
				var r := backend.place(place_item, 7, 9, 0); note = str(r.get("msg", "")); set_tool("select"); changed.emit())
		"supply":
			for i in 6: at.call(1.0 + i * 0.35, func(): hover_tip = ""; supply_step(0.5))
			at.call(4.2, func(): _hit("psu_output"))
			at.call(5.0, func(): _hit("psu_test"))
		"measure":
			at.call(0.8, func(): if not backend.powered: toggle_power())
			at.call(1.6, func(): backend.set_dial("V"); backend.set_probe("red", [14, 2]); changed.emit())
			at.call(2.2, func(): backend.set_probe("black", [14, 8]); changed.emit())
			at.call(4.0, func(): backend.build_ref(ticket_id); sync_board(); if not backend.powered: toggle_power())
			at.call(4.6, func(): backend.set_dial("V"); backend.set_probe("red", [14, 2]); backend.set_probe("black", [14, 8]); changed.emit())
			at.call(6.0, func(): run_test())
		"swap31":   # 0.5: 3-1 arrives with a 22 uF capacitor; the wheel steps it to 100 uF in place; power, test, pass
			at.call(0.4, func(): open_case(); set_view(5))
			at.call(1.6, func(): if not backend.powered: toggle_power())
			at.call(3.0, func(): toggle_power())
			for i in 8: at.call(3.6 + i * 0.4, func():
				for p in backend.parts: if str(p.partId) == "cap-el" and not bool(p.get("fixed", false)) and float(p.value) < 99e-6:
					var n3: Node3D = parts3d.get(str(p.uid), null)
					if n3:
						var cp := cam.unproject_position(n3.global_position + Vector3(0, 0.004, 0))
						_set_pick_hl(_pick_item(cp))   # 0.7: the wheel steps a value only after the pointer rested on the part (0.6 rule), so the clip rests first
						_wheel_value(cp, 1))
			at.call(7.2, func(): if not backend.powered: toggle_power())
			at.call(9.6, func(): run_test())
		"jockey22":   # 0.5: 2-2 cable fault: the jockey slides along the wire and the galvanometer needle swings through zero
			at.call(0.4, func(): open_case(); set_view(5))
			at.call(1.0, func(): if not backend.powered: toggle_power())
			for i in 24: at.call(1.6 + i * 0.22, func(): jockey_to_mm(150.0 + i * 12.0))
		"testbed":   # 0.5: the fan driver switching at 100 Hz; the flyback diode comes out; the coil's kick burns the transistor
			at.call(0.6, func(): backend.set_selector("pin", 2); if not backend.powered: toggle_power())
			at.call(3.2, func(): Testbed.apply_break(self, "no_diode"))
			at.call(3.9, func(): Testbed.set_running(self, true))   # 0.7: a break lands paused; the clip lets time run so the burn shows
		"dimmer":   # 0.6 testbed (CB_L2=testbed CB_TESTBED=dimmer): power; the knob turns from 10 % to full; the strip brightens
			at.call(0.4, func(): set_view(5))
			at.call(0.9, func(): if not backend.powered: toggle_power())
			var pot := ""
			for p in backend.parts: if str(p.partId) == "pot-panel": pot = str(p.uid)
			for i in 17: at.call(1.4 + i * 0.35, func():
				var a := 0.97 - 0.025 * i   # from the dark end up to full (the wiper's alpha runs from end A; the knob reads 1 - alpha)
				backend._act("setPot", [pot, a]); pot_alpha[pot] = a
				var pn = parts3d.get(pot, null)
				if pn: pn.set_knob(a)
				note = "Knob at %d %%. Strip current %.0f mA." % [int(round((1.0 - a) * 100)), absf(backend.part_current("f1")) * 1000.0]; changed.emit())
		"thermal43":   # 0.6: 4-3 with the reference built; power, half an amp, the thermal camera shows the 7805 heating
			at.call(0.4, func(): open_case(); backend.build_ref(ticket_id); sync_board(); set_view(5))
			at.call(1.0, func(): if not backend.powered: toggle_power())
			at.call(1.6, func(): toggle_thermal())
		"burn":   # the arrived-burnt LED is named as the customer's; Ctrl+Z fits a fresh one; still straight on 9 V, it burns and is billed
			at.call(0.5, func(): set_view(5))
			at.call(1.2, func(): toggle_power())
			at.call(3.0, func(): undo())
			at.call(4.2, func(): toggle_power())

## 0.5: the wheel over a placed part steps its value through what the box stocks for it (wires stay), so a repair swaps a value
## in place. False when the mouse is not over a part with values (the wheel then zooms as before).
## H27 (hand play 12-06: 220 Ω to 22 kΩ took 24 to 48 notches): the index of the value a decade away, x10 up or / 10 down, among the offered `values` (nearest in ratio). The offered
## values do not change: past either end it stays where it is. Ctrl+Shift+wheel, and on the pad RT held with LB / RB, use it.
static func decade_index(values: Array, i: int, dir: int) -> int:
	if i < 0 or i >= values.size() or float(values[i]) <= 0.0: return i
	var cur := float(values[i]); var want := cur * (10.0 if dir > 0 else 0.1)
	var best := i; var bd := INF
	for k in values.size():
		var v := float(values[k])
		if v <= 0.0 or (dir > 0 and v <= cur) or (dir < 0 and v >= cur): continue
		var d := absf(log(v / want))
		if d < bd: bd = d; best = k
	return best

func _wheel_value(mp: Vector2, dir: int, plain := false, decade := false, lit_item := {}) -> bool:
	if not (mb_wheel_ok()): return false
	var it: Dictionary = lit_item if not lit_item.is_empty() else _pick_item(mp)   # the touch keys step what is lit
	if it.is_empty() or str(it.kind) != "part": return false
	# 0.6 (Tess: "I rolled the wheel over the board and the resistor turned into 1 k"): a wheel that sweeps over a part while zooming
	# zooms. The value steps only once the pointer has rested on the part (its tip showing) for a moment.
	if str(it.id) != str(_pick_hl.get("id", "")) or (lit_item.is_empty() and Time.get_ticks_msec() - _pick_hl_ms < 350): return false
	var part := {}
	for p in backend.parts: if str(p.uid) == str(it.id): part = p
	if str(part.get("kind", "")) == "POT" and not bool(part.get("fixed", false)):
		# 0.6 testbed dimmer: the wheel over a panel pot turns its knob (5 % a step); the engine moves the wiper
		var a := clampf(float(pot_alpha.get(str(it.id), 0.5)) - 0.05 * dir, 0.0, 1.0)
		pot_alpha[str(it.id)] = a
		var rp: Dictionary = backend._act("setPot", [str(it.id), a])
		var pn = parts3d.get(str(it.id), null)
		if pn and pn.has_method("set_knob"): pn.set_knob(a)
		note = "Knob at %d %%." % int(round((1.0 - a) * 100.0)) if rp.get("ok", false) else str(rp.get("message", ""))
		changed.emit(); return true
	if part.is_empty() or part.get("value", null) == null or bool(part.get("fixed", false)): return false
	if plain: return false   # 0.7: a plain wheel over a valued part zooms (Shift+wheel steps the value); a panel pot above still turns
	var vals: Array = []
	for d in drawer():
		if str(d.get("partId", "")) == str(part.partId) and d.get("value", null) != null and not vals.has(float(d.value)): vals.append(float(d.value))
	if vals.size() < 2: return false
	vals.sort()
	var cur := float(part.value); var i := 0
	for k in vals.size(): if absf(float(vals[k]) - cur) <= absf(float(vals[i]) - cur): i = k
	var j := decade_index(vals, i, dir) if decade else clampi(i + dir, 0, vals.size() - 1)
	if j == i: note = "That is the %s value in the box." % ("largest" if dir > 0 else "smallest"); changed.emit(); return true
	var r: Dictionary = backend.set_value(str(it.id), float(vals[j]))
	note = str(r.get("message", r.get("msg", ""))); sync_board()
	# 0.6: the hover tip kept the old value ("470 ohm resistor" after a step to 680): name the part again from the new board
	var keep_ms := _pick_hl_ms; _pick_hl = {}; _set_pick_hl(_pick_item(mp)); _pick_hl_ms = keep_ms
	changed.emit()
	return true

## Shift+wheel with a part in hand: the next or previous value of its family, by value. True when it handled the notch (also at the
## ends, where it says so); false when the part has no other value, so the wheel zooms.
func _step_in_hand(dir: int, decade := false) -> bool:
	if place_item.is_empty() or place_item.get("value", null) == null: return false
	var key := str(place_item.partId) + "|" + str(place_item.variant)
	for f in tray_families():
		if _fam_key(f) != key or (f.items as Array).size() < 2: continue
		var items: Array = (f.items as Array).duplicate()
		items.sort_custom(func(a, b): return float(a.value) < float(b.value))
		var i := 0
		for k in items.size(): if str(items[k].label) == str(place_item.label): i = k
		var j := decade_index(items.map(func(x): return float(x.value)), i, dir) if decade else clampi(i + dir, 0, items.size() - 1)
		if j == i:
			note = "That is the %s value in the box." % ("largest" if dir > 0 else "smallest"); changed.emit(); return true
		for k in (f.items as Array).size(): if str(f.items[k].label) == str(items[j].label): tray_step(key, f.items, k)
		return true
	return false

func mb_wheel_ok() -> bool: return backend.has_method("set_value") and mode in ["job", "free"]


## ------------------------------------------------------------------------------------------------ phones and tablets
## The touch keys of the interface (BenchUI) and the touch layer call the bench's own actions below; each is what a key or the
## mouse already does. Back and the app's focus come from the BLACKMETAL kit (BenchMobile.bm()).
var touch: BenchTouch
var pause_menu := false      ## the pause plate is up: the simulation holds and nothing reaches the bench
var quit_ask := false        ## the title asks before leaving (Back on the title)
var low_power := false       ## the app is in the background (a phone): no simulation, the frame rate held down

## Where the pointer is: the finger's aim point while a finger is down (the ghost and the ring sit above the finger), else the mouse.
func pointer_pos() -> Vector2:
	return touch.aim if touch != null and touch.aiming() else get_viewport().get_mouse_position()

## R: the part in hand turns a quarter.
func rotate_in_hand() -> void:
	if tool == "place": place_rot = (place_rot + 1) % 4; _hover(pointer_pos())

## [ and ]: the part in hand becomes the next or previous one of its family in the box.
func step_in_hand(dir: int) -> void:
	if tool != "place": return
	for fam in tray_families():
		if str(fam.items[0].partId) == str(place_item.get("partId", "")) and str(fam.items[0].variant) == str(place_item.get("variant", "")):
			tray_step(_fam_key(fam), fam.items, tray_index(fam) + dir)

## True when the part in hand has other values in the box.
func hand_has_values() -> bool:
	if tool != "place" or place_item.is_empty(): return false
	for fam in tray_families():
		if _fam_key(fam) == str(place_item.get("partId", "")) + "|" + str(place_item.get("variant", "")): return (fam.items as Array).size() > 1
	return false

## What is lit on the board (a tap lights a part or a wire, as the pointer's rest does with a mouse): {} or {kind, id, label}.
func lit() -> Dictionary: return _pick_hl

## The legs of the lit part or the corners of the lit wire, on the bench (the touch form hangs Delete and Undo beside them).
func lit_points() -> Array:
	var out: Array = []
	if _pick_hl.is_empty() or board == null: return out
	var pts: Array = []
	if str(_pick_hl.get("kind", "")) == "part":
		for p in backend.parts: if str(p.uid) == str(_pick_hl.id): pts = p.pins
	else:
		for w in backend.wires: if str(w.wid) == str(_pick_hl.id): pts = w.path
	for q in pts: out.append(board.pad_world(int(q[0]), int(q[1])))
	return out

## True when the lit part has a value the box can change (Shift+wheel with a mouse).
func lit_has_values() -> bool:
	if _pick_hl.is_empty() or str(_pick_hl.get("kind", "")) != "part": return false
	for p in backend.parts:
		if str(p.uid) == str(_pick_hl.id): return str(p.get("kind", "")) == "POT" or (p.get("value", null) != null and not bool(p.get("fixed", false)))
	return false

## Shift+wheel over the lit part, as a key.
func step_lit_value(dir: int) -> void:
	if not _pick_hl.is_empty(): _wheel_value(Vector2.ZERO, dir, false, false, _pick_hl)

## Right-click on the lit part or wire, as a key: it is removed (a burnt part is replaced first).
func remove_lit() -> void:
	if tool == "select" and not _pick_hl.is_empty(): _right_click(Vector2.ZERO, _pick_hl)

## True once the supply's VOLTAGE knob was tapped (the wheel over it, with a mouse): the touch bar shows Volts - and +.
func supply_adjustable() -> bool:
	return mode in ["job", "free"] and touch != null and touch.knob == "psu_volt"

## True when the board has a slide wire (2-2, 2-4): the arrow keys and J on a keyboard.
func has_jockey() -> bool: return mode in ["job", "free"] and not backend.slide_part().is_empty()

## The pause plate: Back on a phone, Esc while it is up, and the app coming back from the background.
func set_pause(on: bool) -> void:
	on = on and mode != "title"
	if pause_menu == on: return
	pause_menu = on
	if not on: _auto_paused = false
	if on and touch != null: touch.cancel()
	# the concept cards and the repair card are drawn above the interface: with the plate up they would cover its Resume key
	# (first phone play: the app came back with a card open, and neither the card's Next nor Resume could be reached)
	if primer_open(): primer.visible = not on
	if repair_desk != null and is_instance_valid(repair_desk) and repair_desk.layer != null: repair_desk.layer.visible = not on
	changed.emit()

## Android's Back (and the Back key of the pause plate): the topmost thing closes; with nothing open the bench pauses; the title
## asks before the game leaves. It never quits by itself.
func on_back() -> void:
	if quit_ask: quit_ask = false; changed.emit(); return
	if ui != null and ui.close_sheet(): return
	if pause_menu: set_pause(false); return
	if mode == "title":
		if ui != null and ui.title_settings: ui.title_settings = false
		else: quit_ask = true
		changed.emit(); return
	if primer_open(): primer.skip(); return
	if ui != null and ui.view_menu: ui.view_menu = false; changed.emit(); return
	if ui != null and ui.schem: ui.toggle_schematic(); return
	if tool != "select" or not _pick_hl.is_empty(): esc(); return
	set_pause(true)
	autosave(true)

## The app left the foreground. On a phone the system may end it there without a word: the work in progress is saved at once (the
## kit's snapshot that follows holds what is on disk), the simulation holds behind the pause plate and the frame rate is held down.
## A finger that was down is forgotten: its lift may never be reported. A desktop window that loses focus goes on as before (a
## scope left running beside a datasheet is a use, not an accident).
var _auto_paused := false    ## the pause plate was put up by the app leaving, not by the player: it goes when the app is back
func _on_focus_lost() -> void:
	if touch != null: touch.reset()
	if not BenchMobile.is_mobile(): return
	low_power = true
	OS.low_processor_usage_mode = true
	if mode == "title": return
	if not pause_menu: set_pause(true); _auto_paused = true
	autosave(true)

## The app is back in front. The bench runs again by itself unless the player had paused it before leaving (first phone play:
## "the game does not resume").
func _on_focus_gained() -> void:
	if touch != null:
		touch.reset()
		if BenchMobile.touch_ui(): touch.release_all()
	if not low_power: return
	low_power = false
	OS.low_processor_usage_mode = false
	if _auto_paused: set_pause(false)
	changed.emit()

## ------------------------------------------------------------------------------------------------ where the player was
## A phone ends an app in the background without a word, and a player leaves in the middle of a board. What was on the bench is
## kept as it is worked on and comes back from the title's Continue key:
##   a job        the engine's save (the whole campaign with the open ticket and its half-built board; EngineBench.save_game)
##   the free bench   its parts and wires, as a build file (slot AUTO_BUILD, the same file the three build slots write)
##   SESSION_FILE     which of the two, the ticket, the case, the view and the camera (written through BmSave: atomic, with backups)
## Saved when the app leaves the foreground, on Back's pause, on leaving to the title, when the window is closed, and every
## `autosave_every` seconds while the board differs from what was last saved. Never in a run that does not save (CB_NOSAVE, a
## deep-linked ticket), never the showcase (its unlocks are not the player's) and never the testbed (its devices are loaded whole).
const SESSION_FILE := "user://look2_session.json"
const AUTO_BUILD := 0
var autosave_every := 20.0
var autosaves := 0           ## how many times the work was written (a flow reads it)
var _auto_t := 0.0
var _saved_sig := ""
var _session_text := ""

func _can_autosave() -> bool:
	if _nosave() or _showcase or handed or backend == null: return false
	return (mode == "job" and _campaign and CH1.has(ticket_id)) or (mode == "free" and str(testbed_device) == "")

func _board_sig() -> String: return "%s|%s|%d" % [mode, ticket_id, hash([backend.parts, backend.wires])]

func _session() -> Dictionary:
	return {"v": 1, "mode": mode, "ticket": ticket_id, "title": str(backend.ticket.get("title", "")), "case": "closed" if case_closed() else "open", "view": view,
		"cam": [g_tgt.x, g_tgt.y, g_tgt.z, g_yaw, g_pitch, g_dist]}

## Writes the work in progress if it changed (or `force`: the moments after which there may be no other). True when it is on disk.
func autosave(force := false) -> bool:
	_auto_t = 0.0
	if not _can_autosave(): return false
	var sig := _board_sig()
	if force or sig != _saved_sig:
		if mode == "job": backend.save_game()
		elif not BmSave.write_text(_build_path(AUTO_BUILD), JSON.stringify(_build_data())): return false
		_saved_sig = sig; autosaves += 1
	var text := JSON.stringify(_session())
	if text != _session_text:
		if not BmSave.write_text(SESSION_FILE, text): return false
		_session_text = text
	return true

## What Continue would bring back: {} when there is nothing (no file, an unreadable one, a job without the engine's save).
func saved_session() -> Dictionary:
	if _nosave() or backend == null or not FileAccess.file_exists(SESSION_FILE): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(SESSION_FILE))
	if not (d is Dictionary) or not (str(d.get("mode", "")) in ["job", "free"]): return {}
	if str(d.mode) == "job" and (not backend.has_save() or not (str(d.get("ticket", "")) == "" or CH1.has(str(d.ticket)))): return {}
	return d

## One line for the title's Continue key.
func session_line() -> String:
	var d := saved_session()
	if d.is_empty(): return ""
	if str(d.mode) == "free": return "The free bench, as you left it."
	if str(d.ticket) == "": return "The next job."
	return "Job %s%s, as you left it." % [str(d.ticket), (" " + str(d.title)) if str(d.get("title", "")) != "" else ""]

## The title's Continue: the job (or the free bench) that was open, its board, the case and the view as they were.
func continue_session() -> void:
	var d := saved_session()
	if d.is_empty(): return
	if str(d.mode) == "free":
		start_free()
		if has_build(AUTO_BUILD): load_build(AUTO_BUILD)
		note = "The free bench is as you left it."
	else:
		_campaign = false   # the save on disk is read again: it has the board
		start_job(str(d.ticket))
		if mode != "job" or ticket_id != str(d.ticket): return   # the ticket did not open (an older save): the first open one did
		if str(d.get("case", "")) == "open" and case_node != null and case_closed(): case_node.set_state("open", false)
		note = "Your unfinished board is back." if backend.resumed else "Back on job %s." % ticket_id
	var cam: Array = d.get("cam", [])
	set_view(clampi(int(d.get("view", 2)), 1, 5), true)
	if cam.size() == 6 and not _focus_view_n(view):
		g_tgt = Vector3(float(cam[0]), float(cam[1]), float(cam[2])).clamp(Vector3(-0.8, 0.0, -0.4), Vector3(0.8, 0.4, 0.5))
		g_yaw = float(cam[3]); g_pitch = clampf(float(cam[4]), deg_to_rad(-89.0), deg_to_rad(-5.0)); g_dist = clampf(float(cam[5]), 0.1, 2.0)
		tgt = g_tgt; yaw = g_yaw; pitch = g_pitch; dist = g_dist
	_saved_sig = _board_sig(); _session_text = JSON.stringify(_session())
	sync_board(); changed.emit()

func _focus_view_n(v: int) -> bool: return v in [3, 4]   # the scope's and the device's views are fixed poses

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and backend != null: autosave(true)
