extends Node
## Repeatable frame-time benchmark: godot --path . -- run=perf [spots=a,b] [secs=2.0] [toggles] [gfx=user|default] [out=DIR]
## Stands a throwaway character at fixed places with a fixed camera, clock and weather, and prints for each:
## the average and 95th-percentile frame, script time (idle + physics), render CPU and GPU time, triangles, draw calls.
## `toggles` then switches systems off one at a time at each spot. `out=` saves a screenshot per spot.

class Mark extends Node:   # runs first or last each frame, so the span between two marks is the time scripts took
	var cb: Callable; var pcb: Callable
	func _process(_d: float) -> void: cb.call()
	func _physics_process(_d: float) -> void: pcb.call()

var _t0 := 0; var _p0 := 0; var _idle := 0; var _phys := 0; var _ticks := 0
var args := {}
var out := ""

func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout

func _spots() -> Dictionary:   # name -> [position, camera yaw, pitch, height above ground]
	var tw: Vector2 = Terrain.settlements()[1].pos
	var out := {
		sect = [Vector2(0, -112), 0.0, -0.12, 0.3], sect_out = [Vector2(20, -170), 2.6, -0.1, 0.3],
		valley = [Vector2(-60, 70), 2.2, -0.12, 0.3], forest = [Vector2(210, -40), 1.0, -0.1, 0.3],
		camp = [Vector2(-172, 96), 1.2, -0.12, 0.3], town = [tw + Vector2(0, 14), 0.4, -0.12, 0.3],
		frost = [Vector2(60, 280), 3.0, -0.1, 0.3], wood = [Vector2(232, -20), 2.4, 0.05, 0.3], wood2 = [Vector2(180, -75), 5.2, 0.0, 0.3], sky = [Vector2(0, 40), 0.0, -0.25, 70.0],
		summit = [Vector2(30, 312), PI, -0.12, 0.3], tea = [Vector2(22, 90), -0.49, -0.12, 0.3], shrine = [Vector2(183, 132), -2.26, -0.12, 0.3],
		isles = [Vector2(136, 189), -1.2, -0.12, Isles.spot(4).y - Terrain.h(136, 189) + 0.4]}
	for k: String in Grounds.spots:   # each landmark's own ground, seen from 14 m on the valley side: g_<id>
		var o: Vector2 = Grounds.spots[k]; var q := o - o.normalized() * 14.0; out["g_" + k] = [q, atan2(q.x - o.x, q.y - o.y), -0.12, 0.3]
	var far := {}   # the landmarks and sects of the outer lands, from the road in and from their middle: far_<kind>, in_<kind>
	for v in Vistas.list(): far[v.kind] = v.pos
	for k in Terrain.PATH_HALLS: far[k] = Terrain.PATH_HALLS[k].pos
	for k in ["blood", "fang"]: far[k] = Terrain.SECT_HOMES[k].pos
	for k: String in far:
		var o: Vector2 = far[k]; var inn := -o.normalized(); var yaw := atan2(inn.x, inn.y)
		out["far_" + k] = [o + inn * 70.0, yaw, -0.1, 0.3]; out["in_" + k] = [o + inn * 24.0, yaw, -0.1, 0.3]
	for k: String in Domains.AT:   # the lands behind the sects: from the way in to each stop, looking at it: s_<path>_<n>
		for i in range(2, 8): var e: Vector2 = Domains._at(k, i, 0.0, 26.0); var c: Vector2 = Domains._at(k, i, 0.0, 0.0); out["s_%s_%d" % [k, i]] = [e, atan2(e.x - c.x, e.y - c.y), -0.1, 0.3]
	for i in Terrain.settlements().size(): var o: Vector2 = Terrain.settlements()[i].pos + Vector2(0, 30); out["v_%d" % i] = [o, 0.0, -0.1, 3.0]   # the settlements, and those behind the sects: v_<n>, v_<path>
	for k: String in Domains.TOWNS: var e := Domains.town_at(k, 0.0, 36.0); var c := Domains.town_at(k, 0.0, 0.0); out["v_" + k] = [e, atan2(e.x - c.x, e.y - c.y), -0.1, 0.3]
	return out

## Render time of the last frame; the improved build draws 3D in a view of its own, the original in the window.
func _vt(what: String, vp: RID) -> float:
	var at = Main.I.world.atmo
	if at.has_method("gpu_ms"): return at.call(what + "_ms")
	return RenderingServer.viewport_get_measured_render_time_gpu(vp) if what == "gpu" else RenderingServer.viewport_get_measured_render_time_cpu(vp)

