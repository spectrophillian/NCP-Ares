class_name SkyIsle
extends RefCounted
## What floats over the inner valley, in the Azure Cloud Sect's style turned celestial: white jade and azure tile on
## green, broken-off mountain tops, with spirit crystal in their roots and water falling from their rims. isles.gd decides which isles
## exist and what they are worth; World builds the Cloud Sea Terrace from the same parts.

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))

## White jade, azure glaze and gold; lamps, banners and crystals in the realm's own colour.
static func dress(col: Color) -> Dictionary:
	var surf := SiteKit.PIECE._surface
	var jade := SiteKit.tone("monastery_stone_floor", 3.0, Color(1.55, 1.62, 1.66), "sky", 0.4, 0.0)
	var lamp := Mats.glow(col.lerp(Color("fff2d8"), 0.35), 1.2, 1.0, false)
	return {
		surf.call("tile"): SiteKit.tone("grey_roof_tiles", 2.2, Color(0.72, 1.12, 1.36), "sky", 0.4, 0.0), Mats.roof(): SiteKit.tone("grey_roof_tiles", 2.2, Color(0.72, 1.12, 1.36), "sky", 0.4, 0.0),
		Mats.dark_wood(): SiteKit.tone("wood_floor_worn", 2.0, Color(0.72, 0.68, 0.7), "sky", 0.4, 0.0),
		Mats.lacquer(): SiteKit.tone("white_plaster_rough_01", 2.0, Color(1.5, 1.5, 1.44), "sky", 0.3, 0.0),
		surf.call("trim"): SiteKit.tone("wood_floor_worn", 1.75, Color(0.5, 0.95, 1.1), "sky", 0.4, 0.0),
		surf.call("gold"): SiteKit.tone("monastery_stone_floor", 0.65, Color(1.9, 1.5, 0.8), "sky", 0.3, 0.0),
		Mats.plaster(): SiteKit.tone("white_plaster_rough_01", 2.5, Color(1.5, 1.54, 1.56), "skywall", 0.35, 0.0),
		Mats.court_floor(): jade, Mats.stone(): jade,
		Mats.wall_stone(): SiteKit.tone("mossy_stone_wall", 2.6, Color(1.5, 1.62, 1.72), "sky", 0.4, 0.0),
		surf.call("silk"): Mats.cloth(col.lerp(Color(1, 1, 1), 0.15) * 1.3, "sky" + col.to_html()),
		surf.call("paper"): lamp, surf.call("wick"): lamp, surf.call("lattice"): Mats.glow(Color("e8c890"), 0.75, 1.0, false),
	}

## The looks the floating pairs take in turn, so that no two near each other are alike. Spirit Severing Isle is the jade garden,
## Tribulation Crossing Isle the storm (storm_isle.gd); those that come and go with your realm start with the autumn one.
static func theme(t: int) -> String:
	var i := (t - Isles.FIRST) / 2
	return ["jade", "storm"][i] if i < 2 else ["autumn", "frost", "jade", "storm"][(i - 2) % 4]
