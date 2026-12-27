extends SceneTree
## eyes.gd -- out.png model.glb x y span shade(0 paint,1 clay) yaw... : close-up of a spot, x and y in body heights
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var S := Vector2i(640, 440); root.size = S; root.msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6e7f85"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.35 if a[5] == "1" else 0.8
	var w := WorldEnvironment.new(); w.environment = e; root.add_child(w); var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.5, 0.5, 0); sun.light_energy = 1.0 if a[5] == "1" else 0.4; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 12; cam.near = 0.01
	var st := GLTFState.new(); var d := GLTFDocument.new(); d.append_from_file(a[1], st); var s := d.generate_scene(st); root.add_child(s); var q: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var bb := q.global_transform * q.get_aabb()
	if a[5] == "1":
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.72, 0.68); m.roughness = 0.9; q.material_override = m
	var H := bb.size.y; var sheet := Image.create(S.x * (a.size() - 6), S.y, false, Image.FORMAT_RGB8)
	var at := Vector3(bb.get_center().x + H * float(a[2]), bb.position.y + H * float(a[3]), bb.get_center().z + 0.03 * H)
	for i in range(6, a.size()):
		var y := float(a[i]); var far := H * float(a[4]) / (2.0 * tan(deg_to_rad(6.0))); cam.position = at + Vector3(sin(y), 0, cos(y)) * far; cam.look_at(at)
		for f in 4: await process_frame
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(Vector2i.ZERO, S), Vector2i((i - 6) * S.x, 0))
	sheet.save_png(a[0]); quit()
