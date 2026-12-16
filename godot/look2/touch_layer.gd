class_name BenchTouch
extends Node
## Fingers on the bench (phones, tablets, touch laptops). Rewritten after the first play on a phone (owner: "no easy way to connect
## two things with wire or select and delete a wire ... two finger is weird and rotation and translation are not canonical"):
## the board is worked on from above, the view moves the way a map does, and a wire needs no tool first. docs/look2/TOUCH.md.
##
##   The view (any tool)
##     one finger from an empty place   slides the view; the bench stays under the finger
##     two fingers                      ONE thing until a finger lifts: zoom about the point between them and slide with them, or
##                                      (only with Turn on, the View key's plate) turn about that point. No tilt: View has the poses
##     double tap on an empty place     the view as its key set it (from above, after the case is opened)
##   Wires (Select, or the Wire key for several wires and for ends on empty holes)
##     tap a leg, connector or wire end   a wire begins there: every pad an end can go to lights, the touch bar shows Cancel
##     tap another                        the wire is drawn. A tap anywhere else, or Cancel, drops it
##     tap the first one again            drops it and lights the part or wire that leg belongs to
##     or drag from the first to the second and lift; a drag that ends on no leg drops the wire
##     a finger means the nearest leg within PIN_DP (a 48 dp target); the tip above the finger names it
##   Select
##     tap a wire or a part body        lights it; Delete and Undo hang beside it. A tap on the empty board puts the light out
##     long press                       lights it; on the lit one: removes it
##   A part in hand                     touch and drag aims AIM_DP above the finger, lift puts it down
##   Meter leads, scope probes          tap a leg, or drag to it and lift: the nearest leg, as a wire end
##
## A drag that starts on a leg is a wire (or aims a lead); a drag that starts anywhere else moves the view: the two never mix.
## Every gesture ends in an action the bench already has for the mouse, so the bench's rules stay in one place. The keys of the
## interface are ordinary Controls and take a finger through Godot's mouse emulation; the bench drops that mouse copy
## (Workbench._unhandled_input). A press reaches this node only when no Control took it (_unhandled_input); the drags and the lift
## of a finger it holds are taken before the interface (_input), so a slide does not die where the finger crosses a key.
## Sizes are in dp (BenchMobile.dp()).

const SLOP_DP := 9.0          ## a finger that moved less than this has not moved
const AIM_DP := 44.0          ## a part in hand: the ghost sits this far above the finger
const PIN_DP := 24.0          ## a finger means the nearest leg within this (a 48 dp target)
const PICK_DP := 20.0         ## a wire or a part is this wide under a finger, at least
const PIN_TOOLS := ["wire", "red", "black", "probe", "probe2"]

## Two fingers turn the view only with this off (the View key's plate has the switch). Off by default: on a board seen from above
## a turn is rarely meant, and a pinch that also turns is the "weird" of the first phone play.
static var turn_locked := true

var long_ms := 450            ## a finger this long in one place is a long press
var double_ms := 320          ## two taps this close are a double tap (a flow drawn by a software renderer needs longer)
var bench: Workbench
var fingers := {}             ## touch index -> canvas position
var stroke := ""              ## "" | pending | pan | pin | wire | aim | tray_pending | tray | jockey | multi | dead
var aim := Vector2.ZERO       ## where the finger's stroke points (above the finger while a part is in hand)
var knob := ""                ## the bench knob the last tap chose ("psu_volt"): the touch bar shows its - and + keys
var taps := 0                 ## counters a flow reads
var long_presses := 0
var _down_at := Vector2.ZERO
var _down_ms := 0
var _moved := false
var _pin := Vector2i(-1, -1)  ## the leg the finger went down on (stroke "pin")
var _anchor := Vector3.INF    ## the point of the bench under the finger (or between two) that the view keeps there
var _last_tap_ms := -10000
var _last_tap_at := Vector2.ZERO
var _was_top := false
var _m_mode := ""             ## two fingers: "" (undecided) | zoom | turn
var _m_p0: Array = []
var _m_c0 := Vector2.ZERO
var _m_d0 := 1.0
var _m_a0 := 0.0
var _m_d := 1.0
var _m_a := 0.0

func _slop() -> float: return SLOP_DP * BenchMobile.dp()
func _reach() -> float: return PIN_DP * BenchMobile.dp()

## True while a finger is aiming a part, a wire end or a lead (the tip and the ghost follow `aim`, not the mouse).
func aiming() -> bool: return stroke in ["aim", "wire", "tray", "pin"]

## The point a stroke acts on: above the finger while a part is in hand, so the finger does not hide the ghost.
func aim_of(pos: Vector2) -> Vector2: return pos - Vector2(0.0, AIM_DP * BenchMobile.dp())

