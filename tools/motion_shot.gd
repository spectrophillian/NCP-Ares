extends SceneTree
## Film strips of animations on a character: godot --path . -s tools/motion_shot.gd -- <model id> <out.png> <view deg> Clip[:t0-t1] ...
func _init() -> void:
	await process_frame
	var A := OS.get_cmdline_user_args(); var N := 12; var C := Vector2i(200, 270)
	root.size = Vector2i(400, 540)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("7d8b90"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c0c8d0"); e.ambient_light_energy = 0.9; env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.5, 0); sun.light_energy = 1.8; sun.shadow_enabled = true; root.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; root.add_child(fl)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.75
	var r := Rig.new(); root.add_child(r); r.setup({mh = A[0], sword = true, female = A[0].ends_with("_f")})
	var strips := A.slice(3); var sheet := Image.create(C.x * N, C.y * strips.size(), false, Image.FORMAT_RGBA8)
	r.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for si in strips.size():
		var nm: String = strips[si].get_slice(":", 0); var an: Animation = Rig.library.get_animation(nm)
		if an == null: print("missing ", nm); continue
		var t0 := 0.0; var t1 := an.length
		if ":" in strips[si]: t0 = float(strips[si].get_slice(":", 1).get_slice("-", 0)); t1 = float(strips[si].get_slice(":", 1).get_slice("-", 1))
		r.play(nm, 0.0, 1.0, true); r.anim.seek(t0, true)
		for i in 4: await process_frame
		for i in N:
			r.anim.seek(lerpf(t0, t1, float(i) / (N - 1)), true)
			var a := deg_to_rad(float(A[2])); cam.position = Vector3(sin(a) * 5, 1.25, cos(a) * -5) ; cam.look_at(Vector3(0, 0.98, 0))
			for q in 3: await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8); img.resize(C.x, C.y); sheet.blit_rect(img, Rect2i(Vector2i.ZERO, C), Vector2i(i * C.x, si * C.y))
	sheet.save_png(A[1]); quit()
