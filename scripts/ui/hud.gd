class_name Hud
extends CanvasLayer
## Loading screen, menus, dialogue, shops and the in-game HUD, PS2-style: everything is laid out on a
## 1080-line logical canvas, rendered at half resolution into a SubViewport and scaled up with nearest
## filtering. Body text uses a pixel font (Fusion Pixel 12, drawn at 24 or 48 logical = 12 or 24 real
## pixels); panels use a generated nine-patch frame with gold bevels and corner studs.

const INK := Color(0.055, 0.06, 0.065, 0.78)
const INK_SOLID := Color("101214")
const PAPER := Color("f6eddb")
const GOLD := Color("f0bf4c")
const JADE := Color("8ff0d2")
const CINNABAR := Color("c9412c")
const DIM := Color(0.96, 0.93, 0.86, 0.55)

var brush: Font = preload("res://assets/fonts/MaShanZheng-Regular.ttf")
var serif: Font = preload("res://assets/fonts/ZenAntique-Regular.ttf")
var pix_file: FontFile = preload("res://assets/fonts/FusionPixel12-zh_hans.woff2")
var pix := FontVariation.new()   # the pixel font, emboldened by the "Bold text" option
var sans: Font = pix
var sans_b: Font = pix
var lowres: SubViewport
var screen_rect: TextureRect
var logical := Vector2(1920, 1080)
var frame_sb: StyleBoxTexture      # ornate panel
var slot_sb: StyleBoxTexture       # small framed box (art slots, bars)
var sel_sb: StyleBoxTexture        # highlighted menu row with a cursor arrow
var title_stage := ""              # "press" (press any key) or "menu"
var bug_layer: Control             # F8 bug report box, drawn over whatever was open
var bug_was_paused := false
var _bug := {}                     # what to restore on close
const BUG_CATS := ["Visual", "Gameplay", "Movement / physics", "Combat", "UI", "Audio", "Performance", "Other"]

var settings := {sens = 1.0, ui_scale = 1.0, invert = false, volume = 0.8, sfx = 1.0, amb = 1.0, music = 1.0, calm = false, fullscreen = true, fps = false, throat = false, bold = true, rank_nums = false,
	res = "448", upscale = "bilinear", aa = "off", shadows = "high", view = "normal", detail = "ps2", glow = true, retro = true, lighting = "enhanced", vsync = true, fps_cap = 0}
const GFX := {
	res = ["Render resolution", [["448", "448 lines (PS2)"], ["720", "720p"], ["1080", "1080p"], ["native", "Native"]]],
	upscale = ["Upscaler", [["bilinear", "Bilinear"], ["fsr", "AMD FSR 1.0"], ["fsr2", "AMD FSR 2.2"]]],
	aa = ["Anti-aliasing", [["off", "Off"], ["fxaa", "FXAA"], ["taa", "TAA"], ["msaa", "MSAA 4×"]]],
	shadows = ["Shadows", [["off", "Off"], ["low", "Low"], ["high", "High"], ["ultra", "Ultra"]]],
	lighting = ["Lighting", [["ps2", "PS2 (flat)"], ["enhanced", "Enhanced (AO, bounce, light shafts)"]]],
	view = ["View distance", [["near", "Near"], ["normal", "Normal"], ["far", "Far"]]],
	detail = ["Model detail", [["ps2", "PS2 (coarse)"], ["high", "High"], ["full", "Full"]]],
	fps_cap = ["Frame limit", [[0, "Unlimited"], [30, "30"], [60, "60"], [120, "120"], [144, "144"], [165, "165"]]],
}
var paint: Control
var ui: Control
var loading: Control
var _load_p := 0.0
var _load_text := ""
var loading_progress: Callable
var banners := []   # {title, sub, t, dur}
var toasts := []    # {text, col, t}
var screen := ""
var dlg_npc: Node = null
var t := 0.0
var theme_ui: Theme
var touch: Touch    # phones: on-screen controls and tap handling
var shown := {}     # displayed bar values for smoothing

class Painter extends Control:
	var hud: Hud
	func _draw() -> void: hud._paint(self)

func _ready() -> void:
	layer = 10
	loading_progress = _on_progress
	pix_file.antialiasing = TextServer.FONT_ANTIALIASING_NONE; pix_file.hinting = TextServer.HINTING_NONE
	pix_file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	pix.base_font = pix_file
	frame_sb = _nine(_frame_img(24, false), 8, Vector4(30, 24, 30, 24))
	slot_sb = _nine(_frame_img(10, true), 4, Vector4(6, 6, 6, 6))
	sel_sb = _nine(_sel_img(), 8, Vector4(34, 8, 20, 8)); sel_sb.texture_margin_left = 22; sel_sb.texture_margin_right = 12
	if Touch.on: sel_sb.content_margin_top = 16; sel_sb.content_margin_bottom = 16
	theme_ui = _make_theme()
	lowres = SubViewport.new(); lowres.transparent_bg = true; lowres.disable_3d = true; lowres.size_2d_override_stretch = true
	lowres.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	lowres.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(lowres)
	if Touch.on: _phone_defaults()
	screen_rect = TextureRect.new(); screen_rect.set_anchors_preset(Control.PRESET_FULL_RECT); screen_rect.texture = lowres.get_texture()
	screen_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; screen_rect.stretch_mode = TextureRect.STRETCH_SCALE
	screen_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; screen_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen_rect)
	paint = Painter.new(); paint.hud = self; paint.set_anchors_preset(Control.PRESET_FULL_RECT); paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lowres.add_child(paint)
	ui = Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.theme = theme_ui
	lowres.add_child(ui)
	bug_layer = Control.new(); bug_layer.set_anchors_preset(Control.PRESET_FULL_RECT); bug_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE; bug_layer.theme = theme_ui
	if Touch.on:
		touch = Touch.new(self); add_child(touch)
	lowres.add_child(bug_layer)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)   # for bug reports
	get_viewport().size_changed.connect(_fit); _fit()
	G.banner.connect(banner)
	G.toast.connect(toast)

## Logical canvas: 1080 lines tall (width follows the aspect), rendered at 540.
func _fit() -> void:
	var ws := get_viewport().get_visible_rect().size
	var lh := roundf(1080.0 / clampf(float(settings.get("ui_scale", 1.0)), 0.6, 1.25) / 2.0) * 2.0   # bigger UI = fewer logical lines
	if Touch.on: lh = roundf(1080.0 / clampf(float(settings.ui_scale), 1.2, 1.6) / 2.0) * 2.0   # 1.5 draws 360 rows: exactly a third of a 1080p phone screen, a quarter of 1440p
	logical = Vector2(roundf(ws.x * lh / ws.y / 2.0) * 2.0, lh)
	lowres.size = Vector2i(logical / 2.0)
	lowres.size_2d_override = Vector2i(logical)

## Mouse and keys go to the low-res canvas first (scaled into its pixels); what it uses, the game doesn't see.
func _input(ev: InputEvent) -> void:
	if touch and touch.input(ev): get_viewport().set_input_as_handled(); return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_F8 and screen != "bug":
			get_viewport().set_input_as_handled(); open_bug_report(); return
		if ev.keycode == KEY_ESCAPE and screen == "bug":
			get_viewport().set_input_as_handled(); close_bug_report(); return
		if ev.keycode == KEY_F9 and screen == "game" and Main.I.mode == "play":
			get_viewport().set_input_as_handled(); open_debug(); return
		if ev.keycode == KEY_H and screen in ["game", "guide"] and Main.I.mode in ["play", "dialog"]:
			get_viewport().set_input_as_handled(); toggle_guide(); return
		if ev.keycode == KEY_L and screen in ["game", "quests"] and Main.I.mode in ["play", "dialog"]:
			get_viewport().set_input_as_handled(); toggle_quests(); return
	if screen == "title" and title_stage == "press" and ev.is_pressed() and not ev.is_echo() and (ev is InputEventKey or ev is InputEventMouseButton or ev is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		leave_press_stage(); return
	if ev is InputEventMouse:
		ev = ev.xformed_by(Transform2D.IDENTITY.scaled(Vector2(lowres.size) / get_viewport().get_visible_rect().size))
	lowres.push_input(ev)
	if lowres.is_input_handled(): get_viewport().set_input_as_handled()

func leave_press_stage() -> void:
	Sfx.play("gong", -10.0, 1.2, 0.0)
	_title_menu()

## Phones: big enough to read and press, and only the effects a phone's renderer has.
func _phone_defaults() -> void:
	settings.merge({ui_scale = 1.5, lighting = "ps2", shadows = "low", fps_cap = 60}, true)

## What Esc does on a PC: the close button and Android's back gesture.
func back() -> void:
	var m := Main.I
	if m == null or m.mode == "loading": return
	if screen == "bug": close_bug_report()
	elif screen == "title":
		if title_stage == "menu": _title_menu()
	elif m.mode == "play": m.pause(true)
	elif m.mode == "pause":
		if screen == "pause" and sub_page: show_pause()
		else: m.pause(false)
	elif m.mode == "dialog": close_dialog()
var sub_page := false     # a page opened from the pause menu (options, record)

## Sizes a full page: as asked on a PC; on a phone what the screen has beside the close button, shrunk if it can't fit.
func fit_panel(pc: Control, want: Vector2) -> Vector2:
	var full := want
	if touch:
		var room := Vector2(logical.x - touch.inset.x - touch.inset.y - 88.0, logical.y - 20.0)   # the close button sits to its right
		full = want.min(room); full.y = room.y
		var squeeze := func():
			var k := minf(1.0, minf(room.x / maxf(1.0, pc.size.x), room.y / maxf(1.0, pc.size.y)))
			pc.pivot_offset = pc.size * 0.5; pc.scale = Vector2(k, k)
		pc.resized.connect(squeeze)
	pc.custom_minimum_size = full
	var ox := (touch.inset.x - touch.inset.y - 88.0) * 0.5 if touch else 0.0
	pc.offset_left = ox - full.x * 0.5; pc.offset_right = ox + full.x * 0.5; pc.offset_top = -full.y * 0.5; pc.offset_bottom = full.y * 0.5
	return full

## A panel's column of rows. On a phone it scrolls once it is taller than the room it has.
func _rows(pc: Control, sep: int, room: float) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep)
	if touch == null: pc.add_child(v); return v
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; pc.add_child(sc)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v)
	var fit := func(): sc.custom_minimum_size.y = minf(v.get_combined_minimum_size().y, room)
	v.minimum_size_changed.connect(fit); v.resized.connect(fit)
	return v

# ───────────── frames (generated pixel art, 2× so one design pixel = one real pixel) ─────────────
func _nine(img: Image, margin: int, content: Vector4) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new(); sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = margin * 2; sb.texture_margin_right = margin * 2; sb.texture_margin_top = margin * 2; sb.texture_margin_bottom = margin * 2
	sb.content_margin_left = content.x; sb.content_margin_top = content.y; sb.content_margin_right = content.z; sb.content_margin_bottom = content.w
	return sb

func _frame_img(n: int, small: bool) -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var top := Color(0.11, 0.1, 0.085, 0.9); var bot := Color(0.035, 0.04, 0.045, 0.92)
	var g_hi := Color("f3cf73"); var g_mid := Color("b48a3c"); var g_lo := Color("5e4520")
	var m := n / 3
	for j in n:
		for i in n:
			var d := mini(mini(i, j), mini(n - 1 - i, n - 1 - j))
			var tl := i < n - 1 - i and j < n - 1 - j   # nearer the top-left: bevel light
			var c := top.lerp(bot, clampf((j - m) / float(maxi(1, n - 2 * m - 1)), 0.0, 1.0))
			if small:
				if d == 0: c = Color(0, 0, 0, 0.9)
				elif d == 1: c = g_mid if (i < n / 2 or j < n / 2) else g_lo
				elif d == 2: c = Color(0, 0, 0, 0.75)
			else:
				if d == 0: c = Color(0, 0, 0, 0.92)
				elif d == 1: c = g_lo
				elif d == 2: c = g_hi if (j <= i and j < n / 2) or (i <= j and i < n / 2) else g_mid
				elif d == 3: c = Color(0.02, 0.02, 0.02, 0.9)
				elif d == 4: c = Color(g_mid.r, g_mid.g, g_mid.b, 0.45)
				# corner studs: a gold square with a dark well and a bright pin
				var ci := mini(i, n - 1 - i); var cj := mini(j, n - 1 - j)
				if ci < 6 and cj < 6:
					var e := maxi(absi(ci - 2), absi(cj - 2))
					if e <= 2: c = [g_hi, Color(0.05, 0.04, 0.03, 1.0), g_mid][e] if e < 3 else c
					if e == 0: c = g_hi
					if e == 3: c = Color(0, 0, 0, 0.9)
			img.set_pixel(i, j, c)
	img.resize(n * 2, n * 2, Image.INTERPOLATE_NEAREST)
	return img

## Highlight row: a cursor arrow in the left margin, a gold bar fading to the right.
func _sel_img() -> Image:
	var w := 24; var h := 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8); img.fill(Color(0, 0, 0, 0))
	for j in h:
		for i in w:
			var k := clampf((i - 8.0) / 15.0, 0.0, 1.0)
			var band := Color(0.72, 0.52, 0.18, (0.55 - 0.5 * k) * (0.75 + 0.25 * float(j > 2 and j < h - 3)))
			if i >= 8: img.set_pixel(i, j, band)
			if (j == 0 or j == h - 1) and i >= 8: img.set_pixel(i, j, Color(0.95, 0.78, 0.36, 0.9 - 0.85 * k))
	for j in range(4, 12):   # ▶ cursor
		var half := 4 - absi(j - 7) if j <= 7 else 4 - absi(j - 8)
		for i in range(1, 1 + half + 1):
			img.set_pixel(i, j, Color("f3cf73") if i < half + 1 else Color("b48a3c"))
		img.set_pixel(1 + half + 1, j, Color(0, 0, 0, 0.8))
	img.resize(w * 2, h * 2, Image.INTERPOLATE_NEAREST)
	return img

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = pix; th.default_font_size = 24
	var n := StyleBoxEmpty.new(); n.content_margin_left = 34; n.content_margin_right = 20; n.content_margin_top = 16 if Touch.on else 8; n.content_margin_bottom = n.content_margin_top
	for st in ["normal", "disabled"]: th.set_stylebox(st, "Button", n)
	for st in ["hover", "pressed", "focus"]: th.set_stylebox(st, "Button", sel_sb)
	th.set_color("font_color", "Button", PAPER); th.set_color("font_hover_color", "Button", Color.WHITE); th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	th.set_color("font_focus_color", "Button", Color.WHITE); th.set_color("font_pressed_color", "Button", GOLD)
	th.set_color("font_shadow_color", "Button", Color(0, 0, 0, 0.8)); th.set_constant("shadow_offset_x", "Button", 2); th.set_constant("shadow_offset_y", "Button", 2)
	th.set_constant("h_separation", "Button", 12)
	var te := slot_sb.duplicate() as StyleBoxTexture; te.content_margin_left = 14; te.content_margin_right = 14; te.content_margin_top = 10; te.content_margin_bottom = 10
	th.set_stylebox("normal", "TextEdit", te); th.set_stylebox("focus", "TextEdit", te)
	th.set_font("font", "TextEdit", pix); th.set_font_size("font_size", "TextEdit", 24)
	th.set_color("font_color", "TextEdit", PAPER); th.set_color("caret_color", "TextEdit", GOLD)
	th.set_color("font_placeholder_color", "TextEdit", Color(1, 1, 1, 0.35)); th.set_color("selection_color", "TextEdit", Color(0.72, 0.52, 0.18, 0.5))
	th.set_stylebox("normal", "LineEdit", te); th.set_stylebox("focus", "LineEdit", te)
	th.set_font("font", "LineEdit", pix); th.set_font_size("font_size", "LineEdit", 24)
	th.set_color("font_color", "LineEdit", PAPER); th.set_color("caret_color", "LineEdit", GOLD)
	th.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.35)); th.set_color("selection_color", "LineEdit", Color(0.72, 0.52, 0.18, 0.5))
	th.set_color("font_color", "Label", PAPER); th.set_font_size("font_size", "Label", 24)
	th.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.8)); th.set_constant("shadow_offset_x", "Label", 2); th.set_constant("shadow_offset_y", "Label", 2)
	var sl := slot_sb.duplicate() as StyleBoxTexture; sl.content_margin_top = 6; sl.content_margin_bottom = 6
	th.set_stylebox("slider", "HSlider", sl)
	var gl := StyleBoxFlat.new(); gl.bg_color = Color("b48a3c"); gl.content_margin_top = 4; gl.content_margin_bottom = 4
	th.set_stylebox("grabber_area", "HSlider", gl); th.set_stylebox("grabber_area_highlight", "HSlider", gl)
	var gi := Image.create(8, 12, false, Image.FORMAT_RGBA8); gi.fill(Color("f3cf73"))
	for j in 12: gi.set_pixel(0, j, Color.BLACK); gi.set_pixel(7, j, Color.BLACK)
	for i in 8: gi.set_pixel(i, 0, Color.BLACK); gi.set_pixel(i, 11, Color.BLACK)
	gi.resize(32 if Touch.on else 16, 48 if Touch.on else 24, Image.INTERPOLATE_NEAREST)
	var gt := ImageTexture.create_from_image(gi)
	th.set_icon("grabber", "HSlider", gt); th.set_icon("grabber_highlight", "HSlider", gt)
	return th

