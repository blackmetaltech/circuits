class_name BenchUI
extends Control
## LOOK2 bench interface: a precise maker-tool language (dark anodised panels, Inter + JetBrains Mono, real units, one amber accent).
## Title, job card with live spec readings, parts drawer, tool strip, failure panel, status chips, and the schematic view (Tab).
## Sizes are for the 1920x1080 canvas (the project stretches canvas_items); body text 21 px stays >= 15 px at 1280x800.

const BG := Color(0.082, 0.090, 0.102, 0.93)
const BG2 := Color(0.115, 0.125, 0.140, 0.96)
const EDGE := Color(1, 1, 1, 0.07)
const TXT := Color(0.86, 0.88, 0.90)
const DIM := Color(0.56, 0.60, 0.65)
const AMBER := Color(0.91, 0.64, 0.24)
const OKC := Color(0.42, 0.74, 0.50)
const BAD := Color(0.86, 0.36, 0.30)

var bench   ## Workbench
var f_sans: Font
var f_semi: Font
var f_mono: Font
signal resized_fonts   ## after a window resize re-applied fs() (Q12): cards with fs-derived sizes lay out again
var schem := false
var _root: Control
var _drawer_box: VBoxContainer
var _drawer_sig := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_sans = load("res://look2/assets/fonts/Inter-Regular.ttf"); f_semi = load("res://look2/assets/fonts/Inter-SemiBold.ttf"); f_mono = load("res://look2/assets/fonts/JetBrainsMono-Medium.ttf")
	var th := Theme.new(); th.default_font = f_sans; th.default_font_size = 21; theme = th
	bench.changed.connect(_rebuild)
	_fit_w = _win_w()
	get_viewport().size_changed.connect(_on_resize)
	if OS.get_environment("CB_SCHEM") == "1": schem = true
	_rebuild()

func _process(_dt: float) -> void:
	if BenchMobile.is_mobile() and Engine.get_process_frames() % 30 == 0 and str(BenchMobile.safe_margins()) != _safe_sig: _rebuild()   # the phone was turned: the notch is on the other side
	if bench.mode != "title":
		_refresh_live(); queue_redraw()
		if bench.tool in ["wire", "red", "black", "probe"]: _place_tip()
		_place_sel_bar()
		var lt := _letters_due()
		if lt != _letters_on:
			_letters_on = lt
			for c in _letters: if is_instance_valid(c): (c as Control).visible = lt
		if _toast_until > 0 and Time.get_ticks_msec() > _toast_until: _toast_until = 0; _rebuild()
		var off := bin_off()
		if off != _bin_was_off: _bin_was_off = off; _rebuild()

## Q23: zoomed to the board, the parts bin can leave the screen (the part had to be taken first). While it is off the screen a
## "Parts bin" key above the rail brings the work view back (the same as key 2), where the bin is in frame.
var _bin_was_off := false
func bin_off() -> bool:
	if bench.mode != "job" or bench.handed or bench.sort_box == null or not bench.sort_box.visible or bench.cam == null: return false
	var cam: Camera3D = bench.cam
	var vr := get_viewport().get_visible_rect()
	var tags: Array = bench.sort_box.tag_corners()
	if tags.is_empty(): return false   # an empty bin: nothing to reach
	for c in tags:   # the bin counts as on the screen while any of its tags is (a tag is what is clicked)
		for p in c:
			if not cam.is_position_behind(p) and vr.grow(-24.0).has_point(cam.unproject_position(p)): return false
	return true

func _bin_key() -> void:
	if not _bin_was_off: return
	var hb := HBoxContainer.new(); _root.add_child(hb); hb.name = "BinKey"
	hb.position = Vector2(24.0 + _sl(), _canvas_h() - 16.0 - _rail_h - 82.0 * _tk())   # bottom left, above the rail (the bin's own corner)
	_key(hb, "Parts bin", func(): bench.set_view(2), "2", true)

func toggle_schematic() -> void: schem = not schem; _rebuild()

## ------------------------------------------------------------------------------------------------ helpers

func _panel(pos: Vector2, size: Vector2, accent := Color(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new(); p.position = pos; p.custom_minimum_size = size; p.size = size
	var sb := StyleBoxFlat.new(); sb.bg_color = BG; sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
	sb.border_width_top = 1; sb.border_color = EDGE; sb.shadow_color = Color(0, 0, 0, 0.45); sb.shadow_size = 14; sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 20; sb.content_margin_right = 20; sb.content_margin_top = 16; sb.content_margin_bottom = 16
	if accent.a > 0: sb.border_width_left = 4; sb.border_color = accent
	p.add_theme_stylebox_override("panel", sb)
	_root.add_child(p)
	return p

## Canvas font size that lands at >= 16 real pixels in this window (the canvas stretches: at 1280x800 one canvas px is 0.67 px).
var fs_win_w := 0   ## a flow sets this to stand for a window width (resize_flow); 0 = the real window
func fs(n: int) -> int:
	# a phone or tablet reports physical pixels (2400 x 1080 on a 6 inch screen), so 16 of them is no size at all: there the floor
	# is in dp (BenchMobile.TEXT_DP), which is the same finger-and-eye size on every screen
	if fs_win_w <= 0 and BenchMobile.is_mobile(): return maxi(n, int(ceil(BenchMobile.TEXT_DP * BenchMobile.dp())))
	if fs_win_w <= 0 and DisplayServer.get_name() == "headless": return n   # no screen pixels to protect; the flows lay out at the design size
	var vis := get_viewport().get_visible_rect().size
	var k := float(_win_w()) / maxf(vis.x, 1.0)
	return maxi(n, int(ceil(16.0 / maxf(k, 0.1))))

## Sets a control's font size through fs() and remembers the design size, so a window resize can apply fs() again (Q12).
func set_fs(c: Control, n: int) -> void:
	c.set_meta("fs_n", n); c.add_theme_font_size_override("font_size", fs(n))

## Q12: after a window resize the canvas scale changes but fonts were sized for the old window. Apply fs() again to every control
## that was sized through set_fs, anywhere in the tree (bench UI, idea cards, repair cards).
func refit_fonts(n: Node) -> int:
	var k := 0
	if n is Control and n.has_meta("fs_n"):
		var want := fs(int(n.get_meta("fs_n")))
		if (n as Control).get_theme_font_size("font_size") != want: (n as Control).add_theme_font_size_override("font_size", want); k += 1
	for c in n.get_children(): k += refit_fonts(c)
	return k

var _resize_t: SceneTreeTimer = null
var _fit_w := 0
func _on_resize() -> void:
	if _resize_t != null: return
	_resize_t = get_tree().create_timer(0.15)   # a dragged window edge sends many sizes: settle first
	await _resize_t.timeout
	_resize_t = null
	if _win_w() != _fit_w: refit()

func _win_w() -> int: return fs_win_w if fs_win_w > 0 else DisplayServer.window_get_size().x

## fonts for the window as it is now: every fs-sized control in the tree, then the bench UI and open cards lay out again
func refit() -> int:
	_fit_w = _win_w()
	var k := refit_fonts(get_tree().root)
	_rebuild()
	resized_fonts.emit()
	return k

func _lab(parent: Node, text: String, size := 21, col := TXT, font: Font = null, wrap := false) -> Label:
	var l := Label.new(); l.text = text; set_fs(l, size); l.add_theme_color_override("font_color", col)
	l.add_theme_font_override("font", font if font else f_sans)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func _btn(parent: Node, text: String, cb: Callable, key := "", primary := false, active := false) -> Button:
	var b := Button.new(); b.text = text; b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", f_semi); set_fs(b, 19)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = (AMBER if primary else (Color(0.22, 0.24, 0.27) if active else BG2))
		if st == "hover": sb.bg_color = sb.bg_color.lightened(0.08)
		if st == "pressed": sb.bg_color = sb.bg_color.darkened(0.1)
		if st == "focus": sb.draw_center = false; sb.border_width_bottom = 2; sb.border_width_top = 2; sb.border_width_left = 2; sb.border_width_right = 2; sb.border_color = AMBER
		sb.corner_radius_top_left = 6; sb.corner_radius_top_right = 6; sb.corner_radius_bottom_left = 6; sb.corner_radius_bottom_right = 6
		sb.border_width_top = maxi(sb.border_width_top, 1); if st != "focus": sb.border_color = Color(1, 1, 1, 0.08) if not active else AMBER
		if active and st != "focus": sb.border_width_bottom = 2
		sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 9; sb.content_margin_bottom = 9
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color(0.08, 0.07, 0.05) if primary else TXT)
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.07, 0.05) if primary else Color.WHITE)
	if key != "": b.text = "%s   %s" % [text, key]
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

## ------------------------------------------------------------------------------------------------ instrument parts
## Round 3: the interface is made of bench objects. Faceplates are machined graphite with four screws and engraved labels,
## readings sit in recessed LCD windows, buttons are keycaps with depth, and the job is a paper repair ticket.

const PLATE := Color(0.135, 0.140, 0.150, 0.97)
const ENGR := Color(0.66, 0.69, 0.72)
const LCD_BG := Color(0.035, 0.050, 0.042)
const LCD_ON := Color(1.0, 0.70, 0.28)
const PAPER := Color(0.86, 0.83, 0.76)
const INK := Color(0.11, 0.10, 0.09)
const RED_INK := Color(0.66, 0.15, 0.10)
var f_hand: Font
var f_type: Font
var f_engr: FontVariation

func _fonts2() -> void:
	if f_engr: return
	f_hand = load("res://fonts/Kalam-Regular.ttf") if ResourceLoader.exists("res://fonts/Kalam-Regular.ttf") else f_sans
	f_type = load("res://fonts/ShareTechMono-Regular.ttf") if ResourceLoader.exists("res://fonts/ShareTechMono-Regular.ttf") else f_mono
	f_engr = FontVariation.new(); f_engr.base_font = f_semi; f_engr.spacing_glyph = 2

class Screws extends Control:
	func _draw() -> void:
		for c in [Vector2(-9, -7), Vector2(size.x + 9, -7), Vector2(-9, size.y + 7), Vector2(size.x + 9, size.y + 7)]:
			draw_circle(c, 4.5, Color(0.07, 0.07, 0.08)); draw_circle(c, 3.6, Color(0.42, 0.43, 0.45))
			draw_line(c + Vector2(-2.6, -1.2), c + Vector2(2.6, 1.2), Color(0.12, 0.12, 0.13), 1.4)

func _plate(pos: Vector2, title := "") -> VBoxContainer:
	_fonts2()
	var p := PanelContainer.new(); p.position = pos
	var sb := StyleBoxFlat.new(); sb.bg_color = PLATE
	for k in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]: sb.set(k, 4)
	sb.border_width_top = 1; sb.border_width_bottom = 3; sb.border_width_left = 1; sb.border_width_right = 1
	sb.border_color = Color(0.05, 0.05, 0.055); sb.shadow_color = Color(0, 0, 0, 0.5); sb.shadow_size = 12; sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 16; sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	_root.add_child(p)
	var sc := Screws.new(); sc.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(sc)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	if title != "": _eng(v, title)
	return v

func _eng(parent: Node, text: String, size := 15) -> Label:
	var l := _lab(parent, text, maxi(size, 16), ENGR, f_engr)   # sentence case, 16 px or more (audit 11-30, causes 9 and 12)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_offset_x", 0)
	return l

func _lcd(parent: Node, text: String, size := 22, col := LCD_ON) -> Label:
	var w := PanelContainer.new(); parent.add_child(w)
	var sb := StyleBoxFlat.new(); sb.bg_color = LCD_BG
	for k in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]: sb.set(k, 3)
	sb.border_width_top = 2; sb.border_width_left = 1; sb.border_width_right = 1; sb.border_width_bottom = 1; sb.border_color = Color(0.0, 0.0, 0.0)
	sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 6; sb.content_margin_bottom = 6
	w.add_theme_stylebox_override("panel", sb)
	var l := _lab(w, text, size, col, f_mono)
	l.add_theme_color_override("font_shadow_color", Color(col.r, col.g, col.b, 0.35)); l.add_theme_constant_override("shadow_outline_size", 4)
	return l

## A keycap: a raised top, a dark skirt below (depth), a lit amber edge when the tool is in hand, the key legend engraved after the name.
func _key(parent: Node, text: String, cb: Callable, key := "", primary := false, active := false) -> Button:
	_fonts2()
	var b := Button.new(); b.focus_mode = Control.FOCUS_ALL
	b.text = text   # 0.6 (Sigrid): the shortcut is a small keycap inside the key, not a second word ("Power Space")
	b.add_theme_font_override("font", f_semi); set_fs(b, 18)
	var cap_w := 0.0
	var cap: PanelContainer = null
	if key != "" and not _touch(): b.tooltip_text = "%s  (%s)" % [text, key]   # the legend is always a hover away, also where the rail leaves it off
	if _touch():   # a finger needs 48 dp each way; the keycap legend names a keyboard key, which a touch screen does not have
		b.custom_minimum_size = Vector2(BenchMobile.TARGET_DP, BenchMobile.TARGET_DP) * BenchMobile.dp()
	if key != "" and _caps and not _touch():
		var ks := fs(16)
		cap = PanelContainer.new(); cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var csb := StyleBoxFlat.new(); csb.bg_color = Color(0, 0, 0, 0.22) if not primary else Color(0, 0, 0, 0.14)
		for k in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]: csb.set(k, 3)
		csb.border_width_top = 1; csb.border_width_left = 1; csb.border_width_right = 1; csb.border_width_bottom = 2
		csb.border_color = Color(0.55, 0.57, 0.60, 0.55) if not primary else Color(0.20, 0.14, 0.06, 0.6)
		csb.content_margin_left = 5; csb.content_margin_right = 5; csb.content_margin_top = 0; csb.content_margin_bottom = 1
		cap.add_theme_stylebox_override("panel", csb)
		var kl := Label.new(); kl.text = key; kl.add_theme_font_override("font", f_mono if f_mono else f_sans); set_fs(kl, 16)
		kl.add_theme_color_override("font_color", Color(0.62, 0.64, 0.67) if not primary else Color(0.22, 0.16, 0.08)); cap.add_child(kl)
		var fnt: Font = f_mono if f_mono else f_sans
		cap_w = fnt.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x + 12.0
		b.add_child(cap)
		cap.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		cap.offset_left = -cap_w - 10.0; cap.offset_right = -10.0; cap.offset_top = -float(ks) * 0.7; cap.offset_bottom = float(ks) * 0.7
	var top := Color(0.86, 0.58, 0.18) if primary else (Color(0.25, 0.26, 0.28) if active else Color(0.20, 0.21, 0.23))
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new(); sb.bg_color = top
		if st == "hover": sb.bg_color = top.lightened(0.07)
		for k in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]: sb.set(k, 5)
		sb.border_width_top = 1; sb.border_width_left = 1; sb.border_width_right = 1
		sb.border_width_bottom = 1 if st == "pressed" else 5
		sb.border_color = top.darkened(0.55)
		if active and st != "pressed": sb.border_color = Color(0.91, 0.64, 0.24); sb.border_width_bottom = 4
		sb.content_margin_left = 14; sb.content_margin_right = 14 + (cap_w + 8.0 if cap_w > 0.0 else 0.0)
		sb.content_margin_top = 10 if st == "pressed" else 7; sb.content_margin_bottom = 6
		if st == "focus": sb.draw_center = false; sb.border_color = Color(1, 0.8, 0.4); sb.border_width_top = 2; sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_bottom = 2
		b.add_theme_stylebox_override(st, sb)
	var ink := Color(0.10, 0.08, 0.05) if primary else Color(0.88, 0.89, 0.90)
	b.add_theme_color_override("font_color", ink); b.add_theme_color_override("font_hover_color", ink); b.add_theme_color_override("font_pressed_color", ink); b.add_theme_color_override("font_focus_color", ink)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

## ------------------------------------------------------------------------------------------------ quiet controls (interface pass 12-19)
## One screen has one key with a body (the amber one, or the tool in hand on the rail). Everything else is one of these three:
##   _ghost   an outline key (a secondary action: Sound, Leave, Buy, Save 1)
##   _link    a line of text with a hairline under it (a way to more: How it works, Details, More)
##   _row     one line of a list: the name at the left, one dim word at the right (the title's and Settings' lists)
## `paper` is true on the ticket (ink on paper) and false on a plate (light on graphite).
func _ghost(parent: Node, text: String, cb: Callable, paper := false, active := false) -> Button:
	_fonts2()
	var b := Button.new(); b.focus_mode = Control.FOCUS_ALL; b.text = text
	b.add_theme_font_override("font", f_semi); set_fs(b, 17)
	if _touch(): b.custom_minimum_size = Vector2(BenchMobile.TARGET_DP, BenchMobile.TARGET_DP) * BenchMobile.dp()
	var ink := INK if paper else Color(0.84, 0.86, 0.88)
	var line := Color(INK, 0.32) if paper else Color(1, 1, 1, 0.16)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(ink, 0.0)
		if st == "hover": sb.bg_color = Color(ink, 0.07)
		if st == "pressed": sb.bg_color = Color(ink, 0.14)
		for k in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]: sb.set(k, 5)
		sb.set_border_width_all(1); sb.border_color = line
		if st == "disabled": sb.border_color = Color(line, line.a * 0.5)
		if active and st != "focus": sb.border_color = Color(0.62, 0.38, 0.05) if paper else AMBER; sb.bg_color = Color(AMBER, 0.16 if paper else 0.10)
		if st == "focus": sb.draw_center = false; sb.set_border_width_all(2); sb.border_color = Color(0.62, 0.38, 0.05) if paper else Color(1, 0.8, 0.4)
		sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 7; sb.content_margin_bottom = 7
		b.add_theme_stylebox_override(st, sb)
	var on := (Color(0.42, 0.25, 0.02) if paper else AMBER) if active else ink
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, on)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _link(parent: Node, text: String, cb: Callable, paper := false) -> Button:
	_fonts2()
	if _touch():   # a finger needs 48 dp: a hairline under a word is no target, so on a touch screen the link is an outline key
		var g := _ghost(parent, text, cb, paper); g.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		return g
	var b := Button.new(); b.focus_mode = Control.FOCUS_ALL; b.text = text
	b.add_theme_font_override("font", f_sans); set_fs(b, 19 if paper else 17)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if _touch(): b.custom_minimum_size = Vector2(BenchMobile.TARGET_DP, BenchMobile.TARGET_DP) * BenchMobile.dp()
	var ink := Color(0.30, 0.27, 0.23) if paper else Color(0.66, 0.69, 0.72)
	var hot := INK if paper else Color.WHITE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new(); sb.draw_center = false
		sb.border_width_bottom = 1 if st != "focus" else 2; sb.border_color = Color(ink, 0.55) if st == "normal" else hot
		if st == "focus": sb.border_color = Color(0.62, 0.38, 0.05) if paper else AMBER
		sb.content_margin_left = 0; sb.content_margin_right = 0; sb.content_margin_top = 3; sb.content_margin_bottom = 2
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", ink)
	for c in ["font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, hot)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _row(parent: Node, text: String, hint: String, cb: Callable, hint_col := Color(0.56, 0.60, 0.65)) -> Button:
	_fonts2()
	var b := Button.new(); b.focus_mode = Control.FOCUS_ALL; b.text = text; b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", f_semi); set_fs(b, 20)
	b.custom_minimum_size = Vector2(0, maxf(46.0, BenchMobile.TARGET_DP * BenchMobile.dp() if _touch() else 0.0))
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(1, 1, 1, 0.0)
		if st == "hover": sb.bg_color = Color(1, 1, 1, 0.05)
		if st == "pressed": sb.bg_color = Color(1, 1, 1, 0.09)
		sb.border_width_top = 1; sb.border_color = Color(1, 1, 1, 0.08)   # a hairline between the lines of the list
		if st == "focus": sb.draw_center = false; sb.border_width_top = 0; sb.border_width_left = 3; sb.border_color = AMBER
		sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 8; sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_pressed_color"]: b.add_theme_color_override(c, Color(0.84, 0.86, 0.88))
	for c in ["font_hover_color", "font_focus_color"]: b.add_theme_color_override(c, Color.WHITE)
	if hint != "":
		var hl := Label.new(); hl.text = hint; hl.add_theme_font_override("font", f_sans); set_fs(hl, 16); hl.add_theme_color_override("font_color", hint_col)
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE; hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hl.name = "Hint"; b.add_child(hl); hl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hl.offset_right = -12.0
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

## A line of a list on the paper: the name at the left, one dim word at the right; the lit one is where you are.
func _prow(parent: Node, text: String, hint: String, cb: Callable, here := false) -> Button:
	var b := _row(parent, text, hint, cb, Color(0.42, 0.25, 0.02) if here else INK_DIM)
	set_fs(b, 19); b.custom_minimum_size.y = maxf(float(fs(19)) * 1.25 + 8.0, BenchMobile.TARGET_DP * BenchMobile.dp() if _touch() else 0.0)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := b.get_theme_stylebox(st) as StyleBoxFlat
		sb.bg_color = Color(AMBER, 0.20) if here else Color(INK, {"hover": 0.06, "pressed": 0.12}.get(st, 0.0))
		sb.border_color = Color(INK, 0.16) if st != "focus" else Color(0.62, 0.38, 0.05); sb.content_margin_top = 3; sb.content_margin_bottom = 3; sb.content_margin_left = 6
	for c in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(c, INK)
	return b

## The repair ticket: a paper card, typed, with the customer's words in handwriting and a red stamp when the job passes.
## Audit A1 (11-30): the card never scales its type (it did, to 11 px, and ran off the screen). Its content sits in a scroll box
## whose height is the room above the tool rail (and `_card_cap` at most, for the result), so a long ticket scrolls.
const TICKET_W := 456.0   ## clear of the scope in the work view, its shadow too (5-1: the screen starts at x 515)
var _card_cap := 0.0
func _paper(pos: Vector2, w: float) -> VBoxContainer:
	_fonts2()
	# 0.6: below 1280 px wide fs() raises every font to stay readable. The paper widens with the font floor (up to 40 % of the canvas).
	var grow := float(fs(20)) / 20.0
	w = minf(w * grow, maxf(w, get_viewport().get_visible_rect().size.x * 0.40))
	var p := PanelContainer.new(); p.name = "TicketCard"; p.position = pos; p.custom_minimum_size = Vector2(w, 0); p.rotation = deg_to_rad(-0.6)
	var sb := StyleBoxFlat.new(); sb.bg_color = PAPER
	for k in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]: sb.set(k, 2)
	sb.shadow_color = Color(0, 0, 0, 0.45); sb.shadow_size = 10; sb.shadow_offset = Vector2(3, 6)
	sb.border_width_top = 10; sb.border_color = RED_INK
	sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 14; sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	_root.add_child(p)
	var sc := ScrollContainer.new(); sc.name = "TicketScroll"; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# the ticket's foot (How it works, Details) stands under the scroll box, so it is whole on the card at every size (on a phone the
	# box cut the two keys in half)
	var body := VBoxContainer.new(); body.add_theme_constant_override("separation", 6); p.add_child(body); body.add_child(sc)
	var foot := HBoxContainer.new(); foot.name = "TicketFoot"; foot.add_theme_constant_override("separation", 22); foot.visible = false; body.add_child(foot)
	p.set_meta("foot", foot)
	var v := VBoxContainer.new(); v.set_meta("paper", p); v.add_theme_constant_override("separation", 6); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v)
	p.set_meta("cap", _card_cap)
	v.minimum_size_changed.connect(_fit_paper.bind(p, sc, v))
	_fit_paper.call_deferred(p, sc, v)
	return v

