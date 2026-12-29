extends "res://tools/valley_test.gd"
## godot --headless --fixed-fps 60 -s tools/lands_test.gd
## The lands behind the sects: from the road onto both grounds of every stop on foot, down into the Heart of the Abyss and
## up again, over the red stream, into every hunting ground; peace round the grounds, foes of the right realm on the others.
func _init() -> void:
	await process_frame
	terrain = load("res://scripts/world/terrain.gd"); var W = load("res://scripts/world/world.gd"); var Do = load("res://scripts/world/domains.gd"); var Ti = load("res://scripts/core/tiers.gd")
	world = W.new(); root.add_child(world); if not world.has_method("build"): push_error("world.gd does not compile"); quit(1); return
	await world.build(func(_p, _s): pass)
	await physics_frame; await physics_frame
	walker = load("res://scripts/actors/actor.gd").new(); walker.collision_layer = 2; walker.collision_mask = 1; walker.make_shape(); root.add_child(walker)
	query.collision_mask = 1; query.shape = walker.get_child(0).shape; space = root.world_3d.direct_space_state
	var G = root.get_node("G"); var P := func(q: Vector2) -> Vector3: return Vector3(q.x, 0, q.y)
	print("stops")
	for k: String in Do.AT:
		for i in range(2, 8):
			var a: Vector2 = Do.qi_at(k, i); var r: Vector2 = Do.ring_at(k, i); var n: String = Do.stop_name(k, i)
			if k == "demonic" and i == 7: continue
			var door: Vector2 = Do._at(k, i, 0.0, 28.0); var hub: Vector2 = Do._at(k, i, 0.0, 9.0 if not (k == "beast" and i == 4) else 14.0)
			var side: Vector2 = Do._at(k, i, -9.0, 16.0) if k == "beast" and i == 4 else hub
			await walk("%s: from the road onto the array" % n, over(door.x, door.y), [P.call(hub), P.call(a)])
			await walk("%s: from the road into the ring" % n, over(door.x, door.y), [P.call(side), P.call(r)])
	print("the Heart of the Abyss")
	var c: Vector3 = Do.stop("demonic", 7); var B: Basis = Do.frame("demonic", 7); var north := atan2(B.z.z, B.z.x); var at := func(a: float, r: float) -> Vector3: return c + Vector3(cos(a), 0, sin(a)) * r
	var way := [at.call(north, 88.0), at.call(north, 60.0), at.call(north, 37.0), at.call(north + 0.12, 33.6)]; for j in 13: var t: float = j / 12.0; way.append(at.call(north + 0.24 + 3.5 * t, lerpf(Do.PIT_R + 6.0, Do.PIT_R - 1.9, smoothstep(0.0, 0.16, t))))
	way.append(at.call(north + 3.9, 20.0)); way.append(P.call(Do.qi_at("demonic", 7)))
	await walk("over the bridge, down the stair, onto the array", over(at.call(north, 95.0).x, at.call(north, 95.0).z), way)
	check(absf(walker.position.y - Do.PIT_Y) < 1.4, "at the bottom of the shaft: %.1f" % walker.position.y)
	await walk("and into the ring", walker.position, [P.call(Do._at("demonic", 7, 10.5, 2.0)), P.call(Do.ring_at("demonic", 7))])
	print("the red stream")
	var u: Vector2 = Do.RED_BRIDGE[0]; var v: Vector2 = Do.RED_BRIDGE[1]; var d := (v - u).normalized() * 7.0
	await walk("over its bridge", over(u.x - d.x, u.y - d.y), [P.call(u), P.call((u + v) * 0.5), P.call(v), P.call(v + d)]); await walk("and back", over(v.x + d.x, v.y + d.y), [P.call(v), P.call(u), P.call(u - d)])
	print("hunting grounds"); var all: Array = world.arrays + world.train_zones
	for z in world.spawn_zones:
		if not "_hunt" in z.id: continue
		var least := INF; var free := 0; for q in all: least = minf(least, z.pos.distance_to(Vector2(q.pos.x, q.pos.z)) - q.r - z.r)
		for i in 60: var o: Vector2 = z.pos + Vector2.from_angle(i * 2.4) * z.r * sqrt((i + 0.5) / 60.0); if not W.is_bare(o.x, o.y) and open_at(over(o.x, o.y) + Vector3(0, 0.6, 0)): free += 1
		check(least > 45.0 and free > 30 and z.lvr[0] % G.MINORS == 0 and int(z.lvr[0] / G.MINORS) == int((z.lvr[1] + 2) / G.MINORS), "%-26s realm %d, %d of 60 spots free, the nearest ground is %.0f m off" % [z.name, z.lvr[0] / G.MINORS + 1, free, least])
	print("strength")
	for k: String in Do.AT:
		var ok := true
		for i in range(1, 8):
			for body in [false, true]:
				var here: Array = (world.train_zones if body else world.arrays).filter(func(q): return q.get("path", "") == k and q.step == i)
				if here.size() != 1 or absf(here[0].mult / Ti.mult(i, body) - 1.0) > 0.001: ok = false; print("    %s step %d %s: %d" % [k, i, "body" if body else "qi", here.size()])
		check(ok, "%s: one qi array and one training ring for each of its seven steps" % k)
	print("Lands tests ", ("failed: %d" % failed) if failed else "passed"); quit(1 if failed else 0)
