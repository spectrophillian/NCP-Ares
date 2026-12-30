class_name Inventory
extends Control
## The inventory: equipped gear on the left, a tile grid of what you carry in the middle (by category),
## and the selected item's details and actions on the right. Mouse: hover to inspect, click to use.
## Keys / pad: arrows to move, Enter / A to use, Q / E to switch category, I or Esc to close.
## Opens with a short tutorial the first time.

const CATS := [["all", "All"], ["pills", "Pills"], ["herbs", "Herbs"], ["materials", "Materials"]]
const TILE := 84.0

var hud
var cat := "all"
var sel := ""            # key of the selected item
var items := {}          # key -> item dict
var grid: GridContainer
var detail: VBoxContainer
var tabs: Array[Button] = []
var tiles := {}          # key -> Button
var tut: Control = null
var sort_btn: Button
static var sort_az := false   # the A–Z sort, kept while the game runs

func _init(h) -> void:
	hud = h

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	if not G.seen.get("inventory", false): _tutorial()

# ───────────── items ─────────────
func _collect() -> Dictionary:
	var out := {}
	for k: String in G.elixirs:
		var rid: String = k.get_slice(":", 0); var gr := int(k.get_slice(":", 1)); var q := G.pill_q(k)
		var r: Dictionary = G.RECIPES[rid]
		var failed := rid == "failed"
		var inst := r.has("inst")
		var take := func():
			var msg: String = Main.I.player.take_pill(k)
			if msg != "":
				hud.toast(msg, Color("ff9070")); Sfx.play("click", -8.0, 0.6)
			else: _after_use("%s takes hold." % r.n)
		var col: Color = r.get("col", Color("c8a8ff"))
		var how := "Taken at once, as many as you like." if inst else "Only one of each kind works at a time (a stronger dose replaces a weaker). %d of %d meridians in use%s." % [G.pills_on(), G.buff_limit(), "; Alchemist Lu can open more" if G.meridians < G.PILL_QUESTS.size() else ""]
		if rid == "ward": how = "Swallowed by itself when tribulation lightning strikes (your strongest one)."
		out["pill:" + k] = {cat = "pills", icon = Icons.pill(col, gr, failed, G.RECIPES.keys().find(rid)), g = r.g, n = ("" if failed else G.GRADES[gr] + "-grade ") + r.n, count = int(G.elixirs[k]),
			col = col if not failed else Color(0.6, 0.6, 0.6), sub = "Pill  ·  quality %d" % q if not failed else "Pill  ·  failed",
			desc = "%s.\n%s\nBrewed at Alchemist Lu's cauldron: older and rarer herbs, and a more practised hand, make it stronger." % [_cap(G.elixir_text(k)) if not failed else "A little qi gathering ×1.10 for 5 min", how],
			use = take if rid != "ward" else Callable(), use_n = "Take" if rid != "ward" else ""}
	for k in G.herbs:
		var id: String = k.get_slice(":", 0); var age := int(k.get_slice(":", 1))
		var h: Dictionary = G.HERBS[id]; var aff: Dictionary = G.AFF[h.aff]
		var uses := G.RECIPES.keys().filter(func(rid): return G.RECIPES[rid].need.has(id)).map(func(rid): return G.RECIPES[rid].n)
		var it := {cat = "herbs", icon = Icons.herb(id, age), g = _herb_glyph(h.aff), n = "%s %s" % [G.AGES[age], h.n], count = int(G.herbs[k]), col = aff.col,
			sub = "Herb  ·  %s  ·  %s affinity" % [G.RAR_N[int(h.rar)], aff.n],
			desc = "An ingredient for Alchemist Lu's cauldron. Older and rarer herbs make stronger pills.\nUsed in: %s." % (", ".join(uses) if uses.size() else "nothing yet"),
			use = Callable(), use_n = ""}
		if G.path == "beast":
			it.use = func(): G.eat_herb(k); _after_use("You eat the %s raw. Qi ×%.2f for a minute." % [h.n, 1.1 + 0.05 * (age + 1)])
			it.use_n = "Eat raw"
		out["herb:" + k] = it
	if G.stones > 0:
		out["mat:stones"] = {cat = "materials", icon = Icons.item("stones", Color.WHITE), g = "石", n = "Spirit Stones", count = G.stones, col = Color("f0bf4c"), sub = "Currency",
			desc = "Buy pills from Alchemist Lu, forge weights with Forge-master Bo and study methods at the archive.", use = Callable(), use_n = ""}
	if G.blood > 0:
		out["mat:blood"] = {cat = "materials", icon = Icons.item("blood", Color.WHITE), g = "血", n = "Blood Stones", count = G.blood, col = Color("d8462c"), sub = "Demonic material",
			desc = "Crystallised blood of the slain. Every stone you burn at once adds ×0.001 to qi, training and breakthrough speed for ten minutes. Burn the same number again for ten minutes more.", use = Callable(), use_n = ""}
	if sort_az:   # alphabetical by name, strongest first within a name
		var ks := out.keys()
		ks.sort_custom(func(a, b):
			var na: String = _base_name(out[a]); var nb: String = _base_name(out[b])
			if na != nb: return na.naturalnocasecmp_to(nb) < 0
			return str(out[a].n).naturalnocasecmp_to(str(out[b].n)) > 0)
		var sorted := {}
		for k in ks: sorted[k] = out[k]
		return sorted
	return out

