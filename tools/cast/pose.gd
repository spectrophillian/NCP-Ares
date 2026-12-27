extends SceneTree
## pose.gd -- <out.png> <id> ... : each character in the game's own movements, cloth swinging
const CLIPS := [["Idle", 0.6, 0.35], ["Walk", 0.35, 0.9], ["Jog_Fwd", 0.4, 0.9], ["Sprint", 0.3, 0.9], ["Sword_Attack", 0.35, 0.6], ["Idle_FoldArms", 0.6, 0.5], ["Sword_Regular_Combo", 0.9, 2.6], ["Hit_Knockback", 0.35, 0.8], ["Death01", 0.95, 0.9]]
func _init() -> void:
	await process_frame
	root.size = Vector2i(340, 440); root.msaa_3d = Viewport.MSAA_4X
	var a := OS.get_cmdline_user_args(); var R = load("res://scripts/actors/rig.gd"); var C = load("res://scripts/actors/cast.gd")
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6d7b80"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c8d0d8"); e.ambient_light_energy = 0.9; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.6, 0.35, 0); sun.light_energy = 1.7; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 30; cam.make_current()
	var sheet := Image.create(340 * CLIPS.size(), 440 * (a.size() - 1), false, Image.FORMAT_RGBA8)
	for i in range(1, a.size()):
		var r = R.new(); root.add_child(r); var id := a[i].get_slice(":", 0); var more := {scale = 1.0}
		if ":" in a[i]: more.dye = C.DYES[int(a[i].get_slice(":", 1))]; more.dyed = 0.7
		r.setup(C.look(id, int(id.ends_with("2")), more) if not id.ends_with("2") else C.look(id.trim_suffix("2"), 1, more))
		for k in CLIPS.size():
			var c: Array = CLIPS[k]; var n: String = r.own(c[0])
			if not r.anim.has_animation(n): continue
			r.play(n, 0.0, 1.0, true); r.rotation.y = PI + [0.5, -1.2, 0.9, -0.9, 0.4, 0.0, 0.6, 1.3, 1.2][k]
			var h: Vector3 = r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Hips")).origin
			cam.position = Vector3(h.x, 1.05, h.z + 4.4); cam.look_at(Vector3(h.x, 0.92, h.z))
			var steps := int(c[1] * r.length() * 60.0) if c[0] != "Death01" else int(r.length() * 57.0)
			for f in mini(steps, 70): await physics_frame
			r.anim.seek(minf(c[1] * r.length(), r.length() - 0.02), true); 
			for f in 6: await process_frame
			h = r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Hips")).origin; cam.position = Vector3(h.x, 1.05, h.z + 4.4); cam.look_at(Vector3(h.x, 0.92, h.z)); await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8); sheet.blit_rect(img, Rect2i(0, 0, 340, 440), Vector2i(k * 340, (i - 1) * 440))
		r.queue_free(); await process_frame
	sheet.save_png(a[0]); quit()
