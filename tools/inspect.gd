extends SceneTree
func _init():
	for p in ["res://assets/chars/UAL2.glb", "res://assets/chars/UAL1.glb", "res://assets/chars/Mannequin_F.glb"]:
		var s: Node = load(p).instantiate()
		var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		var ap = s.find_children("*", "AnimationPlayer", true, false)
		print("=== ", p, " skel=", s.get_path_to(sk), " bones=", sk.get_bone_count(), " first=", sk.get_bone_name(0), ",", sk.get_bone_name(1), " hips=", sk.get_bone_global_rest(sk.find_bone("Hips")).origin, " head=", sk.get_bone_global_rest(sk.find_bone("Head")).origin, " handR=", sk.get_bone_global_rest(sk.find_bone("RightHand")))
		if ap.size():
			var a: Animation = ap[0].get_animation(ap[0].get_animation_list()[3])
			print(" ", ap[0].get_animation_list().size(), " anims; e.g. ", ap[0].get_animation_list()[3], " t0=", a.track_get_path(0), " tracks=", a.get_track_count())
		s.free()
	quit()