## H8: true when the pointer is over one of the bench's panels (the ticket, a plate, a card). The wheel there is the panel's, never the camera's.
func panel_at(pos: Vector2) -> bool:
	if _root == null: return false
	var rail := _root.get_node_or_null("Rail") as Control
	if rail != null and rail.get_global_rect().has_point(pos): return true
	for c in _root.get_children():
		if c is PanelContainer and (c as Control).is_visible_in_tree() and (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and (c as Control).get_global_rect().has_point(pos): return true
	return false

## Q9: the top (canvas px) of the parts bin where it lies under the canvas columns x0..x1 in the current view's pose, or INF.
func bin_top_under(x0: float, x1: float) -> float:
	var sb: Node3D = bench.sort_box if "sort_box" in bench else null
	if sb == null or not sb.visible or bench.mode != "job": return INF
	var bb := CableRoute.merged(sb, [], true)
	if bb.size == Vector3.ZERO: return INF
	var pts: Array = []
	for i in 8: pts.append(sb.global_transform * (bb.position + bb.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)))
	var r: Rect2 = bench._pose_rect(bench.g_tgt, bench.g_yaw, bench.g_pitch, bench.g_dist, get_viewport().get_visible_rect().size.aspect(), pts)
	if r.size.x <= 0.0 or r.end.x < x0 or r.position.x > x1: return INF
	return r.position.y

## The card is as tall as its content, never taller than the room above the tool rail (or `_card_cap`): the rest scrolls.
func _fit_paper(p, sc, v) -> void:
	if not is_instance_valid(p) or not is_instance_valid(sc) or not is_instance_valid(v): return
	var room: float = _canvas_h() - p.position.y - _rail_h - 72.0
	var cap: float = float(p.get_meta("cap", 0.0))
	if cap > 0.0: room = minf(room, cap)
	var bt := bin_top_under(p.position.x, p.position.x + p.custom_minimum_size.x)
	if bt > p.position.y + 220.0: room = minf(room, bt - p.position.y - 14.0)   # Q9: a long ticket stops above the parts bin and scrolls
	# hand play 12-01 (R-3): every repair card docks left under the ticket at a fixed top (Q35, Q8, R6); the ticket stops above it and scrolls
	var rd = bench.repair_desk if "repair_desk" in bench else null
	if rd != null and is_instance_valid(rd) and rd.panel != null and not rd.safety_modal() and not rd.card_on_ticket():
		room = minf(room, rd.card_rect(get_viewport().get_visible_rect().size).position.y - p.position.y - 14.0)
	var frame := 10.0 + 14.0 + 18.0   # the red edge and the margins
	var foot: Control = p.get_meta("foot")
	if foot.get_child_count() > 0 and not p.has_meta("more"): foot.visible = true; frame += foot.get_combined_minimum_size().y + 6.0
	# an exam's drawing takes the room its words and boxes leave, and goes where there is none (the foot's Drawing link opens it then)
	var figb: Button = p.get_meta("figure") if p.has_meta("figure") else null
	if figb != null and is_instance_valid(figb):
		var rest: float = v.get_combined_minimum_size().y - (figb.custom_minimum_size.y + 6.0 if figb.visible else 0.0)
		var left := room - frame - rest - 6.0
		var fhgt := floorf(minf(left, 230.0)) if left >= 120.0 else 0.0
		if absf(figb.custom_minimum_size.y - fhgt) > 1.5 or figb.visible != (fhgt > 0.0): figb.custom_minimum_size.y = fhgt; figb.visible = fhgt > 0.0
	var h: float = minf(v.get_combined_minimum_size().y, maxf(room - frame, 80.0))
	if absf(sc.custom_minimum_size.y - h) > 0.5:
		sc.custom_minimum_size.y = h; p.reset_size()
	_ticket_fade.call_deferred(p, sc, v)

## Art read 12-07: a long ticket stopped in the middle of a line at the bottom of its scroll box. Over a ticket that scrolls, the last
## 26 px fade into the paper, so the cut is a fade and not half a line of type.
func _ticket_fade(p, sc, v) -> void:
	if not is_instance_valid(p) or not is_instance_valid(sc) or not is_instance_valid(v): return
	var fade := p.get_node_or_null("TicketFade") as TextureRect
	var overflow: bool = v.get_combined_minimum_size().y > sc.custom_minimum_size.y + 1.0 and sc.get_v_scroll_bar().value < sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page - 1.0
	if fade == null:
		var g := Gradient.new(); g.set_color(0, Color(PAPER.r, PAPER.g, PAPER.b, 0.0)); g.set_color(1, Color(PAPER.r, PAPER.g, PAPER.b, 1.0))
		var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 32
		fade = TextureRect.new(); fade.name = "TicketFade"; fade.texture = gt; fade.stretch_mode = TextureRect.STRETCH_SCALE; fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; fade.top_level = true
		p.add_child(fade)
		sc.get_v_scroll_bar().value_changed.connect(func(_v): _ticket_fade.call_deferred(p, sc, v))
	fade.visible = overflow
	fade.global_position = sc.global_position + Vector2(0, sc.size.y - 26.0); fade.size = Vector2(sc.size.x, 26.0)

## 0.6 (Tess skipped the wire notes: they stacked to six lines over the board): the ticket shows a note's first two sentences.
static func _honorific_before(t: String, dot: int) -> bool:
	for h in ["Mr", "Mrs", "Ms", "Dr", "St"]:
		var a: int = dot - h.length()
		if a >= 0 and t.substr(a, h.length()) == h and (a == 0 or t[a - 1] == " "): return true
	return false

static func _two_sentences(t: String) -> String:
	var n := 0; var i := 0
	while i < t.length() - 1:
		if t[i] == "." and t[i + 1] == " " and not _honorific_before(t, i):   # 1-3: "a $2.00 tip from Mr. Brook" was cut at "Mr."
			n += 1
			if n == 2: return t.substr(0, i + 1)
		i += 1
	return t

## Card text is never under 16 px (audit 11-30, cause 12: the secondary lines were 15).
## Exam tickets: a textbook problem on the paper. Interface pass 12-24: what is asked is the hero (_predict_slip: one line an unknown, its box
## beside it), and it stands in the first view with Lock in. The givens come before it, small and dim, then the circuit as a thumbnail in the room
## that is left; a tap opens the sheet with every word of the brief and the drawing at full size.
static var _re_sent: RegEx
static func exam_sentences(brief: String) -> Array:
	var text := brief.replace(" Predict first, then build and probe.", "").trim_prefix("Exam card: ").strip_edges()
	if _re_sent == null: _re_sent = RegEx.create_from_string("(?<=[.?])\\s+(?=[A-Z])")
	var out: Array = []
	for sen in _re_sent.sub(text, "\n", true).split("\n"):
		if not sen.begins_with("Predict first") and sen.strip_edges() != "": out.append(sen.strip_edges())
	return out

func _exam_card(v: Control, t: Dictionary) -> void:
	var asked: bool = not (t.get("predictions", []) as Array).is_empty()
	var givens: Array = []
	for sen: String in exam_sentences(str(t.get("brief", ""))):
		if asked and (sen.begins_with("Find ") or sen.begins_with("Work out ")): continue   # the lines under "Find" say what is asked; the sheet has the sentence
		givens.append(sen)
	var lab := _ink(v, " ".join(givens).replace(" = ", "\u00a0=\u00a0"), 17, INK_DIM, f_sans); lab.name = "ExamBrief"   # "Rs = 300 ohm" never breaks at the sign
	lab.add_theme_constant_override("line_spacing", 1)
	var fig: Dictionary = t.get("figure", {}) if t.get("figure", null) is Dictionary else {}
	if fig.is_empty(): return
	var fb := Button.new(); fb.name = "ExamFigure"; fb.flat = true; fb.tooltip_text = "Open the drawing"; fb.focus_mode = Control.FOCUS_NONE; fb.custom_minimum_size = Vector2(0, 0); fb.visible = false; v.add_child(fb)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.99, 0.975, 0.925); sb.border_color = Color(0.72, 0.66, 0.55); sb.set_border_width_all(1); sb.set_corner_radius_all(2)
	var sh := sb.duplicate() as StyleBoxFlat; sh.border_color = INK
	for st in ["normal", "pressed", "focus", "disabled"]: fb.add_theme_stylebox_override(st, sb)
	fb.add_theme_stylebox_override("hover", sh); fb.flat = false
	fb.draw.connect(func(): draw_figure(fb, Rect2(Vector2(6, 4), fb.size - Vector2(12, 8)), fig, true))
	fb.pressed.connect(_open_figure)
	(v.get_meta("paper") as Control).set_meta("figure", fb)

## The engine's figure fitted by what it draws, not by its 440 x 400 page (the page's blank top was a gap over the circuit).
static func draw_figure(ci: CanvasItem, r: Rect2, fig: Dictionary, small: bool) -> void:
	var box: Rect2 = {"node": Rect2(28, 118, 392, 266), "pot": Rect2(40, 44, 396, 330), "caps": Rect2(0, 8, 400, 388), "zener": Rect2(28, 72, 390, 290), "amp": Rect2(8, 30, 352, 366), "sum": Rect2(12, 96, 420, 280)}.get(str(fig.get("kind", "node")), Rect2(0, 0, 440, 400))
	var k := minf(r.size.x / box.size.x, r.size.y / box.size.y)
	var o := r.position + (r.size - box.size * k) * 0.5 - box.position * k
	ExamFigure.draw(ci, Rect2(o, Vector2(440, 400) * k), fig, Color(0.10, 0.14, 0.34), [], small)

## The drawing at full size with the whole brief beside it. It is laid over the ticket without a rebuild, so what was typed stays typed.
var _figure_up := false   ## the sheet is open: a rebuild of the interface lays it out again
func _open_figure() -> void:
	_figure_up = true
	var t: Dictionary = bench.backend.ticket
	var fig: Dictionary = t.get("figure", {}) if t.get("figure", null) is Dictionary else {}
	var v := _sheet("Figure", 1180.0, Color(0.99, 0.975, 0.925))
	_lab(v, str(t.get("title", "")).trim_prefix("Exam: "), 32, INK, f_semi, true)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 36); v.add_child(row)
	var words := VBoxContainer.new(); words.add_theme_constant_override("separation", 12); words.size_flags_horizontal = Control.SIZE_EXPAND_FILL; words.size_flags_stretch_ratio = 0.62; row.add_child(words)
	for sen in exam_sentences(str(t.get("brief", ""))): _lab(words, nb_units(str(sen).replace(" = ", "\u00a0=\u00a0")), 21, INK, f_sans, true)
	if not fig.is_empty():
		var fc := Control.new(); fc.name = "FigureBig"; fc.custom_minimum_size = Vector2(0, minf(520.0, get_viewport().get_visible_rect().size.y * 0.52)); fc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(fc)
		fc.draw.connect(func(): draw_figure(fc, Rect2(Vector2.ZERO, fc.size), fig, false))
	var k := _key(v, "Close", close_sheet, "Esc", true); k.name = "FigureClose"; set_fs(k, 20)
	k.call_deferred("grab_focus")

func _ink(parent: Node, text: String, size := 19, col := INK, font: Font = null, wrap := true) -> Label:
	# interface pass 12-23: the paper's body text is one step larger (17 px was not readable on a phone's picture of the screen)
	return _lab(parent, nb_units(BenchMobile.words(text)), size + 2 if size >= 17 and size <= 20 else maxi(size, 18), col, font if font else f_type, wrap)

## A number keeps its unit on the same line: "2 %" never wraps as "2 / %" (Sigrid, 0.4.1 at 1280x800). The space after a digit
## becomes a no-break space when a unit follows (%, V, A, ohm, W, F, H, Hz, s with an SI prefix); "E1 and E2" is left alone.
static var _re_nb: RegEx
static func nb_units(text: String) -> String:
	if _re_nb == null: _re_nb = RegEx.create_from_string("(\\d) (?=(?:%|[kMmµun]?(?:Hz|ohm|V|A|Ω|W|F|H|s))(?![A-Za-z]))")
	return _re_nb.sub(text, "$1\u00a0", true)

class Stamp extends Control:
	var text := "PASSED"
	var font: Font
	var small := false   ## beside the pay figure (interface pass 12-19): the stamp marks the result, the figure is what is read
	func _draw() -> void:
		var c := Color(0.70, 0.13, 0.10, 0.78)
		draw_set_transform(size * 0.5, deg_to_rad(-12.0 if not small else -8.0))
		var w := 210.0 if not small else 138.0; var h := 62.0 if not small else 42.0
		draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), c, false, 4.0 if not small else 3.0)
		draw_rect(Rect2(-w * 0.5 + 6, -h * 0.5 + 6, w - 12, h - 12), c, false, 1.5)
		draw_string(font, Vector2(-w * 0.5, 13 if not small else 8), text, HORIZONTAL_ALIGNMENT_CENTER, w, 36 if not small else 23, c)

## ------------------------------------------------------------------------------------------------ layout

var _spec_vals := {}
var _result_sig := ""   ## H23: the Test result the ticket has already scrolled to
var _status: Label
var _readout: Label
var _meter: Label
var _ctl_plate: Control

## H38 (hand play 12-07): every hover changes the tip, the bench says "changed" and the whole UI is built again; the ticket lost its scroll each time.
## The scroll stays when the same job is rebuilt (a new job, or a ticket closed and opened again, starts at the top).
var _keep_scroll := 0
var _result_forget := false   ## set by a new Test: its result is scrolled to again
func forget_result() -> void: _result_forget = true
var _keep_scroll_job := ""
## H52 (hand play 12-08): a message that answers a click (the measure-first refusal, "holds at most 5 parts") was written under the checklist, below the fold of the ticket, so
## nothing seemed to happen. The bench calls this when a click was refused; the ticket then shows the message (also under a failure) and scrolls until it is whole in view.
var _refusal := ""
var _reveal_msg := false
func reveal_message() -> void: _refusal = bench.note; _reveal_msg = true
func _rebuild() -> void:
	var want_msg := _reveal_msg; _reveal_msg = false
	if want_msg: _reveal_message.call_deferred()
	var old_sc := _root.find_child("TicketScroll", true, false) as ScrollContainer if _root != null and is_instance_valid(_root) else null
	var job_now := "%s|%s" % [bench.mode, bench.ticket_id]
	if old_sc != null and is_instance_valid(old_sc): _keep_scroll = old_sc.scroll_vertical; _keep_scroll_job = job_now
	elif _keep_scroll_job != job_now: _keep_scroll = 0
	_restore_scroll.call_deferred(_keep_scroll, job_now)
	if _root: _root.queue_free()
	_root = Control.new(); add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe = BenchMobile.safe_margins(); _safe_sig = str(_safe)
	_spec_vals.clear(); if _keep_scroll_job != job_now or _result_forget: _result_sig = ""   # the Test result is scrolled to once, not on every rebuild (H38)
	_result_forget = false; _drawer_sig = ""; _status = null; _readout = null; _meter = null; _ctl_plate = null
	if bench.mode == "title":
		_title()
		if bench.quit_ask: _quit_plate()
		return
	if schem:
		var sv := SchematicView.new(); sv.bench = bench; sv.ui = self; _root.add_child(sv); sv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_job_card()
	_bin_key()
	_tools()   # the parts tray is a sorting box on the bench and power/test are keys on the bench supply (phase C): no 2D panels
	if _touch(): _touch_bar(); _sel_bar()
	# with a keyboard the plate goes once a view is taken (its own keys, or 1-5)
	if view_menu and _vm_view >= 0 and _vm_view != bench.view: view_menu = false
	_vm_view = bench.view if view_menu else -1
	if view_menu and bench.mode in ["job", "free"]: _view_plate()
	_safety_sheet()
	if _slip_up and bench.mode == "job" and bool(bench.backend.ticket.get("eb", false)) and not bench.backend.predictions_done(): _open_slip()
	elif _figure_up and bench.mode == "job" and bool(bench.backend.ticket.get("eb", false)): _open_figure()
	else: _figure_up = false; _slip_up = false
	if bench.pause_menu: _pause_plate()

## Views 3 (scope) and 4 (device) are for looking: the tray goes away and the ticket folds to its heading, so nothing covers them.
func _focus_view() -> bool: return bench.view in [3, 4] and bench.mode == "job"

