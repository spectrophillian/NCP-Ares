extends SceneTree
## godot --headless --fixed-fps 60 -s tools/valley_test.gd   (the remake is the default; -- valley_classic is the original)
## Walks a body with the player's shape through the inner valley's places and checks that people, chests, arrays and
## foes' grounds stay reachable. No save is read or written.
var failed := 0
var walker: CharacterBody3D
var world
var terrain: GDScript   # loaded late: the autoloads the scripts name do not exist while this one compiles
var space: PhysicsDirectSpaceState3D
var query := PhysicsShapeQueryParameters3D.new()

func check(ok: bool, message: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + message)
	if not ok: failed += 1

func _init() -> void:
	await process_frame
	terrain = load("res://scripts/world/terrain.gd")
	world = load("res://scripts/world/world.gd").new(); root.add_child(world)
	if not world.has_method("build"): push_error("world.gd does not compile"); quit(1); return
	await world.build(func(_p, _s): pass)
	load("res://scripts/world/isles.gd")._build(world, 6)
	await physics_frame; await physics_frame
	walker = load("res://scripts/actors/actor.gd").new(); walker.collision_layer = 2; walker.collision_mask = 1; walker.make_shape(); root.add_child(walker)
	query.collision_mask = 1; query.shape = walker.get_child(0).shape; space = root.world_3d.direct_space_state
	var S := Vector3(terrain.SUMMIT.x, terrain.SUMMIT_H + 0.1, terrain.SUMMIT.y); var H := Vector3(terrain.SHRINE.x, terrain.SHRINE_H, terrain.SHRINE.y)
	var c: Vector3 = load("res://scripts/world/isles.gd").spot(6); var hc: Vector3 = load("res://scripts/world/isles.gd").hunt_spot(6); var t := Vector3(120, 96, -150)
	var gn := Vector3(cos(-1.6447), 0, sin(-1.6447)); var ge := Vector3(cos(0.0831), 0, sin(0.0831))
	print("routes")
	await walk("summit: east stair to the middle", S + ge * 40.0, [S + ge * 26.0, S + Vector3(4, 0, 0)])
	await walk("summit: middle through the north gate to the lookout", S, [S + gn * 26.0, S + gn * 38.0])
	await walk("summit: middle to the hall's door", S + Vector3(5, 0, 5), [S + Vector3(5, 0, 17), S + Vector3(0, 0, 24), S + Vector3(0, 0, 30.5)])
	await walk("summit: from the snow onto the court", S + Vector3(-39, 0.6, 2.0), [S + Vector3(-32.5, 0, 2.0)])
	await walk("summit: once round the circle", S + Vector3(20, 0, 0), ring(S, 20.0, 16))
	await walk("frost stairs, from the valley to the summit", Vector3.INF, [])
	var ty := 0.0
	await walk("tea: west steps to the counter", over(17.0, 77.0), [Vector3(24.5, ty, 77.0), Vector3(27.5, ty, 75.4), Vector3(30.0, ty, 74.9)])
	await walk("tea: garden steps to the counter", over(30.0, 87.5), [Vector3(30, ty, 80.0), Vector3(30.6, ty, 75.0)])
	await walk("tea: round the terrace", over(30.0, 87.5), [Vector3(30, ty, 80.2), Vector3(36.6, ty, 80.1), Vector3(36.6, ty, 70.0), Vector3(23.4, ty, 70.0), Vector3(23.4, ty, 76.0)])
	var rd := Vector3(-33, 0, -25).normalized()
	await walk("shrine: road, gate, altar", over(H.x + rd.x * 38.0, H.z + rd.z * 38.0), [H + rd * 20.0, H + rd * 9.0])
	await walk("shrine: round the altar", H + Vector3(7.5, 0.3, 2), ring(H + Vector3(0, 0, 2), 7.5, 12))
	await walk("shrine: into the temple, before the idol", H + Vector3(3, 0.3, -6), [H + TEMPLE + F(0, 6.0), H + TEMPLE + F(1.6, 1.4)])
	await walk("shrine: altar to the chest", H + Vector3(5, 0.3, 6), [H + Vector3(8.4, 0, 11)])
	await walk("shrine: out by the south-east road", H + Vector3(12, 0.3, 9), [H + Vector3(18.5, 0, 25), H + Vector3(22.5, 0, 31)])
	await walk("shrine: road to the font", H + rd * 24.0, [H + Vector3(-11, 0, -24.7)])
	await walk("isles: hall to the hunting isle", c + Vector3(-4, 0.2, -7), [c + Vector3(-4, 0, 0), c + Vector3(12, 0, 0), c + Vector3(20.5, 0, 0), hc + Vector3(-18, 0, 0), hc + Vector3(-6, 0, 0)])
	await walk("isles: back over the bridge", hc + Vector3(-6, 0.2, 0), [hc + Vector3(-18, 0, 0), c + Vector3(20.5, 0, 0), c + Vector3(12, 0, 0)])
	await walk("isles: over the bridge along its railing", c + Vector3(19, 0.2, 0), [c + Vector3(23, 0, 1.7), hc + Vector3(-21, 0, 1.7), hc + Vector3(-17, 0, 0)])
	await walk("isles: up to the retreat's door", c + Vector3(-4, 0.2, -5), [c + Vector3(-4, 0, -11.4)])
	await walk("isles: into the pavilion", c + Vector3(3, 0.2, 6), [c + Vector3(3, 0, 13.6)])
	await walk("isles: array to the training ring", c + Vector3(8, 0.3, -4), [c + Vector3(-4, 0, 1), c + Vector3(-10, 0, 6)])
	await walk("isles: across the hunting court", hc + Vector3(-12, 0.2, 0), [hc, hc + Vector3(6, 0, 8), hc + Vector3(-4, 0, 11)])
	await walk("terrace: across the array to the chest", t + Vector3(-8, 0.3, -2), [t + Vector3(0, 0, 2), t + Vector3(0, 0, 5.4)])

	print("people, chests, stones, herbs")
	var near := [S, H, c, hc, t, Vector3(30, 0, 77)]
	for key in world.npc_spots:
		var o = world.npc_spots[key]; var p: Vector3 = o.origin if o is Transform3D else o
		if close(p, near): spot("person %s" % key, p)
	for pk in world.pickups:
		if is_instance_valid(pk) and close(pk.global_position, near):
			var clear := 0; var p: Vector3 = pk.global_position   # stand beside it: at least a third of the ways up to it must be open
			for i in 12: if open_at(p + Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)) * 1.4): clear += 1
			check(clear >= 4, "%s %s at %s: open from %d of 12 sides" % [pk.kind, pk.herb if "herb" in pk else "", p.snapped(Vector3.ONE * 0.1), clear])
	for a in world.arrays:
		var p: Vector3 = a.pos if "pos" in a else a.p
		if close(p, near): spot("array %s" % a.name, p)
	print("foes' grounds")
	for z in world.spawn_zones:
		var p: Vector3 = z.pos if z.pos is Vector3 else Vector3(z.pos.x, z.get("y", terrain.h(z.pos.x, z.pos.y)), z.pos.y)
		if not close(p, near): continue
		var ok := 0; var n := 0; var r: float = z.r
		for i in 60:
			var q := p + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * r * sqrt((i + 0.5) / 60.0); n += 1
			if open_at(q): ok += 1
		check(ok > n * 0.6, "%s: %d of %d spots open" % [z.get("name", z.get("id", "zone")), ok, n])
	print("Inner valley tests ", ("failed: %d" % failed) if failed else "passed")
	quit(1 if failed else 0)

