class_name LanternTown
extends RefCounted
## Red Lantern Market, grown into a town: two streets crossing on the market square, shops and wine houses in red lacquer with
## lanterns under every eave and on ropes across the way, an inn of three storeys, gates at the ends. In the town's own frame:
## x to the right, +z towards the valley; the stage (Grounds._stage) stands at -34, 24, the roads come in from the west and south.

const R := 66.0      # its level ground
const RED := Color("ff6a40")
## Houses: x, z, the way the front looks (quarter turns from +z), half width, half depth, storeys, the sign.
const PLOTS := [
	[21.0, -9.6, 0, 4.2, 3.2, 2, "茶"], [31.2, -9.6, 0, 4.4, 3.4, 2, "布"], [41.6, -9.6, 0, 4.2, 3.2, 1, "米"], [51.4, -9.6, 0, 4.2, 3.2, 2, "药"],
	[21.0, 9.6, 2, 4.2, 3.2, 1, "面"], [31.2, 9.6, 2, 4.4, 3.4, 2, "酒"], [41.6, 9.6, 2, 4.2, 3.2, 2, "金"], [51.4, 9.6, 2, 4.2, 3.2, 1, "铁"],
	[-9.6, -23.0, 1, 4.4, 3.4, 2, "书"], [-9.6, -33.6, 1, 4.2, 3.2, 1, "香"], [-9.6, -44.0, 1, 4.2, 3.2, 2, "玉"], [9.6, -23.0, 3, 4.4, 3.4, 1, "伞"], [9.6, -33.6, 3, 4.2, 3.2, 2, "琴"], [9.6, -44.0, 3, 4.2, 3.2, 1, "纸"],
	[-9.6, 23.0, 1, 4.2, 3.2, 1, "鱼"], [-9.6, 33.4, 1, 4.2, 3.2, 2, "酒"], [-9.6, 43.8, 1, 4.2, 3.2, 1, "油"], [9.6, 23.0, 3, 4.4, 3.4, 2, "当"], [9.6, 33.4, 3, 4.2, 3.2, 1, "肉"], [9.6, 43.8, 3, 4.2, 3.2, 2, "茶"],
	[-24.0, -7.4, 0, 4.4, 3.2, 1, "豆"], [-35.0, -6.0, 0, 4.4, 3.2, 2, "驿"], [-46.0, -3.0, 0, 4.2, 3.2, 1, "马"],
	[24.0, -25.0, 2, 4.4, 3.4, 1, ""], [36.0, -25.4, 2, 4.2, 3.2, 2, ""], [24.6, 26.0, 0, 4.4, 3.4, 1, ""], [36.6, 26.0, 0, 4.2, 3.2, 1, ""], [-40.0, -23.0, 2, 4.2, 3.2, 1, ""], [-24.0, -42.0, 2, 4.4, 3.4, 1, ""],
]
const FOLK := [[17.0, 1.5], [27.5, -2.6], [36.0, 2.4], [46.0, -1.8], [1.8, -19.0], [-2.2, -29.5], [2.4, -39.0], [-1.8, 19.0], [2.2, 28.4], [-2.4, 39.0], [-21.0, 0.4], [-33.0, 1.6], [30.0, -16.5], [-22.0, 12.0]]

static func _wood(col: Color, key: String) -> Material: return SiteKit.tone("lacquered_cherry_wood", 1.5, col, key, 0.5, 0.0)
static func dress() -> Dictionary: return {wall = SiteKit.tone("white_plaster_rough_01", 2.5, Color(0.93, 0.74, 0.58), "lanternwall", 0.6), post = _wood(Color(1.75, 0.5, 0.32), "lanternpost"), trim = _wood(Color(1.05, 0.32, 0.2), "lanterntrim"), light = Color("ffa060"), cloth = Color("8a1c18")}

