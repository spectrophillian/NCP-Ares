extends Node
## Walks the Frost Pass stairways and logs the climb: godot --path . -- run=frost_walk  (throwaway character, wiped)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I
	await get_tree().create_timer(0.5).timeout
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Walker"; G.lvl = 50; G.blvl = 50
	m.start(true)
	await get_tree().create_timer(1.0).timeout
	var p := m.player
	p.god = true; p.state = "move"
	for leg in Terrain.FROST_RAMPS:
		var la: Vector2 = leg[0]; var lb: Vector2 = leg[1]
		var yaw := atan2(lb.x - la.x, lb.y - la.y)
		p.global_position = Vector3(la.x, Terrain.h(la.x, la.y) + 0.3, la.y); p.velocity = Vector3.ZERO; p.yaw = yaw; p.ride = false
		m.cam.yaw = yaw + PI; m.cam.target = p.global_position
		await get_tree().create_timer(0.3).timeout
		Input.action_press("move_f")
		var line := ""
		for k in 12:
			await get_tree().create_timer(0.5).timeout
			m.cam.yaw = atan2(lb.x - p.global_position.x, lb.y - p.global_position.z) + PI
			line += "(%.0f,%.0f y%.1f %s%s) " % [p.global_position.x, p.global_position.z, p.global_position.y, p.state, " air" if p.air else ""]
			if Vector2(p.global_position.x, p.global_position.z).distance_to(lb) < 2.5: break
		Input.action_release("move_f")
		print("W|", line)
	G.wipe(); get_tree().quit()
