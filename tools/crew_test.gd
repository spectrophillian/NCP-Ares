extends Node
## The harvesting assistants: their pace, their orders, what their work teaches, the menu:
## godot --path . -- run=crew_test [part=work|menu]   (throwaway slot; with a display the menu part also takes pictures: shots/crew_*.png)
var bad := 0
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await wait(0.4); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/crew_%s.png" % n)
func herbs() -> Dictionary:   # herb id -> harvests' worth carried
	var out := {}
	for k: String in G.herbs: var id := k.get_slice(":", 0); out[id] = int(out.get(id, 0)) + int(G.herbs[k])
	return out
var cuts := 0
## Runs `s` seconds by the game's clock and counts the patches cut meanwhile.
func run(s: float) -> int:
	var pk: Array = Main.I.world.pickups.filter(func(p): return is_instance_valid(p) and p.kind == "herb")
	for p in pk: p.ready_t = 0.0
	var was := {}; for p in pk: was[p] = 0.0
	var n := 0; var end := G.time + s
	while G.time < end:
		await get_tree().physics_frame
		for p in pk: if p.ready_t != was[p]: was[p] = p.ready_t; n += 1
	return n
func menu() -> Control: return Main.I.hud.ui.get_children().filter(func(c): return "orders" in c and not c.is_queued_for_deletion())[0]
func pages(text: String) -> Array: return Main.I.hud.ui.find_children("*", "Button", true, false).filter(func(b): return text in b.text and not b.is_queued_for_deletion())

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; var h = m.hud; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Crew"; m.start(true); await wait(0.6); m.player.god = true; G.met_elder = true
	var args := OS.get_cmdline_user_args()
	if not "part=menu" in args: await _work(m, h)
	if not "part=work" in args: await _menu(m, h)
	G.wipe(); print("crew_test: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad)); get_tree().quit(1 if bad else 0)

func _work(m, h) -> void:
	for i in 3: m.director._asst[i] = i / 3.0
	# ---- pace: 30 s each for a novice, 5 s at mastery 100, no faster beyond
	for x: Array in [[0, 30.0], [50, 17.5], [100, 5.0], [300, 5.0]]: G.mast.gather = G.mast_xp(x[0]); check("pace at mastery %d" % x[0], absf(G.assistant_time() - x[1]) < 0.01, G.assistant_time())
	G.mast.gather = 0.0; check("nobody hired, nothing gathered", await run(40.0) == 0 and G.herbs.is_empty())
	G.assistants = 3; var n := await run(60.0); check("novice: 60 s (want 6)", n in [5, 6, 7], n)
	G.mast.gather = G.mast_xp(100); n = await run(60.0); check("mastery 100: 60 s (want 36)", n in [35, 36, 37], n)
	G.assistants = 1; n = await run(60.0); check("one of them: 60 s (want 12)", n in [11, 12, 13], n)
	# ---- orders
	G.assistants = 3; G.herbs = {}; G.crew = ["ginseng", "ginseng", "rest"]; await run(40.0); check("two on one herb", herbs().keys() == ["ginseng"], herbs())
	G.herbs = {}; G.crew = ["moonpetal", "lingzhi", "sunpeach"]; await run(40.0); var got := herbs().keys(); got.sort(); check("one herb each", got == ["lingzhi", "moonpetal", "sunpeach"], herbs())
	G.herbs = {}; G.crew = ["rest", "rest", "rest"]; check("all at rest", await run(30.0) == 0 and G.herbs.is_empty())
	var all: int = h.Crew.patches().frostlily[0]; G.crew = ["frostlily", "frostlily", "frostlily"]; n = await run(59.0); check("no more than the patches give", n <= all and n >= mini(all, 30), "%d cut, %d patches" % [n, all])
	var few: Dictionary = h.Crew.patches(); check("every herb grows somewhere", few.values().all(func(v): return v[0] > 0), few)
	# ---- what it teaches: a quarter of the same harvest by hand; only your own count for tasks
	G.crew = ["rest", "rest", "rest"]; var pk = m.world.pickups.filter(func(p): return is_instance_valid(p) and p.kind == "herb" and p.age_floor == 3)[0]
	for by: bool in [true, false]:
		G.herbs = {}; G.pq_on = true; G.meridians = 1; G.pq_n = 0; var x0: float = G.mast.gather; pk.ready_t = 0.0; pk.harvest(by); var age := int(G.herbs.keys()[0].get_slice(":", 1))
		check("mastery from a harvest by %s" % ["hand", "an assistant"][int(by)], absf(G.mast.gather - x0 - 10.0 * (age + 1) * (0.25 if by else 1.0)) < 0.01, "+%.1f, age %d" % [G.mast.gather - x0, age]); check("counts for the task", G.pq_n == (0 if by else 1))
	G.pq_on = false
	# ---- the patch you are at yourself is left to you
	for p in m.world.pickups: if is_instance_valid(p) and p.kind == "herb" and p.herb == pk.herb: p.ready_t = G.time + 900.0
	pk.ready_t = 0.0; G.crew = [pk.herb, pk.herb, pk.herb]; m.player.gather_node = pk; m.player.state = "gather"; for i in 3: m.director._asst[i] = 1.0
	m.director._step_assistants(0.01); check("your patch stays yours", pk.available()); m.player.state = "move"; for i in 3: m.director._asst[i] = 1.0
	m.director._step_assistants(0.01); check("and is theirs when you leave", not pk.available())
	# ---- saving, and saves from before
	G.crew = ["ginseng", "", "rest"]; G.save(); var d := G.to_dict(); check("saved and loaded", G.load_game() and G.crew == ["ginseng", "", "rest"] and G.assistants == 3, G.crew)
	for old: Array in [[null, ["", "", ""]], [["weed", "sunpeach"], ["", "sunpeach", ""]]]:
		var o := d.duplicate(true); o.erase("crew"); if old[0] != null: o.crew = old[0]
		var f := FileAccess.open(G.PATH, FileAccess.WRITE); f.store_string(JSON.stringify(o)); f.close(); check("a save with orders %s" % [old[0]], G.load_game() and G.crew == old[1], G.crew)

func _menu(m, h) -> void:
	G.assistants = 3; G.mast.gather = 300.0; G.crew = ["", "", ""]; G.herbs = {"ginseng:2": 133, "stoneroot:1": 12890, "ghostgrass:3": 179}; for i in G.HERBS.size(): G.add_herb(G.HERBS.keys()[i], 1, 80 + i * 7)
	h.toggle_sheet(); await shot("record"); var tab := pages("Assistants"); check("a tab in the record", tab.size() == 1); tab[0].pressed.emit(); await wait(0.2)
	check("opens", h.screen == "crew" and m.mode == "dialog" and menu().rows.size() == 3, h.screen); await shot("any")
	menu().orders["ghostgrass"].pressed.emit(); menu().rows[1].pressed.emit(); menu().orders["dragonmoss"].pressed.emit(); menu().rows[2].pressed.emit(); menu().orders["rest"].pressed.emit(); await wait(0.2)
	check("orders given", G.crew == ["ghostgrass", "dragonmoss", "rest"], G.crew); await shot("orders")
	var cut := []; var spare := 999.0
	for b: Button in menu().rows + menu().orders.values():
		var box := b.get_theme_stylebox("normal"); var room := b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) - (40.0 + b.get_theme_constant("h_separation") if b.icon else 0.0)
		for l in b.text.split("\n"):
			var left := room - b.get_theme_font("font").get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x; spare = minf(spare, left)
			if left < 0.0: cut.append(l)
	check("no line is cut off", cut.is_empty(), "%s, %d px to spare" % [cut, spare])
	pages("Back to the record")[0].pressed.emit(); await wait(0.2); check("back to the record", h.screen == "sheet"); h.close_dialog(); await wait(0.2); check("closed", m.mode == "play" and h.screen == "game")
	G.assistants = 0; h.open_crew(); await shot("nobody"); check("with nobody hired", h.screen == "crew"); h.close_dialog()
	for i in [1, 3]: G.assistants = i; h._herbmaster_page("herbmaster", "Herb-mistress Yun"); await wait(0.2); await shot("yun_%d" % i); check("Yun leads there", pages("Tell your assistants").size() == 1)
	pages("Tell your assistants")[0].pressed.emit(); await wait(0.2); check("from Yun", h.screen == "crew"); h.close_dialog()
	h._show_sheet("mast"); await shot("mast"); h.close_dialog()
