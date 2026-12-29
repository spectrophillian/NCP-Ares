extends Node
## The cultivation seal from above and from the seat, realm by realm: godot --path . -- run=seal_shot kind=qi|body path=righteous|demonic|beast realms=12,13,24,... at=x:z|isle (the best grounds of the realm) out=DIR   (throwaway slot)
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func cost() -> Array:   # [render ms on the processor, on the graphics card, draw calls], over a second
	var c := 0.0; var g := 0.0; var n := 0; var at: Atmosphere = Main.I.world.atmo; var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 1000: await get_tree().process_frame; c += at.cpu_ms(); g += at.gpu_ms(); n += 1
	return [c / n, g / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
func _ready() -> void:
	AudioServer.set_bus_mute(0, true); var args := {}; for a in OS.get_cmdline_user_args(): args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var m := Main.I; await wait(0.5); G.slot = "zz_autotest"; G.reset(); G.char_name = "Seal"; m.start(true); await wait(1.0); G.path = args.get("path", "")
	var p := m.player; p.god = true; var body: bool = args.get("kind", "qi") == "body"; var out: String = args.get("out", "res://shots"); m.world.atmo.weather_t = 1e9; G.time = float(args.get("time", "300")); m.hud.visible = false; var tag := "%s_%s" % [args.get("path", "none"), "body" if body else "qi"]
	for f in m.director.foes: f.queue_free()
	m.world.spawn_zones.clear(); var q := Vector2(235, 1138); var isle: bool = args.get("at", "") == "isle"; if args.has("at") and not isle: q = Vector2(float(args.at.get_slice(":", 0)), float(args.at.get_slice(":", 1)))
	for r in String(args.get("realms", "12,13,24,60,120,200,300")).split(","):
		G.lvl = (int(r) - 1) * 9; G.blvl = G.lvl; p.state = "move"; p.velocity = Vector3.ZERO; p.global_position = Vector3(q.x, Terrain.h(q.x, q.y) + 0.2, q.y)
		if isle:   # (the isles near your realm are built once you are in it)
			await wait(1.5); var t0 := Tiers.of(G.realm(), body)
			if Isles.live.has(t0): p.global_position = (Isles.live[t0].tz if body else Isles.live[t0].arr).pos + Vector3(0, 0.3, 0)
		await wait(0.4); p.state = "train" if body else "sit"
		var t := Time.get_ticks_usec(); p._step_taiji(0.0); t = Time.get_ticks_usec() - t; await wait(1.6)
		m.cam.pitch = -0.95; m.cam.dist = m.cam.max_dist(); await wait(1.0); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/seal_%s_%03d.png" % [out, tag, int(r)])
		if args.has("seat"): m.cam.pitch = -0.3; m.cam.dist = 9.0; await wait(1.0); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/seal_%s_%03d_seat.png" % [out, tag, int(r)])
		print("realm %s: %.1f m, built in %.1f ms, state %s, camera %.0f m" % [r, p.taiji.reach(), t / 1000.0, p.state, m.cam.dist])
		if args.has("cost"):
			m.cam.dist = m.cam.max_dist(); m.cam.pitch = -0.95; await wait(1.0); var a: Array = await cost(); p.taiji.visible = false; p.set_physics_process(false); p.taiji.hide(); await wait(0.3); var b: Array = await cost(); p.set_physics_process(true)
			print("the seal costs %.2f ms on the processor, %.2f ms on the graphics card, %d draw calls (the view without it: %.2f, %.2f, %d)" % [a[0] - b[0], a[1] - b[1], a[2] - b[2], b[0], b[1], b[2]])
	G.wipe(); get_tree().quit()