# ───────────── helpers ─────────────
func _clear() -> void:
	for c in ui.get_children(): c.queue_free()
	dlg_npc = null

## Pixel font sizes snap to whole multiples of its 12 px grid (at half resolution).
func _fs(f: Font, size: int) -> int:
	if f != pix: return size
	return 24 if size < 34 else (48 if size < 60 else 72)

func _label(text: String, font: Font, size: int, col := PAPER, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	if font == serif and size < 26: font = pix
	var l := Label.new(); l.text = Touch.words(text); l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", _fs(font, size))
	l.add_theme_color_override("font_color", col); l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _btn(parent: Control, text: String, cb: Callable, enabled := true) -> Button:
	var b := Button.new(); b.text = Touch.words(text); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.disabled = not enabled
	b.pressed.connect(func(): Sfx.play("click", -8.0); cb.call())
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): Sfx.play("page", -22.0, 0.9))
	parent.add_child(b)
	return b

func _side_panel(width := 560.0) -> VBoxContainer:
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER_LEFT); pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.offset_left = 110; pc.offset_right = 110 + width + 60
	ui.add_child(pc)
	return _rows(pc, 6, logical.y - 90.0)

func _center_panel(width := 880.0, bottom := false) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", frame_sb)
	if bottom:
		pc.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); pc.grow_vertical = Control.GROW_DIRECTION_BEGIN; pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
		pc.offset_left = -width * 0.5; pc.offset_right = width * 0.5; pc.offset_bottom = -70
	else:
		pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_vertical = Control.GROW_DIRECTION_BOTH; pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
		pc.offset_left = -width * 0.5; pc.offset_right = width * 0.5
	if touch:
		if bottom: pc.offset_bottom = -16
		width = minf(width, logical.x - 2.0 * maxf(touch.inset.x, touch.inset.y) - (0.0 if bottom else 160.0)); pc.offset_left = -width * 0.5; pc.offset_right = width * 0.5
	pc.custom_minimum_size.x = width
	ui.add_child(pc)
	return _rows(pc, 6, logical.y * 0.72 if bottom else logical.y - 72.0)

func _focus_first(v: Control) -> void:
	if touch: return   # nothing needs a cursor
	await get_tree().process_frame
	if not is_instance_valid(v) or v.is_queued_for_deletion(): return
	for c in v.find_children("*", "Button", true, false):
		if not (c as Button).disabled: (c as Button).grab_focus(); return

# ───────────── loading / title ─────────────
func show_loading() -> void:
	screen = "loading"
	loading = ColorRect.new(); (loading as ColorRect).color = INK_SOLID; loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(loading)
	move_child(loading, 0)

func _on_progress(p: float, text: String) -> void:
	_load_p = p; _load_text = text
	paint.queue_redraw()

## Title: the logo over the slowly turning valley, "PRESS ANY KEY", then the menu.
func show_title() -> void:
	screen = "title"; title_stage = "press"; _clear()
	if loading: loading.queue_free(); loading = null
	Touch.mouse(Input.MOUSE_MODE_VISIBLE)

func _title_menu() -> void:
	title_stage = "menu"; _clear()
	var v := _menu_box(640)
	if G.has_save():
		_btn(v, "CONTINUE    %s  ·  %s %s" % [G.char_name if G.char_name != "" else "Nameless", G.qname(), G.stage_name()], func(): _go(false))
	_btn(v, "NEW CULTIVATOR", _new_char)
	if G.list_saves().size() > 0: _btn(v, "CHARACTERS    %d" % G.list_saves().size(), _char_list)
	_btn(v, "OPTIONS", func(): show_settings(_title_menu))
	_btn(v, "LEAVE THE MOUNTAIN", func(): get_tree().quit())
	_focus_first(v)

static func _play_time(sec: float) -> String:
	var m := int(sec / 60.0)
	return "%dh %02dm" % [m / 60, m % 60] if m >= 60 else "%d min" % m

