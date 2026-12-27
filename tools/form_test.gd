extends SceneTree
## The sword forms on every body that fights with one: wrists and forearms within what an arm can do, no sudden twist,
## blade clear of the head and trunk, feet within reach and planted feet still, and no seam between moves.
## godot --headless --path . -s tools/form_test.gd -- [model ids]
const BODIES := ["mc_fighter", "mc_fighter_f", "mc_righteous", "mc_righteous_f", "mc_beast", "mc_beast_f", "mc_demonic", "mc_demonic_f"]
var bad := 0
func _init() -> void:
	await process_frame
	var who := OS.get_cmdline_user_args(); if who.is_empty(): who = PackedStringArray(BODIES)
	for id in who:
		var r = load("res://scripts/actors/rig.gd").new(); root.add_child(r); r.setup({mh = id, sword = true, back_weapon = true, female = id.ends_with("_f")})
		var f = r.BladeForms.new(); f.measure = true
		var lib := AnimationLibrary.new(); lib.add_animation("Sword_Idle", r.library.get_animation("Sword_Idle"))
		f.build(lib, r.skel, "test_%s_" % id); _judge(id, f.log_to, r.skel.motion_scale)
		r.queue_free(); await process_frame
	print("forms FAIL %d" % bad if bad else "forms PASS"); quit(bad)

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
