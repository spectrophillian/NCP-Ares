class_name Sects
extends RefCounted
## The five sects of the outer lands, each built the way it thinks. They share the Azure Cloud Sect's kit (SiteKit) and its
## craft, and nothing else: Radiant Virtue has no walls and a light that never goes out; the Abyssal Lotus blooms over black
## water; the Wildroar Den is a skull with a fire in it; Iron Fang is a stockade round a pit; the Blood River runs through its
## own hall. Everything lies in a sect's own frame: x to the right, +z towards the valley. `-- valley_classic` has none of this.

## Where its people and grounds are: terrace, ring and waystone (x, z), the master (x, height, z) and the disciples (x, z).
const PLAN := {
	righteous = {terrace = Vector2(-25, 3), ring = Vector2(25, 3), way = Vector2(7, 33), master = Vector3(0, 3.24, -20.6), folk = [Vector2(-8, 24), Vector2(9, 13), Vector2(-13, -6), Vector2(14, -7), Vector2(-4.5, 7)]},
	demonic = {terrace = Vector2(-20, -2.5), ring = Vector2(21, 28), way = Vector2(-6, 31), master = Vector3(2, 0.06, -11.4), folk = [Vector2(-8, 27), Vector2(6, 28), Vector2(-3, -11.8), Vector2(8.6, -15.8), Vector2(8.5, 31)]},
	beast = {terrace = Vector2(-22, -1), ring = Vector2(22, 10), way = Vector2(8, 27), master = Vector3(0, 1.25, -10.5), folk = [Vector2(-5, 8), Vector2(5.5, 1.5), Vector2(-9, -8), Vector2(12, -5), Vector2(-7, 22)]},
	blood = {},
	fang = {},
}
static func home(k: String) -> Vector2: return Terrain.PATH_HALLS[k].pos if Terrain.PATH_HALLS.has(k) else Terrain.SECT_HOMES[k].pos

## Level ground a little wider than the old compounds had.
static func shape(k: String, q: Vector2, h: float, y0: float) -> float:
	if k in ["blood", "fang"]:   # (behind them the mountain starts, beside them the river runs: only the ground before the gate is levelled)
		if k == "blood" and q.y < 0.0: return Domains.fall_cliff(q, h, y0)
		return lerpf(h, y0, (1.0 - smoothstep(14.0, 30.0, absf(q.x))) * smoothstep(8.0, 30.0, q.y) * (1.0 - smoothstep(52.0, 74.0, q.y)))
	return lerpf(y0, h, smoothstep(47.0, 71.0, q.length()))

# the Abyssal Lotus's water: its middle, how far it reaches, and the isles in it (x, z, radius)
const ABYSS := Vector3(0, -12, 34.0)
const ABYSS_ISLES := [Vector3(2, -21, 14.4), Vector3(-20, -2.5, 11.0)]
static func abyss_shore(x: float, z: float) -> float:
	var d := Vector2(x - ABYSS.x, z - ABYSS.y); var s := d.length() - ABYSS.z - 1.1 * cos(atan2(d.x, d.y) * 11.0)
	for i: Vector3 in ABYSS_ISLES: s = maxf(s, i.z - Vector2(x - i.x, z - i.y).length())
	return s
static func abyss_isle(q: Vector2) -> bool:
	for i: Vector3 in ABYSS_ISLES: if Vector2(q.x - i.x, q.y - i.y).length() < i.z + 1.0: return true
	return false

## Each place's own ground, for the terrain shader: [kind, x, z, radius, how much of it, colour].
const DYES := [["righteous", 0.0, 0.0, 60.0, 0.6, Color(1.5, 1.44, 1.24)], ["demonic", 0.0, -4.0, 62.0, 0.9, Color(0.62, 0.46, 0.72)], ["blood", 0.0, 2.0, 60.0, 0.92, Color(0.78, 0.42, 0.38)], ["fang", 0.0, 2.0, 52.0, 0.85, Color(1.02, 0.84, 0.66)], ["beast", 0.0, 2.0, 58.0, 0.75, Color(1.5, 1.14, 0.72)], ["spires", 0.0, 0.0, 128.0, 0.72, Color(1.08, 1.06, 0.98)], ["hanging", 0.0, -30.0, 50.0, 0.45, Color(1.05, 1.02, 0.92)]]

# ───────────── shared ─────────────
static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
static func _s(slot: String) -> Material: return SiteKit.PIECE._surface(slot)
static func _wood(col: Color, key: String) -> Material: return SiteKit.tone("wood_floor_worn", 1.6, col, key, 0.7, 0.0)
static func at(k: String, x: float, z: float, dy := 0.0) -> Vector3: var f: Dictionary = Landmarks.frames[k]; var g: Vector2 = f.p + f.ax * x + f.az * z; return Vector3(g.x, Terrain.h(g.x, g.y) + dy, g.y)
## A place in a sect's own frame, on the level it was built on (its middle may be under water: never ask the terrain).
static func spot(k: String, x: float, z: float, y := 0.0) -> Vector3: var f: Dictionary = Landmarks.frames[k]; var g: Vector2 = f.p + f.ax * x + f.az * z; return Vector3(g.x, f.y + y, g.y)

static func build(w: World, k: String) -> void:
	var c := spot(k, 0, 0); var B := Grounds._frame(Landmarks.frames[k].p); var b := SiteKit.new(w, "Sect_" + k); var d := SiteKit.new(w, "Sect_%s_detail" % k); b.far = 900.0; d.far = 280.0
	match k:
		"righteous": _radiant(b, d, c, B)
		"demonic": _abyssal(w, b, d, c, B)
		"beast": _wildroar(w, b, d, c, B)
		"fang": _iron(w, b, d, c, B)
		"blood": _blood(b, d, c, B)
	b.commit(); d.commit(); World.mown.append([Landmarks.frames[k].p, 42.0])
	if not Terrain.PATH_HALLS.has(k): return
	var ph: Dictionary = Terrain.PATH_HALLS[k]; var n: String = (G.PATHS[k].n as String).replace(" Path", ""); var t: Vector2 = PLAN[k].terrace; var r: Vector2 = PLAN[k].ring
	w._array(spot(k, t.x, t.y), 5.0, 1, ph.fire, "%s Meditation Terrace" % n, Grounds.look(k)); w.arrays[-1].path = k
	w._train_ring(spot(k, r.x, r.y), 5.5, ph.fire, "%s Proving Ring" % n, 1, false, false); w.train_zones[-1].path = k
	if k == "righteous": w.arrays[-1].near = 14.0; w.train_zones[-1].near = 14.0   # the hall's own guards walk their rounds between the grounds

## A level stage of dressed stone: middle of its floor, half width, half depth, how far down its sides go.
static func _stage(b: SiteKit, p: Vector3, yaw: float, hw: float, hd: float, deep: float, side: Material, floor_: Material) -> void:
	b.box(Vector3(hw * 2.0, deep, hd * 2.0), p - Vector3(0, deep * 0.5 + 0.02, 0), side, yaw); b.box(Vector3(hw * 2.0 + 0.3, 0.3, hd * 2.0 + 0.3), p - Vector3(0, 0.19, 0), side, yaw, false); b.box(Vector3(hw * 2.0 - 0.7, 0.1, hd * 2.0 - 0.7), p - Vector3(0, 0.045, 0), floor_, yaw, false)

# ───────────── the Hall of Radiant Virtue ─────────────
static func virtue_dress() -> Dictionary:
	var o := SkyIsle.dress(Color("fff0b0")); var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(0.46, 0.84, 1.42), "virtue", 0.4, 0.0); var fl := SiteKit.tone("monastery_stone_floor", 3.0, Color(2.02, 1.87, 1.86), "virtuefl3", 0.4, 0.0)
	o[_s("tile")] = tile; o[Mats.roof()] = tile; o[_s("trim")] = SiteKit.tone("wood_floor_worn", 1.75, Color(0.42, 0.76, 1.3), "virtue", 0.4, 0.0); o[_s("gold")] = SiteKit.tone("monastery_stone_floor", 0.65, Color(2.3, 1.78, 0.86), "virtue", 0.3, 0.0)
	o[Mats.court_floor()] = fl; o[Mats.stone()] = fl; o[Mats.wall_stone()] = SiteKit.tone("white_plaster_rough_01", 2.2, Color(2.22, 1.92, 1.9), "virtuewall3", 0.4, 0.0); o[Mats.plaster()] = SiteKit.tone("white_plaster_rough_01", 2.4, Color(2.35, 2.02, 1.98), "virtueplaster2", 0.3, 0.0); o[Mats.lacquer()] = o[Mats.wall_stone()]; o[Mats.dark_wood()] = SiteKit.tone("wood_floor_worn", 2.0, Color(0.8, 0.74, 0.68), "virtue", 0.4, 0.0)
	o[_s("silk")] = Mats.cloth(Color("3a6a9a"), "virtuesilk"); return o

