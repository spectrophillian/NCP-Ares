extends Node
## Renown from kills, slow regeneration, training that heals, and cultivating in peace. godot --path . -- run=regen_test part=kills|quiet|0|50|100   (throwaway slot; no part = all)
var bad := 0
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Regen"; m.start(true); await wait(1.0)
	var p := m.player; var d := m.director
	var part := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.substr(5)
	if part in ["", "kills"]: await kills(p, d)
	if part in ["", "quiet"]: await quiet(p, d)
	if not part in ["kills", "quiet"]: await regen(p, [int(part)] if part != "" else [0, 50, 100])
	print("regen_test: %d failed" % bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json"))
	get_tree().quit()

## Meditating and training wake no foe, and one you left far behind gives up while you sit.
func quiet(p: Player, d: Node) -> void:
	Main.I.world.spawn_zones.clear()
	for f in d.foes.duplicate(): f.queue_free()
	d.foes.clear(); d.boss = null
	var at := p.global_position; var e: Foe = d.spawn("bandit", at + Vector3(30, 0.5, 0), 0, ""); e.hp = 1e9; e.max_hp = 1e9
	for st: String in ["sit", "train"]:
		e.global_position = at + Vector3(30, 0.5, 0); e.home = e.global_position; e.goal = e.home; e.awake = false; e.s = "idle"
		p.state = st; p.t = 0.0; var woke := false
		for i in 50: await wait(0.5); woke = woke or e.awake
		check("%s for 25 s wakes nobody" % st, p.state == st and is_instance_valid(e) and not woke, "%s, foe %s" % [p.state, e.s])
	p.state = "sit"; p.t = 0.0; e.global_position = at + Vector3(60, 0.5, 0); e.awake = true; e.s = "chase"; await wait(1.0)
	check("a foe 60 m behind gives up while you sit", not e.awake, e.s)
	e.queue_free(); d.foes.erase(e)

func kills(p: Player, d: Node) -> void:
	for kind: String in Foe.TYPES:
		for path in ["", "beast", "demonic"]:
			G.path = path; G.rep = 0.0; var x := G.kill_renown(kind)
			if Foe.TYPES[kind].get("calm", false): check("%s gives no renown (%s)" % [kind, path], x < 0.0, x)
			elif path != "demonic": check("%s gives renown (%s)" % [kind, path], x >= 5.0, x)
			else: check("%s on the demonic path" % kind, x >= 0.0 and x <= 6.0, x)
	G.path = ""
	check("mission renown", is_equal_approx(G.mission_rep({merit = 3}), 75.0), G.mission_rep({merit = 3}))
	for r: Array in [[0, 1.0], [1, 1.01], [10, 1.1], [1000, 11.0]]:
		G.lvl = r[0] * 9; check("realm %d: renown x%.3f" % r, is_equal_approx(G.kill_renown("bandit"), 5.0 * r[1]) and is_equal_approx(G.mission_rep({merit = 3}), 75.0 * r[1]), "bandit %.3f, mission %.2f, guard %.0f" % [G.kill_renown("bandit"), G.mission_rep({merit = 3}), G.kill_renown("guard")])
	for r: Array in [[0, 1.0], [1, 1.5], [10, 6.0]]:
		G.lvl = r[0] * 9; G.rep = 0.0; G.on_innocent("innocent")
		check("realm %d: infamy x%.1f" % r, is_equal_approx(G.kill_renown("guard"), -20.0 * r[1]) and is_equal_approx(G.kill_renown("enforcer"), -25.0 * r[1]) and is_equal_approx(G.rep, -12.0 * r[1]) and is_equal_approx(G.dark_rep(G.DARK.guards), 300.0 * r[1]), "guard %.0f, innocent %.0f, contract %.0f" % [G.kill_renown("guard"), G.rep, G.dark_rep(G.DARK.guards)])
	G.lvl = 0
	G.rep = 0.0
	var e: Foe = d.spawn("bandit", p.global_position + Vector3(2, 0, 0), 0, "")
	d.hurt_foe(e, 1000.0, 1.0, p.global_position, true); await wait(0.2)
	check("a slain bandit pays once", is_equal_approx(G.rep, 5.0), G.rep)

func regen(p: Player, stages: Array) -> void:
	p.god = true   # nothing may hit us while measuring
	for l: int in stages:
		G.lvl = l; G.blvl = l; G.cult = 0.0; G.bpts = 0.0; p.dress(); await wait(0.2)
		p._stand(); p.state = "gather"   # any state but dead or breach
		p.hp = p.max_hp() * 0.2; p.qi = p.max_qi() * 0.2
		p._regen(p.max_hp(), p.max_qi(), 10.0)
		check("lv %d regen in 10 s" % l, absf(p.hp / p.max_hp() - 0.25) < 0.001 and absf(p.qi / p.max_qi() - 0.25) < 0.001, "hp %.3f qi %.3f" % [p.hp / p.max_hp(), p.qi / p.max_qi()])
		p.ride = true; var q := p.qi; p._regen(p.max_hp(), p.max_qi(), 10.0); check("no qi back in flight", p.qi == q); p.ride = false
		p.state = "breach"; var h := p.hp; p._regen(p.max_hp(), p.max_qi(), 10.0); check("breakthrough drain untouched", p.hp == h)
		p.state = "dead"; p.hp = 0.0; p._regen(p.max_hp(), p.max_qi(), 10.0); check("the dead stay dead", p.hp == 0.0)
		p.state = "train"; p.t = 0.0; p.hp = p.max_hp(); var h0 := p.max_hp(); await wait(3.0)
		check("lv %d training keeps health full" % l, p.state == "train" and p.max_hp() > h0 and p.hp >= p.max_hp() * 0.9999, "%s -> %s / %s" % [G.fmt(h0), G.fmt(p.hp), G.fmt(p.max_hp())])
		p.hp = p.max_hp() * 0.3; await wait(3.0); check("and heals wounds", p.hp / p.max_hp() > 0.35, "%.2f" % (p.hp / p.max_hp()))
		p.state = "move"; p.hp = p.max_hp() * 0.5; await wait(3.0); check("live passive regen", p.hp / p.max_hp() > 0.51 and p.hp / p.max_hp() < 0.52, "%.3f" % (p.hp / p.max_hp()))
