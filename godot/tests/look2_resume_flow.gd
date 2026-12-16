extends SceneTree
## Leaving and coming back (phones and tablets), after the first play on a phone ("cannot press button next ... the game does not
## resume"): a concept card with a demo and a formula fits a phone's screen and its Next takes a finger; the app going to the
## background with a card open pauses under a plate that can be reached, and the bench runs again when the app is back; a finger
## that was down when the app left is forgotten; the board is written while it is worked on, when the app leaves, on Back's pause
## and on leaving to the title; after the game is ended and started again the title's Continue brings back the job, the board,
## the opened case and the view; the free bench the same.
##   scripts/resume-test.sh        (no core: scripts/touch-stub stands in for the engine, and keeps a save the way the engine does)
## With the stand-in this proves the bench's side: what it asks the engine to save and to load, and when. It does not prove the
## engine's save file, or a real phone ending the app. RESUME_SHOTS=<path prefix>: a drawn run saves pictures.
var wb: Workbench
var bm: Node
var trap := ErrorTrap.new()
var fails := 0
var checks := 0
var drawn := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	OS.set_environment("CB_MUTE", "1"); OS.set_environment("BM_FORCE_MOBILE", "phone")
	for f in [Workbench.SESSION_FILE, "user://stub_save.json", PrimerSeen.FILE, "user://bench_build_%d.json" % Workbench.AUTO_BUILD]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	OS.add_logger(trap)
	create_timer(540.0).timeout.connect(func(): print("  FAIL the flow did not end in 9 minutes"); quit(1))
	_run()

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _wait(s: float) -> void:
	await create_timer(s).timeout
	await process_frame

func _win(p: Vector2) -> Vector2: return root.get_final_transform() * p

func _touch(i: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = _win(pos); e.pressed = down
	Input.parse_input_event(e); await process_frame

func _tap(pos: Vector2) -> void:
	await _touch(0, pos, true); await _touch(0, pos, false); await _frames(3)

func _drag(i: int, from: Vector2, to: Vector2, steps := 6) -> void:
	for k in steps:
		var e := InputEventScreenDrag.new(); e.index = i
		e.position = _win(from.lerp(to, float(k + 1) / steps)); e.relative = root.get_final_transform().basis_xform((to - from) / steps)
		Input.parse_input_event(e); await process_frame

func _find(n: Node, name: String) -> Node: return n.find_child(name, true, false)

func _mid(c: Control) -> Vector2: return c.get_global_rect().get_center()

func _shot(name: String) -> void:
	var pre := OS.get_environment("RESUME_SHOTS")
	if pre == "" or not drawn: return
	await _frames(10)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pre + name + ".png")

## what a finger may use of the window
func _safe() -> Rect2:
	var vs := root.get_visible_rect().size; var sm := BenchMobile.safe_margins()
	return Rect2(float(sm.left), float(sm.top), vs.x - float(sm.left) - float(sm.right), vs.y - float(sm.top) - float(sm.bottom))

func _wire_between(a: Vector2i, b: Vector2i) -> bool:
	for w in wb.backend.wires:
		var pa := Vector2i(int(w.path[0][0]), int(w.path[0][1])); var pb := Vector2i(int(w.path[-1][0]), int(w.path[-1][1]))
		if (pa == a and pb == b) or (pa == b and pb == a): return true
	return false