## No wall, no guard, no door: a white way between lamps that are never put out, past the five virtues and the scales, up
## two terraces to a hall anyone may enter; behind it a tower of light the lost can steer by.
static func _radiant(b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var yaw := B.get_euler().y; b.recolor = virtue_dress(); d.recolor = b.recolor; var floor_ := Mats.court_floor(); var wall := Mats.wall_stone(); var gold := _s("gold"); var fire := Color("fff0b0")
	b.lane(L.call(0, 0.06, 45), L.call(0, 0.06, 14.6), 7.0, floor_, gold); b.ring(L.call(0, 0.07, 5), 0.0, 10.4, floor_, 0.1, 48); b.ring(L.call(0, 0.08, 5), 10.4, 10.8, gold, 0.1, 48); b.lane(L.call(0, 0.06, -4.6), L.call(0, 0.06, -9.6), 9.0, floor_, gold)
	for s: float in [-1.0, 1.0]: b.lane(L.call(s * 10.0, 0.06, 4.0), L.call(s * 18.8, 0.06, 3.4), 3.0, floor_, gold)
	b.gate(L.call(0, 0, 45.5), yaw, 2.1)
	var lamp := func(p: Vector3, h: float) -> void:   # a lotus of white stone on a pillar, with the fire that never goes out
		b.turn(p, [[-0.3, 0.7], [0.3, 0.66], [0.4, 0.42], [0.6, 0.36], [h - 0.5, 0.28], [h - 0.3, 0.5], [h, 0.36]], floor_, 8); b.turn(p, [[h * 0.5, 0.36], [h * 0.5 + 0.16, 0.36]], gold, 8); Landmarks.post(b, p, 0.45, h)
		for j in 8: b.lump(p + _dir(j * TAU / 8.0) * 0.42 + Vector3(0, h + 0.26, 0), Vector3(0.3, 0.8, 0.5), j, floor_, null, 5)
		d.fire(p + Vector3(0, h + 0.1, 0), 1.0, fire, 1.6)
	for s: float in [-1.0, 1.0]:
		for i in 4: lamp.call(L.call(s * 5.6, 0, 41.0 - i * 8.0), 4.4)
		for i in 5: lamp.call(L.call(s * (13.0 + i * 7.6), 0, 41.0 - i * i * 2.0), 2.8)
		b.box(Vector3(4.6, 0.3, 19.0), L.call(s * 12.6, -0.05, 26.5), Grounds._water(Color("3d7f94")), yaw, false)   # pools for the light to double itself in
		for q: Array in [[s * 10.1, 26.5, 0.5, 20.0], [s * 15.1, 26.5, 0.5, 20.0], [s * 12.6, 16.7, 5.4, 0.5], [s * 12.6, 36.3, 5.4, 0.5]]: b.box(Vector3(q[2], 0.9, q[3]), L.call(q[0], 0.0, q[1]), wall, yaw)
		Grounds._pads(d, L.call(s * 12.6, 0.12, 31.0), 0.3, 1.9, 9, 5 + int(s)); Grounds._pads(d, L.call(s * 12.6, 0.12, 21.5), 0.3, 1.9, 9, 15 + int(s))
	var virtues := "仁义礼智信德"
	for i in 6:   # the virtues, cut in white stone and read on the way in
		var s := -1.0 if i % 2 == 0 else 1.0; var p := L.call(s * 5.6, 0, 37.0 - (i / 2) * 8.0) as Vector3; var ty := yaw - s * PI * 0.5; b.box(Vector3(2.2, 0.7, 1.1), p + Vector3(0, 0.2, 0), wall, ty); b.box(Vector3(1.6, 3.0, 0.42), p + Vector3(0, 1.9, 0), floor_, ty); b.box(Vector3(1.9, 0.26, 0.6), p + Vector3(0, 3.45, 0), gold, ty, false)
		Grounds._text(b, p + Basis(Vector3.UP, ty) * Vector3(0, 2.0, 0.23), Basis(Vector3.UP, ty), virtues[i], Color("b8862a"), 1.35)
	# the scales: a sword weighs no more here than a flower
	var o := L.call(0, 0.05, 5) as Vector3; b.turn(o, [[0.0, 2.6], [0.4, 2.5], [0.5, 2.1], [0.9, 2.0], [1.0, 1.5]], floor_, 16); Landmarks.post(b, o, 2.4, 1.0); b.turn(o, [[1.0, 0.7], [1.3, 0.34], [3.2, 0.24], [3.4, 0.5], [3.6, 0.24], [6.2, 0.2], [6.4, 0.44], [6.8, 0.36], [7.5, 0.04]], gold, 10); Landmarks.post(b, o, 0.6, 7.0)
	b.tube([o + B * Vector3(-3.4, 6.0, 0), o + B * Vector3(-1.8, 6.5, 0), o + Vector3(0, 6.3, 0), o + B * Vector3(1.8, 6.5, 0), o + B * Vector3(3.4, 6.0, 0)], [0.1, 0.16, 0.2, 0.16, 0.1], gold, 7)
	for s: float in [-1.0, 1.0]:
		var pan := o + B * Vector3(s * 3.4, 2.9, 0); b.turn(pan, [[-0.16, 0.5], [0.0, 1.1], [0.1, 1.2], [0.06, 1.05]], gold, 14)
		for j in 3: b.beam(pan + _dir(j * TAU / 3.0) * 1.1, o + B * Vector3(s * 3.4, 6.0, 0), 0.06, gold)
		if s < 0.0: b.beam(pan + B * Vector3(-0.8, 0.2, 0), pan + B * Vector3(0.7, 0.2, 0), 0.2, _s("steel"), 0.06); b.beam(pan + B * Vector3(0.7, 0.2, 0), pan + B * Vector3(1.2, 0.24, 0), 0.1, _s("trim"))
		else: for j in 8: b.lump(pan + _dir(j * TAU / 8.0) * 0.36 + Vector3(0, 0.3, 0), Vector3(0.24, 0.6, 0.44), j, floor_, null, 5)
	# two terraces and the hall
	_stage(b, L.call(0, 1.6, -26.0), yaw, 21.0, 13.0, 2.2, wall, floor_); _stage(b, L.call(0, 3.2, -28.2), yaw, 13.5, 10.2, 2.0, wall, floor_)
	Landmarks.stair(b, L.call(0, 0.05, -9.8), L.call(0, 1.6, -13.05), 9.0, floor_, 0.0); Landmarks.stair(b, L.call(0, 1.6, -15.2), L.call(0, 3.2, -18.05), 7.0, floor_, 0.0)
	for s: float in [-1.0, 1.0]:
		b.balustrade(L.call(s * 4.8, 1.6, -13.3), L.call(s * 20.7, 1.6, -13.3), 2.6); b.balustrade(L.call(s * 20.7, 1.6, -13.3), L.call(s * 20.7, 1.6, -38.7), 2.6); b.balustrade(L.call(s * 3.8, 3.2, -18.3), L.call(s * 13.2, 3.2, -18.3), 2.6); b.balustrade(L.call(s * 13.2, 3.2, -18.3), L.call(s * 13.2, 3.2, -38.0), 2.6)
		b.balustrade(L.call(s * 4.75, 0.05, -9.8), L.call(s * 4.75, 1.6, -13.05), 1.8); lamp.call(L.call(s * 17.2, 1.6, -16.4), 3.2); lamp.call(L.call(s * 10.8, 3.2, -20.4), 2.6)
		b.gallery(L.call(s * 37.5, 0.0, 3.0), yaw - s * PI * 0.5, 7, 1.9, 4.0)
		for i in 4: d.standard(L.call(s * 16.8, 1.6, -21.5 - i * 4.6), yaw - s * PI * 0.5, 1.25)
	b.great_hall(L.call(0, 3.2, -30.6), yaw, Vector3(1.9, 1.7, 1.7), 8.0, 0.8); b.stamp("censer", L.call(0, 3.22, -19.0) + B * Vector3(5.2, 0, -1.0), yaw, Vector3.ONE * 1.3)
	Grounds._text(b, L.call(0, 9.5, -25.0), B, "明德堂", Color("e8c060"), 1.3)
	# the tower of light
	var t := L.call(0, 0, -50.0) as Vector3; t.y = Terrain.h(t.x, t.z) - 0.2; var y := Landmarks.pagoda(b, t, yaw + PI / 8.0, 6, 5.6, 5.0, Mats.glow(Color("ffe8b0"), 1.0, 1.0, false), 0.88, 1.0); var top := t + Vector3(0, y + 5.4, 0)
	SkyIsle.hoop(b, top, B, 2.6, 0.3, gold, 28); SkyIsle.hoop(b, top, B * Basis(Vector3.UP, PI * 0.5), 2.2, 0.2, gold, 26); b.turn(top - Vector3(0, 1.1, 0), [[0.0, 0.05], [0.4, 0.75], [1.1, 1.1], [1.8, 0.75], [2.2, 0.05]], Mats.glow(Color("fff4d0"), 2.4, 1.0, false), 12)
	b.glow_at(top, Color("fff0b8", 0.0), 4.6)   # as bright from below as from across the valley
	for q: Array in [[top, 7.0, 90.0], [t + B * Vector3(0, 9.0, 13.0), 1.4, 26.0]]: var o2 := b.lamp(q[0], Color("ffeec0"), q[1], q[2]); o2.distance_fade_begin = 260.0; o2.distance_fade_length = 80.0
	b.lamp(L.call(0, 8, -22), Color("ffe8b8"), 1.0, 22.0); b.lamp(L.call(0, 5, 10), Color("ffe8b8"), 0.7, 18.0)
	Landmarks._keep("righteous", [[0, 32, 17]], false); Landmarks._keep("righteous", [[0, 4, 24], [-26, 4, 15], [26, 4, 15], [0, -27, 25], [0, -50, 10]])

# ───────────── the Abyssal Lotus Pavilion ─────────────
static func lotus_dress() -> Dictionary:
	var o := InnerValley.demon_dress(); var fl := SiteKit.tone("monastery_stone_floor", 2.8, Color(0.92, 0.78, 1.08), "lotusfl2", 0.7, 0.0); var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(0.52, 0.4, 0.74), "lotus", 0.6, 0.0)
	o[_s("tile")] = tile; o[Mats.roof()] = tile; o[Mats.lacquer()] = SiteKit.tone("lacquered_cherry_wood", 1.5, Color(0.72, 0.3, 1.2), "lotus", 0.7, 0.0); o[_s("trim")] = SiteKit.tone("wood_floor_worn", 1.75, Color(0.62, 0.32, 0.95), "lotus", 0.6, 0.0); o[_s("gold")] = SiteKit.tone("monastery_stone_floor", 0.65, Color(1.1, 0.8, 1.0), "lotus", 0.5, 0.0)
	o[Mats.plaster()] = SiteKit.tone("white_plaster_rough_01", 2.5, Color(0.52, 0.42, 0.62), "lotus", 0.9, 0.0); o[Mats.court_floor()] = fl; o[Mats.stone()] = fl; o[Mats.wall_stone()] = SiteKit.tone("mossy_stone_wall", 2.6, Color(0.6, 0.48, 0.74), "lotus", 0.7, 0.0); o[_s("silk")] = Mats.cloth(Color("4a1466"), "lotussilk")
	for q in ["paper", "wick"]: o[_s(q)] = Mats.glow(Color("b060f0"), 1.2, 1.0, false)
	o[_s("lattice")] = Mats.glow(Color("8a38c4"), 0.8, 1.0, false); return o

## One petal, standing on `foot` and leaning `out`: its tip `lean` metres further out than its foot, less what it curls back.
static func petal(b: SiteKit, foot: Vector3, out: Vector3, w: float, h: float, lean: float, curl: float, mat: Material, vein: Material = null, thick := 0.7, collide := true) -> void:
	var side := Vector3.UP.cross(out).normalized(); var rings := []; var hull := PackedVector3Array(); var mid := []
	for i in 10:
		var t := i / 9.0; var m := maxf(0.03, w * 0.5 * pow(maxf(0.0, sin(PI * lerpf(0.17, 1.0, pow(t, 0.9)))), 0.75)); var p := foot + Vector3(0, h * (t - 0.12 * t * t * t), 0) + out * (lean * pow(t, 1.25) - curl * pow(t, 4.0)); var l := PackedVector3Array(); var th := thick * (1.0 - 0.8 * t)
		for j in range(-3, 4): var u := j / 3.0; l.append(p + side * m * u - out * m * 0.42 * u * u)
		for j in range(3, -4, -1): var u := j / 3.0; l.append(p + side * m * u * 0.96 - out * (m * 0.42 * u * u + th * (1.0 - 0.75 * u * u)))
		rings.append(l); mid.append([p - out * (th + 0.05), m]); if i % 2 == 0 or i == 9: hull.append_array(l)
	b.skin(rings, mat)
	if vein:
		for i in 8: b.beam(mid[i][0], mid[i + 1][0], 0.14 * (1.0 - i * 0.09) * sqrt(w * 0.2), vein, 0.05)
		for i in [1, 2, 3, 4]: for s: float in [-1.0, 1.0]: b.beam(mid[i][0], (mid[i + 2][0] as Vector3) + side * s * mid[i + 2][1] * 0.62 - out * (mid[i + 2][1] * 0.42 * 0.38 - thick * 0.2), 0.08 * sqrt(w * 0.2), vein, 0.04, 0.3)
	if collide: b._hull(hull)

