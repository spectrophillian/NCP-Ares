class_name Grounds
extends RefCounted
## Where cultivators sit and train. Every landmark has one ground of its own, for the qi or for the body, spread over the
## valley and the outer lands and made from what the place itself is made of; the old grounds are dressed to match theirs.
## Built from the Azure Cloud Sect's kit (SiteKit). How strong each is: the lists QI and BODY. World.build calls, in order,
## survey (before the terrain: level ground), build (before the grass) and open (after the trees).
## `-- valley_classic` has none of this.

## id -> [name, radius, step, colour]. The step says how strong a ground is and which realm opens it (see Tiers).
const QI := {
	tea = ["Steeping Garden", 4.0, 0, Color("b8f0a0")],
	well = ["Listening Well", 4.5, 1, Color("8fd8ff")],
	willow = ["Willow Moon Pool", 4.5, 1, Color("a8f0d8")],
	fangroot = ["Elder Root Hollow", 4.5, 2, Color("b4f070")],
	misty = ["Misty Hollow Springs", 5.0, 3, Color("c4f0f4")],
	terraces = ["Rain-Listening Pavilion", 4.0, 4, Color("a8e0ff")],
	blood = ["Blood River Basin", 5.0, 4, Color("ff4a3a")],
	pagoda = ["Moonlit Islet", 5.0, 5, Color("d4e0ff")],
	colossus = ["Palm of the Carved Sage", 4.0, 7, Color("ffd890")],
}
const BODY := {
	pine = ["Woodcutters' Yard", 6.5, 1, Color("ffc070")],
	camp = ["Black Ridge Fighting Pit", 8.0, 2, Color("ff8a40")],
	red = ["Red Lantern Stage", 6.5, 3, Color("ff5a3a")],
	ashen = ["Cinder Kilns", 6.5, 3, Color("ff7a30")],
	wall = ["Garrison Drill Yard", 7.0, 4, Color("ffa050")],
	hanging = ["Iron Bell Court", 6.5, 5, Color("ffc890")],
	fang = ["Iron Fang Beast Pit", 7.0, 5, Color("ffb040")],
	plum = ["Plum Blossom Poles", 6.5, 7, Color("ffd0b0")],
}

## Grounds that lie in the open country: a way off from the bandits' camp and from the Iron Fang's gate (nobody trains in
## peace among people who attack on sight), and the plum grove, which is a place of its own.
const PIT := Vector2(-279, 113)
const BEASTS := Vector2(657, -150)
const PLUM := Vector2(575, 330)
const BASIN := Vector2(-629, 86)   # before the Blood River Sect
const OUTER := [BEASTS, PLUM, BASIN]
static var spots := {}    # id -> its middle (x, z)
static var levels := []   # [middle, radius, height]: ground levelled for them (read by Terrain from many threads)
static var sites := []    # [middle, radius]: no wild trees here
static var burns := PackedVector3Array()

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
static func _s(slot: String) -> Material: return SiteKit.PIECE._surface(slot)
static func _g(c: Vector3, x: float, z: float, dy := 0.0) -> Vector3: return Vector3(c.x + x, Terrain.h(c.x + x, c.z + z) + dy, c.z + z)
static func _gd(c: Vector3, a: float, r: float, dy := 0.0) -> Vector3: return _g(c, cos(a) * r, sin(a) * r, dy)
static func taken(x: float, z: float, margin := 0.0) -> bool:
	for id: String in spots: if (spots[id] as Vector2).distance_to(Vector2(x, z)) < 8.0 + margin: return true
	return false
## A landmark's own frame: its front (+z) faces the valley.
static func _frame(p: Vector2) -> Basis: return Basis(Vector3.UP, atan2(-p.x, -p.y))
static func _in(p: Vector2, x: float, z: float) -> Vector2: var v := _frame(p) * Vector3(x, 0, z); return p + Vector2(v.x, v.z)

static func survey(raw: Callable) -> void:
	spots = {}; levels = []; sites = []; _circles = {}; _circles_n = 0; burns = PackedVector3Array()
	if not World.valley_remake: return
	var town := {}; for t in Terrain.settlements(): town[(t.n as String).get_slice(" ", 0).to_lower()] = t.pos
	for q: Array in [["willow", 1.57], ["red", 3.14], ["ashen", 2.36], ["fangroot", 3.14], ["misty", 3.53], ["pine", 0.79]]: spots[q[0]] = town[q[0]] + Vector2.from_angle(q[1]) * 42.0
	var vista := {}; for v in Vistas.list(): vista[v.kind] = v.pos
	spots.tea = Vector2(28, 100); spots.well = Vector2(-132, -109); spots.camp = PIT
	spots.terraces = _in(vista.terraces, Landmarks.HILL.x, Landmarks.HILL.y); spots.pagoda = _in(vista.pagoda, Landmarks.LAKE_ISLES[1].x, Landmarks.LAKE_ISLES[1].y); spots.colossus = _in(vista.colossus, Sage.PALM.x, Sage.Z + Sage.PALM.z)
	spots.hanging = _in(vista.hanging, 19.0, -19.0); spots.wall = _in(vista.wall, 22.0, -21.0); spots.plum = PLUM
	spots.blood = BASIN; spots.fang = BEASTS
	var flat := []   # worked out from the untouched land, then used all at once
	for id in ["red", "ashen", "fangroot", "misty", "pine", "tea", "well", "hanging", "wall", "plum", "camp", "fang", "blood"]: flat.append([spots[id], 15.0 if id == "misty" else 12.0 if id in ["fang", "plum", "blood"] else 9.5, raw.call(spots[id])])
	for q: Array in [[Vector2(234.7, -52.3), 8.0], [Vector2(94.0, 102.8), 8.5], [Vector2(-223.5, 279.0), 9.0]]: flat.append([q[0], q[1], raw.call(q[0])])
	flat.append([_in(vista.spires, Landmarks.MESA.x, Landmarks.MESA.y), 12.0, raw.call(_in(vista.spires, Landmarks.MESA.x, Landmarks.MESA.y))]); flat.append([_in(vista.spires, Landmarks.POOL.x, Landmarks.POOL.y), 10.0, raw.call(_in(vista.spires, Landmarks.POOL.x, Landmarks.POOL.y))])
	levels = flat; sites.append([town.willow + Vector2(Villages.LAKE.x, Villages.LAKE.y), Villages.LAKE.z + 7.0])   # no trees in the lake
	for id: String in spots: sites.append([spots[id], 17.0])
	for q: Array in levels: sites.append([q[0], q[1] + 3.0])
	for q: Vector2 in [Vector2(36.0, 278.0), Vector2(-28.3, 7.5)]: sites.append([q, 10.0])
	for k: String in Terrain.PATH_HALLS: sites.append([Terrain.PATH_HALLS[k].pos, 47.0])
	for k: String in Domains.LANDS:
		sites.append([Vector2(Domains.TOWNS[k][1], Domains.TOWNS[k][2]), 28.0]); sites.append([Vector2(SectTowns.DOOR[k][0], SectTowns.DOOR[k][1]), 11.0])
		for q: Array in Domains.LANDS[k].stops: sites.append([Vector2(q[0], q[1]), 27.0])
		for q: Array in Domains.LANDS[k].hunts: sites.append([Vector2(q[0], q[1]), 13.0])
	for q: Array in Roads.BRIDGES: for i in 5: sites.append([Vector2(q[0], q[1]).lerp(Vector2(q[2], q[3]), i * 0.5 - 0.5), 11.0])
	for q: Array in [[spots.ashen, 15.0], [Vector2(-223.5, 279.0), 18.0], [Vector2(94.0, 102.8), 11.0], [spots.camp, 12.0], [town.ashen, 31.0]]: burns.append(Vector3(q[0].x, q[0].y, q[1]))

static var _circles := {}   # the same circles sorted into squares of 32 m, for the many thousand plants that ask
static var _circles_n := 0
static func built_on(x: float, z: float) -> bool:
	if _circles_n != sites.size():
		_circles = {}; _circles_n = sites.size()
		for q: Array in sites:
			var o: Vector2 = q[0]; var r: float = q[1]
			for ix in range(floori((o.x - r) / 32.0), floori((o.x + r) / 32.0) + 1): for iz in range(floori((o.y - r) / 32.0), floori((o.y + r) / 32.0) + 1):
				var k := Vector2i(ix, iz); if not _circles.has(k): _circles[k] = []
				_circles[k].append(q)
	var here: Array = _circles.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []); var p := Vector2(x, z)
	for q: Array in here: if p.distance_squared_to(q[0]) < q[1] * q[1]: return true
	return false

static func build(w: World) -> void:
	for q: Array in [["tea", 9.8], ["well", 8.0], ["willow", 11.0], ["red", 8.6], ["ashen", 11.5], ["fangroot", 7.0], ["misty", 7.4], ["pine", 8.4], ["camp", 10.0], ["hanging", 9.0], ["wall", 9.0], ["plum", 8.0], ["fang", 10.5], ["blood", 11.0], ["pagoda", 10.0]]: World.bare.append([spots[q[0]], q[1]])
	for q: Array in [[Vector2(234.7, -52.3), 7.4], [Vector2(94.0, 102.8), 8.4], [Vector2(-223.5, 279.0), 13.0], [Vector2(36.0, 278.0), 7.6], [Vector2(-28.3, 7.5), 7.6], [Vector2(194.0, 125.3), 7.6]]: World.bare.append(q)
	for k: String in ["blood", "fang"]: World.bare.append([_in(Terrain.SECT_HOMES[k].pos, 0.0, 8.0), 10.0])   # the pool and the arena in the middle of their courts
	w.atmo.terrain_mat.set_shader_parameter("burns", burns)
	var dyes := PackedVector4Array(); var cols := PackedVector3Array()
	for q: Array in Sects.DYES: var o := _in(Landmarks.frames[q[0]].p, q[1], q[2]); dyes.append(Vector4(o.x, o.y, q[3], q[4])); cols.append(Vector3(q[5].r, q[5].g, q[5].b))
	w.atmo.terrain_mat.set_shader_parameter("dyes", dyes); w.atmo.terrain_mat.set_shader_parameter("dye_cols", cols)

## The grounds themselves, and what stands around them.
static func open(w: World) -> void:
	_tea(w); _well(w); _willow(w); _fangroot(w); _misty(w); _terraces(w); _islet(w); _basin(w); _palm(w)
	_pit(w); _logs(w); _stage(w); _kilns(w); _bells(w); _drill(w); _beasts(w); _poles(w)
	_glade(w); _ember(w); _scorch(w); _frost(w); _ford(w); _yard(w)
	for k in Terrain.PATH_HALLS: _hall(w, k)
	Landmarks.open(w)

static func _array(w: World, id: String, p: Vector3, near := 32.0) -> void:
	var q: Array = QI[id]; w._array(p + Vector3(0, -0.06, 0), q[1], q[2], q[3], q[0], look(id)); w.arrays[-1].near = near
static func _ring(w: World, id: String, p: Vector3, near := 32.0) -> void:
	var q: Array = BODY[id]; w._train_ring(p, q[1], q[3], q[0], q[2], false, false); w.train_zones[-1].near = near

## What an array's dais is cut from (see World._array).
static func look(id: String) -> Dictionary:
	if not World.valley_remake: return {}
	var st := func(k: Color, grime := 0.5, name := "monastery_stone_floor", sc := 3.0) -> Material: return SiteKit.tone(name, sc, k, "dais" + id, grime)
	match id:
		"glade": return {rim = st.call(Color(0.82, 0.95, 0.66), 0.7, "mossy_stone_wall", 2.4), tint = Color(0.72, 0.84, 0.58), grime = 0.9, dark = Color("2c4630"), light = Color("dde4c0")}
		"font": return {rim = st.call(Color(0.42, 0.34, 0.36)), tint = Color(0.52, 0.42, 0.44), motif = 3, dark = Color("22080c"), light = Color("a01c24")}
		"sky": return {rim = st.call(Color(1.5, 1.58, 1.62), 0.4), tint = Color(1.2, 1.26, 1.3), grime = 0.4, dark = Color("4a7a90"), light = Color("ffffff")}
		"storm": return {rim = StormIsle.copper(), tint = Color(0.5, 0.5, 0.64), motif = 3, dark = Color("1c1030"), light = Color("a884ff")}
		"righteous": return {rim = st.call(Color(1.4, 1.38, 1.26), 0.4), tint = Color(1.16, 1.12, 1.0), grime = 0.4, motif = 1, dark = Color("4a7090"), light = Color("fff0c0")}
		"demonic": return {rim = st.call(Color(0.4, 0.32, 0.42)), tint = Color(0.5, 0.4, 0.54), motif = 3, dark = Color("1a0820"), light = Color("a860d8")}
		"beast": return {rim = st.call(Color(0.95, 0.8, 0.58), 0.6, "wood_floor_worn", 1.6), tex = "wood_floor_worn", scale = 2.2, tint = Color(1.1, 0.86, 0.6), motif = 4}
		"tea": return {rim = st.call(Color(1.0, 1.02, 0.84), 0.6, "mossy_stone_wall", 2.4), tint = Color(0.98, 0.98, 0.82), motif = 5, dark = Color("4a5a2c"), light = Color("e0e8b0")}
		"well": return {rim = st.call(Color(0.86, 0.92, 0.94), 0.7, "mossy_stone_wall", 2.4), tint = Color(0.72, 0.78, 0.8), grime = 0.85, motif = 5, dark = Color("1c3c50"), light = Color("a8d8e8")}
		"willow": return {rim = st.call(Color(1.05, 1.12, 1.02)), tint = Color(0.92, 0.98, 0.9), motif = 2, dark = Color("24504a"), light = Color("e8f4d8")}
		"fangroot": return {rim = st.call(Color(0.8, 0.72, 0.52), 0.7, "wood_floor_worn", 1.6), tex = "wood_floor_worn", scale = 2.4, tint = Color(1.05, 0.9, 0.66), motif = 4}
		"misty": return {rim = st.call(Color(0.96, 1.04, 1.06), 0.6), tint = Color(0.86, 0.94, 0.96), motif = 5, dark = Color("3c6470"), light = Color("e0f4f4")}
		"terraces": return {rim = st.call(Color(1.02, 0.96, 0.82)), tint = Color(0.98, 0.92, 0.78), motif = 5, dark = Color("3c5c50"), light = Color("d8ecc8")}
		"pagoda": return {rim = _pale(), tex = "white_plaster_rough_01", tint = Color(1.5, 1.58, 1.72), grime = 0.3, motif = 2, dark = Color("28365c"), light = Color("fbfaf0")}
		"blood": return {rim = st.call(Color(0.38, 0.3, 0.3)), tint = Color(0.46, 0.36, 0.36), motif = 3, dark = Color("240608"), light = Color("c02420")}
		"colossus": return {rim = st.call(Color(1.05, 0.96, 0.84)), tint = Color(1.02, 0.92, 0.8), grime = 0.3, motif = 1, dark = Color("7a3c24"), light = Color("ffe0a0")}
		# where a realm's own grounds open at a sight of the outer lands (isles.gd)
		"at_spires": return {rim = st.call(Color(1.1, 1.06, 0.96), 0.6, "cliff_side", 4.0), tint = Color(0.94, 0.9, 0.82)}
		"at_terraces": return look("terraces")
		"at_pagoda": return look("pagoda")
		"at_hanging": return {rim = st.call(Color(0.9, 0.84, 0.76)), tint = Color(0.86, 0.8, 0.72), motif = 1, dark = Color("5c1c14"), light = Color("f0d8a0")}
		"at_wall": return {rim = st.call(Color(0.8, 0.82, 0.86), 0.7, "mossy_stone_wall", 2.6), tint = Color(0.76, 0.78, 0.82)}
		"at_colossus": return look("colossus")
	return {}