## 0.6 (Sigrid: "a web-app modal over 65 % of the screen"): a narrow strip at the left, the bench behind it. Three ways in, one
## short line each; the rest (the showcase, the classic look, graphics, cute, sound) sits under Settings in the same strip.
var title_settings := false
func _title() -> void:
	_fonts2()
	var vs := get_viewport().get_visible_rect().size
	var v := _plate(Vector2.ZERO, "")
	var strip: PanelContainer = v.get_parent()
	# 12-06 (Sigrid: a flat strip down the whole left edge, the bench a crop behind it): a plate the size of its keys, set in from the
	# corner, so the bench shows on every side of it
	var sw := clampf(vs.x * 0.25, 420.0, 560.0)
	var phone: bool = BenchMobile.form() == "phone"   # a phone on its side is 390 dp tall: the five keys with their lines do not fit, so the lines go
	if phone: sw = clampf(vs.x * 0.30, 420.0, 760.0)
	strip.custom_minimum_size = Vector2(sw, 0); strip.position = Vector2(maxf(vs.x * 0.045, 24.0) + _sl(), (maxf(vs.y * 0.08, 24.0) if not phone else 20.0) + _st())
	v.add_theme_constant_override("separation", 10)
	_lab(v, "CIRCUITS", 56, TXT, f_engr)
	if not phone:
		_lab(v, "A repair bench for electronics.", 19, Color(0.80, 0.82, 0.84), f_sans, true)
		var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 14); v.add_child(gap)
	var dim := Color(0.70, 0.73, 0.76)
	var first: Button
	# Interface pass 12-19: one key with a body (Continue, or Jobs on a new save) and one line under it; everything else is a line
	# of a quiet list (the name, one dim word). Five keys of one weight, each with a sentence under it, read as ten things.
	var list := VBoxContainer.new(); list.add_theme_constant_override("separation", 0)
	if not title_settings:
		# what was on the bench when the game was left (or ended by the phone): one key back into it
		var cont: String = bench.session_line()
		if cont != "":
			first = _key(v, "Continue", func(): bench.continue_session(), "", true); first.name = "Continue"
			if not phone: _lab(v, cont, 17, dim, f_sans, true)
		else:
			first = _key(v, "Jobs", func(): bench.start_job(), "", true); first.name = "Jobs"
			if not phone: _lab(v, "Six chapters with an exam at the end of each, then old gadgets to repair.", 17, dim, f_sans, true)
		first.custom_minimum_size.y = maxf(first.custom_minimum_size.y, 58.0); set_fs(first, 22)
		var fill := Control.new(); fill.custom_minimum_size = Vector2(0, 12 if not phone else 2); v.add_child(fill)
		v.add_child(list)
		if cont != "": _row(list, "Jobs", "The next open job" if not phone else "", func(): bench.start_job()).name = "Jobs"
		_row(list, "Testbed", "Twelve devices to break" if not phone else "", func(): Testbed.load_device(bench, "torch"))
		_row(list, "Free bench", "Any part, any instrument" if not phone else "", func(): bench.start_free())
		_row(list, "Settings", "", func(): title_settings = true; _rebuild())
		if not BenchMobile.is_mobile(): _row(list, "Quit", "", func(): bench.get_tree().quit())   # a phone app is left with Home or Back, which asks first
	else:
		_eng(v, "Settings", 17)
		v.add_child(list)
		# one line a setting: its name, and what it is set to at the right (amber when on). Graphics has more than two answers, so its line carries them.
		var grow := HBoxContainer.new(); grow.add_theme_constant_override("separation", 6); list.add_child(grow)
		var gl := _lab(grow, "Graphics", 20, Color(0.84, 0.86, 0.88), f_semi); gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var gpad := StyleBoxEmpty.new(); gpad.content_margin_left = 10; gpad.content_margin_top = 8; gpad.content_margin_bottom = 8; gl.add_theme_stylebox_override("normal", gpad)
		for q in bench.quality_tiers():
			var qq: String = q
			var qb := _ghost(grow, qq.capitalize(), func(): bench.set_quality_saved(qq), false, bench.quality == qq); qb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if first == null or bench.quality == qq: first = qb
		_row(list, "Room", "By chapter" if bench.room_pick == "" else str(BenchRoom.info(bench.room_pick).name), func(): bench.pick_room(_next_room()), dim if bench.room_pick == "" else AMBER).name = "RoomKey"
		_row(list, "Sound", "On" if bench.sfx.enabled else "Off", func(): bench.set_sound(not bench.sfx.enabled), AMBER if bench.sfx.enabled else dim).name = "SoundKey"
		_row(list, "Cute parts", "On" if bench.cute else "Off", func(): bench.set_cute(not bench.cute), AMBER if bench.cute else dim).name = "CuteKey"
		# export, import and snapshots of every save (the BLACKMETAL kit's panel; the classic stall's settings page has the same key)
		# (loaded when pressed, not named as a type: the panel's script names the BM autoload, which a flow started as a script does not have at compile time)
		_row(list, "Saves", "Export, import, snapshots" if not phone else "", func(): if not is_instance_valid(_saves_panel): _open_saves()).name = "SavesKey"
		_row(list, "Showcase", "5-1 Fan driver", func(): bench.start_job("5-1")).name = "Showcase"
		# the classic 2D stall is laid out for a mouse and keyboard only: it is not offered on a phone or tablet
		if not BenchMobile.is_mobile(): _row(list, "Classic 2D look", "The old stall", func(): bench.get_parent().call("set_look", "classic") if bench.get_parent().has_method("set_look") else null)
		var fill2 := Control.new(); fill2.custom_minimum_size = Vector2(0, 10 if not phone else 2); v.add_child(fill2)
		_ghost(v, "Back", func(): title_settings = false; _rebuild())
	first.call_deferred("grab_focus")
	_lab(v, "v%s" % str(ProjectSettings.get_setting("application/config/version", "")), 15, Color(0.56, 0.60, 0.65), f_mono)

## The Room line steps through: a room for each chapter, then each room for every job.
func _next_room() -> String:
	var ids := [""]; for r: Dictionary in BenchRoom.ROOMS: ids.append(r.id)
	return ids[(ids.find(bench.room_pick) + 1) % ids.size()]

## 0.5 testbed: the loaded device, its breaks, time controls. Every button is an edit or an engine call the player could make by
## hand; the card only gathers them.
var _tb_pick := false   ## the testbed card shows its devices, one line each, in place of the breaks
func _testbed_card() -> void:
	var d: Dictionary = Testbed.device(str(bench.testbed_device))
	var fv := _paper(Vector2(30 + _sl(), 26 + _st()), TICKET_W)
	_ink(fv, "Testbed", 17, RED_INK, f_type, false)
	_ink(fv, str(d.get("name", "")), 28, INK, f_semi, false)
	_ink(fv, str(d.get("what", "")), 17, INK_DIM, f_sans)
	# interface pass 12-24: two lists, one line an item (the breaks of the device on the bench, then the devices), and time as three outline keys
	if _tb_pick:
		var dl := VBoxContainer.new(); dl.add_theme_constant_override("separation", 0); fv.add_child(dl)
		for dv: Dictionary in Testbed.DEVICES:
			var id: String = dv.id; var here: bool = id == str(bench.testbed_device)
			_prow(dl, str(dv.name), "On the bench" if here else "", func(): _tb_pick = false; Testbed.load_device(bench, id), here)
		_link(_links(fv), "Keep this one", func(): _tb_pick = false; _rebuild(), true)
		return
	_link(_links(fv), "Change device", func(): _tb_pick = true; _rebuild(), true).name = "ChangeDevice"
	_ink(fv, "Break it on purpose", 17, RED_INK, f_semi, false)
	var bl := VBoxContainer.new(); bl.add_theme_constant_override("separation", 0); fv.add_child(bl)
	for k: Dictionary in d.get("breaks", []):
		var kid: String = k.id
		_prow(bl, str(k.name), "Break", func(): Testbed.apply_break(bench, kid)).tooltip_text = str(k.get("what", ""))
	var row2 := HBoxContainer.new(); row2.add_theme_constant_override("separation", 8); fv.add_child(row2)
	_ghost(row2, "Reset", func(): Testbed.load_device(bench, str(bench.testbed_device)), true)
	_ghost(row2, "Run" if bench.testbed_paused else "Pause", func(): Testbed.set_running(bench, bench.testbed_paused), true, bench.testbed_paused).tooltip_text = "Run or pause  (K)"
	var st := _ghost(row2, "Step", func(): Testbed.step_once(bench), true); st.tooltip_text = "Step  (L)"
	st.disabled = not bench.testbed_paused
	if bench.note != "": _ink(fv, bench.note, 17, INK_NOTE, f_sans)
	# 0.5 (Noor): a break that burns a part said nothing about the burn. The engine's own explanation shows here, as on a job.
	var f: Dictionary = bench.last_failure
	if not f.is_empty():
		_ink(fv, str(f.get("title", "")), 18, RED_INK, f_semi)
		if str(f.get("text", "")) != "": _ink(fv, str(f.get("text", "")), 17, INK, f_sans)

## Ink for a second-rank line on the paper (what is true but not what to read first).
const INK_DIM := Color(0.30, 0.28, 0.25)
const INK_NOTE := Color(0.14, 0.20, 0.42)

## The row of links at the foot of the paper ("How it works   Details"): pinned under the scroll box.
func _links(v: Control) -> HBoxContainer:
	return (v.get_meta("paper") as Control).get_meta("foot") as HBoxContainer

## The one figure a result is about: what was paid, large, with one dim line under it that says what it is made of.
func _pay_figure(v: Control, who := "") -> void:
	var pi: Dictionary = bench.paid_info if "paid_info" in bench else {}
	var paid := str(pi.get("pay_text", "")) if int(pi.get("pay", 0)) > 0 else ""
	var row := HBoxContainer.new(); row.name = "PayFigure"; v.add_child(row)
	var big := _ink(row, paid if paid != "" else "Passed", 44 if paid != "" else 30, INK, f_semi, false); big.name = "PayBig"; big.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := Stamp.new(); st.font = f_engr; st.small = true; st.custom_minimum_size = Vector2(150, 58); st.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(st)
	var line := "Paid %s." % bench.paid_text()
	if paid != "":
		var parts: Array = ["the %s fee" % str(bench.backend.ticket.get("price_text", ""))]
		var n := int(pi.get("stars", 0))
		if n > 0: parts.append("%d new star%s" % [n, "" if n == 1 else "s"])
		if int(pi.get("tip", 0)) > 0: parts.append("a %s tip" % str(pi.get("tip_text", "")))
		line = "Paid: " + ", ".join(parts) + "."
		if int(pi.get("burnt", 0)) > 0: line += " Burnt parts took %s." % bench.burn_cost_text()
	if who != "": line = "Collected by %s. " % who + line
	_ink(v, line, 16, INK_DIM, f_sans).name = "PayLine"

## A check's mark, drawn: an open ring (not tested), a green disc with a tick (pass), a red disc with a cross (fail).
class Mark extends Control:
	var state := 0:   ## 0 open, 1 pass, 2 fail
		set(x):
			if x != state: state = x; queue_redraw()
	func _draw() -> void:
		var c := size * 0.5; var r := minf(size.x, size.y) * 0.5 - 2.0
		if state == 0: draw_arc(c, r, 0, TAU, 40, Color(0.36, 0.33, 0.28), maxf(2.0, r * 0.14), true); return
		draw_circle(c, r, Color(0.12, 0.45, 0.20) if state == 1 else Color(0.66, 0.15, 0.10), true, -1.0, true)
		var w := maxf(2.5, r * 0.22); var ink := Color(0.97, 0.95, 0.90)
		if state == 1: draw_polyline(PackedVector2Array([c + Vector2(-0.46, 0.02) * r, c + Vector2(-0.12, 0.38) * r, c + Vector2(0.50, -0.36) * r]), ink, w, true)
		else:
			draw_line(c + Vector2(-0.38, -0.38) * r, c + Vector2(0.38, 0.38) * r, ink, w, true); draw_line(c + Vector2(-0.38, 0.38) * r, c + Vector2(0.38, -0.38) * r, ink, w, true)

## A check's words taken apart: {target: "10 to 20 mA", label: "LED current"}. The engine's sentence is not changed, only laid out: the band
## it states is the large figure, and what is left of the sentence names it. A sentence with no band in it, or one that would not
## read without its band, stays whole (the band is then shown as well).
static var _re_band: RegEx
static func spec_parts(name: String, unit := "") -> Dictionary:
	if _re_band == null:
		var n := "[-+]?\\d+(?:\\.\\d+)?"; var u := "(?:[kmMµun]?(?:Hz|ohm|V|A|W|s|J|m)|%|dB|rpm|C)(?![A-Za-z])"
		_re_band = RegEx.create_from_string("(?:between (?<a>%s)(?: %s)? and (?<b>%s) (?<u>%s)|(?<a2>%s) to (?<b2>%s) (?<u2>%s)|(?<w>at least|at most|no more than|within|under|never falls under|never rises over|≥|≤) (?<x>%s) (?<u3>%s))(?<pp> peak to peak)?" % [n, u, n, u, n, n, u, n, u])
	var hits := _re_band.search_all(name)
	if hits.is_empty(): return {"target": "", "label": name}   # {target, label, head, rest}: label = head + rest
	var m: RegExMatch = hits[0]
	for h in hits:   # "2328 to 2472 rpm: MOT reads 2.94 to 3.06 V": the band in the unit the row is measured in
		var hu := h.get_string("u") + h.get_string("u2") + h.get_string("u3")
		if unit != "" and hu.ends_with(unit): m = h; break
	var t := ""
	if m.get_string("u") != "": t = "%s to %s %s" % [m.get_string("a"), m.get_string("b"), m.get_string("u")]
	elif m.get_string("u2") != "": t = "%s to %s %s" % [m.get_string("a2"), m.get_string("b2"), m.get_string("u2")]
	else: t = "%s %s %s" % [str({"≥": "at least", "≤": "at most", "never falls under": "never under", "never rises over": "never over", "no more than": "at most"}.get(m.get_string("w"), m.get_string("w"))), m.get_string("x"), m.get_string("u3")]
	var head := name.substr(0, m.get_start()).strip_edges(); var rest := name.substr(m.get_end())
	if rest.begins_with(" of ") or head.ends_with(" of") or head.ends_with(" a") or head.length() < 3: return {"target": t, "label": name}
	for tail in [" is", " stays", " reads"]: head = head.trim_suffix(tail)
	head += ", peak to peak" if m.get_string("pp") != "" else ""
	return {"target": t, "label": (head + rest).strip_edges(), "head": head, "rest": rest.strip_edges()}

var _spec_sz := 0
## The size of a band: large, stepped down until it and a value of the usual length ("1.188 V") stand on one line.
func _band_size(v: Control, target: String, n: int) -> int:
	var room: float = (v.get_meta("paper") as Control).custom_minimum_size.x - 44.0 - 14.0
	var sz := 54 if n == 1 else (36 if n == 2 else 28)
	if bench.repair_desk != null and n > 1: sz = 28   # a repair's ticket stops above its card
	while sz > 24:
		var f := fs(sz)
		if f_semi.get_string_size(target, HORIZONTAL_ALIGNMENT_LEFT, -1, f).x + f_semi.get_string_size("188.8 mA", HORIZONTAL_ALIGNMENT_LEFT, -1, f).x + f * 0.9 + 24.0 <= room: break
		sz -= 2
	return sz

## One check of the job. The target is what is read first: its mark, the band in large type, the measured value beside it at the right in
## the same size (green or red once tested), and one line above that says what is measured. With three checks or more the type steps down.
var _lean_note := ""
func _text_w(t: String, n: int) -> float: return f_semi.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x

func _spec_lean(v: Control, s: Dictionary, sp: Dictionary) -> void:
	var line := HBoxContainer.new(); line.name = "SpecRow"; line.add_theme_constant_override("separation", 10); v.add_child(line)
	var mark := Mark.new(); mark.name = "SpecMark"; mark.custom_minimum_size = Vector2.ONE * fs(22); mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER; mark.mouse_filter = Control.MOUSE_FILTER_IGNORE; line.add_child(mark)
	var nm := _ink(line, str(sp.head), 18, INK, f_sans, false); nm.name = "SpecName"; nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.tooltip_text = str(s.get("name", "")); nm.mouse_filter = Control.MOUSE_FILTER_PASS
	var tg := _lab(line, nb_units(str(sp.target)), 19, INK_DIM, f_sans); tg.name = "SpecTarget"
	var val := _lab(line, "", 23, INK, f_semi); val.name = "SpecValue"; val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; val.custom_minimum_size = Vector2(_text_w("18.8 mA", fs(23)), 0); val.visible = false
	var where := Label.new(); where.visible = false; line.add_child(where)
	val.set_meta("words", str(s.get("name", "")).to_lower())
	_spec_vals[str(s.id)] = [mark, val, where]

## A repair with many checks (R-6 has five): the words at the left over as many lines as they need, the band and the value at the right.
func _spec_pair(v: Control, s: Dictionary, sp: Dictionary, n: int) -> void:
	var line := HBoxContainer.new(); line.name = "SpecRow"; line.add_theme_constant_override("separation", 10); v.add_child(line)
	var mark := Mark.new(); mark.name = "SpecMark"; mark.custom_minimum_size = Vector2.ONE * fs(20); mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; mark.mouse_filter = Control.MOUSE_FILTER_IGNORE; line.add_child(mark)
	var nm := _lab(line, nb_units(str(sp.label)), 17 if n >= 3 else 20, INK, f_sans, true); nm.name = "SpecName"; nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nm.add_theme_constant_override("line_spacing", 0)
	nm.tooltip_text = str(s.get("name", "")); nm.mouse_filter = Control.MOUSE_FILTER_PASS
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", -2); line.add_child(col)
	var tg := _lab(col, nb_units(str(sp.target)) if str(sp.label) != str(s.get("name", "")) else "", 18, INK, f_semi); tg.name = "SpecTarget"; tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; tg.visible = tg.text != ""
	var val := _lab(col, "", 19, INK, f_semi); val.name = "SpecValue"; val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; val.visible = false
	var where := Label.new(); where.visible = false; line.add_child(where)
	val.set_meta("words", str(s.get("name", "")).to_lower())
	_spec_vals[str(s.id)] = [mark, val, where]

func _spec_unit(s: Dictionary) -> String:
	var g = bench.backend.card.get("gauge", null)
	if str(s.get("unit", "")) == "" and g is Dictionary and str(g.get("spec", "")) == str(s.get("id", "")): return str(g.get("unit", ""))
	return str(s.get("unit", ""))

func _spec_row(v: Control, s: Dictionary, sp: Dictionary, n: int) -> void:
	var name := _short(str(s.get("id", "")), str(s.get("name", "")))
	var col := VBoxContainer.new(); col.name = "SpecRow"; col.add_theme_constant_override("separation", 0); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(col)
	var nm := _ink(col, str(sp.label), 18, INK_DIM if sp.target != "" else INK, f_sans, true); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nm.name = "SpecName"
	nm.tooltip_text = name; nm.mouse_filter = Control.MOUSE_FILTER_PASS   # the engine's whole sentence
	var line := HBoxContainer.new(); line.add_theme_constant_override("separation", 10); col.add_child(line)
	var sz := _spec_sz
	var mark := Mark.new(); mark.name = "SpecMark"; mark.custom_minimum_size = Vector2.ONE * fs(sz) * 0.86; mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER; mark.mouse_filter = Control.MOUSE_FILTER_IGNORE; line.add_child(mark)
	var tg := _lab(line, nb_units(str(sp.target)), sz, INK, f_semi); tg.name = "SpecTarget"; tg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var val := _lab(line, "", sz, INK, f_semi); val.name = "SpecValue"; val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.visible = false   # shown once there is a value (a "—" placeholder read as a stray dash and cost a line per check: Q9)
	var where := _ink(col, "", 16, INK_DIM, f_sans, false); where.name = "SpecWhere"; where.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; where.visible = false
	val.set_meta("words", name.to_lower())   # a row that names its test itself ("Fan with pin low") does not say it twice
	_spec_vals[str(s.id)] = [mark, val, where]

var show_details := false   ## the ticket's second-rank lines (the money, the stakes, what the bench does by itself) are open

