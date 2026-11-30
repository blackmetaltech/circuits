extends SceneTree
## 0.5: a repair swaps a value in place. 3-1 (a 22 uF timing capacitor) and 3-3 (a 560 ohm series resistor) arrive faulty;
## the wheel over the placed part, through the bench's own input path, steps its value until the bench test passes. Wires stay.
var checks := 0
var fails := 0
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_PRIMERS_SEEN", "all"); OS.set_environment("CB_MUTE", "1")
	_run()

func _wheel_at(uid: String, up: bool, rest := true, shift := true) -> void:
	var n: Node3D = wb.parts3d.get(uid, null)
	var mp: Vector2 = wb.cam.unproject_position(n.global_position + Vector3(0, 0.004, 0))
	var mv := InputEventMouseMotion.new(); mv.position = wb.get_viewport().get_final_transform() * mp; Input.parse_input_event(mv); await process_frame
	if rest: await create_timer(0.4).timeout   # 0.6: the value steps once the pointer has rested on the part
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN; e.pressed = down; e.shift_pressed = shift
		e.position = wb.get_viewport().get_final_transform() * mp; Input.parse_input_event(e); await process_frame

func _says(txt: String) -> bool:
	for lb in wb.find_children("*", "Label", true, false): if (lb as Label).text.replace("\u00a0", " ").contains(txt): return true
	return false

func _part(pid: String) -> Dictionary:
	for p in wb.backend.parts: if str(p.partId) == pid and not bool(p.get("fixed", false)): return p
	return {}

func _repair(t: String, pid: String, target: float) -> void:
	wb.backend.unlock_through(t); wb.start_job(t); await _frames(5)
	wb.open_case(); wb.set_view(5, true); await _frames(30)
	var p := _part(pid)
	ok(not p.is_empty(), "%s arrives with its %s on the board" % [t, pid])
	if p.is_empty(): return
	var uid := str(p.uid); var v0 := float(p.value); var wires0: int = wb.backend.wires.size()
	var w0: int = wb.backend.wallet_minor
	if t == "3-1":
		# 0.5 stakes: the customer waits; a TEST of the board as it came in fails and takes a step off the tip, and the ticket says so
		# (0.6, D-money-06: 40 % of the $7.00 fee is $2.75; a step is a quarter of it, $0.70)
		ok(_says("is waiting: a $2.75 tip"), "3-1: the ticket says the customer is waiting, with a $2.75 tip")
		if not wb.backend.powered: wb.toggle_power()
		await _frames(30); wb.run_test(); await _frames(30)
		ok(not wb.backend.passed and int(wb.backend.bench_q.get("tipLeft", -1)) == 205, "3-1: the failed test leaves a $2.05 tip (%d)" % int(wb.backend.bench_q.get("tipLeft", -1)))
		wb.changed.emit(); await _frames(3)
		ok(_says("is waiting: a $2.05 tip"), "3-1: the ticket shows the smaller tip")
	var up := target > v0
	if t == "3-1":
		# 0.6 (Tess): a wheel that only sweeps over a part on its way (no rest) zooms; the value stays
		wb.set_tool("select"); await _frames(2)
		await _wheel_at(uid, up, false); await _frames(2)
		ok(float(_part(pid).value) == v0, "3-1: a wheel without a rest on the part leaves its value (%s)" % str(_part(pid).value))
		# 0.7 (Tomás): a plain wheel, even after a rest on the part, zooms: 220 Ω had turned into 1 kΩ unseen
		var d0: float = wb.g_dist
		await _wheel_at(uid, up, true, false); await _frames(2)
		ok(float(_part(pid).value) == v0 and wb.g_dist != d0, "3-1: a plain wheel resting on the part zooms and leaves its value (%s, dist %.3f -> %.3f)" % [str(_part(pid).value), d0, wb.g_dist])
		await create_timer(0.5).timeout
	for i in 40:
		if absf(float(_part(pid).value) - target) <= target * 0.001: break
		await _wheel_at(uid, up); await _frames(2)
	var v1 := float(_part(pid).value)
	ok(absf(v1 - target) <= target * 0.001, "%s: the wheel steps the %s from %s to %s in place" % [t, pid, str(v0), str(v1)])
	ok(str(_part(pid).uid) == uid and wb.backend.wires.size() == wires0, "%s: same part, same %d wires" % [t, wires0])
	# 0.6: the tip names the new value, not the one before the step
	var want := BenchUI.si(v1, "F" if pid == "cap-el" else "Ω").replace(" ", "")
	ok(wb.hover_tip.replace(" ", "").replace("\u00a0", "").contains(want), "%s: the hover tip names the new value %s (%s)" % [t, want, wb.hover_tip])
	if not wb.backend.powered: wb.toggle_power()
	await _frames(60)
	wb.run_test(); await _frames(40)
	ok(wb.backend.passed, "%s passes after the swap (%s)" % [t, wb.note.left(140)])
	var fee: int = int(wb.backend.ticket.get("price", 0))
	var tip := 205 if t == "3-1" else 350   # 0.6: 3-3's $9.00 fee tips $3.50
	ok(wb.backend.wallet_minor - w0 >= fee + tip, "%s pays the fee and a %d-cent tip (wallet +%d)" % [t, tip, wb.backend.wallet_minor - w0])