static func _pale() -> Material: return SiteKit.tone("white_plaster_rough_01", 2.6, Color(1.7, 1.78, 1.92), "moon", 0.3)
## The stone of a ring's posts at a sight of the outer lands.
static func post_stone(kind: String) -> Material:
	match kind:
		"spires": return SiteKit.tone("cliff_side", 2.4, Color(1.2, 1.14, 1.02), "post", 0.5)
		"terraces": return SiteKit.tone("wood_floor_worn", 1.4, Color(1.25, 1.1, 0.7), "post", 0.5)
		"pagoda": return _pale()
		"hanging": return Mats.lacquer()
		"colossus": return Mats.plain(Color("c07a52"), 0.9, 0.0, "sage")
	return Mats.wall_stone()

# ───────────── parts ─────────────
static func _water(col := Color("2c5a5c")) -> Material: return Mats.plain(col, 0.06, 0.32, "pool")
static func _round(b: SiteKit, c: Vector3, r: float, mat: Material, edge: Material = null, ew := 0.5) -> void:
	b.turn(c, [[-0.3, r + 0.3], [0.03, r]], mat, 36)
	if edge: b.ring(c + Vector3(0, 0.05, 0), r - ew, r + 0.02, edge, 0.1, 36)
## Boulders along a bank, leaving a gap `open` wide (radians) round the angle `way`.
static func _bank(b: SiteKit, c: Vector3, r: float, seed: int, size := 1.0, way := 99.0, open := 0.0, cap: Material = null) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var n := int(TAU * r / (1.25 * size)); var stone := Mats.wall_stone()
	for i in n:
		var a := (i + rng.randf_range(-0.2, 0.2)) * TAU / n
		if absf(angle_difference(a, way)) < open: continue
		b.lump(_gd(c, a, r + rng.randf_range(-0.25, 0.25), 0.1), Vector3(rng.randf_range(1.0, 1.8), rng.randf_range(0.5, 1.1), rng.randf_range(0.9, 1.5)) * size, seed * 31 + i, stone, cap, 7)
static func _pads(b: SiteKit, c: Vector3, r0: float, r1: float, n: int, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var pad := Mats.plain(Color("4a7a3c"), 0.8, 0.0, "pad"); var pink := Mats.plain(Color("e8a8c0"), 0.7, 0.0, "lotus")
	for i in n:
		var p := c + _dir(rng.randf() * TAU) * rng.randf_range(r0, r1); var s := rng.randf_range(0.35, 0.7)
		b.turn(p, [[0.0, s], [0.03, s * 0.94]], pad, 9)
		if i % 3: continue
		for j in 6: b.lump(p + _dir(j * TAU / 6.0) * 0.13 + Vector3(0, 0.2, 0), Vector3(0.12, 0.34, 0.24), i * 7 + j, pink, null, 5)
static func _reeds(b: SiteKit, p: Vector3, n: int, seed: int, h := 1.7) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var green := SiteKit.tone("leafy_grass", 1.2, Color(0.7, 0.82, 0.45), "reed", 0.4, 0.0); var brown := Mats.plain(Color("5a3a22"), 0.9)
	for i in n:
		var o := p + _dir(rng.randf() * TAU) * rng.randf_range(0.0, 0.7); var t := o + Vector3(rng.randf_range(-0.3, 0.3), h * rng.randf_range(0.7, 1.2), rng.randf_range(-0.3, 0.3))
		b.beam(o - Vector3(0, 0.2, 0), t, 0.06, green, 0.03, 0.4)
		if i % 3 == 0: b.turn(t - Vector3(0, 0.25, 0), [[0, 0.02], [0.03, 0.05], [0.24, 0.05], [0.28, 0.01]], brown, 6)
## A weeping willow: a leaning trunk, boughs that arch over, curtains of leaf hanging from them.
static func _willow_tree(b: SiteKit, p: Vector3, h: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var bark := SiteKit.tone("wood_floor_worn", 1.5, Color(0.72, 0.66, 0.5), "willow", 0.7)
	var leaf := SiteKit.tone("leafy_grass", 0.9, Color(0.86, 1.02, 0.52), "willowleaf", 0.35, 0.0); var lean := _dir(rng.randf() * TAU) * h * 0.12; var top := p + lean + Vector3(0, h * 0.62, 0)
	b.tube([p - Vector3(0, 0.3, 0), p + lean * 0.3 + Vector3(0, h * 0.22, 0), p + lean * 0.5 + Vector3(0, h * 0.42, 0), top], [0.1 * h, 0.06 * h, 0.05 * h, 0.035 * h], bark, 8)
	for i in 5: b.tube([p + _dir(i * 1.3) * 0.11 * h + Vector3(0, -0.15, 0), p + _dir(i * 1.3) * 0.05 * h + Vector3(0, 0.1 * h, 0)], [0.03 * h, 0.035 * h], bark, 5)
	for i in 10:
		var a := i * TAU / 10.0 + rng.randf_range(-0.25, 0.25); var R := h * rng.randf_range(0.3, 0.52); var up := h * rng.randf_range(0.2, 0.36)
		var pts := [top - Vector3(0, h * 0.08, 0), top + _dir(a) * R * 0.4 + Vector3(0, up, 0), top + _dir(a) * R * 0.8 + Vector3(0, up * 0.8, 0), top + _dir(a) * R + Vector3(0, up * 0.2, 0)]
		b.tube(pts, [0.03 * h, 0.018 * h, 0.012 * h, 0.006 * h], bark, 5)
		for j in 8:
			var t := lerpf(0.3, 1.0, j / 7.0) * 3.0; var k := mini(int(t), 2); var q: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], t - k) + _dir(rng.randf() * TAU) * 0.05 * h
			var L := h * rng.randf_range(0.34, 0.66); var o := _dir(a + rng.randf_range(-0.5, 0.5)); var m := q + o * 0.05 * h - Vector3(0, L * 0.5, 0); var z := q + o * 0.03 * h - Vector3(0, minf(L, q.y - p.y - 0.5), 0)
			b.beam(q + Vector3(0, 0.1, 0), m, 0.045 * h, leaf, 0.012 * h, 0.9); b.beam(m, z, 0.04 * h, leaf, 0.01 * h, 0.35)
	var s := CylinderShape3D.new(); s.radius = 0.07 * h; s.height = h * 0.6; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + lean * 0.3 + Vector3(0, h * 0.3, 0))])
## A thick limb you bump into: a root, a tusk, a log.
static func _limb(b: SiteKit, pts: Array, radii: Array, mat: Material, n := 8, cap: Material = null) -> void:
	b.tube(pts, radii, mat, n, cap)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var z: Vector3 = pts[i + 1]; var s := CylinderShape3D.new(); s.radius = (radii[i] + radii[i + 1]) * 0.46; s.height = a.distance_to(z)
		b.shapes.append([s, Transform3D(Basis(Quaternion(Vector3.UP, (z - a).normalized())), (a + z) * 0.5)])
## An iron-bound stone to lift: a block with a handle, or a ball on a bar.
static func _weight(b: SiteKit, p: Vector3, yaw: float, size := 1.0, bar := false) -> void:
	var st := Mats.court_floor(); var iron := _s("iron"); var B := Basis(Vector3.UP, yaw)
	if bar:
		b.beam(p + B * Vector3(-0.9, 0.36, 0) * size, p + B * Vector3(0.9, 0.36, 0) * size, 0.09 * size, iron)
		for s: float in [-1.0, 1.0]: b.turn(p + B * Vector3(s * 0.85, 0.36, 0) * size - B.x * 0.16 * size, [[0, 0.3 * size], [0.04 * size, 0.36 * size], [0.28 * size, 0.36 * size], [0.32 * size, 0.3 * size]], st, 10, B * Basis(Vector3.BACK, -PI * 0.5))
	else:
		b.box(Vector3(0.7, 0.42, 0.36) * size, p + Vector3(0, 0.2 * size, 0), st, yaw, false); b.box(Vector3(0.12, 0.44, 0.39) * size, p + Vector3(0, 0.2 * size, 0), iron, yaw, false)
		for s: float in [-1.0, 1.0]: b.box(Vector3(0.08, 0.2, 0.1) * size, p + B * Vector3(s * 0.2, 0.5, 0) * size, iron, yaw, false)
		b.box(Vector3(0.48, 0.08, 0.1) * size, p + Vector3(0, 0.62 * size, 0), iron, yaw, false)
static func _drum(b: SiteKit, p: Vector3, yaw: float, size := 1.0) -> void:
	var B := Basis(Vector3.UP, yaw); var o := p + Vector3(0, 1.25 * size, 0); var X := B * Basis(Vector3.RIGHT, PI * 0.5); var hide := Mats.plain(Color("c8b48c"), 0.9, 0.0, "hide")
	b.turn(o - B.z * 0.45 * size, [[0, 0.62 * size], [0.2 * size, 0.76 * size], [0.7 * size, 0.76 * size], [0.9 * size, 0.62 * size]], Mats.lacquer(), 14, X)
	for s: float in [-1.0, 1.0]: b.turn(o + B.z * (0.44 * s) * size, [[-0.03 * size, 0.6 * size], [0.03 * size, 0.6 * size]], hide, 14, X); b.turn(o + B.z * (0.38 * s) * size, [[-0.03 * size, 0.67 * size], [0.03 * size, 0.67 * size]], _s("bronze"), 14, X)
	for s: float in [-1.0, 1.0]:
		b.beam(p + B * Vector3(s * 0.95, 0, -0.5) * size, p + B * Vector3(s * 0.8, 1.5, 0) * size, 0.13 * size, Mats.dark_wood()); b.beam(p + B * Vector3(s * 0.95, 0, 0.5) * size, p + B * Vector3(s * 0.8, 1.5, 0) * size, 0.13 * size, Mats.dark_wood())
	var s := BoxShape3D.new(); s.size = Vector3(1.8, 2.0, 1.1) * size; b.shapes.append([s, Transform3D(B, p + Vector3(0, size, 0))])
static func _text(b: SiteKit, p: Vector3, B: Basis, text: String, col: Color, size := 0.6) -> void:
	var lb := Label3D.new(); lb.text = text; lb.font = load("res://assets/fonts/MaShanZheng-Regular.ttf"); lb.font_size = 96; lb.pixel_size = size / 96.0; lb.modulate = col; lb.outline_size = 0; lb.double_sided = false; lb.shaded = true
	lb.name = "Tea_%d" % (b.root.get_child_count()); lb.transform = Transform3D(B, p); lb.visibility_range_end = 90.0; b.root.add_child(lb)

# ───────────── for the qi ─────────────
## Behind the tea house: clipped tea round a mossy dais, an oil-paper parasol, a pot kept warm.
static func _tea(w: World) -> void:
	var c := w.at(spots.tea.x, spots.tea.y); var b := SiteKit.new(w, "TeaGarden"); b.far = 260.0; var way := -1.45
	_array(w, "tea", c); var hedge := []
	for r: float in [7.4, 9.3]:
		var n := int(r * 3.7)
		for i in n:
			var a := i * TAU / n
			if absf(angle_difference(a, way)) < 2.4 / r or (r > 8.0 and sin(a * 2.0 + 0.8) < -0.2): continue
			hedge.append([_gd(c, a, r), Vector3(2.0, 1.15 if r < 8.0 else 0.85, 1.8) * (1.0 + 0.12 * sin(i * 5.3)), i * 2.4])
	Landmarks.bushes(b.root, hedge)
	b.stepping_stones([Vector2(30.4, 85.0), Vector2(29.6, 89.5), Vector2(28.6, 94.2)], 1.5, 21)
	for s: float in [-1.0, 1.0]: b.path_light(_gd(c, way + s * 0.3, 5.7), 1.0, Color("ffcf8a"))
	# the parasol, and tea for whoever comes
	var o := _g(c, 5.0, 3.2); var red := Mats.cloth(Color("a8482c"), "parasol"); var T := Basis.from_euler(Vector3(0.14, 0, -0.2)); var top := o + T * Vector3(0, 3.5, 0)
	b.beam(o - Vector3(0, 0.2, 0), top, 0.1, Mats.dark_wood()); b.turn(top, [[-0.72, 2.3], [-0.66, 2.36], [-0.3, 1.2], [0.0, 0.1], [0.16, 0.03]], red, 16, T); b.turn(top, [[-0.74, 2.3], [-0.7, 2.4]], _s("gold"), 16, T)
	for i in 8: b.beam(top + T * Vector3(0, -0.1, 0), top + T * (_dir(i * TAU / 8.0) * 2.2 + Vector3(0, -0.74, 0)), 0.05, Mats.dark_wood())
	var t := _g(c, 5.5, 1.9); b.box(Vector3(1.3, 0.34, 0.8), t + Vector3(0, 0.17, 0), Mats.dark_wood(), 0.6); InnerValley.tea_set(b, t + Vector3(0, 0.34, 0)); b.stamp("meditation", _g(c, 4.6, 5.4), 0.6, Vector3.ONE * 0.7, false)
	b.commit()
	w.flora.tree("blossom", _g(c, -6.2, 6.2), 0.7, Color(1.5, 1.05, 1.25), 0.8)

