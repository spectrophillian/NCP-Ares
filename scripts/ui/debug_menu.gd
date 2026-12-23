class_name DebugMenu
extends Control
## F9 in play: set realms, body, stats, path, items, gear and techniques; god mode; teleport; spawn elites;
## tribulation, storm and game flags. Changes apply at once; the game saves as usual.

var hud
var page := "character"
var body: VBoxContainer
var note := ""

func _init(h) -> void:
	hud = h

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()

func _p() -> Player: return Main.I.player

func _build() -> void:
	for c in get_children(): c.queue_free()
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.custom_minimum_size = Vector2(1300, 820); pc.offset_left = -650; pc.offset_right = 650; pc.offset_top = -410; pc.offset_bottom = 410
	add_child(pc)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 8); pc.add_child(root)
	var head := HBoxContainer.new(); root.add_child(head)
	head.add_child(_l("Debug  ·  %s" % (G.char_name if G.char_name != "" else "Nameless"), hud.serif, 30, hud.GOLD))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	head.add_child(_l("F9 or Esc to close", hud.sans, 18, hud.DIM))
	var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 4); root.add_child(tabs)
	for t in [["character", "Realms & stats"], ["items", "Items & gear"], ["world", "World"], ["state", "Game state"]]:
		var b := Button.new(); b.text = ("▸ " if t[0] == page else "") + t[1]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): page = t[0]; note = ""; _build())
		tabs.add_child(b)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	body = VBoxContainer.new(); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body.add_theme_constant_override("separation", 6); sc.add_child(body)
	match page:
		"character": _character()
		"items": _items()
		"world": _world()
		"state": _state()
	root.add_child(_l(note if note != "" else " ", hud.sans, 18, hud.JADE))

# ───────────── helpers ─────────────
func _l(t: String, f: Font, size: int, col: Color) -> Label:
	var l: Label = hud._label(t, f, size, col); l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _row(title: String, value: String) -> HBoxContainer:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 6); body.add_child(r)
	var l := _l(title, hud.sans, 19, hud.PAPER); l.custom_minimum_size.x = 260; r.add_child(l)
	var v := _l(value, hud.sans, 19, hud.GOLD); v.custom_minimum_size.x = 380; r.add_child(v)
	return r

