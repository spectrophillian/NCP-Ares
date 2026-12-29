class_name SectTowns
extends RefCounted
## The living part of the lands behind the sects: one settlement in each, the road running through it from gate to gate, its people,
## the guards and wanderers on the roads, and the shrines, lamps and banners beside them. Where they lie: Domains.TOWNS.
## In a town's own frame z runs along the street (+z towards the hall one comes from) and x across it. |x| < 3.2 stays free.

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
static func _s(slot: String) -> Material: return SiteKit.PIECE._surface(slot)

static func dress(k: String) -> Dictionary:
	match k:
		"righteous": return Sects.virtue_dress()
		"demonic": return Sects.lotus_dress()
		"beast": return Sects.den_dress()
		"blood": return Sects.blood_dress()
	return Sects.iron_dress()
const FIRE := {righteous = Color("fff0b0"), demonic = Color("b060f0"), beast = Color("ff9a40"), blood = Color("ff3a28"), fang = Color("ffb060")}
const SIGN := {righteous = "百灯院", demonic = "黑莲泽", beast = "兽母营", blood = "血税村", fang = "铁犬坊"}

static func open(w: World) -> void:
	if not Domains.on(): return
	for k: String in Domains.TOWNS:
		var c := Domains.town(k); var B := Domains.town_frame(k); var b := SiteKit.new(w, "Town_" + k); var d := SiteKit.new(w, "Town_%s_detail" % k); b.far = 520.0; d.far = 180.0; b.recolor = dress(k); d.recolor = b.recolor
		var f := {w = w, b = b, d = d, c = c, B = B, yaw = B.get_euler().y, fire = FIRE[k], glow = Mats.glow(FIRE[k], 1.0, 1.0, false), k = k, sign = SIGN[k],
			L = func(x: float, z: float, y := 0.0) -> Vector3: var v := c + B * Vector3(x, 0, z); return Vector3(v.x, Terrain.h(v.x, v.z) + y, v.z)}
		match k:
			"righteous": _cloister(f)
			"demonic": _mere(f)
			"beast": _camp(f)
			"blood": _tithe(f)
			"fang": _kennels(f)
		World.mown.append([Vector2(c.x, c.z), 22.0]); b.commit(); d.commit(); _entrance(w, k); _wayside(w, k)

static func _lights(f: Dictionary, spots: Array, y := 3.6, energy := 1.8) -> void:
	for q: Array in spots: f.b.lamp(f.L.call(q[0], q[1], y), f.fire.lerp(Color("ffd8a0"), 0.35), energy, 15.0)

