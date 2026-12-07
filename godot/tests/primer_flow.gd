extends SceneTree
## Concept cards ("idea cards") for chapters 1 to 6 and the chapter 9 repairs, on the real engine, through the bench's own keys:
##  - the cards open before a job on a fresh save, once (not again on reopen), Skip closes them, "How it works" replays them (button, key I, pad LT);
##  - keys (Left/Right, A/D, Enter, Esc, Up/Down) and pad (d-pad, shoulders, A, B) drive the card;
##  - every picture id the engine sends has a drawer (a missing one is an error, never blank paper) and every step of every card draws without error;
##  - the numbers on the card are the engine's: the step words are the engine's text, each demo stop shows the engine's setting for its controls;
##  - the layout at 1280x800 and 1920x1080: the card is inside the window, covers at most 60 % of it, no text under 16 px, no two buttons touch;
##  - chapter 9 keeps its three jobs' cards through the same shared card.
##   godot --headless --path godot -s res://tests/primer_flow.gd          (exit code 0 = green; needs godot/sidecar/bridge.mjs)
var wb: Workbench
var trap := ErrorTrap.new()
var fails := 0
var checks := 0
const JOBS := ["1-1", "1-2", "1-3", "1-4", "1-5", "2-1", "2-2", "2-3", "2-4", "3-1", "3-2", "3-3", "3-4", "4-1", "4-2", "4-3", "4-4", "4-5",
	"5-1", "5-2", "5-3", "5-4", "5-5", "6-1", "6-2", "6-3", "6-4", "6-5", "6-6", "6-7", "R-1", "R-2", "R-3", "R-4", "R-5", "R-6", "R-7"]
const R9_PICS := ["capstan", "motor_speed", "follower", "laser_iv", "sink", "rectifier", "ripple", "stored_charge", "dc_blind", "coupling", "pushpull", "series_drop", "where_lost", "fuse_opens", "ohms_off", "inductor_energy", "boost"]
const MAX_SHARE := 0.60
## pictures whose curve shape the picture draws itself (not engine samples): each says "sketch" (audit P1)
const SKETCHES := ["debounce", "reservoir", "slew", "chatter", "hysteresis", "gm"]

func _judge_drawn(pc: PrimerCard, _n: int, thin: Array, unsketched: Array, seen: Dictionary) -> void:
	var pic := str(pc.cur_step().get("pic", ""))
	if pc.painter.plot_n > 0 and pc.painter.plot_n < 32: thin.append("%s %d" % [pic, pc.painter.plot_n])
	if pic in SKETCHES:
		if pc.painter.sketched: seen[pic] = true
		elif not unsketched.has(pic): unsketched.append(pic)

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_MUTE", "1")
	OS.unset_environment("CB_PRIMERS_SEEN")
	OS.add_logger(trap)
	_run()

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _key(kc: int) -> void:
	for down in [true, false]:
		var k := InputEventKey.new(); k.keycode = kc; k.physical_keycode = kc; k.pressed = down
		Input.parse_input_event(k)
		await process_frame

