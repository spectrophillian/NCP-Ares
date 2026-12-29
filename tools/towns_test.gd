extends Node
## Every settlement: its people, chests, herbs and waystone stand on dry, open ground; everyone can be reached, spoken to and has a line of their own.
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . -- run=towns_test
var bad := 0
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func wait(s: float) -> void: await get_tree().create_timer(s).timeout

## What a person of this girth would be standing in at p. `own`: bodies that do not count.
func _stuck(p: Vector3, r: float, own: Array) -> String:
	var q := PhysicsShapeQueryParameters3D.new(); var s := CapsuleShape3D.new(); s.radius = r; s.height = 1.5; q.shape = s; q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.15, 0)); q.collision_mask = 1; q.exclude = own
	var hit := get_viewport().world_3d.direct_space_state.intersect_shape(q, 4)
	return "" if hit.is_empty() else ", ".join(hit.map(func(h): return str(h.collider.get_parent().name)))
func _wet(p: Vector3) -> bool: return Terrain.water(p.x, p.z) > p.y + 0.3
func _floor(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.6, 0), p - Vector3(0, 6, 0), 1); var h := get_viewport().world_3d.direct_space_state.intersect_ray(q)
	return h.position.y if h else -INF

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await wait(0.5); G.slot = "zz_autotest"; G.reset(); G.char_name = "Towns"; m.start(true); await wait(0.6); m.player.god = true
	var own := []
	for n in m.npcs: for c in n.find_children("*", "StaticBody3D", true, false): own.append(c.get_rid())
	own.append(m.player.get_rid())
	var towns := Terrain.settlements(); var said := {}
	for ti in towns.size():
		var t: Dictionary = towns[ti]; m.player.global_position = m.world.at(t.pos.x, t.pos.y, 14.0); await wait(0.3)
		var men: Array = m.npcs.filter(func(n): return n.id.begins_with("folk_%d_" % ti)); check("%s has people" % t.n, men.size() >= 4, men.size())
		for n in men:
			var at: Vector3 = n.global_position; var hit := _stuck(at, 0.3, own); var fl := _floor(at)
			check("  %s stands free" % n.title, hit == "" and not _wet(at) and absf(fl - at.y) < 0.35, "%s %s floor %.2f, feet %.2f" % [Vector2(at.x, at.z) - t.pos, hit, fl, at.y])
			var talk := Outlands.folk_talk(n.id); if talk.length() < 60 or talk.contains("{"): check("  %s speaks" % n.title, false, talk)
			if Villages.FOLK.has(t.id): var line := Villages.own_line(n.id, 0); check("  a line of their own", line != "" and not said.has(line), line.left(40)); said[line] = true
	for p in m.world.pickups:
		if not is_instance_valid(p): continue
		var at: Vector3 = p.global_position; var near := INF; var which := {}
		for t in towns: if t.pos.distance_to(Vector2(at.x, at.z)) < near: near = t.pos.distance_to(Vector2(at.x, at.z)); which = t
		if near > 75.0: continue
		var mine := own.duplicate(); for c in p.find_children("*", "CollisionObject3D", true, false): mine.append(c.get_rid())
		m.player.global_position = at + Vector3(0, 14, 0); await get_tree().physics_frame; await get_tree().physics_frame
		var hit := _stuck(at, 0.2, mine); check("%s, %s (%s)" % [which.n, p.title, p.kind], hit == "" and not _wet(at), "%s %s" % [Vector2(at.x, at.z) - which.pos, hit])
	# whoever works lays it down for a visitor
	var saw: Array = m.npcs.filter(func(n): return n.idle in Npc.WORK); check("people at work", saw.size() >= 8, saw.size())
	var one: Npc = saw[0]; m.player.global_position = one.global_position + one.global_basis.z * 14.0 + Vector3(0, 0.5, 0); await wait(1.0); var before: String = one.rig.cur
	m.player.global_position = one.global_position + one.global_basis.z * 2.5 + Vector3(0, 0.3, 0); await wait(0.8); var with: String = one.rig.cur
	m.player.global_position = one.global_position + one.global_basis.z * 14.0 + Vector3(0, 0.5, 0); await wait(0.8)
	check("work, talk, work", before == one.idle and with == "Idle_Talking" and one.rig.cur == one.idle, "%s, %s, %s" % [before, with, one.rig.cur])
	print("towns: %d FAILED" % bad if bad else "towns: 0 failed"); get_tree().quit(1 if bad else 0)