## The two trees (kind, tint, how much of it) each garden isle has twice.
const WOODS := {jade = [["pine", Color.WHITE, 0.0], ["blossom", Color(1.75, 1.05, 1.3), 0.92]], autumn = [["blossom", Color(1.75, 0.42, 0.1), 1.0], ["blossom", Color(1.8, 0.95, 0.16), 1.0]], frost = [["pine", Color(1.5, 1.75, 1.9), 0.8], ["blossom", Color(1.9, 1.95, 2.1), 0.95]]}
static func dress_of(t: int, col: Color) -> Dictionary:
	var k := theme(t)
	if k == "storm": return StormIsle.dress(col)
	var out := dress(col); var surf := SiteKit.PIECE._surface; var rock_ := SiteKit.crag_rock(); var vine := SiteKit.tone("leafy_grass", 1.6, Color(0.62, 0.78, 0.45), "vine", 0.4, 0.0)
	if k == "autumn":   # amber glaze, vermilion posts, sandstone, under maples
		var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(1.6, 1.05, 0.5), "autumn", 0.4, 0.0); var sand := SiteKit.tone("monastery_stone_floor", 3.0, Color(1.36, 1.2, 0.98), "autumn", 0.4, 0.0)
		out.merge({surf.call("tile"): tile, Mats.roof(): tile, Mats.lacquer(): SiteKit.tone("wood_floor_worn", 2.0, Color(1.3, 0.34, 0.2), "autumn", 0.3, 0.0), surf.call("trim"): SiteKit.tone("wood_floor_worn", 1.75, Color(0.45, 0.62, 0.5), "autumn", 0.4, 0.0),
			Mats.court_floor(): sand, Mats.stone(): sand, Mats.wall_stone(): SiteKit.tone("mossy_stone_wall", 2.6, Color(1.35, 1.18, 0.94), "autumn", 0.5, 0.0), rock_: SiteKit.tone("cliff_side", 5.0, Color(1.12, 0.92, 0.74), "autumn", 0.5, 0.0),
			turf(): SiteKit.tone("leafy_grass", 3.0, Color(1.16, 0.9, 0.46), "autumnturf", 0.5, 0.0), vine: SiteKit.tone("leafy_grass", 1.6, Color(1.15, 0.48, 0.24), "autumnvine", 0.4, 0.0)}, true)
	elif k == "frost":   # snow on everything, ice-blue glaze
		var tile := SiteKit.tone("grey_roof_tiles", 2.2, Color(1.3, 1.55, 1.75), "frost", 0.3, 0.0); var ice := SiteKit.tone("monastery_stone_floor", 3.0, Color(1.3, 1.5, 1.7), "frost", 0.3, 0.0)
		out.merge({surf.call("tile"): tile, Mats.roof(): tile, Mats.lacquer(): SiteKit.tone("wood_floor_worn", 2.0, Color(0.42, 0.52, 0.7), "frost", 0.3, 0.0), surf.call("gold"): SiteKit.tone("monastery_stone_floor", 0.65, Color(1.3, 1.45, 1.6), "frostsilver", 0.3, 0.0),
			Mats.court_floor(): ice, Mats.stone(): ice, Mats.wall_stone(): SiteKit.tone("mossy_stone_wall", 2.6, Color(1.2, 1.4, 1.6), "frost", 0.4, 0.0), rock_: SiteKit.tone("cliff_side", 5.0, Color(1.05, 1.4, 1.8), "frost", 0.4, 0.0),
			turf(): SiteKit.snow(), vine: SiteKit.snow()}, true)
	return out

## A mountain top torn loose: a flat crown at c, ledges and clefts below it narrowing to a point, spurs, drifting stones,
## crystal in its roots. `turf` covers the crown and spills over the lip. All of it but the small stones is solid.
static func rock(b: SiteKit, c: Vector3, rad: float, turf: Material, col: Color, seed: int, thin := 1.0, fall := INF) -> void:   # fall: the angle at which its water goes over
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var stone := SiteKit.crag_rock(); var n := 22
	b.cyl(rad, rad * 0.97, 1.2, c + Vector3(0, -0.6, 0), turf, 32, true)
	var cleft := []; for i in n: cleft.append(rng.randf_range(0.84, 1.1))
	var rings := []; var hulls := [PackedVector3Array(), PackedVector3Array()]; var k := 0
	for q: Array in [[0.03, 1.0], [0.07, 1.04], [0.16, 0.98], [0.2, 0.87], [0.36, 0.77], [0.41, 0.63], [0.6, 0.5], [0.66, 0.36], [0.92, 0.2], [1.15, 0.02]]:
		var r := PackedVector3Array()
		for i in n:
			var a := i * TAU / n; var m: float = rad * q[1] * lerpf(1.0, cleft[i] * rng.randf_range(0.92, 1.08), clampf(k * 0.4, 0.0, 1.0))
			r.append(c + Vector3(cos(a) * m, -rad * thin * q[0] * (1.0 + rng.randf_range(-0.06, 0.06) * (1.0 if k > 0 else 0.0)), sin(a) * m))
		rings.append(r)
		if k <= 5: hulls[0].append_array(r)
		if k >= 5: hulls[1].append_array(r)
		k += 1
	b.skin(rings, stone, turf, 0.35); b._hull(hulls[0]); b._hull(hulls[1])
	for i in 5:
		var a := i * TAU / 5.0 + rng.randf_range(-0.4, 0.4); var d := rad * rng.randf_range(0.5, 0.74)
		b.crag(c + _dir(a) * d + Vector3(0, -rad * 0.14, 0), rad * rng.randf_range(0.2, 0.3), -rad * thin * rng.randf_range(0.5, 0.95), seed * 7 + i, stone)
	var gem := Mats.glow(col.lerp(Color("3fb8e8"), 0.45), 0.62, 1.0, false); var core := Mats.glow(col.lerp(Color("c8f4ff"), 0.4), 1.0, 1.0, false)
	for i in 5:   # clusters of spirit crystal, pointing down and out
		var a := rng.randf() * TAU; var o := c + _dir(a) * rad * rng.randf_range(0.34, 0.6) + Vector3(0, -rad * thin * rng.randf_range(0.34, 0.5), 0)
		var e := _dir(a)
		for j in 6:
			var L := rng.randf_range(0.12, 0.26) * rad * (1.3 if j == 0 else 0.8); var ax := (Vector3(0, -1.0, 0) + e * rng.randf_range(0.25, 0.8) + _dir(a + PI * 0.5) * rng.randf_range(-0.6, 0.6)).normalized()
			b.turn(o - ax * 0.05 * rad, [[0.0, 0.016 * rad], [L * 0.72, 0.026 * rad], [L, 0.003]], core if j == 0 else gem, 5, Basis(Quaternion(Vector3.UP, ax)))
	for i in 9:   # stones that never fell
		var a := rng.randf() * TAU; var s := rng.randf_range(0.05, 0.11) * rad
		b.lump(c + _dir(a) * rad * rng.randf_range(0.85, 1.3) + Vector3(0, -rad * rng.randf_range(0.22, 0.95), 0), Vector3(s, s * rng.randf_range(1.0, 1.9), s), seed * 13 + i, stone, turf if i % 2 else null, 6)
	var vine := SiteKit.tone("leafy_grass", 1.6, Color(0.62, 0.78, 0.45), "vine", 0.4, 0.0)
	for i in n:   # creepers: they follow the ledges the skin was made of
		if i % 4 == 3 or (fall < INF and absf(angle_difference((i + 0.5) * TAU / n, fall)) < 0.36): continue   # none across the water
		for j in (4 if i % 3 == 0 else 3):
			var q0: Vector3 = rings[j + 1][i]; var q1: Vector3 = rings[j + 2][i]; var e := Vector3(q0.x - c.x, 0, q0.z - c.z).normalized() * 0.12
			b.beam(q0 + e, q1 + e, rad * (0.085 - 0.018 * j), vine, 0.12, 0.7 if j < 2 else 0.2)
	for i in 12:   # boulders along the rim
		var a := (i + 0.5) * TAU / 12.0 + rng.randf_range(-0.12, 0.12)
		if absf(sin(a)) < 0.3: continue   # the bridge lands on this axis
		b.lump(c + _dir(a) * rad * 0.975 + Vector3(0, 0.05, 0), Vector3(rng.randf_range(1.4, 2.6), rng.randf_range(0.9, 1.7), rng.randf_range(1.2, 2.2)), seed * 17 + i, stone, turf, 7)

