extends "res://tools/valley_test.gd"
## godot --headless --fixed-fps 60 -s tools/sights_test.gd [-- part]
## The great sights and the outer sects on foot: every stair, bridge, gallery and gate walked both ways, every person, stone
## and training ground reached from the road, the lakes deep enough to swim in and shallow enough to leave.
## Parts (each stands alone, so two can run side by side): sights, sects, ground.
var L_: Script; var S_: Script; var Gr: Script; var part := ""

## A point of a place's own frame; y counted from its ground level.
func pt(k: String, x: float, z: float, y := INF) -> Vector3:
	var f: Dictionary = L_.frames[k]; var g: Vector2 = f.p + f.ax * x + f.az * z
	return Vector3(g.x, f.y + y if y != INF else terrain.h(g.x, g.y), g.y)
## Walk through [x, z, height or INF] in a place's frame; at each point with a height the feet must be there.
func route(k: String, label: String, pts: Array, back := true) -> void:
	for way in ([false, true] if back else [false]):
		var q := pts.duplicate(); if way: q.reverse()
		var a: Vector3 = pt(k, q[0][0], q[0][1], q[0][2]); walker.position = a + Vector3(0, 0.7, 0); walker.velocity = Vector3.ZERO; for i in 20: walker.velocity.y -= 0.4; walker.move_and_slide()
		var bad := ""
		for i in range(1, q.size()):
			var to := pt(k, q[i][0], q[i][1], q[i][2]); var there := false; var still := 0; var last := walker.position
			for f in int(80 + 14.0 * Vector2(to.x - walker.position.x, to.z - walker.position.z).length()):
				var d := Vector2(to.x - walker.position.x, to.z - walker.position.z); if d.length() < 0.55: there = true; break
				var v := d.normalized() * 7.0; walker.velocity = Vector3(v.x, maxf(walker.velocity.y - 0.4, -14.0) if not walker.is_on_floor() else 0.0, v.y); walker.move_and_slide()
				still = still + 1 if walker.position.distance_to(last) < 0.02 else 0; last = walker.position; if still > 40: break
			for f in 12: walker.velocity = Vector3(0, -6, 0); walker.move_and_slide()
			var off: float = walker.position.y - to.y
			if not there or (q[i][2] != INF and absf(off) > 0.6): bad = "stopped before point %d [%.1f, %.1f], at %s (%.1f m off, feet %+.1f)" % [i, q[i][0], q[i][1], local(k, walker.position), Vector2(to.x - walker.position.x, to.z - walker.position.z).length(), off] + "; " + touching(); break
		check(bad == "", "%s: %s%s%s" % [k, label, " (and back)" if way else "", "" if bad == "" else ": " + bad])
func local(k: String, p: Vector3) -> String: var f: Dictionary = L_.frames[k]; var q: Vector2 = L_.local(f, Vector2(p.x, p.z)); return "%.1f, %.1f" % [q.x, q.y]
func touching() -> String: return ", ".join(range(walker.get_slide_collision_count()).map(func(n): return "%s %s" % [walker.get_slide_collision(n).get_collider().get_parent().name, walker.get_slide_collision(n).get_normal().snapped(Vector3.ONE * 0.1)]))
## Can a person get next to this point from where the road comes in? (walked straight from a point known to be open)
func stands(k: String, what: String, p: Vector3) -> void:
	query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.05); var hits := space.intersect_shape(query); var floor_ := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p - Vector3.UP * 1.4, 1)); var wet: bool = terrain.water(p.x, p.z) > p.y
	check(hits.is_empty() and not floor_.is_empty() and absf(floor_.position.y - p.y) < 0.35 and not wet, "%s: %s stands free on a floor%s" % [k, what, "" if hits.is_empty() else " (in something)"] + ("" if not floor_.is_empty() else " (no floor)"))

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args(); part = args[0] if args.size() else ""
	terrain = load("res://scripts/world/terrain.gd"); var W = load("res://scripts/world/world.gd"); L_ = load("res://scripts/world/landmarks.gd"); S_ = load("res://scripts/world/sects.gd"); Gr = load("res://scripts/world/grounds.gd")
	world = W.new(); root.add_child(world); if not world.has_method("build"): push_error("world.gd does not compile"); quit(1); return
	await world.build(func(_p, _s): pass)
	await physics_frame; await physics_frame
	walker = load("res://scripts/actors/actor.gd").new(); walker.collision_layer = 2; walker.collision_mask = 1; walker.make_shape(); root.add_child(walker)
	query.collision_mask = 1; query.shape = walker.get_child(0).shape; space = root.world_3d.direct_space_state
	if part in ["", "sights"]: sights()
	if part in ["", "sects"]: sects()
	if part in ["", "ground"]: ground()
	print("Sights tests %s " % part, ("failed: %d" % failed) if failed else "passed"); quit(1 if failed else 0)

