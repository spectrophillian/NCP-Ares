extends Control
## The harvesting assistants: the crew on the left, what the chosen one gathers on the right.

const NAMES := ["First assistant", "Second assistant", "Third assistant"]
var hud
var pick := 0              # the assistant whose orders are shown
var list: VBoxContainer
var grid: GridContainer
var title: Label
var rows: Array[Button] = []
var orders := {}           # herb id, "" (any) or "rest" -> its button

func _init(h) -> void:
	hud = h

## Every herb's patches in the world: id -> [all, ready to cut].
static func patches() -> Dictionary:
	var out := {}
	for id: String in G.HERBS: out[id] = [0, 0]
	for pk in Main.I.world.pickups:
		if not is_instance_valid(pk) or pk.kind != "herb": continue
		out[pk.herb][0] += 1
		if pk.available(): out[pk.herb][1] += 1
	return out

static func carried(id: String) -> int:
	var n := 0
	for k: String in G.herbs: if k.get_slice(":", 0) == id: n += int(G.herbs[k])
	return n

static func order_name(o: String) -> String:
	return "Any herb" if o == "" else ("Resting" if o == "rest" else G.HERBS[o].n)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.fit_panel(pc, Vector2(1480, 760))
	add_child(pc)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 10); pc.add_child(root)
	var head := HBoxContainer.new(); root.add_child(head)
	head.add_child(_line("Assistants", hud.serif, 34, hud.GOLD))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	head.add_child(_line("%d of 3 hired    Herb Gathering mastery %d" % [G.assistants, G.mast_lvl("gather")], hud.sans, 20, hud.DIM))
	if G.assistants <= 0:
		root.add_child(hud._label("Nobody works for you yet. Herb-mistress Yun, beside Alchemist Lu in the sect, has three tasks. Each one you finish earns you an assistant who gathers herbs for you, wherever you are.", hud.sans, 21, hud.PAPER))
		var gap := Control.new(); gap.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(gap)
		hud._focus_first(_close_row(root)); return
	var body := HBoxContainer.new(); body.add_theme_constant_override("separation", 16); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(body)

	var left := VBoxContainer.new(); left.custom_minimum_size.x = 340; left.add_theme_constant_override("separation", 8)
	if Touch.on:   # a phone is too low for all of it: it scrolls
		var ls := ScrollContainer.new(); ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; ls.custom_minimum_size.x = 352; ls.add_child(left); body.add_child(ls)
	else: body.add_child(left)
	list = VBoxContainer.new(); list.add_theme_constant_override("separation", 6); left.add_child(list)
	var pace := roundi(G.assistant_time())
	left.add_child(hud._label("Each gathers once every %d seconds." % pace + ("" if pace <= G.ASSIST_FAST else " Your Herb Gathering mastery makes them faster, up to every %d seconds at mastery %d." % [G.ASSIST_FAST, G.ASSIST_LVL]), hud.sans, 19, hud.PAPER))
	left.add_child(hud._label("Their work earns you a quarter of the mastery. A patch grows back in a minute.", hud.sans, 18, hud.DIM))

	var right := VBoxContainer.new(); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; right.add_theme_constant_override("separation", 8); body.add_child(right)
	title = _line("", hud.serif, 26, hud.GOLD); right.add_child(title)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; right.add_child(sc)
	grid = GridContainer.new(); grid.columns = 2 if Touch.on else 3; grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 4); sc.add_child(grid)

	for i in G.assistants:
		var b := _button(list, func(): _choose(i)); rows.append(b)
	var found := patches()
	for o: String in ["", "rest"] + G.HERBS.keys():
		var b := _button(grid, func(): _order(o)); orders[o] = b
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if G.HERBS.has(o):
			b.icon = Icons.herb(o); b.set_meta("sub", "%d patch%s, own %s" % [found[o][0], "" if found[o][0] == 1 else "es", G.fmt(carried(o))])
		else: b.set_meta("sub", "whatever is ready" if o == "" else "brings nothing")
	_close_row(root)
	_choose(0)
	if not Touch.on: (func(): if is_instance_valid(rows[0]): rows[0].grab_focus()).call_deferred()

func _line(text: String, font: Font, size: int, col: Color) -> Label:
	var l: Label = hud._label(text, font, size, col); l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _close_row(root: Control) -> Control:
	var row := HBoxContainer.new(); root.add_child(row)
	hud._btn(row, "Back to the record", func(): hud._show_sheet(hud.sheet_tab))
	hud._btn(row, "Close", hud.close_dialog)
	return row

func _button(parent: Control, cb: Callable) -> Button:
	var b: Button = hud._btn(parent, "", cb)
	b.clip_text = true; b.expand_icon = true; b.custom_minimum_size.y = 72; b.add_theme_constant_override("icon_max_width", 40); b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for st in ["normal", "hover", "pressed", "focus"]:   # the text stands left: no need for a wide margin on the right
		var box: StyleBox = b.get_theme_stylebox(st).duplicate(); box.set_content_margin(SIDE_RIGHT, 6); b.add_theme_stylebox_override(st, box)
	b.set_meta("plain", b.get_theme_stylebox("normal"))
	return b

## The chosen one of a column stands on a gold ground.
func _mark(b: Button, on: bool, col: Color) -> void:
	var plain: StyleBox = b.get_meta("plain"); var box := plain
	if on:
		box = StyleBoxFlat.new(); box.bg_color = Color(hud.GOLD, 0.14); box.border_color = hud.GOLD; box.border_width_left = 4
		for s in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: box.set_content_margin(s, plain.get_margin(s))
	b.add_theme_stylebox_override("normal", box); b.add_theme_color_override("font_color", hud.GOLD if on else col)

func _choose(i: int) -> void:
	pick = i; _refresh()

func _order(o: String) -> void:
	G.crew[pick] = o; G.changed.emit(); G.save()
	_refresh()

func _refresh() -> void:
	title.text = "%s gathers" % NAMES[pick]
	for i in rows.size():
		var o: String = G.crew[i]
		rows[i].text = "%s\n%s" % [NAMES[i], order_name(o)]
		rows[i].icon = Icons.herb(o) if G.HERBS.has(o) else null
		_mark(rows[i], i == pick, hud.PAPER)
	for o: String in orders:
		orders[o].text = "%s\n%s" % ["Rest" if o == "rest" else order_name(o), orders[o].get_meta("sub")]
		_mark(orders[o], G.crew[pick] == o, G.AFF[G.HERBS[o].aff].col if G.HERBS.has(o) else hud.PAPER)
