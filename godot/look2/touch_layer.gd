class_name BenchTouch
extends Node
## Fingers on the bench (phones, tablets, touch laptops). Every gesture ends in an action the bench already has for the mouse
## (Workbench._left, _hover, _right_click, the camera goals), so the rules of the bench stay in one place. The keys of the interface
## are ordinary Controls: they take a finger through Godot's mouse emulation before anything gets here (_unhandled_input), and the
## bench drops the emulated mouse copy of a finger (Workbench._unhandled_input).
##
##   One finger, nothing in hand (Select)
##     tap                 a click: bench keys (OUTPUT, TEST, the dial), a box compartment (the part is in hand), the closed case.
##                         On a part or a wire it lights it, and the rail's Value and Remove keys act on it
##     drag                moves the view (from a box compartment: carries the part to the board; on the slide wire: the jockey)
##     long press          on a part or wire: lights it; on the lit one: removes it (a right-click). 0.45 s
##     double tap          on the empty bench: the view key's pose again
##   One finger, a part, wire or lead in hand
##     touch and drag      aims: the ghost and the ring sit AIM_DP above the finger, so the finger does not hide the hole
##     lift                puts it down there (a part goes in, a lead goes on, a wire end is set: tap, then tap the other end)
##     hold still 0.25 s   with the Wire tool on a hole: the wire starts there; drag to the other end and lift
##   Two fingers
##     drag                moves the view          pinch   zooms          twist   turns the view
##     both up or down, side by side               tilts the view
##
## A second finger ends whatever the first was doing without a click. Sizes are in dp (BenchMobile.dp()).

const SLOP_DP := 9.0          ## a finger that moved less than this has not moved
const AIM_DP := 44.0          ## the ghost and the ring sit this far above the finger
const LONG_MS := 450
const WIRE_HOLD_MS := 250
const DOUBLE_MS := 320

var bench: Workbench
var fingers := {}             ## touch index -> canvas position
var stroke := ""              ## "" | pending | pan | aim | wire | tray_pending | tray | jockey | multi | dead
var aim := Vector2.ZERO       ## where the finger's stroke points (above the finger while something is in hand)
var knob := ""                ## the bench knob the last tap chose ("psu_volt"): the rail shows its - and + keys
var taps := 0                 ## counters a flow reads
var long_presses := 0
var _down_at := Vector2.ZERO
var _down_ms := 0
var _moved := false
var _still_at := Vector2.ZERO
var _still_ms := 0
var _last_tap_ms := -10000
var _last_tap_at := Vector2.ZERO
var _m_mode := ""             ## two fingers: "" (undecided) | free | tilt
var _m_c := Vector2.ZERO
var _m_d := 1.0
var _m_a := 0.0
var _m_c0 := Vector2.ZERO
var _m_d0 := 1.0
var _m_a0 := 0.0

func _slop() -> float: return SLOP_DP * BenchMobile.dp()

## True while a finger is aiming a part, a wire end or a lead (the tip and the ghost follow `aim`, not the mouse).
func aiming() -> bool: return stroke in ["aim", "wire", "tray"]

## The point a stroke acts on: above the finger while something is in hand, so the hole stays in sight.
func aim_of(pos: Vector2) -> Vector2: return pos - Vector2(0.0, AIM_DP * BenchMobile.dp())

## Ends the stroke without a click (the pause plate, a second finger, a job that closed).
func cancel() -> void:
	if stroke == "jockey": bench._left(false, _down_at)
	if stroke == "tray": bench._tray_press = false
	stroke = "dead" if not fingers.is_empty() else ""

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag) or bench == null: return
	if not BenchMobile.touched:
		BenchMobile.touched = true; bench.changed.emit()   # the first finger: the interface rebuilds with its touch keys
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			if st.canceled: return
			fingers[st.index] = st.position
			if bench.mode == "title" or bench.pause_menu: stroke = "dead"
			elif fingers.size() == 1: _begin(st.position)
			elif fingers.size() == 2: cancel(); _begin_multi()
		else:
			var was := fingers.size()
			fingers.erase(st.index)
			if was == 1 and fingers.is_empty():
				if not st.canceled and bench.mode != "title" and not bench.pause_menu: _end(st.position)
				stroke = ""
			elif fingers.is_empty(): stroke = ""
			else: stroke = "dead"   # one finger of two lifted: the other does nothing until it lifts too
	else:
		var sd := e as InputEventScreenDrag
		if not fingers.has(sd.index): return
		fingers[sd.index] = sd.position
		if stroke == "multi": _multi()
		elif fingers.size() == 1: _move(sd.position, sd.relative)
	get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	if bench == null or fingers.size() != 1: return
	var now := Time.get_ticks_msec()
	if stroke == "pending" and not _moved and now - _down_ms >= LONG_MS:
		stroke = "dead"; _long_press(_down_at)
	elif stroke == "aim" and bench.tool == "wire" and bench.wire_from.x < 0 and now - _still_ms >= WIRE_HOLD_MS and bench.ray_pad(aim).x >= 0:
		# held still on a hole with the Wire tool: the wire starts here and follows the finger
		bench._left(true, aim)
		if bench.wire_from.x >= 0: stroke = "wire"; _buzz(18)
		else: _still_ms = now

