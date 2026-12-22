extends SceneTree
func _init():
	await process_frame
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6d7b80")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a0a8b0"); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.6, 0); sun.light_energy = 2.0; sun.shadow_enabled = true; root.add_child(sun)
	var floor := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); floor.mesh = pm; root.add_child(floor)
	var args := OS.get_cmdline_user_args()
	var poses := [["Sword_Idle", 0.3], ["Sword_Regular_A", 0.23], ["Sword_Regular_C", 0.65], ["Jog_Fwd", 0.3], ["Sitting_Idle", 0.5], ["Sword_Block", 0.4]]
	var looks := [
		{robe = Color("5f8f80"), trim = Color("1d4446"), sword = true},
		{female = true, robe = Color("dfe3dc"), trim = Color("1c6f7d"), sword = true},
		{robe = Color("7a5a3a"), trim = Color("3a2a20"), pants = Color("4a4038"), hat = "band", saber = true, robe_len = 0.45, sleeves = false},
		{robe = Color("4a1b2e"), trim = Color("c93a22"), hat = "demon", mask = true},
		{robe = Color("a32016"), trim = Color("1d1414"), hair = Color("e8e4da"), beard = true, saber = true, blade_scale = 1.4, scale = 1.35},
	]
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 40
	var i := 0
	if "head" in args:
		for k in [0, 1, 3]:
			var r := Rig.new(); root.add_child(r); r.setup(looks[k]); r.position = Vector3(([0, 1, 3].find(k) - 1) * 0.6, 0, 0); r.rotation.y = PI * 0.92
			r.play("Idle", 0.0); r.anim.seek(0.3, true); r.anim.pause()
			if "dbg" in args:
				for d in [[Vector3.ZERO, Color.RED], [Vector3(0, 0, 0.15), Color.BLUE], [Vector3(0, 0.25, 0), Color.GREEN], [Vector3(0.12, 0, 0), Color.YELLOW]]:
					var sm := SphereMesh.new(); sm.radius = 0.02; sm.height = 0.04
					var mat := StandardMaterial3D.new(); mat.albedo_color = d[1]; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.no_depth_test = true
					r._pm("Head", sm, mat, Basis.IDENTITY, d[0])
		cam.position = Vector3(0, 1.62, 2.2); cam.look_at(Vector3(0, 1.5, 0))
		for f in 6: await process_frame
		root.get_texture().get_image().save_png("res://shots/char_heads.png")
		quit(); return
	for p in poses:
		var rigs := []
		for k in looks.size():
			var r := Rig.new(); root.add_child(r); r.setup(looks[k]); r.position = Vector3((k - 2) * 1.3, 0, 0); r.rotation.y = PI * 0.8
			r.play(p[0], 0.0); r.anim.seek(p[1], true); r.anim.pause()
			rigs.append(r)
		cam.position = Vector3(0, 1.4, 6.5); cam.look_at(Vector3(0, 0.95, 0))
		for f in 6: await process_frame
		root.get_texture().get_image().save_png("res://shots/char_%s.png" % p[0])
		for r in rigs: r.queue_free()
		await process_frame
	quit()
