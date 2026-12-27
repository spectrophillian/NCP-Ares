extends SceneTree
## The fighting forms on every body that has them. Swords: wrists and forearms within what an arm can do, no sudden twist,
## blade clear of the head and trunk, feet within reach and planted feet still, and no seam between moves.
## Bare hands: arms clear of the head, the trunk and each other, elbows that never flip, no joint faster than a body can move it,
## straight back legs in the bow stances.
## godot --headless --path . -s tools/form_test.gd -- [model ids]
const BODIES := ["mc_fighter", "mc_fighter_f", "mc_righteous", "mc_righteous_f", "mc_beast", "mc_beast_f", "mc_demonic", "mc_demonic_f"]
var bad := 0
func _init() -> void:
	await process_frame
	var who := OS.get_cmdline_user_args(); who = PackedStringArray(Array(who).filter(func(w): return w != "where")); if who.is_empty(): who = PackedStringArray(BODIES)
	for id in who:
		var r = load("res://scripts/actors/rig.gd").new(); root.add_child(r); r.setup({mh = id, sword = true, back_weapon = true, female = id.ends_with("_f")})
		var f = r.BladeForms.new(); f.measure = true
		var lib := AnimationLibrary.new(); lib.add_animation("Sword_Idle", r.library.get_animation("Sword_Idle"))
		f.build(lib, r.skel, "test_%s_" % id)
		_judge(id, f.log_to.filter(func(e): return e.has("way")), r.skel.motion_scale)
		_judge_bare(id, f.log_to.filter(func(e): return not e.has("way")), r.skel.motion_scale, lib, f)
		r.queue_free(); await process_frame
	print("forms FAIL %d" % bad if bad else "forms PASS"); quit(bad)

func _judge_bare(id: String, ticks: Array, scale: float, lib: AnimationLibrary, f) -> void:
	var worst := {head = 9.0, trunk = 9.0, arms = 9.0, elbow = 9.0, reach = 0.0, slide = 0.0, fist = 0.0, foot = 0.0, joint = 0.0}; var at := {}; var was := {}; var legs := ""
	var hits := {}
	for m in f.combo(2): hits[m.anim] = m.from + m.hit
	for e: Dictionary in ticks:
		var now := {head = 9.0, trunk = 9.0, elbow = minf(e.right_off, e.left_off), reach = 0.0, slide = 0.0, fist = 0.0, foot = 0.0, joint = 0.0, arms = _gap(e.right[1], e.right[2], e.left[1], e.left[2])}
		for a: Array in [e.right, e.left]:
			now.head = minf(now.head, _gap(a[1], a[2], e.head, e.head + Vector3(0, 0.02, 0))); now.trunk = minf(now.trunk, _gap(a[1], a[2], e.hip, e.chest + e.up * 0.1)); if "where" in OS.get_cmdline_user_args() and _gap(a[1], a[2], e.hip, e.chest + e.up * 0.1) < 0.1 * scale: print("close ", e.move, " %.2f " % e.clock, "right" if a == e.right else "left", a, e.hip, e.chest)
		for k in 2: if e.pose.foot[k].y < 0.5: now.reach = maxf(now.reach, e.feet[k][3])
		if not was.is_empty() and was.move == e.move and was.opening == e.opening and e.t - was.t > 0.01:
			var m := Vector3(e.middle.x - was.middle.x, 0, e.middle.y - was.middle.y)
			for k in 2:
				var a: Vector3 = was.pose.foot[k]; var b: Vector3 = e.pose.foot[k]; var way: Vector3 = e.feet[k][2] - was.feet[k][2] + m
				now.foot = maxf(now.foot, way.length() * 60.0); now.fist = maxf(now.fist, ([e.right, e.left][k][2] - [was.right, was.left][k][2] + m).length() * 60.0)
				if a.is_equal_approx(b) and e.pose.toe[k].is_equal_approx(was.pose.toe[k]) and e.feet[k][4] < 0.01 and was.feet[k][4] < 0.01 and e.feet[k][3] < 0.002: now.slide = maxf(now.slide, way.length())
		for k in worst:
			var less: bool = k in ["head", "trunk", "arms", "elbow"]
			if (now[k] < worst[k]) if less else (now[k] > worst[k]): worst[k] = now[k]; at[k] = "%s%d %.2f" % ["open " if e.opening else "", e.move, e.clock]
		if not e.opening and e.past <= 0.0 and not was.is_empty():
			for n: String in hits:
				if was.clock < hits[n] + 0.03 and e.clock >= hits[n] + 0.03 and f.F.MOVES[e.move].anim == n:
					var bend := []
					for q: Array in e.feet: bend.append("%.0f" % rad_to_deg((q[1] - q[0]).angle_to(q[2] - q[1])))
					legs += "  %s %s/%s" % [n.trim_prefix("Fist_"), bend[0], bend[1]]
		was = e
	for n in lib.get_animation_list():
		if not "Fist_" in n: continue
		var c := lib.get_animation(n)
		for tr in c.get_track_count():
			if c.track_get_type(tr) != Animation.TYPE_ROTATION_3D or "Toes" in str(c.track_get_path(tr)) or f._is_finger(c.track_get_path(tr).get_subname(0)): continue
			for k in range(1, c.track_get_key_count(tr)):
				var turn := rad_to_deg((c.track_get_key_value(tr, k - 1) as Quaternion).angle_to(c.track_get_key_value(tr, k)))
				if turn > worst.joint: worst.joint = turn; at.joint = "%s %s %.2f" % [n.get_slice("_", n.get_slice_count("_") - 1), c.track_get_path(tr).get_subname(0), c.track_get_key_time(tr, k)]
	var limit := {head = 0.1 * scale, trunk = 0.1 * scale, arms = 0.045 * scale, elbow = 0.2, reach = 0.03, slide = 0.004, fist = 14.0, foot = 15.0, joint = 42.0}
	var line := id.rpad(16) + "  bare"
	for k in worst:
		var ok: bool = worst[k] >= limit[k] if k in ["head", "trunk", "arms", "elbow"] else worst[k] <= limit[k]
		line += "  %s %.*f%s" % [k, 1 if k in ["joint", "fist", "foot"] else 3, worst[k], "" if ok else " FAIL at " + at[k]]
		if not ok: bad += 1
	print(line); print("                  knees right/left at the blow:", legs)

