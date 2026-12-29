class_name LandSites
extends RefCounted
## What stands in the lands behind the sects (Domains holds where, this builds it): their water, the stops of the three
## paths and the hunting grounds.

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))

static func build(w: World) -> void:
	if not Domains.on(): return
	for k: String in Domains.AT:
		for i in range(2, 8): World.bare.append([Domains.qi_at(k, i), 7.6]); World.bare.append([Domains.ring_at(k, i), 7.6])
	_waters(w)

## The stops of the three paths, each with a qi array and a training ring of the same step.
static func open(w: World) -> void:
	if not Domains.on(): return
	for k: String in Domains.AT:
		for i in range(2, 8): _stop(w, k, i)
	for k: String in Domains.LANDS:
		for i in Domains.LANDS[k].hunts.size(): _hunt(w, k, i)

static func _stop(w: World, k: String, i: int) -> void:
	var c := Domains.stop(k, i); var B := Domains.frame(k, i); var fire: Color = Terrain.PATH_HALLS[k].fire; var q := Domains.qi_at(k, i); var t := Domains.ring_at(k, i)
	var a := w.at(q.x, q.y); var r := w.at(t.x, t.y)
	w._array(a + Vector3(0, -0.06, 0), 5.0, i, fire, Domains.qi_name(k, i), look(k, i)); w.arrays[-1].path = k
	w._train_ring(r, 6.5, fire, Domains.ring_name(k, i), i, false, false); w.train_zones[-1].path = k
	var b := SiteKit.new(w, "Stop_%s_%d" % [k, i]); var d := SiteKit.new(w, "Stop_%s_%d_detail" % [k, i]); b.far = 520.0; d.far = 190.0
	match k:
		"righteous": b.recolor = Sects.virtue_dress()
		"demonic":
			b.recolor = Sects.lotus_dress().duplicate()   # its reeds are as grey as its grass
			b.recolor[SiteKit.tone("leafy_grass", 1.2, Color(0.7, 0.82, 0.45), "reed", 0.4, 0.0)] = SiteKit.tone("leafy_grass", 1.2, Color(0.5, 0.48, 0.5), "deadreed", 0.6, 0.0)
		"beast": b.recolor = Sects.den_dress().duplicate(); b.recolor[Mats.court_floor()] = _earth()
	d.recolor = b.recolor
	var f := {w = w, b = b, d = d, c = c, B = B, yaw = B.get_euler().y, a = a, r = r, fire = fire, glow = Mats.glow(fire, 1.0, 1.0, false)}
	if k == "beast": [_trampled, _claw_rock, _hollow, _ribs, _ancestor, _crown][i - 2].call(f)
	if k == "demonic": [_reedbed, _sunken_gate, _orchids, _bell, _eclipse, _abyss][i - 2].call(f)
	if k == "righteous": [_orchard, _mirrors, _ginkgo, _cranes, _stele, _undying][i - 2].call(f)
	if k != "demonic" or i != 7: _marker(f, i); _walks(f, k, i)
	b.commit(); d.commit()

## What a stop's dais is cut from: its sect's stone, with a pattern of its own.
static func look(k: String, i: int) -> Dictionary:
	var l := Grounds.look(k).duplicate(); l.motif = {righteous = [1, 2, 5, 1, 2, 1], demonic = [3, 5, 3, 1, 2, 3], beast = [4, 4, 5, 4, 5, 4]}[k][i - 2]; if k == "righteous": l.tint = Color(1.62, 1.54, 1.42); l.rim = _white()
	return l

## A place in a stop's own frame, on the ground there.
static func _p(f: Dictionary, x: float, z: float, y := 0.0) -> Vector3: var v: Vector3 = f.c + f.B * Vector3(x, 0, z); return Vector3(v.x, Terrain.h(v.x, v.z) + y, v.z)

## The stone at the way in: which stop of the path this is, counted from the hall.
static func _marker(f: Dictionary, i: int) -> void:
	var b: SiteKit = f.b; var B: Basis = f.B
	for s: float in [-1.0, 1.0]: f.d.path_light(_p(f, s * 4.4, 22.5), 1.1, f.fire)
	var o := _p(f, 6.6, 21.0); var T := B * Basis(Vector3.UP, 0.25); b.turn(o, [[-0.3, 0.95], [0.3, 0.9], [0.4, 0.72]], Mats.wall_stone(), 8); b.mesh(Grounds._box(Vector3(0.95, 2.3, 0.34)), Mats.court_floor(), Transform3D(T, o + Vector3(0, 1.5, 0))); b.mesh(Grounds._box(Vector3(1.2, 0.2, 0.56)), Mats.wall_stone(), Transform3D(T, o + Vector3(0, 2.74, 0)))
	Grounds._text(b, o + T * Vector3(0, 2.0, 0.18), T, "一二三四五六七"[i - 1], f.fire.darkened(0.45), 0.8); b.box(Vector3(0.5, 0.05, 0.03), o + T * Vector3(0, 1.3, 0.18), f.glow, f.yaw + 0.25, false); Landmarks.post(b, o, 0.75, 2.8)

## The ways through a stop: from the road to a round in the middle, and from there to both grounds.
static func _walks(f: Dictionary, k: String, i: int) -> void:
	if k == "beast" and i == 4:   # down into the hollow, and along its edge to the ring
		_climb(f, Vector2(0, 24.0), Vector2(0, 5.0), 3.2, Mats.wall_stone()); _climb(f, Vector2(-1.6, 18.5), Vector2(-10.2, 16.4), 2.4, Mats.wall_stone()); return
	var at: Array = Domains.AT[k][i - 2]; var hub := Vector2(0, 8.0); var q := Vector2(at[0], at[1]); var t := Vector2(at[2], at[3])
	if k == "righteous" and i == 5: q = Vector2(0, 10.5)   # to the foot of its stair
	elif k == "righteous" and i == 3: q = q.move_toward(hub, 5.2)
	_walk(f, k, Vector2(0, 24.5), hub, 3.4); _walk(f, k, hub, q.move_toward(hub, 6.2 if q.y != 10.5 else 0.0), 2.6); _walk(f, k, hub, t.move_toward(hub, 6.6), 2.6)
	var h := _p(f, hub.x, hub.y); World.bare.append([Vector2(h.x, h.z), 3.2])
	if k == "beast": f.b.turn(h, [[-0.3, 3.3], [0.035, 3.0]], Mats.court_floor(), 11)
	else: f.b.turn(h, [[-0.3, 3.2], [0.07, 3.0]], Mats.court_floor(), 24); f.b.ring(h + Vector3(0, 0.085, 0), 2.5, 2.8, _s("gold"), 0.05, 24)

static func _walk(f: Dictionary, k: String, a: Vector2, z: Vector2, w: float) -> void:
	var L := a.distance_to(z)
	if L < 1.0: return
	for i in ceili(L / 1.6) + 1: World.bare.append([_xz2(f, a.move_toward(z, i * 1.6)), w * 0.62])
	if k == "beast": f.b.box(Vector3(w, 0.2, L), (_p(f, a.x, a.y) + _p(f, z.x, z.y)) * 0.5 - Vector3(0, 0.07, 0), Mats.court_floor(), f.yaw + atan2(z.x - a.x, z.y - a.y), false)   # beaten earth
	else: f.b.lane(_p(f, a.x, a.y, 0.05), _p(f, z.x, z.y, 0.05), w)
static func _xz2(f: Dictionary, q: Vector2) -> Vector2: return _xz(f, q.x, q.y)

## Steps laid on the slope of the ground from a to z (x, z of the stop's frame).
static func _climb(f: Dictionary, a: Vector2, z: Vector2, w: float, mat: Material) -> void:
	var n := roundi(a.distance_to(z) / 0.46); var yaw: float = f.yaw + atan2(z.x - a.x, z.y - a.y)
	for i in n:
		var q := a.lerp(z, (i + 0.5) / n); var p := _p(f, q.x, q.y); f.b.box(Vector3(w, 0.5, 0.5), p - Vector3(0, 0.19, 0), mat, yaw, false)
		if i % 3 == 0: World.bare.append([_xz(f, q.x, q.y), w * 0.62])

# ───────────── the Vale of Clear Light ─────────────
static func _white() -> Material: return SiteKit.tone("white_plaster_rough_01", 2.2, Color(2.22, 1.92, 1.9), "virtuewall3", 0.4, 0.0)   # as the hall's own walls
static func _s(slot: String) -> Material: return SiteKit.PIECE._surface(slot)

## A stone lotus on a stalk with a flame in it.
static func _lotus_lamp(b: SiteKit, p: Vector3, fire: Color, k := 1.0) -> void:
	var white := _white(); b.turn(p, [[-0.1, 0.36 * k], [0.2 * k, 0.36 * k], [0.3 * k, 0.2 * k], [0.9 * k, 0.16 * k], [1.0 * k, 0.34 * k]], white, 9); b.fire(p + Vector3(0, 1.08 * k, 0), 0.5 * k, fire, 0.7)
	for j in 6: b.lump(p + _dir(j * TAU / 6.0) * 0.24 * k + Vector3(0, 1.14 * k, 0), Vector3(0.2, 0.42, 0.34) * k, int(p.x) * 7 + j, white, null, 5)
	Landmarks.post(b, p, 0.34 * k, 1.3 * k)

