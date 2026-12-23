class_name Isles
extends RefCounted
## The Floating Isles: one pair of sky islands for every realm past the valley's own grounds (realm 7 onward,
## all the way up the endless ladder). Only the isles near your realm exist at a time; they are built as you climb.
## Each realm has a cultivation isle (a qi array and a training ring, both needing that realm) and a hunting isle
## (foes of that realm's fixed levels), with a sign that reads from far off.

const FIRST := 6          # realm index of the first isle (the valley's richest grounds stop around here)
const AHEAD := 2          # build this many realms above yours
const BEHIND := 1         # and keep this many below

static var live := {}     # realm index -> {root, arr, tz, sz}

## Not every realm floats: every other one (realm 7, 9, 11 ...) has its grounds at a vista in the outer lands.
static func on_ground(r: int) -> bool:
	return r >= FIRST and (r - FIRST) % 2 == 1 and not Vistas.list().is_empty()
static func vista_of(r: int) -> Dictionary:
	var vl: Array = Vistas.list()
	return vl[((r - FIRST) / 2) % vl.size()]
## Where a realm's hunting ground lies: a bridge away from a floating isle, or inland from a vista.
static func hunt_spot(r: int) -> Vector3:
	if not on_ground(r): return spot(r) + Vector3(46.0, -4.0, 0.0)
	var v := vista_of(r); var inn: Vector2 = -(v.pos as Vector2).normalized()
	var p := Vistas.ground(v) + Vector3(inn.x, 0, inn.y) * 62.0
	return Vector3(p.x, Terrain.h(p.x, p.z), p.z)

## Where a realm's grounds are: at its vista, or floating on a golden-angle spiral over the valley at 210-280 m.
static func spot(r: int) -> Vector3:
	if on_ground(r): return Vistas.ground(vista_of(r))
	var t := r - FIRST
	var a := t * 2.39996 + 0.6
	var rad := 170.0 + float(t % 12) * 24.0
	var p := Vector2(cos(a), sin(a)) * rad + Vector2(0, 90)
	return Vector3(p.x, 210.0 + float((t * 3) % 6) * 14.0, p.y)

static func qi_mult(r: int) -> float:
	return 80.0 * pow(2.2, mini(r, 12) - 5) * pow(1.1, maxi(0, r - 12))
static func body_mult(r: int) -> float:
	return 6.0 * pow(1.9, mini(r, 12) - 2) * pow(1.08, maxi(0, r - 12))
static func kinds(r: int) -> Array:
	var pools := [["demon", "blood", "assassin"], ["frostfox", "icewraith", "demon"], ["riverblade", "blood", "rogue"], ["fang", "bandit", "assassin"], ["icewraith", "blood", "assassin"]]
	return pools[r % pools.size()]

static func clear() -> void:
	live = {}

## Called every couple of seconds: build the isles in the window around your realm, drop the rest.
static func update(w: World) -> void:
	var top := maxi(G.realm(), G.brealm())
	var lo := maxi(FIRST, top - BEHIND); var hi := mini(G.NREALMS - 1, maxi(FIRST + AHEAD, top + AHEAD))
	for r in live.keys():
		if r < lo or r > hi: _drop(w, r)
	for r in range(lo, hi + 1):
		if not live.has(r): _build(w, r)

static func _drop(w: World, r: int) -> void:
	var d: Dictionary = live[r]
	w.arrays.erase(d.arr); w.train_zones.erase(d.tz); w.spawn_zones.erase(d.sz)
	var dir: Director = Main.I.director if Main.I else null
	if dir:
		for f in dir.foes:
			if is_instance_valid(f) and f.zone == d.sz.id: f.queue_free()
		dir.foes = dir.foes.filter(func(f): return is_instance_valid(f))
	for pk in d.pk: w.pickups.erase(pk)
	(d.root as Node).queue_free()
	live.erase(r)

static func _rock(b: Builder, c: Vector3, rad: float, rock: Material, top: Material) -> void:
	b.cyl(rad, rad * 0.92, 2.0, c + Vector3(0, -1.0, 0), top, 28, true)
	b.cyl(rad * 0.92, rad * 0.55, rad * 0.45, c + Vector3(0, -2.0 - rad * 0.225, 0), rock, 14, false)
	b.cyl(rad * 0.55, 0.6, rad * 0.6, c + Vector3(0, -2.0 - rad * 0.45 - rad * 0.3, 0), rock, 10, false)