func _job_card() -> void:
	var t: Dictionary = bench.backend.ticket
	if bench.mode == "free" and str(bench.testbed_device) != "":
		_testbed_card(); return
	if bench.mode == "free":
		var fv := _paper(Vector2(30 + _sl(), 26 + _st()), TICKET_W)
		_ink(fv, "Free bench", 17, RED_INK, f_type, false)
		_ink(fv, "Open testbed", 28, INK, f_semi, false)
		_ink(fv, "Any part from the sorting box. OUTPUT on the supply powers the board.", 17, INK_DIM, f_sans)
		# one line a build: its name, then the two things to do with it (two rows of three keys read as six things)
		for i in 3:
			var slot := i + 1
			var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); fv.add_child(row)
			var nm := _ink(row, "Build %d" % slot, 18, INK if bench.has_build(slot) else INK_DIM, f_semi, false); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ghost(row, "Save %d" % slot, func(): bench.save_build(slot), true)
			var k := _ghost(row, "Load %d" % slot, func(): bench.load_build(slot), true)
			k.disabled = not bench.has_build(slot)
		if bench.note != "": _ink(fv, bench.note, 17, INK_NOTE, f_sans)
		return
	var done: bool = bench.backend.passed and not bench.handed and bench.mode == "job" and not bench.case_closed()
	_card_cap = 450.0 if (done or not bench.last_failure.is_empty()) else 0.0   # audit A3: the result card is at most 450 px tall; the rest scrolls
	var v := _paper(Vector2(30 + _sl(), 26 + _st()), TICKET_W)
	_card_cap = 0.0
	var head := HBoxContainer.new(); v.add_child(head)
	var kind_word := "Exam" if bool(t.get("eb", false)) else ("Repair" if bool(bench.backend.bench_q.get("fault", false)) else "Job")   # H49: every ticket was headed "Repair ticket"
	var phone: bool = BenchMobile.form() == "phone" and not bench.case_closed() and not bench.handed   # a phone's ticket: one heading line, the check, what the bench said; the customer's words and the fixed parts wait in Details
	# a repair has its own card under the ticket: its ticket is as short as a phone's (one heading line)
	var desk: bool = bench.repair_desk != null and not bench.case_closed() and not bench.handed and not done
	if desk: phone = true
	var h1 := _ink(head, "%s ticket %s" % [kind_word, str(t.get("id", ""))] if not phone else str(t.get("title", "")).trim_prefix("Exam: "), 17 if not phone else 28, RED_INK if not phone else INK, f_type if not phone else f_semi, false); h1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not done and not bench.handed: _ink(head, str(t.get("price_text", "")), 17, INK, f_type, false)   # a result shows what was paid instead of the fee
	# a phone's screen is a third of the ticket's design height: the ticket folds to its heading and back, so the bench can be seen whole
	# (a tab on the ticket's right edge, so the heading keeps its one line)
	var can_fold: bool = BenchMobile.form() == "phone" and not bench.case_closed() and not bench.handed and not bench.backend.safety_pending()
	if can_fold:
		var tab := BoxContainer.new(); tab.name = "FoldTab"; _root.add_child(tab)
		var paper: Control = v.get_meta("paper")
		tab.position = paper.position + Vector2(paper.custom_minimum_size.x + 10.0, 6.0)
		tab.vertical = true; tab.add_theme_constant_override("separation", 8)
		_key(tab, "Show" if ticket_folded else "Fold", func(): ticket_folded = not ticket_folded; _rebuild()).name = "FoldKey"
		# interface pass 12-24: the ticket's links took half of a phone's ticket. There they are behind one key beside it, and the ticket is all content
		if not ticket_folded:
			_key(tab, "More", _open_more).name = "MoreKey"
			paper.set_meta("more", true)
	if not phone: _ink(v, str(t.get("title", "")).trim_prefix("Exam: "), 28, INK, f_semi, false)
	if ticket_folded and can_fold:
		if done or not bench.last_failure.is_empty(): _ink(v, "Passed. Show the ticket to hand it back." if done else str(bench.last_failure.get("title", "")), 18, RED_INK, f_semi)
		return
	# the customer's words are read when the device arrives. On the open ticket they give way to a failure, to more than one check, and on a phone
	var quiet_ask: bool = phone or not bench.last_failure.is_empty() or (t.get("specs", []) as Array).size() > 1 or bench.repair_desk != null   # (a repair has its own card under the ticket)
	var primers: bool = bench.has_primers() and not _focus_view() and bench.repair_desk == null and not done
	if _focus_view():
		if not bench.last_failure.is_empty(): _ink(v, str(bench.last_failure.get("title", "")), 18, RED_INK, f_semi)
		_ink(v, "Key 2 returns to the work view.", 15, INK_DIM, f_sans)
		return
	if done:
		pass   # the result card: stamp, the checks with their values, one pay line (below); the customer's words and the problem text are not repeated
	elif bool(t.get("eb", false)) and not bench.case_closed():
		# an exam is a textbook problem: the paper must say the network to predict (Noor could not tell what to build)
		_exam_card(v, t)   # H25: every given is on it, at the top, before Lock in
	elif str(t.get("ask", "")) != "" and not bench.handed and (bench.case_closed() or not quiet_ask):
		_ink(v, "%s: \"%s\"" % [str(t.get("customer", "")), str(t.get("ask", ""))], 21, INK_NOTE, f_hand)
	if bench.case_closed() and not bench.handed:
		_ink(v, bench.arrival_line(), 18, INK, f_sans)
		_key(v, "Open the case", func(): bench.open_case(), "O", true)
		if primers: _link(_links(v), "How it works", func(): bench.show_primers(), true).name = "HowItWorks"
		return
	if bench.handed:
		_pay_figure(v, str(t.get("customer", "")))
		_key(v, "Next job", func(): bench.next_job(), "", true)
		_tool_shelf(v)
		if primers: _link(_links(v), "How it works", func(): bench.show_primers(), true).name = "HowItWorks"
		return
	if bench.backend.safety_pending():
		_ink(v, "Read the safety card before you start.", 18, RED_INK, f_semi); return   # the card itself is the sheet over the bench (_safety_sheet; R-3 has its own)
	if not bench.backend.mains.is_empty() and not bench.backend.passed and not (bench.repair_desk != null and bench.repair_desk.is_crt()):
		_link(_links(v), "Mains safety card", func(): safety_open = true; _rebuild(), true).name = "SafetyLine"   # read: one line at the foot, always in view
	var short := _canvas_h() < 1000.0   # 1280x800 and smaller: the ticket must stop above the bench panels
	if bench.backend.passed:
		# the way out first, where it can never sit under the bench panels (Noor: hidden behind Bench Control at 1280x800)
		# interface pass 12-19: what was paid is the one large figure, the stamp beside it; the sentence that carried it is one dim line
		_pay_figure(v)
		_key(v, "Close up and hand back", func(): bench.hand_back(), "H", true)
		var paid_note: bool = bench.note.begins_with("Bench test passed. Paid") or bench.note.begins_with("Bench test passed again") or bench.note.begins_with("Passed. Paid")   # the figure above says it
		if bench.note != "" and not paid_note: _ink(v, _two_sentences(bench.note), 17, INK_NOTE, f_sans)
		_marked(v)
	var sep := ColorRect.new(); sep.color = Color(0.3, 0.27, 0.22, 0.5); sep.custom_minimum_size = Vector2(0, 2); v.add_child(sep)   # 2 px: 1 px broke into dashes at 1280x800
	var pred_ids := {}
	for pr in t.get("predictions", []) + t.get("answers", []): pred_ids[str(pr.id)] = true
	var shown: Array = []
	for s in t.get("specs", []):
		if pred_ids.has(str(s.get("id", ""))): continue   # predictions have their own boxes on the slip below
		shown.append(s)
	# 4-1: both checks end "at 100 mA, for mains of 207, 230 and 253 V". Words every check shares are said once, under them
	var parts: Array = shown.map(func(s): return spec_parts(_short(str(s.get("id", "")), str(s.get("name", ""))), _spec_unit(s)))
	var same := str(parts[0].get("rest", "")) if parts.size() > 1 else ""
	for sp in parts: if str(sp.get("rest", "")) != same: same = ""
	if same.length() < 4 or same.begins_with(","): same = ""
	# 1-2: four checks with short names stand on one line each (mark, name, target, value); a condition some of them share follows once
	var pair: bool = bench.repair_desk != null and shown.size() >= 3
	var lean: bool = not pair and shown.size() >= 4 and parts.all(func(sp): return sp.has("head") and _text_w(str(sp.head), 20) + _text_w(str(sp.target), 19) < TICKET_W * 0.66)
	pair = pair or (BenchMobile.form() == "phone" and shown.size() >= 2); lean = lean and not pair
	pair = pair or (shown.size() >= 4 and not lean)   # 3-2, 6-5: four checks in long words
	if lean and bench.last_failure.is_empty() and not done:
		var by := {}
		for sp in parts: if str(sp.rest) != "": by[str(sp.rest)] = by.get(str(sp.rest), []) + [str(sp.head)]
		for r: String in by:
			var w := r.trim_prefix(",").strip_edges(); _lean_note = "%s%s." % [w.left(1).to_upper() + w.substr(1), " (%s)" % ", ".join(by[r]) if (by[r] as Array).size() < shown.size() - 1 else ""]
	_spec_sz = 0
	for sp in parts: if str(sp.target) != "": var z := _band_size(v, str(sp.target), shown.size()); _spec_sz = z if _spec_sz == 0 else mini(_spec_sz, z)   # one size for every check of the ticket
	for i in shown.size():
		if pair and same != "": parts[i].label = parts[i].head
		if pair or str(parts[i].target) == "": _spec_pair(v, shown[i], parts[i], shown.size()); continue
		if lean: _spec_lean(v, shown[i], parts[i]); continue
		if same != "": parts[i].label = parts[i].head
		_spec_row(v, shown[i], parts[i], shown.size())
	if _lean_note != "": _ink(v, _lean_note, 17, INK_DIM, f_sans).name = "SpecShared"; _lean_note = ""
	if same != "" and not lean: _ink(v, "%s %s." % ["Both" if shown.size() == 2 else "All", same], 18, INK_DIM, f_sans).name = "SpecShared"
	_failure(v, short)
	if str(t.get("on_board", "")) != "" and not done and not phone and bench.last_failure.is_empty() and bench.repair_desk == null: _ink(v, str(t.on_board), 18, INK_DIM, f_sans)   # 0.7 (Leo): the key values of the fixed parts, at spec size
	_dial_live(v)
	if phone and not desk and bool(t.get("eb", false)) and not bench.backend.predictions_done() and not done: _key(v, "Answer", _open_slip, "", true).name = "AnswerKey"
	else: _predict_slip(v, t)
	if done: return
	# Interface pass 12-19: the ticket's first read is the job, its checks and what the bench last said. The money, the stakes and what
	# the bench does by itself are true all the time and change nothing about the next move, so they wait behind Details (one tap).
	var links := _links(v)
	if primers: _link(links, "How it works", func(): bench.show_primers(), true).name = "HowItWorks"
	if bool(t.get("eb", false)) and not (t.get("figure", {}) as Dictionary if t.get("figure", null) is Dictionary else {}).is_empty(): _link(links, "Drawing", _open_figure, true).name = "DrawingKey"
	if _why_more: _link(links, "Short" if show_why else "Full reason", func(): show_why = not show_why; _rebuild(), true).name = "WhyKey"
	var dk := _link(links, "Less" if show_details else "Details", func(): show_details = not show_details; _rebuild(), true); dk.name = "DetailsKey"
	var dv := VBoxContainer.new(); dv.name = "Details"; dv.add_theme_constant_override("separation", 6); dv.visible = show_details; v.add_child(dv)
	if _desk_note != "": _ink(dv, _desk_note, 17, INK_NOTE, f_sans)
	if quiet_ask and str(t.get("ask", "")) != "" and not bool(t.get("eb", false)): _ink(dv, "%s: \"%s\"" % [str(t.get("customer", "")), str(t.get("ask", ""))], 21, INK_NOTE, f_hand)
	if (phone or not bench.last_failure.is_empty() or bench.repair_desk != null) and str(t.get("on_board", "")) != "": _ink(dv, str(t.on_board), 18, INK_DIM, f_sans)
	# 0.6 (D-money-06): build cost is a score, scored with the stars; it never leaves the wallet, so it is not on the money line
	var pay := str(t.get("pay_text", "")).trim_prefix("fee ")
	_ink(dv, ("Pays %s. Build cost %s." % [pay, str(bench.backend.last_result.get("costText", "$0.00"))]) if pay != "" else "Build cost %s." % str(bench.backend.last_result.get("costText", "$0.00")), 17, INK_DIM, f_sans)
	_ink(dv, "Burnt parts %s   Wallet %s" % [bench.burn_cost_text(), bench.backend.wallet_text], 17, INK_DIM, f_sans)
	# H10: the bench passes a held gauge by itself (EngineBench auto_bench): say so on the ticket, as the repair desk does for its jobs
	if bench.backend.auto_bench and not bool(t.get("eb", false)) and bench.backend.card.get("gauge", null) is Dictionary: _ink(dv, "Checks itself while powered.", 17, INK_DIM, f_sans)
	if bool(bench.backend.bench_q.get("waiting", false)) and not bench.backend.passed:
		# 0.5 stakes: the customer is waiting at the counter; each failed TEST takes some of the tip (0.6: a share of the fee; none on 1-1)
		var left := int(bench.backend.bench_q.get("tipLeft", 0)); var who := str(t.get("customer", "The customer"))
		var step := int(bench.backend.bench_q.get("tipStep", 0))
		var line := "%s is still waiting. The tip is gone; the fee is not." % who
		if left > 0 and step == 0: line = "%s is waiting: a %s tip. \"First job? Take your time.\"" % [who, str(bench.backend.bench_q.get("tipLeftText", ""))]
		elif left > 0: line = "%s is waiting: a %s tip if the next test passes. Each failed test takes %s off." % [who, str(bench.backend.bench_q.get("tipLeftText", "")), str(bench.backend.bench_q.get("tipStepText", ""))]
		_ink(dv, line, 15, INK_DIM, f_sans)
	if _burnt_tip: _ink(dv, "Right-click a burnt part to fit a fresh one of the same rating. Its wires stay. A different rating comes from the parts bin.", 15, INK_DIM, f_sans)
	_dial_buy(dv)
	if int(bench.backend.bench_q.get("burnCost", 0)) > 0:
		# a burn is a rush order: say what it costs, on the ticket, the moment it happens (it is the one stakes line that shows without Details)
		_ink(v, "Each burnt part is a rush order: the part plus %s courier, out of your pay." % str(bench.backend.bench_q.get("rushFeeText", "")), 15, RED_INK, f_sans)
var _why_more := false
var _desk_note := ""
var _burnt_tip := false   ## a part burnt on a tall window: Details carries the long form of the replace tip
## The failure, right under the checks (audit A3: it sat under the stakes lines and ran down over the parts bin).
func _failure(v: VBoxContainer, short: bool) -> void:
	var f: Dictionary = bench.last_failure
	_burnt_tip = false; _desk_note = ""; _why_more = false
	if not f.is_empty() and not bench.backend.passed:
		var sep2 := ColorRect.new(); sep2.color = RED_INK; sep2.custom_minimum_size = Vector2(0, 2); v.add_child(sep2)
		_ink(v, str(f.get("title", "")), 20, RED_INK, f_semi).name = "FailTitle"
		var full := str(f.get("text", ""))
		var cut := full.find(". ")
		_ink(v, full.substr(0, cut + 1) if cut > 0 and cut < full.length() - 2 else full, 17, INK, f_sans).name = "FailText"   # the cause in one sentence; the scope shows the rest
		if cut > 0 and cut < full.length() - 2:
			# 0.7 (Mina, 1-3): the reason ran longer than the paper and pushed it over the parts box. Two sentences, the rest behind a key.
			var why := full.substr(cut + 2).strip_edges()
			var why_head := why.substr(0, why.find(". ") + 1) if why.find(". ") > 0 else why   # one sentence; the rest is one tap away at the foot
			if bench.repair_desk != null and not show_why: _why_more = true
			else: _ink(v, "Why: " + (why if show_why or why_head.length() >= why.length() - 1 else why_head), 15, Color(0.30, 0.28, 0.25), f_sans).name = "FailWhy"
			_why_more = _why_more or why_head.length() < why.length() - 1 or bench.repair_desk != null
		var burnt: bool = not bench.backend.smoked.is_empty() or not bench.backend.arrived_burnt.is_empty()
		# 0.7 (Mina): only when a part burnt. Interface pass 12-19: the how is one line; the rest of it (the rating, the wires) is in Details
		_burnt_tip = burnt and not short
		if burnt: _ink(v, "Right-click the burnt part to fit a fresh one.", 16, INK_DIM, f_sans).name = "BurntHow"
	elif bench.note != "" and not bench.backend.passed and not (bench.note.begins_with("Exam rig open") and bool(bench.backend.ticket.get("eb", false))):   # (the slip under it says the same)
		var nt := _two_sentences(bench.note)
		if bench.repair_desk != null and (bench.backend.ticket.get("specs", []) as Array).size() >= 3 and bench.note != _refusal: _desk_note = nt; return   # many checks: the note waits in Details
		if bench.repair_desk != null and bench.note != _refusal: nt = nt.substr(0, nt.find(". ") + 1) if nt.find(". ") > 0 else nt   # a repair's ticket stops above its card: one sentence; a refusal stays whole
		_ink(v, nt, 17, Color(0.14, 0.20, 0.42), f_sans).name = "NoteLine"
	if not f.is_empty() and not bench.backend.passed and bench.note != "" and bench.note == _refusal and not str(f.get("text", "")).begins_with(bench.note.left(30)):
		_ink(v, _two_sentences(bench.note), 17, Color(0.14, 0.20, 0.42), f_sans).name = "NoteLine"   # H52: this click's answer, under the last failure it would otherwise hide behind

## "SIMULATED MAINS: DO NOT TRY THIS AT HOME" -> "Simulated mains: do not try this at home" (only an all-caps line is changed).
static func _sentence(t: String) -> String:
	if t != t.to_upper() or t.length() < 2: return t
	return t.substr(0, 1) + t.substr(1).to_lower()

## 4-1, R-6 (D-bench-ch45): the engine's safety card. Power and the bench stay off until its key is pressed (the engine's readSafety); the
## words are the engine's (ticketCard().mains), every one of them. Interface pass 12-23: it was a scroll box inside the ticket with its key
## below the fold. It is now one step: a sheet in the middle of the screen, whole, with one key. Once read it is one line on the ticket
## that opens the same sheet again.
var safety_open := false   ## the read card is open again
func _safety_due() -> bool:
	return bench.mode == "job" and not bench.handed and not bench.case_closed() and bench.backend.safety_pending() and not (bench.repair_desk != null and bench.repair_desk.is_crt())

func _safety_sheet() -> void:
	var m: Dictionary = bench.backend.mains
	var due := _safety_due()
	if m.is_empty() or not (due or (safety_open and bench.mode == "job")): safety_open = false; return
	var v := _sheet("Safety", 880.0, PAPER)
	_lab(v, _sentence(str(m.get("ribbon", ""))).left(1).to_upper() + _sentence(str(m.get("ribbon", ""))).substr(1), 19, RED_INK, f_type, true)
	_lab(v, str(m.get("title", "")), 36, RED_INK, f_semi, true)
	for ln in m.get("lines", []): _lab(v, nb_units(str(ln)), 22, INK, f_sans, true)
	if due and bench.note.begins_with("Read the safety card"): _lab(v, bench.note, 20, RED_INK, f_semi, true)
	var k: Button
	if due: k = _key(v, str(m.get("button", "I have read it")), func(): bench.read_safety(), "", true)
	else: k = _key(v, "Close", close_sheet, "Esc", true)
	k.name = "SafetyKey"; set_fs(k, 22); k.custom_minimum_size.y = maxf(k.custom_minimum_size.y, 60.0)
	k.call_deferred("grab_focus")