## West of the sect: a sweet well nobody draws from any more. Its overflow feeds the dais.
static func _well(w: World) -> void:
	var c := w.at(spots.well.x, spots.well.y); var b := SiteKit.new(w, "OldWell"); b.far = 280.0; var st := Mats.wall_stone(); var wood := Mats.dark_wood(); var pool := _water(Color("2a5260"))
	_array(w, "well", c)
	var o := _g(c, -8.6, 2.4); b.turn(o, [[-0.4, 1.35], [0.7, 1.25], [0.78, 1.42], [0.95, 1.42]], st, 14); b.turn(o, [[0.93, 0.98], [0.965, 0.96]], pool, 14)
	var s := CylinderShape3D.new(); s.radius = 1.4; s.height = 1.4; b.shapes.append([s, Transform3D(Basis.IDENTITY, o + Vector3(0, 0.4, 0))])
	for x: float in [-1.0, 1.0]: b.cyl(0.11, 0.13, 3.0, o + Vector3(x * 1.65, 1.4, 0), wood, 8)
	b.beam(o + Vector3(-1.9, 2.15, 0), o + Vector3(1.9, 2.15, 0), 0.2, wood); b.turn(o + Vector3(-0.5, 2.15, 0), [[0, 0.2], [1.0, 0.2]], _rope(), 8, Basis(Vector3.BACK, -PI * 0.5)); b.beam(o + Vector3(0.1, 2.0, 0.18), o + Vector3(0.1, 1.2, 0.2), 0.04, _rope())
	b.turn(o + Vector3(0.1, 0.96, 0.2), [[0, 0.2], [0.34, 0.26], [0.36, 0.22]], wood, 9); b.roof(o + Vector3(0, 2.95, 0), 0.0, 2.3, 1.6, 0.95, 0.4, false)
	# the runnel from the well to the dais, set between kerbs
	var z := _g(c, -5.6, 1.5); var L := o.distance_to(z) - 1.2; var yaw := atan2((z - o).x, (z - o).z); var m := (z + o) * 0.5 + Vector3((z - o).x, 0, (z - o).z).normalized() * 0.6
	b.box(Vector3(0.6, 0.12, L), m, pool, yaw, false)
	for x: float in [-1.0, 1.0]: b.box(Vector3(0.26, 0.3, L), m + Basis(Vector3.UP, yaw) * Vector3(x * 0.42, 0, 0), st, yaw, false)
	# what is left of the garden wall, the stele that names the place
	for q: Array in [[2.1, 2.62, true], [2.74, 3.26, false], [3.9, 4.4, true]]:
		var p0 := _gd(c, q[0], 11.0); var p1 := _gd(c, q[1], 11.0); var y := atan2(-(p1 - p0).z, (p1 - p0).x); b.pier(p0, 2.6, y); b._panel(p0, p1, y, 2.3, q[2], int(q[0] * 10)); b.pier(p1, 2.6 if q[2] == false else 1.5, y)
	var e := _g(c, 5.8, -4.6); var B := Basis.from_euler(Vector3(-0.05, 0.9, 0.06)); b.lump(e + Vector3(0, 0.1, 0), Vector3(1.7, 0.7, 1.2), 5, st)
	b.mesh(_box(Vector3(1.0, 2.3, 0.3)), Mats.court_floor(), Transform3D(B, e + Vector3(0, 1.3, 0))); _text(b, e + B * Vector3(0, 1.75, 0.16), B, "听", Color("2a2620"), 0.7); _text(b, e + B * Vector3(0, 0.98, 0.16), B, "泉", Color("2a2620"), 0.7)
	var es := BoxShape3D.new(); es.size = Vector3(1.0, 2.4, 0.4); b.shapes.append([es, Transform3D(B, e + Vector3(0, 1.2, 0))])
	_bank(b, c, 7.6, 8, 0.9, PI, 0.45); b.path_light(_g(c, -5.4, 5.6), 1.0, Color("bfe4ff")); _reeds(b, _g(c, -7.0, 4.4), 14, 4); _reeds(b, _g(c, -6.8, -0.6), 10, 6)
	b.commit(); w.flora.tree("broad", _g(c, 1.5, 9.6), 0.62)
static func _rope() -> Material: return Mats.plain(Color("8f7c50"), 1.0, 0.0, "straw_rope")
static func _box(v: Vector3) -> BoxMesh: var m := BoxMesh.new(); m.size = v; return m

## Willow Ford's pond: the dais is an island under three old willows.
static func _willow(w: World) -> void:
	var c := w.at(spots.willow.x, spots.willow.y); var b := SiteKit.new(w, "WillowPool"); b.far = 320.0; var way := -PI * 0.5   # the village lies to the north
	b.turn(c, [[-0.3, 9.6], [0.03, 9.4]], _water(Color("2e5e58")), 36); _array(w, "willow", c)
	_bank(b, c, 9.6, 3, 1.0, way, 0.24, SiteKit.tone("leafy_grass", 1.4, Color(0.75, 0.86, 0.55), "bank", 0.5, 0.0)); _pads(b, c, 6.6, 8.9, 26, 11)
	for i in 9: b.box(Vector3(2.3, 0.1, 0.42), c + Vector3(0.05 * sin(i * 2.0), 0.02, -6.2 - i * 0.46), Mats.dark_wood(), 0.03 * sin(i * 3.1), false)   # planks over the shallows
	for s: float in [-1.0, 1.0]:
		for z: float in [-6.3, -8.1, -9.9]: b.turn(c + Vector3(s * 1.25, 0, z), [[-0.2, 0.09], [0.75, 0.08], [0.8, 0.12], [0.86, 0.1]], Mats.dark_wood(), 7)
		b.beam(c + Vector3(s * 1.25, 0.62, -6.3), c + Vector3(s * 1.25, 0.62, -9.9), 0.05, _rope()); b.path_light(c + Vector3(s * 2.3, 0, -10.6), 1.0, Color("ffd9a0"))
	for q: Array in [[0.5, 7], [2.5, 8], [4.1, 9]]: _reeds(b, c + _dir(q[0]) * 8.7, 16, q[1], 1.6)
	_willow_tree(b, _gd(c, 0.95, 11.6), 9.0, 2); _willow_tree(b, _gd(c, 2.2, 12.2), 10.5, 5); _willow_tree(b, _gd(c, 3.75, 11.4), 8.2, 9)
	b.commit()

## Fangroot is named for it: the stump of a tree older than the sects, its roots closed round a hollow like a hand.
static func _fangroot(w: World) -> void:
	var c := w.at(spots.fangroot.x, spots.fangroot.y); var b := SiteKit.new(w, "ElderRoot"); b.far = 380.0
	var bark := SiteKit.tone("wood_floor_worn", 1.3, Color(0.8, 0.76, 0.62), "elder", 0.8); var moss := SiteKit.tone("leafy_grass", 1.6, Color(0.5, 0.6, 0.36), "eldermoss", 0.5, 0.0); var cut := Mats.plain(Color("a88a58"), 0.95, 0.0, "heartwood")
	_array(w, "fangroot", c)
	var o := _g(c, -10.5, 0.0, -0.4)   # the stump, snapped by lightning long ago
	b.turn(o, [[-0.4, 4.0], [1.2, 3.1], [5.0, 2.6], [8.0, 2.2], [8.3, 1.2]], bark, 12); var rng0 := RandomNumberGenerator.new(); rng0.seed = 77
	for i in 13:   # the trunk is a bundle of ropes of wood, each torn off at its own height
		var a := i * TAU / 13.0; var H := rng0.randf_range(6.0, 11.5); var tw := 0.5
		_limb(b, [o + _dir(a) * 4.6 - Vector3(0, 0.4, 0), o + _dir(a + tw * 0.2) * 3.3 + Vector3(0, H * 0.2, 0), o + _dir(a + tw * 0.6) * 2.6 + Vector3(0, H * 0.62, 0), o + _dir(a + tw) * 2.5 + Vector3(0, H, 0)], [1.05, 0.86, 0.68, 0.1], bark, 8, moss)
		if i % 2 == 0: b.tube([o + _dir(a) * 4.4 + Vector3(0, 0.5, 0), o + _dir(a + 0.1) * 5.6 + Vector3(0, 0.25, 0), o + _dir(a + 0.24) * 6.9 - Vector3(0, 0.3, 0)], [0.6, 0.4, 0.12], bark, 6, moss)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[7.0, 0.2, 2.1, 0.85, 3.0], [8.3, 0.75, 1.55, 0.6, 3.9], [9.8, 1.2, 0.9, 0.45, 2.6]]:   # radius, where it lands, thickness, tip, height
			var pts := []; var rad := []
			for i in 9:
				var t := i / 8.0; var a := PI - s * lerpf(0.12, PI - q[1], t); var r := lerpf(6.2, q[0], minf(1.0, t * 2.0))
				pts.append(_gd(c, a, r, lerpf(2.8, -0.4, t) + sin(t * PI * 2.0) * q[4] * 0.35 * (1.0 - t * 0.5) + (0.5 if i % 2 else 0.0) * (1.0 - t))); rad.append(lerpf(q[2] * 0.55, q[3] * 0.4, t))
			_limb(b, pts, rad, bark, 9, moss)
	# roots that dive under the dais, lamps and red vows hung from them, lights that grow in the dark of the hollow
	for i in 7: var a := PI + (i - 3) * 0.3; b.tube([_gd(c, a, 7.2, 0.7), _gd(c, a + 0.06, 6.0, 0.45), _gd(c, a + 0.12, 5.0, 0.22), _gd(c, a + 0.1, 4.3, 0.1)], [0.34, 0.26, 0.17, 0.05], bark, 6, moss)
	var spore := Mats.glow(Color("a8f060"), 1.1, 1.0, false); var rng := RandomNumberGenerator.new(); rng.seed = 6
	for i in 26:
		var p := _gd(c, PI + rng.randf_range(-1.5, 1.5), rng.randf_range(6.0, 8.2), 0.0); var h := rng.randf_range(0.15, 0.5); b.turn(p, [[-0.1, 0.03], [h, 0.025]], Mats.plain(Color("cfc8a0"), 0.9), 5); b.turn(p + Vector3(0, h, 0), [[-0.02, h * 0.42], [h * 0.12, h * 0.4], [h * 0.34, 0.02]], spore, 7)
	for q: Array in [[2.35, 6.7, 3.4], [3.9, 6.7, 3.4], [2.8, 6.3, 3.9]]: b.lantern(_gd(c, q[0], q[1], q[2]), q[0], 0.8)
	for i in 9: var p := _gd(c, PI + (i - 4) * 0.27, 6.1, 2.7 + 0.4 * sin(i * 2.0)); b.box(Vector3(0.16, 0.9 + 0.2 * (i % 3), 0.02), p, Mats.cloth(Color("b03024"), "vow"), i * 0.7, false)
	b.lamp(c + Vector3(-5.5, 1.6, 0), Color("c8f080"), 0.9, 11.0)
	b.commit()

## Springs that never lose their mist, among standing stones.
static func _misty(w: World) -> void:
	var c := w.at(spots.misty.x, spots.misty.y); var b := SiteKit.new(w, "MistySprings"); b.far = 320.0; var pool := Mats.plain(Color("5a8c90"), 0.06, 0.25, "spring"); var stone := SiteKit.tone("cliff_side", 3.0, Color(1.2, 1.36, 1.42), "mist", 0.5)
	_array(w, "misty", c)
	var F := _frame(spots.misty); var turn_ := func(a: float) -> float: var v := F * _dir(a); return atan2(v.z, v.x)   # the pools lie on the side the road does not pass
	for q: Array in [[3.25, 10.6, 3.2], [4.32, 10.8, 3.5], [5.36, 10.4, 2.9]]:
		var p := _gd(c, turn_.call(q[0]), q[1]); p.y = c.y + 0.03; World.mown.append([Vector2(p.x, p.z), q[2] + 0.5]); b.turn(p, [[-0.6, q[2] + 0.2], [0.06, q[2]]], pool, 20); _bank(b, p, q[2] + 0.1, int(q[0] * 10), 0.85, 99.0, 0.0, SiteKit.tone("leafy_grass", 1.4, Color(0.66, 0.8, 0.56), "mistmoss", 0.5, 0.0)); _pads(b, p + Vector3(0, 0.06, 0), 0.6, q[2] - 0.7, 6, int(q[2] * 10))
		w._smoke(p + Vector3(0, 0.1, 0))
	for q: Array in [[5.95, 8.3, 3.6], [3.78, 8.4, 4.6], [2.65, 8.2, 3.2], [4.85, 8.3, 4.0], [3.86, 10.4, 2.2], [4.93, 10.3, 1.8]]: b.crag(_gd(c, turn_.call(q[0]), q[1], -0.4), 0.85, q[2], int(q[2] * 17), stone, SiteKit.tone("leafy_grass", 1.4, Color(0.66, 0.8, 0.56), "mistmoss", 0.5, 0.0))
	var cane := Mats.plain(Color("9a8a4c"), 0.8, 0.0, "cane")   # a bamboo spout between two pools
	var a := _gd(c, turn_.call(3.82), 13.2); b.turn(a, [[-0.3, 0.07], [1.7, 0.06]], cane, 7); b.beam(a + Vector3(0, 1.5, 0), _gd(c, turn_.call(4.04), 11.6, 1.05), 0.17, cane, 0.12); b.beam(_gd(c, turn_.call(4.04), 11.6, 1.02), _gd(c, turn_.call(4.05), 11.5, 0.1), 0.05, Mats.plain(Color("a8d8dc"), 0.1, 0.2, "spout"))
	for s: float in [1.0, 2.2]: b.path_light(_gd(c, turn_.call(s), 8.2), 1.05, Color("d8f4ff"))
	SkyIsle.clouds(b, c + Vector3(0, 4.4, 0), 10.0, 31, 11)
	b.commit(); w.flora.tree("pine", _gd(c, turn_.call(3.0), 14.0), 0.62); w.flora.tree("pine", _gd(c, turn_.call(4.85), 13.6), 0.5)

