class_name Isles
extends RefCounted
## The Floating Isles: one pair of sky islands for every realm past the valley's own grounds (realm 7 onward,
## all the way up the endless ladder). The first two pairs hang over the valley for good; of the rest only those near
## your realm exist at a time, built as you climb.
## Each realm has a cultivation isle (a qi array and a training ring, both needing that realm) and a hunting isle
## (foes of that realm's fixed levels), with a sign that reads from far off.

const FIRST := 6          # realm index of the first isle (the valley's richest grounds stop around here)
const AHEAD := 2          # build this many realms above yours
const BEHIND := 1         # and keep this many below

const LASTING := [6, 8]   # these two sets never go: landmarks of the valley's sky
const SPAN := 78.0        # from the middle of a cultivation isle to its hunting isle's: some 32 m of open air under the bridge
## Where the sets float (the cultivation isle's middle; the hunting isle lies SPAN to the east), each clear of the
## peaks and of the others. The first two belong to the lasting sets, the rest are taken in turn.
const BERTHS := [Vector3(140, 210, 186), Vector3(138, 210, -78), Vector3(-196, 222, -98), Vector3(-238, 206, 166),
	Vector3(-62, 236, 246), Vector3(-66, 216, -296), Vector3(-330, 230, 26)]

static var live := {}     # realm index -> {root, arr, tz, sz}

## Not every realm floats: every other one (realm 7, 9, 11 ...) has its grounds at a vista in the outer lands.
static func on_ground(r: int) -> bool:
	return r >= FIRST and (r - FIRST) % 2 == 1 and not Vistas.list().is_empty()
static func vista_of(r: int) -> Dictionary:
	var vl: Array = Vistas.list()
	return vl[((r - FIRST) / 2) % vl.size()]
## Where a realm's hunting ground lies: a bridge away from a floating isle, or inland from a vista.
static func hunt_spot(r: int) -> Vector3:
	if not on_ground(r): return spot(r) + Vector3(SPAN, -4.0, 0.0)
	var v := vista_of(r); var inn: Vector2 = -(v.pos as Vector2).normalized()
	var p := Vistas.ground(v) + Vector3(inn.x, 0, inn.y) * 62.0
	return Vector3(p.x, Terrain.h(p.x, p.z), p.z)

## Where a realm's grounds are: at its vista, or floating at one of the BERTHS over the valley.
static func spot(r: int) -> Vector3:
	if on_ground(r): return Vistas.ground(vista_of(r))
	var i := (r - FIRST) / 2
	return BERTHS[i] if i < LASTING.size() else BERTHS[LASTING.size() + (i - LASTING.size()) % (BERTHS.size() - LASTING.size())]

static func qi_mult(r: int) -> float:
	return 80.0 * pow(2.2, mini(r, 12) - 5) * pow(1.1, maxi(0, r - 12))
static func body_mult(r: int) -> float:
	return 6.0 * pow(1.9, mini(r, 12) - 2) * pow(1.08, maxi(0, r - 12))
static func kinds(r: int) -> Array:
	var pools := [["demon", "blood", "assassin"], ["frostfox", "icewraith", "demon"], ["riverblade", "blood", "rogue"], ["fang", "bandit", "assassin"], ["icewraith", "blood", "assassin"]]
	return pools[r % pools.size()]

static func clear() -> void:
	live = {}

## Called every second: build the isles in the window around your realm, drop the rest. An isle takes a few
## dozen milliseconds to build, so only `budget` are built per call, nearest to you first.
static func update(w: World, budget := 1) -> void:
	var top := maxi(G.realm(), G.brealm())
	var lo := maxi(FIRST, top - BEHIND); var hi := mini(G.NREALMS - 1, maxi(FIRST + AHEAD, top + AHEAD))
	for r in live.keys():
		if (r < lo or r > hi) and not r in LASTING: _drop(w, r)
	var want := (LASTING.filter(func(r): return r < lo or r > hi) + range(lo, hi + 1)).filter(func(r): return not live.has(r))
	var at: Vector3 = Main.I.player.global_position if Main.I and Main.I.player else Vector3.ZERO
	want.sort_custom(func(a, b): return spot(a).distance_to(at) < spot(b).distance_to(at))
	for r in want.slice(0, budget): _build(w, r)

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

