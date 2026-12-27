extends SceneTree
## cost2.gd : twelve kinds of foe as the game dresses them: triangles, draw calls, GPU time, time to put one in the world. Run it in the old and in the new game folder
const KINDS := ["bandit", "rogue", "assassin", "demon", "blood", "riverblade", "fang", "enforcer", "guard", "icewraith", "master", "boss"]
func info(k: int) -> int: return RenderingServer.get_rendering_info(k)
func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720); root.mesh_lod_threshold = 28.0 * 720.0 / 1080.0
	var cam := Camera3D.new(); root.add_child(cam); cam.position = Vector3(0, 1.6, 7.0); cam.make_current(); var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.4, 0); sun.shadow_enabled = true; root.add_child(sun)
	var R = load("res://scripts/actors/rig.gd"); var F = load("res://scripts/actors/foe.gd"); var t0 := Time.get_ticks_usec(); R.preload_models(); print("COST load all models %.0f ms, video memory after %.0f MB" % [(Time.get_ticks_usec() - t0) / 1000.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	for f in 30: await process_frame
	var base := {}
	for dist: float in [0.0, 8.0, 25.0]:
		cam.position.z = 7.0 + dist
		for f in 30: await process_frame
		base[dist] = [info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
	var ts := []
	for n in 3:   # the first time a kind appears counts as well
		for i in 12:
			var e = F.new(); e.process_mode = Node.PROCESS_MODE_DISABLED; root.add_child(e); var t := Time.get_ticks_usec(); e.setup(KINDS[i], 10, Vector3((i % 6 - 2.5) * 1.1, 0, -float(i / 6) * 2.5)); ts.append((Time.get_ticks_usec() - t) / 1000.0)
			e.rig.process_mode = Node.PROCESS_MODE_ALWAYS; e.rig.scale = Vector3.ONE; e.rig.play("Idle", 0.0)
			if n < 2: e.queue_free()
		await process_frame
	for dist: float in [0.0, 8.0, 25.0]:
		cam.position.z = 7.0 + dist; var g := 0.0; var c := 0.0
		for f in 30: await process_frame
		for f in 120: await process_frame; g += RenderingServer.viewport_get_measured_render_time_gpu(vp); c += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		print("COST at %d m: %d triangles, %d draw calls, GPU %.2f ms, CPU %.2f ms (12 people with shadows)" % [7 + dist, info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) - base[dist][0], info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) - base[dist][1], g / 120, c / 120])
	var first := ts.slice(0, 12); var later := ts.slice(12); first.sort(); later.sort(); print("COST put one in the world: first time %.1f ms (worst %.1f), later %.1f ms (worst %.1f)" % [first[6], first[-1], later[12], later[-1]])
	quit()
