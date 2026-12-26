class_name Vistas
extends RefCounted
## Landmark vistas in the outer lands, after famous Chinese scenery: a stone forest of karst spires, rice
## terraces climbing a hill, a pagoda over a lotus lake with a moon bridge, a monastery hung on a cliff, a
## watchtower wall along a ridge and a sage carved into a cliff. From realm 7 on, every other realm's
## cultivation grounds lie at one of them (the rest float as Floating Isles); see Isles.

const R := 34.0          # flattened ground around each vista's centre
const KINDS := [
	["spires", "Stone Forest of Ten Thousand Spires", "林"],
	["terraces", "Dragon-Spine Terraces", "田"],
	["pagoda", "Moonlit Pagoda Lake", "塔"],
	["hanging", "Hanging Cloud Monastery", "寺"],
	["wall", "Ridge of the Long Wall", "城"],
	["colossus", "Cliff of the Carved Sage", "圣"],
]
static var _list: Array = []

## The vistas: [{kind, n, g, pos}], placed by a fixed seed in the outer lands, clear of towns, sects, halls,
## the passes, the river and each other.
static func list() -> Array:
	if not _list.is_empty(): return _list
	var rng := RandomNumberGenerator.new(); rng.seed = 7171
	var taken: Array = []
	for t in Terrain.settlements(): taken.append([t.pos, 180.0])
	for k in Terrain.SECT_HOMES: taken.append([Terrain.SECT_HOMES[k].pos, 180.0])
	for k in Terrain.PATH_HALLS: taken.append([Terrain.PATH_HALLS[k].pos, 180.0])
	for d: Vector2 in Terrain.PASSES: taken.append([d.normalized() * 650.0, 120.0])
	for kd in KINDS:
		for tries in 600:
			var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(630.0, 705.0)
			var ok := absf(p.y - Terrain.river_z(p.x)) > 70.0
			for tk in taken: if p.distance_to(tk[0]) < tk[1]: ok = false
			if not ok: continue
			_list.append({kind = kd[0], n = kd[1], g = kd[2], pos = p})
			taken.append([p, 220.0])
			break
	return _list

static func ground(v: Dictionary) -> Vector3:
	return Vector3(v.pos.x, Terrain.h(v.pos.x, v.pos.y), v.pos.y)

## Scenery for every vista (built once with the world). The middle ~22 m stay clear for the grounds.
static func build(w: World) -> void:
	for v in list():
		var c := ground(v)
		var out: Vector2 = (v.pos as Vector2).normalized()
		var yaw := atan2(-out.x, -out.y)                 # facing the valley
		var B := Basis(Vector3.UP, yaw)
		if Landmarks.frames.has(v.kind): Landmarks.build(w, v.kind, c, B); _name(w, v, c); await w.get_tree().process_frame; continue
		var b := Builder.new(w, v.n)
		match v.kind:
			"spires": _spires(b, c)
			"terraces": _terraces(b, c, B)
			"pagoda": _pagoda(b, c, B)
			"hanging": _hanging(b, c, B)
			"wall": _wall(b, c, B)
			"colossus": _colossus(b, c, B)
		# a gate towards the valley and two braziers
		b.paifang(c + B * Vector3(0, 0, 26.0), yaw, 9.0, 7.0)
		for s in [-1.0, 1.0]: b.brazier(c + B * Vector3(s * 6.0, 0, 24.0))
		b.commit()
		_name(w, v, c)

static func _name(w: World, v: Dictionary, c: Vector3) -> void:
	var lb := Label3D.new(); lb.text = v.n; lb.position = c + Vector3(0, 16.0, 0); lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 96; lb.pixel_size = 0.03; lb.modulate = Color("f6eddb"); lb.outline_size = 18; lb.outline_modulate = Color(0, 0, 0, 0.8)
	lb.visibility_range_end = 700.0
	w.add_child(lb)

static func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, Terrain.h(p.x, p.z), p.z)