## ------------------------------------------------------------------------------------------------ one finger

func _begin(pos: Vector2) -> void:
	_down_at = pos; _down_ms = Time.get_ticks_msec(); _moved = false; _still_at = pos; _still_ms = _down_ms; aim = pos
	get_viewport().gui_release_focus()   # H22: a touch on the bench gives a text field's focus back
	if bench.case_closed() and not bench.handed: stroke = "pending"; return
	var hit := bench.ray_hit(pos)
	var on_pad := bench.ray_pad(pos).x >= 0
	if bench.tool == "select":
		if hit == "slidewire" and bench.has_jockey(): stroke = "jockey"; bench._left(true, pos)
		elif not on_pad and not bench._tray_slot_hit(hit).is_empty(): stroke = "tray_pending"
		else: stroke = "pending"
	elif not on_pad and hit != "" and bench.ray_pad(aim_of(pos)).x < 0: stroke = "pending"   # a bench key or a box compartment with a tool in hand: a plain tap
	else:
		stroke = "aim"; aim = aim_of(pos); bench._hover(aim)

func _move(pos: Vector2, rel: Vector2) -> void:
	if not _moved and pos.distance_to(_down_at) > _slop(): _moved = true
	if pos.distance_to(_still_at) > _slop() * 0.6: _still_at = pos; _still_ms = Time.get_ticks_msec()
	match stroke:
		"jockey": bench._jockey_to(pos)
		"tray_pending":
			if _moved:   # a drag out of a compartment carries the part: it goes in where the finger lifts
				bench._left(true, _down_at)
				stroke = "tray" if bench.tool == "place" else "dead"
				aim = aim_of(pos); bench._hover(aim)
		"pending":
			if _moved: stroke = "pan"; _pan(rel)
		"pan": _pan(rel)
		"aim", "wire", "tray": aim = aim_of(pos); bench._hover(aim)

func _end(pos: Vector2) -> void:
	match stroke:
		"jockey": bench._left(false, pos)
		"tray_pending": _tap(pos)
		"tray":
			aim = aim_of(pos); bench._left(false, aim)   # on a hole: placed; anywhere else it stays in hand
			if bench.tool == "place" and bench.ghost: bench.ghost.visible = false
		"pending": _tap(pos)
		"aim":
			aim = aim_of(pos)
			if bench.ray_pad(aim).x >= 0:   # off the board nothing is pressed: the aim point is not where the finger is
				bench._left(true, aim); bench._left(false, aim)
			elif bench.tool == "place" and bench.ghost: bench.ghost.visible = false
		"wire":
			aim = aim_of(pos); bench._left(false, aim)

## A tap is a click where the finger is. On the board with nothing in hand it also lights what is there (a mouse lights by resting).
func _tap(pos: Vector2) -> void:
	taps += 1
	var now := Time.get_ticks_msec()
	if bench.case_closed() and not bench.handed:
		bench._left(true, pos); bench._left(false, pos); return
	var hit := bench.ray_hit(pos)
	var it: Dictionary = bench._pick_item(pos) if bench.tool == "select" else {}
	var double := now - _last_tap_ms <= DOUBLE_MS and pos.distance_to(_last_tap_at) <= _slop() * 3.0
	_last_tap_ms = now; _last_tap_at = pos
	if double and hit == "" and it.is_empty() and bench.tool == "select":
		_last_tap_ms = -10000; bench.set_view(bench.view); return   # double tap on the empty bench: the view as its key set it
	var was_select := bench.tool == "select"
	knob = hit if hit == "psu_volt" else ""
	bench._left(true, pos); bench._left(false, pos)
	if knob != "": bench.hover_tip = "VOLTAGE %.2f V" % bench.backend.supply_volts()
	if was_select and bench.tool == "select" and (hit == "" or bench.ray_pad(pos).x >= 0 or not it.is_empty()):
		bench._esc_block = ""; bench._set_pick_hl(it)
	bench.changed.emit()