## A sheet of paper over the dimmed bench. `nm` names it ("Safety", "Figure"); close_sheet takes away the one the player opened.
func _sheet(nm: String, w: float, paper: Color) -> VBoxContainer:
	_fonts2()
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.60); dim.mouse_filter = Control.MOUSE_FILTER_STOP; dim.name = nm + "Dim"; dim.z_index = 18
	_root.add_child(dim); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vs := get_viewport().get_visible_rect().size
	var pc := PanelContainer.new(); pc.name = nm + "Sheet"; pc.z_index = 19
	var sb := StyleBoxFlat.new(); sb.bg_color = paper; sb.set_corner_radius_all(3); sb.border_width_top = 14; sb.border_color = RED_INK
	sb.shadow_color = Color(0, 0, 0, 0.55); sb.shadow_size = 18; sb.shadow_offset = Vector2(4, 8)
	sb.content_margin_left = 40; sb.content_margin_right = 40; sb.content_margin_top = 26; sb.content_margin_bottom = 32
	pc.add_theme_stylebox_override("panel", sb); pc.custom_minimum_size = Vector2(minf(w * float(fs(21)) / 21.0, vs.x - _sl() - _sr() - 48.0), 0); _root.add_child(pc)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); pc.add_child(v)
	_centre.call_deferred(pc)
	v.minimum_size_changed.connect(func(): _centre.call_deferred(pc))   # wrapped text is measured at no width first: placed again once it is laid out
	return v

## A phone's More: the links of the ticket's foot, one line each, on a sheet.
func _open_more() -> void:
	var card := _root.get_node_or_null("TicketCard")
	if card == null: return
	var v := _sheet("Figure", 560.0, PAPER)
	_lab(v, str(bench.backend.ticket.get("title", "")).trim_prefix("Exam: "), 30, INK, f_semi, true)
	var list := VBoxContainer.new(); list.add_theme_constant_override("separation", 0); v.add_child(list)
	for b in (card.get_meta("foot") as Control).get_children():
		var go: Button = b
		_prow(list, {"Details": "Money and details", "Less": "Hide the details"}.get(go.text, go.text), "", func(): close_sheet(); go.pressed.emit()).name = "More" + str(go.name)
	_key(v, "Close", close_sheet, "", true).name = "FigureClose"

## A phone's exam slip: the boxes stand on a sheet of their own, over the system's keyboard; the ticket has the givens and one key.
var _slip_up := false
func _open_slip() -> void:
	_slip_up = true
	var v := _sheet("Figure", 700.0, PAPER)
	_predict_slip(v, bench.backend.ticket)
	_ghost(v, "Back to the bench", close_sheet, true)
	var pc := _root.get_node("FigureSheet") as Control
	pc.position.y = _st() + 8.0

## Esc and Android's Back: the sheet the player opened goes. (The unread safety card has its own key and stays.) True when one was up.
func close_sheet() -> bool:
	if safety_open: safety_open = false; _rebuild(); return true
	var up := _root.get_node_or_null("FigureSheet") if _root != null and is_instance_valid(_root) else null
	_figure_up = false; _slip_up = false
	if up == null: return false
	for nm in ["FigureSheet", "FigureDim"]: var n := _root.get_node_or_null(nm); if n != null: _root.remove_child(n); n.queue_free()
	return true

func _input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B):
		if close_sheet(): get_viewport().set_input_as_handled()

## 0.6 condition dial: on a ticket the bench tests in more than one condition, the paper offers the dial (bought once with the
## wallet) and, once owned, one key per condition for the live bench. The formal TEST still runs every condition.
## 0.7 tool ladder (D-tools-07, Dagny): after a job is paid, the next tools on the shelf, with what each one shows and its price.
## Too little money: the key is greyed and still says the price.
func _tool_shelf(v: VBoxContainer) -> void:
	var left: Array = bench.tools().filter(func(t): return not bool(t.owned))
	if left.is_empty(): return
	var sep := ColorRect.new(); sep.color = Color(0.3, 0.27, 0.22, 0.5); sep.custom_minimum_size = Vector2(0, 2); v.add_child(sep)
	var hd := HBoxContainer.new(); v.add_child(hd)
	_ink(hd, "Bench tools", 17, INK_DIM, f_semi, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ink(hd, "Wallet %s" % bench.backend.wallet_text, 17, INK_DIM, f_type, false)
	for t in left.slice(0, 2):
		var id := str(t.id)
		var k := _ghost(v, "Buy the %s  %s" % [str(t.name).to_lower(), str(t.priceText)], func(): bench.buy_tool(id), true)
		k.disabled = bench.backend.wallet_minor < int(t.price)
		_ink(v, str(t.what), 16, INK_DIM, f_sans)   # what the tool shows, whole: it is what the money buys (look2_tools_flow reads it)

## The condition dial once it is owned: one key per condition for the live bench, on the ticket's first read (it changes what the bench shows).
func _dial_live(v: VBoxContainer) -> void:
	var d = bench.backend.bench_q.get("dial", null)
	if not (d is Dictionary) or (d.get("conds", []) as Array).size() < 2 or bench.backend.passed or not bool(d.get("owned", false)): return
	var row := HFlowContainer.new(); row.add_theme_constant_override("h_separation", 8); row.add_theme_constant_override("v_separation", 6); v.add_child(row)
	var ll := _ink(row, "Live", 17, INK_DIM, f_semi, false); ll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var live := str(d.get("live", ""))
	for c in d.conds:
		var cid := str(c.id)
		_ghost(row, str(c.label), func(): bench.set_condition(cid), true, live == cid or (live == "" and cid == str(d.conds[0].id)))

## The dial while it is not owned: an offer, with the money, behind Details.
func _dial_buy(v: Control) -> void:
	var d = bench.backend.bench_q.get("dial", null)
	if not (d is Dictionary) or (d.get("conds", []) as Array).size() < 2 or bench.backend.passed or bool(d.get("owned", false)): return
	var k := _ghost(v, "Buy the condition dial  %s" % str(d.get("priceText", "")), func(): bench.buy_dial(), true)
	k.disabled = int(d.get("wallet", 0)) < int(d.get("price", 0))
	_ink(v, "The test runs %d conditions. The dial runs the live bench in each, before you test." % (d.conds as Array).size(), 15, INK_DIM, f_sans)

## An exam, marked on the ticket (it lived only in the classic stall): your numbers against the bench, the stars, and the
## worked answer behind one key, so the ticket stays short until asked.
var show_working := false
var show_why := false   ## 0.7: the failure's full reason, folded to two sentences by default
func _marked(v: Control) -> void:
	var d = bench.backend.last_result.get("debrief", null)
	if not (d is Dictionary) or not bool(bench.backend.ticket.get("eb", false)): return
	_ink(v, "Marked", 18, RED_INK, f_semi)
	for row in d.get("rows", []):
		var okr: bool = bool(row.get("ok", false))
		_ink(v, "%s: you said %s, measured %s %s (%s%.1f %% off)" % [str(row.name).trim_prefix("Your prediction: "), EngineBench._g(float(row.entered), 4), EngineBench._g(float(row.truth), 4), str(row.unit), "+" if float(row.gapPct) > 0.0 else "", float(row.gapPct)], 15, Color(0.11, 0.45, 0.22) if okr else RED_INK, f_sans)
	if str(d.get("starsText", "")) != "": _ink(v, str(d.starsText), 15, INK, f_sans)
	# H25: the way to sit the exam again is one click here (it was only in the classic desk): it clears the predictions, the board stays
	if bool(d.get("retry", false)):
		_ink(v, "Wrote the wrong numbers? Try again clears your answers. Your build stays.", 15, INK, f_sans)
		var rb := _ghost(v, "Try again", func(): bench.retry_exam(), true); rb.name = "TryAgain"
	_link(v, "Hide the working" if show_working else "Show the working", func(): show_working = not show_working; _rebuild(), true)
	if show_working:
		if str(d.get("equation", "")) != "": _ink(v, str(d.equation), 15, INK, f_type)
		for ln in d.get("working", []): _ink(v, str(ln), 15, INK, f_sans)
		if str(d.get("answer", "")) != "": _ink(v, str(d.answer), 17, Color(0.11, 0.45, 0.22), f_type)

## Exam tickets: predict first. One field per prediction on the paper ticket; "Lock in" sends them to the engine, and the band
## and the test cell's volts stay hidden until every one is in (Noor could not find where to answer 1-5).
var _drafts := {}   ## "ticket|prediction" -> what is typed in its box and not locked in
## What a prediction asks, without the words its unit already says: "Your prediction: V(A), in volts" -> "V(A)", "Zener power with no load (mW)" -> "Zener power with no load".
static var _re_unit: RegEx
static func _asked(pr: Dictionary) -> String:
	var n := str(pr.get("name", "")).trim_prefix("Your prediction: ")
	if str(pr.get("unit", "")) != "":
		if _re_unit == null: _re_unit = RegEx.create_from_string(", in (?:volts|amps)|\\s\\((?:V|mA|A|mW|ohm|µC|mJ|volts|microamps|milliamps)\\)$")
		n = _re_unit.sub(n, "", true)
	return n.left(1).to_upper() + n.substr(1)

func _predict_slip(v: Control, t: Dictionary) -> void:
	var preds: Array = t.get("predictions", []) + t.get("answers", [])
	if preds.is_empty(): return
	var open := false
	for pr in preds: if pr.get("entered", null) == null: open = true
	var answers: Array = t.get("answers", [])
	if not open:
		_ink(v, "You said", 17, RED_INK, f_semi)
		for pr in t.get("predictions", []):
			var lr := HBoxContainer.new(); lr.add_theme_constant_override("separation", 10); v.add_child(lr)
			_ink(lr, _asked(pr), 18, INK_DIM, f_sans).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_ink(lr, "%s %s" % [str(pr.entered), str(pr.get("unit", ""))], 22, INK_NOTE, f_semi, false)
		# H1: a worked-out answer (2-2, the distance) stays open to change, so a wrong one never means a rebuild. A prediction stays locked.
		if answers.is_empty(): return
		preds = answers
	else:
		var fh := HBoxContainer.new(); fh.add_theme_constant_override("separation", 10); v.add_child(fh)
		_ink(fh, "Find", 24, RED_INK, f_semi, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ink(fh, "before you build", 17, INK_DIM, f_sans, false).size_flags_vertical = Control.SIZE_SHRINK_END
	var fields: Array = []
	for pr in preds:
		# one line an unknown: what is asked, its box, the unit
		var fr := HBoxContainer.new(); fr.name = "AskRow"; fr.add_theme_constant_override("separation", 10); v.add_child(fr)
		var ql := _lab(fr, nb_units(_asked(pr)), 21, INK, f_semi, true); ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ql.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var le := LineEdit.new(); le.placeholder_text = "?"; le.alignment = HORIZONTAL_ALIGNMENT_CENTER; le.tooltip_text = "A number in %s" % str(pr.get("unit", "")) if str(pr.get("unit", "")) != "" else "A number"
		le.add_theme_font_override("font", f_semi); set_fs(le, 24); le.custom_minimum_size = Vector2(float(fs(24)) * 4.8, BenchMobile.TARGET_DP * BenchMobile.dp() if _touch() else 0.0); le.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		le.add_theme_color_override("font_color", INK); le.add_theme_color_override("font_placeholder_color", Color(0.45, 0.41, 0.35))
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(1.0, 0.99, 0.95); sb.border_color = Color(0.25, 0.22, 0.18); sb.set_border_width_all(2); sb.set_corner_radius_all(4); sb.set_content_margin_all(3)
		var sf := sb.duplicate() as StyleBoxFlat; sf.border_color = Color(0.78, 0.48, 0.08); sf.set_border_width_all(3)
		le.add_theme_stylebox_override("normal", sb); le.add_theme_stylebox_override("focus", sf)
		le.gui_input.connect(func(ev: InputEvent): if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: le.release_focus(); le.accept_event())
		# what was typed survives a rebuild (a hover over the bench builds the ticket again)
		var dk := "%s|%s" % [str(t.get("id", "")), str(pr.id)]
		if pr.get("entered", null) != null: le.text = str(pr.entered)
		elif _drafts.has(dk): le.text = str(_drafts[dk])
		le.text_changed.connect(func(tx: String): _drafts[dk] = tx)
		fr.add_child(le); fields.append([str(pr.id), le])
		_ink(fr, str(pr.get("unit", "")), 19, INK_DIM, f_sans, false).custom_minimum_size = Vector2(float(fs(19)) * 2.6, 0)
	if open and answers.is_empty(): _ink(v, "Once locked in, you cannot change them.", 16, INK_DIM, f_sans).name = "LockNote"   # H25
	var pairs := func() -> Array: return fields.map(func(fl): return [fl[0], (fl[1] as LineEdit).text])
	var lock := func() -> void:
		var was: Dictionary = _drafts; _drafts = {}   # they are the engine's now (a refused one is shown again from what was typed)
		var vals: Array = pairs.call()
		for vl in vals: if not str(vl[1]).strip_edges().replace(",", ".").is_valid_float(): _drafts = was; break
		bench.lock_predictions(vals)
	if open and answers.is_empty():
		# H25: an exam's predictions cannot be changed once locked, so Lock in asks once (the fields keep what was typed: no rebuild)
		var ask := VBoxContainer.new(); ask.name = "LockAsk"; ask.visible = false; v.add_child(ask)
		_ink(ask, "Lock in these answers? You cannot change them.", 17, RED_INK, f_semi)
		var arow := HBoxContainer.new(); arow.add_theme_constant_override("separation", 8); ask.add_child(arow)
		var first := _key(v, "Lock in", func() -> void: pass, "", true); first.name = "LockIn"
		var yes := _key(arow, "Lock in", lock, "", true); yes.name = "LockYes"
		var no := _ghost(arow, "Keep editing", func() -> void: ask.visible = false; first.visible = true, true); no.name = "LockNo"
		var want := func() -> void:
			if bench.predictions_valid(pairs.call()): ask.visible = true; first.visible = false
		first.pressed.connect(want)
		for fl in fields: (fl[1] as LineEdit).text_submitted.connect(func(_tx): want.call())
		v.move_child(ask, first.get_index() + 1)
	else:
		for fl in fields: (fl[1] as LineEdit).text_submitted.connect(func(_tx): lock.call())
		_key(v, "Lock in" if open else "Change answer", lock, "", true)
	# H22 (hand play 12-06, 4-5, 5-1, 5-5): the first field took the focus by itself and swallowed the view keys. A field takes it when it is clicked.

func _control_plate(pos: Vector2, above: Control) -> void:
	var cv := _plate(pos, "Bench control")
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10); cv.add_child(row)
	var lamp := Lamp.new(); lamp.on = bench.backend.powered; lamp.custom_minimum_size = Vector2(22, 22); lamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER; row.add_child(lamp)
	_key(row, "Power", func(): bench.toggle_power(), "Space", false, bench.backend.powered)
	if bench.mode == "job": _key(row, "Bench test", func(): bench.run_test(), "Enter", true)
	for sl in bench.backend.selectors:
		var seg := HBoxContainer.new(); seg.add_theme_constant_override("separation", 4); cv.add_child(seg)
		_eng(seg, _sentence(str(sl.get("label", sl.id))), 14).custom_minimum_size = Vector2(70, 0)
		var opts: Array = sl.options
		for i in opts.size():
			var idx := i; var sid := str(sl.id)
			_key(seg, str(opts[i]), func(): bench.set_selector(sid, idx), "", false, int(sl.get("index", 0)) == i)
	_readout = _lcd(cv, "", 20)
	_meter = _lcd(cv, "", 20, Color(0.62, 0.95, 0.66))
	var pc: Control = cv.get_parent()
	pc.position.y = _canvas_h() - 16.0 - pc.get_combined_minimum_size().y   # bottom left, beside the tool rail; never under the ticket's wrapped text
	_ctl_plate = pc

class Lamp extends Control:
	var on := false
	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 10.0, Color(0.05, 0.05, 0.05))
		draw_circle(c, 7.5, Color(1.0, 0.25, 0.12) if on else Color(0.25, 0.08, 0.06))
		if on: draw_circle(c, 11.0, Color(1.0, 0.3, 0.1, 0.25))

func _short(id: String, name: String) -> String:
	match id:
		"fanhi": return "Fan with pin high  ≥ 11.0 V"
		"fanlo": return "Fan with pin low  ≤ 0.5 V"
		"ipin": return "Pin current  ≤ 20 mA"
	return name

var _fam_idx := {}          ## family key -> selected value index
var _tray_name: Label