# ───────────── Hundred Lamps Cloister ─────────────
## White walls, blue tiles, a tower, beds for whoever comes on foot, and a hundred lamps nobody has ever let go out.
static func _cloister(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var L: Callable = f.L; var y: float = f.yaw; var gold := _s("gold"); var white := Mats.wall_stone(); var floor_ := Mats.court_floor(); var silk := Mats.cloth(Color("3a6a9a"), "virtuesilk"); var lamp := Color("ffe2a0")
	b.lane(L.call(0, 23.0, 0.05), L.call(0, -23.0, 0.05), 5.4, floor_, gold); World.bare.append_array(range(12).map(func(i: int) -> Array: var p: Vector3 = L.call(0, 22.0 - i * 4.0); return [Vector2(p.x, p.z), 3.4]))
	for s: float in [1.0, -1.0]: _portal(f, s)
	var style := {wall = Mats.plaster(), post = Mats.lacquer(), trim = gold, light = Color("ffe6b0"), cloth = Color("3a6a9a")}
	LanternTown.house(b, d, L.call(12.6, 11.0), y - PI * 0.5, 5.4, 3.2, 2, 31, style)   # the pilgrims' house
	for q: Array in [[12.4, -3.6, -0.5, 4.2, 1], [12.0, -15.2, -0.5, 3.6, 2], [-12.2, 13.6, 0.5, 4.0, 3]]: Homestead.cottage(b, d, L.call(q[0], q[1]), y + PI * q[2], {hw = q[3], hd = 2.8, h = 2.7, lift = 0.5, porch = 1.7, wall = Mats.plaster(), post = Mats.lacquer(), trim = gold, cloth = silk, light = Color("ffe6b0"), roof = "tile", rise = 1.9, lamp = lamp, seed = q[4]})
	Landmarks.pagoda(b, L.call(-13.6, -14.0), y, 5, 3.3, 3.5, Landmarks.lit(Color("ffe2a0"), 0.9))
	# the hundred lamps: rings of white stone one above the other, a flame on every step
	var o: Vector3 = L.call(-9.4, 0.4); var rows := [[4.2, 0.0, 34], [3.3, 0.55, 27], [2.4, 1.1, 20], [1.5, 1.65, 13], [0.7, 2.2, 6]]
	for i in 5: var q: Array = rows[i]; b.turn(o, [[-0.4, q[0] + 0.1], [q[1] + 0.42, q[0]], [q[1] + 0.5, q[0] - 0.08], [q[1] + 0.5, maxf(q[0] - 1.1, 0.1)]], white, 36); b.ring(o + Vector3(0, q[1] + 0.52, 0), q[0] - 0.2, q[0] - 0.06, gold, 0.04, 36)
	for q: Array in rows: for j in int(q[2]): var p: Vector3 = o + _dir(j * TAU / float(q[2]) + float(q[1])) * (float(q[0]) - 0.46) + Vector3(0, float(q[1]) + 0.5, 0); d.turn(p, [[0, 0.1], [0.1, 0.15], [0.12, 0.11]], gold, 6); d.fire(p + Vector3(0, 0.08, 0), 0.34, lamp, 0.0)
	Landmarks.post(b, o, 4.2, 0.55); Landmarks.post(b, o, 3.3, 1.1); Landmarks.post(b, o, 2.4, 3.2); b.lights.append([o + Vector3(2.0, 3.4, 0), lamp, 1.5, 20.0]); d.glow_at(o + Vector3(0, 3.0, 0), lamp, 3.2); LandSites._lotus_lamp(b, o + Vector3(0, 2.7, 0), f.fire, 1.2)
	# a bell under its own roof, tables where everyone eats, beds of herbs, robes on a line, strings of lamps over the street
	var bell: Vector3 = L.call(-10.5, -6.4); SkyIsle.kiosk(b, bell, 1.9, 3.0); b.turn(bell + Vector3(0, 1.3, 0), [[0, 0.66], [0.1, 0.62], [0.9, 0.48], [1.4, 0.36], [1.6, 0.1]], _s("bronze"), 14)
	for z: float in [4.8, 1.6]: b.box(Vector3(0.9, 0.1, 2.4), L.call(6.6, z, 0.78), Mats.dark_wood(), y); for s: float in [-1.0, 1.0]: b.box(Vector3(0.34, 0.08, 2.4), L.call(6.6 + s * 0.85, z, 0.44), Mats.dark_wood(), y, false); b.box(Vector3(0.7, 0.8, 0.12), L.call(6.6, z + s * 0.9, 0.38), Mats.dark_wood(), y, false)
	for j in 6: d.turn(L.call(6.4 + 0.4 * (j % 2), 5.6 - j * 0.86, 0.83), [[0, 0.06], [0.08, 0.12], [0.08, 0.09]], white, 7)
	for i in 3: var p: Vector3 = L.call(-7.4, 19.4 - i * 1.7); b.box(Vector3(3.6, 0.4, 1.1), p + Vector3(0, 0.14, 0), white, y, false); b.box(Vector3(3.3, 0.06, 0.84), p + Vector3(0, 0.35, 0), Mats.pbr("forest_leaves_02", 1.0, Color("6a5a3c"), -1.0, "bed"), y, false); for j in 9: d.lump(L.call(-8.8 + j * 0.36, 19.4 - i * 1.7 + 0.16 * (j % 2), 0.5), Vector3(0.34, 0.4, 0.34), j + i * 9, Mats.plain([Color("5a8a4a"), Color("7a9a4e"), Color("6a7ab0")][i], 0.95, 0.0, "herb%d" % i), null, 6)
	Homestead.line(d, L.call(17.5, -9.6), L.call(8.8, -9.6), [Color("e8e4d8"), Color("3a6a9a"), Color("e8e4d8"), Color("e8e4d8"), Color("3a6a9a")])
	for z: float in [16.5, 7.5, -8.5, -17.5]:
		var a: Vector3 = L.call(-4.2, z); var e: Vector3 = L.call(4.2, z)
		for p: Vector3 in [a, e]: b.turn(p, [[-0.3, 0.2], [0.3, 0.16], [4.6, 0.09]], Mats.lacquer(), 7); b.turn(p + Vector3(0, 4.6, 0), [[0, 0.12], [0.16, 0.16], [0.3, 0.02]], gold, 7); Landmarks.post(b, p, 0.16, 4.6)
		for j in 8: var t := (j + 0.5) / 8.0; var p := a.lerp(e, t) + Vector3(0, 4.5 - 0.9 * sin(t * PI), 0); d.beam(a.lerp(e, j / 8.0) + Vector3(0, 4.5 - 0.9 * sin(j / 8.0 * PI), 0), a.lerp(e, (j + 1) / 8.0) + Vector3(0, 4.5 - 0.9 * sin((j + 1) / 8.0 * PI), 0), 0.025, Homestead.rope()); d.lump(p - Vector3(0, 0.22, 0), Vector3(0.3, 0.34, 0.3), j, Landmarks.lit(lamp, 1.0), null, 7)
	_lights(f, [[0, 17.0], [0, 6.0], [0, -6.0], [0, -17.0], [-8.0, 9.0]])
	Homestead.well(b, L.call(-6.2, -17.4), y, Mats.lacquer(), Mats.roof()); Homestead.crates(b, L.call(6.4, 17.2), y, 4, 7)
	for q: Array in [["blossom", -17.5, 6.5, 0.72], ["blossom", 7.4, -9.4, 0.5], ["pine", 19.0, 3.2, 0.7], ["pine", -19.5, -5.0, 0.8]]: Homestead.tree(w, null, q[0], L.call(q[1], q[2]), q[3], int(q[1]), Color(1.7, 1.5, 1.0) if q[0] == "blossom" else Color.WHITE, 0.85 if q[0] == "blossom" else 0.0)

# ───────────── Blackpetal Mere ─────────────
## A village on stilts over ink-black water: one long boardwalk, houses at the ends of side piers, lotus as tall as the doors.
static func _mere(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var c: Vector3 = f.c; var B: Basis = f.B; var L: Callable = f.L; var y: float = f.yaw; var ink := LandSites._ink(); var tar := SiteKit.tone("wood_floor_worn", 1.6, Color(0.92, 0.76, 0.98), "mereplank", 0.7, 0.0); var black := SiteKit.tone("monastery_stone_floor", 2.6, Color(0.62, 0.5, 0.72), "merepost", 0.7); var lamp := Color("c07aff"); var level := c.y - 0.22
	var at := func(x: float, z: float, up := 0.0) -> Vector3: var v := c + B * Vector3(x, 0, z); return Vector3(v.x, level + up, v.z)
	b.turn(Vector3(c.x, level, c.z), [[-0.3, 21.6], [0.0, 21.5]], ink, 48); World.bare.append([Vector2(c.x, c.z), 21.0])
	var o := {wood = tar, post = black, lamp = lamp, deep = 1.4}
	Homestead.pier(b, d, L.call(0, 23.4, 0.07), L.call(0, -23.4, 0.07), 4.2, {wood = tar, post = black, rail = false, deep = 1.4})
	for z: float in [17.0, 9.0, 1.0, -7.0, -15.0]: for s: float in [-1.0, 1.0]: d.path_light(at.call(s * 2.55, z, 0.22), 0.8, lamp, 0.6)
	var wall := SiteKit.tone("wood_floor_worn", 1.9, Color(0.86, 0.7, 0.96), "merewall", 0.7, 0.0); var silk := Mats.cloth(Color("4a2468"), "meresilk")
	for q: Array in [[11.4, 12.0, 3.2, 1, 1], [12.6, -0.6, 3.5, 2, 1], [10.6, -12.6, 3.0, 3, 1], [-11.0, 13.0, 3.0, 4, 1], [-12.4, 1.6, 3.3, 5, 2], [-11.2, -11.4, 3.2, 6, 1]]:
		var s := signf(q[0]); Homestead.cottage(b, d, at.call(q[0], q[1]), y - s * PI * 0.5, {hw = q[2], hd = 2.4, h = 2.5, storeys = q[4], lift = 0.55, deep = 1.4, climb = 0.2, porch = 1.6, awn = q[4] == 1, wall = wall, post = black, trim = tar, cloth = silk, light = Color("c890ff"), roof = "tile", rise = 1.9, lamp = lamp, seed = q[3]})
		Homestead.pier(b, d, at.call(s * 2.1, q[1], 0.27), at.call(q[0] - s * 4.2, q[1], 0.27), 1.8, {wood = tar, post = black, rail = false, deep = 1.4})
	# the lotus, black as the water; the light in them is what the garden's array drinks
	for q: Array in [[6.6, 5.6, 1.0, 0], [-6.2, 7.2, 0.72, 1], [-6.4, -5.0, 1.15, 2], [6.0, -6.6, 0.8, 3], [15.8, 6.2, 0.7, 4], [-17.0, -5.4, 0.8, 5]]: _lotus(f, at.call(q[0], q[1]), q[2], q[3])
	for q: Array in [[7.4, 17.6, 4.0, 9], [-6.6, -17.6, 4.4, 10], [16.4, -7.0, 3.2, 8], [-16.6, 7.4, 3.2, 7]]: Grounds._pads(d, at.call(q[0], q[1], 0.03), 0.4, q[2], q[3], int(q[0]))
	for i in 34: var a := i * TAU / 34.0; if absf(sin(a - PI * 0.5) if false else (B.inverse() * _dir(a)).x) > 0.2: Grounds._reeds(d, L.call((B.inverse() * _dir(a)).x * 21.2, (B.inverse() * _dir(a)).z * 21.2), 8, 700 + i, 2.5)
	for q: Array in [[8.6, 16.4, 0.5], [-7.6, -15.0, 2.4]]: Landmarks._boat(b, d, at.call(q[0], q[1], 0.05), y + q[2], 0.8, false)
	# gates like two petals about to close; masks for the drowned; nets of reed; jars nobody opens
	for s: float in [1.0, -1.0]: _portal(f, s)
	var m: Vector3 = at.call(-4.6, -1.0); b.turn(m, [[-1.2, 0.2], [3.4, 0.14]], black, 7); Landmarks.post(b, m, 0.2, 3.4)
	for i in 5: var a := i * 1.3; d.turn(m + _dir(a) * 0.24 + Vector3(0, 1.1 + i * 0.44, 0), [[-0.24, 0.02], [-0.1, 0.17], [0.12, 0.2], [0.26, 0.05]], Mats.plain(Color("d8d0dc"), 0.7, 0.0, "mask"), 8, Basis(Vector3.UP, -a + PI * 0.5), 0.45); for s: float in [-1.0, 1.0]: d.box(Vector3(0.07, 0.03, 0.04), m + _dir(a) * 0.34 + _dir(a + PI * 0.5) * s * 0.08 + Vector3(0, 1.18 + i * 0.44, 0), black, -a + PI * 0.5, false)
	Homestead.net(d, at.call(4.4, 14.6, 0.0), at.call(4.8, 8.8, 0.0)); for i in 5: Homestead.jar(b, at.call(-4.0 - 0.7 * (i % 3), -10.4 - 0.7 * (i / 3), 0.4), 0.7, Homestead.clay(Color(0.4, 0.3, 0.46), "merejar"), true)
	b.box(Vector3(2.6, 0.2, 2.4), at.call(-4.6, -10.6, 0.3), tar, y); _lights(f, [[0, 14.0], [0, 4.0], [0, -7.0], [0, -18.0], [9.0, 5.0], [-9.0, -5.0]])

## A lotus of black glass with a violet heart. `k`: its size, 1 is as tall as a door.
static func _lotus(f: Dictionary, p: Vector3, k: float, seed: int) -> void:
	var b: SiteKit = f.b; var dark := SiteKit.tone("monastery_stone_floor", 2.0, Color(0.34, 0.24, 0.44), "blacklotus", 0.35, 0.0)
	for r in 3:
		var n := 8 - r; for i in n: var a := i * TAU / n + r * 0.4 + seed; Sects.petal(b, p + _dir(a) * (0.8 - 0.22 * r) * k - Vector3(0, 0.3, 0), _dir(a), (1.35 - 0.2 * r) * k, (1.3 + 0.62 * r) * k, (1.5 - 0.55 * r) * k, 0.25 * k, dark, f.glow if (i + r) % 2 == 0 else null, 0.12 * k, false)
	b.turn(p, [[0.1, 0.5 * k], [0.7 * k, 0.55 * k], [0.95 * k, 0.4 * k], [0.95 * k, 0.05]], Mats.glow(Color("a850f0"), 1.2, 1.0, false), 10); Landmarks.post(b, p - Vector3(0, 0.6, 0), 1.3 * k, 1.6 * k + 0.6); f.d.glow_at(p + Vector3(0, 1.0 * k, 0), Color("b060f0"), 1.8 * k)

# ───────────── Packmother's Camp ─────────────
## Hides over bone. The tamers move with the herd, so nothing here has a foundation, and everything has teeth.
static func _tent(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, r: float, h: float, hide: int, fire: Color) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := Mats.dark_wood(); var skin := Sects.hide(hide); var trim := Sects.hide(hide + 1)
	b.turn(p, [[-0.3, r], [0.5, r * 0.98], [h * 0.42, r * 0.8], [h * 0.8, r * 0.36], [h, r * 0.16]], skin, 11, B); b.turn(p, [[0.5, r * 1.01], [0.95, r * 0.96]], trim, 11, B); b.turn(p, [[h * 0.42, r * 0.83], [h * 0.52, r * 0.7]], trim, 11, B); Landmarks.post(b, p, r * 0.86, h * 0.7)
	for i in 7: var a := i * TAU / 7.0 + yaw; b.beam(p + _dir(a) * r * 1.05 - Vector3(0, 0.2, 0), p + Vector3(0, h * 0.98, 0) + _dir(a + PI) * r * 0.3 + Vector3(0, 0.75, 0), 0.13, wood)
	b.box(Vector3(1.25, 2.0, 0.1), p + B * Vector3(0, 0.95, r * 0.93), Landmarks.lit(Color("ffa050"), 0.7), yaw, false, -0.2)
	for s: float in [-1.0, 1.0]: b.box(Vector3(0.5, 2.2, 0.08), p + B * Vector3(s * 0.62, 1.0, r * 0.97), trim, yaw + s * 0.3, false, -0.2); b.tube([p + B * Vector3(s * 1.1, -0.2, r + 0.3), p + B * Vector3(s * 1.25, 1.5, r + 0.45), p + B * Vector3(s * 0.55, 2.9, r + 0.1)], [0.2, 0.16, 0.02], Sects.bone(), 7)
	d.lantern(p + B * Vector3(0, 2.75, r + 0.3), yaw, 0.7, fire, 0.5)

static func _camp(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var L: Callable = f.L; var y: float = f.yaw; var bone := Sects.bone(); var wood := Mats.dark_wood()
	for i in 12: var p: Vector3 = L.call(0, 22.0 - i * 4.0); World.bare.append([Vector2(p.x, p.z), 3.4])
	for q: Array in [[-12.5, 12.5, 0.55, 3.4, 5.2, 0], [12.0, 14.0, -0.6, 3.2, 4.8, 2], [13.6, 3.2, -0.5, 2.8, 4.3, 1], [-14.0, 2.6, 0.45, 2.9, 4.4, 3], [11.5, -16.5, -0.35, 3.0, 4.6, 0]]: _tent(b, d, L.call(q[0], q[1]), y + PI * q[2], q[3], q[4], q[5], f.fire)
	# the den-mother's hall: a hide the size of a sail over the ribs of something that did not need it any more
	var hall: Vector3 = L.call(-12.6, -11.0); var H := Basis(Vector3.UP, y + PI * 0.5); var rings := []
	for i in 7:
		var z := lerpf(-5.2, 5.2, i / 6.0); var k := 1.0 - 0.1 * absf(i - 3.0) / 3.0; var ring := PackedVector3Array(); var rib := []
		for j in 9: var a := lerpf(-0.12, PI + 0.12, j / 8.0); var v := hall + H * Vector3(cos(a) * 4.0 * k, sin(a) * 4.9 * k, z); ring.append(v); rib.append(hall + H * Vector3(cos(a) * 4.18 * k, sin(a) * 5.1 * k, z))
		rings.append(ring); b.tube(rib, [0.3, 0.28, 0.26, 0.24, 0.26, 0.24, 0.26, 0.28, 0.3], bone, 6)
	b.skin(rings, Sects.hide(0)); Landmarks.solid(b, Vector3(7.2, 4.6, 10.6), Transform3D(H, hall + Vector3(0, 2.0, 0)))
	var door := hall + H * Vector3(0, 0, 5.3); b.box(Vector3(2.0, 2.8, 0.2), door + Vector3(0, 1.3, 0), Landmarks.lit(Color("ffa050"), 0.8), y + PI * 0.5, false); b.skull(door + Vector3(0, 4.4, 0) + H * Vector3(0, 0, 0.3), 1.9, y + PI * 0.5, bone, f.glow)
	for s: float in [-1.0, 1.0]: b.box(Vector3(0.9, 3.0, 0.12), door + H * Vector3(s * 1.25, 1.4, 0.12), Sects.hide(3), y + PI * 0.5 + s * 0.25, false); d.fire_bowl(door + H * Vector3(s * 2.6, 0, 1.2), f.fire, 1.0, s > 0.0)
	# the pens, and the fire between them
	for q: Array in [[11.8, -6.4, 4.0], [-7.6, 19.6, 2.7]]:
		var o: Vector3 = L.call(q[0], q[1]); var pts := []; for j in 13: if j != 9: pts.append(o + _dir(j * TAU / 12.0 + y) * q[2])
		Homestead.fence(b, pts.slice(0, 9).map(func(v: Vector3) -> Vector3: return Vector3(v.x, Terrain.h(v.x, v.z), v.z)), 1.15, wood); Homestead.fence(b, pts.slice(9).map(func(v: Vector3) -> Vector3: return Vector3(v.x, Terrain.h(v.x, v.z), v.z)), 1.15, wood)
		b.turn(o + _dir(1.0) * q[2] * 0.55, [[-0.1, 0.5], [0.3, 0.55], [0.32, 0.4]], wood, 9); for j in 7: d.lump(o + _dir(j * 2.4) * q[2] * 0.5 * sqrt(j / 7.0), Vector3(1.2, 0.2, 1.0), j, Homestead.straw(), null, 7)
	var h: Vector3 = L.call(-6.2, 6.0); for i in 10: b.lump(h + _dir(i * TAU / 10.0) * 1.2 + Vector3(0, 0.12, 0), Vector3(0.65, 0.45, 0.6), i, Mats.wall_stone(), null, 7)
	d.fire(h + Vector3(0, 0.1, 0), 1.6, f.fire, 2.0); b.lights.append([h + Vector3(0, 1.8, 0), Color("ff9a4a"), 1.5, 18.0]); w._smoke(h + Vector3(0, 1.8, 0), 0.6, 260.0)
	for s: float in [-1.0, 1.0]: b.beam(h + _dir(y) * s * 1.6 - Vector3(0, 0.2, 0), h + _dir(y) * s * 1.5 + Vector3(0, 1.9, 0), 0.14, bone)
	b.beam(h + _dir(y) * -1.6 + Vector3(0, 1.8, 0), h + _dir(y) * 1.6 + Vector3(0, 1.8, 0), 0.09, wood); d.lump(h + Vector3(0, 1.75, 0), Vector3(1.3, 0.6, 0.6), 4, Mats.plain(Color("7a3a22"), 0.8, 0.0, "roast"), null, 8)
	for i in 4: var a := i * PI * 0.5 + 0.6; var p := h + _dir(a) * 3.0; b.box(Vector3(1.7, 0.4, 0.6), p + Vector3(0, 0.2, 0), Sects.hide(i), -a + PI * 0.5, false)
	# totems and tusks for a gate, hides on frames, meat on racks, drums
	for s: float in [1.0, -1.0]: _portal(f, s)
	for q: Array in [[6.4, 9.0, 1.2], [6.8, -12.0, 1.9], [-6.6, -4.4, 1.5], [-6.0, -18.4, 1.3]]:
		var p: Vector3 = L.call(q[0], q[1]); var T := Basis(Vector3.UP, y + q[2]); for s: float in [-1.0, 1.0]: b.beam(p + T * Vector3(s * 1.1, -0.2, 0), p + T * Vector3(s * 1.0, 2.5, 0), 0.12, wood)
		b.beam(p + T * Vector3(-1.2, 2.4, 0), p + T * Vector3(1.2, 2.4, 0), 0.1, wood); b.box(Vector3(1.7, 1.75, 0.05), p + Vector3(0, 1.4, 0), Sects.hide(int(q[1]) + 20), y + q[2], false)
	Homestead.fishrack(d, L.call(5.6, 18.4), y + 0.3, 3.0, Color("8a4a34"), 2); Homestead.fishrack(d, L.call(-17.6, 8.0), y + 1.2, 3.0, Color("8a4a34"), 2); Homestead.woodpile(b, L.call(17.6, 9.0), y + 1.2, 3.2, 4, wood, Homestead.timber(Color(1.4, 1.1, 0.8), "logcut"))
	for q: Array in [[-3.9, -10.0, 0.62], [-3.9, -12.0, 0.5]]: var p: Vector3 = L.call(q[0], q[1]); b.turn(p, [[0, q[2] * 0.8], [q[2] * 0.8, q[2]], [q[2] * 1.5, q[2] * 0.86]], wood, 11); b.turn(p, [[q[2] * 1.5, q[2] * 0.88], [q[2] * 1.56, q[2] * 0.8], [q[2] * 1.57, 0.02]], Sects.hide(2), 11); Landmarks.post(b, p, q[2], q[2] * 1.5)
	_lights(f, [[0, 14.0], [2.0, 2.0], [0, -8.0], [0, -18.0], [9.0, 8.0]])

# ───────────── Redtithe ─────────────
## The river sect's own village: narrow black houses with red windows, and in the middle the scales everyone has stood on.
static func _tithe(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var c: Vector3 = f.c; var B: Basis = f.B; var L: Callable = f.L; var y: float = f.yaw; var iron := _s("iron"); var black := Mats.stone(); var red := Color("ff4a30"); var gore := Sects.blood_water()
	b.lane(L.call(0, 23.0, 0.04), L.call(0, -23.0, 0.04), 5.0, Mats.court_floor(), black); for i in 12: var p: Vector3 = L.call(0, 22.0 - i * 4.0); World.bare.append([Vector2(p.x, p.z), 3.2])
	var wall := SiteKit.tone("white_plaster_rough_01", 2.4, Color(0.6, 0.46, 0.44), "tithewall", 0.95); var post := Homestead.timber(Color(0.3, 0.2, 0.2), "tithepost"); var cloth := Mats.cloth(Color("6a1018"), "bloodsilk")
	for q: Array in [[11.6, 14.6, -0.5, 2.7, 1, 1], [11.8, 6.4, -0.5, 2.5, 2, 2], [-11.4, 14.0, 0.5, 2.6, 2, 3], [-11.8, 5.6, 0.5, 2.8, 1, 4], [-11.4, -14.8, 0.5, 2.7, 2, 5], [11.6, -15.0, -0.5, 2.9, 1, 6]]:
		Homestead.cottage(b, d, L.call(q[0], q[1]), y + PI * q[2], {hw = q[3], hd = 2.5, h = 2.7, storeys = q[4], lift = 0.3, wall = wall, post = post, trim = post, cloth = cloth, light = Color("ff5a3a"), roof = "tile", rise = 2.6, eave = 0.7, lamp = red, seed = q[5]})
		for j in 3: d.box(Vector3(0.24, 1.0 + 0.3 * (j % 2), 0.03), L.call(q[0] - signf(q[0]) * 3.0, q[1] - 1.6 + j * 0.34, 1.9), cloth, y + PI * q[2], false)   # a strip for each who was taken
	# the tithe-house: a hall with a thorned tower at each shoulder, and the red channel that comes out from under its door
	var hp: Vector3 = L.call(12.8, -4.4); LanternTown.house(b, d, hp, y - PI * 0.5, 4.0, 3.2, 2, 77, {wall = wall, post = post, trim = iron, light = Color("ff4a30"), cloth = Color("6a1018")}); for s: float in [-1.0, 1.0]: Sects._thorn(b, d, L.call(10.4, -4.4 + s * 5.6), 8.0, 0.7, 60 + int(s))
	b.skin([PackedVector3Array([L.call(8.6, -4.0, 0.03), L.call(8.6, -4.8, 0.03)]), PackedVector3Array([L.call(3.4, -4.0, 0.03), L.call(3.4, -4.8, 0.03)])] if false else [PackedVector3Array([L.call(8.8, -4.0, 0.05), L.call(8.8, -4.8, 0.05), L.call(8.8, -4.8, -0.2), L.call(8.8, -4.0, -0.2)]), PackedVector3Array([L.call(5.6, -4.0, 0.05), L.call(5.6, -4.8, 0.05), L.call(5.6, -4.8, -0.2), L.call(5.6, -4.0, -0.2)])], gore)
	# the scales: a beam of iron on a black post. One pan holds stones, the other whoever is due
	var o: Vector3 = L.call(-8.4, -4.4); b.turn(o, [[-0.4, 3.0], [0.24, 2.9], [0.3, 2.5], [0.55, 2.4], [0.6, 0.6]], black, 8); b.turn(o, [[0.5, 0.42], [4.6, 0.26], [4.9, 0.4], [5.6, 0.04]], black, 6); Landmarks.post(b, o, 2.8, 0.45); Landmarks.post(b, o, 0.5, 5.2)
	var arm := B * Vector3(0, 0, 1.0); var hi := o + Vector3(0, 4.55, 0); b.beam(hi - arm * 2.5 + Vector3(0, 0.45, 0), hi + arm * 2.5 - Vector3(0, 0.45, 0), 0.24, iron)
	for s: float in [-1.0, 1.0]:
		var tip := hi + arm * s * 2.4 - Vector3(0, 0.43 * s, 0); var pan := Vector3(tip.x, o.y + (1.0 if s > 0.0 else 1.7), tip.z); b.turn(pan, [[-0.12, 0.3], [0.0, 0.95], [0.16, 1.1], [0.1, 0.9]], iron, 12)
		for j in 3: b.chain(tip, pan + _dir(j * TAU / 3.0) * 1.0 + Vector3(0, 0.12, 0), 0.0, iron, 0.26, 0.05)
		if s < 0.0: for j in 6: b.lump(pan + _dir(j * 1.1) * 0.42 * (j % 3) * 0.7 + Vector3(0, 0.2 + 0.1 * (j / 3), 0), Vector3(0.44, 0.36, 0.4), j, Mats.wall_stone(), null, 7)
		else: b.turn(pan, [[0.04, 0.86], [0.08, 0.84], [0.081, 0.02]], gore, 12)
	b.lights.append([o + Vector3(0, 3.0, 0), red, 1.2, 16.0])
	# cages, stakes with bowls, a well one does not drink from, the gates
	for q: Array in [[-7.6, 1.6], [6.6, 10.4], [-6.8, -19.0]]:
		var p: Vector3 = L.call(q[0], q[1]); b.turn(p, [[-0.1, 0.95], [0.16, 0.95], [0.16, 0.1]], black, 8); for j in 10: var e := _dir(j * TAU / 10.0) * 0.85; b.tube([p + e + Vector3(0, 0.1, 0), p + e * 1.06 + Vector3(0, 1.4, 0), p + e * 0.5 + Vector3(0, 2.2, 0), p + Vector3(0, 2.5, 0)], [0.05, 0.05, 0.05, 0.04], iron, 5)
		SkyIsle.hoop(b, p + Vector3(0, 1.3, 0), Basis(Vector3.RIGHT, PI * 0.5), 0.9, 0.07, iron, 16); Landmarks.post(b, p, 0.95, 2.4)
	for q: Array in [[4.0, 18.5], [-4.0, 9.4], [4.0, 1.6], [-4.0, -10.4], [4.0, -19.0], [-4.0, 19.4]]:
		var p: Vector3 = L.call(q[0], q[1]); b.turn(p, [[-0.3, 0.16], [2.7, 0.1], [3.3, 0.01]], black, 6); for j in 3: var a: float = j * TAU / 3.0 + float(q[1]); b.tube([p + Vector3(0, 1.9, 0), p + _dir(a) * 0.45 + Vector3(0, 2.2, 0), p + _dir(a) * 0.5 + Vector3(0, 2.8, 0)], [0.09, 0.06, 0.01], black, 5)
		Landmarks.post(b, p, 0.16, 2.8); d.lantern(p + _dir(q[1]) * 0.42 + Vector3(0, 2.0, 0), y, 0.8, red, 0.8)
	var wl: Vector3 = L.call(5.9, -10.2); b.turn(wl, [[-0.4, 1.3], [0.8, 1.2], [0.9, 1.0], [0.5, 0.95]], black, 9); b.turn(wl, [[0.5, 0.95], [0.62, 0.95], [0.621, 0.02]], gore, 12); Landmarks.post(b, wl, 1.2, 0.9); b.skull(wl + Vector3(0, 1.0, 0) + B * Vector3(1.0, 0, 0), 0.5, y - PI * 0.5, Sects.bone(), f.glow)
	for s: float in [1.0, -1.0]: _portal(f, s)
	Homestead.cart(b, L.call(-6.4, 18.0), y + 0.5, post, null); Homestead.crates(b, L.call(7.4, 1.6), y, 5, 3); for i in 7: Homestead.jar(b, L.call(-16.4 + 0.8 * (i % 4), -7.6 + 0.8 * (i / 4)), 0.85, Homestead.clay(Color(0.5, 0.2, 0.18), "tithejar"), true)
	_lights(f, [[0, 15.0], [-3.0, 3.0], [0, -8.0], [0, -18.0], [6.0, -4.0]], 3.6, 1.5)
	for q: Array in [[17.6, 1.2, 6.4, 5], [-17.0, -3.6, 7.2, 6], [17.8, -10.6, 6.0, 7]]: LandSites._bare_tree(b, L.call(q[0], q[1]), q[2], q[3])

# ───────────── Kennelforge ─────────────
## Where the Iron Fang shoes its beasts: a forge that never cools, kennels along the wall, more chain than anyone can count.
static func _kennels(f: Dictionary) -> void:
	var w: World = f.w; var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var L: Callable = f.L; var y: float = f.yaw; var iron := _s("iron"); var beam := Mats.dark_wood(); var plank := Mats.plaster(); var ember := Mats.glow(Color("ff6a1c"), 1.5, 1.0, false); var cinder := Mats.plain(Color("1a1614"), 1.0, 0.0, "cinder")
	for i in 12: var p: Vector3 = L.call(0, 22.0 - i * 4.0); World.bare.append([Vector2(p.x, p.z), 3.6])
	for q: Array in [[-12.4, 14.4, 0.5, 3.2, 1], [12.2, 15.0, -0.5, 3.0, 2], [-12.6, -15.4, 0.5, 3.4, 3], [12.0, -16.0, -0.5, 3.0, 4]]:
		var o := {hw = q[3], hd = 2.6, h = 2.7, wall = plank, post = beam, trim = beam, cloth = Mats.cloth(Color("8a4a1c"), "ironsilk"), light = Color("ffa050"), roof = "boards", top = Homestead.timber(Color(0.5, 0.46, 0.42), "forgeshake"), rise = 1.7, stack = true, lamp = Color("ffa050"), seed = q[4]}; Homestead.cottage(b, d, L.call(q[0], q[1]), y + PI * q[2], o); w._smoke(Homestead.stack_top(L.call(q[0], q[1]), y + PI * q[2], o), 0.5, 300.0)
	# the forge: a roof on six trunks over the hearth, two anvils, the bellows, a trough, blades in the rack
	var p0: Vector3 = L.call(-12.0, 0.0); var T := Basis(Vector3.UP, y + PI * 0.5); var F := func(x: float, up: float, z: float) -> Vector3: return p0 + T * Vector3(x, up, z)
	b.box(Vector3(12.4, 0.5, 7.4), F.call(0, -0.1, 0), Mats.wall_stone(), y + PI * 0.5)
	for x: float in [-5.8, 0.0, 5.8]: for z: float in [-3.3, 3.3]: b.turn(F.call(x, 0, z), [[-0.2, 0.26], [4.2, 0.22]], beam, 7); Landmarks.post(b, F.call(x, 0, z), 0.26, 4.2); b.turn(F.call(x, 0, z), [[0.15, 0.36], [0.6, 0.36]], iron, 7)
	for z: float in [-3.3, 3.3]: b.beam(F.call(-6.4, 4.1, z), F.call(6.4, 4.1, z), 0.3, beam)
	Homestead.boards(b, F.call(0, 4.2, 0), y + PI * 0.5, 6.9, 4.3, 2.0, Homestead.timber(Color(0.5, 0.46, 0.42), "forgeshake"), beam, 6)
	b.box(Vector3(3.6, 1.1, 2.0), F.call(0, 0.7, -2.0), Mats.wall_stone(), y + PI * 0.5); b.box(Vector3(2.6, 0.2, 1.3), F.call(0, 1.25, -1.9), ember, y + PI * 0.5, false); for i in 9: b.lump(F.call(-1.1 + 0.28 * i, 1.32, -1.9 + 0.3 * sin(i * 2.0)), Vector3(0.36, 0.24, 0.34), i, cinder if i % 2 else ember, null, 6)
	b.turn(F.call(0, 0, -2.5), [[2.3, 1.7], [3.0, 1.1], [4.4, 0.8], [8.6, 0.62], [8.7, 0.8], [9.0, 0.8], [9.0, 0.5]], Mats.wall_stone(), 4, T, 1.0, PI * 0.25); w._smoke(F.call(0, 9.4, -2.5), 1.0, 700.0); d.fire(F.call(0, 1.3, -1.9), 1.2, f.fire, 1.6); b.lights.append([F.call(0, 2.4, -0.4), Color("ff8a3a"), 1.6, 17.0])
	for x: float in [-3.4, 3.4]: var v: Vector3 = F.call(x, 0.15, 0.9); b.turn(v, [[0, 0.4], [0.62, 0.34]], beam, 9); b.box(Vector3(0.34, 0.2, 0.8), v + Vector3(0, 0.86, 0), iron, y, false); b.box(Vector3(0.22, 0.2, 0.4), v + Vector3(0, 0.68, 0), iron, y, false); b.turn(v + Vector3(0, 0.88, 0) + B * Vector3(0, 0, 0.4), [[0, 0.09], [0.4, 0.01]], iron, 6, B * Basis(Vector3.RIGHT, PI * 0.5)); Landmarks.post(b, v, 0.42, 0.9); d.box(Vector3(0.07, 0.04, 0.7), v + Vector3(0, 0.98, 0), ember, y + 0.4, false)
	Homestead.tub(b, F.call(-1.6, 0.15, 1.6), 0.6, 0.7, Mats.plain(Color("1a2628"), 0.1, 0.2, "quench"), beam); b.box(Vector3(0.9, 0.5, 1.4), F.call(2.6, 0.9, -2.0), Sects.hide(3), y + PI * 0.5, false); b.beam(F.call(3.0, 1.2, -2.0), F.call(4.2, 2.0, -2.0), 0.09, beam)
	for i in 7: d.beam(F.call(-5.4, 0.25, -2.4 + i * 0.7), F.call(-5.7, 2.2, -2.4 + i * 0.7), 0.1, iron, 0.03, 0.4)
	b.beam(F.call(-5.7, 1.5, -2.8), F.call(-5.7, 1.5, 2.2), 0.1, beam)
	# the kennels: seven cells under one lean-to
	var K := func(x: float, up: float, z: float) -> Vector3: return L.call(14.2, 0.0) + Basis(Vector3.UP, y - PI * 0.5) * Vector3(x, up, z)
	b.box(Vector3(17.2, 3.0, 0.3), K.call(0, 1.4, -1.6), plank, y - PI * 0.5); b.box(Vector3(17.6, 0.18, 4.6), K.call(0, 3.0, 0.2), Homestead.timber(Color(0.5, 0.46, 0.42), "forgeshake"), y - PI * 0.5, false, 0.13)
	for i in 8:
		var x := -8.4 + i * 2.4; b.box(Vector3(0.24, 2.8, 3.2), K.call(x, 1.3, 0), plank, y - PI * 0.5)
		if i == 7: continue
		b.beam(K.call(x, 2.5, 1.55), K.call(x + 2.4, 2.5, 1.55), 0.16, iron); b.beam(K.call(x, 0.2, 1.55), K.call(x + 2.4, 0.2, 1.55), 0.16, iron); for j in 7: if i % 3 != 1: d.beam(K.call(x + 0.3 + j * 0.3, 0.1, 1.55), K.call(x + 0.3 + j * 0.3, 2.5, 1.55), 0.07, iron)
		if i % 3 != 1: Landmarks.solid(b, Vector3(2.3, 2.4, 0.2), Transform3D(Basis(Vector3.UP, y - PI * 0.5), K.call(x + 1.2, 1.2, 1.55)))
		for j in 4: d.lump(K.call(x + 0.6 + 0.4 * j, 0.06, -0.6 + 0.3 * (j % 2)), Vector3(1.0, 0.18, 0.8), i * 5 + j, Homestead.straw(), null, 6)
		b.box(Vector3(0.7, 0.26, 0.12), K.call(x + 1.2, 2.75, 1.72), iron, y - PI * 0.5, false)
	# palisade at the back, armour on stands, chain in coils, slag, the gates
	for s: float in [-1.0, 1.0]: Sects._palisade(b, L.call(s * 19.4, 19.0), L.call(s * 19.4, -19.0), 3.4, 40 + int(s))
	for i in 4:
		var p: Vector3 = L.call(6.0, 11.0 - i * 1.9 if i < 2 else -11.6 - (i - 2) * 1.9); b.turn(p, [[-0.1, 0.4], [0.1, 0.36], [0.16, 0.07], [0.9, 0.07]], beam, 7); b.turn(p, [[0.85, 0.24], [1.15, 0.3], [1.5, 0.36], [1.6, 0.16]], iron, 9, B, 0.7); b.turn(p, [[1.68, 0.17], [1.86, 0.16], [2.0, 0.03]], iron, 8); for s: float in [-1.0, 1.0]: b.lump(p + B * Vector3(0, 1.5, s * 0.42), Vector3(0.3, 0.24, 0.3), i, iron, null, 7); Landmarks.post(b, p, 0.4, 1.8)
	for q: Array in [[-6.0, 9.4, 0.7], [6.2, -7.6, 0.55]]: var p: Vector3 = L.call(q[0], q[1]); for j in 4: SkyIsle.hoop(b, p + Vector3(0, 0.12 + j * 0.16, 0), Basis(Vector3.RIGHT, PI * 0.5), q[2] - 0.05 * j, 0.15, iron, 14)
	for q: Array in [[-6.8, -9.6, 1.3], [-17.0, 8.6, 1.7]]: for j in 8: b.lump(L.call(q[0], q[1], 0.12) + _dir(j * 2.4) * 0.42 * sqrt(j) * q[2] + Vector3(0, 0.3 * maxf(0.0, 1.3 - 0.22 * j), 0), Vector3(1.0, 0.6, 0.9) * q[2] * 0.7, 80 + j, ember if j == 2 else cinder, null, 7)
	Homestead.cart(b, L.call(-6.6, 18.4), y + 0.3, beam, null); Homestead.crates(b, L.call(6.4, 18.6), y, 5, 5); Homestead.woodpile(b, L.call(-16.6, -8.6), y + PI * 0.5, 4.0, 5, beam, Homestead.timber(Color(1.4, 1.1, 0.8), "logcut"))
	for s: float in [1.0, -1.0]: _portal(f, s)
	_lights(f, [[0, 15.0], [0, 5.0], [0, -6.0], [0, -17.0], [9.0, 0.0]])
	for q: Array in [[4.6, 19.4], [-4.6, 5.6], [4.6, -3.0], [-4.6, -18.6]]: d.fire_bowl(L.call(q[0], q[1]), f.fire, 1.0, q[1] > 0.0)

# ───────────── gates ─────────────
## The gate of a sect's town, `s` 1 for the front and -1 for the back; f.sign is what its board says.
static func _portal(f: Dictionary, s: float) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var L: Callable = f.L; var B: Basis = f.B; var y: float = f.yaw; var wood := Mats.dark_wood(); var iron := _s("iron"); var beam := wood; var black: Material = SiteKit.tone("monastery_stone_floor", 2.6, Color(0.62, 0.5, 0.72), "merepost", 0.7) if f.k == "demonic" else Mats.stone()
	match f.k:
		"righteous":
			var g: Vector3 = L.call(0, s * 24.0); b.gate(g, y if s > 0.0 else y + PI, 1.75); Grounds._text(d, Vector3(g.x, g.y + 6.42, g.z) + B * Vector3(0, 0, s * 0.87), Basis(Vector3.UP, y + (0.0 if s > 0.0 else PI)), f.sign, Color("f0d890"), 0.82)   # on its board
		"demonic":
			for x: float in [-1.0, 1.0]: Sects.petal(b, L.call(x * 4.9, s * 24.2, -0.4), B * Vector3(-x, 0, 0), 3.4, 6.6, 2.6, 1.1, black, f.glow, 0.7); d.fire_bowl(L.call(x * 5.4, s * 26.6), f.fire, 0.9, s > 0.0)
			b.beam(L.call(-3.75, s * 24.2, 5.2), L.call(3.75, s * 24.2, 5.2), 0.2, _s("iron")); b.box(Vector3(2.6, 0.95, 0.14), L.call(0, s * 24.2, 4.6), black, y, false); Grounds._text(d, L.call(0, s * 24.3, 4.55), Basis(Vector3.UP, y + (0.0 if s > 0.0 else PI)), f.sign, Color("c890ff"), 0.8)
		"beast":
			for x: float in [-1.0, 1.0]: Sects._totem(b, L.call(x * 5.2, s * 23.4), y + (0.0 if s > 0.0 else PI), 5.2, int(x + s * 2.0) + 3); LandSites._tusk(b, L.call(x * 4.4, s * 25.4), atan2((B * Vector3(-x, 0, 0)).z, (B * Vector3(-x, 0, 0)).x), 6.4, 0.5, 0.55)
			b.beam(L.call(-5.0, s * 23.4, 5.6), L.call(5.0, s * 23.4, 5.6), 0.3, wood); for i in 5: d.box(Vector3(0.7, 1.1 + 0.3 * (i % 2), 0.05), L.call(-2.8 + i * 1.4, s * 23.4, 4.9), Sects.hide(i), y, false)
			b.box(Vector3(2.6, 1.0, 0.14), L.call(0, s * 23.6, 5.8), wood, y, false); Grounds._text(d, L.call(0, s * (23.6 + 0.1), 5.75), Basis(Vector3.UP, y + (0.0 if s > 0.0 else PI)), f.sign, Color("f0d8a0"), 0.8)
		"blood":
			for x: float in [-1.0, 1.0]: Sects._thorn(b, d, L.call(x * 4.7, s * 24.0), 7.4, 0.62, int(s * 5.0 + x) + 9)
			b.beam(L.call(-4.4, s * 24.0, 5.2), L.call(4.4, s * 24.0, 5.2), 0.3, iron); b.chain(L.call(-4.2, s * 24.0, 5.1), L.call(4.2, s * 24.0, 5.1), 0.9, iron, 0.4, 0.09); b.box(Vector3(2.7, 1.0, 0.16), L.call(0, s * 24.0, 5.7), black, y, false); Grounds._text(d, L.call(0, s * 24.12, 5.65), Basis(Vector3.UP, y + (0.0 if s > 0.0 else PI)), f.sign, Color("e83c34"), 0.85)
		"fang":
			for x: float in [-1.0, 1.0]: var p: Vector3 = L.call(x * 4.8, s * 23.6); b.turn(p, [[-0.6, 0.62], [6.0, 0.52], [7.0, 0.03]], beam, 8); for up: float in [1.0, 3.2, 5.2]: b.turn(p, [[up, 0.66], [up + 0.34, 0.64]], iron, 8); Landmarks.post(b, p, 0.62, 6.4); Sects._palisade(b, L.call(x * 5.8, s * 23.6), L.call(x * 12.0, s * 22.4), 3.4, int(x * 3.0 + s) + 60); b.standard(L.call(x * 6.6, s * 25.6), y + (0.0 if s > 0.0 else PI), 1.2)
			b.beam(L.call(-5.2, s * 23.6, 5.7), L.call(5.2, s * 23.6, 5.7), 0.44, beam); b.box(Vector3(2.8, 1.1, 0.18), L.call(0, s * 23.6, 5.0), iron, y, false); Grounds._text(d, L.call(0, s * 23.74, 4.95), Basis(Vector3.UP, y + (0.0 if s > 0.0 else PI)), f.sign, Color("ffc070"), 0.9)
			for i in 5: b.tube([L.call(-3.6 + i * 1.8, s * 23.6, 5.6), L.call(-3.6 + i * 1.8, s * 23.9, 5.0), L.call(-3.6 + i * 1.8, s * 24.1, 4.3)] if absf(-3.6 + i * 1.8) > 1.5 else [L.call(-3.6 + i * 1.8, s * 23.6, 5.9), L.call(-3.6 + i * 1.8, s * 23.6, 6.6)], [0.15, 0.1, 0.01] if absf(-3.6 + i * 1.8) > 1.5 else [0.14, 0.01], Sects.bone(), 6)

## Where each land begins, a gate of its sect stands across the road: [x, z, the name on it].
const DOOR := {righteous = [63.4, 821.9, "清光谷"], demonic = [-144.4, -754.0, "沉园"], beast = [803.5, 221.8, "啸荒"], blood = [-823.1, 115.9, "血源"], fang = [796.8, -151.4, "铁疆"]}
## The nearest point of the road to it, and which way it faces: down the road, towards the sect.
static func door(k: String) -> Transform3D:
	var q := Vector2(DOOR[k][0], DOOR[k][1]); var at := q; var e := Vector2.DOWN; var best := 8.0; var home: Vector2 = Terrain.SECT_HOMES[k].pos if Terrain.SECT_HOMES.has(k) else Terrain.PATH_HALLS[k].pos
	for l: PackedVector2Array in Terrain.paths:
		for i in range(1, l.size()):
			var c := Geometry2D.get_closest_point_to_segment(q, l[i - 1], l[i]); if c.distance_to(q) < best: best = c.distance_to(q); at = c; e = (l[i] - l[i - 1]).normalized()
	if e.dot(home - at) < 0.0: e = -e
	return Transform3D(Basis(Vector3.UP, atan2(e.x, e.y)), Vector3(at.x, Terrain.h(at.x, at.y), at.y))
static func _entrance(w: World, k: String) -> void:
	var t := door(k); var b := SiteKit.new(w, "Door_" + k); var d := SiteKit.new(w, "Door_%s_detail" % k); b.far = 420.0; d.far = 160.0; b.recolor = dress(k); d.recolor = b.recolor
	var f := {w = w, b = b, d = d, c = t.origin, B = t.basis, yaw = t.basis.get_euler().y, fire = FIRE[k], glow = Mats.glow(FIRE[k], 1.0, 1.0, false), k = k, sign = DOOR[k][2],
		L = func(x: float, z: float, y := 0.0) -> Vector3: var v: Vector3 = t * Vector3(x, 0, z - 24.0); return Vector3(v.x, (Terrain.h(v.x, v.z) if absf(x) > 5.5 else lerpf(t.origin.y, Terrain.h(v.x, v.z), 0.5)) + y, v.z)}
	_portal(f, 1.0); World.mown.append([Vector2(t.origin.x, t.origin.z), 9.0]); _lights(f, [[0.0, 20.0], [0.0, 28.0]], 3.8, 1.5); b.commit(); d.commit()

# ───────────── beside the roads ─────────────
## The part of a road from near `a` to near `z`: [] when no single road joins them.
static func road_between(a: Vector2, z: Vector2, slack := 14.0) -> PackedVector2Array:
	var best := PackedVector2Array(); var len := INF
	for l: PackedVector2Array in Terrain.paths:
		var ia := -1; var iz := -1; var da := slack; var dz := slack
		for i in l.size(): var u := l[i].distance_to(a); var v := l[i].distance_to(z); if u < da: da = u; ia = i
		for i in l.size(): var v := l[i].distance_to(z); if v < dz: dz = v; iz = i
		if ia < 0 or iz < 0 or ia == iz: continue
		var cut := l.slice(mini(ia, iz), maxi(ia, iz) + 1); if ia > iz: cut.reverse()
		var n := 0.0; for i in range(1, cut.size()): n += cut[i].distance_to(cut[i - 1])
		if n < len: len = n; best = cut
	return best

## Every road of a land, a shrine, a lamp or a banner each two dozen paces, on this side and on that.
static func _wayside(w: World, k: String) -> void:
	var b := SiteKit.new(w, "Wayside_" + k); var d := SiteKit.new(w, "Wayside_%s_detail" % k); b.far = 300.0; d.far = 150.0; b.recolor = dress(k); d.recolor = b.recolor; var f := {w = w, b = b, d = d, fire = FIRE[k], glow = Mats.glow(FIRE[k], 1.0, 1.0, false), k = k}
	var keep := []; for q: Array in Domains.LANDS[k].stops: keep.append([Vector2(q[0], q[1]), 29.0])
	for q: Array in Domains.LANDS[k].hunts: keep.append([Vector2(q[0], q[1]), 22.0])
	var t := Domains.town(k); keep.append([Vector2(t.x, t.z), 31.0]); keep.append([Vector2(DOOR[k][0], DOOR[k][1]), 13.0]); for id: String in Terrain.PATH_HALLS: keep.append([Terrain.PATH_HALLS[id].pos, 60.0])
	for id: String in ["blood", "fang"]: keep.append([Terrain.SECT_HOMES[id].pos, 60.0])
	for l: Array in Domains.WATERS.values(): keep.append([l[0], l[2] * 0.4])
	var put := []; var n := 0
	for l: PackedVector2Array in Terrain.paths:
		var run := 16.0
		for i in range(1, l.size()):
			run += l[i].distance_to(l[i - 1])
			if run < 25.0 or Domains.land_at(l[i].x, l[i].y, 0.1) != k: continue
			var e := (l[i] - l[i - 1]).normalized(); var side := e.orthogonal() * (1.0 if n % 2 else -1.0); var q := l[i] + side * 6.2
			if keep.any(func(v: Array) -> bool: return v[0].distance_to(q) < v[1]) or put.any(func(v: Vector2) -> bool: return v.distance_to(q) < 15.0): continue
			if Terrain.road(q.x, q.y) > 0.3 or Terrain.water(q.x, q.y) > Terrain.h(q.x, q.y) - 0.3 or absf(Terrain.h(q.x + side.x, q.y + side.y) - Terrain.h(q.x - side.x, q.y - side.y)) > 1.1: continue
			run = 0.0; put.append(q); World.bare.append([q, 1.3]); _mark(f, Vector3(q.x, Terrain.h(q.x, q.y), q.y), atan2(-side.x, -side.y), n); n += 1
	b.commit(); d.commit(); marks[k] = put
static var marks := {}   # where they stand, for tools/lands_test

## One of them, looking at the road.
static func _mark(f: Dictionary, p: Vector3, yaw: float, n: int) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B := Basis(Vector3.UP, yaw); var i := n % 3; var fire: Color = f.fire; var wood := Mats.dark_wood(); var stone := Mats.wall_stone()
	match f.k:
		"righteous":
			if i == 0: b.turn(p, [[-0.3, 0.7], [0.2, 0.64], [0.3, 0.3], [1.5, 0.24], [1.6, 0.44], [1.75, 0.44]], stone, 8); LandSites._lotus_lamp(b, p + Vector3(0, 1.7, 0), fire, 0.8); Landmarks.post(b, p, 0.6, 1.8)
			elif i == 1: b.standard(p, yaw, 1.15)
			else:   # a roofed niche with the five virtues' lamp in it
				b.box(Vector3(1.5, 0.9, 1.1), p + Vector3(0, 0.25, 0), stone, yaw); b.box(Vector3(1.0, 1.0, 0.7), p + Vector3(0, 1.2, 0), Mats.plaster(), yaw, false); b.box(Vector3(0.6, 0.66, 0.1), p + B * Vector3(0, 1.2, 0.34), Landmarks.lit(Color("ffe2a0"), 1.0), yaw, false); b.roof(p + Vector3(0, 1.7, 0), yaw, 1.0, 0.85, 0.5, 0.3, false); d.glow_at(p + B * Vector3(0, 1.2, 0.5), fire, 0.8)
		"demonic":
			if i == 0: LandSites._thorn({b = b, d = d, fire = fire}, p, yaw, 2.2)
			elif i == 1: for s: float in [-1.0, 1.0]: Sects.petal(b, p + B * Vector3(s * 0.7, -0.3, 0), B * Vector3(-s, 0, 0), 1.2, 2.8, 0.75, 0.2, LandSites._black(), f.glow, 0.25); if s > 0.0: d.lantern(p + Vector3(0, 2.2, 0), yaw, 0.9, fire, 1.0)
			else: LandSites._guard({b = b, d = d, glow = f.glow}, p, yaw, 1.1)
		"beast":
			if i == 0: Sects._totem(b, p, yaw, 4.0, n)
			elif i == 1: b.beam(p - Vector3(0, 0.3, 0), p + Vector3(0, 3.0, 0), 0.16, wood); b.skull(p + Vector3(0, 3.0, 0), 0.9, yaw, Sects.bone(), f.glow); d.box(Vector3(0.7, 1.5, 0.05), p + B * Vector3(0, 1.9, 0.12), Sects.hide(n), yaw, false); Landmarks.post(b, p, 0.16, 3.0)
			else: b.crag(p - Vector3(0, 0.3, 0), 0.9, 1.4, n, stone); d.fire_bowl(p + B * Vector3(1.6, 0, 0.2), fire, 0.8, false)
		"blood":
			if i == 0: Sects._thorn(b, d, p, 4.6, 0.36, n)
			elif i == 1: b.standard(p, yaw, 1.15)
			else: b.turn(p, [[-0.3, 0.6], [0.7, 0.4], [0.95, 0.72], [1.05, 0.7], [0.95, 0.6]], Mats.stone(), 8); b.turn(p, [[0.96, 0.6], [0.97, 0.02]], Sects.blood_water(), 10); Landmarks.post(b, p, 0.6, 1.0); d.lantern(p + B * Vector3(1.1, 1.8, 0), yaw, 0.7, fire, 0.8); b.beam(p + B * Vector3(1.1, -0.2, -0.25), p + B * Vector3(1.1, 2.2, -0.1), 0.1, Mats.stone())
		"fang":
			if i == 0: b.turn(p, [[-0.4, 0.3], [2.6, 0.26], [3.2, 0.02]], wood, 7); b.turn(p, [[1.9, 0.33], [2.2, 0.32]], _s("iron"), 7); Landmarks.post(b, p, 0.3, 2.8); d.chain(p + Vector3(0, 2.0, 0) + B * Vector3(0.3, 0, 0), p + B * Vector3(1.6, 0.1, 0.2), 0.3, _s("iron"), 0.34, 0.08); d.fire_bowl(p + B * Vector3(-1.4, 0, 0), fire, 0.9, false)
			elif i == 1: b.standard(p, yaw, 1.2)
			else:   # a rack of shields
				b.beam(p + B * Vector3(-1.4, 1.0, 0), p + B * Vector3(1.4, 1.0, 0), 0.12, wood); for s: float in [-1.3, 1.3]: b.beam(p + B * Vector3(s, -0.2, 0), p + B * Vector3(s, 1.3, 0), 0.14, wood)
				for j in 3: b.turn(p + B * Vector3(-0.9 + j * 0.9, 0.75, 0.16), [[0, 0.46], [0.05, 0.42], [0.12, 0.12], [0.2, 0.03]], _s("iron"), 11, B * Basis(Vector3.RIGHT, PI * 0.5 - 0.2))
				Landmarks.solid(b, Vector3(2.8, 1.3, 0.4), Transform3D(B, p + Vector3(0, 0.6, 0)))

# ───────────── the people ─────────────
## Who lives in each town: [name of the trade, looks, x, z, x and z they look towards, what they do, lines of their own].
const FOLK := {
	righteous = [
		["Lamp-warden", "righteous_f", -5.0, 2.4, -9.4, 0.4, "Farm_PlantSeed", ["A hundred lamps, a hundred wicks a night. In all these years not one has gone out. Two came close. I do not talk about those two.", "Take a light with you if the road is dark. We never count what leaves. Only what burns."]],
		["Guest-brother", "righteous_m", 7.6, 13.6, 0, 13.6, "Idle", ["Bed, broth, and nobody asks your sect. We ask that you wipe your feet.", "The pilgrims' house is full in spring. In winter it is me, and a cat."]],
		["Bell-ringer", "old_m", -7.4, -6.0, -10.5, -6.4, "Idle_FoldArms", ["Once at dawn, once at dusk, once for the dead. You learn to dislike the third.", "On a still day they hear it at the Mirror Pond. The water shakes."]],
		["Pilgrim", "farmer_f", 5.2, 3.2, 6.6, 3.2, "Idle_Talking", ["Forty days on foot from the southern coast. My feet have attained enlightenment. The rest of me is on its way.", "I came to light a lamp for my son. They let me light it myself. It is the fourth from the left."]],
		["Gardener", "worker_m", -5.0, 16.4, -7.4, 16.9, "Farm_Harvest", ["Lavender for sleep, sage for fever, and that one for elders who talk too long.", "Orchard keepers up the road send us bruised peaches. Bruised is only another word for ripe."]],
		["Novice", "righteous_f", 5.6, -9.0, 8.8, -9.6, "Idle", ["I wash the robes. White robes. On a dirt road. It is a vow of humility, they say. It is somebody's, anyway.", "Next year I may go on to the Mirror Pond. If I stop counting the days, that is. They can tell when you count."]],
	],
	demonic = [
		["Lotus-cutter", "demonic_f", 1.4, 6.4, 6.6, 5.6, "Farm_Harvest", ["Cut above the third ring and it grows back. Cut below, and something else does.", "They open at night. If one turns to follow you, bow and walk on."]],
		["Boatman", "worker_m", 1.4, 17.0, 8.6, 16.4, "Idle_FoldArms", ["Fifty paces across and I have never touched bottom with the pole. Nor has the pole come back quite the same length.", "You can wade in it. People do. It is only black. Mostly."]],
		["Mask-carver", "old_m", -1.5, -1.0, -4.6, -1.0, "Fixing_Kneeling", ["One for each who drowned. The faces come by themselves. I just stop when they start to look back.", "The sect calls us its roots. A root sits in the dark and holds everything up. I do not mind the word."]],
		["Dyer", "demonic_f", -1.4, -10.4, -4.4, -10.4, "Idle_Talking", ["Black that never fades. You will be buried in it, and it will outlast you.", "Outsiders think we wear it to frighten them. We wear it because it does not show the mud."]],
		["Granny", "old_f", 1.5, -16.0, 0, -23.0, "Idle", ["Every house here has one bed too many. That is the custom. You leave it made.", "The masters go down to the Heart to grow strong. We go down to the water to do the washing. Same water."]],
		["Reed-weaver", "town_f", 1.5, 11.8, 4.6, 11.6, "Fixing_Kneeling", ["Listen to the reeds before you cut them. If they stop, so do you.", "Your name goes in the mat if you sleep here. Do not look so worried. It is only so we can give it back."]],
	],
	beast = [
		["Den-mother", "beast_f", -6.0, -9.6, 0, -11.0, "Idle_FoldArms", ["Every one here was raised by something with claws. Most of us by me.", "You do not tame them. You sit very still for a year, and then they have tamed you."]],
		["Tamer", "beast_m", 6.6, -5.4, 11.8, -6.4, "Farm_PlantSeed", ["The red one bites. The other red one bites too. That is how you know they like you.", "Fox spirits go mad when they are alone. These have each other. See? It is not so hard."]],
		["Hide-scraper", "worker_m", 5.0, 8.4, 6.4, 9.0, "Farm_Harvest", ["We take nothing from a beast that did not die of its own years. This one was a hundred and four.", "Smell? What smell?"]],
		["Roaster", "beast_m", -4.4, 7.4, -6.2, 6.0, "Farm_PlantSeed", ["Boar. Fell off the Old Claw Rock. We thanked it. Sit, there is plenty.", "Eat with the pack and the pack knows your scent. Useful, up the road at the Howling Hollow."]],
		["Drummer", "farmer_m", -2.7, -13.4, -3.9, -11.0, "Idle", ["Slow beat, the herd grazes. Fast beat, the herd runs. There is a third one. We do not practise it.", "At the Trampled Ring they dance until the ground gives in. It is the only argument I ever saw the ground lose."]],
		["Cub-minder", "farmer_f", -4.6, 17.4, -7.6, 19.6, "Idle_Talking", ["That one is called Thunder. He is afraid of thunder.", "Count your fingers when you leave the pen. Not because of the cubs. It is just a good habit."]],
	],
	blood = [
		["Tithe-clerk", "town_m", 7.0, -2.4, 0, -2.4, "Idle_FoldArms", ["A cup at the new moon from each door. Two, if the door has been late. I only write it down.", "You came in past the guards? Then you were never here. Look, I have already not written it."]],
		["Widow", "old_f", -5.6, 10.6, -11.4, 14.0, "Idle", ["The red strips? One for each who went up to the hall. That door there has five. Nobody lives behind it.", "They say the river gives back what it takes. I have been watching it for eleven years."]],
		["Dyer", "worker_m", 4.9, -8.4, 5.9, -10.2, "Farm_Harvest", ["Do not ask what the red is. The cloth sells in three provinces and nobody there asks.", "It never dries on your hands. You stop seeing it. That is the bad part."]],
		["Bone-carter", "farmer_m", -5.0, 16.6, -6.4, 18.0, "Idle", ["Up to the Bone Kiln full, back down empty. The mule will not go any more, so I pull.", "If you mean to fight them, do it higher up, away from the doors. They count the doors afterwards."]],
		["Child's nurse", "farmer_f", 4.8, 7.4, 11.8, 6.4, "Idle_Talking", ["We tell them the river sect picks the best. It is even true. It is the kindest true thing we have.", "There was a song here once. I am the only one left who knows the tune, and I have forgotten the words."]],
	],
	fang = [
		["Forge-master", "worker_m", -9.6, 3.4, -11.1, 3.4, "Farm_PlantSeed", ["Tusk plate, claw sheaths, jaw guards. A boar in my iron is worth forty men in anyone's.", "I shoe beasts and I ask no questions. You look like a question. Move along."]],
		["Smith's hand", "farmer_m", -9.6, -3.4, -11.1, -3.4, "Farm_PlantSeed", ["Hit it while it is red. Everything in the Marches works that way.", "The hall takes nine blades in ten. The tenth is mine. It is never the good one."]],
		["Kennel-keeper", "worker_m", 9.8, 4.4, 14.2, 4.4, "Farm_Watering", ["Muzzled for the road, not for the kennel. In here they are lambs. Lambs that eat lambs.", "One of them opened its own lock last week. I have told nobody. I am rather proud."]],
		["Chain-linker", "town_m", 4.6, -6.8, 6.2, -7.6, "Fixing_Kneeling", ["Nine thousand links to the shift. I dream in links.", "Every chain has one soft one. I know which. It is good to know something."]],
		["Slag-picker", "old_f", -4.9, -8.6, -6.8, -9.6, "Farm_Harvest", ["There is iron in what they throw away. There is iron in everything they throw away. That includes people.", "Careful, the grey ones are still hot. So are the guards."]],
	],
}
const GUARDS := {blood = ["riverblade", "Tithe Guard"], fang = ["fang", "Iron Fang Warden"]}
## Those who walk the roads: their looks and names; two of them to each stretch.
const WALKERS := {righteous = [["righteous_m", "Lamp-bearer"], ["farmer_f", "Pilgrim"], ["righteous_f", "Road Sister"], ["old_m", "Pilgrim"]], demonic = [["demonic_m", "Garden Watch"], ["demonic_f", "Garden Watch"]], beast = [["beast_m", "Herd-walker"], ["beast_f", "Herd-walker"]]}
const ROAD_TALK := {
	righteous = ["We walk from stop to stop with oil and wicks. It is slow. That is rather the point.", "The Vale is safe by day. By night it is only safe where there is light, so we see to the light.", "Peace on your road. The cloister has soup, if you hurry."],
	demonic = ["We walk the edge so the water stays where it is.", "Keep to the lamps. Those that are lit, I mean. The others were lit by something else.", "You are expected. Everybody is, sooner or later."],
	beast = ["The herd moved up to the Ribs last night. We are only following.", "Walk loudly here. A surprised beast is an honest one, and you do not want that.", "Good wind today. It says you had fish."],
}

static func _surname(i: int) -> String: return Outlands.SURNAMES[posmod(i, Outlands.SURNAMES.size())]
static func folk(w: World) -> Array:
	var out := []
	if not Domains.on(): return out
	for k: String in Domains.TOWNS:
		var c := Domains.town(k); var men: Array = FOLK[k]; var kn := Domains.TOWNS.keys().find(k)
		for j in men.size():
			var q: Array = men[j]; var p := Domains.town_at(k, q[2], q[3]); var v := Domains.town_at(k, q[4], q[5]) - p; var look := Cast.look(q[1], j, {sheathed = true, back_weapon = false}); if q[6] == "Farm_PlantSeed" and k == "fang": look.tool = "hammer"
			for s in ["sword", "saber"]: look.erase(s)   # these work for a living
			out.append({id = "townfolk_%s_%d" % [k, j], xf = Transform3D(Basis(Vector3.UP, atan2(v.x, v.y)), _stand(k, p)), look = look, name = "%s %s" % [q[0], _surname(j * 5 + kn * 3)], anim = q[6]})
		var legs := _legs(k); var n := 0
		if GUARDS.has(k):   # at the gates, and on the road before and behind
			var lv := (int(Domains.LANDS[k].hunts[0][3]) - 1) * G.MINORS + 4; var gd: Array = GUARDS[k]
			for q: Array in [[-3.6, 27.0, 0.0], [3.6, 27.0, 0.0], [-3.6, -27.0, PI], [3.6, -27.0, PI]]:
				out.append({id = "townguard_%s_%d" % [k, n], xf = Transform3D(Basis(Vector3.UP, Domains.town_frame(k).get_euler().y + q[2]), _stand(k, Domains.town_at(k, q[0], q[1]))), look = Cast.look(gd[0], n), name = "%s %s" % [gd[1], _surname(n * 3 + kn)], anim = "Idle_FoldArms" if n % 2 else "Idle", duty = {kind = gd[0], lv = lv + n % 3, all = true}}); n += 1
			for l: PackedVector2Array in legs: for s: float in [-0.9, 0.9]:
				out.append({id = "townguard_%s_%d" % [k, n], xf = _start(l), look = Cast.look(gd[0], n), name = "%s %s" % [gd[1], _surname(n * 3 + kn)], anim = "Idle", beat = l, side = s, duty = {kind = gd[0], lv = lv + n % 3, all = true}}); n += 1
		else:
			var who: Array = WALKERS[k]
			for l: PackedVector2Array in legs: for s: float in [-0.9, 0.9]:
				var q: Array = who[n % who.size()]; out.append({id = "walker_%s_%d" % [k, n], xf = _start(l), look = Cast.look(q[0], n), name = "%s %s" % [q[1], _surname(n * 3 + kn)], anim = "Idle", beat = l, side = s}); n += 1
	for k: String in DOOR:   # two at the gate each land begins with
		var t := door(k); for i in 2:
			var p: Vector3 = t * Vector3(-3.4 if i else 3.4, 0, 3.2); var xf := Transform3D(t.basis, Vector3(p.x, Terrain.h(p.x, p.z) + 0.05, p.z)); var n := 20 + i; var post := "Idle_FoldArms" if i else "Idle"
			if GUARDS.has(k): out.append({id = "townguard_%s_%d" % [k, n], xf = xf, look = Cast.look(GUARDS[k][0], n), name = "%s %s" % [GUARDS[k][1], _surname(n * 3)], anim = post, duty = {kind = GUARDS[k][0], lv = (int(Domains.LANDS[k].hunts[0][3]) - 1) * G.MINORS + 4 + i, all = true}})
			else: out.append({id = "walker_%s_%d" % [k, n], xf = xf, look = Cast.look(k + ("_f" if i else "_m"), n, {sheathed = true}), name = "%s %s" % [{righteous = "Gate Warden", demonic = "Garden Watch", beast = "Horn-blower"}[k], _surname(n * 3 + k.length())], anim = post})
	for k: String in Domains.AT:   # and at every stop someone sits, and someone trains
		for i in range(2, 8):
			var a := Domains.qi_at(k, i); var r := Domains.ring_at(k, i); var m := Domains.stop(k, i); var mid := Vector2(m.x, m.z); var qa := a + (a - mid).normalized().rotated(0.5) * 3.1 if a.distance_to(mid) > 1.0 else a + Vector2(3.1, 0.0); var qr := r + (r - mid).normalized().rotated(-0.7) * 4.4 if r.distance_to(mid) > 1.0 else r + Vector2(4.4, 0.0); var va := a - qa; var vr := r - qr
			out.append({id = "pathdisc_%s_s%d_sits" % [k, i], xf = Transform3D(Basis(Vector3.UP, atan2(va.x, va.y)), w.at(qa.x, qa.y, 0.1)), look = Cast.look(k + ("_f" if i % 2 else "_m"), i, {sheathed = true}), name = "%s Disciple %s" % [(G.PATHS[k].n as String).replace(" Path", ""), _surname(i * 7 + 2)], anim = "Meditate"})
			out.append({id = "trains_%s_%d" % [k, i], xf = Transform3D(Basis(Vector3.UP, atan2(vr.x, vr.y)), w.at(qr.x, qr.y, 0.1)), look = Cast.look(k + ("_m" if i % 2 else "_f"), i + 1), name = "", anim = "Sword_Idle" if k != "beast" else "Idle", talk = false})
	return out
## The floor somebody stands on in a town: planks over the mere, the ground everywhere else.
static func _stand(k: String, p: Vector2) -> Vector3: var y := Terrain.h(p.x, p.y) + 0.05; return Vector3(p.x, maxf(y, Domains.town(k).y + 0.1) if k == "demonic" and p.distance_to(Vector2(Domains.town(k).x, Domains.town(k).z)) < 23.4 else y, p.y)
## The stretches of road that are walked: from the town's gates to the next stop, or hunting ground, on either side.
static func _legs(k: String) -> Array:
	var out := []; var t: Array = Domains.TOWNS[k]; var ends: Array = Domains.LANDS[k].stops if Domains.LANDS[k].stops.size() else Domains.LANDS[k].hunts; var c := Vector2(t[1], t[2]); var near := ends.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])); near.sort_custom(func(a: Vector2, z: Vector2) -> bool: return a.distance_to(c) < z.distance_to(c))
	for i in 2:
		var e: Vector2 = near[i]; var gate := Domains.town_at(k, 0.0, 29.0 if (Domains.town_frame(k).inverse() * Vector3(e.x - c.x, 0, e.y - c.y)).z > 0.0 else -29.0); var l := road_between(gate, e.move_toward(c, 27.0)); if l.size() > 2: out.append(l)
	if Domains.LANDS[k].stops.size(): var s: Array = Domains.LANDS[k].stops; var l := road_between(Vector2(s[3][0], s[3][1]).move_toward(Vector2(s[2][0], s[2][1]), 28.0), Vector2(s[2][0], s[2][1]).move_toward(Vector2(s[3][0], s[3][1]), 28.0), 26.0); if l.size() > 2: out.append(l)
	return out
static func _start(l: PackedVector2Array) -> Transform3D: var v := l[1] - l[0]; return Transform3D(Basis(Vector3.UP, atan2(v.x, v.y)), Vector3(l[0].x, Terrain.h(l[0].x, l[0].y) + 0.05, l[0].y))

static func talk(id: String) -> String:
	var k := id.get_slice("_", 1); var n := int(id.get_slice("_", 2)); var pick := int(G.time / 30.0) + n
	if id.begins_with("walker_"): return ROAD_TALK[k][pick % ROAD_TALK[k].size()]
	if id.begins_with("townguard_"): return "Turn round. This road belongs to the %s." % Terrain.SECT_HOMES[k].n
	var lines: Array = FOLK[k][n][7]; return "This is %s.\n\n%s" % [Domains.TOWNS[k][0], lines[pick % lines.size()]]

## Beasts that live among people: [kind, x, z, how far they roam, size], by land.
const PETS := {beast = [["fox", 11.0, -7.4, 2.4, 1.0], ["fox", 12.8, -5.4, 2.2, 1.15], ["fox", 10.8, -5.0, 2.2, 0.85], ["fox", -7.2, 19.0, 1.4, 0.5], ["fox", -8.2, 20.2, 1.3, 0.45], ["fox", -3.6, 4.6, 0.0, 1.05]],
	fang = [["fox", 14.0, 6.0, 0.5, 1.25], ["fox", 14.0, -1.2, 0.5, 1.3], ["fox", 14.0, -6.0, 0.5, 1.2], ["fox", 14.0, 1.2, 0.5, 1.25]]}
static func pets(w: World) -> void:
	if not Domains.on(): return
	for k: String in PETS: for q: Array in PETS[k]: var at := Domains.town_at(k, q[1], q[2]); var pet := Pet.new(); w.add_child(pet); pet.setup(w.at(at.x, at.y, 0.02), q[3], q[4], Color(0.8, 0.66, 0.56) if k == "fang" else Color(1.7, 0.86, 0.5))