## Ends the stroke without a click (the pause plate, a second finger, a job that closed). A wire begun stays begun.
func cancel() -> void:
	if stroke == "jockey": bench._left(false, _down_at)
	if stroke == "tray": bench._tray_press = false
	if stroke in ["wire", "pin"]:
		bench._clear_wire_preview()
		if bench.board: bench.board.set_hover(0, 0, false)
	stroke = "dead" if not fingers.is_empty() else ""

## Forgets every finger (the app left the foreground or came back: a finger that was down may never be reported as lifted, and
## the bench would wait for it for ever, taking each new touch for a second finger).
func reset() -> void:
	if bench != null and stroke != "": cancel()
	fingers.clear(); stroke = ""; _m_mode = ""; _moved = false

## Tells the engine too that no finger is down: it makes a mouse of the first finger only, and while it believes an old one is
## still down a tap on a key is not a click. The lifts are sent off the screen, so nothing is pressed by them.
func release_all() -> void:
	for i in 10:
		var e := InputEventScreenTouch.new(); e.index = i; e.pressed = false; e.canceled = true; e.position = Vector2(-10000, -10000)
		Input.parse_input_event(e)

## The drags and the lift of a finger the bench holds, before the interface sees them; a further finger joins wherever it lands.
func _input(e: InputEvent) -> void:
	if bench == null or fingers.is_empty(): return
	if e is InputEventScreenDrag and fingers.has((e as InputEventScreenDrag).index): _finger(e)
	elif e is InputEventScreenTouch and (fingers.has((e as InputEventScreenTouch).index) or (e as InputEventScreenTouch).pressed): _finger(e)

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag) or bench == null: return
	if e is InputEventScreenTouch and not (e as InputEventScreenTouch).pressed and not fingers.has((e as InputEventScreenTouch).index): return   # the lift of a finger the bench never held (release_all)
	_finger(e)

func _finger(e: InputEvent) -> void:
	if not BenchMobile.touched:
		BenchMobile.touched = true; bench.changed.emit()   # the first finger: the interface rebuilds with its touch keys
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			if st.canceled: return
			fingers[st.index] = st.position
			if bench.mode == "title" or bench.pause_menu: stroke = "dead"
			elif fingers.size() == 1: _was_top = bench.in_top_view(); _begin(st.position)
			elif fingers.size() == 2: cancel(); _begin_multi()
		else:
			var was := fingers.size()
			fingers.erase(st.index)
			if was == 1 and fingers.is_empty():
				if not st.canceled and bench.mode != "title" and not bench.pause_menu: _end(st.position)
				elif st.canceled: cancel()
				stroke = ""
			elif fingers.is_empty(): stroke = ""
			else: stroke = "dead"   # one finger of two lifted: the other does nothing until it lifts too
			if fingers.is_empty() and bench.mode != "title" and _was_top != bench.in_top_view(): bench.changed.emit()   # the Top view key comes or goes
	else:
		var sd := e as InputEventScreenDrag
		if not fingers.has(sd.index): return
		fingers[sd.index] = sd.position
		if stroke == "multi": _multi()
		elif fingers.size() == 1: _move(sd.position, sd.relative)
	get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	if bench == null or fingers.size() != 1: return
	if stroke in ["pending", "pin"] and not _moved and Time.get_ticks_msec() - _down_ms >= long_ms:
		if stroke == "pin" and bench.board: bench.board.set_hover(0, 0, false)
		stroke = "dead"; _long_press(_down_at)

## ------------------------------------------------------------------------------------------------ one finger

func _begin(pos: Vector2) -> void:
	_down_at = pos; _down_ms = Time.get_ticks_msec(); _moved = false; aim = pos; _pin = Vector2i(-1, -1); _anchor = Vector3.INF
	bench.finger_reach = _reach()
	get_viewport().gui_release_focus()   # H22: a touch on the bench gives a text field's focus back
	stroke = "pending"
	if bench.case_closed() and not bench.handed: return
	var hit := bench.ray_hit(pos)
	if bench.tool == "place":
		# a bench key or a box compartment with a part in hand is a plain tap; anywhere else the finger aims the ghost
		if not (bench.ray_pad(pos).x < 0 and hit != "" and bench.ray_pad(aim_of(pos)).x < 0):
			stroke = "aim"; aim = aim_of(pos); bench._hover(aim)
	elif bench.tool == "select":
		if hit == "slidewire" and bench.has_jockey(): stroke = "jockey"; bench._left(true, pos); return
		_pin = _select_pin(pos, hit)
		if _pin.x >= 0:
			stroke = "pin"; bench.board.set_hover(_pin.x, _pin.y, true)
		elif bench.ray_pad(pos).x < 0 and not bench._tray_slot_hit(hit).is_empty(): stroke = "tray_pending"
	elif bench.tool in PIN_TOOLS:
		_pin = bench.touch_target(pos, _reach()) if not (hit != "" and _board_pad(pos).x < 0) else Vector2i(-1, -1)
		if _pin.x >= 0: stroke = "pin"; bench._hover(pos)