## 2: fruit trees hung with lamps, one for everyone who ever took the vows.
static func _orchard(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var white := _white(); Grounds._round(b, f.r, 6.8, Mats.court_floor(), _s("gold"), 0.16); var n := 0
	for i in 8: var a := (i + 0.5) * TAU / 8.0; _lotus_lamp(d, f.r + _dir(a) * 6.9, f.fire, 0.8)
	for q: Array in [[-7.5, -17.5], [2.0, -21.5], [11.5, -17.0], [-15.0, -11.0], [-9.0, 6.5], [-17.5, 3.0], [-14.0, 14.5], [-6.5, 15.5], [11.0, -5.5], [20.0, -9.5], [22.5, 0.5], [7.0, 17.0], [-20.5, -5.0]]:
		var p := _p(f, q[0], q[1], -0.1); _round_tree(f, p, 6.4 + 0.8 * (n % 3), Color(3.3, 2.35, 1.75) if n % 3 else Color(3.5, 2.9, 2.2), 20 + n, 7, 3, 190.0)
		for j in 5:   # lamps on cords from the boughs
			var o := p + _dir(j * TAU / 5.0 + n) * (1.5 + 0.35 * (j % 2)); var y := 2.35 + 0.3 * ((n + j) % 3); d.beam(o + Vector3(0, y + 1.3, 0), o + Vector3(0, y + 0.3, 0), 0.025, Grounds._rope()); d.lantern(o + Vector3(0, y + 0.34, 0), n + j, 0.5, f.fire, 0.35)
		n += 1
	for q: Array in [[Vector2(-23.5, -9.0), Vector2(-22.0, -1.0)], [Vector2(-20.0, 10.0), Vector2(-15.0, 18.5)], [Vector2(16.0, -21.0), Vector2(23.0, -13.0)]]:
		var o := _p(f, q[0].x, q[0].y); var z := _p(f, q[1].x, q[1].y); b.panel_wall(o, z, 1.5, 3.4)
	d.stamp("censer", _p(f, 2.0, -18.6), f.yaw, Vector3.ONE * 1.1)
static func _xz(f: Dictionary, x: float, z: float) -> Vector2: var p := _p(f, x, z); return Vector2(p.x, p.z)

## 3: a pool so still that the array seems to float in the sky; bronze mirrors look on while you train.
static func _mirrors(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var white := _white(); var gold := _s("gold"); var bronze := _s("bronze"); var B: Basis = f.B
	b.turn(f.a, [[-0.3, 11.4], [0.03, 11.2]], Grounds._water(Color("7fb4c0")), 40); b.ring(f.a + Vector3(0, 0.12, 0), 11.1, 12.0, white, 0.4, 44); Grounds._pads(d, f.a, 7.6, 10.6, 16, 5)
	for s: float in [-1.0, 1.0]: d.path_light(f.a + B * Vector3(11.6, 0.1, s * 2.0), 0.95, f.fire)
	b.lane(f.a + B * Vector3(12.0, 0.16, 0), f.a + B * Vector3(6.0, 0.16, 0), 2.4)
	Grounds._round(b, f.r, 6.8, Mats.court_floor(), gold, 0.16)
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0; var o: Vector3 = f.r + _dir(a) * 7.6; var T := Basis(Vector3.UP, atan2(-cos(a), -sin(a))); var X := T * Basis(Vector3.RIGHT, PI * 0.5 - 0.08); var m := o + Vector3(0, 2.15, 0)
		b.turn(o, [[-0.2, 0.62], [0.24, 0.58], [0.34, 0.34], [0.8, 0.22], [0.95, 0.3]], white, 9)
		b.turn(m - T.z * 0.07, [[0, 1.12], [0.14, 1.12]], gold, 20, X); b.turn(m + T.z * 0.02, [[0, 0.98], [0.1, 0.96]], Mats.plain(Color("d8c49a"), 0.12, 0.85, "mirror"), 20, X); Landmarks.post(b, o, 0.6, 3.2)
	for q: Array in [[-13, -16, 1.0], [-22, -8, 0.8], [18, -14, 0.9], [2, -21, 0.75], [-20, 12, 0.8]]: Grounds._willow_tree(b, _p(f, q[0], q[1]), 9.5 * q[2], int(q[0]) + 40)

## 4: one tree, gold the whole year round. Its keepers train with the stones they lay about its roots.
static func _ginkgo(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var white := _white(); var gold := Mats.plain(Color("e8b830"), 0.8, 0.0, "ginkgo"); var bark := SiteKit.tone("wood_floor_worn", 1.4, Color(0.78, 0.7, 0.58), "ginkgobark", 0.7); var o := _p(f, -9.0, -20.0)
	_round_tree(f, o, 19.0, Color(2.9, 1.75, 0.42), 88, 14, 5, 520.0)
	for i in 7: var a := i * TAU / 7.0 + 0.2; Grounds._limb(b, [o + _dir(a) * 1.2 + Vector3(0, 0.7, 0), o + _dir(a) * 2.8 + Vector3(0, 0.3, 0), o + _dir(a + 0.25) * 4.6 - Vector3(0, 0.25, 0)], [0.62, 0.4, 0.14], bark, 7)
	b.ring(o + Vector3(0, 0.3, 0), 6.0, 6.7, white, 0.7, 30, 0.0)
	Grounds._round(b, f.r, 6.8, Mats.court_floor(), _s("gold"), 0.16)
	for i in 7: var a := i * TAU / 7.0 + 0.5; Grounds._weight(b, f.r + _dir(a) * 7.7, -a, 1.0 + 0.25 * (i % 3), i % 2 == 1)
	for i in 4: var a := i * TAU / 4.0 + 0.1; _lotus_lamp(d, f.r + _dir(a) * 7.8, f.fire, 0.85)
	var leaf := []   # leaves on the ground
	for i in 260: var a := i * 2.39996; var r := 17.0 * sqrt((i + 0.5) / 260.0); var v := o + _dir(a) * r; leaf.append(Transform3D(Basis.from_euler(Vector3(0.12 * sin(i * 3.0), a, 0.1 * cos(i * 5.0))), Vector3(v.x, Terrain.h(v.x, v.z) + 0.05, v.z)))
	var m := BoxMesh.new(); m.size = Vector3(0.3, 0.012, 0.24); Landmarks.strew(d.root, m, gold, leaf, 70.0)
	b.balustrade(_p(f, 6.0, -23.0), _p(f, 21.0, -15.0)); d.stamp("meditation", _p(f, 8.5, -16.0), f.yaw + 0.6, Vector3.ONE * 0.8, false)

## A broad tree `h` high: boughs that rise like a fan round its trunk, and `per` round heads of leaves on every one.
static func _round_tree(f: Dictionary, p: Vector3, h: float, tint: Color, seed: int, boughs: int, per: int, far: float) -> void:
	var b: SiteKit = f.b; var rng := RandomNumberGenerator.new(); rng.seed = seed; var bark := SiteKit.tone("wood_floor_worn", 1.4, Color(0.78, 0.7, 0.58), "ginkgobark", 0.7); var crown := []
	b.tube([p - Vector3(0, 0.4, 0), p + Vector3(0, h * 0.05, 0), p + Vector3(0.2, h * 0.22, 0), p + Vector3(0.1, h * 0.45, 0.2), p + Vector3(0, h * 0.8, 0)], [h * 0.115, h * 0.085, h * 0.066, h * 0.05, h * 0.012], bark, 11); Landmarks.post(b, p, h * 0.075, h * 0.5)
	for i in boughs:
		var a := i * 2.39996 + seed; var y := h * lerpf(0.24, 0.66, float(i) / (boughs - 1)); var R := h * lerpf(0.42, 0.2, float(i) / (boughs - 1)) * rng.randf_range(0.9, 1.1); var o := p + Vector3(0, y, 0); var z := o + _dir(a) * R + Vector3(0, R * 0.75, 0); var m := o + _dir(a) * R * 0.5 + Vector3(0, R * 0.26, 0)
		b.tube([o, m, z], [h * 0.028, h * 0.018, h * 0.006], bark, 6)
		for j in per: var t := lerpf(0.4, 1.0, float(j) / (per - 1)); var v := (m.lerp(z, t * 2.0 - 1.0) if t > 0.5 else o.lerp(m, t * 2.0)) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.9), rng.randf_range(-1, 1)) * h * 0.045; var s := h * rng.randf_range(0.15, 0.22); crown.append([v - Vector3(0, s * 0.35, 0), Vector3(s, s * 0.8, s), a + j])
	for i in (9 if per > 3 else 5): var s := h * (0.19 if per > 3 else 0.26); crown.append([p + _dir(i * 2.4) * h * 0.09 * sqrt(i) * 0.5 + Vector3(0, h * (0.92 - 0.03 * i), 0), Vector3(s, s * 0.8, s), i * 1.7])
	Landmarks.bushes(b.root, crown, far, tint)

## 5: a stair up a round hill, between cranes of white stone; the array lies where they would land.
static func _cranes(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var white := _white(); var B: Basis = f.B
	_climb(f, Vector2(0, 9.5), Vector2(0, -4.0), 3.6, white)
	for q: Array in [[-3.4, 9.0, 0.5], [3.4, 9.0, -0.5], [-3.4, 1.5, 0.9], [3.4, 1.5, -0.9]]: _crane(b, _p(f, q[0], q[1], -0.1), B * Basis(Vector3.UP, q[2]), 1.25, absf(q[0] + q[1]) > 8.0)
	for i in 6: var a := (i + 0.5) * TAU / 6.0; var v: Vector3 = f.a + _dir(a) * 8.0; _lotus_lamp(d, Vector3(v.x, Terrain.h(v.x, v.z), v.z), f.fire, 0.85)
	_crane(b, _p(f, 0.0, -21.8, -0.1), B, 2.3, true)
	Grounds._round(b, f.r, 6.8, Mats.court_floor(), _s("gold"), 0.16)
	for i in 6: var a := i * TAU / 6.0 + 0.3; var o: Vector3 = f.r + _dir(a) * 7.4; b.turn(o, [[-0.2, 0.42], [[0.7, 1.3, 1.0][i % 3], 0.36], [[0.7, 1.3, 1.0][i % 3] + 0.12, 0.42]], white, 10); Landmarks.post(b, o, 0.42, [0.8, 1.4, 1.1][i % 3])   # posts to stand on one leg on
	for q: Array in [[-21, -6, 0.8], [17, 9, 0.9], [21, -4, 0.75], [9, 18, 0.7]]: f.w.flora.tree("pine", _p(f, q[0], q[1], -0.1), q[2])

## A crane of white stone on one leg; `open`: its wings spread. +z is the way it looks.
static func _crane(b: SiteKit, p: Vector3, B: Basis, k: float, open_: bool) -> void:
	var white := _white(); var black := Mats.plain(Color("26282c"), 0.7, 0.0, "craneblack"); var red := Mats.plain(Color("b8342c"), 0.7, 0.0, "cranered"); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * (Vector3(x, y, z) * k)
	b.turn(p, [[-0.3, 0.7 * k], [0.3 * k, 0.66 * k], [0.4 * k, 0.5 * k]], white, 9); b.tube([L.call(0, 0.35, 0), L.call(0.02, 1.0, -0.04), L.call(0, 1.6, 0)], [0.05 * k, 0.045 * k, 0.07 * k], black, 6); b.tube([L.call(0.1, 1.6, 0.02), L.call(0.14, 1.2, 0.3), L.call(0.12, 1.02, 0.02)], [0.06 * k, 0.04 * k, 0.03 * k], black, 6)
	b.tube([L.call(0, 1.66, -0.95), L.call(0, 1.72, -0.5), L.call(0, 1.82, 0.0), L.call(0, 1.98, 0.42), L.call(0, 2.16, 0.62)], [0.05 * k, 0.24 * k, 0.33 * k, 0.24 * k, 0.1 * k], white, 9)
	b.tube([L.call(0, 2.1, 0.56), L.call(0, 2.5, 0.78), L.call(0, 2.86, 0.62), L.call(0, 3.14, 0.66), L.call(0, 3.2, 0.82)], [0.12 * k, 0.07 * k, 0.06 * k, 0.08 * k, 0.06 * k], white, 7); b.tube([L.call(0, 3.2, 0.8), L.call(0, 3.12, 1.28)], [0.05 * k, 0.006 * k], black, 5); b.lump(L.call(0, 3.25, 0.7), Vector3(0.12, 0.08, 0.16) * k, 3, red, null, 6)
	for s: float in [-1.0, 1.0]:
		if open_:
			var span := []; var tips := []
			for i in 8:   # slices of the wing, from the shoulder out
				var t := i / 7.0; var lead: Vector3 = L.call(s * (0.2 + 1.7 * t), 1.95 + 1.15 * sin(t * 1.9), 0.25 - 0.1 * t); var trail: Vector3 = L.call(s * (0.2 + 2.1 * t), 1.75 + 0.9 * sin(t * 1.9), -0.75 - 0.35 * sin(t * PI)); var th := B.y * k * lerpf(0.12, 0.04, t)
				span.append(PackedVector3Array([lead, trail, trail - th * 0.6, lead - th])); if i >= 3: tips.append([trail, trail + (trail - lead) * 0.32])
			b.skin(span, white)
			for q: Array in tips: b.beam(q[0], q[1], 0.16 * k, black, 0.03 * k, 0.4)
		else: b.lump(L.call(s * 0.26, 1.84, -0.2), Vector3(0.24, 0.5, 1.15) * k, 9, white, null, 8); b.beam(L.call(s * 0.16, 1.72, -0.7), L.call(s * 0.1, 1.42, -1.15), 0.16 * k, black, 0.05 * k, 0.4)
	Landmarks.post(b, p, 0.6 * k, 2.4 * k)

## 6: a stone taller than a house that catches the first light of the day; its ring is a sundial.
static func _stele(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var white := _white(); var gold := _s("gold"); var B: Basis = f.B; var o := _p(f, -12.0, -15.5); var yaw: float = f.yaw
	b.box(Vector3(9.0, 1.0, 5.2), o + Vector3(0, 0.1, 0), Mats.wall_stone(), yaw); b.box(Vector3(7.2, 0.8, 3.8), o + Vector3(0, 0.9, 0), white, yaw); b.box(Vector3(4.6, 11.0, 1.1), o + Vector3(0, 6.7, 0), white, yaw); b.box(Vector3(5.2, 0.5, 1.5), o + Vector3(0, 12.3, 0), Mats.wall_stone(), yaw, false)
	for s: float in [-1.0, 1.0]: b.box(Vector3(0.3, 10.4, 1.24), o + B * Vector3(s * 2.0, 6.6, 0), gold, yaw, false)
	var m := o + B * Vector3(0, 13.9, 0); var X := B * Basis(Vector3.RIGHT, PI * 0.5); b.turn(m - B.z * 0.22, [[0, 1.75], [0.06, 1.9], [0.38, 1.9], [0.44, 1.75]], gold, 26, X); b.turn(m + B.z * 0.2, [[0, 1.3], [0.08, 1.24]], Mats.glow(f.fire, 1.6, 1.0, false), 22, X)
	for i in 16: var a := i * TAU / 16.0; var e: Vector3 = B.x * cos(a) + Vector3.UP * sin(a); b.beam(m + e * 1.95, m + e * (3.1 if i % 2 == 0 else 2.6), 0.34, gold, 0.16, 0.1)
	b.glow_at(m + B.z * 0.6, f.fire, 3.2); b.lights.append([m + B.z * 2.0, f.fire, 0.95, 24.0])
	for q: Array in [["日", 10.2], ["出", 8.0], ["东", 5.8], ["方", 3.6]]: Grounds._text(b, o + B * Vector3(0, q[1], 0.57), B, q[0], Color("8a6420"), 1.8)
	for s: float in [-1.0, 1.0]: d.fire_bowl(o + B * Vector3(s * 5.6, 0, 1.6), f.fire, 1.1)
	Grounds._round(b, f.r, 6.8, Mats.court_floor(), gold, 0.16)
	for i in 12:   # the hours, the noon stone the tallest
		var a: float = i * TAU / 12.0; var e := B * _dir(a - PI * 0.5); var v: Vector3 = f.r + e * 7.5; var h := 1.9 if i == 0 else (1.2 if i % 3 == 0 else 0.7); b.box(Vector3(0.6, h, 0.4), v + Vector3(0, h * 0.5 - 0.1, 0), white, atan2(e.x, e.z)); b.box(Vector3(0.66, 0.12, 0.46), v + Vector3(0, h - 0.06, 0), gold, atan2(e.x, e.z), false)
		b.beam(f.r + e * 4.6 + Vector3(0, 0.055, 0), f.r + e * 6.3 + Vector3(0, 0.055, 0), 0.16 if i % 3 else 0.3, gold, 0.02)
	var g: Vector3 = f.r + B * Vector3(0, 0, -9.0); b.beam(g - Vector3(0, 0.2, 0), g + B * Vector3(0, 4.6, 2.6), 0.5, gold, 0.18, 0.15); Landmarks.post(b, g, 0.4, 2.4)

## 7: the first lamp of the Radiant Virtue, and the last that will go out.
static func _undying(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var white := _white(); var o := _p(f, 0.0, -13.0)
	for i in 3: b.turn(o, [[-0.4 + i * 0.35, 7.0 - i * 1.0], [0.35 + i * 0.35, 6.9 - i * 1.0]], [Mats.wall_stone(), white, Mats.wall_stone()][i], 8, Basis(Vector3.UP, f.yaw), 1.0, PI / 8.0)
	b.beacon_tower(o + Vector3(0, 1.05, 0), f.fire, 6.4); b.lights.append([o + Vector3(0, 7.0, 5.0), f.fire, 0.95, 34.0]); var s := CylinderShape3D.new(); s.radius = 6.3; s.height = 1.4; b.shapes.append([s, Transform3D(Basis.IDENTITY, o + Vector3(0, 0.35, 0))])
	for i in 16: var a := i * TAU / 16.0; if absf(angle_difference(a, PI * 0.5 - f.yaw)) > 0.3: _lotus_lamp(d, o + _dir(a) * 8.2, f.fire, 0.62)
	Grounds._round(b, f.r, 6.8, Mats.court_floor(), _s("gold"), 0.16)
	for i in 8:   # bearers of stone, each with a lamp held up
		var a := (i + 0.5) * TAU / 8.0; var v: Vector3 = f.r + _dir(a) * 7.5; b.turn(v, [[-0.2, 0.5], [0.3, 0.46], [0.36, 0.34], [1.1, 0.25], [1.55, 0.3], [1.8, 0.12], [1.86, 0.17], [2.12, 0.17], [2.22, 0.05]], white, 9); Landmarks.post(b, v, 0.42, 2.3)
		for h: float in [-1.0, 1.0]: var e := _dir(a + PI * 0.5) * h; b.tube([v + e * 0.26 + Vector3(0, 1.52, 0), v + e * 0.42 + Vector3(0, 1.95, 0), v + e * 0.16 + Vector3(0, 2.4, 0)], [0.1, 0.08, 0.05], white, 6)
		b.turn(v + Vector3(0, 2.4, 0), [[0, 0.1], [0.1, 0.3], [0.16, 0.3]], _s("gold"), 9); d.fire(v + Vector3(0, 2.54, 0), 0.5, f.fire, 0.6)
	b.rail_arc(f.c, 24.0, PI * 0.5 - f.yaw + 2.2, PI * 0.5 - f.yaw + 3.3)

# ───────────── water ─────────────
static func _waters(w: World) -> void:
	var b := SiteKit.new(w, "LandWaters")
	Landmarks.sheet(w, b, "vale", Color("1d4a58"), Color("5fa0a0"), Color("d8e4d8"))
	Landmarks.sheet(w, b, "abyss", Color("07060c"), Color("140c1c"), Color("3a3048"), 3.0)
	b.commit()
	_red_stream(w, b.root)
	var r := SiteKit.new(w, "RedBridge"); r.recolor = Sects.blood_dress(); r.far = 420.0; var p: Vector2 = Domains.RED_BRIDGE[0]; var q: Vector2 = Domains.RED_BRIDGE[1]
	Landmarks.arch_bridge(r, w.at(p.x, p.y, 0.04), w.at(q.x, q.y, 0.04), 4.6, 1.5, Mats.stone(), Domains.stream_at((p + q) * 0.5).y, 1); r.commit()
	_fountainhead(w)

## Where the red stream begins: a low house of the sect built against the mountain, over whatever it is that the mountain bleeds.
## The water comes out under its floor. Nobody who keeps it will say what lies behind the grating.
static func _fountainhead(w: World) -> void:
	var b := SiteKit.new(w, "Fountainhead"); var d := SiteKit.new(w, "FountainheadDetail"); b.far = 520.0; d.far = 170.0; b.recolor = Sects.blood_dress(); d.recolor = b.recolor
	var s0: Array = Domains.STREAM[0]; var s1: Array = Domains.STREAM[1]; var way := Vector3(s1[0] - s0[0], 0, s1[1] - s0[1]).normalized(); var yaw := atan2(way.x, way.z); var B := Basis(Vector3.UP, yaw); var o := Vector3(s0[0], s0[2], s0[1]) - way * 1.6
	var L := func(x: float, y: float, z: float) -> Vector3: return o + B * Vector3(x, y, z)
	var wall := Mats.wall_stone(); var black := Mats.stone(); var iron := _s("iron"); var fire := Color("ff3a28"); var red := Mats.glow(Color("e02a20"), 1.0, 1.0, false); var T := 4.0
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(4.6, T + 3.0, 9.6), L.call(s * 5.6, T * 0.5 - 1.52, -0.6), wall, yaw); b.box(Vector3(4.9, 0.4, 9.9), L.call(s * 5.6, 0.35, -0.6), black, yaw, false)
		b.box(Vector3(1.0, 2.2, 7.0), L.call(s * 3.75, -0.35, 7.4), wall, yaw); b.box(Vector3(1.2, 0.2, 7.2), L.call(s * 3.75, 0.8, 7.4), black, yaw, false)   # quays: the water is held narrow for its first steps
		var foot := L.call(s * 6.4, 0, 10.6) as Vector3; foot.y = Terrain.h(foot.x, foot.z) + 0.03; Landmarks.stair(b, foot, L.call(s * 6.4, T, 4.1), 2.8, black, 1.4)
		for i in 5:
			var a := lerpf(0.0, PI * 0.5, i / 5.0); var a1 := lerpf(0.0, PI * 0.5, (i + 1) / 5.0); b.beam(L.call(s * cos(a) * 3.3, 0.5 + sin(a) * 2.6, 4.25), L.call(s * cos(a1) * 3.3, 0.5 + sin(a1) * 2.6, 4.25), 0.7, black, 0.7)
		for i in 3: b.beam(L.call(s * (0.5 + i * 0.95), -0.6, 3.2), L.call(s * (0.5 + i * 0.95), 3.4 - i * 0.35, 3.2), 0.15, iron)   # the grating
		Sects._thorn(b, d, L.call(s * 9.8, -1.0, 0.4) as Vector3, 11.5, 1.1, 120 + int(s)); d.fire_bowl(L.call(s * 3.0, T, 3.3), fire, 0.8, false); d.standard(L.call(s * 7.5, T, 3.5), yaw, 1.2)
		b.balustrade(L.call(s * 0.2, T, 3.95), L.call(s * 4.6, T, 3.95), 2.2); b.balustrade(L.call(s * 7.7, T, 4.0), L.call(s * 7.7, T, -5.0), 2.6)
	b.box(Vector3(7.2, 0.9, 9.6), L.call(0, T - 0.47, -0.6), wall, yaw); b.box(Vector3(15.6, 0.1, 9.5), L.call(0, T - 0.03, -0.6), black, yaw, false); b.box(Vector3(7.0, 5.0, 0.5), L.call(0, 0.8, -3.4), Mats.plain(Color("100404"), 1.0), yaw, false)
	b.great_hall(L.call(0, T, -1.7), yaw, Vector3(0.92, 0.9, 0.78), 4.0, 0.35, false); Grounds._text(b, L.call(0, T + 2.95, 1.35), B, "血源", Color("d8281c"), 0.8); Sects.beast_skull(b, L.call(0, 2.75, 4.75), B, 0.17, wall, Mats.glow(Color("ff3020"), 2.2, 1.0, false), Sects.bone())
	for x: float in [-2.6, 2.6]: d.lantern(L.call(x, T + 2.9, 2.2), yaw, 0.8, fire)
	b.lamp(L.call(0, 1.4, 1.0), Color("ff2a1c"), 1.6, 13.0); b.lamp(L.call(0, T + 2.4, 3.4), fire, 0.9, 13.0)
	for i in 7: var s := -1.0 if i % 2 else 1.0; b.lump(L.call(s * (8.4 + (i % 3) * 1.3), 0.6, -4.6 + i * 0.5), Vector3(3.6, 4.4 - (i % 3), 3.6), 700 + i, Landmarks.rock(Color(0.5, 0.42, 0.42), "bloodrock", 0.8), null, 10, true)   # the mountain has it by the shoulders
	Landmarks._keep("blood", []); World.mown.append([Vector2(o.x, o.z), 9.0]); b.commit(); d.commit()

## The red stream, a ribbon on the bed that Domains carves: square to the flow, mitred at every bend.
static func _red_stream(w: World, root: Node3D) -> void:
	var pts := []
	for q: Array in Domains.STREAM: pts.append(Vector3(q[0], q[2], q[1]))
	pts[0] -= ((pts[1] as Vector3) - pts[0]).normalized() * 4.8   # from inside the house it comes out of
	var side := []
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]; var z: Vector3 = pts[mini(i + 1, pts.size() - 1)]; var p: Vector3 = pts[i]
		var s := Vector3(-(z - a).z, 0, (z - a).x).normalized(); var one := Vector3(p.x - a.x, 0, p.z - a.z) if i > 0 else Vector3(z.x - p.x, 0, z.z - p.z)
		side.append(s * minf(1.0 / maxf(s.dot(Vector3(-one.z, 0, one.x).normalized()), 0.5), 1.6) * (Domains.STREAM_W + 0.45))
	side[0] = (side[0] as Vector3).normalized() * 3.2
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var n := maxi(1, int((pts[i] as Vector3).distance_to(pts[i + 1]) / 6.0))
		for k in n:
			var row := []
			for t: float in [float(k) / n, float(k + 1) / n]:
				var m: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], t); var e: Vector3 = (side[i] as Vector3).lerp(side[i + 1], t)
				row.append_array([m - e, m + e])
			for j: int in [0, 1, 3, 0, 3, 2]: st.set_normal(Vector3.UP); st.add_vertex(row[j])
	var mat: ShaderMaterial = w.water_mat.duplicate()
	mat.set_shader_parameter("deep", Color("2e0408")); mat.set_shader_parameter("shallow", Color("7a1614")); mat.set_shader_parameter("sky_col", Color("6a2a24")); mat.set_shader_parameter("speed", 0.5); mat.set_shader_parameter("murk", 4.0); mat.set_shader_parameter("foam", Vector3(0.16, 0.03, 0.025)); mat.set_shader_parameter("flecks", 0.35)
	var mi := MeshInstance3D.new(); mi.name = "RedStream"; mi.mesh = st.commit(); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)

