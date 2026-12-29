class_name Villages
extends RefCounted
## The settlements of the outer lands, each built from what its neighbour, the training or cultivation ground beside it, is made
## of: Willow Ford is an island of fishermen in the lake of the Willow Moon Pool, Ashen Hamlet a street of potters by the Cinder
## Kilns, Fangroot lies under roots as thick as towers, Misty Hollow is a bath village on the same hot springs, Pine Crossing cuts
## the trees the Woodcutters' Yard trains with. (Red Lantern Market has a file of its own, lantern_town.gd.) In every village x
## runs east and z south, from its middle. What the houses are made of: homestead.gd.

const LAKE := Vector3(0, 13, 64)   # Willow Ford's lake: x, z, radius, from the village's middle
## Its islands: x, z, half their size. The village, the Willow Moon Pool (which lies 42 m to the south), the hermit's nook.
const ISLES := [Vector4(0, 0, 31, 20), Vector4(0, 42, 15, 15), Vector4(-37, -21, 5.6, 5.0)]
const NOOK := Vector2(-37.5, -21.5)
const WAY := {"town4": Vector2(6.0, 19.0), "town5": Vector2(-5.0, -7.0)}   # waystones that cannot stand at (2, -9)
static func shore(x: float, z: float) -> float:
	var q := Vector2(x - LAKE.x, z - LAKE.y); var a := q.angle(); var s := q.length() - LAKE.z * (1.0 + 0.045 * sin(a * 3.0 + 0.4) + 0.03 * sin(a * 5.0 + 2.0))
	for i: Vector4 in ISLES: s = maxf(s, (1.0 + 0.05 * sin(atan2(z - i.y, x - i.x) * 4.0 + i.x) - Vector2((x - i.x) / i.z, (z - i.y) / i.w).length()) * minf(i.z, i.w))
	return s
## Where a bridge that starts at (x, z) and runs along (dx, dz) comes to level ground.
static func _ashore(x: float, z: float, dx: float, dz: float) -> Vector2:
	var p := Vector2(x, z); while shore(p.x, p.y) < 3.0: p += Vector2(dx, dz) * 0.5
	return p
## The ends of the two bridges on the lake's shore, east and south: a road comes to these, not to the island.
static func heads() -> Array: var t: Vector2 = Terrain.settlements()[0].pos; return [t + _ashore(40.0, 0.0, 1.0, 0.0), t + _ashore(0.0, 62.0, 0.0, 1.0)]
static func on_isle(q: Vector2) -> bool:
	for i: Vector4 in ISLES: if Vector2((q.x - i.x) / i.z, (q.y - i.y) / i.w).length() < 1.12: return true
	return false

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
static func _s(slot: String) -> Material: return SiteKit.PIECE._surface(slot)

static func build(w: World, tw: Dictionary) -> void:
	var c := w.at(tw.pos.x, tw.pos.y); var key := (tw.n as String).get_slice(" ", 0).to_lower(); var b := SiteKit.new(w, "Village_" + key); var d := SiteKit.new(w, "Village_%s_detail" % key); b.far = 560.0; d.far = 180.0
	var f := {w = w, b = b, d = d, c = c, L = func(x: float, z: float, y := 0.0) -> Vector3: return Vector3(c.x + x, Terrain.h(c.x + x, c.z + z) + y, c.z + z)}
	match key:
		"willow": _willow(f)
		"ashen": _ashen(f)
		"fangroot": _fangroot(f)
		"misty": _misty(f)
		"pine": _pine(f)
	b.commit(); d.commit()

## The trees between the houses: they come after the woods, which must not be thrown out of step.
static func open(w: World) -> void:
	if not World.valley_remake: return
	var t := Terrain.settlements()
	for q: Array in [[-13.0, -9.5, 0.62], [13.5, -13.5, 0.7], [23.5, 1.5, 0.5], [-23.0, 1.0, 0.6], [-13.5, 17.5, 0.55], [3.5, -24.5, 0.75]]: _tree(w, t[4], "pine", q[0], q[1], q[2], int(q[0] * 3.0))
	for q: Array in [[7.4, 13.8, 0.5], [-10.5, 9.0, 0.46]]: _tree(w, t[4], "blossom", q[0], q[1], q[2], int(q[0] * 3.0), Color(1.6, 1.3, 1.5), 0.85)
	for q: Array in [[-13.5, -14.5, 0.85], [15.0, -15.0, 0.95], [-25.0, -1.0, 0.9], [1.0, -27.5, 1.0], [27.0, -14.0, 0.9], [-27.5, 11.0, 0.8], [17.5, 3.5, 0.7], [9.0, 28.5, 0.85]]: _tree(w, t[5], "pine" if q[0] > 0.0 else "fir", q[0], q[1], q[2], int(q[0] * 5.0))
	for q: Array in [[-13.0, 24.5, 0.6], [15.5, 24.0, 0.55]]: _tree(w, t[2], "broad", q[0], q[1], q[2], int(q[0]), Color(0.5, 0.42, 0.34), 0.75)   # what soot leaves of a tree
static func _tree(w: World, tw: Dictionary, kind: String, x: float, z: float, scale: float, seed: int, tint := Color.WHITE, much := 0.0) -> void:
	Homestead.tree(w, null, kind, w.at(tw.pos.x + x, tw.pos.y + z), scale, seed, tint, much)