func _char_list() -> void:
	_clear()
	var v := _menu_box(900, 0.5)
	v.add_child(_label("CHARACTERS", serif, 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	for c in G.list_saves():
		var line := "%s%s\n      %s  ·  %s" % ["▸ " if c.slot == G.slot else "", c.name, G.rank_name(c.lvl, c.blvl), _play_time(c.time)]
		if G.PATHS.has(c.path): line += "  ·  %s" % G.PATHS[c.path].n
		_btn(v, line, func(): _char_page(c))
	_btn(v, "BACK", _title_menu)
	_focus_first(v)

func _char_page(c: Dictionary, confirm := false) -> void:
	_clear()
	var v := _menu_box(760, 0.5)
	v.add_child(_label(c.name, serif, 34, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_label("%s\n%s  ·  %s played" % [G.rank_name(c.lvl, c.blvl), "swordswoman" if c.female else "swordsman", _play_time(c.time)], sans, 20, DIM, HORIZONTAL_ALIGNMENT_CENTER))
	if confirm:
		v.add_child(_label("Delete %s for good? This cannot be undone." % c.name, sans, 22, Color("ff9b78"), HORIZONTAL_ALIGNMENT_CENTER))
		_btn(v, "YES, DELETE", func():
			G.delete_save(c.slot)
			if G.slot == "":
				G.reset(); G.init_saves(); G.load_game()
			_char_list() if G.list_saves().size() else _title_menu())
		_btn(v, "NO, KEEP", func(): _char_page(c))
		_focus_first(v); return
	_btn(v, "PLAY AS %s" % c.name.to_upper(), func(): _clear(); Main.I.switch_to(c.slot))
	var le := LineEdit.new(); le.text = c.name; le.max_length = 24; le.placeholder_text = "New name"
	var rename := func():
		var nm := le.text.strip_edges()
		if nm == "": return
		var d = JSON.parse_string(FileAccess.get_file_as_string(G.SAVE_DIR + c.slot + ".json"))
		if typeof(d) == TYPE_DICTIONARY:
			d.char_name = nm
			var f := FileAccess.open(G.SAVE_DIR + c.slot + ".json", FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
		if c.slot == G.slot: G.char_name = nm
		c.name = nm; _char_page(c)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); v.add_child(hb)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(le)
	le.text_submitted.connect(func(_t): rename.call())
	var rb := _btn(hb, "RENAME", rename); rb.size_flags_horizontal = Control.SIZE_SHRINK_END
	_btn(v, "DELETE", func(): _char_page(c, true))
	_btn(v, "BACK", _char_list)
	_focus_first(v)

func _new_char() -> void:
	_clear()
	var v := _menu_box(680)
	v.add_child(_label("WHO WALKS THE PATH", serif, 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_label("Name your cultivator. Your other characters are kept.", sans, 20, DIM, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); v.add_child(hb)
	var le := LineEdit.new(); le.text = G.random_name(); le.max_length = 24; le.placeholder_text = "Name"; le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(le)
	var rb := _btn(hb, "RANDOM", func(): le.text = G.random_name()); rb.size_flags_horizontal = Control.SIZE_SHRINK_END
	var sp := Control.new(); sp.custom_minimum_size.y = 8; v.add_child(sp)
	var begin := func(fem: bool):
		var nm := le.text.strip_edges()
		if nm == "": nm = G.random_name()
		_clear(); title_stage = ""
		if G.slot != "" and G.has_save() and Main.I.mode != "title": G.save()
		G.reset(); G.char_name = nm; G.female = fem
		Main.I.switch_to(G.new_slot(nm), true)
	_btn(v, "A YOUNG SWORDSMAN", func(): begin.call(false))
	_btn(v, "A YOUNG SWORDSWOMAN", func(): begin.call(true))
	_btn(v, "BACK", _title_menu)
	if touch == null: le.grab_focus.call_deferred(); le.select_all.call_deferred()   # on a phone this would pop up the keyboard

func _go(new_game: bool) -> void:
	_clear(); title_stage = ""
	Main.I.start(new_game)

## Centred framed box under the logo.
func _menu_box(width: float, y := 0.62) -> VBoxContainer:
	if touch: width = minf(width, logical.x - 2.0 * maxf(touch.inset.x, touch.inset.y) - 160.0)
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER_TOP); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.offset_left = -width * 0.5; pc.offset_right = width * 0.5; pc.offset_top = logical.y * y
	ui.add_child(pc)
	var v := _rows(pc, 0 if touch else 4, logical.y - 80.0)
	pc.resized.connect(_keep_on_screen.bind(pc, y))
	return v

## A menu taller than the room below its spot moves up to fit; taller than the screen, its rows close up and
## then it shrinks to fit.
func _keep_on_screen(pc: Control, y: float) -> void:
	var m := 16.0
	var room := logical.y - 2.0 * m
	var v := pc.get_child(0) as VBoxContainer
	if pc.size.y > room and v and v.get_theme_constant("separation") > 0:   # first close up the rows (shrinking blurs the pixel font)
		v.add_theme_constant_override("separation", 0); return   # resized fires again
	var k := minf(1.0, room / maxf(1.0, pc.size.y))
	pc.pivot_offset = Vector2(pc.size.x * 0.5, 0.0); pc.scale = Vector2(k, k)
	pc.offset_top = clampf(logical.y * y, m, logical.y - m - pc.size.y * k)

func show_game() -> void:
	screen = "game"; _clear()

func show_pause() -> void:
	screen = "pause"; sub_page = false; _clear()
	var v := _menu_box(600, 0.2)
	v.add_child(_label("— PAUSE —", sans, 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var sp := Control.new(); sp.custom_minimum_size.y = 6; v.add_child(sp)
	_btn(v, "RESUME", func(): Main.I.pause(false))
	if touch == null: _section(v, "Your cultivator")
	_btn(v, "CULTIVATION RECORD    Tab", func(): _sheet(v, show_pause))
	_btn(v, "QUEST LOG    L", func(): toggle_quests())
	_btn(v, "GUIDEBOOK    H", func(): toggle_guide())
	if touch == null: _section(v, "Game")
	_btn(v, "OPTIONS", func(): show_settings(show_pause))
	_btn(v, "REPORT A BUG    F8", open_bug_report)
	if touch == null: _section(v, "Save")
	_btn(v, "SAVE", func(): G.save(); toast("Saved %s." % G.char_name, JADE); Main.I.pause(false))
	_btn(v, "SAVE AND RETURN TO TITLE", func(): G.save(); get_tree().paused = false; get_tree().reload_current_scene.call_deferred())
	_btn(v, "SAVE AND LEAVE THE MOUNTAIN", func(): G.save(); get_tree().quit())
	_focus_first(v)

func show_menu(which: String) -> void:
	screen = which; _clear()
	if which == "win":
		var v := _side_panel(620)
		v.add_child(_label("金丹大成", brush, 110, GOLD))
		v.add_child(_label("THE PEAK IS YOURS", serif, 34, PAPER))
		var mins := int(G.time / 60.0)
		v.add_child(_label("The Crimson Elder lies broken on the Summit of Severed Clouds. Your golden core lights the valley like a second sun.\n\n%d foes defeated · %d missions completed · %d min %02d s" % [G.kills, _missions_done(), mins, int(G.time) % 60], sans, 22, DIM))
		var sp := Control.new(); sp.custom_minimum_size.y = 30; v.add_child(sp)
		_btn(v, "Keep wandering", func(): Main.I.mode = "play"; Touch.mouse(Input.MOUSE_MODE_CAPTURED); show_game())
		_btn(v, "Leave the mountain", func(): get_tree().quit())
		_focus_first(v)

func _missions_done() -> int:
	var n := 0
	for k in G.missions_done: n += int(G.missions_done[k])
	return n

# ───────────── settings ─────────────
func show_settings(back: Callable) -> void:
	_clear(); sub_page = true
	var v := _menu_box(1400, 0.16 if screen != "title" else 0.3)
	v.add_child(_label("OPTIONS", serif, 34, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 28 if touch else 48); v.add_child(cols)
	var lc := VBoxContainer.new(); lc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lc.add_theme_constant_override("separation", 4); cols.add_child(lc)
	var rc := VBoxContainer.new(); rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rc.add_theme_constant_override("separation", 4); cols.add_child(rc)
	_section(lc, "Display and text")
	_slider(lc, "UI scale  (%d%%)" % roundi(settings.ui_scale * 100.0), 1.2 if touch else 0.6, 1.6 if touch else 1.5, settings.ui_scale, func(x): settings.ui_scale = x)
	var us := lc.get_child(lc.get_child_count() - 1).get_child(1) as HSlider
	us.drag_ended.connect(func(_c): apply_settings(); show_settings(back))   # rebuild once the drag ends, at the new size
	_toggle(lc, "Bold text (easier to read)", "bold", back)
	_btn(lc, "Realms shown as    %s" % (("NUMBERS" if touch else "NUMBERS  (Qi Rank 3, Body Rank 2)") if settings.rank_nums else ("NAMES" if touch else "NAMES  (Foundation Establishment)")), func():
		settings.rank_nums = not settings.rank_nums; apply_settings(); show_settings(back))
	if touch == null: _toggle(lc, "Fullscreen", "fullscreen", back)
	_toggle(lc, "Show FPS", "fps", back)
	_btn(lc, "Graphics ▸", func(): show_graphics(back))
	_section(lc, "Controls")
	_slider(lc, "Mouse sensitivity", 0.3, 2.5, settings.sens, func(x): settings.sens = x; apply_settings())
	_toggle(lc, "Invert vertical look", "invert", back)
	_section(rc, "Sound")
	_slider(rc, "Master volume", 0.0, 1.0, settings.volume, func(x): settings.volume = x; apply_settings())
	_slider(rc, "Effects volume", 0.0, 1.0, settings.sfx, func(x): settings.sfx = x; apply_settings())
	_slider(rc, "Ambience volume", 0.0, 1.0, settings.amb, func(x): settings.amb = x; apply_settings())
	_slider(rc, "Music volume", 0.0, 1.0, settings.music, func(x): settings.music = x; apply_settings())
	_toggle(rc, "Mongolian throat singing (music)", "throat", back)
	_section(rc, "Comfort")
	_toggle(rc, "Reduce screen shake", "calm", back)
	var sp := Control.new(); sp.custom_minimum_size.y = 0 if touch else 16; v.add_child(sp)
	var bb := _btn(v, "BACK", func(): Main.I.save_settings(); back.call())
	bb.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_focus_first(lc)

func show_graphics(back: Callable) -> void:
	_clear()
	var v := _menu_box(860, 0.22 if screen != "title" else 0.4)
	v.add_child(_label("GRAPHICS", serif, 34, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var again := func(): show_graphics(back)
	for k in (["res", "shadows", "view", "detail", "fps_cap"] if touch else ["res", "upscale", "aa", "lighting", "shadows", "view", "detail", "fps_cap"]):
		_cycle(v, k, again)
	_toggle(v, "Retro PS2 filter", "retro", again)
	_toggle(v, "Glow", "glow", again)
	if touch == null: _toggle(v, "VSync", "vsync", again)
	var note := "448 lines with the retro filter is the intended look. Raise the render resolution for a sharper image; FSR upscales it to your screen. FSR 2 replaces TAA."
	if settings.upscale != "bilinear" and settings.res == "native": note = "FSR has nothing to upscale at native resolution: pick 720p or 1080p to gain speed."
	if touch == null: v.add_child(_label(note, sans, 16, DIM))
	_btn(v, "Reset to defaults", func():
		var d := {res = "448", upscale = "bilinear", aa = "off", shadows = "high", view = "normal", detail = "ps2", glow = true, retro = true, lighting = "enhanced"}
		for k in d: settings[k] = d[k]
		if touch: var ui_s = settings.ui_scale; _phone_defaults(); settings.ui_scale = ui_s
		apply_settings(); show_graphics(back))
	_btn(v, "BACK", func(): Main.I.save_settings(); show_settings(back))
	_focus_first(v)

## A button that steps through a setting's choices (GFX table).
func _cycle(v: Control, key: String, again: Callable) -> void:
	var opts: Array = GFX[key][1]
	var i := 0
	for j in opts.size(): if opts[j][0] == settings[key]: i = j
	_btn(v, "%s    ◂ %s ▸" % [GFX[key][0], opts[i][1]], func():
		settings[key] = opts[(i + 1) % opts.size()][0]; apply_settings(); again.call())

func _slider(v: Control, text: String, lo: float, hi: float, val: float, cb: Callable) -> void:
	var h := HBoxContainer.new(); v.add_child(h)
	var l := _label(text, sans, 21); l.custom_minimum_size.x = 290 if touch else 340; h.add_child(l)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = 0.05; s.value = val; s.custom_minimum_size = Vector2(270 if touch else 300, 48 if touch else 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(cb); h.add_child(s)

## A gold heading with a rule under it, to group a menu's rows.
func _section(v: Control, text: String) -> void:
	if v.get_child_count() > 0:
		var sp := Control.new(); sp.custom_minimum_size.y = 14; v.add_child(sp)
	v.add_child(_label(text.to_upper(), sans, 24, GOLD))
	var rule := ColorRect.new(); rule.color = Color(GOLD, 0.35); rule.custom_minimum_size.y = 2; v.add_child(rule)

func _toggle(v: Control, text: String, key: String, back: Callable) -> void:
	_btn(v, "%s    %s" % [text, "ON" if settings[key] else "OFF"], func(): settings[key] = not settings[key]; apply_settings(); show_settings(back))

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, settings.volume)))
	if lowres: _fit()
	for b in [["SFX", "sfx", 0.0], ["Amb", "amb", 0.0], ["Music", "music", -6.0]]:
		var bi := AudioServer.get_bus_index(b[0])
		if bi >= 0: AudioServer.set_bus_volume_db(bi, b[2] + linear_to_db(maxf(0.0001, settings[b[1]])))
	for k in Atmosphere.gfx: Atmosphere.gfx[k] = settings[k]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(settings.fps_cap)
	Sfx.set_throat(bool(settings.get("throat", false)))
	pix.variation_embolden = 0.55 if settings.get("bold", true) else 0.0   # thicker strokes read better at small UI scales
	if G.rank_nums != bool(settings.get("rank_nums", false)):
		G.rank_nums = bool(settings.get("rank_nums", false))
		if Main.I and Main.I.world: Main.I.world.refresh_signs()
	var m := Main.I
	if m:
		m.calm = settings.calm
		if m.cam: m.cam.sens = 0.0025 * settings.sens; m.cam.invert = settings.invert
		if m.world and m.world.atmo: m.world.atmo.apply_gfx()
	var want := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if not Touch.on and DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
		if not settings.fullscreen: DisplayServer.window_set_size(Vector2i(1600, 900))

# ───────────── record sheet ─────────────
var sheet_tab := "status"

func open_debug() -> void:
	Main.I.dialog(true)
	_clear(); screen = "debug"
	ui.add_child(DebugMenu.new(self))

func toggle_guide(topic := "") -> void:
	if screen == "guide": close_dialog(); return
	if screen == "game": Main.I.dialog(true)
	_clear(); screen = "guide"
	ui.add_child(Guide.new(self, topic))

const QuestLog := preload("res://scripts/ui/quest_log.gd")
func toggle_quests() -> void:
	if screen == "quests": close_dialog(); return
	if screen == "game": Main.I.dialog(true)
	_clear(); screen = "quests"
	ui.add_child(QuestLog.new(self))

const Crew := preload("res://scripts/ui/crew.gd")
func open_crew() -> void:
	if screen == "game": Main.I.dialog(true)
	_clear(); screen = "crew"
	ui.add_child(Crew.new(self))

func toggle_map() -> void:
	if screen == "map": close_dialog(); return
	if screen != "game" or Main.I.mode != "play": return
	Main.I.dialog(true)
	_clear(); screen = "map"
	ui.add_child(MapView.new(self))

func toggle_inv() -> void:
	if screen == "inv": close_dialog(); return
	if screen != "game" and screen != "sheet": return
	if screen == "game": Main.I.dialog(true)
	_clear(); screen = "inv"
	ui.add_child(Inventory.new(self))

func toggle_sheet() -> void:
	if screen == "sheet": close_dialog(); return
	if sheet_tab in ["gear", "herbs"]: sheet_tab = "status"
	Main.I.dialog(true)
	_show_sheet(sheet_tab)

func _show_sheet(tab: String) -> void:
	sheet_tab = tab
	_clear(); screen = "sheet"
	var v := _center_panel(1300 if touch else 1080)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6); v.add_child(hb)
	var act: Button
	for tb in [["status", "Cultivation"], ["mast", "Masteries"], ["techs", "Techniques"], ["crew", "Assistants"], ["quests", "Quests (L)"], ["inv", "Inventory (I)"], ["guide", "Guide (H)"]]:
		var b := _btn(hb, ("▸ " if tb[0] == tab else "  ") + tb[1], func():
			if tb[0] == "inv": toggle_inv()
			elif tb[0] == "guide": toggle_guide()
			elif tb[0] == "quests": toggle_quests()
			elif tb[0] == "crew": open_crew()
			else: _show_sheet(tb[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if tb[0] == tab: act = b
	match tab:
		"status": _sheet_body(v)
		"gear": _sheet_gear(v)
		"herbs": _sheet_herbs(v)
		"techs": _sheet_techs(v)
		"mast": _sheet_mast(v)
	_btn(v, "Close", close_dialog)
	act.grab_focus.call_deferred()

func _sheet(_v: Control, back: Callable) -> void:
	_clear(); sub_page = true
	var v := _center_panel(1080)
	_sheet_body(v)
	_btn(v, "Back", back)
	_focus_first(v)

func _sheet_gear(v: Control) -> void:
	v.add_child(_label("Gear  ·  better finds replace worse, the rest is melted for stones", serif, 26, GOLD))
	for slot in G.GEAR:
		var gd: Dictionary = G.GEAR[slot]
		var t := int(G.gear[slot])
		var line := ""
		var col := DIM
		if t < 0: line = "%s %s  ·  none" % [gd.g, gd.n]
		else:
			col = G.GEAR_TIER_COL[t]
			var ok := G.gear_req(slot, t)
			var req_n: String = G.bname(G.GEAR_REQ[t]) if slot == "weights" else G.qname(G.GEAR_REQ[t])
			line = "%s %s  ·  %s ×%s%s" % [gd.g, G.gear_name(slot, t), gd.stat, str(G.WEIGHT_MULT[t] if slot == "weights" else G.GEAR_MULT[t]), "" if ok else "   (dormant until %s)" % req_n]
		v.add_child(_label(line, sans, 21, col))
	v.add_child(_label("Weights are forged by Forge-master Bo in the training yard. Other gear comes from chests, elite foes and the wardens.", sans, 17, DIM))

func _sheet_herbs(v: Control) -> void:
	v.add_child(_label("Herbs  ·  harvest mastery %d  ·  alchemy mastery %d" % [G.harvest_lvl(), G.alch_lvl()], serif, 26, GOLD))
	var by := {}
	for k in G.herbs:
		var id: String = k.get_slice(":", 0)
		if not by.has(id): by[id] = []
		by[id].append(k)
	var lines := ""
	for id in G.HERBS:
		if not by.has(id): continue
		var parts := []
		var ks: Array = by[id]; ks.sort_custom(func(a, b): return int(a.get_slice(":", 1)) > int(b.get_slice(":", 1)))
		for k: String in ks: parts.append("%s ×%d" % [G.AGES[int(k.get_slice(":", 1))], int(G.herbs[k])])
		lines += "%s (%s): %s\n" % [G.HERBS[id].n, G.AFF[G.HERBS[id].aff].n, ", ".join(parts)]
	v.add_child(_label(lines if lines != "" else "No herbs. Gather them (F) where they glow in the wild.", sans, 18, PAPER))
	if G.path == "beast" and not G.herbs.is_empty():
		var best := ""
		for k in G.herbs: if best == "" or int(k.get_slice(":", 1)) > int(best.get_slice(":", 1)): best = k
		_btn(v, "妖 Eat a %s %s raw    qi ×%.2f for 60 s" % [G.AGES[int(best.get_slice(":", 1))], G.HERBS[best.get_slice(":", 0)].n, 1.1 + 0.05 * (int(best.get_slice(":", 1)) + 1)], func(): G.eat_herb(best); Sfx.play("orb0", -4.0, 0.7); _show_sheet("herbs"))
	v.add_child(_label("Timed pills  ·  active %d / %d" % [G.pills_on(), G.buff_limit()], serif, 24, GOLD))
	for b in G.buffs:
		var bn: String = "Herb meal" if b.k == "meal" else G.RECIPES[b.k].n
		v.add_child(_label("   %s  ×%.2f %s  ·  %ds left" % [bn, b.mult, "qi" if b.k == "meal" else G.RECIPES[b.k].d, int(b.t)], sans, 18, JADE))
	for k in G.elixirs:
		var r: Dictionary = G.RECIPES[k.get_slice(":", 0)]
		var gr := int(k.get_slice(":", 1))
		var gname: String = "" if k.begins_with("failed") else G.GRADES[gr] + "-grade "
		_btn(v, "%s Take a %s%s ×%d    %s" % [r.g, gname, r.n, int(G.elixirs[k]), G.elixir_text(k)], func():
			var msg := G.take_elixir(k)
			if msg != "": toast(msg, Color("ff9070"))
			else: Sfx.play("orb0", -4.0, 0.8)
			_show_sheet("herbs"))
	if G.elixirs.is_empty(): v.add_child(_label("No elixirs. Alchemist Lu will let you use her cauldron.", sans, 17, DIM))

func _sheet_mast(v: Control) -> void:
	v.add_child(_label("Arms  ·  in hand: %s%s" % [G.weapon_name(), "  (sheathed, Y to draw)" if G.sheathed else "  (Y to sheathe and fight bare-handed)"], serif, 26, GOLD))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); v.add_child(hb)
	for w in ["jian", "dao"]:
		var wd: Dictionary = G.WEAPONS[w]
		var owned := G.weapons.has(w)
		var lbl := "%s %s  ·  ×%.2f dmg, ×%.2f speed%s" % [wd.g, wd.n, wd.dmg, wd.speed, "  ·  equipped" if G.weapon == w else ("" if owned else "  ·  Forge-master Bo sells one")]
		var b := _btn(hb, lbl, func():
			G.weapon = w; Main.I.player.dress(); G.changed.emit(); G.save(); Sfx.play("clank", -6.0)
			_show_sheet("mast"), owned and G.weapon != w)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_label("Masteries  ·  rise with use; every level adds to what it governs (max 100)", serif, 24, GOLD))
	for k in G.MASTERIES:
		var md: Dictionary = G.MASTERIES[k]
		var l := G.mast_lvl(k)
		var x := float(G.mast.get(k, 0.0))
		var lo := G.mast_xp(l); var hi := G.mast_xp(l + 1)
		var frac := 1.0 if l >= G.MAST_MAX else clampf((x - lo) / (hi - lo), 0.0, 1.0)
		var bar := ""
		for i in 20: bar += "■" if i < int(frac * 20.0) else "□"
		var head := "%s %s  ·  %d %s  ·  +%d%% %s" % [md.g, md.n, l, G.mast_rank(k), roundi(md.per * l * 100.0), md.d]
		v.add_child(_label(head, sans, 20, PAPER if l > 0 else DIM))
		v.add_child(_label("      %s  %s    %s" % [bar, "max" if l >= G.MAST_MAX else "%s / %s" % [G.fmt(x - lo), G.fmt(hi - lo)], md.how], sans, 16, JADE if l > 0 else DIM))

func _sheet_techs(v: Control) -> void:
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, minf(720.0, logical.y - 300.0)); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new(); box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; box.add_theme_constant_override("separation", 4)
	if touch: v.add_child(box); sc.queue_free()   # the whole page scrolls already
	else: v.add_child(sc); sc.add_child(box)
	var head := func(t: String, sub: String):
		var l := _label("%s   ·   %s" % [t, sub], serif, 26, GOLD); box.add_child(l)
	var row := func(g: String, name: String, status: String, desc: String, have: bool):
		box.add_child(_label("%s %s  ·  %s\n      %s" % [g, name, status, desc], sans, 18, PAPER if have else DIM))
	head.call("Arts", "spend qi · Q E R")
	for i in 3:
		var a: Dictionary = G.ARTS[i]
		var ok: bool = G.realm() >= a.r
		var ml := int(G.manuals.get(["palm", "mountain", "swords"][i], 0))
		row.call(a.g, a.n, ("key %s  ·  %d qi  ·  scripture %d/3" % [a.k.to_upper(), int(a.qi), ml]) if ok else "opens at %s" % G.qname(a.r),
			[G.MANUALS.palm.desc, G.MANUALS.mountain.desc, G.MANUALS.swords.desc][i], ok)
	head.call("Combat techniques", "manuals carried by certain foes · Z X V G")
	for k in G.TECH_KEYS:
		var tc: Dictionary = G.TECHS[k]
		var have := G.techs.has(k)
		var st := "not learnt  ·  carried by %s" % tc.from
		if have: st = ("ready  ·  key %s" % tc.key) if G.tech_ready(k) else "learnt  ·  needs %s" % tc.req
		row.call(tc.g, tc.n, st, tc.d, have)
	head.call("Passive techniques", "always working once learnt")
	var sn: Dictionary = G.TECHS.sense
	row.call(sn.g, sn.n, "learnt" if G.techs.has("sense") else "not learnt  ·  carried by %s" % sn.from, sn.d, G.techs.has("sense"))
	var bm: Dictionary = G.MANUALS.body
	row.call(bm.g, bm.n, "level %d/3" % int(G.manuals.body), bm.desc, int(G.manuals.body) > 0)
	head.call("Movement", "unlocked by your qi realm")
	for mv in [["滚", "Roll", 0, "Shift", "A quick dodging roll; you slip through blows."],
			["跃", "Double Jump", 1, "Space in the air", "A second leap from thin air."],
			["冲", "Air Dash", 1, "Shift in the air", "Burst through the air once per jump; you hang for a breath."],
			["剑", "Sword Flight", 2, "Space three times", "Ride your flying sword: Space rises, Ctrl sinks, double-tap W for speed."],
			["风", "Gale Lunge", 2, "Shift while striking", "Break off a strike into a long dash that cuts every foe on its way."],
			["影", "Shadow Step", 3, "Shift again mid-roll", "Vanish and reappear several metres on (6 qi)."]]:
		var ok: bool = G.realm() >= mv[2]
		row.call(mv[0], mv[1], (mv[3]) if ok else "opens at %s" % G.qname(mv[2]), mv[4], ok)
	var st2: Dictionary = G.MANUALS.step
	row.call(st2.g, st2.n, "level %d/3" % int(G.manuals.step), st2.desc + " Shadow Step reaches further.", int(G.manuals.step) > 0)
	box.add_child(_label("Your Body realm adds 4%% running speed per realm (now ×%.2f)." % G.move_mult(), sans, 16, DIM))
	head.call("Cultivation method", "bought with merit from Archivist Shen")
	var md: Dictionary = G.METHODS[G.method]
	box.add_child(_label("%s %s  ·  tier %d\n      %s" % [md.g, md.n, int(G.methods.get(G.method, 0)) + 1, md.desc], sans, 18, PAPER))

func _sheet_body(v: Control) -> void:
	var r: Dictionary = G.realm_data()
	v.add_child(_label("%s  %s %s   ·   %s" % [r.z, G.qname(), G.stage_name(), G.body_name()], serif, 32, GOLD))
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 40); v.add_child(cols)
	var lc := VBoxContainer.new(); lc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cols.add_child(lc)
	var rc := VBoxContainer.new(); rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cols.add_child(rc)
	_section(lc, "Qi  ·  %s %s" % [G.qname(), G.stage_name()])
	if G.lvl < G.LAST:
		lc.add_child(_label("Max qi %s of %s to break through (B)\n+%s a second meditating (C)  ·  essence %s\n%s" % [
			G.fmt(G.qi_power()), G.fmt(G.qi_req(G.lvl)), G.fmt(G.qi_rate()), G.fmt(G.ess), odds_text(false)], sans, 20, PAPER))
	else: lc.add_child(_label("The peak of the qi ladder.", sans, 20, PAPER))
	_section(lc, "Body  ·  %s" % G.body_name())
	if G.blvl < G.BLAST:
		lc.add_child(_label("Tempering %s of %s to break through (Shift+B)\nPath, robe and manual bonuses count at reduced strength\n+%s a second training (T)\n%s" % [
			G.fmt(G.body_power()), G.fmt(G.body_req(G.blvl)), G.fmt(G.body_rate()), odds_text(true)], sans, 20, PAPER))
	else: lc.add_child(_label("The peak of the body ladder.", sans, 20, PAPER))
	_section(rc, "Strength")
	rc.add_child(_label("Health %s  ·  Qi %s  ·  Strike %s\nFatigue %d%s" % [G.fmt(G.max_hp()), G.fmt(G.max_qi()), G.fmt(G.power()), int(G.fatigue), "  (no breakthroughs above 20)" if G.fatigue > 20.0 else ""], sans, 20, PAPER))
	_section(rc, "Possessions and deeds")
	rc.add_child(_label("Spirit stones %s  ·  Sect merit %d\nFoes defeated %d  ·  Missions %d" % [G.fmt(G.stones), G.merit, G.kills, _missions_done()], sans, 20, PAPER))
	v = lc   # path, manuals and what comes next go under the qi and body
	_section(v, "Path")
	# path and reputation
	var ps := ""
	if G.path == "":
		ps = "No path chosen yet." + (" Speak with Elder Wen, or seek the Veiled Man at the Sunken Shrine." if G.realm() >= 1 else " Paths open at Qi Condensation.")
	else:
		var pd: Dictionary = G.PATHS[G.path]
		ps = "%s %s%s\n" % [pd.g, pd.n, (" · " + pd.subs[G.sub].n) if G.sub != "" else ""]
		match G.path:
			"righteous": ps += "Unbroken cultivation ×%.2f · renown ×%.2f" % [G.serene_mult(), G.rep_mult()]
			"demonic": ps += "Infamy's gift %d%% · health ×%.2f · blood stones ×%.2f (%d)%s" % [roundi(G.infamy_k() * 100.0), G.path_hp(), G.blood_gain_mult(), G.blood, ("  ·  burning ×%.3f for %s" % [G.blood_mult(), clock(G.blood_left())]) if G.blood_fire() > 0 else ""]
			"beast": ps += "Beast core refined %d× · qi ×%s · renown: speed and gathering +%d%%" % [G.core, G.fmt(G.core_mult()) if G.core_mult() >= 10.0 else "%.2f" % G.core_mult(), roundi(G.beast_k() * 100.0)]
	ps += "\n%s %s" % ["Renown" if G.rep >= 0.0 else "Infamy", G.fmt(absf(G.rep))]
	var mt := G.method_tier()
	ps += "   ·   Method: %s (%s)" % [G.METHODS[G.method].n, G.METHOD_TIERS[maxi(mt, 0)]]
	v.add_child(_label(ps, sans, 19, Color("e8d8b8")))
	var ms := ""
	for k in G.MANUALS: ms += "%s %s   " % ["●".repeat(int(G.manuals[k])) + "○".repeat(3 - int(G.manuals[k])), G.MANUALS[k].n]
	_section(rc, "Manuals")
	rc.add_child(_label(ms.strip_edges().replace("   ", "\n"), sans, 18, DIM))
	if G.blood > 0:
		_section(rc, "Blood stones  ·  %s" % G.fmt(G.blood))
		blood_row(rc, func(): _show_sheet("status"))
	var next := "Next: "
	match G.realm():
		0: next += "reach Qi Condensation to learn Mountain Fall, the double jump and to choose a path."
		1: next += "reach Foundation Establishment to learn Flying Swords and sword riding."
		2: next += "survive the tribulation into Golden Core. Train your body too: foes grow with you."
		_:
			if not G.won: next += "the Crimson Elder waits on the summit."
			elif G.lvl < G.LAST: next += "climb on toward %s. Seek richer qi zones and harsher training grounds." % G.qname(G.realm() + 1)
			else: next += "you stand at the peak. Wander as you will."
	v.add_child(_label(next, sans, 19, JADE))

## Buttons that burn blood stones, a handful or many at once, and what burns already.
func blood_row(v: Control, after: Callable) -> void:
	var line := "Every stone burnt at once adds ×0.001 to qi, training and breakthrough speed for 10 min"
	var fires := G.blood_fires.keys(); fires.sort_custom(func(a, b): return int(a) > int(b))
	for i in fires.size(): line += "\n%s %s stone%s, ×%.3f for %s" % ["Burning:" if i == 0 else "Waiting:", fires[i], "" if int(fires[i]) == 1 else "s", G.blood_worth(int(fires[i])), clock(G.blood_left(int(fires[i])))]
	v.add_child(_label(line, sans, 18, Color("ff8a8a")))
	var row := HFlowContainer.new(); row.add_theme_constant_override("h_separation", 8); v.add_child(row)
	var sizes := [1, 5, 10, 20, 50, 100].filter(func(n): return n <= G.blood)
	if not G.blood in sizes: sizes.append(G.blood)
	for n: int in sizes:
		var b := _btn(row, "All %s" % G.fmt(n) if n == G.blood and n > 1 else str(n), func():
			if G.burn_blood(n): Sfx.play("cast", -4.0, 0.7); G.save()
			after.call())
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size = Vector2(64, 60 if Touch.on else 40)

# ───────────── dialogue and shops ─────────────
func open_npc(n: Node) -> void:
	dlg_npc = n
	Main.I.dialog(true, n)
	Sfx.play("page", -8.0)
	_npc_page(n.id, n.title)

## The masters of the three path halls: they take in the pathless, bless their own for merit, and turn others away.
func _path_master_page(id: String, who: String, note := "") -> void:
	var k := id.get_slice("_", 0)
	var hall: String = Terrain.PATH_HALLS[k].n
	var pd: Dictionary = G.PATHS[k]
	var v: VBoxContainer
	var greet: Dictionary = {righteous = "Welcome to the %s. We guard the weak and keep the heavens' balance." % hall,
		demonic = "The %s receives you. Speak softly. The lotus is listening." % hall,
		beast = "Ha! The %s. Sit, eat, fight someone. In that order or any." % hall}
	if G.path == k:
		var cost := 5 * (1 + G.realm())
		v = _page(who, (note + "\n\n" if note != "" else "") + greet[k] + "\n\nOur terrace and proving ring are yours to use, and only yours. For %d sect merit I can lay the hall's blessing on you: %s ×1.5 for 15 minutes." % [cost, G.RECIPES["bless_" + k].d])
		_btn(v, "%s Receive the blessing    %d merit" % [pd.g, cost], func():
			G.merit -= cost
			for bf in G.buffs:
				if bf.k == "bless_" + k: G.buffs.erase(bf); break
			G.buffs.append({k = "bless_" + k, stat = G.RECIPES["bless_" + k].stat, mult = 1.5, t = 900.0})
			G.changed.emit(); G.save(); Sfx.play("gong", -10.0, 1.3, 0.0)
			_path_master_page(id, who, "Go, and walk it well."), G.merit >= cost)
	elif G.path == "" and G.realm() >= 1:
		v = _page(who, greet[k] + "\n\nYou walk no path yet. I can set your feet on ours.")
		_btn(v, "Ask to walk the %s" % pd.n, func(): _choose_path_page(id, who, [k], pd.desc))
	elif G.path == "":
		v = _page(who, greet[k] + "\n\nCome back when qi stirs in you (Qi Condensation), and we will talk of paths.")
	else:
		v = _page(who, "You walk the %s. Our grounds will not answer you, but you may rest here in peace." % G.PATHS[G.path].n)
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

## Waystones: attune on first touch; travel to any attuned stone (not mid-fight or under the tribulation).
func open_waystone(pk: Pickup) -> void:
	if not G.ways.has(pk.id):
		G.ways[pk.id] = true; G.save()
		Sfx.play("gong", -12.0, 1.5, 0.0); Fx.ring(pk.global_position, Color("8fe9ff"), 3.0, 0.6)
		toast("Attuned to the %s waystone" % pk.herb, Color("8fe9ff"))
	dlg_npc = null
	Main.I.dialog(true)
	Sfx.play("page", -8.0)
	var busy: bool = Main.I.director.in_combat() or Main.I.director.trib != null
	var v := _page(pk.title, "The stone hums. Name an attuned waystone and step through." if not busy else "The stone will not answer while blood is up or the heavens are watching.")
	for ws in Main.I.world.pickups:
		if not is_instance_valid(ws) or ws.kind != "waystone" or ws == pk: continue
		var known: bool = G.ways.has(ws.id)
		var dist: float = ws.global_position.distance_to(pk.global_position)
		_btn(v, ("%s    %d m" % [ws.herb, roundi(dist)]) if known else "· · ·   not yet attuned", func():
			close_dialog()
			var p: Player = Main.I.player
			Fx.burst(p.chest(), Color("8fe9ff"), 30, 4.0, 0.2, 0.6, 0.0)
			p.ride = false; p.velocity = Vector3.ZERO
			p.global_position = ws.global_position + ws.global_basis.z * 2.2 + Vector3(0, 0.3, 0)
			Main.I.cam.target = p.global_position + Vector3(0, 1.5, 0)
			Sfx.play("cast", -4.0, 0.7); Fx.ring(p.global_position, Color("8fe9ff"), 3.0, 0.6)
			toast("You step out at the %s waystone" % ws.herb, Color("8fe9ff")), known and not busy)
	_btn(v, "Leave", close_dialog)
	_focus_first(v)

func close_dialog() -> void:
	_clear(); screen = "game"
	Main.I.dialog(false)

func _page(name_text: String, body: String) -> VBoxContainer:
	var n := dlg_npc
	_clear(); dlg_npc = n; screen = "dialog"
	var v := _center_panel(1300 if touch else 1100, true)
	v.add_child(_label(name_text, serif, 30, GOLD))
	var rule := ColorRect.new(); rule.color = Color("b48a3c"); rule.custom_minimum_size.y = 2; v.add_child(rule)
	v.add_child(_label(body, sans, 22, PAPER))
	var sp := Control.new(); sp.custom_minimum_size.y = 6; v.add_child(sp)
	return v

func _choose_path_page(id: String, who: String, keys: Array, intro: String) -> void:
	var v := _page(who, intro)
	for k in keys:
		var pd: Dictionary = G.PATHS[k]
		_btn(v, "%s %s\n      %s" % [pd.g, pd.n, pd.desc], func():
			G.path = k; Taiji.prewarm(k); G.changed.emit(); G.save()
			Sfx.play("gong", -4.0, 0.7, 0.0); Main.I.player.hp = Main.I.player.max_hp()
			banner(pd.n, "The road is chosen. There is no turning back.", 4.0)
			_npc_page(id, who))
	_btn(v, "Not yet", func(): _npc_page(id, who))
	_focus_first(v)

func _choose_sub_page(id: String, who: String) -> void:
	var pd: Dictionary = G.PATHS[G.path]
	var v := _page(who, "Every path forks. Lean one way, and the other closes.")
	for k in pd.subs:
		var sd: Dictionary = pd.subs[k]
		_btn(v, "%s\n      %s" % [sd.n, sd.d], func():
			G.sub = k; G.changed.emit(); G.save(); Main.I.player.hp = Main.I.player.max_hp()
			Sfx.play("gong", -6.0, 0.9, 0.0); banner(sd.n, pd.n, 3.0)
			_npc_page(id, who))
	_btn(v, "Not yet", func(): _npc_page(id, who))
	_focus_first(v)

func _npc_page(id: String, who: String, note := "") -> void:
	var v: VBoxContainer
	match id:
		"elder":
			if not G.met_elder:
				G.met_elder = true
				v = _page(who, "So the new disciple finally rises from the array. Listen well. Qi gathers in all living things. Strike down the beasts and bandits that plague our valley and their essence flows to you. Sit and refine it (C). Train your body (T) as hard as your breath, for foes grow with you.\n\nEach realm has nine stages, and every realm's last barrier calls down heavenly lightning. Keep moving and do not stand in the marked circles.\n\nThe sect asks for help with its troubles. Serve it, and the alchemist and archivist will serve you.")
			elif G.mission_ready():
				var mm: Dictionary = G.MISSIONS[G.mission]
				var st := G.mission_stones(mm); var me := G.mission_merit(mm); var rp := G.mission_rep(mm)
				G.turn_in()
				Sfx.play("coin", -4.0); Sfx.play("gong", -14.0, 1.6, 0.0)
				v = _page(who, "%s Well done.\n\nYou receive %s spirit stones, %d sect merit and %s renown." % [mm.n + ".", G.fmt(st), me, G.fmt(rp)])
			elif G.mission != "":
				var m: Dictionary = G.MISSIONS[G.mission]
				v = _page(who, "%s\n\nProgress: %d / %d. %s." % [m.text, G.mission_n, m.count, m.where])
				_btn(v, "Abandon this task", func(): G.mission = ""; G.mission_n = 0; G.changed.emit(); _npc_page(id, who))
			else:
				v = _page(who, note if note != "" else "The sect has work for capable hands. Choose a task.")
				for k in G.MISSIONS:
					var m: Dictionary = G.MISSIONS[k]
					var done := int(G.missions_done.get(k, 0))
					var ok: bool = G.realm() >= int(m.get("req", 0))
					_btn(v, ("%s    %s stones · %d merit%s" % [m.n, G.fmt(G.mission_stones(m)), G.mission_merit(m), "   (done ×%d)" % done if done else ""]) if ok else "%s    needs %s" % [m.n, G.qname(m.req)], func():
						G.mission = k; G.mission_n = 0; G.changed.emit()
						toast("New task: " + m.n, GOLD)
						_npc_page(id, who), ok)
			if G.realm() >= 1 and G.path == "":
				_btn(v, "Ask about the paths of cultivation", func(): _choose_path_page(id, who, ["righteous", "beast"],
					"Now that qi stirs in you, you must choose how you will walk.\n\nThe Righteous Path rewards patience and good deeds. The Beast Path grows a core of wild power that hungers for spirit stones.\n\nThere is a third road. I will not teach it. Some say a veiled man at the Sunken Shrine does."))
			elif G.path in ["righteous", "beast"] and G.sub == "" and G.realm() >= 2:
				_btn(v, "Ask how to deepen your path", func(): _choose_sub_page(id, who))
			elif G.path == "demonic":
				v.add_child(_label("The elder's eyes narrow. He knows what you have become.", sans, 18, Color("e0a0a0")))
			_btn(v, "Ask about the realms", func(): _page_lore(id, who))
		"veiled":
			if G.path != "" and G.path != "demonic":
				v = _page(who, "You walk another road. The shrine has nothing for you. Begone.")
			elif G.realm() < 1:
				v = _page(who, "A mortal. Come back when qi stirs in your dantian.")
			elif G.path == "":
				v = _page(who, "The sect teaches you to sip qi like tea. Blood is faster.")
				_btn(v, "Hear of the Demonic Path", func(): _choose_path_page(id, who, ["demonic"],
					"Take the Demonic Path and your flesh hardens, your blows bite and every corpse pays you. The heavens will like you less. So will the sect.\n\nThe more the valley fears you, the harder you are to kill."))
			else:
				var body := "Blood stones: %d. Infamy: %s." % [G.blood, G.fmt(maxf(0.0, -G.rep))]
				if note != "": body = note + "\n\n" + body
				if G.dark_ready():
					var dm: Dictionary = G.DARK[G.dark]
					var bl := G.dark_blood(dm)
					G.dark_turn_in(); Sfx.play("coin", -4.0); Sfx.play("thunder", -16.0)
					body = "It is done, then. %d blood stones, and the valley whispers your name.\n\n" % bl + body
				v = _page(who, body)
				if G.dark != "":
					var dm: Dictionary = G.DARK[G.dark]
					v.add_child(_label("%s: %d / %d" % [dm.n, G.dark_n, dm.count], sans, 19, Color("e0a0a0")))
				else:
					for k in G.DARK:
						var dm: Dictionary = G.DARK[k]
						_btn(v, "%s    %d blood stones · infamy\n      %s" % [dm.n, G.dark_blood(dm), dm.text], func():
							G.dark = k; G.dark_n = 0; G.changed.emit(); toast("Dark contract: " + dm.n, Color("e0465a")); _npc_page(id, who))
				if G.sub == "" and G.realm() >= 2:
					_btn(v, "Ask how to deepen your path", func(): _choose_sub_page(id, who))
		"alchemist":
			v = _page(who, (note + "\n\n" if note != "" else "") + "Pills, refined in the cauldron this very morning. Spirit stones only. You carry %s." % G.fmt(G.stones))
			for k in G.SHOP_PILLS:
				var p: Dictionary = G.RECIPES[k]
				var price := G.pill_price(k)
				_btn(v, "%s %s    %s stones    (own %d)\n      Low grade: %s" % [p.g, p.n, G.fmt(price), G.pill_count(k), G.pill_text(k, 0, G.SHOP_Q)], func():
					G.stones -= price; G.add_pill(k, 0, G.SHOP_Q); Sfx.play("coin", -4.0)
					_npc_page(id, who, "A %s. Use it well." % p.n), G.stones >= price)
			_btn(v, "Use the cauldron (alchemy)", func(): _concoct_page(id, who))
			if G.meridians < G.PILL_QUESTS.size():
				_btn(v, "Open your meridians    timed pills at once: %d of %d%s" % [G.buff_limit(), G.PILL_QUESTS.size() + 1, "  ·  task done" if G.pq_ready() else ""], func(): _meridian_page(id, who))
			if G.path == "beast":
				var cc := G.core_cost()
				_btn(v, "妖 Refine your beast core    %s stones\n      Qi gathering ×1.48 (now ×%.2f). Each refinement costs ten times the last." % [G.fmt(cc), G.core_mult()], func():
					G.stones -= cc; G.core += 1; G.changed.emit(); Sfx.play("gong", -6.0, 0.7, 0.0); Sfx.play("coin", -4.0)
					Fx.ring(Main.I.player.global_position, Color("e0a050"), 5.0, 0.6)
					_npc_page(id, who, "The core drinks the stones and burns brighter. Refinement %d." % G.core), G.stones >= cc)
		"archivist":
			v = _page(who, (note + "\n\n" if note != "" else "") + "The scripture hall lends its manuals to those who have earned merit. You hold %d merit." % G.merit)
			for k in G.MANUALS:
				var m: Dictionary = G.MANUALS[k]
				var l := int(G.manuals[k])
				if l >= 3:
					_btn(v, "%s %s    mastered" % [m.g, m.n], func(): pass, false)
				else:
					var cost: int = m.cost[l]
					_btn(v, "%s %s    level %d → %d    %d merit\n      %s" % [m.g, m.n, l, l + 1, cost, m.desc], func():
						G.merit -= cost; G.manuals[k] = l + 1; G.changed.emit(); Sfx.play("page", -2.0); Sfx.play("gong", -16.0, 1.8, 0.0)
						if k == "body": Main.I.player.hp = Main.I.player.max_hp()
						_npc_page(id, who, "You have comprehended level %d of the %s." % [l + 1, m.n]), G.merit >= cost)
			_btn(v, "Cultivation methods (how you gather qi and break barriers)", func(): _methods_page(id, who))
		"smith":
			_smith_page(id, who, note); return
		"gate":
			var tips := [
				"The Black Ridge bandit camp lies south-west, past the river. They come in numbers. Use your dodge.",
				"Spirit foxes haunt the eastern pines. They lunge from afar, so watch for the red glow before they spring.",
				"The Sunken Shrine in the south-east reeks of demonic qi. Guard just before a bolt strikes and you will throw it back.",
				"Train your body (T) in our yard. Out in the valley the Cold Torrent Ford, the Ember Spring, the Scorched Ridge and the Frost Pass temper it far faster, if you can bear them.",
				"Qi pools richer in the Whispering Pine Glade, the Sunken Ley Font and on the summit. They say a terrace floats in the clouds east of the sect, for those who can fly.",
				"The valley guards by the bridge keep the road. Leave them be. Killing them would stain your name.",
				"Tired? Fatigue blocks breakthroughs. Sit, or have a cup at the tea house.",
				"Herbs glow in the pines, the meadows and the harsh places. The older ones grow where it is dangerous. Alchemist Lu brews them into pills.",
				"Chests lie about the valley. The richest are where no sane disciple goes: the ridge, the pass, the summit, the terrace in the clouds.",
				"An assassin in black haunts the pines. If she vanishes, turn around.",
				"Iron Tiger Wu leads the Black Ridge when he is about. They say he carries a manual on qi release.",
			]
			v = _page(who, tips[int(G.time / 7.0) % tips.size()])
		"keeper":
			var price := 1 + G.realm()
			v = _page(who, "Welcome, traveller. The valley road is not what it was. A cup of cloud-mist tea? It mends body and qi alike, and eases a weary spirit.")
			_btn(v, "Share a cup    %d stones" % price, func():
				G.stones -= price; var p := Main.I.player; p.hp = p.max_hp(); p.qi = p.max_qi(); G.fatigue = maxf(0.0, G.fatigue - 40.0); G.changed.emit(); Sfx.play("coin", -6.0)
				_page_simple(who, "Warmth spreads through your meridians. Health and qi restored, and your weariness eases."), G.stones >= price)
		"merchant":
			_market_page(id, who, note); return
		"herbmaster":
			_herbmaster_page(id, who, note); return
		"gambler":
			_gamble_page(id, who, note); return
		"righteous_master", "demonic_master", "beast_master":
			_path_master_page(id, who, note); return
		_:
			if id.begins_with("folk_"): v = _page(who, Outlands.folk_talk(id))
			elif id.begins_with("pathdisc_"): v = _page(who, Outlands.path_talk(id))
			elif id.begins_with("townfolk_") or id.begins_with("townguard_") or id.begins_with("walker_"): v = _page(who, SectTowns.talk(id))
			elif id.begins_with("wallguard_"): v = _page(who, LongWall.talk(id))
			else: v = _page(who, "...")
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

## Gambler Qian: Big/Small dice and stone gambling.
var _stake_i := 0
func _gamble_page(id: String, who: String, note := "") -> void:
	var st: Array = G.gamble_stakes()
	var stake: int = st[_stake_i]
	var v := _page(who, (note + "\n\n" if note != "" else "") + "Three dice under the cup, or a rough stone under the knife. Fortune favours the bold, and the house favours itself. You carry %s stones." % G.fmt(G.stones))
	_btn(v, "Stake: %s stones   (change)" % G.fmt(stake), func(): _stake_i = (_stake_i + 1) % st.size(); _gamble_page(id, who))
	for bet in [["big", "Bet Big (11–17)    pays 1:1"], ["small", "Bet Small (4–10)    pays 1:1"], ["triple", "Bet a Triple    pays 30:1"]]:
		_btn(v, bet[1], func():
			var r := G.dice(bet[0], stake)
			Sfx.play("coin", -6.0, 1.3 if r.win else 0.8)
			var face := " ".join(r.dice.map(func(x): return str(x)))
			_gamble_page(id, who, "The cup lifts: %s = %d%s.  %s %s stones." % [face, r.sum, "  (a triple!)" if r.triple else "", "You win" if r.win else "You lose", G.fmt(absi(r.net))]), G.stones >= stake)
	_btn(v, "石 Buy a rough spirit stone and cut it    %s stones" % G.fmt(stake), func():
		var r := G.cut_stone(stake)
		Sfx.play("hit_heavy", -8.0, 1.4)
		var msg: String = {dud = "Grey rock all the way through. Nothing.", chips = "A few spirit chips: %s stones." % G.fmt(r.got),
			vein = "A thin vein of spirit jade! %s stones." % G.fmt(r.got), core = "A spirit core glows inside! %s stones." % G.fmt(r.got),
			herb = "Sealed in the stone: an ancient %s!" % r.herb, heart = "A Stone Heart, humming with qi! %s stones!" % G.fmt(r.got),
			jackpot = "The whole market goes quiet. An Immortal's Marrow stone: %s stones!!" % G.fmt(r.got)}[r.what]
		_gamble_page(id, who, msg), G.stones >= stake)
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

## Peddler Gao at Red Lantern Market: everyday pills a little cheaper than the sect's, and low-tier gear a little dearer than the smith's.
func _market_page(id: String, who: String, note := "") -> void:
	var v := _page(who, (note + "\n\n" if note != "" else "") + "Pills, blades, robes! Cheaper than any sect, and nobody asks which sect you come from. You carry %s stones." % G.fmt(G.stones))
	for k in ["heal", "spirit", "calm", "essence"]:
		var p: Dictionary = G.RECIPES[k]
		var price := maxi(1, int(roundf(G.pill_price(k) * (0.8 if k != "essence" else 1.25))))
		_btn(v, "%s %s    %s stones    (own %d)" % [p.g, p.n, G.fmt(price), G.pill_count(k)], func():
			G.stones -= price; G.add_pill(k, 0, G.SHOP_Q); Sfx.play("coin", -4.0)
			_market_page(id, who, "One %s. No refunds." % p.n), G.stones >= price)
	for slot in ["sword", "robe"]:
		for tier in [1, 2]:
			if int(G.gear[slot]) >= tier: continue
			var cost := int([0, 360, 3200][tier] * G.stone_scale())
			_btn(v, "%s %s    %s stones    %s ×%s%s" % [G.GEAR[slot].g, G.gear_name(slot, tier), G.fmt(cost), G.GEAR[slot].stat, str(G.GEAR_MULT[tier]),
				"" if G.gear_req(slot, tier) else "   (needs %s)" % G.qname(G.GEAR_REQ[tier])], func():
				G.stones -= cost; G.give_gear(slot, tier); G.save(); Sfx.play("coin", -4.0); Sfx.play("clank", -6.0)
				_market_page(id, who, "Fell off a caravan. Fits you well, though."), G.stones >= cost and G.gear_req(slot, tier))
			break
	_btn(v, "Ask about the sects", func(): _page_simple(who, Outlands.folk_talk("folk_1_0")))
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

func _methods_page(id: String, who: String, note := "") -> void:
	var v := _page(who, (note + "\n\n" if note != "" else "") + "A method shapes how you breathe. Practise one at a time. Higher tiers open with higher realms. You hold %d merit." % G.merit)
	for k in G.METHODS:
		var m: Dictionary = G.METHODS[k]
		var tier := G.method_tier(k)
		var cur := "   (practising)" if G.method == k else ""
		var stat := "qi ×%s · breakthrough ×%s" % [str(m.qi[maxi(tier, 0)]), str(m.bt[maxi(tier, 0)])]
		v.add_child(_label("%s %s  ·  %s%s\n      %s" % [m.g, m.n, (G.METHOD_TIERS[tier] + "  ·  " + stat) if tier >= 0 else "not learnt", cur, m.desc], sans, 19, PAPER))
		if tier >= 0 and G.method != k:
			_btn(v, "      Practise the %s" % m.n, func(): G.method = k; G.changed.emit(); _methods_page(id, who, "You turn your breath to the %s." % m.n))
		if tier < G.METHOD_TIERS.size() - 1:
			var nt := tier + 1; var cost: int = G.METHOD_COST[nt]; var req: int = G.METHOD_REQ[nt]
			if G.realm() < req:
				_btn(v, "      %s tier needs %s" % [G.METHOD_TIERS[nt], G.qname(req)], func(): pass, false)
			else:
				_btn(v, "      Study the %s tier    %d merit    (qi ×%s · breakthrough ×%s)" % [G.METHOD_TIERS[nt], cost, str(m.qi[nt]), str(m.bt[nt])], func():
					G.merit -= cost; G.methods[k] = nt
					if tier < 0: G.method = k
					G.changed.emit(); Sfx.play("page", -2.0); Sfx.play("gong", -16.0, 1.8, 0.0)
					_methods_page(id, who, "You have grasped the %s tier of the %s." % [G.METHOD_TIERS[nt], m.n]), G.merit >= cost)
	_btn(v, "Back", func(): _npc_page(id, who))
	_focus_first(v)

const Cauldron := preload("res://scripts/ui/cauldron.gd")
func _concoct_page(id: String, who: String) -> void:
	var n := dlg_npc
	_clear(); dlg_npc = n; screen = "dialog"
	ui.add_child(Cauldron.new(self, func(): _npc_page(id, who)))

func _smith_page(id: String, who: String, note := "") -> void:
	var v := _page(who, (note + "\n\n" if note != "" else "") + "Weights for the yard, and honest steel for beginners. Anything finer you will have to take from someone. You carry %s stones." % G.fmt(G.stones))
	var wt := int(G.gear.weights)
	if wt < 5:
		var nt := wt + 1; var cost: int = int(G.WEIGHT_COST[nt])
		var ok: bool = G.brealm() >= G.GEAR_REQ[nt]
		_btn(v, "钧 %s    %s stones    training ×%s%s" % [G.gear_name("weights", nt), G.fmt(cost), str(G.WEIGHT_MULT[nt]), "" if ok else "   (needs %s)" % G.bname(G.GEAR_REQ[nt])], func():
			G.stones -= cost; G.gear.weights = nt; G.changed.emit(); G.save(); Sfx.play("coin", -4.0); Sfx.play("hit_heavy", -8.0, 0.6)
			_smith_page(id, who, "Strap these on and feel the ground pull at you."), G.stones >= cost and ok)
	else:
		_btn(v, "钧 Mountain Weights    you carry the heaviest I have", func(): pass, false)
	if not G.weapons.has("dao"):
		var dp := int(G.WEAPONS.dao.price * G.stone_scale())
		_btn(v, "刀 Dao saber    %s stones    heavier, wider cuts (blade mastery)" % G.fmt(dp), func():
			G.stones -= dp; G.weapons.dao = true; G.save(); Sfx.play("coin", -4.0); Sfx.play("clank", -6.0)
			_smith_page(id, who, "A dao wants a firm wrist. Swap blades in your cultivation record (Tab, Masteries)."), G.stones >= dp)
	for slot in ["sword", "robe"]:
		for tier in 2:
			if int(G.gear[slot]) >= tier: continue
			var cost := int(G.SMITH_COST[slot][tier] * G.stone_scale())
			_btn(v, "%s %s    %s stones    %s ×%s" % [G.GEAR[slot].g, G.gear_name(slot, tier), G.fmt(cost), G.GEAR[slot].stat, str(G.GEAR_MULT[tier])], func():
				G.stones -= cost; G.give_gear(slot, tier); G.save(); Sfx.play("coin", -4.0); Sfx.play("clank", -6.0)
				_smith_page(id, who, "Good steel. Look after it."), G.stones >= cost and G.gear_req(slot, tier))
			break
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

## Alchemist Lu's five tasks: each opens a meridian, so one more timed pill can work at once.
func _meridian_page(id: String, who: String, note := "") -> void:
	var v: VBoxContainer; var q := G.pill_quest(); var now := "You can bear %d timed pill%s at once." % [G.buff_limit(), "" if G.buff_limit() == 1 else "s"]; var head := note + "\n\n" if note != "" else ""
	if q.is_empty(): v = _page(who, head + "All six of your meridians stand open. No body holds more. " + now)
	elif G.realm() < q.req: v = _page(who, "%s%s The next meridian would tear if I touched it now. Come back when you have broken through to %s." % [head, now, G.qname(q.req)])
	elif not G.pq_on:
		v = _page(who, "%s%s\n\nTask: %s" % [head, now, q.text])
		_btn(v, "Accept: %s" % q.n, func(): G.pq_on = true; G.pq_n = 0; G.changed.emit(); G.save(); toast("New task: " + q.n, Color("a8f0a0")); _meridian_page(id, who))
	else:
		v = _page(who, "%s%s\n\nProgress: %d / %d." % [head, q.text, G.pq_count(), q.count])
		_btn(v, "Hand over %d herbs (the youngest that will do)" % q.count if q.kind == "deliver" else "Let her open the meridian", func():
			if not G.open_meridian(): return
			Sfx.play("gong", -10.0, 1.4, 0.0); Fx.ring(Main.I.player.global_position, JADE, 4.0, 0.6)
			banner("A meridian opens", "You can bear %d timed pills at once now." % G.buff_limit(), 3.0)
			_meridian_page(id, who, "Breathe. There. It holds."), G.pq_ready())
	_btn(v, "Back", func(): _npc_page(id, who))
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

## Herb-mistress Yun: three tasks, each hires a harvesting assistant; the crew takes its orders here too.
func _herbmaster_page(id: String, who: String, note := "") -> void:
	var crew := "You have %d of 3 assistants%s." % [G.assistants, (", and each gathers once every %d seconds" % roundi(G.assistant_time())) if G.assistants > 0 else ""]
	var v: VBoxContainer
	if G.assistants >= 3:
		v = _page(who, (note + "\n\n" if note != "" else "") + "All three of my best pickers work for you now. They roam the patches and bring you what they cut. The better you know herbs, the faster they work. " + crew)
	elif not G.hq_on:
		var q: Dictionary = G.HERB_QUESTS[G.assistants]
		v = _page(who, (note + "\n\n" if note != "" else "") + "My pickers can work your herb patches while you cultivate, if you prove you respect the craft. The better you know herbs yourself, the faster they work. " + crew + "\n\nTask: " + q.text)
		_btn(v, "Accept: %s" % q.n, func(): G.hq_on = true; G.hq_n = 0; G.changed.emit(); toast("New task: " + q.n, Color("a8f0a0")); _herbmaster_page(id, who))
	else:
		var q: Dictionary = G.HERB_QUESTS[G.assistants]
		if q.kind == "deliver":
			var old := []
			for k in G.herbs:
				if int(k.get_slice(":", 1)) >= 2: for i in int(G.herbs[k]): old.append(k)
			v = _page(who, "%s\n\nYou carry %d herbs of a hundred years or older." % [q.text, old.size()])
			_btn(v, "Hand over six", func():
				for i in 6:
					var k: String = old[i]
					G.herbs[k] = int(G.herbs[k]) - 1
					if G.herbs[k] <= 0: G.herbs.erase(k)
				G.hq_n = q.count; _hire(id, who), old.size() >= 6)
		elif G.hq_n >= q.count:
			v = _page(who, "Well done. That is how it is done.")
			_btn(v, "Claim your assistant", func(): _hire(id, who))
		else:
			v = _page(who, "%s\n\nProgress: %d / %d. %s" % [q.text, G.hq_n, q.count, crew])
	if G.assistants > 0: _btn(v, "Tell your assistants what to gather", open_crew)
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

func _hire(id: String, who: String) -> void:
	G.assistants += 1; G.hq_on = false; G.hq_n = 0; G.changed.emit(); G.save()
	Sfx.play("coin", -4.0); Sfx.play("gong", -14.0, 1.6, 0.0)
	banner("Harvesting assistant hired", "%d of 3: tell them what to gather in the record (Tab, Assistants)." % G.assistants, 3.0)
	_herbmaster_page(id, who, "A picker joins your service.")

func _page_simple(who: String, text: String) -> void:
	var v := _page(who, text)
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

func _page_lore(id: String, who: String) -> void:
	var v := _page(who, "Three hundred realms, nine stages each. Qi Condensation lets you leap twice and bring down the mountain. Foundation lets you command flying swords and ride upon them. Golden Core, Nascent Soul, Spirit Severing and on, up to the Golden Immortals, whom no one here has seen. The oldest books count on from there, to a last gate they call True Ascendance.\n\nThe body has its own ladder: from Skin Tempering to the True Divine Body. Neglect it and even a bandit's saber will find you.\n\nThe Crimson Elder, a traitor to this sect, waits on the summit for any who form a core. Do not climb before you are ready.")
	_btn(v, "Back", func(): _npc_page(id, who))
	_btn(v, "Farewell", close_dialog)
	_focus_first(v)

# ───────────── bug reports (F8) ─────────────
func open_bug_report() -> void:
	var m := Main.I
	if m == null or m.mode == "loading" or screen == "bug" or screen == "loading": return
	var shot := BugReport.grab()
	_bug = {screen = screen, mode = m.mode, mouse = Input.mouse_mode, shot = shot, cat = 0}
	bug_was_paused = get_tree().paused
	get_tree().paused = true; m.mode = "bug"; screen = "bug"
	Touch.mouse(Input.MOUSE_MODE_VISIBLE)
	ui.visible = false
	_bug_box()

func _bug_box() -> void:
	for c in bug_layer.get_children(): c.queue_free()
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.offset_left = -560; pc.offset_right = 560
	if touch: pc.set_anchors_preset(Control.PRESET_CENTER_TOP); pc.grow_vertical = Control.GROW_DIRECTION_END; pc.offset_left = -560; pc.offset_right = 560; pc.offset_top = 10
	bug_layer.add_child(pc)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); pc.add_child(v)
	v.add_child(_label("REPORT A BUG", serif, 34, GOLD))
	v.add_child(_label("The game is paused and this frame was captured. Say what happened and what you expected.", sans, 20, DIM))
	var te := TextEdit.new(); te.custom_minimum_size = Vector2(1060, 130 if touch else 260); te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	te.placeholder_text = "e.g. walked into the tea house wall and got stuck"
	v.add_child(te)
	var h := HBoxContainer.new(); v.add_child(h)
	var cat := _btn(h, "", func(): pass)
	cat.text = "CATEGORY    ◀ %s ▶" % BUG_CATS[_bug.cat]
	for conn in cat.pressed.get_connections(): cat.pressed.disconnect(conn.callable)
	cat.pressed.connect(func():
		_bug.cat = (_bug.cat + 1) % BUG_CATS.size(); Sfx.play("click", -8.0)
		cat.text = "CATEGORY    ◀ %s ▶" % BUG_CATS[_bug.cat])
	cat.custom_minimum_size.x = 520
	_btn(h, "SAVE REPORT", func(): _bug_submit(te.text))
	_btn(h, "CANCEL", close_bug_report)
	v.add_child(_label("Reports are saved on your phone in Documents/NineCloudPeak" if touch else "Esc cancels  ·  reports are saved in the bugs folder", sans, 18, Color(1, 1, 1, 0.4)))
	await get_tree().process_frame
	if is_instance_valid(te) and touch == null: te.grab_focus()

func _bug_submit(note: String) -> void:
	var id := BugReport.save(note, _bug.shot, BUG_CATS[_bug.cat])
	close_bug_report()
	toast("Bug report %s saved. Thank you." % id, GOLD)

func close_bug_report() -> void:
	if screen != "bug": return
	for c in bug_layer.get_children(): c.queue_free()
	ui.visible = true
	screen = _bug.screen; Main.I.mode = _bug.mode
	get_tree().paused = bug_was_paused
	Touch.mouse(_bug.mouse)
	_bug = {}

# ───────────── messages ─────────────
func banner(title: String, sub := "", dur := 2.5) -> void:
	banners = [{title = title, sub = Touch.words(sub), t = 0.0, dur = dur}]

## A faint toast (small news, like what the assistants bring) is see-through and the first to make room.
func toast(text: String, col := PAPER, faint := false) -> void:
	toasts.append({text = Touch.words(text), col = col, t = 0.0, a = 0.75 if faint else 1.0})
	if toasts.size() > 4:
		var i := 0
		for j in toasts.size() - 1: if toasts[j].a < 1.0: i = j; break
		toasts.remove_at(i)

func _process(dt: float) -> void:
	t += dt
	for b in banners: b.t += dt
	banners = banners.filter(func(b): return b.t < b.dur)
	if not get_tree().paused:
		for x in toasts: x.t += dt
		toasts = toasts.filter(func(x): return x.t < 5.0)
	paint.queue_redraw()

# ───────────── painting ─────────────
func _txt(c: Control, f: Font, p: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, outline := 0) -> void:
	if f == serif and size < 26: f = pix    # small serif text falls apart at half resolution
	size = _fs(f, size)
	if align == HORIZONTAL_ALIGNMENT_CENTER and w < 0.0: w = 2000.0; p.x -= 1000.0
	if align == HORIZONTAL_ALIGNMENT_RIGHT and w < 0.0: w = 2000.0; p.x -= 2000.0
	p = (p * 0.5).round() * 2.0
	if f == pix:
		c.draw_string(f, p + Vector2(2, 2), s, align, w, size, Color(0, 0, 0, col.a * 0.85))
	elif outline > 0:
		c.draw_string_outline(f, p, s, align, w, size, mini(outline, 6), Color(0, 0, 0, col.a * 0.7))
	c.draw_string(f, p, s, align, w, size, col)

## Bevelled bar in a thin gold frame: bright top line, dark bottom line, notches every tenth.
func _bar(c: Control, r: Rect2, k: float, col: Color, back := Color(0, 0, 0, 0.45), ghost := -1.0, ghost_col := Color.WHITE) -> void:
	r = Rect2((r.position * 0.5).round() * 2.0, (r.size * 0.5).round() * 2.0)
	r.size.y = maxf(r.size.y, 6.0)
	c.draw_rect(r.grow(4), Color(0, 0, 0, 0.85))
	c.draw_rect(r.grow(2), Color("6e5226"))
	c.draw_rect(r, back.lerp(Color(0.02, 0.02, 0.02), 0.6))
	if ghost > k: c.draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * clampf(ghost, 0, 1) * 0.5) * 2.0, r.size.y)), ghost_col)
	var fill := Rect2(r.position, Vector2(roundf(r.size.x * clampf(k, 0, 1) * 0.5) * 2.0, r.size.y))
	c.draw_rect(fill, col)
	c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2)), col.lightened(0.45))
	if r.size.y >= 8: c.draw_rect(Rect2(fill.position + Vector2(0, r.size.y - 2), Vector2(fill.size.x, 2)), col.darkened(0.45))
	for i in range(1, 10):
		var x := r.position.x + roundf(r.size.x * i / 20.0) * 2.0
		c.draw_rect(Rect2(x, r.position.y, 2, r.size.y), Color(0, 0, 0, 0.35))

