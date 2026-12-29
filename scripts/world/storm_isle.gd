class_name StormIsle
extends RefCounted
## Tribulation Crossing Isle: where cultivators go to be struck. Black basalt with violet crystal in it, nine copper rods round
## the rim that draw the lightning down, the Thunder Lord's hoop of eight drums, a tower of iron tiles and a pool of thunder
## that runs over the edge. Its hunting isle is the stump of a sky-high tree that was struck and never stopped burning.
## Built on the same plan as every other floating pair (sky_isle.gd, isles.gd): array at (+8, -4), ring at (-10, +6).

const VIOLET := Color("a878ff")
const POOL := {deep = Color("241448"), shallow = Color("5a3cae"), lo = Color("4c34a8"), hi = Color("b49cff"), mist = Color(0.55, 0.45, 0.95, 0.24), glow = 0.55}

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
static func _s(n: String) -> Material: return SiteKit.PIECE._surface(n)

## Basalt, copper gone green and brown, iron tiles.
static func dress(col: Color) -> Dictionary:
	var slate := SiteKit.tone("monastery_stone_floor", 3.0, Color(0.5, 0.5, 0.6), "storm", 0.6, 0.0); var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(0.4, 0.4, 0.52), "storm", 0.5, 0.0); var lamp := Mats.glow(col.lerp(Color("e8dcff"), 0.4), 1.25, 1.0, false)
	return {
		_s("tile"): tile, Mats.roof(): tile, Mats.court_floor(): SiteKit.tone("monastery_stone_floor", 3.0, Color(0.68, 0.68, 0.84), "storm", 0.5, 0.0), Mats.stone(): slate,
		Mats.dark_wood(): SiteKit.tone("wood_floor_worn", 2.0, Color(0.36, 0.33, 0.4), "storm", 0.5, 0.0),
		Mats.lacquer(): SiteKit.tone("wood_floor_worn", 2.0, Color(0.5, 0.34, 0.56), "stormred", 0.4, 0.0),
		_s("trim"): SiteKit.tone("wood_floor_worn", 1.75, Color(0.6, 0.42, 0.3), "storm", 0.4, 0.0),
		_s("gold"): copper(), _s("bronze"): copper(),
		Mats.plaster(): SiteKit.tone("white_plaster_rough_01", 2.5, Color(0.62, 0.6, 0.72), "stormwall", 0.6, 0.0),
		Mats.wall_stone(): SiteKit.tone("mossy_stone_wall", 2.6, Color(0.5, 0.5, 0.62), "storm", 0.6, 0.0),
		SiteKit.crag_rock(): basalt(), SkyIsle.turf(): moss(),
		SiteKit.tone("leafy_grass", 1.6, Color(0.62, 0.78, 0.45), "vine", 0.4, 0.0): SiteKit.tone("leafy_grass", 1.6, Color(0.4, 0.38, 0.5), "stormvine", 0.6, 0.0),
		_s("silk"): Mats.cloth(Color(0.34, 0.22, 0.6), "storm"), _s("paper"): lamp, _s("wick"): lamp, _s("lattice"): Mats.glow(Color("b89af0"), 0.8, 1.0, false),
	}
static func copper() -> Material: return SiteKit.tone("monastery_stone_floor", 0.65, Color(1.25, 0.74, 0.46), "copper", 0.5, 0.0)
static func basalt() -> ShaderMaterial: return SiteKit.tone("cliff_side", 5.0, Color(0.54, 0.66, 0.84), "basalt", 0.5, 0.0)
static func moss() -> ShaderMaterial: return SiteKit.tone("leafy_grass", 3.0, Color(0.5, 0.5, 0.8), "stormturf", 0.7, 0.0)
static func char_() -> ShaderMaterial: return SiteKit.tone("wood_floor_worn", 1.5, Color(0.2, 0.18, 0.2), "charred", 0.7, 0.0)

