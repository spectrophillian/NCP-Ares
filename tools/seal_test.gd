extends Node
## The cultivation seal turns at one pace everywhere, and grows with every realm to the last. godot --path . -- run=seal_test   (throwaway slot)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await get_tree().create_timer(0.5).timeout
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Seal"; m.start(true); await get_tree().create_timer(1.0).timeout
	var p := m.player; p.god = true; var bad := 0
	var best: Dictionary = {}
	for z in m.world.arrays: if not z.has("path") and (best.is_empty() or z.mult > best.mult): best = z
	for place: Array in [[0, p.global_position], [G.LAST, best.pos]]:
		G.lvl = place[0]; p.dress(); p.global_position = place[1] + Vector3(0, 0.3, 0); await get_tree().create_timer(0.5).timeout
		p.state = "sit"; await get_tree().create_timer(1.5).timeout
		var a0: float = p.taiji._ang[0]; var t0 := Engine.get_physics_frames(); await get_tree().create_timer(2.0).timeout
		var w: float = (p.taiji._ang[0] - a0) / ((Engine.get_physics_frames() - t0) / float(Engine.physics_ticks_per_second)); var ok := absf(w - 0.7) < 0.03 and p.state == "sit"
		if not ok: bad += 1
		print("x%s: the heart turns %.2f rad/s (want 0.70), state %s  %s" % [G.fmt(m.world.meditation_mult(p.global_position)), w, p.state, "ok" if ok else "FAIL"])
	for kind: String in ["qi", "body"]:   # every realm makes it wider, or it has stopped growing
		var r0 := 0.0; var still := []; var nodes := 0; p.state = "move"; await get_tree().create_timer(1.2).timeout
		for r in G.NREALMS:
			p.taiji.build(kind, r, "beast"); var R: float = p.taiji.reach(); if R <= r0 + 0.005: still.append(r + 1)
			r0 = R
			if r % 40 == 0: await get_tree().process_frame
		await get_tree().process_frame; nodes = p.taiji.get_child_count() + p.taiji._crown.get_child_count()
		var good: bool = still.is_empty() and p.taiji._crown._riders.size() == 9 and r0 > 30.0 and nodes < 30; if not good: bad += 1
		print("%s: wider with every one of %d realms, %.1f m at the last with %d small seals, %d nodes, not at %s  %s" % [kind, G.NREALMS, r0, p.taiji._crown._riders.size(), nodes, still, "ok" if good else "FAIL"])
	print("seal_test: %d failed" % bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json")); get_tree().quit()
