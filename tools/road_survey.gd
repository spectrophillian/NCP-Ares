extends SceneTree
## godot --headless -s tools/road_survey.gd -- OUTDIR
## What tools/plan_roads.py needs to lay the roads: the land's heights, everything a road may not run into, the places to reach.
func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]; var Ter = load("res://scripts/world/terrain.gd"); var W = load("res://scripts/world/world.gd")
	var world = W.new(); root.add_child(world); await world.build(func(_p, _s): pass)
	await physics_frame; await physics_frame
	var f := FileAccess.open(out + "/heights.f32", FileAccess.WRITE); f.store_buffer((Ter.heights as PackedFloat32Array).to_byte_array()); f.close()
	var N: int = Ter.N; var n := (N - 1) / 2; var block := PackedByteArray(); block.resize(n * n); var space := root.world_3d.direct_space_state
	var q := PhysicsShapeQueryParameters3D.new(); var ball := SphereShape3D.new(); ball.radius = 2.4; q.shape = ball; q.collision_mask = 1
	# the land itself, wild trees and the stone forest make way for a road, everything else does not
	var free := []; for b in world.find_children("*", "StaticBody3D", true, false):
		var p: Node = b
		while p and p != world:
			if p == world.flora or p.name.begins_with("Terrain") or "spires" in String(p.name).to_lower(): free.append(b.get_rid()); break
			p = p.get_parent()
	q.exclude = free
	var low := PhysicsShapeQueryParameters3D.new(); var slab := BoxShape3D.new(); slab.size = Vector3(4.0, 1.2, 4.0); low.shape = slab; low.collision_mask = 1; low.exclude = free   # and what is only knee-high
	var Do = load("res://scripts/world/domains.gd"); var land := PackedByteArray(); land.resize(n * n)
	for z in n: for x in n:
		var wx: float = -Ter.HALF + (x + 0.5) * 4.0; var wz: float = -Ter.HALF + (z + 0.5) * 4.0; var v := 0
		if Do.land_at(wx, wz, 0.45) != "": land[z * n + x] = 1
		elif Vector2(wx, wz).length() > 810.0: continue   # no road goes there
		if Ter.water(wx, wz) > Ter.WATER + 0.01: v = 1
		q.transform = Transform3D(Basis.IDENTITY, Vector3(wx, Ter.h(wx, wz) + 2.65, wz)); low.transform = Transform3D(Basis.IDENTITY, Vector3(wx, Ter.h(wx, wz) + 1.1, wz))
		if not space.intersect_shape(q, 1).is_empty() or not space.intersect_shape(low, 1).is_empty(): v = 2
		block[z * n + x] = v
	f = FileAccess.open(out + "/block.u8", FileAccess.WRITE); f.store_buffer(block); f.close()
	f = FileAccess.open(out + "/land.u8", FileAccess.WRITE); f.store_buffer(land); f.close()
	var Gr = load("res://scripts/world/grounds.gd"); var Vi = load("res://scripts/world/vistas.gd"); var L = load("res://scripts/world/landmarks.gd"); var places := {grounds = {}, vistas = {}, towns = {}, halls = {}}
	for k in Gr.spots: places.grounds[k] = [Gr.spots[k].x, Gr.spots[k].y]
	for v in Vi.list(): places.vistas[v.kind] = [v.pos.x, v.pos.y]
	for t in Ter.settlements(): places.towns[t.n] = [t.pos.x, t.pos.y]
	places.heads = load("res://scripts/world/villages.gd").heads().map(func(w: Vector2) -> Array: return [w.x, w.y])   # the way to Willow Ford ends at its bridges
	for k in Ter.PATH_HALLS: places.halls[k] = [Ter.PATH_HALLS[k].pos.x, Ter.PATH_HALLS[k].pos.y]
	for k in ["blood", "fang"]: places.halls[k] = [Ter.SECT_HOMES[k].pos.x, Ter.SECT_HOMES[k].pos.y]
	places.lands = {}; places.stream = []; places.red_bridge = []   # the lands behind the sects: per stop its way in, the round in its middle and both grounds
	for w in Do.STREAM: places.stream.append([w[0], w[1]])
	for w in Do.RED_BRIDGE: places.red_bridge.append([w.x, w.y])
	for k in Do.LANDS:
		var l := {stops = [], hunts = []}
		for i in range(2, 2 + Do.LANDS[k].stops.size()):
			var pit: bool = k == "demonic" and i == 7; var g := []
			for w: Vector2 in ([Do._at(k, i, 0.0, 94.0), Do._at(k, i, 0.0, 93.0)] if pit else [Do._at(k, i, 0.0, 24.5), Do._at(k, i, 0.0, 9.0)]) + [Do.qi_at(k, i), Do.ring_at(k, i)]: g.append([w.x, w.y])
			l.stops.append(g)
		for w in Do.LANDS[k].hunts: l.hunts.append([w[0], w[1]])
		l.town = [[Do.TOWNS[k][1], Do.TOWNS[k][2]]]; for z: float in [29.0, -29.0]: var w: Vector2 = Do.town_at(k, 0.0, z); l.town.append([w.x, w.y])
		places.lands[k] = l
	var names := []; for b in free: names.append(b)
	places.free = names.size(); f = FileAccess.open(out + "/places.json", FileAccess.WRITE); f.store_string(JSON.stringify(places, " ")); f.close(); quit()
