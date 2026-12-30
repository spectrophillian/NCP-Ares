extends Node
## Photographs the inner valley's places from a free camera: godot --path . -- run=place_shot [places=summit,tea,shrine,isles,sect] [out=DIR]
## [only=name,name] [phase=0.3 (time of day)] Plays as a throwaway character (slot zz_autotest), wiped at the end.

## place -> [ground point, {shot: [eye, target]}], both relative to the ground point
func _places() -> Dictionary:
	var su := Vector3(Terrain.SUMMIT.x, Terrain.SUMMIT_H, Terrain.SUMMIT.y)
	var sh := Vector3(Terrain.SHRINE.x, Terrain.SHRINE_H, Terrain.SHRINE.y)
	var tea := Vector3(30, Terrain.h(30, 81), 75)
	var out := {
		summit = [su, {far = [Vector3(-10, 26, -150), Vector3(0, 0, 0)], gate = [Vector3(-7, 5.5, -50), Vector3(-2, 6, -20)], air = [Vector3(-46, 36, -42), Vector3(0, 0, 2)],
			centre = [Vector3(-2, 2.6, -17), Vector3(1, 5, 16)], south = [Vector3(5, 3, 26), Vector3(-2, 6, -24)], altar = [Vector3(9, 3.2, 1), Vector3(-1, 2.5, 14)], side = [Vector3(27, 4, -6), Vector3(-18, 4, 4)], back = [Vector3(-30, 13, 2), Vector3(4, 4, 30)], foot = [Vector3(94, -60, -140), Vector3(66, -46, -100)], shelf = [Vector3(56, -13, -48), Vector3(44, -16, -68)]}],
		tea = [tea, {front = [Vector3(5, 4, 24), Vector3(0, 3.5, 0)], road = [Vector3(-26, 5, -10), Vector3(0, 3, 0)], air = [Vector3(-20, 18, 24), Vector3(0, 2, 0)], porch = [Vector3(1.5, 3.4, 8.5), Vector3(-1, 3, -4)],
			back = [Vector3(16, 9, -18), Vector3(0, 3, 0)], garden = [Vector3(17, 5, 18), Vector3(2, 2, 4)], counter = [Vector3(-2.4, 2.3, 3.2), Vector3(0.6, 1.6, -3)], cross = [Vector3(-30, 3.5, -16), Vector3(-8, 2, -2)]}],
		shrine = [sh, {road = [Vector3(-40, 14, -33), Vector3(0, 2, 0)], gate = [Vector3(-28.5, 5.2, -24.0), Vector3(-10, 5, -7)], front = [Vector3(-9, 3.0, 14), Vector3(5, 4.5, -11)], air = [Vector3(22, 24, 27), Vector3(1, 0, -6)],
			altar = [Vector3(-7.5, 2.4, 5.5), Vector3(2.5, 3.4, -4)], temple = [Vector3(1.8, 2.8, -3.2), Vector3(8.6, 4.6, -16.5)], idol = [Vector3(6.6, 2.7, -10.2), Vector3(8.6, 4.2, -17.5)], side = [Vector3(-20, 4, 20), Vector3(0, 3, 0)], back = [Vector3(28, 12, -26), Vector3(6, 3, -10)], font = [Vector3(-4, 4, -12), Vector3(-11, 1.5, -26)]}],
		isles = [Isles.spot(4), {far = [Vector3(-46, 16, 58), Vector3(22, -4, 0)], air = [Vector3(-22, 26, 34), Vector3(6, -1, -2)], hall = [Vector3(6, 3, 6), Vector3(-4, 4, -15)], pavilion = [Vector3(-9, 3.4, 4), Vector3(4, 3, 15)],
			gate = [Vector3(3, 3, 3), Vector3(20, 4, 0)], bridge = [Vector3(28, 12, 34), Vector3(42, -3, 0)], deck = [Vector3(23.5, 2.2, 0.6), Vector3(60, -1, 0)], hunt = [Vector3(62, 0.4, 3), Vector3(84, -2, 0)], huntair = [Vector3(106, 18, 26), Vector3(78, -4, 0)], pair = [Vector3(30, 26, 92), Vector3(38, -6, 0)], under = [Vector3(-20, -26, 40), Vector3(10, -8, 0)]}],
		storm = [Isles.spot(6), {far = [Vector3(-46, 16, 58), Vector3(22, -4, 0)], air = [Vector3(-24, 24, 32), Vector3(4, 0, -4)], hall = [Vector3(4, 3, 8), Vector3(2, 5, -16)], gate = [Vector3(3, 3, 3), Vector3(20, 4, 0)], ring = [Vector3(2, 3.4, 4), Vector3(-15, 1, 10)], stone = [Vector3(3, 2.6, 5), Vector3(5, 2.4, 15)],
			bridge = [Vector3(28, 12, 34), Vector3(42, -3, 0)], hunt = [Vector3(62, 0.4, 3), Vector3(84, 1, -4)], huntair = [Vector3(106, 18, 26), Vector3(78, 0, -4)], pair = [Vector3(30, 26, 92), Vector3(38, -6, 0)], under = [Vector3(-20, -26, 40), Vector3(10, -8, 0)], sect = [Vector3(268, -190, 60), Vector3(38, -6, 0)]}],
		terrace = [Vector3(120, 96, -150), {far = [Vector3(-34, 4, 34), Vector3(0, -4, 0)], air = [Vector3(16, 14, 20), Vector3(0, 0, 0)], on = [Vector3(-9, 2.2, 5), Vector3(4, 3, -4)]}],
		sect = [Vector3(0, Terrain.SECT_H + 0.15, -175), {hall = [Vector3(5, 4, 34), Vector3(0, 9, -20)], gate = [Vector3(3, 4, 40), Vector3(0, 8, 72)], garden = [Vector3(16, 4, 14), Vector3(30, 4, -14)], air = [Vector3(50, 34, 60), Vector3(0, 0, -5)]}],
	}
	for i: int in [8, 10]: out["isle%d" % i] = [Isles.spot(i), out.isles[1]]   # with build=8,10
	# every training and cultivation ground: from the air and from a walker's height
	var g := {yard = Vector2(24, -122), ford = Vector2(-28.3, 7.5), ember = Vector2(94, 102.8), scorch = Vector2(-223.5, 279), frost = Vector2(36, 278), glade = Vector2(234.7, -52.3), font = Vector2(194, 125.3), camp = Terrain.CAMP}
	for t in Terrain.settlements(): g[(t.n as String).get_slice(" ", 0).to_lower()] = t.pos
	for k in Terrain.SECT_HOMES: if k != "azure": g[k] = Terrain.SECT_HOMES[k].pos
	for k in Terrain.PATH_HALLS: g[k] = Terrain.PATH_HALLS[k].pos
	for v in Vistas.list(): g[v.kind] = v.pos
	for k: String in g:
		var big: bool = (g[k] as Vector2).length() > 500.0 or k == "camp"; var o: Vector2 = g[k]; var q := (-o).normalized() if big else Vector2(0.55, 0.83)
		var R := 46.0 if big else 15.0; var c := Vector3(o.x, Terrain.h(o.x, o.y), o.y)
		out[k] = [c, {air = [Vector3(q.x * R, R * 0.7, q.y * R), Vector3.ZERO], eye = [Vector3(q.y * R * 0.6, 0, -q.x * R * 0.6), Vector3(0, 1.5, 0)]}]
		var e: Vector3 = c + out[k][1].eye[0]; out[k][1].eye[0].y = maxf(Terrain.h(e.x, e.z) - c.y, 0.0) + 2.4
	for k: String in Grounds.spots:   # the landmarks' own grounds, as g_<id>
		var o: Vector2 = Grounds.spots[k]; var lift: float = {terraces = 9.9, colossus = Sage.PALM.y}.get(k, 0.0); var c := Vector3(o.x, Terrain.h(o.x, o.y) + lift, o.y); var u := -o.normalized(); var v := u.orthogonal()
		if k == "colossus": c.y = Terrain.h(Grounds._vista(k).x, Grounds._vista(k).y) + lift
		out["g_" + k] = [c, {air = [Vector3(u.x * 17.0 + v.x * 6.0, 12.0, u.y * 17.0 + v.y * 6.0), Vector3(0, 0.5, 0)], eye = [Vector3(v.x * 13.5 + u.x * 6.0, 2.6 - lift * 0.0, v.y * 13.5 + u.y * 6.0), Vector3(0, 1.6, 0)]}]
	for k: String in Terrain.PATH_HALLS:   # the path halls' terrace (c_) and proving ring (t_)
		for q: Array in [["c_", Sects.PLAN[k].terrace.x, Sects.PLAN[k].terrace.y], ["t_", Sects.PLAN[k].ring.x, Sects.PLAN[k].ring.y]]: var o := Grounds._in(Terrain.PATH_HALLS[k].pos, q[1], q[2]); out[q[0] + k] = [Vector3(o.x, Terrain.h(o.x, o.y), o.y), {eye = [Grounds._frame(Terrain.PATH_HALLS[k].pos) * Vector3(4.0 if q[1] < 0.0 else -6.0, 4.6, 11.0), Vector3(0, 0.8, 0)]}]
	for k: String in Domains.LANDS:   # the lands behind the sects: l_<land> from high up, s_<land>_<n> for a stop, h_<land>_<n> for a hunting ground
		var L: Dictionary = Domains.LANDS[k]; var home := Terrain.SECT_HOMES[k].pos as Vector2 if Terrain.SECT_HOMES.has(k) else Terrain.PATH_HALLS[k].pos as Vector2
		var out_ := home.normalized(); var side := out_.orthogonal(); var m := home + out_ * 60.0; var mc := Vector3(m.x, Terrain.h(m.x, m.y), m.y)
		out["l_" + k] = [mc, {air = [Vector3(-out_.x * 90.0, 95.0, -out_.y * 90.0), Vector3(out_.x * 150.0, 0, out_.y * 150.0)], low = [Vector3(side.x * 14.0, 6.0, side.y * 14.0), Vector3(out_.x * 90.0, 6.0, out_.y * 90.0)]}]
		var trees := Main.I.world.flora.get_children().filter(func(t): return t.is_in_group("tree") and Domains.land_at(t.position.x, t.position.z, 0.62) == k and Vector2(t.position.x, t.position.z).length() > 800.0); var best := Vector3.ZERO; var most := -1
		for t in trees:   # f_<land>: its thickest grove
			var c := trees.filter(func(o): return t.position.distance_to(o.position) < 32.0).size(); if c > most: most = c; best = t.position
		var cam := func(a: float) -> Vector3: var e := Vector2.from_angle(a) * 30.0; return Vector3(e.x, Terrain.h(best.x + e.x, best.z + e.y) - best.y + 5.0, e.y)
		out["f_" + k] = [best, {one = [cam.call(0.6), Vector3(0, 4.0, 0)], two = [cam.call(2.9), Vector3(0, 4.0, 0)]}]
		for i in range(2, 2 + (L.stops.size() if L.has("stops") else 0)):
			var c := Domains.stop(k, i); var B := Domains.frame(k, i)
			out["s_%s_%d" % [k, i]] = [c, {air = [B * Vector3(14, 24, 34), Vector3(0, 0, -3)], eye = [B * Vector3(3, 2.6, 27), Vector3(0, 3.0, -6)], side = [B * Vector3(-25, 5, 8), Vector3(0, 2.0, 0)]}]
		for i in L.hunts.size():
			var q: Array = L.hunts[i]; var c := Vector3(q[0], Terrain.h(q[0], q[1]), q[1])
			out["h_%s_%d" % [k, i]] = [c, {air = [Vector3(20, 20, 26), Vector3.ZERO], eye = [Vector3(24, 3.0, 6), Vector3(0, 1.8, 0)]}]
	out["s_pit"] = [Domains.stop("demonic", 7), {air = [Vector3(30, 44, -84), Vector3(0, 0, 0)], eye = [Domains.frame("demonic", 7) * Vector3(9, 2.6, 21), Vector3(0, 2, -6)], bridge = [Domains.frame("demonic", 7) * Vector3(5, 17.5, 97), Vector3(0, 13, 30)], rim = [Domains.frame("demonic", 7) * Vector3(6, 16, 35), Vector3(-3, 0, -6)]}]
	out["w_vale"] = [Vector3(115, 29.6, 1045), {air = [Vector3(-60, 34, -80), Vector3(0, 0, 0)], eye = [Vector3(-40, 4, -44), Vector3(10, 0, 4)]}]
	out["w_abyss"] = [Vector3(-150, 15.4, -1035), {air = [Vector3(40, 60, -130), Vector3(0, -4, 0)], eye = [Vector3(6, 6, -100), Vector3(0, 0, 0)]}]
	out["w_stream"] = [Vector3(-985, 50.8, 12), {air = [Vector3(70, 34, 60), Vector3(-20, 0, 0)], eye = [Vector3(8, 3.2, 11), Vector3(-40, 1, -8)], lip = [Vector3(130, 10, 50), Vector3(196, -6, 62)], fall = [Vector3(300, -24, 60), Vector3(200, -12, 63)], spring = [Vector3(-188, 15, -46), Vector3(-219, 12, -62)], source = [Vector3(-196, 13.4, -48), Vector3(-219, 13.5, -62)]}]
	var rx := -Terrain.RIVER_END; out["w_river"] = [Vector3(rx, 0, Terrain.river_z(rx)), {far = [Vector3(74, 20, 34), Vector3(4, 22, 0)], near = [Vector3(38, 40, -12), Vector3(3, 34, 0)], foot = [Vector3(30, 5, 12), Vector3(4, 9, 0)]}]
	for v in Vistas.list(): out["r_" + v.kind] = [Vistas.ground(v), {air = [Vector3(4, 15, 24), Vector3(-1, 0, 0)]}]   # a realm's own grounds there
	var sight := {righteous = {front = [Vector3(1.8, 3.2, 56), Vector3(0, 9, 0)], air = [Vector3(-46, 40, 62), Vector3(0, 6, -12)], court = [Vector3(-9, 3, 17), Vector3(3, 8, -20)], hall = [Vector3(9, 5.6, -11), Vector3(-3, 8, -30)], side = [Vector3(-33, 3, 14), Vector3(-14, 4, -10)], top = [Vector3(0, 95, 0.5), Vector3(0, 0, 0)]},
		demonic = {front = [Vector3(1.8, 3.2, 52), Vector3(0, 9, 0)], air = [Vector3(-52, 44, 48), Vector3(0, 2, -14)], bridge = [Vector3(1, 2.2, 14), Vector3(2, 8, -20)], isle = [Vector3(6, 3.4, 2), Vector3(1, 8, -24)], terrace = [Vector3(-9, 4, 2), Vector3(-24, 2, -6)], top = [Vector3(0, 100, -11.5), Vector3(0, 0, -12)]},
		beast = {front = [Vector3(1.8, 3.2, 60), Vector3(0, 7, 0)], air = [Vector3(-48, 40, 52), Vector3(0, 3, -10)], ribs = [Vector3(0.6, 2.4, 41), Vector3(0, 5, 0)], fire = [Vector3(-13, 3.2, 14), Vector3(5, 5, -20)], den = [Vector3(6, 3, -14), Vector3(-1, 6, -30)], top = [Vector3(0, 95, 0.5), Vector3(0, 0, 0)]},
		fang = {front = [Vector3(1.8, 3.2, 60), Vector3(0, 6, 0)], air = [Vector3(-52, 40, 58), Vector3(0, 3, -6)], court = [Vector3(13, 4, 27), Vector3(-6, 5, -20)], hall = [Vector3(-7, 3, -4), Vector3(3, 6, -24)], forge = [Vector3(-14, 3, -4), Vector3(-26, 3, -14)], cages = [Vector3(18, 3, -7), Vector3(30, 1.4, -14)], top = [Vector3(0, 95, 0.5), Vector3(0, 0, 0)]},
		blood = {front = [Vector3(1.8, 3.2, 60), Vector3(0, 7, 0)], air = [Vector3(-52, 42, 58), Vector3(0, 4, -10)], court = [Vector3(-13, 3.4, 25), Vector3(6, 8, -16)], hall = [Vector3(7, 3, -5), Vector3(-2, 7, -26)], fall = [Vector3(17, 9, -33), Vector3(-1, 9, -46)], swords = [Vector3(-12, 3, 14), Vector3(-22, 1, 22)], top = [Vector3(0, 95, 0.5), Vector3(0, 0, 0)]},
		terraces = {front = [Vector3(-12, 4, 22), Vector3(0, 14, -70)], air = [Vector3(-70, 46, 22), Vector3(0, 12, -84)], up = [Vector3(2.5, 6.4, -34), Vector3(-1, 14, -62)], fields = [Vector3(52, 12, -34), Vector3(20, 11, -72)], crown = [Vector3(7, 36.4, -92), Vector3(-2, 35, -101)], wheel = [Vector3(-18, 3.4, -22), Vector3(-25, 5, -40)], down = [Vector3(5, 36.6, -88), Vector3(-14, 6, -30)], side = [Vector3(88, 14, -36), Vector3(10, 14, -86)]},
		pagoda = {front = [Vector3(-6, 3.4, -6), Vector3(4, 10, -60)], air = [Vector3(-74, 46, 32), Vector3(4, 2, -60)], bridge = [Vector3(-11, 2, -29), Vector3(6, 5, -50)], islet = [Vector3(-27, 3.2, -20), Vector3(-46, 2.4, -40)], isle = [Vector3(8, 6.6, -40), Vector3(8, 12, -70)], kiosk = [Vector3(33, 4, -38), Vector3(52, 2.5, -52)], shore = [Vector3(74, 5, -14), Vector3(68, 1, -44)], top = [Vector3(0, 150, -48), Vector3(0, 0, -50)]},
		spires = {front = [Vector3(4.0, 4.6, 47), Vector3(0, 9, 24)], air = [Vector3(-60, 62, 96), Vector3(0, 8, -4)], middle = [Vector3(5, 3.4, 13), Vector3(-10, 12, -30)], pool = [Vector3(-26, 3.4, -1), Vector3(-37, 5, -12)], mesa = [Vector3(-28, 5, 7), Vector3(-41, 9, 24)], view = [Vector3(-37.5, 16.2, 20.2), Vector3(0, 10, -14)], lane = [Vector3(3, 3, -26), Vector3(-6, 9, -60)], top = [Vector3(0, 170, 0.5), Vector3(0, 0, 0)]},
		hanging = {spring = [Vector3(17, 77, -48), Vector3(26, 72, -66)], mouth = [Vector3(27, 74.5, -50), Vector3(26, 73, -68)], shelf = [Vector3(13, 46, -44), Vector3(26, 34, -59)], edge = [Vector3(36, 39, -42), Vector3(26, 32, -57)], foot = [Vector3(37, 7, -26), Vector3(26, 7, -47)], front = [Vector3(-6, 5, 34), Vector3(0, 22, -46)], court = [Vector3(-13, 12.4, -36.2), Vector3(6, 18, -50)], gallery = [Vector3(-24, 9, -30), Vector3(-34, 17, -50)], falls = [Vector3(14, 11.5, -34), Vector3(36, 16, -52)], crown = [Vector3(7, 40, -58.2), Vector3(-5, 40, -72)], side = [Vector3(74, 34, -4), Vector3(0, 24, -52)], air = [Vector3(-30, 46, 44), Vector3(0, 18, -50)], slot = [Vector3(-41, 22.2, -53.4), Vector3(-26, 31, -60.5)], stairs = [Vector3(7, 3, -12), Vector3(-3, 16, -46)]},
	}
	for k: String in sight:   # the great sights and the sects, in their own frames
		if not Landmarks.frames.has(k): continue
		var f: Dictionary = Landmarks.frames[k]; var B := Grounds._frame(f.p); var views := {}
		for s: String in sight[k]: views[s] = [B * sight[k][s][0], B * sight[k][s][1]]
		out["s_" + k] = [Vector3(f.p.x, f.y, f.p.y), views]
	for e: String in _eyes.split(";", false):   # own views: eyes=name:x:lift:z:x:lift:z;... (lifts above the ground)
		var q := e.split(":"); var f := range(1, 7).map(func(i): return float(q[i]))
		out["e_" + q[0]] = [Vector3.ZERO, {v = [Vector3(f[0], Terrain.h(f[0], f[2]) + f[1], f[2]), Vector3(f[3], Terrain.h(f[3], f[5]) + f[4], f[5])]}]
	return out

