extends SceneTree
## Do planted feet stay planted? Moves each hero at several speeds and measures how fast the foot on the ground slides.
func _init() -> void:
	await process_frame
	var bad := 0
	for id: String in ["mc_fighter", "mc_fighter_f"]:
		var r := Rig.new(); root.add_child(r); r.setup({mh = id, sword = true, female = id.ends_with("_f")})
		r.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for v: float in [1.6, 2.4, 4.6, 7.0, 9.0, 11.0]:
			var slides: Array[float] = []; var lows: Array[float] = []; var at: Array[float] = []; var was := {}; var dt := 1.0 / 60.0
			for i in 240:
				r.gait(v, true); r.anim.advance(dt)
				if i < 60: continue
				var low := ""; var h := 9.0; var now := {}
				for f: String in ["LeftToes", "RightToes"]:
					var q := r.skel.get_bone_global_pose(r.skel.find_bone(f)).origin * r.skel.scale; now[f] = q
					if q.y < h: h = q.y; low = f
				lows.append(h)
				if was.has(low): slides.append(absf((now[low].z - was[low].z) / dt + v)); at.append(h)
				was = now
			var floor_y: float = lows.min(); var s: Array[float] = []
			for i in slides.size():
				if at[i] < floor_y + 0.025: s.append(slides[i])   # the toe joint rides at ankle height, so "down" is relative
			s.sort()
			var med: float = s[s.size() / 2] if s.size() else -1.0
			print("%s %.1f m/s %s x%.2f  slide median %.2f m/s (%d%%), lowest toe %.3f, on ground %d/%d" % [id, v, r.cur, r.anim.speed_scale, med, int(100.0 * med / v), lows.min(), s.size(), slides.size()])
			if s.is_empty() or med > v * 0.25: bad += 1
	print("gait FAIL %d" % bad if bad else "gait PASS"); quit(bad)