## A long press is the right-click: with nothing in hand it removes what is lit. A finger cannot rest on a part to light it first
## (the rule that keeps a right-click from taking the wrong thing), so the first long press on a part lights it and names it; a
## second one, on the lit part, removes it. The rail's Remove key does the same.
func _long_press(pos: Vector2) -> void:
	long_presses += 1
	if bench.case_closed(): return
	if bench.tool != "select": bench.esc(); _buzz(12); return
	var it: Dictionary = bench._pick_item(pos)
	if it.is_empty(): return
	_buzz(25)
	if str(it.get("id", "")) == str(bench.lit().get("id", "")): bench._right_click(pos, it)
	else: bench._esc_block = ""; bench._set_pick_hl(it)

func _buzz(ms: int) -> void:
	if BenchMobile.is_mobile() and OS.has_feature("mobile"): Input.vibrate_handheld(ms)

## ------------------------------------------------------------------------------------------------ the view

## Metres on the bench under one canvas pixel at the camera's aim point (the scene follows the finger).
func _metres_per_px() -> float:
	var vh := maxf(get_viewport().get_visible_rect().size.y, 1.0)
	return 2.0 * tan(deg_to_rad(bench.cam.fov * 0.5)) * bench.g_dist / vh

func _pan(rel: Vector2) -> void:
	var right := bench.cam.global_transform.basis.x
	var fwd := Vector3(bench.cam.global_transform.basis.z.x, 0, bench.cam.global_transform.basis.z.z).normalized()
	var k := _metres_per_px()
	var steep := maxf(sin(-bench.g_pitch), 0.35)   # the bench is seen at an angle: a pixel up the screen is further along it
	bench.g_tgt += -right * rel.x * k + fwd * (-rel.y) * k / steep
	bench.g_tgt = bench.g_tgt.clamp(Vector3(-0.8, 0.0, -0.4), Vector3(0.8, 0.4, 0.5))

func _two() -> Array:
	var ks := fingers.keys(); ks.sort()
	return [fingers[ks[0]], fingers[ks[1]]]

func _begin_multi() -> void:
	stroke = "multi"; _m_mode = ""
	var p := _two()
	_m_c = (p[0] + p[1]) * 0.5; _m_d = maxf((p[1] - p[0]).length(), 1.0); _m_a = (p[1] - p[0]).angle()
	_m_c0 = _m_c; _m_d0 = _m_d; _m_a0 = _m_a
	if bench.tool == "place" and bench.ghost: bench.ghost.visible = false

func _multi() -> void:
	if fingers.size() < 2: return
	var p := _two()
	var c: Vector2 = (p[0] + p[1]) * 0.5
	var d := maxf((p[1] - p[0]).length(), 1.0)
	var a: float = (p[1] - p[0]).angle()
	if _m_mode == "":
		var moved := c - _m_c0
		var pinch := absf(d / _m_d0 - 1.0)
		var twist := absf(angle_difference(_m_a0, a))
		# fingers never start together, and one alone moving looks like a little of everything: wait for twice the slop (or a clear
		# pinch or twist) before the gesture is named
		if moved.length() < _slop() * 2.0 and pinch < 0.08 and twist < deg_to_rad(6.0): return
		var side_by_side := absf(p[1].x - p[0].x) > absf(p[1].y - p[0].y) * 1.5
		_m_mode = "tilt" if side_by_side and absf(moved.y) > absf(moved.x) * 2.0 and pinch < 0.08 and twist < deg_to_rad(5.0) else "free"
		_m_c = c; _m_d = d; _m_a = a   # the gesture starts from here: no jump by the slop
		return
	if _m_mode == "tilt":
		bench.g_pitch = clampf(bench.g_pitch - (c.y - _m_c.y) * 0.004 / maxf(BenchMobile.dp(), 0.25), deg_to_rad(-88), deg_to_rad(-5))
	else:
		_pan(c - _m_c)
		bench.g_dist = clampf(bench.g_dist * _m_d / d, 0.12, 1.6)
		bench.g_yaw += angle_difference(_m_a, a)   # the bench turns with the fingers
	_m_c = c; _m_d = d; _m_a = a
