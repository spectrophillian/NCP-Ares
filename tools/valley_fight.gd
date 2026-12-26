extends Node
## Do foes get at the player in the rebuilt places? The Crimson Elder on the summit, foxes in the shrine, beasts on an
## isle: each must close in from wherever the player stands. godot --headless --fixed-fps 60 --path . -- run=valley_fight
var bad := 0
func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame
func chase(what: String, f: Foe, at: Vector3, secs := 14.0, reach := 3.6) -> void:
	var p := Main.I.player; p.state = "move"; p.ride = false; p.velocity = Vector3.ZERO; p.global_position = at; p.hp = p.max_hp()
	f.awake = true; f.s = "chase"
	var d0 := f.global_position.distance_to(at); var best := 1e9; var t := 0
	while t < secs * 60 and is_instance_valid(f):
		await ticks(6); t += 6; p.hp = p.max_hp(); f.hp = f.max_hp; best = minf(best, Vector2(f.global_position.x - p.global_position.x, f.global_position.z - p.global_position.z).length())
		if best < reach: break
	var ok := best < reach; if not ok: bad += 1
	print("%s  %s: from %.1f m to %.1f m in %.1f s" % ["ok  " if ok else "FAIL", what, d0, best, t / 60.0])
	if not ok and is_instance_valid(f):
		var hit := f.move_and_collide((at - f.global_position).normalized() * 0.4 * Vector3(1, 0, 1), true); print("      stands at %s, %s from the middle, by %s" % [f.global_position.snapped(Vector3.ONE * 0.1), (f.global_position - at).snapped(Vector3.ONE * 0.1), hit.get_collider().get_path() if hit else "nothing"])
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await ticks(30)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Fight"; m.start(true); await ticks(60)
	G.lvl = 40; G.blvl = 40; m.player.god = true
	var zones: Array = m.world.spawn_zones.duplicate()
	for f in m.director.foes: f.queue_free()
	m.director.foes.clear(); m.world.spawn_zones.clear()
	var S := Vector3(Terrain.SUMMIT.x, Terrain.SUMMIT_H + 0.4, Terrain.SUMMIT.y)
	m.player.global_position = S + Vector3(0, 0, -14); m.director.respawn_boss(); await ticks(20)
	var e: Foe = m.director.boss; var hit := e.move_and_collide(Vector3(0.01, 0.0, 0.0), true)
	print("elder stands at %s, %s" % [e.global_position.snapped(Vector3.ONE * 0.1), "free" if hit == null or hit.get_normal().y > 0.7 else "TOUCHING %s" % hit.get_collider().get_path()])
	for q: Array in [["elder, middle to north", Vector3(0, 0, -14)], ["elder, round the altar", Vector3(0, 0, 17)], ["elder, across to the east gate", Vector3(24, 0, 2)], ["elder, to the west wall", Vector3(-24, 0, 5)]]:
		await chase(q[0], e, S + q[1])
	e.queue_free(); m.director.boss = null; await ticks(5)
	var H := Vector3(Terrain.SHRINE.x, Terrain.SHRINE_H + 0.4, Terrain.SHRINE.y); m.player.global_position = H + Vector3(0, 0, 12); await ticks(10)
	for q: Array in [["fox, across the altar", Vector3(1, 0, -7), Vector3(-1, 0, 11)], ["fox, up into the temple", Vector3(4, 0, -5), Vector3(6.4, 1.4, -11.6)], ["fox, from the graves", Vector3(-14, 0, 16), Vector3(2, 0, 11.5)]]:
		m.player.global_position = H + q[2]; var f: Foe = m.director.spawn("fox", H + q[1], 20, "shrine"); await ticks(5); await chase(q[0], f, H + q[2], 10.0, 6.0); if is_instance_valid(f): f.queue_free()
	await ticks(120); var hc := Isles.hunt_spot(6); if not Isles.live.has(6): Isles._build(m.world, 6)
	await ticks(5); m.player.global_position = hc + Vector3(-9, 0.5, 5); await ticks(5)
	var g: Foe = m.director.spawn("tiger", hc + Vector3(9, 0.6, 2), 40, "isle6"); await ticks(5); await chase("tiger, across the hunting court", g, hc + Vector3(-9, 0.5, 5))
	# the grounds near the bandits and the rival sects lie a way off, where nobody disturbs you; in the Blood River Sect's own
	# court they come at you
	for q: Array in [["camp", "camp"], ["blood", "bloodsect"], ["fang", "fangsect"]]:
		var o: Vector2 = Grounds.spots[q[0]]; var c := Vector3(o.x, Terrain.h(o.x, o.y) + 0.5, o.y); m.player.global_position = c; await ticks(20)
		var z: Dictionary = zones.filter(func(v): return v.id == q[1])[0]; var near := []
		for i in 8: m.director._spawn_in(z); var n: Foe = m.director.foes[-1]; near.append(Vector2(n.global_position.x, n.global_position.z).distance_to(o))
		near.sort(); var ok: bool = near[0] > 45.0; bad += 0 if ok else 1; print("%s  %s: eight foes came up %.0f to %.0f m from the middle of the ground" % ["ok  " if ok else "FAIL", q[0], near[0], near[7]])
		if q[0] != "blood":
			for x in m.director.foes.duplicate(): x.queue_free()
			m.director.foes.clear(); await ticks(3); continue
		# from the valley side: a rival sect's hall lies behind
		o = Grounds._in(Terrain.SECT_HOMES.blood.pos, 0.0, 8.0); c = Vector3(o.x, Terrain.h(o.x, o.y) + 0.5, o.y)
		var from := c - Vector3(o.x, 0, o.y).normalized() * 22.0; var fo: Foe = m.director.spawn(z.kinds[0], Vector3(from.x, Terrain.h(from.x, from.z) + 0.4, from.z), 30, q[1]); await ticks(5); await chase("%s, into the ring after you" % q[0], fo, c, 10.0, 6.0)
		for x in m.director.foes.duplicate(): x.queue_free()
		m.director.foes.clear(); await ticks(3)
	print("fight PASS" if bad == 0 else "fight FAIL %d" % bad); G.wipe(); get_tree().quit()