## A lotus of black rock wide enough to hold a lake, open to the sky; on the water inside it a smaller one, not yet open,
## with a light in its heart that nobody lit.
static func _abyssal(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var yaw := B.get_euler().y; b.recolor = lotus_dress(); d.recolor = b.recolor; var black := Landmarks.rock(Color(0.6, 0.42, 0.8), "abyssrock", 0.65); var dark := SiteKit.tone("monastery_stone_floor", 2.6, Color(0.62, 0.48, 0.78), "abysspetal2", 0.7, 0.0); var glow := Mats.glow(Color("8a34d0"), 0.85, 1.0, false); var fire := Color("c040ff"); var stone := Mats.court_floor(); var rng := RandomNumberGenerator.new(); rng.seed = 13
	Landmarks.sheet(w, b, "demonic", Color("0b0616"), Color("2c1a3e"), Color("6a4c86"))
	var mid := L.call(ABYSS.x, 0, ABYSS.y) as Vector3; var N := 18
	for i in N:   # the great petals, and between their feet a second, lower row
		var a := (i + 0.5) * TAU / N; var e := _dir(a); var way := absf(angle_difference(a, PI * 0.5)); var ring_side := absf(angle_difference(a, atan2(PLAN.demonic.ring.y - ABYSS.y, PLAN.demonic.ring.x))) < 0.25
		if way < 0.3: continue
		var p := mid + B * e * 36.6; p.y = c.y - 1.2; petal(b, p, B * e, 13.4, (18.0 if not ring_side else 13.0) + 2.0 * sin(i * 2.7), 7.5, 4.6, black, glow, 1.5)
	for i in N:
		var a := i * TAU / N; if absf(angle_difference(a, PI * 0.5)) < 0.42: continue
		var e := B * _dir(a); var p := mid + e * 32.4; p.y = c.y - 2.0; petal(b, p, e, 7.0, 7.6 + sin(i * 1.9), 3.6, 1.4, dark, glow, 0.8)
	# the way over
	var front := L.call(0.4, 0.04, 25.4) as Vector3; var land := L.call(1.6, 0.04, -9.4) as Vector3; Landmarks.arch_bridge(b, front, land, 4.0, 1.5, dark, -0.6 + c.y, 5)
	for i in 5:
		for s: float in [-1.0, 1.0]: var p := front.lerp(land, (i + 0.5) / 5.0) + B * Vector3(s * 3.4, -0.7, 0); b.turn(p, [[-2.0, 0.6], [0.2, 0.5], [0.35, 0.3], [2.2, 0.2], [2.5, 0.42], [2.8, 0.5]], dark, 7); d.fire(p + Vector3(0, 2.7, 0), 1.1, fire, 1.6); for j in 3: d.chain(p + Vector3(0, 2.0, 0), p + B * Vector3(-s * 1.2, 1.7 + j * 0.05, (j - 1) * 0.8), 0.25, _s("iron"), 0.3, 0.06)
	var m := Vector2(ABYSS_ISLES[0].x, ABYSS_ISLES[0].y); var t := Vector2(ABYSS_ISLES[1].x, ABYSS_ISLES[1].y); var to := (t - m).normalized(); var pa := m + to * 11.7; var pz := t - to * 8.3
	Landmarks.arch_bridge(b, L.call(pa.x, 0.04, pa.y), L.call(pz.x, 0.04, pz.y), 3.0, 0.7, dark, c.y - 0.6, 1)
	# the pavilion under the bud
	var o := L.call(m.x, 0, m.y - 1.6) as Vector3; b.ring(L.call(m.x, 0.05, m.y), 0.0, 11.9, stone, 0.1, 40); b.ring(L.call(m.x, 0.06, m.y), 11.2, 11.5, glow, 0.03, 48)
	for i in 10:
		var a := (i + 0.5) * TAU / 10.0; if absf(angle_difference(a, PI * 0.5)) < 0.4 or absf(angle_difference(a, atan2(to.y, to.x))) < 0.34: continue
		petal(b, L.call(m.x, -0.5, m.y) + B * _dir(a) * 11.7, B * _dir(a), 6.0, 6.4, 3.4, 1.0, dark, glow, 0.6)
	var y := Landmarks.pagoda(b, o, yaw + PI / 8.0, 3, 6.0, 5.4, Mats.glow(Color("a040e0"), 0.9, 1.0, false), 0.84, 0.05); var bud := o + Vector3(0, y - 1.0, 0)
	b.turn(bud, [[0.0, 0.6], [1.2, 1.7], [3.4, 2.1], [6.0, 1.2], [8.0, 0.1]], Mats.glow(Color("c860ff"), 1.5, 1.0, false), 12); b.glow_at(bud + Vector3(0, 4.4, 0), Color("b050ff"), 9.0)
	for q: Array in [[8, 1.7, 2.7, 10.5, 2.9, 3.6, 0.0], [8, 2.0, 3.5, 7.4, 4.0, 1.7, 0.5], [8, 2.2, 3.8, 4.6, 4.2, 0.3, 0.0]]:   # three whorls, the outer ones already opening
		for i in q[0]: var a: float = (i + q[6]) * TAU / q[0]; petal(b, bud + _dir(a) * q[1] - Vector3(0, 0.4, 0), _dir(a), q[2], q[3], q[4], q[5], dark, glow, 0.3, false)
	b.stamp("censer", L.call(m.x + 5.6, 0.05, m.y + 8.6), yaw, Vector3.ONE * 1.2)
	# the black gate, flames adrift on the water, flowers that grow for the dead
	b.gate(L.call(0, 0, 41), yaw, 1.95); b.lane(L.call(0, 0.05, 40), L.call(0.3, 0.05, 25.6), 4.6, stone, dark)
	for s: float in [-1.0, 1.0]: d.fire_bowl(L.call(s * 8.6, 0, 42.0), fire, 1.25, s > 0.0); for i in 2: b.path_light(L.call(s * 3.6, 0, 36.0 - i * 8.0), 1.15, Color("b070ff"))
	for i in 60:
		var q := Vector2(rng.randf_range(-32, 32), rng.randf_range(-44, 20)); if abyss_shore(q.x, q.y) > -2.6 or absf(q.x - 1.0) < 3.6 and q.y > -10.0: continue
		if i % 3 == 0: d.fire(L.call(q.x, -0.58, q.y), rng.randf_range(0.7, 1.5), fire, 1.0)
		elif i % 3 == 1:   # black lotus on the water
			var p := L.call(q.x, -0.56, q.y) as Vector3; d.turn(p, [[0.0, 1.0], [0.04, 0.94]], dark, 9); for j in 7: d.lump(p + _dir(j * TAU / 7.0) * 0.26 + Vector3(0, 0.28, 0), Vector3(0.2, 0.62, 0.42), i * 7 + j, glow if j == 0 else dark, null, 5)
	var lilies := []
	for i in 700:
		var a := rng.randf() * TAU; var r := rng.randf_range(34.0, 58.0); var q := Vector2(ABYSS.x + cos(a) * r, ABYSS.y + sin(a) * r); if abyss_shore(q.x, q.y) < 0.8 or absf(q.x) < 3.2 or q.distance_to(PLAN.demonic.ring) < 7.6 or sin(a * 7.0) + sin(r * 0.6) < -0.2: continue
		lilies.append(Transform3D(Basis(Vector3.UP, a * 9.0).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), at("demonic", q.x, q.y)))
	Landmarks.strew(b.root, Landmarks.tuft(0.62, 0.62), Mats.plain(Color("a01838"), 0.8, 0.0, "deadlily"), lilies, 110.0)
	var mist := []; for i in 9: var a := i * TAU / 9.0; mist.append([mid + B * _dir(a) * (18.0 + 6.0 * (i % 2)) + Vector3(0, 0.6, 0), 24.0, 0.13])
	SkyIsle.cards(b, mist); b.lamp(o + Vector3(0, 5, 8.5), Color("b050ff"), 1.0, 20.0); b.lamp(L.call(t.x, 3.0, t.y), Color("b050ff"), 0.8, 13.0); b.lamp(L.call(0, 4, 26), Color("b050ff"), 0.8, 14.0)
	Landmarks._keep("demonic", [[0, -12, 39], [0, 32, 12], [21, 28, 9]])

# ───────────── the Wildroar Den ─────────────
static func bone() -> Material: return SiteKit.tone("white_plaster_rough_01", 1.8, Color(1.66, 1.43, 1.35), "denbone3", 0.7, 0.0)
static func hide(i: int) -> Material: return SiteKit.tone("rough_linen", 1.4, [Color(1.0, 0.66, 0.4), Color(0.76, 0.5, 0.34), Color(1.15, 0.86, 0.56), Color(0.56, 0.42, 0.34)][i % 4], "hide%d" % (i % 4), 0.8, 0.0)
static func den_dress() -> Dictionary:
	var bark := SiteKit.tone("wood_floor_worn", 1.1, Color(0.6, 0.44, 0.3), "denbark", 0.8, 0.0); var fl := SiteKit.tone("stony_dirt_path", 2.6, Color(1.2, 1.0, 0.76), "denfl", 0.7, 0.0)
	return {_s("tile"): bark, Mats.roof(): bark, Mats.lacquer(): _wood(Color(0.98, 0.7, 0.44), "dentimber"), _s("trim"): _wood(Color(0.86, 0.56, 0.3), "dentrim"), _s("gold"): bone(), Mats.plaster(): hide(1), Mats.dark_wood(): _wood(Color(0.62, 0.46, 0.34), "dendark"), Mats.court_floor(): fl, Mats.stone(): fl,
		Mats.wall_stone(): SiteKit.tone("mossy_stone_wall", 2.6, Color(0.98, 0.86, 0.66), "den", 0.7, 0.0), _s("silk"): hide(0), _s("lattice"): Mats.glow(Color("ff9a3c"), 0.9, 1.0, false), _s("paper"): Mats.glow(Color("ffa040"), 1.1, 1.0, false), _s("wick"): Mats.glow(Color("ffb050"), 1.3, 1.0, false)}

## The skull of something that ate mountains: open jaws, room to walk in between them. +z is the way it bites.
static func beast_skull(b: SiteKit, p: Vector3, B: Basis, k: float, mat: Material, eye: Material, teeth: Material = null) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * (Vector3(x, y, z) * k)
	var ivory := teeth if teeth else mat; var rings := []; var hull := PackedVector3Array(); var pit := Mats.plain(Color("120a08"), 1.0)
	for q: Array in [[-5.2, 1.7, 4.6, 7.4], [-4.0, 3.2, 4.0, 8.9], [-1.8, 3.9, 3.7, 9.5], [0.0, 3.8, 3.7, 9.1], [1.6, 3.0, 3.7, 8.2], [3.2, 2.3, 3.6, 7.2], [5.4, 2.0, 3.4, 6.5], [7.6, 1.9, 3.2, 6.1], [9.0, 1.4, 3.1, 5.4], [9.7, 0.5, 3.4, 4.6]]:
		var l := PackedVector3Array(); for i in 14: var a := i * TAU / 14.0; var x := signf(cos(a)) * pow(absf(cos(a)), 0.7); var yy := signf(sin(a)) * pow(absf(sin(a)), 0.7); l.append(L.call(q[1] * x * (0.82 if yy > 0.5 else 1.0), lerpf(q[2], q[3], yy * 0.5 + 0.5), q[0]))
		rings.append(l); hull.append_array(l)
	b.skin(rings, mat); b._hull(hull)
	for s: float in [-1.0, 1.0]:
		b.lump(L.call(s * 2.3, 6.9, 1.6), Vector3(2.0, 1.9, 2.0) * k, 5, pit, null, 9); b.lump(L.call(s * 3.05, 6.95, 1.9), Vector3(0.9, 0.8, 0.9) * k, 6, eye, null, 7); b.lump(L.call(s * 0.55, 5.02, 8.95), Vector3(0.6, 0.6, 1.0) * k, 7, pit, null, 7)
		b.tube([L.call(s * 1.0, 8.7, 1.6), L.call(s * 2.7, 8.3, 2.5), L.call(s * 3.9, 7.2, 1.9), L.call(s * 3.9, 5.6, 0.6)], [0.3 * k, 0.5 * k, 0.45 * k, 0.4 * k], mat, 7)   # brow and cheek
		b.tube([L.call(s * 2.6, 8.4, -2.6), L.call(s * 4.6, 9.8, -3.4), L.call(s * 6.2, 11.6, -2.6), L.call(s * 6.6, 13.6, -0.6), L.call(s * 5.9, 14.8, 1.6)], [0.95 * k, 0.8 * k, 0.58 * k, 0.34 * k, 0.04 * k], ivory, 9)
		b.tube([L.call(s * 3.3, 6.6, -3.0), L.call(s * 5.0, 6.8, -4.0), L.call(s * 6.4, 7.8, -4.4)], [0.5 * k, 0.32 * k, 0.03 * k], ivory, 7)
		for i in 7: var z := 2.6 + i * 0.95; b.tube([L.call(s * lerpf(2.2, 1.5, i / 6.0), 3.9, z), L.call(s * lerpf(2.25, 1.55, i / 6.0), 3.3, z), L.call(s * lerpf(2.1, 1.4, i / 6.0), 2.7 - 0.3 * (i % 2), z + 0.15)], [0.34 * k, 0.26 * k, 0.02 * k], ivory, 6)
		b.tube([L.call(s * 1.35, 3.8, 8.6), L.call(s * 1.5, 2.4, 9.0), L.call(s * 1.35, 0.9, 8.5)], [0.52 * k, 0.4 * k, 0.03 * k], ivory, 8)
		Grounds._limb(b, [L.call(s * 3.9, 4.8, -2.4), L.call(s * 4.3, 1.4, -1.8), L.call(s * 4.1, 0.1, 1.4), L.call(s * 3.4, -0.1, 6.4), L.call(s * 2.9, 0.1, 10.0)], [0.6 * k, 0.85 * k, 0.8 * k, 0.6 * k, 0.34 * k], mat, 9)
		for i in 6: var z := 2.4 + i * 1.35; b.tube([L.call(s * lerpf(3.95, 3.05, i / 5.0), 0.3, z), L.call(s * lerpf(3.8, 2.85, i / 5.0), 1.5 + 0.4 * (i % 2), z + 0.1)], [0.34 * k, 0.02 * k], ivory, 6)

