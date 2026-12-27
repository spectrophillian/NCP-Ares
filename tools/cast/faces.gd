extends SceneTree
## faces.gd -- out.png mode(paint|clay) model.glb ... : the head of each model from five sides, one row each, cell 420
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var S := Vector2i(420, 420); root.size = S; root.msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6f7f86"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.75 if a[1] == "paint" else 0.25; var w := WorldEnvironment.new(); w.environment = e; root.add_child(w)
	var sun := DirectionalLight3D.new(); sun.light_energy = 0.55 if a[1] == "paint" else 0.9; root.add_child(sun); var cam := Camera3D.new(); root.add_child(cam); cam.fov = 14
	var yaws := [0.0, 0.6, -0.6, 1.57, -1.57]; var sheet := Image.create(S.x * yaws.size(), S.y * (a.size() - 2), false, Image.FORMAT_RGB8)
	for r in range(2, a.size()):
		var st := GLTFState.new(); var d := GLTFDocument.new(); d.append_from_file(a[r], st); var s := d.generate_scene(st); root.add_child(s); var q: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
		if a[1] == "clay": var m := StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.72, 0.7); m.roughness = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED; q.material_override = m
		var bb := q.get_aabb(); var H := bb.size.y; var top := bb.position.y + H; var at := Vector3(bb.get_center().x, top - H * 0.095, bb.get_center().z); var vs: PackedVector3Array = q.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var lo := Vector3.INF; var hi := -Vector3.INF
		for p in vs:
			if p.y > top - H * 0.12 and p.y < top - H * 0.06 and absf(p.x - bb.get_center().x) < H * 0.055: lo = lo.min(p); hi = hi.max(p)
		at.x = (lo.x + hi.x) / 2; at.z = (lo.z + hi.z) / 2; var far := H * 0.19 / (2.0 * tan(deg_to_rad(7.0)))
		for i in yaws.size():
			var y: float = yaws[i]; cam.position = at + Vector3(sin(y), 0.05, cos(y)) * far; cam.look_at(at); sun.rotation = Vector3(-0.6, y + 0.7, 0)
			for f in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(Vector2i.ZERO, S), Vector2i(i * S.x, (r - 2) * S.y))
		s.queue_free(); await process_frame
	sheet.save_png(a[0]); quit()
