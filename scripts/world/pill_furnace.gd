class_name PillFurnace
extends RefCounted
## The sect's pill furnace, after the great bronze furnaces of the Daoist mountains: three beast legs over an open fire, a round
## belly with the eight trigrams burning in its sides, a dragon wound about it, and a lid built like a little pagoda.
## Round it stands what an alchemist needs within reach.

const TRIGRAMS := [7, 3, 5, 1, 6, 2, 4, 0]   # heaven, lake, fire, thunder, wind, water, mountain, earth: three lines each, 1 unbroken

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))

static func build(w: World, c: Vector3) -> void:
	var b := SiteKit.new(w, "PillFurnace"); var d := SiteKit.new(w, "PillFurnaceDetail"); b.far = 420.0; d.far = 110.0
	var bronze := SiteKit.tone("monastery_stone_floor", 0.9, Color(1.0, 0.82, 0.52), "furnace", 0.6, 0.0); var dark := SiteKit.tone("monastery_stone_floor", 0.9, Color(0.62, 0.54, 0.4), "furnacedark", 0.75, 0.0); var gold := SiteKit.PIECE._surface("gold"); var ember := Mats.glow(Color("ff7a28"), 1.9, 1.0, false); var stone := Mats.wall_stone(); var floor_ := Mats.court_floor()
	var P := func(a: float, r: float, y: float) -> Vector3: return c + _dir(a) * r + Vector3(0, y, 0)
	# the dais, the eight trigrams let into it
	b.turn(c, [[-0.3, 3.5], [0.16, 3.4], [0.2, 3.3]], stone, 8, Basis.IDENTITY, 1.0, PI / 8.0); b.turn(c, [[0.2, 2.9], [0.36, 2.85], [0.4, 2.75]], floor_, 8, Basis.IDENTITY, 1.0, PI / 8.0)
	var hull := PackedVector3Array(); for i in 16: hull.append(P.call(i * TAU / 16.0, 3.75, -0.1)); hull.append(P.call(i * TAU / 16.0, 2.85, 0.4))
	b._hull(hull)
	for i in 8:
		var a := i * TAU / 8.0
		for k in 3:
			for s: float in ([0.0] if TRIGRAMS[i] >> k & 1 else [-0.24, 0.24]): var e := _dir(a + PI * 0.5) * s; d.box(Vector3(0.09, 0.04, 0.84 if s == 0.0 else 0.34), P.call(a, 2.14 + k * 0.17, 0.41) + e, gold, -a, false)
	# the fire
	b.turn(c, [[0.38, 1.1], [0.62, 1.02], [0.62, 0.8], [0.5, 0.74]], stone, 14); b.turn(c, [[0.4, 0.8], [0.56, 0.6], [0.62, 0.1]], ember, 9)
	for i in 6: d.beam(P.call(i * 1.05, 0.7, 0.5), P.call(i * 1.05 + 2.4, 0.3, 0.86), 0.13, Mats.dark_wood())
	for q: Array in [[0.0, 0.0, 0.95], [1.0, 0.36, 0.7], [3.1, 0.38, 0.78], [5.0, 0.34, 0.66]]: b.fire(P.call(q[0], q[1], 0.58), q[2], Color("ff9038"), 0.0)
	b.glow_at(c + Vector3(0, 1.2, 0), Color("ff8a3a"), 1.6)
	# three legs, each out of a beast's mouth
	for i in 3:
		var a := i * TAU / 3.0 + PI / 6.0; var side := _dir(a + PI * 0.5)
		b.tube([P.call(a, 0.98, 2.0), P.call(a, 1.36, 1.72), P.call(a, 1.46, 1.3), P.call(a, 1.3, 0.86), P.call(a, 1.38, 0.56), P.call(a, 1.44, 0.4)], [0.3, 0.29, 0.21, 0.155, 0.18, 0.24], bronze, 9)
		b.lump(P.call(a, 1.4, 1.74), Vector3(0.62, 0.56, 0.6), 31 + i, bronze, null, 10); b.lump(P.call(a, 1.62, 1.62), Vector3(0.36, 0.28, 0.34), 41 + i, bronze, null, 8)
		for s: float in [-1.0, 1.0]:
			d.tube([P.call(a, 1.42, 1.96) + side * s * 0.2, P.call(a, 1.5, 2.12) + side * s * 0.34, P.call(a, 1.38, 2.26) + side * s * 0.36], [0.07, 0.05, 0.01], gold, 6); d.box(Vector3(0.07, 0.06, 0.07), P.call(a, 1.66, 1.8) + side * s * 0.13, ember, -a, false)
			for k in 2: d.tube([P.call(a, 1.52 + k * 0.1, 0.44) + side * s * (0.07 + 0.08 * k), P.call(a, 1.72, 0.41) + side * s * (0.06 + 0.1 * k)], [0.07, 0.02], bronze, 6)
	# the belly
	b.turn(c, [[1.32, 0.3], [1.38, 0.72], [1.56, 1.06], [1.82, 1.3], [2.12, 1.4], [2.42, 1.33], [2.64, 1.14], [2.76, 1.0], [2.8, 1.22], [2.92, 1.26], [2.98, 1.1]], bronze, 28)
	for q: Array in [[1.62, 1.14, 0.05], [2.02, 1.4, 0.05], [2.5, 1.3, 0.06], [2.82, 1.27, 0.06]]: b.turn(c, [[q[0], q[1]], [q[0] + q[2], q[1] + 0.02], [q[0] + q[2] * 2.0, q[1] - 0.01]], gold, 28)
	for i in 8:   # eight mouths in its side, and over each its trigram
		var a := (i + 0.5) * TAU / 8.0; var yaw := PI * 0.5 - a
		b.box(Vector3(0.44, 0.3, 0.12), P.call(a, 1.37, 2.28), dark, yaw, false); b.box(Vector3(0.32, 0.18, 0.14), P.call(a, 1.38, 2.27), ember, yaw, false); for x: float in [-0.08, 0.08]: d.box(Vector3(0.03, 0.2, 0.16), P.call(a, 1.39, 2.27) + _dir(a + PI * 0.5) * x, dark, yaw, false)
		for k in 3:
			for s: float in ([0.0] if TRIGRAMS[i] >> k & 1 else [-0.1, 0.1]): d.box(Vector3(0.34 if s == 0.0 else 0.13, 0.035, 0.05), P.call(a, 1.36 - 0.02 * k, 1.8 + k * 0.065) + _dir(a + PI * 0.5) * s, gold, yaw, false)
	for s: float in [-1.0, 1.0]:   # two upright ears on the rim
		var B := Basis(Vector3.UP, PI * 0.5); var o := c + Vector3(s * 1.2, 2.94, 0); SkyIsle.hoop(b, o + Vector3(0, 0.22, 0), B, 0.3, 0.13, bronze, 14, -0.3, PI + 0.3); SkyIsle.hoop(d, o + Vector3(s * 0.07, 0.22, 0), B, 0.3, 0.05, gold, 14, -0.3, PI + 0.3)
	# the lid
	b.turn(c, [[2.92, 1.08], [3.04, 1.07], [3.2, 0.96], [3.36, 0.72], [3.46, 0.56], [3.5, 0.62], [3.56, 0.6]], bronze, 24); b.turn(c, [[3.02, 1.1], [3.07, 1.1]], gold, 24)
	for i in 8: var a := i * TAU / 8.0; b.tube([P.call(a, 1.0, 3.18), P.call(a, 0.74, 3.38), P.call(a, 0.6, 3.52)], [0.04, 0.04, 0.03], gold, 5); b.beam(P.call(a, 0.44, 3.54), P.call(a, 0.44, 3.86), 0.07, bronze)
	b.turn(c, [[3.55, 0.24], [3.86, 0.24]], ember, 10); b.turn(c, [[3.84, 0.6], [3.88, 0.74], [3.94, 0.7], [4.02, 0.46], [4.16, 0.26], [4.26, 0.15]], dark, 8); for i in 8: var a := (i + 0.5) * TAU / 8.0; d.tube([P.call(a, 0.42, 4.02), P.call(a, 0.72, 3.94), P.call(a, 0.86, 4.04)], [0.03, 0.035, 0.01], gold, 5)
	b.turn(c, [[4.24, 0.1], [4.3, 0.2], [4.42, 0.23], [4.52, 0.1], [4.58, 0.14], [4.66, 0.15], [4.76, 0.05], [4.94, 0.01]], gold, 12)
	# the dragon: tail at a leg, twice about the belly, its head over the rim, looking for the pill
	var way := []; var thick := []
	for i in 40:
		var t := i / 39.0; var a := 0.6 + t * 9.6; var y := lerpf(1.5, 3.14, pow(t, 0.9)) + 0.07 * sin(t * 26.0); var r := 1.0
		for q: Array in [[1.38, 0.72], [1.56, 1.06], [1.82, 1.3], [2.12, 1.42], [2.42, 1.36], [2.64, 1.24], [2.8, 1.3], [2.98, 1.26], [3.3, 1.16]]:
			if y >= q[0]: r = q[1]
		if t > 0.86: r += (t - 0.86) * 2.2; y += (t - 0.86) * 2.4
		way.append(P.call(a, r + 0.06, y)); thick.append(0.1 * sin(PI * clampf(t * 0.88 + 0.1, 0.0, 1.0)) + 0.02)
	for i in range(1, 39): way[i] = ((way[i - 1] as Vector3) + way[i] * 2.0 + way[i + 1]) * 0.25
	b.tube(way, thick, gold, 7)
	var head: Vector3 = way[-1]; var look := (head - (way[-3] as Vector3)).normalized(); var ear := look.cross(Vector3.UP).normalized()
	b.lump(head + look * 0.08, Vector3(0.24, 0.2, 0.24), 77, gold, null, 8); b.beam(head + look * 0.08, head + look * 0.38 - Vector3(0, 0.03, 0), 0.15, gold, 0.1, 0.6); d.beam(head + look * 0.08 - Vector3(0, 0.08, 0), head + look * 0.32 - Vector3(0, 0.15, 0), 0.11, gold, 0.04, 0.6)
	for s: float in [-1.0, 1.0]: d.tube([head + ear * s * 0.07 + Vector3(0, 0.07, 0), head - look * 0.16 + ear * s * 0.13 + Vector3(0, 0.2, 0), head - look * 0.34 + ear * s * 0.12 + Vector3(0, 0.24, 0)], [0.03, 0.022, 0.004], gold, 5); d.tube([head + look * 0.36 + ear * s * 0.04, head + look * 0.44 + ear * s * 0.18 - Vector3(0, 0.05, 0), head + look * 0.3 + ear * s * 0.3 - Vector3(0, 0.14, 0)], [0.014, 0.012, 0.003], gold, 4); d.box(Vector3.ONE * 0.04, head + look * 0.16 + ear * s * 0.09 + Vector3(0, 0.06, 0), ember, 0.0, false)
	var s0 := CylinderShape3D.new(); s0.radius = 1.45; s0.height = 3.6; b.shapes.append([s0, Transform3D(Basis.IDENTITY, c + Vector3(0, 2.0, 0))])
	b.lamp(c + Vector3(0, 1.15, 0), Color("ff7a2a"), 2.6, 8.0); b.lamp(c + Vector3(2.7, 2.3, 1.6), Color("ffa460"), 1.1, 7.5); b.lamp(c + Vector3(1.0, 2.5, -2.9), Color("ffa460"), 0.9, 7.0)
	_bench(b, d, c + Vector3(-1.2, 0, -5.0), PI * 0.02); _rack(b, d, c + Vector3(-4.9, 0, 0.6), PI * 0.5)
	b.commit(); d.commit()