# ───────────── Willow Ford ─────────────
static func _silver(k := 1.0, key := "silver") -> Material: return Homestead.timber(Color(0.96, 0.94, 0.86) * k, key)   # wood the lake has bleached
static func _willow(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var c: Vector3 = f.c; var L: Callable = f.L; var level := c.y - 0.8; var top := c.y + 0.07
	Landmarks.sheet(w, b, "willow", Color("16343a"), Color("3d6660"), Color("8ea6a4"))
	var grey := _silver(); var post := _silver(0.62, "silverpost"); var reed := Homestead.straw(Color(0.98, 0.96, 0.86), "reedroof"); var lamp := Color("ffc070")
	var at := func(x: float, z: float) -> Vector3: return Vector3(c.x + x, level, c.z + z)   # a place on the water
	# the bridges: to the eastern shore, to the pool on its islet, and on from there to the south
	var gone := func(x: float, z: float, dx: float, dz: float) -> Vector3:   # from the water on: where the bank is level again
		var p := _ashore(x, z, dx, dz)
		return Vector3(c.x + p.x, Terrain.h(c.x + p.x, c.z + p.y) + 0.07, c.z + p.y)
	var o := {wood = grey, post = post, lamp = lamp}
	Homestead.pier(b, d, Vector3(c.x + 27.5, top, c.z), gone.call(40.0, 0.0, 1.0, 0.0), 3.4, o)
	Homestead.pier(b, d, Vector3(c.x, top, c.z + 17.0), Vector3(c.x, top, c.z + 30.0), 2.8, o)
	Homestead.pier(b, d, Vector3(c.x, top, c.z + 54.0), gone.call(0.0, 62.0, 0.0, 1.0), 2.8, o)
	for q: Array in [[29.0, 0.0, PI * 0.5], [0.0, 18.6, 0.0]]:   # a gate of driftwood over each, a fish of lanterns' light hung in it
		var p := Vector3(c.x + q[0], top, c.z + q[1]); var B := Basis(Vector3.UP, q[2]); var hw := 2.3 if q[0] > 1.0 else 2.0
		for s: float in [-1.0, 1.0]: b.tube([p + B * Vector3(s * hw, -2.6, 0), p + B * Vector3(s * hw * 1.04, 1.6, 0.06), p + B * Vector3(s * hw * 0.94, 4.3, 0)], [0.24, 0.2, 0.15], post, 7); Landmarks.post(b, p + B * Vector3(s * hw, -1.0, 0), 0.24, 5.0)
		b.tube([p + B * Vector3(-hw - 0.9, 4.45, 0), p + B * Vector3(0, 4.15, 0), p + B * Vector3(hw + 0.9, 4.5, 0)], [0.12, 0.2, 0.11], post, 7); b.beam(p + B * Vector3(-hw, 3.6, 0), p + B * Vector3(hw, 3.55, 0), 0.13, post); _fish(d, p + B * Vector3(0, 3.5, 0), q[2], 1.5, lamp)
	# houses round the green, most of them half over the water
	var wall := SiteKit.tone("white_plaster_rough_01", 2.4, Color(0.98, 0.98, 0.9), "limewash", 0.75); var plank := _silver(0.8, "silverwall"); var blue := Mats.cloth(Color("2c5a78"), "fishblue"); var green := Mats.cloth(Color("3c6a5c"), "fishgreen")
	for q: Array in [[-13.5, -16.5, 0.12, 3.2, 1], [0.5, -18.0, -0.05, 3.6, 0], [14.5, -16.0, -0.3, 3.0, 1], [-15.5, 15.0, 2.95, 3.0, 0], [13.0, 16.5, 3.35, 3.4, 1], [25.5, -11.5, -1.0, 2.7, 0], [24.0, 11.5, 4.0, 2.7, 1]]:
		var p: Vector3 = at.call(q[0], q[1]); Homestead.cottage(b, d, p, q[2], {hw = q[3], hd = 2.3, h = 2.35, lift = 1.35, deep = 3.0, climb = 0.55, porch = 1.7, wall = wall if q[4] == 1 else plank, post = post, trim = grey, cloth = blue if q[4] == 1 else green, light = Color("ffc878"), top = reed, thick = 0.5, rise = 2.1, hip = 0.34, lamp = lamp, seed = int(absf(q[0]) * 3.0)})
	# the elder's house: two floors, at the western end
	Homestead.cottage(b, d, at.call(-25.5, -0.5), PI * 0.5, {hw = 4.4, hd = 2.8, h = 2.6, storeys = 2, lift = 1.35, deep = 3.0, climb = 0.55, porch = 2.0, awn = false, wall = wall, post = post, trim = grey, cloth = blue, light = Color("ffc878"), top = reed, thick = 0.55, rise = 2.3, hip = 0.4, lamp = lamp, seed = 5})
	# jetties, and what lies at them
	for q: Array in [[7.5, -16.5, 7.5, -29.0], [-8.0, 15.5, -9.5, 26.0], [28.0, 6.5, 37.5, 10.5]]:
		Homestead.pier(b, d, Vector3(c.x + q[0], top, c.z + q[1]), Vector3(c.x + q[2], top - 0.25, c.z + q[3]), 1.7, {wood = grey, post = post, rail = false})
	for q: Array in [[9.8, -25.0, 0.1, 1.0, false], [5.2, -27.5, 3.3, 0.85, false], [-12.3, 23.5, 0.2, 0.9, false], [33.5, 12.6, 1.95, 0.95, false], [40.5, -14.0, 0.7, 1.25, true], [-36.0, 24.0, 2.2, 1.1, true], [-20.0, -36.0, 1.3, 0.9, false], [31.0, 50.0, -0.6, 1.0, false], [-33.0, -17.0, 0.4, 0.75, false]]:
		if shore(q[0], q[1]) < -1.6: Landmarks._boat(b, d, at.call(q[0], q[1]) + Vector3(0, 0.08, 0), q[2], q[3], q[4])
	# the green: nets, racks, the carp mast, a table for the catch
	for q: Array in [[-10.0, -6.5, -4.0, -9.0], [-17.0, 5.0, -12.5, 9.0], [15.5, 5.0, 19.0, 0.8]]: Homestead.net(d, L.call(q[0], q[1]), L.call(q[2], q[3]))
	for q: Array in [[7.0, -8.6, 0.2], [11.0, -7.4, 0.2], [-19.5, -7.5, 1.3]]: Homestead.fishrack(d, L.call(q[0], q[1]), q[2])
	var m: Vector3 = L.call(-1.5, -1.0); b.turn(m, [[-0.4, 1.7], [0.3, 1.6], [0.36, 1.2], [0.7, 1.1]], Mats.wall_stone(), 11); Landmarks.post(b, m, 1.4, 0.7); Landmarks.post(b, m, 0.25, 12.0); b.turn(m, [[0.6, 0.24], [12.6, 0.12]], post, 8); d.sphere(0.24, m + Vector3(0, 12.7, 0), _s("gold")); b.beam(m + Vector3(0, 11.9, 0), m + Vector3(2.4, 12.1, 0.6), 0.1, post)
	for i in 4: _carp(b, m + Vector3(0.15, 11.4 - i * 1.75, 0), 0.35 + i * 0.16, 3.7 - i * 0.55, [Color("c23a28"), Color("2c4a72"), Color("d8a03a"), Color("e8e0d0")][i])
	b.glow_at(m + Vector3(0, 12.9, 0), lamp, 3.2); b.lights.append([m + Vector3(2.0, 3.0, 1.0), Color("ffb860"), 0.95, 16.0])
	Homestead.stall(b, d, L.call(8.0, 5.5), PI + 0.2, blue, func(k: SiteKit, p: Vector3, i: int) -> void: k.lump(p + Vector3(0, 0.08, 0), Vector3(0.5, 0.14, 0.2), i, Mats.plain([Color("b8c0c4"), Color("c08a5a")][i % 2], 0.4, 0.1, "catch%d" % (i % 2)), null, 6), lamp)
	Homestead.crates(b, L.call(12.0, 6.6), 0.4, 5, 4); for i in 6: Homestead.jar(d, L.call(-6.4 + 0.8 * (i % 3), 6.6 + 0.8 * (i / 3)), 0.8 + 0.1 * (i % 2), Homestead.clay(Color(0.4, 0.44, 0.42), "fishjar"), i % 2 == 0)
	Homestead.line(d, L.call(17.0, -9.0), L.call(21.5, -5.5), [Color("8aa0a8"), Color("d8d0c0"), Color("5a7496")])
	# the lake god's shrine, on the point that looks at the pool; the hermit's nook, where only a boat or a swimmer comes
	var sh: Vector3 = L.call(-7.5, 11.0); b.box(Vector3(1.9, 0.8, 1.5), sh + Vector3(0, 0.2, 0), Mats.wall_stone(), PI); b.box(Vector3(1.3, 1.1, 0.9), sh + Vector3(0, 1.1, 0.1), post, PI, false); b.box(Vector3(0.8, 0.75, 0.05), sh + Vector3(0, 1.1, -0.37), Landmarks.lit(), PI, false); Homestead.thatch(b, sh + Vector3(0, 1.6, 0), PI, 1.25, 1.05, 0.65, reed, 0.2, 0.3); for s: float in [-0.5, 0.0, 0.5]: d.fire(sh + Vector3(s, 0.62, -0.62), 0.2, Color("ffb050"), 0.3 if s == 0.0 else 0.0)
	var nk: Vector3 = L.call(NOOK.x + 1.8, NOOK.y - 1.4); Homestead.cottage(b, d, nk, 2.3, {hw = 1.5, hd = 1.3, h = 1.9, lift = 0.3, wall = plank, post = post, trim = grey, top = reed, rise = 1.4, eave = 0.6, hip = 0.4, lamp = lamp, seed = 2})
	# willows, reeds along the banks, lotus in the quiet corners
	for q: Array in [[-20.5, 9.5, 9.0, 21], [19.0, -10.5, 8.0, 22], [6.5, 12.5, 9.6, 23], [-7.5, -13.5, 8.4, 24], [-40.0, -23.5, 7.5, 25]]: Grounds._willow_tree(b, L.call(q[0], q[1]), q[2], q[3])
	var rng := RandomNumberGenerator.new(); rng.seed = 88
	for i in 46:   # along the outer shore and the island's own
		var a := rng.randf() * TAU; var q := Vector2(LAKE.x, LAKE.y) + Vector2.from_angle(a) * (LAKE.z + 6.0)
		if i % 3 == 0: q = Vector2.from_angle(a) * 12.0
		var out := 1.0 if i % 3 == 0 else -1.0; var n := 0
		while shore(q.x, q.y) > -0.5 and n < 60: q += Vector2.from_angle(a) * out * 0.5; n += 1
		if (absf(q.x) < 4.0 and absf(q.y) > 14.0) or (absf(q.y) < 3.5 and q.x > 20.0): continue
		var p := Vector3(c.x + q.x, level - 0.3, c.z + q.y); Grounds._reeds(d, p, 10, 300 + i, 2.1)
	for q: Array in [[-26.0, 30.0, 6.0, 14], [30.0, 28.0, 7.0, 16], [-44.0, 2.0, 6.0, 12], [22.0, -30.0, 5.0, 10], [-18.0, 58.0, 6.0, 12]]: Grounds._pads(d, at.call(q[0], q[1]) + Vector3(0, 0.03, 0), 0.4, q[2], q[3], int(q[0]))
	World.mown.append([Vector2(c.x, c.z), 13.0]); _lit(b, L, [[-14.0, 6.0], [-11.0, -7.0], [6.0, 3.0], [13.0, -7.0], [20.0, 2.0]], Color("ffbe78"))

## A paper carp full of light, hung by its back.
static func _fish(d: SiteKit, p: Vector3, yaw: float, k: float, lamp: Color) -> void:
	var B := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -PI * 0.5); var skin := Mats.glow(lamp.lerp(Color("ff8a5a"), 0.5), 0.9, 1.0, false); var fin := Mats.cloth(Color("b03a24"), "fishfin")
	d.beam(p, p - Vector3(0, 0.4, 0), 0.03, Homestead.rope()); var o := p - Vector3(0, 0.75, 0) * k
	d.turn(o, [[-0.8 * k, 0.03 * k], [-0.62 * k, 0.2 * k], [-0.2 * k, 0.33 * k], [0.3 * k, 0.24 * k], [0.62 * k, 0.08 * k]], skin, 9, B, 0.6)
	var T := Basis(Vector3.UP, yaw); for s: float in [-1.0, 1.0]: d.beam(o + T * Vector3(0.6 * k, 0, 0), o + T * Vector3(1.05 * k, s * 0.3 * k, 0), 0.16 * k, fin, 0.03, 1.6)
	d.glow_at(o, lamp, 1.1 * k)
## A carp streamer on the mast.
static func _carp(b: SiteKit, p: Vector3, a: float, len: float, col: Color) -> void:
	var e := _dir(a); var cloth := Mats.cloth(col, "carp" + col.to_html()); var rings := []; var up := Vector3.UP; var side := e.cross(up)
	for i in 7:
		var t := i / 6.0; var r: float = [0.3, 0.42, 0.44, 0.38, 0.28, 0.16, 0.3][i]; var m := p + e * (0.4 + t * len) + up * (0.12 * sin(t * 6.0 + a * 9.0) - 0.35 * t); var ring := PackedVector3Array()
		for j in 8: var g := j * TAU / 8.0; ring.append(m + up * sin(g) * r * (1.4 if i == 6 else 1.0) + side * cos(g) * r * (0.12 if i == 6 else 0.7))
		rings.append(ring)
	b.skin(rings, cloth); b.beam(p, p + e * 0.42, 0.04, Homestead.rope()); for s: float in [-1.0, 1.0]: b.sphere(0.09, p + e * (0.62 + 0.0) + side * s * 0.24 + up * 0.12, Mats.plain(Color("f0ece0"), 0.8, 0.0, "carpeye"))