func _view3d() -> Viewport:
	var at = Main.I.world.atmo
	return at.get("_sub") if at.get("_small") else get_viewport()

func measure(secs: float) -> Dictionary:
	var vp := get_viewport().get_viewport_rid()
	var ms := PackedFloat32Array(); var gpu := 0.0; var rc := 0.0; var setup := 0.0
	_idle = 0; _phys = 0; _ticks = 0
	await get_tree().process_frame
	_idle = 0; _phys = 0; _ticks = 0
	var t := Time.get_ticks_usec(); var last := t
	while Time.get_ticks_usec() - t < secs * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec(); ms.append((now - last) / 1000.0); last = now
		gpu += _vt("gpu", vp); rc += _vt("cpu", vp)
		setup += RenderingServer.get_frame_setup_time_cpu()
	var n := float(ms.size()); var tot := 0.0
	for x in ms: tot += x
	ms.sort()
	return {worst = ms[-1], ms = tot / n, p95 = ms[int(n * 0.95)], idle = _idle / n / 1000.0, phys = _phys / n / 1000.0, ticks = _ticks / n, rcpu = rc / n, setup = setup / n, gpu = gpu / n,
		tris = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, draws = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}

func line(label: String, r: Dictionary) -> void:
	if r.worst > 100.0: print("P|   (a stall of %d ms in the next line)" % r.worst)
	print("P|%-30s %6.2f ms (p95 %6.2f) %5.1f fps | scripts %5.2f + physics %5.2f | render cpu %5.2f + %4.2f | gpu %5.2f | %5.2f Mtri %5d draws" % [label, r.ms, r.p95, 1000.0 / r.ms, r.idle, r.phys, r.rcpu, r.setup, r.gpu, r.tris, int(r.draws)])

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args(): args[a.get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	out = args.get("out", "")
	seed(7)
	var a := Mark.new(); a.process_priority = -100000; a.process_physics_priority = -100000; a.process_mode = Node.PROCESS_MODE_ALWAYS
	a.cb = func(): _t0 = Time.get_ticks_usec()
	a.pcb = func(): _p0 = Time.get_ticks_usec()
	var b := Mark.new(); b.process_priority = 100000; b.process_physics_priority = 100000; b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.cb = func(): _idle += Time.get_ticks_usec() - _t0
	b.pcb = func(): _phys += Time.get_ticks_usec() - _p0; _ticks += 1
	add_child(a); add_child(b)
	var m := Main.I; var s: Dictionary = m.hud.settings
	s.vsync = false; s.fullscreen = args.has("full"); s.fps_cap = 0
	if args.get("gfx", "") == "user": s.shadows = "low"; s.lighting = "ps2"
	m.hud.apply_settings()
	var want := Vector2i(1920, 1080)   # window=WxH; the detail levels depend on it, so make sure it took
	if args.has("window"): want = Vector2i(int(args.window.get_slice("x", 0)), int(args.window.get_slice("x", 1)))
	if not args.has("full"):
		for i in 20:
			await wait(0.1)
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			elif DisplayServer.window_get_size() != want: DisplayServer.window_set_size(want)
			else: break
	if args.has("lodpx"): _view3d().mesh_lod_threshold = float(args.lodpx)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if args.has("save"):   # the character on disk, as it was left (work on a copy: this may save): time it, then what each part costs
		for x in DirAccess.get_files_at("user://saves"): if x.ends_with(".json"): G.slot = x.get_basename()
		m.start(false); await wait(3.0); m.player.god = true
		line("save: qi %d body %d, %s" % [G.lvl, G.blvl, m.player.state], await measure(2.0))
		await _cpu(m, 2.0); get_tree().quit(); return
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Perf"; m.start(true)
	await wait(0.6)
	var p := m.player
	G.lvl = 30; G.blvl = 30; p.dress(); p.god = true; p.state = "move"; p.hp = p.max_hp()
	if args.has("ssq"): RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50, 300); RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50, 300)
	G.time = float(args.get("time", "300")); m.world.atmo.weather_t = 1e9
	var secs := float(args.get("secs", "2.0"))
	if args.has("nohud"): m.hud.visible = false
	if args.has("alone"):   # pictures without anyone wandering through
		for f in m.director.foes: f.queue_free()
		m.world.spawn_zones.clear()
	if args.has("weather"): m.world.atmo.set_weather(args.weather)
	var spots := _spots()
	if args.has("trees"):   # where to stand to look at each kind of tree
		var seen := {}
		for t: MeshInstance3D in get_tree().get_nodes_in_group("tree"):
			var k := t.mesh.resource_path.get_file().get_basename(); var o := t.global_position
			if seen.has(k) or absf(Terrain.h(o.x + 5.0, o.z) - o.y) > 1.0 or Terrain.h(o.x, o.z) < 1.0: continue
			seen[k] = 1; print("P|tree %s:%.1f:%.1f scale %.2f" % [k, o.x, o.z, t.scale.x])
	if args.has("at"):   # own spots: name:x:z:yaw:pitch;...
		for e: String in args.at.split(";"):
			var f := e.split(":"); spots[f[0]] = [Vector2(float(f[1]), float(f[2])), float(f[3]), float(f[4]), 0.3]
	var names: Array = args.spots.split(",") if args.has("spots") else spots.keys()
	print("P|%s, window %s, 3D at %d lines, %s lighting, %s shadows" % [RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size(), roundi((_view3d() as Variant).size.y * _view3d().scaling_3d_scale), s.lighting, s.shadows])
	for n in names:
		var sp: Array = spots[n]; var q: Vector2 = sp[0]
		p.global_position = Vector3(q.x, Terrain.h(q.x, q.y) + sp[3], q.y); p.velocity = Vector3.ZERO
		p.ride = sp[3] > 5.0 and n != "isles"; p.ride_y = p.global_position.y; p.qi = p.max_qi()
		m.cam.yaw = sp[1]; m.cam.pitch = sp[2]; m.cam.dist = 5.2; m.cam.target = p.global_position
		await wait(3.0 if n == names[0] else 2.2)   # let zones fill, grass stream in and shaders compile
		m.cam.yaw = sp[1]; p.qi = p.max_qi()
		line(n, await measure(secs))
		if out != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
		if args.has("toggles"): await _toggles(n, m, secs)
		if args.has("combos"):   # other graphics settings, as in combos=retro:false;retro:false,res:native
			var was := Atmosphere.gfx.duplicate(); var ci := 0
			for c: String in args.combos.split(";"):
				Atmosphere.gfx = was.duplicate()
				for kv in c.split(",", false): var f := kv.split(":"); Atmosphere.gfx[f[0]] = f[1] if f[1] not in ["true", "false"] else f[1] == "true"
				m.world.atmo.apply_gfx(); await wait(0.9)
				line("  " + c, await measure(secs)); ci += 1
				if out != "":
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/combo%d.png" % [out, ci])
			Atmosphere.gfx = was; m.world.atmo.apply_gfx()
		if args.has("busy"): await _busy(n, m, secs)
		if args.has("cpu"): await _cpu(m, secs)
	print("P|done")
	get_tree().quit()