## The part tray: a row of small 3D renders on a faceplate, each tile labelled with its name and value; arrows step values.
func _drawer() -> void:
	if bench.mode == "job" and (bench.case_closed() or bench.handed): return
	var fams: Array = bench.tray_families()
	var v := _plate(Vector2(560, 0), "")
	var pc: Control = v.get_parent()
	_tray_name = _eng(v, "Parts tray: pick one, click a pad.  R turns it.", 14)
	var sc := ScrollContainer.new(); sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.custom_minimum_size = Vector2(minf(1240.0, fams.size() * 138.0 + 8.0), 70.0 + fs(15) * 2.9); v.add_child(sc)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); sc.add_child(row)
	for f in fams:
		var items: Array = f.items
		var key := str(items[0].partId) + "|" + str(items[0].variant)
		var idx: int = clampi(int(_fam_idx.get(key, _default_idx(items))), 0, items.size() - 1)
		var it: Dictionary = items[idx]
		var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 0); row.add_child(col)
		var b := Button.new(); b.custom_minimum_size = Vector2(130, 70); b.focus_mode = Control.FOCUS_ALL
		b.icon = bench.part_icon(it); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var active: bool = bench.tool == "place" and str(bench.place_item.get("partId", "")) == str(it.partId) and str(bench.place_item.get("value", "")) == str(it.value)
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.30, 0.24, 0.13) if active else (Color(0.07, 0.075, 0.08) if st != "hover" else Color(0.12, 0.125, 0.13))
			if st == "focus": sb.draw_center = false; sb.border_color = AMBER; sb.border_width_bottom = 2; sb.border_width_top = 2; sb.border_width_left = 2; sb.border_width_right = 2
			else: sb.border_width_top = 2; sb.border_color = Color(0, 0, 0)   # a recessed bin
			for k in ["corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]: sb.set(k, 4)
			sb.content_margin_left = 4; sb.content_margin_right = 4; sb.content_margin_top = 2; sb.content_margin_bottom = 2
			b.add_theme_stylebox_override(st, sb)
		var desc := "%s   %s   %s" % [str(f.name), str(it.label).get_slice("  ", 0) if it.value != null else "", str(it.get("price_text", ""))]
		b.tooltip_text = desc
		b.mouse_entered.connect(func(): if is_instance_valid(_tray_name): _tray_name.text = desc.to_upper())
		b.focus_entered.connect(func(): if is_instance_valid(_tray_name): _tray_name.text = desc.to_upper())
		var pick: Dictionary = it
		b.pressed.connect(func(): bench.pick_part(pick))
		col.add_child(b)
		var tname := _tile_name(str(f.name), str(it.partId))
		var vr := str(it.get("variant", ""))
		if str(it.partId).begins_with("res") and vr.ends_with("W"): tname += " " + {"0.25W": "¼ W", "0.5W": "½ W"}.get(vr, vr.trim_suffix("W") + " W")   # two 47 Ω tiles were told apart only by the schematic
		var nm := _lab(col, tname, 15, TXT, f_semi); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nm.custom_minimum_size = Vector2(130, 0); nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # wraps instead of clipping ("esistor ¼ W")
		var under := HBoxContainer.new(); under.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_child(under)
		var val_txt := str(it.label).get_slice("  ", 0).replace(" ", "") if it.value != null else str(it.get("price_text", ""))
		if items.size() > 1:
			var k2 := key; var n := items.size()
			var prev := Button.new(); prev.text = "‹"; prev.flat = true; prev.focus_mode = Control.FOCUS_NONE; set_fs(prev, 18)
			prev.pressed.connect(func(): _fam_step(k2, items, posmod(idx - 1, n)))
			var nx := Button.new(); nx.text = "›"; nx.flat = true; nx.focus_mode = Control.FOCUS_NONE; set_fs(nx, 18)
			nx.pressed.connect(func(): _fam_step(k2, items, posmod(idx + 1, n)))
			under.add_child(prev); _lab(under, val_txt, 15, AMBER, f_mono); under.add_child(nx)
		else:
			_lab(under, val_txt, 15, Color(0.70, 0.72, 0.75), f_mono)
	pc.position.x = (1920 - pc.get_combined_minimum_size().x) * 0.5
	pc.position.y = _canvas_h() - 118.0 - pc.get_combined_minimum_size().y

## The tray arrows step a family's value. If a part of that family is in hand, the part in hand changes too: the tile showed
## 2 Ω while a click placed the 6 Ω picked earlier (Noor, 1-5).
func _fam_step(k: String, items: Array, i: int) -> void:
	_fam_idx[k] = i
	var held: Dictionary = bench.place_item if bench.tool == "place" else {}
	if not held.is_empty() and str(held.get("partId", "")) == str(items[i].partId): bench.pick_part(items[i])
	_rebuild()

## A short tile name that fits under a 130 px tile: the part number for semiconductors, the family word otherwise.
func _tile_name(fam: String, pid: String) -> String:
	var up := pid.to_upper()
	for pre in ["2N", "1N", "BC", "TIP", "IRL", "IRF", "LM", "NE", "BZX"]:
		if up.begins_with(pre): return up.get_slice("-", 0)
	if pid.begins_with("led-"): return "LED " + pid.get_slice("-", 1)
	if pid == "bat-spring": return "Spring, %s" % fam.get_slice(" ", fam.get_slice_count(" ") - 1)   # the family name ends in the metal: "Battery spring contact steel"
	if pid.begins_with("res-ww"): return "Wirewound"
	if pid.begins_with("res-"): return "Resistor"
	if pid.begins_with("cap-el"): return "Electrolytic"
	if pid.begins_with("cap-"): return "Capacitor"
	return fam.get_slice(" ", 0).substr(0, 12)

func _default_idx(items: Array) -> int:
	for i in items.size(): if str(items[i].label).begins_with("220 "): return i
	return items.size() / 2

## SI value text with 3 significant digits: 0.000072 V -> "72.0 µV", 0.0171478 A -> "17.1 mA".
static func si(v: float, unit: String, extra := 0) -> String:
	var a := absf(v)
	for e in [[1e3, "k"], [1.0, ""], [1e-3, "m"], [1e-6, "µ"]]:
		if a >= float(e[0]) * 0.9995 or e[1] == "µ":
			var x := v / float(e[0])
			var d := (2 if absf(x) < 10.0 else (1 if absf(x) < 100.0 else 0)) + extra
			return "%s %s%s" % [String.num(x, d), e[1], unit]
	return "%s %s" % [String.num(v, 3 + extra), unit]

## The number a si() text stands for, in base units ("14 mA" -> 0.014).
static func si_value(t: String, unit: String) -> float:
	var parts := t.split(" ", false)
	if parts.is_empty(): return 0.0
	var u := parts[1] if parts.size() > 1 else unit
	var p := u.substr(0, maxi(0, u.length() - unit.length()))
	return float(parts[0]) * float({"k": 1e3, "": 1.0, "m": 1e-3, "µ": 1e-6}.get(p, 1.0))

## The bottom edge the interface stands on: the canvas height, less what a phone's gesture bar or rounded corners cover.
func _canvas_h() -> float: return get_viewport().get_visible_rect().size.y - _sb()

## The gap between the keys of a small plate (the view plate, the touch bar).
const RAIL_GAP := 5.0
var _caps := true   ## a key carries its keyboard legend in a small cap (the rail's own keys are _ikey: theirs is in the tip)
func _tools() -> void:
	if bench.handed: return
	_tools_row()

## A tool's drawing, in the pen of the schematic view: 28 px strokes, no fill. The label under it is one word.
class RailIcon extends Control:
	var kind := ""
	var ink := Color.WHITE
	func _l(pts: Array, w := 2.2) -> void:
		var o := PackedVector2Array(); var k := size.x / 28.0
		for q in pts: o.append(Vector2(q[0], q[1]) * k)
		draw_polyline(o, ink, w * k, true)
	func _c(x: float, y: float, r: float, w := 2.2, from := 0.0, to := TAU) -> void:
		var k := size.x / 28.0; draw_arc(Vector2(x, y) * k, r * k, from, to, 36, ink, w * k, true)
	func _dot(x: float, y: float, r: float) -> void:
		var k := size.x / 28.0; draw_circle(Vector2(x, y) * k, r * k, ink, true, -1.0, true)
	func _draw() -> void:
		match kind:
			"power": _c(14, 15, 9, 2.4, -PI * 0.5 + 0.6, PI * 1.5 - 0.6); _l([[14, 3], [14, 14]], 2.4)
			"test": _c(14, 14, 11); _l([[8.5, 14.5], [12.5, 18.5], [19.5, 10]], 2.6)
			"select": _l([[8, 4], [8, 22], [12.6, 17.8], [15.8, 24.4], [19, 22.8], [15.9, 16.4], [21.6, 15.8], [8, 4]])
			"wire":
				_dot(5, 21, 3); _dot(23, 7, 3)
				var o: Array = []
				for i in 21:
					var t := i / 20.0; o.append([lerpf(5, 23, t), lerpf(21, 7, smoothstep(0.0, 1.0, t)) + sin(t * PI) * 4.0])
				_l(o, 2.4)
			"probe": _l([[4, 24], [10, 18]], 2.0); _l([[8.5, 16.5], [18, 7], [21, 10], [11.5, 19.5], [8.5, 16.5]]); _l([[19.5, 8.5], [24, 4]], 3.0)
			"probe2": _l([[2, 25], [7, 20]], 2.0); _l([[5.5, 18.5], [13, 11], [16, 14], [8.5, 21.5], [5.5, 18.5]]); _l([[14.5, 12.5], [18, 9]], 3.0); _l([[19, 4.5], [21.5, 2.5], [24.5, 4], [24, 7], [19.5, 12], [25.5, 12]], 2.0)
			"meter": _l([[6, 3], [22, 3], [22, 25], [6, 25], [6, 3]]); _l([[9.5, 7], [18.5, 7], [18.5, 11], [9.5, 11], [9.5, 7]], 1.8); _c(14, 18, 3.6, 2.0); _l([[14, 18], [16.4, 15.6]], 2.0)
			"thermal": _c(14, 21, 4.4); _l([[11.4, 17.4], [11.4, 6], [12.4, 4], [14, 3.4], [15.6, 4], [16.6, 6], [16.6, 17.4]]); _l([[14, 20], [14, 10]], 2.4)
			"undo": _l([[10, 5], [4.5, 10.5], [10, 16]]); _l([[4.5, 10.5], [16, 10.5]]); _c(16, 16.2, 5.7, 2.2, -PI * 0.5, PI * 0.5); _l([[16, 21.9], [9, 21.9]])
			"redo": _l([[18, 5], [23.5, 10.5], [18, 16]]); _l([[23.5, 10.5], [12, 10.5]]); _c(12, 16.2, 5.7, 2.2, PI * 0.5, PI * 1.5); _l([[12, 21.9], [19, 21.9]])
			"schematic": _l([[1, 14], [6, 14], [7.6, 8.5], [10.8, 19.5], [14, 8.5], [17.2, 19.5], [20.4, 8.5], [22, 14], [27, 14]])
			"view":
				var up: Array = []; var dn: Array = []
				for i in 17:
					var t := i / 16.0; up.append([lerpf(2, 26, t), 14.0 - sin(t * PI) * 8.0]); dn.append([lerpf(2, 26, t), 14.0 + sin(t * PI) * 8.0])
				_l(up); _l(dn); _c(14, 14, 3.6)
			"menu": _l([[5, 8], [23, 8]]); _l([[5, 14], [23, 14]]); _l([[5, 20], [23, 20]])

## A key of the rail: its drawing over one short word. primary = the amber key, active = the tool in hand (or what is switched on).
func _ikey(parent: Node, text: String, icon: String, cb: Callable, key := "", primary := false, active := false) -> Button:
	_fonts2()
	var b := Button.new(); b.focus_mode = Control.FOCUS_ALL; b.text = text; b.tooltip_text = "%s  (%s)" % [text, key] if key != "" and not _touch() else text
	b.add_theme_font_override("font", f_semi); set_fs(b, 18)
	var f := float(fs(18)); var ic := roundf(maxf(33.0, f * 1.45)); var gap := 3.0
	var tw := f_semi.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(f)).x
	var h := maxf(6.0 + ic + gap + f * 1.25 + 5.0, BenchMobile.TARGET_DP * BenchMobile.dp() if _touch() else 0.0)
	var top := floorf((h - ic - gap - f * 1.25) * 0.5)
	b.custom_minimum_size = Vector2(maxf(tw + 24.0, maxf(92.0, BenchMobile.TARGET_DP * BenchMobile.dp() if _touch() else 0.0)), h)
	var ink := Color(0.10, 0.08, 0.05) if primary else (Color(1.0, 0.80, 0.45) if active else Color(0.86, 0.88, 0.90))
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new(); sb.set_corner_radius_all(6)
		sb.bg_color = Color(0.88, 0.60, 0.20) if primary else (Color(AMBER, 0.15) if active else Color(1, 1, 1, 0.0))
		if st == "hover": sb.bg_color = sb.bg_color.lightened(0.10) if primary else Color(1, 1, 1, 0.08)
		if st == "pressed": sb.bg_color = sb.bg_color.darkened(0.12) if primary else Color(1, 1, 1, 0.15)
		if active and not primary: sb.border_width_bottom = 3; sb.border_color = AMBER
		if st == "focus": sb.draw_center = false; sb.set_border_width_all(2); sb.border_color = Color(1, 0.8, 0.4)
		sb.content_margin_left = 6; sb.content_margin_right = 6; sb.content_margin_top = top + ic + gap; sb.content_margin_bottom = maxf(top - 2.0, 2.0)
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.35))
	var im := RailIcon.new(); im.kind = icon; im.ink = ink; im.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(im)
	im.set_anchors_preset(Control.PRESET_CENTER_TOP); im.offset_left = -ic * 0.5; im.offset_right = ic * 0.5; im.offset_top = top; im.offset_bottom = top + ic
	b.pressed.connect(cb); parent.add_child(b)
	if key != "" and not _touch():
		# the keyboard's letter, on a chip that stands over the rail: on the first job, and while Alt is held (_letters)
		var chip := PanelContainer.new(); chip.name = "Letter"; chip.mouse_filter = Control.MOUSE_FILTER_IGNORE; chip.visible = _letters_on
		var cs := StyleBoxFlat.new(); cs.bg_color = Color(0.06, 0.065, 0.07, 0.88); cs.set_corner_radius_all(4); cs.content_margin_left = 7; cs.content_margin_right = 7; cs.content_margin_top = 1; cs.content_margin_bottom = 2
		chip.add_theme_stylebox_override("panel", cs)
		_lab(chip, key, 16, Color(0.80, 0.82, 0.84), f_mono)
		b.add_child(chip)
		var cw := chip.get_combined_minimum_size()
		chip.position = Vector2((b.custom_minimum_size.x - cw.x) * 0.5, -cw.y - 12.0)
		_letters.append(chip)
	return b

var _letters: Array = []
var _letters_on := false
## The rail's letters show on the very first job until it passes, and on any other while Alt is held.
func _letters_due() -> bool:
	return Input.is_key_pressed(KEY_ALT) or (bench.mode == "job" and bench.ticket_id == "1-1" and not bench.backend.passed and not bench.case_closed())

## A group of the rail: one small plate, its keys in a row.
func _rail_group(parent: Node, nm: String) -> HBoxContainer:
	var p := PanelContainer.new(); p.name = nm
	var sb := StyleBoxFlat.new(); sb.bg_color = PLATE; sb.set_corner_radius_all(9); sb.set_border_width_all(1); sb.border_color = Color(1, 1, 1, 0.07)
	sb.shadow_color = Color(0, 0, 0, 0.45); sb.shadow_size = 10; sb.shadow_offset = Vector2(0, 4); sb.set_content_margin_all(5)
	p.add_theme_stylebox_override("panel", sb); parent.add_child(p)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 3); p.add_child(h)
	return h

## A live setting of the job (4-1: Mains, Load): its name over its choices, on a plate of its own. Only the jobs that have one show it.
func _rail_choice(parent: Node, sl: Dictionary) -> void:
	var h := _rail_group(parent, "Choice_" + str(sl.id))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v)
	var l := _lab(v, _sentence(str(sl.get("label", ""))), 16, Color(0.66, 0.69, 0.72), f_semi); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 3); row.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(row)
	var opts: Array = sl.options
	for i in opts.size():
		var idx := i; var sid := str(sl.id); var on: bool = int(sl.get("index", 0)) == i
		var b := _ghost(row, str(opts[i]), func(): bench.set_selector(sid, idx), false, on)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb := b.get_theme_stylebox(st) as StyleBoxFlat; sb.content_margin_top = 3; sb.content_margin_bottom = 3; sb.content_margin_left = 10; sb.content_margin_right = 10
			if not on and st == "normal": sb.border_color = Color(1, 1, 1, 0.0)   # one outline a cluster: the choice that is set

var _rail_rows := 1

## True while Test is the next thing to press: a job with its case open, not passed, the safety card read, an exam's numbers locked in.
func _test_next() -> bool:
	if bench.mode != "job" or bench.case_closed() or bench.handed or bench.backend.passed or bench.backend.safety_pending(): return false
	if bool(bench.backend.ticket.get("eb", false)) and not bench.backend.predictions_done(): return false
	return bench.repair_desk == null

## Interface pass 12-23: the rail is three plates with air between them, each key a drawing over one word. Bench: Power, Test. Hand: the
## tools. Desk: what is reached for now and then. A job's live settings stand on their own plates between them.
func _tools_row() -> void:
	for n in _rail_nodes: if is_instance_valid(n): n.queue_free()
	_rail_nodes.clear(); _letters.clear(); _letters_on = _letters_due()
	var pc := PanelContainer.new(); pc.name = "Rail"; pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); pc.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(pc)
	_rail_nodes.append(pc)
	var rows := VBoxContainer.new(); rows.add_theme_constant_override("separation", 8); rows.mouse_filter = Control.MOUSE_FILTER_IGNORE; pc.add_child(rows)
	var first := HBoxContainer.new(); rows.add_child(first)
	var bh := _rail_group(first, "RailBench")
	_ikey(bh, "Power", "power", func(): bench.toggle_power(), "Space", false, bench.backend.powered)
	if bench.mode == "job": _ikey(bh, "Test", "test", func(): bench.run_test(), "Enter", _test_next())
	var choices: Array = []
	for sl in bench.backend.selectors:
		if str(sl.id) == "pin": continue   # the pin switch is on the microcontroller board (click it); not a rail key
		if bench.mode == "free" and not Testbed.device(str(bench.testbed_device)).get("board", "").is_empty(): continue   # Sigrid: 5-2's THRESHOLD keys showed on the dimmer
		_rail_choice(first, sl); choices.append(first.get_child(-1))
	var th := _rail_group(first, "RailTools")
	_ikey(th, "Select", "select", func(): bench.esc(), "Esc", false, bench.tool == "select")
	_ikey(th, "Wire", "wire", func(): bench.set_tool("wire"), "W", false, bench.tool == "wire")
	_ikey(th, "Probe", "probe", func(): bench.set_tool("probe"), "P", false, bench.tool == "probe").tooltip_text = "Scope probe  (P)"
	if bench.mode in ["job", "free"] and bench.has_tool("scope-ch2"): _ikey(th, "Scope CH2", "probe2", func(): bench.set_tool("probe2"), "Shift+P", false, bench.tool == "probe2")
	_ikey(th, "Meter", "meter", func(): bench.set_tool("red"), "M", false, bench.tool in ["red", "black"]).tooltip_text = "Meter leads  (M)"
	if bench.mode == "job" and bench.backend.camera_ok: _ikey(th, "Thermal", "thermal", func(): bench.toggle_thermal(), "T", false, bench.thermal)
	var dh := _rail_group(first, "RailDesk")
	_ikey(dh, "Undo", "undo", func(): bench.undo(), "Ctrl+Z")
	if _touch(): _ikey(dh, "Redo", "redo", func(): bench.redo()).disabled = bench.backend.redo_depth <= 0   # Ctrl+Y on a keyboard
	_ikey(dh, "Schematic", "schematic", func(): toggle_schematic(), "Tab", false, schem)
	# the five views are keys 1-5 on a keyboard; the View key opens them by name (a touch screen has no other way to them)
	_ikey(dh, "View", "view", func(): view_menu = not view_menu; _rebuild(), "1-5", false, view_menu).name = "ViewKey"
	_ikey(dh, "Menu", "menu", func(): bench.back_to_title() if not _touch() else bench.set_pause(true))   # a finger slips: on a touch screen Menu pauses and asks
	# one row where it fits. Where it does not, the live settings go to a row above, and on a tall phone the last plate too.
	var vw := get_viewport().get_visible_rect().size.x - _sl() - _sr()
	var avail := vw - 24.0
	var sep := 14.0
	first.add_theme_constant_override("separation", int(sep))
	for r: HBoxContainer in [first]: r.alignment = BoxContainer.ALIGNMENT_CENTER; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail_rows = 1
	var move := func(nodes: Array, at_top: bool) -> void:
		var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_theme_constant_override("separation", int(sep)); rows.add_child(r)
		if at_top: rows.move_child(r, 0)
		for n in nodes: (n as Node).reparent(r, false)
		_rail_rows += 1
	if first.get_combined_minimum_size().x > avail and not choices.is_empty(): move.call(choices, true)
	if first.get_combined_minimum_size().x > avail: move.call([dh.get_parent()], false)
	pc.reset_size()
	var psz := pc.get_combined_minimum_size()
	pc.position = Vector2(_sl() + (vw - psz.x) * 0.5, _canvas_h() - 16.0 - psz.y)
	_rail_h = psz.y
	# the hover tip and the meter reading sit on their own plate above the rail: a long tip used to widen the rail past the
	# window and push Power and Test off the left edge at 1280 x 800 (phase C GPU shot of 2-3)
	var tip: String = bench.hover_tip
	if _touch() and bench.mode in ["job", "free"]:
		# a phone's ticket is folded or far from the hand: what the bench just said (a wire drawn, refused, dropped, an undo) shows
		# on the tip plate for a few seconds, and a begun wire says what it waits for until it ends
		if bench.note != _note_seen:
			_note_seen = bench.note
			_toast_until = Time.get_ticks_msec() + TOAST_MS if bench.note != "" and _note_job == bench.ticket_id else 0
			_note_job = bench.ticket_id
		if tip == "" and bench.wire_from.x >= 0: tip = "Wire from %s: tap the other end" % bench._end_name(bench.wire_from)
		elif tip == "" and _toast_until > 0: tip = _two_sentences(bench.note)
	if tip == "" and bench.backend.dial != "OFF": tip = _meter_tip()
	if tip == "" and bench.thermal: tip = bench.thermal_text()
	var tv := _plate(Vector2.ZERO, "")
	_tip_plate = tv.get_parent(); _rail_nodes.append(_tip_plate)
	tip = BenchMobile.words(tip)
	_tip_label = _eng(tv, tip, 16); _tip_label.add_theme_color_override("font_color", AMBER)   # 0.4.1: a small mirror; the meter's own face carries the reading
	if tip == bench.thermal_text() and bench.thermal: _tip_label.text = tip   # the thermal camera's line in normal case (Sigrid)
	(_tip_plate as Control).visible = tip != ""
	_place_tip()

## The meter's reading as a small line above the rail, only while it has one (audit 11-30: "METER V LEADS NOT PLACED" said nothing).
## 0.7 (audit A5): the meter's own display carries the reading while it is on screen; the chip is for the views where it is not.
func _meter_tip() -> String:
	if bench.meter_display_in_view(): return ""
	var t: String = bench.meter_text()
	if t.contains("leads not placed") or t.begins_with("off"): return ""
	return "Meter  " + t

var _rail_nodes: Array = []
var _tip_plate: Control
var _rail_h := 72.0
func _place_tip() -> void:
	if _tip_plate == null or not is_instance_valid(_tip_plate): return
	_tip_plate.reset_size()
	var sz := _tip_plate.get_combined_minimum_size()
	_tip_plate.position = Vector2((_centre_x() * 2.0 - sz.x) * 0.5, _canvas_h() - 16.0 - _rail_h - (10.0 if not _letters_on else 44.0) - sz.y)
	# on a touch screen what a tap lit is under the middle of the screen, where the hand also is: its name goes to the top edge
	if _touch(): _tip_plate.position = Vector2(clampf(get_viewport().get_visible_rect().size.x - _sr() - 16.0 - sz.x, _sl() + 8.0, INF), _st() + 12.0)
	# 0.6 (Tess saw the pad name once, by accident: it sat at the bottom, far from where she looked): with a wire, lead or probe in
	# hand the name of the pad follows the cursor
	if bench.tool in ["wire", "red", "black", "probe"] and bench.hover_pad.x >= 0 and bench.hover_tip != "":
		var vr := get_viewport().get_visible_rect().size
		var mp := get_global_mouse_position() + Vector2(34, 30)
		if bench.touch != null and bench.touch.aiming(): mp = bench.touch.aim + Vector2(-sz.x * 0.5, -sz.y - 40.0 * BenchMobile.dp())   # above the ring, which is above the finger
		_tip_plate.position = Vector2(clampf(mp.x, 8.0 + _sl(), vr.x - sz.x - 8.0 - _sr()), clampf(mp.y, 8.0 + _st(), _canvas_h() - _rail_h - 24.0 - sz.y))

