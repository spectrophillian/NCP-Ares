extends "res://tools/valley_test.gd"
## godot --headless --fixed-fps 60 -s tools/wall_test.gd
## The Long Wall walked: up the stair from the yard, along the top from one end to the other, through every tower, out by the
## gate. And its guards, the wheel at the terraces, the streets of Red Lantern Market, the bare Stone Forest, the sage's palm.
func _init() -> void:
	await process_frame
	terrain = load("res://scripts/world/terrain.gd"); var W = load("res://scripts/world/world.gd"); var Gr = load("res://scripts/world/grounds.gd"); var La = load("res://scripts/world/landmarks.gd"); var LW = load("res://scripts/world/long_wall.gd"); var LT = load("res://scripts/world/lantern_town.gd")
	world = W.new(); root.add_child(world); await world.build(func(_p, _s): pass)
	await physics_frame; await physics_frame
	walker = load("res://scripts/actors/actor.gd").new(); walker.collision_layer = 2; walker.collision_mask = 1; walker.make_shape(); root.add_child(walker)
	query.collision_mask = 1; query.shape = walker.get_child(0).shape; space = root.world_3d.direct_space_state
	var f: Dictionary = La.frames.wall; var c := Vector3(f.p.x, f.y, f.p.y); var B: Basis = Gr._frame(f.p); var n: int = LW.LINE.size()
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var up := [L.call(-40.0, 0, -58.0), L.call(-41.0, 0, -53.6), L.call(-39.7, 7.2, -36.6), L.call(-39.3, 7.2, -31.5), L.call(-43.3, 7.2, -30.5)]
	check(tread(up) == "", "the stair from the yard to the walk: " + tread(up))
	for way: Array in [range(7, -1, -1), range(7, n)]:
		var line := [L.call(-43.3, 7.2, -30.5)]
		for i: int in way:
			if i == LW.GATE:
				var G: Basis = B * Basis(Vector3.UP, LW.GATE_YAW); var gm: Vector3 = c + B * LW.at(i); for q: Array in [[3.3, -9.8], [5.7, -8.6], [5.7, 8.9], [-3.4, 9.6]]: line.append(gm + G * Vector3(q[0], 7.2, q[1]))
			else: line.append(c + B * (LW.at(i) + Vector3(0, 7.2, 0)))
		var e := tread(line); check(e == "", "along the top, %d towers: %s" % [way.size(), e])
	var o: Vector3 = c + B * LW.at(LW.GATE); var D := B * Basis(Vector3.UP, LW.GATE_YAW); for s: float in [-1.8, 0.0, 1.8]: var e := tread([o + D * Vector3(13, 0.4, s), o + D * Vector3(-13, 0.4, s)]); check(e == "", "through the gate, %.1f m off the middle: %s" % [s, e])
	for q: Dictionary in world.folk:
		if not (q.id.begins_with("wallguard_") or q.id.begins_with("folk_1_")): continue
		var p: Vector3 = q.xf.origin; var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p - Vector3.UP * 3.0, 1); var hit := space.intersect_ray(r); query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.15)
		var gap: float = p.y - hit.position.y if not hit.is_empty() else 99.0; if absf(gap) > 0.3 or not space.intersect_shape(query, 1).is_empty(): check(false, "%s (%s) stands badly: %.2f m over the ground%s" % [q.id, q.name, gap, ", inside something" if not space.intersect_shape(query, 1).is_empty() else ""])
	check(world.folk.filter(func(q): return q.id.begins_with("wallguard_")).size() == LW.posts().size(), "%d guards" % LW.posts().size())
	var wheel: Node3D = world.find_child("WaterWheel", true, false); var r0 := wheel.basis; for i in 30: await process_frame
	check(not wheel.basis.is_equal_approx(r0), "the wheel turns");
	var hill := Vector3.ZERO; var best := -INF   # the way up the slope across the axle, from the ground itself
	for s: float in [-1.0, 1.0]:
		var u := Vector3.UP.cross(r0.z).normalized() * s; var g := wheel.global_position + u * 9.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 30.0, g - Vector3.UP * 30.0, 1)); var y: float = hit.position.y if not hit.is_empty() else terrain.h(g.x, g.z)
		if y > best: best = y; hill = u
	var rim := wheel.basis * (r0.inverse() * hill); check(rim.y < -0.05, "the wheel turns with the brook: its uphill side sinks (%.2f)" % rim.y)
	check(terrain.water(wheel.global_position.x, wheel.global_position.z) > terrain.h(wheel.global_position.x, wheel.global_position.z), "the wheel dips into the pond")
	var red: Vector2 = terrain.settlements().filter(func(t): return t.kind == "market")[0].pos
	for q: Array in [[-14, 3, 58, 1.5], [1.5, -56, 5, -10], [5, 10, 1.5, 60], [30, 3, 30, -3]]:
		var a: Vector2 = Gr._in(red, q[0], q[1]); var z: Vector2 = Gr._in(red, q[2], q[3]); var e := tread([Vector3(a.x, terrain.h(a.x, a.y) + 0.3, a.y), Vector3(z.x, terrain.h(z.x, z.y), z.y)]); check(e == "", "street %s: %s" % [q, e])
	var grown := 0; var gf = world.flora.grass; var fs: Dictionary = La.frames.spires
	for i in range(-5, 6): for j in range(-12, 9): var g: Vector2 = fs.p + fs.ax * (i * 16.0) + fs.az * (j * 16.0); var buf: PackedFloat32Array = gf.grow(Vector2i(floori(g.x / 16.0), floori(g.y / 16.0))); for k in range(0, buf.size(), 12): if La.barren(Vector2(buf[k + 3], buf[k + 11])): grown += 1
	check(grown == 0, "%d tufts of grass in the Stone Forest" % grown)
	print("Wall tests ", ("failed: %d" % failed) if failed else "passed"); quit(1 if failed else 0)

## Walks the points; "" or where it got stuck.
func tread(way: Array) -> String:
	walker.position = way[0] + Vector3.UP * 0.3; walker.velocity = Vector3.ZERO
	for i in range(1, way.size()):
		var ok := false; var to: Vector3 = way[i]
		for t in int(Vector2(to.x - walker.position.x, to.z - walker.position.z).length() / 6.0 * 60.0 * 3.0) + 120:
			var d := Vector2(to.x - walker.position.x, to.z - walker.position.z); if d.length() < 0.7: ok = true; break
			var v := d.normalized() * 6.0; walker.velocity = Vector3(v.x, maxf(walker.velocity.y - 0.4, -14.0) if not walker.is_on_floor() else 0.0, v.y); walker.move_and_slide()
		var by := []; for k in walker.get_slide_collision_count(): var sc := walker.get_slide_collision(k); by.append("%s n%s at %s" % [sc.get_collider().get_parent().name, sc.get_normal().snapped(Vector3.ONE * 0.1), Gr_local(sc.get_position())])
		if not ok or absf(walker.position.y - to.y) > 1.6: return "stuck at %s on the way to point %d %s: %s" % [Gr_local(walker.position), i, Gr_local(to), by]
	return ""
func Gr_local(p: Vector3) -> Vector3: var f: Dictionary = load("res://scripts/world/landmarks.gd").frames.wall; var B: Basis = load("res://scripts/world/grounds.gd")._frame(f.p); return (B.inverse() * (p - Vector3(f.p.x, f.y, f.p.y))).snapped(Vector3.ONE * 0.1)