## The hole of the board straight under a point, whatever the tool (no snap).
func _board_pad(pos: Vector2) -> Vector2i:
	if bench.board == null: return Vector2i(-1, -1)
	var hit = bench.board.plane_world().intersects_ray(bench.cam.project_ray_origin(pos), bench.cam.project_ray_normal(pos))
	return bench.board.pad_at_world(hit) if hit != null else Vector2i(-1, -1)

## With nothing in hand, the leg a finger means to wire from, or (-1, -1) when it means the part or wire under it (or nothing).
## On the leg itself (half a hole round it) it is the leg; further out a part body or a wire under the finger wins; with neither,
## the nearest leg in reach.
func _select_pin(pos: Vector2, hit: String) -> Vector2i:
	if bench.board == null or (hit != "" and _board_pad(pos).x < 0): return Vector2i(-1, -1)   # a bench key, a box compartment
	var pin := bench.touch_target(pos, _reach())
	if pin.x < 0: return pin
	if pos.distance_to(bench.cam.unproject_position(bench.board.pad_world(pin.x, pin.y))) <= 0.5 * bench.pad_pitch_px(): return pin
	return Vector2i(-1, -1) if not bench._pick_item(pos).is_empty() else pin

func _move(pos: Vector2, rel: Vector2) -> void:
	if not _moved and pos.distance_to(_down_at) > _slop():
		_moved = true
		match stroke:
			"tray_pending":   # a drag out of a compartment carries the part: it goes in where the finger lifts
				bench._left(true, _down_at)
				stroke = "tray" if bench.tool == "place" else "dead"
			"pin":
				if bench.tool in ["select", "wire"]:   # a drag from a leg is a wire; one already begun by a tap is carried on
					if bench.wire_from.x < 0: bench.wire_begin(_pin, bench.tool == "select"); _buzz(12)
					stroke = "wire" if bench.wire_from.x >= 0 else "dead"
				else: stroke = "aim"
			"pending": stroke = "pan"; _anchor = _ground(_down_at)
	match stroke:
		"jockey": bench._jockey_to(pos)
		"pan": _slide(pos, rel)
		"tray": aim = aim_of(pos); bench._hover(aim)
		"aim": aim = aim_of(pos) if bench.tool == "place" else pos; bench._hover(aim)
		"wire":
			aim = pos; bench._hover(pos)
			if bench.hover_pad.x < 0 or bench.hover_pad == bench.wire_from:   # between legs the wire follows the finger itself
				if bench.hover_tip != "": bench.hover_tip = ""; bench._pad_tip_shown = false; bench.changed.emit()   # (the last leg's name is no longer true)
				var g := _ground(pos)
				if g != Vector3.INF: bench.preview_wire_free(g)

func _end(pos: Vector2) -> void:
	match stroke:
		"jockey": bench._left(false, pos)
		"tray_pending", "pending": _tap(pos)
		"tray":
			aim = aim_of(pos); bench._left(false, aim)   # on a hole: placed; anywhere else it stays in hand
			if bench.tool == "place" and bench.ghost: bench.ghost.visible = false
		"pin": _tap_pin()
		"aim":
			aim = aim_of(pos) if bench.tool == "place" else pos
			if bench.ray_pad(aim).x >= 0:   # off the board nothing is pressed
				bench._left(true, aim); bench._left(false, aim)
			elif bench.tool == "place" and bench.ghost: bench.ghost.visible = false
			if bench.board and bench.tool != "place": bench.board.set_hover(0, 0, false)
		"wire":
			var pad := bench.ray_pad(pos)
			if pad.x < 0: bench.wire_cancel("Wire dropped: it ended on no leg.")
			elif pad == bench.wire_from: bench._clear_wire_preview(); bench.board.set_hover(0, 0, false)   # back where it began: still begun
			elif bench.wire_end(pad): _buzz(18)

