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
		var h := rng.randf_range(16.0, 46.0); var r0 := rng.randf_range(2.6, 4.8)
		b.cyl(r0 * rng.randf_range(0.45, 0.7), r0, h, p + Vector3(0, h * 0.5 - 1.0, 0), rock, 7, true)
		for k in 2: b.cyl(0.0, rng.randf_range(1.0, 1.8), rng.randf_range(2.5, 4.0), p + Vector3(rng.randf_range(-0.8, 0.8), h + 0.6 + k * 0.4, rng.randf_range(-0.8, 0.8)), pine, 6, false)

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
	b.pavilion(hc + Vector3(0, Terrain.h(hc.x, hc.z) - hc.y + 8 * 1.3 - 0.6, 0), 3.0, 3.0)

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

## A sage carved into the cliff: seated, hands folded, taller than any hall.
static func _colossus(b: Builder, c: Vector3, B: Basis) -> void:
	var rock := Mats.pbr("cliff_side", 4.0, Color("6a7060"))                     # dark, mossy cliff
	var carve := Mats.plain(Color("c07a52"), 0.9, 0.0, "sage")   # warm red sandstone
	var yw := atan2(B.z.x, B.z.z)
	var cc := c + B * Vector3(0, 0, -44.0)
	b.box(Vector3(56.0, 54.0, 14.0), Vector3(cc.x, c.y + 24.0, cc.z), rock, yw, true)
	var s := c + B * Vector3(0, 0, -30.0)
	b.box(Vector3(22.0, 6.0, 9.0), s + Vector3(0, 3.0, 0), carve, yw, true)            # crossed legs
	b.cyl(6.5, 8.5, 16.0, s + Vector3(0, 14.0, -1.0), carve, 12, false)                # robed body
	b.box(Vector3(17.0, 3.0, 6.0), s + Vector3(0, 21.0, -1.0), carve, yw, false)       # shoulders
	b.sphere(4.2, s + Vector3(0, 27.5, -0.5), carve, Vector3(1.0, 1.15, 1.0))          # head
	b.cyl(1.6, 2.4, 3.0, s + Vector3(0, 32.5, -0.5), carve, 10, false)                 # topknot crown
	b.box(Vector3(7.0, 2.4, 4.0), s + B * Vector3(0, 8.2, 3.5), carve, yw, false)      # folded hands
	for sx in [-1.0, 1.0]: b.cyl(1.4, 2.0, 12.0, s + B * Vector3(sx * 8.5, 14.0, 0.5), carve, 8, false)   # arms
	for sx in [-1.0, 1.0]: b.brazier(c + B * Vector3(sx * 12.0, 0, -26.0), Color("ffc070"))