## A copper rod on a stone foot, wound with coils, three prongs at its tip. Gives the tip back.
static func rod(b: SiteKit, p: Vector3, h: float, lean := Vector3.ZERO, solid := true) -> Vector3:
	var B := Basis(Quaternion(Vector3.UP, (Vector3.UP + lean).normalized())); var cu := copper(); var iron := _s("iron")
	b.turn(p, [[-0.6, 1.0], [0.5, 0.95], [0.62, 0.7], [1.3, 0.55], [1.42, 0.66], [1.6, 0.4]], Mats.wall_stone(), 8)
	b.turn(p, [[1.4, 0.24], [h * 0.6, 0.17], [h, 0.09]], cu, 8, B)
	for i in 5: var y := h * (0.34 + 0.1 * i); b.turn(p, [[y, 0.16], [y + 0.05, 0.42 - i * 0.03], [y + 0.17, 0.42 - i * 0.03], [y + 0.22, 0.16]], iron if i % 2 else cu, 10, B)
	var tip := p + B * Vector3(0, h, 0)
	for k in 3:
		var e := B * _dir(k * TAU / 3.0 + 0.4); b.tube([tip - B.y * 0.7, tip - B.y * 0.35 + e * 0.5, tip + B.y * 0.75 + e * 0.42], [0.09, 0.08, 0.01], cu, 5)
	if solid: var s := CylinderShape3D.new(); s.radius = 0.75; s.height = h; b.shapes.append([s, Transform3D(B, p + B * Vector3(0, h * 0.5, 0))])
	return tip + B.y * 0.7

## A war drum: two skins on a lacquered barrel, a comma of thunder on each. `B`: its axis is local y.
static func drum(b: SiteKit, p: Vector3, B: Basis, r: float, mark: Material) -> void:
	var skin := SiteKit.tone("white_plaster_rough_01", 1.2, Color(1.25, 1.1, 0.86), "drumskin", 0.5, 0.0); var h := r * 0.62
	b.turn(p, [[-h, r * 0.9], [-h * 0.5, r * 1.06], [h * 0.5, r * 1.06], [h, r * 0.9]], Mats.lacquer(), 16, B)
	for s: float in [-1.0, 1.0]:
		b.turn(p, [[s * h * 0.8 - 0.05, r * 0.99], [s * h * 0.8 - 0.05, r * 1.04], [s * h * 0.8 + 0.05, r * 1.0]], _s("gold"), 16, B)
		b.turn(p, [[s * h, 0.01], [s * (h + 0.03), 0.02]] if false else ([[h, r * 0.88], [h + 0.03, 0.01]] if s > 0.0 else [[-h - 0.03, 0.01], [-h, r * 0.88]]), skin, 16, B)
		for k in 3:   # three commas turning
			var pts := []; for i in 5: var a := k * TAU / 3.0 + i * 0.42 * s; pts.append(p + B * (_dir(a) * r * (0.16 + 0.13 * i) + Vector3(0, s * (h + 0.04), 0)))
			b.tube(pts, [r * 0.15, r * 0.12, r * 0.085, r * 0.05, 0.005], mark, 5)

## Bolts between pairs of points: [from, to] each; all of one place are a single mesh.
static func arcs(root: Node3D, pairs: Array, seed: int, far := 520.0) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var V := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var W := PackedVector2Array()
	for q: Array in pairs:
		for take in 3:   # the same jump never looks the same twice
			var a: Vector3 = q[0]; var z: Vector3 = q[1]; var L := a.distance_to(z); var n := maxi(5, int(L / 1.6)); var pts := [a]
			for i in range(1, n): pts.append(a.lerp(z, float(i) / n) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1.0), rng.randf_range(-1, 1)) * minf(L * 0.075, 1.5))
			pts.append(z); var flat := Vector2(z.x - a.x, z.z - a.z).normalized() if Vector2(z.x - a.x, z.z - a.z).length() > 0.01 else Vector2.RIGHT; var c := Color(rng.randf(), 0, 0)
			for i in n:
				for k: Array in [[i, 0.0], [i, 1.0], [i + 1, 1.0], [i, 0.0], [i + 1, 1.0], [i + 1, 0.0]]: V.append(pts[k[0]]); C.append(c); U.append(Vector2(k[1], 0)); W.append(flat)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_TEX_UV2] = W
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/skyarc.gdshader")
	var mi := MeshInstance3D.new(); mi.name = "Arcs"; mi.mesh = m; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = far; mi.extra_cull_margin = 2.0; root.add_child(mi)