## A spring on the isle and the brook it sends over the edge at angle a: one sheet of water from the pond to where it is spray.
static func waterfall(b: SiteKit, c: Vector3, rad: float, a: float, drop: float, width := 2.6, look := Cataract.CLEAR) -> void:
	var e := _dir(a); var side := e.cross(Vector3.UP); var pool := c + e * (rad - 5.2) + Vector3(0, 0.07, 0); var hw := width * 0.5; var bed := SiteKit.tone("monastery_stone_floor", 1.8, Color(0.42, 0.46, 0.44), "skybed", 0.9, 0.0); var stone := SiteKit.crag_rock()
	var shore := func(t: float) -> float: return 2.3 * (1.0 + 0.15 * sin(t * 2.0 + 0.7) + 0.09 * sin(t * 5.0 + 2.0)) + 0.8 * pow(maxf(cos(t - a), 0.0), 5.0)   # drawn out towards its outlet
	var ground := []; for y: float in [-0.5, -0.04]: ground.append(PackedVector3Array(range(26).map(func(i: int) -> Vector3: return pool + _dir(i * TAU / 26.0) * (float(shore.call(i * TAU / 26.0)) + 0.25) + Vector3(0, y, 0))))
	b.skin(ground, bed); b.box(Vector3(width * 1.04, 0.5, 4.0), c + e * (rad - 1.95) - Vector3(0, 0.22, 0), bed, atan2(e.x, e.z), false)
	var lip := c + e * (rad + 0.35) + Vector3(0, 0.02, 0); var line := [c + e * (rad - 3.9) + Vector3(0, 0.08, 0), c + e * (rad - 2.4) + side * 0.12 + Vector3(0, 0.08, 0), c + e * (rad - 1.0) - side * 0.08 + Vector3(0, 0.07, 0), lip]; var half := [hw * 1.5, hw * 1.3, hw * 1.22, hw * 1.05]   # the level stretch reaches under the stones on both sides
	for p: Vector3 in Cataract.leap(lip, e, 1.7, drop): line.append(p); half.append(hw * lerpf(1.05, 1.7, (lip.y - p.y) / drop))
	Cataract.pond(b.root, pool, shore, c + e * (rad - 3.9), 0.0, look, {far = 420.0}); Cataract.pour(b.root, line, half, look, {fray = 0.6, from = 1.2, lift = 0.012})
	for i in 15:   # stones round the pond and along the brook, the largest where it goes over
		var t := a + 0.42 + (TAU - 0.84) * i / 14.0; b.lump(pool + _dir(t) * (float(shore.call(t)) + 0.2) + Vector3(0, 0.05, 0), Vector3(0.75 + 0.35 * (i % 3), 0.45 + 0.2 * (i % 2), 0.7 + 0.2 * (i % 4)), 50 + i, stone, null, 8)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[3.0, 0.7, 0.5], [1.9, 0.8, 0.55], [0.9, 1.2, 0.8]]: b.lump(c + e * (rad - q[0]) + side * s * (hw * 0.85 + q[1] * 0.5) + Vector3(0, 0.1, 0), Vector3(q[1] * 1.25, q[2], q[1] * 1.4), 80 + int(q[0] * 10.0) + int(s), stone, null, 9)
		b.lump(c + e * (rad + 0.5) + side * s * (hw + 0.75) - Vector3(0, 0.45, 0), Vector3(1.9, 1.7, 2.0), 95 + int(s), stone, turf(), 10)

