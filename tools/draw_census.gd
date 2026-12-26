extends Node
## What the camera draws, by group and distance: godot --path . -- run=draw_census   (throwaway character)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; G.slot = "zz_autotest"; G.reset(); m.start(true); await get_tree().create_timer(1.0).timeout
	var p := m.player; p.god = true; p.state = "move"; G.time = 300.0; m.world.atmo.weather_t = 1e9
	for sp in [["tea", Vector2(22, 90), -0.49], ["wood", Vector2(232, -20), 2.4], ["valley", Vector2(-60, 70), 2.2]]:
		p.global_position = Vector3(sp[1].x, Terrain.h(sp[1].x, sp[1].y) + 0.3, sp[1].y); m.cam.yaw = sp[2]; m.cam.pitch = -0.12; m.cam.dist = 5.2; m.cam.target = p.global_position
		await get_tree().create_timer(2.5).timeout
		var cam := get_viewport().get_camera_3d(); var eye := cam.global_position; var fr := cam.get_frustum(); var by := {}
		for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree(): continue
			var bb: AABB = g.global_transform * g.get_aabb(); var hit := true
			for pl: Plane in fr:
				if pl.distance_to(bb.get_support(-pl.normal)) > 0.0: hit = false; break
			if not hit: continue
			var d := eye.distance_to(eye.clamp(bb.position, bb.end)); var dc := eye.distance_to(g.global_position if not bb.has_point(g.global_position) else bb.get_center())
			if g.visibility_range_end > 0.0 and dc > g.visibility_range_end: continue
			var root := g; var up: Node = g
			while up.get_parent() and up.get_parent() != m.world and up.get_parent() != get_tree().root: up = up.get_parent()
			var k := "tree" if g.is_in_group("tree") else String(up.name).left(16).rstrip("0123456789@")
			var sf := 1; var tr := 0
			if g is MeshInstance3D and g.mesh: sf = g.mesh.get_surface_count(); tr = g.mesh.get_faces().size() / 3 if d < 1e9 and g.mesh is ArrayMesh else 0
			var b := 0 if d < 80 else (1 if d < 160 else (2 if d < 300 else (3 if d < 500 else 4)))
			if not by.has(k): by[k] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			by[k][b] += sf; by[k][b + 5] += tr
		print("C|== ", sp[0], "   draws <80 <160 <300 <500 more | full triangles the same")
		var ks := by.keys(); ks.sort_custom(func(a, b): return by[a].slice(0, 5).reduce(func(x, y): return x + y) > by[b].slice(0, 5).reduce(func(x, y): return x + y))
		for k in ks.slice(0, 16): print("C|%-18s %s | %s" % [k, by[k].slice(0, 5), by[k].slice(5)])
	get_tree().quit()
