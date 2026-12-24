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
			if rig.look.mh != id or not rig.is_hero or not rig.garments or not rig.cloth or rig.cloth.chains.is_empty():
				push_error("Missing player mesh or cloth for " + id)
				quit(1)
				return
			var skin: Texture2D = rig.body_mat.get_shader_parameter("skin_tex")
			if not skin or skin.get_width() < 2048 or rig.skel.find_bone("Head") < 0:
				push_error("Missing full-resolution skin or head bone for " + id)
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
	quit()