## Karst pillars in a broken ring, pines on their heads.
static func _spires(b: Builder, c: Vector3) -> void:
	var rock := Mats.pbr("cliff_side", 3.0, Color("a8a294"))
	var pine := Mats.plain(Color("2f4a2a"), 0.9)
	var rng := RandomNumberGenerator.new(); rng.seed = 99
	for i in 22:
		var a := float(i) / 22.0 * TAU + rng.randf_range(-0.1, 0.1)
		var rr := rng.randf_range(25.0, 40.0)
		var p := _on_ground(c + Vector3(cos(a) * rr, 0, sin(a) * rr))
		var here: bool = Grounds.taken(p.x, p.z, 4.0)   # a gap where the pole yard stands
		var h := rng.randf_range(16.0, 46.0); var r0 := rng.randf_range(2.6, 4.8)
		var top := r0 * rng.randf_range(0.45, 0.7)
		if not here: b.cyl(top, r0, h, p + Vector3(0, h * 0.5 - 1.0, 0), rock, 7, true)
		for k in 2:
			var w0 := rng.randf_range(1.0, 1.8); var h0 := rng.randf_range(2.5, 4.0); var o := Vector3(rng.randf_range(-0.8, 0.8), h + 0.6 + k * 0.4, rng.randf_range(-0.8, 0.8))
			if not here: b.cyl(0.0, w0, h0, p + o, pine, 6, false)

## Rice terraces stepping up a hill behind the grounds, water shining on every step.
static func _terraces(b: Builder, c: Vector3, B: Basis) -> void:
	var earth := Mats.pbr("monastery_stone_floor", 3.0, Color("8a7a5a"))
	var paddy := Mats.plain(Color("6fa08a"), 0.08, 0.1)
	var rice := Mats.plain(Color("8ab04a"), 0.8)
	var hc := c + B * Vector3(0, 0, -44.0)
	for i in 8:
		var rr := 30.0 - i * 3.4; var hh := 1.3
		var y := Terrain.h(hc.x, hc.z) + i * hh
		b.cyl(rr, rr + 0.6, hh, Vector3(hc.x, y + hh * 0.5 - 0.6, hc.z), earth, 30, true)
		b.cyl(rr - 0.7, rr - 0.7, 0.06, Vector3(hc.x, y + hh - 0.55, hc.z), paddy if i % 2 == 0 else rice, 30, false)
	if not World.valley_remake: b.pavilion(hc + Vector3(0, Terrain.h(hc.x, hc.z) - hc.y + 8 * 1.3 - 0.6, 0), 3.0, 3.0)

## A lotus lake with a seven-tier pagoda on its shore and a moon bridge across it.
static func _pagoda(b: Builder, c: Vector3, B: Basis) -> void:
	var water := Mats.plain(Color("2f5a66"), 0.04, 0.3)
	var lotus := Mats.plain(Color("e8a0c0"), 0.6); var pad := Mats.plain(Color("3e7a3a"), 0.7)
	var lc := c + B * Vector3(-8.0, 0, -36.0)
	b.cyl(16.0, 16.0, 0.08, Vector3(lc.x, c.y + 0.06, lc.z), water, 32, false)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 14:
		var a := rng.randf() * TAU; var rr := rng.randf_range(4.0, 14.0)
		var p := Vector3(lc.x + cos(a) * rr, c.y + 0.12, lc.z + sin(a) * rr)
		b.cyl(0.7, 0.7, 0.04, p, pad, 8, false)
		if i % 3 == 0: b.sphere(0.25, p + Vector3(0, 0.25, 0), lotus)
	b.bridge(lc + B * Vector3(-16.5, 0, 0), lc + B * Vector3(16.5, 0, 0), 3.0, 3.4)
	b.pagoda(_on_ground(c + B * Vector3(22.0, 0, -36.0)), 7, 6.0)
	b.pavilion(_on_ground(c + B * Vector3(-26.0, 0, -22.0)), 3.2, 3.2)

