extends SceneTree
## godot --headless --path . -s tools/hero_test.gd
## Exercise the same outfit selection and equipment setup as an active save.
func _init() -> void:
	await process_frame
	var game = root.get_node("G")
	var player = load("res://scripts/actors/player.gd").new()
	root.add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	for female in [false, true]:
		game.female = female
		for path in ["", "righteous", "demonic", "beast"]:
			game.path = path
			game.lvl = 21
			game.weapon = "dao" if path == "demonic" else "jian"
			player.dress()
			var rig = player.rig
			var id: String = ("hero_f" if female else "hero_m") + ("_" + path if path else "")
			var own: String = Outfits.FEMALE_DEFAULT if female else Outfits.MALE_DEFAULT
			if path == "" and own != "": id = own
			if rig.look.mh != id or not rig.is_hero or not (rig.garments or rig.textured) or not rig.cloth or rig.cloth.chains.is_empty():
				push_error("Missing player mesh or cloth for " + id)
				quit(1)
				return
			var skin: Texture2D = rig.body_mat.get_shader_parameter("skin_tex")
			if not skin or skin.get_width() < 2048 or rig.skel.find_bone("Head") < 0:
				push_error("Missing full-resolution skin or head bone for " + id)
				quit(1)
				return
			if rig.textured:
				if rig.garments or rig.head_pts.is_empty():
					push_error("Stray clothes or no head on " + id)
					quit(1)
					return
			elif not check_uniform(rig, id):
				quit(1)
				return
			for pose in ["Idle", "Jog_Fwd", "Sword_Regular_A", "Sitting_Idle"]:
				player.lotus.influence = 1.0 if pose == "Sitting_Idle" else 0.0
				rig.play(pose, 0)
				for k in 6:
					rig.anim.seek(k / 15.0, true)
					await process_frame
				if rig.anim.current_animation != pose:
					push_error("Missing %s on %s" % [pose, id])
					quit(1)
					return
				for chain in rig.cloth.chains:
					for point in chain.p:
						if not point.is_finite():
							push_error("Invalid cloth position on %s in %s" % [id, pose])
							quit(1)
							return
			print("PASS ", id)
	for id in ["disciple_m", "disciple_m2", "disciple_f"]:
		var disciple = load("res://scripts/actors/rig.gd").new()
		root.add_child(disciple)
		disciple.setup({mh = id, female = id == "disciple_f"})
		if not check_uniform(disciple, id):
			quit(1)
			return
		print("PASS ", id)
		disciple.queue_free()
	quit()

func check_uniform(rig, id: String) -> bool:
	var found := {}
	for i in rig.garments.mesh.get_surface_count():
		var key: String = rig.garments.mesh.surface_get_material(i).resource_name
		var material: ShaderMaterial = rig.garments.get_surface_override_material(i)
		if key == "g_tunic" and not material.get_shader_parameter("tunic"):
			push_error("Missing lapels on " + id)
			return false
		found[key] = true
	# Faces are now continuous with the neck. Check the visible body budget,
	# fitted eye surfaces and brow cards on each import.
	for part: MeshInstance3D in rig.skel.find_children("*", "MeshInstance3D", false, false):
		if part.name == "body":
			var count: int = (part.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
			if count > (5200 if rig.is_hero else 3600):
				push_error("Body triangle budget exceeded on %s (%d)" % [id, count])
				return false
			found.body = true
		elif part.name.begins_with("eyebrow"):
			found.brows = true
		elif part.name.begins_with("low-poly"):
			var eye := part.material_override as ShaderMaterial
			if eye and eye.get_shader_parameter("detailed") and eye.get_shader_parameter("tex"):
				found.eyes = true
	if not found.has_all(["body", "eyes", "brows", "g_hair", "g_tunic", "g_sash", "g_pants", "g_boots"]) or rig.head_pts.is_empty():
		push_error("Incomplete uniform or head on " + id)
		return false
	return true