func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)

## The name without its grade or age, so a recipe's or herb's stacks sit together.
func _base_name(it: Dictionary) -> String:
	var n: String = it.n
	for g in G.GRADES: n = n.trim_prefix(g + "-grade ")
	for a in G.AGES: n = n.trim_prefix(a + " ")
	return n

func _herb_glyph(aff: String) -> String:
	return {earth = "土", heaven = "天", yin = "阴", yang = "阳"}.get(aff, "草")

func _after_use(msg: String) -> void:
	hud.toast(msg, Color("8ff0d2"))
	Sfx.play("orb0", -6.0, 0.8)
	_refresh()

# ───────────── layout ─────────────
func _build() -> void:
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.fit_panel(pc, Vector2(1480, 760))
	add_child(pc)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 10); pc.add_child(root)
	var head := HBoxContainer.new(); root.add_child(head)
	head.add_child(_one_line(hud._label("Inventory", hud.serif, 34, hud.GOLD)))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	head.add_child(_one_line(hud._label("Spirit stones %s    Sect merit %d    Timed pills working %d / %d" % [G.fmt(G.stones), G.merit, G.pills_on(), G.buff_limit()], hud.sans, 20, hud.DIM)))

	var body := HBoxContainer.new(); body.add_theme_constant_override("separation", 24); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(body)

	# equipped gear
	var eq := VBoxContainer.new(); eq.custom_minimum_size.x = 270 if Touch.on else 300; eq.add_theme_constant_override("separation", 8); body.add_child(eq)
	eq.add_child(hud._label("Equipped", hud.serif, 26, hud.GOLD))
	for slot in G.GEAR:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10); eq.add_child(row)
		var t := int(G.gear[slot])
		var b := _tile("gear:" + slot, G.GEAR[slot].g, -1, G.GEAR_TIER_COL[t] if t >= 0 else Color(1, 1, 1, 0.2), t < 0, 64.0, Icons.item(slot, G.GEAR_TIER_COL[t] if t >= 0 else Color(0.35, 0.35, 0.35)))
		row.add_child(b)
		var nm: String = G.gear_name(slot, t) if t >= 0 else "No %s" % G.GEAR[slot].n.to_lower()
		var l: Label = hud._label(nm, hud.sans, 18, G.GEAR_TIER_COL[t] if t >= 0 else hud.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; row.add_child(l)
	eq.add_child(hud._label("Better finds replace worse ones by themselves; the rest is melted for stones.", hud.sans, 15, hud.DIM))

	# category tabs + grid
	var mid := VBoxContainer.new(); mid.custom_minimum_size.x = 560 if Touch.on else 640; mid.add_theme_constant_override("separation", 10); body.add_child(mid)
	var tb := HBoxContainer.new(); tb.add_theme_constant_override("separation", 4); mid.add_child(tb)
	tabs.clear()
	for c in CATS:
		var b := Button.new(); b.text = c[1]; b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE   # Q / E or the mouse switch tabs; the arrows stay in the grid
		b.pressed.connect(func(): _set_cat(c[0]))
		tb.add_child(b); tabs.append(b)
	sort_btn = Button.new(); sort_btn.focus_mode = Control.FOCUS_NONE; sort_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	sort_btn.pressed.connect(func():
		sort_az = not sort_az; Sfx.play("page", -16.0, 1.1); _refresh())
	tb.add_child(sort_btn)
	if Touch.on:   # tighter tabs, so all five fit
		var te := StyleBoxEmpty.new(); te.content_margin_left = 8; te.content_margin_right = 8; te.content_margin_top = 16; te.content_margin_bottom = 16
		for b: Button in tabs + [sort_btn]: for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, te)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(sc)
	grid = GridContainer.new(); grid.columns = 6 if Touch.on else 7; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(grid)

	# details
	var dp := PanelContainer.new(); dp.add_theme_stylebox_override("panel", hud.slot_sb); dp.custom_minimum_size.x = 390 if Touch.on else 440; body.add_child(dp)
	detail = VBoxContainer.new(); detail.add_theme_constant_override("separation", 10)
	if Touch.on:
		var ds := ScrollContainer.new(); ds.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ds.add_child(detail)
		var mg := MarginContainer.new(); mg.add_child(ds); dp.add_child(mg)
		for s in ["left", "right", "top", "bottom"]: mg.add_theme_constant_override("margin_" + s, 10)
	else: dp.add_child(detail)

	if not Touch.on: root.add_child(hud._label("Hover or arrow keys to inspect  ·  click, Enter or A to use  ·  Q / E change tab  ·  I or Esc to close", hud.sans, 16, hud.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	_refresh()

func _tile(key: String, glyph: String, count: int, col: Color, empty := false, size := TILE, icon: Texture2D = null) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(size, size); b.text = glyph if icon == null else ""
	b.add_theme_font_override("font", hud.brush); b.add_theme_font_size_override("font_size", int(size * 0.5))
	if icon:   # the sprite, pixel-crisp; pills also carry their glyph small in the corner to tell them apart
		var tr := TextureRect.new(); tr.texture = icon; tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tr.offset_left = 6; tr.offset_top = 6; tr.offset_right = -6; tr.offset_bottom = -6
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if empty: tr.modulate = Color(1, 1, 1, 0.3)
		b.add_child(tr)
		if key.begins_with("pill:"):
			var gl: Label = hud._label(glyph, hud.brush, 22, col.lightened(0.2))
			gl.position = Vector2(4, 0); gl.autowrap_mode = TextServer.AUTOWRAP_OFF
			gl.add_theme_color_override("font_outline_color", Color.BLACK); gl.add_theme_constant_override("outline_size", 5)
			gl.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(gl)
	b.add_theme_color_override("font_color", col if not empty else Color(1, 1, 1, 0.25))
	b.add_theme_color_override("font_focus_color", col.lightened(0.3)); b.add_theme_color_override("font_hover_color", col.lightened(0.3))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var n := StyleBoxFlat.new(); n.bg_color = Color(0.05, 0.055, 0.06, 0.9); n.set_border_width_all(2); n.border_color = Color(col.r, col.g, col.b, 0.35 if empty else 0.7)
	var f := n.duplicate(); f.set_border_width_all(4); f.border_color = hud.GOLD; f.bg_color = Color(0.16, 0.13, 0.07, 0.95)
	for st in ["normal", "disabled"]: b.add_theme_stylebox_override(st, n)
	for st in ["hover", "focus", "pressed"]: b.add_theme_stylebox_override(st, f)
	if count > 1 or (count == 1 and not key.begins_with("gear:")):
		var l: Label = hud._label(G.fmt(count) if count >= 1000 else str(count), hud.sans, 16, hud.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
		l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_right = -4; l.offset_bottom = 0; l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l)
	b.mouse_entered.connect(func(): b.grab_focus())
	b.focus_entered.connect(func(): _select(key))
	b.pressed.connect(func(): _select(key) if Touch.on else _use(key))   # a tap shows it; the button beside it uses it
	tiles[key] = b
	return b

func _one_line(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _set_cat(c: String) -> void:
	cat = c; Sfx.play("page", -20.0, 0.9)
	_refresh()
	_focus_any()

func _refresh() -> void:
	items = _collect()
	for i in tabs.size():
		tabs[i].text = ("▸ " if CATS[i][0] == cat else "") + CATS[i][1]
	sort_btn.text = "Sort: A–Z" if sort_az else "Sort: found"
	for c in grid.get_children(): c.queue_free()
	for k in tiles.keys(): if not k.begins_with("gear:"): tiles.erase(k)
	var shown := 0
	for k in items:
		var it: Dictionary = items[k]
		if cat != "all" and it.cat != cat: continue
		grid.add_child(_tile(k, it.g, int(it.count), it.col, false, TILE, it.get("icon"))); shown += 1
	if shown == 0:
		var l: Label = hud._label({all = "You carry nothing yet.", pills = "No pills. Brew them at Alchemist Lu's cauldron, or buy the plain ones.",
			herbs = "No herbs. Gather them (F) where they glow in the wild.", materials = "No materials."}[cat], hud.sans, 18, hud.DIM)
		l.custom_minimum_size.x = 600; grid.add_child(l)
	if sel != "" and not items.has(sel) and not sel.begins_with("gear:"): sel = ""
	_show_detail()
	if sel != "" and tiles.has(sel): (func(): if is_instance_valid(tiles.get(sel)): tiles[sel].grab_focus()).call_deferred()

func _focus_any() -> void:
	await get_tree().process_frame
	for c in grid.get_children():
		if c is Button: (c as Button).grab_focus(); return
	for k in tiles: if k.begins_with("gear:"): tiles[k].grab_focus(); return

func _select(key: String) -> void:
	if sel == key: return
	sel = key; Sfx.play("page", -24.0, 0.9)
	_show_detail()

func _gear_item(slot: String) -> Dictionary:
	var t := int(G.gear[slot]); var gd: Dictionary = G.GEAR[slot]
	if t < 0: return {g = gd.g, n = "No %s" % gd.n.to_lower(), col = hud.DIM, sub = "%s slot  ·  empty" % gd.n,
		desc = "Find one in chests or take it from elite foes." if slot != "weights" else "Forge-master Bo in the training yard forges weights.", use_n = ""}
	var mult = G.WEIGHT_MULT[t] if slot == "weights" else G.GEAR_MULT[t]
	var ok: bool = G.gear_req(slot, t)
	var req_n: String = G.bname(G.GEAR_REQ[t]) if slot == "weights" else G.qname(G.GEAR_REQ[t])
	return {icon = Icons.item(slot, G.GEAR_TIER_COL[t]), g = gd.g, n = G.gear_name(slot, t), col = G.GEAR_TIER_COL[t], sub = "%s  ·  tier %d of 6" % [gd.n, t + 1],
		desc = "%s ×%s%s" % [gd.stat, str(mult), "" if ok else "\nDormant until you reach %s." % req_n], use_n = ""}

func _show_detail() -> void:
	for c in detail.get_children(): c.queue_free()
	var it: Dictionary = {}
	if sel.begins_with("gear:"): it = _gear_item(sel.get_slice(":", 1))
	elif items.has(sel): it = items[sel]
	if it.is_empty():
		detail.add_child(hud._label("Select an item to see what it does.", hud.sans, 18, hud.DIM)); return
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 14); detail.add_child(top)
	if it.get("icon") != null:
		var tr := TextureRect.new(); tr.texture = it.icon; tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(96, 96); top.add_child(tr)
	else:
		var g: Label = _one_line(hud._label(it.g, hud.brush, 56, it.col)); g.custom_minimum_size = Vector2(72, 72); top.add_child(g)
	var nv := VBoxContainer.new(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(nv)
	nv.add_child(hud._label(it.n, hud.sans, 22, it.col))
	nv.add_child(hud._label(it.sub, hud.sans, 16, hud.DIM))
	if it.has("count") and int(it.count) > 0: nv.add_child(hud._label("Carrying %s" % G.fmt(int(it.count)), hud.sans, 16, hud.PAPER))
	detail.add_child(hud._label(str(it.desc).get_slice("\nBrewed at", 0) if Touch.on else it.desc, hud.sans, 18, hud.PAPER))
	if it.get("use_n", "") != "":
		var b: Button = hud._btn(detail, "▸ %s  (click, Enter or A)" % it.use_n, func(): _use(sel))
		b.focus_mode = Control.FOCUS_NONE
	if sel.begins_with("pill:"): _hot_row(sel.substr(5))
	if sel == "mat:blood": hud.blood_row(detail, _refresh)

## Hotkeys for the selected pill: click a number (or press 1-5 here) to put it on that key, again to take it off.
func _hot_row(pk: String) -> void:
	detail.add_child(hud._label("Hotkey  (press 1-5 in play to take it)", hud.sans, 16, hud.DIM))
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); detail.add_child(row)
	for i in 5:
		var on: bool = G.hotbar[i] == pk
		var other: String = G.hotbar[i]
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(60, 60) if Touch.on else Vector2(64, 44)
		b.text = str(i + 1); b.toggle_mode = true; b.button_pressed = on
		b.add_theme_font_override("font", hud.sans_b); b.add_theme_font_size_override("font_size", 20)
		if on: b.add_theme_color_override("font_color", hud.GOLD); b.add_theme_color_override("font_pressed_color", hud.GOLD)
		b.tooltip_text = "On key %d now: %s" % [i + 1, _hot_name(other)] if other != "" and not on else ""
		b.pressed.connect(func(): _assign(i, pk))
		row.add_child(b)

func _hot_name(k: String) -> String:
	var rid := k.get_slice(":", 0)
	return G.GRADES[int(k.get_slice(":", 1))] + "-grade " + str(G.RECIPES[rid].n) if G.RECIPES.has(rid) else k

func _assign(i: int, pk: String) -> void:
	G.set_hot(i, pk)
	Sfx.play("click", -8.0, 1.2)
	hud.toast(("%s on key %d" % [_hot_name(pk), i + 1]) if G.hotbar[i] == pk else "Key %d cleared" % (i + 1), Color("e8dcc0"))
	_show_detail()

func _use(key: String) -> void:
	if not items.has(key): return
	var it: Dictionary = items[key]
	if it.use.is_valid(): it.use.call()
	else: Sfx.play("click", -10.0, 0.7)

func _unhandled_input(ev: InputEvent) -> void:
	if tut != null: return
	var dir := 0
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode >= KEY_1 and ev.physical_keycode <= KEY_5 and sel.begins_with("pill:"):
		_assign(ev.physical_keycode - KEY_1, sel.substr(5)); get_viewport().set_input_as_handled(); return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_Q: dir = -1
		elif ev.keycode == KEY_E: dir = 1
	elif ev is InputEventJoypadButton and ev.pressed:
		if ev.button_index == JOY_BUTTON_LEFT_SHOULDER: dir = -1
		elif ev.button_index == JOY_BUTTON_RIGHT_SHOULDER: dir = 1
	if dir != 0:
		var i := 0
		for j in CATS.size(): if CATS[j][0] == cat: i = j
		_set_cat(CATS[(i + dir + CATS.size()) % CATS.size()][0])
		get_viewport().set_input_as_handled()

# ───────────── first-time tutorial ─────────────
func _tutorial() -> void:
	tut = ColorRect.new(); (tut as ColorRect).color = Color(0, 0, 0, 0.55); tut.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(tut)
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.custom_minimum_size.x = 760; pc.offset_left = -380; pc.offset_right = 380
	tut.add_child(pc)
	if Touch.on: pc.custom_minimum_size.x = 1000; pc.offset_left = -500; pc.offset_right = 500
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); pc.add_child(v)
	v.add_child(hud._label("Your inventory", hud.serif, 32, hud.GOLD))
	for line in ([
		"Left: your equipped gear. Better gear you find is equipped by itself.",
		"Middle: everything you carry. Drag to scroll; the tabs above switch between Pills, Herbs and Materials.",
		"Tap an item to see what it does on the right, and use it with the button there.",
		"Give a pill a quick slot with the 1-5 buttons under it: it becomes a button on the play screen."] if Touch.on else [
		"Left: your equipped gear. Better gear you find is equipped by itself.",
		"Middle: everything you carry. Q and E (or the shoulder buttons) switch between Pills, Herbs and Materials. Sort them A–Z with the button beside the tabs.",
		"Hover an item or move to it with the arrows to see what it does on the right.",
		"Click it, or press Enter / A, to use it: take a pill (as many as you like, one after another).",
		"Put a pill on a hotkey with the 1-5 buttons under it (or press 1-5 while it is selected); in play, 1-5 take it.",
		"Open it any time with I. Tab still shows your cultivation and techniques."]):
		v.add_child(hud._label("·  " + line, hud.sans, 19, hud.PAPER))
	var b: Button = hud._btn(v, "Got it", func():
		G.seen["inventory"] = true
		tut.queue_free(); tut = null
		_focus_any())
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.grab_focus.call_deferred()