## A floating rock: a paved top on a jagged, tapering underside, every part of it solid (bug: you could fly up
## through the bottoms). Boulders ring the rim and smaller crags and shards hang beneath.
static func _rock(b: Builder, c: Vector3, rad: float, rock: Material, top: Material, seed := 0) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	b.cyl(rad, rad * 0.92, 2.0, c + Vector3(0, -1.0, 0), top, 28, true)
	b.cyl(rad * 0.92, rad * 0.55, rad * 0.45, c + Vector3(0, -2.0 - rad * 0.225, 0), rock, 14, true)
	b.cyl(rad * 0.55, 0.6, rad * 0.6, c + Vector3(0, -2.0 - rad * 0.45 - rad * 0.3, 0), rock, 10, true)
	for k in 5:   # lesser crags under the edge, each its own tapering spur
		var a := k * TAU / 5.0 + rng.randf_range(-0.4, 0.4)
		var d := rad * rng.randf_range(0.45, 0.7); var rr := rad * rng.randf_range(0.22, 0.32); var hh := rad * rng.randf_range(0.5, 0.9)
		b.cyl(rr, 0.4, hh, c + Vector3(cos(a) * d, -2.0 - hh * 0.5, sin(a) * d), rock, 8, true)
	for k in 14:   # boulders on the rim
		var a := k * TAU / 14.0 + rng.randf_range(-0.1, 0.1)
		Vistas._ell(b, c + Vector3(cos(a) * rad * 0.97, -0.2, sin(a) * rad * 0.97), Basis(Vector3.UP, -a), Vector3(rng.randf_range(1.2, 2.2), rng.randf_range(0.8, 1.4), rng.randf_range(1.0, 1.8)), rock)
	for k in 4:   # loose shards drifting under it
		var a := rng.randf() * TAU; var d := rad * rng.randf_range(0.6, 1.2)
		b.cyl(rng.randf_range(0.8, 1.6), 0.2, rng.randf_range(2.0, 4.0), c + Vector3(cos(a) * d, -rad * rng.randf_range(0.5, 1.1), sin(a) * d), rock, 6, false)

## The cultivation isle's buildings: a meditation hall, a pavilion, pines, lanterns, rim posts and a gate at the
## bridge. Kept clear of the array (+8, -4) and the training ring (-10, +6).
static func _dress_cult(w: World, b: Builder, c: Vector3, col: Color) -> void:
	b.hall(c + Vector3(-5.0, 0.0, -15.5), 0.0, 4.5, 3.0, 4.2, 1, false, true)
	b.pavilion(c + Vector3(3.0, 0.0, 15.0), 3.0, 3.0)
	b.paifang(c + Vector3(17.0, 0.0, 0.0), PI * 0.5, 12.0, 6.5, false)   # wide enough that the middle bay passes the bridge path
	for k in 24:   # low posts on the rim, open where the bridge leaves
		var a := k * TAU / 24.0
		if absf(angle_difference(a, 0.0)) < 0.3: continue
		var pp := c + Vector3(cos(a) * 22.6, 0.0, sin(a) * 22.6)
		b.box(Vector3(0.4, 1.0, 0.4), pp + Vector3(0, 0.5, 0), Mats.wall_stone(), -a, true)
		if k % 4 == 1: b.lantern_post(pp + Vector3(-cos(a), 0, -sin(a)) * 1.2)
	b.brazier(c + Vector3(14.0, 0.0, -14.0), col)
	if w.flora:
		for tp: Vector3 in [Vector3(-17.0, 0.0, 12.0), Vector3(15.0, 0.0, 13.0), Vector3(-17.0, 0.0, -6.0)]:
			var tr := w.flora.tree("pine", c + tp, 0.55)
			if tr: tr.reparent(b.root)   # goes when the isle goes