static func cult(w: World, b: SiteKit, d: SiteKit, c: Vector3, col: Color) -> void:
	var floor_ := Mats.stone(); var edge := copper(); var iron := _s("iron"); var glow := Mats.glow(VIOLET, 1.3, 1.0, false); var hot := Mats.glow(Color("e6dcff"), 1.7, 1.0, false); var a0 := c + Vector3(8.0, 0, -4.0); var r0 := c + Vector3(-10.0, 0, 6.0)
	b.turn(a0, [[-0.1, 8.4], [0.03, 8.4]], floor_, 36); b.ring(a0 + Vector3(0, 0.045, 0), 7.95, 8.4, edge, 0.1, 36)
	b.turn(r0, [[-0.1, 6.9], [0.03, 6.9]], floor_, 28); b.ring(r0 + Vector3(0, 0.045, 0), 6.5, 6.95, edge, 0.1, 28)
	b.lane(c + Vector3(22.6, 0.04, 0), c + Vector3(-2.0, 0.04, 0), 4.4); b.lane(c + Vector3(-6.5, 0.05, -8.0), c + Vector3(-6.5, 0.05, 0.0), 3.4); b.lane(c + Vector3(5.0, 0.045, 1.5), c + Vector3(5.0, 0.045, 10.6), 2.6)
	# burnt into the ground by a thousand tribulations
	for i in 7: b.crack(a0 + _dir(i * 0.9 + 0.3) * 8.7, i * 0.9 + 0.3, 3.4 + (i * 1.7 - floorf(i * 1.7 / 3.0) * 3.0), 0.3, 700 + i, glow)
	# the thunder tower
	var top := Landmarks.pagoda(b, c + Vector3(-6.5, 0, -14.8), 0.0, 3, 3.3, 3.5, _s("lattice"), 0.82, 1.5)
	for s: float in [-1.0, 1.0]: d.standard(c + Vector3(-6.5 + s * 3.0, 0, -7.6), 0.0, 1.2)
	# the hoop of eight drums behind the array
	var hc := c + Vector3(8.6, 6.3, -16.2); var up := Basis(Vector3.RIGHT, PI * 0.5); var rr := 4.9
	SkyIsle.hoop(b, hc, Basis.IDENTITY, rr, 0.42, iron, 32); SkyIsle.hoop(b, hc, Basis.IDENTITY, rr - 1.5, 0.16, edge, 28)
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0; drum(b, hc + Vector3(cos(a), sin(a), 0) * rr, up, 0.98, glow)
		b.beam(hc + Vector3(cos(a), sin(a), 0) * (rr - 1.5), hc + Vector3(cos(a), sin(a), 0) * (rr - 0.9), 0.14, edge)
	for s: float in [-1.0, 1.0]:   # what holds it up
		b.tube([hc + Vector3(s * 4.6, -6.7, 0.0), hc + Vector3(s * 5.6, -3.6, -0.2), hc + Vector3(s * 5.0, -1.2, 0.0)], [0.7, 0.42, 0.24], iron, 8); b.beam(hc + Vector3(s * 4.6, -6.4, -2.6), hc + Vector3(s * 4.6, -2.2, -0.2), 0.34, iron)
		var ps := BoxShape3D.new(); ps.size = Vector3(1.2, 5.0, 1.2); b.shapes.append([ps, Transform3D(Basis.IDENTITY, hc + Vector3(s * 5.0, -4.4, 0))])
	b.turn(hc + Vector3(0, -6.3, 0), [[-0.2, 1.7], [0.35, 1.6], [0.45, 1.2], [0.9, 1.1]], Mats.wall_stone(), 8); b.tube([hc + Vector3(0, -5.5, 0), hc + Vector3(0, -rr, 0)], [0.3, 0.2], iron, 6)
	# the eye of the storm over the array
	var eye := a0 + Vector3(0, 8.4, 0)
	for q: Array in [[3.0, 0.2, 0.0], [2.3, 0.15, 0.5], [1.5, 0.12, -0.45]]: SkyIsle.hoop(d, eye + Vector3(0, q[2], 0), Basis.from_euler(Vector3(PI * 0.5 + q[2] * 0.25, 0, q[2] * 0.3)), q[0], q[1], edge, 26)
	d.sphere(0.42, eye, hot)
	# the split stone: struck through, still alight inside; a seat between its halves
	var sp := c + Vector3(5.0, 0, 14.8); var stone := SiteKit.crag_rock()
	for s: float in [-1.0, 1.0]:
		b.crag(sp + Vector3(s * 2.9, -0.3, 0.6), 2.1, 6.4 + s * 0.8, 811 + int(s), stone, null, true, 9)
		b.crack(sp + Vector3(s * 0.4, 0.075, 1.0), (0.0 if s > 0 else PI) - s * 1.2, 3.4, 0.4, 820 + int(s), glow)
	d.stamp("meditation", sp + Vector3(0, 0.02, 0.2), 0.0, Vector3.ONE * 0.9)
	# two horns over the road from the bridge, a drum hung between them
	var gp := c + Vector3(17.6, 0, 0)
	for s: float in [-1.0, 1.0]:
		b.turn(gp + Vector3(0, 0, s * 4.0), [[-0.2, 1.15], [0.7, 1.05], [0.85, 0.8], [1.3, 0.75]], Mats.wall_stone(), 8)
		b.tube([gp + Vector3(0, 0.9, s * 4.0), gp + Vector3(0, 3.4, s * 4.6), gp + Vector3(0, 5.9, s * 3.9), gp + Vector3(0, 7.9, s * 2.0), gp + Vector3(0, 8.9, s * 0.35)], [0.62, 0.6, 0.48, 0.3, 0.04], iron, 9)
		for y: Array in [[2.2, 4.36, 0.66], [4.3, 4.5, 0.62], [6.2, 3.7, 0.5]]: b.turn(gp + Vector3(0, y[0], s * y[1]), [[-0.13, y[2] * 0.9], [-0.1, y[2]], [0.1, y[2]], [0.13, y[2] * 0.9]], edge, 9)
		var gs := BoxShape3D.new(); gs.size = Vector3(1.5, 5.0, 1.5); b.shapes.append([gs, Transform3D(Basis.IDENTITY, gp + Vector3(0, 2.5, s * 4.3))])
	b.beam(gp + Vector3(0, 6.6, -3.5), gp + Vector3(0, 6.6, 3.5), 0.26, iron); for s: float in [-0.55, 0.55]: b.chain(gp + Vector3(0, 6.6, s), gp + Vector3(0, 5.95, s), 0.0, iron, 0.3, 0.06)
	drum(b, gp + Vector3(0, 5.2, 0), Basis(Vector3.BACK, PI * 0.5), 0.8, glow)
	# nine rods round the rim, and the lightning between them
	var tips := []
	for q: Array in [[0.5, 9.5], [0.98, 11.0], [1.72, 9.0], [2.12, 12.0], [2.95, 10.0], [3.5, 13.0], [4.12, 9.5], [5.3, 14.0], [5.86, 10.5]]:
		tips.append(rod(b, c + _dir(q[0]) * 21.3, q[1], -_dir(q[0]) * 0.07))
	var pairs := []; for i in 9: pairs.append([tips[i], tips[(i + 1) % 9]])
	for i: int in [1, 4, 7, 8]: pairs.append([tips[i], eye])
	pairs.append([tips[5], c + Vector3(-6.5, top - c.y if top > c.y + 5.0 else top, -14.8)]); pairs.append([tips[7], hc + Vector3(0, rr + 0.8, 0)])
	arcs(b.root, pairs, 61)
	b.rail_arc(c, 22.6, 0.36, 2.32); b.rail_arc(c, 22.6, 2.76, TAU - 0.36)
	for q: Array in [[14.8, 3.6], [-2.4, 3.0], [-3.4, -3.2], [2.8, 9.8], [-17.8, 5.0], [-9.4, 14.0]]: d.path_light(c + Vector3(q[0], 0, q[1]), 1.1, VIOLET)
	b.fire_bowl(c + Vector3(16.2, 0, -10.6), VIOLET, 1.3)
	SkyIsle.waterfall(b, c, 24.0, 2.53, 30.0, 2.4, POOL)
	SkyIsle.clouds(b, c, 24.0, 5, 13, STORM_CLOUD); SkyIsle.clouds(b, c + Vector3(0, -7.0, 0), 25.0, 8, 9, STORM_CLOUD)
	for i in 14:   # basalt breaking out of the turf
		var a := i * 2.4 + 0.5; var p := c + _dir(a) * (15.0 + 5.4 * fposmod(i * 0.618, 1.0)); var l := p - c
		if p.distance_to(a0) < 9.6 or p.distance_to(r0) < 8.2 or Vector2(l.x + 6.5, l.z + 14.8).length() < 7.0 or p.distance_to(sp) < 5.5 or absf(l.z) < 5.0 and l.x > 0.0 or Vector2(l.x - 8.6, l.z + 16.2).length() < 6.6 or Vector2(l.x + 15.4, l.z - 10.8).length() < 5.0 or Vector2(l.x + 18, l.z + 12).length() < 3.0: continue
		for k in 5: b.turn(p + _dir(k * 1.3) * (0.62 if k else 0.0), [[-0.4, 0.42], [1.7 - k * 0.28 + 0.4 * (i % 3), 0.4], [1.75 - k * 0.28 + 0.4 * (i % 3), 0.34]], stone, 6)
	for q: Array in [[0.62, 0.9, 1.0], [1.35, 0.86, 1.3], [2.2, 0.84, 1.1], [3.3, 0.88, 1.4], [4.4, 0.85, 1.0], [5.2, 0.88, 1.3]]: crystals(b, c + _dir(q[0]) * 24.0 * q[1] + Vector3(0, -5.2, 0), (_dir(q[0]) + Vector3(0, -0.5, 0)).normalized(), 3.4 * q[2], int(q[0] * 100.0))
	for q: Array in [[Vector3(18.6, 0, 9.0), 1.5], [Vector3(-13.4, 0, 14.6), 1.2], [Vector3(-17.6, 0, -8.2), 1.0], [Vector3(16.4, 0, -13.6), 1.2]]: crystals(b, c + q[0], Vector3.UP, q[1], int(q[0].x * 7.0))
	if w.flora:   # scorched, but standing. (As many trees as the other isles have: the woods share their dice.)
		for q: Array in [["pine", Vector3(-9.0, 0, 18.4), 0.6], ["pine", Vector3(14.4, 0, 13.4), 0.5], ["pine", Vector3(-19.4, 0, -4.0), 0.55], ["pine", Vector3(0.9, 0, -19.6), 0.5]]:
			var tr := w.flora.tree(q[0], c + q[1], q[2], Color(0.5, 0.42, 0.62), 0.75)
			if tr: tr.reparent(b.root)