## The top paddy of the Dragon-Spine Terraces, roofed over: a stair climbs the hill to it.
static func _terraces(w: World) -> void:
	var fr: Dictionary = Landmarks.frames.terraces; var c := Vector3(spots.terraces.x, fr.y + Landmarks.STEPS * Landmarks.STEP_H, spots.terraces.y); var B := _frame(fr.p); var b := SiteKit.new(w, "RainPavilion"); var d := SiteKit.new(w, "RainPavilionDetail"); d.far = 260.0
	_round(b, c, 6.9, Mats.court_floor(), Mats.wall_stone(), 0.4); var o := c + Vector3(0, 0.05, 0); _array(w, "terraces", o)
	var top := 4.3
	for k in 6: b.column(o + B * _dir(k * TAU / 6.0) * 5.3, top, 0.17)   # none before the stair
	for k in 6:
		var p0 := B * _dir(k * TAU / 6.0) * 5.3; var p1 := B * _dir((k + 1) * TAU / 6.0) * 5.3
		b.beam(o + p0 + Vector3(0, top - 0.1, 0), o + p1 + Vector3(0, top - 0.1, 0), 0.24, Mats.lacquer(), 0.3); b.beam(o + p0 + Vector3(0, top - 0.5, 0), o + p1 + Vector3(0, top - 0.5, 0), 0.14, _s("trim"), 0.14)
		d.lantern(o + (p0 + p1) * 0.5 + Vector3(0, top - 0.25, 0), 0.0, 0.8, Color("ffc98a"), 0.6)
		var rn := o + p0 * 1.24 + Vector3(0, top + 0.1, 0); d.chain(rn, rn - Vector3(0, top - 0.4, 0), 0.0, _s("bronze"), 0.3, 0.06); d.turn(rn - Vector3(0, top + 0.2, 0), [[0, 0.28], [0.3, 0.4], [0.34, 0.34]], _s("bronze"), 9)   # rain chains and the bowls they sing into
	b.roof(o + Vector3(0, top + 0.08, 0), B.get_euler().y, 6.6, 6.6, 3.6, 0.04, true); b.turn(o + Vector3(0, top + 3.6, 0), [[0, 0.3], [0.3, 0.36], [0.6, 0.16], [1.2, 0.02]], _s("gold"), 8)
	# clouds and rice on every side: a low rail, open to the stair, and two seats to listen from
	for i in 14:
		var a0 := PI * 0.5 + 0.42 + i * (TAU - 0.84) / 14.0; var a1 := a0 + (TAU - 0.84) / 14.0; b.balustrade(c + B * _dir(a0) * 9.3, c + B * _dir(a1) * 9.3, 9.0)
	for s: float in [-1.0, 1.0]: d.path_light(c + B * Vector3(s * 3.0, 0, 8.3), 1.1, Color("ffd09a")); b.box(Vector3(1.7, 0.42, 0.6), c + B * Vector3(s * 7.7, 0.21, -1.0), Mats.wall_stone(), B.get_euler().y + PI * 0.5)
	b.commit(); d.commit()

## At the end of the plank walk: a white islet in the open lake, and a gate like the moon to enter it by.
static func _islet(w: World) -> void:
	var fr: Dictionary = Landmarks.frames.pagoda; var c := Vector3(spots.pagoda.x, fr.y + 0.04, spots.pagoda.y); var F := _frame(fr.p); var B := F * Basis(Vector3.UP, atan2(6.6, 7.4))   # its gate looks down the bridge
	var b := SiteKit.new(w, "MoonIslet"); b.far = 420.0; var white := _pale(); var moon := Mats.glow(Color("e8ecff"), 1.0, 1.0, false)
	_round(b, c - Vector3(0, 0.03, 0), 8.9, Mats.court_floor(), white, 0.7); Landmarks.post(b, c - Vector3(0, 1.0, 0), 8.9, 1.0); _array(w, "pagoda", c)
	var gp := c + B * Vector3(0, 0, 7.6); var hp := gp + Vector3(0, 2.75, 0)
	SkyIsle.hoop(b, hp, B, 3.1, 0.55, white, 30, -1.05, PI + 1.05); SkyIsle.hoop(b, hp, B, 2.76, 0.12, moon, 30, -1.05, PI + 1.05)
	for s: float in [-1.0, 1.0]:
		b.turn(gp + B * Vector3(s * 2.25, 0, 0), [[-0.2, 0.75], [0.3, 0.7], [0.4, 0.55]], white, 10); var ps := BoxShape3D.new(); ps.size = Vector3(1.0, 5.0, 0.7); b.shapes.append([ps, Transform3D(B, gp + B * Vector3(s * 2.8, 2.5, 0))])
	for i in 13:   # low rail round the islet, open to the gate
		var a := PI * 0.5 + 0.44 + i * (TAU - 0.88) / 12.0; var q := c + B * _dir(a) * 8.5; b.turn(q, [[-0.1, 0.24], [0.2, 0.24], [0.3, 0.16], [0.95, 0.14], [1.0, 0.24], [1.12, 0.24]], white, 8); b.turn(q, [[1.12, 0.13], [1.3, 0.17], [1.46, 0.02]], moon, 7)
		if i < 12: var q1 := c + B * _dir(a + (TAU - 0.88) / 12.0) * 8.5; for y: float in [0.45, 0.85]: b.beam(q + Vector3(0, y, 0), q1 + Vector3(0, y, 0), 0.14, white, 0.12)
	for i in 26:
		var a := i * TAU / 26.0; if absf(angle_difference(a, PI * 0.5)) < 0.36: continue
		b.lump(c + B * _dir(a) * 10.4 + Vector3(0, -0.42, 0), Vector3(1.9, 0.9 + 0.3 * sin(i * 3.1), 1.5), 900 + i, Mats.wall_stone(), SiteKit.tone("leafy_grass", 1.4, Color(0.66, 0.8, 0.56), "mistmoss", 0.5, 0.0), 7)
	_willow_tree(b, c + F * Vector3(-5.6, -0.1, -4.9), 7.0, 41)
	b.commit()

## The pool the Blood River Sect is named for lies in the middle of its court. The basin anyone may sit at is its twin, out in
## the open a hundred metres before the gate.
static func _basin(w: World) -> void:
	var court := _in(Terrain.SECT_HOMES.blood.pos, 0.0, 8.0); _blood_pool(w, w.at(court.x, court.y), false); _blood_pool(w, w.at(spots.blood.x, spots.blood.y), true)
static func _blood_pool(w: World, c: Vector3, open_: bool) -> void:
	var B := _frame(Vector2(c.x, c.z)); var b := SiteKit.new(w, "BloodBasin" if open_ else "BloodPool"); b.far = 380.0; b.recolor = InnerValley.demon_dress()
	var red := Sects.blood_water(); var glow := Mats.glow(Color("e02a20"), 0.9, 1.0, false); var black := SiteKit.tone("monastery_stone_floor", 2.6, Color(0.36, 0.3, 0.3), "basin", 0.7); var iron := _s("iron"); var bone := Mats.plain(Color("b8ac92"), 0.9, 0.0, "bone")
	b.turn(c, [[-0.3, 9.6], [0.05, 9.5]], red, 40)
	if open_: _array(w, "blood", c)
	b.ring(c + Vector3(0, 0.16, 0), 9.4, 10.3, black, 0.4, 44); b.ring(c + Vector3(0, 0.175, 0), 9.75, 9.9, glow, 0.02, 44)
	for k in 4:   # crossings, and the four fangs of rock the chains hang from
		var a := k * PI * 0.5 - B.get_euler().y; b.box(Vector3(3.8, 0.12, 2.2), c + _dir(a) * 8.3 + Vector3(0, 0.12, 0), black, -a, false)
		var ramp := BoxShape3D.new(); ramp.size = Vector3(4.6, 0.3, 2.2); b.shapes.append([ramp, Transform3D(Basis(Vector3.UP, -a), c + _dir(a) * 8.4 + Vector3(0, -0.05, 0))])
		var q := a + PI * 0.25; var o := c + _dir(q) * 11.2; b.crag(o - Vector3(0, 0.4, 0), 1.15, 6.4, 60 + k, black, null, true, 7); b.crack(c + _dir(q) * 10.4 + Vector3(0, 0.05, 0), q, 6.0, 0.4, 14 + k, glow)
		var z := c + _dir(q + PI * 0.5) * 11.2; b.chain(o + Vector3(0, 4.6, 0), z + Vector3(0, 4.6, 0), 1.5, iron, 0.55, 0.12)
		for i in 5: b.skull(o + _dir(q + (i - 2) * 0.5) * (1.5 + 0.3 * (i % 2)) + Vector3(0, -0.05, 0), 0.42, i * 1.3 + k, bone, Mats.plain(Color("1a0c0c"), 1.0))
	for i in 9: b.turn(c + _dir(i * 0.7 + 0.35) * (7.2 + 1.4 * (i % 2)) + Vector3(0, 0.02, 0), [[0.0, 0.34], [0.05, 0.3], [0.1, 0.12]], Mats.plain(Color("8a1218"), 0.05, 0.3, "bubble"), 9)
	for s: float in [-1.0, 1.0]: b.standard(c + B * Vector3(s * 7.6, 0, 9.4), B.get_euler().y, 1.5); b.fire_bowl(c + B * Vector3(s * 4.0, 0, 11.6), Color("ff3a28"), 1.1, false)
	b.lamp(c + Vector3(0, 2.6, 0), Color("ff3a2a"), 0.98, 15.0)
	b.commit()

## Held out over the drop by the Carved Sage: a lotus of the same red stone. You need the sword to reach it.
static func _palm(w: World) -> void:
	var c := w.at(spots.colossus.x, spots.colossus.y); var B := _frame(Vector2.ZERO); var vp := Vector2.ZERO
	for q in Vistas.list(): if q.kind == "colossus": vp = q.pos
	B = _frame(vp); var base := Vistas.ground({pos = vp}); var b := SiteKit.new(w, "SagePalm"); var carve := Sage.dressed(w); var gold := Mats.plain(Color("b8904a"), 0.6, 0.3, "sage_halo")
	var o := Vector3(c.x, base.y + Sage.PALM.y, c.z)
	_array(w, "colossus", o)
	b.turn(o, [[-3.6, 1.0], [-3.0, 1.9], [-1.9, 3.6], [-0.7, 5.2], [-0.1, 5.9], [0.02, 5.8]], carve, 28); var s := CylinderShape3D.new(); s.radius = 5.8; s.height = 1.0; b.shapes.append([s, Transform3D(Basis.IDENTITY, o - Vector3(0, 0.49, 0))]); var u := CylinderShape3D.new(); u.radius = 3.4; u.height = 3.0; b.shapes.append([u, Transform3D(Basis.IDENTITY, o - Vector3(0, 2.4, 0))])
	for r: Array in [[14, 5.7, 0.3, 1.5, 0.0], [14, 5.0, -1.3, 1.6, 0.5]]:   # two rows of petals
		for k in r[0]:
			var a: float = (k + r[4]) * TAU / r[0]; b.mesh(Vistas._sph(), carve, Transform3D(Basis.from_euler(Vector3(-0.75, a, 0)) * Basis.from_scale(Vector3(1.35, 0.42, r[3])), o + Vector3(sin(a) * r[1], r[2] - 0.5, cos(a) * r[1])))
	b.ring(o + Vector3(0, 0.06, 0), 5.45, 5.65, gold, 0.1, 40)
	for k in 6: var a := (k + 0.5) * TAU / 6.0; b.turn(o + _dir(a) * 5.4 * 1.0, [[0.0, 0.2], [0.24, 0.14], [0.32, 0.3], [0.42, 0.3]], gold, 8); b.fire(o + _dir(a) * 5.4 + Vector3(0, 0.38, 0), 0.5, Color("ffc870"), 0.6)
	b.lamp(o + Vector3(0, 2.4, 0), Color("ffd8a0"), 0.95, 14.0)
	b.commit()

