extends SceneTree
## A line-up of characters: each one from the front, from the back, and the face close by.
##   xvfb-run -n 171 -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . -s tools/cast_shot.gd -- out=<png> [anim=Idle] <id> ...
## An id is one of the people of the valley (Cast.WHO), or a hero's model (assets/chars/mh/<id>.gltf).

const CELL := Vector2i(330, 560)

func _init() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(900, 900)
	var out := "res://shots/cast.png"; var clip := "Idle"; var ids := []; var face := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		elif a.begins_with("anim="): clip = a.substr(5)
		elif a == "noface": face = false
		elif a == "crossbow": pass
		else: ids.append(a)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6d7b80")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a0a8b0"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.7, 0.5, 0); sun.light_energy = 2.2; sun.shadow_enabled = true; root.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; root.add_child(fl)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 26
	var rows := 3 if face else 2
	var sheet := Image.create(CELL.x * ids.size(), CELL.y * 2 + (CELL.x if face else 0), false, Image.FORMAT_RGBA8)
	for i in ids.size():
		var r = load("res://scripts/actors/rig.gd").new(); root.add_child(r); r.setup(_look(ids[i])); r.play(clip, 0.0)
		var k: float = r.scale.x
		for f in 40: await physics_frame
		for side in rows:
			r.rotation.y = [PI * 0.9, PI * 0.1, PI * 0.88][side]
			for f in 6: await physics_frame
			if side < 2: cam.position = Vector3(0, 1.08 * k, 4.6 * k); cam.look_at(Vector3(0, 0.97 * k, 0))
			else:
				var hb: Vector3 = (r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("Head"))).origin + Vector3(0, 0.08 * k, 0)
				cam.position = hb + Vector3(0, 0.02, 1.15 * k); cam.look_at(hb)
			await process_frame; await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image(); var s := img.get_size(); var want := CELL if side < 2 else Vector2i(CELL.x, CELL.x); var cw := int(s.y * float(want.x) / want.y)
			var crop := img.get_region(Rect2i((s.x - cw) / 2, 0, cw, s.y)); crop.convert(Image.FORMAT_RGBA8); crop.resize(want.x, want.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, want), Vector2i(i * CELL.x, side * CELL.y))
		r.queue_free(); await process_frame
	sheet.save_png(out); print("sheet ", out)
	quit()

func _look(id: String) -> Dictionary:
	if Cast.WHO.has(id): return Cast.look(id)
	return {mh = id, sword = not ("crossbow" in OS.get_cmdline_user_args()), crossbow = "crossbow" in OS.get_cmdline_user_args(), female = id.ends_with("_f") or id in ["alchemist", "keeper"], robe = Color("5f8f80"), trim = Color("1d4446"), path = id.trim_prefix("mc_").trim_suffix("_f") if id.begins_with("mc_") and not "fighter" in id else ""}
