extends SceneTree
## Both heroes through walking, running and fighting: godot --write-movie out.avi --fixed-fps 30 --path . -s tools/motion_video.gd
var rigs: Array = []; var tag: Label3D; var fl: MeshInstance3D; var off := 0.0
func _init() -> void:
	await process_frame
	root.size = Vector2i(960, 540)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("7d8b90"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c0c8d0"); e.ambient_light_energy = 0.9; env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.9, 0.5, 0); sun.light_energy = 1.7; sun.shadow_enabled = true; root.add_child(sun)
	fl = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); fl.mesh = pm; var m := StandardMaterial3D.new()
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8); im.fill(Color("a9b0a8")); im.fill_rect(Rect2i(0, 0, 32, 32), Color("98a099")); im.fill_rect(Rect2i(32, 32, 32, 32), Color("98a099"))
	m.albedo_texture = ImageTexture.create_from_image(im); m.uv1_scale = Vector3(20, 20, 1); fl.material_override = m; root.add_child(fl)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 38; cam.position = Vector3(5.2, 1.7, -2.6); cam.look_at(Vector3(0, 0.95, 0))
	tag = Label3D.new(); tag.position = Vector3(0, 2.45, 0); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.pixel_size = 0.006; root.add_child(tag)
	for i in 2:
		var r = load("res://scripts/actors/rig.gd").new(); root.add_child(r); r.setup({mh = ["mc_fighter", "mc_fighter_f"][i], sword = true, back_weapon = true, female = i == 1}); r.position.z = [-0.95, 0.95][i]; r.position.x = [0.5, -0.5][i]; rigs.append(r)
	for r in rigs: r.play("Idle", 0.0)
	await run("Standing", 0.0, 1.5)
	await run("Walk", 1.7, 2.6); await run("Run", 7.0, 3.0); await run("Sprint", 11.0, 2.5); await run("Run", 7.0, 0.8)
	await hit("Sword combo", [["Sword_Idle", 0.8, 1.0]])
	var speed: float = load("res://scripts/actors/player.gd").ATK_SPEED; var forms = load("res://scripts/actors/blade_forms.gd")
	var moves: Array = [forms.opening(0)] + forms.combo(0).slice(1) + forms.combo(0)
	for c in moves:
		for r in rigs: r.blade_strike(c, speed, Color("71e4df"))
		for i in roundi((rigs[0].length() if is_same(c, moves.back()) else c.chain) * 30 / speed): await frame(0.0)
	await hit("Sword combo", [["Sword_Idle", 0.5, 1.0]])
	await hit("Lunge and overhead cut", [["Sword_Dash_RM", 0.7, 1.6], ["Sword_Attack", 0.85, 1.25], ["Sword_Idle", 0.5, 1.0]])
	await hit("Guard", [["Sword_Block", 0.16, 2.0], ["Guard_Walk", 1.4, 1.3]])
	for r in rigs: r.set_sheathed(true)
	for c in [forms.opening(2)] + forms.combo(2).slice(1) + forms.combo(2):
		for r in rigs: r.blade_strike(c, speed, Color("71e4df"))
		for i in roundi(c.chain * 30 / speed): await frame(0.0)
	await hit("Bare hands", [["Idle", 0.8, 1.0]])
	quit()
func frame(v: float) -> void:
	var dt := 1.0 / 30.0
	off = fposmod(off + v * dt, 2.0); fl.position.z = off   # characters face -Z, the ground passes toward +Z
	for r in rigs: r.take_root_motion()
	await process_frame
func run(n: String, v: float, t: float) -> void:
	tag.text = n
	for i in int(t * 30):
		if v > 0.0:
			for r in rigs: r.gait(v, true)
		await frame(v)
func hit(n: String, L: Array) -> void:
	tag.text = n
	for l in L:
		for r in rigs: r.play(l[0], 0.12, l[2], true)
		for i in int(l[1] / (l[2] if l[0] not in ["Sword_Idle", "Idle", "Guard_Walk"] else 1.0) * 30): await frame(0.0)