# ───────────── for the body ─────────────
## The middle of the bandits' camp, where they settle their quarrels round the fire. They will not leave you to it.
static func _pit(w: World) -> void:
	var c := w.at(spots.camp.x, spots.camp.y); var b := SiteKit.new(w, "FightingPit"); b.far = 240.0; var log := Mats.pbr("wood_floor_worn", 1.5, Color("5a4434")); var iron := _s("iron"); var bone := Mats.plain(Color("c4b898"), 0.9, 0.0, "bone")
	_ring(w, "camp", c)
	for i in 44:   # a low ring of stakes, open to the four winds
		var a := i * TAU / 44.0
		if absf(fposmod(a + PI * 0.25, PI * 0.5) - PI * 0.25) < 0.2: continue
		b.beam(_gd(c, a, 8.5, -0.3), _gd(c, a, 8.9, 0.75 + 0.3 * fposmod(i * 0.618, 1.0)), 0.24, log, -1.0, 0.45)
	for k in 4:
		var a := (k + 0.5) * PI * 0.5; b.beam(_gd(c, a - 0.62, 8.65, 0.55), _gd(c, a, 8.75, 0.62), 0.13, log); b.beam(_gd(c, a, 8.75, 0.62), _gd(c, a + 0.62, 8.65, 0.55), 0.13, log)
		var p := _gd(c, a, 9.0); b.turn(p, [[-0.3, 0.13], [2.7, 0.1]], log, 7); b.skull(p + Vector3(0, 2.6, 0), 0.62, PI * 0.5 - a, bone, Mats.plain(Color("1a0c0c"), 1.0)); b.box(Vector3(0.5, 1.1, 0.04), p + _dir(a) * -0.12 + Vector3(0, 1.75, 0), Mats.cloth(Color("6a1c14"), "camp"), PI * 0.5 - a, false)
	for q: Array in [[0.35, 10.6], [2.0, 10.4], [4.1, 10.6]]:   # logs to sit and jeer on
		var p := _gd(c, q[0], q[1], 0.28); var t := _dir(q[0] + PI * 0.5) * 1.5; _limb(b, [p - t, p + t], [0.34, 0.3], log, 9)
	for q: Array in [[0.9, 5.8, false], [2.3, 6.0, true], [3.5, 5.6, false], [5.4, 6.1, true]]: _weight(b, _gd(c, q[0], q[1]), q[0] * 2.0, 1.0, q[2])
	var p0 := _gd(c, 2.75, 6.6); var p1 := _gd(c, 3.15, 6.6)   # two posts and the chain men are tied to
	for p: Vector3 in [p0, p1]: b.turn(p, [[-0.3, 0.2], [2.3, 0.17], [2.32, 0.24], [2.45, 0.22]], log, 8); var s := CylinderShape3D.new(); s.radius = 0.2; s.height = 2.4; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.2, 0))])
	b.chain(p0 + Vector3(0, 2.0, 0), p1 + Vector3(0, 2.0, 0), 0.8, iron, 0.34); b.stamp("sword_rack", _gd(c, 1.18, 10.4), PI * 0.5 - 1.18 + PI, Vector3.ONE * 1.1); _drum(b, _gd(c, 5.0, 10.4), PI * 0.5 - 5.0, 0.95)
	b.commit(); w.train_zones[-1].pos.y = c.y

## Pine Crossing's timber yard: stumps, stacked trunks, and one hung up to be stopped with the chest.
static func _logs(w: World) -> void:
	var c := w.at(spots.pine.x, spots.pine.y); var b := SiteKit.new(w, "TimberYard"); b.far = 260.0; var bark := SiteKit.tone("wood_floor_worn", 1.6, Color(0.6, 0.5, 0.38), "log", 0.7); var cut := SiteKit.tone("wood_floor_worn", 0.7, Color(1.5, 1.2, 0.8), "logcut", 0.35); var wood := Mats.dark_wood(); var iron := _s("steel")
	_ring(w, "pine", c); _round(b, c, 7.2, Mats.pbr("forest_leaves_02", 2.2, Color("c0a070"), -1.0, "chips"))
	var trunk := func(a: Vector3, z: Vector3, r: float) -> void:   # a sawn log: bark outside, pale ends
		_limb(b, [a, z], [r, r * 0.94], bark, 9); var ax := (z - a).normalized(); var X := Basis(Quaternion(Vector3.UP, ax)); b.turn(z, [[-0.02, r * 0.86], [0.015, r * 0.84]], cut, 9, X); b.turn(a, [[-0.015, r * 0.86], [0.02, r * 0.84]], cut, 9, X)
	for k in 9:   # the ring: stumps, an axe left in every third
		var a := k * TAU / 9.0 + 0.2; var p := _gd(c, a, 6.8); var h := 0.5 + 0.35 * fposmod(k * 0.618, 1.0); b.turn(p, [[-0.3, 0.62], [0.08, 0.5], [h, 0.42]], bark, 9); b.turn(p, [[h - 0.03, 0.38], [h + 0.02, 0.37]], cut, 9)
		var s := CylinderShape3D.new(); s.radius = 0.45; s.height = h; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0))])
		if k % 3 == 0: var o := p + Vector3(0.05, h + 0.02, 0); b.beam(o + Vector3(0.0, 0.1, 0), o + _dir(a + 1.0) * 0.62 + Vector3(0, 0.62, 0), 0.06, cut); b.box(Vector3(0.34, 0.2, 0.06), o + Vector3(0, 0.08, 0), iron, -a - 1.0, false)
	for q: Array in [[0.75, 10.0, 4.4], [3.6, 10.2, 5.2]]:   # stacks, chocked with stakes
		var e := _dir(q[0]); var t: Vector3 = _dir(q[0] + PI * 0.5) * q[2] * 0.5; var o := _gd(c, q[0], q[1])
		for row in 3:
			for i in 4 - row: var m := o + e * ((i - (3 - row) * 0.5) * 0.84) + Vector3(0, 0.4 + row * 0.72, 0); trunk.call(m - t, m + t, 0.41)
		for s: float in [-1.0, 1.0]: for u: float in [-0.7, 0.7]: b.beam(o + e * s * 2.0 + t * u - Vector3(0, 0.2, 0), o + e * s * 1.8 + t * u + Vector3(0, 1.0, 0), 0.14, wood)
	# the ram: a trunk on ropes in a frame at the ring's edge
	var f := _gd(c, 2.2, 5.0); var fy := 2.2; var F := Basis(Vector3.UP, -fy)
	for x: float in [-1.3, 1.3]:
		for z: float in [-1.0, 1.0]: _limb(b, [f + F * Vector3(x, -0.2, z), f + F * Vector3(x, 3.1, z * 0.15)], [0.13, 0.1], wood, 7)
	b.beam(f + F * Vector3(-1.7, 3.05, 0), f + F * Vector3(1.7, 3.05, 0), 0.22, wood); trunk.call(f + F * Vector3(-1.9, 1.3, 0), f + F * Vector3(1.9, 1.3, 0), 0.34)
	for x: float in [-1.0, 1.0]: b.beam(f + F * Vector3(x, 3.0, 0), f + F * Vector3(x, 1.0, 0), 0.06, _rope()); b.turn(f + F * Vector3(x, 1.3, 0) - F.x * 0.09, [[0, 0.38], [0.18, 0.38]], iron, 10, F * Basis(Vector3.BACK, -PI * 0.5))
	var h := _gd(c, 5.35, 9.0); var H := Basis(Vector3.UP, 0.6)   # the sawhorse
	for x: float in [-0.9, 0.9]: for z: float in [-1.0, 1.0]: b.beam(h + H * Vector3(x, 0, z * 0.6), h + H * Vector3(x, 1.25, -z * 0.35), 0.12, wood)
	trunk.call(h + H * Vector3(-1.9, 1.05, 0), h + H * Vector3(1.9, 1.05, 0), 0.3); b.box(Vector3(0.03, 0.5, 1.5), h + H * Vector3(0.35, 1.3, 0), iron, 0.6, false)
	for i in 5: b.lump(_gd(c, 1.6 + i * 0.13, 8.6 + 0.4 * (i % 2), 0.12), Vector3(0.6, 0.24, 0.2), 90 + i, cut, null, 5)
	for a: float in [0.2, 4.4]: b.path_light(_gd(c, a, 8.2), 1.0)
	b.commit(); w.flora.tree("pine", _gd(c, 1.75, 13.5), 0.7); w.flora.tree("fir", _gd(c, 4.7, 13.0), 0.8)

## The market's fighting stage: planks, red posts, lanterns strung overhead. Bets are taken beside the drum.
static func _stage(w: World) -> void:
	var c := w.at(spots.red.x, spots.red.y); var b := SiteKit.new(w, "LanternStage"); b.far = 380.0; var d := SiteKit.new(w, "LanternStageDetail"); d.far = 200.0; var plank := SiteKit.tone("wood_floor_worn", 1.8, Color(1.1, 0.86, 0.62), "stage", 0.6); var gold := _s("gold"); var red := Mats.lacquer()
	var top := c + Vector3(0, 0.36, 0); var hull := PackedVector3Array()
	b.turn(c, [[-0.4, 8.9], [0.0, 8.9], [0.34, 7.6]], Mats.court_floor(), 32); b.turn(top, [[-0.2, 7.3], [0.0, 7.3]], plank, 32); b.ring(top + Vector3(0, 0.02, 0), 6.9, 7.34, red, 0.14, 40); b.ring(top + Vector3(0, 0.025, 0), 6.72, 6.86, gold, 0.04, 40); b.ring(top + Vector3(0, 0.02, 0), 2.3, 2.5, red, 0.03, 32)
	for i in 32: hull.append(c + _dir(i * TAU / 32.0) * 9.0 - Vector3(0, 0.3, 0)); hull.append(c + _dir(i * TAU / 32.0) * 9.0); hull.append(top + _dir(i * TAU / 32.0) * 7.5)
	b._hull(hull); _ring(w, "red", top)
	var mast := []
	for k in 8:
		var a := (k + 0.5) * TAU / 8.0; var p := top + _dir(a) * 7.1; mast.append(p + Vector3(0, 4.7, 0)); b.turn(p, [[-0.1, 0.3], [0.2, 0.3], [0.28, 0.2], [4.6, 0.15], [4.7, 0.24], [4.8, 0.2], [5.05, 0.02]], red, 9); b.turn(p, [[0.9, 0.22], [1.0, 0.22]], gold, 9); b.turn(p, [[4.2, 0.2], [4.3, 0.2]], gold, 9)
		var s := CylinderShape3D.new(); s.radius = 0.24; s.height = 4.7; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.35, 0))])
		if k % 2 == 0: b.box(Vector3(0.7, 2.4, 0.04), p + _dir(a) * 0.3 + Vector3(0, 2.9, 0), Mats.cloth(Color("8a1c18"), "stage"), PI * 0.5 - a, false)
	var rope := Mats.cloth(Color("6a5030"), "ropedark")
	for k in 8:   # strings of lanterns: round the ring, and across it in a star
		for q: Array in [[(k + 1) % 8, 0.45, [0.5]], [(k + 3) % 8, 1.0, [0.24, 0.5, 0.76]]]:
			var a: Vector3 = mast[k]; var z: Vector3 = mast[q[0]]; var last := a
			for i in range(1, 9): var t := i / 8.0; var p := a.lerp(z, t) - Vector3(0, q[1] * 4.0 * t * (1.0 - t), 0); d.beam(last, p, 0.035, rope); last = p
			for t: float in q[2]: d.lantern(a.lerp(z, t) - Vector3(0, q[1] * 4.0 * t * (1.0 - t), 0), k * 0.7, 0.62, Color("ff6a40"), 0.5 if k % 2 == 0 else 0.0)
	_drum(b, _gd(c, 2.6, 10.8), PI * 0.5 - 2.6, 1.2); var tb := _gd(c, 1.75, 10.6)   # the drum, the bookmaker's table
	b.box(Vector3(2.2, 0.9, 1.0), tb + Vector3(0, 0.45, 0), Mats.dark_wood(), PI * 0.5 - 1.75); b.box(Vector3(2.4, 0.5, 1.1), tb + Vector3(0, 0.72, 0), Mats.cloth(Color("7a1c18"), "stage2"), PI * 0.5 - 1.75, false)
	for i in 3: d.turn(tb + Basis(Vector3.UP, PI * 0.5 - 1.75) * Vector3(-0.6 + i * 0.5, 0.97, 0.1), [[0, 0.09], [0.05 + 0.06 * i, 0.09]], gold, 8)
	var gt := _gd(c, 0.0, 10.4); var T := Basis(Vector3.UP, PI * 0.5)   # the name over the way in, from the market
	for x: float in [-1.0, 1.0]: _limb(b, [gt + T * Vector3(x * 2.2, -0.2, 0), gt + T * Vector3(x * 2.2, 4.0, 0)], [0.17, 0.14], red, 8); d.lantern(gt + T * Vector3(x * 1.6, 3.35, 0), 0.0, 0.85, Color("ff6a40"))
	b.beam(gt + T * Vector3(-2.8, 3.8, 0), gt + T * Vector3(2.8, 3.8, 0), 0.24, red); b.beam(gt + T * Vector3(-2.4, 3.2, 0), gt + T * Vector3(2.4, 3.2, 0), 0.14, _s("trim")); b.box(Vector3(1.9, 0.95, 0.14), gt + Vector3(0, 4.35, 0), Mats.dark_wood(), PI * 0.5, false)
	b.roof(gt + Vector3(0, 4.85, 0), PI * 0.5, 2.3, 0.8, 0.6, 0.5, false); _text(b, gt + T * Vector3(0, 4.35, 0.08), T, "擂台", Color("e8c070"), 0.78); _text(b, gt + T * Vector3(0, 4.35, -0.08), T * Basis(Vector3.UP, PI), "擂台", Color("e8c070"), 0.78)
	b.lamp(top + Vector3(0, 3.6, 0), Color("ff8a50"), 0.98, 16.0)
	b.commit(); d.commit()

