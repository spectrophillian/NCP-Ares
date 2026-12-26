extends SceneTree
## godot --headless -s tools/isles_window.gd   Whatever your realm, at least two sets of floating isles hang in the sky, none in another's place.
func _init() -> void:
	await process_frame
	var Is = load("res://scripts/world/isles.gd"); var G = root.get_node("G"); load("res://scripts/world/terrain.gd").generate(); var bad := 0
	for top in [0, 3, 5, 6, 7, 8, 11, 12, 20, 21, 60, 333, 1010, 1011]:
		var lo := maxi(Is.FIRST, top - Is.BEHIND); var hi := mini(G.NREALMS - 1, maxi(Is.FIRST + Is.AHEAD, top + Is.AHEAD)); var sky := []
		for r in Is.LASTING + range(lo, hi + 1): if not r in sky and not Is.on_ground(r): sky.append(r)
		var gap := INF
		for i in sky.size():
			for j in i: for a: Vector3 in [Is.spot(sky[i]), Is.hunt_spot(sky[i])]: for b: Vector3 in [Is.spot(sky[j]), Is.hunt_spot(sky[j])]: gap = minf(gap, a.distance_to(b))
		var ok := sky.size() >= 2 and gap > 70.0; bad += 0 if ok else 1; print("%s realm %d: %d floating sets %s, closest %.0f m" % ["  ok  " if ok else "  FAIL", top, sky.size(), sky, gap])
	print("Isles window ", "failed" if bad else "passed"); quit(bad)