static var _cloud_mats := {}
const FAIR := Color(0.74, 0.79, 0.8, 0.34)
## Cloud lying against the isle's roots: a few soft cards, drawn as one.
static func clouds(b: SiteKit, c: Vector3, rad: float, seed: int, count := 12, tint := FAIR) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var out := []
	for i in count:
		var a := i * TAU / count + rng.randf_range(-0.2, 0.2); var w := rad * rng.randf_range(0.6, 1.05)
		var tall := rng.randf_range(0.24, 0.36); out.append([c + _dir(a) * rad * rng.randf_range(0.75, 1.15) + Vector3(0, -rad * rng.randf_range(0.24, 0.5), 0), w, tall])
	cards(b, out, tint)
## Soft cards of cloud: [middle, width, height against width].
static func cards(b: SiteKit, puffs: Array, tint := FAIR) -> void:
	var _cloud_mat: StandardMaterial3D = _cloud_mats.get(tint)
	if _cloud_mat == null:
		_cloud_mat = StandardMaterial3D.new(); _cloud_mats[tint] = _cloud_mat; _cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cloud_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; _cloud_mat.billboard_keep_scale = true; _cloud_mat.albedo_texture = World._soft_tex(); _cloud_mat.albedo_color = tint
		_cloud_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; _cloud_mat.distance_fade_min_distance = 4.0; _cloud_mat.distance_fade_max_distance = 22.0
	var q := QuadMesh.new(); q.size = Vector2.ONE; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q; mm.instance_count = puffs.size()
	for i in puffs.size():
		var w: float = puffs[i][1]; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, w * (puffs[i][2] if puffs[i].size() > 2 else 0.3), 1.0)), puffs[i][0]))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _cloud_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.root.add_child(mi)

static func turf() -> ShaderMaterial: return SiteKit.tone("leafy_grass", 3.0, Color(0.86, 0.94, 0.7), "skyturf", 0.5, 0.0)

## A great hoop of jade and gold, standing or hanging: `B` turns its plane (it lies in local x, y).
static func hoop(b: SiteKit, p: Vector3, B: Basis, r: float, w: float, mat: Material, n := 28, from := 0.0, to := TAU) -> void:
	for i in n:
		var a := lerpf(from, to, float(i) / n); var z := lerpf(from, to, float(i + 1) / n)
		b.beam(p + B * Vector3(cos(a) * r, sin(a) * r, 0), p + B * Vector3(cos(z) * r, sin(z) * r, 0), w, mat)