## A house or shop: a stone footing, a lacquered frame with lit lattices between the posts, a skirt roof over each storey and a
## tiled one on top, lanterns under the eaves. p is the middle of its floor plan on the ground, its front looks along yaw.
static func house(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, hw: float, hd: float, storeys: int, seed: int, style: Dictionary, sign := "") -> void:
	var B := Basis(Vector3.UP, yaw)
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	var lit := Landmarks.lit(style.light, 0.7); var red: Material = style.post; var trim: Material = style.trim; var rng := RandomNumberGenerator.new(); rng.seed = seed
	b.box(Vector3(hw * 2 + 0.9, 2.2, hd * 2 + 0.9), L.call(0, -0.72, 0), Mats.wall_stone(), yaw); b.box(Vector3(2.4, 0.2, 0.8), L.call(0, 0.1, hd + 0.8), Mats.stone(), yaw)
	var y := 0.38; var H := 3.1; var w := hw; var dd := hd; var red_l: bool = style.cloth == Color("8a1c18")
	for s in storeys:
		b.box(Vector3(w * 2 - 0.16, H, dd * 2 - 0.16), L.call(0, y + H * 0.5, 0), style.wall, yaw)
		var bays := 3 if w < 5.0 else 5
		for i in bays + 1:
			var x := lerpf(-w, w, float(i) / bays); b.box(Vector3(0.26, H, 0.26), L.call(x, y + H * 0.5, dd), red, yaw, false)
			if i in [0, bays]: b.box(Vector3(0.26, H, 0.26), L.call(x, y + H * 0.5, -dd), red, yaw, false)
		for z: float in [dd, -dd]: b.box(Vector3(w * 2 + 0.3, 0.3, 0.3), L.call(0, y + H - 0.12, z), red, yaw, false); b.box(Vector3(w * 2 + 0.2, 0.16, 0.24), L.call(0, y + 0.1, z), trim, yaw, false)
		for i in bays:   # the front: doors in the middle below, lattices everywhere else
			var x := lerpf(-w, w, (i + 0.5) / bays); var bw := w * 2.0 / bays - 0.34
			if s == 0 and i == bays / 2:
				b.box(Vector3(bw, 2.5, 0.08), L.call(x, y + 1.25, dd - 0.02), lit, yaw, false); for k: float in [-1.0, 1.0]: b.box(Vector3(bw * 0.3, 2.45, 0.1), L.call(x + k * bw * 0.34, y + 1.22, dd + 0.05), trim, yaw, false)
				b.box(Vector3(bw, 0.55, 0.05), L.call(x, y + 2.45, dd + 0.1), Mats.cloth(style.cloth, "noren"), yaw, false)
			else: b.box(Vector3(bw, 0.75, 0.12), L.call(x, y + 0.42, dd), trim, yaw, false); b.lattice(L.call(x, y + 0.82, dd + 0.02), yaw, bw, 1.75, lit, 4, 4)
		for k: float in [-1.0, 1.0]: b.lattice(L.call(k * (w - 0.04), y + 1.05, 0), yaw + PI * 0.5, 1.5, 1.35, lit, 3, 3)
		if s > 0:   # a gallery to lean on
			b.box(Vector3(w * 2 + 0.5, 0.14, 1.0), L.call(0, y - 0.02, dd + 0.45), trim, yaw, false); for r: float in [0.45, 0.9]: b.box(Vector3(w * 2 + 0.5, 0.09, 0.09), L.call(0, y + r, dd + 0.92), red, yaw, false)
			for i in 7: b.box(Vector3(0.09, 0.95, 0.09), L.call(lerpf(-w - 0.2, w + 0.2, i / 6.0), y + 0.45, dd + 0.92), red, yaw, false)
		var top := s == storeys - 1
		b.roof(L.call(0, y + H, 0), yaw, w + 1.15, dd + (1.15 if top else 1.5), 1.75 if top else 0.95, 0.55 if top else 0.8, top)
		for k: float in ([-0.72, 0.72] if s == 0 else [-0.8, 0.0, 0.8]): d.lantern(L.call(k * w, y + H - 0.12, dd + 0.95), yaw, 0.86 if red_l else 0.7, RED if red_l else Color("ffb060"), 0.55 if k > 0.1 and (s == 0 or seed % 2 == 0) else 0.0)
		y += H + (0.0 if top else 0.42); w -= 0.45; dd -= 0.35
	if sign != "":   # the trade's banner
		var o: Vector3 = L.call(-hw * 0.98, 0, hd + 1.35); b.beam(L.call(-hw * 0.98, 3.0, hd), o + Vector3(0, 3.0, 0), 0.09, trim); d.box(Vector3(0.05, 1.7, 0.78), o + Vector3(0, 2.05, -0.02), Mats.cloth(style.cloth, "shopsign"), yaw, false)
		for k: float in [-1.0, 1.0]: Grounds._text(d, o + Vector3(0, 2.1, 0) + B * Vector3(k * 0.045, 0, 0), B * Basis(Vector3.UP, k * PI * 0.5), sign, Color("f0c878"), 0.66)