## A cluster of violet crystal growing along `ax`.
static func crystals(b: SiteKit, p: Vector3, ax: Vector3, size: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var gem := Mats.glow(Color("5a2cc8"), 0.6, 1.0, false); var core := Mats.glow(Color("8a5cff"), 0.8, 1.0, false)
	for i in 6:
		var e := (ax + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.5), rng.randf_range(-0.5, 0.5)) * (0.0 if i == 0 else 1.0)).normalized(); var L := size * (1.35 if i == 0 else rng.randf_range(0.5, 1.0)); var r := size * (0.17 if i == 0 else 0.12)
		b.turn(p - e * size * 0.25, [[0.0, r * 0.7], [L * 0.72, r], [L, 0.004]], core if i == 0 else gem, 5, Basis(Quaternion(Vector3.UP, e)))

const STORM_CLOUD := Color(0.3, 0.29, 0.38, 0.5)

## The hunting isle: the struck tree. Its trunk stands split to the root with the fire still in it, chained down by those who
## wanted its wood, and the rods they drew the lightning with lie broken round the court.
static func hunt(b: SiteKit, d: SiteKit, c: Vector3, col: Color, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var bark := char_(); var iron := _s("iron"); var ember := Mats.glow(Color("c060ff"), 1.3, 1.0, false); var hot := Mats.glow(Color("ffd8ff"), 1.7, 1.0, false); var o := c + Vector3(9.0, -0.4, -10.0)
	b.turn(c, [[-0.1, 15.4], [0.03, 15.4]], Mats.court_floor(), 36); b.ring(c + Vector3(0, 0.045, 0), 14.9, 15.4, copper(), 0.1, 40); b.lane(c + Vector3(-21.0, 0.04, 0), c + Vector3(-15.0, 0.04, 0), 4.4)
	for i in 9: b.crack(o + Vector3(0, 0.475, 0) + _dir(i * 0.7) * 2.2, i * 0.7, rng.randf_range(6.0, 13.0), 0.45, seed * 5 + i, ember)
	# the two halves of the trunk
	var side := _dir(0.7); var tips := []
	for s: float in [-1.0, 1.0]:
		var e := side * s; var line := [o + e * 1.0, o + e * 1.15 + Vector3(0, 3.0, 0), o + e * 1.9 + Vector3(0, 7.5, 0), o + e * 3.4 + Vector3(0, 12.0 + s, 0), o + e * 5.4 + Vector3(0, 16.0 + s * 2.0, 0)]
		Grounds._limb(b, line, [2.3, 1.8, 1.35, 0.85, 0.12], bark, 11); tips.append(line[-1])
		for i in 3: b.beam(line[i] - e * [1.5, 1.5, 1.0][i] + Vector3(0, 0.4, 0), line[i + 1] - e * [1.5, 1.02, 0.6][i] , [0.7, 0.55, 0.36][i], hot if i == 0 else ember, 0.5, 0.75)
		for q: Array in [[2, 0.9, 5.0, 2.6], [2, -1.0, 4.2, 3.2], [3, 0.6, 4.4, 2.2], [3, -0.7, 3.6, 2.8]]:   # what is left of the branches
			var f: Vector3 = (Basis(Vector3.UP, q[1]) * e); var p: Vector3 = line[q[0]]; var z: Vector3 = p + f * q[2] + Vector3(0, q[3], 0)
			b.tube([p, p + f * q[2] * 0.5 + Vector3(0, q[3] * 0.35, 0), z], [0.42, 0.26, 0.04], bark, 6); b.tube([p + f * q[2] * 0.5 + Vector3(0, q[3] * 0.35, 0), p + f * q[2] * 0.72 + Vector3(0, q[3] * 0.2 + 1.9, 0) + f.cross(Vector3.UP) * 0.9], [0.16, 0.02], bark, 5); tips.append(z)
	for i in 9:   # roots over the paving and down the edge
		var f := _dir(i * TAU / 9.0 + 0.2); var L := rng.randf_range(4.2, 6.6); b.tube([o + f * 1.4 + Vector3(0, 1.7, 0), o + f * 3.0 + Vector3(0, 0.75, 0), o + f * L + Vector3(0, 0.45, 0), o + f * (L + 1.6) + Vector3(0, -0.3, 0)], [0.85, 0.52, 0.3, 0.06], bark, 7)
	for q: Array in [[Vector3(-1.5, 0, -18.4), 6.0], [Vector3(19.0, 0, -4.4), 7.0], [Vector3(2.5, 0, -2.0), 5.2]]:   # chained down
		var foot: Vector3 = c + q[0]; b.chain(o + (foot - o).normalized() * 1.7 + Vector3(0, q[1], 0), foot + Vector3(0, 0.5, 0), 0.9, iron, 0.9, 0.2); b.turn(foot, [[-0.4, 0.6], [0.35, 0.55], [0.5, 0.28], [0.95, 0.26], [1.0, 0.05]], iron, 7)
	# broken rods, one still upright
	var pairs := []
	for i in 7:
		var a := i * 0.86 + 0.42; var p := c + _dir(a) * 18.4
		if absf(angle_difference(a, PI)) < 0.4 or p.distance_to(c + Vector3(14, 0, 12)) < 3.0 or p.distance_to(o) < 7.0: continue
		var tip := rod(b, p, rng.randf_range(4.5, 9.0), Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))); pairs.append([tip, tips[i % tips.size()]])
	for i in 4: pairs.append([tips[i], tips[(i + 5) % tips.size()]])
	arcs(b.root, pairs, seed)
	for q: Array in [[Vector3(-7.0, 0.62, 13.6), 1.3, 0.35], [Vector3(-12.6, 0.8, -10.2), 1.5, 1.9], [Vector3(3.4, 0.6, 16.6), 1.0, 1.2]]:   # drums that came down
		drum(b, c + q[0], Basis.from_euler(Vector3(0.35 + q[2] * 0.5, q[2], 0.2)), q[1], ember); var ds := CylinderShape3D.new(); ds.radius = q[1]; ds.height = q[1] * 1.2; b.shapes.append([ds, Transform3D(Basis.from_euler(Vector3(0.35 + q[2] * 0.5, q[2], 0.2)), c + q[0])])
	for i in 12: b.lump(c + _dir(i * 2.4 + 0.2) * rng.randf_range(16.2, 19.6) + Vector3(0, 0.15, 0), Vector3(rng.randf_range(0.8, 1.9), rng.randf_range(0.5, 1.2), 1.1), seed * 3 + i, SiteKit.crag_rock())
	for i in 3: b.fire_bowl(c + _dir(i * TAU / 3.0 + 1.0) * 17.4, Color("e060ff"), 1.2, i == 0)
	for i in 6: b.fire(o + side * (i - 2.5) * 0.42 + Vector3(0, 4.3 + 0.5 * (i % 3), 0) + side.cross(Vector3.UP) * (0.5 - 0.3 * (i % 4)), 4.6 - absf(i - 2.5) * 0.9, Color("b050ff") if i % 2 else Color("e090ff"), 2.4 if i == 2 else 0.0)
	b.lights.append([o + Vector3(-1.5, 4.5, 2.5), Color("c070ff"), 2.6, 24.0])
	SkyIsle.clouds(b, c, 22.0, 9, 11, STORM_CLOUD)
