extends SceneTree
## Do planted feet stay planted? Moves each hero at several speeds and measures how fast the foot on the ground slides.
func _init() -> void:
	await process_frame
	var bad := 0
	var rig_script = load("res://scripts/actors/rig.gd")
	var all := ["mc_fighter", "mc_fighter_f", "mc_righteous", "mc_righteous_f", "mc_beast", "mc_beast_f", "mc_demonic", "mc_demonic_f"]
	for id: String in all.filter(func(q): return OS.get_cmdline_user_args().is_empty() or q in OS.get_cmdline_user_args()):
		var r = rig_script.new(); root.add_child(r); r.setup({mh = id, sword = true, back_weapon = true, female = id.ends_with("_f")})
		r.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for name in r.anim.get_animation_list():
			var clip: Animation = r.anim.get_animation(name)
			for track in clip.get_track_count():
				var path := clip.track_get_path(track)
				if path.get_name(0) == &"%GeneralSkeleton" and r.skel.find_bone(path.get_subname(0)) < 0:
					push_error("Missing bone on %s for %s in %s" % [id, path, name])
					bad += 1
		for armed in [false, true]:
			for v: float in [1.6, 2.4, 4.6, 7.0, 9.0, 11.0]:
				var slides: Array[float] = []; var lows: Array[float] = []; var at: Array[float] = []; var was := {}; var dt := 1.0 / 60.0
				for i in 240:
					r.gait(v, armed); r.anim.advance(dt)
					if i < 60: continue
					var low := ""; var h := 9.0; var now := {}
					for f: String in ["LeftToes", "RightToes"]:
						var q: Vector3 = r.skel.get_bone_global_pose(r.skel.find_bone(f)).origin * r.skel.scale; now[f] = q
						if q.y < h: h = q.y; low = f
					lows.append(h)
					if was.has(low): slides.append(absf((now[low].z - was[low].z) / dt + v)); at.append(h)
					was = now
				var floor_y: float = lows.min(); var s: Array[float] = []
				for i in slides.size():
					if at[i] < floor_y + 0.025: s.append(slides[i])   # the toe joint rides at ankle height, so "down" is relative
				s.sort()
				var med: float = s[s.size() / 2] if s.size() else -1.0
				print("%s %.1f m/s %s x%.3f  slide median %.2f m/s (%d%%), lowest toe %.3f, on ground %d/%d" % [id, v, r.cur, r.anim.speed_scale, med, int(100.0 * med / v), lows.min(), s.size(), slides.size()])
				if s.is_empty() or med > v * 0.08: bad += 1
		bad += check_hands(r, id)
		bad += check_guard(r, id)
		r.free()
	print("gait FAIL %d" % bad if bad else "gait PASS"); quit(bad)

