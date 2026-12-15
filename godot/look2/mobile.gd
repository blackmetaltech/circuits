class_name BenchMobile
extends RefCounted
## Phones and tablets: what the bench asks the BLACKMETAL kit (the BM autoload, godot/addons/blackmetal). Every answer has a
## desktop default, so the bench runs the same without the kit. The flows start as a SceneTree script, which is compiled before the
## autoloads exist, so nothing here names `BM` as an identifier: the node is looked up at /root/BM.
##   BM_FORCE_MOBILE=phone|tablet   the phone or tablet layout in a desktop window
##   BM_SAFE_AREA=left,top,right,bottom (window px)   an imitated notch
##   CB_TOUCH=1   the touch keys (larger keys, the View and Remove keys) with a mouse, without the phone layout

const TARGET_DP := 48.0      ## the least height and width of anything a finger presses
const TEXT_DP := 11.0        ## the least type size on a phone or tablet

static func bm() -> Node:
	var ml := Engine.get_main_loop()
	return (ml as SceneTree).root.get_node_or_null("BM") if ml is SceneTree else null

static func is_mobile() -> bool:
	var b := bm()
	return b != null and b.has_method("is_mobile") and bool(b.call("is_mobile"))

## "phone", "tablet" or "desktop"
static func form() -> String:
	var b := bm()
	return str(b.call("form")) if b != null and b.has_method("form") else "desktop"

## canvas pixels in one dp (1 on a desktop and in a headless run)
static func dp() -> float:
	var b := bm()
	return float(b.call("dp")) if b != null and b.has_method("dp") else 1.0

## {left, top, right, bottom} in canvas pixels: what the notch, the rounded corners and the system bars cover
static func safe_margins() -> Dictionary:
	var b := bm()
	if b != null and b.has_method("safe_margins"): return b.call("safe_margins")
	return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

## True once the bench should show its touch keys: on a phone or tablet, with CB_TOUCH=1, or after the first finger on a touch screen.
static var touched := false
static func touch_ui() -> bool:
	return touched or is_mobile() or OS.get_environment("CB_TOUCH") == "1"

## A note or tip written for the mouse and keyboard, in touch words. The bench's sentences name keys ("Esc puts it back"); on a
## touch screen the same action is a key on the rail.
static func words(s: String) -> String:
	if s == "" or not touch_ui(): return s
	for pair: Array in [
		["Shift+wheel changes its value (Ctrl+Shift: x10), ", "Value - and + change its value, "],
		[", wheel here changes the value", ""], ["Shift+wheel changes the value (Ctrl+Shift: x10), ", "Value - and + change it, "],
		["wheel 0.1 V, Shift 0.01 V, Ctrl 1 V", "tap it for the Volts keys"], ["OUTPUT: power on or off (Space)", "OUTPUT: power on or off"], ["TEST: run the bench test (Enter)", "TEST: run the bench test"],
		["R turns it", "Rotate turns it"], ["Esc puts it back", "Select puts it back"], ["press Esc to drop it", "tap Select to drop it"],
		["Esc cancels", "Select cancels"], ["Ctrl+Z", "Undo"], ["Space switches it off", "Power switches it off"], ["Space powers it", "Power powers it"],
		["Key 2 returns to the work view.", "View returns to the work view."],
		[": right-click removes it", ": Delete removes it"], ["right-click removes it", "Delete removes it"],
		["right-click", "long press"], ["Right-click", "Long press"], ["click picks it", "tap picks it"],
		["Click", "Tap"], ["click", "tap"]]:
		s = s.replace(str(pair[0]), str(pair[1]))
	return s
