extends SceneTree
## look.gd -- <out.png> <glb> ... : each model from the front, three-quarter, side, back, and the head close by
const V := [[0.0, 0], [0.7, 0], [1.57, 0], [PI, 0], [0.25, 1]]
func _init() -> void:
	await process_frame
	root.size = Vector2i(560, 840); root.msaa_3d = Viewport.MSAA_4X
	var a := OS.get_cmdline_user_args(); var n := a.size() - 1
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6d7b80"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b8c0c8"); e.ambient_light_energy = 0.75; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.7, 0.5, 0); sun.light_energy = 2.0; sun.shadow_enabled = true; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 26
	var sheet := Image.create(560 * V.size(), 840 * n, false, Image.FORMAT_RGBA8)
	for i in n:
		var st := GLTFState.new(); var d := GLTFDocument.new()
		if d.append_from_file(a[i + 1], st) != OK: print("cannot read ", a[i + 1]); continue
		var h := Node3D.new(); root.add_child(h); var s := d.generate_scene(st); h.add_child(s)
		var bb := AABB(); var tris := 0; var surf := 0
		for q: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			bb = q.get_aabb() if bb.size == Vector3.ZERO else bb.merge(q.get_aabb())
			for k in q.mesh.get_surface_count():
				surf += 1; tris += (q.mesh.surface_get_array_index_len(k) if q.mesh.surface_get_array_index_len(k) > 0 else q.mesh.surface_get_array_len(k)) / 3
				var m := q.mesh.surface_get_material(k) as BaseMaterial3D
				if m:
					if q.mesh.surface_get_format(k) & Mesh.ARRAY_FORMAT_COLOR: m.vertex_color_use_as_albedo = true
					m.metallic = 0.0; m.roughness = 0.85; m.cull_mode = BaseMaterial3D.CULL_BACK
		var k := 1.78 / bb.size.y; s.scale *= k; s.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * k
		print("%s  %d triangles  %d surfaces  %.2f wide" % [a[i + 1].get_file(), tris, surf, bb.size.x * k])
		for v in V.size():
			h.rotation.y = V[v][0]
			if V[v][1]: cam.position = Vector3(0, 1.62, 1.15); cam.look_at(Vector3(0, 1.6, 0))
			else: cam.position = Vector3(0, 1.0, 4.5); cam.look_at(Vector3(0, 0.9, 0))
			for f in 3: await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8); sheet.blit_rect(img, Rect2i(0, 0, 560, 840), Vector2i(v * 560, i * 840))
		h.queue_free(); await process_frame
	sheet.save_png(a[0]); quit()
