extends Node
## Scripted play-through that captures screenshots: godot --path . -- autotest [only=name,...]
var only := []
func shot(n: String) -> void:
	if only.size() and not (n in only): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/play_%s.png" % n)
	print("shot ", n)
var fast := false   # "fast" arg: game time runs 2.5x so the whole run finishes sooner
func _dur(sec: float) -> String:
	return ("%.0f s" % sec) if sec < 120.0 else (("%.1f min" % (sec / 60.0)) if sec < 7200.0 else "%.1f h" % (sec / 3600.0))

func _key_ev(action: String) -> InputEventAction:
	var e := InputEventAction.new(); e.action = action; e.pressed = true; return e
func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, not fast).timeout
func tp(p: Player, x: float, z: float, yaw := 0.0) -> void:
	p.global_position = Vector3(x, Terrain.h(x, z) + 0.2, z); p.velocity = Vector3.ZERO; p.yaw = yaw
	var c := Main.I.cam; c.yaw = yaw + PI; c.target = p.global_position + Vector3(0, 1.5, 0)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)   # tests run silent
	# keep the player's real save safe: back it up now, restore it at the end
	var user_path: String = G.PATH if G.slot != "" else ""
	if user_path != "" and FileAccess.file_exists(user_path): DirAccess.copy_absolute(ProjectSettings.globalize_path(user_path), ProjectSettings.globalize_path("user://save_backup.json"))
	var user_slot := G.slot
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.substr(5).split(",")
		if a == "fast": fast = true
	if fast: Engine.time_scale = 2.5; Engine.max_physics_steps_per_frame = 16
	if G.load_game(): print("your save: ", G.rank_name(G.lvl, G.blvl), " · health ", G.fmt(G.max_hp()), " · strike ", G.fmt(G.power()), " · qi/s ", G.fmt(G.qi_rate()), " · gear ", G.gear, " · techs ", G.techs.keys().size())
	var m := Main.I; var p := m.player; var d := m.director
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await wait(1.0)
	await shot("title")
	m.hud._title_menu(); await wait(0.3)
	await shot("title_menu")
	print("characters on disk: ", G.list_saves().map(func(c): return "%s (%s)" % [c.name, c.slot]))
	m.hud._char_list(); await wait(0.3); await shot("title_chars")
	m.hud._new_char(); await wait(0.3); await shot("title_newchar")
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Autotest"; G.female = false   # a throwaway character of its own
	m.start(true)
	await wait(1.5)
	await shot("meditate")
	# walk out of the array
	Input.action_press("move_f"); await wait(1.2); Input.action_release("move_f")
	await shot("courtyard"); print("fps sect: ", Engine.get_frames_per_second(), " gpu ms ", Main.I.world.atmo.gpu_ms(), " process ms ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	# talk to the alchemist
	G.stones = 30
	var alch: Node3D = m.npcs.filter(func(n): return n.id == "alchemist")[0]
	p.global_position = alch.global_position + alch.global_basis.z * 2.0; p.yaw = atan2(-alch.global_basis.z.x, -alch.global_basis.z.z)
	m.cam.yaw = p.yaw + PI + 0.5
	await wait(0.6)
	await shot("npc_prompt")
	m.hud.open_npc(alch); await wait(1.6)
	await shot("shop")
	m.hud.close_dialog()
	# combat at the camp
	G.lvl = 20; G.blvl = 20; p.dress(); p.hp = p.max_hp(); p.qi = p.max_qi()
	var c := Terrain.CAMP
	tp(p, c.x + 18, c.y - 4, -PI * 0.5)
	for e in d.foes: if is_instance_valid(e) and e.zone == "camp": e.awake = true; e.s = "chase"
	await wait(1.5)
	p.press("atk"); await wait(0.25)
	await shot("combo1")
	p.press("atk"); await wait(0.3); p.press("atk"); await wait(0.6)
	await shot("combo3")
	p.press("q"); await wait(0.3)
	await shot("palm")
	await wait(0.8)
	p.press("e"); await wait(1.0)
	await shot("slam")
	await wait(0.6)
	p.press("r"); await wait(0.9)
	await shot("swords")
	await wait(1.5)
	await shot("fight"); print("fps in combat: ", Engine.get_frames_per_second(), " gpu ms ", Main.I.world.atmo.gpu_ms(), " cpu ms ", Main.I.world.atmo.cpu_ms(), " process ms ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, " physics ms ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	# ride the sword
	p.press("jump"); await wait(0.25); p.press("jump"); await wait(0.25); p.press("jump"); await wait(0.1)
	Input.action_press("move_f"); Input.action_press("jump"); await wait(1.5); Input.action_release("jump")
	var y0 := p.global_position.y; await wait(1.5)
	print("ride: ", p.ride, " climbed to ", snappedf(y0 - p.ground_y(), 0.1), " m, drift while holding ", snappedf(p.global_position.y - y0, 0.01))
	p.press("dash"); await wait(0.6); print("ride after shift roll: ", p.ride, " state ", p.state)
	await shot("ride")
	Input.action_release("move_f"); Input.action_press("descend"); await wait(5.0); Input.action_release("descend")
	print("after sinking to ground ride: ", p.ride)
	await wait(1.5)
	# progression: train the body in the sect yard, meditate, channel a breakthrough, choose a path
	d.calm_foes()
	G.lvl = 0; G.blvl = 0; G.cult = 0.0; G.bpts = 0.0; G.fatigue = 0.0; p.dress()
	var yard: Dictionary = m.world.train_zones[0]
	p.global_position = yard.pos + Vector3(0, 0.3, 0); p.velocity = Vector3.ZERO; p.yaw = PI * 0.5; m.cam.yaw = p.yaw + PI + 0.6
	await wait(0.5)
	p.press("t"); await wait(3.0)
	print("training: state ", p.state, " body ", G.fmt(G.bpts), "/", G.fmt(G.bneed()), " fatigue ", snappedf(G.fatigue, 0.1), " zone ", m.world.training_at(p.global_position).name)
	await shot("train")
	G.bpts = G.bneed(); p.press("t"); await wait(0.3)
	p.press("b"); await wait(0.4); print("breach state ", p.state, " k ", snappedf(p.breach_k(), 0.01))
	await shot("breach")
	await wait(G.bt_time(true) + 0.5)
	print("after body breakthrough: blvl ", G.blvl, " ", G.body_name(), " hp ", G.fmt(p.max_hp()))
	G.fatigue = 50.0; G.cult = G.need(); p.press("b"); await wait(0.3); print("fatigued breach refused: ", p.state != "breach")
	G.fatigue = 0.0; p.state = "move"
	print("rates lvl 0: qi/s ", G.qi_rate(), " stage s ", G.need() / G.qi_rate(), " | lvl 60: ", G.qi_need(60) / (G.qi_need(60) / (25.0 * pow(1.045, 60))), " s/stage")
	print("fmt: ", G.fmt(1234.0), " ", G.fmt(5.6e7), " ", G.fmt(8.9e12), " ", G.fmt(1.2e21))
	G.lvl = 9; p.dress()
	var elder: Node3D = m.npcs.filter(func(n): return n.id == "elder")[0]
	G.met_elder = true
	m.hud.open_npc(elder); await wait(0.5)
	await shot("elder_paths")
	m.hud._choose_path_page("elder", elder.title, ["righteous", "beast"], "test"); await wait(0.4)
	await shot("path_choice")
	m.hud.close_dialog()
	G.path = "demonic"; G.rep = -5000.0
	print("demonic hp mult ", snappedf(G.path_hp(), 0.01), " dmg ", G.path_dmg(), " stones ", G.stone_mult())
	G.path = ""; G.rep = 0.0
	var glade: Dictionary = m.world.arrays.filter(func(a): return a.name == "Whispering Pine Glade")[0]
	print("glade mult at QC: ", m.world.meditation_mult(glade.pos), " at mortal: ", (func(): G.lvl = 0; var r = m.world.meditation_mult(glade.pos); G.lvl = 9; return r).call())
	tp(p, 18, 30, PI)
	await wait(1.5)
	var guards: Array = d.foes.filter(func(e): return is_instance_valid(e) and e.type == "guard")
	print("guards ", guards.size(), " awake ", guards.filter(func(e): return e.awake).size())
	await shot("guards")
	# chests, herbs and alchemy
	d.calm_foes()
	var chest: Pickup = m.world.pickups.filter(func(k): return k.kind == "chest" and k.id == "tea")[0]
	tp(p, chest.global_position.x + 1.6, chest.global_position.z, -PI * 0.5)
	await wait(0.6)
	await shot("chest_prompt")
	var st0 := G.stones
	p.interact_target = chest; p.press("interact"); await wait(0.5)
	print("chest opened: stones +", G.stones - st0, " gear ", G.gear, " herbs ", G.herbs.size(), " available after ", chest.available())
	await shot("chest_open")
	var hb: Pickup = m.world.pickups.filter(func(k): return k.kind == "herb")[0]
	tp(p, hb.global_position.x + 1.2, hb.global_position.z, -PI * 0.5)
	await wait(0.5)
	var h0 := G.herbs.size(); var hx := G.harvest_xp
	p.inv = 30.0
	p.interact_target = hb; p.press("interact"); await wait(0.6)
	await shot("gather")
	await wait(hb.gather_time() + 0.4)
	print("gathered: state ", p.state, " harvest xp ", G.harvest_xp - hx, " herb kinds ", h0, " -> ", G.herbs.size())
	for i in 4: G.add_herb("ginseng", 2); G.add_herb("stoneroot", 2); G.add_herb("moonpetal", 1); G.add_herb("lingzhi", 1); G.add_herb("bloodlotus", 1)
	var bt0 := G.btr()
	var res := G.concoct("breach", true)
	print("concoct: ", res, " elixirs ", G.elixirs)
	for k in G.elixirs.keys(): print("take ", k, ": '", G.take_elixir(k), "'")
	print("breakthrough speed ", snappedf(bt0, 0.01), " -> ", snappedf(G.btr(), 0.01), " buffs ", G.buffs.size(), "/", G.buff_limit())
	var alch2: Node3D = m.npcs.filter(func(n): return n.id == "alchemist")[0]
	m.hud.dlg_npc = alch2; Main.I.dialog(true, alch2); m.hud._concoct_page("alchemist", alch2.title); await wait(0.4)
	await shot("cauldron")
	m.hud.close_dialog()
	var smith: Node3D = m.npcs.filter(func(n): return n.id == "smith")[0]
	G.stones = 5000; m.hud.open_npc(smith); await wait(0.4)
	await shot("smith")
	m.hud.close_dialog()
	# techniques and the new foes
	for k in G.TECHS: G.learn_tech(k)
	G.lvl = 30; G.blvl = 30; p.dress(); p.hp = p.max_hp(); p.qi = p.max_qi()
	G.give_gear("sword", 3); G.give_gear("robe", 3)
	var c2 := Terrain.CAMP
	tp(p, c2.x + 30, c2.y + 30, 0.0)
	await wait(0.5)
	var foes_new := []
	for k in ["assassin", "tiger", "blood", "ember"]:
		var at := p.global_position + Vector3(randf_range(-8, 8), 0, 9.0 + randf_range(0, 4)); at.y = Terrain.h(at.x, at.z) + 0.3
		var f: Foe = d.spawn(k, at, G.lvl, "test"); f.awake = true; f.s = "chase"; foes_new.append(f)
	await wait(4.0)
	await shot("elites")
	var moves := {}
	for i in 40:
		for f in foes_new: if is_instance_valid(f) and f.s == "wind": moves[f.mv] = true
		await wait(0.1)
	print("foe techniques seen: ", moves.keys(), " player hp ", G.fmt(p.hp), "/", G.fmt(p.max_hp()))
	p.hp = p.max_hp(); p.qi = p.max_qi(); p.state = "move"; p.inv = 0.0
	p.press("pressure"); await wait(0.3)
	await shot("pressure")
	p.qi = p.max_qi(); p.cd.burst = 0.0; p.press("burst"); await wait(0.4)
	await shot("burst")
	p.qi = p.max_qi(); p.press("refine"); await wait(0.2); print("refine mult ", G.refine_mult())
	p.qi = p.max_qi(); p.press("heavy"); await wait(0.8)
	print("after techniques: foes alive ", foes_new.filter(func(f): return is_instance_valid(f) and f.alive()).size())
	m.hud.toggle_sheet(); m.hud._show_sheet("techs"); await wait(0.3); await shot("sheet_techs")
	m.hud._show_sheet("status"); m.hud.close_dialog()
	# inventory: first-time tutorial, then the grid; take a pill from it
	G.seen.erase("inventory"); G.add_pill("heal", 0, G.SHOP_Q, 3)
	m.hud.toggle_inv(); await wait(0.4); await shot("inv_tutorial")
	var inv: Inventory = m.hud.ui.get_child(m.hud.ui.get_child_count() - 1)
	for b in inv.tut.find_children("*", "Button", true, false): (b as Button).pressed.emit()
	var heal_key9 := "pill:" + G.pill_key("heal", 0, G.SHOP_Q)
	await wait(0.3); inv._select(heal_key9); await wait(0.2); await shot("inv_all")
	var before := G.pill_count("heal"); inv._use(heal_key9); await wait(0.2)
	print("inventory: pill taken ", before, " -> ", G.pill_count("heal"), "  tutorial seen ", G.seen.get("inventory", false))
	# eepy batch 9: every pill brewed, quality-scaled, sprites, A–Z sort
	for hid in G.HERBS: G.add_herb(hid, 2, 2); G.add_herb(hid, 5, 1)
	for rid in G.RECIPES: if rid != "failed" and not rid.begins_with("bless"): G.add_pill(rid, 1, 90)
	Inventory.sort_az = true; inv._set_cat("all"); await wait(0.4); await shot("inv_sorted")
	var inv_names := []
	for gc9 in inv.grid.get_children(): for tk9 in inv.tiles: if inv.tiles[tk9] == gc9: inv_names.append(inv._base_name(inv.items[tk9]))
	var in_order := true
	for i in inv_names.size() - 1: if inv_names[i].naturalnocasecmp_to(inv_names[i + 1]) > 0: in_order = false
	print("inventory A–Z: %d tiles, in order %s, first %s, last %s" % [inv_names.size(), in_order, inv_names[0] if inv_names.size() else "-", inv_names[-1] if inv_names.size() else "-"])
	inv._set_cat("herbs"); await wait(0.3); await shot("inv_herbs_sprites")
	inv._set_cat("pills"); await wait(0.3); inv._select("pill:" + G.pill_key("tiger", 1, 90)); await wait(0.2); await shot("inv_pills_sprites")
	Inventory.sort_az = false
	var unbrewable := G.RECIPES.keys().filter(func(rid): return rid != "failed" and not rid.begins_with("bless") and (G.RECIPES[rid].need.size() != 4 or G.RECIPES[rid].need.any(func(h): return not G.HERBS.has(h))))
	print("recipes: %d brewable, shop pills all brewable %s, unbrewable %s (want [])" % [G.RECIPES.size() - 4, G.SHOP_PILLS.all(func(k): return G.RECIPES[k].need.size() == 4), unbrewable])
	for ik in ["heal", "qi", "calm", "essence", "ward"]:
		print("  %s: quality 40 %.0f%%, 160 %.0f%%, 640 %.0f%%" % [ik, G.inst_amount(ik, 40) * 100.0, G.inst_amount(ik, 160) * 100.0, G.inst_amount(ik, 640) * 100.0])
	print("  breach pill: quality 40 '%s', 240 '%s'" % [G.pill_text("breach", 0, 40), G.pill_text("breach", 5, 240)])
	var pots := []
	for hid in ["ginseng", "starberry", "dragonmoss"]: pots.append(G.potency([hid + ":2", hid + ":2", hid + ":2", hid + ":2"]))
	print("  potency of four 100-year herbs, common / uncommon / rare: %.0f / %.0f / %.0f" % pots)
	p.hp = p.max_hp() * 0.2; var hp_a := p.hp
	for i in 3: print("  rapid pill %d: '%s'" % [i, p.take_pill(G.best_pill("heal"))])
	print("  three heal pills in a row: %.0f%% of health to come over %.1f s (from %.0f%%)" % [p.heal_rate * p.heal_t * 100.0, p.heal_t, hp_a / p.max_hp() * 100.0])
	var rh := {}
	for i in 2000: var hh := G.random_herb(); rh[G.HERBS[hh].rar] = int(rh.get(G.HERBS[hh].rar, 0)) + 1
	print("  random herb drops by rarity (1/2/3): %s" % rh)
	var ek := G.elixirs.duplicate(); var hb9 := G.herbs.duplicate()
	G.save()
	var sj = JSON.parse_string(FileAccess.get_file_as_string(G.PATH))
	sj["pills"] = {heal = 2, qi = 1, ward = 1}; sj["elixirs"] = {"breach:2": 3}
	var sf9 := FileAccess.open(G.PATH, FileAccess.WRITE); sf9.store_string(JSON.stringify(sj)); sf9.close()
	G.load_game()
	print("  old save: pills %s" % G.elixirs)
	G.elixirs = ek; G.herbs = hb9; G.save()
	inv._set_cat("herbs"); await wait(0.3); await shot("inv_herbs")
	m.hud.toggle_inv(); await wait(0.2)
	print("inventory closed: screen ", m.hud.screen, " mode ", m.mode)
	m.hud.toggle_guide("herbs"); await wait(0.3); await shot("guide")
	m.hud.toggle_guide(); await wait(0.2)
	m.hud.open_debug(); await wait(0.3); await shot("debug")
	var dbg: DebugMenu = m.hud.ui.get_child(m.hud.ui.get_child_count() - 1)
	dbg.page = "world"; dbg._build(); await wait(0.3); await shot("debug_world")
	m.hud.close_dialog(); await wait(0.2)
	print("guide/debug closed: screen ", m.hud.screen, " mode ", m.mode)
	# friend feedback batch: sheathe and bare hands, the dao, masteries, swimming, cultivation circle, breakthrough fx, map, fps
	m.hud.settings.fps = true
	p.god = true
	G.lvl = 20; G.blvl = 20; p.dress(); p.state = "move"
	tp(p, c.x + 18, c.y - 4, -PI * 0.5)
	for e in d.foes: if is_instance_valid(e) and e.zone == "camp": e.awake = true; e.s = "chase"
	var near_e: Foe = d.nearest_foe(p.global_position, 60.0)
	if near_e: tp(p, near_e.global_position.x + 1.6, near_e.global_position.z, -PI * 0.5)
	await wait(0.6)
	p.press("sheathe"); await wait(0.3)
	print("sheathed: ", G.sheathed, " hand blade shown ", p.rig.weapon.visible if p.rig.weapon else null, " back blade shown ", p.rig.back_sword.visible if p.rig.back_sword else null)
	await shot("sheathed")
	var fx0: float = G.mast.fist
	for i in 6: p.press("atk"); await wait(0.32)
	await shot("fists")
	print("fist mastery xp ", fx0, " -> ", G.mast.fist, "  strike mult ", G.strike_mult())
	p.press("sheathe"); await wait(0.2)
	G.weapons.dao = true; G.weapon = "dao"; p.dress(); await wait(0.4)
	for i in 3: p.press("atk"); await wait(0.35)
	await shot("dao")
	print("blade mastery xp ", G.mast.blade, "  weapon ", G.weapon_name())
	G.weapon = "jian"; p.dress()
	d.calm_foes()
	# swimming: faster, and no roll
	var sx := -120.0; var sz := Terrain.river_z(sx)
	for k in 30:
		if Terrain.h(sx, sz) < -1.2: break
		sx += 7.0; sz = Terrain.river_z(sx)
	p.global_position = Vector3(sx, -0.6, sz); p.velocity = Vector3.ZERO
	await wait(1.0)
	Input.action_press("move_f"); await wait(1.2)
	var sw0 := p.global_position
	await wait(1.0)
	print("swimming ", p.swimming, " speed ", snappedf(Vector2(p.global_position.x - sw0.x, p.global_position.z - sw0.z).length(), 0.1), " m/s")
	p.press("dash"); await wait(0.1)
	print("after dash in water: state ", p.state, " (want move)")
	await shot("swim")
	Input.action_release("move_f")
	# cultivation circle at several realms
	for rl in [0, 3, 6, 11]:
		G.lvl = rl * G.MINORS; G.cult = 0.0; p.dress()
		tp(p, 60, 30, 0.0); await wait(0.5)
		p.state = "move"; p.press("c"); await wait(3.2)
		m.cam.pitch = -0.75; m.cam.zoom(rl * 1.2)
		await wait(0.5)
		await shot("taiji_%d" % rl)
		print("taiji realm ", rl, " layers ", p.taiji._layers.size(), " state ", p.state)
		m.cam.zoom(-rl * 1.2)
		p.press("c"); await wait(0.6)
	var path0 := G.path
	for pth in ["righteous", "beast", "demonic"]:
		G.path = pth; G.lvl = 6 * G.MINORS; p.dress()
		tp(p, 60, 30, 0.0); await wait(0.4)
		p.state = "move"; p.press("c"); await wait(2.5)
		m.cam.pitch = -0.75; m.cam.zoom(6.0); await wait(0.4)
		await shot("seal_%s" % pth)
		m.cam.zoom(-6.0); p.press("c"); await wait(0.5)
	G.path = path0; p.dress()
	for bl in [2, 7, 11]:
		G.blvl = bl * G.MINORS; G.fatigue = 0.0; p.dress()
		tp(p, 60, 30, 0.0); await wait(0.5)
		p.state = "move"; p.press("t"); await wait(3.2)
		m.cam.pitch = -0.75; m.cam.zoom(bl * 1.2)
		await wait(0.5)
		await shot("body_seal_%d" % bl)
		print("body seal realm ", bl, " layers ", p.taiji._layers.size(), " state ", p.state)
		m.cam.zoom(-bl * 1.2)
		p.press("t"); await wait(0.6)
	G.blvl = 20; p.dress()
	# hard requirements (Trello table): Max Qi / Max Health must reach the stage's requirement
	print("qi requirements: ", [0, 1, 7, 8, 9, 18, 27, 36, 45, 54].map(func(l): return "%d:%s" % [l, G.fmt(G.qi_req(l))]))
	print("body requirements: ", [0, 1, 7, 8, 9, 18, 27, 36].map(func(l): return "%d:%s" % [l, G.fmt(G.body_req(l))]))
	print("the long ladder: qi req at 500 %s, at %d %s; body at %d %s" % [G.fmt(G.qi_req(500)), G.LAST, G.fmt(G.qi_req(G.LAST)), G.BLAST, G.fmt(G.body_req(G.BLAST))])
	G.lvl = 19; G.fatigue = 0.0; G.buffs = []
	var nd0: float = G.need()
	G.cult = nd0 * 0.6; var lv1 := G.lvl
	print("60%% through: max qi %s / %s, bar %.2f, %s" % [G.fmt(G.max_qi()), G.fmt(G.qi_req(G.lvl)), G.bt_progress(false), Hud.odds_text(false)])
	d.break_through(); print("below the requirement: level %d -> %d (want no change)" % [lv1, G.lvl])
	G.cult = nd0; var raw0 := G.qi_raw(); d.break_through()
	print("at the requirement: level %d, max qi kept %s -> %s, bar %.2f" % [G.lvl, G.fmt(raw0), G.fmt(G.qi_raw()), G.bt_progress(false)])
	G.lvl = 19; G.cult = nd0
	G.gain_cult(nd0); print("overflow: gathering one more need's worth past full gives %.2f needs (want 1.35)" % (G.cult / nd0))
	G.cult = nd0 * 0.5
	var rch0: int = G.bt_reach(false)
	G.buffs = [{k = "qisea", stat = "maxqi", mult = 4.0, t = 600.0}]
	print("Qi Sea pill ×4 at 50%%: reach %d -> %d stages, ready %s" % [rch0, G.bt_reach(false), G.full()])
	var lv0 := G.lvl
	d.break_through()
	print("pill-boosted breakthrough: level %d -> %d (leapt %d, stops before the tribulation at %d), cult %s" % [lv0, G.lvl, G.lvl - lv0 - 1, (lv0 / 9 + 1) * 9 - 1, G.fmt(G.cult)])
	G.buffs = []; G.lvl = 19; G.cult = 0.0
	print("rank 0 / 27 / 54: foe hp %s / %s / %s, foe dmg %s / %s / %s; arts qi ×%.2f / ×%.1f / ×%s" % [G.fmt(G.hp_at(0, 0)), G.fmt(G.hp_at(27, 27)), G.fmt(G.hp_at(54, 54)), G.fmt(G.dmg_at(0, 0)), G.fmt(G.dmg_at(27, 27)), G.fmt(G.dmg_at(54, 54)), G.qi_floor(0) / 60.0, G.qi_floor(27) / (60.0 + 12 * 27), G.fmt(G.qi_floor(54) / (60.0 + 12 * 54))])
	# eepy batch 7: always attempt the body, pills keep you sitting, no training fatigue, foes heal when you leave
	G.lvl = 19; G.blvl = 10; G.bpts = 0.0; G.fatigue = 0.0; G.buffs = []; p.hp = p.max_hp(); p.state = "move"
	p.breach_body = true; p.state = "breach"; p.t = 0.0
	var died := false; var hp_min12 := 1e30
	for i in 120:
		await wait(0.05)
		hp_min12 = minf(hp_min12, p.hp)
		if p.state == "dead": died = true; break
		if p.state != "breach": break
	print("body breakthrough short of the requirement: died %s (want false), hp %.1f (want 1), fatigue %d (want 100), state %s, body level %d (want 10)" % [died, hp_min12, int(G.fatigue), p.state, G.blvl])
	await wait(0.5); if p.state == "dead": p.respawn()
	G.fatigue = 0.0; p.hp = p.max_hp(); p.state = "move"
	# eepy batch 12: pill hotkeys 1-5
	G.elixirs.clear(); G.hotbar = ["", "", "", "", ""]
	G.add_pill("heal", 0, G.SHOP_Q, 2); G.add_pill("heal", 2, 120, 1); G.add_pill("calm", 0, G.SHOP_Q, 1)
	var hk12 := G.best_pill("heal")
	G.set_hot(0, hk12); G.set_hot(2, G.best_pill("calm")); G.set_hot(4, hk12)
	print("hotbar after assigning: %s (heal leaves key 1 for key 5)" % [G.hotbar])
	G.set_hot(0, G.pill_key("heal", 0, G.SHOP_Q)); p.hp = p.max_hp() * 0.3
	for i12 in 4: p.hot_pill(0); await wait(0.05)
	print("key 1 four times: heal pills left %d (want 0, the plain ones then the strong one), hp %.0f%% (rising)" % [G.pill_count("heal"), 100.0 * p.hp / p.max_hp()])
	G.add_pill("heal", 0, G.SHOP_Q, 3); p.hp = p.max_hp() * 0.5; G.set_hot(1, G.best_pill("heal"))
	G.seen["inventory"] = true; m.hud.toggle_inv(); await wait(0.3)
	var inv12: Inventory = m.hud.ui.get_child(m.hud.ui.get_child_count() - 1)
	inv12._set_cat("pills"); inv12._select("pill:" + G.best_pill("calm")); await wait(0.2)
	await shot("inventory_hotkeys"); m.hud.close_dialog(); await wait(0.3)
	await shot("hotbar")
	p.state = "sit"; G.elixirs.clear(); G.add_pill("spirit", 0, G.SHOP_Q, 3)
	p.take_pill(G.best_pill("spirit")); await wait(0.05); var st_a: String = p.state
	p.take_pill(G.best_pill("spirit")); await wait(0.05)
	print("pill while meditating: state %s / %s (want sit), pills left %d (want 1)" % [st_a, p.state, G.pill_count("spirit")])
	p.state = "move"
	var tz7: Dictionary = m.world.train_zones[0]
	tp(p, tz7.pos.x, tz7.pos.z); await wait(0.3); G.fatigue = 0.0; p.press("t"); await wait(3.0)
	print("training 3 s at %s: fatigue %.2f (want 0)" % [tz7.name, G.fatigue]); p.press("t"); await wait(0.3)
	var lf7: Foe = null
	for e in d.foes:
		if is_instance_valid(e) and e.alive() and e.type != "boss": lf7 = e; break
	if lf7:
		lf7.awake = true; lf7.s = "chase"; lf7.hp = lf7.max_hp * 0.3
		tp(p, lf7.global_position.x + 80.0, lf7.global_position.z); await wait(0.6)
		print("foe left behind: hp %.0f%% (want 100), awake %s" % [100.0 * lf7.hp / lf7.max_hp, lf7.awake])
	# eepy batch 8: demonic hostility, renown, zone bosses, stones by level
	var gz: Foe = null
	for e in d.foes:
		if is_instance_valid(e) and e.alive() and e.type == "guard": gz = e; break
	if gz:
		var pk := G.path
		G.path = ""; tp(p, gz.global_position.x + 9.0, gz.global_position.z); gz.awake = false; gz.s = "idle"; await wait(1.0)
		var calm_ok: bool = not gz.awake
		G.path = "demonic"; tp(p, gz.global_position.x + 9.0, gz.global_position.z); await wait(1.0)
		print("guard: calm with no path %s, hunts the demonic %s" % [calm_ok, gz.awake])
		G.path = pk; gz.awake = false; gz.s = "idle"; tp(p, 0, 60)
	var rp0 := G.rep; G.on_kill("bandit"); var rp1 := G.rep; G.on_kill("guard"); var rp2 := G.rep
	print("renown: evil bandit %+.0f, guard %+.0f, innocent %+.0f (realm %d)" % [rp1 - rp0, rp2 - rp1, -12.0 * G.infamy_scale(), G.realm()])
	G.rep = rp0; G.kills -= 2
	print("stones per drop by foe level 0/27/54/81: %s / %s / %s / %s" % [G.fmt(G.foe_stone_worth(0)), G.fmt(G.foe_stone_worth(27)), G.fmt(G.foe_stone_worth(54)), G.fmt(G.foe_stone_worth(81))])
	var bz: Dictionary = {}
	for zz7 in m.world.spawn_zones: if zz7.id == "forest": bz = zz7
	d.elite_dead.erase("forest")
	for e in d.foes: if is_instance_valid(e) and e.zone == "forest" and e.stats.get("elite", false): e.queue_free()
	await wait(0.1)
	for i in 3: d._spawn_in(bz)
	var qn := d.foes.filter(func(e): return is_instance_valid(e) and e.zone == "forest" and e.type == "foxqueen").size()
	print("forest boss after spawning: %d Nine-Tailed Matriarch (want 1); bosses respawn after %.0f s, foes after %.0f s" % [qn, d.ELITE_RESPAWN, d.FOE_RESPAWN])
	print("final boss fights at level %d (%s %s)" % [G.BOSS_FIGHT_LVL, G.qname(G.BOSS_FIGHT_LVL / 9), G.NUMERALS[G.BOSS_FIGHT_LVL % 9]])
	# eepy batch 10: gain rates per major realm, rank numbers, Qi Pressure switch, breakthrough stance, zone signs
	var l10 := G.lvl; var c10 := G.cult; var b10 := G.blvl
	var rates := []
	for lv10 in [9, 13, 16, 18]: G.lvl = lv10; rates.append(G.qi_rate())
	print("qi rate at stages 9/13/16 (one realm) then 18: %s / %s / %s -> %s (same within the realm)" % [G.fmt(rates[0]), G.fmt(rates[1]), G.fmt(rates[2]), G.fmt(rates[3])])
	var brates := []
	for bl10 in [9, 16, 18]: G.blvl = bl10; brates.append(G.body_rate())
	print("body rate at 9/16 then 18: %s / %s -> %s" % [G.fmt(brates[0]), G.fmt(brates[1]), G.fmt(brates[2])])
	G.lvl = l10; G.cult = c10; G.blvl = b10
	m.hud.settings.rank_nums = true; m.hud.apply_settings()
	print("rank numbers: %s %s · %s · top %s / %s" % [G.qname(), G.stage_name(), G.body_name(), G.qname(G.NREALMS - 1), G.bname(G.NREALMS - 1)])
	await wait(0.2); await shot("rank_numbers")
	m.hud.settings.rank_nums = false; m.hud.apply_settings()
	G.techs["pressure"] = true; p.qi = p.max_qi(); var pq0 := p.qi
	p.cd.pressure = 0.0; p.press("pressure"); await wait(1.5)
	var on10: bool = d.pressure_on; var drained := 1.0 - p.qi / pq0
	await shot("pressure_on")
	p.cd.pressure = 0.0; p.press("pressure"); await wait(0.3)
	print("qi pressure: on %s (want true), %.0f%% qi drained in 1.5 s, then off %s (want false); reach %.0f m now, %.0f m at realm 5" % [on10, drained * 100.0, not d.pressure_on, G.pressure_r(), 6.0 + 2.0 * 5])
	print("zone signs: %d (qi grounds %d, training grounds %d)" % [m.world.signs.size(), m.world.arrays.size(), m.world.train_zones.size()])
	var ov := []
	for za in m.world.arrays:
		for zt in m.world.train_zones:
			if Vector2(za.pos.x - zt.pos.x, za.pos.z - zt.pos.z).length() < za.r + zt.r: ov.append("%s / %s" % [za.name, zt.name])
	print("qi grounds overlapping training grounds: %s (want none)" % [ov])
	G.pace = 0.2
	for i in 6: Input.parse_input_event(_key_ev("pace_down"))
	await wait(0.1); print("pace after six steps down from 20%%: %d%%" % roundi(G.pace * 100.0)); G.pace = 1.0
	G.buffs = []
	for pl in [0, 9, 27, 54, 80, 107, 108, 500]:
		print("  pace: stage %d takes %s at the best grounds (×%s, method ×2)" % [pl, _dur(G.target_secs(pl)), G.fmt(G.qi_ref(pl / 9))])
	await shot("leap")
	# breakthroughs, low and high
	for rl in [1, 5, 10]:
		G.lvl = rl * G.MINORS - 1; G.cult = G.need(); p.dress()
		d.level_up()
		await wait(0.7)
		await shot("ascend_%d" % rl)
		await wait(2.5)
	G.lvl = 20; p.dress()
	# the map
	m.hud.toggle_map(); await wait(0.4)
	await shot("map")
	MapView.show_herbs = true; MapView.show_foes = true; MapView.zoom = 2.5
	m.hud.close_dialog(); m.hud.toggle_map(); await wait(0.4)
	await shot("map_toggles")
	MapView.show_herbs = false; MapView.show_foes = false; MapView.zoom = 1.0
	m.hud.close_dialog(); await wait(0.2)
	m.hud.toggle_sheet(); m.hud._show_sheet("mast"); await wait(0.3); await shot("sheet_mast"); m.hud.close_dialog()
	# friend reports 2: guard footwork, moving strikes, new dashes, cloud soaring, outer lands, market, technique page
	G.lvl = 4 * G.MINORS + 2; G.blvl = 30; G.sheathed = false; p.dress(); p.qi = p.max_qi(); p.state = "move"
	tp(p, 60, 30, 0.0); await wait(0.6)
	Input.action_press("guard"); Input.action_press("move_f"); await wait(1.0)
	var g0 := p.global_position; await wait(0.5)
	print("guard walk: anim ", p.rig.cur, " speed ", snappedf(Vector2(p.global_position.x - g0.x, p.global_position.z - g0.z).length() / 0.5, 0.1), " m/s (want ~2)")
	await shot("guard_walk")
	Input.action_release("guard"); await wait(0.3)
	var a0 := p.global_position
	p.press("atk"); await wait(0.3)
	print("moving strike: moved ", snappedf(p.global_position.distance_to(a0), 0.1), " m in 0.3 s (state ", p.state, ")")
	await wait(0.5)
	print("run speed with body realm %d: x%.2f" % [G.brealm(), G.move_mult()])
	Input.action_release("move_f"); await wait(0.6)
	# air dash
	p.press("jump"); await wait(0.25)
	var ad0 := p.global_position
	p.press("dash"); await wait(0.3)
	print("air dash: state seen, moved ", snappedf(Vector2(p.global_position.x - ad0.x, p.global_position.z - ad0.z).length(), 0.1), " m, air_dashed ", p.air_dashed)
	await wait(1.2)
	# gale lunge through foes
	p.lock = null
	for e in d.foes: if is_instance_valid(e) and e.zone == "meadow": e.queue_free()   # only the test foe ahead
	await wait(0.1)
	var lp := p.global_position + p.fwd() * 5.0; lp.y = Terrain.h(lp.x, lp.z) + 0.3
	var lf := d.spawn("bandit", lp, 3, "test")
	await wait(0.3)
	print("lunge target: %.1f m ahead, height diff %.1f" % [p.flat_dist(lf), lf.global_position.y - p.global_position.y])
	p.press("atk"); await wait(0.15); p.press("dash"); await wait(0.1)
	print("gale lunge: state ", p.state, " aimed at the test foe ", p.lunge_target == lf, " (", p.lunge_target.type if p.lunge_target else "none", ")"); await shot("lunge")
	await wait(0.4)
	print("lunge hit ", p._lunge_hit.size(), " foe hp ", snappedf(lf.hp, 0.1), "/", snappedf(lf.max_hp, 0.1))
	if is_instance_valid(lf): lf.queue_free()
	await wait(1.0)
	# batch A: stun resistance, elites immune, breakthrough costs and resuming
	var sf := d.spawn("bandit", lp, 3, "test")
	await wait(0.3)
	var stuns := []
	for i in 5:
		sf.hp = sf.max_hp; sf.stun = 0.0
		var took: bool = sf.try_stun(0.7)
		stuns.append(snappedf(sf.stun, 0.01) if took else 0.0)
	print("stun resist, 5 heavy blows in a row: ", stuns)
	var ef := d.spawn("tiger", lp + Vector3(3, 0, 0), 3, "test")
	await wait(0.2)
	print("elite stun immune: ", not ef.try_stun(1.7))
	sf.queue_free(); ef.queue_free()
	G.blvl = 2 * G.MINORS + 3; G.bpts = G.bneed(); G.fatigue = 0.0; p.dress(); p.hp = p.max_hp()
	p.state = "move"; p.press("t"); await wait(0.5)
	var hp_before: float = p.hp
	p.press("b"); await wait(0.2)
	print("body breakthrough from training: state ", p.state, " cost ", G.fmt(p.bt_cost(true)), " of ", G.fmt(p.max_hp()))
	await wait(G.bt_time(true) + 0.8)
	print("after body breakthrough: state %s (want train), blvl %d, hp %.0f%% (was %.0f%%)" % [p.state, G.blvl, p.hp / p.max_hp() * 100.0, hp_before / p.max_hp() * 100.0])
	p.press("t"); await wait(0.3)
	G.cult = G.need(); G.fatigue = 0.0; p.qi = p.max_qi()
	if not G.major_next():
		p.state = "move"; p.press("c"); await wait(0.5)
		p.press("b"); await wait(G.bt_time(false) * 0.7)
		print("qi breakthrough stance: lift %.2f m (want > 0.4), lotus %.2f (want ~0, not the meditation seat)" % [p.lift, p.lotus.influence])
		await shot("breach_qi")
		await wait(G.bt_time(false) * 0.3 + 0.8)
		print("qi breakthrough from meditating: state %s (want sit), qi %.0f%%" % [p.state, p.qi / p.max_qi() * 100.0])
		p.press("c"); await wait(0.3)
	print("flight speed ×%.2f at max qi %s" % [p.flight_mult(), G.fmt(p.max_qi())])
	# stamina: spam Shift and count the rolls that happen
	p.god = false; p.stamina = p.STAM_MAX; await wait(0.2)
	var rolls := 0
	for i in 10:
		p.cd.dash = 0.0; p.state = "move"
		var st_before: float = p.stamina
		p.press("dash"); await wait(0.08)
		if p.stamina < st_before: rolls += 1
	print("stamina: %d of 10 rapid dodges went through, stamina now %.0f" % [rolls, p.stamina])
	await shot("stamina")
	await wait(2.5)
	print("stamina after 2.5 s rest: %.0f" % p.stamina)
	p.god = true
	# throat singing bakes on a worker thread
	var t0 := Time.get_ticks_msec()
	Sfx.set_throat(true)
	while not Sfx.bank.has("throat") and Time.get_ticks_msec() - t0 < 20000: await wait(0.2)
	print("throat singing baked: %s (%.1f s of audio) in %d ms" % [Sfx.bank.has("throat"), (Sfx.bank.throat.data.size() / 2.0 / Sfx.RATE) if Sfx.bank.has("throat") else 0.0, Time.get_ticks_msec() - t0])
	Sfx.set_throat(false)
	# shadow step: Shift twice
	var ss0 := p.global_position; p.qi = p.max_qi()
	p.press("dash"); await wait(0.12); p.press("dash"); await wait(0.15)
	print("shadow step: moved ", snappedf(Vector2(p.global_position.x - ss0.x, p.global_position.z - ss0.z).length(), 0.1), " m (roll alone ~3)")
	await wait(0.8)
	# flight is always the sword now (no cloud), even sheathed; fast flight keeps the robe on the body
	p.press("sheathe"); await wait(0.3); p.qi = p.max_qi()
	for i in 3: p.press("jump"); await wait(0.3)
	print("sheathed flight: ride ", p.ride, " board shown ", p.board.visible)
	p.ride_fast = true; Input.action_press("move_f"); await wait(2.0)
	var spd: float = Vector2(p.velocity.x, p.velocity.z).length()
	var far_pt := 0.0
	for cs in p.rig.find_children("*", "SkeletonModifier3D", true, false):
		if cs.get("chains") == null: continue
		for ch in cs.chains:
			for q in ch.p: far_pt = maxf(far_pt, Vector2(q.x - p.global_position.x, q.z - p.global_position.z).length())
	m.cam.pitch = -0.2; await shot("fast_flight"); Input.action_release("move_f")
	print("fast flight %.0f m/s: farthest cloth point %.2f m from the body (want < 1.5)" % [spd, far_pt])
	p.ride = false; p.ride_fast = false; p.press("sheathe"); await wait(1.5)
	# outer lands
	print("outer lands: ", Terrain.settlements().size(), " settlements, folk ", m.world.folk.size(), ", foes ", d.foes.size(), ", npcs ", m.npcs.size())
	for i in Terrain.settlements().size():
		var tw: Dictionary = Terrain.settlements()[i]
		var tc2: Vector2 = tw.pos
		var back: Vector2 = tc2 - tc2.normalized() * 34.0
		tp(p, back.x, back.y, atan2(tc2.x - back.x, tc2.y - back.y)); m.cam.pitch = -0.2
		await wait(1.6)
		var asleep := 0
		for e in d.foes: if is_instance_valid(e) and e.process_mode == Node.PROCESS_MODE_DISABLED: asleep += 1
		await shot("town_%d" % i)
		print("%s (%s): ground %.1f, foes asleep %d/%d" % [tw.n, tw.kind, Terrain.h(tc2.x, tc2.y), asleep, d.foes.size()])
		print("   ", Outlands.folk_talk("folk_%d_0" % i).replace("\n\n", " | "))
	for k in ["blood", "fang"]:
		var c3: Vector2 = Terrain.SECT_HOMES[k].pos
		var b3: Vector2 = c3 - c3.normalized() * 60.0
		d.calm_foes(); tp(p, b3.x, b3.y, atan2(c3.x - b3.x, c3.y - b3.y)); m.cam.pitch = -0.15
		await wait(1.6); await shot("rival_%s" % k); d.calm_foes()
	for i in 4:
		var pp: Vector2 = Terrain.PASSES[i] * 400.0
		tp(p, pp.x, pp.y, atan2(Terrain.PASSES[i].x, Terrain.PASSES[i].y)); await wait(1.2)
		if i == 0: await shot("pass")
		print("pass %d: ground %.1f at r400, %.1f at r470, %.1f at r540" % [i, Terrain.h(pp.x, pp.y), Terrain.h(Terrain.PASSES[i].x * 470, Terrain.PASSES[i].y * 470), Terrain.h(Terrain.PASSES[i].x * 540, Terrain.PASSES[i].y * 540)])
	var gao: Node = null
	for n in m.npcs: if n.id == "merchant": gao = n
	if gao:
		tp(p, gao.global_position.x + 2.0, gao.global_position.z, -PI * 0.5); await wait(0.6)
		G.stones = 5000; m.hud.open_npc(gao); await wait(0.4); await shot("market"); m.hud.close_dialog()
	var folk0: Node = null
	for n in m.npcs: if n.id == "folk_0_1": folk0 = n
	if folk0: m.hud.open_npc(folk0); await wait(0.4); await shot("folk_talk"); m.hud.close_dialog()
	m.hud.toggle_map(); await wait(0.4); await shot("map_outer"); m.hud.close_dialog()
	m.hud.toggle_sheet(); m.hud._show_sheet("techs"); await wait(0.3); await shot("sheet_techs"); m.hud.close_dialog()
	tp(p, 60, 30, 0.0); await wait(0.5)
	G.lvl = 20; G.blvl = 20; p.dress()
	m.hud.settings.fps = false
	p.god = false
	# batch E: no spawns by cultivation grounds, the Cloud Sea Terrace counts as land, pace, Qi Sense, the Crimson Elder
	var bad := 0; var tot := 0
	for i in 200:
		var spz: Dictionary = m.world.spawn_zones.pick_random()
		var nfoes0: int = m.director.foes.size()
		m.director._spawn_in(spz)
		if m.director.foes.size() > nfoes0:
			tot += 1
			var nf: Foe = m.director.foes[-1]
			if m.director.near_cultivation(nf.global_position.x, nf.global_position.z): bad += 1
			nf.queue_free(); m.director.foes.pop_back()
	print("spawn test: %d spawned, %d near a cultivation ground" % [tot, bad])
	tp(p, 120, -150, 0.0); p.global_position.y = 99.0; p.ride = true; p.ride_y = 99.0
	await wait(0.3)
	print("terrace ground under rider: %.1f (terrain %.1f)" % [p.ground_y(), Terrain.h(120, -150)])
	p.ride = false; await wait(0.8)
	print("landed on terrace: y %.1f, on floor %s" % [p.global_position.y, p.is_on_floor()])
	G.pace = 0.5; print("pace 50%%: run factor %.3f (gained ×%.2f)" % [p._pace(false), G.move_mult()]); G.pace = 1.0
	G.techs["sense"] = true; G.sense_on = true; m.world.update_beacons()
	print("qi sense beacons: qi %s, body %s; best qi %s, best training %s" % [m.world._beacons[0].visible, m.world._beacons[1].visible, m.world.best_qi_zone().get("name", "-"), m.world.best_train_zone().get("name", "-")])
	G.sense_on = false; m.world.update_beacons(); print("sense off: beacon visible %s" % m.world._beacons[0].visible); G.sense_on = true
	await wait(0.3); await shot("qi_sense_compass")
	var cs := Terrain.SUMMIT
	var eld: Foe = m.director.spawn("boss", Vector3(cs.x, Terrain.SUMMIT_H + 0.5, cs.y + 8.0), G.BOSS_LVL + 4, "summit")
	print("Crimson Elder: hp %s, dmg %s" % [G.fmt(eld.max_hp), G.fmt(eld.dmg)])
	tp(p, cs.x, cs.y - 4.0, 0.0); p.god = true; await wait(0.6)
	eld.hurt(eld.max_hp * 0.5, p.global_position, 0.0, false, false); await wait(0.4)
	var near_b := 0
	for f in m.director.foes: if is_instance_valid(f) and f.alive() and f.type == "blood" and f.zone == "summit": near_b += 1
	print("Elder phase after half his health: %d, blood disciples called: %d" % [eld._phase, near_b])
	await shot("elder_phase")
	for f in m.director.foes: if is_instance_valid(f) and f.zone == "summit": f.queue_free()
	m.director.foes = m.director.foes.filter(func(f): return is_instance_valid(f) and f.zone != "summit")
	m.director.boss_engaged = false   # stay protected: his last blows are still in the air, and the climb below needs a living hero
	await wait(0.2)
	# batch D1: the endless ladder stays finite and named; zones have fixed foe levels
	for l in [0, 107, 108, 500, 2000, 9107]:
		print("stage %d: %s | qi need %s | stage %s s | hp %s | dmg %s | bt %s s" % [l, G.rank_name(l, l), G.fmt(G.qi_need(l)), G.fmt(G.stage_secs(l)), G.fmt(G.hp_at(l, l)), G.fmt(G.dmg_at(l, l)), G.fmt(G.bt_time() if l == 0 else 2.5 * G._ex(l, 1.035, 1.0005))])
	print("last realm: ", G.qname(G.NREALMS - 1), " / ", G.bname(G.NREALMS - 1), "  stones scale at the end ", G.fmt(G.stone_scale(G.LAST)))
	var names := {}
	for r in G.NREALMS: names[G.qname(r)] = true
	print("unique qi realm names: %d of %d" % [names.size(), G.NREALMS])
	var lv_zone := []
	for spz3 in m.world.spawn_zones: lv_zone.append("%s %s" % [spz3.id, str(spz3.get("lvr", "-"))])
	print("zone levels: ", ", ".join(lv_zone))
	# the flight ceiling reaches the Floating Isles: climb from the valley floor for a while
	tp(p, 60, 30, 0.0); p.ride = true; p.ride_y = p.global_position.y; p.god = true
	Input.action_press("jump")
	for ci in 6:
		await wait(3.0); print("  climb t=%d s: y %.0f ride %s state %s qi %.0f" % [(ci + 1) * 3, p.global_position.y, p.ride, p.state, p.qi])
	Input.action_release("jump")
	print("flight climb: reached %.0f m (isles float at %.0f-%.0f m)" % [p.global_position.y, Isles.spot(4).y, 280.0])
	p.ride = false; p.god = false; tp(p, 60, 30, 0.0); await wait(0.5)
	# batch D2: the Floating Isles and waystones
	var lv_keep := G.lvl; var b_keep := G.blvl
	G.lvl = 7 * 9 + 2; G.blvl = 7 * 9
	Isles.update(m.world, 99)
	print("isles live: ", Isles.live.keys(), "  qi zones %d, train zones %d, spawn zones %d" % [m.world.arrays.size(), m.world.train_zones.size(), m.world.spawn_zones.size()])
	var isle_r: int = 5
	var ic := Isles.spot(isle_r)
	var iz: Dictionary = Isles.live[isle_r].sz
	for i in 4: m.director._spawn_in(iz)
	p.god = true
	tp(p, ic.x - 30.0, ic.z - 30.0, atan2(30.0, 30.0)); p.global_position.y = ic.y + 18.0; p.ride = true; p.ride_y = p.global_position.y; m.cam.pitch = -0.25
	await wait(1.5); await shot("isle_view")
	p.ride = false; p.global_position = ic + Vector3(8.0, 1.0, -4.0); await wait(1.0)
	print("on isle: y %.1f (isle %.1f), qi zone '%s' mult %s" % [p.global_position.y, ic.y, m.world.qi_zone_at(p.global_position).name, G.fmt(m.world.meditation_mult(p.global_position))])
	var on_isle := 0
	for f in m.director.foes: if is_instance_valid(f) and f.zone == iz.id and f.global_position.y > ic.y - 10.0: on_isle += 1
	print("isle foes standing on the hunting isle: %d (levels %s)" % [on_isle, str(iz.lvr)])
	var wsn := 0
	for pk in m.world.pickups: if is_instance_valid(pk) and pk.kind == "waystone": wsn += 1; G.ways[pk.id] = true
	var ws0: Pickup = null
	for pk in m.world.pickups: if is_instance_valid(pk) and pk.kind == "waystone" and pk.id == "sect": ws0 = pk
	print("waystones: %d" % wsn)
	m.hud.open_waystone(ws0); await wait(0.3); await shot("waystone_menu"); m.hud.close_dialog()
	# eepy batch 11: a floating isle (step 6): solid underneath, dressed, bridged to its hunting isle
	G.lvl = 9 * 9 + 1; G.blvl = 9 * 9; Isles.update(m.world, 99); await wait(0.3)
	var fc := Isles.spot(6); var fh := Isles.hunt_spot(6)
	var ray := PhysicsRayQueryParameters3D.create(fc + Vector3(10.0, -16.0, 0.0), fc + Vector3(10.0, -3.0, 0.0))
	var hit := p.get_world_3d().direct_space_state.intersect_ray(ray)
	print("isle underside solid: %s (hit at %.1f m below the top)" % [not hit.is_empty(), fc.y - hit.position.y if hit else 0.0])
	tp(p, fc.x - 36.0, fc.z + 30.0, 0.0); p.global_position.y = fc.y + 14.0; p.ride = true; p.ride_y = p.global_position.y
	m.cam.yaw = atan2(-36.0 - 23.0, 30.0) ; m.cam.pitch = -0.3
	p.yaw = m.cam.yaw - PI
	await wait(1.5); await shot("isle_floating")
	p.ride = false; p.global_position = fc + Vector3(18.0, 1.0, 0.0); p.velocity = Vector3.ZERO; await wait(0.5)
	p.yaw = PI * 0.5; m.cam.yaw = p.yaw + PI
	Input.action_press("move_f")
	for k in 40:
		await wait(0.2)
		m.cam.yaw = atan2(fh.x - p.global_position.x, fh.z - p.global_position.z) + PI
		if p.global_position.x > fh.x - 16.0: break
	Input.action_release("move_f")
	await shot("isle_bridge")
	print("bridge walk: from x %.0f to x %.0f (hunting isle from %.0f), y %.1f (isle tops %.1f / %.1f)" % [fc.x + 18.0, p.global_position.x, fh.x - 22.0, p.global_position.y, fc.y, fh.y])
	G.lvl = lv_keep; G.blvl = b_keep; G.ways = {}
	Isles.update(m.world, 99); await wait(0.2)
	print("isles after returning to own realm: ", Isles.live.keys())
	p.god = false
	# batch D3: the path halls
	var path_keep := G.path
	for hk in Terrain.PATH_HALLS:
		var phd: Dictionary = Terrain.PATH_HALLS[hk]
		var terr: Dictionary = {}
		for ar in m.world.arrays: if ar.get("path", "") == hk: terr = ar
		G.path = hk; var own: float = m.world.meditation_mult(terr.pos)
		G.path = "righteous" if hk != "righteous" else "beast"; var other: float = m.world.meditation_mult(terr.pos)
		var mst: Node = null
		for n in m.npcs: if n.id == hk + "_master": mst = n
		print("%s: terrace ×%s for its path, ×%s for others; master %s" % [phd.n, G.fmt(own), G.fmt(other), mst.title if mst else "MISSING"])
	G.path = "demonic"
	var dm: Node = null
	for n in m.npcs: if n.id == "demonic_master": dm = n
	var dmp: Vector2 = Terrain.PATH_HALLS.demonic.pos
	tp(p, dm.global_position.x + (-dmp.normalized().x) * 6.0, dm.global_position.z + (-dmp.normalized().y) * 6.0, atan2(dmp.x, dmp.y))
	p.global_position.y += 6.0; m.cam.pitch = -0.2
	await wait(1.2); await shot("path_hall")
	m.hud.open_npc(dm); await wait(0.3); await shot("path_master"); m.hud.close_dialog()
	G.path = path_keep
	# batch F: the Frost Pass (ice foes, snow) and the summit arena
	var fz: Dictionary = {}
	for spz2 in m.world.spawn_zones: if spz2.id == "pass": fz = spz2
	var lv_was := G.lvl
	G.lvl = maxi(G.lvl, 45)
	for i in 6: m.director._spawn_in(fz)
	G.lvl = lv_was
	var kinds := {}
	for f in m.director.foes: if is_instance_valid(f) and f.zone == "pass": kinds[f.type] = int(kinds.get(f.type, 0)) + 1
	print("frost pass foes: ", kinds)
	var fp0 := {}
	for f in m.director.foes: if is_instance_valid(f) and f.zone in ["pass", "pass_low", "pass_high"]: fp0[f] = f.global_position
	tp(p, 60, 262, 0.3); await wait(4.0)
	var drift := 0.0; var low := 0
	for f in fp0:
		if not is_instance_valid(f): continue
		drift = maxf(drift, Vector2(f.global_position.x - fp0[f].x, f.global_position.z - fp0[f].z).length())
		if f.global_position.y < Terrain.FROST_H - 3.0: low += 1
	print("frost pass foes after 4 s: %d watched, max drift %.1f m, %d below the shelf (want 0)" % [fp0.size(), drift, low])
	p.god = true; p.hp = p.max_hp()
	# the stairways (walked step by step by tools/frost_walk.gd): the grade along each
	for rpi in Terrain.FROST_RAMPS.size():
		var rpa: Vector2 = Terrain.FROST_RAMPS[rpi][0]; var rpb: Vector2 = Terrain.FROST_RAMPS[rpi][1]
		var worst := 1.0
		for k in 21: var q: Vector2 = rpa.lerp(rpb, k / 20.0); worst = minf(worst, Terrain.normal(q.x, q.y).y)
		print("stairway %d: %.0f m -> %.0f m, steepest %.0f° (walkable under 52°)" % [rpi, Terrain.h(rpa.x, rpa.y), Terrain.h(rpb.x, rpb.y), rad_to_deg(acos(worst))])
	tp(p, 60, 262, 0.3); m.cam.pitch = -0.2
	await wait(1.5); await shot("frost_pass")
	for f in m.director.foes: if is_instance_valid(f) and f.zone == "pass": f.queue_free()
	m.director.foes = m.director.foes.filter(func(f): return is_instance_valid(f) and f.zone != "pass")
	tp(p, Terrain.SUMMIT.x - 4.0, Terrain.SUMMIT.y - 48.0, 0.0); p.global_position.y = Terrain.SUMMIT_H + 26.0; p.ride = true; p.ride_y = p.global_position.y; m.cam.pitch = -0.42
	await wait(1.2); await shot("summit_arena"); p.ride = false; p.god = false
	# batch C: permanent stat pills, timed soft elixirs, harvesting assistants
	var hp0: float = G.max_hp(); var q0: float = G.max_qi(); var s0: float = G.power()
	G.buffs = []
	for sk in ["vital:0:40", "qisea:5:1440", "tiger:5:3600", "focus:2:120", "fortune:3:200"]:
		G.elixirs[sk] = 1; print("stat pill ", sk, ": ", G.elixir_text(sk)); G.take_elixir(sk)
	print("timed stat pills: health ×%.2f, qi ×%.2f, strike ×%.2f" % [G.max_hp() / hp0, G.max_qi() / q0, G.power() / s0])
	G.buffs = []
	print("herb ages: %d tiers, oldest %s" % [G.AGES.size(), G.AGES[-1]])
	var pk_was: Dictionary = G.perm_n.duplicate()
	G.perm_n.hp = 11; p.dress(); await wait(0.5)
	print("pink after 11 health pills: %s" % G.pink()); await shot("pink")
	G.perm_n = pk_was; p.dress()
	G.elixirs["swift:5:240"] = 1; print("elixir ", G.elixir_text("swift:5:240")); G.take_elixir("swift:5:240")
	print("swift buff speed ×%.2f" % G.buff("speed"))
	var yun: Node = null
	for n in m.npcs: if n.id == "herbmaster": yun = n
	if yun:
		tp(p, yun.global_position.x + 2.0, yun.global_position.z, -PI * 0.5); await wait(0.5)
		m.hud.open_npc(yun); await wait(0.3); await shot("herbmaster"); m.hud.close_dialog()
	var herbs0 := 0
	for k in G.herbs: herbs0 += int(G.herbs[k])
	G.assistants = 3
	print("3 assistants: %.1f s per harvest each" % G.assistant_time())
	await wait(25.0)
	var herbs1 := 0
	for k in G.herbs: herbs1 += int(G.herbs[k])
	print("assistants gathered %d herbs in 25 s" % (herbs1 - herbs0))
	G.assistants = 0
	# day and night, and every weather
	var atm: Atmosphere = m.world.atmo
	tp(p, 60, 30, 0.6); m.cam.pitch = -0.12
	for hour in [["dawn", 0.02], ["noon", 0.25], ["dusk", 0.48], ["night", 0.75]]:
		G.time += fposmod(hour[1] - atm.clock_phase(), 1.0) * atm.DAY_LEN
		atm.set_weather("clear"); for k in atm.wx: atm.wx[k] = atm.WEATHER.clear[k]
		await wait(1.0)
		await shot("time_%s" % hour[0])
		print("time %s: clock %s, day_k %.2f, sun energy %.2f" % [hour[0], atm.clock_text(), atm.day_k, atm.sun.light_energy])
	# far lights at night: a town seen from 300 m, and the valley from the sect gate
	var town0: Dictionary = Terrain.settlements()[1]
	var from: Vector2 = town0.pos - (town0.pos as Vector2).normalized() * 300.0
	tp(p, from.x, from.y, atan2(town0.pos.x - from.x, town0.pos.y - from.y))
	p.global_position.y += 110.0; p.ride = true; p.ride_y = p.global_position.y; m.cam.pitch = -0.3
	await wait(1.2); await shot("far_lights_town")
	tp(p, 0.0, Terrain.STAIR_TOP.y + 30.0, 0.0); p.global_position.y += 90.0; p.ride_y = p.global_position.y; m.cam.pitch = -0.3
	await wait(1.2); await shot("far_lights_valley")
	p.ride = false
	G.time += fposmod(0.3 - atm.clock_phase(), 1.0) * atm.DAY_LEN
	for wk in ["foggy", "rain", "downpour", "thunder"]:
		atm.set_weather(wk); for k in atm.wx: atm.wx[k] = atm.WEATHER[wk][k]
		await wait(1.2)
		await shot("weather_%s" % wk)
		print("weather %s: fog %.4f, rain sound storm %.2f" % [wk, atm.env.fog_density, Sfx.storm])
	atm.set_weather("clear"); for k in atm.wx: atm.wx[k] = atm.WEATHER.clear[k]
	# graphics options: each upscaler / resolution, then back to the player's own settings (never saved)
	var keep: Dictionary = m.hud.settings.duplicate()
	m.pause(true); m.hud.show_settings(m.hud.show_pause); await wait(0.3); await shot("options")
	m.hud.show_graphics(m.hud.show_pause); await wait(0.3); await shot("graphics")
	m.pause(false)
	tp(p, 0, -60, PI)
	for combo in [["448", "bilinear", "off"], ["720", "fsr", "fxaa"], ["1080", "fsr2", "off"], ["native", "bilinear", "taa"], ["1080", "bilinear", "msaa"]]:
		m.hud.settings.res = combo[0]; m.hud.settings.upscale = combo[1]; m.hud.settings.aa = combo[2]
		m.hud.settings.retro = combo[0] == "448"; m.hud.settings.shadows = "ultra" if combo[0] == "native" else "high"
		m.hud.apply_settings(); await wait(1.2)
		await shot("gfx_%s_%s" % [combo[0], combo[1]])
		print("gfx %s %s %s: scale %.2f gpu ms %.2f" % [combo[0], combo[1], combo[2], (Main.I.world.atmo._sub if Main.I.world.atmo._small else get_viewport()).scaling_3d_scale, Main.I.world.atmo.gpu_ms()])
	# lighting A/B in the courtyard
	tp(p, 6, -150, PI); m.cam.pitch = -0.15
	for lt in ["ps2", "enhanced"]:
		for k in ["res", "upscale", "aa", "retro", "shadows"]: m.hud.settings[k] = {res = "448", upscale = "bilinear", aa = "off", retro = true, shadows = "high"}[k]
		m.hud.settings.lighting = lt; m.hud.apply_settings(); await wait(1.5)
		await shot("look_%s" % lt)
		print("lighting %s: gpu ms %.2f" % [lt, Main.I.world.atmo.gpu_ms()])
	for k in keep: m.hud.settings[k] = keep[k]
	m.hud.apply_settings()
	for f in foes_new: if is_instance_valid(f): f.queue_free()
	d.calm_foes()
	# tribulation
	if only.size() and not ("trib_warn" in only): only.append("x")
	tp(p, 60, 30, 0.0)
	Input.action_press("move_l")
	G.lvl = 17; G.cult = G.need(); p.dress()
	if not ("x" in only): d.break_through()
	var trib_hp0: float = p.max_hp()
	await wait(4.5)
	await shot("trib_warn")
	await wait(0.62)
	await shot("trib_bolt")
	await wait(6.0)
	if d.trib: print("regular tribulation, walking steadily for 11 s: %d strikes fallen, %d left, health %d%%" % [d.trib.n, d.trib.left, roundi(p.hp / trib_hp0 * 100.0)])
	Input.action_release("move_l")
	# Heaven's Wrath: take to the sky mid-tribulation
	if d.trib:
		p.god = true
		var left0: int = d.trib.left
		p.qi = p.max_qi(); p.ride = true; p.ride_y = p.global_position.y + 10.0
		await wait(1.5)
		if d.trib: print("wrath after flying: %s, strikes left %d -> %d, pending bolts %d" % [d.trib.wrath, left0, d.trib.left, d.strikes.size()])
		else: print("wrath after flying: %d strikes left, over within 1.5 s" % left0)   # with one left, the last two can fall this fast
		await shot("trib_wrath")
		p.ride = false; await wait(1.0)
		p.god = false
	# boss
	d.end_trib(false)
	G.lvl = G.BOSS_LVL; G.blvl = G.BOSS_LVL; G.cult = 0; p.dress(); p.hp = p.max_hp(); p.qi = p.max_qi()
	var s := Terrain.SUMMIT
	tp(p, s.x, s.y - 10.0, 0.0); p.global_position.y = Terrain.SUMMIT_H + 1.0
	print("storm ", m.world.atmo.storm, " trib ", d.trib, " pos ", p.global_position, " h ", Terrain.h(s.x, s.y - 10.0))
	p.state = "move"; p.inv = 0.0
	await wait(3.0)
	await shot("boss")
	await wait(2.0)
	await shot("boss2")
	# eepy batch 5: separate dao animations, ground vistas
	var wpn_was: String = G.weapon; var sh_was: bool = G.sheathed
	G.weapons["dao"] = true
	for wk in ["jian", "dao", "fist"]:
		G.sheathed = wk == "fist"
		if wk != "fist": G.weapon = wk
		p.dress(); await wait(0.3)
		var played := []
		p.combo = 0; p.combo_t = 0.0
		for si in p.combo_list().size() + 1:   # the whole form and round again
			p.state = "move"; p.strike(); await wait(0.12); played.append(p.rig.cur.trim_prefix(p.rig.blade_prefix)); await wait(0.3)
		print("%s combo: %s" % [wk, played])
	G.weapon = wpn_was; G.sheathed = sh_was; p.dress()
	print("vistas: ", Vistas.list().map(func(v): return "%s @ (%d, %d)" % [v.n, int(v.pos.x), int(v.pos.y)]))
	print("the steps' grounds: ", range(4, 12).map(func(r): return "%d:%s" % [r, "ground" if Isles.on_ground(r) else "isle"]))
	p.god = true; m.world.atmo.forced = ""; m.world.atmo.set_weather("clear"); m.world.atmo.wx.rain = 0.0; m.world.atmo.wx.dark = 0.0
	G.time += fposmod(0.3 - m.world.atmo.clock_phase(), 1.0) * m.world.atmo.DAY_LEN
	for vv in Vistas.list():
		var vc := Vistas.ground(vv); var vo: Vector2 = (vv.pos as Vector2).normalized()
		p.state = "move"; p.hp = p.max_hp(); p.ride = false
		tp(p, vc.x - vo.x * 58.0, vc.z - vo.y * 58.0, atan2(vo.x, vo.y)); m.cam.pitch = 0.12
		await wait(1.2); await shot("vista_" + vv.kind)
		if vv.kind in ["hanging", "colossus"]:   # and from above, close
			tp(p, vc.x - vo.x * 30.0, vc.z - vo.y * 30.0, atan2(vo.x, vo.y)); p.global_position.y = vc.y + 14.0
			p.ride = true; p.ride_y = p.global_position.y; m.cam.pitch = 0.0
			await wait(1.0); await shot("vista_%s_close" % vv.kind); p.ride = false
	p.god = false
	# eepy batch 4: demonic infamy (innocents, a curve that peaks and fades), beast renown
	var path_was: String = G.path; var rep_was: float = G.rep; var blood_was: int = G.blood
	G.path = "demonic"
	for inf in [0.0, 100.0, 1000.0, 10000.0, 100000.0, 1000000.0, 10000000.0, 1e10]:
		G.rep = -inf; print("  infamy %s: gift %.2f, health ×%.2f, blood ×%.2f" % [G.fmt(inf), G.infamy_k(), G.path_hp(), G.blood_gain_mult()])
	G.rep = 0.0
	var vic: Node3D = null
	for n in m.npcs:
		if is_instance_valid(n) and n.victim_kind() == "innocent" and n.slain_t <= 0.0: vic = n; break
	if vic:
		tp(p, vic.global_position.x, vic.global_position.z + 1.4, 0.0); p.global_position.y = vic.global_position.y + 0.1
		await wait(0.3)
		var hits: int = d.melee(p, 3.0, 1.0, 1.0, false, -1.01)
		print("demonic strike near a villager: %d hit, villager gone %s, infamy %s, blood %d" % [hits, vic.slain_t > 0.0, G.fmt(-G.rep), G.blood - blood_was])
		vic.slain_t = 0.01; await wait(0.2)
	G.path = "righteous"; G.rep = 0.0
	print("righteous path cannot harm villagers: %d hit" % d.melee(p, 30.0, 1.0, 1.0, false, -1.0))
	G.path = "beast"; G.rep = 0.0
	var mv0: float = G.move_mult()
	G.on_kill("riverblade"); G.on_kill("blood")
	print("beast renown from two demonic-sect kills: %s" % G.fmt(G.rep))
	G.rep = 10000.0
	print("beast renown 10K: speed ×%.2f (was ×%.2f), gathering +%d%%" % [G.move_mult(), mv0, roundi(G.beast_k() * 100.0)])
	G.path = path_was; G.rep = rep_was; G.blood = blood_was
	# eepy batch 3: herb-specific pills, swimming mastery, gambling
	var herbs_was: Dictionary = G.herbs.duplicate(); var stones_was: int = G.stones
	G.herbs = {"ginseng:3": 2, "stoneroot:2": 1, "moonpetal:4": 2}
	print("Barrier-Breaking needs %s: picks %s (missing a stoneroot)" % [G.recipe_herbs("breach"), G.pick_herbs("breach", true)])
	G.herbs["stoneroot:0"] = 1
	print("  with both stoneroots: %s" % [G.pick_herbs("breach", true)])
	print("  Heaven's Breath (moonpetal ×2, ginseng ×2): %s" % [G.pick_herbs("breath", true)])
	m.hud._concoct_page("alchemist", "Alchemist Lu"); await wait(0.3); await shot("cauldron"); m.hud.close_dialog()
	var swm0: float = G.mast_mult("swim")
	G.add_mast("swim", 5.0 * 50.0 * 50.0)
	print("swimming mastery %d: swim speed ×%.2f (was ×%.2f)" % [G.mast_lvl("swim"), G.mast_mult("swim"), swm0])
	G.stones = 10000000
	var dn := 0
	for gi in 400: dn += int(G.dice(["big", "small"][gi % 2], 100).net)
	print("dice: 400 bets of 100 → net %d (house edge ~3%%)" % dn)
	var cn := 0; var herbs_got := 0
	for gi in 400:
		var cr: Dictionary = G.cut_stone(100); cn += int(cr.net); herbs_got += 1 if cr.what == "herb" else 0
	print("stone gambling: 400 stones of 100 → net %d, ancient herbs %d" % [cn, herbs_got])
	m.hud._gamble_page("gambler", "Gambler Qian", "test"); await wait(0.3); await shot("gamble"); m.hud.close_dialog()
	var gfound := false
	for n in m.npcs: if is_instance_valid(n) and n.get("id") == "gambler": gfound = true
	print("Gambler Qian at the market: %s" % gfound)
	G.herbs = herbs_was; G.stones = stones_was
	# eepy batch 1: arena storm, boss respawn, Undying Body onward, weather odds, path masters, realm filter
	print("arena storm: forced %s, weather %s" % [m.world.atmo.forced, m.world.atmo.weather])
	await shot("arena_storm")
	var bs1: Foe = d.respawn_boss(); await wait(0.5)
	print("boss respawned: %s at %.0f%% health, won %s" % [is_instance_valid(bs1) and bs1.alive(), 100.0 * bs1.hp / bs1.max_hp, G.won])
	var bl_was: int = G.blvl
	G.blvl = 107; G.bpts = G.bneed(); d.body_up()
	var bp_was: float = G.bpts
	G.add_body(G.body_rate())
	print("past Undying Body IX: now %s, body xp still grows %s" % [G.body_name(), G.bpts > bp_was])
	G.blvl = bl_was; G.bpts = 0.0
	var wc := {}
	for wi in 4000:
		m.world.atmo.forced = ""; m.world.atmo._pick_weather(); wc[m.world.atmo.weather] = wc.get(m.world.atmo.weather, 0) + 1
	print("weather odds /4000: ", wc)
	for k in Terrain.PATH_HALLS:
		var mn: Node3D = null
		for n in m.npcs:
			if is_instance_valid(n) and n.get("id") == "%s_master" % k: mn = n
		if mn:
			var hc: Vector2 = Terrain.PATH_HALLS[k].pos
			print("%s master stands %.2f m above the hall centre ground" % [k, mn.global_position.y - Terrain.h(hc.x, hc.y)])
	m.hud.toggle_map(); await wait(0.3)
	MapView.best_for = 1; await wait(0.2)
	print("realm filter: %s" % [m.hud.get_tree().root.find_children("*", "MapView", true, false).map(func(x): return x._best_spots(1).map(func(y): return y[0]))])
	await shot("map_filter")
	MapView.best_for = -1; m.hud.close_dialog(); await wait(0.2)
	Input.action_press("guard"); await wait(1.0); await shot("guard"); Input.action_release("guard")
	# a blow, then the guard, then nothing: the hero must come back to standing, not freeze in the guard
	await wait(0.6); p.combo = 0; p.state = "move"; p.strike(); await wait(0.5)
	Input.action_press("guard"); await wait(0.6); Input.action_release("guard"); await wait(0.8)
	print("after blow and guard: %s x%.1f %s" % [p.rig.cur, p.rig.anim.speed_scale, "ok" if p.rig.cur in ["Idle", "Sword_Idle"] and p.rig.anim.speed_scale > 0.5 else "FAIL stuck"])
	m.hud.toggle_sheet(); m.hud._show_sheet("status"); await wait(0.3); await shot("sheet"); m.hud.close_dialog()
	m.pause(true); await wait(0.3); await shot("pause"); m.pause(false)
	G.wipe()   # removes the zz_autotest file
	# The test only ever plays its own slot, so the player's save is left as it is: they may be playing it right now
	# from the same folder, and copying the backup back would undo their progress. Only a missing save is restored.
	if user_path != "" and FileAccess.file_exists("user://save_backup.json"):
		if FileAccess.file_exists(user_path): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save_backup.json"))
		else: DirAccess.rename_absolute(ProjectSettings.globalize_path("user://save_backup.json"), ProjectSettings.globalize_path(user_path))
	G.slot = user_slot
	AudioServer.set_bus_mute(0, false)
	print("autotest done")
	get_tree().quit()