## A tap on a leg: a wire begins or ends there; a lead or a probe goes on it.
func _tap_pin() -> void:
	taps += 1; knob = ""
	bench.board.set_hover(0, 0, false)
	if bench.tool == "select": bench.wire_begin(_pin, true); _buzz(12)
	elif bench.tool == "wire":
		if bench.wire_from.x < 0: bench.wire_begin(_pin, false); _buzz(12)
		elif _pin == bench.wire_from:
			# the first end again: the wire is put back. Begun from Select, the tap also lights the part that leg belongs to: a small
			# part is all legs under a finger, and this is how a tap reaches it
			var quick := bench.wire_quick
			bench.wire_cancel("")
			if quick and bench.tool == "select":
				var it: Dictionary = bench._pick_item(_down_at, PICK_DP * BenchMobile.dp())
				if not it.is_empty(): bench._esc_block = ""; bench._set_pick_hl(it)
		elif bench.wire_end(_pin): _buzz(18)
	else:
		bench._left(true, _down_at); bench._left(false, _down_at)

## A tap is a click where the finger is. On the board with nothing in hand it also lights what is there (a mouse lights by resting).
func _tap(pos: Vector2) -> void:
	taps += 1
	var now := Time.get_ticks_msec()
	if bench.case_closed() and not bench.handed:
		bench._left(true, pos); bench._left(false, pos); return
	var hit := bench.ray_hit(pos)
	if bench.tool == "wire":   # no leg in reach (that is _tap_pin): a bench key, an empty hole (the Wire key's wires only), or nothing
		var pad := bench.ray_pad(pos)
		if pad.x < 0 and hit != "": bench._left(true, pos); bench._left(false, pos)
		elif pad.x >= 0 and bench.wire_from.x < 0: bench.wire_begin(pad, false)
		elif pad.x >= 0: bench.wire_end(pad)
		elif bench.wire_from.x >= 0: bench.wire_cancel()
		elif _double(now, pos): bench.set_view(bench.view)
		return
	var it: Dictionary = bench._pick_item(pos, PICK_DP * BenchMobile.dp()) if bench.tool == "select" else {}
	if hit == "" and it.is_empty() and bench.tool == "select" and _double(now, pos):
		bench.set_view(bench.view); return   # double tap on the empty bench: the view as its key set it
	var was_select := bench.tool == "select"
	var from_box := was_select and not bench._tray_slot_hit(hit).is_empty()
	knob = hit if hit == "psu_volt" else ""
	bench._left(true, pos); bench._left(false, pos)
	if knob != "": bench.hover_tip = "VOLTAGE %.2f V" % bench.backend.supply_volts()
	if was_select and bench.tool == "select" and (hit == "" or _board_pad(pos).x >= 0 or not it.is_empty()):
		bench._esc_block = ""; bench._set_pick_hl(it)
	if from_box and bench.tool == "place" and bench.view in [1, 2]: bench.set_view(5)   # a part taken from the box: to the board, from above
	bench.changed.emit()

func _double(now: int, pos: Vector2) -> bool:
	var d := now - _last_tap_ms <= double_ms and pos.distance_to(_last_tap_at) <= _slop() * 3.0
	_last_tap_ms = -10000 if d else now; _last_tap_at = pos
	return d

## A long press is the right-click: with nothing in hand it removes what is lit. A finger cannot rest on a part to light it first
## (the rule that keeps a right-click from taking the wrong thing), so the first long press on a part lights and names it; a
## second one, on the lit part, removes it. The Delete key beside the lit part does the same.
func _long_press(pos: Vector2) -> void:
	long_presses += 1
	if bench.case_closed(): return
	if bench.tool != "select": bench.esc(); _buzz(12); return
	var it: Dictionary = bench._pick_item(pos, PICK_DP * BenchMobile.dp())
	if it.is_empty(): return
	_buzz(25)
	if str(it.get("id", "")) == str(bench.lit().get("id", "")): bench._right_click(pos, it)
	else: bench._esc_block = ""; bench._set_pick_hl(it)

func _buzz(ms: int) -> void:
	if BenchMobile.is_mobile() and OS.has_feature("mobile"): Input.vibrate_handheld(ms)

## ------------------------------------------------------------------------------------------------ the view
## A finger moves the view directly: the point of the bench that was under it stays under it (one finger), or under the middle of
## two. The camera's goal and its eased pose are set together, so nothing lags behind the hand. The points are found from the
## goal pose, not from the drawn camera, which is a frame behind while several events arrive in one frame.

func _pose() -> Transform3D:
	var off := Vector3(0, 0, bench.g_dist).rotated(Vector3.RIGHT, bench.g_pitch).rotated(Vector3.UP, bench.g_yaw)
	return Transform3D(Basis.IDENTITY, bench.g_tgt + off).looking_at(bench.g_tgt, Vector3.UP)

