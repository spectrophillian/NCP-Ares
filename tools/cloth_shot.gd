extends SceneTree
## Cloth check: characters run in a circle for a while; frames saved to shots/cloth_<n>.png
##   godot --path . -s tools/cloth_shot.gd -- hero_m hero_f
func _init():
	await process_frame
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6d7b80")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a0a8b0"); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.7, 0.5, 0); sun.light_energy = 2.2; sun.shadow_enabled = true; root.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; root.add_child(fl)
	var looks := {
		hero_m = {mh = "hero_m", robe = Color("5f8f80"), trim = Color("1d4446"), sword = true},
		hero_f = {mh = "hero_f", female = true, robe = Color("dfe3dc"), trim = Color("1c6f7d"), sword = true},
		elder = {mh = "elder", robe = Color("e9e4d6"), trim = Color("1c4f5d"), hair = Color("dcd8cf"), beard = true, crown = true},
		keeper = {mh = "keeper", female = true, robe = Color("8a7458"), trim = Color("3b2c1f"), hair = Color("2a221c")},
		bandit = {mh = "bandit", robe = Color("6e5238"), trim = Color("2e241c"), pants = Color("4a4038"), hat = "band", saber = true},
		boss = {mh = "boss", robe = Color("8e1a12"), trim = Color("1d1414"), pants = Color("1d1414"), hair = Color("e8e4da"), beard = true, saber = true, crown = true},
	}
	var ids: Array = Array(OS.get_cmdline_user_args())
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 40
	var rigs := []
	for i in ids.size():
		var r := Rig.new(); root.add_child(r); r.setup(looks[ids[i]]); rigs.append(r)
	var shots := 0
	var t := 0.0
	var anims := ["Jog_Fwd", "Jog_Fwd", "Sprint", "Sword_Regular_A", "Idle"]
	for a in anims.size():
		for r in rigs: r.play(anims[a], 0.2)
		for f in 70:
			var dt := 1.0 / 60.0; t += dt
			for i in rigs.size():
				var r: Node3D = rigs[i]
				var ang := t * (0.9 if a < 3 else 0.0) + i * 0.7
				var rad := 2.0 + i * 1.2
				r.position = Vector3(cos(ang) * rad, 0, sin(ang) * rad)
				r.rotation.y = atan2(-sin(ang), cos(ang)) if a < 3 else r.rotation.y
			var fr: Node3D = rigs[0]; cam.position = fr.position + Vector3(0, 1.4, 4.5).rotated(Vector3.UP, -fr.rotation.y + PI * 0.75); cam.look_at(fr.position + Vector3(0, 0.9, 0))
			await physics_frame
			if f == 69 or (a < 3 and f == 35):
				root.get_texture().get_image().save_png("res://shots/cloth_%d.png" % shots); shots += 1
	quit()
