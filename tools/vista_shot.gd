extends Node
## Photographs the outer lands' vistas (and anything else given): godot --path . -- run=vista_shot [kind,...]
## Plays as a throwaway character (slot zz_autotest), wiped at the end; your own saves are never touched.

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/vista_%s.png" % n)
	print("shot ", n)

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I
	await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Shots"; G.female = false
	m.start(true)
	await wait(1.0)
	G.lvl = 30; G.blvl = 30
	m.hud.visible = false   # nothing over the view
	var p := m.player
	p.god = true
	var atmo = m.world.atmo
	atmo.forced = "clear"; atmo.set_weather("clear")
	for k in atmo.wx: atmo.wx[k] = atmo.WEATHER.clear[k]
	G.time += fposmod(0.3 - atmo.clock_phase(), 1.0) * atmo.DAY_LEN
	var want: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return not a.begins_with("run="))
	for v in Vistas.list():
		if want.size() and not (v.kind in want): continue
		var c := Vistas.ground(v); var o: Vector2 = (v.pos as Vector2).normalized()
		var yaw := atan2(o.x, o.y)
		for view in [[70.0, 16.0, -0.05, "far", 0.0], [42.0, 12.0, -0.02, "side", 0.7], [34.0, 14.0, -0.18, "front", 0.05]]:
			p.state = "move"; p.hp = p.max_hp()
			var d2 := o.rotated(view[4])
			var at := Vector3(c.x - d2.x * view[0], 0, c.z - d2.y * view[0])
			yaw = atan2(d2.x, d2.y)
			p.global_position = Vector3(at.x, Terrain.h(at.x, at.z) + view[1], at.z); p.velocity = Vector3.ZERO; p.yaw = yaw
			p.ride = true; p.ride_y = p.global_position.y
			m.cam.yaw = yaw + PI; m.cam.target = p.global_position + Vector3(0, 1.5, 0); m.cam.pitch = view[2]
			await wait(1.2)
			await shot("%s_%s" % [v.kind, view[3]])
	G.wipe()
	get_tree().quit()