## The cultivation isle: a retreat hall, a pavilion, a moon gate at the bridge, gardens, a spring falling into the sky.
## Kept clear of the array (+8, -4) and the training ring (-10, +6).
static func cult(w: World, b: SiteKit, d: SiteKit, c: Vector3, col: Color, look := "jade") -> void:
	var jade := Mats.stone(); var edge := Mats.wall_stone(); var gold := SiteKit.PIECE._surface("gold")
	b.turn(c + Vector3(8.0, 0, -4.0), [[-0.1, 8.4], [0.03, 8.4]], jade, 36)
	b.ring(c + Vector3(8.0, 0.045, -4.0), 7.9, 8.45, edge, 0.1, 36)
	b.turn(c + Vector3(-10.0, 0, 6.0), [[-0.1, 6.9], [0.03, 6.9]], jade, 28); b.ring(c + Vector3(-10.0, 0.045, 6.0), 6.45, 6.95, edge, 0.1, 28)
	b.lane(c + Vector3(22.6, 0.04, 0), c + Vector3(-1.0, 0.04, 0), 4.4); b.lane(c + Vector3(-4.0, 0.05, -8.8), c + Vector3(-4.0, 0.05, 2.0), 3.6); b.lane(c + Vector3(3.0, 0.045, 1.5), c + Vector3(3.0, 0.045, 11.0), 2.8)
	b.great_hall(c + Vector3(-4.0, 0, -15.0), 0.0, Vector3(0.95, 1.0, 0.95), 4.2, 0.95)
	for s: float in [-1.0, 1.0]: d.standard(c + Vector3(-4.0 + s * 3.4, 0, -9.0), 0.0, 1.2)
	# pavilion over the drop, a seat inside
	var pv := c + Vector3(3.0, 0, 15.2)
	kiosk(b, pv); b.steps(pv + Vector3(0, 0, -3.6), PI, 2.4, 0.4, 0.9); d.stamp("meditation", pv + Vector3(0, 0.4, 0), 0.0, Vector3.ONE * 0.85); d.lantern(pv + Vector3(0, 3.5, 0), 0.0, 0.9, col)
	# the moon gate: a hoop of jade the bridge road runs through, under the sect's tiled gate
	var gp := c + Vector3(17.4, 0, 0); var B := Basis(Vector3.UP, PI * 0.5)
	b.gate(gp, PI * 0.5, 1.75, true, true); hoop(b, gp + Vector3(1.4, 3.3, 0), B, 3.85, 0.62, jade, 30, -0.93, PI + 0.93); hoop(b, gp + Vector3(1.4, 3.3, 0), B, 3.42, 0.16, gold, 30, -0.93, PI + 0.93)
	for s: float in [-1.0, 1.0]:
		var post := BoxShape3D.new(); post.size = Vector3(0.7, 3.0, 0.7); b.shapes.append([post, Transform3D(Basis.IDENTITY, gp + Vector3(1.4, 1.5, s * 3.5))])
	# rings of gold turning still above the array
	for q: Array in [[2.7, 0.16, Vector3(0.5, 0.2, 0.3)], [2.2, 0.13, Vector3(-0.7, 1.2, 0.2)], [1.7, 0.11, Vector3(1.4, 0.4, 1.0)]]: hoop(d, c + Vector3(8.0, 8.6, -4.0), Basis.from_euler(q[2]), q[0], q[1], gold, 26)
	d.sphere(0.34, c + Vector3(8.0, 8.6, -4.0), Mats.glow(col, 2.0, 1.0, false))
	b.rail_arc(c, 22.5, 0.36, 2.35); b.rail_arc(c, 22.5, 2.72, TAU - 0.36)
	for q: Array in [[14.6, 3.4], [14.6, -9.6], [-1.6, 3.0], [-6.8, -3.4], [0.6, 9.8], [-17.6, 6.0], [-9.0, 14.2]]: d.path_light(c + Vector3(q[0], 0, q[1]), 1.1, col)
	b.fire_bowl(c + Vector3(14.0, 0, -14.0), col, 1.3)
	waterfall(b, c, 24.0, 2.53, 30.0)
	clouds(b, c, 24.0, 5)
	var bush := []
	for i in 22:
		var a := i * 2.4; var r := 13.0 + 7.6 * fposmod(i * 0.618, 1.0); var p := c + _dir(a) * r; var l := p - c
		if Vector2(l.x - 8, l.z + 4).length() < 9.4 or Vector2(l.x + 10, l.z - 6).length() < 8.0 or (absf(l.x + 4) < 8.0 and l.z < -8.0) or Vector2(l.x - 3, l.z - 15.2).length() < 5.4 or (l.x > 0.0 and absf(l.z) < 5.0) or Vector2(l.x - 14, l.z - 10).length() < 1.8 or Vector2(l.x + 14, l.z + 6).length() < 2.0: continue
		bush.append([p, Vector3(1.5, 1.0, 1.4), a])
	Landmarks.bushes(d.root, bush, 90.0)
	if w.flora:
		for q: Array in [[0, Vector3(-9.0, 0, 18.4), 0.6], [1, Vector3(15.2, 0, 13.6), 0.62], [0, Vector3(-18.4, 0, -4.4), 0.55], [1, Vector3(9.4, 0, -18.0), 0.55]]:
			var wood: Array = WOODS[look][q[0]]; var tr := w.flora.tree(wood[0], c + q[1], q[2], wood[1], wood[2])
			if tr: tr.reparent(b.root)   # goes when the isle goes