## Each toggle: [name, off, on]. Costs are measured against a fresh baseline right before, since foes wander.
func _toggles(_n: String, m: Main, secs: float) -> void:
	var at := m.world.atmo; var env := at.env; var fl := m.world.flora
	var chars: Array = m.npcs + m.director.foes + [m.player]
	var vis := func(nodes: Array, v: bool) -> void: for x in nodes: if is_instance_valid(x): x.visible = v
	var pm := func(nodes: Array, v: bool) -> void: for x in nodes: if is_instance_valid(x): x.process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED
	var trees := get_tree().get_nodes_in_group("tree")
	var under := fl.get_children().filter(func(x): return x is MultiMeshInstance3D)
	var rocks := fl.get_children().filter(func(x): return x is MeshInstance3D and not x.is_in_group("tree"))
	var builds := m.world.get_children().filter(func(x): return x is Node3D and not (x is GeometryInstance3D) and not (x in [at, fl, m.world.terrain]) and not (x is Label3D) and not (x is Pickup))
	var near := chars.filter(func(x): return is_instance_valid(x) and x.visible)
	var cloths := m.find_children("*", "ClothSim", true, false)
	var T := [
		["shadows", func(): at.sun.shadow_enabled = false, func(): at.sun.shadow_enabled = at.gfx.shadows != "off"],
		["SSAO+SSIL", func(): env.ssao_enabled = false; env.ssil_enabled = false, func(): env.ssao_enabled = at.gfx.lighting == "enhanced"; env.ssil_enabled = env.ssao_enabled],
		["fine SSAO+SSIL", func(): RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50, 300); RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50, 300),
			func(): RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300); RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50, 300)],
		["finer characters", func(): for c in chars: if is_instance_valid(c): for g in c.find_children("*", "GeometryInstance3D", true, false): g.lod_bias = 1.0,
			func(): for c in chars: if is_instance_valid(c): for g in c.find_children("*", "GeometryInstance3D", true, false): g.lod_bias = 2.0],
		["volumetric fog", func(): env.volumetric_fog_enabled = false, func(): env.volumetric_fog_enabled = at.gfx.lighting == "enhanced"],
		["realtime sky light", func(): env.sky.process_mode = Sky.PROCESS_MODE_QUALITY, func(): env.sky.process_mode = Sky.PROCESS_MODE_REALTIME],
		["glow", func(): env.glow_enabled = false, func(): env.glow_enabled = at.gfx.glow],
		["glow bicubic upscale", func(): RenderingServer.environment_glow_set_use_bicubic_upscale(false), func(): RenderingServer.environment_glow_set_use_bicubic_upscale(true)],
		["sky light refresh", func(): _freeze_sky(m, true), func(): _freeze_sky(m, false)],
		["ambient from sky", func(): env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED, func(): env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY],
		["retro filter", func(): at._post_mat.shader = _plain(), func(): at._post_mat.shader = load("res://shaders/ps2.gdshader")],
		["whole 3D world", func(): m.world.visible = false; vis.call(near, false), func(): m.world.visible = true; vis.call(near, true)],
		["trees", vis.bind(trees, false), vis.bind(trees, true)],
		["undergrowth", vis.bind(under, false), vis.bind(under, true)],
		["rocks", vis.bind(rocks, false), vis.bind(rocks, true)],
		["grass", vis.bind([fl.grass], false), vis.bind([fl.grass], true)],
		["buildings", vis.bind(builds, false), vis.bind(builds, true)],
		["terrain", vis.bind([m.world.terrain], false), vis.bind([m.world.terrain], true)],
		["characters drawn (%d)" % near.size(), vis.bind(near, false), vis.bind(near, true)],
		["character logic", pm.bind(near, false), pm.bind(near, true)],
		["cloth", func(): for c in cloths: if is_instance_valid(c): c.active = false, func(): for c in cloths: if is_instance_valid(c): c.active = true],
		["HUD", func(): m.hud.visible = false; m.hud.process_mode = Node.PROCESS_MODE_DISABLED, func(): m.hud.visible = true; m.hud.process_mode = Node.PROCESS_MODE_ALWAYS],
		["pickups", pm.bind(m.world.pickups, false), pm.bind(m.world.pickups, true)],
	]
	var only: Array = args.only.split(",") if args.has("only") else []
	for t in T:
		if only.size() and not only.any(func(o): return t[0].begins_with(o)): continue
		var b0 := await measure(secs * 0.4)
		(t[1] as Callable).call(); await get_tree().process_frame; await get_tree().process_frame; await get_tree().process_frame
		var r := await measure(secs * 0.6)
		(t[2] as Callable).call(); await get_tree().process_frame; await get_tree().process_frame; await get_tree().process_frame
		print("P|   without %-26s saves %6.2f ms | scripts %+5.2f physics %+5.2f | render cpu %+5.2f | gpu %+6.2f | %+6.2f Mtri %+5d draws" % [t[0], b0.ms - r.ms, r.idle - b0.idle, r.phys - b0.phys, r.rcpu - b0.rcpu, r.gpu - b0.gpu, r.tris - b0.tris, int(r.draws - b0.draws)])