## A rope of lanterns.
static func strand(d: SiteKit, a: Vector3, z: Vector3, sag: float, n: int) -> void:
	var last := a; var rope := Mats.cloth(Color("6a5030"), "ropedark")
	for i in range(1, 9): var t := i / 8.0; var p := a.lerp(z, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0); d.beam(last, p, 0.04, rope); last = p
	for i in n: var t := (i + 1.0) / (n + 1.0); d.lantern(a.lerp(z, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0), i * 0.7, 0.72, RED, 0.6 if i == n / 2 else 0.0)

static func build(w: World, tw: Dictionary) -> void:
	var c := w.at(tw.pos.x, tw.pos.y); var B := Grounds._frame(tw.pos); var yaw := B.get_euler().y; var b := SiteKit.new(w, "LanternTown"); b.far = 620.0; var d := SiteKit.new(w, "LanternTownDetail"); d.far = 190.0; var style := dress(); var red: Material = style.post; var gold := Landmarks._s("gold"); var plank := SiteKit.tone("wood_floor_worn", 1.8, Color(1.1, 0.86, 0.62), "stage", 0.6)
	var L := func(x: float, y: float, z: float) -> Vector3: var g := Grounds._in(tw.pos, x, z); return Vector3(g.x, Terrain.h(g.x, g.y) + y, g.y)
	for i in PLOTS.size(): var q: Array = PLOTS[i]; house(b, d, L.call(q[0], 0, q[1]), yaw + q[2] * PI * 0.5, q[3], q[4], q[5], 400 + i, style, q[6]); if i % 8 == 7: await w.get_tree().process_frame
	# the streets and the square
	var flag := Mats.stone()
	for q: Array in [[14.0, 0.0, 57.0, 0.0], [0.0, -50.0, 0.0, -14.0], [0.0, 14.0, 0.0, 56.0]]: b.lane(L.call(q[0], 0.09, q[1]), L.call(q[2], 0.09, q[3]), 6.4, flag)
	b.ring(L.call(0, 0.1, 0), 0.0, 14.6, Mats.court_floor(), 0.4, 40); b.ring(L.call(0, 0.115, 0), 13.5, 14.0, red, 0.05, 40); b.ring(L.call(0, 0.115, 0), 2.6, 2.9, red, 0.05, 32)
	# the lantern tree: a mast with four rings of lanterns, ropes from its head to the houses round the square
	var m: Vector3 = L.call(0, 0, 0); b.turn(m, [[-0.4, 1.9], [0.45, 1.9], [0.5, 1.6], [0.9, 1.5], [0.95, 0.6]], Mats.wall_stone(), 12); Landmarks.post(b, m, 1.7, 0.95); Landmarks.post(b, m, 0.4, 13.0); b.turn(m, [[0.9, 0.34], [13.0, 0.2]], red, 10); for y: float in [1.2, 4.0, 7.6, 11.0]: b.turn(m, [[y, 0.42], [y + 0.12, 0.42]], gold, 10)
	for r in 4:
		var y := 5.0 + r * 2.4; var rad := 2.9 - r * 0.6; SkyIsle.hoop(b, m + Vector3(0, y, 0), Basis(Vector3.RIGHT, PI * 0.5), rad, 0.1, red, 18)
		for k in 8: var e := Grounds._dir(k * TAU / 8.0 + r * 0.2); if k % 2 == 0: b.beam(m + Vector3(0, y, 0), m + Vector3(0, y, 0) + e * rad, 0.08, red); d.lantern(m + Vector3(0, y - 0.05, 0) + e * rad, k * 0.8, 0.8, RED, 0.8 if k == r * 2 else 0.0)
	b.turn(m, [[13.0, 0.3], [13.3, 0.5], [13.6, 0.2], [14.6, 0.02]], gold, 10); b.glow_at(m + Vector3(0, 9.0, 0), RED, 4.0); b.lamp(m + Vector3(0, 5.0, 0), Color("ff9a5c"), 0.98, 24.0)
	for k in 8: var a := (k + 0.5) * TAU / 8.0; strand(d, m + Vector3(0, 11.0, 0), L.call(cos(a) * 14.2, 5.2, sin(a) * 14.2), 1.0, 4)
	for k in 8: var a := (k + 0.5) * TAU / 8.0; var p: Vector3 = L.call(cos(a) * 14.2, 0, sin(a) * 14.2); b.turn(p, [[-0.2, 0.3], [0.25, 0.3], [0.3, 0.17], [5.3, 0.13], [5.4, 0.24], [5.7, 0.02]], red, 8); Landmarks.post(b, p, 0.22, 5.3)
	# and across the streets
	for q: Array in [[21.0, 0], [31.2, 0], [41.6, 0], [51.4, 0], [-23.0, 1], [-33.6, 1], [-44.0, 1], [23.0, 1], [33.4, 1], [43.8, 1]]:
		var s: float = 6.7; var u: Vector3 = L.call(q[0] if q[1] == 0 else -s, 4.3, -s if q[1] == 0 else q[0]); var v: Vector3 = L.call(q[0] if q[1] == 0 else s, 4.3, s if q[1] == 0 else q[0]); strand(d, u, v, 0.55, 5)
	# the inn, and the gates
	_inn(b, d, L.call(-22.5, 0, -22.5), yaw + PI * 0.25, style)
	for q: Array in [[60.0, 0.0, PI * 0.5], [0.0, 57.5, 0.0]]: b.gate(L.call(q[0], 0, q[1]), yaw + q[2], 1.5); d.lantern(L.call(q[0], 5.2, q[1]), yaw, 1.3, RED, 0.8)
	_arch(b, d, L.call(-54.0, 0, 24.6), yaw + 1.94, "红灯市"); _arch(b, d, L.call(0, 0, -52.0), yaw, "平安")
	# stalls along the edge of the square
	for k in 8:
		var a: float = [0.42, 0.78, 1.16, 2.2, 3.62, 4.02, 5.3, 5.72][k]; var p: Vector3 = L.call(cos(a) * 11.0, 0.1, sin(a) * 11.0); var y2 := yaw - a - PI * 0.5; var S := Basis(Vector3.UP, y2); var hue := Mats.cloth(Color.from_hsv([0.0, 0.09, 0.02, 0.12][k % 4], 0.72, 0.5), "awn%d" % (k % 4))
		b.box(Vector3(2.7, 0.9, 1.1), p + Vector3(0, 0.45, 0), plank, y2); for x: float in [-1.25, 1.25]: for z: float in [-0.55, 0.75]: b.box(Vector3(0.1, 2.5 - z * 0.3, 0.1), p + S * Vector3(x, 1.25 - z * 0.15, z), red, y2, false)
		b.box(Vector3(3.1, 0.06, 2.0), p + S * Vector3(0, 2.45, 0.15), hue, y2, false, 0.16); d.lantern(p + S * Vector3(1.3, 2.3, 1.1), y2, 0.6, RED, 0.0)
		for i in 6: d.lump(p + S * Vector3(-1.0 + i * 0.4, 1.02, 0.1 * (i % 3)), Vector3(0.3, 0.28, 0.3), k * 7 + i, Mats.plain([Color("c06a2c"), Color("8a2c20"), Color("a8a04a"), Color("6a7a48")][(k + i / 3) % 4], 0.9, 0.0, "goods"), null, 6)
	var well: Vector3 = L.call(-6.8, 0.1, -7.2); b.turn(well, [[-0.3, 1.2], [0.85, 1.1], [0.9, 1.25], [1.0, 1.25], [1.0, 0.85], [0.6, 0.8]], Mats.wall_stone(), 12); Landmarks.post(b, well, 1.2, 1.0); for s: float in [-1.0, 1.0]: b.box(Vector3(0.14, 2.4, 0.14), well + B * Vector3(s * 1.05, 1.2, 0), red, yaw, false)
	b.roof(well + Vector3(0, 2.4, 0), yaw, 1.6, 1.1, 0.7, 0.4, false)
	for q: Array in [[14.0, -13.2], [-13.4, -14.0], [13.4, 14.4], [57.0, -5.0], [57.0, 5.0], [-5.0, 53.0], [5.0, 53.0], [-5.0, -48.6], [5.0, -48.6]]: b.path_light(L.call(q[0], 0, q[1]), 1.25, RED, 0.7)
	for q: Array in [[13.6, 5.4], [-5.6, 13.8], [13.4, -5.6]]: d.fire_bowl(L.call(q[0], 0.1, q[1]), Color("ff9040"), 1.1, q[0] < 0.0)
	b.beacon_tower(L.call(16.4, 0, 16.4), Color("ff8a40"), 3.0)
	for i in 9: b.turn(L.call(35.6 + (i % 5) * 0.95, 0, 14.4 + (i / 5) * 1.0), [[0, 0.36], [0.35, 0.46], [0.75, 0.4], [0.85, 0.24], [0.95, 0.26]], SiteKit.tone("lacquered_cherry_wood", 1.0, Color(0.5, 0.3, 0.2), "jar", 0.5), 9)   # the wine house's jars
	b.lamp(L.call(36, 3.4, 0), Color("ff8a50"), 0.97, 18.0); b.lamp(L.call(0, 3.4, -34), Color("ff8a50"), 0.97, 18.0); b.lamp(L.call(0, 3.4, 34), Color("ff8a50"), 0.97, 18.0)
	b.commit(); d.commit(); World.mown.append([tw.pos, 60.0])
	for i in PLOTS.size(): var q: Array = PLOTS[i]; Grounds.sites.append([Grounds._in(tw.pos, q[0], q[1]), 6.5])

