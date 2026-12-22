extends Node
func _ready() -> void:
	var m := Main.I; var p := m.player
	m.start(false)
	await get_tree().create_timer(0.5).timeout
	p.state = "move"
	var rz := Terrain.river_z(60.0)
	p.global_position = Vector3(60, Terrain.h(60, rz + 26) + 0.3, rz + 26); p.yaw = PI
	m.cam.yaw = 0.0; m.cam.pitch = -0.25
	await get_tree().create_timer(0.4).timeout
	Input.action_press("move_f")
	for i in 7:
		await get_tree().create_timer(0.6).timeout
		print("SWIM t=%.1f y=%.2f ground=%.2f swimming=%s anim=%s" % [i * 0.6, p.global_position.y, p.ground_y(), p.swimming, p.rig.cur])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/swim.png")
	Input.action_release("move_f")
	get_tree().quit()
