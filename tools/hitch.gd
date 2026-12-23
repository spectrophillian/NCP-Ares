extends Node
## Hunts frame hitches: godot --path . -- run=hitch
## Flies a route over the valley and out through a pass at sword speed, then stands in a busy hunting ground,
## timing every frame. Prints the worst frames with what changed in them (foes, nodes, isles), and how many
## frames went over 25 / 50 / 100 ms. Throwaway character (slot zz_autotest), wiped at the end.

var log := []   # [ms, foes delta, nodes delta, isles delta, where]

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I
	await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Hitch"
	m.start(true)
	await wait(2.0)
	var p := m.player
	G.lvl = 40; G.blvl = 40; p.dress(); p.god = true
	var route := [Vector2(0, 60), Vector2(-150, 100), Vector2(-60, -60), Vector2(210, -40), Vector2(150, 260), Vector2(60, 300),
		Terrain.PASSES[3] * 420.0, Terrain.PASSES[3] * 600.0, Terrain.settlements()[3].pos]
	p.global_position = Vector3(0, Terrain.h(0, 60) + 20.0, 60); p.ride = true; p.ride_y = p.global_position.y
	await wait(1.0)
	var fo := m.director.foes.size(); var no := Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var io := Isles.live.size()
	var last := Time.get_ticks_usec()
	for i in route.size() - 1:
		var a: Vector2 = route[i]; var b: Vector2 = route[i + 1]
		var n := int(a.distance_to(b) / 0.8)   # ~48 m/s at 60 fps
		for k in n:
			var q := a.lerp(b, float(k) / n)
			p.global_position = Vector3(q.x, Terrain.h(q.x, q.y) + 18.0, q.y); p.ride_y = p.global_position.y
			m.cam.yaw = atan2(b.x - a.x, b.y - a.y) + PI
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var f := m.director.foes.size(); var nn := Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var il := Isles.live.size()
			log.append([(now - last) / 1000.0, f - fo, int(nn - no), il - io, "leg %d (%.0f, %.0f)" % [i, q.x, q.y]])
			last = now; fo = f; no = nn; io = il
	# then stand in a busy hunting ground for a while: respawns every few seconds
	p.ride = false
	p.global_position = Vector3(-190, Terrain.h(-190, 100) + 0.5, 100)
	for k in 600:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var f := m.director.foes.size(); var nn := Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var il := Isles.live.size()
		if k % 90 == 0:   # keep killing so the camp keeps respawning
			for e in m.director.foes:
				if is_instance_valid(e) and e.alive() and e.zone == "camp": e.hurt(e.hp + 1.0, p.global_position, 1.0, true, false); break
		log.append([(now - last) / 1000.0, f - fo, int(nn - no), il - io, "camp"])
		last = now; fo = f; no = nn; io = il
	for ir in [8, 10, 12]:   # building a floating isle (happens as you climb realms)
		if Isles.live.has(ir): Isles._drop(m.world, ir)
		var t0 := Time.get_ticks_usec(); Isles._build(m.world, ir)
		print("H|isle %d built in %.1f ms" % [ir, (Time.get_ticks_usec() - t0) / 1000.0])
	var ms := log.map(func(r): return r[0]); ms.sort()
	print("H|frames %d, median %.1f ms, p95 %.1f ms, p99 %.1f ms, worst %.1f ms" % [ms.size(), ms[ms.size() / 2], ms[int(ms.size() * 0.95)], ms[int(ms.size() * 0.99)], ms[-1]])
	print("H|over 25 ms: %d   over 50 ms: %d   over 100 ms: %d" % [ms.filter(func(x): return x > 25.0).size(), ms.filter(func(x): return x > 50.0).size(), ms.filter(func(x): return x > 100.0).size()])
	var worst := log.duplicate(); worst.sort_custom(func(x, y): return x[0] > y[0])
	for r in worst.slice(0, 20): print("H|%7.1f ms  foes %+d  nodes %+d  isles %+d  %s" % r)
	G.wipe()
	get_tree().quit()
