extends SceneTree
## godot --headless -s tools/isles_window.gd   Whatever your realm, at least two sets of floating isles hang in the sky, none in another's place.
func _init() -> void:
	await process_frame
	var Is = load("res://scripts/world/isles.gd"); var G = root.get_node("G"); var Tiers_ = load("res://scripts/core/tiers.gd"); load("res://scripts/world/terrain.gd").generate(); var bad := 0
	for q: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(5, 3), Vector2i(7, 7), Vector2i(12, 8), Vector2i(20, 20), Vector2i(60, 5), Vector2i(5, 60), Vector2i(99, 40), Vector2i(180, 299), Vector2i(299, 299), Vector2i(299, 0)]:
		G.lvl = q.x * 9; G.blvl = q.y * 9; var all: Array = Is.wanted(); var sky := all.filter(func(t): return not Is.on_ground(t)); var top := q
		var gap := INF
		for i in sky.size():
			for j in i: for a: Vector3 in [Is.spot(sky[i]), Is.hunt_spot(sky[i])]: for b: Vector3 in [Is.spot(sky[j]), Is.hunt_spot(sky[j])]: gap = minf(gap, a.distance_to(b))
		var ok := sky.size() >= 2 and gap > 70.0; bad += 0 if ok else 1; print("%s realms %s: steps %s, %d floating, closest %.0f m" % ["  ok  " if ok else "  FAIL", top + Vector2i.ONE, all, sky.size(), gap])
		var b: int = Tiers_.body_of(q.y)
		if (not Tiers_.qi_of(q.x) in all and q.x >= 5) or (not b in all and not b - 1 in all and q.y >= 6): bad += 1; print("  FAIL the best steps are not there")
	print("Isles window ", "failed" if bad else "passed"); quit(bad)