var _tip_label: Label
func _refresh_live() -> void:
	var b = bench.backend
	if _tip_label and is_instance_valid(_tip_label) and bench.hover_tip == "" and b.dial != "OFF" and _meter_tip() != "":
		_tip_label.text = _meter_tip(); _tip_plate.visible = true; _place_tip()
	elif _tip_label and is_instance_valid(_tip_label) and bench.hover_tip == "" and bench.thermal:
		_tip_label.text = bench.thermal_text(); _tip_plate.visible = true; _place_tip()
	elif _tip_label and is_instance_valid(_tip_label) and bench.hover_tip == "" and _tip_label.text.begins_with("Meter  ") and _tip_plate.visible:
		_tip_label.text = ""; _tip_plate.visible = false   # the meter's own display is on screen now: the chip goes
	if _status and is_instance_valid(_status): _status.text = "Power %s" % ("on" if b.powered else "off")
	if _readout and is_instance_valid(_readout): _readout.text = bench.readout_text()
	if _meter and is_instance_valid(_meter): _meter.text = "Meter  " + bench.meter_text()
	var res: Dictionary = b.last_result
	var specs := {}
	for s in res.get("specs", []): specs[str(s.id)] = s
	var meas: Dictionary = res.get("measured", {})
	var live: Dictionary = bench.live_specs()
	for id in _spec_vals:
		var mark: Mark = _spec_vals[id][0]; var val: Label = _spec_vals[id][1]
		var where_txt := ""
		var txt := str(live.get(id, ""))
		if txt == "" and meas.has(id):
			txt = bench.spec_text(id, float(meas[id]))
			# R10 (11-30): the engine reports the worst condition's value; say which test it is from, so it is not read against the live card
			var m_in: Dictionary = res.get("measuredIn", {})
			if m_in.has(id) and not str(val.get_meta("words", "")).contains(str(m_in[id]).to_lower()): where_txt = "in the %s test" % str(m_in[id])
		var where: Label = _spec_vals[id][2]
		val.text = nb_units(txt); val.visible = txt != ""; where.text = where_txt; where.visible = where_txt != "" and where.has_meta("fs_n")
		if specs.has(id):
			var ok: bool = bool(specs[id].get("pass", false))
			# 0.7 (Mina, 1-3): a row whose words include "rating" also stands for the unnamed ratings check; it showed a green tick on a test that failed on a part's power
			var row_name: String = ""
			for s2 in bench.backend.ticket.get("specs", []): if str(s2.id) == id: row_name = str(s2.get("name", "")).to_lower()
			if row_name.contains("rating"):
				for sid in specs: if (str(specs[sid].get("kind", "")) == "rating" or str(sid) == "ratings") and not bool(specs[sid].get("pass", true)): ok = false
			mark.state = 1 if ok else 2; val.add_theme_color_override("font_color", Color(0.12, 0.45, 0.20) if ok else RED_INK)
		else:
			mark.state = 0; val.add_theme_color_override("font_color", INK)
	var rsig := str(meas.hash()) + str(res.get("specs", []).size()) if not meas.is_empty() else ""
	if rsig != _result_sig:
		_result_sig = rsig
		if rsig != "": _reveal_results.call_deferred()

func _restore_scroll(v: int, job: String) -> void:
	if v <= 0: return
	for i in 3: await get_tree().process_frame
	var sc := _root.find_child("TicketScroll", true, false) as ScrollContainer if _root != null and is_instance_valid(_root) else null
	if sc != null and "%s|%s" % [bench.mode, bench.ticket_id] == job: sc.scroll_vertical = v

## H23 (hand play 12-06, 4-4 and 5-4): after a Test the result rows sat below the fold of the ticket. Once the new values are laid out the ticket scrolls so
## that its last result row is in view, or its first one when the rows are taller than the box.
func _reveal_results() -> void:
	if BenchMobile.form() == "phone" and bench.backend.passed: return   # the pay and the way out are at the top; the rows scroll
	for i in 3: await get_tree().process_frame
	var sc := _root.find_child("TicketScroll", true, false) as ScrollContainer if _root != null else null
	if sc == null or not is_instance_valid(sc): return
	var rows: Array = []
	for id in _spec_vals:
		var val: Label = _spec_vals[id][1]
		if is_instance_valid(val) and val.visible and val.text != "": rows.append(val)
	if rows.is_empty(): return
	sc.ensure_control_visible(rows[rows.size() - 1])
	var view := sc.get_global_rect()
	var first: Label = rows[0]
	if first.get_global_rect().position.y < view.position.y: sc.scroll_vertical += int(first.get_global_rect().position.y - view.position.y) - 4
	_reveal_failure(sc)

func _reveal_message() -> void:
	for i in 3: await get_tree().process_frame
	var sc := _root.find_child("TicketScroll", true, false) as ScrollContainer if _root != null and is_instance_valid(_root) else null
	if sc == null: return
	var first: Control = _root.find_child("NoteLine", true, false) as Control
	var last: Control = first
	if first == null:   # the refusal is the failure slot's own text (R-6: "Measure it first.")
		first = _root.find_child("FailTitle", true, false) as Control
		last = _root.find_child("FailWhy", true, false) as Control
		if last == null or not last.is_visible_in_tree(): last = _root.find_child("FailText", true, false) as Control
	if first == null or last == null or not first.is_visible_in_tree(): return
	var view := sc.get_global_rect()
	var over := last.get_global_rect().end.y - view.end.y
	if over > 0.0: sc.scroll_vertical += int(minf(over + 6.0, maxf(first.get_global_rect().position.y - view.position.y - 4.0, 0.0)))
	elif first.get_global_rect().position.y < view.position.y: sc.scroll_vertical += int(first.get_global_rect().position.y - view.position.y) - 4

## H26 (hand play 12-06, 5-4): the failure's "Why:" ran under the bottom edge of the ticket. After a failed Test the ticket scrolls on until the failure is whole in view, or until its title is at the
## top when it is taller than the box. The rows above stay one scroll up.
func _reveal_failure(sc: ScrollContainer) -> void:
	var last := _root.find_child("FailWhy", true, false) as Control if _root != null else null
	if last == null or not last.is_visible_in_tree(): last = _root.find_child("FailText", true, false) as Control if _root != null else null
	var title := _root.find_child("FailTitle", true, false) as Control if _root != null else null
	if last == null or title == null or not last.is_visible_in_tree(): return
	var view := sc.get_global_rect()
	var over := last.get_global_rect().end.y - view.end.y
	if over <= 0.0: return
	var room := title.get_global_rect().position.y - view.position.y - 4.0   # how far the title may rise: not past the top
	sc.scroll_vertical += int(minf(over + 6.0, maxf(room, 0.0)))

## ------------------------------------------------------------------------------------------------ schematic

