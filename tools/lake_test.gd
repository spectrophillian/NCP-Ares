extends Node
## The real player in the new lakes: dropped into deep water, swims, comes ashore and walks on. godot --headless --fixed-fps 60 --path . -- run=lake_test
var bad := 0
func at(k: String, q: Vector2) -> Vector2: var f: Dictionary = Landmarks.frames[k]; return f.p + f.ax * q.x + f.az * q.y
func go(k: String, label: String, from: Vector2, stops: Array) -> void:
	var m := Main.I; var p := m.player; var a := at(k, from); var level := Terrain.water(a.x, a.y); p.state = "move"; p.velocity = Vector3.ZERO; p.global_position = Vector3(a.x, level + 0.5, a.y)
	await get_tree().create_timer(1.2).timeout
	var swam: bool = p.swimming; var under := level - Terrain.h(a.x, a.y); var head := p.global_position.y + 1.7 - level; var done := 0
	Input.action_press("move_f")
	for s: Vector2 in stops:
		var t := at(k, s)
		for i in 900:
			var d := t - Vector2(p.global_position.x, p.global_position.z); if d.length() < 1.2: done += 1; break
			m.cam.yaw = atan2(-d.x, -d.y); await get_tree().physics_frame
	Input.action_release("move_f"); await get_tree().create_timer(0.6).timeout
	var ok: bool = swam and head > 0.0 and done == stops.size() and not p.swimming and p.global_position.y > level - 0.5 and p.hp > 0
	if not ok: bad += 1
	print("%s  %s: %s: water %.1f m deep, swam %s, head %.1f m over the water, reached %d of %d, ends %.2f m over the water%s" % ["ok  " if ok else "FAIL", k, label, under, swam, head, done, stops.size(), p.global_position.y - level, ", still swimming" if p.swimming else ""])
func _ready() -> void:
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Lake"; Main.I.start(true); await get_tree().create_timer(0.5).timeout; G.lvl = 12; G.blvl = 12; Main.I.player.hp = Main.I.player.max_hp()
	await go("pagoda", "open water to the meadow", Vector2(-6, -46), [Vector2(-7, -24), Vector2(-6, -10)])
	await go("pagoda", "under the moon bridge and out on the far side", Vector2(-8, -38), [Vector2(20, -38), Vector2(24, -22), Vector2(22, -4)])
	await go("pagoda", "to the pagoda's isle", Vector2(-20, -66), [Vector2(-7, -66)])
	await go("pagoda", "to the far bank under the mountain", Vector2(30, -88), [Vector2(34, -108)])
	await go("demonic", "out between the petals at the front", Vector2(10, 4), [Vector2(6.5, 20), Vector2(5.5, 27)])
	await go("demonic", "onto the pavilion's isle", Vector2(16, -2), [Vector2(9.5, -9.5)])
	await go("terraces", "out of the millpool by the bank", Vector2(-27.5, -46), [Vector2(-27, -36), Vector2(-24, -28)])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json"))
	print("lake %s" % ("PASS" if bad == 0 else "FAILED: %d" % bad)); get_tree().quit(1 if bad else 0)