## Ashen Hamlet burns charcoal for half the outer lands. Between the kilns the air itself is a trial.
static func _kilns(w: World) -> void:
	var c := w.at(spots.ashen.x, spots.ashen.y); var b := SiteKit.new(w, "CinderKilns"); b.far = 320.0; var clay := SiteKit.tone("mossy_stone_wall", 1.8, Color(0.92, 0.72, 0.56), "kiln", 0.85); var soot := Mats.plain(Color("171312"), 1.0); var ember := Mats.glow(Color("ff5a1c"), 1.4, 1.0, false); var coal := Mats.plain(Color("1e1a19"), 0.8, 0.1, "coal")
	_ring(w, "ashen", c)
	for q: Array in [[0.3, 10.6, 1.0], [2.35, 10.8, 1.15], [4.35, 10.4, 0.92]]:
		var k: float = q[2]; var p := _gd(c, q[0], q[1]); var e := -_dir(q[0]); var yaw := atan2(e.x, e.z)
		b.turn(p, [[-0.4, 2.7 * k], [0.7 * k, 2.7 * k], [1.7 * k, 2.4 * k], [2.6 * k, 1.8 * k], [3.3 * k, 1.0 * k], [3.5 * k, 0.62 * k], [4.3 * k, 0.55 * k], [4.35 * k, 0.7 * k], [4.6 * k, 0.7 * k]], clay, 16); b.turn(p, [[4.59 * k, 0.5 * k], [4.62 * k, 0.48 * k]], soot, 10)
		for r: float in [0.9, 2.1]: b.turn(p, [[r * k, (2.68 if r < 1.0 else 2.2) * k], [(r + 0.12) * k, (2.68 if r < 1.0 else 2.18) * k]], _s("iron"), 16)
		var m := p + e * 2.62 * k   # the mouth: an arch of brick, and the fire inside it
		b.box(Vector3(1.5, 1.5, 0.5) * k, m + Vector3(0, 0.72 * k, 0), clay, yaw, false); b.box(Vector3(1.0, 1.05, 0.1) * k, m + e * 0.24 * k + Vector3(0, 0.62 * k, 0), ember, yaw, false); b.box(Vector3(1.7, 0.24, 0.7) * k, m + Vector3(0, 1.5 * k, 0), Mats.wall_stone(), yaw, false)
		b.fire(m + e * 0.3 * k + Vector3(0, 0.12, 0), 0.95 * k, Color("ff8a3a"), 1.6); b.lamp(m + e * 1.0 + Vector3(0, 1.0, 0), Color("ff7a30"), 0.95, 9.0); w._smoke(p + Vector3(0, 4.7 * k, 0))
		var s := CylinderShape3D.new(); s.radius = 2.65 * k; s.height = 3.4 * k; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.6 * k, 0))]); b.crack(c + e * -4.4 + Vector3(0, 0.05, 0), q[0], 3.4, 0.34, int(q[0] * 10), ember)
	for k in 8:   # the ring: slag heaps still alight inside
		var a := (k + 0.5) * TAU / 8.0; var p := _gd(c, a, 6.9); b.lump(p + Vector3(0, 0.2, 0), Vector3(1.2, 0.9, 1.1), 20 + k, coal, null, 8); b.lump(p + Vector3(0, 0.36, 0), Vector3(0.74, 0.76, 0.7), 60 + k, ember, coal, 7)
	for q: Array in [[1.3, 10.2, 1.5], [3.4, 10.6, 1.3], [5.4, 10.2, 1.7]]:   # charcoal, and the wood waiting its turn
		for i in 9: b.lump(_gd(c, q[0], q[1], 0.15) + _dir(i * 2.4) * 0.35 * sqrt(i) * q[2] * 0.8 + Vector3(0, 0.36 * maxf(0.0, 1.5 - 0.2 * i), 0), Vector3(1.0, 0.7, 0.9), 100 + i + int(q[1] * 9), coal, null, 6)
	var o := _gd(c, 3.4, 13.4)
	for i in 12: b.beam(o + Vector3(-1.4, 0.16 + (i / 4) * 0.3, (i % 4 - 1.5) * 0.34), o + Vector3(1.4, 0.16 + (i / 4) * 0.3, (i % 4 - 1.5) * 0.34), 0.28, _s("bark"))
	for q: Array in [[1.0, 5.6, false], [3.9, 5.4, true]]: _weight(b, _gd(c, q[0], q[1]), q[0], 1.05, q[2])
	b.commit()

## Under the Hanging Cloud Monastery: the court where the monks harden themselves, round a bell of black iron.
static func _bells(w: World) -> void:
	var c := w.at(spots.hanging.x, spots.hanging.y); var vp := _vista("hanging"); var B := _frame(vp); var yaw := B.get_euler().y; var b := SiteKit.new(w, "BellCourt"); b.far = 380.0; var red := Mats.lacquer(); var gold := _s("gold"); var iron := _s("iron")
	_round(b, c, 8.4, Mats.court_floor(), Mats.wall_stone(), 0.6); b.ring(c + Vector3(0, 0.055, 0), 5.9, 6.2, red, 0.03, 40); _ring(w, "hanging", c)
	# the bell in its frame, at the back of the court; the beam that strikes it
	var o := c + B * Vector3(0, 0, -9.4); var h := 4.6
	for x: float in [-1.0, 1.0]: b.column(o + B * Vector3(x * 2.3, 0, 0), h, 0.2); b.beam(o + B * Vector3(x * 2.3, 0.3, 1.3), o + B * Vector3(x * 2.3, 2.4, 0), 0.18, red); b.beam(o + B * Vector3(x * 2.3, 0.3, -1.3), o + B * Vector3(x * 2.3, 2.4, 0), 0.18, red)
	b.beam(o + B * Vector3(-3.1, h - 0.15, 0), o + B * Vector3(3.1, h - 0.15, 0), 0.36, red, 0.44); b.roof(o + Vector3(0, h + 0.1, 0), yaw, 3.6, 1.7, 1.25, 0.5, false)
	b.turn(o, [[1.0, 1.02], [1.08, 1.06], [1.3, 0.96], [2.2, 0.84], [2.9, 0.74], [3.25, 0.5], [3.4, 0.14]], iron, 16); for y: float in [1.45, 2.25, 2.85]: b.turn(o, [[y, 0.98 - (y - 1.3) * 0.13], [y + 0.07, 0.98 - (y - 1.3) * 0.13]], gold, 16)
	b.beam(o + Vector3(0, 3.35, 0), o + Vector3(0, h - 0.2, 0), 0.14, iron); var hit := o + B * Vector3(-3.4, 1.5, 0); b.beam(hit, o + B * Vector3(-1.4, 1.5, 0), 0.3, Mats.dark_wood()); for x: float in [-3.0, -1.9]: b.beam(o + B * Vector3(x, h - 0.2, 0), o + B * Vector3(x, 1.6, 0), 0.04, _rope())
	var bs := CylinderShape3D.new(); bs.radius = 1.0; bs.height = 2.4; b.shapes.append([bs, Transform3D(Basis.IDENTITY, o + Vector3(0, 2.2, 0))])
	for k in 10:   # the ring: iron-shod posts, polished by shins and forearms, a rope of prayer flags between
		var a := (k + 0.5) * TAU / 10.0; var p := c + _dir(a) * 7.0; var tall := 1.7 if k % 2 else 1.15; b.turn(p, [[-0.2, 0.26], [0.16, 0.26], [0.24, 0.19], [tall, 0.18]], red, 9); b.turn(p, [[tall, 0.24], [tall + 0.12, 0.24], [tall + 0.24, 0.1]], iron, 9); b.turn(p, [[0.75, 0.21], [0.87, 0.21]], gold, 9)
	for x: float in [-1.0, 1.0]:   # wooden men in two files, stone locks, incense, the monastery's banners
		for z: float in [-2.6, 0.6]: w._dummy(c + B * Vector3(x * 4.4, 0, z), yaw + x * PI * 0.5)
		b.standard(c + B * Vector3(x * 4.2, 0, -8.8), yaw, 1.5); b.fire_bowl(c + B * Vector3(x * 6.2, 0, 7.6), Color("ffb060"), 1.05)
		for i in 3: _weight(b, c + B * Vector3(x * (8.9 + 0.1 * i), 0, -2.4 + i * 1.5), yaw + PI * 0.5, 0.9 + 0.2 * i, i == 1)
	b.stamp("censer", c + B * Vector3(0, 0.03, -6.6), yaw, Vector3.ONE * 1.1)
	b.commit()
static func _vista(kind: String) -> Vector2:
	for q in Vistas.list(): if q.kind == kind: return q.pos
	return Vector2.ZERO

## At the foot of the Long Wall: what the garrison left behind when the wall lost its enemy.
static func _drill(w: World) -> void:
	var c := w.at(spots.wall.x, spots.wall.y); var B := _frame(_vista("wall")); var yaw := B.get_euler().y; var b := SiteKit.new(w, "DrillYard"); b.far = 340.0; var wood := Mats.dark_wood(); var steel := _s("steel"); var iron := _s("iron"); var straw := Mats.pbr("forest_leaves_02", 0.9, Color("c8ac68"), -1.0, "straw")
	_round(b, c, 8.6, SiteKit.tone("stony_dirt_path", 2.6, Color(1.35, 1.28, 1.16), "drill", 0.6)); _ring(w, "wall", c)
	for k in 10:   # the ring: shields propped on spears driven into the ground
		var a := (k + 0.5) * TAU / 10.0; var p := _gd(c, a, 7.5); var e := _dir(a); var top := p + e * 0.35 + Vector3(0, 2.7, 0)
		b.beam(p - Vector3(0, 0.3, 0) - e * 0.05, top, 0.08, wood); b.turn(top, [[0, 0.05], [0.1, 0.11], [0.5, 0.005]], steel, 4, Basis(Quaternion(Vector3.UP, (top - p).normalized()))); b.lump(top - Vector3(0, 0.1, 0), Vector3(0.2, 0.24, 0.2), k, Mats.cloth(Color("8a2418"), "tassel"), null, 6)
		var X := Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, PI * 0.5 + 0.24); b.turn(p + e * -0.12 + Vector3(0, 0.75, 0), [[-0.05, 0.62], [0.02, 0.62], [0.08, 0.4], [0.14, 0.16], [0.24, 0.05]], wood if k % 2 else Mats.lacquer(), 12, X); b.turn(p + e * -0.12 + Vector3(0, 0.75, 0), [[-0.06, 0.66], [0.03, 0.66], [0.04, 0.58]], iron, 12, X)
	for i in 3:   # archery butts against the wall side
		var p := c + B * Vector3(-4.2 + i * 4.2, 0, -10.6); p.y = Terrain.h(p.x, p.z); var X := B * Basis(Vector3.RIGHT, PI * 0.5 - 0.18)
		b.turn(p + Vector3(0, 1.5, 0), [[-0.22, 0.95], [0.2, 0.95]], straw, 16, X); for q: Array in [[0.21, 0.72, Color("d8ccb0")], [0.225, 0.46, Color("9a2a1c")], [0.24, 0.2, Color("d8ccb0")]]: b.turn(p + Vector3(0, 1.5, 0), [[0.1, q[1]], [q[0], q[1]]], Mats.plain(q[2], 0.9, 0.0, "butt"), 16, X)
		for x: float in [-0.7, 0.7]: b.beam(p + B * Vector3(x, 0, 0.35), p + B * Vector3(x * 0.7, 2.3, -0.3), 0.11, wood)
		b.beam(p + B * Vector3(0, 0, -1.2), p + B * Vector3(0, 2.0, -0.3), 0.11, wood)
		for j in 3: var hit := p + X * Vector3(0.3 * sin(j * 2.0 + i), 0.24, 0.3 * cos(j * 2.6 + i)) + Vector3(0, 1.5, 0); b.beam(hit, hit + X * Vector3(0.03, 0.62, 0.05), 0.035, wood); b.box(Vector3(0.1, 0.1, 0.16), hit + X * Vector3(0.03, 0.6, 0.05), Mats.cloth(Color("d8d0c0"), "fletch"), yaw, false)
	for x: float in [-1.0, 1.0]:   # sharpened barricades, spear racks, watchfires
		var o := c + B * Vector3(x * 11.4, 0, 0.5); o.y = Terrain.h(o.x, o.z); _limb(b, [o + B * Vector3(0, 0.75, -2.6), o + B * Vector3(0, 0.75, 2.6)], [0.17, 0.17], wood)
		for i in 7: var z := -2.4 + i * 0.8; b.beam(o + B * Vector3(-0.95, -0.05, z), o + B * Vector3(0.85, 1.5, z), 0.13, wood, -1.0, 0.3); b.beam(o + B * Vector3(0.95, -0.05, z + 0.3), o + B * Vector3(-0.85, 1.5, z + 0.3), 0.13, wood, -1.0, 0.3)
		b.fire_bowl(c + B * Vector3(x * 6.4, 0, 8.4), Color("ffa040"), 1.25); b.stamp("sword_rack", c + B * Vector3(x * 9.0, 0, -6.6), yaw - x * 0.7, Vector3.ONE * 1.15)
		var f := c + B * Vector3(x * 9.6, 0, 6.4); f.y = Terrain.h(f.x, f.z); b.turn(f, [[-0.3, 0.12], [6.4, 0.07], [6.5, 0.14], [6.9, 0.01]], wood, 8); b.beam(f + Vector3(0, 6.1, 0), f + B * Vector3(1.7, 6.1, 0), 0.08, wood); b.box(Vector3(1.6, 2.6, 0.05), f + B * Vector3(0.95, 4.75, 0), Mats.cloth(Color("4a5a64"), "garrison"), yaw, false); b.box(Vector3(1.62, 0.22, 0.06), f + B * Vector3(0.95, 5.95, 0), Mats.cloth(Color("b08a40"), "garrisontrim"), yaw, false); _text(b, f + B * Vector3(0.95, 4.8, 0.05), B, "戍", Color("e0d4b8"), 1.1)
	for i in 10: b.lump(c + B * Vector3(-7.6 + 0.62 * (i % 4) + 0.3 * (i / 4), 0.34 + 0.5 * (i / 4), 9.6 + 0.55 * ((i / 2) % 2)), Vector3(0.72, 0.7, 0.72), 300 + i, Mats.court_floor(), null, 9)   # catapult shot
	for q: Array in [[2.4, 5.6, true], [5.2, 5.9, false], [0.4, 5.8, true]]: _weight(b, _gd(c, q[0], q[1], 0.03), q[0] * 1.7, 1.1, q[2])
	b.commit()

## Before the Iron Fang Hall: a ring of tusks from things that lost there.
static func _beasts(w: World) -> void:
	_beast_ring(w, w.at(spots.fang.x, spots.fang.y), true); _beast_ring(w, w.at(_in(Terrain.SECT_HOMES.fang.pos, 0.0, 8.0).x, _in(Terrain.SECT_HOMES.fang.pos, 0.0, 8.0).y), false)