## A card as the engine gives them (docs/API-PRIMERS.md), made tall on purpose: long words, two things to vary, readouts and a
## formula on its last page. `id` is the picture of its first pages (one of chapter 1's).
func _card(id: String, pages: int) -> Dictionary:
	var steps: Array = []
	for i in pages:
		var s := {"pic": "ohm_law" if i == pages - 1 else id, "title": "The LED keeps its volts",
			"text": "A red LED drops about 2 V whatever the current, and is rated 30 mA. The battery's 9 V minus that 2 V must fall across something that limits the current to 10 to 20 mA. With nothing there, only the battery's own tiny resistance limits it and the die cracks. That is the smoke. Choose the resistor, and its watts, before you power on."}
		if i == pages - 1:
			s["formula"] = "R = (V - Vf) / I"
			var settings: Array = []
			for k in 11:
				for c in [1.0, 2.0, 3.0]: settings.append({"at": {"r": 100.0 + 90.0 * k, "cells": c}, "values": {"ma": c * 1500.0 / (100.0 + 90.0 * k), "p": 0.4}, "flags": (["burns"] if k == 0 else [])})
			s["demo"] = {"controls": [
					{"id": "r", "label": "Resistor", "unit": "Ω", "quantity": "resistance", "kind": "range", "min": 100.0, "max": 1000.0, "step": 90.0, "initial": 460.0},
					{"id": "cells", "label": "Battery", "unit": "cells", "quantity": "voltage", "kind": "pick", "options": [1.0, 2.0, 3.0], "initial": 2.0}],
				"readouts": [{"id": "ma", "label": "Current", "unit": "mA", "quantity": "current"}, {"id": "p", "label": "Heat in the resistor", "unit": "W", "quantity": "power"}],
				"settings": settings, "labels": {"burns": "the LED burns"}}
		steps.append(s)
	return {"id": "primer.test." + id, "title": "An LED needs a limit", "steps": steps}

func _launch() -> void:
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	wb.backend.bridge.primers = [_card("loop", 2), _card("push", 2)]

## the game ended (by the phone, with no word to it) and started again: only what is on disk is left
func _relaunch() -> void:
	wb.queue_free(); await _frames(5)
	await _launch()

