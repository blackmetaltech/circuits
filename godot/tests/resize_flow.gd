extends SceneTree
## Q12 (11-30, confirmed on a real window): a window resized from 1920x1080 to 1280x800 kept the fonts sized for the old window,
## so the canvas stretch drew card text at about 11-13 px. Every font set through BenchUI.fs() must follow the window: after a
## resize to 1280 wide, all text on the bench UI, the idea card and the ticket lands at 16 screen pixels or more; back at 1920
## it returns to the design size. Headless has no window to resize, so the flow stands in a window width (BenchUI.fs_win_w).
##   godot --headless --path godot -s res://tests/resize_flow.gd
var fails := 0
var checks := 0
var wb: Workbench

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond: print("  ok   ", what)
	else: fails += 1; print("  FAIL ", what)

func _frames(n: int) -> void:
	for i in n: await process_frame

## every visible text control that the game sized through fs(): [control, design size, size now]
func sized() -> Array:
	var out: Array = []
	for c in root.find_children("*", "Control", true, false):
		if not (c is Label or c is Button or c is LineEdit): continue
		if not (c as Control).is_visible_in_tree() or not c.has_meta("fs_n"): continue
		out.append([c, int(c.get_meta("fs_n")), (c as Control).get_theme_font_size("font_size")])
	return out

## visible text with words in it that was NOT sized through fs() (it would not follow a resize)
func untagged() -> Array:
	var out: Array = []
	for c in root.find_children("*", "Control", true, false):
		if not (c is Label or c is Button) or not (c as Control).is_visible_in_tree() or c.has_meta("fs_n"): continue
		if str(c.text).strip_edges().length() < 2: continue
		out.append("%s '%s'" % [c.name, str(c.text).left(24)])
	return out

func smallest_px(win_w: int) -> float:
	var k := float(win_w) / wb.get_viewport().get_visible_rect().size.x
	var lo := 999.0
	for r in sized(): lo = minf(lo, float(r[2]) * k)
	return lo

func at_design() -> bool:
	for r in sized():
		if int(r[2]) != maxi(int(r[1]), 16): return false
	return true

func inside(c: Control) -> bool:
	var vr := Rect2(Vector2.ZERO, wb.get_viewport().get_visible_rect().size)
	return vr.grow(1.0).encloses(c.get_global_rect())

func _initialize() -> void:
	OS.set_environment("CB_NOSAVE", "1"); OS.set_environment("CB_MUTE", "1"); OS.unset_environment("CB_PRIMERS_SEEN")
	wb = Workbench.new(); root.add_child(wb)
	await _frames(20)
	wb.start_job("1-1"); await _frames(12)
	var ui = wb.ui
	ok(wb.primer_open(), "a fresh save opens the idea cards on 1-1")
	ui.fs_win_w = 1920; ui.refit(); await _frames(6)
	var n0 := sized().size()
	ok(n0 > 10, "text sized through fs() is on screen (%d controls)" % n0)
	ok(at_design(), "a 1920-wide window draws every font at its design size")
	var un := untagged()
	ok(un.is_empty(), "every visible text with the idea card open follows the window (not sized through fs: %s)" % str(un.slice(0, 6)))
	# the resize the owner can do: 1920 -> 1280 wide (canvas px = 0.67 screen px)
	ui.fs_win_w = 1280; ui.refit(); await _frames(6)
	ok(smallest_px(1280) >= 15.99, "after a resize to 1280 wide the smallest card or ticket text is %.1f screen px (>= 16)" % smallest_px(1280))
	ok(wb.primer_open() and inside(wb.primer.panel), "the idea card stays open and inside the window after the resize")
	ok(wb.primer.text_l.get_theme_font_size("font_size") >= 24, "the idea card's body text grew with the resize (%d canvas px)" % wb.primer.text_l.get_theme_font_size("font_size"))
	# the signal path: a size change goes through the debounced handler
	ui.fs_win_w = 1920; ui._on_resize(); ui._on_resize(); await create_timer(0.4).timeout; await _frames(4)
	ok(at_design(), "the window's size_changed handler (debounced) brings the fonts back at 1920 wide")
	# the bench itself, card closed
	wb.primer.skip(); await _frames(8)
	ok(not wb.primer_open(), "Skip closes the idea cards")
	ui.fs_win_w = 1280; ui.refit(); await _frames(6)
	ok(sized().size() > 5 and smallest_px(1280) >= 15.99, "the bench UI alone at 1280 wide: smallest text %.1f screen px over %d controls" % [smallest_px(1280), sized().size()])
	un = untagged()
	ok(un.is_empty(), "every visible bench text follows the window (not sized through fs: %s)" % str(un.slice(0, 6)))
	for c in root.find_children("*", "PanelContainer", true, false):
		if (c as Control).is_visible_in_tree() and (c as Control).get_global_rect().size.x > 100.0 and not inside(c):
			ok(false, "panel %s inside the window after the resize (%s)" % [c.name, str((c as Control).get_global_rect())])
	ui.fs_win_w = 1920; ui.refit(); await _frames(6)
	ok(at_design(), "back at 1920 wide the bench fonts are at their design size")
	print("resize_flow: %d checks, %d failed" % [checks, fails])
	if fails == 0: print("OK")
	quit(1 if fails > 0 else 0)