func _smooth(key: String, v: float, rate := 6.0) -> float:
	var cur: float = shown.get(key, v)
	cur = lerpf(cur, v, 1.0 - exp(-rate * get_process_delta_time()))
	if absf(cur - v) < 0.001: cur = v
	shown[key] = cur
	return cur

func _paint(c: Control) -> void:
	var S := c.size
	if screen == "loading" or loading:
		_paint_loading(c, S); return
	var m := Main.I
	if m == null or m.player == null: return
	_paint_floats(c, m)
	if screen == "title": _paint_title(c, S); return
	if screen == "pause": c.draw_rect(Rect2(Vector2.ZERO, S), Color(0, 0, 0, 0.45))
	if screen == "bug": c.draw_rect(Rect2(Vector2.ZERO, S), Color(0, 0, 0, 0.5)); return
	if screen in ["game", "dialog", "sheet"]:
		_paint_vignette(c, S, m)
		_paint_world_marks(c, m)
		if screen == "game":
			_paint_compass(c, S, m)
			if touch == null:
				_paint_status(c, S, m)
				_paint_arts(c, S, m)
				_paint_techs(c, S, m)
			_paint_corner(c, S, m)
			_paint_boss(c, S, m)
			_paint_hints(c, S, m)
			if touch: touch.paint(c, S, m)
	if screen in ["game", "title", "pause", "win"]: _paint_banner(c, S)
	if settings.fps and screen != "loading":
		var fps := Engine.get_frames_per_second()
		_txt(c, sans_b, Vector2(22, 34), "%d FPS" % fps, 20, JADE if fps >= 55 else (GOLD if fps >= 30 else Color("ff7060")), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	if screen == "game": _paint_toasts(c, S)

func _logo(c: Control, S: Vector2, y: float, a := 1.0) -> void:
	var cx := S.x * 0.5
	_txt(c, brush, Vector2(cx + 6, y + 6), "九霄峰", 190, Color(0, 0, 0, 0.6 * a), HORIZONTAL_ALIGNMENT_CENTER)
	_txt(c, brush, Vector2(cx, y), "九霄峰", 190, Color(PAPER.r, PAPER.g, PAPER.b, a), HORIZONTAL_ALIGNMENT_CENTER, -1, 6)
	var w := 620.0
	c.draw_rect(Rect2(cx - w * 0.5, y + 44, w, 2), Color(0.7, 0.53, 0.24, a))
	c.draw_rect(Rect2(cx - w * 0.5, y + 48, w, 2), Color(0, 0, 0, 0.6 * a))
	_txt(c, serif, Vector2(cx, y + 116), "NINE CLOUD PEAK", 46, Color(GOLD.r, GOLD.g, GOLD.b, a), HORIZONTAL_ALIGNMENT_CENTER, -1, 6)

func _letterbox(c: Control, S: Vector2) -> void:
	c.draw_rect(Rect2(0, 0, S.x, 96), Color(0, 0, 0, 0.92)); c.draw_rect(Rect2(0, S.y - 96, S.x, 96), Color(0, 0, 0, 0.92))
	c.draw_rect(Rect2(0, 96, S.x, 2), Color(0.42, 0.32, 0.15)); c.draw_rect(Rect2(0, S.y - 98, S.x, 2), Color(0.42, 0.32, 0.15))

func _paint_title(c: Control, S: Vector2) -> void:
	_letterbox(c, S)
	_logo(c, S, S.y * 0.36)
	if title_stage == "press" and fmod(t, 1.1) < 0.75:
		_txt(c, pix, Vector2(S.x * 0.5, S.y * 0.7), "TOUCH TO BEGIN" if touch else "PRESS ANY KEY", 48, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_txt(c, pix, Vector2(S.x * 0.5, S.y - 42), "NINE CLOUD PEAK  ·  A TALE OF THE AZURE CLOUD SECT", 24, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_CENTER)

func _paint_loading(c: Control, S: Vector2) -> void:
	var cx := S.x * 0.5
	_logo(c, S, S.y * 0.42)
	var w := 600.0; var segs := 24
	var r := Rect2(cx - w * 0.5, S.y * 0.64, w, 16)
	c.draw_style_box(slot_sb, r.grow(10))
	var k := _smooth("load", _load_p, 4.0)
	var sw := (w - (segs - 1) * 4.0) / segs
	for i in segs:
		var on := (i + 0.5) / segs <= k
		var sr := Rect2(r.position.x + i * (sw + 4.0), r.position.y, sw, r.size.y)
		c.draw_rect(sr, Color("c99a42") if on else Color(1, 1, 1, 0.06))
		if on: c.draw_rect(Rect2(sr.position, Vector2(sw, 4)), Color("f3cf73"))
	_txt(c, pix, Vector2(cx, S.y * 0.64 + 66), _load_text, 20, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	if fmod(t, 1.0) < 0.7: _txt(c, pix, Vector2(S.x - 90, S.y - 70), "NOW LOADING...", 24, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)

func _paint_vignette(c: Control, S: Vector2, m: Main) -> void:
	var p := m.player
	var low := clampf(1.0 - p.hp / p.max_hp() / 0.3, 0.0, 1.0)
	if low > 0.0 or p.state == "dead":
		var a := (0.25 + 0.12 * sin(t * 5.0)) * low if p.state != "dead" else 0.45
		for i in 12:
			var k := i / 12.0
			c.draw_rect(Rect2(0, 0, S.x, S.y), Color(0.5, 0.02, 0.0, 0.0), false)
			var bw := 140.0 * (1.0 - k)
			var col := Color(0.45, 0.02, 0.0, a * 0.12)
			c.draw_rect(Rect2(0, 0, bw, S.y), col); c.draw_rect(Rect2(S.x - bw, 0, bw, S.y), col)
			c.draw_rect(Rect2(0, 0, S.x, bw * 0.7), col); c.draw_rect(Rect2(0, S.y - bw * 0.7, S.x, bw * 0.7), col)

func _project(m: Main, p: Vector3) -> Variant:
	var cam := m.cam.cam
	if cam.is_position_behind(p): return null
	return cam.unproject_position(p) * (logical / get_viewport().get_visible_rect().size)

func _paint_floats(c: Control, m: Main) -> void:
	if Fx.I == null: return
	for f in Fx.I.floats:
		var pos: Vector3 = f.pos + Vector3(0, f.t * 1.4, 0)
		var sp = _project(m, pos)
		if sp == null: continue
		var k: float = f.t
		var a := 1.0 - smoothstep(0.6, 1.0, k)
		var sz := int(f.size * (1.0 + 0.5 * maxf(0.0, 0.15 - k) / 0.15))
		var col: Color = f.col; col.a = a
		_txt(c, sans_b, sp, f.text, sz, col, HORIZONTAL_ALIGNMENT_CENTER, -1.0, 6)

## "Golden Core III" / "Iron Body III" for a foe level (foes stand at the same step on both ladders)
static func foe_rank(lv: int) -> String:
	return "%s %s" % [G.qname(G.realm(lv)), G.NUMERALS[lv % G.MINORS]]
static func foe_body(lv: int) -> String:
	return "%s %s" % [G.bname(G.brealm(lv)), G.NUMERALS[lv % G.MINORS]]

func _paint_world_marks(c: Control, m: Main) -> void:
	var p := m.player
	# foe health bars above injured or awake foes, nearest first. The locked (or nearest) foe gets its name and both
	# realms; the rest get a name where it doesn't overlap a label already drawn. The elite in the big bar is skipped.
	var list := []
	for e in m.director.foes:
		if not is_instance_valid(e) or e.dead or e.type == "boss" or e == _boss_shown: continue
		if not (e.awake or e.hp < e.max_hp): continue
		var dist: float = e.global_position.distance_to(p.global_position)
		if dist > 32.0: continue
		list.append([dist, e])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var main_foe: Node = p.lock if p.lock and is_instance_valid(p.lock) else (list[0][1] if list.size() else null)
	var taken: Array[Rect2] = []
	for pair in list:
		var e = pair[1]
		var sp = _project(m, e.global_position + Vector3(0, (1.2 if e.type == "fox" else 2.15) * e.size, 0))
		if sp == null: continue
		var w := 74.0
		var k: float = e.hp / e.max_hp
		_bar(c, Rect2(sp.x - w * 0.5, sp.y, w, 5), k, Color("d8462c"), Color(0, 0, 0, 0.5), _smooth("f%d" % e.get_instance_id(), k, 3.0), Color(1, 0.9, 0.7, 0.7))
		var full: bool = e == main_foe
		var box := Rect2(sp.x - 110, sp.y - 26, 220, 66 if full else 22)
		var free := true
		for r in taken: if r.intersects(box): free = false; break
		if not free and not full: continue
		taken.append(box)
		var gap: int = e.lv - G.lvl
		var rc := Color(1, 1, 1, 0.85) if absi(gap) < 3 else (Color("ff6a4a") if gap > 0 else Color(0.7, 0.8, 0.7, 0.7))
		_txt(c, sans_b, Vector2(sp.x, sp.y - 8), str(e.stats.n), 15, Color(1, 0.95, 0.85, 0.95), HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
		if G.sense(): _txt(c, sans, Vector2(sp.x + w * 0.5 + 6, sp.y + 6), G.fmt(e.hp), 13, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
		if not full: continue
		var hidden: bool = e.lv / G.MINORS > G.realm() and not G.sense()
		_txt(c, sans, Vector2(sp.x, sp.y + 24), "Qi: beyond your sight" if hidden else "Qi: %s" % foe_rank(e.lv), 13, rc, HORIZONTAL_ALIGNMENT_CENTER, -1, 3)
		if not hidden: _txt(c, sans, Vector2(sp.x, sp.y + 39), "Body: %s" % foe_body(e.lv), 13, Color(rc.r, rc.g * 0.9, rc.b * 0.75, rc.a), HORIZONTAL_ALIGNMENT_CENTER, -1, 3)
	if p.lock and is_instance_valid(p.lock):
		var sp = _project(m, p.lock.chest(p.lock.size))
		if sp != null:
			var r := 26.0 + 3.0 * sin(t * 6.0)
			for i in 4:
				var a := i * PI * 0.5 + t * 0.8
				c.draw_arc(sp, r, a + 0.25, a + 1.3, 10, GOLD, 2.5, true)
			c.draw_circle(sp, 3.0, GOLD)
	if p.interact_target and screen == "game":
		var n: Node3D = p.interact_target
		var sp = _project(m, n.global_position + Vector3(0, 1.3 if n is Pickup else 2.3, 0))
		if sp != null:
			var name_text: String = n.title
			_txt(c, serif, sp + Vector2(0, -10), name_text, 24, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, 6)
			if touch == null: _key(c, sp + Vector2(-60, 22), "F"); _txt(c, sans, sp + Vector2(-34, 30), n.verb if n is Pickup else "Speak", 19, PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
			if n.id == "elder" and (G.mission_ready() or not G.met_elder):
				_txt(c, brush, sp + Vector2(0, -42), "！", 44, GOLD, HORIZONTAL_ALIGNMENT_CENTER, -1, 6)

func _key(c: Control, p: Vector2, k: String) -> void:
	var r := Rect2(p, Vector2(22 + 10 * maxf(0, k.length() - 1), 22))
	c.draw_rect(r, Color(0, 0, 0, 0.55)); c.draw_rect(r, Color(1, 1, 1, 0.5), false, 1.0)
	_txt(c, sans_b, Vector2(r.get_center().x, r.end.y - 5), k, 15, PAPER, HORIZONTAL_ALIGNMENT_CENTER)

func _paint_compass(c: Control, S: Vector2, m: Main) -> void:
	var cx := S.x * 0.5; var y := 46.0; var w := 640.0
	if touch:   # between the status panel and the menu buttons
		var lx := touch.inset.x + Touch.STATUS_W + 30.0; var rx := S.x - touch.inset.y - 426.0
		cx = (lx + rx) * 0.5; w = minf(460.0, rx - lx - 32.0)
		if w < 120.0: return
	c.draw_style_box(slot_sb, Rect2(cx - w * 0.5 - 16, y - 30, w + 32, 46))
	var f := -m.cam.cam.global_basis.z
	var head := atan2(f.x, -f.z)
	var g := Gradient.new()
	c.draw_rect(Rect2(cx - w * 0.5, y - 1, w, 2), Color(1, 1, 1, 0.12))
	var marks := [["N", 0.0], ["E", PI * 0.5], ["S", PI], ["W", -PI * 0.5]]
	for i in 24:
		var b := i * TAU / 24.0
		var d := angle_difference(head, b)
		if absf(d) > PI * 0.5: continue
		var x := cx + d / (PI * 0.5) * w * 0.5
		var a := 1.0 - absf(d) / (PI * 0.5)
		c.draw_line(Vector2(x, y - (7 if i % 6 == 0 else 4)), Vector2(x, y + (7 if i % 6 == 0 else 4)), Color(1, 1, 1, a * 0.6), 1.5)
	for mk in marks:
		var d := angle_difference(head, mk[1])
		if absf(d) > PI * 0.5: continue
		var x := cx + d / (PI * 0.5) * w * 0.5
		_txt(c, serif, Vector2(x, y - 14), mk[0], 20, Color(1, 1, 1, 1.0 - absf(d) / (PI * 0.5)), HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
	g = null
	var pos := m.player.global_position
	var places := [["宗", "Azure Cloud Sect", Terrain.SECT, PAPER], ["寨", "Black Ridge Camp", Terrain.CAMP, Color("e5a07a")], ["林", "Eastern Pines", Terrain.FOREST, Color("a8dca0")],
		["祠", "Sunken Shrine", Terrain.SHRINE, Color("e07a9a")], ["巅", "Summit", Terrain.SUMMIT, GOLD], ["茶", "Tea House", Vector2(30, 75), Color("d8c8a8")],
		["练", "Scorched Ridge", Vector2(-223, 279), Color("ff8a5a")], ["霜", "Frost Pass", Vector2(54, 295), Color("dff4ff")], ["守", "Guard Post", Vector2(18, 36), Color("9ab0d0")]]
	if G.sense():   # Qi Sense: only the best cultivation spot and the best training spot open to you
		var bq: Dictionary = m.world.best_qi_zone(); var bt: Dictionary = m.world.best_train_zone()
		if not bq.is_empty(): places.append(["★气", "Best cultivation: %s ×%s" % [bq.name, G.fmt(bq.mult)], Vector2(bq.pos.x, bq.pos.z), Color("9fffe0")])
		if not bt.is_empty(): places.append(["★练", "Best training: %s ×%s" % [bt.name, G.fmt(bt.mult)], Vector2(bt.pos.x, bt.pos.z), Color("ffd090")])
	var goal := ""
	if G.mission_ready() or not G.met_elder: goal = "Azure Cloud Sect"
	elif G.mission != "": goal = {bandits = "Black Ridge Camp", foxes = "Eastern Pines", demons = "Sunken Shrine", ridge = "Scorched Ridge", frost = "Frost Pass"}.get(G.mission, "")
	elif G.dark != "": goal = "Sunken Shrine" if G.dark_ready() else {guards = "Guard Post", foxes = "Eastern Pines", bandits = "Black Ridge Camp"}[G.dark]
	elif G.lvl >= G.BOSS_LVL and not G.won: goal = "Summit"
	var centre := ""; var cbest := 0.12
	for pl in places:
		var v0: Vector2 = pl[2] - Vector2(pos.x, pos.z)
		if v0.length() < 25.0 or pl[1] == goal: continue
		var d0 := absf(angle_difference(head, atan2(v0.x, -v0.y)))
		if d0 < cbest: cbest = d0; centre = pl[1]
	for pl in places:
		var v: Vector2 = pl[2] - Vector2(pos.x, pos.z)
		var dist := v.length()
		if dist < 25.0: continue
		var b := atan2(v.x, -v.y)
		var d := angle_difference(head, b)
		var is_goal: bool = pl[1] == goal
		if absf(d) > PI * 0.5:
			if not is_goal: continue
			d = signf(d) * PI * 0.5
		var x := cx + d / (PI * 0.5) * w * 0.5
		var col: Color = GOLD if is_goal else pl[3]
		col.a = 1.0 - 0.6 * absf(d) / (PI * 0.5)
		_txt(c, brush, Vector2(x, y + 36), pl[0], 30 if is_goal else 24, col, HORIZONTAL_ALIGNMENT_CENTER, -1, 5)
		if is_goal or pl[1] == centre:
			_txt(c, sans_b, Vector2(clampf(x, cx - w * 0.5 + 110.0, cx + w * 0.5 - 110.0) if touch else x, y + 60), "%s  %dm" % [pl[1], int(dist)], 17, col, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
		if is_goal: c.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, y + 4), Vector2(x + 6, y + 4), Vector2(x, y + 12)]), GOLD)

func _paint_status(c: Control, S: Vector2, m: Main) -> void:
	var p := m.player
	var x := 70.0; var y := S.y - 200.0
	var r: Dictionary = G.realm_data()
	c.draw_style_box(frame_sb, Rect2(x - 20, y - 40, 620, 216))
	if G.char_name != "": _txt(c, sans_b, Vector2(x - 8, y - 50), G.char_name, 18, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	# realm seal
	var sc := Vector2(x + 46, y + 50)
	c.draw_circle(sc, 50, Color(0, 0, 0, 0.45))
	c.draw_circle(sc, 44, CINNABAR.darkened(0.15))
	c.draw_arc(sc, 47, 0, TAU, 48, Color(r.aura.r, r.aura.g, r.aura.b, 0.8), 2.0, true)
	var z: String = r.z
	_txt(c, brush, sc + Vector2(0, -4), z.substr(0, 1), 38, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_txt(c, brush, sc + Vector2(0, 32), z.substr(1, 1), 38, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if G.path != "":
		var pd: Dictionary = G.PATHS[G.path]
		c.draw_circle(sc + Vector2(36, 38), 15, Color(0, 0, 0, 0.7))
		_txt(c, brush, sc + Vector2(36, 48), pd.g, 24, pd.col, HORIZONTAL_ALIGNMENT_CENTER)
	var bx := x + 112.0; var bw := 300.0
	var rn := G.qname()
	_txt(c, serif, Vector2(bx, y + 4), rn, 26, PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	_txt(c, sans, Vector2(bx + 8 + serif.get_string_size(rn, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, y + 4), G.stage_name(), 19, DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	var hk := p.hp / p.max_hp()
	_bar(c, Rect2(bx, y + 18, bw, 12), hk, Color("c0392b").lerp(Color("e8574a"), 0.5 + 0.5 * sin(t * 8.0)) if hk < 0.3 else Color("c4402e"), Color(0, 0, 0, 0.5), _smooth("hp", hk, 2.5), Color(1, 0.85, 0.7, 0.65))
	_txt(c, sans, Vector2(bx + bw + 10, y + 30), G.fmt(ceilf(p.hp)), 16, PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	var sk := p.stamina / p.STAM_MAX
	var scol := Color("ff8060") if p.stam_flash > 0.0 and fmod(t * 10.0, 1.0) > 0.5 else Color("e8d890").lerp(Color("fff4c8"), 0.0 if sk < 1.0 else 0.4)
	_bar(c, Rect2(bx, y + 32, bw * 0.6, 4), sk, scol, Color(0, 0, 0, 0.5))
	var qk := p.qi / p.max_qi()
	_bar(c, Rect2(bx, y + 40, bw, 8), qk, Color("3fc6a0"), Color(0, 0, 0, 0.5))
	_txt(c, sans, Vector2(bx + bw + 10, y + 52), G.fmt(floorf(p.qi)), 15, JADE, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	# breakthrough bars: how far Max Qi / Max Health has come from the stage's floor towards its requirement
	var ck := G.bt_progress(false) if G.lvl < G.LAST else 1.0
	var bk := G.bt_progress(true) if G.blvl < G.BLAST else 1.0
	var ek := clampf(ck + G.ess / maxf(1e-9, G.need()), 0.0, 1.0)
	_bar(c, Rect2(bx, y + 62, bw, 6), _smooth("cult", ck, 4.0), Color(GOLD, 0.7 + 0.3 * sin(t * 6.0)) if G.full() else Color("d8c890"), Color(0, 0, 0, 0.5), _smooth("ess", ek, 4.0), Color(0.56, 0.94, 0.82, 0.55))
	_bar(c, Rect2(bx, y + 74, bw, 5), _smooth("body", bk, 4.0), Color("ffd0a0").lerp(Color.WHITE, 0.3 + 0.3 * sin(t * 6.0)) if G.bfull() else Color("e08850"), Color(0, 0, 0, 0.5))
	# what the bars say in numbers; big numbers and leaps leave out what matters least, so that nothing runs over the frame
	var room := 600.0 - 112.0 - 18.0
	var qs := PackedStringArray(["Qi at its peak"])
	if G.lvl < G.LAST:
		var have := "Max qi " + G.fmt(G.qi_power()); var odds := odds_text(false); var full := "%s / %s  ·  %s" % [have, G.fmt(G.qi_req(G.lvl)), odds]; var es := "  +%s essence" % G.fmt(G.ess)
		qs = PackedStringArray([full, "%s  ·  %s" % [have, odds], "Max qi  ·  " + odds])
		if G.ess > 0.5: qs = PackedStringArray([full + es, "%s  ·  %s%s" % [have, odds, es]]) + qs
	_txt(c, sans, Vector2(bx, y + 100), fit(sans, qs, 14, room), 14, odds_col(false, t), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	_txt(c, sans, Vector2(bx, y + 121), fit(sans, PackedStringArray([G.body_name()]), 14, room), 14, odds_col(true, t), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	if G.blvl < G.BLAST:
		var have := "Tempering " + G.fmt(G.body_power()); var odds := odds_text(true)
		_txt(c, sans, Vector2(bx, y + 142), fit(sans, PackedStringArray(["%s / %s  ·  %s" % [have, G.fmt(G.body_req(G.blvl)), odds], "%s  ·  %s" % [have, odds], "Tempering  ·  " + odds]), 14, room), 14, odds_col(true, t), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
	if G.fatigue > 0.5:
		var fc := Color("ff9070") if G.fatigue > 20.0 else DIM
		_txt(c, sans, Vector2(bx, y + 163), "Fatigue %d%s" % [int(G.fatigue), "  ·  too tired to breach" if G.fatigue > 20.0 else ""], 15, fc, HORIZONTAL_ALIGNMENT_LEFT, -1, 4)

## The first of these lines that is no wider than `room` as _txt draws it (or the last one, cut off with dots).
func fit(f: Font, lines: PackedStringArray, size: int, room: float) -> String:
	if f == serif and size < 26: f = pix
	var px := _fs(f, size)
	for l in lines: if f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room: return l
	var s: String = lines[-1]
	while s.length() > 1 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room: s = s.left(-1)
	return s.strip_edges() + "…"

## After the breakthrough bar: what gathering on is good for (not at a realm's ninth stage, where nothing can be leapt).
static func _gate_note(body: bool) -> String:
	if G.bt_chance(body) < 1.0 or G.at_gate(body): return ""
	return "  ·  %s on (much slower) builds toward a leap" % ("training" if body else "gathering")

## "62%" towards the requirement, or "ready +2 leaps" for the HUD.
static func odds_text(body: bool) -> String:
	if G.bt_chance(body) >= 1.0:
		var n := G.bt_reach(body)
		return ("ready" if Touch.on else "ready (B)") + ("  +%d leap%s" % [n - 1, "" if n == 2 else "s"] if n > 1 else "")
	return "%d%%" % floori(G.bt_progress(body) * 100.0)
static func odds_col(body: bool, t: float) -> Color:
	var base := Color("e8b890") if body else Color("e8dcc0")
	if G.bt_chance(body) >= 1.0: return base.lerp(Color.WHITE, 0.3 + 0.3 * sin(t * 6.0))
	return base.lerp(Color(0.6, 0.6, 0.6), 0.35)

func _paint_arts(c: Control, S: Vector2, m: Main) -> void:
	var p := m.player
	var slots := []
	for a in G.ARTS: slots.append(a)
	var size := 68.0; var gap := 30.0
	var total := slots.size() * (size + gap)
	var x := maxf(S.x * 0.5 - total * 0.5, 650.0); var y := S.y - 108.0
	for a in slots:
		var r := Rect2(x, y, size, size)
		var locked: bool = a.has("r") and G.realm() < a.r
		var cdk := 0.0; var poor := false; var lit := false
		if a.has("cd") and not locked:
			cdk = p.cd[a.k] / a.cd
			poor = p.qi < a.qi
		if a.k == "c": lit = p.state == "sit"
		if a.k == "t": lit = p.state == "train"
		if a.k == "b": lit = (G.full() or G.bfull()) and G.fatigue <= 20.0   # lit when a breakthrough is sure
		c.draw_style_box(slot_sb, r)
		var gc := PAPER
		if locked: gc = Color(1, 1, 1, 0.18)
		elif poor: gc = Color(0.6, 0.75, 0.8, 0.5)
		if lit:
			gc = GOLD
			c.draw_rect(r, Color(GOLD.r, GOLD.g, GOLD.b, 0.12 + 0.1 * sin(t * 5.0)))
			c.draw_rect(r, GOLD, false, 2.0)
		_txt(c, brush, Vector2(r.get_center().x, r.end.y - 12), a.g, 44, gc, HORIZONTAL_ALIGNMENT_CENTER)
		if cdk > 0.0:
			c.draw_rect(Rect2(r.position, Vector2(size, size * cdk)), Color(0, 0, 0, 0.6))
			_txt(c, sans_b, Vector2(r.get_center().x, r.get_center().y + 8), "%.1f" % p.cd[a.k], 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
		_key(c, r.position + Vector2(-6, -10), a.k.to_upper())
		if locked: _txt(c, sans, Vector2(r.get_center().x, r.end.y + 18), "Locked", 13, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_CENTER)
		else: _txt(c, sans, Vector2(r.get_center().x, r.end.y + 19), {q = "Palm", e = "Mountain", r = "Swords", c = "Meditate", t = "Train", b = "Break"}[a.k], 14, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
		x += size + gap
	_paint_hotbar(c, x + 4.0, y + 8.0)

## The five pill hotkeys beside the arts: the pill's sprite, how many you carry, its key.
func _paint_hotbar(c: Control, x: float, y: float) -> void:
	var size := 56.0; var gap := 12.0
	for i in 5:
		var r := Rect2(x + i * (size + gap), y, size, size)
		c.draw_style_box(slot_sb, r)
		var k := G.hot_pill(i)
		if k != "":
			var rid := k.get_slice(":", 0); var rec: Dictionary = G.RECIPES[rid]
			var tex := Icons.pill(rec.get("col", Color("c8a8ff")), int(k.get_slice(":", 1)), rid == "failed", G.RECIPES.keys().find(rid))
			c.draw_texture_rect(tex, r.grow(-6), false)
			var n := 0
			for ek: String in G.elixirs: if ek == k: n = int(G.elixirs[ek])
			_txt(c, sans_b, Vector2(r.end.x - 4, r.end.y - 4), G.fmt(n), 15, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
		elif G.hotbar[i] != "":
			_txt(c, sans, Vector2(r.get_center().x, r.get_center().y + 5), "none", 13, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER)
		_key(c, r.position + Vector2(-6, -10), str(i + 1))

func _paint_techs(c: Control, S: Vector2, m: Main) -> void:
	var p := m.player
	var have := G.TECH_KEYS.filter(func(k): return G.techs.has(k))
	if have.is_empty(): return
	var size := 50.0; var gap := 36.0
	var x := maxf(S.x * 0.5 - 300.0, 650.0); var y := S.y - 200.0
	for k: String in have:
		var tc: Dictionary = G.TECHS[k]
		var r := Rect2(x, y, size, size)
		c.draw_style_box(slot_sb, r)
		var ok := G.tech_ready(k)
		var gc := PAPER if ok else Color(1, 1, 1, 0.2)
		if k == "refine" and G.refine_t > 0.0: gc = Color("ff6a5a"); c.draw_rect(r, Color(1, 0.3, 0.2, 0.15))
		if k == "pressure" and m.director.pressure_on:
			gc = GOLD; c.draw_rect(r, Color(GOLD.r, GOLD.g, GOLD.b, 0.12 + 0.08 * sin(t * 5.0))); c.draw_rect(r, GOLD, false, 2.0)
		_txt(c, brush, Vector2(r.get_center().x, r.end.y - 9), tc.g, 32, gc, HORIZONTAL_ALIGNMENT_CENTER)
		var cdk: float = p.cd[k] / tc.cd if ok else 0.0
		if cdk > 0.0:
			c.draw_rect(Rect2(r.position, Vector2(size, size * cdk)), Color(0, 0, 0, 0.6))
			_txt(c, sans_b, Vector2(r.get_center().x, r.get_center().y + 7), "%d" % ceili(p.cd[k]), 16, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
		_key(c, r.position + Vector2(-6, -10), tc.key)
		_txt(c, sans, Vector2(r.get_center().x, r.end.y + 15), {heavy = "Fist", burst = "Burst", refine = "Boil", pressure = "Pressure"}[k], 13, Color(1, 1, 1, 0.7) if ok else Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
		x += size + gap

## What works on you now, the pills first: {g, n, what, t (seconds left), col}.
static func effects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in G.buffs:
		var meal: bool = b.k == "meal"; var r: Dictionary = {} if meal else G.RECIPES[b.k]; var pill := G.is_pill(b.k)
		var kind: String = {mast = "mastery", stones = "stones", bt = "breakthrough", qi = "qi", body = "training", war = "strike, health", calm = "calm", speed = "speed", def = "toughness", hp = "health", maxqi = "max qi", str = "strike"}.get(b.stat, "")
		out.append({g = "食" if meal else r.g, n = "Herb meal" if meal else str(r.n).trim_suffix(" Pill"), what = kind if b.stat == "calm" else "%s ×%.2f" % [kind, b.mult], t = b.t, pill = pill, col = Color("e0a050") if meal else (r.get("col", JADE) as Color).lightened(0.25) if pill else GOLD})
	out.sort_custom(func(a, b): return a.pill and not b.pill)
	if G.blood_fire() > 0: out.append({g = "血", n = "Blood stones", what = "×%.3f" % G.blood_mult(), t = G.blood_left(), pill = false, col = Color("ff5a6a")})
	if G.refine_t > 0.0: out.append({g = "沸", n = "Blood-Boiling Art", what = "×%.1f" % G.refine_mult(), t = G.refine_t, pill = false, col = Color("ff6a5a")})
	return out
static func clock(s: float) -> String:
	var n := maxi(0, ceili(s))
	return "%d:%02d:%02d" % [n / 3600, n / 60 % 60, n % 60] if n >= 3600 else "%d:%02d" % [n / 60, n % 60]

var _fx_end := 0.0   # how far down the list reaches (the messages start below it)
func _paint_effects(c: Control, x: float, y: float) -> void:
	_fx_end = 0.0
	var list := effects()
	if list.is_empty(): return
	var pills := list.filter(func(e): return e.pill).size(); var px := _fs(sans, 17); var wide := 0.0
	for e in list: e.w = sans.get_string_size("%s  %s" % [e.n, e.what], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x; wide = maxf(wide, e.w)
	c.draw_rect(Rect2(x - 96.0 - wide - 46.0, y - 26.0, wide + 160.0, 36.0 + list.size() * 30.0), Color(0.03, 0.035, 0.04, 0.5))
	_txt(c, sans, Vector2(x, y), "Pills %d / %d" % [pills, G.buff_limit()] if pills > 0 else "At work", 17, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
	for e in list:
		y += 30.0
		var soon: bool = e.t < 30.0 and fmod(t, 1.0) > 0.5
		_txt(c, sans_b, Vector2(x, y), clock(e.t), 17, CINNABAR.lightened(0.35) if soon else PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
		_txt(c, sans, Vector2(x - 96.0, y), "%s  %s" % [e.n, e.what], 17, e.col, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
		_txt(c, brush, Vector2(x - 96.0 - e.w - 22.0, y + 3.0), e.g, 26, e.col, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
	_fx_end = y

func _paint_corner(c: Control, S: Vector2, m: Main) -> void:
	var x := S.x - 70.0; var y := 60.0
	if touch:
		if touch.drawer: return
		x = S.x - touch.inset.y - 28.0; y = 150.0
	c.draw_style_box(slot_sb, Rect2(x - 230, y - 34, 254, 86))
	_txt(c, sans_b, Vector2(x, y), G.fmt(G.stones), 24, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
	_txt(c, sans, Vector2(x - 12 - sans_b.get_string_size(G.fmt(G.stones), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, y), "Spirit stones", 19, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
	_txt(c, sans_b, Vector2(x, y + 34), "%d" % G.merit, 24, JADE, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
	_txt(c, sans, Vector2(x - 12 - sans_b.get_string_size(str(G.merit), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, y + 34), "Sect merit", 19, JADE, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
	if m.world and m.world.atmo:   # time of day and weather
		var at: Atmosphere = m.world.atmo
		var dayc := at.day_k > 0.5
		_txt(c, sans, Vector2(x + 18, y + 80), "%s %s  ·  %s" % ["☀" if dayc else "☾", at.clock_text(), at.WEATHER[at.weather].n], 17, Color("f0e0b0") if dayc else Color("aab8e0"), HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
	y += 118
	var busy := G.mission != "" or not G.met_elder or (G.lvl >= G.BOSS_LVL and not G.won) or (G.realm() >= 1 and G.path == "")   # a quest stands here
	if not touch: _paint_effects(c, x, y + (62.0 if busy else 0.0) + (62.0 if G.dark != "" else 0.0) + (62.0 if G.pq_on else 0.0))
	if G.mission != "":
		var ms: Dictionary = G.MISSIONS[G.mission]
		_txt(c, serif, Vector2(x, y), ms.n, 21, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
		var line := "Return to Elder Wen" if G.mission_ready() else "%d / %d  ·  %s" % [G.mission_n, ms.count, ms.where]
		_txt(c, sans, Vector2(x, y + 26), line, 17, GOLD if G.mission_ready() else DIM, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
	elif not G.met_elder:
		_txt(c, serif, Vector2(x, y), "Speak with Elder Wen", 21, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
		_txt(c, sans, Vector2(x, y + 26), "Main hall, top of the sect", 17, DIM, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
	elif G.lvl >= G.BOSS_LVL and not G.won:
		_txt(c, serif, Vector2(x, y), "Face the Crimson Elder", 21, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
		_txt(c, sans, Vector2(x, y + 26), "Summit of Severed Clouds, far south", 17, DIM, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
	elif G.realm() >= 1 and G.path == "":
		_txt(c, serif, Vector2(x, y), "Choose your path", 21, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
		_txt(c, sans, Vector2(x, y + 26), "Elder Wen, or the Veiled Man at the shrine", 17, DIM, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)
	if not busy: y -= 62.0
	if G.dark != "": _paint_dark(c, x, y + 62); y += 62.0
	if G.pq_on:   # Alchemist Lu's task
		var q := G.pill_quest()
		_txt(c, serif, Vector2(x, y + 62), q.n, 19, Color("a8f0a0"), HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
		_txt(c, sans, Vector2(x, y + 86), "Return to Alchemist Lu" if G.pq_ready() else "%d / %d" % [G.pq_count(), q.count], 16, GOLD if G.pq_ready() else DIM, HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)

func _paint_dark(c: Control, x: float, y: float) -> void:
	if G.dark == "": return
	var dm: Dictionary = G.DARK[G.dark]
	_txt(c, serif, Vector2(x, y), dm.n, 19, Color("e0465a"), HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
	_txt(c, sans, Vector2(x, y + 24), "Return to the Veiled Man" if G.dark_ready() else "%d / %d" % [G.dark_n, dm.count], 16, Color("e0a0a0"), HORIZONTAL_ALIGNMENT_RIGHT, -1, 4)

var _boss_shown: Node = null   # the foe in the big bar this frame (no second label over its head)

func _paint_boss(c: Control, S: Vector2, m: Main) -> void:
	_boss_shown = null
	var b: Foe = m.director.boss
	if b == null or not is_instance_valid(b) or not m.director.boss_engaged or b.dead:
		b = null
		for e in m.director.foes:
			if is_instance_valid(e) and e.alive() and e.awake and e.stats.get("elite", false) and e.global_position.distance_to(m.player.global_position) < 35.0: b = e; break
		if b == null: return
	_boss_shown = b
	var w := 820.0; var y := S.y - 305.0
	if touch: w = 560.0; y = 160.0 if m.director.trib == null else 236.0
	var x := S.x * 0.5 - w * 0.5
	_txt(c, serif, Vector2(S.x * 0.5, y - 12), b.stats.n, 28, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, 6)
	_txt(c, sans, Vector2(S.x * 0.5, y + 34), "Qi: %s    ·    Body: %s" % [foe_rank(b.lv), foe_body(b.lv)], 16, Color(1, 0.85, 0.7, 0.8), HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
	var k := b.hp / b.max_hp
	_bar(c, Rect2(x, y, w, 10), k, Color("b3261a") if k > 0.5 else Color("e0461f"), Color(0, 0, 0, 0.55), _smooth("boss", k, 2.0), Color(1, 0.85, 0.6, 0.7))
	c.draw_line(Vector2(x + w * 0.5, y - 2), Vector2(x + w * 0.5, y + 12), Color(1, 1, 1, 0.5), 1.0)

## A centred hint; on a phone a long one breaks at its dots and grows upward, clear of the buttons on both sides.
func _hint(c: Control, f: Font, p: Vector2, s: String, size: int, col: Color) -> void:
	var lines := _wrap(s, 44) if touch else PackedStringArray([s])
	for i in lines.size(): _txt(c, f, p - Vector2(0, (lines.size() - 1 - i) * 28.0), lines[i], size, col, HORIZONTAL_ALIGNMENT_CENTER, -1, 5)

func _wrap(s: String, n: int) -> PackedStringArray:
	var out := PackedStringArray(); var cur := ""
	for part in s.split("  ·  "):
		for w in (part.split(" ") if part.length() > n else PackedStringArray([part])):
			var j := " " if part.length() > n else "  ·  "
			if cur != "" and cur.length() + j.length() + w.length() > n: out.append(cur); cur = w
			else: cur = w if cur == "" else cur + j + w
	if cur != "": out.append(cur)
	return out

func _paint_hints(c: Control, S: Vector2, m: Main) -> void:
	var p := m.player
	var y := S.y - 238.0; var cx := S.x * 0.5
	var d := m.director
	if touch: y -= 30.0
	if d.trib:
		_txt(c, serif, Vector2(cx, 150), "Heavenly Tribulation", 30, Color("bfe6ff"), HORIZONTAL_ALIGNMENT_CENTER, -1, 6)
		_txt(c, sans, Vector2(cx, 180), "%d strikes remain" % (d.trib.left + d.strikes.size()), 19, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
	elif p.state == "gather":
		_hint(c, serif, Vector2(cx, y - 18), "Gathering %s" % p.gather_node.title, 22, Color("a8e0a0"))
		_bar(c, Rect2(cx - 180, y - 4, 360, 7), p.gather_k(), Color("a8e0a0"), Color(0, 0, 0, 0.55))
	elif p.state == "breach":
		var k: float = p.breach_k()
		_hint(c, serif, Vector2(cx, y - 18), "Breaking through the body's barrier" if p.breach_body else "Breaking through to %s" % ("the next stage"), 22, Color("ffb070") if p.breach_body else GOLD)
		_bar(c, Rect2(cx - 220, y - 4, 440, 8), k, Color("ffb070") if p.breach_body else GOLD, Color(0, 0, 0, 0.55))
		_txt(c, sans, Vector2(cx, y + 24), "Move to abandon", 15, DIM, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
	elif (G.full() or G.bfull()) and not p.state in ["sit", "train"]:
		var a := 0.7 + 0.3 * sin(t * 4.0)
		var what := "Qi breakthrough ready" if G.full() else "Body breakthrough ready"
		var how := "  ·  rest first: fatigue %d" % int(G.fatigue) if G.fatigue > 20.0 else ("  ·  tap Break" if touch else ". Press B") + (" (tribulation)" if G.full() and G.major_next() else "") + ("  ·  costs %s %s" % [G.fmt(p.bt_cost(not G.full())), "health" if not G.full() else "qi"])
		_hint(c, serif, Vector2(cx, y), what + how, 22, Color(GOLD.r, GOLD.g, GOLD.b, a))
	elif p.state == "sit":
		var mult := m.world.meditation_mult(p.global_position)
		var s := "Meditating" + ("  ·  qi ×%s" % G.fmt(mult) if mult > 1.0 else "") + ("  ·  refining essence" if G.ess > 0.5 else "")
		if G.lvl < G.LAST:
			s += "  ·  breakthrough %s" % odds_text(false)
			s += _gate_note(false)
		_hint(c, serif, Vector2(cx, y), s, 21, JADE)
		if p.zone_note != "": _hint(c, sans, Vector2(cx, y + (26 if touch == null else 24 + 28 * (_wrap(p.zone_note, 44).size() - 1))), Touch.words(p.zone_note), 16, DIM)
	elif p.state == "train":
		var z: Dictionary = m.world.training_at(p.global_position)
		var s := ("Enduring %s  ·  too harsh for your body" % z.name) if z.harm > 0.0 else "Training the body" + ("  ·  %s ×%s" % [z.name, G.fmt(z.mult)] if z.name != "" else "")
		if G.fatigue >= 100.0: s += "  ·  exhausted: half gains"
		if G.blvl < G.BLAST:
			s += "  ·  body breakthrough %s%s" % [odds_text(true), "" if not G.full() or not G.bfull() or touch else " (Shift+B)"]
			s += _gate_note(true)
		_hint(c, serif, Vector2(cx, y), s, 21, Color("ff9070") if z.harm > 0.0 else Color("ffc090"))
	elif p.ride:
		_hint(c, serif, Vector2(cx, y), "Riding the sword" + "  ×%.1f speed (max qi)" % p.flight_mult() + ("  ·  pull the stick far out for speed  ·  sink to the ground to step off" if touch else "   Space rise · Ctrl sink · double-tap W for speed · sink to the ground to step off"), 20, Color("9fe9ff"))
	elif p.zone_note != "":
		_hint(c, sans, Vector2(cx, y + 10), Touch.words(p.zone_note), 17, Color(1, 1, 1, 0.75))

func _paint_banner(c: Control, S: Vector2) -> void:
	if banners.is_empty(): return
	var b: Dictionary = banners[0]
	var k: float = b.t; var dur: float = b.dur
	var a := minf(smoothstep(0.0, 0.3, k), 1.0 - smoothstep(dur - 0.5, dur, k))
	var y := S.y * (0.42 if touch else 0.3)
	var open := minf(1.0, k / 0.25) if k < dur - 0.4 else maxf(0.0, (dur - k) / 0.4)
	var w := roundf((900.0 if touch else 1100.0) * open / 4.0) * 4.0
	if w < 40.0: return
	var r := Rect2(S.x * 0.5 - w * 0.5, y - 72, w, 160 if b.sub != "" else 124)
	c.draw_style_box(frame_sb, r)
	if open < 0.95: return
	_txt(c, brush, Vector2(S.x * 0.5, y + 22), b.title, 76, Color(PAPER.r, PAPER.g, PAPER.b, a), HORIZONTAL_ALIGNMENT_CENTER, -1, 6)
	if b.sub != "":
		_txt(c, pix, Vector2(S.x * 0.5, y + 66), b.sub, 24, Color(GOLD.r, GOLD.g, GOLD.b, a), HORIZONTAL_ALIGNMENT_CENTER)

func _paint_toasts(c: Control, S: Vector2) -> void:
	var y := S.y * 0.45
	if touch:   # under the status panel: the right side is all buttons
		y = 244.0
		for x in toasts:
			var a := minf(smoothstep(0.0, 0.3, x.t), 1.0 - smoothstep(4.2, 5.0, x.t)); var col: Color = x.col; col.a = a * x.a
			for line in _wrap(x.text, 56): _txt(c, sans_b, Vector2(touch.inset.x + 8.0, y), line, 20, col); y += 30.0
		return
	if _fx_end > 0.0: y = maxf(y, _fx_end + 40.0)
	for x in toasts:
		var a := minf(smoothstep(0.0, 0.3, x.t), 1.0 - smoothstep(4.2, 5.0, x.t))
		var col: Color = x.col; col.a = a * x.a
		_txt(c, sans_b, Vector2(S.x - 70, y), x.text, 20, col, HORIZONTAL_ALIGNMENT_RIGHT, -1, 5)
		y += 32
