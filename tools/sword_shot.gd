extends Node
## Pictures of the blade as the game shows it: xvfb-run godot --path . -- run=sword_shot [out=<dir>] [male] [dao] [path=demonic]   (throwaway slot)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	if k == KEY_ALT: e.location = KEY_LOCATION_LEFT
	e.alt_pressed = Input.is_key_pressed(KEY_ALT) or (k == KEY_ALT and down); Input.parse_input_event(e)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await wait(0.5); var dir := "res://shots"; var male := false; var path := ""; var blade := "jian"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): dir = a.substr(4)
		if a == "male": male = true
		if a == "dao": blade = "dao"
		if a.begins_with("path="): path = a.substr(5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Sword"; G.female = not male;
	m.start(true); await wait(1.0); G.path = path; G.weapons[blade] = true; G.weapon = blade; G.lvl = 27; G.blvl = 57 if path != "" else 0   # (a body of level 57 runs 9.4 m/s)
	var p := m.player; p.god = true; p.dress(); await wait(3.0)
	var shot := func(n: String) -> void:
		await RenderingServer.frame_post_draw; var img := get_viewport().get_texture().get_image(); img.save_png("%s/sword_%s.png" % [dir, n]); print(n, ": ", p.rig.cur, " %.1f m/s" % Vector2(p.velocity.x, p.velocity.z).length(), " sheathed ", G.sheathed)
	var put := func(yaw: float) -> void: p.global_position = Vector3(-1.8, 38.4, -120.0); p.velocity = Vector3.ZERO; p.state = "move"; p.yaw = 0.0; m.cam.yaw = yaw; m.cam.dist = 2.6; m.cam.pitch = 0.12
	G.sheathed = false; p.rig.set_sheathed(false)
	put.call(0.0); await wait(1.2); await shot.call("idle_back")
	put.call(-1.9); await wait(0.8); await shot.call("idle_side")
	p.toggle_sheathe(); await wait(1.8); put.call(PI - 0.4); await wait(0.6); await shot.call("sheathed")
	p.toggle_sheathe(); await wait(0.5)
	put.call(0.5); key(KEY_W, true); await wait(0.9); await shot.call("run")
	key(KEY_ALT, true); await wait(0.9); await shot.call("walk"); key(KEY_ALT, false); key(KEY_W, false); await wait(0.3)
	p.qi = p.max_qi(); put.call(0.6); m.cam.dist = 4.5; p.global_position.y += 2.0; p.ride = true; p.ride_y = p.global_position.y; await wait(0.8); await shot.call("fly"); p.ride = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json")); get_tree().quit()
