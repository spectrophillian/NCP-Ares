extends Node
## The people where the player meets them: a photo of each group, at eye height, in the game's own light. Checks that nobody stands in the ground or without a body.
##   xvfb-run -n 177 -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . --resolution 1280x720 -- run=folk_shot out=<png> [behind] [<id> ...]     (throwaway slot)
const SHOT := Vector2i(640, 360)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var out := "res://shots/folk.png"; var want := []
	var behind := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		elif a == "behind": behind = true
		elif not ("=" in a or a.begins_with("-")): want.append(a)
	if want.is_empty(): want = ["elder", "gate", "disciple0", "keeper", "folk_0_0", "folk_1_1", "folk_2_1", "folk_3_0", "merchant", "gambler", "righteous_master", "pathdisc_righteous_1", "demonic_master", "pathdisc_demonic_1", "beast_master", "pathdisc_beast_1", "wallguard_0", "wallguard_4"]
	var m := Main.I; for i in 30: await get_tree().physics_frame
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Folk"; m.start(true); for i in 40: await get_tree().physics_frame
	var bad := 0
	for n: Npc in m.npcs: if n.rig == null or not n.rig.is_cast: bad += 1; print(n.id, " has no body of the new cast  FAIL")
	print(m.npcs.size(), " people in the valley, ", bad, " without a new body")
	var p := m.player; p.god = true; p.state = "move"; p.visible = false; m.hud.visible = false
	var cam := Camera3D.new(); m.add_child(cam); cam.fov = 45.0
	var cols := 3; var sheet := Image.create(SHOT.x * cols, SHOT.y * ceili(want.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in want.size():
		var who: Array = m.npcs.filter(func(n): return n.id == want[i])
		if who.is_empty(): print(want[i], " is nobody"); continue
		var n: Npc = who[0]; var f := n.global_basis.z; p.global_position = n.global_position + f * 14.0 + Vector3(0, 1.0, 0); p.velocity = Vector3.ZERO
		for k in 45: await get_tree().physics_frame; p.global_position = n.global_position + f * 14.0 + Vector3(0, 1.0, 0); p.velocity = Vector3.ZERO
		cam.global_position = n.global_position + f * (-3.0 if behind else 3.6) + Vector3(0, 1.55, 0) + n.global_basis.x * 0.9; cam.look_at(n.global_position + Vector3(0, 1.0, 0)); cam.make_current()
		for k in 6: await get_tree().process_frame
		cam.make_current(); await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(SHOT.x, SHOT.y, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(img, Rect2i(Vector2i.ZERO, SHOT), Vector2i(i % cols * SHOT.x, i / cols * SHOT.y))
	sheet.save_png(out); print("FOLK ", "PASSED" if bad == 0 else "FAILED")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json")); get_tree().quit(bad)