class SchematicView extends Control:
	var bench
	var ui
	const LINE := Color(0.72, 0.78, 0.84)
	const PART := Color(0.92, 0.94, 0.96)
	var taken: Array = []        ## the rectangles the drawing has used: symbols first, then every label placed so far (H34, H35: labels sat on symbols and on each other, and ran off the right edge)
	var label_rects: Array = []  ## the labels alone, for the flow test

	var zoom := 1.0              ## the drawing is laid out at 48 px a pad and enlarged until the circuit fills the room beside the ticket
	var view := Rect2()          ## what is in the picture, in the drawing's own coordinates (labels are kept inside it)

	func _process(_d: float) -> void: queue_redraw()

	## A label at `pos` (left end of the baseline): kept inside the view, and moved down or up, a line at a time, until it covers no symbol and no earlier label.
	func _label(font: Font, pos: Vector2, txt: String, fs: int, col: Color) -> void:
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var h := float(fs) + 4.0
		var x := clampf(pos.x, view.position.x, maxf(view.position.x, view.end.x - w))
		var best := Rect2(x, pos.y - fs, w, h)
		for k in [0, 1, -1, 2, -2, 3, -3]:
			var r := Rect2(x, pos.y - fs + float(k) * (h + 2.0), w, h)
			var hit := false
			for t in taken: if (t as Rect2).intersects(r): hit = true
			if not hit: best = r; break
		taken.append(best); label_rects.append(best)
		draw_string(font, Vector2(best.position.x, best.position.y + fs), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

	## A transistor stands over its legs (1) or under them (-1): the side fewer wires cross.
	func _side(pins: Array, P: Callable, s: float) -> float:
		var c := Vector2.ZERO
		for q in pins: c += P.call(q)
		c /= pins.size()
		var hits := [0, 0]
		for w in bench.backend.wires:
			for i in (w.path as Array).size() - 1:
				var a: Vector2 = P.call(w.path[i]); var b: Vector2 = P.call(w.path[i + 1])
				for k in 2:
					var r := Rect2(c + Vector2(-1.15 * s, -2.5 * s if k == 0 else 0.15 * s), Vector2(2.3 * s, 2.35 * s))
					if Rect2(a, Vector2.ZERO).expand(b).grow(0.5).intersects(r): hits[k] += 1
		return 1.0 if hits[0] <= hits[1] else -1.0

	## The room a symbol takes, so no label is put on it.
	func _symbol_rect(p: Dictionary, P: Callable, s: float) -> Rect2:
		var pins: Array = p.pins
		if pins.size() < 2: return Rect2()
		var a: Vector2 = P.call(pins[0]); var c: Vector2 = P.call(pins[pins.size() - 1])
		var kind := str(p.kind)
		if kind in ["NPN", "PNP", "DARLINGTON"]:
			var cen := Vector2.ZERO
			for q in pins: cen += P.call(q)
			cen /= pins.size(); cen += Vector2(0, -1.4 * s * _side(pins, P, s))
			var r := 0.85 * s
			return Rect2(cen - Vector2(r * 1.25, r * 1.2), Vector2(r * 2.5, r * 2.8))
		var mid := (a + c) * 0.5; var dd := (c - a).normalized()
		return Rect2(mid - Vector2(14, 24), Vector2(28, 48)) if absf(dd.y) > 0.7 else Rect2(mid - Vector2(24, 14), Vector2(48, 28))

	func _draw() -> void:
		var b = bench.backend
		if b.ticket.is_empty(): return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.045, 0.05, 0.058))   # opaque: the bench showed through as a second drawing
		var W: int = int(b.ticket.board.w)
		# the part of the board the circuit uses, enlarged to the room beside the ticket and above the rail
		var used := Rect2(); var any := false
		var pads: Array = []
		for c in b.ticket.board.connectors: pads.append(c.pad)
		for w in b.wires: pads.append_array(w.path)
		for p in b.parts:
			pads.append_array(p.pins)
			if str(p.kind) in ["NPN", "PNP", "DARLINGTON"] and not (p.pins as Array).is_empty(): pads.append([p.pins[0][0], float(p.pins[0][1]) - 2.5]); pads.append([p.pins[0][0], float(p.pins[0][1]) + 2.5])   # its symbol stands over or under its legs
		for q in pads:
			var v2 := Vector2(float(q[0]), float(q[1]))
			if any: used = used.expand(v2)
			else: used = Rect2(v2, Vector2.ZERO); any = true
		var s := 48.0
		var card: float = ui.TICKET_W * float(ui.fs(20)) / 20.0 + 90.0 + ui._sl() + (170.0 if BenchMobile.form() == "phone" else 0.0)
		var area := Rect2(card, 130.0 + ui._st(), size.x - card - 60.0 - ui._sr(), ui._canvas_h() - ui._rail_h - 60.0 - 130.0 - ui._st())
		var need := used.size * s + Vector2(380.0, 110.0)   # the end labels ("COLL  44.19 mV") and the rows over and under
		zoom = clampf(minf(area.size.x / need.x, area.size.y / need.y), 0.4, 1.7)
		var off := area.get_center() - (used.get_center() * s) * zoom
		view = Rect2((area.position - off) / zoom, area.size / zoom)
		draw_set_transform(off, 0.0, Vector2.ONE * zoom)
		var P := func(q) -> Vector2: return Vector2(float(q[0]), float(q[1])) * s
		var deg := {}
		for w in b.wires:
			for i in (w.path as Array).size() - 1: draw_line(P.call(w.path[i]), P.call(w.path[i + 1]), LINE, 2.5, true)
			for e in [w.path[0], w.path[w.path.size() - 1]]: var k := "%d,%d" % [int(e[0]), int(e[1])]; deg[k] = int(deg.get(k, 0)) + 1
		for k in deg:
			if int(deg[k]) >= 2: var xy: PackedStringArray = str(k).split(","); draw_circle(Vector2(float(xy[0]), float(xy[1])) * s, 5.0, LINE)
		var font: Font = ui.f_mono
		taken.clear(); label_rects.clear()
		for p in b.parts: var sr := _symbol_rect(p, P, s); if sr.size != Vector2.ZERO: taken.append(sr)
		for c in b.ticket.board.connectors:
			var p: Vector2 = P.call(c.pad)
			draw_circle(p, 8.0, Color(0.91, 0.64, 0.24)); draw_circle(p, 5.0, Color(0.045, 0.05, 0.058))
			var txt := str(c.id)
			if b.powered: txt += "  %s" % NodeApi.format_value(b.volt_at(c.pad), "BAT")   # H35: 0.000331 V is 331 µV
			_label(font, p + Vector2(-20 if int(c.pad[0]) < W / 2 else 14, -14), txt, 20, Color(0.91, 0.64, 0.24))
		for p in b.parts: _symbol(p, P, s, font)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in label_rects.size(): label_rects[i] = Rect2(off + label_rects[i].position * zoom, label_rects[i].size * zoom)   # as seen on the screen
		draw_string(ui.f_semi, Vector2(card, 74.0 + ui._st()), "Schematic", HORIZONTAL_ALIGNMENT_LEFT, -1, ui.fs(30), Color(0.90, 0.92, 0.94))
		if not b.powered: draw_string(ui.f_sans, Vector2(card, 74.0 + ui._st() + ui.fs(20) * 1.6), "Power shows the voltage at each connector.", HORIZONTAL_ALIGNMENT_LEFT, -1, ui.fs(20), Color(0.56, 0.6, 0.65))

	## A part's name goes where its symbol left room; the symbol's own rectangle is not an obstacle to it.
	func _label_part(font: Font, lp: Vector2, lab: String) -> void:
		_label(font, lp, lab, 18, Color(0.56, 0.6, 0.65))

	func _symbol(p: Dictionary, P: Callable, s: float, font: Font) -> void:
		var pins: Array = p.pins
		if pins.size() < 2: return
		var a: Vector2 = P.call(pins[0]); var c: Vector2 = P.call(pins[pins.size() - 1])
		var col := Color(0.95, 0.4, 0.3) if bench.backend.smoked.has(str(p.uid)) else PART
		var kind := str(p.kind)
		var mid := (a + c) * 0.5; var dir := (c - a).normalized(); var nrm := Vector2(-dir.y, dir.x)
		match kind:
			"R":
				var L := minf(a.distance_to(c) * 0.6, 3.0 * s)
				var p0 := mid - dir * L * 0.5
				draw_line(a, p0, col, 2.5); draw_line(mid + dir * L * 0.5, c, col, 2.5)
				var pts := PackedVector2Array([p0])
				for i in 6: pts.append(p0 + dir * L * (i + 0.5) / 6.0 + nrm * (8.0 if i % 2 == 0 else -8.0))
				pts.append(mid + dir * L * 0.5); draw_polyline(pts, col, 2.5, true)
			"D", "LED":
				var t0 := mid - dir * 10.0; var t1 := mid + dir * 10.0
				draw_line(a, t0, col, 2.5); draw_line(t1, c, col, 2.5)
				draw_colored_polygon(PackedVector2Array([t0 + nrm * 10, t0 - nrm * 10, t1]), col)
				draw_line(t1 + nrm * 11, t1 - nrm * 11, col, 3.0)
			"NPN", "PNP", "DARLINGTON":
				# Interface pass 12-24: the collector's and the emitter's leads ran down on one line and read as joined. The symbol now takes the pose
				# its legs allow: the leg in the middle goes straight down, the two outer leads leave the circle and come down outside it. No two leads meet.
				var names: Array = p.get("pin_labels", [])
				var pin_of := {}
				for i in mini(names.size(), pins.size()): pin_of[str(names[i])] = P.call(pins[i])
				var cen := Vector2.ZERO
				for q in pins: cen += P.call(q)
				cen /= pins.size()
				var up := _side(pins, P, s); cen += Vector2(0, -1.4 * s * up)
				var r := 0.85 * s
				var lead := Color(0.72, 0.78, 0.84)
				draw_arc(cen, r, 0, TAU, 48, col, 2.0, true)
				if not (pin_of.has("B") and pin_of.has("C") and pin_of.has("E")): return
				var order: Array = ["B", "C", "E"]; order.sort_custom(func(m, n): return pin_of[m].x < pin_of[n].x)
				var mid_n := str(order[1])
				var ends := {}   # "C" / "E" -> [where the diagonal leaves the bar, where it ends]
				if mid_n == "B":   # bar across, base down the middle, the two diagonals up and out
					draw_line(cen + Vector2(-0.55, 0.25 * up) * r, cen + Vector2(0.55, 0.25 * up) * r, col, 3.0)
					draw_polyline(PackedVector2Array([cen + Vector2(0, 0.25 * up) * r, Vector2(cen.x, pin_of["B"].y), pin_of["B"]]), lead, 2.0, true)
					for k in 2:
						var nm := str(order[k * 2]); var sg := -1.0 if k == 0 else 1.0
						ends[nm] = [cen + Vector2(0.22 * sg, 0.25 * up) * r, cen + Vector2(0.55 * sg, -0.55 * up) * r]
						var ox: float = pin_of[nm].x if absf(pin_of[nm].x - cen.x) > r * 1.1 else cen.x + sg * r * 1.15
						draw_polyline(PackedVector2Array([ends[nm][1], cen + Vector2(0.55 * sg, -1.18 * up) * r, Vector2(ox, cen.y - 1.18 * r * up), Vector2(ox, pin_of[nm].y), pin_of[nm]]), lead, 2.0, true)
				else:   # base at one side, the middle leg from the lower diagonal, the other from the upper one round the far side
					var sg := 1.0 if str(order[0]) == "B" else -1.0
					var oth := "E" if mid_n == "C" else "C"
					draw_line(cen + Vector2(-0.25 * sg, -0.55 * up) * r, cen + Vector2(-0.25 * sg, 0.55 * up) * r, col, 3.0)
					var bx: float = pin_of["B"].x if absf(pin_of["B"].x - cen.x) > r * 1.1 else cen.x - sg * r * 1.15
					draw_polyline(PackedVector2Array([cen + Vector2(-0.25 * sg, 0) * r, Vector2(bx, cen.y), Vector2(bx, pin_of["B"].y), pin_of["B"]]), lead, 2.0, true)
					ends[mid_n] = [cen + Vector2(-0.25 * sg, 0.25 * up) * r, cen + Vector2(0.45 * sg, 0.8 * up) * r]
					draw_polyline(PackedVector2Array([ends[mid_n][1], cen + Vector2(0.45 * sg, 1.25 * up) * r, Vector2(pin_of[mid_n].x, cen.y + 1.25 * r * up), pin_of[mid_n]]), lead, 2.0, true)
					ends[oth] = [cen + Vector2(-0.25 * sg, -0.25 * up) * r, cen + Vector2(0.45 * sg, -0.8 * up) * r]
					var ox: float = pin_of[oth].x if absf(pin_of[oth].x - cen.x) > r * 1.1 else cen.x + sg * r * 1.15
					draw_polyline(PackedVector2Array([ends[oth][1], cen + Vector2(0.45 * sg, -1.18 * up) * r, Vector2(ox, cen.y - 1.18 * r * up), Vector2(ox, pin_of[oth].y), pin_of[oth]]), lead, 2.0, true)
				for nm in ends: draw_line(ends[nm][0], ends[nm][1], col, 2.2, true)
				var ed: Vector2 = (ends["E"][1] - ends["E"][0]).normalized(); var en := Vector2(-ed.y, ed.x)
				var tip: Vector2 = ends["E"][1] if kind != "PNP" else ends["E"][0] + ed * r * 0.12
				var dirv := ed if kind != "PNP" else -ed
				draw_colored_polygon(PackedVector2Array([tip, tip - dirv * 10 + en * 5, tip - dirv * 10 - en * 5]), col)
				for nm in ["B", "C", "E"]: draw_string(font, pin_of[nm] + Vector2(5, -5), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.56, 0.6, 0.65))
			"C":   # round 4: two plates across the lead, not a box
				draw_line(a, mid - dir * 5.0, col, 2.5); draw_line(mid + dir * 5.0, c, col, 2.5)
				for sgn in [-1.0, 1.0]: draw_line(mid + dir * 5.0 * sgn + nrm * 14.0, mid + dir * 5.0 * sgn - nrm * 14.0, col, 3.5)
			"MOTOR":
				draw_line(a, mid - dir * 22, col, 2.5); draw_line(mid + dir * 22, c, col, 2.5)
				draw_arc(mid, 22, 0, TAU, 40, col, 2.5, true)
				draw_string(font, mid + Vector2(-8, 8), "M", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
			_:
				if pins.size() > 2:
					# hand play 12-01 (6-2): an op-amp or any chip was a line from its first pin to its last with a small box on it (it read as
					# a fuse, and the TL072 looked missing). A chip is a box over all its pins, each pin named where the wires meet it.
					var bb := Rect2(P.call(pins[0]), Vector2.ZERO)
					for q in pins: bb = bb.expand(P.call(q))
					bb = bb.grow_individual(10.0, maxf(10.0, (0.6 * s - bb.size.y) * 0.5), 10.0, maxf(10.0, (0.6 * s - bb.size.y) * 0.5))
					draw_rect(bb, Color(0.07, 0.08, 0.09), true); draw_rect(bb, col, false, 2.5)
					var names: Array = p.get("pin_labels", [])
					for i in mini(names.size(), pins.size()):
						var pp: Vector2 = P.call(pins[i])
						draw_circle(pp, 3.5, col)
						var tw := font.get_string_size(str(names[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
						var dx := 5.0 if pp.x < bb.get_center().x else -5.0 - tw   # inside the box on either side
						draw_string(font, pp + Vector2(dx, 15 if pp.y < bb.get_center().y else -6), str(names[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.72, 0.78, 0.84))
					draw_string(font, Vector2(bb.position.x, bb.end.y + 22), str(p.get("label", "")) if str(p.get("label", "")) != "" else str(p.get("partId", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.56, 0.6, 0.65))
					return
				# round 4 (art read 12-06): the box stood square on a vertical part with the lead drawn through it; now it lies along
				# the part, the lead stops at its ends, and it is filled so nothing shows through
				draw_line(a, mid - dir * 17.0, col, 2.0); draw_line(mid + dir * 17.0, c, col, 2.0)
				var corners := PackedVector2Array([mid - dir * 17 - nrm * 10, mid + dir * 17 - nrm * 10, mid + dir * 17 + nrm * 10, mid - dir * 17 + nrm * 10])
				draw_colored_polygon(corners, Color(0.07, 0.08, 0.09)); corners.append(corners[0]); draw_polyline(corners, col, 2.0, true)
		# the part's name beside its symbol, never across it: right of (or left of) a vertical part, under a horizontal one
		var lab := str(p.label); var lw := font.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var lp: Vector2
		if absf(dir.y) > 0.7: lp = Vector2(mid.x + 26.0, mid.y + 6.0) if nrm.x > 0.0 else Vector2(mid.x - 26.0 - lw, mid.y + 6.0)
		else: lp = Vector2(mid.x - lw * 0.5, mid.y + (32.0 if kind != "MOTOR" else 44.0))
		if kind in ["NPN", "PNP", "DARLINGTON"]:   # its name at the right of the circle, clear of the leads
			var cx := Vector2.ZERO
			for q in pins: cx += P.call(q)
			lp = cx / pins.size() + Vector2(1.25 * s, -1.4 * s * _side(pins, P, s) + 6.0)
		_label_part(font, lp, lab)


## ------------------------------------------------------------------------------------------------ phones and tablets
## The touch form of the interface (BenchMobile.touch_ui(): a phone, a tablet, CB_TOUCH=1, or after the first finger on a touch
## screen). Keys are 48 dp or more and carry no keyboard legend; the keys that only a keyboard, the wheel or the right button had
## are on a second plate above the rail (the touch bar), shown only while they apply; the five views are behind the View key.
## Everything stands inside the safe area (BenchMobile.safe_margins(): the notch, the rounded corners, the gesture bar).
var _saves_panel: Node          ## the kit's saves panel (BmSavesPanel) while it is open (the title's Settings)
var view_menu := false       ## the five view keys are up (the rail's View key)
var _vm_view := -1           ## the view the plate was opened in
const TOAST_MS := 3500
var _note_seen := ""
var _note_job := ""
var _toast_until := 0
var ticket_folded := false   ## a phone: the ticket shows its heading only (its Fold key)
var _safe := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
var _safe_sig := ""

func _touch() -> bool: return BenchMobile.touch_ui()
func _tk() -> float: return BenchMobile.dp() if _touch() else 1.0   ## the scale of a touch key against the desktop's
func _sl() -> float: return float(_safe.get("left", 0.0))
func _st() -> float: return float(_safe.get("top", 0.0))
func _sr() -> float: return float(_safe.get("right", 0.0))
func _sb() -> float: return float(_safe.get("bottom", 0.0))
## The middle of the width the interface may use (the desktop's canvas is 1920 wide).
func _centre_x() -> float:
	if not BenchMobile.is_mobile(): return 960.0
	return _sl() + (get_viewport().get_visible_rect().size.x - _sl() - _sr()) * 0.5

const VIEW_NAMES := ["Whole bench", "Work", "Scope", "Device", "Board from above"]

## The keys a touch screen has no other way to press, above the rail, only while each applies:
##   a wire begun        Cancel
##   the view moved      Top view (the board from above again, north up)
##   a part in hand      Rotate (R), Value - and + ([ and ], Shift+wheel)
## (what a lit part or wire takes, Delete, Undo and its values, hangs beside it: _sel_bar)
##   a slide wire        Jockey left and right (the arrow keys), Step (J)
##   the supply's VOLTAGE knob tapped   Volts - and + (the wheel over it)
func _touch_bar() -> void:
	if bench.handed or bench.mode == "title" or bench.case_closed(): return
	var keys: Array = []   # [text, callable, primary]
	var lit: Dictionary = bench.lit()
	if bench.wire_from.x >= 0: keys.append(["Cancel", func(): bench.wire_cancel(), true])
	if bench.mode in ["job", "free"] and bench.board != null and not bench.in_top_view(): keys.append(["Top view", func(): bench.set_view(5), false])
	if bench.tool == "place":
		keys.append(["Rotate", func(): bench.rotate_in_hand(), false])
		if bench.hand_has_values():
			keys.append(["Value -", func(): bench.step_in_hand(-1), false]); keys.append(["Value +", func(): bench.step_in_hand(1), false])
	if bench.has_jockey():
		keys.append(["Jockey <", func(): bench.jockey_step(-bench.backend.jockey_step_mm()), false]); keys.append(["Jockey >", func(): bench.jockey_step(bench.backend.jockey_step_mm()), false])
		keys.append(["Step %s mm" % String.num(bench.backend.jockey_step_mm()), func(): bench.jockey_cycle(), false])
	if bench.touch != null and bench.touch.knob == "psu_volt":
		keys.append(["Volts -", func(): bench.supply_step(-0.1), false]); keys.append(["Volts +", func(): bench.supply_step(0.1), false])
	if keys.is_empty(): return
	# a column at the right edge, above the rail: under the right thumb of a hand that holds the phone, and off the board
	var v := _plate(Vector2.ZERO, ""); var pc: Control = v.get_parent(); pc.name = "TouchBar"
	v.add_theme_constant_override("separation", int(RAIL_GAP * 2.0))
	for k in keys: _key(v, str(k[0]), k[1], "", bool(k[2])).name = "Key" + str(k[0]).replace(" ", "")
	pc.reset_size()
	var sz := pc.get_combined_minimum_size()
	pc.position = Vector2(get_viewport().get_visible_rect().size.x - _sr() - 16.0 - sz.x, maxf(_st() + 8.0, _canvas_h() - 16.0 - _rail_h - 10.0 - sz.y))

## What a tap lit (a wire, a part): its keys hang beside it on the board, Delete first, so the thing and what can be done with it
## are in one place. The plate follows the lit thing while the view moves (_place_sel_bar) and keeps off it: above it where there
## is room, below it otherwise.
var _sel_plate: Control
func _sel_bar() -> void:
	_sel_plate = null
	var lit: Dictionary = bench.lit()
	if bench.handed or bench.case_closed() or bench.tool != "select" or lit.is_empty(): return
	var v := _plate(Vector2.ZERO, ""); var pc: Control = v.get_parent(); pc.name = "SelBar"; pc.z_index = 10
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", int(RAIL_GAP * 2.0)); v.add_child(h)
	_key(h, "Delete", func(): bench.remove_lit(), "", true).name = "KeyDelete"
	_key(h, "Undo", func(): bench.undo()).name = "KeyUndo"
	if bench.lit_has_values():
		_key(h, "Value -", func(): bench.step_lit_value(-1)); _key(h, "Value +", func(): bench.step_lit_value(1))
	pc.reset_size()
	_sel_plate = pc
	_place_sel_bar()

func _place_sel_bar() -> void:
	if _sel_plate == null or not is_instance_valid(_sel_plate): return
	var box := sel_rect()
	if box.size.x < 0.0: _sel_plate.visible = false; return
	_sel_plate.visible = true
	var vr := get_viewport().get_visible_rect().size
	var sz := _sel_plate.get_combined_minimum_size()
	var lo := Vector2(_sl() + 8.0, _st() + 8.0); var hi := Vector2(maxf(lo.x, vr.x - _sr() - sz.x - 8.0), maxf(lo.y, _canvas_h() - _rail_h - 24.0 - sz.y))
	var gap := 20.0 * BenchMobile.dp()
	box = box.grow(gap)
	# above it, else below it, else right of it, else left of it: the first place where the plate is whole and off the lit thing
	var c := box.get_center()
	for at: Vector2 in [Vector2(c.x - sz.x * 0.5, box.position.y - sz.y), Vector2(c.x - sz.x * 0.5, box.end.y), Vector2(box.end.x, c.y - sz.y * 0.5), Vector2(box.position.x - sz.x, c.y - sz.y * 0.5)]:
		var p := at.clamp(lo, hi)
		_sel_plate.position = p
		if not Rect2(p, sz).intersects(box.grow(-gap * 0.5)): return

## Where the lit part or wire is on the canvas (its legs or corners); a negative size with nothing lit or none of it in view.
func sel_rect() -> Rect2:
	var pts: Array = bench.lit_points()
	var box := Rect2(0, 0, -1, -1)
	for w: Vector3 in pts:
		if bench.cam.is_position_behind(w): continue
		var q: Vector2 = bench.cam.unproject_position(w)
		box = Rect2(q, Vector2.ZERO) if box.size.x < 0.0 else box.expand(q)
	return box

## The room the interface leaves the bench: inside the safe area, above the rail, and beside the ticket: right of it or below
## it, whichever shows a board of `aspect` (width over height) larger. The top view fits the board into it (Workbench.top_pose).
func free_rect(aspect := 1.4) -> Rect2:
	var vr := get_viewport().get_visible_rect().size
	var l := _sl() + 8.0; var t := _st() + 8.0
	var r := vr.x - _sr() - 8.0; var b := _canvas_h() - 16.0 - _rail_h - 8.0
	if r - l < 64.0 or b - t < 64.0: return Rect2(Vector2.ZERO, vr)
	var card := _root.find_child("TicketCard", true, false) as Control if _root != null and is_instance_valid(_root) else null
	if card != null and card.is_visible_in_tree():
		var side := Rect2(card.position.x + maxf(card.size.x, card.custom_minimum_size.x) + 12.0, t, 0, b - t); side.size.x = r - side.position.x
		var under := Rect2(l, card.position.y + card.size.y + 12.0, r - l, 0); under.size.y = b - under.position.y
		var best := Rect2(); var best_s := 0.0
		for c: Rect2 in [side, under]:
			var s := minf(c.size.x / aspect, c.size.y)
			if c.size.x > 64.0 and c.size.y > 64.0 and s > best_s: best_s = s; best = c
		if best_s > 0.0: return best
	return Rect2(l, t, r - l, b - t)

## The five views (keys 1-5 on a keyboard), named, over the rail's View key.
func _view_plate() -> void:
	var v := _plate(Vector2.ZERO, ""); var pc: Control = v.get_parent(); pc.name = "ViewPlate"
	pc.z_index = 20   # over the ticket's fade strip, which draws as a top-level item
	v.add_theme_constant_override("separation", int(RAIL_GAP * 2.0))
	for i in VIEW_NAMES.size():
		var n := i + 1
		_key(v, str(VIEW_NAMES[i]), func(): view_menu = false; bench.set_view(n), str(n), false, bench.view == n)
	# two fingers zoom and slide; they turn the view only with this on (a turn that comes with every pinch is not wanted on a board)
	if _touch(): _ghost(v, "Turn: on" if not BenchTouch.turn_locked else "Turn: off", func(): BenchTouch.turn_locked = not BenchTouch.turn_locked; _rebuild(), false, not BenchTouch.turn_locked).name = "TurnKey"
	pc.reset_size()
	var sz := pc.get_combined_minimum_size()
	# the rail's keys are laid out a frame later: the plate starts over the rail's right end, then sits over the View key itself
	var vw := get_viewport().get_visible_rect().size.x
	var y := maxf(_st() + 8.0, _canvas_h() - 16.0 - _rail_h - 10.0 - sz.y)
	var rail: Control = _rail_nodes[0] if not _rail_nodes.is_empty() and is_instance_valid(_rail_nodes[0]) else null
	var x := (rail.position.x + rail.get_combined_minimum_size().x - sz.x - 90.0) if rail != null else _sl() + 24.0
	pc.position = Vector2(clampf(x, _sl() + 8.0, vw - _sr() - sz.x - 8.0), y)
	_place_view_plate.call_deferred(pc)

func _place_view_plate(pc: Control) -> void:
	if not is_instance_valid(pc) or _root == null or not is_instance_valid(_root): return
	var vk := _root.find_child("ViewKey", true, false) as Control
	if vk == null: return
	var sz := pc.size
	var x := vk.global_position.x + vk.size.x * 0.5 - sz.x * 0.5
	pc.position.x = clampf(x, _sl() + 8.0, get_viewport().get_visible_rect().size.x - _sr() - sz.x - 8.0)

## A plate in the middle of the screen over a dimmed bench, which takes every touch and click (a modal).
func _modal(title: String, line: String) -> VBoxContainer:
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.55); dim.mouse_filter = Control.MOUSE_FILTER_STOP; dim.name = "ModalDim"
	_root.add_child(dim); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dim.z_index = 20
	var v := _plate(Vector2.ZERO, ""); var pc: Control = v.get_parent(); pc.name = "Modal"; pc.z_index = 21
	v.add_theme_constant_override("separation", 12)
	_lab(v, title, 34, TXT, f_engr)
	if line != "": _lab(v, line, 19, Color(0.80, 0.82, 0.84), f_sans, true).custom_minimum_size = Vector2(clampf(get_viewport().get_visible_rect().size.x * 0.3, 420.0, 760.0), 0)
	_centre.call_deferred(pc)
	return v

func _centre(pc: Control) -> void:
	if not is_instance_valid(pc): return
	pc.reset_size()
	var vs := get_viewport().get_visible_rect().size
	var sz := pc.get_combined_minimum_size()
	pc.position = Vector2(_centre_x() - sz.x * 0.5, _st() + maxf(8.0, (vs.y - _st() - _sb() - sz.y) * 0.5))

## Paused: Back on a phone, the rail's Menu on a touch screen, and the app coming back from the background. The simulation holds.
func _pause_plate() -> void:
	var v := _modal("Paused", "The bench holds as it is.")
	var first := _key(v, "Resume", func(): bench.set_pause(false), "", true); first.name = "Resume"
	var list := VBoxContainer.new(); list.add_theme_constant_override("separation", 0); v.add_child(list)
	_row(list, "Sound", "On" if bench.sfx.enabled else "Off", func(): bench.set_sound(not bench.sfx.enabled), AMBER if bench.sfx.enabled else Color(0.56, 0.60, 0.65)).name = "SoundKey"
	_row(list, "Leave to the title", "", func(): bench.pause_menu = false; bench.back_to_title()).name = "Leave"
	first.call_deferred("grab_focus")

## The kit's saves panel, dressed in the bench's plate: Export is the one key with a body, the rest are outline keys, and the paragraph over them is dim.
func _open_saves() -> void:
	_fonts2()
	_saves_panel = load("res://addons/blackmetal/bm_saves_panel.gd").call("open", bench)
	var p := _saves_panel as PanelContainer
	if p == null: return
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(PLATE, 1.0); sb.set_corner_radius_all(6); sb.set_border_width_all(1); sb.border_color = Color(1, 1, 1, 0.08)
	sb.shadow_color = Color(0, 0, 0, 0.6); sb.shadow_size = 24; sb.set_content_margin_all(28 if not BenchMobile.is_mobile() else p.get_theme_stylebox("panel").content_margin_left)
	p.add_theme_stylebox_override("panel", sb)
	var shade := ColorRect.new(); shade.color = Color(0, 0, 0, 0.55); p.get_parent().add_child(shade); p.get_parent().move_child(shade, 0); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var first := true
	for c in p.find_children("*", "Control", true, false):
		if c is Label:
			(c as Label).add_theme_font_override("font", f_sans); (c as Label).add_theme_color_override("font_color", Color(0.66, 0.69, 0.72))
			if (c as Label).text == "SAVES": (c as Label).text = "Saves"; (c as Label).add_theme_font_override("font", f_semi); (c as Label).add_theme_color_override("font_color", TXT); if not BenchMobile.is_mobile(): set_fs(c, 32)
			elif not BenchMobile.is_mobile(): set_fs(c, 18)
		elif c is ItemList:
			var il := c as ItemList
			var ls := StyleBoxFlat.new(); ls.bg_color = Color(0, 0, 0, 0.22); ls.set_corner_radius_all(4); ls.set_content_margin_all(8); il.add_theme_stylebox_override("panel", ls); il.add_theme_font_override("font", f_mono)
			if il.item_count == 0 and not BenchMobile.is_mobile(): il.custom_minimum_size.y = 44.0; il.add_item("None yet", null, false)
		elif c is Button and not BenchMobile.is_mobile():
			var tpl := _key(self, (c as Button).text, func(): pass, "", true) if first else _ghost(self, (c as Button).text, func(): pass)
			for st in ["normal", "hover", "pressed", "focus"]: (c as Button).add_theme_stylebox_override(st, tpl.get_theme_stylebox(st))
			for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: (c as Button).add_theme_color_override(k, tpl.get_theme_color(k))
			(c as Button).add_theme_font_override("font", f_semi); set_fs(c, 18); first = false
			remove_child(tpl); tpl.queue_free()

## Back on the title: the game asks before it leaves, and Back again stays.
func _quit_plate() -> void:
	var v := _modal("Leave CIRCUITS?", "Finished jobs are saved.")
	var first := _key(v, "Stay", func(): bench.quit_ask = false; _rebuild(), "", true); first.name = "Stay"
	_ghost(v, "Leave", func(): bench.get_tree().quit()).name = "LeaveGame"
	first.call_deferred("grab_focus")
