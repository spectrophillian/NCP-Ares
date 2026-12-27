extends SceneTree
## zoom.gd -- out.png model.glb height span yaw... : one spot of a model from several sides
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var S := Vector2i(700, 700); root.size = S; root.msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("40c060"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; var w := WorldEnvironment.new(); w.environment = e; root.add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.5, 0.5, 0); sun.light_energy = 0.5; root.add_child(sun); var cam := Camera3D.new(); root.add_child(cam); cam.fov = 20
	var st := GLTFState.new(); var d := GLTFDocument.new(); d.append_from_file(a[1], st); var s := d.generate_scene(st); root.add_child(s); var q: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var bb := q.get_aabb(); (q.mesh.surface_get_material(0) as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_BACK
	var sheet := Image.create(S.x * (a.size() - 4), S.y, false, Image.FORMAT_RGB8); var H := bb.size.y; var at := Vector3(bb.get_center().x, bb.position.y + H * float(a[2]), bb.get_center().z)
	for i in range(4, a.size()):
		var y := float(a[i]); var far := H * float(a[3]) / (2.0 * tan(deg_to_rad(10.0))); cam.position = at + Vector3(sin(y), 0, cos(y)) * far; cam.look_at(at)
		for f in 4: await process_frame
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(Vector2i.ZERO, S), Vector2i((i - 4) * S.x, 0))
	sheet.save_png(a[0]); quit()