## The bench: mortar, scales, jars and what was picked this morning.
static func _bench(b: SiteKit, d: SiteKit, p: Vector3, yaw: float) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := Mats.dark_wood(); var clay := SiteKit.tone("white_plaster_rough_01", 1.4, Color(0.62, 0.42, 0.3), "jar", 0.7, 0.0); var glaze := Mats.plain(Color("3f6a62"), 0.35, 0.1, "celadon"); var brass := SiteKit.PIECE._surface("gold")
	b.box(Vector3(3.4, 0.1, 0.95), p + Vector3(0, 0.88, 0), wood, yaw, false); b.box(Vector3(3.1, 0.06, 0.7), p + Vector3(0, 0.3, 0), wood, yaw, false); for x: float in [-1.55, 1.55]: for z: float in [-0.38, 0.38]: b.beam(p + B * Vector3(x, 0, z), p + B * Vector3(x, 0.86, z), 0.11, wood)
	Landmarks.solid(b, Vector3(3.4, 0.95, 0.95), Transform3D(B, p + Vector3(0, 0.47, 0)))
	d.turn(p + B * Vector3(-1.15, 0.93, 0.05), [[0, 0.12], [0.05, 0.13], [0.2, 0.19], [0.21, 0.15], [0.1, 0.07]], Mats.wall_stone(), 10); d.tube([p + B * Vector3(-1.13, 1.03, 0.05), p + B * Vector3(-0.98, 1.3, 0.0)], [0.045, 0.03], Mats.wall_stone(), 6)
	d.beam(p + B * Vector3(-0.3, 0.93, -0.1), p + B * Vector3(-0.3, 1.42, -0.1), 0.035, brass); d.beam(p + B * Vector3(-0.6, 1.4, -0.1), p + B * Vector3(0.0, 1.4, -0.1), 0.025, brass)
	for x: float in [-0.58, -0.02]: d.turn(p + B * Vector3(x, 1.1, -0.1), [[0, 0.05], [0.03, 0.11], [0.035, 0.1]], brass, 9); for k in 3: d.beam(p + B * Vector3(x, 1.13, -0.1) + _dir(k * 2.1) * 0.1, p + B * Vector3(x, 1.39, -0.1), 0.008, brass)
	for i in 5: d.turn(p + B * Vector3(0.45 + 0.24 * i, 0.93, -0.22 + 0.05 * (i % 2)), [[0, 0.06], [0.05, 0.095], [0.13 + 0.03 * (i % 3), 0.09], [0.18 + 0.03 * (i % 3), 0.045], [0.21 + 0.03 * (i % 3), 0.055]], glaze if i % 2 else clay, 9)
	d.box(Vector3(0.5, 0.03, 0.34), p + B * Vector3(0.75, 0.95, 0.2), brass, yaw + 0.1, false); for i in 9: d.sphere(0.028, p + B * Vector3(0.58 + 0.12 * (i % 3) + 0.05 * (i / 3), 0.985, 0.1 + 0.09 * (i / 3)), Mats.plain(Color("a83a28"), 0.4, 0.0, "pill"))
	for i in 4: d.turn(p + B * Vector3(-1.1 + 0.72 * i, 0.33, 0.0), [[0, 0.17], [0.1, 0.24], [0.28, 0.23], [0.4, 0.12], [0.45, 0.14]], clay if i % 3 else glaze, 10)
	for i in 3: d.turn(p + B * Vector3(2.15 + 0.1 * i, 0.0, -0.35 + 0.62 * i), [[0, 0.2], [0.3, 0.27], [0.32, 0.24], [0.2, 0.18]], SiteKit.PIECE._surface("lattice"), 10); d.lump(p + B * Vector3(2.15 + 0.1 * i, 0.32, -0.35 + 0.62 * i), Vector3(0.4, 0.2, 0.4), 70 + i, [Mats.plain(Color("1c1a18"), 1.0), SkyIsle.turf(), Mats.plain(Color("8a5a34"), 1.0)][i], null, 7)

