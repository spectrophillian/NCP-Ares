extends Node
## What each bare-handed blow does to an ordinary foe, and the flying kick out of an attack, on one sheet:
## xvfb-run godot --fixed-fps 60 --path . -- run=fist_hits out=<file.png>   (throwaway slot)
const SHOT := Vector2i(480, 400)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var out := "res://shots/fist_hits.png"
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	var m := Main.I; G.slot = "zz_autotest"; G.reset(); G.char_name = "Fists"; m.start(true)
	for i in 60: await get_tree().physics_frame
	G.lvl = 12; G.sheathed = true; G.manuals.step = maxi(1, G.manuals.get("step", 0))
	var p := m.player; p.god = true; p.dress(); p.state = "move"; p.global_position = Vector3(-1.8, 38.4, -120.0); p.yaw = 0.0
	m.cam.yaw = 1.2; m.cam.dist = 4.2; m.cam.pitch = 0.16; m.hud.visible = false
	for i in 60: await get_tree().physics_frame
	var e: Foe = m.director.spawn("bandit", p.global_position + p.fwd() * 2.0, 12); e.hp = 1e9; e.max_hp = 1e9
	var sheet := Image.create(SHOT.x * 8, SHOT.y * 3, false, Image.FORMAT_RGB8); var k := 0; var seen := ""
	p.press("atk"); Input.action_press("atk")
	for i in 330:
		await get_tree().physics_frame
		if p.did and p.blow.anim != seen: seen = p.blow.anim; print(seen, ": foe ", e.s, " ", e.rig.cur, " stun %.2f resist %.2f" % [e.stun, e.stun_res], "  %.1f m away" % p.flat_dist(e))
		if i >= 90 and i < 90 + 16 * 7 and (i - 90) % 7 == 0: await _shoot(sheet, k); k += 1
	Input.action_release("atk")
	for i in 60: await get_tree().physics_frame
	e.global_position = p.global_position + p.fwd() * 6.0; p.press("atk")
	for i in 14: await get_tree().physics_frame
	p._lunge(); print("lunge ", p.state, " ", p.rig.cur)
	for j in 8:
		for i in 3: await get_tree().physics_frame
		m.cam.yaw = p.yaw + 1.2; await _shoot(sheet, 16 + j)
	sheet.save_png(out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json")); get_tree().quit()
func _shoot(sheet: Image, k: int) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); var h := img.get_height(); var w := int(h * SHOT.x / float(SHOT.y))
	img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, h)); img.resize(SHOT.x, SHOT.y); sheet.blit_rect(img, Rect2i(Vector2i.ZERO, SHOT), Vector2i((k % 8) * SHOT.x, k / 8 * SHOT.y))