static func _tent(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, r: float, seed: int) -> void:
	var B := Basis(Vector3.UP, yaw); var h := r * 1.55; var pole := Mats.dark_wood(); b.turn(p, [[-0.2, r], [h * 0.3, r * 0.82], [h * 0.62, r * 0.46], [h * 0.92, r * 0.13]], hide(seed), 9, B, 1.0, 0.2); b.turn(p, [[0.0, r * 1.05], [0.35, r * 1.01]], hide(seed + 1), 9, B, 1.0, 0.2); b.turn(p, [[h * 0.44, r * 0.68], [h * 0.52, r * 0.6]], hide(seed + 2), 9, B, 1.0, 0.2)
	for i in 6: var e := _dir(i * TAU / 6.0 + 0.3); b.beam(p + e * r * 0.2 + Vector3(0, h * 0.86, 0), p - e * r * 0.22 + Vector3(0, h * 1.2, 0), 0.1, pole)
	var f := p + B * Vector3(0, 0, r * 0.86); b.box(Vector3(r * 0.5, r * 0.78, 0.12), f + Vector3(0, r * 0.36, 0), Mats.glow(Color("d0641e"), 0.55, 1.0, false), yaw, false, -0.3)
	for s: float in [-1.0, 1.0]: b.beam(f + B * Vector3(s * r * 0.32, 0, 0.2), f + B * Vector3(s * r * 0.08, r * 0.95, -r * 0.2), 0.13, pole); b.box(Vector3(r * 0.24, r * 0.74, 0.1), f + B * Vector3(s * r * 0.34, r * 0.34, 0.1), hide(seed + 1), yaw + s * 0.7, false, -0.24)
	d.skull(f + B * Vector3(0, r * 0.86, -r * 0.12), 0.7 + r * 0.1, yaw, bone(), Mats.plain(Color("1a0c0c"), 1.0)); Landmarks.post(b, p, r * 0.78, h * 0.6)
	for i in 5: b.lump(p + _dir(i * 1.3 + yaw) * (r + 0.25), Vector3(0.6, 0.45, 0.5), seed * 9 + i, Mats.wall_stone(), null, 6)

static func _totem(b: SiteKit, p: Vector3, yaw: float, h: float, seed: int) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := _wood(Color(0.84, 0.6, 0.4), "totem"); var paint := [Mats.plain(Color("8a2e1c"), 1.0, 0.0, "ochre"), Mats.plain(Color("c8b48a"), 1.0, 0.0, "chalk"), Mats.plain(Color("2e2a26"), 1.0, 0.0, "soot")]; b.turn(p, [[-0.4, 0.62], [h, 0.5]], wood, 9); Landmarks.post(b, p, 0.62, h)
	for i in 3:
		var o := p + Vector3(0, h * (0.14 + i * 0.29), 0); var L := func(x: float, y: float, z: float) -> Vector3: return o + B * Vector3(x, y, z)
		b.box(Vector3(1.24, 0.9, 1.0), L.call(0, 0.55, 0.12), wood, yaw, false); b.box(Vector3(1.0, 0.26, 0.44), L.call(0, 0.24, 0.62), paint[(i + seed) % 3], yaw, false); b.box(Vector3(0.5, 0.34, 0.6), L.call(0, 0.6, 0.66), wood, yaw, false); b.box(Vector3(1.3, 0.16, 0.3), L.call(0, 1.02, 0.56), paint[(i + seed + 1) % 3], yaw, false)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(0.26, 0.2, 0.1), L.call(s * 0.36, 0.78, 0.64), Mats.glow(Color("ff9a30"), 1.2, 1.0, false), yaw, false); b.tube([L.call(s * 0.42, 0.26, 0.8), L.call(s * 0.46, -0.16, 0.84)], [0.1, 0.01], bone(), 5)
			if i < 2: b.tube([L.call(s * 0.5, 0.9, 0), L.call(s * 0.86, 1.3, 0), L.call(s * 0.8, 1.7, 0.1)], [0.2, 0.14, 0.02], bone() if i else wood, 6)
			else: for j in 4: b.beam(L.call(s * 0.4, 0.7, -0.1), L.call(s * (2.3 - j * 0.3), 1.5 - j * 0.42, -0.2), 0.34, paint[j % 3], 0.07, 0.35)

static func _lodge(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, hw: float, hd: float, h: float, word := "") -> void:
	var B := Basis(Vector3.UP, yaw); var logs := _wood(Color(0.8, 0.58, 0.4), "lodgelog"); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	b.box(Vector3(hw * 2.0, h + 0.4, hd * 2.0), L.call(0, h * 0.5 - 0.1, 0), Mats.dark_wood(), yaw); var X := B * Basis(Vector3.BACK, PI * 0.5); var Z := B * Basis(Vector3.RIGHT, PI * 0.5); var n := int(h / 0.5)
	for i in n:   # squared off by nobody: whole trunks, notched at the corners
		var y := (i + 0.5) * h / n
		for s: float in [-1.0, 1.0]: b.turn(L.call(hw + 0.6, y, s * hd), [[0.0, 0.29], [hw * 2.0 + 1.2, 0.29]], logs, 6, X); b.turn(L.call(s * hw, y + 0.12, -hd - 0.6), [[0.0, 0.28], [hd * 2.0 + 1.2, 0.28]], logs, 6, Z)
	b.box(Vector3(1.9, 2.7, 0.3), L.call(0, 1.3, hd + 0.3), Mats.dark_wood(), yaw, false); b.box(Vector3(0.16, 2.4, 0.34), L.call(0, 1.3, hd + 0.32), Mats.glow(Color("ff8a30"), 0.9, 1.0, false), yaw, false)
	for s: float in [-1.0, 1.0]: b.lattice(L.call(s * hw * 0.58, h * 0.32, hd + 0.3), yaw, hw * 0.4, h * 0.34, Mats.glow(Color("ff9a3c"), 0.85, 1.0, false), 3, 2); b.beam(L.call(s * 1.15, -0.2, hd + 0.5), L.call(s * 1.15, 3.1, hd + 0.5), 0.3, logs)
	b.beam(L.call(-1.6, 3.0, hd + 0.5), L.call(1.6, 3.0, hd + 0.5), 0.34, logs); b.roof(L.call(0, h, 0), yaw, hw + 1.7, hd + 1.7, hd * 0.85, 0.72)
	for s: float in [-1.0, 1.0]: for e: float in [-1.0, 1.0]: b.tube([L.call(s * hw * 0.74, h + hd * 0.72, 0), L.call(s * (hw * 0.86), h + hd * 1.0, e * 0.4), L.call(s * (hw * 0.96), h + hd * 1.4, e * 0.9)], [0.22, 0.18, 0.03], bone(), 6)
	d.lantern(L.call(2.0, 2.9, hd + 0.8), yaw, 0.9)
	if word != "": b.box(Vector3(3.0, 1.0, 0.16), L.call(0, 3.75, hd + 0.62), Mats.dark_wood(), yaw, false); Grounds._text(b, L.call(0, 3.75, hd + 0.72), B, word, Color("e0b060"), 0.85)

