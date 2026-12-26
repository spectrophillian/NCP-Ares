extends Node
## Screenshots the map (M) as it opens and zoomed out over the outer lands: godot --path . -- run=map_shot out=DIR   (throwaway slot)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var out := "res://shots"
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	var m := Main.I; await get_tree().create_timer(0.5).timeout
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Map"; m.start(true); await get_tree().create_timer(1.0).timeout
	G.lvl = 30; G.blvl = 30; G.met_elder = true; m.player.god = true; m.hud.toggle_map(); await get_tree().create_timer(0.6).timeout
	for i in 3:
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/map_%d.png" % [out, i])
		for j in 3:
			var e := InputEventKey.new(); e.keycode = KEY_MINUS; e.physical_keycode = KEY_MINUS; e.pressed = true; Input.parse_input_event(e); await get_tree().create_timer(0.15).timeout
	G.wipe(); get_tree().quit()