# ───────────── Ashen Hamlet ─────────────
## Potters: walls of rammed earth and of jars, a dragon kiln that climbs its own bank, soot on everything.
static func _ashen(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var c: Vector3 = f.c; var L: Callable = f.L; var ember := Mats.glow(Color("ff5a1c"), 1.4, 1.0, false); var fire := Color("ff8a3a"); var soot := Mats.plain(Color("171312"), 1.0)
	var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(0.5, 0.46, 0.45), "sooty", 0.9, 0.0); b.recolor = {_s("tile"): tile, Mats.roof(): tile}; d.recolor = b.recolor
	var earth := SiteKit.tone("white_plaster_rough_01", 2.8, Color(0.8, 0.56, 0.4), "rammed", 0.95); var beam := Homestead.timber(Color(0.36, 0.3, 0.28), "sootwood"); var brick := SiteKit.tone("mossy_stone_wall", 1.8, Color(1.3, 0.96, 0.74), "kiln2", 0.75); var red := Homestead.clay(Color(1.0, 0.52, 0.34), "terracotta"); var glaze := Homestead.clay(Color(0.5, 0.68, 0.6), "celadon"); var dark := Homestead.clay(Color(0.56, 0.36, 0.26), "brownjar"); var cloth := Mats.cloth(Color("7a3a24"), "kilncloth")
	for q: Array in [[-22.5, -5.5, 1.5, 3.2, true], [-21.5, 5.5, 1.75, 2.9, false], [-6.5, 21.5, 2.95, 3.3, true], [6.5, 22.0, 3.3, 3.0, false], [21.5, 12.5, 4.35, 3.2, true], [23.5, -9.5, -1.35, 3.0, true]]:
		var o := {hw = q[3], hd = 2.5, h = 2.5, wall = earth, post = beam, trim = beam, cloth = cloth, light = Color("ff9a4a"), roof = "tile", rise = 1.7, stack = q[4], brick = brick, lamp = Color("ff9a50"), seed = int(absf(q[0]) * 2.0)}; var p: Vector3 = L.call(q[0], q[1])
		Homestead.cottage(b, d, p, q[2], o); if q[4]: w._smoke(Homestead.stack_top(p, q[2], o), 0.55, 320.0)
	# the dragon kiln: seven chambers one above the other, fed from holes along its flank, up a bank of its own
	var a: Vector3 = L.call(-16.5, -15.0); var z: Vector3 = L.call(11.0, -24.5); a.y = c.y; z.y = c.y; var e := (z - a).normalized(); var side := e.cross(Vector3.UP); if side.z < 0.0: side = -side
	var at := func(t: float, y := 0.0, out := 0.0) -> Vector3: return a.lerp(z, t) + Vector3(0, 0.3 + 5.4 * t + y, 0) + side * out
	var bank := []; for i in 8: var t := -0.03 + 1.1 * i / 7.0; var m: Vector3 = at.call(t); var foot := c.y - 1.0; bank.append(PackedVector3Array([Vector3(m.x, foot, m.z) + side * (3.4 + 3.2 * t), m + side * 2.6, m - side * 2.6, Vector3(m.x, foot, m.z) - side * (3.4 + 3.2 * t)]))
	b.skin(bank, SiteKit.tone("stony_dirt_path", 2.6, Color(0.7, 0.52, 0.42), "kilnbank", 0.9, 0.0)); var hull := PackedVector3Array(); for r: PackedVector3Array in [bank[0], bank[7]]: hull.append_array(r)
	b._hull(hull)
	var vault := []; var top := PackedVector3Array()
	for i in 43:
		var t := i / 42.0; var ch := fposmod(t * 7.0, 1.0); var r := 1.55 + 0.4 * sqrt(maxf(sin(ch * PI), 0.0)) + 0.35 * t; var ring := PackedVector3Array()
		for j in 9: var g := lerpf(-0.15, PI + 0.15, j / 8.0); ring.append(at.call(t, sin(g) * r * 0.98, cos(g) * r))
		vault.append(ring); if i % 14 == 0: top.append_array(ring)
	b.skin(vault, brick); b._hull(top)
	for i in 7:   # the stoke holes, the shards that close the doors
		var t := (i + 0.5) / 7.0; var q: Vector3 = at.call(t, 0.55, 1.9 + 0.35 * t); var yaw := atan2(side.x, side.z); var hot := i < 5
		b.box(Vector3(1.0, 1.2, 0.5), q, brick, yaw, false); b.box(Vector3(0.6, 0.7, 0.12), q + side * 0.24 + Vector3(0, -0.05, 0), ember if hot else soot, yaw, false)
		if hot: d.fire(q + side * 0.36 - Vector3(0, 0.4, 0), 0.6 - 0.05 * i, fire, 1.0 if i % 2 == 0 else 0.0)
	var mouth: Vector3 = at.call(-0.015, 0.0); var my := atan2(-e.x, -e.z); b.box(Vector3(3.9, 3.0, 0.7), mouth + Vector3(0, 1.0, 0), brick, my); b.box(Vector3(1.5, 1.7, 0.2), mouth - e * 0.3 + Vector3(0, 0.75, 0), ember, my, false); b.box(Vector3(2.1, 0.35, 0.5), mouth - e * 0.32 + Vector3(0, 1.75, 0), Mats.wall_stone(), my, false); d.fire(mouth - e * 0.55, 1.5, fire, 2.2); b.lights.append([mouth - e * 1.8 + Vector3(0, 1.4, 0), Color("ff7a30"), 1.5, 16.0])
	var ch: Vector3 = at.call(1.06, -1.0); b.turn(ch, [[-5.0, 1.5], [1.6, 1.25], [6.4, 0.85], [6.5, 1.1], [6.9, 1.1], [6.9, 0.7]], brick, 4, Basis(Vector3.UP, my), 1.0, PI * 0.25); Landmarks.post(b, ch - Vector3(0, 5.0, 0), 1.0, 11.0); w._smoke(ch + Vector3(0, 7.2, 0), 1.0, 700.0); d.glow_at(ch + Vector3(0, 7.0, 0), Color("ff7a30"), 1.6)
	for i in 5:   # a roof over the upper half: the kiln must not be rained on while it burns
		var t := 0.42 + i * 0.125; for s: float in [-1.0, 1.0]: var q: Vector3 = at.call(t, 0.0, s * 3.0); b.beam(q - Vector3(0, 2.4, 0), q + Vector3(0, 3.6, 0), 0.24, beam)
		b.beam(at.call(t, 3.5, -3.3), at.call(t, 3.5, 3.3), 0.2, beam)
	var lid := []; for s: float in [-3.9, 0.0, 3.9]: lid.append([at.call(0.38, 3.65 + (1.4 if s == 0.0 else 0.0), s), at.call(0.97, 3.65 + (1.4 if s == 0.0 else 0.0), s)])
	for i in 2: var q: Array = lid[i]; var u: Array = lid[i + 1]; b.skin([PackedVector3Array([q[0], u[0], u[0] + Vector3(0, 0.16, 0), q[0] + Vector3(0, 0.16, 0)]), PackedVector3Array([q[1], u[1], u[1] + Vector3(0, 0.16, 0), q[1] + Vector3(0, 0.16, 0)])], tile)
	b.beam((lid[1][0] as Vector3) + Vector3(0, 0.16, 0), (lid[1][1] as Vector3) + Vector3(0, 0.16, 0), 0.3, beam)
	# the great vat in the middle of the square: the first one that came out of the kiln whole
	var v: Vector3 = L.call(0.0, -1.0); b.turn(v, [[-0.4, 2.7], [0.3, 2.6], [0.36, 2.2], [0.6, 2.1]], Mats.wall_stone(), 12); b.turn(v, [[0.5, 1.25], [1.1, 1.75], [2.3, 2.05], [3.2, 1.75], [3.75, 1.2], [4.0, 1.35], [4.1, 1.35], [4.1, 1.1], [3.6, 0.9]], glaze, 18); for y: float in [1.5, 2.7]: b.turn(v, [[y, 1.98 if y < 2.0 else 2.0], [y + 0.12, 2.04 if y < 2.0 else 1.98]], dark, 18)
	Landmarks.post(b, v, 2.0, 4.0); d.fire(v + Vector3(0, 3.8, 0), 1.7, fire, 2.6); b.lights.append([v + Vector3(0, 5.2, 0), Color("ff9040"), 1.3, 20.0]); Grounds._text(d, v + Vector3(0, 2.3, 2.08), Basis.IDENTITY, "窑", Color("f0d8a0"), 1.3)
	# walls of jars, sheds with the day's work, clay and cinders
	Homestead.jar_wall(b, L.call(26.5, -3.8), L.call(22.0, -4.4), 3, dark, 1); Homestead.jar_wall(b, L.call(22.5, 6.2), L.call(27.0, 5.4), 3, red, 2); Homestead.jar_wall(b, L.call(-13.0, -3.5), L.call(-13.6, 3.0), 2, dark, 3); Homestead.jar_wall(b, L.call(12.0, 17.0), L.call(16.5, 18.5), 3, dark, 5)
	for q: Array in [[13.5, -11.5, -0.33, 4.6], [-14.0, 11.5, 2.2, 3.4]]: _shed(b, d, L.call(q[0], q[1]), q[2], q[3], beam, tile, [red, glaze, dark], int(q[3] * 10.0))
	for q: Array in [[6.8, 6.2, 0.4], [9.2, 4.6, 2.0], [-7.0, 7.4, 1.2]]:   # wheels, a pot half drawn up on each
		var p: Vector3 = L.call(q[0], q[1]); b.turn(p, [[0, 0.24], [0.42, 0.2], [0.44, 0.62], [0.56, 0.62]], beam, 14); d.turn(p, [[0.56, 0.24], [0.72, 0.3], [0.96, 0.22], [1.04, 0.26], [1.04, 0.2], [0.8, 0.16]], Homestead.clay(Color(1.0, 0.74, 0.56), "wetclay"), 12); b.box(Vector3(0.7, 0.34, 0.4), p + _dir(q[2]) * 0.95 + Vector3(0, 0.17, 0), beam, q[2]); d.lump(p + _dir(q[2] + 1.6) * 0.95 + Vector3(0, 0.2, 0), Vector3(0.7, 0.5, 0.7), 3, Homestead.clay(Color(1.0, 0.74, 0.56), "wetclay"), null, 8)
	for i in 16: Homestead.jar(b, L.call(9.0 + 0.95 * (i % 4) + 0.3 * (i / 4), 9.4 + 0.95 * (i / 4)), 0.85 + 0.16 * ((i * 5) % 4), [red, dark, glaze][(i * 3 + i / 4) % 3], i % 5 == 0)
	for q: Array in [[-16.0, -9.0, 2.6], [17.5, -16.5, 2.2], [-9.0, -11.5, 1.6]]: for i in 7: b.lump(L.call(q[0], q[1], 0.15) + _dir(i * 2.4) * 0.4 * sqrt(i) * q[2] * 0.6 + Vector3(0, 0.34 * maxf(0.0, 1.4 - 0.24 * i), 0), Vector3(1.3, 0.8, 1.1) * q[2] * 0.45, 40 + i, soot, null, 7)
	Homestead.woodpile(b, L.call(-19.0, -12.5), 0.35, 4.6, 5, _s("bark"), Homestead.timber(Color(1.5, 1.2, 0.8), "logcut")); Homestead.woodpile(b, L.call(18.0, -19.5), -0.33, 4.2, 4, _s("bark"), Homestead.timber(Color(1.5, 1.2, 0.8), "logcut")); Homestead.cart(b, L.call(17.0, 1.0), 1.9, beam, null); for i in 5: Homestead.jar(b, L.call(17.0, 1.0, 0.92) + Vector3(-0.7 + 0.5 * (i % 3), 0, -0.4 + 0.7 * (i / 3)), 0.6, red)
	Homestead.well(b, L.call(-6.0, 1.5), 0.3, beam, Homestead.straw(Color(0.62, 0.5, 0.36), "sootstraw")); for q: Array in [[4.2, 8.8], [-9.6, -6.5], [16.0, -5.0], [-16.5, 0.5]]: d.fire_bowl(L.call(q[0], q[1]), fire, 0.9, q[0] > 0.0)
	b.beacon_tower(L.call(11.5, -3.0), fire, 2.6); _lit(b, L, [[-13.0, -5.0], [-9.0, 13.0], [9.0, 12.0], [14.0, -8.0], [0.0, 5.0]], Color("ff9a50")); World.mown.append([Vector2(c.x, c.z), 26.0])

