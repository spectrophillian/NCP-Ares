extends SceneTree
func _init():
	await process_frame
	Rig.build_library()
	var out := {}
	for id in ["hero_m","hero_f","mc_fighter","mc_fighter_f"]:
		var r := Rig.new(); root.add_child(r); r.setup({mh = id, sword = true})
		var b := {}
		for i in r.skel.get_bone_count():
			var x := r.skel.get_bone_global_rest(i); var q := x.basis.get_rotation_quaternion()
			var p := r.skel.get_bone_parent(i)
			b[r.skel.get_bone_name(i)] = {p = [x.origin.x, x.origin.y, x.origin.z], q = [q.x, q.y, q.z, q.w], par = r.skel.get_bone_name(p) if p >= 0 else ""}
		out[id] = {bones = b, motion_scale = r.skel.motion_scale}
		if id == "hero_m":
			for n: Node in r.find_children("*", "BoneAttachment3D", true, false): print("ATT ", n.bone_name, " ", n.get_children().map(func(c): return [c.name, c.transform if c is Node3D else null]))
	var an := {}
	for n in ["Idle", "Sword_Idle", "Punch_Jab", "Sword_Block", "Jog_Fwd", "Sword_Regular_A"]:
		var a := Rig.library.get_animation(n); var d := {}
		for t in a.get_track_count():
			var v = null
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				var q: Quaternion = a.rotation_track_interpolate(t, 0.2); v = [q.x, q.y, q.z, q.w]
			elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				var p: Vector3 = a.position_track_interpolate(t, 0.2); v = [p.x, p.y, p.z]
			d[str(a.track_get_path(t)) + "|" + str(a.track_get_type(t))] = v
		an[n] = d
	out["anims"] = an
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out)); quit()
