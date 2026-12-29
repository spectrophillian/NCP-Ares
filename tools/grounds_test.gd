extends "res://tools/valley_test.gd"
## godot --headless --fixed-fps 60 -s tools/grounds_test.gd
## Every cultivation array and training ring of the world: one kind per landmark, none lumped together, none stronger than
## its realm's own grounds, a floor to stand on, a way in on foot, and room left for foes, herbs and people around them.
func _init() -> void:
	await process_frame
	terrain = load("res://scripts/world/terrain.gd"); var W = load("res://scripts/world/world.gd"); var Gr = load("res://scripts/world/grounds.gd"); var Is = load("res://scripts/world/isles.gd"); var Ti = load("res://scripts/core/tiers.gd")
	world = W.new(); root.add_child(world); if not world.has_method("build"): push_error("world.gd does not compile"); quit(1); return
	await world.build(func(_p, _s): pass)
	var fixed: int = world.arrays.size() + world.train_zones.size()
	for r in Is.LASTING: Is._build(world, r)
	for t in range(Is.FIRST, Is.FIRST + 12): if Is.on_ground(t): Is._build(world, t)   # a step's grounds at every sight of the outer lands
	await physics_frame; await physics_frame
	walker = load("res://scripts/actors/actor.gd").new(); walker.collision_layer = 2; walker.collision_mask = 1; walker.make_shape(); root.add_child(walker)
	query.collision_mask = 1; query.shape = walker.get_child(0).shape; space = root.world_3d.direct_space_state
	var G = root.get_node("G"); var all := []
	var moving: Array = Is.live.values().map(func(d): return d.arr) + Is.live.values().map(func(d): return d.tz)   # the isles' and the sights' own
	for a in world.arrays: all.append([a, false])
	for t in world.train_zones: all.append([t, true])
	print("one ground to a landmark: %d fixed grounds" % fixed)
	for id in Gr.spots:
		var here := all.filter(func(q): return not q[0] in moving and Vector2(q[0].pos.x, q[0].pos.z).distance_to(Gr.spots[id]) < 40.0)
		check(here.size() == 1 and Gr.QI.has(id) != Gr.BODY.has(id), "%s: %s" % [id, ", ".join(here.map(func(q): return ("training " if q[1] else "cultivation ") + q[0].name))])
	print("apart from each other")
	var tight := 0; var least := INF; var pair := ""
	for i in all.size():
		for j in i:
			var gap: float = (all[i][0].pos as Vector3).distance_to(all[j][0].pos) - all[i][0].r - all[j][0].r
			if gap < least: least = gap; pair = "%s / %s" % [all[i][0].name, all[j][0].name]
			if gap < 3.0: tight += 1; print("    %.1f m between %s and %s" % [gap, all[i][0].name, all[j][0].name])
	check(tight == 0, "closest two: %.1f m, %s" % [least, pair])
	print("strength, floor, way in")   # the crown of the terraces and the islet have one way in, by stair and by bridge: tools/sights_test.gd walks those
	for q in all:
		var z: Dictionary = q[0]; var p: Vector3 = z.pos; var first: float = Ti.mult(z.step, q[1]); var next: float = Ti.mult(z.step + 1, q[1])
		if z.mult < first or z.mult >= next or z.step != Ti.of(z.req, q[1]) or z.at / 9 != z.req or (z.has("path") and z.mult != first): check(false, "%s gives x%s from stage %d, its step goes from x%s to x%s" % [z.name, z.mult, z.at, first, next])
		var stand := 0
		for i in 40: if open_at(p + Vector3(cos(i * 2.4), 0.3, sin(i * 2.4)) * float(z.r) * 0.95 * sqrt((i + 0.5) / 40.0) * Vector3(1, 0, 1) + Vector3(0, 0.6, 0)): stand += 1
		var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p - Vector3.UP * 1.5, 1)); var ways := 0; var h := float(terrain.h(p.x, p.z))
		var flying: bool = p.y - h > 5.0
		for k in (0 if flying else 12): if await reach(p, k * TAU / 12.0, float(z.r) + 9.0): ways += 1
		var pole: bool = z.name == "Plum Blossom Poles"
		check(not g.is_empty() and (absf(g.position.y - p.y) < 0.45 or pole) and stand >= (18 if pole else 28) and (flying or ways >= 3 or z.name in ["Rain-Listening Pavilion", "Moonlit Islet"]), "%-28s floor %s, %d of 40 spots free, %s" % [z.name, "none" if g.is_empty() else "%+.2f" % (g.position.y - p.y), stand, "in the air" if flying else "%d of 12 ways in" % ways])
	for body: bool in [false, true]:   # no two open grounds alike, and a later one always stronger
		var open := all.filter(func(q): return q[1] == body and not q[0].has("path")).map(func(q): return q[0]); open.sort_custom(func(x, y): return x.at < y.at); var alike := 0
		for i in range(1, open.size()): if open[i].mult <= open[i - 1].mult or open[i].at <= open[i - 1].at: alike += 1; print("    %s x%s and %s x%s" % [open[i - 1].name, open[i - 1].mult, open[i].name, open[i].mult])
		var listed := 0; for row: Array in Ti.SHARED[body]: for q: Array in row: if q[0] != "" and open.any(func(z): return z.name == q[0] and z.mult == q[1]): listed += 1
		var named := 0; for row: Array in Ti.SHARED[body]: for q: Array in row: if q[0] != "": named += 1
		check(alike == 0 and listed == named, "%d open %s grounds, every one with a strength of its own: %s" % [open.size(), "training" if body else "qi", ", ".join(open.map(func(z): return "%s" % z.mult))])
	print("ways to the ones that are not on open ground")
	var o: Vector2
	o = Gr.spots.red; await walk("red lantern: under the name board onto the stage", over(o.x + 14.0, o.y), [Vector3(o.x + 10.4, 0, o.y), Vector3(o.x, 0, o.y)])
	o = Gr.spots.tea; await walk("tea house: garden to the steeping garden", over(30.4, 86.0), [Vector3(29.2, 0, 92.0), Vector3(o.x, 0, o.y)])
	print("people, chests, stones, herbs, all over the world"); var bad := 0; var n := 0
	for pk in world.pickups:
		if not is_instance_valid(pk): continue
		var clear := 0; var p: Vector3 = pk.global_position; n += 1
		for i in 12: if open_at(p + Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)) * 1.6): clear += 1
		if clear < 4: bad += 1; print("    %s %s at %s: open from %d of 12 sides" % [pk.kind, pk.herb if "herb" in pk else "", p.snapped(Vector3.ONE * 0.1), clear])
	check(bad == 0, "%d of %d chests, stones and herbs can be walked up to" % [n - bad, n])
	for key in world.npc_spots:
		var s = world.npc_spots[key]; var p: Vector3 = s.origin if s is Transform3D else s
		query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.1); if not space.intersect_shape(query).is_empty(): check(false, "person %s at %s stands in something" % [key, p.snapped(Vector3.ONE * 0.1)])
	print("room for foes"); var least_room := 1.0; var worst := ""
	for z in world.spawn_zones:
		if z.has("y"): continue
		var ok := 0; var m := 0
		for i in 200:
			var x: float = z.pos.x + cos(i * 2.39996) * z.r * sqrt((i + 0.5) / 200.0) * 2.0; var y: float = z.pos.y + sin(i * 2.39996) * z.r * sqrt((i + 0.5) / 200.0) * 2.0; m += 1   # the director looks up to three times as far out when the middle is off limits
			if terrain.h(x, y) < 1.0 or W.is_bare(x, y): continue
			var shut := false
			for q in all: if not q[0] in moving and Vector2(x - q[0].pos.x, y - q[0].pos.z).length() < q[0].r + q[0].get("near", 32.0): shut = true; break
			if not shut: ok += 1
		var part := float(ok) / m; if part < least_room: least_room = part; worst = str(z.get("name", z.id))
		if part < 0.3: print("    %s: %d%% of its ground" % [z.get("name", z.id), part * 100.0])
	check(least_room > 0.08, "every hunting ground has room; least: %s, %d%%" % [worst, least_room * 100.0])
	print("Grounds tests ", ("failed: %d" % failed) if failed else "passed"); quit(1 if failed else 0)

## Walk straight in from `far` metres out at angle a; true when the middle (or the ring's inside) is reached.
func reach(p: Vector3, a: float, far: float) -> bool:
	walker.position = over(p.x + cos(a) * far, p.z + sin(a) * far) + Vector3(0, 0.6, 0); walker.velocity = Vector3.ZERO
	if not open_at(walker.position): return false
	var d := Vector2(p.x, p.z)
	for f in 420:
		var delta := d - Vector2(walker.position.x, walker.position.z)
		if delta.length() < 1.6: return true
		var v := delta.normalized() * 7.0; walker.velocity = Vector3(v.x, maxf(walker.velocity.y - 0.4, -12.0) if not walker.is_on_floor() else -3.0, v.y); walker.move_and_slide()
	return false