## You come in through the ribs of the last thing that thought it was the strongest here. No walls inside, only a fire, and
## how close to it your tent may stand. At the back, in the mouth of an older skull, sleeps Old Hu.
static func _wildroar(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var yaw := B.get_euler().y; b.recolor = den_dress(); d.recolor = b.recolor; var ivory := bone(); var stone := Landmarks.rock(Color(1.04, 0.92, 0.76), "denrock", 0.45); var green := Landmarks.moss(); var amber := Mats.glow(Color("ffa030"), 2.0, 1.0, false); var rng := RandomNumberGenerator.new(); rng.seed = 8; var rope := Grounds._rope()
	for i in 8:   # the ribs, and the spine above them
		var z := 49.0 - i * 3.2; var k := 0.78 + 0.26 * sin(PI * (i + 0.5) / 8.0); var tilt := 1.1 * k
		for s: float in [-1.0, 1.0]: Grounds._limb(b, [L.call(s * 4.4 * k, -0.5, z + tilt), L.call(s * 6.2 * k, 2.8 * k, z + tilt * 0.6), L.call(s * 5.9 * k, 6.2 * k, z + 0.2), L.call(s * 3.4 * k, 8.8 * k, z - 0.2), L.call(s * 0.4, 9.5 * k, z - 0.4)], [0.1, 0.36, 0.42, 0.42, 0.44], ivory, 7)
		b.lump(L.call(0, 9.7 * k, z - 0.4), Vector3(1.7, 1.5, 2.1), 30 + i, ivory, null, 8); b.tube([L.call(0, 10.0 * k, z - 0.4), L.call(0, 11.2 * k, z - 0.9), L.call(0, 12.1 * k, z - 1.7)], [0.42, 0.28, 0.03], ivory, 6)
		if i < 7: var k1 := 0.78 + 0.26 * sin(PI * (i + 1.5) / 8.0); b.tube([L.call(0, 9.6 * k, z - 0.6), L.call(0, 9.6 * k1, z - 3.4)], [0.5, 0.5], ivory, 7)
		if i % 2 == 1: var h := L.call(0, 9.0 * k, z - 0.4) as Vector3; b.beam(h, h - Vector3(0, 2.0, 0), 0.06, rope); d.fire_bowl(h - Vector3(0, 3.1, 0), Color("ff9a30"), 0.6, false)
	for s: float in [-1.0, 1.0]: d.fire_bowl(L.call(s * 7.6, 0, 49.5), Color("ff9a30"), 1.35, s > 0.0); _totem(b, L.call(s * 9.6, 0, 46.0), yaw - s * 0.3, 7.2, int(s) + 1)
	b.lane(L.call(0, 0.05, 47), L.call(0, 0.05, 11), 5.0, Mats.stone(), Mats.stone())
	# the fire all the tents look at
	var fp := L.call(0, 0, 5.0) as Vector3; b.ring(fp + Vector3(0, 0.05, 0), 0.0, 8.0, Mats.stone(), 0.1, 32); for i in 14: b.lump(fp + _dir(i * TAU / 14.0) * 2.7 + Vector3(0, 0.1, 0), Vector3(1.1, 0.9, 0.9), 50 + i, stone, null, 7)
	for i in 9: var a := i * TAU / 9.0; b.beam(fp + _dir(a) * 1.7, fp + _dir(a + 2.7) * 0.3 + Vector3(0, 2.6, 0), 0.34, Mats.dark_wood())
	for q: Array in [[0, 0, 3.6], [0.8, 0.3, 2.4], [-0.7, -0.4, 2.6], [0.1, 0.9, 2.0]]: d.fire(fp + Vector3(q[0], 0.3, q[1]), q[2], Color("ff9a30"), 1.4)
	b.lamp(fp + Vector3(0, 3.0, 0), Color("ff9a40"), 1.0, 26.0); Landmarks.post(b, fp, 2.4, 2.0); w._smoke(fp + Vector3(0, 3.4, 0))
	for i in 6: var a := 0.5 + i * TAU / 6.0; var p := fp + _dir(a) * 5.6; b.turn(p - _dir(a + PI * 0.5) * 1.2 + Vector3(0, 0.26, 0), [[0.0, 0.3], [2.4, 0.3]], Mats.dark_wood(), 8, Basis(Quaternion(Vector3.UP, _dir(a + PI * 0.5))))
	# the den: a hill of boulders with a face
	for q: Array in [[0, -48, 14, 22], [-16, -42, 9.5, 15], [16, -43, 10, 16], [-28, -38, 6.5, 9], [28, -39, 6.5, 8.5]]: Landmarks.outcrop(b, at("beast", q[0], q[1], -2.0), q[2], q[3], int(q[0]) + 70, stone, green)
	beast_skull(b, L.call(0, 0, -32.0), B, 1.34, ivory, amber); b.box(Vector3(9.0, 6.0, 1.0), L.call(0, 2.6, -37.6), Mats.plain(Color("0e0806"), 1.0), yaw); d.fire(L.call(-2.4, 0.1, -35.6), 1.3, Color("ff7a20"), 1.0); d.fire(L.call(2.6, 0.1, -36.0), 1.0, Color("ff7a20"), 0.8); b.lamp(L.call(0, 2.4, -30.5), Color("ff7a28"), 0.95, 14.0)
	# where the strongest sits
	b.turn(L.call(0, 0, -10.4), [[-0.4, 6.1], [0.5, 5.7], [0.62, 5.3], [1.12, 4.9], [1.22, 4.6]], stone, 13); b.ring(L.call(0, 1.24, -10.4), 0.0, 4.4, hide(3), 0.05, 13); Landmarks.post(b, L.call(0, -0.4, -10.4), 4.75, 1.62); Landmarks.stair(b, L.call(0, 0.03, -2.4), L.call(0, 1.22, -5.66), 3.6, Mats.wall_stone(), 1.0)
	var th := L.call(0, 1.22, -13.2) as Vector3; b.box(Vector3(2.2, 0.8, 1.5), th + Vector3(0, 0.4, 0), Mats.wall_stone(), yaw); b.box(Vector3(2.4, 0.2, 1.7), th + Vector3(0, 0.88, 0), hide(2), yaw, false); b.skull(th + B * Vector3(0, 2.1, -0.7), 1.5, yaw, ivory, amber)
	for i in 7: var a := lerpf(0.25, PI - 0.25, i / 6.0); b.tube([th + B * Vector3(cos(a) * 0.9, 0.8, -0.6), th + B * Vector3(cos(a) * 1.7, 0.9 + sin(a) * 1.5, -0.8), th + B * Vector3(cos(a) * 2.3, 1.1 + sin(a) * 3.0, -0.4)], [0.2, 0.16, 0.02], ivory, 6)
	# rank by rank round the fire
	for q: Array in [[-15.5, -15.0, 3.6], [15.5, -16.0, 3.6], [32.0, -7.0, 3.1], [-34.0, -12.0, 3.0], [33.0, 23.0, 2.7], [-31.0, 17.0, 2.9], [-17.0, 27.0, 2.6], [15.5, 30.0, 2.5], [-36.0, 3.0, 2.6]]: var p := L.call(q[0], 0, q[1]) as Vector3; var to := fp - p; _tent(b, d, p, atan2(to.x, to.z), q[2], int(absf(q[0])))
	_lodge(b, d, L.call(-26.0, 0, -24.0), yaw + 0.75, 5.0, 3.4, 3.4, "酒"); _lodge(b, d, L.call(27.0, 0, -23.0), yaw - 0.75, 5.0, 3.4, 3.4, "肉")
	for q: Array in [[-10.5, -20.5, 0.35], [10.5, -20.5, -0.35], [-13.0, 14.5, 0.9], [13.5, 20.5, -0.9]]: _totem(b, L.call(q[0], 0, q[1]), yaw + q[2], 6.0, int(absf(q[1])))
	for q: Array in [[-24.0, 11.0, 0.8], [24.0, -3.0, -0.8], [-10.0, 33.0, 0.4]]:   # hides stretched to dry
		var p := L.call(q[0], 0, q[1]) as Vector3; var S := Basis(Vector3.UP, yaw + q[2])
		for x: float in [-1.7, 0.0, 1.7]: b.beam(p + S * Vector3(x, -0.2, 0), p + S * Vector3(x, 2.7, 0), 0.14, Mats.dark_wood())
		for y: float in [0.5, 2.55]: b.beam(p + S * Vector3(-1.9, y, 0), p + S * Vector3(1.9, y, 0), 0.11, Mats.dark_wood())
		for x: float in [-0.85, 0.85]: b.turn(p + S * Vector3(x, 1.55, 0.04), [[-0.02, 0.66], [0.02, 0.66]], hide(int(absf(q[0]) + x)), 7, S * Basis(Vector3.RIGHT, PI * 0.5), 1.3)
		Landmarks.solid(b, Vector3(3.8, 2.6, 0.4), Transform3D(S, p + Vector3(0, 1.3, 0)))
	for i in 34:   # a boundary, not a wall: stakes leaning out, boulders, old bones
		var a := i * TAU / 34.0; var e := B * _dir(a); if absf(angle_difference(a, PI * 0.5)) < 0.26 or absf(angle_difference(a, -PI * 0.5)) < 0.75: continue
		var r := 44.0 + 1.6 * sin(i * 2.3); var g: Vector3 = at("beast", cos(a) * r, sin(a) * r)
		if i % 4 == 3: b.lump(g + Vector3(0, 0.5, 0), Vector3(3.4, 2.8, 2.8), 200 + i, stone, green, 9, true)
		else: for j in 5: var o := g + (B * _dir(a + PI * 0.5)) * (j - 2) * 1.25; var tall := rng.randf_range(2.6, 3.8); b.turn(o, [[-0.6, 0.2], [tall * 0.78, 0.17], [tall, 0.01]], Mats.dark_wood(), 6, Basis(Quaternion(Vector3.UP, (Vector3.UP + e * rng.randf_range(0.25, 0.5)).normalized())))
	for i in 12: d.skull(L.call(rng.randf_range(-30, 30), -0.05, rng.randf_range(12, 34)), rng.randf_range(0.4, 0.8), i * 1.7, ivory, Mats.plain(Color("1a0c0c"), 1.0))
	Landmarks._keep("beast", [[0, 0, 22], [0, -26, 26], [-26, 0, 22], [26, 0, 22], [0, 33, 20]])

# ───────────── Iron Fang Hall ─────────────
static func iron_dress() -> Dictionary:
	var tile := SiteKit.tone("grey_roof_tiles", 2.4, Color(0.6, 0.56, 0.54), "ironroof", 0.8, 0.0); var fl := SiteKit.tone("stony_dirt_path", 2.8, Color(0.86, 0.76, 0.64), "ironfl", 0.8, 0.0); var bolt := SiteKit.tone("monastery_stone_floor", 0.9, Color(0.5, 0.46, 0.44), "ironbolt", 0.7, 0.0)
	return {_s("tile"): tile, Mats.roof(): tile, Mats.lacquer(): _wood(Color(0.52, 0.5, 0.45), "irontimber2"), _s("trim"): bolt, _s("gold"): bolt, _s("bronze"): bolt, Mats.plaster(): _wood(Color(0.62, 0.6, 0.52), "ironboard2"), Mats.dark_wood(): _wood(Color(0.44, 0.43, 0.4), "irondark2"), Mats.court_floor(): fl, Mats.stone(): fl,
		Mats.wall_stone(): SiteKit.tone("mossy_stone_wall", 2.6, Color(0.72, 0.66, 0.6), "iron", 0.8, 0.0), _s("silk"): Mats.cloth(Color("8a4a1c"), "ironsilk"), _s("lattice"): Mats.glow(Color("ff8a38"), 0.9, 1.0, false), _s("paper"): Mats.glow(Color("ffa040"), 1.1, 1.0, false), _s("wick"): Mats.glow(Color("ffb050"), 1.3, 1.0, false)}

## Whole trunks set side by side, sharpened, bound with two bands of iron.
static func _palisade(b: SiteKit, a: Vector3, z: Vector3, h: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var L := a.distance_to(z); var n := roundi(L / 0.82); var log := _wood(Color(0.68, 0.66, 0.56), "stockade2"); var iron := _s("trim"); var dir := (z - a) / L; var out := Vector3.UP.cross(dir)
	for i in n + 1:
		var p := a.lerp(z, float(i) / n); p.y = Terrain.h(p.x, p.z); var t := h + rng.randf_range(-0.3, 0.5); b.turn(p, [[-1.2, 0.46], [t, 0.42], [t + 0.9, 0.03]], log, 7, Basis.IDENTITY, 1.0, rng.randf())
	for y: float in [1.3, h - 0.7]:
		for s: float in [-0.45, 0.45]: b.beam(a + Vector3(0, y, 0) + out * s, z + Vector3(0, y, 0) + out * s, 0.1, iron, 0.4)
	for i in int(L / 8.0): var p := a + dir * (4.0 + i * 8.0); b.tube([p + out * -0.3 + Vector3(0, h - 0.4, 0), p + out * -1.4 + Vector3(0, h + 0.1, 0), p + out * -2.1 + Vector3(0, h + 1.4, 0)], [0.26, 0.2, 0.02], bone(), 6)
	Landmarks.solid(b, Vector3(0.9, h + 3.0, L), Transform3D(Basis(out, Vector3.UP, dir), (a + z) * 0.5 + Vector3(0, h * 0.5 - 0.6, 0)))

static func _watchtower(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, h := 9.0) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := Mats.dark_wood(); var iron := _s("trim"); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]: b.beam(L.call(x * 2.7, -1.5, z * 2.7), L.call(x * 1.9, h + 3.0, z * 1.9), 0.5, wood); b.box(Vector3(0.7, 0.5, 0.7), L.call(x * 2.42, 1.6, z * 2.42), iron, yaw, false)
	for i in 3:   # cross braces
		var y0 := 0.8 + i * (h - 1.2) / 3.0; var y1 := 0.8 + (i + 1) * (h - 1.2) / 3.0; var r0 := lerpf(2.7, 1.9, y0 / (h + 3.0)); var r1 := lerpf(2.7, 1.9, y1 / (h + 3.0))
		for q in 4: var S := B * Basis(Vector3.UP, q * PI * 0.5); b.beam(p + S * Vector3(-r0, y0, r0), p + S * Vector3(r1, y1, r1), 0.2, wood); b.beam(p + S * Vector3(r0, y0, r0), p + S * Vector3(-r1, y1, r1), 0.2, wood)
	b.box(Vector3(5.4, 0.35, 5.4), L.call(0, h, 0), wood, yaw); for q in 4: var S := B * Basis(Vector3.UP, q * PI * 0.5); b.box(Vector3(5.2, 1.0, 0.16), p + S * Vector3(0, h + 0.65, 2.6), Mats.plaster(), yaw + q * PI * 0.5); for x: float in [-1.5, 0.0, 1.5]: b.turn(p + S * Vector3(x, h + 0.65, 2.72), [[0.0, 0.5], [0.1, 0.46], [0.2, 0.14]], iron, 9, S * Basis(Vector3.RIGHT, PI * 0.5))
	b.roof(L.call(0, h + 3.0, 0), yaw, 3.7, 3.7, 2.2, 0.1); d.fire_bowl(L.call(0, h + 0.15, 0), Color("ffa040"), 0.95, false); b.glow_at(L.call(0, h + 1.8, 0), Color("ff9a38"), 3.4); Landmarks.solid(b, Vector3(5.0, h, 5.0), Transform3D(B, L.call(0, h * 0.5 - 0.2, 0)))
	d.standard(L.call(2.9, 0, 2.9), yaw, 1.5)

static func _cage(b: SiteKit, p: Vector3, yaw: float, s: float, seed: int, full: bool) -> void:
	var B := Basis(Vector3.UP, yaw); var iron := _s("iron"); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z) * s
	b.box(Vector3(3.6, 0.3, 3.0) * s, L.call(0, 0.1, 0), _s("trim"), yaw, false); b.box(Vector3(3.7, 0.2, 3.1) * s, L.call(0, 2.9, 0), _s("trim"), yaw, false); Landmarks.solid(b, Vector3(3.6, 3.0, 3.0) * s, Transform3D(B, L.call(0, 1.5, 0)))
	for i in 8: for z: float in [-1.45, 1.45]: b.beam(L.call(-1.75 + i * 0.5, 0.2, z), L.call(-1.75 + i * 0.5, 2.9, z), 0.09 * s, iron)
	for i in 5: for x: float in [-1.75, 1.75]: b.beam(L.call(x, 0.2, -0.95 + i * 0.48), L.call(x, 2.9, -0.95 + i * 0.48), 0.09 * s, iron)
	for x: float in [-1.0, 0.0, 1.0]: b.tube([L.call(x * 1.5, 2.95, 1.3), L.call(x * 1.6, 3.4, 1.4), L.call(x * 1.8, 3.8, 1.2)], [0.13 * s, 0.09 * s, 0.01], bone(), 5)
	if not full: return
	var fur := SiteKit.tone("rough_linen", 0.7, [Color(1.0, 0.66, 0.42), Color(0.9, 0.84, 0.76), Color(1.3, 0.8, 0.4)][seed % 3], "fur%d" % (seed % 3), 0.7, 0.0); var eye := Mats.glow(Color("ffb030"), 1.8, 1.0, false)
	b.tube([L.call(-1.2, 0.7, -0.3), L.call(-0.7, 0.95, -0.2), L.call(0.1, 1.05, 0.0), L.call(0.7, 1.2, 0.3), L.call(1.0, 1.05, 0.7)], [0.3 * s, 0.62 * s, 0.66 * s, 0.6 * s, 0.4 * s], fur, 9); b.lump(L.call(0.95, 1.15, 0.85), Vector3(0.8, 0.7, 0.8) * s, seed, fur, null, 8); b.lump(L.call(1.0, 0.95, 1.2), Vector3(0.4, 0.34, 0.5) * s, seed + 1, fur, null, 7)
	for x: float in [-1.0, 1.0]: b.lump(L.call(0.97 + x * 0.17, 1.26, 1.2), Vector3(0.13, 0.1, 0.1) * s, 3, eye, null, 5); b.lump(L.call(0.95 + x * 0.3, 1.55, 0.8), Vector3(0.2, 0.34, 0.14) * s, 4, fur, null, 5); b.tube([L.call(0.6 + x * 0.4, 0.8, 0.5), L.call(0.7 + x * 0.42, 0.2, 0.9)], [0.2 * s, 0.14 * s], fur, 6)
	b.glow_at(L.call(1.0, 1.2, 1.35), Color("ffb030"), 0.5)