func sights() -> void:
	print("the Hanging Cloud Monastery")
	route("hanging", "the valley, under the gate and up the great stair", [[0, 48, INF], [0, 20, INF], [0, -19, INF], [0, -36.4, 9.0]])
	route("hanging", "gate ledge, up onto the tower's porch", [[0, -36.4, 9.0], [3.0, -38.6, 9.0], [1.6, -39.3, 9.0], [0, -42.6, 10.0]])
	route("hanging", "right gallery to the hall of sutras", [[8, -38.2, 9.0], [17, -42.0, 9.0], [18.6, -43.55, 9.0], [33.6, -45.4, 17.0], [42, -45.6, 17.0], [42, -50.2, INF]])
	route("hanging", "left galleries to the monks' cells", [[-8, -38.2, 9.0], [-17, -42.0, 9.0], [-18.6, -43.55, 9.0], [-27.6, -44.6, 14.4], [-30.2, -44.95, 14.4], [-39.6, -47.1, 20.0], [-44, -53.5, 20.0], [-45, -58.6, 20.0]])
	route("hanging", "the crack up to the crown", [[-44, -53.5, 20.0], [-40.6, -57.3, 20.0], [-39.6, -57.5, 20.0], [-14.6, -63.05, 37.0], [-8, -60, 37.0], [1, -58.8, 37.0]])
	route("hanging", "the bell court", [[0, 10, INF], [12, -14, INF], [19, -19, INF]])
	print("the Dragon-Spine Terraces"); var stair := [[0, 48, INF], [0, 14, INF]]; var a0: float = L_.spine(0); var r0: float = L_.contour(a0, 0) + 7.5; stair.append([L_.HILL.x + sin(a0) * r0, L_.HILL.y + cos(a0) * r0, INF])
	for i in L_.STEPS: var a: float = L_.spine(i); var r: float = L_.contour(a, i) - 0.2; stair.append([L_.HILL.x + sin(a) * r, L_.HILL.y + cos(a) * r, (i + 1) * L_.STEP_H])
	stair.append([0, L_.HILL.y, L_.STEPS * L_.STEP_H]); route("terraces", "up the dragon's back to the Rain-Listening Pavilion", stair)
	for q in [[5, 0.42], [10, -0.44], [12, 0.9]]:   # off the stair and along a paddy, on the side the next flight turns away from
		var i: int = q[0]; var y: float = (i + 1) * L_.STEP_H; var along := []; var a1: float = L_.spine(i); for j in 15: var a: float = lerpf(a1, q[1], j / 14.0); var r: float = L_.contour(a, i) - (1.5 if absf(a - a1) * float(L_.contour(a, i)) > 2.1 else 0.3); along.append([L_.HILL.x + sin(a) * r, L_.HILL.y + cos(a) * r, y])
		route("terraces", "along terrace %d from the stair" % (i + 1), along)
	var steep := 0.0; for i in range(1, L_.STEPS): var p: Vector2 = Vector2.from_angle(PI * 0.5 - float(L_.spine(i))) * float(L_.contour(L_.spine(i), i)); var q: Vector2 = Vector2.from_angle(PI * 0.5 - float(L_.spine(i - 1))) * float(L_.contour(L_.spine(i - 1), i - 1)); steep = maxf(steep, rad_to_deg(atan(L_.STEP_H / (p.distance_to(q) - 0.94))))
	check(steep < 44.0, "terraces: the steepest flight climbs at %.0f degrees" % steep); print("the Stone Forest")
	route("spires", "in under the stone that never fell", [[0, 52, INF], [0, 34, INF], [0, 26, INF], [0, 0, INF]])
	route("spires", "out at the back to the road", [[0, 0, INF], [0, -22, INF], [-2, -30, INF]])
	route("spires", "to the poles", [[0, 0, INF], [21.6, 0, INF]])
	var m: Vector3 = L_.MESA; var climb := [[-18, 9, INF], [-26, 11, INF], [m.x + cos(-0.35 + 0.42) * (m.z + 1.3), m.y + sin(-0.35 + 0.42) * (m.z + 1.3), INF]]
	var up: float = terrain.h(pt("spires", m.x, m.y).x, pt("spires", m.x, m.y).z) - L_.frames.spires.y
	for i in 10: var a := -0.35 - 4.7 * (i / 9.0 if i < 9 else 0.965); climb.append([m.x + cos(a) * (m.z + 1.25), m.y + sin(a) * (m.z + 1.25), up + 14.0 * minf(1.0, i / 9.0 / 0.93)])
	climb.append([m.x + cos(-5.05) * (m.z - 1.2), m.y + sin(-5.05) * (m.z - 1.2), up + 14.0]); route("spires", "round the rock to its top", climb)
	route("spires", "over the plank bridge", [[m.x - 4.3, m.y + 1.77, up + 14.0], [m.x - 14.4, m.y + 5.93, up + 14.0]])
	print("the Moonlit Pagoda Lake")
	route("pagoda", "over the moon bridge to the pagoda", [[0, 48, INF], [0, 20, INF], [4.2, -23.6, INF], [7.3, -53.4, INF], [7.0, -55.0, INF], [5.0, -56.8, INF], [8, -58.6, INF], [8, -62.6, 1.13]])
	route("pagoda", "nine turns to the Moonlit Islet", zig("pagoda"))
	route("pagoda", "along the covered bridge and ashore", [[7.3, -54.6, INF], [18, -59.0, INF], [21.4, -62.4, INF], [52.6, -46.6, INF], [54.6, -39.9, INF], [61.6, -38.9, INF], [63.2, -40.5, INF]])
	var f: Dictionary = L_.frames.pagoda; var reach := 4.0; var st := Vector2(0.94, 0.34).normalized(); while L_.shore("pagoda", 63.6 + st.x * reach, -40.4 + st.y * reach) < 2.8 and reach < 70.0: reach += 0.5
	route("pagoda", "from the kiosk to the far shore", [[62.6, -40.8, INF], [63.6 + st.x * (reach + 3.0), -40.4 + st.y * (reach + 3.0), INF]])
	print("the lakes")
	for k in ["pagoda", "demonic"]:
		var level: float = L_.lakes.filter(func(l): return l.kind == k)[0].y; var deep := 0.0; var out := 0; var tries := 0; var wet := 0; var no := []
		for i in 1500:
			var q := Vector2.from_angle(i * 2.39996) * sqrt(i / 1500.0); q = Vector2(q.x * 98.0, q.y * 60.0 - 50.0) if k == "pagoda" else Vector2(q.x * 34.0, q.y * 34.0 - 12.0); var g := pt(k, q.x, q.y); if g.y < level: wet += 1; deep = maxf(deep, level - g.y)
		check(deep > 2.5, "%s: %.1f m deep, %d%% of it water" % [k, deep, wet / 15.0])
		var rims := []   # the outer shore from the middle, and each island's own
		for i in 48:
			var e := Vector2.from_angle(i * TAU / 48.0); var c2 := Vector2(0, -50) if k == "pagoda" else Vector2(0, -12); var r := 125.0
			if k == "demonic": e = Vector2.from_angle(PI * 0.5 + (i - 23.5) / 24.0 * 0.24)   # the petals of the lotus wall it in; the way out is the front
			while r > 4.0 and L_.shore(k, c2.x + e.x * r, c2.y + e.y * r) > 0.0: r -= 0.25
			rims.append([c2 + e * r, e, "shore", 2.6])
		for isle: Vector3 in (L_.LAKE_ISLES if k == "pagoda" else S_.ABYSS_ISLES):
			for i in 16: var e := Vector2.from_angle(i * TAU / 16.0); rims.append([Vector2(isle.x, isle.y) + e * isle.z, -e, "island", 1.4])   # onto the strand; a rail may follow, and that is jumped
		for q in rims:   # from two metres out in the water, straight ashore: does the bottom come up gently enough to wade out?
			tries += 1; var p: Vector2 = q[0] - q[1] * 2.0; var o: Vector2 = q[0] + q[1] * float(q[3]); var from := pt(k, p.x, p.y); var to := pt(k, o.x, o.y); walker.position = from + Vector3(0, 0.3, 0); walker.velocity = Vector3.ZERO; var done := false
			for j in 200:
				var d := Vector2(to.x - walker.position.x, to.z - walker.position.z); if d.length() < 0.8: done = true; break
				walker.velocity = Vector3(d.normalized().x * 4.0, maxf(walker.velocity.y - 0.4, -10.0) if not walker.is_on_floor() else -0.5, d.normalized().y * 4.0); walker.move_and_slide()
			if done: out += 1
			else: no.append("%s %s by %s; %.1f m to go, feet %.2f, ground there %.2f, water %.2f" % [q[2], local(k, walker.position), touching(), Vector2(to.x - walker.position.x, to.z - walker.position.z).length(), walker.position.y, to.y, level])
		check(out >= tries * (0.85 if k == "pagoda" else 0.6), "%s: you can wade out in %d of %d places" % [k, out, tries]); for n in no: print("      not at ", n)