## A sheer cliff with a monastery clinging to its face: halls on stilts, walkways between them.
static func _hanging(b: Builder, c: Vector3, B: Basis) -> void:
	var rock := Mats.pbr("cliff_side", 4.0, Color("7a7a70"))
	var red := Mats.plain(Color("9a2a1e"), 0.6)
	var cc := c + B * Vector3(0, 0, -42.0)
	b.box(Vector3(70.0, 60.0, 14.0), Vector3(cc.x, c.y + 27.0, cc.z), rock, atan2(B.z.x, B.z.z), true)
	for i in 4:
		var x := -18.0 + i * 12.0; var y := 10.0 + float(i % 2) * 7.0
		var hp := c + B * Vector3(x, y, -32.0)
		b.box(Vector3(9.0, 0.4, 7.0), hp, Mats.dark_wood(), atan2(B.z.x, B.z.z), true)
		for sx in [-1.0, 1.0]:
			var pp := c + B * Vector3(x + sx * 3.5, y * 0.5, -29.0)
			b.cyl(0.22, 0.22, y, pp, red, 6, false)
		b.box(Vector3(7.0, 3.2, 5.5), hp + Vector3(0, 1.8, 0), Mats.plaster(), atan2(B.z.x, B.z.z), false)
		for sx in [-1.0, 1.0]: b.box(Vector3(0.35, 3.2, 0.35), hp + B * Vector3(sx * 3.4, 1.8, 2.8), red, atan2(B.z.x, B.z.z), false)
		b.roof(hp + Vector3(0, 3.4, 0), atan2(B.z.x, B.z.z), 4.4, 3.6, 2.2, 0.55, false)
		if i < 3:
			var a := c + B * Vector3(x + 4.5, y + 0.2, -31.0); var e := c + B * Vector3(x + 7.5, 10.0 + float((i + 1) % 2) * 7.0 + 0.2, -31.0)
			var mid := (a + e) * 0.5
			b.box(Vector3(a.distance_to(e) + 0.5, 0.2, 1.4), mid, Mats.dark_wood(), atan2(B.z.x, B.z.z), false)
	b.light(c + B * Vector3(0, 14.0, -28.0), Color("ffb85c"), 1.6, 20.0)

## A watchtower wall marching along the ridge behind the grounds.
static func _wall(b: Builder, c: Vector3, B: Basis) -> void:
	var pts := []
	for i in 7:
		var x := -48.0 + i * 16.0
		pts.append(_on_ground(c + B * Vector3(x, 0, -40.0 - 6.0 * sin(i * 0.9))))
	for i in pts.size() - 1:
		b.wall(pts[i], pts[i + 1], 4.6)
	for i in range(0, pts.size(), 2):
		var p: Vector3 = pts[i]
		b.box(Vector3(6.0, 9.0, 6.0), p + Vector3(0, 4.5, 0), Mats.wall_stone(), 0.0, true)
		b.roof(p + Vector3(0, 9.0, 0), atan2(B.z.x, B.z.z), 3.6, 3.6, 2.4, 0.5, false)
		b.light(p + Vector3(0, 10.5, 0), Color("ffa040"), 1.2, 14.0)

