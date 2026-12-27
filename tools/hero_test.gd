extends SceneTree
## godot --headless --path . -s tools/hero_test.gd
## Dresses the player as an active save would, for both sexes and every path: the right model, face, clothes and moving cloth.
## Then the same for the MakeHuman outfits kept as spares (Outfits.MALE_DEFAULT := "", PATH_MODELS := false).

## Written out on purpose: when a model is missing the game quietly falls back to another one.
const WORN := {
	"": ["mc_fighter", "mc_fighter_f"], "righteous": ["mc_righteous", "mc_righteous_f"],
	"demonic": ["mc_demonic", "mc_demonic_f"], "beast": ["mc_beast", "mc_beast_f"],
}

func _init() -> void:
	await process_frame
	var game = root.get_node("G")
	var player = load("res://scripts/actors/player.gd").new()
	root.add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	var bad := 0
	for spare in [false, true]:
		for female in [false, true]:
			game.female = female
			for path: String in WORN:
				game.path = path
				game.lvl = 21
				game.weapon = "dao" if path == "demonic" else "jian"
				player.dress()
				var id: String = WORN[path][int(female)]
				if spare:
					id = ("hero_f" if female else "hero_m") + ("_" + path if path else "")
					var look: Dictionary = player.rig.look.duplicate()
					look.mh = id
					player.rig.queue_free()
					player.remove_child(player.rig)
					player.make_rig(look)
					player.lotus = LotusPose.new()
					player.rig.skel.add_child(player.lotus)
				var fault: String = await fault_of(player, id)
				if fault:
					bad += 1
					print("FAIL ", id, ": ", fault)
				else:
					print("PASS ", id)
	print("hero_test: ", bad, " failed")
	quit(1 if bad else 0)

## What is wrong with the hero the player wears now ("" = nothing).
func fault_of(player, id: String) -> String:
	var rig = player.rig
	if rig.look.mh != id: return "the game chose %s" % rig.look.mh
	if not rig.is_hero or not (rig.garments or rig.textured): return "no hero, or no clothes"
	if not rig.cloth or rig.cloth.chains.is_empty(): return "no moving cloth"
	if not rig.weapon or not rig.back_sword: return "no weapon in the hand or on the back"
	var skin: Texture2D = rig.body_mat.get_shader_parameter("skin_tex")
	if not skin or skin.get_width() < 2048: return "no full-size skin"
	if rig.skel.find_bone("Head") < 0 or rig.head_pts.is_empty(): return "no head"
	if rig.textured:
		if rig.garments: return "stray clothes over the painted ones"
	else:
		var gap := uniform_fault(rig)
		if gap: return gap
	for pose in ["Idle", "Jog_Fwd", "Sword_Regular_A", "Sitting_Idle"]:
		player.lotus.influence = 1.0 if pose == "Sitting_Idle" else 0.0
		rig.play(pose, 0)
		for k in 6:
			rig.anim.seek(k / 15.0, true)
			await process_frame
		if rig.anim.current_animation != pose: return "does not play " + pose
		for chain in rig.cloth.chains:
			for point in chain.p:
				if not point.is_finite(): return "cloth flies off in " + pose
	return ""

func uniform_fault(rig) -> String:
	var found := {}
	for i in rig.garments.mesh.get_surface_count():
		var key: String = rig.garments.mesh.surface_get_material(i).resource_name
		var material: ShaderMaterial = rig.garments.get_surface_override_material(i)
		if key == "g_tunic" and not material.get_shader_parameter("tunic"):
			return "no lapels"
		found[key] = true
	# Faces are now continuous with the neck. Check the visible body budget,
	# fitted eye surfaces and brow cards on each import.
	for part: MeshInstance3D in rig.skel.find_children("*", "MeshInstance3D", false, false):
		if part.name == "body":
			var count: int = (part.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
			if count > (5200 if rig.is_hero else 3600):
				return "body has too many triangles (%d)" % count
			found.body = true
		elif part.name.begins_with("eyebrow"):
			found.brows = true
		elif part.name.begins_with("low-poly"):
			var eye := part.material_override as ShaderMaterial
			if eye and eye.get_shader_parameter("detailed") and eye.get_shader_parameter("tex"):
				found.eyes = true
	for part in ["body", "eyes", "brows", "g_hair", "g_tunic", "g_sash", "g_pants", "g_boots"]:
		if not found.has(part): return "missing " + part
	return ""
