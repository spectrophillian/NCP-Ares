extends Node
## Alchemist Lu's cauldron: brews with real clicks, checks the list stays put, takes screenshots: godot --path . -- run=concoct_shot
## Throwaway character (slot zz_autotest), wiped at the end; settings changed only in memory.
var bad := 0
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func click(c: Control) -> void:
	var h: Hud = Main.I.hud
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	at *= Vector2(DisplayServer.window_get_size()) / h.logical   # window pixels, as the mouse sends them
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at
		Input.parse_input_event(e); await wait(0.05)
func shot(n: String) -> void:
	await wait(0.5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/concoct_%s.png" % n)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Cauldron"; m.start(true); await wait(1.0)
	var h: Hud = m.hud; var keep = h.settings.get("ui_scale", 1.0)
	m.dialog(true); h._concoct_page("alchemist", "Alchemist Lu"); await shot("empty")
	var c: Control = h.ui.get_child(h.ui.get_child_count() - 1)
	check("nothing to brew", c.brew_btns[0].disabled and c.brew_btns[0].text == "Missing herbs")
	for hb in G.HERBS: if hb != "sunpeach": G.herbs["%s:2" % hb] = 6; G.herbs["%s:0" % hb] = 3
	h._concoct_page("alchemist", "Alchemist Lu"); await wait(0.3)
	c = h.ui.get_child(h.ui.get_child_count() - 1); await shot("1.0")
	h.settings.ui_scale = 1.5; h._fit(); h._concoct_page("alchemist", "Alchemist Lu"); await wait(0.4)   # the largest scale
	c = h.ui.get_child(h.ui.get_child_count() - 1)
	c.scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; c.scroll.custom_minimum_size.y = 300   # every pill fits, so shorten the list to make it scroll
	await wait(0.2); c.scroll.scroll_vertical = 99999; await wait(0.2)
	var at: int = c.scroll.scroll_vertical; var last: String = c.recipes()[-2]
	await click(c.cards[last].btn); await wait(0.1)
	check("click picks a pill", c.pick == last, c.pick)
	check("the list can scroll", at > 0, at)
	var n0: int = c.makes(last)
	for i in 2: await click(c.brew_btns[0]); await wait(0.2)
	check("two clicks, two brews", c.makes(last) == n0 - 2 or G.alch_xp >= 2, "%d -> %d" % [n0, c.makes(last)])
	check("the list stayed put", c.scroll.scroll_vertical == at and c.pick == last and is_instance_valid(c.cards[last].btn), c.scroll.scroll_vertical)
	check("says what came out", c.result.text != "", c.result.text)
	await click(c.brew_btns[1]); await shot("scrolled")
	for i in 20: c._brew(true)
	check("runs out cleanly", c.brew_btns[0].disabled and c.pick == last)
	# the grade follows herb age alone; strength and duration follow mastery
	var was: float = G.mast.alchemy; var bad_g := 0
	for l in [0, 11, 50, 100, 300]:
		G.mast.alchemy = G.mast_xp(l)
		for a in G.AGES.size(): for hb in G.HERBS: if G.grade_of(["%s:%d" % [hb, a], "%s:%d" % [hb, a], "%s:%d" % [hb, a], "%s:%d" % [hb, a]]) != mini(a, 5): bad_g += 1
	check("one age, one grade", bad_g == 0, bad_g)
	check("mixed ages: the average, rounded down", G.grade_of(["ginseng:3", "ginseng:3", "ginseng:3", "ginseng:0"]) == 2)
	var bad_s := []
	for rid in c.recipes():
		for a in 6:
			var pw := 0.0; var pd := 0.0
			for l in [0, 11, 50, 100]:
				G.mast.alchemy = G.mast_xp(l)
				var pk: Array = G.RECIPES[rid].need.map(func(x): return "%s:%d" % [x, a])
				var q := roundi(G.potency(pk)); var r: Dictionary = G.RECIPES[rid]
				var w: float = G.inst_amount(r.inst, q) if r.has("inst") else (G.stat_mult(q) if r.get("scaled", false) else G.elixir_mult(rid, a, q))
				var d: float = 0.0 if r.has("inst") else G.timed_dur(rid, q)
				if w < pw or (w == pw and not r.has("inst")) or (d <= pd and pd < 3600.0 and not r.has("inst")): bad_s.append([rid, a, l])
				pw = w; pd = d
				if a in [0, 2, 5] and rid in ["heal", "breath", "swift", "stone", "tiger"]: print("   %s  %s  mastery %d:  %s" % [rid, G.GRADES[a], l, G.pill_text(rid, a, q)])
	check("mastery makes every pill stronger and longer", bad_s.is_empty(), bad_s)
	G.mast.alchemy = was
	G.elixirs = {"breath:5:240": 1, "breath:0:400": 1}
	check("the best pill is the strongest, not the highest quality", G.best_pill("breath") == "breath:5:240")
	G.buffs = []; check("a timed pill gives what it says", G.take_elixir("breath:5:240") == "" and is_equal_approx(G.buffs[0].mult, G.elixir_mult("breath", 5, 240)) and is_equal_approx(G.buffs[0].t, G.timed_dur("breath", 240)))
	h.settings.ui_scale = 1.25; h._fit(); h._concoct_page("alchemist", "Alchemist Lu"); await wait(0.3); await shot("1.25")
	c = h.ui.get_child(h.ui.get_child_count() - 1)
	var pc: Control = c.get_child(0); check("fits the screen", pc.position.y >= 0 and pc.position.y + pc.size.y <= h.logical.y and pc.position.x >= 0, "%s in %s" % [pc.get_rect(), h.logical])
	h.settings.ui_scale = keep; h._fit()
	var back: Button = pc.find_children("*", "Button", true, false).filter(func(b): return b.text == "Back")[0]
	await click(back); await wait(0.2); check("Back returns to Lu", h.screen == "dialog" and h.ui.get_children().all(func(x): return not "cards" in x or x.is_queued_for_deletion()))
	h.close_dialog()
	G.wipe(); print("cauldron FAIL %d" % bad if bad else "cauldron PASS"); get_tree().quit(bad)
