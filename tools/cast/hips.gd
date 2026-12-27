extends SceneTree
## hips.gd -- out.png model.glb... : both sides of every model between knee and chest, four to a row
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var S := Vector2i(420, 520); root.size = S; root.msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("40c060"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.85; var w := WorldEnvironment.new(); w.environment = e; root.add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.5, 0.5, 0); sun.light_energy = 0.4; root.add_child(sun); var cam := Camera3D.new(); root.add_child(cam); cam.fov = 20
	var ys := [-1.15, -1.75, 1.15, 1.75]; var n := a.size() - 1; var per := 8; var sheet := Image.create(S.x * per, S.y * int(ceil(n * 4.0 / per)), false, Image.FORMAT_RGB8); var c := 0
	for m in range(1, a.size()):
		var st := GLTFState.new(); var d := GLTFDocument.new(); d.append_from_file(a[m], st); var s := d.generate_scene(st); root.add_child(s); var q: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var bb := q.get_aabb(); var H := bb.size.y; var at := Vector3(bb.get_center().x, bb.position.y + H * 0.47, bb.get_center().z)
		for y: float in ys:
			cam.position = at + Vector3(sin(y), 0, cos(y)) * H * 0.5 / (2.0 * tan(deg_to_rad(10.0))); cam.look_at(at)
			for f in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(Vector2i.ZERO, S), Vector2i(c % per * S.x, c / per * S.y)); c += 1
		s.queue_free()
	sheet.save_png(a[0]); quit()