## A fort with a grudge: trunks and iron, four towers, one gate with teeth in it. Inside, a pit to fight beasts in, the cages
## they wait in, a forge that never cools and the longhouse where the brothers hang what they have killed.
static func _iron(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var yaw := B.get_euler().y; b.recolor = iron_dress(); d.recolor = b.recolor; var iron := _s("trim"); var black := _s("iron"); var wood := Mats.dark_wood(); var ivory := bone(); var stone := Mats.wall_stone(); var log := _wood(Color(0.68, 0.66, 0.56), "stockade2"); var ember := Mats.glow(Color("ff7a20"), 1.8, 1.0, false); var amber := Mats.glow(Color("ffa030"), 1.8, 1.0, false)
	var X := 34.0; var Z0 := -32.0; var Z1 := 37.0; var H := 5.4
	for s: float in [-1.0, 1.0]:
		_palisade(b, L.call(s * X, 0, Z1), L.call(s * 7.0, 0, Z1), H, 3 + int(s)) if s < 0.0 else _palisade(b, L.call(7.0, 0, Z1), L.call(X, 0, Z1), H, 5)
		if s < 0.0: _palisade(b, L.call(-X, 0, Z0), L.call(-X, 0, Z1), H, 7)
		else: _palisade(b, L.call(X, 0, Z1), L.call(X, 0, Z0), H, 8)
		_watchtower(b, d, at("fang", s * X, Z1), yaw); _watchtower(b, d, at("fang", s * X, Z0), yaw)
		# the gate: two log bastions, doors folded back, tusks as long as a horse
		var g := L.call(s * 5.6, 0, Z1) as Vector3; b.box(Vector3(3.4, 9.0, 4.2), g + Vector3(0, 3.7, 0), log, yaw); for y: float in [1.4, 4.2, 7.0]: b.box(Vector3(3.6, 0.45, 4.4), g + Vector3(0, y, 0), iron, yaw, false)
		for x in 2: for y in 3: b.turn(g + B * Vector3(-0.8 + x * 1.6, 2.6 + y * 2.0, 2.15), [[0.0, 0.42], [0.2, 0.36], [0.75, 0.02]], iron, 8, B * Basis(Vector3.RIGHT, PI * 0.5))
		b.box(Vector3(0.3, 4.6, 3.5), L.call(s * 3.75, 2.3, Z1 - 3.6), wood, yaw); for y: float in [1.0, 2.4, 3.8]: b.box(Vector3(0.4, 0.3, 3.6), L.call(s * 3.72, y, Z1 - 3.6), iron, yaw, false)
		Grounds._limb(b, [L.call(s * 6.4, -0.4, Z1 + 3.4), L.call(s * 7.6, 3.0, Z1 + 4.4), L.call(s * 7.0, 6.4, Z1 + 5.0), L.call(s * 4.2, 9.0, Z1 + 4.6)], [0.85, 0.75, 0.5, 0.04], ivory, 10); b.turn(L.call(s * 6.6, 0.4, Z1 + 3.6), [[0.0, 1.05], [0.6, 1.0]], iron, 10)
		d.fire_bowl(L.call(s * 9.6, 0, Z1 + 3.4), Color("ffa040"), 1.4, s > 0.0); d.standard(L.call(s * 3.0, 0, Z1 + 8.0), yaw, 1.5)
	b.box(Vector3(14.8, 0.6, 4.8), L.call(0, 7.6, Z1), wood, yaw); b.box(Vector3(14.6, 1.1, 0.24), L.call(0, 8.4, Z1 + 2.2), log, yaw, false); b.roof(L.call(0, 10.8, Z1), yaw, 8.6, 3.6, 2.6, 0.74); for x: float in [-6.6, -2.2, 2.2, 6.6]: for z: float in [-1.7, 1.7]: b.beam(L.call(x, 7.6, Z1 + z), L.call(x, 10.9, Z1 + z), 0.34, wood)
	for i in 9: b.beam(L.call(-3.4 + i * 0.85, 7.4, Z1 + 0.9), L.call(-3.4 + i * 0.85, 5.0 - 0.3 * (i % 2), Z1 + 0.9), 0.16, black, -1.0, 0.35); b.beam(L.call(-3.8, 6.4, Z1 + 0.9), L.call(3.8, 6.4, Z1 + 0.9), 0.14, black)
	b.box(Vector3(5.0, 1.5, 0.3), L.call(0, 9.3, Z1 + 2.5), wood, yaw, false); Grounds._text(b, L.call(0, 9.3, Z1 + 2.68), B, "铁牙", Color("e0a850"), 1.35)
	_palisade(b, L.call(X, 0, Z0), L.call(-X, 0, Z0), H, 9)
	b.lane(L.call(0, 0.05, Z1 + 8), L.call(0, 0.05, 18.4), 5.6, Mats.stone(), Mats.stone())
	# the longhouse of trophies
	var hp := L.call(0, 0, -22.0) as Vector3; _stage(b, hp + Vector3(0, 0.9, 0), yaw, 13.6, 7.0, 1.6, stone, Mats.stone()); Landmarks.stair(b, L.call(0, 0.03, -13.2), L.call(0, 0.9, -15.02), 7.0, stone, 0.0)
	b.box(Vector3(22.4, 5.6, 9.4), hp + Vector3(0, 3.6, 0) - B.z * 0.9, log, yaw)
	for i in 9: var x := -11.2 + i * 2.8; b.turn(hp + B * Vector3(x, 0.9, 4.0), [[0.0, 0.42], [5.4, 0.34]], wood, 8); b.box(Vector3(0.9, 0.34, 0.9), hp + B * Vector3(x, 1.1, 4.0), iron, yaw, false); if i in [0, 1, 2, 6, 7, 8]: Landmarks.post(b, hp + B * Vector3(x, 0.9, 4.0), 0.4, 5.0)
	for i in 8:
		var x := -9.8 + i * 2.8; if absf(x) < 2.0: continue
		b.lattice(hp + B * Vector3(x, 2.5, 3.86), yaw, 1.3, 1.3, Mats.glow(Color("ff8a38"), 0.9, 1.0, false), 3, 2)
		b.turn(hp + B * Vector3(x, 5.3, 3.9), [[0.0, 0.86], [0.14, 0.8], [0.3, 0.3], [0.46, 0.06]], iron if i % 2 else _wood(Color(1.1, 0.5, 0.3), "shield"), 11, B * Basis(Vector3.RIGHT, PI * 0.5))   # the shields of the beaten
	b.box(Vector3(4.2, 4.4, 0.3), hp + B * Vector3(0, 3.1, 3.9), wood, yaw, false); b.box(Vector3(0.24, 4.0, 0.36), hp + B * Vector3(0, 3.0, 3.92), Mats.glow(Color("ff8a38"), 0.9, 1.0, false), yaw, false); for y: float in [1.8, 3.2, 4.6]: b.box(Vector3(4.3, 0.24, 0.4), hp + B * Vector3(0, y, 3.92), iron, yaw, false)
	b.roof(hp + Vector3(0, 6.3, 0) - B.z * 0.4, yaw, 14.4, 7.4, 5.2, 0.8); beast_skull(b, hp + B * Vector3(0, 4.4, 5.0), B, 0.46, ivory, amber)
	for s: float in [-1.0, 1.0]: for i in 4: b.tube([hp + B * Vector3(s * (5.0 + i * 2.2), 11.3 - 0.1 * i, -0.4), hp + B * Vector3(s * (5.6 + i * 2.2), 12.6, -0.2), hp + B * Vector3(s * (5.4 + i * 2.2), 13.9, 0.6)], [0.4, 0.28, 0.03], ivory, 7)
	# the forge
	var fg := L.call(-24.5, 0, -12.5) as Vector3; var F := Basis(Vector3.UP, yaw + PI * 0.5); b.ring(fg + Vector3(0, 0.05, 0), 0.0, 6.2, Mats.stone(), 0.1, 20)
	for x: float in [-1.0, 0.0, 1.0]: for z: float in [-1.0, 1.0]: b.beam(fg + F * Vector3(x * 4.6, -0.3, z * 3.2), fg + F * Vector3(x * 4.6, 4.3, z * 3.2), 0.4, wood); Landmarks.post(b, fg + F * Vector3(x * 4.6, 0, z * 3.2), 0.3, 4.0)
	b.roof(fg + Vector3(0, 4.2, 0), yaw + PI * 0.5, 6.2, 4.7, 2.4, 0.7); var hr := fg + F * Vector3(0, 0, -2.4); b.box(Vector3(4.4, 1.3, 2.4), hr + Vector3(0, 0.6, 0), stone, yaw + PI * 0.5); b.box(Vector3(3.0, 0.3, 1.6), hr + Vector3(0, 1.3, 0), ember, yaw + PI * 0.5, false); b.turn(hr - F.z * 0.9, [[0.0, 1.9], [2.4, 1.6], [4.0, 1.0], [9.6, 0.8], [9.7, 1.0], [10.2, 0.95]], stone, 8); Landmarks.post(b, hr - F.z * 0.9, 1.6, 8.0)
	for i in 3: d.fire(hr + F * Vector3(-0.9 + i * 0.9, 1.3, 0.1), 1.0 + 0.3 * (i % 2), Color("ff8a28"), 0.9)
	b.lamp(fg + Vector3(0, 2.4, 0), Color("ff8030"), 1.0, 13.0); w._smoke(hr - F.z * 0.9 + Vector3(0, 10.4, 0))
	for x: float in [-2.2, 1.8]: var an := fg + F * Vector3(x, 0, 0.6); b.turn(an, [[0.0, 0.5], [0.7, 0.44]], wood, 9); b.box(Vector3(1.0, 0.3, 0.44), an + Vector3(0, 0.85, 0), black, yaw + PI * 0.5, false); b.turn(an + F * Vector3(0.5, 0.88, 0), [[0.0, 0.14], [0.5, 0.01]], black, 7, F * Basis(Vector3.BACK, -PI * 0.5)); Landmarks.post(b, an, 0.5, 1.0)
	for i in 6: b.beam(fg + F * Vector3(-4.2 + i * 0.55, 3.3, 3.2), fg + F * Vector3(-4.2 + i * 0.55, 1.7, 3.2), 0.16, _s("steel"), 0.05, 0.4)
	b.box(Vector3(2.6, 0.8, 1.0), fg + F * Vector3(3.2, 0.4, 1.8), wood, yaw + PI * 0.5); b.box(Vector3(2.3, 0.06, 0.7), fg + F * Vector3(3.2, 0.8, 1.8), Grounds._water(Color("2a4a50")), yaw + PI * 0.5, false)
	# the cages
	for q: Array in [[27.0, -20.0, -0.9, 1.25, 0, true], [28.6, -11.5, -1.35, 1.1, 1, true], [29.4, 3.0, -1.6, 1.0, 2, true], [23.0, -26.0, -0.3, 0.9, 4, false]]: _cage(b, L.call(q[0], 0, q[1]), yaw + q[2], q[3], q[4], q[5])
	# barracks, racks, straw men, drums
	for q: Array in [[-25.0, 9.0, 1.4], [-25.5, 24.0, 1.7], [26.0, 23.5, -1.6]]: _lodge(b, d, L.call(q[0], 0, q[1]), yaw + q[2], 4.6, 3.2, 3.2)
	for q: Array in [[-13.5, 24.0, 0.5], [14.0, 25.5, -0.5], [-14.5, -9.0, 0.9]]: b.stamp("sword_rack", L.call(q[0], 0.0, q[1]), yaw + q[2], Vector3.ONE * 1.25)
	for q: Array in [[17.0, 17.0], [20.0, 13.5], [-17.5, 16.5]]: w._dummy(L.call(q[0], 0.0, q[1]), yaw + PI)
	for s: float in [-1.0, 1.0]: d.fire_bowl(L.call(s * 8.2, 0, -12.6), Color("ffa040"), 1.3, s < 0.0); Grounds._drum(b, L.call(s * 11.6, 0.9, -16.6), yaw, 1.35); b.path_light(L.call(s * 4.4, 0, 28.0), 1.1)
	for i in 7: b.turn(L.call(-32.5, 0.32 + (i % 2) * 0.55, -2.0 + i * 0.36), [[0.0, 0.3], [4.0, 0.3]], log, 7, B * Basis(Vector3.BACK, -PI * 0.5))
	b.lamp(L.call(0, 5.0, -13.0), Color("ff9a48"), 1.0, 17.0); b.lamp(L.call(0, 5.0, Z1 + 3.0), Color("ff9a48"), 1.0, 15.0)
	Landmarks._keep("fang", [[-8, -22, 9.5], [8, -22, 9.5], [-24.5, -12.5, 7.5], [27.5, -17, 7], [29.4, 3, 4], [-25, 9, 6], [-25.5, 24, 6], [26, 23.5, 6], [0, 37, 8], [-34, 37, 5], [34, 37, 5], [-34, -32, 5], [34, -32, 5]])

# ───────────── the Blood River Sect ─────────────
static func blood_dress() -> Dictionary:
	var o := InnerValley.demon_dress(); var fl := SiteKit.tone("monastery_stone_floor", 2.6, Color(0.7, 0.52, 0.5), "bloodfl", 0.75, 0.0); var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(0.5, 0.36, 0.38), "blood", 0.7, 0.0)
	o[_s("tile")] = tile; o[Mats.roof()] = tile; o[Mats.court_floor()] = fl; o[Mats.stone()] = fl; o[Mats.wall_stone()] = SiteKit.tone("mossy_stone_wall", 2.6, Color(0.66, 0.52, 0.52), "blood", 0.8, 0.0); o[_s("silk")] = Mats.cloth(Color("6a1018"), "bloodsilk"); return o