## The point of the board's plane (the bench top, with no board) under a canvas position; Vector3.INF where the view misses it.
func _ground(pos: Vector2) -> Vector3:
	var vs := get_viewport().get_visible_rect().size
	var t := tan(deg_to_rad(bench.cam.fov * 0.5))
	var xf := _pose()
	var dir := (xf.basis * Vector3((pos.x / vs.x * 2.0 - 1.0) * t * vs.aspect(), (1.0 - pos.y / vs.y * 2.0) * t, -1.0)).normalized()
	if dir.y > -0.08: return Vector3.INF   # at or over the horizon
	var y := bench.board_centre().y if bench.board != null else 0.0
	return xf.origin + dir * ((y - xf.origin.y) / dir.y)

## Moves the view so that `anchor` is under `pos` again, and sets the eased pose to the goal.
func _hold(anchor: Vector3, pos: Vector2) -> void:
	var g := _ground(pos)
	if anchor != Vector3.INF and g != Vector3.INF:
		var d := anchor - g
		if d.length() < 0.5: bench.g_tgt += Vector3(d.x, 0.0, d.z)
	bench.g_tgt = bench.g_tgt.clamp(Vector3(-0.8, 0.0, -0.4), Vector3(0.8, 0.4, 0.5))
	bench.tgt = bench.g_tgt; bench.yaw = bench.g_yaw; bench.pitch = bench.g_pitch; bench.dist = bench.g_dist

func _slide(pos: Vector2, rel: Vector2) -> void:
	if _anchor == Vector3.INF:
		# the finger went down on the wall or the sky of a slanted view: no point of the bench to hold; the view moves at the
		# scale of its aim point instead
		var k := 2.0 * tan(deg_to_rad(bench.cam.fov * 0.5)) * bench.g_dist / maxf(get_viewport().get_visible_rect().size.y, 1.0)
		var xf := _pose()
		var fwd := Vector3(xf.basis.z.x, 0, xf.basis.z.z).normalized()
		bench.g_tgt += -xf.basis.x * rel.x * k + fwd * (-rel.y) * k / maxf(sin(-bench.g_pitch), 0.35)
	_hold(_anchor, pos)

func _two() -> Array:
	var ks := fingers.keys(); ks.sort()
	return [fingers[ks[0]], fingers[ks[1]]]

func _begin_multi() -> void:
	stroke = "multi"; _m_mode = ""
	var p := _two()
	_m_p0 = p
	_m_c0 = (p[0] + p[1]) * 0.5; _m_d0 = maxf((p[1] - p[0]).length(), 1.0); _m_a0 = (p[1] - p[0]).angle()
	if bench.tool == "place" and bench.ghost: bench.ghost.visible = false

func _multi() -> void:
	if fingers.size() < 2: return
	var p := _two()
	var c: Vector2 = (p[0] + p[1]) * 0.5
	var d := maxf((p[1] - p[0]).length(), 1.0)
	var a: float = (p[1] - p[0]).angle()
	if _m_mode == "":
		# fingers are reported one at a time, and one alone moving looks like a little of everything: the gesture is named once both
		# have reported and the pair has clearly done something (a slop and a half), from what it did most: come apart or together and travel (zoom, which
		# also slides), or go round each other (turn, only when turning is on). It keeps that name until a finger lifts.
		var travel := (c - _m_c0).length()
		var radial := absf(d - _m_d0) * 0.5
		var turn := absf(angle_difference(_m_a0, a))
		var arc := turn * _m_d0 * 0.5
		if maxf(travel, maxf(radial, arc)) < _slop() * 1.5: return
		var m0: float = (p[0] as Vector2).distance_to(_m_p0[0]); var m1: float = (p[1] as Vector2).distance_to(_m_p0[1])
		if minf(m0, m1) < 0.5 and maxf(m0, m1) < _slop() * 6.0: return   # one finger has not reported yet (or it is the still one of the pair: then the other must go far)
		_m_mode = "turn" if not turn_locked and arc > radial * 1.5 and arc >= travel * 0.8 else "zoom"
		# the point that was between the fingers when they came down is held, and the zoom (and the turn) count from where they
		# came down: the little that was waited for is caught up at once, not lost for the whole gesture, so the bench stays under
		# both fingers.
		_m_d = _m_d0; _m_a = _m_a0; _anchor = _ground(_m_c0)
	bench.g_dist = clampf(bench.g_dist * _m_d / d, Workbench.TOUCH_DIST_MIN, Workbench.TOUCH_DIST_MAX)
	if _m_mode == "turn": bench.g_yaw += angle_difference(_m_a, a)   # the bench turns with the fingers
	_m_d = d; _m_a = a
	_hold(_anchor, c)