## Herbs drying in bundles under a small roof.
static func _rack(b: SiteKit, d: SiteKit, p: Vector3, yaw: float) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := Mats.dark_wood(); var rng := RandomNumberGenerator.new(); rng.seed = 88
	for x: float in [-1.5, 1.5]: b.box(Vector3(0.34, 0.24, 0.34), p + B * Vector3(x, 0.12, 0), Mats.wall_stone(), yaw, false); b.beam(p + B * Vector3(x, 0.1, 0), p + B * Vector3(x, 2.35, 0), 0.14, wood); Landmarks.post(b, p + B * Vector3(x, 0, 0), 0.14, 2.3)
	for y: float in [1.5, 2.15]:
		b.beam(p + B * Vector3(-1.75, y, 0), p + B * Vector3(1.75, y, 0), 0.08, wood)
		for i in 7:
			var o := p + B * Vector3(-1.2 + 0.4 * i, y - 0.05, 0); var col: Color = [Color("6a7a3a"), Color("8a7a3c"), Color("7a4a3a"), Color("55703f")][rng.randi() % 4]; var L := rng.randf_range(0.34, 0.5)
			d.turn(o - Vector3(0, L, 0), [[0, 0.05], [L * 0.3, 0.13], [L * 0.7, 0.07], [L * 0.85, 0.04], [L, 0.05]], Mats.plain(col, 1.0), 6, Basis(Vector3.UP, i))
	b.roof(p + Vector3(0, 2.35, 0), yaw, 2.1, 0.9, 0.5, 0.75, false)
