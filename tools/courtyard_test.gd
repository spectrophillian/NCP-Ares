extends SceneTree
## godot --headless --path . -s tools/courtyard_test.gd
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func _init() -> void:
	await process_frame
	var site: Node3D = load("res://scenes/prefabs/courtyard/courtyard.tscn").instantiate()
	root.add_child(site)
	await physics_frame
	await physics_frame
	var models := {}
	var triangles := 0
	for part: MeshInstance3D in site.find_children("*", "MeshInstance3D", true, false):
		if part.is_in_group("tree"): continue
		models[part.mesh] = true
		for i in part.mesh.get_surface_count():
			check(part.get_surface_override_material(i) != null, "Missing material on " + part.name)
			triangles += part.mesh.surface_get_array_index_len(i) / 3
	check(models.size() == 14, "Expected 14 distinct courtyard meshes")
	check(get_nodes_in_group("tree").size() == 4, "Expected four living trees")
	var space := root.world_3d.direct_space_state
	for x in [0.0, 2.35]:
		var across := PhysicsRayQueryParameters3D.create(Vector3(x, 1, 14), Vector3(x, 1, 10))
		check(space.intersect_ray(across).is_empty() == (x == 0.0), "Gate collision at x=%s" % x)
	for point in [Vector3(0, 0, 7), Vector3(0, .45, -2.9), Vector3(0, .9, -4.5), Vector3(0, .39, 3)]:
		var down := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point - Vector3.UP)
		var hit := space.intersect_ray(down)
		check(not hit.is_empty() and hit.position.distance_to(point) < .02, "Floor mismatch at %s" % point)
	print("Courtyard: %d meshes, %d triangles before LOD excluding living trees" % [models.size(), triangles])
	quit(1 if failed else 0)
