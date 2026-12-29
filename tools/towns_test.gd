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
	for v: Npc in m.npcs: if v.rig and not v.rig.anim.has_animation(v.rig.cur): check("%s knows the pose %s" % [v.id, v.idle], false)
	# whoever works lays it down for a visitor
	var saw: Array = m.npcs.filter(func(n): return n.idle in Npc.WORK); check("people at work", saw.size() >= 8, saw.size())
	var one: Npc = saw[0]; m.player.global_position = one.global_position + one.global_basis.z * 14.0 + Vector3(0, 0.5, 0); await wait(1.0); var before: String = one.rig.cur
	m.player.global_position = one.global_position + one.global_basis.z * 2.5 + Vector3(0, 0.3, 0); await wait(0.8); var with: String = one.rig.cur
	m.player.global_position = one.global_position + one.global_basis.z * 14.0 + Vector3(0, 0.5, 0); await wait(0.8)
	check("work, talk, work", before == one.idle and with == "Idle_Talking" and one.rig.cur == one.idle, "%s, %s, %s" % [before, with, one.rig.cur])
	await _sect_lands(m, own); await _lake(m)
	print("towns: %d FAILED" % bad if bad else "towns: 0 failed"); get_tree().quit(1 if bad else 0)

## The settlements behind the sects: open ground under everyone, patrols that walk, guards that attack only where they should.
func _sect_lands(m: Main, own: Array) -> void:
	var p := m.player; var said := {}
	for k: String in Domains.TOWNS:
		var c := Domains.town(k); p.global_position = c + Vector3(0, 90, 0); await wait(0.2); var n: String = Domains.TOWNS[k][0]
		var men: Array = m.npcs.filter(func(v): return v.id.contains("_%s_" % k) and (v.id.begins_with("townfolk") or v.id.begins_with("townguard") or v.id.begins_with("walker") or v.id.begins_with("trains") or "_sits" in v.id)); check(n + " has people", men.size() >= 5, men.size())
		for v: Npc in men:
			if v.beat.size(): continue
			var at := v.global_position; p.global_position = at + Vector3(0, 60, 0); p.velocity = Vector3.ZERO; for i in 3: await get_tree().physics_frame
			var hit := _stuck(at, 0.3, own); var fl := _floor(at); var ok := hit == "" and absf(fl - at.y) < 0.4 and not _wet(at)
			if not ok or v.id.begins_with("townfolk"): check("  %s stands free" % (v.title if v.title != "" else v.id), ok, "%s %s floor %.2f, feet %.2f" % [(Domains.town_frame(k).inverse() * (at - c)).snapped(Vector3.ONE * 0.1), hit, fl, at.y])
			if v.id.begins_with("townfolk"): var line := SectTowns.talk(v.id); if line.length() < 40 or said.has(line): check("  a line of their own", false, line)
			if v.id.begins_with("townfolk"): said[SectTowns.talk(v.id)] = true
		var walk: Array = m.npcs.filter(func(v): return v.beat.size() > 1 and v.id.contains("_%s_" % k)); check("  people on its roads", walk.size() >= 4, walk.size())
		if walk.size():
			var v: Npc = walk[0]; p.global_position = v.global_position + Vector3(38, 25, 0); var a := v.global_position
			for i in 40: p.global_position = v.global_position + Vector3(38, 25, 0); p.velocity = Vector3.ZERO; await wait(0.1)
			var far := a.distance_to(v.global_position); check("  they walk", far > 3.0 and far < 8.0 and Terrain.road(v.global_position.x, v.global_position.z) > 0.05, "%.1f m in 4 s" % far)
		check("  things beside its roads", SectTowns.marks[k].size() >= 8, SectTowns.marks[k].size())
	# the guards: everyone's foe in the rivals' lands, nobody's in the others
	G.path = ""; for k: String in ["righteous", "blood", "fang"]:
		var q := Domains.town_at(k, 0.0, 40.0); p.global_position = m.world.at(q.x, q.y, 0.4); p.velocity = Vector3.ZERO; p.state = "move"; await wait(1.6)
		var up: Array = m.npcs.filter(func(v): return v.up); var folk: Array = m.npcs.filter(func(v): return v.id.begins_with("townfolk_" + k) and v.is_in_group("npc"))
		check("guards of %s" % Domains.TOWNS[k][0], up.size() == 0 if k == "righteous" else up.size() >= 2 and up.all(func(v): return v.id.begins_with("townguard_" + k)), up.size()); check("  its people stay at peace", folk.size() == SectTowns.FOLK[k].size(), folk.size())
		if k == "righteous": continue
		await wait(3.0); check("  they come for you", up.any(func(v): return is_instance_valid(v.armed) and v.armed.awake), "")
		q = Domains.town_at(k, 88.0, 50.0); p.global_position = m.world.at(q.x, q.y, 30.0); await wait(1.0)
		for i in 90: if m.npcs.any(func(v): return v.up): p.global_position = m.world.at(q.x, q.y, 30.0); p.velocity = Vector3.ZERO; await wait(0.2)
		check("  and stand down", m.npcs.filter(func(v): return v.up).is_empty(), m.npcs.filter(func(v): return v.up).size())
	var pets := m.world.find_children("*", "Pet", true, false); var c := Domains.town("beast"); p.global_position = m.world.at(c.x, c.z, 0.5); await wait(1.0); check("tame beasts", pets.size() == 10 and pets.filter(func(v): return v.visible).size() == 6, "%d, %d in sight" % [pets.size(), pets.filter(func(v): return v.visible).size()])

## Willow Ford lies in water one can swim in, and get out of.
func _lake(m: Main) -> void:
	var p := m.player; var t: Vector2 = Terrain.settlements()[0].pos; var y: float = Terrain.water(t.x + 45.0, t.y + 25.0); check("the lake", y > 5.0 and Terrain.h(t.x + 45.0, t.y + 25.0) < y - 1.5, "%.1f over %.1f" % [y, Terrain.h(t.x + 45.0, t.y + 25.0)])
	p.state = "move"; p.global_position = Vector3(t.x + 45.0, y - 0.4, t.y + 25.0); p.velocity = Vector3.ZERO; await wait(1.2); check("one swims in it", p.swimming, p.global_position.y - y)
