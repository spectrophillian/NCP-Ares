extends Node
## The attack button held down before a foe, as the game shows it, on one sheet of pictures a tenth of a second or so apart:
## xvfb-run godot --fixed-fps 60 --path . -- run=fight_shot out=<file.png> [male] [dao] [fist] [path=demonic] [yaw=0.7] [n=24] [every=6] [hold=24: let go after so many]   (throwaway slot)
const SHOT := Vector2i(480, 400)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var opt := {out = "res://shots/fight.png", path = "", yaw = "0.7", n = "24", every = "6", hold = "99"}; var args := OS.get_cmdline_user_args()
	for a in args: if "=" in a: opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var m := Main.I; for i in 30: await get_tree().physics_frame
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Sword"; G.female = not "male" in args
	m.start(true); for i in 60: await get_tree().physics_frame
	G.path = opt.path; G.weapon = "dao" if "dao" in args else "jian"; G.weapons[G.weapon] = true; G.lvl = 12; G.sheathed = "fist" in args
	var p := m.player; p.god = true; p.dress(); p.state = "move"; p.global_position = Vector3(-1.8, 38.4, -120.0); p.yaw = 0.0
	m.cam.yaw = float(opt.yaw); m.cam.dist = 3.6; m.cam.pitch = 0.16; m.hud.visible = false
	for i in 90: await get_tree().physics_frame
	var e: Foe = m.director.spawn("wolf" if "wolf" in args else "bandit", p.global_position + p.fwd() * 2.4, 12); e.hp = 1e9; e.max_hp = 1e9
	var n := int(opt.n); var cols := 8; var sheet := Image.create(SHOT.x * cols, SHOT.y * ceili(n / float(cols)), false, Image.FORMAT_RGB8)
	p.press("atk"); Input.action_press("atk")
	for k in n:
		if k == int(opt.hold): Input.action_release("atk")
		for i in int(opt.every): await get_tree().physics_frame; e.stun = 1.0; m.cam.yaw = float(opt.yaw)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); var h := img.get_height(); var w := int(h * SHOT.x / float(SHOT.y))
		img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, h)); img.resize(SHOT.x, SHOT.y); sheet.blit_rect(img, Rect2i(Vector2i.ZERO, SHOT), Vector2i((k % cols) * SHOT.x, k / cols * SHOT.y))
		print(k, " ", p.blow.anim, " %.2f" % p.rig.pos(), " foe %.1f m" % p.flat_dist(e))
	Input.action_release("atk"); sheet.save_png(opt.out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json")); get_tree().quit()
