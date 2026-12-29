extends Node
## The garrison of the Long Wall: friendly to everyone, up in arms against a demonic cultivator.
##   xvfb-run -n 181 -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . --resolution 1280x720 -- run=garrison_test [out=<dir>]     (throwaway slot)
var bad := 0
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	var m := Main.I; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Garrison"; m.start(true); await wait(0.6); G.lvl = 24; G.blvl = 24
	var p := m.player; var d := m.director
	var men: Array = m.npcs.filter(func(n): return n.id.begins_with("wallguard_"))
	check("the garrison stands", men.size() == LongWall.posts().size(), men.size())
	var cap: Npc = men.filter(func(n): return n.title.begins_with("Captain"))[0]; var sentry: Npc = men.filter(func(n): return n.title.begins_with("Wall Sentry"))[0]
	var B := cap.global_basis; var at := cap.global_position + B.z * 9.0
	var go := func(q: Vector3) -> void: p.state = "move"; p.global_position = q; p.velocity = Vector3.ZERO; p.hp = p.max_hp()
	# a friend among them
	for path: String in ["", "righteous", "beast"]:
		G.path = path; go.call(at); await wait(1.2)
		check("at peace with path '%s'" % path, men.all(func(n): return not n.up) and p.hp >= p.max_hp() - 0.5 and cap.is_in_group("npc"), "hp %.0f/%.0f" % [p.hp, p.max_hp()])
	# and an enemy
	G.path = "demonic"; p.god = false; var hp0 := p.hp; await wait(0.4)
	var up: Array = men.filter(func(n): return n.up)
	check("up in arms", up.size() >= 12 and up.has(cap), "%d of %d" % [up.size(), men.size()])
	check("their own name and body", cap.armed.stats.n == cap.title and cap.armed.rig != null and cap.armed.rig == cap.rig and cap.rig.is_inside_tree(), cap.armed.stats.n)
	check("nobody to talk to", not cap.is_in_group("npc"))
	await wait(3.5)
	var awake: int = up.filter(func(n): return is_instance_valid(n.armed) and n.armed.awake).size()
	check("they attack", awake >= 2 and p.hp < hp0, "%d awake, hp %.0f of %.0f" % [awake, p.hp, hp0])
	if out != "": get_viewport().get_texture().get_image().save_png(out + "/garrison_fight.png")
	# one falls, and is replaced later
	p.god = true; var rep0 := G.rep; var f: Foe = cap.armed
	d.hurt_foe(f, 100000.0, 1.0, p.global_position, true); await wait(0.3)
	check("killing the captain is infamy", G.rep < rep0 and f.dead, G.rep - rep0)
	await wait(3.2); check("his post is empty", not cap.up and cap.slain_t > 30.0 and not cap.is_in_group("npc"), cap.slain_t)
	cap.slain_t = 0.05; await wait(0.4)
	check("relieved, and in arms again", cap.up and cap.rig != null and cap.rig.is_inside_tree())
	# one who falls while you fly off is replaced behind your back
	var archer: Npc = men.filter(func(n): return n.title.begins_with("Wall Archer"))[0]
	for n: Npc in men: if n.title.begins_with("Wall Archer") and n.global_position.distance_to(at) < archer.global_position.distance_to(at): archer = n
	p.god = true; go.call(archer.global_position + Grounds._frame(Landmarks.frames.wall.p) * Vector3(4.5, -6.0, 0)); await wait(0.6)
	check("the nearest archer is up in arms", archer.up, "%.0f m from the yard" % archer.global_position.distance_to(at))
	d.hurt_foe(archer.armed, 100000.0, 1.0, p.global_position, true); await wait(0.2); go.call(at + B.z * 420.0 + Vector3.UP * 60.0); p.ride = true; p.ride_y = p.global_position.y; await wait(1.2)
	G.time += Npc.RELIEF; p.ride = false; go.call(at); await wait(4.5)
	check("relieved while you were away", archer.slain_t <= 0.0 and archer.rig != null and archer.rig.is_inside_tree() and not (is_instance_valid(archer.armed) and archer.armed.dead), archer.slain_t)
	# the sentries on the wall shoot, and stay up there
	var sp := sentry.global_position; var F := Grounds._frame(Landmarks.frames.wall.p); p.god = true; var clear := false
	for off: Vector3 in [Vector3(17, 0, 4), Vector3(14, 0, -6), Vector3(12, 0, 10), Vector3(-16, 0, 0), Vector3(-20, 0, 8), Vector3(9, 0, 0)]:
		var q := sp + F * off; q.y = Terrain.h(q.x, q.z) + 0.2; go.call(q); await wait(0.5)
		clear = is_instance_valid(sentry.armed) and sentry.armed._clear_shot(p)
		if is_instance_valid(sentry.armed):
			var e := sentry.armed; var way := p.chest() - e.chest(1.35)
			var hit := e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(e.chest(1.35) + way.normalized() * 2.0, p.chest(), 1))
			print("  from %s: %.0f m, %s" % [off, way.length(), "clear" if clear else "%s %.1f m out" % [hit.collider.name if hit else "?", hit.position.distance_to(e.chest(1.35)) if hit else 0.0]])
		if clear: break
	var flown := 0; var best := false
	for i in 80:
		await wait(0.05)
		var mine_now: bool = d.shots.any(func(q): return is_instance_valid(sentry.armed) and q.foe == sentry.armed and q.has("plain"))
		if mine_now and not best:
			flown += 1
			if out != "" and flown == 1: get_viewport().get_texture().get_image().save_png(out + "/garrison_wall.png")
		best = mine_now
	check("sentries shoot from the wall", clear and flown > 0, "%d quarrels" % flown)
	check("and stay up there", sentry.armed != null and absf(sentry.armed.global_position.y - sp.y) < 0.6 and sentry.armed.global_position.distance_to(sp) < 2.5, sentry.armed.global_position - sp if sentry.armed else "none")
	# far away they stand down; so they do when the path changes
	go.call(at); await wait(0.5); G.path = "righteous"; await wait(0.6)
	check("peace again", men.all(func(n): return not n.up and n.rig != null and n.rig.get_parent() == n) and cap.is_in_group("npc"), d.foes.filter(func(e): return is_instance_valid(e) and e.zone == "garrison").size())
	G.path = "demonic"; await wait(0.4); p.state = "move"; d.calm_foes(); go.call(at + B.z * 400.0 + Vector3.UP * 60.0); p.ride = true; p.ride_y = p.global_position.y; await wait(1.5)
	check("they go back to their posts when you are gone", men.all(func(n): return not n.up), men.filter(func(n): return n.up).size())
	print("garrison_test: %d failed" % bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json"))
	get_tree().quit()
