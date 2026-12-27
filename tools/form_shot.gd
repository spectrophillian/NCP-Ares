extends SceneTree
## Contact sheet of a whole sword form (or one clip of it) with the path of the blade drawn in:
## xvfb-run godot --path . -s tools/form_shot.gd -- <model id> <out.png> <jian|dao|fist> [cols=12] [frames=36] [from=0] [to=loop] [views=behind,front] [clip=Jian_Cleave_Open] [at=0.2,0.9: just these moments, with frames= their number]
const CELL := Vector2i(300, 330)
func _init() -> void:
	await process_frame
	var A := OS.get_cmdline_user_args(); var opt := {cols = "12", frames = "36", views = "behind,front", from = "0", to = "", clip = "", size = "2.7", at = ""}
	for a in A: if "=" in a: opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = CELL * 2
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("7d8b90"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c0c8d0"); e.ambient_light_energy = 0.9; env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.9, 0.5, 0); sun.light_energy = 1.6; sun.shadow_enabled = true; root.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(16, 16); fl.mesh = pm; var fm := StandardMaterial3D.new()
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8); im.fill(Color("a9b0a8")); im.fill_rect(Rect2i(0, 0, 32, 32), Color("98a099")); im.fill_rect(Rect2i(32, 32, 32, 32), Color("98a099"))
	fm.albedo_texture = ImageTexture.create_from_image(im); fm.uv1_scale = Vector3(16, 16, 1); fl.material_override = fm; root.add_child(fl)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = float(opt.size)
	var r := Rig.new(); root.add_child(r); r.setup({mh = A[0], sword = A[2] == "jian", saber = A[2] == "dao", back_weapon = true, female = A[0].ends_with("_f")}); r.rotation.y = PI
	r.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var form := ["jian", "dao", "fist"].find(A[2]); if form == 2: r.set_sheathed(true)
	var F: GDScript = Rig.BladeForms.FORMS[form]; var moves: Array = F.MOVES
	var tip := Vector3(0, Blades.TIP, 0) if form == 0 else Blades.DAO_TIP; var hand := r.skel.find_bone("RightHand")
	var put := func(u: float) -> void:
		var i := 0; var base := Vector2.ZERO; var name: String
		if opt.clip != "": name = r.blade_prefix + opt.clip
		else:
			while i < moves.size() - 1 and u >= moves[i].to: base += Rig.rm_at(r.blade_prefix + moves[i].anim, moves[i].to - moves[i].from); i += 1
			u -= moves[i].from; name = r.blade_prefix + moves[i].anim
		r.cur = name
		if r.anim.current_animation != name: r.anim.play(name, 0.0)
		r.anim.seek(u, true); if form < 2: r.weapon.basis = Basis(Vector3.BACK, Rig.grip_at(name, u)) * Rig.WEAPON_BASIS
		var m := base + Rig.rm_at(name, u); r.position = Vector3(m.x, 0, m.y)
	var t1: float = float(opt.to) if opt.to != "" else (F.LOOP if opt.clip == "" else r.anim.get_animation(r.blade_prefix + opt.clip).length - 0.001); var t0 := float(opt.from)
	var path := []; var n := ceili(t1 * 120) if form < 2 else -1
	for k in n + 1:
		put.call(minf(k / 120.0, t1 - 0.0005)); var xf: Transform3D = r.skel.global_transform * r.skel.get_bone_global_pose(hand) * r.weapon.transform; path.append([xf * tip, xf * (tip * 0.55)])
	var ribbon := MeshInstance3D.new(); var rib := ImmediateMesh.new(); ribbon.mesh = rib; var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.vertex_color_use_as_albedo = true; rm.cull_mode = BaseMaterial3D.CULL_DISABLED; ribbon.material_override = rm; root.add_child(ribbon)
	var cols := int(opt.cols); var frames := int(opt.frames); var views: PackedStringArray = opt.views.split(","); var rows := ceili(float(frames) / cols)
	var sheet := Image.create(CELL.x * cols, CELL.y * rows * views.size(), false, Image.FORMAT_RGBA8)
	var lab := Label.new(); lab.add_theme_font_size_override("font_size", 26); lab.position = Vector2(6, 2); lab.add_theme_color_override("font_color", Color.BLACK); root.add_child(lab)
	put.call(t0); for i in 12: r.cloth.set_physics_process(true) if r.cloth else null; await physics_frame
	for k in frames:
		var u := lerpf(t0, t1, float(k) / frames) if opt.at == "" else float(opt.at.get_slice(",", k)); put.call(u)
		rib.clear_surfaces(); var a := maxi(0, int(u * 120) - 30); var b := int(u * 120)
		if b - a > 1 and form < 2:
			rib.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for j in range(a, b + 1):
				var c := Color(0.1, 0.35, 0.9, 0.75 * float(j - a) / (b - a)); rib.surface_set_color(c); rib.surface_add_vertex(path[j][0]); rib.surface_set_color(Color(c, c.a * 0.25)); rib.surface_add_vertex(path[j][1])
			rib.surface_end()
		var mv := 0
		while mv < moves.size() - 1 and u >= moves[mv].to: mv += 1
		lab.text = "%.2f %s" % [u, moves[mv].anim.get_slice("_", 1) if opt.clip == "" else opt.clip]
		for v in views.size():
			var yaw := {behind = PI + 0.35, front = -0.6, side = PI * 0.5, left = -PI * 0.5, top = PI}.get(views[v], 0.0) as float; var c := Vector3(r.position.x, 0.98, r.position.z)
			cam.position = c + (Vector3(sin(yaw) * 5, 1.6, cos(yaw) * 5) if views[v] != "top" else Vector3(0, 6, -0.01)); cam.look_at(c)
			for q in 2: await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8); img.resize(CELL.x, CELL.y); sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i((k % cols) * CELL.x, (v * rows + k / cols) * CELL.y))
	sheet.save_png(A[1]); quit()