func _btn(b: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = down; e.device = 0
		Input.parse_input_event(e); await process_frame

func _axis(a: int, val: float) -> void:
	var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = val; e.device = 0
	Input.parse_input_event(e); await process_frame

## every job is unlocked first: the flow looks at the cards, it does not play the chapters
func _job(id: String) -> void:
	if wb.mode != "title" or wb._campaign: wb.backend.unlock_through(id)
	wb.start_job(id)

func _open() -> bool: return wb.primer_open()

func _button(root_node: Node, nm: String) -> Button:
	for b in root_node.find_children(nm, "Button", true, false): return b
	return null

func _label(root_node: Node, nm: String) -> Label:
	for b in root_node.find_children(nm, "Label", true, false): return b
	return null

func _pics_of(cards: Array) -> Array:
	var out: Array = []
	for cd in cards: for s in cd.steps: out.append(str(s.pic))
	return out

func _run() -> void:
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	PrimerSeen.reset()
	_text_rules()
	await _open_once()
	await _controls()
	await _every_picture()
	await _demos()
	await _layout()
	await _every_card_fits()
	await _chapter9()
	_seen_file()
	ok(trap.count == 0, "no engine or script error was logged (%d: %s)" % [trap.count, str(trap.lines)])
	print("\nprimer_flow: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)

## ------------------------------------------------------------------------------------------------ the engine's words

func _text_rules() -> void:
	var n_cards := 0; var n_steps := 0; var bad: Array = []
	for id in JOBS:
		var cards := wb.primers_for(id)
		var empty: bool = id in ["4-5", "6-7"]
		if empty: ok(cards.is_empty(), "%s has no concept card (nothing new)" % id)
		else: ok(not cards.is_empty(), "%s has concept cards (%d)" % [id, cards.size()])
		for cd in cards:
			n_cards += 1
			for s in cd.steps:
				n_steps += 1
				if str(s.get("text", "")) == "" or str(s.get("title", "")) == "": bad.append("%s/%s" % [id, str(s.get("pic", ""))])
	ok(bad.is_empty(), "every step has a title and words (%s)" % str(bad))
	print("  (%d cards, %d steps over %d jobs)" % [n_cards, n_steps, JOBS.size()])

## ------------------------------------------------------------------------------------------------ once per save, skip, replay

func _open_once() -> void:
	_job("1-1"); await _frames(10)
	var cards := wb.primers_for("1-1")
	ok(_open() and wb.primer.cards.size() == cards.size() and cards.size() == 3, "a fresh save: job 1-1 opens its three cards before the job (%d)" % cards.size())
	ok(wb.primer.flat.size() == 9 and wb.primer.next_b.text == "Next" and wb.primer.back_b.disabled, "9 steps in all; the first has Back off and Next on")
	# hand play 11-30: Next moved by about 9 px between the steps of a card and by 40 px between cards, so a second click missed
	var ys: Array = []
	for j in wb.primer.flat.size():
		wb.primer.go(j); await _frames(4)
		ys.append(int(round(wb.primer.next_b.get_global_rect().position.y)))
	wb.primer.go(0); await _frames(4)
	ok(ys.max() - ys.min() <= 1, "Next stays at one place on all 9 steps of 1-1's cards (y %s)" % str(ys))
	var ids := cards.map(func(cd): return str(cd.id))
	ok(ids.all(func(i): return PrimerSeen.is_seen(i)), "the shown card ids are recorded as seen")
	wb.primer.skip(); await _frames(3)
	ok(not _open(), "Skip closes the cards")
	_job("1-1"); await _frames(10)
	ok(not _open(), "the same job again: the cards do not open a second time")
	_job("1-2"); await _frames(10)
	ok(_open() and wb.primer.cards.size() == 2, "the next job (1-2) has new cards and opens them")
	wb.primer.skip(); await _frames(3)
	# the release smoke (CB_SMOKE=1) opens 1-1 on a fresh profile: no gate card may stand over the bench there
	OS.set_environment("CB_SMOKE", "1"); PrimerSeen.reset()
	_job("1-1"); await _frames(10)
	ok(not _open(), "CB_SMOKE: a fresh profile's job 1-1 opens no gate card")
	OS.unset_environment("CB_SMOKE"); PrimerSeen.reset()
	_job("1-1"); await _frames(10)
	ok(_open(), "without CB_SMOKE the same fresh profile opens the cards again")
	wb.primer.skip(); await _frames(3)
	_job("1-2"); await _frames(10)   # back to the state the rest of the flow expects: 1-1 and 1-2 seen
	wb.primer.skip(); await _frames(3)
	# 4-5 and 6-7 have no cards: nothing opens and no button is offered
	_job("4-5"); await _frames(10)
	ok(not _open() and _button(wb.ui, "HowItWorks") == null, "4-5 (nothing new): no cards, no How it works button")
	# replay: the button, the key, the pad
	_job("1-1"); await _frames(10)
	var hb := _button(wb.ui, "HowItWorks")
	ok(hb != null and hb.text == "How it works" and hb.is_visible_in_tree(), "the ticket has a How it works button")
	hb.pressed.emit(); await _frames(3)
	ok(_open() and wb.primer.at == 0, "How it works (button) replays the cards from the first step")
	wb.primer.skip(); await _frames(3)
	await _key(KEY_I); await _frames(2)
	ok(_open() and wb.primer.at == 0, "the key I replays the cards")
	wb.primer.skip(); await _frames(3)
	await _axis(JOY_AXIS_TRIGGER_LEFT, 1.0); await _axis(JOY_AXIS_TRIGGER_LEFT, 0.0); await _frames(2)
	ok(_open() and wb.primer.at == 0, "the pad's LT replays the cards")
	wb.primer.skip(); await _frames(3)

## ------------------------------------------------------------------------------------------------ keyboard and pad

func _controls() -> void:
	_job("1-1"); await _frames(5)
	wb.show_primers(); await _frames(3)
	var pc := wb.primer
	await _key(KEY_RIGHT); ok(pc.at == 1, "Right goes to the next step")
	await _key(KEY_D); ok(pc.at == 2, "D goes to the next step")
	await _key(KEY_ENTER); ok(pc.at == 3, "Enter goes to the next step")
	await _key(KEY_LEFT); ok(pc.at == 2, "Left goes back a step")
	await _key(KEY_A); ok(pc.at == 1, "A goes back a step")
	await _btn(JOY_BUTTON_DPAD_RIGHT); ok(pc.at == 2, "pad d-pad right steps on")
	await _btn(JOY_BUTTON_RIGHT_SHOULDER); ok(pc.at == 3, "pad RB steps on")
	await _btn(JOY_BUTTON_A); ok(pc.at == 4, "pad A is Next")
	await _btn(JOY_BUTTON_DPAD_LEFT); ok(pc.at == 3, "pad d-pad left steps back")
	await _btn(JOY_BUTTON_LEFT_SHOULDER); ok(pc.at == 2, "pad LB steps back")
	await _btn(JOY_BUTTON_B); await _frames(2)
	ok(not _open(), "pad B skips")
	wb.show_primers(); await _frames(3)
	await _key(KEY_ESCAPE); await _frames(2)
	ok(not _open(), "Esc skips")
	wb.show_primers(); await _frames(3)
	pc = wb.primer
	for i in 8: pc.next()
	ok(pc.at == 8 and pc.next_b.text == "Start the job", "the last step says Start the job")
	var closed_ok := [false]
	pc.closed.connect(func(f): closed_ok[0] = f)
	pc.next(); await _frames(3)
	ok(not _open() and closed_ok[0], "Start the job closes the cards as finished")
	# the card takes the pad and the keys while open: the bench behind it does not move
	wb.show_primers(); await _frames(3)
	var pow0: bool = wb.backend.powered
	await _key(KEY_SPACE); await _btn(JOY_BUTTON_X); await _frames(2)
	ok(wb.backend.powered == pow0, "while the cards are open Space and the pad's X do not power the bench behind them")
	wb.primer.skip(); await _frames(3)

## ------------------------------------------------------------------------------------------------ pictures

func _every_picture() -> void:
	var painter := PrimerPics.new()
	var seen := {}; var missing: Array = []
	for id in JOBS:
		for p in _pics_of(wb.primers_for(id)):
			if not seen.has(p): seen[p] = id
	var n_ch16 := 0
	for p in seen.keys():
		if not str(seen[p]).begins_with("R-"): n_ch16 += 1
		if not painter.has_pic(str(p)): missing.append(p)
	ok(n_ch16 == 115, "the engine sends 115 picture ids for chapters 1 to 6 (%d)" % n_ch16)
	ok(missing.is_empty(), "every picture id has a drawer (missing: %s)" % str(missing))
	for p in R9_PICS: ok(painter.has_pic(p), "chapter 9 picture %s has a drawer" % p)
	# a missing picture is an error, never blank paper
	var before := trap.count
	var fake := [{"id": "primer.zz", "title": "Test card", "steps": [{"pic": "no_such_picture", "title": "x", "text": "x"}]}]
	var fc := PrimerCard.open(wb, fake); await _frames(3)
	ok(trap.count > before, "a picture id with no drawer logs an error (it does not draw blank)")
	fc.skip(); await _frames(2)
	trap.count = 0; trap.lines.clear()   # the error above was the point of that check
	# every step of every card draws, at every demo stop's first and last setting, with no error
	var n_draw := 0; var n_plots := 0; var thin: Array = []; var unsketched: Array = []; var sketched_seen := {}
	var drift: Array = []   # H19: a demo setting never moves Next or Back (a longer readout widened the card in the hand play)
	for id in JOBS:
		var cards := wb.primers_for(id)
		if cards.is_empty(): continue
		var pc := PrimerCard.open(wb, cards); await _frames(2)
		for i in pc.flat.size():
			pc.go(i); await _frames(2); n_draw += 1
			_judge_drawn(pc, n_plots, thin, unsketched, sketched_seen); n_plots += 1 if pc.painter.plot_n > 0 else 0
			var dm := pc.demo()
			var nx0 := pc.next_b.get_global_rect().position.x; var bx0 := pc.back_b.get_global_rect().position.x
			if not dm.is_empty():
				for cn in dm.controls:
					var opts: Array = cn.options if str(cn.kind) == "pick" else [cn.min, cn.max]
					for ov in opts:
						pc.set_control(str(cn.id), float(ov)); await _frames(2)
						if absf(pc.next_b.get_global_rect().position.x - nx0) > 1.0 or absf(pc.back_b.get_global_rect().position.x - bx0) > 1.0: drift.append("%s #%d %s=%s" % [id, i, str(cn.id), str(ov)])
					pc.set_control(str(cn.id), float(opts[opts.size() - 1])); await _frames(2); n_draw += 1
					_judge_drawn(pc, n_plots, thin, unsketched, sketched_seen); n_plots += 1 if pc.painter.plot_n > 0 else 0
		pc.skip(); await _frames(2)
	ok(drift.is_empty(), "Next and Back stay put at every demo setting of every card (%d moved: %s)" % [drift.size(), str(drift.slice(0, 4))])
	ok(trap.count == 0, "all %d steps and demo stops draw with no error (%s)" % [n_draw, str(trap.lines)])
	# audit P1 (0.7): a curve is drawn from the engine's dense samples, and a picture that makes up a curve says it is a sketch
	ok(n_plots > 60 and thin.is_empty(), "no plot is drawn from fewer than 32 samples (%d plots drawn; thin: %s)" % [n_plots, str(thin)])
	ok(unsketched.is_empty() and sketched_seen.size() == SKETCHES.size(), "the %d pictures with a curve of their own making wear a sketch tag (missing: %s; seen: %s)" % [SKETCHES.size(), str(unsketched), str(sketched_seen.keys())])
	trap.count = 0

## ------------------------------------------------------------------------------------------------ numbers are the engine's

func _num(x: float) -> String: return PrimerPaint.num(x)

func _demos() -> void:
	var n_demo := 0; var n_stop := 0; var bad_text: Array = []; var bad_stop: Array = []
	for id in JOBS:
		var cards := wb.primers_for(id)
		if cards.is_empty(): continue
		var pc := PrimerCard.open(wb, cards); await _frames(2)
		for i in pc.flat.size():
			pc.go(i); await _frames(1)
			var s := pc.cur_step()
			if pc.text_l.text != str(s.get("text", "")) or pc.step_l.text != str(s.get("title", "")): bad_text.append("%s #%d" % [id, i])
			if str(s.get("formula", "")) != "" and pc.formula_l.text != str(s.formula): bad_text.append("%s formula #%d" % [id, i])
			var dm := pc.demo()
			if dm.is_empty(): continue
			n_demo += 1
			# every control combination the engine solved: a few stops (first, last, middle) of each
			var sts: Array = dm.settings
			var picks: Array = [0, sts.size() - 1, sts.size() / 2]
			for k in picks:
				var st: Dictionary = sts[k]
				for ck in st.at.keys(): pc.set_control(str(ck), float(st.at[ck]))
				await _frames(1)
				var got := pc.setting()
				if got.is_empty() or got != st: bad_stop.append("%s #%d no setting for %s" % [id, i, str(st.at)]); continue
				n_stop += 1
				for r in dm.readouts:
					var lab := _label(pc.demo_box, "Rd_" + str(r.id))
					var want := "%s %s %s" % [str(r.label), _num(float(st.values[r.id])), str(r.unit)]
					if lab == null or lab.text != want: bad_stop.append("%s #%d %s: '%s' vs '%s'" % [id, i, str(r.id), lab.text if lab else "-", want])
				for fl in st.get("flags", []):
					if _label(pc.demo_box, "Flag_" + str(fl)) == null: bad_stop.append("%s #%d flag %s" % [id, i, str(fl)])
		pc.skip(); await _frames(1)
	ok(bad_text.is_empty(), "every step shows the engine's own title, words and formula (%s)" % str(bad_text.slice(0, 4)))
	ok(n_demo == 39, "39 demos on the cards (%d)" % n_demo)
	ok(bad_stop.is_empty(), "%d demo stops show the engine's setting for their controls, readout by readout (%s)" % [n_stop, str(bad_stop.slice(0, 4))])
	# a control changes the shown value: 1-1 card 2 step 2, cells 1 -> 3
	var cards := wb.primers_for("1-1")
	var pc := PrimerCard.open(wb, cards, 1, 1); await _frames(3)
	var before := _label(pc.demo_box, "Rd_ma").text
	var want_st: Dictionary = {}
	for st in pc.demo().settings: if absf(float(st.at.cells) - 3.0) < 1e-9: want_st = st
	var b3 := _button(pc.demo_box, "Ctl_cells_3"); ok(b3 != null, "the control offers a 3-cells button")
	b3.pressed.emit(); await _frames(2)
	var after := _label(pc.demo_box, "Rd_ma").text
	ok(before != after and after == "Current %s mA" % _num(float(want_st.values.ma)), "choosing 3 cells changes the current to the engine's %s mA ('%s' -> '%s')" % [_num(float(want_st.values.ma)), before, after])
	pc.nudge(1); await _frames(2)
	ok(_label(pc.demo_box, "Rd_ma").text == "Current %s mA" % _num(float(pc.setting().values.ma)) and float(pc.ctl.cells) == 4.0, "Up (nudge) moves the control to the next option (4 cells)")
	pc.skip(); await _frames(2)
	# a range control snaps to its grid and reads the engine's number: the LED curve (1-1 card 3 step 2)
	pc = PrimerCard.open(wb, cards, 2, 1); await _frames(3)
	var sl: HSlider = pc.demo_box.find_child("Ctl_volts", true, false)
	ok(sl != null and absf(sl.step - 0.01) < 1e-9, "the LED voltage control is a 0.01 V slider")
	pc.set_control("volts", 2.2234); await _frames(2)
	ok(absf(float(pc.ctl.volts) - 2.2) < 1e-9 and pc.setting().get("flags", []).has("over_rating") and _label(pc.demo_box, "Flag_over_rating") != null, "past the rating: the setting snaps to 2.2 V and says 'Over its rating'")
	pc.skip(); await _frames(2)
	# negative current is the cell giving current (1-5 charging)
	pc = PrimerCard.open(wb, wb.primers_for("1-5"), 0, 2); await _frames(3)
	pc.set_control("supply", 0.6); await _frames(2)
	var ma := float(pc.setting().values.ma)
	ok(ma < 0.0 and _label(pc.demo_box, "Rd_ma").text.contains("-"), "supply 0.6 V: the current reads negative (%s mA), the cell is giving current" % _num(ma))
	pc.skip(); await _frames(2)
	# a control whose unit is "diode" is a switch (5-1 flyback)
	var c51 := wb.primers_for("5-1")
	var fi := -1
	for i in c51.size(): if str(c51[i].id) == "primer.c5.flyback": fi = i
	pc = PrimerCard.open(wb, c51, fi, 0); await _frames(3)
	var tb := _button(pc.demo_box, "Ctl_diode")
	ok(tb != null and tb.text.ends_with("off"), "the flyback diode control is a switch, off at first ('%s')" % (tb.text if tb else "none"))
	var peak0 := float(pc.setting().values.peak)
	tb.pressed.emit(); await _frames(2)
	tb = _button(pc.demo_box, "Ctl_diode")
	ok(tb.text.ends_with("on") and float(pc.setting().values.peak) != peak0, "switching it on shows the engine's other peak (%s -> %s)" % [_num(peak0), _num(float(pc.setting().values.peak))])
	pc.skip(); await _frames(2)

## ------------------------------------------------------------------------------------------------ layout

func _rect(c: Control) -> Rect2: return Rect2(c.global_position, c.size)

func _layout() -> void:
	var sizes := [Vector2i(1920, 1080), Vector2i(1280, 800)]
	for sz in sizes:
		root.size = sz; await _frames(4)
		var vs: Vector2 = root.get_visible_rect().size
		var worst_share := 0.0; var out_of: Array = []; var small: Array = []; var overlap: Array = []; var caps: Array = []
		var n := 0
		for id in ["1-1", "2-1", "3-1", "4-1", "5-1", "6-1", "6-5"]:
			var cards := wb.primers_for(id)
			var pc := PrimerCard.open(wb, cards); await _frames(3)
			for i in pc.flat.size():
				pc.go(i); await _frames(3); n += 1
				var dm := pc.demo()
				if not dm.is_empty() and str(dm.controls[0].kind) == "pick": pc.set_control(str(dm.controls[0].id), float(dm.controls[0].options[0]))
				await _frames(1)
				var pr := _rect(pc.panel)
				if not Rect2(Vector2.ZERO, vs).encloses(pr.grow(-1.0)): out_of.append("%s #%d %s in %s" % [id, i, str(pr), str(vs)])
				worst_share = maxf(worst_share, pr.size.x * pr.size.y / (vs.x * vs.y))
				for ctl in pc.panel.find_children("*", "", true, false):
					if ctl is Label and (ctl as Label).text != "" and (ctl as Label).get_theme_font_size("font_size") < 16: small.append((ctl as Label).text.left(20))
					if ctl is Button and (ctl as Button).get_theme_font_size("font_size") < 16: small.append((ctl as Button).text.left(20))
				var btns: Array = pc.panel.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
				for a in btns.size():
					for b in range(a + 1, btns.size()):
						if _rect(btns[a]).intersects(_rect(btns[b])): overlap.append("%s #%d %s/%s" % [id, i, btns[a].text, btns[b].text])
				for b in btns: if not pr.encloses(_rect(b).grow(-1.0)): out_of.append("%s #%d button %s outside the card" % [id, i, (b as Button).text])
				# the sentence case of the card's own words
				for ctl2 in [pc.title_l, pc.step_l]:
					var tx: String = ctl2.text
					if tx != "" and tx[0] != tx[0].to_upper(): caps.append(tx.left(20))
			pc.skip(); await _frames(2)
		ok(out_of.is_empty(), "%dx%d: the card and its buttons stay inside the window at all %d steps checked (%s)" % [sz.x, sz.y, n, str(out_of.slice(0, 3))])
		ok(small.is_empty(), "%dx%d: no text under 16 px (%s)" % [sz.x, sz.y, str(small.slice(0, 3))])
		ok(overlap.is_empty(), "%dx%d: no two buttons overlap (%s)" % [sz.x, sz.y, str(overlap.slice(0, 3))])
		ok(worst_share <= MAX_SHARE, "%dx%d: the card covers %.0f %% of the window at most (stated limit %.0f %%)" % [sz.x, sz.y, worst_share * 100.0, MAX_SHARE * 100.0])
		ok(caps.is_empty(), "%dx%d: titles are sentence case (%s)" % [sz.x, sz.y, str(caps)])
	root.size = Vector2i(1920, 1080); await _frames(3)

## ------------------------------------------------------------------------------------------------ every card of every job fits

## hand play 11-30 (3-2, card 2 of 2): the card was drawn far too tall, blank paper under the buttons, running over the toolbar.
## For every card of every job, at two window sizes: the bottom edge is above the toolbar's top, and the card is no more than
## a small margin taller than its own content (the panel's minimum size).
const FIT_MARGIN := 6.0

func _every_card_fits() -> void:
	if OS.get_environment("PRIMER_ONLY") != "": ok(false, "PRIMER_ONLY is set: a partial run never passes")
	for sz in [Vector2i(1920, 1080), Vector2i(1280, 800)]:
		root.size = sz; await _frames(4)
		var n := 0; var low: Array = []; var tall: Array = []; var moved: Array = []
		var clipped: Array = []; var overlapped: Array = []; var tiny: Array = []; var crossed: Array = []; var bodied: Array = []; var pushed: Array = []
		for id in JOBS:
			var only := OS.get_environment("PRIMER_ONLY")   # dev aid: PRIMER_ONLY=3-4,4-3 checks those jobs only (a partial run is not a PASS to record)
			if only != "" and not ("," + only + ",").contains("," + id + ","): continue
			var cards := wb.primers_for(id)
			if cards.is_empty(): continue
			_job(id); await _frames(4)
			if _open(): wb.primer.skip(); await _frames(2)
			var rail: Control = null
			for nd in wb.ui._rail_nodes: if is_instance_valid(nd) and nd is Control and (nd as Control).visible: rail = nd
			var pc := PrimerCard.open(wb, cards); await _frames(3)
			# the pictures are judged at the card's layout for this window size (the headless window keeps its own visible rect, so ask for the size's layout)
			var real_vs: Vector2 = root.get_visible_rect().size
			var layouts: Array = [Vector2(sz)]
			for lay in layouts:
				pc._layout(lay); await _frames(3)
				for i in pc.flat.size():
					pc.go(i); await _frames(3)
					pc.painter.recording = true; pc.painter.record.clear(); pc.pic.queue_redraw(); await _frames(2)
					var rec: Array = pc.painter.record.duplicate(); pc.painter.recording = false
					var wh := "%s #%d (%dx%d)" % [id, i, int(lay.x), int(lay.y)]
					var box := Rect2(Vector2.ZERO, pc.pic.size).grow(1.0)
					for a in rec.size():
						if str(rec[a].text).strip_edges() == "": continue
						var ra: Rect2 = rec[a].rect
						if not box.encloses(ra): clipped.append("%s '%s' %s in %s" % [wh, rec[a].text, str(ra), str(pc.pic.size)])
						if sz.x >= 1920 and int(rec[a].px) < 16: tiny.append("%s '%s' %d px" % [wh, rec[a].text, int(rec[a].px)])
						if float(rec[a].moved) > 24.0: pushed.append("%s '%s' %d px from where it was drawn" % [wh, rec[a].text, int(rec[a].moved)])
						var ink := ra.grow(-2.0)
						if not bool(rec[a].chip):
							for sg in pc.painter.rsegs:
								if PrimerPaint.seg_hits(sg[0], sg[1], ink): crossed.append("%s '%s' %s crossed by a line %s-%s" % [wh, rec[a].text, str(ra), str(sg[0]), str(sg[1])]); break
						for bx in pc.painter.rboxes:
							if ink.intersects(bx) and not bx.grow(2.0).encloses(ink): bodied.append("%s '%s' %s overlaps a part %s" % [wh, rec[a].text, str(ra), str(bx)]); break
						for b in range(a + 1, rec.size()):
							if str(rec[b].text).strip_edges() == "": continue
							if rec[a].text == rec[b].text and ra.is_equal_approx(rec[b].rect): continue   # the same string drawn twice (a redraw), not two labels
							var ia := ra.grow(4.0); var ib: Rect2 = rec[b].rect.grow(4.0)   # two labels keep 8 px between them
							var ox := minf(ia.end.x, ib.end.x) - maxf(ia.position.x, ib.position.x)
							var oy := minf(ia.end.y, ib.end.y) - maxf(ia.position.y, ib.position.y)
							if ox > 0.5 and oy > 0.5: overlapped.append("%s '%s' %s x '%s' %s" % [wh, rec[a].text, str(ra), rec[b].text, str(rec[b].rect)])
			pc._layout(real_vs); await _frames(3)
			var nx: Array = []; var bx: Array = []; var ny: Array = []; var nr: Array = []   # H19 (Q15 again): Next and Back stay put across every page of every card
			for i in pc.flat.size():
				pc.go(i); await _frames(4); n += 1
				var nrect := pc.next_b.get_global_rect(); var brect := pc.back_b.get_global_rect()
				ny.append(int(round(nrect.position.y))); nr.append(int(round(nrect.end.x)))
				if i < pc.flat.size() - 1: nx.append(int(round(nrect.position.x))); bx.append(int(round(brect.position.x)))   # the last page's label is longer
				var pr := _rect(pc.panel)
				var need := pc.panel.get_combined_minimum_size().y
				if rail != null and pr.end.y > rail.get_global_rect().position.y + 0.5: low.append("%s #%d bottom %d, toolbar top %d" % [id, i, int(pr.end.y), int(rail.get_global_rect().position.y)])
				if pr.size.y > need + FIT_MARGIN: tall.append("%s #%d height %d, content %d" % [id, i, int(pr.size.y), int(need)])
			if nx.max() - nx.min() > 1 or bx.max() - bx.min() > 1 or ny.max() - ny.min() > 1 or nr.max() - nr.min() > 1: moved.append("%s next x %s..%s right %s..%s y %s..%s back x %s..%s" % [id, nx.min(), nx.max(), nr.min(), nr.max(), ny.min(), ny.max(), bx.min(), bx.max()])
			pc.skip(); await _frames(2)
		for line in clipped: print("    clipped ", line)
		for line in overlapped: print("    overlap ", line)
		for line in tiny: print("    tiny ", line)
		for line in crossed: print("    crossed ", line)
		for line in bodied: print("    bodied ", line)
		for line in pushed: print("    pushed ", line)
		ok(clipped.is_empty(), "%dx%d: no picture label is clipped by the picture's edge (%d: %s)" % [sz.x, sz.y, clipped.size(), str(clipped.slice(0, 6))])
		ok(crossed.is_empty(), "%dx%d: no line runs through a picture label (%d: %s)" % [sz.x, sz.y, crossed.size(), str(crossed.slice(0, 6))])
		ok(bodied.is_empty(), "%dx%d: no picture label sits half on a part (%d: %s)" % [sz.x, sz.y, bodied.size(), str(bodied.slice(0, 6))])
		ok(pushed.is_empty(), "%dx%d: no label is placed more than 24 px from where its drawer put it (%d: %s)" % [sz.x, sz.y, pushed.size(), str(pushed.slice(0, 6))])
		ok(overlapped.is_empty(), "%dx%d: no two picture labels come within 8 px (%d: %s)" % [sz.x, sz.y, overlapped.size(), str(overlapped.slice(0, 6))])
		if sz.x >= 1920: ok(tiny.is_empty(), "%dx%d: no picture label under 16 px (%d: %s)" % [sz.x, sz.y, tiny.size(), str(tiny.slice(0, 6))])
		ok(moved.is_empty(), "%dx%d: Next and Back keep their place on every page of every card of every job (%d cards moved: %s)" % [sz.x, sz.y, moved.size(), str(moved.slice(0, 3))])
		ok(n > 100, "%dx%d: %d cards steps were measured for the fit check" % [sz.x, sz.y, n])
		ok(low.is_empty(), "%dx%d: every card's bottom is above the toolbar's top (%s)" % [sz.x, sz.y, str(low.slice(0, 4))])
		ok(tall.is_empty(), "%dx%d: no card is more than %d px taller than its content (%s)" % [sz.x, sz.y, int(FIT_MARGIN), str(tall.slice(0, 4))])
	PrimerSeen.reset()   # the jobs opened above marked their cards as seen; chapter 9 below needs them fresh
	root.size = Vector2i(1920, 1080); await _frames(3)

## ------------------------------------------------------------------------------------------------ chapter 9 through the same card

func _chapter9() -> void:
	for id in ["R-1", "R-2", "R-3", "R-4", "R-5", "R-6", "R-7"]:
		_job(id); await _frames(10)
		ok(_open() and wb.primer is PrimerCard and wb.primer.cards.size() == 1, "%s: the repair's card opens through the shared card" % id)
		var pics := _pics_of(wb.primer.cards)
		ok(pics.all(func(p): return PrimerPics.new().has_pic(str(p))), "%s: its pictures %s are drawn" % [id, str(pics)])
		for i in wb.primer.flat.size(): wb.primer.go(i); await _frames(2)
		ok(wb.primer.next_b.text == "Start the repair", "%s: the last step says Start the repair" % id)
		wb.primer.skip(); await _frames(3)
		wb.repair_desk.show_concept(0); await _frames(3)
		ok(_open() and wb.primer.at == 0, "%s: the desk's How it works opens the card again" % id)
		wb.primer.skip(); await _frames(3)
		_job(id); await _frames(10)
		ok(not _open(), "%s: reopened, the card does not come back" % id)

## the seen ids survive in a file next to the save (scratch data folder only: never the player's)
func _seen_file() -> void:
	var data := OS.get_environment("XDG_DATA_HOME")
	if data == "" or not data.begins_with("/tmp"):
		print("  (seen-file check skipped: no XDG_DATA_HOME under /tmp)"); return
	OS.unset_environment("CB_NOSAVE")
	PrimerSeen.reset()
	PrimerSeen.mark([{"id": "primer.zz.one"}, {"id": "primer.zz.two"}])
	ok(FileAccess.file_exists(PrimerSeen.FILE), "marking cards writes the seen file")
	PrimerSeen.ids.clear(); PrimerSeen.loaded = false
	ok(PrimerSeen.is_seen("primer.zz.one") and PrimerSeen.is_seen("primer.zz.two") and not PrimerSeen.is_seen("primer.zz.three"), "a new run reads the seen ids back from the file")
	PrimerSeen.reset()
	ok(not FileAccess.file_exists(PrimerSeen.FILE) and not PrimerSeen.is_seen("primer.zz.one"), "a new game clears them")
	OS.set_environment("CB_NOSAVE", "1")