static func blood_water() -> Material:
	var m := Mats.plain(Color("44040a"), 0.5, 0.0, "gore3"); m.metallic_specular = 0.18; return m

## A black finger of a tower, thorned, with a red light in it.
static func _thorn(b: SiteKit, d: SiteKit, p: Vector3, h: float, r: float, seed: int) -> void:
	var st := Mats.wall_stone(); var black := Mats.stone(); var red := Mats.glow(Color("e02a20"), 1.0, 1.0, false)
	b.turn(p, [[-0.8, r * 1.7], [0.8, r * 1.5], [1.0, r * 1.15], [h * 0.3, r * 0.95], [h * 0.31, r * 1.25], [h * 0.34, r * 0.95], [h * 0.62, r * 0.78], [h * 0.63, r * 1.3], [h * 0.67, r * 1.2], [h * 0.68, r * 0.7], [h * 0.86, r * 0.46], [h * 1.0, 0.03]], st, 8, Basis.IDENTITY, 1.0, 0.4); Landmarks.post(b, p, r * 1.2, h * 0.7)
	for i in 8:
		var e := _dir(i * TAU / 8.0 + 0.4); b.tube([p + e * r * 1.1 + Vector3(0, h * 0.65, 0), p + e * r * 1.9 + Vector3(0, h * 0.68, 0), p + e * r * 2.2 + Vector3(0, h * 0.78, 0)], [0.24 * r, 0.16 * r, 0.02], black, 6); b.tube([p + e * r * 1.0 + Vector3(0, h * 0.32, 0), p + e * r * 1.8 + Vector3(0, h * 0.3, 0), p + e * r * 2.1 + Vector3(0, h * 0.22, 0)], [0.2 * r, 0.14 * r, 0.02], black, 5)
		if i % 2 == 0: for y: float in [0.14, 0.46, 0.74]: b.box(Vector3(0.26 * r, h * 0.07, 0.1), p + e * (r * (1.06 if y < 0.3 else (0.88 if y < 0.6 else 0.62))) + Vector3(0, h * y, 0), red, PI * 0.5 - (i * TAU / 8.0 + 0.4), false)
	b.glow_at(p + Vector3(0, h * 0.75, 0), Color("ff3020"), 2.6)