func zig(k: String) -> Array:   # the corners of the nine-turn bridge, as Landmarks.zigzag lays them
	var a := Vector2(-18.0, -17.0); var z := Vector2(-40.4, -33.6); var out := [[-14, -13, INF], [a.x, a.y, INF]]; var dir := (z - a).normalized(); var side := Vector2(dir.y, -dir.x)
	for i in 9: var p := a.lerp(z, (i + 1.0) / 10.0) + side * 2.6 * (1.0 if i % 2 == 0 else -1.0) * (0.6 if i in [0, 8] else 1.0); out.append([p.x, p.y, 0.05])
	out.append([z.x, z.y, 0.05]); out.append([-46, -40, INF]); return out

func sects() -> void:
	print("every sect from the valley to its people")
	for k in ["righteous", "demonic", "beast"]:
		var pl: Dictionary = S_.PLAN[k]; stands(k, "the master", pt(k, pl.master.x, pl.master.z, pl.master.y))
		for j in pl.folk.size(): stands(k, "disciple %d" % j, pt(k, pl.folk[j].x, pl.folk[j].y, 0.08))
	for key in world.npc_spots:
		if not ("_master" in str(key) or "pathdisc" in str(key)): continue
		var s = world.npc_spots[key]; var p: Vector3 = s.origin if s is Transform3D else s; var k: String = str(key).get_slice("_", 0) if "_master" in str(key) else str(key).get_slice("_", 1); stands(k, "%s, as placed" % key, p)
	for pk in world.pickups:
		if is_instance_valid(pk) and pk.kind == "waystone": for k in ["righteous", "demonic", "beast"]: if pk.global_position.distance_to(pt(k, S_.PLAN[k].way.x, S_.PLAN[k].way.y)) < 2.0: check(true, "%s: its waystone stands at the gate" % k)
	route("righteous", "the way of the virtues to the scales", [[0, 60, INF], [0, 44, INF], [0, 12, INF]])
	route("righteous", "both terraces to the master and the hall", [[4.5, 1, INF], [0, -8.4, INF], [0, -14.2, 1.6], [0, -18.9, 3.2], [1.4, -20.6, 3.2], [2.6, -25.4, 4.0]])
	route("righteous", "to the terrace", [[-9, 4, INF], [-25, 3, INF]]); route("righteous", "to the ring", [[9, 4, INF], [25, 3, INF]])
	route("righteous", "round the hall to the tower of light", [[24, -8, INF], [24.5, -40, INF], [6, -42.5, INF]])
	route("demonic", "under the gate and over the water to the pavilion", [[0, 62, INF], [0, 41, INF], [0.4, 26, INF], [1.6, -10.4, 0.06], [3.6, -11.6, 0.06]])
	route("demonic", "over the small bridge to the terrace", [[1.6, -10.0, INF], [-5.6, -14.6, INF], [-14.0, -7.5, INF], [-20, -2.5, INF]])
	route("demonic", "to the ring", [[0, 33, INF], [21, 28, INF]])
	route("beast", "through the ribs to the fire", [[0, 62, INF], [0, 50, INF], [0, 24, INF], [0, 9.4, INF]])
	route("beast", "to Old Hu on his rock", [[7, 2, INF], [0, -1.6, INF], [0, -6.6, 1.22], [0, -9.0, 1.22]])
	route("beast", "into the mouth of the den", [[8, -8, INF], [7.0, -14.6, INF], [0, -16.9, INF], [0, -33, INF]])
	route("beast", "to the terrace", [[-7, 4, INF], [-22, -1, INF]]); route("beast", "to the ring", [[7, 7, INF], [22, 10, INF]])
	route("fang", "through the gate to the pit", [[0, 62, INF], [0, 45, INF], [0, 30, INF], [0, 19.4, INF], [0, 8, INF]])
	route("fang", "round the pit to the longhouse", [[0, 25, INF], [13, 18, INF], [13, -4, INF], [0, -11.6, INF], [0, -17.2, 0.9]])
	route("fang", "to the forge", [[-13, 0, INF], [-19.6, -12.5, INF]]); route("fang", "to the cages and the chest", [[13, -4, INF], [18, -2.0, INF], [21.4, -3, INF], [21, -12, INF]])
	route("blood", "through the moon to the basin", [[0, 62, INF], [0, 41, INF], [0, 20.5, INF], [0, 8, INF]])
	for s in [-1.0, 1.0]: route("blood", "up the %s stair to the hall over the river" % ("left" if s < 0 else "right"), [[s * 13, 20, INF], [s * 13.4, -2, INF], [s * 8.4, -10.2, INF], [s * 8.4, -18.6, 3.6], [s * 1.5, -18.9, 3.6]])
	route("blood", "under the hall, up the river", [[5, -8, INF], [0, -13, INF], [0, -31, INF]]); route("blood", "to the chest", [[13.4, -2, INF], [17, -4, INF]])

