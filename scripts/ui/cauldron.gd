extends Control
## Alchemist Lu's cauldron: every pill on the left (lit when you carry its herbs), the chosen one on the right with
## its herbs, what it would become and the brew buttons. Brewing updates it in place, so the list stays where it was.

var hud
var on_back: Callable
var pick := ""
var scroll: ScrollContainer
var cards := {}          # recipe id -> {btn, icon, name, count}
var detail: VBoxContainer
var brew_btns: Array[Button] = []
var skill: Label
var result: Label

func _init(h, back: Callable) -> void:
	hud = h; on_back = back

static func recipes() -> Array:
	return G.RECIPES.keys().filter(func(r): return r != "failed" and not G.RECIPES[r].need.is_empty())

## How many of this pill the herbs you carry would make.
static func makes(rid: String) -> int:
	var need: Dictionary = G.recipe_herbs(rid)
	var n := 1 << 30
	for h in need: n = mini(n, G.herb_count(h) / int(need[h]))
	return n

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	var full := Vector2(minf(1440.0, hud.logical.x - 40.0), minf(770.0, hud.logical.y - 40.0))   # a large UI scale leaves less room
	pc.custom_minimum_size = full; pc.offset_left = -full.x * 0.5; pc.offset_right = full.x * 0.5; pc.offset_top = -full.y * 0.5; pc.offset_bottom = full.y * 0.5
	add_child(pc)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 12); pc.add_child(root)
	var head := HBoxContainer.new(); root.add_child(head)
	head.add_child(_line("Pill cauldron", hud.serif, 34, hud.GOLD))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	skill = _line("", hud.sans, 20, hud.JADE); head.add_child(skill)

	var body := HBoxContainer.new(); body.add_theme_constant_override("separation", 24); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(body)
	scroll = ScrollContainer.new(); scroll.custom_minimum_size.x = 804; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true
	body.add_child(scroll)
	var grid := GridContainer.new(); grid.columns = 2; grid.add_theme_constant_override("h_separation", 8); grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	for rid: String in recipes(): grid.add_child(_card(rid))

	var dp := PanelContainer.new(); dp.add_theme_stylebox_override("panel", hud.slot_sb); dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body.add_child(dp)
	var mg := MarginContainer.new(); dp.add_child(mg)
	for s in ["left", "right", "top", "bottom"]: mg.add_theme_constant_override("margin_" + s, 14)
	var side := VBoxContainer.new(); side.add_theme_constant_override("separation", 8); mg.add_child(side)
	detail = VBoxContainer.new(); detail.add_theme_constant_override("separation", 10); detail.size_flags_vertical = Control.SIZE_EXPAND_FILL; side.add_child(detail)
	result = hud._label("", hud.sans, 20, hud.JADE); result.custom_minimum_size.y = 56; result.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; side.add_child(result)
	for best in [true, false]:
		var b: Button = hud._btn(side, "", func(): _brew(best)); brew_btns.append(b); _frame(b, best)

	var ages := []
	for i in G.GRADES.size(): ages.append("%s %s" % [G.AGES[i].trim_suffix("-year"), G.GRADES[i]])
	var foot := _line("Grade by herb age in years:  " + " · ".join(ages), hud.sans, 18, hud.DIM); root.add_child(foot)
	hud._btn(root, "Back", func(): on_back.call())
	_refresh()
	var can := recipes().filter(func(r): return makes(r) > 0)
	_select(can[0] if can.size() else recipes()[0])
	(func(): if is_instance_valid(cards[pick].btn): cards[pick].btn.grab_focus()).call_deferred()

## A framed button: gold for the main one, grey when it can't be used.
func _frame(b: Button, main: bool) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for s: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var on := s in ["hover", "focus", "pressed"]
		var st := StyleBoxFlat.new(); st.set_border_width_all(4 if on else 2); st.content_margin_top = 8; st.content_margin_bottom = 8; st.content_margin_left = 8; st.content_margin_right = 8
		st.bg_color = Color(0.28, 0.21, 0.09, 0.95) if on else (Color(0.16, 0.13, 0.07, 0.95) if main and s != "disabled" else Color(0.05, 0.055, 0.06, 0.9))
		st.border_color = Color(1, 1, 1, 0.12) if s == "disabled" else (hud.GOLD if on or main else Color(hud.GOLD, 0.45))
		b.add_theme_stylebox_override(s, st)

func _line(text: String, font: Font, size: int, col: Color) -> Label:
	var l: Label = hud._label(text, font, size, col); l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _icon(tex: Texture2D, size: float) -> TextureRect:
	var tr := TextureRect.new(); tr.texture = tex; tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size, size); tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _pill_icon(rid: String, gr := 0) -> Texture2D:
	return Icons.pill(G.RECIPES[rid].col, maxi(gr, 0), false, G.RECIPES.keys().find(rid))

func _card(rid: String) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(390, 56)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); row.offset_left = 8; row.offset_right = -12; b.add_child(row)
	var ic := _icon(_pill_icon(rid), 44); row.add_child(ic)
	var nm := _line(G.RECIPES[rid].n, hud.sans, 20, hud.PAPER); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nm.clip_text = true
	nm.size_flags_vertical = Control.SIZE_FILL; nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; nm.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(nm)
	var ct := _line("", hud.sans, 20, hud.JADE); ct.size_flags_vertical = Control.SIZE_FILL; ct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ct.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(ct)
	b.focus_entered.connect(func(): _select(rid))
	b.pressed.connect(func(): _select(rid))
	cards[rid] = {btn = b, icon = ic, name = nm, count = ct}
	return b