func _b(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new(); b.text = text; b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size.x = 70
	b.pressed.connect(func():
		Sfx.play("click", -8.0)
		cb.call()
		G.changed.emit()
		_build())
	parent.add_child(b)
	return b

func _head(t: String) -> void:
	var l := _l(t, hud.serif, 24, hud.GOLD); body.add_child(l)

func _redress() -> void:
	var p := _p(); p.dress(); p.hp = p.max_hp(); p.qi = p.max_qi()

# ───────────── pages ─────────────
func _character() -> void:
	_head("Qi ladder")
	var r := _row("Qi level", "%d  ·  %s %s" % [G.lvl, G.realm_data().n, G.stage_name()])
	for d in [-9, -1, 1, 9]: _b(r, "%+d" % d, func(): G.lvl = clampi(G.lvl + d, 0, G.LAST); G.cult = 0.0; G.ess = 0.0; _redress())
	_b(r, "Peak", func(): G.lvl = G.LAST; G.cult = 0.0; _redress())
	r = _row("Cultivation", "%s / %s  ·  essence %s" % [G.fmt(G.cult), G.fmt(G.need()), G.fmt(G.ess)])
	_b(r, "Empty", func(): G.cult = 0.0; G.ess = 0.0)
	_b(r, "Half", func(): G.cult = G.need() * 0.5)
	_b(r, "Full", func(): G.cult = G.need(); note = "Qi bar full: press B to break through.")
	_head("Body ladder")
	r = _row("Body level", "%d  ·  %s" % [G.blvl, G.body_name()])
	for d in [-9, -1, 1, 9]: _b(r, "%+d" % d, func(): G.blvl = clampi(G.blvl + d, 0, G.BLAST); G.bpts = 0.0; _redress())
	_b(r, "Peak", func(): G.blvl = G.BLAST; G.bpts = 0.0; _redress())
	r = _row("Body progress", "%s / %s" % [G.fmt(G.bpts), G.fmt(G.bneed())])
	_b(r, "Empty", func(): G.bpts = 0.0)
	_b(r, "Full", func(): G.bpts = G.bneed())
	_head("Stats")
	r = _row("Health / qi", "%s / %s  ·  %d / %d" % [G.fmt(_p().hp), G.fmt(_p().max_hp()), int(_p().qi), int(_p().max_qi())])
	_b(r, "Heal", func(): _p().hp = _p().max_hp(); _p().qi = _p().max_qi())
	_b(r, "1 hp", func(): _p().hp = 1.0)
	_b(r, "God mode: %s" % ("ON" if _p().god else "off"), func(): _p().god = not _p().god)
	r = _row("Fatigue", "%d" % int(G.fatigue))
	for f in [0, 20, 50, 100]: _b(r, str(f), func(): G.fatigue = float(f))
	r = _row("Spirit stones", G.fmt(G.stones))
	_b(r, "+1K", func(): G.stones += 1000)
	_b(r, "+1M", func(): G.stones += 1000000)
	_b(r, "×10", func(): G.stones = maxi(G.stones * 10, 10))
	_b(r, "0", func(): G.stones = 0)
	r = _row("Sect merit", str(G.merit))
	_b(r, "+100", func(): G.merit += 100)
	_b(r, "+10K", func(): G.merit += 10000)
	_b(r, "0", func(): G.merit = 0)
	r = _row("Reputation", G.fmt(G.rep))
	for d in [-1000, -100, 100, 1000]: _b(r, "%+d" % d, func(): G.rep += d)
	_b(r, "0", func(): G.rep = 0.0)
	r = _row("Path", ("%s%s" % [G.PATHS[G.path].n, (" · " + G.PATHS[G.path].subs[G.sub].n) if G.sub != "" else ""]) if G.path != "" else "none")
	_b(r, "None", func(): G.path = ""; G.sub = ""; _redress())
	for k in G.PATHS: _b(r, G.PATHS[k].n.split(" ")[0], func(): G.path = k; G.sub = ""; _redress())
	if G.path != "":
		r = _row("Sub-path", G.PATHS[G.path].subs[G.sub].n if G.sub != "" else "none")
		_b(r, "None", func(): G.sub = "")
		for k in G.PATHS[G.path].subs: _b(r, G.PATHS[G.path].subs[k].n.split(" ")[0], func(): G.sub = k; _redress())
	r = _row("Beast cores · blood stones", "%d · %d" % [G.core, G.blood])
	_b(r, "Core +1", func(): G.core += 1)
	_b(r, "Blood +10", func(): G.blood += 10)

func _items() -> void:
	_head("Pills")
	var r := _row("Pills", ", ".join(G.PILLS.keys().map(func(k): return "%s %d" % [k, int(G.pills.get(k, 0))])))
	_b(r, "+5 each", func(): for k in G.PILLS: G.pills[k] = int(G.pills.get(k, 0)) + 5)
	_b(r, "None", func(): for k in G.PILLS: G.pills[k] = 0)
	_head("Herbs and elixirs")
	r = _row("Herbs", "%d kinds" % G.herbs.size())
	for age in [0, 2, 4, 8]: _b(r, "All %s" % G.AGES[age], func(): for h in G.HERBS: G.herbs["%s:%d" % [h, age]] = int(G.herbs.get("%s:%d" % [h, age], 0)) + 4)
	_b(r, "Clear", func(): G.herbs.clear())
	r = _row("Elixirs", "%d kinds  ·  %d working" % [G.elixirs.size(), G.buffs.size()])
	_b(r, "One of each (High)", func():
		for k in G.RECIPES:
			if k != "failed": G.elixirs["%s:2" % k] = int(G.elixirs.get("%s:2" % k, 0)) + 1)
	_b(r, "Clear buffs", func(): G.buffs.clear())
	r = _row("Harvest mastery", "%d" % G.harvest_lvl())
	_b(r, "+500 xp", func(): G.harvest_xp += 500)
	_head("Masteries and weapons")
	for k in G.MASTERIES:
		r = _row(G.MASTERIES[k].n, "%d %s" % [G.mast_lvl(k), G.mast_rank(k)])
		for l in [0, 10, 25, 50, 100]: _b(r, str(l), func(): G.mast[k] = G.mast_xp(l))
	r = _row("All masteries", "")
	_b(r, "0", func(): for k in G.MASTERIES: G.mast[k] = 0.0)
	_b(r, "50", func(): for k in G.MASTERIES: G.mast[k] = G.mast_xp(50))
	_b(r, "100", func(): for k in G.MASTERIES: G.mast[k] = G.mast_xp(100))
	r = _row("Weapon", "%s%s" % [G.WEAPONS[G.weapon].n, "  (sheathed)" if G.sheathed else ""])
	for w in ["jian", "dao"]: _b(r, G.WEAPONS[w].n, func(): G.weapons[w] = true; G.weapon = w; _redress())
	_b(r, "Sheathe / draw", func(): Main.I.player.toggle_sheathe())
	_head("Gear")
	for slot in G.GEAR:
		var t := int(G.gear[slot])
		r = _row(G.GEAR[slot].n, G.gear_name(slot, t) if t >= 0 else "none")
		_b(r, "None", func(): G.gear[slot] = -1; _redress())
		for tier in 6: _b(r, str(tier + 1), func(): G.gear[slot] = tier; _redress())
	r = _row("All gear", "")
	_b(r, "None", func(): for s in G.GEAR: G.gear[s] = -1; _redress())
	_b(r, "Tier 6", func(): for s in G.GEAR: G.gear[s] = 5; _redress())
	_head("Techniques and methods")
	r = _row("Techniques", "%d of %d" % [G.techs.size(), G.TECHS.size()])
	_b(r, "Learn all", func(): for k in G.TECHS: G.techs[k] = true)
	_b(r, "Forget all", func(): G.techs.clear())
	r = _row("Methods", ", ".join(G.methods.keys().map(func(k): return "%s %d" % [k, int(G.methods[k])])) + "  ·  using %s" % G.method)
	_b(r, "All peak", func(): for k in G.methods: G.methods[k] = 4)
	for k in G.METHODS:
		_b(r, "Use %s" % k, func():
			G.method = k
			if int(G.methods[k]) < 0: G.methods[k] = 0)

func _world() -> void:
	var w := Main.I.world
	_head("Teleport")
	var places := []
	for a in w.arrays: places.append([a.name, a.pos])
	for z in w.train_zones: places.append([z.name, z.pos])
	for z in w.spawn_zones: places.append(["Foes: " + str(z.id), Vector3(z.pos.x, Terrain.h(z.pos.x, z.pos.y), z.pos.y)])
	for k in ["elder", "alchemist", "archivist", "smith", "keeper", "veiled"]:
		if w.npc_spots.has(k): places.append(["NPC: " + k, (w.npc_spots[k] as Transform3D).origin + Vector3(0, 0, 2.0)])
	var grid := GridContainer.new(); grid.columns = 4; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for pl in places:
		var b := Button.new(); b.text = str(pl[0]); b.custom_minimum_size.x = 300; b.clip_text = true
		b.pressed.connect(func(): _teleport(pl[1]))
		grid.add_child(b)
	_head("Foes")
	var r := _row("Spawn an elite in front", "at your level")
	for k in ["tiger", "master", "ember", "frost", "assassin", "blood"]:
		_b(r, k, func():
			var p := _p(); var at := p.global_position + p.fwd() * 8.0
			at.y = Terrain.h(at.x, at.z) + 0.2
			Main.I.director.spawn(k, at, G.lvl)
			note = "Spawned %s." % k)
	r = _row("Nearby foes", "%d alive" % Main.I.director.foes.filter(func(f): return is_instance_valid(f) and f.alive()).size())
	_b(r, "Kill within 40 m", func():
		var n := 0
		for f in Main.I.director.foes.duplicate():
			if is_instance_valid(f) and f.alive() and f.type != "boss" and f.global_position.distance_to(_p().global_position) < 40.0:
				f.hurt(f.hp + 1.0, _p().global_position, 0.0, false, false); n += 1
		note = "Killed %d." % n)
	_b(r, "Calm all", func(): Main.I.director.calm_foes())
	_head("Tribulation and weather")
	var d := Main.I.director
	r = _row("Tribulation", "running" if d.trib != null else "idle")
	_b(r, "Start now", func():
		if d.trib != null: return
		G.lvl = maxi(G.lvl, 8); G.lvl = (G.lvl / G.MINORS) * G.MINORS + G.MINORS - 1; G.lvl = mini(G.lvl, G.LAST - 1)
		G.cult = G.need(); _close_then(func(): d.break_through()))
	_b(r, "End (pass)", func(): d.end_trib(true))
	_b(r, "End (fail)", func(): d.end_trib(false))
	r = _row("Storm", "%.2f" % w.atmo.storm)
	_b(r, "On", func(): w.atmo.storm_target = 1.0)
	_b(r, "Off", func(): w.atmo.storm_target = 0.0)
	r = _row("Weather", "%s  (turns in %ds)" % [w.atmo.WEATHER[w.atmo.weather].n, int(w.atmo.weather_t)])
	for wk in w.atmo.WEATHER: _b(r, w.atmo.WEATHER[wk].n, func(): w.atmo.set_weather(wk); _build())
	r = _row("Time of day", w.atmo.clock_text())
	_b(r, "+3 hours", func(): G.time += w.atmo.DAY_LEN / 8.0; _build())
	_b(r, "Noon", func(): G.time += fposmod(0.25 - w.atmo.clock_phase(), 1.0) * w.atmo.DAY_LEN; _build())
	_b(r, "Midnight", func(): G.time += fposmod(0.75 - w.atmo.clock_phase(), 1.0) * w.atmo.DAY_LEN; _build())
	r = _row("Chests", "%d on cooldown" % G.chest_t.size())
	_b(r, "Refill all", func():
		G.chest_t.clear()
		for pk in w.pickups:
			if is_instance_valid(pk) and pk.has_method("_refresh"): pk._refresh()
		note = "Chests refilled.")

func _state() -> void:
	_head("Story and flags")
	var r := _row("Met Elder Wen", str(G.met_elder))
	_b(r, "Toggle", func(): G.met_elder = not G.met_elder)
	r = _row("Crimson Elder defeated", str(G.won))
	_b(r, "Toggle", func(): G.won = not G.won)
	_b(r, "Respawn boss", func(): Main.I.director.respawn_boss(); note = "The Crimson Elder waits on the summit again.")
	r = _row("Mission", ("%s  %d" % [G.MISSIONS[G.mission].n, G.mission_n]) if G.mission != "" else "none")
	_b(r, "Clear", func(): G.mission = ""; G.mission_n = 0)
	_b(r, "Reset completed", func(): G.missions_done = {})
	r = _row("Tutorials seen", ", ".join(G.seen.keys()) if G.seen.size() else "none")
	_b(r, "Show again", func(): G.seen.clear())
	r = _row("Play time", "%d min" % int(G.time / 60.0))
	_head("Save")
	r = _row("Character file", G.slot)
	_b(r, "Save now", func(): G.save(); note = "Saved.")
	_b(r, "Reload from disk", func(): G.load_game(); _redress(); note = "Reloaded the last save.")

func _teleport(at: Vector3) -> void:
	var p := _p()
	p.global_position = at + Vector3(0, 0.6, 0); p.velocity = Vector3.ZERO; p.state = "move"; p.ride = false
	Main.I.cam.target = p.global_position + Vector3(0, 1.5, 0)
	hud.close_dialog()

func _close_then(cb: Callable) -> void:
	hud.close_dialog()
	cb.call_deferred()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F9:
		get_viewport().set_input_as_handled(); hud.close_dialog()