# ───────────── the Drowned Garden ─────────────
static func _black() -> Material: return SiteKit.tone("monastery_stone_floor", 2.6, Color(0.38, 0.3, 0.42), "abyss", 0.7)
static func _tarred() -> Material: return SiteKit.tone("wood_floor_worn", 1.6, Color(0.42, 0.33, 0.42), "tarred", 0.8, 0.0)
static func _dull(col: Color, key: String, shine := 0.0) -> Material: var m := Mats.plain(col, 1.0, 0.0, key) as BaseMaterial3D; m.metallic_specular = shine; return m   # mirrors nothing of the sky
static func _ink() -> Material: return _dull(Color("0a0710"), "ink3", 0.06)

## A training floor of the Garden: black stone, a violet edge.
static func _dark_ring(f: Dictionary) -> void: Grounds._round(f.b, f.r, 6.8, _black(), f.glow, 0.12)
## A thorned iron stake with a violet flame at its foot.
static func _thorn(f: Dictionary, o: Vector3, a: float, h := 1.6, lit := true) -> void:
	for j in 3: f.b.tube([o - Vector3(0, 0.2, 0), o + _dir(a + (j - 1) * 0.9) * 0.4 + Vector3(0, h * 0.55, 0), o - _dir(a) * 0.5 + _dir(a + (j - 1) * 1.5) * 0.3 + Vector3(0, h + 0.4 * (j % 2), 0)], [0.2, 0.13, 0.01], _s("iron"), 6)
	if lit: f.d.fire(o + Vector3(0, 0.1, 0), 0.7, f.fire, 0.7)