## A six-posted pavilion with benches between the posts, open to the north. (Builder's own opens to the south-east.)
static func kiosk(b: SiteKit, p: Vector3, r := 3.0, h := 3.4) -> void:
	b.platform(p, 0.0, r + 0.6, r + 0.6, 1.0); var o := p + Vector3(0, 0.4, 0)
	for k in 6:
		var a := (k + 0.5) * TAU / 6.0 - PI * 0.5; var p0 := _dir(a) * r; var p1 := _dir(a + TAU / 6.0) * r; var yaw := atan2(-(p1 - p0).z, (p1 - p0).x)
		b.cyl(0.17, 0.19, h, o + p0 + Vector3(0, h * 0.5, 0), Mats.lacquer(), 10); b.turn(o + p0, [[0, 0.32], [0.16, 0.32], [0.24, 0.22]], Mats.wall_stone(), 8)
		b.box(Vector3(r, 0.3, 0.25), o + (p0 + p1) * 0.5 + Vector3(0, h - 0.15, 0), Mats.lacquer(), yaw, false); b.box(Vector3(r, 0.1, 0.3), o + (p0 + p1) * 0.5 + Vector3(0, h - 0.38, 0), SiteKit.PIECE._surface("trim"), yaw, false)
		if k != 5: b.box(Vector3(r, 0.12, 0.45), o + (p0 + p1) * 0.5 + Vector3(0, 0.5, 0), Mats.dark_wood(), yaw)
	b.roof(o + Vector3(0, h + 0.05, 0), 0.0, r + 1.3, r + 1.3, r * 0.75, 0.04, false); b.turn(o + Vector3(0, h + r * 0.75, 0), [[0, 0.26], [0.25, 0.3], [0.5, 0.14], [1.0, 0.02]], SiteKit.PIECE._surface("gold"), 8)

## The hunting isle: a court of the same heaven after a war. A sword the size of a tower stands where it fell, lesser
## blades all around it, the ground still burning along the cracks.
static func hunt(b: SiteKit, d: SiteKit, c: Vector3, col: Color, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var ember := Mats.glow(Color("ff5a2a"), 1.3, 1.0, false); var iron := SiteKit.PIECE._surface("iron"); var steel := SiteKit.PIECE._surface("steel"); var gold := SiteKit.PIECE._surface("bronze"); var edge := Mats.wall_stone()
	b.turn(c, [[-0.1, 15.4], [0.03, 15.4]], Mats.court_floor(), 36); b.ring(c + Vector3(0, 0.045, 0), 14.8, 15.5, edge, 0.1, 40); b.ring(c + Vector3(0, 0.05, 0), 6.2, 6.6, edge, 0.1, 30)
	for i in 8: b.crack(c + Vector3(9.5, 0.075, -10.5) + _dir(i * 0.8) * 1.6, i * 0.8, rng.randf_range(6.0, 12.0), 0.42, seed * 5 + i, ember)
	b.lane(c + Vector3(-21.0, 0.04, 0), c + Vector3(-15.0, 0.04, 0), 4.4)
	# the great sword
	var B := Basis.from_euler(Vector3(0.16, 0.7, -0.2)); var o := c + Vector3(9.5, -1.0, -10.5); var P := func(x: float, y: float, z: float) -> Vector3: return o + B * Vector3(x, y, z)
	b.skin([PackedVector3Array([P.call(-1.25, 0, 0), P.call(0, 0, 0.42), P.call(1.25, 0, 0), P.call(0, 0, -0.42)]), PackedVector3Array([P.call(-1.5, 13.0, 0), P.call(0, 13.0, 0.5), P.call(1.5, 13.0, 0), P.call(0, 13.0, -0.5)])], steel)
	b.beam(P.call(0, 1.0, 0), P.call(0, 11.5, 0), 0.4, Mats.glow(col, 1.0, 1.0, false), 1.12)   # the realm's light in its fuller
	b.beam(P.call(-3.0, 13.3, 0), P.call(3.0, 13.3, 0), 1.0, gold, 1.1); for s: float in [-1.0, 1.0]: b.beam(P.call(s * 2.9, 13.3, 0), P.call(s * 3.9, 14.3, 0), 0.9, gold, 0.9, 0.2)
	b.beam(P.call(0, 13.6, 0), P.call(0, 18.0, 0), 0.72, SiteKit.PIECE._surface("silk")); for i in 4: b.beam(P.call(-0.42, 14.3 + i, 0), P.call(0.42, 14.7 + i, 0), 0.22, gold, 0.86)
	b.turn(P.call(0, 18.0, 0), [[0, 0.5], [0.5, 0.95], [1.1, 0.8], [1.6, 0.1]], gold, 8, B); b.chain(P.call(0, 14.0, 0.5), c + Vector3(3.0, 0.1, -17.5), 1.6, iron, 0.9, 0.2); b.chain(P.call(0, 14.0, 0.5), c + Vector3(17.5, 0.1, -4.0), 1.6, iron, 0.9, 0.2)
	var blade := BoxShape3D.new(); blade.size = Vector3(2.8, 14.0, 0.9); b.shapes.append([blade, Transform3D(B, P.call(0, 6.5, 0))])
	for i in 10: b.lump(o + Vector3(0, 1.1, 0) + _dir(i * TAU / 10.0) * rng.randf_range(1.6, 2.7), Vector3(1.6, 1.1, 1.3), seed * 3 + i, Mats.court_floor())
	# the lesser ones
	for i in 16:
		var a := i * 2.4 + 0.4; var r := 7.0 + 12.0 * fposmod(i * 0.618, 1.0); var p := c + _dir(a) * r
		if absf(angle_difference(a, PI)) < 0.35 or p.distance_to(c + Vector3(14, 0, 12)) < 2.5: continue
		var R := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))); var L := rng.randf_range(1.5, 2.6)
		d.beam(p - R.y * 0.3, p + R.y * L, 0.24, steel if i % 3 else iron, 0.07); d.beam(p + R * Vector3(-0.42, L, 0), p + R * Vector3(0.42, L, 0), 0.13, gold); d.beam(p + R.y * L, p + R.y * (L + 0.6), 0.1, SiteKit.PIECE._surface("silk"))
	for q: Array in [[0.5, 0.95, 0], [1.35, 1.9, 1], [2.1, 2.55, 0], [-1.95, -1.5, 1], [-2.6, -2.3, 0], [-0.35, 0.05, 1]]:
		var p0 := c + _dir(q[0]) * 19.4; var p1 := c + _dir(q[1]) * 19.4; var yaw := atan2(-(p1 - p0).z, (p1 - p0).x)
		b.pier(p0, 3.2, yaw); b._panel(p0, p1, yaw, 2.9, q[2] == 1, seed + int(q[0] * 10)); b.pier(p1, 3.2, yaw)
	for i in 4: InnerValley.cloud_pillar(b, c + _dir(i * TAU / 4.0 + 0.62) * 12.4, 6.6, i != 1, Mats.court_floor(), seed + i * 5)
	for i in 3: b.fire_bowl(c + _dir(i * TAU / 3.0 + 1.0) * 17.4, Color("ff6a3a"), 1.2, i == 0)
	clouds(b, c, 22.0, 9, 10)

