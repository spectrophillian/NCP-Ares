extends SceneTree
## Renders MakeHuman characters: full body in a few poses plus head close-ups.
##   godot --path . -s tools/mh_shot.gd -- hero_m hero_f hero_m_righteous hero_f_righteous front
func _init():
	await process_frame
	root.size = Vector2i(1360, 780)
	root.msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6d7b80")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a0a8b0"); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	sun.light_energy = 1.05 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 2.2
	sun.shadow_enabled = true
	root.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; root.add_child(fl)
	var looks := {
		disciple_m = {mh = "disciple_m", robe = Color("8d7a5c"), trim = Color("4a3526"), sword = true},
		disciple_f = {mh = "disciple_f", female = true, robe = Color("5f8f80"), trim = Color("1d4446"), sword = true},
		elder = {mh = "elder", robe = Color("e9e4d6"), trim = Color("1c4f5d"), hair = Color("dcd8cf"), beard = true, crown = true},
		archivist = {mh = "archivist", robe = Color("3e5a6e"), trim = Color("1a2630"), hair = Color("5a5550"), beard = true},
		alchemist = {mh = "alchemist", female = true, robe = Color("7a4a2a"), trim = Color("2e1e14"), hair = Color("3a3028")},
		keeper = {mh = "keeper", female = true, robe = Color("8a7458"), trim = Color("3b2c1f"), hair = Color("2a221c"), robe_len = 0.9},
		bandit = {mh = "bandit", robe = Color("6e5238"), trim = Color("2e241c"), pants = Color("4a4038"), hat = "band", saber = true, robe_len = 0.42, sleeves = false},
		demon = {mh = "demon", robe = Color("3f1428"), trim = Color("b9301f"), pants = Color("22141a"), hat = "demon", mask = true, flare = 0.4, robe_len = 0.95},
		boss = {mh = "boss", robe = Color("8e1a12"), trim = Color("1d1414"), pants = Color("1d1414"), hair = Color("e8e4da"), beard = true, saber = true, blade_scale = 1.45, crown = true},
		old_m = {robe = Color("5f8f80"), trim = Color("1d4446"), sword = true},
	}
	looks.disciple_m2 = looks.disciple_m.duplicate()
	looks.disciple_m2.mh = "disciple_m2"
	for female in [false, true]:
		for path in ["", "righteous", "demonic", "beast"]:
			var look := Outfits.hero_look(female, path, "", {trim = Color("1c6f7d")})
			look.sword = true
			looks[look.mh] = look
	var ids: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return a in looks)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 38
	var rigs := []
	var n := ids.size()
	for i in n:
		var r = load("res://scripts/actors/rig.gd").new()
		root.add_child(r)
		r.setup(looks[ids[i]])
		r.position = Vector3((i - (n - 1) * 0.5) * 0.86, 0, 0)
		r.rotation.y = PI if "front" in OS.get_cmdline_user_args() else PI * 0.88
		rigs.append(r)
	for p in [["Sword_Idle", 0.3], ["Jog_Fwd", 0.3], ["Sword_Regular_A", 0.23], ["Idle", 0.3]]:
		for r in rigs: r.play(p[0], 0.0); r.anim.seek(p[1], true); r.anim.speed_scale = 0.0   # frozen but still applied, so the cloth sim runs
		cam.position = Vector3(0, 1.1, maxf(3.25, 0.8 * n)); cam.look_at(Vector3(0, 0.95, 0))
		for f in 40: await process_frame   # let the cloth settle
		root.get_texture().get_image().save_png("res://shots/mh_%s.png" % p[0])
	for r in rigs: r.play("Idle", 0.0); r.anim.seek(0.3, true); r.anim.pause(); print("HEADOFF ", r.head_off)
	for i in n:
		var hp: Vector3 = rigs[i].skel.global_transform * rigs[i].skel.get_bone_global_pose(rigs[i].skel.find_bone("Head")).origin
		cam.position = hp + Vector3(-0.12, 0.09, 0.62); cam.look_at(hp + Vector3(0, 0.045, 0))
		for f in 4: await process_frame
		root.get_texture().get_image().save_png("res://shots/mh_head_%s.png" % ids[i])
	quit()
