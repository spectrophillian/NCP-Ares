extends Node
## Walk up the great stairway and report how far the feet sit from the tread tops.
func _ready() -> void:
	var m := Main.I; var p := m.player
	var bak := ProjectSettings.globalize_path("user://save_stairtest.json")
	if FileAccess.file_exists(G.PATH): DirAccess.copy_absolute(ProjectSettings.globalize_path(G.PATH), bak)
	m.start(false)
	await get_tree().create_timer(0.5).timeout
	p.state = "move"
	p.global_position = Vector3(0, Terrain.h(0, -30) + 0.5, -30); p.yaw = PI
	m.cam.yaw = 0.0
	await get_tree().create_timer(0.5).timeout
	Input.action_press("move_f")
	var worst_in := 0.0; var worst_float := 0.0; var stuck := 0
	var last := p.global_position
	var floor_log := []
	for i in 60 * 30:
		await get_tree().physics_frame
		if i % 30 == 0:
			if p.global_position.distance_to(last) < 0.3: stuck += 1
			last = p.global_position
		var z := p.global_position.z
		if z < Terrain.STAIR_BOT.y and z > Terrain.STAIR_TOP.y + 2 and p.is_on_floor():
			# tread under the feet
			var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 3, 0), p.global_position - Vector3(0, 3, 0), 1)
			var d := (p.global_position.y)
			var steps_top := _tread(z)
			worst_in = maxf(worst_in, steps_top - d); worst_float = maxf(worst_float, d - steps_top)
			if i % 20 == 0: print("  z=%.1f feet-tread=%.2f" % [z, d - steps_top])
		if i == 60 * 5: await _shot("stairs_walk")
		if z < Terrain.STAIR_TOP.y and i % 30 == 0: floor_log.append("z=%.1f y=%.2f floor=%s" % [z, p.global_position.y - Terrain.SECT_H, str(p.is_on_floor())])
		if z < -200.0: break
	Input.action_release("move_f")
	print("COMPOUND: ", ", ".join(floor_log))
	print("STAIRS: reached z=%.1f (top %.1f)  feet below tread max %.2f m, above tread max %.2f m, stuck checks %d" % [p.global_position.z, Terrain.STAIR_TOP.y, worst_in, worst_float, stuck])
	if FileAccess.file_exists(bak): DirAccess.copy_absolute(bak, ProjectSettings.globalize_path(G.PATH)); DirAccess.remove_absolute(bak)
	get_tree().quit()
func _tread(z: float) -> float:
	var top := Vector3(0, Terrain.h(0, Terrain.STAIR_TOP.y), Terrain.STAIR_TOP.y)
	var bot := Vector3(0, Terrain.h(0, Terrain.STAIR_BOT.y + 2.0), Terrain.STAIR_BOT.y + 2.0)
	var n := int((top.y - bot.y) / 0.22)
	var t := clampf((z - bot.z) / (top.z - bot.z), 0.0, 0.9999)
	var i := floori(t * n)
	return lerpf(bot.y, top.y, float(i) / n) + 0.15
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