func _run() -> void:
	await process_frame
	await _launch()
	bm = root.get_node_or_null("BM")
	ok(wb.mode == "title" and BenchMobile.form() == "phone" and bm != null and bm.has_signal("focus_lost"), "the title is up, the form is a phone, the kit is there")
	ok(wb.saved_session().is_empty() and _find(wb.ui, "Continue") == null and _find(wb.ui, "Jobs") != null, "nothing was left: the title has no Continue key")

	print("== a concept card on a phone")
	wb.start_job(); await _frames(12)
	var job: String = wb.ticket_id
	ok(wb.mode == "job" and wb.primer_open() and wb.primer.flat.size() == 4, "the job's cards open before the work (%d pages)" % (wb.primer.flat.size() if wb.primer_open() else 0))
	var safe := _safe()
	var pages := 0
	while wb.primer_open() and pages < 6:
		var pc := wb.primer
		await _frames(6)
		var at: int = pc.at
		var outside: Array = []
		for b: Button in [pc.skip_b, pc.back_b, pc.next_b]:
			if not safe.grow(1.0).encloses(b.get_global_rect()): outside.append(b.name)
		ok(outside.is_empty(), "page %d: Skip, Back and Next are on the screen (card %s in %s%s)" % [at + 1, str(pc.panel.get_global_rect()), str(safe), "" if outside.is_empty() else ", outside: " + str(outside)])
		if at == 1: await _shot("card")
		await _tap(_mid(pc.next_b))
		if at < 3: ok(wb.primer_open() and pc.at == at + 1, "page %d: a finger on Next turns the page" % (at + 1))
		pages += 1
	ok(not wb.primer_open() and pages == 4 and wb.mode == "job" and not wb.pause_menu, "a finger on the last page's key closes the cards: the job begins")

	print("== the app leaves with a card open")
	wb.show_primers(); await _frames(8)
	bm.emit_signal("focus_lost"); await _frames(3)
	ok(wb.pause_menu and wb.low_power and wb.primer_open() and not wb.primer.visible, "in the background: paused, and the card gives way to the pause plate")
	ok(_find(wb.ui, "Resume") != null, "the pause plate has Resume")
	bm.emit_signal("focus_gained"); await _frames(3)
	ok(not wb.pause_menu and not wb.low_power and not OS.low_processor_usage_mode, "back in front: the bench runs again by itself")
	ok(wb.primer_open() and wb.primer.visible, "the card is back")
	if wb.primer_open():
		await _tap(_mid(wb.primer.next_b))
		ok(wb.primer_open() and wb.primer.at == 1, "and its Next takes a finger")
		await _tap(_mid(wb.primer.skip_b))
	ok(not wb.primer_open(), "Skip closes it")

	print("== paused by the player, then the app leaves")
	wb.set_pause(true); await _frames(3)
	bm.emit_signal("focus_lost"); await _frames(2)
	bm.emit_signal("focus_gained"); await _frames(3)
	ok(wb.pause_menu, "the player's own pause stays when the app is back")
	var res := _find(wb.ui, "Resume") as Button
	ok(res != null and safe.encloses(res.get_global_rect()), "Resume is on the screen")
	if res != null: await _tap(_mid(res))
	ok(not wb.pause_menu, "a finger on Resume: the bench runs")

	print("== fingers that were down when the app left")
	wb.open_case(); await _frames(10)
	wb.ui.visible = false   # (headless text metrics blow the ticket up over the bench: the gestures below are the bench's)
	var vs := root.get_visible_rect().size
	await _touch(0, vs * Vector2(0.80, 0.30), true); await _touch(1, vs * Vector2(0.90, 0.60), true)
	ok(wb.touch.fingers.size() == 2, "two fingers are down")
	bm.emit_signal("focus_lost"); await _frames(2)
	ok(wb.touch.fingers.is_empty() and wb.touch.stroke == "", "the app leaves: the fingers are forgotten (their lift may never come)")
	bm.emit_signal("focus_gained"); await _frames(4)
	ok(not wb.pause_menu and wb.touch.fingers.is_empty(), "back in front: running, no finger held")
	var t0: Vector3 = wb.g_tgt; var d0: float = wb.g_dist
	var from := vs * Vector2(0.86, 0.40)
	await _touch(0, from, true); await _drag(0, from, from + Vector2(-0.12 * vs.x, 0.0)); await _touch(0, from + Vector2(-0.12 * vs.x, 0.0), false); await _frames(2)
	ok(wb.g_tgt.distance_to(t0) > 0.005 and is_equal_approx(wb.g_dist, d0), "one finger slides the view again (it is not taken for a second finger)")
	wb.ui.visible = true
	# the engine makes a mouse of the first finger only: with an old finger believed down, the next tap on a key is no click
	wb.set_pause(true); await _frames(3)
	await _touch(0, Vector2(8, 8), true)
	bm.emit_signal("focus_lost"); await _frames(2)
	bm.emit_signal("focus_gained"); await _frames(4)
	res = _find(wb.ui, "Resume") as Button
	var had := res != null   # (the press rebuilds the interface: the key itself is gone after it)
	if had: await _tap(_mid(res))
	ok(had and not wb.pause_menu, "after a finger that never lifted, the first tap on Resume is a click")

	print("== the board is kept while it is worked on")
	var a := Vector2i(2, wb.board.h - 2); var b := Vector2i(6, wb.board.h - 2)
	var n0: int = wb.autosaves
	wb.autosave_every = 0.4
	await _wait(1.0)
	var n1: int = wb.autosaves
	ok(n1 <= n0 + 1 and FileAccess.file_exists(Workbench.SESSION_FILE), "where the player is, is on disk")
	await _wait(1.0)
	ok(wb.autosaves == n1, "nothing changed: nothing is written again")
	wb.backend.add_wire([a.x, a.y], [b.x, b.y]); await _frames(3)
	ok(_wire_between(a, b), "a wire is drawn")
	await _wait(1.0)
	ok(wb.autosaves == n1 + 1, "the changed board is written within the interval (%d)" % (wb.autosaves - n1))
	wb.autosave_every = 1000.0
	wb.set_view(5); await _frames(3)
	wb.g_tgt += Vector3(0.03, 0.0, -0.02); wb.g_dist = clampf(wb.g_dist * 0.8, Workbench.TOUCH_DIST_MIN, Workbench.TOUCH_DIST_MAX)
	var cam := [wb.g_tgt, wb.g_yaw, wb.g_pitch, wb.g_dist]
	var c := Vector2i(2, wb.board.h - 3); var d := Vector2i(6, wb.board.h - 3)
	wb.backend.add_wire([c.x, c.y], [d.x, d.y]); await _frames(3)
	var n2: int = wb.autosaves
	bm.emit_signal("focus_lost"); await _frames(2)
	ok(wb.autosaves == n2 + 1, "the app leaves: the board is written at once")
	var ses = JSON.parse_string(FileAccess.get_file_as_string(Workbench.SESSION_FILE))
	ok(ses is Dictionary and str(ses.get("mode", "")) == "job" and str(ses.get("ticket", "")) == job and str(ses.get("case", "")) == "open" and int(ses.get("view", 0)) == 5, "with the job, the opened case and the view (%s)" % str(ses))
	ok(not FileAccess.file_exists(Workbench.SESSION_FILE + ".tmp") and JSON.parse_string(FileAccess.get_file_as_string("user://stub_save.json")) is Dictionary, "both files are whole")

	print("== ended in the background, started again")
	await _relaunch()
	safe = _safe()
	ok(wb.mode == "title" and not wb.pause_menu, "a new start: the title")
	var cont := _find(wb.ui, "Continue") as Button
	ok(cont != null and wb.session_line().contains(job), "the title has Continue (%s)" % wb.session_line())
	var off := 0
	for k in wb.ui.find_children("*", "Button", true, false): if not safe.grow(1.0).encloses((k as Button).get_global_rect()): off += 1
	ok(off == 0 or not drawn, "every key of the title is on the screen (%d are not)" % off)
	await _shot("title")
	if cont != null:
		if drawn: await _tap(_mid(cont))
		else: cont.pressed.emit()   # (headless text metrics: the plate's keys are not where a finger would look)
	await _frames(12)
	ok(wb.mode == "job" and wb.ticket_id == job and not wb.pause_menu, "Continue: the job is on the bench, running")
	ok(_wire_between(a, b) and _wire_between(c, d) and wb.backend.resumed, "the board is as it was left, both wires (%s)" % wb.note)
	ok(not wb.case_closed() and wb.view == 5, "the case is open and the view is the one that was left")
	ok(wb.g_tgt.distance_to(cam[0]) < 0.001 and absf(wb.g_dist - float(cam[3])) < 0.001 and absf(wb.g_yaw - float(cam[1])) < 0.001 and absf(wb.g_pitch - float(cam[2])) < 0.001, "the camera is where it was")
	ok(not wb.primer_open(), "the cards already read do not open again")
	await _shot("continued")

	print("== Back's pause and Leave to the title keep it too")
	var e := Vector2i(2, wb.board.h - 4); var f := Vector2i(6, wb.board.h - 4)
	wb.backend.add_wire([e.x, e.y], [f.x, f.y]); await _frames(3)
	var n3: int = wb.autosaves
	wb.on_back(); await _frames(2)
	ok(wb.pause_menu and wb.autosaves == n3 + 1, "Back pauses and writes the board")
	var leave := _find(wb.ui, "Leave") as Button
	if leave != null: leave.pressed.emit()
	await _frames(4)
	ok(wb.mode == "title" and _find(wb.ui, "Continue") != null, "Leave to the title: Continue is there at once")
	await _relaunch()
	wb.continue_session(); await _frames(12)
	ok(wb.mode == "job" and _wire_between(a, b) and _wire_between(e, f), "started again after leaving: the third wire is on the board too")

	print("== the free bench")
	wb.back_to_title(); await _frames(4)
	wb.start_free(); await _frames(12)
	var g := Vector2i(3, wb.board.h - 2); var h := Vector2i(7, wb.board.h - 3)
	wb.backend.add_wire([g.x, g.y], [h.x, h.y]); await _frames(3)
	var wires: int = wb.backend.wires.size()
	bm.emit_signal("focus_lost"); await _frames(2)
	await _relaunch()
	ok(wb.session_line().contains("free bench"), "the title's Continue names the free bench")
	wb.continue_session(); await _frames(12)
	ok(wb.mode == "free" and _wire_between(g, h) and wb.backend.wires.size() == wires, "Continue: the free bench with its wires (%d of %d)" % [wb.backend.wires.size(), wires])

	print("== a run that does not save")
	OS.set_environment("CB_NOSAVE", "1")
	var n4: int = wb.autosaves
	wb.autosave(true)
	ok(wb.autosaves == n4 and wb.saved_session().is_empty(), "with CB_NOSAVE nothing is written and nothing is offered")
	OS.unset_environment("CB_NOSAVE")
	ok(trap.count == 0, "zero script errors (%d: %s)" % [trap.count, str(trap.lines.slice(0, 3))])
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