## Counts and highlights, without rebuilding the list.
func _refresh() -> void:
	skill.text = "Alchemy mastery %d   ·   success %d%%" % [G.mast_lvl("alchemy"), roundi(G.brew_chance() * 100.0)]
	for rid: String in cards:
		var c: Dictionary = cards[rid]; var n := makes(rid)
		c.count.text = "×%s" % G.fmt(n) if n > 0 else ""
		c.icon.modulate.a = 1.0 if n > 0 else 0.35
		c.name.add_theme_color_override("font_color", hud.PAPER if n > 0 else hud.DIM)
		var on := rid == pick
		var st := StyleBoxFlat.new(); st.bg_color = Color(0.16, 0.13, 0.07, 0.95) if on else Color(0.05, 0.055, 0.06, 0.9)
		st.set_border_width_all(4 if on else 2); st.border_color = hud.GOLD if on else Color(1, 1, 1, 0.16)
		var hv: StyleBoxFlat = st.duplicate(); if not on: hv.border_color = Color(hud.GOLD, 0.6)
		for s in ["normal", "disabled"]: c.btn.add_theme_stylebox_override(s, st)
		for s in ["hover", "focus", "pressed"]: c.btn.add_theme_stylebox_override(s, hv)

func _select(rid: String) -> void:
	if rid == pick: return
	pick = rid; result.text = ""
	Sfx.play("page", -24.0, 0.9)
	_refresh(); _show()

func _show() -> void:
	for c in detail.get_children(): detail.remove_child(c); c.queue_free()
	var r: Dictionary = G.RECIPES[pick]
	var best: Array = G.pick_herbs(pick, true); var weak: Array = G.pick_herbs(pick, false)
	var gb: int = G.grade_of(best) if best.size() else -1
	var gw: int = G.grade_of(weak) if weak.size() else -1
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 14); detail.add_child(top)
	top.add_child(_icon(_pill_icon(pick, gb), 96))
	var nv := VBoxContainer.new(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nv.alignment = BoxContainer.ALIGNMENT_CENTER; top.add_child(nv)
	nv.add_child(hud._label(r.n, hud.serif, 28, hud.GOLD))
	nv.add_child(hud._label("You carry %s" % G.fmt(G.pill_count(pick)), hud.sans, 18, hud.DIM))
	var fx: String = G.pill_text(pick, gb, roundi(G.potency(best))) if gb >= 0 else r.d
	detail.add_child(hud._label(fx.substr(0, 1).to_upper() + fx.substr(1), hud.sans, 20, hud.PAPER))
	var need: Dictionary = G.recipe_herbs(pick)
	for h: String in need:
		var have: int = G.herb_count(h); var ok := have >= int(need[h])
		var age := 0
		for k: String in best: if k.get_slice(":", 0) == h: age = maxi(age, int(k.get_slice(":", 1)))
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); detail.add_child(row)
		var ic := _icon(Icons.herb(h, age), 48); ic.modulate.a = 1.0 if ok else 0.4; row.add_child(ic)
		var nm := _line(G.HERBS[h].n, hud.sans, 20, hud.PAPER if ok else hud.DIM); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nm.clip_text = true; nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; nm.size_flags_vertical = Control.SIZE_FILL; row.add_child(nm)
		var ct := _line("%s / %d" % [G.fmt(have), need[h]], hud.sans, 20, Color("9be07a") if ok else Color("ff7a6a")); ct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ct.size_flags_vertical = Control.SIZE_FILL; row.add_child(ct)
	var grade := func(g: int) -> String: return "%s grade" % G.GRADES[g]
	var had := brew_btns[0].has_focus() or brew_btns[1].has_focus()
	brew_btns[0].disabled = best.is_empty()
	brew_btns[0].text = "Missing herbs" if best.is_empty() else ("Brew  ·  " if weak == best else "Brew with best herbs  ·  ") + grade.call(gb)
	brew_btns[1].disabled = weak == best
	brew_btns[1].text = "" if weak == best else "Brew with weakest herbs  ·  " + grade.call(gw)
	brew_btns[1].modulate.a = 0.0 if weak == best else 1.0
	brew_btns[1].focus_mode = Control.FOCUS_NONE if weak == best else Control.FOCUS_ALL
	if had and best.is_empty(): cards[pick].btn.grab_focus()
	elif had and weak == best: brew_btns[0].grab_focus()

func _brew(best: bool) -> void:
	if G.pick_herbs(pick, best).is_empty(): return
	var res: Dictionary = G.concoct(pick, best)
	Sfx.play("cast", -4.0, 0.6); Sfx.play("gong", -16.0, 1.4, 0.0)
	_refresh(); _show()
	if res.ok: result.text = "%s-grade %s!" % [G.GRADES[res.grade], G.RECIPES[pick].n]
	else: result.text = "It failed. You get a Failed Pill, which still holds a little qi."
	result.add_theme_color_override("font_color", hud.JADE if res.ok else Color("ff9070"))
	result.modulate = Color(2, 2, 2); create_tween().tween_property(result, "modulate", Color.WHITE, 0.4)
