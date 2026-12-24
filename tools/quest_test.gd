extends Node
## The quest log (L) in every state, the assistants' pace and their see-through popups: godot --path . -- run=quest_test   (throwaway slot)
var bad := 0
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func tap(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
		Input.parse_input_event(e); await wait(0.08)
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/quest_%s.png" % n)
func group(g: String) -> Array: return Main.I.hud.QuestLog.collect().filter(func(q): return q.group == g).map(func(q): return q.id)
func herbs() -> int:
	var n := 0
	for k in G.herbs: n += int(G.herbs[k])
	return n
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Quests"; m.start(true); await wait(1.0)
	m.player.god = true
	check("new disciple", group("active") == ["main"] and group("done").is_empty(), group("active"))
	await tap(KEY_L); await wait(0.3); check("L opens it", m.hud.screen == "quests" and m.mode == "dialog", m.hud.screen); await shot("new")
	await tap(KEY_L); await wait(0.3); check("L closes it", m.hud.screen == "game" and m.mode == "play", m.hud.screen)
	G.met_elder = true; G.lvl = 20; G.blvl = 20; G.mission = "bandits"; G.mission_n = 4; G.missions_done = {foxes = 2}; G.assistants = 1; G.hq_on = true; G.herbs = {"%s:3" % G.HERBS.keys()[0]: 4}
	G.path = "demonic"; G.dark = "foxes"; G.dark_n = 8
	check("busy", group("active") == ["main", "path", "m_bandits", "h_1", "k_foxes"], group("active"))
	check("finished", group("done") == ["d_foxes", "h_0"], group("done"))
	var qs: Array = m.hud.QuestLog.collect()
	check("herbs carried count", qs.any(func(q): return q.id == "h_1" and q.n == 4 and not q.ready))
	check("contract ready", qs.any(func(q): return q.id == "k_foxes" and q.ready))
	await tap(KEY_L); await wait(0.3)
	var log: Control = m.hud.ui.get_children().filter(func(c): return "buttons" in c and not c.is_queued_for_deletion())[0]
	log.buttons["m_bandits"].grab_focus(); await wait(0.3); await shot("busy")
	var ab: Array = log.page.find_children("*", "Button", true, false); check("abandon button", ab.size() == 1)
	ab[0].pressed.emit(); await wait(0.2); check("abandoned", G.mission == "" and "m_bandits" in group("open"))
	await tap(KEY_ESCAPE); await wait(0.3); check("Esc closes it", m.hud.screen == "game" and m.mode == "play", m.hud.screen)
	await tap(KEY_TAB); await wait(0.3); await shot("sheet"); m.hud.toggle_quests(); await wait(0.2); check("from the record", m.hud.screen == "quests"); m.hud.close_dialog(); await wait(0.2)
	G.mission = "bandits"; G.mission_n = 6; check("mission ready", m.hud.QuestLog.collect().any(func(q): return q.id == "m_bandits" and q.ready))
	G.lvl = G.LAST; G.won = true; check("end of the ladder", not "main" in group("active") and "won" in group("done"))
	# a save from before the endless ladder grew steeper keeps its share of the stage
	var keep := G.to_dict(); var old := keep.duplicate(true); old.ver = 3; old.lvl = 500; old.blvl = 700
	old.cult = 0.5 * (G._req(500, G.QI_REQ0, G.QI_MINOR, G.QI_PEAK, G.QI_REALM, 1.06) - G._req(499, G.QI_REQ0, G.QI_MINOR, G.QI_PEAK, G.QI_REALM, 1.06))
	old.bpts = 0.25 * (G._req(700, G.BODY_REQ0, G.BODY_MINOR, G.BODY_PEAK, G.BODY_REALM, 1.03) - G._req(699, G.BODY_REQ0, G.BODY_MINOR, G.BODY_PEAK, G.BODY_REALM, 1.03))
	for d: Dictionary in [old, keep]:
		var f := FileAccess.open(G.PATH, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); G.load_game()
		if d == old: check("old save keeps its share", absf(G.cult / G.need() - 0.5) < 0.001 and absf(G.bpts / G.bneed() - 0.25) < 0.001, "%.3f %.3f" % [G.cult / G.need(), G.bpts / G.bneed()])
	G.lvl = 20; G.won = false
	# the crew: 3 harvests every 10 s (a harvest may bring two herbs, so count patches)
	G.hq_on = false; G.assistants = 3
	var pk: Array = m.world.pickups.filter(func(p): return is_instance_valid(p) and p.kind == "herb"); var t0 := G.time
	print("herb patches ", pk.size()); await wait(20.5)
	var got := pk.filter(func(p): return p.ready_t >= t0 + 60.0).size()
	check("harvests in 20 s (want 6)", got in [6, 7], got)
	var tt: Array = m.hud.toasts; check("see-through popups", tt.any(func(x): return x.a < 1.0 and x.text.begins_with("Assistant")))
	m.hud.toast("An ordinary message, for comparison"); await wait(0.5); await shot("toast")
	for i in 3: m.hud.toast("Important %d" % i)
	m.hud.toast("gathered", Color.WHITE, true); m.hud.toast("Important 3")
	check("faint ones make room first", m.hud.toasts.all(func(x): return x.a == 1.0), m.hud.toasts.map(func(x): return x.text))
	G.wipe()
	print("quest FAIL %d" % bad if bad else "quest PASS"); get_tree().quit(bad)