var _eyes := ""
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var args := {}
	for a in OS.get_cmdline_user_args(): args[a.get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	_eyes = args.get("eyes", "")
	var out: String = args.get("out", "res://shots"); DirAccess.make_dir_recursive_absolute(out)
	var m := Main.I
	await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Shots"
	m.start(true); await wait(0.6)
	G.lvl = 30; G.blvl = 30; m.hud.visible = false
	var p := m.player; p.god = true; p.visible = false
	for f in m.director.foes: f.queue_free()
	m.world.spawn_zones.clear(); m.director.process_mode = Node.PROCESS_MODE_DISABLED
	var atmo = m.world.atmo
	atmo.forced = "clear"; atmo.set_weather("clear")
	for k in atmo.wx: atmo.wx[k] = atmo.WEATHER.clear[k]
	G.time += fposmod(float(args.get("phase", "0.3")) - atmo.clock_phase(), 1.0) * atmo.DAY_LEN
	var cam := Camera3D.new(); cam.fov = 62.0; cam.near = 0.08; cam.far = 4500.0; add_child(cam)
	var places := _places()
	var names: Array = args.places.split(",") if args.has("places") else places.keys()
	var only: Array = args.only.split(",") if args.has("only") else []
	for r in str(args.get("build", "")).split(",", false): Isles._build(m.world, int(r))
	for r in Isles.LASTING: if not Isles.live.has(r) and ("isles" in names or "storm" in names or "terrace" in names): Isles._build(m.world, r)
	for r in range(Isles.FIRST, Isles.FIRST + 14): if Isles.on_ground(r) and "r_" + Isles.vista_of(r).kind in names and not Isles.live.has(r): Isles._build(m.world, r)
	for n: String in names:
		var c: Vector3 = places[n][0]; var first := true
		for s: String in places[n][1]:
			if only.size() and not s in only: continue
			var v: Array = places[n][1][s]
			p.state = "move"; p.hp = p.max_hp(); p.velocity = Vector3.ZERO
			for l in m.world.find_children("*", "Label3D", true, false): l.visible = l.name.begins_with("Tea")
			var park: Vector3 = Vector3(-46, 6, 0) if n == "summit" else v[0] + Vector3(0, 3, 0)   # inside the arena a storm breaks
			p.global_position = c + park; p.ride = true; p.ride_y = p.global_position.y; p.qi = p.max_qi()
			cam.look_at_from_position(c + v[0], c + v[1]); cam.make_current()
			await wait(1.4 if first else 0.5); first = false
			cam.make_current()
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image(); img.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
			img.save_png("%s/%s_%s.png" % [out, n, s]); print("shot %s_%s" % [n, s])
	G.wipe()
	get_tree().quit()