## The hunting isle: a ruined outpost, broken walls and braziers round an open killing floor.
static func _dress_hunt(b: Builder, hc: Vector3, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	for k in 7:
		var a0 := k * TAU / 7.0 + 0.3; var a1 := a0 + rng.randf_range(0.35, 0.6)
		if absf(angle_difference((a0 + a1) * 0.5, PI)) < 0.5: continue   # the bridge comes in from the west
		b.wall(hc + Vector3(cos(a0), 0, sin(a0)) * 18.0, hc + Vector3(cos(a1), 0, sin(a1)) * 18.0, rng.randf_range(1.6, 3.0))
	for k in 5:
		var a := k * TAU / 5.0 + 0.6
		var pp := hc + Vector3(cos(a), 0, sin(a)) * rng.randf_range(10.0, 15.0)
		b.box(Vector3(1.0, rng.randf_range(2.0, 4.5), 1.0), pp + Vector3(0, 1.2, 0), Mats.wall_stone(), a, true, 0.0, rng.randf_range(-0.25, 0.25))   # broken pillars
	for k in 3:
		var a := k * TAU / 3.0 + 1.0
		b.brazier(hc + Vector3(cos(a), 0, sin(a)) * 19.5, Color("ff6a3a"))

static func _build(w: World, r: int) -> void:
	var c := spot(r)
	var rd: Dictionary = G.realm_data(r)
	var col: Color = rd.aura
	var root := Node3D.new(); root.name = "Isle%d" % r; w.add_child(root)
	var remake := World.valley_remake
	var b: Builder = SiteKit.new(root, "Rock") if remake else Builder.new(root, "Rock")
	var fine: SiteKit = null
	if remake:
		fine = SiteKit.new(root, "Detail"); fine.far = 170.0; fine.live = true; (b as SiteKit).live = true
		if not on_ground(r): fine.recolor = SkyIsle.dress(col); (b as SiteKit).recolor = fine.recolor
	var ground := on_ground(r)
	var hc := hunt_spot(r)
	if not ground and remake:
		SkyIsle.rock(b, c, 24.0, SkyIsle.turf(), col, r * 2)
		SkyIsle.rock(b, hc, 22.0, SiteKit.tone("stony_dirt_path", 3.0, Color(1.15, 1.1, 1.06), "skydirt", 0.6, 0.0), Color("ff7a4a"), r * 2 + 1)
		SkyIsle.span(b, fine, c + Vector3(21.5, 0.02, 0), hc + Vector3(-19.5, 0.02, 0), col, r)   # flush with both tops: there is no step-up
		SkyIsle.cult(w, b, fine, c, col)
		SkyIsle.hunt(b, fine, hc, col, r)
	elif not ground:
		var rock := Mats.pbr("cliff_side", 2.0, Color("9a948a")); var top := Mats.pbr("monastery_stone_floor", 3.0, Color("c8c2b6"))
		_rock(b, c, 24.0, rock, top, r * 2)
		_rock(b, hc, 22.0, rock, top, r * 2 + 1)   # the hunting isle, a bridge away
		# an arched stone bridge with railings between the two, landing on each paved top
		b.bridge(c + Vector3(21.5, 0.02, 0), hc + Vector3(-19.5, 0.02, 0), 4.6, 2.6)   # flush with both tops: there is no step-up
		_dress_cult(w, b, c, col)
		_dress_hunt(b, hc, r)
	# training ring posts on the rock (the valley's version plants them in the terrain)
	var tp := c + Vector3(-10.0, 0, 6.0)
	var cap := Mats.glow(Color("ffb070"), 2.0)
	for k in 10:
		var a := k * TAU / 10.0
		var pp := tp + Vector3(cos(a) * 6.0, 0, sin(a) * 6.0)
		if ground: pp.y = Terrain.h(pp.x, pp.z) - 0.3
		if remake: SkyIsle.ring_post(b, pp + (Vector3(0, 0.3, 0) if ground else Vector3.ZERO), cap, Grounds.post_stone(vista_of(r).kind) if ground else null); continue
		b.box(Vector3(0.45, 1.7, 0.45), pp + Vector3(0, 0.85, 0), Mats.wall_stone(), a, false)
		b.box(Vector3(0.3, 0.18, 0.3), pp + Vector3(0, 1.79, 0), cap, a, false)
	b.light(tp + Vector3(0, 1.6, 0), Color("ffb070"), 0.98 if remake else 1.2, 11.0)
	if remake:
		(b as SiteKit).beacon_tower(c + Vector3(-18.0, 0, -12.0), col); (b as SiteKit).beacon_tower(hc + Vector3(14.0, 0, 12.0), Color("ff5a3a"))
		fine.commit()
	else:
		b.beacon(c + Vector3(-18.0, 0, -12.0), col)
		b.beacon(hc + Vector3(14.0, 0, 12.0), Color("ff5a3a"))
	var halo := [[c + Vector3(-18.0, 7.8, -12.0), col], [hc + Vector3(14.0, 7.8, 12.0), Color("ff5a3a")]]
	b.commit()
	# the qi array (World._array adds its nodes to the world: move them onto the isle)
	var n0 := w.get_child_count()
	var bname := ("%s · %s grounds" % [vista_of(r).n, rd.n]) if ground else "%s Isle" % rd.n
	w._array(c + Vector3(8.0, 0.0, -4.0), 5.0, qi_mult(r), col, bname, r, Grounds.look("at_" + vista_of(r).kind if ground else "sky"))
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
	if not remake: Glow.add_live(root, halo)
	# a waystone on every cultivation isle
	var ws := Pickup.new(); root.add_child(ws)
	# (the original stands inside the closed hall)
	ws.setup_waystone("isle%d" % r, c + (Vector3(-14.0, 0.0, -6.0) if remake and not ground else Vector3(-4.0, 0.0, -14.0)), bname)
	w.pickups.append(ws)
	# an old herb patch on every cultivation isle: the higher the realm, the older the herbs
	var hp := Pickup.new(); root.add_child(hp)
	hp.setup_herb("isleherb%d" % r, c + Vector3(14.0, 0.0, 10.0), G.HERBS.keys()[r % G.HERBS.size()], mini(G.AGES.size() - 1, 2 + (r - FIRST) / 2))
	w.pickups.append(hp)
	live[r] = {root = root, arr = arr, tz = tz, sz = sz, pk = [ws, hp]}