## `open_`: the pit outside the gate that anyone may train in. The other is the sect's own arena, in the middle of its court.
static func _beast_ring(w: World, c: Vector3, open_: bool) -> void:
	var B := _frame(Vector2(c.x, c.z)); var yaw := B.get_euler().y; var b := SiteKit.new(w, "BeastPit" if open_ else "FangArena"); b.far = 380.0
	var ivory := Sects.bone(); var iron := _s("iron"); var hide := Mats.cloth(Color("7a5430"), "hide"); var dirt := SiteKit.tone("stony_dirt_path", 2.8, Color(1.25, 1.06, 0.84), "beastpit", 0.75); var wood := Mats.dark_wood(); var dark := Mats.plain(Color("1a0c0c"), 1.0)
	_round(b, c, 9.2, dirt, Mats.wall_stone(), 0.7)
	if open_: _ring(w, "fang", c)
	for k in 12:   # tusks curving over the ring, bound with iron; two are left out at the front, where you come in
		var a := (k + 0.5) * TAU / 12.0 + PI * 0.5 - yaw
		if absf(angle_difference(a, PI * 0.5 - yaw)) < 0.3 : continue
		var H := 4.6 if k % 2 == 0 else 3.4; var e := _dir(a); var p := c + e * 8.5
		_limb(b, [p - Vector3(0, 0.3, 0), p + e * 0.7 + Vector3(0, H * 0.35, 0), p + e * 0.5 + Vector3(0, H * 0.7, 0), p - e * 0.7 + Vector3(0, H, 0)], [0.46, 0.4, 0.26, 0.02], ivory, 9); b.turn(p, [[-0.1, 0.75], [0.3, 0.68], [0.36, 0.5]], Mats.wall_stone(), 9); b.turn(p + e * 0.5 + Vector3(0, H * 0.27, 0), [[-0.1, 0.46], [0.1, 0.46]], iron, 9)
	var g := c + B * Vector3(0, 0, 9.4)   # the way in: a jaw
	for x: float in [-1.0, 1.0]: _limb(b, [g + B * Vector3(x * 2.6, -0.3, 0), g + B * Vector3(x * 3.3, 2.4, 0), g + B * Vector3(x * 2.4, 4.8, 0), g + B * Vector3(x * 0.3, 6.0, 0.2)], [0.55, 0.5, 0.36, 0.08], ivory, 10); b.skull(g + B * Vector3(x * 4.6, 0, 0.3), 1.5, yaw - x * 0.3, ivory, dark)
	b.skull(g + Vector3(0, 5.2, 0), 1.7, yaw, ivory, Mats.glow(Color("ffa030"), 1.6, 1.0, false)); for x: float in [-1.0, 1.0]: b.tube([g + B * Vector3(x * 0.5, 6.4, 0), g + B * Vector3(x * 1.5, 6.9, 0.1), g + B * Vector3(x * 1.9, 8.0, 0.4)], [0.24, 0.17, 0.02], ivory, 7)
	for q: Array in [[0.5, 5.7], [2.2, 5.5], [3.9, 5.8], [5.6, 5.4]] if open_ else []:   # clawing posts, wound with hide and scored to the core
		var p: Vector3 = c + _dir(q[0]) * q[1]; b.turn(p, [[-0.2, 0.34], [2.5, 0.27], [2.6, 0.1]], wood, 9); for y: float in [0.5, 1.5]: b.turn(p, [[y, 0.37], [y + 0.55, 0.36]], hide, 9)
		for i in 4: b.beam(p + _dir(q[0] + PI + i * 0.2 - 0.3) * 0.33 + Vector3(0, 2.3, 0), p + _dir(q[0] + PI + i * 0.2 - 0.2) * 0.38 + Vector3(0, 1.1, 0), 0.06, ivory, 0.03, 0.4)
		var s := CylinderShape3D.new(); s.radius = 0.36; s.height = 2.5; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.25, 0))])
	for q: Array in [[1.3, 6.0], [4.7, 6.1]] if open_ else []: var p: Vector3 = c + _dir(q[0]) * q[1]; b.lump(p + Vector3(0, 0.45, 0), Vector3(1.6, 1.3, 1.4), int(q[0] * 10), Mats.court_floor(), null, 8, true); b.chain(p + Vector3(0, 0.9, 0), p + _dir(q[0] + 0.5) * -2.6 + Vector3(0, 0.08, 0), 0.25, iron, 0.4, 0.11)
	for x: float in [-1.0, 1.0]: b.fire_bowl(c + B * Vector3(x * 5.6, 0, 9.8), Color("ffa030"), 1.3); _drum(b, c + B * Vector3(x * 6.4, 0, -9.6), yaw + x * -0.3, 1.25)
	b.commit()

## Among the spires: stumps of the same stone, ground flat by centuries of feet. Miss one and the mountain teaches you.
static func _poles(w: World) -> void:
	var c := w.at(spots.plum.x, spots.plum.y); var b := SiteKit.new(w, "BlossomPoles"); b.far = 320.0; var rock := SiteKit.tone("cliff_side", 3.0, Color(1.16, 1.1, 0.98), "pole", 0.5); var worn := SiteKit.tone("monastery_stone_floor", 2.2, Color(1.1, 1.06, 0.96), "poletop", 0.55); var pink := Mats.plain(Color("e8a0b4"), 0.8, 0.0, "petal")
	_round(b, c, 7.6, SiteKit.tone("stony_dirt_path", 2.6, Color(1.55, 1.5, 1.4), "poleyard", 0.6)); _ring(w, "plum", c)
	var pole := func(p: Vector3, r: float, h: float, seed: int) -> void:
		var rng := RandomNumberGenerator.new(); rng.seed = seed; var m := rng.randf_range(0.76, 0.9)
		b.turn(p, [[-0.3, r * 1.25], [h * 0.3, r * m], [h * 0.75, r * m * 0.94], [h - 0.12, r * 1.02], [h, r]], rock, 8, Basis.IDENTITY, 1.0, rng.randf()); b.turn(p, [[h - 0.02, r * 0.9], [h + 0.03, r * 0.88]], worn, 10)
		var s := CylinderShape3D.new(); s.radius = r; s.height = h + 0.3; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, (h - 0.3) * 0.5, 0))])
	# five to a flower, in two rings that climb: each within a hop of the next
	pole.call(c, 0.85, 1.0, 1)
	for k in 5: pole.call(c + _dir(k * TAU / 5.0) * 2.7, 0.62, 0.5 + 0.25 * k, 10 + k); b.lump(c + _dir(k * TAU / 5.0 + 0.6) * 1.7 + Vector3(0, 0.04, 0), Vector3(0.5, 0.05, 0.4), k, pink, null, 7)
	for k in 10: pole.call(c + _dir((k + 0.5) * TAU / 10.0) * 5.2, 0.52, [0.7, 1.5, 1.1, 1.9, 1.4][k % 5], 30 + k)
	for k in 9: var a := k * TAU / 9.0 + 0.2; b.crag(_gd(c, a, 7.9, -0.4), 0.7, [2.2, 3.4, 1.7][k % 3], 80 + k, rock, null, true, 7)
	for i in 40: var a := i * 2.4; b.box(Vector3(0.12, 0.012, 0.09), c + _dir(a) * 7.0 * sqrt((i + 0.5) / 40.0) + Vector3(0, 0.05, 0), pink, a, false)
	for s: float in [0.6, 3.6]: b.path_light(_gd(c, s, 6.8), 1.05, Color("ffd8b0"))
	# the grove: old plums in two loose rings, a low wall fallen in places, a stone to say whose it was
	for i in 13:
		var a := i * TAU / 13.0 + 0.25; var r := [12.6, 16.8, 14.2][i % 3] as float; var p := _gd(c, a, r, -0.2)
		if Terrain.path_at(p.x, p.z) < 0.05: w.flora.tree("blossom", p, [0.62, 0.8, 0.7, 0.55][i % 4], Color(1.6, 0.9, 1.1), 0.9)
	var st := Mats.wall_stone()
	for q: Array in [[0.5, 0.86, true], [0.98, 1.34, false], [2.3, 2.66, false], [2.78, 3.1, true], [4.0, 4.36, false]]:
		var p0 := _gd(c, q[0], 20.5); var p1 := _gd(c, q[1], 20.5); var y := atan2(-(p1 - p0).z, (p1 - p0).x)
		if Terrain.path_at(p0.x, p0.z) < 0.05 and Terrain.path_at(p1.x, p1.z) < 0.05: b.pier(p0, 2.0, y); b._panel(p0, p1, y, 1.7, q[2], int(q[0] * 10)); b.pier(p1, 2.0 if not q[2] else 1.2, y)
	var e := _gd(c, 5.3, 10.6); var T := Basis.from_euler(Vector3(-0.04, atan2(c.x - e.x, c.z - e.z), 0.05)); b.lump(e + Vector3(0, 0.1, 0), Vector3(1.8, 0.7, 1.3), 5, st)
	b.mesh(_box(Vector3(1.0, 2.4, 0.32)), Mats.court_floor(), Transform3D(T, e + Vector3(0, 1.35, 0))); _text(b, e + T * Vector3(0, 1.85, 0.17), T, "梅", Color("8a2838"), 0.72); _text(b, e + T * Vector3(0, 1.05, 0.17), T, "桩", Color("8a2838"), 0.72)
	var es := BoxShape3D.new(); es.size = Vector3(1.0, 2.5, 0.4); b.shapes.append([es, Transform3D(T, e + Vector3(0, 1.25, 0))])
	b.commit()

# ───────────── the old grounds, fitted to where they lie ─────────────
static func _glade(w: World) -> void:
	var c := w.at(234.7, -52.3); var b := SiteKit.new(w, "PineGlade"); b.far = 260.0; var stone := SiteKit.tone("cliff_side", 2.6, Color(1.05, 1.16, 1.02), "glade", 0.6); var moss := SiteKit.tone("leafy_grass", 1.4, Color(0.58, 0.74, 0.42), "glademoss", 0.5, 0.0); var vow := Mats.cloth(Color("a02c20"), "vow"); var rope := _rope()
	var tops := []
	for k in 7:   # a ring of old stones, roped together with vows
		var a := k * TAU / 7.0 + 0.35; var h: float = [2.6, 1.9, 3.1, 2.2, 2.8, 1.7, 2.4][k]; b.crag(_gd(c, a, 7.7, -0.4), 0.72, h, 210 + k, stone, moss, true, 8); tops.append(_gd(c, a, 7.3, h * 0.55))
	for k in 7:
		if k == 4: continue   # the way in
		var z: Vector3 = tops[(k + 1) % 7]; var last: Vector3 = tops[k]
		for i in range(1, 9):
			var t := i / 8.0; var p := (tops[k] as Vector3).lerp(z, t) - Vector3(0, 1.6 * t * (1.0 - t), 0); b.beam(last, p, 0.09, rope); last = p
			if i % 2 and i < 8: b.box(Vector3(0.13, 0.5, 0.02), p - Vector3(0, 0.28, 0), vow if i % 4 == 1 else Mats.plain(Color("c8c0a8"), 1.0, 0.0, "vow2"), k + i * 0.4, false)
	for i in 16: b.lump(_gd(c, i * 2.4, 6.7 + 1.9 * fposmod(i * 0.618, 1.0), 0.06), Vector3(1.2, 0.36, 1.0), 240 + i, moss, null, 7)
	var way := 4.5 * TAU / 7.0 + 0.35; for s: float in [-0.3, 0.3]: b.path_light(_gd(c, way + s, 7.0), 1.05, Color("b8ffb0"))
	b.commit(); w.flora.tree("pine", _gd(c, 1.0, 11.0), 0.9); w.flora.tree("pine", _gd(c, 2.9, 10.6), 0.75); w.flora.tree("pine", _gd(c, 5.6, 11.6), 0.85)

## A hot spring breaking out through black rock: you stand in it.
static func _ember(w: World) -> void:
	var c := w.at(94.0, 102.8); var b := SiteKit.new(w, "EmberSpring"); b.far = 260.0; var ember := Mats.glow(Color("ff6a24"), 1.3, 1.0, false)
	b.turn(c, [[-0.4, 4.5], [0.05, 4.3]], Mats.plain(Color("6a8a80"), 0.05, 0.3, "hotspring"), 24); _bank(b, c, 4.5, 44, 0.8, 99.0, 0.0, null)
	_basalt(b, c, 6.6, 9, 50)
	for i in 6: b.crack(c + _dir(i * 1.05 + 0.3) * 4.7 + Vector3(0, 0.07, 0), i * 1.05 + 0.3, 3.4, 0.3, 400 + i, ember)
	for i in 3: w._smoke(c + _dir(i * 2.1) * 2.6)
	b.lamp(c + Vector3(0, 0.8, 0), Color("ff8a4a"), 0.9, 9.0); b.commit()
## Clumps of six-sided columns, some with fire still showing between them.
static func _basalt(b: SiteKit, c: Vector3, r: float, n: int, seed: int, hot := true) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var black := SiteKit.tone("cliff_side", 2.2, Color(0.72, 0.72, 0.78), "basalt", 0.55); var ember := Mats.glow(Color("ff5a1c"), 1.4, 1.0, false)
	for k in n:
		var a := (k + 0.5) * TAU / n; var o := _gd(c, a, r); var tall := rng.randf_range(0.9, 2.1)
		for i in 12:
			var p := o + (_dir((i - 3) * TAU / 9.0 + a) * 0.62 if i > 2 else _dir(i * TAU / 3.0 + a) * 0.24); var h := tall * (rng.randf_range(0.9, 1.3) if i < 3 else rng.randf_range(0.2, 0.8)); b.turn(p, [[-0.4, 0.22], [h - 0.05, 0.21], [h, 0.16]], black, 6, Basis.IDENTITY, 1.0, a)
		if hot and k % 2 == 0: b.lump(o - _dir(a) * 0.55 + Vector3(0, 0.1, 0), Vector3(0.7, 0.3, 0.6), seed + k, ember, black, 6)
		var s := CylinderShape3D.new(); s.radius = 0.6; s.height = tall; b.shapes.append([s, Transform3D(Basis.IDENTITY, o + Vector3(0, tall * 0.5, 0))])

