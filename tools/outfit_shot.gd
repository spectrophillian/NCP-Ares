extends SceneTree
## Contact sheets of outfits in motion: each character plays a set of animations at full speed (cloth simulating)
## and frames are grabbed mid-move, front and back, into shots/outfit_<id>.png.
##   godot --audio-driver Dummy --path . -s tools/outfit_shot.gd -- hero_m hero_f_demonic ...
## An id is a cast model (assets/chars/mh/<id>.gltf); a few known ids get matching colours.

const MOVES := [["Sword_Idle", 0.6], ["Walk", 0.5], ["Jog_Fwd", 0.35], ["Sprint", 0.3], ["Sword_Regular_A", 0.25], ["Sword_Regular_Combo", 0.9],
	["Roll", 0.35], ["Jump", 0.35], ["Sitting_Idle", 1.0], ["Spell_Simple_Shoot", 0.4]]
const CELL := Vector2i(300, 420)

func _init() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(900, 900)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6d7b80")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a0a8b0"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.7, 0.5, 0); sun.light_energy = 2.2; sun.shadow_enabled = true; root.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; root.add_child(fl)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 30
	for id: String in OS.get_cmdline_user_args():
		if id.begins_with("-") or id in ["nosheer", "noao", "probe"] or id.contains("="): continue
		var look := _look(id)
		var r := Rig.new(); root.add_child(r); r.setup(look)
		if "noao" in OS.get_cmdline_user_args():
			for m in r.mats:
				if m is ShaderMaterial: (m as ShaderMaterial).set_shader_parameter("baked_ao", 0.0)
		if "probe" in OS.get_cmdline_user_args():
			for m: MeshInstance3D in r.skel.find_children("*", "MeshInstance3D", false, false):
				if not String(m.name).begins_with("garments"): continue
				for si in m.mesh.get_surface_count():
					var mt := m.get_surface_override_material(si) as ShaderMaterial
					print("surface ", m.name, " ", m.mesh.surface_get_material(si).resource_name, " ", mt.get_shader_parameter("color") if mt else "-", " motif ", mt.get_shader_parameter("motif") if mt else "-")
		if "nosheer" in OS.get_cmdline_user_args():
			for m: MeshInstance3D in r.skel.find_children("*", "MeshInstance3D", false, false):
				if String(m.name).contains("sheer"): m.visible = false
		var sheet := Image.create(CELL.x * MOVES.size(), CELL.y * 2, false, Image.FORMAT_RGBA8)
		for mi in MOVES.size():
			var mv: Array = MOVES[mi]
			if not r.library.has_animation(mv[0]): continue
			for side in 2:
				r.rotation.y = PI * 0.85 if side == 0 else PI * 0.15   # front three-quarter, then back three-quarter
				r.play("Idle", 0.0); r.anim.speed_scale = 1.0
				for f in 20: await physics_frame
				r.play(mv[0], 0.1, 1.0, true)
				var t0 := Time.get_ticks_msec()
				while (Time.get_ticks_msec() - t0) / 1000.0 < float(mv[1]) * r.length(): await physics_frame
				var hip := Vector3(0, 0.95, 0)
				cam.position = hip + Vector3(0, 0.25, 3.6); cam.look_at(hip + Vector3(0, -0.05, 0))
				await process_frame; await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				var s := img.get_size()
				var cw := int(s.y * float(CELL.x) / CELL.y)
				var crop := img.get_region(Rect2i((s.x - cw) / 2, 0, cw, s.y)); crop.convert(Image.FORMAT_RGBA8); crop.resize(CELL.x, CELL.y)
				sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(mi * CELL.x, side * CELL.y))
				r.position = Vector3.ZERO; r.model.position = Vector3.ZERO   # cancel root motion drift
		sheet.save_png("res://shots/outfit_%s.png" % id)
		print("sheet ", id)
		r.queue_free(); await process_frame
	quit()

func _look(id: String) -> Dictionary:
	var l := {mh = id, sword = true, female = id.begins_with("hero_f") or id in ["disciple_f", "alchemist", "keeper"]}
	if id.begins_with("hero"):
		var path := id.get_slice("_", 2)
		l.robe = Color("5f8f80"); l.trim = Color("1d4446"); l.pants = Color("cdc6b6") if l.female else Color("3e3b36"); l.skirt = Color("5f8f80").lerp(Color("efe9da"), 0.75)
		l.merge(Outfits.PATH_LOOK.get(path, {}), true)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("sub="): l.merge(Outfits.SUB_LOOK.get(a.substr(4), {}), true)
		return l
	var pal := {
		disciple = [Color("8d7a5c"), Color("4a3526")], elder = [Color("e9e4d6"), Color("1c4f5d")], archivist = [Color("3e5a6e"), Color("1a2630")],
		alchemist = [Color("7a4a2a"), Color("2e1e14")], keeper = [Color("8a7458"), Color("3b2c1f")],
		bandit = [Color("6e5238"), Color("2e241c")], demon = [Color("3f1428"), Color("b9301f")], boss = [Color("8e1a12"), Color("1d1414")],
	}
	for k in pal:
		if k in id:
			l.robe = pal[k][0]; l.trim = pal[k][1]
	return l