## An open shed with boards of pots drying in the shade.
static func _shed(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, hw: float, wood: Material, roof: Material, pots: Array, seed: int) -> void:
	var B := Basis(Vector3.UP, yaw); var n := int(hw)
	for i in n + 1: var x := lerpf(-hw, hw, float(i) / n); for z: float in [-1.0, 1.0]: b.beam(p + B * Vector3(x, -0.3, z * 1.3), p + B * Vector3(x, 2.7 + (0.5 if z < 0.0 else 0.0), z * 1.3), 0.16, wood)
	b.skin([PackedVector3Array([p + B * Vector3(-hw - 0.6, 2.6, 2.0), p + B * Vector3(-hw - 0.6, 2.75, 2.0), p + B * Vector3(-hw - 0.6, 3.55, -1.9), p + B * Vector3(-hw - 0.6, 3.4, -1.9)]), PackedVector3Array([p + B * Vector3(hw + 0.6, 2.6, 2.0), p + B * Vector3(hw + 0.6, 2.75, 2.0), p + B * Vector3(hw + 0.6, 3.55, -1.9), p + B * Vector3(hw + 0.6, 3.4, -1.9)])], roof)
	for r in 3:
		var y := 0.45 + r * 0.72; b.box(Vector3(hw * 2.0, 0.07, 0.8), p + B * Vector3(0, y, -0.8), wood, yaw, false)
		for i in int(hw * 2.0 / 0.52): if (i * 7 + r * 5 + seed) % 6: Homestead.jar(d, p + B * Vector3(-hw + 0.3 + i * 0.52, y + 0.03, -0.8 + 0.1 * (i % 2)), 0.42 + 0.08 * ((i + r) % 3), pots[(i / 3 + r + seed) % pots.size()])
	Landmarks.solid(b, Vector3(hw * 2.0, 2.2, 0.8), Transform3D(B, p + B * Vector3(0, 1.1, -0.8)))

