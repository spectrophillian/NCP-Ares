extends SceneTree
## Close-ups of the sword hand: xvfb-run godot --path . -s tools/hand_shot.gd -- <model id> <out.png> <jian|dao> <Clip[@time][:sheathed]> ... [size=0.55]
## Each row: from the right side, from behind, from the front, the palm's side from below, and the whole figure from behind and the side.
func _init() -> void:
	await process_frame
	var A := OS.get_cmdline_user_args(); var C := 300
	root.size = Vector2i(C * 2, C * 2)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("7d8b90"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c0c8d0"); e.ambient_light_energy = 0.9; env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.5, 0); sun.light_energy = 1.8; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var r = load("res://scripts/actors/rig.gd").new(); root.add_child(r); r.setup({mh = A[0], sword = A[2] == "jian", saber = A[2] == "dao", back_weapon = true, female = A[0].ends_with("_f"), path = A[0].trim_prefix("mc_").trim_suffix("_f") if not "fighter" in A[0] else ""})
	r.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var size := 0.55
	for a in A: if a.begins_with("size="): size = float(a.substr(5))
	var rows: Array[String] = []
	for a in A.slice(3): if not a.begins_with("size="): rows.append(a)
	var sheet := Image.create(C * 6, C * rows.size(), false, Image.FORMAT_RGBA8)
	for i in rows.size():
		var clip := rows[i].get_slice(":", 0); var nm := clip.get_slice("@", 0); var t := float(clip.get_slice("@", 1)) if "@" in clip else 0.1
		r.set_sheathed(rows[i].ends_with(":sheathed")); r.play(nm, 0.0, 1.0, true); r.anim.seek(t, true); r.anim.advance(0.0)
		for q in 30: await process_frame
		var h: Vector3 = r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("RightHand")).origin
		var views := [[Vector3(1, 0, 0), size, h], [Vector3(0, 0.1, 1), size, h], [Vector3(0, 0.1, -1), size, h], [Vector3(-1, -0.25, -0.25), size, h], [Vector3(0.25, 0.2, 1), 2.6, Vector3(0, 0.95, 0)], [Vector3(1, 0.05, 0), 2.6, Vector3(0, 0.95, 0)]]
		for v in views.size():
			cam.size = views[v][1]; cam.position = views[v][2] + (views[v][0] as Vector3).normalized() * 3.0; cam.near = 2.88 if views[v][1] < 1.0 else 0.05; cam.look_at(views[v][2])
			for q in 3: await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8); img.resize(C, C); sheet.blit_rect(img, Rect2i(0, 0, C, C), Vector2i(v * C, i * C))
	sheet.save_png(A[1]); quit()
