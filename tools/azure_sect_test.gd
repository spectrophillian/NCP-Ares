extends SceneTree
## godot --headless --fixed-fps 60 -s tools/azure_sect_test.gd   (the remake is the default; -- sect_classic is the original)
## Check the live flag, world collision and access without invoking save/load.
var failed := false
var walker: CharacterBody3D

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func _init() -> void:
	await process_frame
	var world = load("res://scripts/world/world.gd").new()
	root.add_child(world)
	await world.build(func(_p, _s): pass)
	await physics_frame
	await physics_frame
	check(world.has_node("Sect/CourtTrees"), "Remake not built (was the game started with -- sect_classic?)")
	check(world.arrays[0].name == "Sect Spirit Array", "Spawn array changed")
	check(world.train_zones[0].name == "Sect Training Yard" and world.dummies.filter(func(d): return d.position.distance_to(world.train_zones[0].pos) < 12.0).size() == 3, "Missing training yard")
	walker = load("res://scripts/actors/actor.gd").new()
	walker.collision_layer = 2
	walker.collision_mask = 1
	walker.make_shape()
	root.add_child(walker)
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	query.shape = walker.get_child(0).shape
	var space := root.world_3d.direct_space_state
	for p: Vector2 in [Vector2(0,-205), Vector2(48,-158), Vector2(0,-101)]:
		var above := Vector3(p.x,70,p.y)
		var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(above,above-Vector3.UP*30,1))
		check(not roof.is_empty() and roof.position.y > 44, "No roof over %s" % p)
	for key in ["elder","archivist","gate","herbmaster","alchemist","smith","disciple0","disciple1","disciple2","disciple3"]:
		var p: Vector3 = world.npc_spots[key].origin
		query.transform = Transform3D(Basis.IDENTITY,p + Vector3.UP*.93)
		check(space.intersect_shape(query).is_empty(), key+" spawn blocked")
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,p-Vector3.UP*.3,1))
		check(not ground.is_empty(), key+" has no floor")
	await walk("gate to spirit array", Vector3(0,38,-96), Vector2(0,-140))
	await walk("elder's landing", Vector3(0,38.5,-178), Vector2(0,-194))
	await walk("scripture hall", Vector3(31,38.5,-158), Vector2(40,-158))
	await walk("pond bridge", Vector3(70,38.5,-171), Vector2(70,-196))
	await walk("west gallery", Vector3(-24,38.5,-143), Vector2(-24,-182))
	print("Azure Cloud Sect tests ", "failed" if failed else "passed")
	quit(1 if failed else 0)

func walk(route: String, start: Vector3, destination: Vector2) -> void:
	walker.position = start
	walker.velocity = Vector3.ZERO
	for frame in 520:
		await physics_frame
		var delta := destination-Vector2(walker.position.x, walker.position.z)
		if delta.length() < .22 and walker.is_on_floor(): break
		var v := delta.normalized()*7
		walker.velocity = Vector3(v.x,-3,v.y)
		walker.move_and_slide()
	print(route, " ended at ", walker.position)
	check(Vector2(walker.position.x, walker.position.z).distance_to(destination) < .25 and walker.is_on_floor(), route+" obstructed")