## hand play 11-30 (1-1): "the 4th notch past 1 k did nothing" - at the end of the list the note must say so
func _value_ends() -> void:
	var p := _part("res-cf")
	if p.is_empty(): ok(false, "3-3's resistor is on the board for the end-of-list check"); return
	var uid := str(p.uid)
	wb.set_tool("select"); await _frames(2)
	for i in 30: await _wheel_at(uid, true); await _frames(1)
	var top := float(_part("res-cf").value)
	wb.note = ""
	await _wheel_at(uid, true); await _frames(2)
	ok(float(_part("res-cf").value) == top and wb.note.contains("largest"), "a Shift+wheel notch past the largest value leaves it and says so (%s, '%s')" % [str(top), wb.note])
	for i in 30: await _wheel_at(uid, false); await _frames(1)
	var low := float(_part("res-cf").value)
	wb.note = ""
	await _wheel_at(uid, false); await _frames(2)
	ok(float(_part("res-cf").value) == low and wb.note.contains("smallest") and low < top, "a notch past the smallest value leaves it and says so (%s, '%s')" % [str(low), wb.note])

## hand play 11-30 (1-1): the tip said the wheel changes the value, but with a part in hand the wheel zooms. Plain wheel zooms
## (the camera rule); Shift+wheel steps the value of the part in hand; the note on pick-up says so; the ends say so.
func _in_hand() -> void:
	wb.next_job(); await _frames(5)
	wb.start_job("1-1"); await _frames(5)
	wb.open_case(); wb.set_view(5, true); await _frames(30)
	var fam := {}
	for f in wb.tray_families(): if str(f.items[0].partId).begins_with("res") and f.items.size() > 3: fam = f
	ok(not fam.is_empty(), "1-1's box has a resistor family with several values")
	if fam.is_empty(): return
	var items: Array = fam.items.duplicate()
	items.sort_custom(func(a, b): return float(a.value) < float(b.value))
	wb.pick_part(items[0]); await _frames(3)
	ok(wb.tool == "place" and wb.note.contains("Shift+wheel"), "a part in hand: the note says Shift+wheel changes its value ('%s')" % wb.note)
	var at := Vector2(wb.get_viewport().get_visible_rect().size.x * 0.5, wb.get_viewport().get_visible_rect().size.y * 0.3)
	var d0: float = wb.g_dist
	await _wheel_free(at, true, false); await _frames(2)
	ok(wb.g_dist != d0 and str(wb.place_item.label) == str(items[0].label), "a plain wheel with a part in hand zooms and keeps its value (%s)" % str(wb.place_item.label))
	await _wheel_free(at, true, true); await _frames(2)
	ok(str(wb.place_item.label) == str(items[1].label) and wb.tool == "place", "Shift+wheel up with a part in hand steps it to the next value (%s -> %s)" % [str(items[0].label), str(wb.place_item.label)])
	await _wheel_free(at, false, true); await _frames(2)
	ok(str(wb.place_item.label) == str(items[0].label), "Shift+wheel down steps it back")
	wb.note = ""
	await _wheel_free(at, false, true); await _frames(2)
	ok(str(wb.place_item.label) == str(items[0].label) and wb.note.contains("smallest"), "past the smallest value the part in hand stays and the note says so ('%s')" % wb.note)
	for i in items.size() + 2: await _wheel_free(at, true, true); await _frames(1)
	wb.note = ""
	await _wheel_free(at, true, true); await _frames(2)
	ok(str(wb.place_item.label) == str(items[items.size() - 1].label) and wb.note.contains("largest"), "past the largest value the part in hand stays and the note says so (%s, '%s')" % [str(wb.place_item.label), wb.note])
	wb.set_tool("select"); await _frames(2)

func _wheel_free(mp: Vector2, up: bool, shift: bool) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN; e.pressed = down; e.shift_pressed = shift
		e.position = mp; Input.parse_input_event(e); await process_frame

## hand play 11-30 (1-1): the ticket says a 9 V battery, the engine has a 9.0 V battery and no bench supply in the circuit, but the
## supply on the right read 12.00 V and the LED's current. A job without a supply shows it off (0.00 V, 0.000 A); a job with one shows its set volts.
func _supply_display() -> void:
	wb.next_job(); await _frames(5)
	wb.start_job("1-1"); await _frames(5)
	wb.open_case(); wb.set_view(5, true); await _frames(30)
	ok(not (wb.backend.bench_q.get("instruments", {}).get("supply", null) is Dictionary), "1-1 has no bench supply in its circuit (the engine's battery is the source)")
	if not wb.backend.powered: wb.toggle_power()
	await _frames(40)
	ok(wb.psu._vpanel.text.strip_edges() == "0.00" and wb.psu._apanel.text.strip_edges() == "0.000", "1-1: the unused bench supply reads 0.00 V and 0.000 A, not 12.00 V and the LED current ('%s' '%s')" % [wb.psu._vpanel.text, wb.psu._apanel.text])
	wb.backend.unlock_through("3-2"); wb.start_job("3-2"); await _frames(5)
	wb.open_case(); wb.set_view(5, true); await _frames(30)
	ok(wb.backend.supply_volts() == 5.0 and wb.psu._vpanel.text.strip_edges() == "5.00", "3-2: the bench supply shows its engine setting, 5.00 V ('%s')" % wb.psu._vpanel.text)

func _run() -> void:
	wb = Workbench.new(); root.add_child(wb); await _frames(20)
	wb.start_job("1-1"); await _frames(5)   # the first job starts the campaign (a new game), so unlocks set after it hold
	await _repair("3-1", "cap-el", 100e-6)
	await _repair("3-3", "res-cf", 200.0)
	await _value_ends()
	await _in_hand()
	await _supply_display()
	wb.next_job(); await _frames(5)
	ok(wb.hover_tip == "", "the next job starts with no tip from the last one (%s)" % wb.hover_tip)
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
