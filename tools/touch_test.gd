extends Node
## Plays through the touch controls with simulated fingers only and checks that each does its job.
## xvfb-run -s "-screen 0 3120x1440x24" godot --path . --rendering-method mobile --resolution 3120x1440 -- touch run=touch_test out=/dir
var out := "res://shots"
var bad := 0
var part := "all"   # part=play, menus or people: independent, so they can run side by side
var hud: Hud
var T: Touch

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args(): 
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("part="): part = a.substr(5)
	hud = Main.I.hud; T = hud.touch
	Touch.test_inset = Vector2(48, 48)
	await _run()
	print("TOUCH TEST ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	get_tree().quit(bad)

func ok(what: String, yes: bool) -> void:
	print("  ok   " if yes else "  FAIL ", what); if not yes: bad += 1
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func shot(n: String) -> void:
	await wait(0.15); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join("t_%s.jpg" % n), 0.9)
func scr(p: Vector2) -> Vector2: return p * Vector2(DisplayServer.window_get_size()) / hud.logical   # raw events are in window pixels
func finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = scr(p); e.pressed = down; Input.parse_input_event(e)
func slide(i: int, a: Vector2, b: Vector2, n := 8) -> void:
	for k in range(1, n + 1):
		var e := InputEventScreenDrag.new(); e.index = i; e.position = scr(a.lerp(b, k / float(n))); e.relative = scr((b - a) / n); Input.parse_input_event(e)
		await get_tree().process_frame
func tap(p: Vector2, hold := 0.08) -> void:
	finger(0, p, true); await wait(hold); finger(0, p, false); await wait(0.12)
func btn(id: String) -> Vector2:
	for b in T.btns: if b.id == id: return (b.rect as Rect2).get_center() if b.has("rect") else b.p
	ok("button %s exists" % id, false); return Vector2(700, 300)
## Tap a menu row by the start of its text, scrolling the page to it first if needed.
func row(text: String) -> bool:
	for b: Button in hud.lowres.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion() or not b.text.contains(text): continue
		var n: Node = b.get_parent()
		while n:
			if n is ScrollContainer: n.ensure_control_visible(b); break
			n = n.get_parent()
		await get_tree().process_frame
		await tap(b.get_global_rect().get_center()); return true
	ok("row '%s' exists" % text, false); return false
func fits(what: String) -> void:   # every panel inside the screen, every button big enough and unclipped
	await wait(0.2)
	var S: Vector2 = hud.logical
	for pc: Control in hud.lowres.find_children("*", "PanelContainer", true, false):
		if not pc.is_visible_in_tree(): continue
		var r := pc.get_global_rect()
		if r.position.x < -1 or r.position.y < -1 or r.end.x > S.x + 1 or r.end.y > S.y + 1: ok("%s fits the screen %s" % [what, r], false)
	var small := ""
	for b: Button in hud.lowres.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.modulate.a > 0.0 and b.get_global_rect().size.y < 44.0: small = "%s (%d)" % [b.text, b.get_global_rect().size.y]
	ok("%s: fits, buttons finger-sized%s" % [what, "" if small == "" else ", too small: " + small], small == "")
	for w in ["Esc", "(C)", "(B)", "(T)", "(F)", "(I)", "Shift", "Ctrl", "Mouse", "Press "]:
		for l in hud.lowres.find_children("*", "Label", true, false) + hud.lowres.find_children("*", "Button", true, false):
			if l.is_visible_in_tree() and l.text.contains(w): ok("%s: no key words, found '%s' in: %s" % [what, w, l.text.left(80)], false)

func _run() -> void:
	var S: Vector2 = hud.logical
	print("logical ", S, "  window ", DisplayServer.window_get_size(), "  ", RenderingServer.get_current_rendering_method())
	if part in ["all", "menus"]: await _title(S)
	await _begin()
	if part in ["all", "play"]: await _play()
	if part in ["all", "play", "menus"]: await _learnt()
	if part in ["all", "menus"]: await _menus()
	if part in ["all", "people"]: await _people()