## The bridge between the two isles: a long, low arch of jade you can stroll across, with lamps along its railings and
## gilded ribs beneath. A stone that never fell carries the middle of it.
static func span(b: SiteKit, d: SiteKit, a: Vector3, z: Vector3, col: Color, seed: int, storm := false) -> void:
	var arch := 2.6; var w := 4.8; var gold := SiteKit.PIECE._surface("gold"); var stone := SiteKit.crag_rock()
	b.bridge(a, z, w, arch)
	var at := func(t: float) -> Vector3: return a.lerp(z, t) + Vector3(0, sin(t * PI) * arch, 0)
	for s: float in [-1.0, 1.0]:
		var e := Vector3(0, 0, s)
		for i in 12:   # ribs under the deck's edges, springing from the isles
			var t := lerpf(0.07, 0.93, i / 12.0); var u := lerpf(0.07, 0.93, (i + 1) / 12.0)
			b.beam(at.call(t) + e * 1.9 + Vector3(0, -0.9 - 1.5 * pow(absf(t * 2.0 - 1.0), 2.0), 0), at.call(u) + e * 1.9 + Vector3(0, -0.9 - 1.5 * pow(absf(u * 2.0 - 1.0), 2.0), 0), 0.5, Mats.wall_stone())
			b.beam(at.call(t) + e * (w * 0.5 + 0.02) + Vector3(0, -0.42, 0), at.call(u) + e * (w * 0.5 + 0.02) + Vector3(0, -0.42, 0), 0.16, gold)
		for i in 5:   # lamps on the railing posts, lit all the way across
			var p: Vector3 = at.call((i + 0.5) / 5.0) + e * (w * 0.5 - 0.12)
			d.turn(p, [[0.7, 0.24], [0.9, 0.3], [1.0, 0.14], [1.9, 0.1], [2.0, 0.26]], Mats.wall_stone(), 8); d.fire(p + Vector3(0, 1.95, 0), 0.34, col, 0.0)
		if storm:   # iron chains from pylon to pylon instead of silk
			for q: Array in [[a, 1.0], [z, -1.0]]:
				var foot: Vector3 = q[0] + Vector3(q[1] * 0.6, 0, s * (w * 0.5 + 0.7)); b.turn(foot, [[-1.2, 0.8], [0.5, 0.75], [0.7, 0.5], [5.2, 0.34], [5.4, 0.55], [5.8, 0.1]], SiteKit.PIECE._surface("iron"), 7)
				b.chain(foot + Vector3(0, 5.1, 0), (at.call(0.5) as Vector3) + e * (w * 0.5 + 0.2) + Vector3(0, 1.0, 0), 1.6, SiteKit.PIECE._surface("iron"), 1.1, 0.22)
		for i in (0 if storm else 4):   # silk between them, stirring over the drop
			var p: Vector3 = at.call((i + 1.0) / 5.0) + e * (w * 0.5 + 0.1)
			d.box(Vector3(0.9, 1.5, 0.04), p + Vector3(0, -0.75, 0), SiteKit.PIECE._surface("silk"), 0.0, false); d.box(Vector3(1.0, 0.1, 0.1), p + Vector3(0, 0.0, 0), gold, 0.0, false)
		for p: Vector3 in [a, z]: d.path_light(p + Vector3(-1.2 if p == a else 1.2, 0, s * 3.4), 1.25, col)
	var m: Vector3 = at.call(0.5)   # the stone in the middle, and the pier that stands on it
	b.turn(m, [[-3.4, 1.5], [-3.0, 1.3], [-1.4, 1.1], [-0.6, 1.9]], Mats.wall_stone(), 8)
	b.crag(m + Vector3(0, -3.1, 0), 3.6, -9.0, seed * 11 + 3, stone); b.lump(m + Vector3(0, -3.3, 0), Vector3(4.0, 0.9, 3.8), seed, stone, turf(), 9)
	for i in 5: b.lump(m + _dir(i * 1.3 + 0.4) * (4.6 + i * 0.5) + Vector3(0, -5.0 - i * 1.1, 0), Vector3(0.7, 1.1, 0.7), seed * 3 + i, stone, null, 6)
	clouds(b, m + Vector3(0, -3.0, 0), 8.0, seed + 2, 5, StormIsle.STORM_CLOUD if storm else FAIR)

