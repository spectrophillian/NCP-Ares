class_name Inventory
extends Control
## The inventory: equipped gear on the left, a tile grid of what you carry in the middle (by category),
## and the selected item's details and actions on the right. Mouse: hover to inspect, click to use.
## Keys / pad: arrows to move, Enter / A to use, Q / E to switch category, I or Esc to close.
## Opens with a short tutorial the first time.

const CATS := [["all", "All"], ["pills", "Pills"], ["elixirs", "Elixirs"], ["herbs", "Herbs"], ["materials", "Materials"]]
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
	for k in G.PILLS:
		var n := int(G.pills.get(k, 0))
		if n <= 0: continue
		var p: Dictionary = G.PILLS[k]
		var key: String = "pill:" + k
		var use := Callable()
		if k != "ward": use = func(): Main.I.player._pill(k); _after_use("%s taken." % p.n)
		out[key] = {cat = "pills", g = p.g, n = p.n, count = n, col = Color("8ff0d2"), sub = "Pill  ·  hotkey %s" % _pill_key(k),
			desc = p.desc + ("\nTaken by itself when tribulation lightning strikes." if k == "ward" else ""), use = use, use_n = "Take"}
	for k in G.elixirs:
		var rid: String = k.get_slice(":", 0); var gr := int(k.get_slice(":", 1))
		var r: Dictionary = G.RECIPES[rid]
		var failed := rid == "failed"
		var mult: String = "1.1" if failed else "%.2f" % G.elixir_mult(rid, gr)
		var drink := func():
			var msg: String = G.take_elixir(k)
			if msg != "":
				hud.toast(msg, Color("ff9070")); Sfx.play("click", -8.0, 0.6)
			else: _after_use("%s takes hold." % r.n)
		out["elixir:" + k] = {cat = "elixirs", g = r.g, n = ("" if failed else G.GRADES[gr] + "-grade ") + r.n, count = int(G.elixirs[k]),
			col = Color("c8a8ff") if not failed else Color(0.6, 0.6, 0.6), sub = "Elixir  ·  %d of %d meridian slots in use" % [G.buffs.size(), G.buff_limit()],
			desc = ("%s.\nA permanent pill: no meridian slot needed. Each one of a kind already taken weakens the next a little." % G.elixir_text(k)) if r.get("perm", false) else ("%s.\nOnly one of each kind works at a time; a stronger body holds more elixirs at once." % G.elixir_text(k).capitalize()),
			use = drink, use_n = "Take"}
	for k in G.herbs:
		var id: String = k.get_slice(":", 0); var age := int(k.get_slice(":", 1))
		var h: Dictionary = G.HERBS[id]; var aff: Dictionary = G.AFF[h.aff]
		var it := {cat = "herbs", g = _herb_glyph(h.aff), n = "%s %s" % [G.AGES[age], h.n], count = int(G.herbs[k]), col = aff.col,
			sub = "Herb  ·  %s affinity" % aff.n,
			desc = "An ingredient for Alchemist Lu's cauldron. Older herbs make higher-grade pills; four herbs of the right affinities make one pill.",
			use = Callable(), use_n = ""}
		if G.path == "beast":
			it.use = func(): G.eat_herb(k); _after_use("You eat the %s raw. Qi ×%.2f for a minute." % [h.n, 1.1 + 0.05 * (age + 1)])
			it.use_n = "Eat raw"
		out["herb:" + k] = it
	if G.stones > 0:
		out["mat:stones"] = {cat = "materials", g = "石", n = "Spirit Stones", count = G.stones, col = Color("f0bf4c"), sub = "Currency",
			desc = "Buy pills from Alchemist Lu, forge weights with Forge-master Bo and study methods at the archive.", use = Callable(), use_n = ""}
	if G.blood > 0:
		out["mat:blood"] = {cat = "materials", g = "血", n = "Blood Stones", count = G.blood, col = Color("d8462c"), sub = "Demonic material",
			desc = "Crystallised blood of the slain. Burn them from the Cultivation sheet (Tab) to surge your cultivation.", use = Callable(), use_n = ""}
	return out

