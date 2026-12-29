extends "res://tools/valley_test.gd"
## godot --headless --fixed-fps 60 -s tools/roads_test.gd [-- part]
## The roads and the borders of the world: every road walked from end to end, every place on one, nothing growing or standing
## on them; no hole for the river to leave by; no way past the Stone Forest but through it. Parts: walk, rest.
func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args(); var part: String = args[0] if args.size() else ""
	terrain = load("res://scripts/world/terrain.gd"); var W = load("res://scripts/world/world.gd"); var Gr = load("res://scripts/world/grounds.gd"); var L = load("res://scripts/world/landmarks.gd"); var R = load("res://scripts/world/roads.gd")
	world = W.new(); root.add_child(world); await world.build(func(_p, _s): pass)
	await physics_frame; await physics_frame
	walker = load("res://scripts/actors/actor.gd").new(); walker.collision_layer = 2; walker.collision_mask = 1; walker.make_shape(); root.add_child(walker)
	query.collision_mask = 1; query.shape = walker.get_child(0).shape; space = root.world_3d.direct_space_state
	if part in ["", "walk"]:
		var bad := 0; var km := 0.0
		for n in terrain.paths.size():
			var p: PackedVector2Array = terrain.paths[n]; if p[-1].distance_to(terrain.SUMMIT) < 12.0: p = p.slice(0, p.find(Vector2(70, 206)) + 1)   # tools/frost_walk.gd climbs the stairs to the summit
			walker.position = over(p[0].x, p[0].y); walker.velocity = Vector3.ZERO
			var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(walker.position + Vector3.UP * 12.0, walker.position - Vector3.UP * 3.0, 1)); if not g.is_empty(): walker.position.y = g.position.y + 0.5
			for i in range(1, p.size()):
				var ok := false; km += p[i].distance_to(p[i - 1]) / 1000.0
				for f in int(p[i].distance_to(p[i - 1]) / 7.0 * 90.0) + 90:
					var d := p[i] - Vector2(walker.position.x, walker.position.z); if d.length() < 1.4: ok = true; break
					var v := d.normalized() * 7.0; walker.velocity = Vector3(v.x, maxf(walker.velocity.y - 0.4, -14.0) if not walker.is_on_floor() else 0.0, v.y); walker.move_and_slide()
				if not ok:
					bad += 1; var by := ""; if walker.get_slide_collision_count(): by = str(walker.get_slide_collision(walker.get_slide_collision_count() - 1).get_collider().get_parent().name)
					print("    road %d: stuck at %s on the way to %s, by %s" % [n, walker.position.snapped(Vector3.ONE * 0.1), p[i], by]); walker.position = over(p[i].x, p[i].y) + Vector3.UP * 0.6
				if terrain.water(walker.position.x, walker.position.z) - walker.position.y > 0.4: bad += 1; print("    road %d: in the water at %s" % [n, walker.position.snapped(Vector3.ONE * 0.1)])
		check(bad == 0, "%.1f km of road walked, %d places to get stuck" % [km, bad])
	if part in ["", "rest"]:
		var near := func(q: Vector2) -> float:
			var best := INF
			for p: PackedVector2Array in terrain.paths: for i in p.size() - 1: best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, p[i], p[i + 1])))
			return best
		var places := []
		for t in terrain.settlements(): if t.id != "town0": places.append([t.n, t.pos, 16.0])
		for q in load("res://scripts/world/villages.gd").heads(): places.append(["Willow Ford's bridge", q, 9.0])   # an island
		for k in terrain.PATH_HALLS: places.append([k + " hall", terrain.PATH_HALLS[k].pos, 52.0])
		for k in ["blood", "fang"]: places.append([k + " sect", terrain.SECT_HOMES[k].pos, 52.0])
		for v in load("res://scripts/world/vistas.gd").list(): places.append([v.n, v.pos, 62.0])
		for k in Gr.spots: if not k in ["willow", "terraces", "pagoda", "colossus", "hanging", "wall"]: places.append(["ground " + k, Gr.spots[k], 32.0])
		var Do = load("res://scripts/world/domains.gd")
		for k in Do.TOWNS: for z in [29.0, -29.0]: places.append([Do.TOWNS[k][0] + "'s gate", Do.town_at(k, 0.0, z), 6.0])
		for k in Do.LANDS:
			for i in Do.LANDS[k].stops.size(): var e: Vector2 = Do._at(k, i + 2, 0.0, 94.0 if k == "demonic" and i == 5 else 24.5); places.append([Do.stop_name(k, i + 2), e, 8.0])
			for q in Do.LANDS[k].hunts: places.append([q[4], Vector2(q[0], q[1]), 26.0])
		places.append_array([["camp", terrain.CAMP, 10.0], ["shrine", terrain.SHRINE, 24.0], ["summit", terrain.SUMMIT, 12.0], ["sect stair", terrain.STAIR_BOT, 6.0]])
		var far := places.filter(func(q): return near.call(q[1]) > q[2]); check(far.is_empty(), "%d of %d places lie on a road%s" % [places.size() - far.size(), places.size(), ": not " + ", ".join(far.map(func(q): return "%s (%.0f m)" % [q[0], near.call(q[1])]))])
		for k in Gr.spots: var o: Vector2 = Gr.spots[k]; var on := 0; for i in 60: var q := o + Vector2.from_angle(i * 2.4) * 8.5 * sqrt(i / 60.0); if terrain.road(q.x, q.y) > 0.5: on += 1; if i == 59: check(on == 0, "ground %s: %d of 60 spots on a road" % [k, on])
		var gf = world.flora.grass; var grown := 0; var clumps := 0
		for i in 60:
			var l: PackedVector2Array = terrain.paths[(i * 7) % terrain.paths.size()]; var q: Vector2 = l[(i * 13) % l.size()]
			var buf: PackedFloat32Array = gf.grow(Vector2i(floori(q.x / 16.0), floori(q.y / 16.0))); for j in range(0, buf.size(), 12): clumps += 1; if terrain.road(buf[j + 3], buf[j + 11]) > 0.2: grown += 1
		check(grown == 0 and clumps > 500, "%d clumps of grass beside the roads, %d on them" % [clumps, grown])
		var on_road := []; for pk in world.pickups: if is_instance_valid(pk) and terrain.road(pk.global_position.x, pk.global_position.z) > 0.6: on_road.append("%s %s" % [pk.kind, pk.global_position.snapped(Vector3.ONE)])
		check(on_road.is_empty(), "nothing lies in the road: %s" % ", ".join(on_road))
		# borders
		var E: float = load("res://scripts/actors/player.gd").EDGE; var low := INF; var where := Vector2.ZERO
		for i in 4800:
			var s := ((i % 1200) / 600.0 - 1.0) * E; var q: Vector2 = [Vector2(s, -E), Vector2(E, s), Vector2(s, E), Vector2(-E, s)][i / 1200]; var hh: float = terrain.h(q.x, q.y); if hh < low: low = hh; where = q
		check(low > 60.0, "the lowest place on the edge of the world is %.0f m up, at %s" % [low, where])
		var leak := 0; for i in 800: var x: float = terrain.HALF - 70.0 + (i % 40); var z := -80.0 + (i / 40) * 8.0; if terrain.h(x, z) < terrain.WATER or terrain.h(-x, z) < terrain.WATER: leak += 1
		check(leak == 0, "the river ends inside the mountains (%d wet places beyond)" % leak)
		# the stone forest: with its road shut there is no way from one side to the other
		var f: Dictionary = L.frames.spires; var CELL := 1.5; var W2 := 74; var H2 := 150; var ball := SphereShape3D.new(); ball.radius = 0.4; var pq := PhysicsShapeQueryParameters3D.new(); pq.shape = ball; pq.collision_mask = 1; var skip := []
		for b in world.find_children("*", "StaticBody3D", true, false): if terrain_body(b): skip.append(b.get_rid())
		pq.exclude = skip
		for side in [-1.0, 1.0]:
			for shut in [true, false]:
				var free := {}
				for ix in W2: for iz in H2:
					var x: float = side * (30.0 + ix * CELL); var z: float = -112.5 + iz * CELL; var g: Vector2 = f.p + f.ax * x + f.az * z; var hh: float = terrain.h(g.x, g.y); if hh - f.y > 45.0 or terrain.normal(g.x, g.y).y < 0.6: continue
					if shut and range(4).any(func(k): return terrain.road(g.x + cos(k * PI * 0.5) * 2.5, g.y + sin(k * PI * 0.5) * 2.5) > 0.02): continue   # (and its verges)
					var clear := true
					for up in [0.9, 1.6]: pq.transform = Transform3D(Basis.IDENTITY, Vector3(g.x, hh + up, g.y)); clear = clear and space.intersect_shape(pq, 1).is_empty()
					if clear: free[Vector2i(ix, iz)] = true
				var todo := []; var seen := {}; for iz in H2: if free.has(Vector2i(0, iz)): todo.append(Vector2i(0, iz)); seen[Vector2i(0, iz)] = true
				var through := false; var at := Vector2i.ZERO
				while todo.size():
					var c: Vector2i = todo.pop_back(); if c.x == W2 - 1: through = true; at = c; break
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if free.has(c + d) and not seen.has(c + d): seen[c + d] = true; todo.append(c + d)
				check(through != shut, "the Stone Forest, %s end, road %s: %s" % ["one" if side < 0 else "other", "shut" if shut else "open", "a way through%s" % (" at z %.0f" % (-112.5 + at.y * CELL) if shut else "") if through else "no way through"])
	print("Roads tests %s " % part, ("failed: %d" % failed) if failed else "passed"); quit(1 if failed else 0)
func terrain_body(b: Node) -> bool:
	while b: if b.name.begins_with("Terrain"): return true
	else: b = b.get_parent()
	return false