const TEMPLE := Vector3(8.0, 1.0, -15.0)
func F(x: float, z: float) -> Vector3: return Basis(Vector3.UP, -0.44) * Vector3(x, 0, z)
func over(x: float, z: float) -> Vector3: return Vector3(x, terrain.h(x, z) + 0.4, z)
func close(p: Vector3, near: Array) -> bool:
	for q: Vector3 in near: if Vector2(p.x - q.x, p.z - q.z).length() < 42.0 and (q.y == 0.0 or absf(p.y - q.y) < 25.0): return true
	return false
func ring(o: Vector3, r: float, n: int) -> Array:
	var out := []; for i in n + 1: out.append(o + Vector3(cos(i * TAU / n), 0, sin(i * TAU / n)) * r)
	return out
## Ground under p that a body can stand on.
func open_at(p: Vector3) -> bool:
	var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p - Vector3.UP * 2.5, 1))
	if g.is_empty(): return false
	query.transform = Transform3D(Basis.IDENTITY, g.position + Vector3.UP * 0.97); return space.intersect_shape(query).is_empty()
func spot(what: String, p: Vector3) -> void:
	query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.0); var hit := space.intersect_shape(query)
	var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p - Vector3.UP * 0.8, 1))
	check(hit.is_empty() and not g.is_empty(), "%s at %s%s%s" % [what, p.snapped(Vector3.ONE * 0.1), "" if hit.is_empty() else ", blocked by %s" % hit[0].collider.get_path(), ", no floor" if g.is_empty() else ""])

func walk(route: String, start: Vector3, stops: Array) -> void:
	if start == Vector3.INF: return   # tools/frost_walk.gd climbs these
	walker.position = start; walker.velocity = Vector3.ZERO
	for i in 12: walker.velocity = Vector3(0, -4, 0); walker.move_and_slide()
	for s: Vector3 in stops:
		var d := Vector2(s.x, s.z); var frames := int(Vector2(walker.position.x, walker.position.z).distance_to(d) / 7.0 * 60.0) + 120
		for f in frames:   # the world stands still, so nothing waits for a frame
			var delta := d - Vector2(walker.position.x, walker.position.z)
			if delta.length() < 0.2: break
			var v := delta.normalized() * 7.0; walker.velocity = Vector3(v.x, maxf(walker.velocity.y - 0.4, -12.0) if not walker.is_on_floor() else -3.0, v.y); walker.move_and_slide()
		if Vector2(walker.position.x, walker.position.z).distance_to(d) > 0.3:
			var what := ""
			for i in walker.get_slide_collision_count(): what += " %s" % walker.get_slide_collision(i).get_normal().snapped(Vector3.ONE * 0.1)
			check(false, "%s: stuck at %s on the way to %s, normals%s" % [route, walker.position.snapped(Vector3.ONE * 0.1), s.snapped(Vector3.ONE * 0.1), what]); return
	check(walker.is_on_floor() or walker.test_move(walker.transform, Vector3(0, -0.3, 0)), "%s: ends at %s" % [route, walker.position.snapped(Vector3.ONE * 0.1)])