func _gap(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> float:
	var q := Geometry3D.get_closest_points_between_segments(a, b, c, d); return q[0].distance_to(q[1])

func _judge(id: String, ticks: Array, scale: float) -> void:
	var worst := {turn = 0.0, bend = 0.0, twist = 0.0, head = 9.0, trunk = 9.0, reach = 0.0, floor = 9.0, slide = 0.0}; var at := {}
	var was: Dictionary = {}
	for e: Dictionary in ticks:
		var hand: Vector3 = e.right[2]; var tip: Vector3 = hand + e.way * 0.92; var guardline: Vector3 = hand + e.way * 0.1
		var now := {turn = absf(e.turn), bend = e.bend, head = _gap(guardline, tip, e.head, e.head + Vector3(0, 0.02, 0)), trunk = _gap(guardline, tip, e.hip, e.chest + e.up * 0.1),
			reach = maxf(e.feet[0][3], e.feet[1][3]), floor = tip.y, twist = 0.0, slide = 0.0}
		if not was.is_empty() and was.move == e.move and was.opening == e.opening:
			now.twist = absf(e.turn - was.turn) * minf(1.0, 1.0 / 60.0 / maxf(e.t - was.t, 0.001))
			for k in 2:   # a sole that stays flat on the floor has not moved
				var a: Vector3 = was.pose.foot[k]; var b: Vector3 = e.pose.foot[k]
				if a.is_equal_approx(b) and e.pose.toe[k].is_equal_approx(was.pose.toe[k]) and e.feet[k][4] < 0.01 and was.feet[k][4] < 0.01 and e.feet[k][3] < 0.002:
					var m: Vector2 = e.middle - was.middle; now.slide = maxf(now.slide, (e.feet[k][2] - was.feet[k][2] + Vector3(m.x, 0, m.y)).length())
		for k in worst:
			var less: bool = k in ["head", "trunk", "floor"]
			if (now[k] < worst[k]) if less else (now[k] > worst[k]): worst[k] = now[k]; at[k] = "%s%d %.2f" % ["open " if e.opening else "", e.move, e.clock]
		was = e
	var limit := {turn = 115.0, bend = 85.0, twist = 60.0, head = 0.1 * scale, trunk = 0.1 * scale, reach = 0.03, floor = 0.0, slide = 0.004}
	var line := id.rpad(16)
	for k in worst:
		var ok: bool = worst[k] >= limit[k] if k in ["head", "trunk", "floor"] else worst[k] <= limit[k]
		line += "  %s %.*f%s" % [k, 0 if k in ["turn", "bend", "twist"] else 3, worst[k], "" if ok else " FAIL at " + at[k]]
		if not ok: bad += 1
	print(line)