## The river comes down the mountain red. It runs under the patriarch's hall, fills the basin the disciples sit in, and
## leaves by the gate; the sect has simply built along its banks.
static func _blood(b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var f: Dictionary = Landmarks.frames.blood; var yaw := B.get_euler().y; b.recolor = blood_dress(); d.recolor = b.recolor; var gore := blood_water(); var glow := Mats.glow(Color("e02a20"), 0.9, 1.0, false); var black := Mats.stone(); var wall := Mats.wall_stone(); var iron := _s("iron"); var fire := Color("ff3a28"); var rng := RandomNumberGenerator.new(); rng.seed = 66
	var run := func(a: Vector3, z: Vector3, w: float) -> void:   # the river, flush with the paving
		var ya := atan2(z.x - a.x, z.z - a.z); var S := Basis(Vector3.UP, ya); b.box(Vector3(w, 0.2, a.distance_to(z)), (a + z) * 0.5 - Vector3(0, 0.06, 0), gore, ya, false)
		for s: float in [-1.0, 1.0]: b.box(Vector3(0.7, 0.2, a.distance_to(z)), (a + z) * 0.5 + S * Vector3(s * (w * 0.5 + 0.34), -0.035, 0), black, ya, false); b.box(Vector3(0.1, 0.2, a.distance_to(z)), (a + z) * 0.5 + S * Vector3(s * (w * 0.5 + 0.12), -0.03, 0), glow, ya, false)
	run.call(L.call(0, 0, -41.0), L.call(0, 0, -2.2), 4.4); run.call(L.call(0, 0, 18.2), L.call(0, 0, 50.0), 3.6)
	for s: float in [-1.0, 1.0]: run.call(L.call(s * 10.2, 0, 8.0), L.call(s * 26.0, 0, 8.0), 2.2); b.turn(L.call(s * 28.6, 0, 8.0), [[-0.3, 3.2], [0.04, 3.1]], gore, 20); b.ring(L.call(s * 28.6, 0.07, 8.0), 3.0, 3.6, black, 0.2, 24)
	# the fall
	var zt := Landmarks.face(f, 0.0, 25.0, -36.0); var zb := Landmarks.face(f, 0.0, 1.5, -36.0); if zt < -98.0: zt = zb - 9.0
	var line := []; var half := []   # the stream itself, over the edge and down the rock
	for q: Vector3 in [Vector3(-794.0, 45.38, 74.4), Vector3(-788.0, 45.16, 74.9), Vector3(-784.5, 45.0, 74.7)]: line.append(q); half.append(Domains.STREAM_W + 0.4)
	line.append(L.call(0, 25.05, zt + 0.1)); half.append(3.0); var reach := zt + 0.5
	for i in 13: var y := lerpf(24.2, 0.2, i / 12.0); reach = maxf(reach, Landmarks.face(f, 0.0, maxf(y, 0.6), -36.0) + 0.55); line.append(L.call(0, y, reach)); half.append(lerpf(2.75, 3.3, i / 12.0))
	Cataract.pour(b.root, line, half, Cataract.BLOOD, {from = 7.0, fray = 0.06, lift = 0.05}); Cataract.splash(b.root, L.call(0, 0.08, reach + 0.6), 4.2, Cataract.BLOOD, 1.2, {far = 260.0})
	for s: float in [-1.0, 1.0]: for q: Array in [[4.4, 24.7, -1.2, 3.0], [5.2, 25.0, -4.6, 2.6]]: b.lump(L.call(s * q[0], q[1], minf(zt + q[2], Landmarks.face(f, s * q[0], minf(q[1], 25.0), -36.0) + 0.8)), Vector3(q[3], q[3] * 0.95, q[3] * 1.1), 60 + int(q[1]) + int(s), Landmarks.rock(Color(0.5, 0.42, 0.42), "bloodrock", 0.8), null, 9, true)
	b.turn(L.call(0, 0, zb + 3.2), [[-0.4, 5.2], [0.05, 5.0]], gore, 22); for i in 11: var a := i * TAU / 11.0; if sin(a) < 0.75: b.lump(L.call(cos(a) * 5.3, 0.2, zb + 3.2 + sin(a) * 5.3), Vector3(2.2, 2.0, 1.9), 40 + i, wall, null, 8, true)
	for q: Array in [[-9.6, 0.0, 10.0, 1.9], [10.0, 0.4, 11.5, 2.0], [-13.8, 1.0, 14.0, 2.2], [14.2, 0.8, 13.0, 2.1]]: Landmarks.needle(b, L.call(q[0], -1.5, zb + q[1]), q[3], q[2], yaw + q[0], int(q[2]) * 3, Landmarks.rock(Color(0.5, 0.42, 0.42), "bloodrock", 0.8), null, 10, 0.7)
	# the hall over the river
	var T := 3.6
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(11.2, T + 1.0, 17.0), L.call(s * 8.6, T * 0.5 - 0.52, -26.0), wall, yaw); Landmarks.stair(b, L.call(s * 8.4, 0.03, -11.4), L.call(s * 8.4, T, -17.52), 4.6, black, 0.0)
		for x: float in [-2.5, 2.5]: b.balustrade(L.call(s * 8.4 + x, 0.03, -11.4), L.call(s * 8.4 + x, T, -17.5), 2.0)
		b.balustrade(L.call(s * 11.2, T, -17.7), L.call(s * 14.0, T, -17.7)); b.balustrade(L.call(s * 14.0, T, -17.7), L.call(s * 14.0, T, -34.3), 2.6); b.balustrade(L.call(s * 0.2, T, -17.7), L.call(s * 5.7, T, -17.7), 2.4); d.fire_bowl(L.call(s * 12.4, T, -19.4), fire, 1.2, false)
		for i in 5: var a: float = lerpf(0.0, PI * 0.5, i / 5.0); var a1: float = lerpf(0.0, PI * 0.5, (i + 1) / 5.0); b.beam(L.call(s * cos(a) * 3.1, 0.6 + sin(a) * 2.5, -17.3), L.call(s * cos(a1) * 3.1, 0.6 + sin(a1) * 2.5, -17.3), 0.7, black, 0.6)   # the arch it runs out of
		for i in 3: b.tube([L.call(s * (0.8 + i * 0.9), 3.0 - i * 0.25, -17.1), L.call(s * (0.8 + i * 0.9), 2.0 - i * 0.3, -16.9)], [0.2, 0.01], bone(), 6)
	b.box(Vector3(28.4, 0.8, 17.0), L.call(0, T - 0.42, -26.0), wall, yaw); b.box(Vector3(27.6, 0.08, 16.4), L.call(0, T - 0.02, -26.0), black, yaw, false); b.box(Vector3(6.2, 3.4, 0.6), L.call(0, 1.4, -34.6), Mats.plain(Color("140606"), 1.0), yaw, false)
	b.great_hall(L.call(0, T, -27.0), yaw, Vector3(1.75, 1.7, 1.5), 7.0, 0.5); beast_skull(b, L.call(0, T - 1.2, -18.6), B, 0.36, Mats.wall_stone(), Mats.glow(Color("ff3020"), 2.2, 1.0, false), bone()); Grounds._text(b, L.call(0, T + 6.1, -21.4), B, "血河殿", Color("d8281c"), 1.2)
	# thorns, chained to each other, and what hangs from the chains
	var tw := [[-20.0, -20.0, 25.0, 1.7], [20.0, -20.0, 27.0, 1.7], [-31.0, -3.0, 21.0, 1.5], [31.0, -6.0, 20.0, 1.5], [-29.0, 25.0, 19.0, 1.5], [29.5, 22.0, 22.0, 1.5], [-13.0, 36.0, 17.0, 1.4], [13.0, 36.0, 17.0, 1.4]]
	for i in tw.size(): _thorn(b, d, L.call(tw[i][0], 0, tw[i][1]), tw[i][2], tw[i][3], i)
	for q: Array in [[0, 2], [2, 4], [4, 6], [1, 3], [3, 5], [5, 7], [0, 1]]:
		var p := L.call(tw[q[0]][0], tw[q[0]][2] * 0.6, tw[q[0]][1]) as Vector3; var z := L.call(tw[q[1]][0], tw[q[1]][2] * 0.6, tw[q[1]][1]) as Vector3; var sag := 3.0; b.chain(p, z, sag, iron, 1.0, 0.2)
		if q[0] == 0 and q[1] == 1: continue
		var h: Vector3 = (p + z) * 0.5 - Vector3(0, sag, 0); b.chain(h, h - Vector3(0, 2.2, 0), 0.0, iron, 0.5, 0.12); var g := h - Vector3(0, 4.6, 0)
		b.turn(g, [[0.0, 1.0], [0.14, 1.0]], iron, 8); b.turn(g, [[2.0, 1.0], [2.1, 0.9], [2.5, 0.1]], iron, 8); for j in 8: b.beam(g + _dir(j * TAU / 8.0) * 0.94, g + _dir(j * TAU / 8.0) * 0.94 + Vector3(0, 2.05, 0), 0.07, iron)
		d.skull(g + Vector3(0.1, 0.1, 0), 0.55, q[0] * 1.3 + 0.4, bone(), Mats.plain(Color("1a0c0c"), 1.0)); d.fire(g + Vector3(-0.3, 0.12, 0.2), 0.7, fire, 0.9)
	# a wall of broken slabs that nobody laid straight
	for i in 46:
		var a := i * TAU / 46.0; if absf(angle_difference(a, PI * 0.5)) < 0.24 or absf(angle_difference(a, -PI * 0.5)) < 0.62: continue
		var r := 40.5 + 1.3 * sin(i * 2.9); Landmarks.needle(b, at("blood", cos(a) * r, sin(a) * r, -1.0), rng.randf_range(2.5, 3.5), rng.randf_range(4.6, 9.0), yaw - a + PI * 0.5 + rng.randf_range(-0.25, 0.25), 300 + i, Landmarks.rock(Color(0.6, 0.46, 0.46), "bloodslab", 0.75), null, 8, 0.24)
	# the gate: a moon on a bad night
	var gp := L.call(0, 4.1, 41.0) as Vector3; SkyIsle.hoop(b, gp, B, 5.9, 1.3, wall, 30, -0.86, PI + 0.86); SkyIsle.hoop(b, gp, B, 5.2, 0.16, glow, 32, -0.86, PI + 0.86); SkyIsle.hoop(b, gp, B, 6.1, 0.5, black, 30, -0.86, PI + 0.86)
	for i in 13: var a := lerpf(-0.2, PI + 0.2, i / 12.0); var e := B * Vector3(cos(a), sin(a), 0); b.tube([gp + e * 6.3, gp + e * (8.4 + 1.6 * sin(a) * (i % 2)), gp + e * (9.2 + 2.0 * sin(a) * (i % 2)) + Vector3(0, 0.5, 0)], [0.42, 0.24, 0.02], black, 6)
	for s: float in [-1.0, 1.0]: Landmarks.solid(b, Vector3(2.0, 7.0, 1.4), Transform3D(B, L.call(s * 5.6, 3.0, 41.0))); b.box(Vector3(3.2, 1.4, 2.4), L.call(s * 5.0, 0.3, 41.0), wall, yaw); d.fire_bowl(L.call(s * 8.6, 0, 43.6), fire, 1.3, s > 0.0); d.standard(L.call(s * 9.8, 0, 40.4), yaw, 1.6)
	b.box(Vector3(3.6, 1.2, 0.3), gp + B * Vector3(0, 6.2, 0.9), black, yaw, false); Grounds._text(b, gp + B * Vector3(0, 6.2, 1.08), B, "血河", Color("e03020"), 1.1); b.glow_at(gp, Color("ff2818"), 6.0)
	# every blade that was ever carried in here and not out
	for i in 54:
		var q := Vector2(-20.5, 20.5) + Vector2.from_angle(i * 2.4) * 6.6 * sqrt((i + 0.5) / 54.0); var p := L.call(q.x, 0, q.y) as Vector3; var up := (Vector3.UP + _dir(rng.randf() * TAU) * rng.randf_range(0.0, 0.34)).normalized(); var h := rng.randf_range(0.8, 1.35); var sd := up.cross(_dir(rng.randf() * TAU)).normalized()
		d.beam(p - up * 0.2, p + up * h, 0.13, _s("steel") if i % 3 else iron, 0.035); d.beam(p + up * h - sd * 0.2, p + up * h + sd * 0.2, 0.07, iron); d.beam(p + up * h, p + up * (h + 0.34), 0.06, Mats.lacquer())
	for q: Array in [[21.0, 17.0, 1.3], [24.4, 14.6, 1.0], [23.8, 19.4, 0.9]]: var p := L.call(q[0], 0, q[1]) as Vector3; var k: float = q[2]; b.turn(p, [[0.2 * k, 0.6 * k], [0.7 * k, 1.35 * k], [1.5 * k, 1.5 * k], [1.7 * k, 1.35 * k], [1.8 * k, 1.5 * k]], _s("bronze"), 12); b.turn(p, [[1.6 * k, 1.36 * k], [1.82 * k, 1.34 * k]], gore, 12); Landmarks.post(b, p, 1.4 * k, 1.8 * k); for j in 3: b.tube([p + _dir(j * 2.1) * 1.1 * k + Vector3(0, 0.7 * k, 0), p + _dir(j * 2.1) * 1.4 * k], [0.2 * k, 0.12 * k], _s("bronze"), 6)
	for q: Array in [[-33.0, 12.0, 5.5], [34.0, 6.5, 5.0], [-16.0, 29.5, 4.6], [19.0, 30.0, 5.2], [-25.0, -13.0, 5.6]]:   # trees that drank from it
		var p := L.call(q[0], -0.3, q[1]) as Vector3; var h: float = q[2]; var bark := _s("bark"); var way := _dir(q[0] * 1.7); b.tube([p, p + way * 0.4 + Vector3(0, h * 0.4, 0), p - way * 0.2 + Vector3(0, h * 0.72, 0), p + way * 0.6 + Vector3(0, h, 0)], [0.42, 0.3, 0.2, 0.03], bark, 7); Landmarks.post(b, p, 0.4, h * 0.6)
		for j in 7: var a: float = j * 2.4 + q[1]; var o := p + Vector3(0, h * (0.4 + 0.075 * j), 0); b.tube([o, o + _dir(a) * h * 0.2 + Vector3(0, h * 0.1, 0), o + _dir(a + 0.5) * h * 0.36 + Vector3(0, h * 0.24, 0)], [0.14, 0.09, 0.01], bark, 5)
	b.lamp(L.call(0, T + 4, -19.0), Color("ff3a2a"), 1.0, 20.0); b.lamp(L.call(0, 5, 38.0), Color("ff3a2a"), 1.0, 16.0); b.lamp(L.call(0, 3, -9.0), Color("ff3a2a"), 0.9, 13.0)
	Landmarks._keep("blood", [[-7, -26, 10], [7, -26, 10], [-20.5, 20.5, 7.5], [22.8, 17, 4.5], [-20, -20, 3], [20, -20, 3], [-31, -3, 3], [31, -6, 3], [-29, 25, 3], [29.5, 22, 3], [-28.6, 8, 3.6], [28.6, 8, 3.6], [-25, -13, 1.5], [-16, 29.5, 1.5], [19, 30, 1.5], [0, -42, 7]])