## The training ring's posts: jade stubs with a light in the cap.
static func ring_post(b: SiteKit, p: Vector3, cap: Material, stone: Material = null) -> void:
	b.turn(p, [[-0.4, 0.34], [0.22, 0.34], [0.3, 0.24], [1.35, 0.2], [1.42, 0.32], [1.54, 0.32]], stone if stone else Mats.wall_stone(), 8); b.turn(p, [[1.54, 0.2], [1.72, 0.24], [1.9, 0.02]], cap, 6)

## The Cloud Sea Terrace east of the sect: a small round court of the same make around its array.
static func terrace(w: World, c: Vector3) -> void:
	var col := Color("9fdcff"); var b := SiteKit.new(w, "Terrace"); var d := SiteKit.new(w, "TerraceDetail"); d.far = 260.0; b.recolor = dress(col); d.recolor = b.recolor
	rock(b, c, 14.0, turf(), col, 41, 1.15, 0.18)
	b.turn(c, [[-0.1, 10.4], [0.03, 10.4]], Mats.stone(), 36); b.ring(c + Vector3(0, 0.045, 0), 9.9, 10.5, Mats.wall_stone(), 0.1, 40)
	b.rail_arc(c, 12.9, 0.5, 2.0); b.rail_arc(c, 12.9, 2.45, 5.8)
	for k in 6:
		var a := (k + 0.5) * TAU / 6.0; var p := c + _dir(a) * 11.4
		b.turn(p, [[-0.1, 0.62], [0.3, 0.62], [0.4, 0.42], [3.5, 0.36], [3.6, 0.6], [3.8, 0.66]], Mats.stone(), 10); b.turn(p, [[1.0, 0.45], [1.14, 0.45]], SiteKit.PIECE._surface("gold"), 10); b.turn(p, [[3.0, 0.42], [3.14, 0.42]], SiteKit.PIECE._surface("gold"), 10)
		d.fire(p + Vector3(0, 3.78, 0), 0.8, col, 1.4)
		var s := CylinderShape3D.new(); s.radius = 0.5; s.height = 3.8; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.9, 0))])
	hoop(b, c + Vector3(0, 9.0, 0), Basis.from_euler(Vector3(PI * 0.5 + 0.12, 0, 0.1)), 6.4, 0.34, SiteKit.PIECE._surface("gold"), 40); hoop(b, c + Vector3(0, 9.0, 0), Basis.from_euler(Vector3(PI * 0.5 - 0.2, 0, -0.16)), 5.4, 0.22, Mats.stone(), 36)
	d.stamp("censer", c + Vector3(0, 0.03, -9.0), 0.0, Vector3.ONE * 1.1)
	if w.flora:
		for q: Array in [[2.2, 0.42], [5.95, 0.38]]: w.flora.tree("pine", c + _dir(q[0]) * 11.9, q[1])
	waterfall(b, c, 14.0, 0.18, 26.0, 2.0); clouds(b, c, 14.0, 3, 9)
	b.commit(); d.commit()