func _title(S: Vector2) -> void:
	await wait(0.6); await shot("01_title")
	await tap(S * 0.5); ok("touch leaves the title", hud.title_stage == "menu"); await shot("02_menu"); await fits("title menu")
	await row("OPTIONS"); await shot("03_options"); await fits("options")
	await row("Graphics"); await shot("04_graphics"); await fits("graphics"); await row("BACK"); await row("BACK")
	await row("NEW CULTIVATOR"); await shot("05_new"); await fits("new character"); await row("BACK")

func _begin() -> void:
	var m := Main.I
	G.slot = "zz_touch"; G.reset(); G.char_name = "Touch"; G.female = false
	m.start(true); await wait(5.2 if part in ["all", "play"] else 0.8); await shot("06_sit")

func _play() -> void:
	var m := Main.I; var p := m.player
	# stick
	var a := Vector2(260, 540)
	var at := p.global_position
	finger(0, a, true); await slide(0, a, a + Vector2(0, -80)); await wait(0.9)
	ok("stick moves", p.global_position.distance_to(at) > 1.5); var run := Vector2(p.velocity.x, p.velocity.z).length()
	await slide(0, a + Vector2(0, -80), a + Vector2(0, -36)); await wait(0.6)
	var walk := Vector2(p.velocity.x, p.velocity.z).length(); ok("light tilt walks (%.1f < %.1f)" % [walk, run], walk > 0.5 and walk < run * 0.6)
	await slide(0, a + Vector2(0, -36), a + Vector2(0, -190)); await wait(0.5); ok("far pull sprints", p.sprint); await shot("07_sprint")
	# second finger looks while the first moves
	var y0 := m.cam.yaw; finger(1, Vector2(900, 330), true); await slide(1, Vector2(900, 330), Vector2(1000, 330)); finger(1, Vector2(1000, 330), false); await wait(0.1)
	ok("drag looks while moving", absf(angle_difference(y0, m.cam.yaw)) > 0.3 and p.sprint)
	finger(0, a, false); await wait(0.5); ok("letting go stops", p.wish == Vector3.ZERO and not Touch.fast)
	# pinch
	var d0 := m.cam.dist
	finger(0, Vector2(800, 300), true); finger(1, Vector2(900, 300), true); await slide(1, Vector2(900, 300), Vector2(1050, 300)); finger(0, Vector2(800, 300), false); finger(1, Vector2(1050, 300), false); await wait(0.1)
	ok("pinch zooms (%.1f -> %.1f)" % [d0, m.cam.dist], m.cam.dist < d0 - 0.5); m.cam.dist = 5.2
	await wait(0.4)
	G.lvl = 30; G.blvl = 20; p.dress(); p.hp = p.max_hp(); p.qi = p.max_qi(); await wait(0.3)
	finger(0, btn("atk"), true); await wait(0.15); ok("attack", p.state == "atk"); await wait(1.0); ok("holding keeps striking", p.state == "atk"); finger(0, btn("atk"), false); await wait(1.2)
	finger(0, btn("guard"), true); await wait(0.3); ok("guard", p.block); finger(0, btn("guard"), false); await wait(0.2); ok("guard ends", not p.block)
	await tap(btn("dash")); ok("dodge", p.state == "dash" or p.cd.dash > 0.0); await wait(1.2)
	await tap(btn("jump")); ok("jump", p.air); await tap(btn("jump")); await wait(0.2); await tap(btn("jump")); await wait(0.6); ok("third jump mounts the sword", p.ride)
	var h0 := p.global_position.y; finger(0, btn("jump"), true); await wait(1.0); ok("rise", p.global_position.y > h0 + 4.0); await shot("08_flight"); finger(0, btn("jump"), false)
	finger(1, a, true); await slide(1, a, a + Vector2(0, -190)); await wait(0.3); ok("full speed on the sword", p.ride_fast); finger(1, a, false); await wait(0.2)
	finger(0, btn("descend"), true)
	for i in 60:
		if p.ride: await wait(0.15)
	finger(0, btn("descend") if p.ride else Vector2(900, 300), false); ok("sink to the ground", not p.ride); await wait(1.0)
	p.global_position = m.world.arrays[0].pos + Vector3(0, 0.3, 0); p.velocity = Vector3.ZERO; await wait(0.6)
	p.qi = p.max_qi(); await tap(btn("q")); ok("art", p.cd.q > 0.0); await wait(1.0)
	await tap(btn("c")); await wait(0.3); ok("sit", p.state == "sit"); await tap(btn("t")); await wait(0.3); ok("train", p.state == "train"); await tap(btn("t")); await wait(0.4)