## Where a demonic elder burned: the ridge has not grown green since.
static func _scorch(w: World) -> void:
	var c := w.at(-223.5, 279.0); var b := SiteKit.new(w, "ScorchedRidge"); b.far = 320.0; var ember := Mats.glow(Color("ff4a18"), 1.5, 1.0, false); var char_ := SiteKit.tone("wood_floor_worn", 1.6, Color(0.22, 0.2, 0.2), "char", 0.8)
	_basalt(b, c, 7.7, 10, 90)
	for i in 7: b.crack(c + _dir(i * 0.9) * 0.6 + Vector3(0, 0.08, 0), i * 0.9, 5.6, 0.42, 500 + i, ember)
	for q: Array in [[0.7, 11.5, 5.4], [2.4, 12.6, 6.6], [3.6, 11.0, 4.2], [5.1, 12.4, 6.0], [5.9, 14.2, 4.8]]:   # trees that died standing
		var p := _gd(c, q[0], q[1]); var h: float = q[2]; var l := _dir(q[0] * 2.0); _limb(b, [p - Vector3(0, 0.4, 0), p + l * 0.2 + Vector3(0, h * 0.4, 0), p + l * 0.7 + Vector3(0, h, 0)], [0.42, 0.28, 0.05], char_, 7)
		for i in 5: var a: float = i * 2.1 + q[0]; var o := p + l * (0.2 + 0.1 * i) + Vector3(0, h * (0.36 + 0.12 * i), 0); b.tube([o, o + _dir(a) * h * 0.16 + Vector3(0, h * 0.07, 0), o + _dir(a + 0.4) * h * 0.24 + Vector3(0, h * 0.2, 0)], [0.12, 0.07, 0.01], char_, 5)
	var sw := _gd(c, 4.3, 9.6); b.beam(sw - Vector3(0.1, 0.4, 0), sw + Vector3(0.5, 2.0, 0.2), 0.3, _s("steel"), 0.08); b.beam(sw + Vector3(0.1, 1.95, 0.35), sw + Vector3(0.88, 2.0, 0.05), 0.16, _s("gold")); b.beam(sw + Vector3(0.5, 2.0, 0.2), sw + Vector3(0.68, 2.75, 0.28), 0.12, char_)
	b.lamp(c + Vector3(0, 1.0, 0), Color("ff5a20"), 0.98, 13.0); b.commit()

## The coldest corner of the Frost Pass: ice that has never melted, standing round bare trodden rock.
static func _frost(w: World) -> void:
	var c := w.at(36.0, 278.0); var b := SiteKit.new(w, "FrostRing"); b.far = 320.0; var ice := Mats.glow(Color("9cc8e0"), 0.62, 1.0, false); var core := Mats.glow(Color("d8f4ff"), 1.0, 1.0, false); var rng := RandomNumberGenerator.new(); rng.seed = 5
	_round(b, c, 6.4, SiteKit.tone("cliff_side", 4.0, Color(1.1, 1.36, 1.6), "icefloor", 0.35, 0.0)); b.ring(c + Vector3(0, 0.05, 0), 5.9, 6.1, core, 0.03, 40)
	for i in 5: b.crack(c + _dir(i * 1.25) * 1.2 + Vector3(0, 0.05, 0), i * 1.25, 4.2, 0.16, 600 + i, core)
	for k in 9:
		var a := (k + 0.5) * TAU / 9.0; var o := _gd(c, a, 7.3)
		for i in 5:
			var L := rng.randf_range(0.8, 1.7) * (1.9 if i == 0 else 1.0); var ax := (Vector3.UP + _dir(i * 1.4 + a) * (0.12 if i == 0 else rng.randf_range(0.35, 0.8))).normalized(); b.turn(o - ax * 0.2, [[0.0, 0.2], [L * 0.7, 0.24 if i == 0 else 0.16], [L, 0.01]], core if i == 0 and k % 3 == 0 else ice, 6, Basis(Quaternion(Vector3.UP, ax)))
		b.lump(o + Vector3(0, 0.05, 0), Vector3(1.6, 0.6, 1.4), 620 + k, SiteKit.snow(), null, 8); var s := CylinderShape3D.new(); s.radius = 0.5; s.height = 2.2; b.shapes.append([s, Transform3D(Basis.IDENTITY, o + Vector3(0, 1.0, 0))])
	b.lamp(c + Vector3(0, 1.6, 0), Color("bfe4ff"), 0.8, 11.0); b.commit()

## A ring of boulders the torrent could not shift, roped so that nobody is carried off.
static func _ford(w: World) -> void:
	var c := w.at(-28.3, 7.5); var b := SiteKit.new(w, "TorrentFord"); b.far = 260.0; var stone := SiteKit.tone("cliff_side", 2.8, Color(1.0, 1.1, 1.18), "ford", 0.6); var moss := SiteKit.tone("leafy_grass", 1.4, Color(0.6, 0.74, 0.44), "glademoss", 0.5, 0.0); var foam := Mats.plain(Color(0.8, 0.9, 0.92, 0.3), 0.6, 0.0, "foam"); foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var rope := _rope(); var tops := []
	for k in 9:
		var a := k * TAU / 9.0 + 0.15; var p := _gd(c, a, 6.9); var y := maxf(p.y, Terrain.WATER); var h := y - p.y + 1.1 + 0.45 * fposmod(k * 0.618, 1.0)
		b.lump(p + Vector3(0, h * 0.42, 0), Vector3(1.9, h * 1.25, 1.7), 700 + k, stone, moss if p.y > -0.6 else null, 9, true); var o := Vector3(p.x, p.y + h, p.z); tops.append(o + Vector3(0, 0.55, 0)); b.turn(o - Vector3(0, 0.3, 0), [[0, 0.09], [1.0, 0.08], [1.04, 0.13], [1.12, 0.1]], Mats.lacquer(), 7)
		if p.y < -0.4: b.ring(Vector3(p.x, Terrain.WATER + 0.05, p.z), 1.0, 1.28, foam, 0.01, 18)
	for k in 9:
		if k == 6: continue   # the way in, from the bank
		var z: Vector3 = tops[(k + 1) % 9]; var last: Vector3 = tops[k]
		for i in range(1, 7):
			var t := i / 6.0; var p := (tops[k] as Vector3).lerp(z, t) - Vector3(0, 1.2 * t * (1.0 - t), 0); b.beam(last, p, 0.07, rope); last = p
			if i == 3: b.box(Vector3(0.14, 0.45, 0.02), p - Vector3(0, 0.24, 0), Mats.plain(Color("c8c0a8"), 1.0, 0.0, "vow2"), k * 0.7, false)
	b.commit()

## The sect's own yard: worn posts of the courtyard's red, shod in bronze.
static func _yard(w: World) -> void:
	var b := SiteKit.new(w, "SectYard"); b.far = 200.0; var c := Vector3(24, Terrain.SECT_H + 0.15, -122); var red := Mats.lacquer(); var bronze := _s("bronze"); var gold := _s("gold")
	for k in 12:
		var a := (k + 0.5) * TAU / 12.0; var p := c + _dir(a) * 6.3; var h := 1.25 if k % 2 else 0.8
		b.turn(p, [[0.0, 0.32], [0.14, 0.32], [0.2, 0.24]], Mats.wall_stone(), 9); b.turn(p, [[0.18, 0.2], [h, 0.18]], red, 9); b.turn(p, [[0.24, 0.22], [0.34, 0.22]], bronze, 9); b.turn(p, [[h, 0.24], [h + 0.1, 0.24], [h + 0.18, 0.14]], bronze, 9); b.turn(p, [[h + 0.17, 0.1], [h + 0.3, 0.13], [h + 0.42, 0.01]], gold, 8)
		var s := CylinderShape3D.new(); s.radius = 0.22; s.height = h; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0))])
	b.commit()

## A path hall's terrace and proving ring, in the colours and the temper of the path.
static func _hall(w: World, k: String) -> void:
	var ph: Dictionary = Terrain.PATH_HALLS[k]; var B := _frame(ph.pos); var yaw := B.get_euler().y; var b := SiteKit.new(w, "PathGrounds_" + k); b.far = 340.0; var q := Sects.spot(k, Sects.PLAN[k].terrace.x, Sects.PLAN[k].terrace.y); var t := Sects.spot(k, Sects.PLAN[k].ring.x, Sects.PLAN[k].ring.y); var fire: Color = ph.fire
	match k:
		"righteous":   # white stone, lotus lamps, upright swords
			var white := SiteKit.tone("monastery_stone_floor", 3.0, Color(1.4, 1.38, 1.26), "virtue", 0.4); var gold := _s("gold"); _round(b, t, 6.8, white, gold, 0.16)
			for i in 8:
				var a := (i + 0.5) * TAU / 8.0; var p := q + _dir(a) * 7.3; b.turn(p, [[-0.1, 0.36], [0.2, 0.36], [0.3, 0.2], [0.9, 0.16], [1.0, 0.34]], white, 9); for j in 6: b.lump(p + _dir(j * TAU / 6.0) * 0.24 + Vector3(0, 1.14, 0), Vector3(0.2, 0.42, 0.34), i * 7 + j, white, null, 5)
				b.fire(p + Vector3(0, 1.08, 0), 0.5, fire, 0.7)
				var o := t + _dir(a) * 6.2; b.turn(o, [[-0.1, 0.42], [0.35, 0.36], [0.45, 0.24]], white, 8); b.beam(o + Vector3(0, 0.4, 0), o + Vector3(0, 1.9, 0), 0.07, _s("steel"), 0.24, 1.0); b.beam(o + _dir(a) * -0.32 + Vector3(0, 1.9, 0), o + _dir(a) * 0.32 + Vector3(0, 1.9, 0), 0.1, gold); b.beam(o + Vector3(0, 1.9, 0), o + Vector3(0, 2.4, 0), 0.09, Mats.cloth(Color("3a6a9a"), "virtue")); b.turn(o + Vector3(0, 2.4, 0), [[0, 0.05], [0.07, 0.1], [0.16, 0.02]], gold, 7)
		"demonic":   # black stone, violet fire, chains and thorns
			var black := SiteKit.tone("monastery_stone_floor", 2.6, Color(0.38, 0.3, 0.42), "abyss", 0.7); var glow := Mats.glow(fire, 1.0, 1.0, false); _round(b, t, 6.8, black, glow, 0.12); var tips := []; var m := Sects.spot(k, Sects.ABYSS_ISLES[0].x, Sects.ABYSS_ISLES[0].y); var way := atan2(m.z - q.z, m.x - q.x) - 2.0 * TAU / 8.0
			for i in 8:
				var a := way + (i + 0.5) * TAU / 8.0; var p := q + _dir(a) * 7.5; b.crag(p - Vector3(0, 0.3, 0), 0.5, 2.6 if i % 2 else 3.6, 40 + i, black, null, true, 6); tips.append(p + Vector3(0, 1.9, 0)); b.crack(q + _dir(a) * 6.8 + Vector3(0, 0.05, 0), a, 2.6, 0.22, 60 + i, glow)
				var o := t + _dir(a) * 6.2; for j in 3: b.tube([o - Vector3(0, 0.2, 0), o + _dir(a + (j - 1) * 0.9) * 0.4 + Vector3(0, 0.9, 0), o - _dir(a) * 0.5 + _dir(a + (j - 1) * 1.5) * 0.3 + Vector3(0, 1.5 + 0.5 * (j % 2), 0)], [0.2, 0.13, 0.01], _s("iron"), 6)
				b.fire(o + Vector3(0, 0.1, 0), 0.7, fire, 0.7)
			for i in 8: if i != 1: b.chain(tips[i], tips[(i + 1) % 8], 0.7, _s("iron"), 0.4, 0.09)
		"beast":   # bone, hide and driftwood
			var bone := Mats.plain(Color("d0c4a4"), 0.9, 0.0, "bone"); var wood := Mats.dark_wood(); var hide := Mats.cloth(Color("8a5c30"), "hide2"); _round(b, t, 6.8, SiteKit.tone("stony_dirt_path", 2.6, Color(1.3, 1.12, 0.88), "den", 0.7), hide, 0.4)
			for i in 8:
				var a := (i + 0.5) * TAU / 8.0; var p := q + _dir(a) * 7.4
				if i % 2 == 0: b.turn(p, [[-0.3, 0.3], [2.6, 0.24], [2.7, 0.34], [2.85, 0.3]], wood, 8); b.skull(p + Vector3(0, 2.8, 0), 0.9, PI * 0.5 - a + PI, bone, Mats.glow(fire, 1.2, 1.0, false)); for y: float in [0.7, 1.7]: b.turn(p, [[y, 0.36], [y + 0.45, 0.35]], hide, 8); for s: float in [-1.0, 1.0]: b.beam(p + Vector3(0, 2.2, 0), p + _dir(a + PI * 0.5) * s * 0.7 + Vector3(0, 1.5, 0), 0.16, Mats.cloth(Color("d8c090"), "plume"), 0.03, 0.3)
				else: _limb(b, [p - Vector3(0, 0.3, 0), p + _dir(a) * 0.4 + Vector3(0, 1.3, 0), p - _dir(a) * 0.5 + Vector3(0, 2.6, 0)], [0.32, 0.24, 0.02], bone, 8)
				var o := t + _dir(a) * 6.2; b.lump(o + Vector3(0, 0.2, 0), Vector3(1.1, 0.9, 1.0), 80 + i, Mats.wall_stone(), null, 7); for j in 3: var e := _dir(a + PI + (j - 1) * 0.5); b.tube([o + Vector3(0, 0.3, 0), o + e * 0.3 + Vector3(0, 0.95, 0), o + e * 0.75 + Vector3(0, 1.3, 0)], [0.13, 0.1, 0.01], bone, 5)
	b.commit()
