extends Node
## CPU profile: godot --path . -- profile
## Measures process/physics time at a few spots, then with each system switched off in turn.
## Plays a throwaway character; the player's save is backed up and restored like autotest.

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func sample(label: String, secs := 2.5) -> Array:
	await wait(0.6)
	var pr := 0.0; var ph := 0.0; var n := 0; var draws := 0.0; var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await get_tree().process_frame
		pr += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME); n += 1
	var r := [pr / n * 1000.0, ph / n * 1000.0]
	print("%-28s process %6.2f ms  physics %6.2f ms  fps %4d  draws %5d  objects %d" % [label, r[0], r[1], Engine.get_frames_per_second(), int(draws / n), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	return r

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var user_path: String = G.PATH if G.slot != "" else ""
	if user_path != "" and FileAccess.file_exists(user_path): DirAccess.copy_absolute(ProjectSettings.globalize_path(user_path), ProjectSettings.globalize_path("user://save_backup.json"))
	var user_slot := G.slot
	var m := Main.I
	await wait(1.0)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Profile"
	m.start(true)
	await wait(2.0)
	var p := m.player
	G.lvl = 30; G.blvl = 30; p.dress(); p.god = true
	var spots := [["sect courtyard", Vector2(0, -150)], ["valley road", Vector2(-60, 70)], ["forest", Vector2(210, -40)], ["camp", Vector2(-190, 100)]]
	for s in spots:
		p.global_position = Vector3(s[1].x, Terrain.h(s[1].x, s[1].y) + 0.3, s[1].y); p.velocity = Vector3.ZERO
		m.cam.target = p.global_position
		await wait(1.5)
		await sample(s[0])
	# in the sect, switch systems off one by one
	p.global_position = Vector3(0, Terrain.h(0, -150) + 0.3, -150)
	await wait(1.5)
	await sample("sect baseline")
	var toggles := {
		"cloth sims": m.find_children("*", "ClothSim", true, false),
		"npcs": m.npcs,
		"foes": m.director.foes,
		"pickups": m.world.pickups,
		"hud": [m.hud],
		"grass fields": m.world.find_children("*", "", true, false).filter(func(n): return n.get_script() and str(n.get_script().resource_path).ends_with("flora.gd") and n is Node3D and n.has_method("_process") and n != m.world.flora),
		"animation players": m.find_children("*", "AnimationPlayer", true, false),
	}
	for k in toggles:
		var nodes: Array = toggles[k].filter(func(n): return is_instance_valid(n))
		var old := {}
		for n in nodes:
			if n is SkeletonModifier3D: old[n] = n.active; n.active = false
			else: old[n] = n.process_mode; n.process_mode = Node.PROCESS_MODE_DISABLED
		await sample("  without %s (%d)" % [k, nodes.size()])
		for n in nodes:
			if not is_instance_valid(n): continue
			if n is SkeletonModifier3D: n.active = old[n]
			else: n.process_mode = old[n]
	# broader: hide whole groups (rendering cost lands in process time when it is CPU-bound)
	var groups := {
		"flora (trees, grass)": [m.world.flora],
		"grass only": [m.world.flora.grass],
		"trees only": m.world.flora.get_children().filter(func(n): return n.find_child("*", false, false) is StaticBody3D or (n.get_child_count() > 0 and n.get_child(n.get_child_count() - 1) is StaticBody3D)),
		"terrain": [m.world.terrain],
		"sect + buildings": m.world.get_children().filter(func(n): return n is Node3D and not (n in [m.world.flora, m.world.terrain, m.world.atmo])),
		"all characters": [p] + m.npcs + m.director.foes,
		"hud canvas": [m.hud],
		"atmosphere/sky": [m.world.atmo],
	}
	for k in groups:
		var nodes: Array = groups[k].filter(func(n): return is_instance_valid(n))
		var old := {}
		for n in nodes:
			old[n] = [n.visible, n.process_mode]; n.visible = false; n.process_mode = Node.PROCESS_MODE_DISABLED
		await sample("  hidden %s (%d)" % [k, nodes.size()])
		for n in nodes:
			if is_instance_valid(n): n.visible = old[n][0]; n.process_mode = old[n][1]
	# script-only cost: everything with a script, process off (rendering stays)
	var scripted := m.find_children("*", "", true, false).filter(func(n): return n.get_script() != null and (n.is_processing() or n.is_physics_processing()))
	print("scripted nodes processing: ", scripted.size())
	var by := {}
	for n in scripted:
		var k2: String = str(n.get_script().resource_path).get_file()
		if k2 == "": k2 = n.get_class() + "(inner)"
		by[k2] = by.get(k2, 0) + 1
	print(by)
	G.wipe()
	if user_path != "" and FileAccess.file_exists("user://save_backup.json"):
		DirAccess.rename_absolute(ProjectSettings.globalize_path("user://save_backup.json"), ProjectSettings.globalize_path(user_path))
	G.slot = user_slot
	print("profile done")
	get_tree().quit()