func _plain() -> Shader:
	var s := Shader.new(); s.code = "shader_type canvas_item; uniform sampler2D screen : hint_screen_texture, filter_nearest; void fragment() { COLOR = vec4(texture(screen, SCREEN_UV).rgb, 1.0); }"
	return s

func _freeze_sky(m: Main, on: bool) -> void:   # same sky, but nothing in it changes, so its light map is not rebuilt
	var at := m.world.atmo
	at.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if on:
		var s := Shader.new(); s.code = (load("res://shaders/sky.gdshader") as Shader).code.replace("TIME", "5.0"); at.sky_mat.shader = s
	else: at.sky_mat.shader = load("res://shaders/sky.gdshader")

## `cpu`: what each kind of object costs in scripts, by stopping it: per physics tick (60 a second) and per drawn frame.
func _cpu(m: Main, secs: float) -> void:
	var by := {}
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == self or n.get_parent() == self: continue
		if n.get_script() and n.can_process() and (n.is_processing() or n.is_physics_processing()):
			var k: String = n.get_script().get_global_name() if n.get_script().get_global_name() else n.get_script().resource_path.get_file()
			if k == "" : k = n.get_class() + " in " + str(n.get_parent().name)
			if not by.has(k): by[k] = []
			by[k].append(n)
		for c in n.get_children(): stack.append(c)
	for a: AnimationMixer in m.find_children("*", "AnimationMixer", true, false):
		if a.can_process() and a.is_active():
			if not by.has("animation"): by["animation"] = []
			by["animation"].append(a)
	var base := await measure(secs)
	print("P|   scripts %.2f ms a frame, %.2f ms a tick, rest of the frame %.2f ms" % [base.idle, base.phys / maxf(0.01, base.ticks), base.ms - base.idle - base.phys])
	for k in by:
		var nodes: Array = by[k].filter(func(x): return is_instance_valid(x))
		var st := nodes.map(func(x): return [x.is_processing(), x.is_physics_processing(), x.is_active() if x is AnimationMixer else false])
		for x in nodes:
			if x is AnimationMixer: x.active = false
			else: x.set_process(false); x.set_physics_process(false)
		var r := await measure(secs * 0.5)
		for i in nodes.size():
			if not is_instance_valid(nodes[i]): continue
			if nodes[i] is AnimationMixer: nodes[i].active = st[i][2]
			else: nodes[i].set_process(st[i][0]); nodes[i].set_physics_process(st[i][1])
		var df: float = base.idle - r.idle; var dt: float = base.phys / maxf(0.01, base.ticks) - r.phys / maxf(0.01, r.ticks)
		if absf(df) > 0.02 or absf(dt) > 0.05: print("P|   %-22s x%-3d  %5.2f ms a frame  %5.2f ms a tick" % [k, nodes.size(), df, dt])