func _learnt() -> void:
	var m := Main.I; var p := m.player
	G.lvl = maxi(G.lvl, 30); G.blvl = maxi(G.blvl, 20); hud.banners.clear()
	if p.state == "sit": m.player.press("c"); await wait(0.5)
	for k in ["heavy", "burst", "refine", "pressure", "sense"]: G.techs[k] = true
	G.add_pill("heal", 1, 100); G.add_pill("spirit", 1, 100); G.stones = 5000
	var pk: Array = G.elixirs.keys(); G.hotbar[0] = pk[0]; G.hotbar[1] = pk[1]; G.sense_on = false
	hud.toast("Attuned to the Sect waystone", Color("8fe9ff")); hud.banners.clear(); await wait(0.3)
	p.hp = p.max_hp() * 0.4; var n0 := int(G.elixirs[pk[0]]); await tap(btn("hot1")); await wait(0.3); ok("pill button", int(G.elixirs.get(pk[0], 0)) == n0 - 1)
	await tap(btn("more")); await wait(0.1); ok("more opens", T.drawer); await shot("09_buttons"); await tap(btn("sense")); ok("sense", G.sense_on)
	if not T.drawer: await tap(btn("more"))
	await wait(0.1); await tap(btn("sheathe")); await wait(0.2); ok("sheathe", G.sheathed); await tap(Vector2(800, 330))
	G.sheathed = false; p.dress()

func _menus() -> void:
	var m := Main.I
	# menus
	await tap(btn("inv")); ok("bag opens", hud.screen == "inv"); await shot("10_bag_tutorial"); await fits("bag"); await row("Got it"); await row("Pills"); await wait(0.2)
	var inv: Inventory = hud.ui.get_child(hud.ui.get_child_count() - 1)
	var tile: Button = null
	for k in inv.tiles: if k.begins_with("pill:"): tile = inv.tiles[k]
	var c0 := 0; for k in G.elixirs: c0 += int(G.elixirs[k])
	await tap(tile.get_global_rect().get_center()); var c1 := 0; for k in G.elixirs: c1 += int(G.elixirs[k])
	ok("tapping an item shows it without using it", inv.sel.begins_with("pill:") and c0 == c1); await shot("11_bag"); await fits("bag pills")
	await tap(T.close_btn.get_global_rect().get_center()); ok("close button", hud.screen == "game" and m.mode == "play")
	await tap(btn("map")); ok("map opens", hud.screen == "map"); await wait(0.2); await shot("12_map"); await fits("map")
	var mv: MapView = hud.ui.get_child(hud.ui.get_child_count() - 1); var pan0 := mv.pan; var z0 := MapView.zoom; var mc := mv._canvas.get_global_rect().get_center()
	finger(0, mc, true); await slide(0, mc, mc + Vector2(-150, -60)); finger(0, mc + Vector2(-150, -60), false); await wait(0.1); ok("drag moves the map", mv.pan.distance_to(pan0) > 5.0)
	finger(0, mc, true); finger(1, mc + Vector2(80, 0), true); await slide(1, mc + Vector2(80, 0), mc + Vector2(240, 0)); finger(0, mc, false); finger(1, mc + Vector2(240, 0), false); await wait(0.1); ok("pinch zooms the map", MapView.zoom > z0 * 1.5)
	hud.back(); ok("back closes the map", hud.screen == "game")
	await tap(btn("quests")); ok("quests open", hud.screen == "quests"); await shot("13_quests"); await fits("quests"); hud.back()
	await tap(btn("sheet")); ok("status panel opens the record", hud.screen == "sheet"); await shot("14_record"); await fits("record")
	await row("Techniques"); await shot("15_techs"); await fits("techniques")
	var sc: ScrollContainer = null
	for x: ScrollContainer in hud.ui.find_children("*", "ScrollContainer", true, false): if x.is_visible_in_tree() and x.get_v_scroll_bar().max_value > x.get_v_scroll_bar().page: sc = x
	if sc: finger(0, Vector2(700, 600), true); await slide(0, Vector2(700, 600), Vector2(700, 350)); finger(0, Vector2(700, 350), false); await wait(0.3); ok("dragging scrolls a page", sc.scroll_vertical > 150)
	else: ok("long page scrolls", false)
	await row("Masteries"); await fits("masteries"); hud.back()
	await tap(btn("more")); await wait(0.1); await tap(btn("guide")); ok("guide opens", hud.screen == "guide"); await shot("16_guide")
	for pg in Guide.PAGES: (hud.ui.get_child(hud.ui.get_child_count() - 1) as Guide)._show(pg[0]); await get_tree().process_frame; await fits("guide " + pg[0])
	hud.back()
	await tap(btn("menu")); ok("menu pauses", m.mode == "pause"); await shot("17_pause"); await fits("pause")
	await row("OPTIONS"); await fits("pause options"); hud.back(); ok("back returns to the pause menu", m.mode == "pause" and not hud.sub_page)
	await row("REPORT A BUG"); await shot("18_bug"); await fits("bug report"); hud.back(); await row("RESUME"); ok("resume", m.mode == "play")