func check_guard(r, id: String) -> int:
	var prefix := "Guard_" + id + "_"
	var skel: Skeleton3D = r.skel
	var failures := 0
	var worst := 0.0
	var dt := 1.0 / 120
	r.guard(Vector3.ZERO, false)
	if r.cur != "Sword_Block": return 1
	r.anim.advance(0.2)
	r.guard(Vector3.ZERO, false)
	if r.cur != prefix + "Hold": return 1
	r.anim.advance(0.3)
	var names := ["Forward", "ForwardLeft", "Left", "BackLeft", "Back", "BackRight", "Right", "ForwardRight"]
	for i in names.size():
		var velocity := Vector3.BACK.rotated(Vector3.UP, i * PI / 4) * 2.2
		var phase: float = r.pos() / r.length()
		r.guard(velocity, true)
		if r.cur != prefix + names[i] or (i > 0 and absf(phase - r.pos() / r.length()) > 0.001):
			push_error("Guard transition failed on " + id + " " + names[i])
			return 1
		r.anim.advance(0.2)
		# A planted foot must stay still in world space while the root moves.
		var last := {}
		var planted := {"LeftFoot": 0, "RightFoot": 0}
		for frame in 120:
			r.anim.advance(dt)
			for bone: String in planted:
				var index := skel.find_bone(bone)
				var foot := skel.get_bone_global_pose(index).origin
				var ground := skel.get_bone_global_rest(index).origin.y
				if not foot.is_finite() or foot.y < ground - 0.003: return 1
				if last.has(bone) and maxf(last[bone].y, foot.y) <= ground + 0.001:
					planted[bone] += 1
					worst = maxf(worst, (foot - last[bone] + velocity * dt).length())
				last[bone] = foot
		if planted.values().min() < 40:
			push_error("Missing foot contact on " + id + " " + names[i])
			failures += 1
	r.guard(Vector3.ZERO, false)
	if r.cur != prefix + "Hold": failures += 1
	r.play("Sword_Idle", 0.2)
	r.anim.advance(0.3)
	if r.anim.current_animation != "Sword_Idle" or r.pos() < 0.25: failures += 1
	print(id, " guard, maximum planted foot drift per tick (mm) ", snappedf(worst * 1000, 0.01))
	return failures + int(worst > 0.004)

## The run stays a run however fast the body, the drawn blade always points ahead, and an empty hand lets go of the hilt.
func check_hands(r, id: String) -> int:
	var failures := 0
	var skel: Skeleton3D = r.skel
	for v: float in [7.0, 9.4, 14.0, 60.0]:
		for armed in [false, true]:
			r.gait(v, armed, 0.0, false)
			if not r.cur.begins_with("Jog"): push_error("%s runs at %.1f m/s with %s" % [id, v, r.cur]); failures += 1
			r.gait(v, armed, 0.0, true)
			if v > 9.0 and not r.cur.begins_with("Sprint"): push_error("%s does not sprint at %.1f m/s" % [id, v]); failures += 1
	var least := 1.0; var jerk := 0.0
	for clip: String in ["Walk_Sword", "Walk_Back_Sword", "Jog_Sword", "Sprint_Sword"]:
		var n: String = r.own(clip)
		if not r.anim.has_animation(n): continue
		r.play(n, 0.0, 1.0, true)
		var steps := 60; var was: Array[Vector3] = []
		for i in steps * 2:
			r.anim.seek(r.length() * (i % steps) / steps, true)
			var way: Vector3 = (skel.get_bone_global_pose(skel.find_bone("RightHand")).basis * r.WEAPON_BASIS).y.normalized()
			least = minf(least, way.z); was.append(way)
		for i in range(2, was.size()): jerk = maxf(jerk, (was[i] - was[i - 1] * 2.0 + was[i - 2]).length())
	if least < 0.6: push_error("%s: the blade turns away from ahead (%.2f)" % [id, least]); failures += 1
	if jerk > 0.02: push_error("%s: the sword arm jerks (%.3f)" % [id, jerk]); failures += 1
	var bend := func(side: String) -> float:
		var b := skel.find_bone(side + "MiddleProximal"); return skel.get_bone_rest(b).basis.get_rotation_quaternion().angle_to(skel.get_bone_pose_rotation(b))
	for clip: String in ["Idle", "Leap", "Fall", "Land"]:
		r.set_sheathed(false); r.play(clip, 0.0, 1.0, true); r.anim.seek(0.1, true); var closed: float = bend.call("Right")
		r.set_sheathed(true)
		for i in 12: r.anim.advance(0.03)   # through the blend
		var open: float = bend.call("Right")
		if r.cur != clip or closed < 0.8 or absf(open - bend.call("Left")) > 0.05: push_error("%s %s: hand closed %.2f with a sword, %.2f without" % [id, clip, closed, open]); failures += 1
	r.set_sheathed(false)
	print(id, " hands: blade ahead at least ", snappedf(least, 0.01), ", worst jerk ", snappedf(jerk, 0.0001))
	return failures
