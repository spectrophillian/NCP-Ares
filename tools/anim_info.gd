extends SceneTree
func _init():
	await process_frame
	for p in ["res://assets/chars/UAL1.glb", "res://assets/chars/UAL2.glb"]:
		var s: Node = load(p).instantiate(); root.add_child(s)
		var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
		var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		var hand := sk.find_bone("RightHand"); var hips := sk.find_bone("Hips")
		for n in ap.get_animation_list():
			var a := ap.get_animation(n); ap.play(n); var prev := Vector3.ZERO; var best := 0.0; var bt := 0.0; var t := 0.0
			var h0 := Vector3.ZERO; var h1 := Vector3.ZERO
			while t <= a.length:
				ap.seek(t, true); ap.advance(0); sk.force_update_all_bone_transforms()
				var hp := sk.get_bone_global_pose(hand).origin; var v := (hp - prev).length() * 60.0
				if t == 0.0: h0 = sk.get_bone_global_pose(hips).origin
				h1 = sk.get_bone_global_pose(hips).origin
				if t > 0.02 and v > best: best = v; bt = t
				prev = hp; t += 1.0 / 60.0
			print("%-26s len=%.2f loop=%d peak=%.2f@%.2f hips=%s->%s" % [n, a.length, a.loop_mode, best, bt, h0.snapped(Vector3.ONE*0.01), h1.snapped(Vector3.ONE*0.01)])
		s.queue_free()
	quit()