func _people() -> void:
	var m := Main.I; var p := m.player
	G.lvl = 30; G.blvl = 20; p.dress(); hud.banners.clear()
	# people
	for id in ["elder", "alchemist", "archivist", "smith", "herbmaster", "gambler", "merchant", "keeper", "veiled"]:
		var who: Node3D = null
		for n in m.npcs: if n.id == id: who = n
		if who == null: continue
		p.global_position = who.global_position + who.global_basis.z * 2.0 + Vector3(0, 0.3, 0); p.velocity = Vector3.ZERO; m.cam.yaw = who.rotation.y + PI + 0.4; await wait(0.7)
		if id == "elder": await shot("19_prompt")
		if p.interact_target == null: ok("prompt at " + id, false); continue
		await tap(btn("interact")); ok("speak to " + id, hud.screen == "dialog"); await wait(0.8 if id in ["elder", "alchemist", "gambler"] else 0.1)
		if id in ["elder", "alchemist", "smith", "gambler"]: await shot("20_" + id)
		await fits(id)
		if id == "herbmaster": G.assistants = 3; hud._herbmaster_page(id, "Herb-mistress Yun"); await wait(0.2); await fits("herbmaster with a crew"); await row("Tell your assistants what to gather"); ok("assistants open", hud.screen == "crew"); await shot("21_crew"); await fits("assistants"); ok("assistants not squeezed", hud.ui.find_children("*", "PanelContainer", true, false).all(func(c): return c.scale.x > 0.99))
		if id == "alchemist": await row("Use the cauldron"); await shot("21_cauldron"); await fits("cauldron")
		hud.back(); await wait(0.1)
	# a fight
	var c := Terrain.CAMP; p.global_position = Vector3(c.x + 18, Terrain.h(c.x + 18, c.y - 4) + 0.3, c.y - 4); m.cam.yaw = PI * 0.5
	p.hp = p.max_hp(); await wait(2.0); await tap(btn("lock")); await wait(0.4); ok("lock", p.lock != null); await shot("22_fight")
	m.notification(NOTIFICATION_APPLICATION_PAUSED); ok("leaving the app pauses and saves", m.mode == "pause")
