extends SceneTree
## Close stills: -- <id> <out.png> Clip@t@view@height@size ...
func _init() -> void:
	await process_frame
	var A := OS.get_cmdline_user_args(); root.size = Vector2i(560, 720)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("8d9aa0"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("d0d4da"); e.ambient_light_energy = 1.0; env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.7, 0.6, 0); sun.light_energy = 1.8; sun.shadow_enabled = true; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var r := Rig.new(); root.add_child(r); r.setup({mh = A[0], sword = true, female = A[0].ends_with("_f")})
	r.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var n := A.size() - 2; var sheet := Image.create(560 * n, 720, false, Image.FORMAT_RGBA8)
	for i in n:
		var q: PackedStringArray = A[i + 2].split("@")
		r.play(q[0], 0.0, 1.0, true); var a := deg_to_rad(float(q[2])); cam.size = float(q[4]); cam.position = Vector3(sin(a) * 5, float(q[3]), cos(a) * -5); cam.look_at(Vector3(0, float(q[3]), 0))
		for f in 25: r.anim.seek(maxf(0.0, float(q[1]) - (24 - f) * 0.016), true); await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8); sheet.blit_rect(img, Rect2i(0, 0, 560, 720), Vector2i(560 * i, 0))
	sheet.save_png(A[1]); quit()