# ───────────── Fangroot ─────────────
## Seven roots stand round the village like the teeth of something that bit into the hill, houses in their crooks.
static func _fangroot(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var c: Vector3 = f.c; var L: Callable = f.L
	var bark := SiteKit.tone("wood_floor_worn", 1.3, Color(0.8, 0.76, 0.62), "elder", 0.8); var moss := SiteKit.tone("leafy_grass", 1.6, Color(0.5, 0.6, 0.36), "eldermoss", 0.5, 0.0); var wood := Homestead.timber(Color(0.6, 0.5, 0.36), "rootwood"); var wall := SiteKit.tone("white_plaster_rough_01", 2.4, Color(0.84, 0.76, 0.56), "daub", 0.9); var roof := SiteKit.tone("leafy_grass", 1.5, Color(0.56, 0.66, 0.36), "turfroof", 0.5, 0.0); var lamp := Color("c8f080"); var spore := Mats.glow(Color("a8f060"), 1.1, 1.0, false); var pale := Mats.plain(Color("cfc8a0"), 0.9); var vow := Mats.cloth(Color("b03024"), "vow"); var green := Mats.cloth(Color("4c5a2c"), "rootcloth")
	var rng := RandomNumberGenerator.new(); rng.seed = 515; var tips := []
	for i in 7:   # the fangs: out of the ground, up, and over the square
		var a: float = [0.42, 1.2, 1.98, 2.64, 3.72, 4.5, 5.3][i]; var H: float = [17.0, 14.5, 18.5, 13.0, 15.0, 20.0, 16.0][i]; var R := 27.0; var tw := 0.14 if i % 2 else -0.12
		var pts := []; var rad := []
		for j in 10: var t := j / 9.0; var r := lerpf(R + 5.0, 9.5, pow(t, 1.35)) - 4.0 * sin(t * PI) * -0.6; var q := _dir(a + tw * sin(t * 4.0)) * r; var g := Terrain.h(c.x + q.x, c.z + q.z); pts.append(Vector3(c.x + q.x, lerpf(g, c.y, t) + lerpf(-1.6, H, sin(t * PI * 0.62) / sin(PI * 0.62)), c.z + q.z)); rad.append(lerpf(2.5, 0.12, pow(t, 0.85)) * (1.0 + 0.1 * sin(j * 2.3)))
		Grounds._limb(b, pts, rad, bark, 11, moss); tips.append(pts[-1])
		for s: float in [-1.0, 1.0]:   # strands wound round it, and feet that run off into the grass
			var st := []; var sr := []
			for j in 8: var t := j / 7.0 * 0.8; var m := t * 9.0; var k0 := int(m); var o: Vector3 = (pts[k0] as Vector3).lerp(pts[mini(k0 + 1, 9)], m - k0); var g := j * 0.9 * s + i; st.append(o + (_dir(a + PI * 0.5) * cos(g) + Vector3.UP * sin(g)) * rad[k0] * 0.92); sr.append(lerpf(0.62, 0.1, t / 0.8))
			b.tube(st, sr, bark, 6, moss)
			var f0 := _dir(a + s * 0.09) * (R + 3.0); var f1 := _dir(a + s * 0.24) * (R + 0.5); var f2 := _dir(a + s * 0.4) * (R + 2.6); b.tube([L.call(f0.x, f0.z, 1.6), L.call(f1.x, f1.z, 0.7), L.call(f2.x, f2.z, -0.4)], [1.0, 0.6, 0.15], bark, 7, moss)
		for j in 5:   # shelves of fungus, bright underneath
			var m := rng.randf_range(1.2, 5.5); var k0 := int(m); var o: Vector3 = (pts[k0] as Vector3).lerp(pts[k0 + 1], m - k0) + _dir(a + PI + rng.randf_range(-0.9, 0.9)) * rad[k0] * 0.92; var s := rng.randf_range(0.5, 1.1); b.turn(o, [[-0.06, s * 0.2], [0.0, s], [0.1, s * 0.96], [0.24, s * 0.4]], pale, 10); b.turn(o, [[-0.1, s * 0.16], [-0.02, s * 0.86]], spore, 10)
		if i % 2 == 0:   # lamps on long cords from the tips
			var h := (tips[-1] as Vector3).y - c.y - 4.6 - 0.7 * (i % 3); b.beam(tips[-1], tips[-1] - Vector3(0, h, 0), 0.05, Homestead.rope()); d.lantern(tips[-1] - Vector3(0, h, 0), i, 1.15, lamp, 1.3)
			for j in 4: d.box(Vector3(0.2, 1.1 + 0.2 * (j % 2), 0.02), tips[-1] - Vector3(0, h * (0.3 + 0.16 * j), 0) + _dir(j) * 0.1, vow, j * 0.8, false)
	for q: Array in [[20.0, -2.5, -PI * 0.5, 3.0, 3], [16.0, 13.5, 3.95, 3.1, 4], [3.0, 21.0, 3.05, 3.2, 5], [-13.5, 17.0, 2.45, 2.9, 6], [-14.5, -16.5, 0.75, 3.0, 7], [1.5, -20.5, 0.05, 3.3, 8]]:
		Homestead.cottage(b, d, L.call(q[0], q[1]), q[2], {hw = q[3], hd = 2.4, h = 2.4, wall = wall, post = wood, trim = bark, cloth = green, light = Color("ffd070"), top = roof, thick = 0.62, rise = 1.9, hip = 0.4, poles = false, porch = 1.5 if q[4] % 2 else 0.0, lamp = lamp, seed = q[4]})
	# the watch-platform in the crook of the tallest fang, with a stair of roots
	var pf: Vector3 = L.call(16.5, -15.5); pf.y = c.y + 6.2; b.turn(pf, [[-0.3, 2.9], [0.0, 3.1], [0.1, 3.1]], wood, 9); Landmarks.post(b, pf - Vector3(0, 0.3, 0), 3.0, 0.4); for k in 3: var e := _dir(k * TAU / 3.0 + 0.5) * 2.3; b.tube([pf + e - Vector3(0, 0.2, 0), pf + e * 0.8 - Vector3(0, 3.2, 0), pf + e * 1.3 - Vector3(0, 6.6, 0)], [0.24, 0.28, 0.42], bark, 7, moss)
	Landmarks.stair(b, L.call(5.0, -13.0), pf + Vector3(-2.6, 0.08, 0.6), 1.7, wood, 0.25)
	for k in 9: var a0 := 3.6 + k * 0.62; var p0 := pf + _dir(a0) * 2.85; b.beam(p0, p0 + Vector3(0, 1.0, 0), 0.12, wood); if k < 8: b.beam(p0 + Vector3(0, 0.95, 0), pf + _dir(a0 + 0.62) * 2.85 + Vector3(0, 0.95, 0), 0.09, wood)
	Homestead.thatch(b, pf + Vector3(0.6, 2.7, -0.4), 0.7, 2.3, 1.9, 1.3, roof, 0.4, 0.5); for k in 4: b.beam(pf + _dir(k * PI * 0.5 + 0.8) * 2.0 + Vector3(0.6, 0, -0.4), pf + _dir(k * PI * 0.5 + 0.8) * 2.0 + Vector3(0.6, 2.9, -0.4), 0.14, wood)
	d.lantern(pf + Vector3(0.6, 2.6, -0.4), 0.0, 1.0, lamp, 1.6)
	# the heart of the square: a seed as tall as a man, still warm, held in a knot of roots
	var o: Vector3 = L.call(0, 0); for i in 9: var a := i * TAU / 9.0; b.tube([o + _dir(a) * 4.4 - Vector3(0, 0.3, 0), o + _dir(a + 0.3) * 2.6 + Vector3(0, 0.55, 0), o + _dir(a + 0.8) * 1.3 + Vector3(0, 0.9, 0), o + _dir(a + 1.5) * 1.05 + Vector3(0, 2.0 + 0.3 * (i % 3), 0)], [0.24, 0.36, 0.3, 0.05], bark, 7, moss)
	b.turn(o, [[0.3, 0.3], [0.7, 0.85], [1.5, 1.05], [2.4, 0.75], [3.1, 0.12]], Mats.glow(Color("a6d85a"), 0.55, 1.0, false), 12); for i in 6: var a := i * TAU / 6.0; b.tube([o + _dir(a) * 0.5 + Vector3(0, 0.5, 0), o + _dir(a + 0.16) * 1.07 + Vector3(0, 1.5, 0), o + _dir(a + 0.3) * 0.2 + Vector3(0, 3.1, 0)], [0.1, 0.13, 0.05], bark, 5)
	Landmarks.post(b, o, 1.7, 2.6); b.lights.append([o + Vector3(0, 3.6, 0), Color("c8f080"), 1.5, 20.0]); d.glow_at(o + Vector3(0, 1.7, 0), Color("b8f070"), 2.6)
	for i in 60:   # mushrooms at the feet of roots and houses
		var a := rng.randf() * TAU; var r := rng.randf_range(15.0, 26.0); var p: Vector3 = L.call(cos(a) * r, sin(a) * r); var h := rng.randf_range(0.15, 0.62); if Terrain.road(p.x, p.z) > 0.1: continue
		d.turn(p, [[-0.1, 0.035], [h, 0.03]], pale, 5); d.turn(p + Vector3(0, h, 0), [[-0.02, h * 0.42], [h * 0.12, h * 0.4], [h * 0.34, 0.02]], spore if i % 3 else Mats.plain(Color("a84a34"), 0.9, 0.0, "redcap"), 7)
	Homestead.fishrack(d, L.call(9.5, 7.5), 0.9, 2.8, Color("7a8a4a")); Homestead.fishrack(d, L.call(-8.0, -9.5), 2.3, 2.8, Color("9a7a4a"))   # herbs and mushrooms, drying
	Homestead.stall(b, d, L.call(-6.5, 8.5), 2.6, green, func(k: SiteKit, p: Vector3, i: int) -> void: k.turn(p, [[0, 0.03], [0.14, 0.04], [0.14, 0.14], [0.22, 0.12], [0.28, 0.01]], Mats.plain([Color("c8a070"), Color("b05a3a"), Color("d8d0b0")][i % 3], 0.9, 0.0, "cap%d" % (i % 3)), 8), lamp)
	Homestead.crates(b, L.call(-9.5, 10.5), 2.2, 4, 8); Homestead.well(b, L.call(8.5, -4.5), 0.6, wood, roof); for i in 5: Homestead.jar(d, L.call(6.0 + 0.8 * i, 15.0 + 0.3 * (i % 2)), 0.7, Homestead.clay(Color(0.5, 0.42, 0.26), "rootjar"), true)
	b.beacon_tower(L.call(-8.0, 1.0) + Vector3(0, 0, -4.0), Color("d8ff90"), 2.4); _lit(b, L, [[11.0, 0.0], [8.0, 11.0], [-8.0, 10.0], [-8.0, -10.0], [4.0, -11.0]], Color("d8f0a0")); World.mown.append([Vector2(c.x, c.z), 8.0])

# ───────────── Misty Hollow ─────────────
## A bath village: hot water in basins of stone, a bathhouse with galleries, lodges of pale wood, steam over everything.
static func _misty(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var c: Vector3 = f.c; var L: Callable = f.L; var blue := Color("bfe4ff"); var pool := Mats.plain(Color("5a8c90"), 0.06, 0.25, "spring"); var stone := SiteKit.tone("cliff_side", 3.0, Color(1.2, 1.36, 1.42), "mist", 0.5); var mossy := SiteKit.tone("leafy_grass", 1.4, Color(0.66, 0.8, 0.56), "mistmoss", 0.5, 0.0)
	var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(0.72, 0.86, 0.96), "bathtile", 0.6, 0.0); b.recolor = {_s("tile"): tile, Mats.roof(): tile}; d.recolor = b.recolor
	var pale := Homestead.timber(Color(1.24, 1.06, 0.84), "cypress"); var dark := Homestead.timber(Color(0.62, 0.5, 0.42), "cypressdark"); var wall := SiteKit.tone("white_plaster_rough_01", 2.5, Color(1.16, 1.16, 1.12), "bathwall", 0.5); var indigo := Mats.cloth(Color("24466e"), "bathcloth")
	# the bathhouse: two floors and wings, a curtain with the sign for hot water before its door
	LanternTown.house(b, d, L.call(0, -17.0), 0.0, 6.4, 3.6, 2, 6, {wall = wall, post = dark, trim = pale, light = Color("ffd8a0"), cloth = Color("24466e")})
	for s: float in [-1.0, 1.0]: Homestead.cottage(b, d, L.call(s * 10.4, -16.4), 0.0, {hw = 3.1, hd = 2.8, h = 2.5, wall = wall, post = dark, trim = pale, cloth = indigo, light = Color("ffd8a0"), roof = "tile", rise = 1.8, lamp = blue, stack = s > 0.0, seed = 3 + int(s)})
	w._smoke(L.call(8.5, -18.0, 5.8), 0.6, 320.0)
	var np: Vector3 = L.call(0, -12.6); for s: float in [-1.0, 1.0]: b.box(Vector3(1.55, 1.5, 0.05), np + Vector3(s * 0.8, 2.35, 0), indigo, 0.0, false); Grounds._text(d, np + Vector3(s * 0.8, 2.3, 0.04), Basis.IDENTITY, "温" if s < 0.0 else "泉", Color("e8f0f4"), 0.95)
	b.beam(np + Vector3(-1.9, 3.15, 0), np + Vector3(1.9, 3.15, 0), 0.12, dark); for s: float in [-1.0, 1.0]: b.beam(np + Vector3(s * 1.8, 0, 0), np + Vector3(s * 1.8, 3.2, 0), 0.14, dark)
	for q: Array in [[-20.0, -6.5, 1.4, 3.0, 1], [-19.5, 9.0, 1.9, 3.2, 2], [20.0, -5.5, -1.45, 3.1, 4], [18.5, 10.0, 4.15, 3.2, 5]]: Homestead.cottage(b, d, L.call(q[0], q[1]), q[2], {hw = q[3], hd = 2.5, h = 2.5, lift = 0.6, porch = 1.8, wall = wall, post = dark, trim = pale, cloth = indigo, light = Color("ffd8a0"), roof = "tile", rise = 1.7, lamp = blue, seed = q[4]})
	# three basins, each a step cooler than the last, the water running from one to the next
	var P := [[0.5, -5.2, 5.4, 0.5], [7.6, 2.0, 3.5, 0.32], [1.8, 7.6, 2.9, 0.14]]
	for i in 3:
		var q: Array = P[i]; var p: Vector3 = L.call(q[0], q[1]); p.y = c.y + q[3]; var R: float = q[2]; var shore := PackedVector3Array(); var low := PackedVector3Array(); var rim := PackedVector3Array()
		for k in 30: var a := k * TAU / 30.0; var r := R * (1.0 + 0.08 * sin(a * 3.0 + i) + 0.05 * sin(a * 5.0)); shore.append(p + _dir(a) * r); rim.append(p + _dir(a) * (r + 0.9) + Vector3(0, 0.05, 0)); low.append(Vector3(p.x, c.y - 0.5, p.z) + _dir(a) * (r + 1.2))
		b.skin([low, rim, shore], stone); b.skin([shore, PackedVector3Array(range(30).map(func(_k: int) -> Vector3: return p))], pool); Landmarks.post(b, Vector3(p.x, c.y - 0.5, p.z), R + 0.8, q[3] + 0.42); Grounds._bank(b, Vector3(p.x, 0, p.z), R + 0.75, 60 + i, 0.9, 99.0, 0.0, mossy)
		w._smoke(p + Vector3(0, 0.2, 0), 1.0, 300.0); if i == 0: w._smoke(p + Vector3(-2.6, 0.2, 1.4), 1.0, 300.0)
		World.mown.append([Vector2(p.x, p.z), R + 1.5]); d.glow_at(p + Vector3(0, 0.5, 0), Color(0.6, 0.85, 0.9), R * 0.5)
	for q: Array in [[4.4, -1.7, 5.6, -0.4, 0.62, 0.42], [5.4, 4.6, 4.2, 5.8, 0.44, 0.24]]: var a: Vector3 = L.call(q[0], q[1]); var z: Vector3 = L.call(q[2], q[3]); a.y = c.y + q[4]; z.y = c.y + q[5]; var v := (z - a).normalized(); b.beam(a - v * 0.7, z + v * 0.7, 1.0, stone, 0.3); b.beam(a - v * 0.75 + Vector3(0, 0.16, 0), z + v * 0.75 + Vector3(0, 0.16, 0), 0.6, pool, 0.06)
	# the lion that spits the spring, tubs of cedar under a roof of their own, a rest with tea
	var m: Vector3 = L.call(-4.4, -8.8); b.crag(m - Vector3(0, 0.4, 0), 1.5, 3.4, 71, stone, mossy); b.lump(m + Vector3(0.95, 1.5, 0.95), Vector3(0.9, 0.9, 1.0), 72, stone, null, 9); b.beam(m + Vector3(1.3, 1.35, 1.3), m + Vector3(2.1, 0.5, 1.9), 0.24, Mats.plain(Color("a8d8dc"), 0.1, 0.2, "spout"))
	var tp: Vector3 = L.call(-9.5, 2.0); b.platform(tp, 0.0, 3.2, 4.6, 0.6, pale); for z: float in [-3.0, 0.0, 3.0]: Homestead.tub(b, tp + Vector3(0.2, 0.3, z), 1.15, 0.95, pool, pale); w._smoke(tp + Vector3(0.2, 1.3, z), 0.5, 180.0)
	for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: b.box(Vector3(0.2, 3.0, 0.2), tp + Vector3(x * 2.6, 1.7, z * 4.0), dark, 0.0)
	b.roof(tp + Vector3(0, 3.2, 0), PI * 0.5, 5.2, 3.6, 1.3, 0.6, false); for z: float in [-2.0, 2.0]: d.lantern(tp + Vector3(2.7, 3.0, z), 0.0, 0.9, blue, 0.8)
	var t: Vector3 = L.call(11.5, 9.0); SkyIsle.kiosk(b, t, 2.4, 2.9); InnerValley.tea_set(b, t + Vector3(0, 0.42, 0)); d.lantern(t + Vector3(0, 3.0, 0), 0.0, 0.9, blue, 1.0)
	# screens of cane, walks of pale stone, towels on the line, mist
	for q: Array in [[[-14.2, 4.6], [-13.8, 10.0]], [[14.5, -9.5], [14.8, -1.5]], [[-6.5, 12.0], [-12.0, 14.0]]]:
		var a: Vector3 = L.call(q[0][0], q[0][1]); var z: Vector3 = L.call(q[1][0], q[1][1]); var n := int(a.distance_to(z) / 0.24); var cane := SiteKit.tone("wood_floor_worn", 1.4, Color("b8a46a"), "cane", 0.4)
		for i in n + 1: var p := a.lerp(z, float(i) / n); b.beam(p - Vector3(0, 0.2, 0), p + Vector3(0, 2.1 + 0.08 * ((i * 5) % 3), 0), 0.17, cane, 0.1)
		for y: float in [0.5, 1.7]: b.beam(a + Vector3(0, y, 0.1), z + Vector3(0, y, 0.1), 0.1, dark)
		Landmarks.solid(b, Vector3(0.2, 2.2, a.distance_to(z)), Transform3D(Basis.looking_at((z - a).normalized(), Vector3.UP), (a + z) * 0.5 + Vector3(0, 1.0, 0)))
	b.stepping_stones([Vector2(c.x - 14.0, c.z + 12.5), Vector2(c.x - 7.0, c.z + 8.5), Vector2(c.x - 3.5, c.z + 3.5), Vector2(c.x - 6.0, c.z - 2.5)], 1.6, 12); b.stepping_stones([Vector2(c.x + 15.5, c.z + 5.5), Vector2(c.x + 9.0, c.z + 6.8), Vector2(c.x + 5.2, c.z + 9.6)], 1.6, 13); b.stepping_stones([Vector2(c.x + 3.0, c.z + 21.0), Vector2(c.x + 2.0, c.z + 12.0)], 1.8, 14)
	Homestead.line(d, L.call(14.5, 15.5), L.call(9.0, 16.5), [Color("e8e8e0"), Color("cfe0e8"), Color("e8e8e0"), Color("24466e")]); Homestead.crates(b, L.call(-15.5, -12.5), 0.2, 3, 5); for i in 5: b.turn(L.call(5.2 + 0.7 * i, -12.3 + 0.2 * (i % 2)), [[0, 0.24], [0.4, 0.28], [0.4, 0.22]], pale, 9)
	for q: Array in [[-6.8, -10.0], [6.8, -10.4], [-13.0, 9.5], [12.8, 4.8], [2.8, 13.0], [-3.0, 11.0], [12.0, -5.5]]: d.path_light(L.call(q[0], q[1]), 1.15, blue)
	b.beacon_tower(L.call(-2.5, 18.5), blue, 2.6); _lit(b, L, [[-12.0, -5.0], [-9.0, 8.0], [12.0, 5.0], [9.0, -9.0], [1.0, 13.0]], Color("dcecff")); SkyIsle.clouds(b, c + Vector3(0, 5.0, 0), 17.0, 44, 12, Color(0.8, 0.86, 0.88, 0.2)); b.lights.append([L.call(0.5, -9.8, 3.2), Color("cfe8ff"), 0.98, 18.0])

# ───────────── Pine Crossing ─────────────
## Woodcutters: cabins of whole logs under split shingles, a frame saw in an open mill, a stag cut from one trunk.
static func _pine(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var c: Vector3 = f.c; var L: Callable = f.L
	var bark := SiteKit.tone("wood_floor_worn", 1.6, Color(0.6, 0.5, 0.38), "log", 0.7); var cut := SiteKit.tone("wood_floor_worn", 0.7, Color(1.3, 1.12, 0.86), "logcut", 0.35); var peeled := Homestead.timber(Color(0.88, 0.74, 0.58), "peeled"); var shake := Homestead.timber(Color(0.56, 0.5, 0.44), "shake"); var iron := _s("steel"); var chips := Mats.pbr("forest_leaves_02", 2.2, Color("c0a070"), -1.0, "chips"); var lamp := Color("ffb050")
	for q: Array in [[-20.0, -9.0, 1.35, 3.4, 2.7], [-6.0, -20.5, 0.2, 3.6, 2.8], [8.5, -20.0, -0.25, 3.0, 2.6], [21.0, -8.0, -1.4, 3.3, 2.7], [-21.0, 5.5, 1.7, 3.0, 2.5]]:
		var p: Vector3 = L.call(q[0], q[1]); Homestead.cabin(b, d, p, q[2], q[3], q[4], 2.7, peeled, cut, shake, {lamp = lamp}); var B := Basis(Vector3.UP, q[2]); w._smoke(p + B * Vector3(-q[3] - 0.5, 6.4, 0), 0.55, 320.0); Homestead.woodpile(b, p + B * Vector3(q[3] + 1.1, 0, 0.2) , q[2] + PI * 0.5, 3.0, 5, bark, cut)
	# the mill: an open roof, a log on its carriage, the saw in a frame that two people pull
	var m: Vector3 = L.call(-7.5, 17.5); var yaw := 0.12; var B := Basis(Vector3.UP, yaw); var M := func(x: float, y: float, z: float) -> Vector3: return m + B * Vector3(x, y, z)
	b.box(Vector3(15.0, 0.5, 7.2), M.call(0, -0.12, 0), Mats.wall_stone(), yaw); b.box(Vector3(14.6, 0.05, 6.8), M.call(0, 0.15, 0), chips, yaw, false)
	for x: float in [-7.0, -2.4, 2.4, 7.0]:
		for z: float in [-3.1, 3.1]: b.tube([M.call(x, 0, z), M.call(x, 3.9, z)], [0.24, 0.2], peeled, 8); Landmarks.post(b, M.call(x, 0, z), 0.24, 3.9)
		b.tube([M.call(x, 3.8, -3.6), M.call(x, 3.8, 3.6)], [0.18, 0.18], peeled, 7); b.beam(M.call(x, 3.8, 0), M.call(x, 5.9, 0), 0.2, peeled); for s: float in [-1.0, 1.0]: b.beam(M.call(x, 2.9, s * 3.1), M.call(x, 3.8, s * 2.1), 0.14, peeled)
	for z: float in [-3.1, 3.1]: b.tube([M.call(-7.6, 4.05, z), M.call(7.6, 4.05, z)], [0.18, 0.17], peeled, 7)
	Homestead.boards(b, M.call(0, 4.0, 0), yaw, 8.1, 4.2, 2.2, shake, peeled, 7)
	for s: float in [-1.0, 1.0]: b.box(Vector3(13.0, 0.18, 0.18), M.call(0, 0.62, s * 0.62), Mats.dark_wood(), yaw, false); for i in 7: b.box(Vector3(0.2, 0.6, 0.2), M.call(-6.0 + i * 2.0, 0.3, s * 0.62), Mats.dark_wood(), yaw, false)
	Grounds._limb(b, [M.call(-5.4, 1.22, 0), M.call(4.2, 1.22, 0)], [0.56, 0.52], bark, 11); b.turn(M.call(4.2, 1.22, 0), [[0, 0.5], [0.02, 0.48]], cut, 11, B * Basis(Vector3.BACK, -PI * 0.5)); b.turn(M.call(-5.4, 1.22, 0), [[-0.02, 0.5], [0, 0.52]], cut, 11, B * Basis(Vector3.BACK, -PI * 0.5)); b.box(Vector3(6.6, 0.96, 0.04), M.call(1.3, 1.26, 0.12), cut, yaw, false)
	for s: float in [-1.0, 1.0]: b.box(Vector3(0.2, 3.2, 0.2), M.call(1.2, 1.7, s * 1.05), Mats.dark_wood(), yaw)
	b.box(Vector3(0.2, 0.22, 2.4), M.call(1.2, 3.25, 0), Mats.dark_wood(), yaw, false); b.box(Vector3(0.05, 2.2, 0.26), M.call(1.2, 2.0, 0.12), iron, yaw, false); for i in 12: b.box(Vector3(0.05, 0.1, 0.09), M.call(1.2, 1.0 + i * 0.18, 0.28), iron, yaw, false)
	var wh: Vector3 = M.call(1.2, 1.9, -2.3); SkyIsle.hoop(b, wh, B, 1.5, 0.2, peeled, 20); for i in 6: var a := i * PI / 6.0; b.beam(wh + B * Vector3(cos(a), sin(a), 0) * 1.45, wh - B * Vector3(cos(a), sin(a), 0) * 1.45, 0.12, peeled)   # the wheel that keeps the saw going
	b.beam(wh + B * Vector3(0.9, 0.9, 0.1), M.call(1.2, 3.3, -0.9), 0.1, iron); for i in 9: b.lump(M.call(1.6 + 0.5 * (i % 3), 0.25, 1.6 + 0.4 * (i / 3)), Vector3(1.1, 0.5 + 0.2 * (i % 2), 0.9), 60 + i, chips, null, 8)
	for x: float in [-2.4, 2.4]: d.lantern(M.call(x, 3.6, 2.9), yaw, 0.9, lamp, 0.8)
	b.lights.append([M.call(0, 3.2, 1.6), Color("ffb060"), 1.1, 16.0])
	# boards stacked to dry, logs in a rack, the crane that lifts them
	for q: Array in [[4.5, 17.5, 0.1, 7], [5.2, 24.0, 0.25, 5]]:
		var p: Vector3 = L.call(q[0], q[1]); var T := Basis(Vector3.UP, q[2]); for r in q[3]: for i in 5: b.box(Vector3(4.6, 0.1, 0.36), p + T * Vector3(0.06 * ((r * 3 + i) % 3), 0.2 + r * 0.26, -0.9 + i * 0.45), cut, q[2], false); if i < 3: b.box(Vector3(0.12, 0.14, 2.3), p + T * Vector3(-1.9 + i * 1.9, 0.09 + r * 0.26, 0), bark, q[2], false)
		Landmarks.solid(b, Vector3(4.7, q[3] * 0.26, 2.3), Transform3D(T, p + Vector3(0, q[3] * 0.13, 0)))
	var o: Vector3 = L.call(-22.0, 17.0); for r in 4: for i in 5 - r: var y := 0.45 + r * 0.76; var z := (i - (4 - r) * 0.5) * 0.9; Grounds._limb(b, [o + Vector3(-2.9, y, z), o + Vector3(2.9, y, z)], [0.45, 0.42], bark, 9); for s: float in [-1.0, 1.0]: b.turn(o + Vector3(s * 2.9, y, z), [[0, 0.4], [0.014, 0.38]] if s > 0.0 else [[-0.014, 0.4], [0, 0.42]], cut, 9, Basis(Vector3.BACK, -PI * 0.5))
	for s: float in [-1.0, 1.0]: for x: float in [-1.6, 1.6]: b.beam(o + Vector3(x, -0.3, s * 2.35), o + Vector3(x, 1.8, s * 2.2), 0.18, peeled)
	var k: Vector3 = L.call(-14.5, 11.0); for i in 3: b.tube([k + _dir(i * TAU / 3.0 + 0.3) * 2.6 - Vector3(0, 0.2, 0), k + Vector3(0, 6.4, 0) + _dir(i * TAU / 3.0 + PI) * 0.2], [0.2, 0.13], peeled, 7); Landmarks.post(b, k + _dir(i * TAU / 3.0 + 0.3) * 2.3, 0.22, 2.0)
	b.beam(k + Vector3(0, 6.2, 0), k + Vector3(0, 3.1, 0), 0.06, Homestead.rope()); b.tube([k + Vector3(-1.7, 2.9, 0.2), k + Vector3(1.7, 3.0, -0.2)], [0.36, 0.33], bark, 9)
	# the stag of the crossing, and the fire the village sits round
	_stag(b, L.call(1.5, -9.5), 0.0, 2.7, peeled, bark, cut); var h: Vector3 = L.call(0.5, 1.5); for i in 11: b.lump(h + _dir(i * TAU / 11.0) * 1.35 + Vector3(0, 0.12, 0), Vector3(0.7, 0.5, 0.6), i, Mats.wall_stone(), null, 7)
	for i in 5: b.beam(h + _dir(i * TAU / 5.0) * 0.9, h - _dir(i * TAU / 5.0) * 0.1 + Vector3(0, 0.9, 0), 0.2, bark)
	d.fire(h + Vector3(0, 0.1, 0), 1.5, Color("ff8a3a"), 2.0); b.lights.append([h + Vector3(0, 1.8, 0), Color("ff9a4a"), 1.5, 18.0]); w._smoke(h + Vector3(0, 1.6, 0), 0.6, 260.0)
	for i in 4: var a := i * TAU / 4.0 + 0.7; var p := h + _dir(a) * 3.5; var t := _dir(a + PI * 0.5) * 1.2; Grounds._limb(b, [p - t + Vector3(0, 0.34, 0), p + t + Vector3(0, 0.34, 0)], [0.36, 0.34], bark, 9); b.box(Vector3(2.4, 0.03, 0.44), p + Vector3(0, 0.68, 0), cut, -a - PI * 0.5, false)
	for q: Array in [[12.0, -13.5, 0.4], [-13.5, -13.5, 2.2]]: Homestead.fishrack(d, L.call(q[0], q[1]), q[2], 2.6, Color("7a4a30"), 1)
	Homestead.cart(b, L.call(13.5, 13.0), 0.6, peeled, bark); Homestead.well(b, L.call(9.0, -9.5), 0.3, peeled, shake); Homestead.fence(b, [L.call(-27.0, -14.0), L.call(-26.5, -3.0), L.call(-27.0, 9.0)], 1.1, bark); Homestead.fence(b, [L.call(26.5, -13.0), L.call(26.0, -2.0)], 1.1, bark)
	for q: Array in [[4.5, 11.0], [-13.0, 2.0], [12.5, -4.0], [6.0, -15.0]]: d.path_light(L.call(q[0], q[1]), 1.1, lamp)
	b.beacon_tower(L.call(14.0, 7.0), lamp, 2.7); _lit(b, L, [[-12.0, -6.0], [-3.0, -13.0], [11.0, -10.0], [-4.0, 10.0], [8.0, 6.0]], Color("ffb060")); World.mown.append([Vector2(c.x, c.z), 9.0])

## A stag hewn from one trunk: it stands on what is left of it.
static func _stag(b: SiteKit, p: Vector3, yaw: float, k: float, wood: Material, bark: Material, cut: Material) -> void:
	var B := Basis(Vector3.UP, yaw); var L := func(x: float, y: float, z: float) -> Vector3: return p + Vector3(0, 0.9, 0) + B * Vector3(x, y, z) * k
	b.turn(p, [[-0.4, 2.3], [0.2, 1.9], [0.86, 1.8]], bark, 11); b.turn(p, [[0.85, 1.76], [0.9, 1.7]], cut, 11); Landmarks.post(b, p, 1.8, 0.9)
	b.tube([L.call(0, 1.02, -0.62), L.call(0, 1.08, -0.3), L.call(0, 1.06, 0.15), L.call(0, 1.16, 0.45), L.call(0, 1.5, 0.66), L.call(0, 1.82, 0.78)], [0.17, 0.27, 0.26, 0.24, 0.15, 0.11], wood, 9); b.tube([L.call(0, 1.86, 0.72), L.call(0, 1.88, 0.92), L.call(0, 1.76, 1.14)], [0.12, 0.12, 0.05], wood, 8)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.46, 0.4]: b.tube([L.call(x * 0.14, 1.0, z), L.call(x * 0.16, 0.55, z + (0.1 if z < 0.0 else 0.02)), L.call(x * 0.15, 0.0, z)], [0.13, 0.07, 0.055], wood, 7)
		b.tube([L.call(x * 0.07, 1.94, 0.76), L.call(x * 0.34, 2.24, 0.62), L.call(x * 0.5, 2.62, 0.7), L.call(x * 0.42, 2.98, 0.86)], [0.05, 0.045, 0.035, 0.008], wood, 6); b.beam(L.call(x * 0.1, 1.9, 0.72), L.call(x * 0.27, 1.98, 0.66), 0.14 * k * 0.4, wood, 0.05, 0.3)
		for q: Array in [[0.34, 2.24, 0.62, 0.36, 2.46, 0.9], [0.5, 2.62, 0.7, 0.74, 2.86, 0.72], [0.46, 2.5, 0.68, 0.64, 2.62, 0.46]]: b.tube([L.call(x * q[0], q[1], q[2]), L.call(x * q[3], q[4], q[5])], [0.036, 0.006], wood, 5)
	b.tube([L.call(0, 1.08, -0.66), L.call(0, 0.96, -0.82)], [0.06, 0.02], wood, 5); Landmarks.solid(b, Vector3(0.5, 1.2, 1.6) * k, Transform3D(B, L.call(0, 0.8, 0)))

## Plain light over a village square, without haze or a far glow: enough to walk by at night.
static func _lit(b: SiteKit, L: Callable, spots: Array, col: Color) -> void:
	for q: Array in spots: b.lamp(L.call(q[0], q[1], 3.6), col, 2.0, 15.0)

# ───────────── the people ─────────────
## Who lives where, by a village's id: [trade, x, z, x and z they look towards, what they do, what they have to say of their own].
const FOLK := {
	"town0": [
		["Fisher", 5.2, -14.4, 7.5, -29.0, "Fixing_Kneeling", ["A net is mostly holes. The art is in where you put the string.", "The big carp live under the pool's islet. They grow on moonlight, the fat devils, and they know every hook I own."]],
		["Ferryman", 20.0, 2.2, 30.0, 0.0, "Idle", ["Bridge east, bridge south, and me for everywhere else. Can you swim? Good. Then you owe me nothing.", "My grandfather rowed people over. Then they built the bridges. Now I row over people who dislike bridges."]],
		["Fisher", 8.0, 3.6, 8.0, 9.0, "Idle_Talking", ["Perch, carp, eel! Out of the water this morning and still angry about it.", "Smoked keeps a month. Fresh keeps till noon. Choose by how far you are walking."]],
		["Granny", -7.4, 8.0, -7.5, 11.0, "Idle_FoldArms", ["I light the lake god's lamp at dusk. Sixty years, and he has never once said thank you. But nobody has drowned.", "When the moon is full the pool shines right through the water. Sit there then, if you cultivate. Bring a coat."]],
		["Weaver", 15.0, 3.0, 17.2, 2.9, "Farm_Harvest", ["Reed for the roofs, reed for the baskets, reed for the beds. If the lake ever dries up we shall all be naked and wet.", "Those blue cloths are dyed with lake mud and patience."]],
		["Old", -19.0, 1.0, 0.0, 0.0, "Idle", ["This was dry land once, they say, and the village stood on a hill. The river changed its mind one night. We are what was left of the hill.", "Four carp on the mast: one for each family that stayed when the water came."]],
	],
	"town2": [
		["Potter", 7.4, 7.2, 6.8, 6.2, "Fixing_Kneeling", ["Clay remembers. Touch it angry and the pot cracks in the fire, three weeks later, out of spite.", "Do not lean on that. Nor that. Best keep your sleeves in altogether."]],
		["Kiln-keeper", -14.2, -10.6, -16.5, -15.0, "Farm_PlantSeed", ["Seven chambers, one fire. It climbs the dragon's back by itself. All I do is feed it and lie awake.", "She has not gone out since my father's day. If she ever does, I am leaving before anyone notices."]],
		["Potter", -6.2, 8.4, -7.0, 7.4, "Fixing_Kneeling", ["A hundred jars for the Azure Cloud's pill hall this month. They break forty. Nobody will tell me how.", "That green is called sky after rain. My sister calls it pond."]],
		["Carter", 15.6, 3.0, 17.0, 1.0, "Idle_FoldArms", ["Straw, jars, straw, jars, straw. Then the road. Then half as many jars.", "Mind the ash. It gets into your boots, your rice and your children."]],
		["Woodcutter", -17.4, -10.4, -19.0, -12.5, "TreeChopping", ["The dragon eats a pine a day. I am married to that kiln more than the keeper is.", "The charcoal burners next door do it all with smoke and no flame. Body cultivators sit in it, for their health. I ask you."]],
		["Granny", 2.6, 6.2, 0.0, -1.0, "Idle", ["The big vat? First pot that ever came whole out of the fire. We filled it with coals, so it would not get above itself.", "I washed once. By evening you could not tell."]],
	],
	"town3": [
		["Root-warden", 3.4, 3.4, 0.0, 0.0, "Idle_FoldArms", ["Seven roots, one tree, and nobody has ever found the trunk. We do not dig. Our grandparents were quite clear about that.", "The seed is warm, put your hand on it. It has been about to sprout for nine hundred years."]],
		["Herb-picker", 8.4, 6.6, 9.5, 7.5, "Farm_Harvest", ["The bright ones light your way. The red ones light it only once.", "Dry them in shade, never sun. Sun makes them bitter, and me too."]],
		["Mushroom-seller", -5.4, 10.2, -7.5, 6.5, "Idle_Talking", ["Caps for soup, caps for coughs, caps for conversations with your ancestors. Do not mix up the baskets.", "They grow on the roots overnight. We pick, we thank, we do not ask."]],
		["Vow-keeper", -10.6, -4.4, 0.0, 0.0, "Idle", ["Tie a red strip to a root and say what you want. The tree is slow, so want something that keeps.", "The hollow stump over there is where the qi pools. The old ones say it is a root that was pulled, like a tooth."]],
		["Brother", 12.6, 4.4, 20.0, -2.5, "Farm_Watering", ["You water a roof here, in summer. My cousin in the market laughed until he saw his own roof in a storm.", "At night the roots creak. You get used to it. Then one night they do not creak, and that is worse."]],
		["Granny", 0.0, 13.4, 0.0, 0.0, "Idle_FoldArms", ["When I was a girl the tips did not meet over the square. Look at them now. Another hundred years and we shall need no roofs.", "Something bit this hill, long ago. My mother said so. I said, then where is the rest of it?"]],
	],
	"town4": [
		["Bath-keeper", 3.4, -11.6, 0.0, 0.0, "Idle_Talking", ["Wash first, then soak. That is the whole of our law, and people still break it.", "Hot, hotter, and the upper basin. Cultivators ask for the upper basin. Then they ask for water."]],
		["Tub-binder", -6.8, 4.8, -9.5, 2.0, "Fixing_Kneeling", ["Cypress. Pine leaks, and cedar makes the old men sneeze.", "The steam comes out of the same rock as the springs up the path. They get the qi, we get the bathers."]],
		["Tea-seller", 10.4, 12.7, 11.5, 9.0, "Idle", ["After the bath, tea. After the tea, sleep. After that you may worry about your sect again.", "I use the lowest basin's water for the pot. It is perfectly clean, and you would not have asked if I had not told you."]],
		["Granny", 6.6, 14.4, 11.5, 16.0, "Farm_Harvest", ["Eighty towels a day. In this mist they dry by the next emperor.", "A great swordsman wept in that pool once, all night. In the morning he paid for everyone's breakfast."]],
	],
	"town5": [
		["Sawyer", -4.6, 19.4, -6.3, 17.6, "Farm_PlantSeed", ["One pulls, one pushes, and neither says which is which. Married thirty years to that saw.", "Boards for the market, beams for the sects, sawdust for my pillow."]],
		["Woodcutter", 10.4, -13.0, 9.0, -16.0, "TreeChopping", ["Two strokes a breath and let the axe fall. The body cultivators at the yard hit the tree with their heads. It is not even quicker.", "We plant three for every one we fell. The mountain counts, even if the sects do not."]],
		["Hunter", 2.6, 5.4, 0.5, 1.5, "Idle_FoldArms", ["Foxes on the ridge again, and not all of them on four legs. Stay near the fire.", "The stag? He stood in that very spot when the first cabin went up, and would not be moved. So the carver let him stay."]],
		["Carver", 4.6, -7.4, 1.5, -9.5, "Fixing_Kneeling", ["All out of one trunk. I only took away what was not deer.", "Every spring his antlers want oil, and every spring some disciple tries to climb him."]],
	],
}

## The talk of those who live in the reworked villages: something of their own before the news of the sects. "" for the others.
static func own_line(id: String, pick: int) -> String:
	var parts := id.split("_"); var men: Array = FOLK.get("town" + parts[1], []) if World.valley_remake else []; var j := int(parts[2])
	return men[j][6][posmod(pick, men[j][6].size())] if j < men.size() else ""

static func tooled(look: Dictionary, work: String) -> Dictionary:
	if work == "TreeChopping": look.tool = "axe"
	return look
static func folk(world: World, ti: int) -> Array:
	var tw: Dictionary = Terrain.settlements()[ti]; var out := []; var rng := RandomNumberGenerator.new(); rng.seed = 7300 + ti; var men: Array = FOLK[tw.id]
	for j in men.size():
		var q: Array = men[j]; var p: Vector2 = tw.pos + Vector2(q[1], q[2])
		out.append({id = "folk_%d_%d" % [ti, j], xf = Transform3D(Basis(Vector3.UP, atan2(q[3] - q[1], q[4] - q[2])), world.at(p.x, p.y, 0.05)), look = tooled(Cast.villager(q[0], rng), q[5]), name = "%s %s" % [q[0], Outlands.SURNAMES[(j * 5 + ti * 3) % Outlands.SURNAMES.size()]], anim = q[5]})
	return out