func _pill_key(k: String) -> String:
	var i := G.PILL_KEYS.find(k)
	return str(i + 1) if i >= 0 else "none"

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
	pc.custom_minimum_size = Vector2(1480, 760); pc.offset_left = -740; pc.offset_right = 740; pc.offset_top = -380; pc.offset_bottom = 380
	add_child(pc)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 10); pc.add_child(root)
	var head := HBoxContainer.new(); root.add_child(head)
	head.add_child(_one_line(hud._label("Inventory", hud.serif, 34, hud.GOLD)))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	head.add_child(_one_line(hud._label("Spirit stones %s    Sect merit %d    Elixirs working %d / %d" % [G.fmt(G.stones), G.merit, G.buffs.size(), G.buff_limit()], hud.sans, 20, hud.DIM)))

	var body := HBoxContainer.new(); body.add_theme_constant_override("separation", 24); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(body)

	# equipped gear
	var eq := VBoxContainer.new(); eq.custom_minimum_size.x = 300; eq.add_theme_constant_override("separation", 8); body.add_child(eq)
	eq.add_child(hud._label("Equipped", hud.serif, 26, hud.GOLD))
	for slot in G.GEAR:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10); eq.add_child(row)
		var t := int(G.gear[slot])
		var b := _tile("gear:" + slot, G.GEAR[slot].g, -1, G.GEAR_TIER_COL[t] if t >= 0 else Color(1, 1, 1, 0.2), t < 0, 64.0)
		row.add_child(b)
		var nm: String = G.gear_name(slot, t) if t >= 0 else "No %s" % G.GEAR[slot].n.to_lower()
		var l: Label = hud._label(nm, hud.sans, 18, G.GEAR_TIER_COL[t] if t >= 0 else hud.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; row.add_child(l)
	eq.add_child(hud._label("Better finds replace worse ones by themselves; the rest is melted for stones.", hud.sans, 15, hud.DIM))

	# category tabs + grid
	var mid := VBoxContainer.new(); mid.custom_minimum_size.x = 640; mid.add_theme_constant_override("separation", 10); body.add_child(mid)
	var tb := HBoxContainer.new(); tb.add_theme_constant_override("separation", 4); mid.add_child(tb)
	tabs.clear()
	for c in CATS:
		var b := Button.new(); b.text = c[1]; b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE   # Q / E or the mouse switch tabs; the arrows stay in the grid
		b.pressed.connect(func(): _set_cat(c[0]))
		tb.add_child(b); tabs.append(b)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(sc)
	grid = GridContainer.new(); grid.columns = 7; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(grid)

	# details
	var dp := PanelContainer.new(); dp.add_theme_stylebox_override("panel", hud.slot_sb); dp.custom_minimum_size.x = 440; body.add_child(dp)
	detail = VBoxContainer.new(); detail.add_theme_constant_override("separation", 10); dp.add_child(detail)

	root.add_child(hud._label("Hover or arrow keys to inspect  ·  click, Enter or A to use  ·  Q / E change tab  ·  I or Esc to close", hud.sans, 16, hud.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	_refresh()

func _tile(key: String, glyph: String, count: int, col: Color, empty := false, size := TILE) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(size, size); b.text = glyph
	b.add_theme_font_override("font", hud.brush); b.add_theme_font_size_override("font_size", int(size * 0.5))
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
	b.pressed.connect(func(): _use(key))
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
	for c in grid.get_children(): c.queue_free()
	for k in tiles.keys(): if not k.begins_with("gear:"): tiles.erase(k)
	var shown := 0
	for k in items:
		var it: Dictionary = items[k]
		if cat != "all" and it.cat != cat: continue
		grid.add_child(_tile(k, it.g, int(it.count), it.col)); shown += 1
	if shown == 0:
		var l: Label = hud._label({all = "You carry nothing yet.", pills = "No pills. Alchemist Lu sells them.", elixirs = "No elixirs. Brew them at Alchemist Lu's cauldron.",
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
	var req_n: String = (G.body_data(G.GEAR_REQ[t]) if slot == "weights" else G.realm_data(G.GEAR_REQ[t])).n
	return {g = gd.g, n = G.gear_name(slot, t), col = G.GEAR_TIER_COL[t], sub = "%s  ·  tier %d of 6" % [gd.n, t + 1],
		desc = "%s ×%s%s" % [gd.stat, str(mult), "" if ok else "\nDormant until you reach %s." % req_n], use_n = ""}

func _show_detail() -> void:
	for c in detail.get_children(): c.queue_free()
	var it: Dictionary = {}
	if sel.begins_with("gear:"): it = _gear_item(sel.get_slice(":", 1))
	elif items.has(sel): it = items[sel]
	if it.is_empty():
		detail.add_child(hud._label("Select an item to see what it does.", hud.sans, 18, hud.DIM)); return
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 14); detail.add_child(top)
	var g: Label = _one_line(hud._label(it.g, hud.brush, 56, it.col)); g.custom_minimum_size = Vector2(72, 72); top.add_child(g)
	var nv := VBoxContainer.new(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(nv)
	nv.add_child(hud._label(it.n, hud.sans, 22, it.col))
	nv.add_child(hud._label(it.sub, hud.sans, 16, hud.DIM))
	if it.has("count") and int(it.count) > 0: nv.add_child(hud._label("Carrying %s" % G.fmt(int(it.count)), hud.sans, 16, hud.PAPER))
	detail.add_child(hud._label(it.desc, hud.sans, 18, hud.PAPER))
	if it.get("use_n", "") != "":
		var b: Button = hud._btn(detail, "▸ %s  (click, Enter or A)" % it.use_n, func(): _use(sel))
		b.focus_mode = Control.FOCUS_NONE

func _use(key: String) -> void:
	if not items.has(key): return
	var it: Dictionary = items[key]
	if it.use.is_valid(): it.use.call()
	else: Sfx.play("click", -10.0, 0.7)

func _unhandled_input(ev: InputEvent) -> void:
	if tut != null: return
	var dir := 0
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
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); pc.add_child(v)
	v.add_child(hud._label("Your inventory", hud.serif, 32, hud.GOLD))
	for line in [
		"Left: your equipped gear. Better gear you find is equipped by itself.",
		"Middle: everything you carry. Q and E (or the shoulder buttons) switch between Pills, Elixirs, Herbs and Materials.",
		"Hover an item or move to it with the arrows to see what it does on the right.",
		"Click it, or press Enter / A, to use it: take a pill, drink an elixir.",
		"Open it any time with I. Tab still shows your cultivation and techniques."]:
		v.add_child(hud._label("·  " + line, hud.sans, 19, hud.PAPER))
	var b: Button = hud._btn(v, "Got it", func():
		G.seen["inventory"] = true
		tut.queue_free(); tut = null
		_focus_any())
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.grab_focus.call_deferred()
