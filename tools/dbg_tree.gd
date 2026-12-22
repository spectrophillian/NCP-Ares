extends SceneTree
func _init():
	for k in ["fir_tree_01/fir_tree_01_0", "island_tree_02/island_tree_02_0"]:
		var s: Node = load("res://assets/models/%s.gltf" % k).instantiate()
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m = mi.mesh.surface_get_material(i); var o = mi.get_surface_override_material(i)
				print("  ", m.resource_name if m else "null", " tex=", (m.albedo_texture.resource_path if m and m.albedo_texture else "none"), " override=", o, " transp=", m.transparency if m else -1)
	quit()