## 2: black pools and tall reeds. They say that the drowned talk in them, and the array lies where they talk loudest.
static func _reedbed(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var ink := _ink()
	b.turn(f.a, [[-0.3, 11.2], [0.03, 11.0]], ink, 34); Grounds._pads(d, f.a, 7.4, 10.4, 14, 21)
	for q: Array in [[-13.0, -4.0, 5.0], [-9.0, -21.0, 4.0], [18.0, -13.0, 5.5], [-18.0, 11.0, 4.2]]:
		var o := _p(f, q[0], q[1]); b.turn(o, [[-0.3, q[2] + 0.2], [0.03, q[2]]], ink, 22); World.bare.append([Vector2(o.x, o.z), q[2]])
		for j in 6: Grounds._reeds(d, _gd(o, j * TAU / 6.0 + q[0], q[2] - 0.2), 9, int(q[0]) * 7 + j, 2.6)
	for j in 15:
		var a := j * TAU / 15.0; var v: Vector3 = B.inverse() * _dir(a)
		if v.z < 0.55: Grounds._reeds(d, _gd(f.a, a, 10.6), 11, 60 + j, 3.0)
	for s: float in [-1.0, 1.0]: d.path_light(f.a + B * Vector3(s * 1.9, 0, 11.2), 0.95, f.fire)
	b.box(Vector3(2.4, 0.14, 5.4), f.a + B * Vector3(0, 0.1, 8.7), _tarred(), f.yaw, false)
	_dark_ring(f)
	for i in 8: var a := (i + 0.5) * TAU / 8.0; _thorn(f, f.r + _dir(a) * 7.5, a, 1.6, i % 2 == 0)
static func _gd(c: Vector3, a: float, r: float) -> Vector3: var v := c + _dir(a) * r; return Vector3(v.x, Terrain.h(v.x, v.z), v.z)

## 3: the first gate of the sect, which the bog took down to its beams. It is still guarded.
static func _sunken_gate(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var o := _p(f, -13.0, -21.0, -3.4); var ink := _ink()
	b.turn(_p(f, -13.0, -21.5), [[-0.3, 8.2], [0.03, 8.0]], ink, 28); World.bare.append([_xz(f, -13.0, -21.5), 8.0])
	b.stamp("gate", o, f.yaw + 0.16, Vector3.ONE * 2.5, true, Vector2(-0.1, 0.13))
	for i in 5: var v := _p(f, -19.0 + i * 3.1, -14.6 - 1.4 * (i % 2), 0.1); b.lump(v, Vector3(1.7, 0.9, 1.3), 300 + i, Mats.wall_stone(), null, 7, true)
	for s: float in [-1.0, 1.0]: _guard(f, _p(f, 4.6 * s, 13.5), f.yaw - s * 0.5, 2.0)
	for q: Array in [[2.0, -16.0, 3.4], [8.0, -10.0, 2.4], [-22.5, 2.0, 2.8]]:   # what is left of its wall
		var v := _p(f, q[0], q[1]); b.crag(v - Vector3(0, 0.4, 0), 0.9, q[2] + 0.4, int(q[2] * 10), _black(), null, true, 6)
	_dark_ring(f)
	for i in 8: var a := (i + 0.5) * TAU / 8.0; var v: Vector3 = f.r + _dir(a) * 7.5; b.column(v, 2.2 + 0.7 * (i % 3), 0.24, false, true, i % 3 != 1); if i % 2 == 0: d.fire(v + _dir(a) * -0.7, 0.6, f.fire, 0.7)

## A keeper of stone in a hood, both hands on a sword that stands point down.
static func _guard(f: Dictionary, p: Vector3, yaw: float, k: float) -> void:
	var b: SiteKit = f.b; var st := _black(); var B := Basis(Vector3.UP, yaw); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * (Vector3(x, y, z) * k)
	b.box(Vector3(1.3, 0.5, 1.3) * k, L.call(0, 0.1, 0), Mats.wall_stone(), yaw); b.turn(L.call(0, 0.35, 0), [[0, 0.52 * k], [0.5 * k, 0.42 * k], [1.0 * k, 0.33 * k], [1.35 * k, 0.4 * k], [1.5 * k, 0.24 * k], [1.62 * k, 0.24 * k], [1.86 * k, 0.2 * k], [2.05 * k, 0.03 * k]], st, 9, B, 0.8)
	b.box(Vector3(0.2, 0.2, 0.06) * k, L.call(0, 2.05, 0.17), Mats.plain(Color("08050c"), 1.0), yaw, false); for s: float in [-1.0, 1.0]: b.box(Vector3(0.05, 0.03, 0.04) * k, L.call(s * 0.05, 2.08, 0.2), f.glow, yaw, false); b.tube([L.call(s * 0.36, 1.62, 0.02), L.call(s * 0.36, 1.25, 0.24), L.call(s * 0.05, 1.18, 0.46)], [0.13 * k, 0.1 * k, 0.07 * k], st, 6)
	b.beam(L.call(0, 1.22, 0.47), L.call(0, 0.36, 0.47), 0.13 * k, _s("iron"), 0.04 * k); b.beam(L.call(-0.2, 1.1, 0.47), L.call(0.2, 1.1, 0.47), 0.06 * k, _s("bronze")); Landmarks.post(b, p, 0.6 * k, 2.3 * k)

## 4: something huge lay down here once. Orchids the colour of its bones have grown up between the ribs.
static func _orchids(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var pale := Mats.plain(Color("c8bcd0"), 0.9, 0.0, "palebone"); var rng := RandomNumberGenerator.new(); rng.seed = 12; var petal := Mats.plain(Color("e8d8f0"), 0.7, 0.0, "orchid"); var heart := Mats.glow(f.fire, 0.9, 1.0, false); var stalk := Mats.plain(Color("3a4a38"), 0.9, 0.0, "stalk")
	for i in 6:   # ribs that arch over the array, open towards the way in
		var z := -18.0 + i * 2.5; var h := 7.0 - 0.45 * absf(i - 2.0); for s: float in [-1.0, 1.0]: Grounds._limb(b, [_p(f, -3.0 + s * 7.6, z, -0.5), _p(f, -3.0 + s * 8.6, z, h * 0.45), _p(f, -3.0 + s * 6.4, z + 0.3, h * 0.85), _p(f, -3.0 + s * 2.6, z + 0.6, h)], [0.5, 0.42, 0.3, 0.05], pale, 7)
	for i in 9: b.lump(_p(f, -3.0 + 0.3 * sin(i * 2.0), -29.0 + i * 1.25, 0.3), Vector3(1.5, 1.0, 1.0), 400 + i, pale, null, 7, true)   # its back, half in the ground
	for i in 90:
		var a := i * 2.39996; var r := 8.0 + 15.0 * sqrt((i + 0.5) / 90.0); var x := -3.0 + cos(a) * r; var z := -10.0 + sin(a) * r
		if Vector2(x + 15.0, z - 10.0).length() < 8.4 or (absf(x) < 3.0 and z > -8.0) or Vector2(x, z).length() > 24.5 or (absf(z - 8.8) < 2.6 and x < 0.0): continue
		var p := _p(f, x, z); var h := rng.randf_range(0.5, 1.1); var e := _dir(rng.randf() * TAU); var t := p + Vector3(0, h, 0) + e * 0.18; d.beam(p - Vector3(0, 0.1, 0), t, 0.035, stalk)
		for j in 5: var g := _dir(j * TAU / 5.0 + a); d.beam(t, t + g * 0.26 + Vector3(0, 0.07, 0), 0.05, petal, 0.03, 3.4)
		d.lump(t + Vector3(0, 0.05, 0), Vector3(0.11, 0.12, 0.11), i, heart, null, 5)
	_dark_ring(f)
	for i in 8: var a := (i + 0.5) * TAU / 8.0; var v: Vector3 = f.r + _dir(a) * 7.4; Grounds._limb(b, [v - Vector3(0, 0.3, 0), v + _dir(a) * 0.5 + Vector3(0, 1.4, 0), v - _dir(a) * 0.5 + Vector3(0, 2.7, 0)], [0.3, 0.22, 0.02], pale, 7); if i % 2: d.fire(v - _dir(a) * 0.6, 0.55, f.fire, 0.6)

## 5: a bell that was rung once. The tower went down with it, and nobody has dared to lift it since.
static func _bell(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var iron := SiteKit.tone("monastery_stone_floor", 1.8, Color(0.34, 0.4, 0.4), "bellbronze", 0.8, 0.0); var o := _p(f, 9.5, -17.0, -1.7); var T := B * Basis.from_euler(Vector3(0.3, 0.4, -0.42)); var ink := _ink()
	b.turn(_p(f, 9.5, -17.0), [[-0.3, 9.2], [0.03, 9.0]], ink, 30); World.bare.append([_xz(f, 9.5, -17.0), 9.2])
	b.turn(o, [[0, 4.2], [0.3, 4.35], [0.9, 4.0], [2.4, 3.65], [4.6, 3.3], [6.2, 2.8], [7.2, 1.9], [7.7, 0.6]], iron, 22, T)
	for y: Array in [[1.3, 4.02], [3.4, 3.6], [5.6, 3.14]]: b.turn(o, [[y[0], y[1]], [y[0] + 0.24, y[1] - 0.04]], _s("bronze"), 22, T)
	for i in 8: var a := i * TAU / 8.0; for y: float in [1.9, 2.5, 4.0, 4.6]: b.lump(o + T * (_dir(a) * lerpf(3.95, 3.35, (y - 1.9) / 2.7) + Vector3(0, y, 0)), Vector3.ONE * 0.36, i, _s("bronze"), null, 6)
	SkyIsle.hoop(b, o + T * Vector3(0, 8.3, 0), T, 0.9, 0.36, iron, 14); var s := CylinderShape3D.new(); s.radius = 3.7; s.height = 7.2; b.shapes.append([s, Transform3D(T, o + T * Vector3(0, 3.6, 0))])
	for q: Array in [[0.5, -21.5, 18.0, -25.0, 0.8], [17.5, -6.5, 21.0, -14.0, 0.7]]:   # beams of its tower
		b.beam(_p(f, q[0], q[1], 0.2), _p(f, q[2], q[3], 1.1), q[4], _tarred())
	for i in 3: b.chain(o + T * Vector3(0, 8.6, 0), _p(f, 16.0 + i * 2.0, -20.0 + i * 5.0, 0.1), 0.8, _s("iron"), 0.8, 0.16)
	for j in 8: Grounds._reeds(d, _gd(_p(f, 9.5, -17.0), j * TAU / 8.0, 8.8), 8, 90 + j, 2.2)
	_dark_ring(f)
	for i in 6:   # hand bells on hooks
		var a := (i + 0.5) * TAU / 6.0; var v: Vector3 = f.r + _dir(a) * 7.5; b.tube([v - Vector3(0, 0.3, 0), v + Vector3(0, 2.3, 0), v - _dir(a) * 0.4 + Vector3(0, 2.75, 0), v - _dir(a) * 0.8 + Vector3(0, 2.5, 0)], [0.13, 0.1, 0.08, 0.05], _s("iron"), 7); b.turn(v - _dir(a) * 0.8 + Vector3(0, 1.75, 0), [[0, 0.34], [0.1, 0.33], [0.5, 0.24], [0.66, 0.08]], iron, 10); Landmarks.post(b, v, 0.16, 2.6); d.fire(v + _dir(a + 0.5) * 0.7, 0.5, f.fire, 0.6)

## 6: the sun as the Garden prays to it: black, with its light behind it.
static func _eclipse(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var st := _black(); var o := _p(f, -12.0, -19.5); var m := o + Vector3(0, 6.6, 0); var X := B * Basis(Vector3.RIGHT, PI * 0.5)
	for i in 3: b.box(Vector3(11.0 - i * 2.4, 0.7, 5.6 - i * 1.2), o + Vector3(0, 0.1 + i * 0.5, 0), [Mats.wall_stone(), st, Mats.wall_stone()][i], f.yaw)
	b.turn(m - B.z * 0.5, [[0, 4.3], [0.2, 4.6], [0.8, 4.6], [1.0, 4.3]], _dull(Color("020103"), "eclipse3"), 34, X); SkyIsle.hoop(b, m, B, 4.75, 0.24, Mats.glow(f.fire, 2.0, 1.0, false), 40)
	for i in 24: var a := i * TAU / 24.0; var e: Vector3 = B.x * cos(a) + Vector3.UP * sin(a); if e.y > -0.72: b.beam(m + e * 4.9 - B.z * 0.2, m + e * (7.0 if i % 3 == 0 else 5.9) - B.z * 0.2, 0.42, Mats.glow(f.fire, 1.1, 1.0, false), 0.08, 0.06)
	for s: float in [-1.0, 1.0]: Grounds._limb(b, [o + B * Vector3(s * 5.6, -0.3, 0), o + B * Vector3(s * 6.6, 3.4, 0), o + B * Vector3(s * 5.4, 7.0, 0.2), o + B * Vector3(s * 5.0, 9.4, 0.7)], [0.8, 0.6, 0.36, 0.03], st, 7)
	var body := CylinderShape3D.new(); body.radius = 4.5; body.height = 0.9; b.shapes.append([body, Transform3D(X, m)]); b.glow_at(m + B.z * 1.2, f.fire, 3.4); b.lights.append([m + B.z * 3.0, f.fire, 0.95, 26.0])
	for i in 7: var a := i * TAU / 7.0 + 0.2; b.crack(f.a + _dir(a) * 7.0 + Vector3(0, 0.05, 0), a, 4.6, 0.24, 700 + i, f.glow)
	_dark_ring(f)
	for i in 9:   # the moon's nine faces, from new to full and back
		var a := i * TAU / 9.0 + 0.15; var v: Vector3 = f.r + _dir(a) * 7.6; var T := Basis(Vector3.UP, atan2(-cos(a), -sin(a))); var Y := T * Basis(Vector3.RIGHT, PI * 0.5); b.turn(v, [[-0.2, 0.42], [0.9, 0.3], [1.0, 0.42]], st, 7); b.turn(v + Vector3(0, 1.62, 0) - T.z * 0.08, [[0, 0.58], [0.16, 0.58]], _dull(Color("020103"), "eclipse3"), 18, Y); Landmarks.post(b, v, 0.42, 2.1)
		var full := 1.0 - absf(i - 4.0) / 4.0; if full > 0.05: b.turn(v + Vector3(0, 1.62, 0) + T.x * (0.5 * (1.0 - full)) * signf(i - 4.0) + T.z * 0.06, [[0, 0.5 * full], [0.05, 0.5 * full]], f.glow, 16, Y)

## The black lake lets itself down into the shaft: out of a stone throat in the rim, into a basin on the floor.
const INK := {deep = Color("07050c"), shallow = Color("1a1226"), lo = Color("1c162c"), hi = Color("7a6a9c"), mist = Color(0.3, 0.25, 0.42, 0.2)}
static func _overflow(b: SiteKit, c: Vector3, a: float, R: float, top: float, st: Material) -> void:
	var e := _dir(a); var side := e.cross(Vector3.UP); var lip := c + e * (R - 0.4); lip.y = top - 0.55; var yaw := atan2(e.x, e.z)
	for s: float in [-1.0, 1.0]: b.box(Vector3(0.9, 2.0, 5.4), c + e * (R + 1.9) + side * s * 1.75 + Vector3(0, top - c.y - 0.4, 0), st, yaw, false)
	b.box(Vector3(4.4, 0.6, 5.0), c + e * (R + 1.7) + Vector3(0, top - c.y + 0.75, 0), st, yaw, false); b.box(Vector3(3.0, 0.6, 5.2), c + e * (R + 1.8) + Vector3(0, top - c.y - 0.95, 0), st, yaw, false)
	var line := [lip + e * 3.4 + Vector3(0, 0.12, 0), lip + e * 1.4 + Vector3(0, 0.06, 0), lip]; var half := [1.25, 1.25, 1.2]
	for p: Vector3 in Cataract.leap(lip, -e, 1.6, lip.y - Domains.PIT_Y - 0.1, 12): line.append(p); half.append(1.45)
	Cataract.pour(b.root, line, half, INK, {from = 0.0, fray = 0.1, far = 320.0}); var foot: Vector3 = line[-1]; foot.y = Domains.PIT_Y; b.turn(foot, [[-0.3, 2.9], [0.05, 2.8]], _ink(), 18); b.ring(foot + Vector3(0, 0.1, 0), 2.75, 3.2, st, 0.3, 22); Cataract.splash(b.root, foot + Vector3(0, 0.06, 0), 2.5, INK, 1.0, {far = 200.0})

## 7: the bottom of everything. A shaft in the middle of the black lake, and at its foot the oldest ground of the sect.
static func _abyss(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var st := _black(); var level: float = Domains.WATERS.abyss[1]; var c: Vector3 = f.c; var iron := _s("iron"); var north := atan2(f.B.z.z, f.B.z.x); var R := Domains.PIT_R
	# over the lake: one straight bridge, from the north shore to the rim
	var out := _dir(north); var land := c + out * 90.0; land.y = Terrain.h(land.x, land.z) + 0.06; var rim := c + out * 37.6; rim.y = Terrain.h(rim.x, rim.z) + 0.06; Landmarks.arch_bridge(b, land, rim, 4.4, 2.6, st, level, 5)
	for s: float in [-1.0, 1.0]: for q: Vector3 in [land + out * 1.6, rim - out * 1.2]: var v := q + _dir(north + PI * 0.5) * s * 3.4; _guard(f, Vector3(v.x, Terrain.h(v.x, v.z), v.z), atan2(out.x, out.z), 1.7)
	# down along the wall: half a turn, wide enough for two
	var top := level + 1.5; var n := 26; var a0 := north + 0.24; var turn := 3.5; var last := Vector3.ZERO
	for i in n + 1:
		var t := float(i) / n; var a := a0 + turn * t; var p := c + _dir(a) * lerpf(R + 6.0, R - 1.9, smoothstep(0.0, 0.16, t)); p.y = lerpf(top + 0.03, Domains.PIT_Y + 0.02, maxf(0.0, (t - 0.07) / 0.93))
		if i > 0: Landmarks.stair(b, p, last, 3.4, st, 0.0 if t > 0.86 else 2.2); b.balustrade(last + (c - last).normalized() * Vector3(1.6, 0, 1.6), p + (c - p).normalized() * Vector3(1.6, 0, 1.6), 9.0, true, st, iron)
		last = p
	# the lake runs over the rim in four places
	for j in 4: var a := north + PI + (j - 1.5) * 0.62; var v := c + _dir(a) * (R + 1.0); v.y = top + 0.1; _overflow(b, c, a, R, top, st)
	b.turn(c, [[-0.3, 9.0], [0.02, 8.8]], Mats.court_floor(), 30)
	for i in 10:   # thorns of rock that lean in over the shaft
		var a := north + PI * 0.2 + i * TAU / 10.0; if absf(angle_difference(a, north)) < 0.45: continue
		var v := c + _dir(a) * 35.0; v.y = Terrain.h(v.x, v.z) - 0.6; Grounds._limb(b, [v, v - _dir(a) * 0.6 + Vector3(0, 4.0, 0), v - _dir(a) * 4.0 + Vector3(0, 8.0 + (i % 3), 0), v - _dir(a) * 9.0 + Vector3(0, 10.0 + (i % 3) * 1.5, 0)], [1.7, 1.2, 0.7, 0.04], st, 7)
	_dark_ring(f)
	for i in 8: var a := (i + 0.5) * TAU / 8.0; _thorn(f, f.r + _dir(a) * 7.5, a, 2.2); d.fire_bowl(c + _dir(a) * 20.5, f.fire, 1.1, i % 4 == 0)
	for i in 12: var a := i * TAU / 12.0; b.crack(f.a + _dir(a) * 7.0 + Vector3(0, 0.06, 0), a, 5.0, 0.3, 800 + i, f.glow)
	b.lights.append([c + Vector3(0, 6.0, 0), f.fire, 0.95, 34.0]); b.glow_at(c + Vector3(0, 3.0, 0), f.fire, 4.0)

# ───────────── the Roaring Wilds ─────────────
static func _earth() -> Material: return SiteKit.tone("white_plaster_rough_01", 3.4, Color(1.22, 0.88, 0.6), "wildclay", 0.9)
static func _deadwood() -> Material: return SiteKit.tone("wood_floor_worn", 1.5, Color(0.62, 0.52, 0.44), "deadwood", 0.8, 0.0)
static func _wild_ring(f: Dictionary) -> void: Grounds._round(f.b, f.r, 6.8, _earth(), Sects.hide(3), 0.3)

## A tusk set in the ground, its point leaning in.
static func _tusk(b: SiteKit, o: Vector3, a: float, h: float, r: float, lean := 0.5) -> void:
	Grounds._limb(b, [o - Vector3(0, 0.4, 0), o + _dir(a) * lean * 0.5 + Vector3(0, h * 0.36, 0), o + _dir(a) * lean * 0.3 + Vector3(0, h * 0.72, 0), o - _dir(a) * lean + Vector3(0, h, 0)], [r, r * 0.84, r * 0.52, 0.02], Sects.bone(), 8)
## A pole with a skull on it and strips of hide under it.
static func _pole(f: Dictionary, o: Vector3, a: float, h := 2.8) -> void:
	var b: SiteKit = f.b; b.turn(o, [[-0.3, 0.2], [h, 0.13]], _deadwood(), 7); f.d.skull(o + Vector3(0, h - 0.1, 0), 0.85, PI * 0.5 - a + PI, Sects.bone(), Mats.plain(Color("1a0c0c"), 1.0)); Landmarks.post(b, o, 0.2, h)
	for s: float in [-1.0, 1.0]: f.d.beam(o + Vector3(0, h * 0.86, 0), o + _dir(a + PI * 0.5) * s * 0.42 + Vector3(0, h * 0.42, 0), 0.2, Sects.hide(int(h * 10) + int(s)), 0.03, 0.5)

## 2: where the herds come to drink, and the young of the sect wrestle them for their turn.
static func _trampled(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var wood := _deadwood()
	var pool := _p(f, -17.0, -10.5); b.turn(pool, [[-0.3, 5.2], [0.03, 5.0]], Grounds._water(Color("6a5c40")), 20); World.bare.append([Vector2(pool.x, pool.z), 6.0]); Grounds._bank(b, pool, 5.3, 31, 0.8)
	b.lump(_p(f, -22.0, 3.0, 1.0), Vector3(4.4, 4.0, 3.4), 51, Landmarks.bones(f.w), null, 9, true); b.lump(_p(f, -20.0, 7.4, 0.5), Vector3(2.6, 2.0, 2.2), 52, Landmarks.bones(f.w), null, 8, true)
	Grounds._round(b, f.r, 9.4, _earth()); World.bare.append([Vector2(f.r.x, f.r.z), 9.4]); _wild_ring(f)
	for i in 20:   # a pen of driftwood, broken open where the last one came through
		var a := i * TAU / 20.0; var v: Vector3 = B.inverse() * _dir(a)
		if v.x < -0.55 or i in [4, 11, 16]: continue
		var o: Vector3 = f.r + _dir(a) * 9.3; var z: Vector3 = f.r + _dir(a + TAU / 20.0) * 9.3; b.turn(o, [[-0.4, 0.19], [1.5 + 0.3 * sin(i * 2.0), 0.13]], wood, 7); Landmarks.post(b, o, 0.18, 1.5)
		if not i in [3, 10, 15]: for y: float in [0.55, 1.1]: b.beam(o + Vector3(0, y, 0), z + Vector3(0, y + 0.12 * sin(i * 3.0), 0), 0.16, wood)
	for i in 14: var a := i * 2.4; d.lump(f.r + _dir(a) * 6.0 * sqrt((i + 0.5) / 14.0) + Vector3(0, 0.03, 0), Vector3(0.5, 0.05, 0.36), i, Mats.plain(Color("4a3826"), 1.0, 0.0, "hoof"), null, 7)   # hoofprints
	for s: float in [-1.0, 1.0]: _pole(f, _p(f, s * 3.4, 15.0), f.yaw, 3.4)

## 3: a rock with three cuts in it, each as deep as a man is tall. Whatever made them only wanted to sharpen its claws.
static func _claw_rock(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var st := Landmarks.bones(f.w); var o := _p(f, -14.0, -21.0, -0.8); var L := func(x: float, y: float, z: float) -> Vector3: return o + B * Vector3(x, y, z)
	for q: Array in [[-5.6, 11.4, 4.0], [-1.9, 13.6, 3.7], [1.8, 13.0, 3.7], [5.6, 10.6, 4.0]]:   # four fingers of stone, and the cuts between them
		var rings := []; var rng := RandomNumberGenerator.new(); rng.seed = int(q[1] * 7)
		for t: float in [0.0, 0.25, 0.5, 0.72, 0.9, 1.0]:
			var w: float = q[2] * lerpf(1.0, 0.8, t * t); var dp := lerpf(4.8, 2.6, t * t); var x: float = q[0] + t * 1.6 * rng.randf_range(0.8, 1.2); var y: float = q[1] * t
			rings.append(PackedVector3Array([L.call(x - w * 0.42, y, dp * 0.8), L.call(x + w * 0.42, y, dp * 0.8), L.call(x + w * 0.56, y, 0.0), L.call(x + w * 0.4, y, -dp), L.call(x - w * 0.4, y, -dp), L.call(x - w * 0.56, y, 0.0)]))
		b.skin(rings, st); var pts := PackedVector3Array(); for r: PackedVector3Array in rings: pts.append_array(r)
		b._hull(pts)
	b.lump(L.call(0, 2.4, -2.6), Vector3(17.0, 9.0, 8.0), 61, st, null, 11, true)
	for i in 3: b.beam(L.call(-3.6 + i * 3.7, 0.6, 2.4), L.call(-2.9 + i * 3.7, 9.0, 1.2), 0.34, Mats.plain(Color("5c2a18"), 1.0, 0.0, "clawcut"), 0.7, 0.5)
	for i in 8: b.lump(_p(f, -22.0 + i * 2.7, -14.2 + 1.6 * sin(i * 2.3), 0.2), Vector3(1.5, 1.0, 1.3) * (0.7 + 0.2 * (i % 4)), 70 + i, st, null, 7, i % 2 == 0)
	_wild_ring(f)
	for i in 8:   # claws, three to a stone
		var a := (i + 0.5) * TAU / 8.0; var v: Vector3 = f.r + _dir(a) * 7.7; b.lump(v + Vector3(0, 0.2, 0), Vector3(1.3, 1.0, 1.2), 80 + i, Mats.wall_stone(), null, 7, true)
		for j in 3: var e := _dir(a + PI + (j - 1) * 0.5); b.tube([v + Vector3(0, 0.35, 0), v + e * 0.35 + Vector3(0, 1.15, 0), v + e * 0.95 + Vector3(0, 1.55, 0)], [0.17, 0.13, 0.01], Sects.bone(), 6)
	d.fire_bowl(_p(f, -5.0, -16.5), f.fire, 1.0); d.fire_bowl(_p(f, -19.0, -9.0), f.fire, 1.0)

## 4: a hollow ringed with stones that the wind has bored through. In the evening they howl, and the dens answer.
static func _hollow(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var st := Landmarks.bones(f.w); var B: Basis = f.B
	for i in 9:
		var a := i * TAU / 9.0 + 0.35; var e: Vector3 = B.inverse() * _dir(a); if e.z > 0.8: continue
		var v: Vector3 = f.a + _dir(a) * 17.0; v.y = Terrain.h(v.x, v.z); if v.distance_to(f.r) < 11.5: continue
		_howler(b, v, atan2(-cos(a), -sin(a)), [4.4, 5.6, 3.8][i % 3], 90 + i, st)
	for i in 5: var a := i * TAU / 5.0 + 0.3; var v: Vector3 = f.a + _dir(a) * 8.6; v.y = Terrain.h(v.x, v.z); d.fire(v, 0.9, f.fire, 0.8); for j in 6: d.lump(v + _dir(j * TAU / 6.0) * 0.55 + Vector3(0, 0.1, 0), Vector3(0.4, 0.35, 0.4), j + i * 6, Mats.wall_stone(), null, 6)
	_wild_ring(f)
	var way: Vector3 = B * Vector3(7.8, 0, 3.4)   # the side its path comes in on
	for i in 7: var a := (i + 0.5) * TAU / 7.0; var v: Vector3 = f.r + _dir(a) * 7.8; if absf(angle_difference(a, atan2(way.z, way.x))) > 0.5: _howler(b, Vector3(v.x, Terrain.h(v.x, v.z), v.z), atan2(-cos(a), -sin(a)), 1.9 + 0.4 * (i % 3), 110 + i, st)

## A standing stone with a hole worn through it, facing `yaw`.
static func _howler(b: SiteKit, p: Vector3, yaw: float, h: float, seed: int, mat: Material) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var B := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)); var hole := h * rng.randf_range(0.15, 0.19); var m := Vector3(0, h * 0.64, 0); var rings := []; var n := 14; var th := h * 0.17
	for i in n + 1:   # a slab as a ring round its hole
		var a := i * TAU / n; var e := Vector3(cos(a), sin(a), 0); var w := h * (0.36 + 0.05 * sin(a * 3.0 + seed)); var low := maxf(0.0, -sin(a)); var o := m + e * w; if low > 0.55: o.y = -0.6; o.x *= 1.35
		var u := m + e * hole; rings.append(PackedVector3Array([p + B * (u + Vector3(0, 0, th * 0.6)), p + B * (o + Vector3(0, 0, th)), p + B * (o - Vector3(0, 0, th)), p + B * (u - Vector3(0, 0, th * 0.6))]))
	b.skin(rings, mat); var s := BoxShape3D.new(); s.size = Vector3(h * 0.74, h, th * 2.0); b.shapes.append([s, Transform3D(B, p + Vector3(0, h * 0.5, 0))])

## 5: the bones of the beast the first den-mother rode. The array lies where its heart was.
static func _ribs(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var bone := Sects.bone(); var L := func(x: float, y: float, z: float) -> Vector3: return _p(f, -4.0 + x, z, y)
	var spine := []; var thick := []
	for i in 11: var t := i / 10.0; spine.append(f.c + B * Vector3(-4.0 + 0.8 * sin(t * 3.0), 12.6 * sin(PI * lerpf(0.16, 0.92, t)) - 0.4, lerpf(3.0, -31.0, t))); thick.append(lerpf(0.75, 0.3, t))
	b.tube(spine, thick, bone, 9)
	for i in range(1, 10): var v: Vector3 = spine[i]; b.beam(v + Vector3(0, 0.3, 0), v + Vector3(0, 1.7 - 0.08 * i, 0) + B * Vector3(0, 0, -0.5), 0.7, bone, 0.34, 0.3)
	for i in range(1, 9):
		var v: Vector3 = spine[i]; var y: float = v.y - f.c.y; var z := lerpf(3.0, -31.0, i / 10.0); var w := 9.4 - 0.32 * absf(i - 3.0) * absf(i - 3.0) * 0.5
		for s: float in [-1.0, 1.0]:
			if i == 6 and s > 0.0: Grounds._limb(b, [L.call(s * w, -0.4, z), L.call(s * (w + 0.6), 2.6, z)], [0.5, 0.4], bone, 7); continue   # one snapped off
			Grounds._limb(b, [v, f.c + B * Vector3(-4.0 + s * w * 0.62, y * 0.93, z + 0.2), f.c + B * Vector3(-4.0 + s * w, y * 0.5, z + 0.5), L.call(s * w * 0.86, -0.4, z + 0.9)], [0.36, 0.52, 0.5, 0.3], bone, 7)
	for q: Array in [[2, 0.0], [4, 0.0], [6, 0.0]]: var v: Vector3 = spine[q[0]]; d.chain(v - Vector3(0, 0.5, 0), v - Vector3(0, 3.0, 0), 0.0, _s("iron"), 0.5, 0.1); d.lantern(v - Vector3(0, 3.0, 0), f.yaw, 1.3, f.fire)
	_wild_ring(f)
	for i in 8: var a := (i + 0.5) * TAU / 8.0; var v: Vector3 = f.r + _dir(a) * 7.6; if i % 2: _tusk(b, v, a, 3.2, 0.34, 0.6)
	for i in 4: var a := i * TAU / 4.0 + 0.4; var v: Vector3 = f.r + _dir(a) * 8.0; b.turn(v + Vector3(0, 0.35, 0) - _dir(a + 1.57) * 1.2, [[0, 0.42], [0.3, 0.3], [2.1, 0.3], [2.4, 0.42]], bone, 9, Basis(Quaternion(Vector3.UP, _dir(a + 1.57)))); Landmarks.solid(b, Vector3(0.7, 0.8, 2.4), Transform3D(Basis.looking_at(_dir(a + 1.57)), v + Vector3(0, 0.35, 0)))   # thigh bones to lift

## 6: it died standing, before there were sects. Every den-mother's name is cut into its bark.
static func _ancestor(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var bark := _deadwood(); var o := _p(f, -5.0, -24.0); var h := 27.0; var rng := RandomNumberGenerator.new(); rng.seed = 5; var B: Basis = f.B
	b.tube([o - Vector3(0, 1.0, 0), o + Vector3(0, 1.4, 0), o + Vector3(0.4, 6.0, 0.2), o + Vector3(-0.3, 12.0, 0.5), o + Vector3(0.8, 18.0, 0), o + Vector3(0.2, h, -0.6)], [5.2, 3.7, 2.7, 2.3, 1.4, 0.05], bark, 13); Landmarks.post(b, o, 3.2, 14.0)
	for i in 11:   # roots like walls, two of them reaching round the array
		var a := i * TAU / 11.0; var L := 9.0 + 3.0 * (i % 3); var w := 0.35 * sin(i * 2.0); var pts := []; for j in 5: var t := j / 4.0; var v := o + _dir(a + w * t) * lerpf(2.6, L, t); pts.append(Vector3(v.x, Terrain.h(v.x, v.z) + lerpf(2.4, -0.3, pow(t, 0.7)), v.z))
		if (pts[4] as Vector3).distance_to(f.a) < 7.6 or (pts[3] as Vector3).distance_to(f.a) < 7.6: continue
		Grounds._limb(b, pts, [1.4, 0.95, 0.7, 0.45, 0.12], bark, 7)
	for i in 12:
		var a := i * 2.39996; var y := lerpf(8.5, 21.0, i / 11.0); var R := lerpf(13.0, 5.5, i / 11.0); var v := o + Vector3(0, y, 0); var m := v + _dir(a) * R * 0.5 + Vector3(0, R * 0.22, 0); var z := v + _dir(a + rng.randf_range(-0.4, 0.4)) * R + Vector3(0, R * rng.randf_range(0.2, 0.6), 0); b.tube([v, m, z], [lerpf(1.0, 0.5, i / 11.0), 0.42, 0.04], bark, 7)
		for j in 3: var e := _dir(a + (j - 1) * 0.9); b.tube([m, m + e * R * 0.3 + Vector3(0, R * 0.2, 0), m + e * R * 0.42 + Vector3(0, R * 0.42, 0)], [0.24, 0.13, 0.02], bark, 5)
		if i % 2 == 0: d.beam(m, m - Vector3(0, 3.6, 0), 0.05, Grounds._rope()); d.skull(m - Vector3(0, 4.4, 0), 0.9, a, Sects.bone(), f.glow)
	for i in 5: Grounds._text(b, o + B * Vector3(-1.4 + 0.7 * i, 3.2 + 0.9 * (i % 3), 3.42 - 0.12 * absf(i - 2.0)), B, "祖灵不死吼"[i], f.fire, 1.0)
	_wild_ring(f)
	for i in 6: var a := (i + 0.5) * TAU / 6.0; var v: Vector3 = f.r + _dir(a) * 8.0; if i % 2: Sects._totem(b, v, atan2(-cos(a), -sin(a)), 3.4, i) 
	for i in 6: var a := i * TAU / 6.0; _tusk(b, f.r + _dir(a) * 7.7, a, 1.9, 0.26, 0.4)

## 7: the horns of everything that ever ruled here, set in a ring by the one who took them.
static func _crown(f: Dictionary) -> void:
	var b: SiteKit = f.b; var d: SiteKit = f.d; var B: Basis = f.B; var bone := Sects.bone(); var gold := _s("bronze")
	for i in 14:
		var a := i * TAU / 14.0 + TAU / 28.0; var e: Vector3 = B.inverse() * _dir(a); if e.z > 0.86 or (absf(e.x) > 0.8 and e.z > 0.1): continue   # open to the road, and to the hunting grounds on both sides
		var h := 9.0 + 5.0 * maxf(0.0, -e.z) + 1.4 * (i % 2); var v: Vector3 = f.c + _dir(a) * 23.6; v.y = Terrain.h(v.x, v.z) - 0.6; Grounds._limb(b, [v, v + _dir(a) * 2.2 + Vector3(0, h * 0.34, 0), v + _dir(a) * 1.6 + Vector3(0, h * 0.7, 0), v - _dir(a) * 2.4 + Vector3(0, h, 0)], [1.5, 1.15, 0.66, 0.03], bone, 9)
		b.turn(v, [[0.4, 1.9], [1.1, 1.75], [1.3, 1.6]], Mats.wall_stone(), 9); for y: float in [0.16, 0.3]: b.turn(v + _dir(a) * 2.2 * y * 2.6 + Vector3(0, h * y, 0), [[0, 1.36 - y], [0.34, 1.34 - y]], gold, 10)
	Sects.beast_skull(b, _p(f, 0.0, -21.5, -0.6), B, 0.62, bone, Mats.glow(f.fire, 1.5, 1.0, false)); d.lights.append([_p(f, 0.0, -14.0, 4.0), f.fire, 0.95, 24.0])
	for s: float in [-1.0, 1.0]: d.fire_bowl(_p(f, s * 3.6, -14.5), f.fire, 1.5)
	_wild_ring(f)
	for i in 8: var a := (i + 0.5) * TAU / 8.0; var v: Vector3 = f.r + _dir(a) * 7.7; _tusk(b, v + _dir(a + 1.57) * 0.45, a, 2.6, 0.3, 0.7); _tusk(b, v - _dir(a + 1.57) * 0.45, a, 2.6, 0.3, 0.7); if i % 2 == 0: d.fire(v - _dir(a) * 0.7, 0.6, f.fire, 0.6)

# ───────────── who and what is to be found there ─────────────
## The hunting grounds: who holds them, and the one who leads them.
const FOES := {
	righteous = [[["rogue", "rogue", "demon"], "master"], [["demon", "blood"], "demonlord"], [["assassin", "blood", "demon"], "ember"]],
	demonic = [[["rogue", "enforcer"], "master"], [["icewraith", "demon"], "demonlord"], [["icewraith", "assassin"], "frost"]],
	beast = [[["fox", "fox", "bandit"], "foxqueen"], [["fang", "bandit"], "tiger"], [["rogue", "assassin", "bandit"], "banditking"]],
	blood = [[["riverblade", "blood"], "riverpatriarch"], [["riverblade", "demon"], "ember"], [["blood", "riverblade"], "riverpatriarch"], [["blood", "assassin", "riverblade"], "demonlord"]],
	fang = [[["fang", "bandit"], "tiger"], [["fang", "rogue"], "ember"], [["fang", "fang", "bandit"], "fangelder"], [["fang", "assassin"], "fangelder"]],
}
static func zones() -> Array:
	var out := []
	if not Domains.on(): return out
	for k: String in Domains.LANDS:
		var hunts: Array = Domains.LANDS[k].hunts
		for i in hunts.size():   # foes of one realm; the leader stands at its top
			var q: Array = hunts[i]; var lo := (int(q[3]) - 1) * G.MINORS
			out.append({id = "%s_hunt%d" % [k, i], name = q[4], lvr = [lo, lo + 6], pos = Vector2(q[0], q[1]), r = 26.0, kinds = FOES[k][i][0], max = 7, lv = 3, min = lo, elite = [FOES[k][i][1]], boss = true})
	return out

static func ways(w: World) -> Array:
	var out := []
	if not Domains.on(): return out
	for k: String in Domains.AT:
		for i: int in [3, 5, 7]: var q := Domains._at(k, i, -6.8, 21.0) if i < 7 or k != "demonic" else Domains._at(k, 7, 9.0, 90.0); out.append(["%s_stop%d" % [k, i], Domains.stop_name(k, i), w.at(q.x, q.y)])
	out.append(["blood_land", Domains.LANDS.blood.n, w.at(-868, 104)]); out.append(["fang_land", Domains.LANDS.fang.n, w.at(858, -164)])
	return out

static func chests() -> Array:
	if not Domains.on(): return []
	var out := []
	for k: String in Domains.AT:
		for q: Array in [[3, 21.5, -14.0, "common"], [5, 20.5, 14.5, "rare"], [6, 6.0, -23.0, "rare"]]: out.append(["%s_%d" % [k, q[0]], Domains._at(k, q[0], q[1], q[2]), q[3]])
		out.append([k + "_7", Domains._at(k, 7, -17.5, 15.0) if k != "demonic" else Domains._at(k, 7, -19.0, 12.5), "treasure"])
	for k: String in Domains.LANDS:   # what the hunting grounds' holders sit on
		var h: Array = Domains.LANDS[k].hunts; out.append([k + "_hoard", _beside(h[-1], 0.5), "treasure"]); out.append([k + "_cache", _beside(h[0], 2.5), "rare"])
	return out

## A place at a hunting ground, first tried at angle a, where neither its road nor its water runs.
static func _beside(h: Array, a: float) -> Vector2:
	for i in 16:
		var q := Vector2(h[0], h[1]) + Vector2.from_angle(a + i * 0.4) * 12.0
		if Terrain.road(q.x, q.y) < 0.05 and Terrain.h(q.x, q.y) > Terrain.water(q.x, q.y): return q
	return Vector2(h[0], h[1])

static func herbs() -> Array:
	if not Domains.on(): return []
	return [
		[Domains._at("righteous", 2, -44.0, -8.0), 22.0, ["ginseng", "moonpetal", "jadeleaf", "sunpeach"], 4, 1], [Vector2(150, 1092), 18.0, ["skyreed", "moonpetal", "jadeleaf"], 4, 2], [Domains._at("righteous", 7, 40.0, -6.0), 20.0, ["sunpeach", "starberry", "cloudorchid"], 4, 3],
		[Domains._at("demonic", 2, 40.0, 6.0), 22.0, ["ghostgrass", "nightbloom", "bloodlotus"], 4, 1], [Domains._at("demonic", 4, 40.0, -14.0), 20.0, ["nightbloom", "ghostgrass", "moonpetal"], 4, 2], [Domains._at("demonic", 6, 40.0, 4.0), 20.0, ["nightbloom", "bloodlotus", "dragonmoss"], 4, 3],
		[Domains._at("beast", 2, 42.0, 2.0), 22.0, ["stoneroot", "ginseng", "lingzhi"], 4, 1], [Domains._at("beast", 4, 42.0, -20.0), 20.0, ["stoneroot", "starberry", "embercap"], 4, 2], [Domains._at("beast", 6, 42.0, 10.0), 20.0, ["dragonmoss", "lingzhi", "starberry"], 4, 3],
		[Vector2(-926, 106), 18.0, ["bloodlotus", "flameorchid", "nightbloom"], 5, 3], [Vector2(-1120, 90), 24.0, ["bloodlotus", "embercap", "dragonmoss"], 4, 3], [Vector2(1016, -172), 18.0, ["stoneroot", "embercap", "lingzhi"], 5, 3], [Vector2(1165, -240), 22.0, ["embercap", "dragonmoss", "flameorchid"], 4, 3]]

## One walker of the path at every stop, further along than those in the hall.
static func folk() -> Array:
	var out := []
	if not Domains.on(): return out
	var rng := RandomNumberGenerator.new(); rng.seed = 5150
	for k: String in Domains.AT:
		for i in range(2, 8):
			var q := Domains._at(k, i, -3.4 if i != 7 or k != "demonic" else 7.0, 9.4 if i != 7 or k != "demonic" else 2.0); var c := Domains.stop(k, i); var p := Vector3(q.x, Terrain.h(q.x, q.y) + 0.06, q.y); var f := Domains.frame(k, i) * Vector3(0, 0, 1)
			out.append({id = "pathdisc_%s_s%d" % [k, i], xf = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z) + rng.randf_range(-0.6, 0.6)), p), look = Cast.look(k + ("_f" if rng.randf() < 0.5 else "_m")),
				name = "%s Disciple %s" % [(G.PATHS[k].n as String).replace(" Path", ""), Outlands.SURNAMES[rng.randi() % Outlands.SURNAMES.size()]], anim = ["Idle", "Idle_FoldArms", "Idle_Talking"][i % 3]})
	return out

# ───────────── the hunting grounds ─────────────
## Each is dressed as what its name says, round a middle left open to fight in.
static func _hunt(w: World, k: String, i: int) -> void:
	var q: Array = Domains.LANDS[k].hunts[i]; var c := w.at(q[0], q[1]); var B := Grounds._frame(Vector2(q[0], q[1])); var b := SiteKit.new(w, "Hunt_%s_%d" % [k, i]); var d := SiteKit.new(w, "Hunt_%s_%d_detail" % [k, i]); b.far = 480.0; d.far = 180.0
	match k:
		"righteous": b.recolor = Sects.virtue_dress()
		"demonic": b.recolor = Sects.lotus_dress()
		"beast": b.recolor = Sects.den_dress()
		"blood": b.recolor = Sects.blood_dress()
		"fang": b.recolor = Sects.iron_dress()
	d.recolor = b.recolor; var fire: Color = {righteous = Color("ff9a40"), demonic = Color("b060f0"), beast = Color("ff9a40"), blood = Color("ff3a28"), fang = Color("ffb060")}[k]
	var f := {w = w, b = b, d = d, c = c, B = B, yaw = B.get_euler().y, fire = fire, glow = Mats.glow(fire, 1.0, 1.0, false)}
	{righteous = [_vow_hollow, _unlit_shrine, _ashen_ridge], demonic = [_weeping_bank, _drowned_court, _tide_shelf], beast = [_gnawed, _red_maw, _graves], blood = [_ford, _bone_kiln, _red_spring, _vein_altar], fang = [_broken_palisade, _slag_quarry, _tusk_stockade, _foundry]}[k][i].call(f)
	b.commit(); d.commit()

## `n` things along a ring of radius r, each handed its place, its angle and its number.
static func _round_about(f: Dictionary, n: int, r: float, seed: int, make: Callable, wobble := 2.0) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	for i in n:
		var a := (i + rng.randf_range(-0.25, 0.25)) * TAU / n; var q := _dir(a) * (r + rng.randf_range(-wobble, wobble)); var v: Vector3 = f.c + q; v.y = Terrain.h(v.x, v.z)
		if Terrain.road(v.x, v.z) < 0.1 and Terrain.normal(v.x, v.z).y > 0.8: make.call(v, a, i)

static func _vow_hollow(f: Dictionary) -> void:   # steles with the vows on them, struck through or thrown down
	var b: SiteKit = f.b; var st := _white(); var B: Basis = f.B
	_round_about(f, 9, 17.0, 1, func(v: Vector3, a: float, i: int) -> void:
		var T := Basis(Vector3.UP, atan2(-cos(a), -sin(a))) * Basis.from_euler(Vector3([0.0, -0.22, 1.3, 0.12][i % 4], 0, [0.1, -0.12, 0.0, 0.2][i % 4])); var h := 3.0 + 0.4 * (i % 3); var o := v + T.y * (h * 0.5 - 0.3) + Vector3(0, 0.5 if i % 4 == 2 else 0.0, 0)
		b.mesh(Grounds._box(Vector3(1.3, h, 0.42)), st, Transform3D(T, o)); Landmarks.solid(b, Vector3(1.3, h, 0.5), Transform3D(T, o)); b.lump(v, Vector3(2.0, 0.8, 1.6), i, Mats.wall_stone(), null, 7)
		if i % 4 != 2: Grounds._text(b, o + T * Vector3(0, 0.5, 0.22), T, "誓信仁义"[i % 4], Color("8a2018"), 0.9); b.mesh(Grounds._box(Vector3(0.12, 1.7, 0.04)), Mats.plain(Color("6a1612"), 1.0, 0.0, "strike"), Transform3D(T * Basis(Vector3.BACK, 0.7), o + T * Vector3(0, 0.6, 0.24))))
	f.d.fire_bowl(_p(f, 9.0, -11.0), f.fire, 1.0); f.d.standard(_p(f, -9.0, -11.5), f.yaw, 1.3, Vector2(0.1, 0.2))

static func _unlit_shrine(f: Dictionary) -> void:   # the one shrine of the Vale whose lamps went out
	var b: SiteKit = f.b; var o := _p(f, 0.0, -16.0); var B: Basis = f.B; var yaw: float = f.yaw
	Sects._stage(b, o + Vector3(0, 0.7, 0), yaw, 7.0, 5.0, 1.8, Mats.wall_stone(), Mats.court_floor()); Landmarks.stair(b, _p(f, 0, -9.0), o + B * Vector3(0, 0.7, 5.0), 4.0, Mats.wall_stone())
	for x: float in [-5.4, -1.9, 1.9, 5.4]: for z: float in [-3.4, 3.4]: b.column(o + B * Vector3(x, 0.7, z), 4.4, 0.24, true, true, x > 4.0 and z > 0.0)
	b.ruined_roof(o + Vector3(0, 5.3, 0), yaw, 15.0, 11.0, 3.2, func(x: float, z: float) -> bool: return Vector2(x - 0.7, z - 0.7).length() < 0.62 or Vector2(x + 0.5, z + 0.9).length() < 0.3)
	b.stamp("meditation", o + B * Vector3(0, 0.7, -2.0), yaw, Vector3.ONE * 1.1); for s: float in [-1.0, 1.0]: f.d.fire(o + B * Vector3(s * 2.6, 0.7, -2.4), 0.8, Color("7a4ae0"), 0.8)
	_round_about(f, 8, 18.5, 2, func(v: Vector3, a: float, i: int) -> void: if (f.B.inverse() * _dir(a)).z > -0.4: b.stamp("path_light", v + Vector3(0, 0.1, 0), a, Vector3.ONE * 1.3, true, Vector2(0.0, [0.1, 1.2, -0.3][i % 3]), ["wick"]))

static func _ashen_ridge(f: Dictionary) -> void:   # a bell tower that burnt, and the wood that burnt with it
	var b: SiteKit = f.b; var black := SiteKit.tone("wood_floor_worn", 1.5, Color(0.22, 0.2, 0.2), "charred", 0.9, 0.0); var o := _p(f, -6.0, -15.0); var B: Basis = f.B; var iron := _s("iron"); World.mown.append([Vector2(f.c.x, f.c.z), 12.0])
	for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: b.beam(o + B * Vector3(x * 3.0, -0.3, z * 3.0), o + B * Vector3(x * 1.7, 7.5 + x + z * 0.8, z * 1.7), 0.5, black); Landmarks.post(b, o + B * Vector3(x * 2.8, 0, z * 2.8), 0.4, 4.0)
	for y: float in [2.6, 5.4]: for s: float in [-1.0, 1.0]: b.beam(o + B * Vector3(-3.0 + y * 0.16, y, s * (3.0 - y * 0.16)), o + B * Vector3(3.0 - y * 0.16, y, s * (3.0 - y * 0.16)), 0.3, black)
	var T := B * Basis.from_euler(Vector3(1.1, 0.3, 0.2)); var m := _p(f, 0.5, -11.5, 1.4); b.turn(m, [[0, 1.8], [0.2, 1.85], [1.2, 1.6], [2.4, 1.4], [3.0, 0.9], [3.2, 0.3]], iron, 16, T); var s := SphereShape3D.new(); s.radius = 1.6; b.shapes.append([s, Transform3D(T, m + T * Vector3(0, 1.4, 0))])
	_round_about(f, 11, 19.5, 3, func(v: Vector3, a: float, i: int) -> void:
		var h := 4.0 + 1.6 * (i % 3); b.tube([v - Vector3(0, 0.4, 0), v + _dir(a + i) * 0.3 + Vector3(0, h * 0.5, 0), v + _dir(a + i) * 0.9 + Vector3(0, h, 0)], [0.42, 0.28, 0.03], black, 7); Landmarks.post(b, v, 0.34, h * 0.8)
		for j in 3: b.tube([v + Vector3(0, h * (0.45 + 0.14 * j), 0), v + _dir(j * 2.1 + i) * 1.2 + Vector3(0, h * (0.62 + 0.14 * j), 0)], [0.13, 0.02], black, 5))
	for i in 5: f.d.fire(_p(f, sin(i * 2.4) * 11.0, cos(i * 2.4) * 10.0), 0.55, Color("ff6a2a"), 0.6)

static func _weeping_bank(f: Dictionary) -> void:   # graves by a black pool, under willows that lost their leaves
	var b: SiteKit = f.b; var o := _p(f, 12.0, -14.0); b.turn(o, [[-0.3, 8.2], [0.03, 8.0]], _ink(), 26); World.mown.append([Vector2(o.x, o.z), 8.0])
	for i in 7: Grounds._reeds(f.d, _gd(o, i * 0.9, 7.8), 9, 200 + i, 2.4)
	_round_about(f, 10, 16.5, 4, func(v: Vector3, a: float, i: int) -> void:
		if v.distance_to(o) < 9.0: return
		var T := Basis(Vector3.UP, atan2(-cos(a), -sin(a))) * Basis.from_euler(Vector3(-0.14 + 0.1 * (i % 3), 0, 0.16 * ((i % 3) - 1))); var m := v + Vector3(0, 0.75, 0); b.mesh(Grounds._box(Vector3(0.95, 1.7, 0.26)), _black(), Transform3D(T, m)); Landmarks.solid(b, Vector3(0.95, 1.7, 0.3), Transform3D(T, m)); b.lump(v - _dir(a) * 1.2, Vector3(1.2, 0.5, 2.0), i, Mats.wall_stone(), null, 7)
		if i % 3 == 0: f.d.fire(v - _dir(a) * 0.6, 0.45, f.fire, 0.5))
	for q: Array in [[-15.0, -12.0, 8.5], [4.0, -21.0, 7.0], [19.0, 2.0, 7.6]]: _bare_tree(b, _p(f, q[0], q[1]), q[2], int(q[2] * 10))

## A dead tree: a trunk that twists, and boughs with nothing on them.
static func _bare_tree(b: SiteKit, p: Vector3, h: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var bark := SiteKit.tone("wood_floor_worn", 1.5, Color(0.4, 0.34, 0.38), "bareblack", 0.8, 0.0); var e := _dir(rng.randf() * TAU); var top := p + e * h * 0.16 + Vector3(0, h * 0.6, 0)
	b.tube([p - Vector3(0, 0.4, 0), p + e * h * 0.05 + Vector3(0, h * 0.2, 0), p - e * h * 0.03 + Vector3(0, h * 0.4, 0), top], [h * 0.075, h * 0.05, h * 0.04, h * 0.026], bark, 8); Landmarks.post(b, p, h * 0.055, h * 0.5)
	for i in 7:
		var a := i * 2.4; var o := p.lerp(top, rng.randf_range(0.6, 1.0)); var R := h * rng.randf_range(0.22, 0.36); var m := o + _dir(a) * R * 0.5 + Vector3(0, R * 0.42, 0); var z := o + _dir(a + 0.4) * R + Vector3(0, R * rng.randf_range(0.3, 0.9), 0); b.tube([o, m, z], [h * 0.022, h * 0.014, 0.01], bark, 5)
		b.tube([m, m + _dir(a - 0.8) * R * 0.45 + Vector3(0, R * 0.3, 0)], [h * 0.01, 0.01], bark, 5)

static func _drowned_court(f: Dictionary) -> void:   # the court of a sect nobody remembers, standing to its knees in ink
	var b: SiteKit = f.b; var B: Basis = f.B; b.turn(f.c, [[-0.3, 20.0], [0.025, 19.8]], _ink(), 44); World.mown.append([Vector2(f.c.x, f.c.z), 20.0]); b.box(Vector3(22, 0.5, 20), f.c - Vector3(0, 0.18, 0), Mats.court_floor(), f.yaw, false)
	for x in 4: for z in 2: b.column(_p(f, -11.0 + x * 7.3, -11.0 + z * 22.0), 5.4 - 1.3 * ((x + z) % 3), 0.42, false, true, (x + z) % 3 != 0)
	var o := _p(f, 0.0, -16.5); b.box(Vector3(6.0, 0.9, 3.0), o + Vector3(0, 0.3, 0), Mats.wall_stone(), f.yaw); b.box(Vector3(2.4, 2.8, 0.6), o + B * Vector3(0, 2.0, -1.0), _black(), f.yaw); b.box(Vector3(2.2, 0.5, 1.7), o + B * Vector3(0, 0.95, 0.1), _black(), f.yaw)   # an empty throne
	for s: float in [-1.0, 1.0]: _guard(f, _p(f, s * 6.0, -16.0), f.yaw, 1.8); f.d.fire(_p(f, s * 2.2, -14.4, 0.1), 0.8, Color("70a0e0"), 0.8)
	Grounds._pads(f.d, f.c, 11.0, 19.0, 16, 77)

static func _tide_shelf(f: Dictionary) -> void:   # a ledge the black lake climbs at night; what it left there
	var b: SiteKit = f.b; var st := _black(); var wood := _tarred()
	_round_about(f, 10, 18.0, 6, func(v: Vector3, a: float, i: int) -> void: b.crag(v - Vector3(0, 0.6, 0), 1.7 + 0.5 * (i % 3), 3.4 + 2.2 * (i % 4), 500 + i, st, null, true, 7))
	var o := _p(f, -4.0, -13.0, 0.5); var T: Basis = f.B * Basis.from_euler(Vector3(0.1, 0.7, 0.34)); for i in 9: var z := -5.6 + i * 1.4; var w := 2.3 * sin(PI * lerpf(0.12, 0.9, i / 8.0)); for s: float in [-1.0, 1.0]: b.tube([o + T * Vector3(0, -0.4, z), o + T * Vector3(s * w * 0.8, 0.3, z), o + T * Vector3(s * w, 1.8 - 0.5 * (i % 2), z)], [0.16, 0.14, 0.05], wood, 5)   # the ribs of a barge
	b.beam(o + T * Vector3(0, -0.4, -6.4), o + T * Vector3(0, -0.3, 6.4), 0.4, wood); b.tube([o + T * Vector3(0, -0.3, 6.2), o + T * Vector3(0, 1.4, 7.6), o + T * Vector3(0, 3.4, 7.7)], [0.3, 0.24, 0.12], wood, 6); Landmarks.solid(b, Vector3(3.6, 2.4, 12.0), Transform3D(T, o + Vector3(0, 0.6, 0)))
	for i in 7: var v := _p(f, cos(i * 2.4) * (7.0 + i), sin(i * 2.4) * (7.0 + i)); b.turn(v, [[-0.2, 1.3 + 0.3 * (i % 3)], [0.025, 1.2 + 0.3 * (i % 3)]], _ink(), 14)
	for i in 4: f.d.fire(_p(f, cos(i * 1.6 + 0.4) * 13.5, sin(i * 1.6 + 0.4) * 13.5), 0.7, Color("70a0e0"), 0.7)

static func _gnawed(f: Dictionary) -> void:   # where the pack brings what it kills
	var b: SiteKit = f.b; var bone := Sects.bone()
	_round_about(f, 6, 16.0, 7, func(v: Vector3, a: float, i: int) -> void:
		var T := Basis(Vector3.UP, a * 2.0); var k := 1.0 + 0.3 * (i % 3)
		for j in 6: for s: float in [-1.0, 1.0]: b.tube([v + T * Vector3(0, 1.5, -2.0 + j * 0.8) * k, v + T * Vector3(s * 1.0, 1.3, -2.0 + j * 0.8) * k, v + T * Vector3(s * 0.9, -0.1, -1.8 + j * 0.8) * k], [0.1 * k, 0.09 * k, 0.03 * k], bone, 5)
		b.tube([v + T * Vector3(0, 1.0, -3.2) * k, v + T * Vector3(0, 1.55, -1.0) * k, v + T * Vector3(0, 1.4, 2.4) * k], [0.1 * k, 0.17 * k, 0.12 * k], bone, 6); f.d.skull(v + T * Vector3(0.2, 0.2, 3.1) * k, 1.0 * k, a, bone, Mats.plain(Color("1a0c0c"), 1.0)); Landmarks.solid(b, Vector3(2.0, 1.6, 4.6) * k, Transform3D(T, v + Vector3(0, 0.8 * k, 0))))
	for i in 22: var a := i * 2.4; var r := 5.0 + 13.0 * sqrt(i / 22.0); var v := _p(f, cos(a) * r, sin(a) * r, 0.07); f.d.beam(v, v + _dir(i * 1.7) * 0.7, 0.1, bone)
	b.lump(_p(f, 3.0, -17.5, 1.0), Vector3(6.0, 4.4, 5.0), 21, Landmarks.bones(f.w), null, 10, true)

static func _red_maw(f: Dictionary) -> void:   # two rows of stone teeth, red to the root
	var b: SiteKit = f.b; var red := SiteKit.tone("cliff_side", 4.0, Color(0.86, 0.5, 0.42), "redmaw", 0.6, 0.0); var B: Basis = f.B
	for s: float in [-1.0, 1.0]: for i in 8: var z := -17.0 + i * 4.6; var h := 5.0 + 3.0 * sin(PI * (i + 0.5) / 8.0) + (i % 2); var v := _p(f, s * (17.0 - 0.09 * (z * z) * 0.12), z, -0.6); Grounds._limb(b, [v, v - B.x * s * 0.3 + Vector3(0, h * 0.45, 0), v - B.x * s * 2.4 + Vector3(0, h, 0)], [1.5, 1.0, 0.04], red, 7)
	for i in 5: b.lump(_p(f, -8.0 + i * 4.0, -20.0, 0.3), Vector3(2.4, 1.8, 2.0), 30 + i, red, null, 8, true)
	for s: float in [-1.0, 1.0]: _pole(f, _p(f, s * 6.0, 18.0), f.yaw, 3.6)

static func _graves(f: Dictionary) -> void:   # hunters who came for a tusk. The others camp among them, and are no luckier
	var b: SiteKit = f.b; var steel := _s("steel")
	_round_about(f, 12, 15.5, 9, func(v: Vector3, a: float, i: int) -> void:
		b.lump(v + Vector3(0, 0.1, 0), Vector3(1.3, 0.8, 2.3), 40 + i, Mats.wall_stone(), null, 8); var o := v - _dir(a) * 1.1
		if i % 3 == 0: b.beam(o + Vector3(0, -0.2, 0), o + Vector3(0, 1.7, 0), 0.12, _deadwood()); b.beam(o + _dir(a + 1.57) * -0.4 + Vector3(0, 1.3, 0), o + _dir(a + 1.57) * 0.4 + Vector3(0, 1.4, 0), 0.1, _deadwood())
		else: b.beam(o + _dir(a) * 0.1 + Vector3(0, 1.5, 0), o, 0.1, steel, 0.03, 0.7); b.beam(o + _dir(a + 1.57) * -0.2 + _dir(a) * 0.1 + Vector3(0, 1.15, 0), o + _dir(a + 1.57) * 0.2 + _dir(a) * 0.1 + Vector3(0, 1.15, 0), 0.07, _s("bronze")))
	for q: Array in [[-9.0, -19.0, 2.6], [1.0, -21.0, 3.0], [11.0, -18.5, 2.5]]: Sects._tent(b, f.d, _p(f, q[0], q[1]), f.yaw - q[0] * 0.04, q[2], int(q[2] * 10))
	f.d.fire(_p(f, 1.0, -14.0, 0.1), 1.2, f.fire, 1.2)

static func _ford(f: Dictionary) -> void:   # stones across the red stream, and the chains it once was closed with
	var b: SiteKit = f.b; var iron := _s("iron"); var black := Mats.stone()
	for i in 4: for s: float in [-1.0, 1.0]:
		var x := -921.0 + i * 11.0; var y := Domains.STREAM[5][1] + s * 8.0 + i * 5.0; var v := Vector3(x, Terrain.h(x, y), y); Sects._thorn(b, f.d, v, 4.6 + (i % 2), 0.55, i * 3 + int(s))
	_round_about(f, 7, 17.0, 11, func(v: Vector3, a: float, i: int) -> void:
		if Domains.stream_at(Vector2(v.x, v.z)).x < 6.0: return
		b.turn(v, [[-0.3, 0.7], [0.5, 0.6], [0.6, 0.36], [3.6, 0.26], [3.7, 0.42], [4.0, 0.36]], black, 8); Landmarks.post(b, v, 0.5, 4.0); f.d.fire(v + Vector3(0, 3.95, 0), 0.7, f.fire, 0.8); b.chain(v + Vector3(0, 3.2, 0), v - _dir(a) * 4.0 + Vector3(0, 0.1, 0), 0.4, iron, 0.5, 0.1))

static func _bone_kiln(f: Dictionary) -> void:   # what the river sect does with the bones
	var b: SiteKit = f.b; var clay := SiteKit.tone("white_plaster_rough_01", 2.4, Color(0.62, 0.34, 0.28), "bloodclay", 0.9, 0.0); var bone := Sects.bone(); var ember := Mats.glow(Color("ff5a2a"), 1.2, 1.0, false)
	for q: Array in [[-13.0, -13.0, 1.0], [-1.0, -17.5, 1.25], [12.0, -14.0, 0.9]]:
		var o := _p(f, q[0], q[1]); var k: float = q[2]; var T: Basis = f.B; b.turn(o, [[-0.3, 3.4 * k], [1.4 * k, 3.3 * k], [2.8 * k, 2.7 * k], [3.9 * k, 1.6 * k], [4.3 * k, 1.0 * k], [6.4 * k, 0.8 * k], [6.5 * k, 0.6 * k]], clay, 12); Landmarks.post(b, o, 3.1 * k, 4.0 * k); b.box(Vector3(1.9, 2.0, 0.5) * k, o + T * Vector3(0, 0.8, 3.1) * k, Mats.wall_stone(), f.yaw, false); b.box(Vector3(1.2, 1.4, 0.6) * k, o + T * Vector3(0, 0.6, 3.16) * k, ember, f.yaw, false); f.d.fire(o + T * Vector3(0, 0.1, 3.6) * k, 0.9, Color("ff6a2a"), 1.2); f.d.fire(o + Vector3(0, 6.3 * k, 0), 0.8 * k, Color("ff6a2a"), 1.0)
	_round_about(f, 5, 15.0, 13, func(v: Vector3, a: float, i: int) -> void:
		if (f.B.inverse() * _dir(a)).z < -0.3: return
		b.lump(v + Vector3(0, 0.3, 0), Vector3(3.0, 1.7, 2.6), 60 + i, bone, null, 9, true); for j in 9: b.beam(v + _dir(j * 0.7) * 1.2 + Vector3(0, 0.3, 0), v + _dir(j * 0.7 + 0.8) * 0.8 + Vector3(0, 1.2 + 0.1 * (j % 4), 0), 0.13, bone)
		f.d.skull(v + Vector3(0, 1.0, 0), 0.9, a, bone, f.glow))

static func _red_spring(f: Dictionary) -> void:   # a pool that fills from below, warm the whole winter
	var b: SiteKit = f.b; var o := _p(f, -4.0, -11.0); var rim := Mats.stone(); var gore := Sects.blood_water(); World.mown.append([Vector2(o.x, o.z), 8.0]); f.b.lights.append([o + Vector3(0, 2.2, 0), f.fire, 0.95, 16.0])
	b.turn(o, [[-1.2, 6.9], [0.42, 6.7], [0.5, 6.55], [0.5, 5.9], [0.2, 5.8]], rim, 28); b.turn(o, [[-0.4, 5.95], [0.3, 5.95]], gore, 28)   # held in a kerb, well clear of the ground
	for i in 9: var a := i * TAU / 9.0; var v := o + _dir(a) * 6.25; b.tube([v + Vector3(0, 0.4, 0), v + _dir(a) * 0.3 + Vector3(0, 1.3, 0), v - _dir(a) * 0.5 + Vector3(0, 2.1, 0)], [0.3, 0.2, 0.02], rim, 6)
	b.turn(o, [[0.2, 1.1], [0.42, 0.9], [0.55, 0.5], [0.6, 0.05]], gore, 14); Cataract.splash(b.root, o + Vector3(0, 0.33, 0), 2.6, Cataract.BLOOD, 0.6, {far = 160.0})   # where it wells up
	Landmarks.post(b, o, 6.6, 0.5)
	_round_about(f, 8, 18.0, 15, func(v: Vector3, a: float, i: int) -> void:
		if v.distance_to(o) < 9.4 or Domains.stream_at(Vector2(v.x, v.z)).x < 6.0: return
		Sects._thorn(b, f.d, v, 6.0 + 2.0 * (i % 3), 0.8, 70 + i))
	for i in 5:
		var a := i * TAU / 5.0; var from: Vector3 = f.c + _dir(a) * 5.0
		if Vector2(from.x + cos(a) * 4.0 - o.x, from.z + sin(a) * 4.0 - o.z).length() > 11.5: b.crack(from + Vector3(0, 0.05, 0), a, 8.0, 0.32, 40 + i, f.glow)

static func _vein_altar(f: Dictionary) -> void:   # the first of them opened his own veins here, and the river answered
	var b: SiteKit = f.b; var B: Basis = f.B; var o := _p(f, 0.0, -15.0); var black := Mats.stone(); var gore := Sects.blood_water()
	for i in 4: b.box(Vector3(14.0 - i * 2.6, 0.8, 10.0 - i * 1.9), o + Vector3(0, 0.0 + i * 0.7, 0), Mats.wall_stone() if i % 2 == 0 else black, f.yaw)
	Landmarks.stair(b, _p(f, 0, -6.6), o + B * Vector3(0, 2.5, 2.4), 3.0, black); b.turn(o + Vector3(0, 2.5, 0), [[0, 0.8], [0.9, 0.6], [1.1, 1.3], [1.5, 1.6], [1.55, 1.4]], black, 12); b.turn(o + Vector3(0, 2.5, 0), [[1.4, 1.42], [1.5, 1.4]], gore, 12); f.d.fire(o + Vector3(0, 3.9, 0), 1.6, f.fire, 2.0)
	for s: float in [-1.0, 1.0]: Sects._thorn(b, f.d, _p(f, s * 9.5, -17.0), 12.0, 1.3, 91 + int(s)); Grounds._limb(b, [_p(f, s * 5.0, -20.5, -0.4), _p(f, s * 6.2, -20.5, 5.0), _p(f, s * 3.6, -19.5, 9.0), _p(f, s * 0.6, -18.0, 10.6)], [0.9, 0.7, 0.45, 0.04], black, 7); b.box(Vector3(0.7, 0.1, 17.0), _p(f, s * 4.4, 0.5, 0.0), gore, f.yaw + s * 0.2, false)
	f.b.lights.append([o + Vector3(0, 6.0, 3.0), f.fire, 0.95, 26.0])

static func _broken_palisade(f: Dictionary) -> void:   # the first line of the Marches, broken from the inside
	var b: SiteKit = f.b; for q: Array in [[-19.0, 9.0, -17.5, -3.0, 4.0], [-15.0, -11.0, -5.0, -18.0, 4.4], [2.0, -19.0, 13.0, -13.5, 4.2], [18.5, -5.0, 19.5, 7.0, 3.6]]: Sects._palisade(b, _p(f, q[0], q[1]), _p(f, q[2], q[3]), q[4], int(q[4] * 10))
	for i in 9: var v := _p(f, cos(i * 2.4) * (10.0 + i * 0.7), sin(i * 2.4) * (10.0 + i * 0.7), 0.16); b.beam(v, v + _dir(i * 1.3) * 3.0 + Vector3(0, 0.15 * (i % 3), 0), 0.32, Mats.dark_wood())
	Sects._watchtower(b, f.d, _p(f, -12.0, -20.5), f.yaw, 8.0); f.d.fire_bowl(_p(f, 7.0, -13.0), f.fire, 1.1)

static func _slag_quarry(f: Dictionary) -> void:   # cut stone in steps, and hills of slag that still glow underneath
	var b: SiteKit = f.b; var st := Landmarks.rock(Color(0.9, 0.88, 0.84), "quarry", 0.85); var slag := Landmarks.rock(Color(0.3, 0.28, 0.29), "slag", 0.95); var ember := Mats.glow(Color("ff6a2a"), 1.0, 1.0, false)
	for i in 9: var h := 1.4 * (1 + i % 3); b.box(Vector3(4.6, h, 4.2 + (i % 2)), _p(f, -16.0 + i * 4.0, -18.0 - 1.2 * absf(sin(i * 1.9)), h * 0.5 - 0.2), st, f.yaw + 0.05 * sin(i * 3.0))
	_round_about(f, 6, 17.5, 17, func(v: Vector3, a: float, i: int) -> void:
		if (f.B.inverse() * _dir(a)).z < -0.5: return
		var r := 2.4 + 0.5 * (i % 3); b.lump(v + Vector3(0, 0.6, 0), Vector3(r * 2.0, 3.0, r * 2.0), 80 + i, slag, null, 11, true); for j in 4: b.crack(v + _dir(j * 1.7) * r * 1.05 + Vector3(0, 0.05, 0), j * 1.7, 2.6, 0.2, 90 + i * 4 + j, ember))
	for i in 4: b.box(Vector3(1.8, 1.1, 1.2), _p(f, -9.0 + i * 5.5, 11.0 + 2.0 * (i % 2), 0.45), st, i * 0.8)
	var o := _p(f, 11.0, -12.0); b.beam(o, o + Vector3(0, 6.4, 0), 0.4, Mats.dark_wood()); b.beam(o + f.B * Vector3(2.0, 5.8, 0), o + f.B * Vector3(-4.4, 6.6, 0), 0.32, Mats.dark_wood()); f.d.chain(o + f.B * Vector3(-4.2, 6.5, 0), o + f.B * Vector3(-4.2, 2.0, 0), 0.0, _s("iron"), 0.4, 0.09); b.box(Vector3(1.4, 0.9, 1.0), o + f.B * Vector3(-4.2, 1.5, 0), st, 0.4); Landmarks.post(b, o, 0.35, 6.0)   # the crane

static func _tusk_stockade(f: Dictionary) -> void:   # a wall of tusks, each from another hunt
	var b: SiteKit = f.b; _round_about(f, 26, 20.5, 19, func(v: Vector3, a: float, i: int) -> void:
		if (f.B.inverse() * _dir(a)).z > 0.72 or i % 9 == 4: return
		_tusk(b, v, a + PI, 4.0 + 1.4 * sin(i * 2.1), 0.5, 0.9), 0.5)
	for q: Array in [[-10.0, -13.0, 0.4, true], [10.5, -12.0, -0.5, false], [13.0, 3.0, -1.3, true]]: Sects._cage(b, _p(f, q[0], q[1]), f.yaw + q[2], 1.0, int(q[0]) + 40, q[3])
	for s: float in [-1.0, 1.0]: f.d.fire_bowl(_p(f, s * 4.0, -15.5), f.fire, 1.3); f.d.standard(_p(f, s * 7.0, 15.5), f.yaw, 1.5)

static func _foundry(f: Dictionary) -> void:   # where the Iron Fang puts armour on beasts, and beasts into armour
	var b: SiteKit = f.b; var B: Basis = f.B; var iron := _s("iron"); var o := _p(f, 0.0, -17.0); var ember := Mats.glow(Color("ff7a2a"), 1.5, 1.0, false); var black := Mats.wall_stone()
	b.box(Vector3(10.0, 7.0, 6.0), o + Vector3(0, 3.0, 0), black, f.yaw); b.box(Vector3(11.0, 0.7, 7.0), o + Vector3(0, 6.7, 0), iron, f.yaw, false); b.box(Vector3(4.4, 3.8, 0.7), o + B * Vector3(0, 1.8, 3.0), iron, f.yaw, false); b.box(Vector3(3.4, 3.0, 0.8), o + B * Vector3(0, 1.5, 3.06), ember, f.yaw, false)
	for x: float in [-3.2, 3.2]: b.turn(o + B * Vector3(x, 7.0, -1.0), [[0, 1.3], [4.6, 0.9], [4.8, 1.15], [5.4, 1.1]], black, 10); f.d.fire(o + B * Vector3(x, 12.2, -1.0), 1.4, Color("ff7a2a"), 2.0)
	for i in 6: b.tube([o + B * Vector3(-1.7 + 0.68 * i, 3.5, 3.3), o + B * Vector3(-1.7 + 0.68 * i, 2.3, 3.6)], [0.2, 0.02], Sects.bone(), 6)
	b.lights.append([o + B * Vector3(0, 3.0, 6.0), Color("ff8a3a"), 0.95, 24.0]); var a := _p(f, 0.0, -8.0); b.turn(a, [[-0.2, 1.0], [0.8, 0.8]], black, 8); b.box(Vector3(2.2, 0.6, 0.9), a + Vector3(0, 1.1, 0), iron, f.yaw); b.tube([a + B * Vector3(1.0, 1.15, 0), a + B * Vector3(1.9, 1.25, 0)], [0.3, 0.03], iron, 7); Landmarks.post(b, a, 0.9, 1.4)
	for q: Array in [[-13.0, -11.0, 0.7, true], [13.0, -11.0, -0.7, true], [-16.0, 2.0, 1.5, false], [16.0, 2.0, -1.5, true]]: Sects._cage(b, _p(f, q[0], q[1]), f.yaw + q[2], 1.2, int(q[0]) + 60, q[3]); f.d.chain(_p(f, q[0] * 0.8, q[1], 3.4), o + B * Vector3(signf(q[0]) * 4.6, 6.0, 3.0), 1.2, iron, 0.5, 0.1)
	for s: float in [-1.0, 1.0]: f.d.fire_bowl(_p(f, s * 6.5, 14.0), f.fire, 1.3)