## A sage carved into the cliff: seated on a lotus in an arched niche, hands folded in the lap, taller than any
## hall. Built from rounded forms (ellipsoids, tapered limbs) inside a craggy, broken cliff.
static func _colossus(b: Builder, c: Vector3, B: Basis) -> void:
	var rock := Mats.pbr("cliff_side", 4.0, Color("d8d0b8"))                     # weathered, mossy cliff
	var dark := Mats.pbr("cliff_side", 3.0, Color("6a6458"))                     # the shadowed niche
	var carve := Mats.plain(Color("c07a52"), 0.9, 0.0, "sage")                    # warm red sandstone
	var gold := Mats.plain(Color("b8904a"), 0.6, 0.3, "sage_halo")
	var yw := atan2(B.z.x, B.z.z)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var s := c + B * Vector3(0, 0, -30.0)
	var L := func(v: Vector3) -> Vector3: return s + B * v   # local: x right, y up, +z out of the cliff
	# the cliff: broken blocks behind and around an arched niche, boulders at its foot
	b.box(Vector3(60.0, 44.0, 12.0), L.call(Vector3(0, 20.0, -20.0)), rock, yw, true)
	for i in 8:   # a broken skyline instead of a flat top
		var x := -30.0 + i * 8.5 + rng.randf_range(-2.0, 2.0)
		var hh := rng.randf_range(8.0, 22.0) * (1.0 - absf(x) / 60.0)
		b.box(Vector3(rng.randf_range(8.0, 12.0), hh, rng.randf_range(9.0, 13.0)), L.call(Vector3(x, 42.0 + hh * 0.5, rng.randf_range(-22.0, -16.0))), rock, yw + rng.randf_range(-0.25, 0.25), false, rng.randf_range(-0.15, 0.15), rng.randf_range(-0.3, 0.3))
	for i in 22:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(19.0, 34.0); var y := rng.randf_range(0.0, 50.0)
		var sz := Vector3(rng.randf_range(8.0, 16.0), rng.randf_range(10.0, 22.0), rng.randf_range(8.0, 14.0))
		b.box(sz, L.call(Vector3(x, y, rng.randf_range(-16.0, -6.0))), rock, yw + rng.randf_range(-0.3, 0.3), i < 12, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.25, 0.25))
	for i in 9:   # the brow overhanging the niche
		var x := rng.randf_range(-22.0, 22.0)
		b.box(Vector3(rng.randf_range(10.0, 16.0), rng.randf_range(6.0, 10.0), rng.randf_range(10.0, 14.0)), L.call(Vector3(x, rng.randf_range(44.0, 54.0), rng.randf_range(-12.0, -6.0))), rock, yw + rng.randf_range(-0.3, 0.3), false, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.3))
	b.box(Vector3(34.0, 38.0, 3.0), L.call(Vector3(0, 19.0, -12.5)), dark, yw, false)                  # niche back
	_ell(b, L.call(Vector3(0, 38.0, -12.0)), B, Vector3(17.0, 9.0, 2.0), dark)                          # its arched top
	for i in 10:
		var x := rng.randf_range(-36.0, 36.0)
		if absf(x) < 16.0: x = signf(x) * 16.0 + x * 0.3
		_ell(b, L.call(Vector3(x, 1.0, rng.randf_range(-6.0, 2.0))), B, Vector3(rng.randf_range(2.5, 5.0), rng.randf_range(2.0, 3.5), rng.randf_range(2.5, 4.5)), rock)
	# lotus pedestal
	b.cyl(13.0, 13.6, 3.0, L.call(Vector3(0, 1.5, 0)), carve, 32, true)
	for k in 18:
		var a := k * TAU / 18.0
		var pp := Vector3(sin(a) * 13.2, 2.6, cos(a) * 13.2)
		var pb := B * Basis.from_euler(Vector3(-0.55, a, 0))
		b.mesh(_sph(), carve, Transform3D(pb * Basis.from_scale(Vector3(2.5, 1.0, 3.4)), L.call(pp)))
	# seated figure
	_ell(b, L.call(Vector3(0, 5.6, 1.5)), B, Vector3(12.5, 3.6, 7.0), carve)                          # crossed legs and lap
	for sx in [-1.0, 1.0]: _ell(b, L.call(Vector3(sx * 8.8, 5.0, 3.6)), B, Vector3(4.2, 2.8, 4.2), carve)   # knees
	_ell(b, L.call(Vector3(0, 9.5, -0.5)), B, Vector3(8.6, 6.0, 6.2), carve)                           # robe over the hips
	_limb(b, L.call(Vector3(0, 8.0, -1.0)), L.call(Vector3(0, 19.5, -1.0)), 8.0, 6.4, carve, 24)        # torso
	_ell(b, L.call(Vector3(0, 17.0, 0.2)), B, Vector3(6.8, 5.6, 4.6), carve)                           # chest
	_ell(b, L.call(Vector3(0, 20.4, -0.8)), B, Vector3(9.6, 2.6, 4.8), carve)                          # sloping shoulders
	for sx in [-1.0, 1.0]:
		var sh: Vector3 = L.call(Vector3(sx * 8.4, 19.6, -0.6)); var el: Vector3 = L.call(Vector3(sx * 9.6, 11.0, 2.2)); var hd: Vector3 = L.call(Vector3(sx * 2.6, 8.8, 4.6))
		_limb(b, sh, el, 2.6, 2.2, carve); _ell(b, el, B, Vector3(2.4, 2.4, 2.4), carve); _limb(b, el, hd, 2.2, 1.8, carve)
		_limb(b, L.call(Vector3(sx * 6.0, 19.0, 1.8)), L.call(Vector3(sx * 4.5, 9.0, 4.2)), 0.5, 0.4, carve, 8)   # a fold of the robe
	_ell(b, L.call(Vector3(0, 8.8, 5.0)), B, Vector3(4.4, 1.8, 2.8), carve)                            # hands folded in the lap
	_limb(b, L.call(Vector3(0, 21.0, -0.6)), L.call(Vector3(0, 24.0, -0.4)), 2.2, 2.0, carve, 16)      # neck
	_ell(b, L.call(Vector3(0, 27.2, 0.0)), B, Vector3(3.9, 4.7, 4.1), carve)                           # head
	for sx in [-1.0, 1.0]: _ell(b, L.call(Vector3(sx * 4.0, 26.4, -0.3)), B, Vector3(0.8, 2.7, 1.3), carve)   # long ears
	_ell(b, L.call(Vector3(0, 31.6, -0.3)), B, Vector3(2.2, 2.2, 2.2), carve)                          # topknot
	_ell(b, L.call(Vector3(0, 28.2, 3.7)), B, Vector3(0.6, 1.1, 0.8), carve)                           # nose
	# halo behind the head
	var tor := TorusMesh.new(); tor.inner_radius = 8.2; tor.outer_radius = 9.4; tor.rings = 40; tor.ring_segments = 8
	b.mesh(tor, gold, Transform3D(B * Basis(Vector3.RIGHT, PI * 0.5), L.call(Vector3(0, 27.5, -6.0))))
	var disc := CylinderMesh.new(); disc.top_radius = 8.3; disc.bottom_radius = 8.3; disc.height = 0.4; disc.radial_segments = 40
	b.mesh(disc, dark, Transform3D(B * Basis(Vector3.RIGHT, PI * 0.5), L.call(Vector3(0, 27.5, -6.4))))
	b.light(L.call(Vector3(0, 30.0, 10.0)), Color("ffc890"), 1.4, 30.0)
	for sx in [-1.0, 1.0]: b.brazier(c + B * Vector3(sx * 12.0, 0, -26.0), Color("ffc070"))

static var _sphere: SphereMesh
static func _sph() -> SphereMesh:
	if _sphere == null:
		_sphere = SphereMesh.new(); _sphere.radius = 1.0; _sphere.height = 2.0; _sphere.radial_segments = 20; _sphere.rings = 10
	return _sphere
## An ellipsoid with half-extents e, turned with the basis B.
static func _ell(b: Builder, p: Vector3, B: Basis, e: Vector3, mat: Material) -> void:
	b.mesh(_sph(), mat, Transform3D(B * Basis.from_scale(e), p))
## A tapered round limb from a to z.
static func _limb(b: Builder, a: Vector3, z: Vector3, r_a: float, r_z: float, mat: Material, sides := 14) -> void:
	var dir := z - a
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var cm := CylinderMesh.new(); cm.top_radius = r_z; cm.bottom_radius = r_a; cm.height = dir.length(); cm.radial_segments = sides; cm.rings = 1
	b.mesh(cm, mat, Transform3D(Basis(x, y, x.cross(y)), (a + z) * 0.5))