func ground() -> void:
	print("roads and foes"); var n := 0; var wet := 0
	for p in terrain.paths:
		for i in p.size(): n += 1; if terrain.h(p[i].x, p[i].y) < terrain.water(p[i].x, p[i].y) and terrain.water(p[i].x, p[i].y) > 0.0: wet += 1
	check(wet == 0, "%d points of road, %d under a lake" % [n, wet])
	for q in [["fang", [[0, 28], [20, 30], [-14, 6], [14, 6], [0, -8], [-8, 30], [22, 8]]], ["blood", [[0, 28], [18, 2], [-18, 0], [-10, 32], [12, 26], [14, -10], [-14, -10]]]]:   # foes walk straight at you: from the places they rise to the middle of the court
		var k: String = q[0]; var got := 0
		for s in q[1]:
			walker.position = pt(k, s[0], s[1]) + Vector3(0, 0.7, 0); walker.velocity = Vector3.ZERO; var to := pt(k, 13.0 if s[0] >= 0 else -13.0, 21.0)
			for j in 500:
				var d := Vector2(to.x - walker.position.x, to.z - walker.position.z); if d.length() < 1.2: got += 1; break
				walker.velocity = Vector3(d.normalized().x * 6.0, maxf(walker.velocity.y - 0.4, -12.0) if not walker.is_on_floor() else 0.0, d.normalized().y * 6.0); walker.move_and_slide()
		check(got >= q[1].size() - 1, "%s: foes reach the open court from %d of %d places" % [k, got, q[1].size()])
	var D = load("res://scripts/core/director.gd"); var W = load("res://scripts/world/world.gd")
	for z in world.spawn_zones:
		if not (str(z.id) in ["bloodsect", "fangsect"]): continue
		var ok := 0; var shut := 0
		for i in 400:
			var x: float = z.pos.x + cos(i * 2.39996) * z.r * sqrt((i + 0.5) / 400.0); var y: float = z.pos.y + sin(i * 2.39996) * z.r * sqrt((i + 0.5) / 400.0); if W.is_bare(x, y) or D.walled(world, x, y): continue
			ok += 1; if not open_at(Vector3(x, terrain.h(x, y) + 0.6, y)): shut += 1
		check(shut <= ok * 0.03, "%s: of %d places foes may rise, %d are inside something" % [z.id, ok, shut])
