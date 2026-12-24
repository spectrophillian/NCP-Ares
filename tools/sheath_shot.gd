extends Node
## Photographs the sheathed sword from behind: godot --path . -- run=sheath_shot  (throwaway character, wiped)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I
	await get_tree().create_timer(0.5).timeout
	for fem in [false, true]:
		G.slot = "zz_autotest"; G.reset(); G.char_name = "Shots"; G.female = fem
		m.start(true)
		await get_tree().create_timer(1.0).timeout
		var p := m.player
		p.state = "move"; G.sheathed = true; p.dress(); p.rig.set_sheathed(true)
		p.yaw = 0.0; m.cam.yaw = PI; m.cam.pitch = -0.1; m.cam.zoom(-4.0); m.cam.target = p.global_position + Vector3(0, 1.4, 0)
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/sheath_%s.png" % ("f" if fem else "m"))
	G.wipe(); get_tree().quit()