## The Red Lantern Inn: three storeys, a court of its own before the door.
static func _inn(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, style: Dictionary) -> void:
	house(b, d, p, yaw, 6.6, 4.6, 3, 77, style, "客"); var B := Basis(Vector3.UP, yaw); Grounds._text(b, p + B * Vector3(0, 3.1, 5.0), B, "红灯客栈", Color("e8c070"), 0.62)
	for s: float in [-1.0, 1.0]: d.fire_bowl(p + B * Vector3(s * 3.4, 0, 6.6), Color("ff9040"), 0.95, false)

## A plain red arch over a road, its name on a board, lanterns either side.
static func _arch(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, name: String) -> void:
	var T := Basis(Vector3.UP, yaw); var red: Material = dress().post
	for x: float in [-1.0, 1.0]:
		var q := p + T * Vector3(x * 4.2, 0, 0); q.y = Terrain.h(q.x, q.z); b.turn(q, [[-0.6, 0.42], [0.5, 0.42], [0.55, 0.26], [6.4 + p.y - q.y, 0.2]], red, 9); Landmarks.post(b, q, 0.36, 6.0); d.lantern(p + T * Vector3(x * 3.2, 4.8, 0), yaw, 1.1, RED, 0.8); b.box(Vector3(0.9, 0.7, 0.9), q + Vector3(0, 0.2, 0), Mats.wall_stone(), yaw, false)
	b.beam(p + T * Vector3(-5.0, 5.9, 0), p + T * Vector3(5.0, 5.9, 0), 0.34, red); b.beam(p + T * Vector3(-4.6, 5.0, 0), p + T * Vector3(4.6, 5.0, 0), 0.24, LanternTown._wood(Color(1.05, 0.32, 0.2), "lanterntrim")); b.roof(p + Vector3(0, 6.2, 0), yaw, 5.4, 1.2, 0.9, 0.6, false)
	b.box(Vector3(1.05 * name.length() + 0.5, 1.15, 0.16), p + Vector3(0, 5.45, 0), Mats.dark_wood(), yaw, false); for k: float in [0.0, 1.0]: Grounds._text(b, p + Vector3(0, 5.45, 0) + T * Vector3(0, 0, 0.1 - 0.2 * k), T * Basis(Vector3.UP, PI * k), name, Color("e8c070"), 0.9)