## `busy`: processor time per frame over all threads, at a steady 60 fps, whole and without some systems. Unlike the frame
## time it leaves out waiting for the GPU or the screen, so it still means something when those are the limit. (macOS, Linux)
func _cputime() -> float:
	var o := []; OS.execute("ps", ["-o", "cputime=", "-p", str(OS.get_process_id())], o)
	var p: PackedStringArray = str(o[0]).strip_edges().split(":"); return float(p[-1]) + 60.0 * float(p[-2])

func _busy(n: String, m: Main, secs: float) -> void:
	Engine.max_fps = 60
	var run := func() -> float:
		await wait(0.15)
		var f0 := Engine.get_frames_drawn(); var c := _cputime(); await wait(secs); return (_cputime() - c) * 1000.0 / maxf(1.0, Engine.get_frames_drawn() - f0)
	var foes: Array = m.director.foes.filter(func(e): return is_instance_valid(e) and e.visible)
	var folk: Array = m.npcs.filter(func(e): return is_instance_valid(e) and e.visible)
	var mx := m.find_children("*", "AnimationMixer", true, false).filter(func(x): return x.can_process() and x.is_active())
	var cl := m.find_children("*", "ClothSim", true, false)
	var on := func(list: Array, v: bool, prop: String) -> void: for x in list: if is_instance_valid(x): x.set(prop, v)
	var all: float = await run.call()
	print("P|%-10s busy %5.2f ms a frame at %d fps (%d foes, %d folk, %d animated)" % [n, all, Engine.get_frames_per_second(), foes.size(), folk.size(), mx.size()])
	for t in [["cloth", on.bind(cl, false, "active"), on.bind(cl, true, "active")], ["animation", on.bind(mx, false, "active"), on.bind(mx, true, "active")],
			["foe logic", func(): for f in foes: if is_instance_valid(f): f.set_physics_process(false), func(): for f in foes: if is_instance_valid(f): f.set_physics_process(true)],
			["HUD", func(): m.hud.visible = false; m.hud.process_mode = Node.PROCESS_MODE_DISABLED, func(): m.hud.visible = true; m.hud.process_mode = Node.PROCESS_MODE_ALWAYS],
			["3D drawing", func(): _view3d().disable_3d = true, func(): _view3d().disable_3d = false]]:
		if args.has("only") and not t[0].begins_with(args.only): continue
		(t[1] as Callable).call(); var r: float = await run.call(); (t[2] as Callable).call()
		var again: float = await run.call()
		print("P|    %-12s %5.2f ms" % [t[0], (all + again) * 0.5 - r]); all = again
	Engine.max_fps = 0
