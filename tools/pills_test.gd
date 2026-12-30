extends Node
## Timed pills, the meridian tasks that make room for them, blood stones and what the HUD says of them:
## godot --path . -- run=pills_test   (throwaway slot; with a display it also takes pictures: shots/pills_*.png)
var bad := 0
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await wait(0.4); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/pills_%s.png" % n)
func take(rid: String) -> String:
	var k := G.pill_key(rid, 1, 80); G.elixirs[k] = 5; return G.take_elixir(k)
func near(a: float, b: float) -> bool: return absf(a - b) < 0.0001
func fits(h, what: String) -> void:   # the lines of the status box against its frame
	var room := 470.0; var px: int = h._fs(h.sans, 14); var wide := 0.0; var odds: String = h.odds_text(true)
	for l: String in [h.fit(h.sans, PackedStringArray(["Tempering %s / %s  ·  %s" % [G.fmt(G.body_power()), G.fmt(G.body_req(G.blvl)), odds], "Tempering %s  ·  %s" % [G.fmt(G.body_power()), odds], "Tempering  ·  " + odds]), 14, room), h.fit(h.sans, PackedStringArray([G.body_name()]), 14, room)]:
		wide = maxf(wide, h.sans.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	check("status box, " + what, wide <= room and wide > 0.0, "%d of %d wide" % [wide, room])

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; var h = m.hud; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Pills"; m.start(true); await wait(0.6); m.player.god = true; G.met_elder = true
	# ---- one pill at first; blessings and raw herbs take no room
	check("one pill at first", G.buff_limit() == 1 and take("breath") == "" and take("breach") != "" and G.pills_on() == 1, take("breach"))
	check("the same pill again", take("breath") == "" and G.pills_on() == 1)
	G.buffs.append({k = "bless_demonic", stat = "str", mult = 1.5, t = 900.0}); G.herbs = {"ginseng:0": 1}; G.eat_herb("ginseng:0"); check("a blessing and a meal take no room", G.pills_on() == 1 and G.buffs.size() == 3); G.buffs = []
	# ---- the five tasks, in order, each only from its realm on
	var ql = h.QuestLog
	for i in 5:
		var q: Dictionary = G.pill_quest(); G.lvl = 9 * int(q.req) - 1
		check("%s: locked before %s" % [q.n, G.qname(q.req)], G.realm() < q.req and ql.collect().any(func(d): return d.id == "p_%d" % i and d.get("locked", false)))
		G.lvl += 1; h._meridian_page("alchemist", "Alchemist Lu"); await wait(0.05)
		var ok: Array = h.ui.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Accept") and not b.is_queued_for_deletion()); check("she offers it", ok.size() == 1); if ok.size() == 1: ok[0].pressed.emit()
		check("under way", G.pq_on and not G.open_meridian() and ql.collect().any(func(d): return d.id == "p_%d" % i and d.group == "active"))
		match q.kind:
			"brew":
				G.pq_progress("brew", int(q.get("grade", 0)) - 1); check("a lower grade does not count", G.pq_n == 0 or not q.has("grade")); G.pq_n = 0
				for n in 60:   # by the real cauldron
					if G.pq_ready(): break
					for x in G.RECIPES.heal.need: G.add_herb(x, int(q.get("grade", 0)))
					G.concoct("heal", true)
			"gather": for n in q.count: G.pq_progress("gather")
			"deliver": G.herbs = {"ginseng:1": 9, "ginseng:3": 5, "lingzhi:2": 5}
			"elite":
				G.on_kill("fox"); check("a common foe does not count", G.pq_n == 0)
				for n in q.count: G.on_kill("tiger")
		check("done", G.pq_ready() and G.open_meridian() and G.buff_limit() == i + 2 and not G.pq_on, "%d pills now" % G.buff_limit())
		if q.kind == "deliver": check("she takes the youngest that will do", G.herbs == {"ginseng:1": 9, "ginseng:3": 2}, G.herbs)
	check("six and no more", G.pill_quest().is_empty() and G.buff_limit() == 6)
	var six := ["breath", "breach", "marrow", "focus", "fortune", "swift"]; for r in six: check("takes " + r, take(r) == "")
	check("a seventh is refused", take("stone") != "" and G.pills_on() == 6, take("stone"))
	# ---- blood stones: the user's own examples
	G.path = "demonic"; G.sub = "abyssal"; G.rep = -900.0; G.blood = 100; var q0 := G.qi_rate(); var b0 := G.body_rate(); var t0 := G.btr()
	G.burn_blood(1); check("one stone", near(G.blood_mult(), 1.001) and near(G.blood_left(), 600.0)); G.burn_blood(1); check("one more: 10 min longer", near(G.blood_mult(), 1.001) and near(G.blood_left(), 1200.0)); G.blood_fires = {}
	G.burn_blood(10); check("ten at once", near(G.blood_mult(), 1.01) and near(G.blood_left(), 600.0)); G.burn_blood(10); check("ten again", near(G.blood_mult(), 1.01) and near(G.blood_left(), 1200.0)); G.blood_fires = {}
	G.burn_blood(20); G.burn_blood(20); check("twenty, twice", near(G.blood_mult(), 1.02) and near(G.blood_left(), 1200.0) and G.blood == 100 - 62, G.blood)
	check("qi, training and breakthrough", near(G.qi_rate() / q0, 1.02) and near(G.body_rate() / b0, 1.02) and near(G.btr() / t0, 1.02))
	G.burn_blood(5); check("a smaller fire waits", near(G.blood_mult(), 1.02) and near(G.blood_left(5), 600.0)); G.tick_blood(1199.0); check("it still waits", near(G.blood_left(5), 600.0) and near(G.blood_left(), 1.0)); G.tick_blood(2.0); check("then burns", near(G.blood_mult(), 1.005)); G.tick_blood(601.0); check("and goes out", G.blood_mult() == 1.0 and G.blood_fires.is_empty())
	check("not more than you have", not G.burn_blood(1000) and not G.burn_blood(0) and G.blood == 33, G.blood)
	# ---- saving, and saves from before
	G.burn_blood(10); G.save(); var keep := G.to_dict(); check("saved and loaded", G.load_game() and G.buff_limit() == 6 and near(G.blood_mult(), 1.01) and G.pills_on() == 6)
	for old: Array in [[2, 1], [6, 3], [40, 5]]:
		var d := keep.duplicate(true); for k in ["meridians", "pq_on", "pq_n", "blood_fires"]: d.erase(k)
		d.blvl = old[0] * 9; d.blood_t = 80.0; d.blood_boost = 1.5; var f := FileAccess.open(G.PATH, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
		check("an older save, body realm %d" % old[0], G.load_game() and G.buff_limit() == old[1] and G.blood_mult() == 1.0, "%d pills" % G.buff_limit())
	# ---- the HUD
	h.close_dialog(); await wait(0.2)
	var e: Array = h.effects(); check("effects listed", e.size() >= 6 and e[0].pill, e.map(func(x): return "%s %s %s" % [x.n, x.what, h.clock(x.t)])); check("clock", h.clock(605.0) == "10:05" and h.clock(3661.0) == "1:01:01")
	G.lvl = 88 * 1 - 1; G.blvl = 23; G.fatigue = 12.0; fits(h, "as reported")
	for b: int in [8, 120, 1000, 2000, G.BLAST - 1]: G.blvl = b; G.bpts = 0.0; fits(h, G.body_name()); G.bpts = G.bneed() * 3.0; fits(h, G.body_name() + ", ready")
	G.blvl = 23; G.bpts = 0.0; G.meridians = 3; G.buffs = []; for r in ["breath", "breach", "marrow", "focus"]: take(r)
	G.buffs.append({k = "bless_demonic", stat = "str", mult = 1.5, t = 900.0}); G.blood = 38; G.burn_blood(20); G.burn_blood(5); G.pq_on = true; G.dark = "foxes"; G.lvl = 87; await shot("play")
	G.blvl = 2000; G.lvl = 2300; G.cult = G.need() * 4.0; G.ess = G.need(); G.bpts = G.bneed() * 3.0; G.pq_on = false; G.dark = ""; await shot("late")
	h.toggle_sheet() if h.has_method("toggle_sheet") else h._show_sheet("status"); await shot("sheet"); h.close_dialog(); await wait(0.2)
	G.lvl = 87; G.pq_on = true; G.pq_n = 2; h._npc_page("alchemist", "Alchemist Lu"); await shot("lu"); h._meridian_page("alchemist", "Alchemist Lu"); await shot("task"); h.close_dialog()
	G.wipe(); print("pills_test: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad)); get_tree().quit(1 if bad else 0)