static func _build(w: World, r: int) -> void:
	var c := spot(r)
	var rd: Dictionary = G.realm_data(r)
	var col: Color = rd.aura
	var root := Node3D.new(); root.name = "Isle%d" % r; w.add_child(root)
	var b := Builder.new(root, "Rock")
	var ground := on_ground(r)
	var hc := hunt_spot(r)
	if not ground:
		var rock := Mats.pbr("cliff_side", 2.0, Color("9a948a")); var top := Mats.pbr("monastery_stone_floor", 3.0, Color("c8c2b6"))
		_rock(b, c, 24.0, rock, top)
		_rock(b, hc, 22.0, rock, top)   # the hunting isle, a bridge away
		# a stone bridge between the two
		var a0 := c + Vector3(23.0, -0.05, 0); var a1 := hc + Vector3(-21.0, -0.05, 0)
		var mid := (a0 + a1) * 0.5; var ln := a0.distance_to(a1)
		var bb := BoxShape3D.new(); bb.size = Vector3(ln + 2.0, 0.4, 4.0)
		var tilt := atan2(a1.y - a0.y, a1.x - a0.x)
		var bm := BoxMesh.new(); bm.size = bb.size
		b.mesh(bm, Mats.wall_stone(), Transform3D(Basis(Vector3.BACK, tilt), mid - Vector3(0, 0.2, 0)))
		b.shapes.append([bb, Transform3D(Basis(Vector3.BACK, tilt), mid - Vector3(0, 0.2, 0))])
	# training ring posts on the rock (the valley's version plants them in the terrain)
	var tp := c + Vector3(-10.0, 0, 6.0)
	var cap := Mats.glow(Color("ffb070"), 2.0)
	for k in 10:
		var a := k * TAU / 10.0
		var pp := tp + Vector3(cos(a) * 6.0, 0, sin(a) * 6.0)
		if ground: pp.y = Terrain.h(pp.x, pp.z) - 0.3
		b.box(Vector3(0.45, 1.7, 0.45), pp + Vector3(0, 0.85, 0), Mats.wall_stone(), a, false)
		b.box(Vector3(0.3, 0.18, 0.3), pp + Vector3(0, 1.79, 0), cap, a, false)
	b.light(tp + Vector3(0, 1.6, 0), Color("ffb070"), 1.2, 11.0)
	b.beacon(c + Vector3(-18.0, 0, -12.0), col)
	b.beacon(hc + Vector3(14.0, 0, 12.0), Color("ff5a3a"))
	var halo := [[c + Vector3(-18.0, 7.8, -12.0), col], [hc + Vector3(14.0, 7.8, 12.0), Color("ff5a3a")]]
	b.commit()
	# the qi array (World._array adds its nodes to the world: move them onto the isle)
	var n0 := w.get_child_count()
	var bname := ("%s · %s grounds" % [vista_of(r).n, rd.n]) if ground else "%s Isle" % rd.n
	w._array(c + Vector3(8.0, 0.0, -4.0), 5.0, qi_mult(r), col, bname, r)
	var arr: Dictionary = w.arrays[-1]
	for i in range(w.get_child_count() - 1, n0 - 1, -1):
		var ch := w.get_child(i)
		if ch != root: ch.reparent(root)
	var tz := {pos = tp, r = 6.0, mult = body_mult(r), req = r, tire = 1.0 + 0.05 * (r - FIRST), name = "%s Proving Ring" % G.bname(r)}
	w.train_zones.append(tz)
	w.zone_sign(tp + Vector3(0, 4.6, 0), func(): return "%s\nBody training ×%s\nneeds %s" % [tz.name, G.fmt(tz.mult), G.bname(r)], Color("ffc890"), root)
	var sz := {id = "isle%d" % r, lvr = [r * 9, r * 9 + 8], pos = Vector2(hc.x, hc.z), r = 15.0, y = hc.y + 0.3, kinds = kinds(r), max = 8, respawn = 4.0,
		elite = ["tiger", "master"] if r % 2 else ["ember", "frost"], elite_p = 0.12, boss = true}
	if ground: sz.erase("y")   # on the ground: spawn on the terrain
	w.spawn_zones.append(sz)
	# far signs: the realm and the levels, readable from a long way off
	for sgn in [[c + Vector3(0, 12.0, 0), "%s\nqi ×%s · body ×%s" % [bname, G.fmt(qi_mult(r)), G.fmt(body_mult(r))], col],
			[hc + Vector3(0, 11.0, 0), "%s\n%s foes" % ["Hunting ground" if ground else "Hunting isle", G.qname(r)], Color("ffb0a0")]]:
		var lb := Label3D.new(); lb.text = sgn[1]; lb.position = sgn[0]; lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 96; lb.pixel_size = 0.03; lb.modulate = sgn[2]; lb.outline_size = 18; lb.outline_modulate = Color(0, 0, 0, 0.8)
		lb.no_depth_test = false; lb.fixed_size = false; lb.visibility_range_end = 900.0
		root.add_child(lb)
	Glow.add_live(root, halo)
	# a waystone on every cultivation isle
	var ws := Pickup.new(); root.add_child(ws)
	ws.setup_waystone("isle%d" % r, c + Vector3(-4.0, 0.0, -14.0), bname)
	w.pickups.append(ws)
	# an old herb patch on every cultivation isle: the higher the realm, the older the herbs
	var hp := Pickup.new(); root.add_child(hp)
	hp.setup_herb("isleherb%d" % r, c + Vector3(14.0, 0.0, 10.0), G.HERBS.keys()[r % G.HERBS.size()], mini(G.AGES.size() - 1, 2 + (r - FIRST) / 2))
	w.pickups.append(hp)
	live[r] = {root = root, arr = arr, tz = tz, sz = sz, pk = [ws, hp]}
