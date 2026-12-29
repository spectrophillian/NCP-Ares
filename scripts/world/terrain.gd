class_name Terrain
extends Node3D
## Heightfield valley: generation, height queries, render chunks, collision and the splat map.

const SIZE := 2560.0
const RES := 2.0
const N := 1281          # SIZE / RES + 1
const HALF := 1280.0
const WATER := 0.0

# Landmarks (x, z). Everything else in the world is placed relative to these.
const SECT := Vector2(0, -175)          # plateau centre
const SECT_H := 38.0
const SECT_R := Vector2(105, 80)        # plateau half-extents (ellipse)
const SECT_WALL_IN := Vector2(6, 6)    # the compound wall runs this far inside the plateau edge
const STAIR_TOP := Vector2(0, -98)
const STAIR_BOT := Vector2(0, -38)
const CAMP := Vector2(-205, 105)
const CAMP_H := 14.0
const SHRINE := Vector2(205, 150)
const SHRINE_H := 3.0
const FOREST := Vector2(210, -40)
const SUMMIT := Vector2(30, 330)
const SUMMIT_H := 78.0
# the Frost Pass: a broad flat shelf on the summit's north-east flank, with graded stairways up from the valley
# and on up to the summit gate (ramps: [from, to, height from, height to, half width])
const FROST := Vector2(70, 282)
const FROST_R := Vector2(48, 28)
const FROST_H := 60.0
const FROST_RAMPS := [[Vector2(112, 210), Vector2(80, 238), 12.0, 37.0, 4.6], [Vector2(80, 238), Vector2(52, 266), 37.0, 60.0, 4.6],
	[Vector2(92, 292), Vector2(66, 333), 60.0, 78.0, 4.6]]
const BRIDGE := Vector2(0, -6)
const RIVER_END := 812.0   # how far out (x, both ways) the river can be seen; there it leaves and enters the mountains

# The outer lands: a ring beyond the valley's mountain wall (r ~580-790), reached through four passes,
# closed by an outer wall. Settlements and two rival sects live out there. Behind the five sects of the outer lands
# a pass leads on through that wall to a land of their own (see Domains).
const PASSES := [Vector2(-0.8, -0.6), Vector2(0.6, -0.8), Vector2(-0.75, 0.66), Vector2(0.72, 0.69)]
const SECT_HOMES := {
	azure = {n = "Azure Cloud Sect", pos = Vector2(0, -175), path = "righteous"},
	blood = {n = "Blood River Sect", pos = Vector2(-735, 70), path = "demonic"},
	fang = {n = "Iron Fang Hall", pos = Vector2(735, -90), path = "beast"},
}
const RIVAL_R := 46.0    # flattened ground of a rival sect's compound
# halls of the three paths in the outer lands: friendly to those who walk that path
const PATH_HALLS := {
	righteous = {n = "Hall of Radiant Virtue", pos = Vector2(0, 722), robe = Color("e8e4d8"), trim = Color("3a6a9a"), fire = Color("fff0b0")},
	demonic = {n = "Abyssal Lotus Pavilion", pos = Vector2(-115, -655), robe = Color("2a0c1a"), trim = Color("9a1a3a"), fire = Color("c040ff")},
	beast = {n = "Wildroar Den", pos = Vector2(645, 210), robe = Color("6a4a22"), trim = Color("c07a2a"), fire = Color("ff9a30")},
}
## Where the halls lay when the settlements and landmarks were laid out by chance. Those draws keep using these, or moving
## a hall would shuffle everything else in the outer lands.
const DRAWN_HALLS := [Vector2(0, 665), Vector2(-115, -655), Vector2(645, 210)]
const TOWN_R := 30.0     # flattened ground of a settlement
## Settlements: four at the passes' mouths, two more scattered by a fixed seed. Filled by settlements().
static var towns: Array = []

static func settlements() -> Array:
	if not towns.is_empty(): return towns
	var rng := RandomNumberGenerator.new(); rng.seed = 4242
	var named := [["Willow Ford", "village"], ["Red Lantern Market", "market"], ["Ashen Hamlet", "village"], ["Fangroot", "village"]]
	for i in 4:
		var d: Vector2 = PASSES[i].normalized()
		var p := d.rotated(rng.randf_range(-0.06, 0.06)) * rng.randf_range(660.0, 700.0)
		towns.append({id = "town%d" % i, n = named[i][0], kind = named[i][1], pos = p, r = LanternTown.R if named[i][1] == "market" and World.valley_remake else TOWN_R})
	var extra := [["Misty Hollow", "hamlet"], ["Pine Crossing", "hamlet"]]
	var placed := 0
	var tries := 0
	while placed < 2 and tries < 400:
		tries += 1
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(640.0, 720.0)
		var ok := true
		for t in towns: if p.distance_to(t.pos) < 260.0: ok = false
		for k in SECT_HOMES: if p.distance_to(SECT_HOMES[k].pos) < 200.0: ok = false
		for c: Vector2 in DRAWN_HALLS: if p.distance_to(c) < 220.0: ok = false
		if absf(p.y - river_z(p.x)) < 50.0: ok = false
		if not ok: continue
		towns.append({id = "town%d" % (4 + placed), n = extra[placed][0], kind = extra[placed][1], pos = p, r = TOWN_R})
		placed += 1
	return towns

## Base ground height of the outer lands at a point (no walls or river): used to flatten sites.
static var _rows: Array = []
static func _height_row(iz: int, n1: FastNoiseLite, n2: FastNoiseLite, n3: FastNoiseLite) -> void:
	var row := PackedFloat32Array(); row.resize(N)
	var z := iz * RES - HALF
	# what this row can reach, picked out once instead of for every point of it
	var sites := _sites.filter(func(q: Array) -> bool: return absf(z - q[0].y) < q[1] * 1.6); var levels := Grounds.levels.filter(func(q: Array) -> bool: return absf(z - q[0].y) < q[1] * 1.7); var feats := Domains._near(z)
	for ix in N: row[ix] = _raw(ix * RES - HALF, z, n1, n2, n3, sites, levels, feats)
	_rows[iz] = row

static func _site_h(c: Vector2, n1: FastNoiseLite, n2: FastNoiseLite) -> float:
	return maxf(3.0, 4.0 + (n1.get_noise_2d(c.x, c.y) * 0.5 + 0.5) * 16.0 + n2.get_noise_2d(c.x, c.y) * 3.0 + 6.0)

## The level ground of the settlements, sects and sights: [middle, radius, height, where the ground begins to give way (radii)].
static var _sites := []
static func _lay_sites(n1: FastNoiseLite, n2: FastNoiseLite) -> void:
	_sites = []
	for t in settlements(): _sites.append([t.pos, t.r, _site_h(t.pos, n1, n2), 0.75])
	for k in ["blood", "fang"]: _sites.append([SECT_HOMES[k].pos, RIVAL_R, _site_h(SECT_HOMES[k].pos, n1, n2) + 2.0, 0.8])
	for k in PATH_HALLS: _sites.append([PATH_HALLS[k].pos, RIVAL_R, _site_h(PATH_HALLS[k].pos, n1, n2) + 2.0, 0.8])
	for v in Vistas.list(): _sites.append([v.pos, Vistas.R, _site_h(v.pos, n1, n2) + 1.0, 0.8])

static var heights := PackedFloat32Array()
static var splat := Image.new()
static var paths: Array = []   # Array of PackedVector2Array polylines
static var _path_mask := PackedFloat32Array()
static var _path_cells := PackedInt32Array()   # the points a road touches

static func river_z(x: float) -> float:
	return -6.0 + 22.0 * sin(x / 95.0) + 8.0 * sin(x / 37.0 + 1.3)

static func _ell(p: Vector2, c: Vector2, r: Vector2) -> float:
	var d := (p - c) / r
	return d.length()

static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

## Raw procedural height before paths are pressed in. The lists may be cut down to what can reach the point.
static func _raw(x: float, z: float, n1: FastNoiseLite, n2: FastNoiseLite, n3: FastNoiseLite, sites: Array = _sites, levels: Array = Grounds.levels, feats: Array = Domains.feats) -> float:
	var p := Vector2(x, z)
	var r := p.length()
	var hills := (n1.get_noise_2d(x, z) * 0.5 + 0.5) * 16.0 + n2.get_noise_2d(x, z) * 3.0
	var h := 4.0 + hills
	# mountain wall around the valley (unchanged inside), falling away again to the outer lands, cut by four passes
	var rn := r + n1.get_noise_2d(x * 0.5, z * 0.5) * 60.0
	var wall := _ss(300.0, 470.0, rn) * (1.0 - _ss(500.0, 590.0, rn))
	if r > 250.0 and r < 640.0:
		var dir := p / maxf(r, 0.001)
		var pk := 0.0
		for pd: Vector2 in PASSES:
			pk = maxf(pk, 1.0 - _ss(0.05, 0.13, absf(dir.angle_to(pd.normalized()))))
		wall *= 1.0 - 0.9 * pk * _ss(260.0, 330.0, r)
	h += _ss(500.0, 600.0, r) * 6.0                       # the outer lands sit a little higher
	if not World.valley_remake: var ridged := 1.0 - absf(n3.get_noise_2d(x, z)); h += wall * (70.0 + ridged * ridged * 110.0) + _ss(770.0, 880.0, rn) * (90.0 + ridged * ridged * 150.0)
	elif wall > 0.0: h += Massif.rise(p, wall, 52.0, 176.0)
	if World.valley_remake and r > 640.0:
		var edge := maxf(absf(x), absf(z)); var spur := Massif.spur(p) if r < 1000.0 else 0.0
		var outer := maxf(_ss(752.0, 884.0, rn + spur), _ss(842.0, 878.0, edge))   # closed all the way round, whatever the noise says
		var land := Domains.field(x, z)   # but for the passes behind the sects, and the lands they lead to
		if land.x < 1.6:
			var rock := maxf(_ss(0.0, 1.0, land.x + (spur if r < 1000.0 else Massif.spur(p)) * 0.004), _ss(HALF - 54.0, HALF - 18.0, edge + (clampf(Massif.spur(p) * 0.5, -14.0, 20.0) if edge > HALF - 80.0 else 0.0))); outer *= rock
			h = lerpf(h, land.y + (hills - 8.0) * 0.35, (1.0 - rock) * _ss(725.0, 790.0, r))
		if outer > 0.0: h += Massif.rise(p, outer, 84.0, 214.0)
	# river channel
	var dz := absf(z - river_z(x))
	var bank := _ss(7.0, 30.0, dz)
	if not World.valley_remake: h = lerpf(-2.6, h * (0.35 + 0.65 * _ss(20.0, 90.0, dz)), bank)
	else:   # the river comes out of the western mountains and goes into the eastern ones: beyond RIVER_END there is only rock
		var shut := _ss(RIVER_END, RIVER_END + 9.0, absf(x))
		var gorge := maxf(shut, _ss(20.0, 90.0, dz)); h = lerpf(-2.6, h * (0.35 + 0.65 * gorge), maxf(bank, shut))
	# sect plateau: level ground for the walled compound, with rough cliffs
	var e := _ell(p, SECT, SECT_R)
	var cliff := _ss(1.0, 1.32 + n2.get_noise_2d(x * 2.0, z * 2.0) * 0.12, e)
	h = lerpf(SECT_H, h, cliff)
	if e > 1.0 and e < 1.5: h -= sin((e - 1.0) / 0.5 * PI) * 6.0 * (0.5 + 0.5 * n3.get_noise_2d(x * 3.0, z * 3.0))
	# camp ridge, sunken shrine bowl, summit mesa
	var ec := _ell(p, CAMP, Vector2(48, 40))
	h = lerpf(CAMP_H, h, _ss(0.75, 1.5, ec))
	var es := _ell(p, SHRINE, Vector2(42, 42))
	h = lerpf(SHRINE_H, h + 8.0 * (1.0 - _ss(1.0, 2.2, es)), _ss(0.8, 1.25, es))
	var em := _ell(p, SUMMIT, Vector2(42, 42))
	var lift := SUMMIT_H * (1.0 - _ss(1.0, 3.2, em))
	if lift > 0.0: h = maxf(h, lift)   # only near the summit; a bare maxf() flattened the river bed to 0
	var ef := _ell(p, FROST, FROST_R)   # the Frost Pass shelf, cut into the summit's flank (the summit top stays above)
	h = lerpf(FROST_H, h, _ss(0.88, 1.35, ef))
	h = lerpf(SUMMIT_H, h, _ss(0.85, 1.05, em))
	for rp in FROST_RAMPS:   # stairways: cut and filled to an even grade
		var a: Vector2 = rp[0]; var b: Vector2 = rp[1]
		var ab := b - a; var tq := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var dl := p.distance_to(a + ab * tq)
		if dl < rp[4] + 7.0: h = lerpf(lerpf(rp[2], rp[3], tq), h, _ss(rp[4], rp[4] + 7.0, dl))
	# level ground for the settlements and the rival sects' compounds
	if r > 560.0:
		for q: Array in sites:
			var e2: float = p.distance_to(q[0]) / q[1]
			if e2 < 1.6: h = lerpf(q[2], h, _ss(q[3], 1.5, e2))
		if r < 1060.0: h = Landmarks.shape(p, h, n2, n3)   # the great sights and the outer sects carve their own land
		if not feats.is_empty(): h = Domains.carve(p, h, feats)
	elif r > 380.0 and Landmarks.frames.has("wall"):   # (the Long Wall alone reaches in as far as the inner range)
		var fw: Dictionary = Landmarks.frames.wall; if absf(p.x - fw.p.x) < fw.r and absf(p.y - fw.p.y) < fw.r: h = LongWall.shape(Landmarks.local(fw, p), h, fw.y)
	for q: Array in levels:   # and for the training and cultivation grounds that lie on open slopes
		var e6: float = p.distance_to(q[0]) / q[1]
		if e6 < 1.7: h = lerpf(q[2], h, _ss(1.0, 1.7, e6))
	return h

static func build_paths() -> void:
	var road := func(pts: Array) -> PackedVector2Array:
		var a := PackedVector2Array()
		for q in pts: a.append(q)
		return a
	if World.valley_remake:   # laid out by tools/plan_roads.py: one ring, a road through every pass, a way to every place
		paths = []
		for l: Array in Roads.LINES:
			var a := PackedVector2Array(); for i in range(0, l.size(), 2): a.append(Vector2(l[i], l[i + 1]))
			paths.append(a)
		return
	paths = [
		road.call([STAIR_BOT, Vector2(0, BRIDGE.y - 12), Vector2(0, BRIDGE.y + 12), Vector2(4, 40), Vector2(0, 70)]),
		road.call([Vector2(0, 70), Vector2(-60, 82), Vector2(-120, 98), Vector2(-165, 104), CAMP]),
		road.call([Vector2(0, 70), Vector2(60, 60), Vector2(120, 30), Vector2(170, 10), Vector2(240, -20)]),
		road.call([Vector2(120, 30), Vector2(150, 80), Vector2(172, 125), SHRINE]),
		road.call([Vector2(0, 70), Vector2(10, 140), Vector2(20, 200), Vector2(70, 206), Vector2(112, 210), Vector2(80, 238), Vector2(52, 266), Vector2(70, 284), Vector2(92, 292), Vector2(66, 333), SUMMIT]),
	]
	# out through the passes to the settlements
	var tw := settlements()
	paths.append(road.call([Vector2(-60, 82), Vector2(-150, -10), Vector2(-250, -150), PASSES[0] * 400.0, PASSES[0] * 520.0, tw[0].pos]))
	paths.append(road.call([Vector2(240, -20), Vector2(300, -150), PASSES[1] * 400.0, PASSES[1] * 520.0, tw[1].pos]))
	paths.append(road.call([CAMP, Vector2(-270, 200), PASSES[2] * 400.0, PASSES[2] * 520.0, tw[2].pos]))
	paths.append(road.call([SHRINE, Vector2(270, 240), PASSES[3] * 400.0, PASSES[3] * 520.0, tw[3].pos]))
	# the ring road around the outer lands, through every settlement and both rival sects
	var stops := []
	for t in tw: stops.append(t.pos)
	for c: Vector2 in [SECT_HOMES.blood.pos, SECT_HOMES.fang.pos] + PATH_HALLS.values().map(func(q): return q.pos):
		stops.append(c)
	stops.sort_custom(func(a, b): return a.angle() < b.angle())
	for i in stops.size():
		var a: Vector2 = stops[i]; var b: Vector2 = stops[(i + 1) % stops.size()]
		var pts := [a]
		var a0 := a.angle(); var a1 := b.angle()
		if a1 < a0: a1 += TAU
		var steps := maxi(1, int((a1 - a0) / 0.12))
		for k in range(1, steps):
			var f := float(k) / steps
			pts.append(Vector2.from_angle(lerpf(a0, a1, f)) * lerpf(a.length(), b.length(), f))
		pts.append(b)
		paths.append(road.call(pts))

static func _stamp_paths() -> void:
	_path_mask.resize(N * N); _path_mask.fill(0.0); _path_cells.clear()
	for poly in paths:
		for i in poly.size() - 1:
			var a: Vector2 = poly[i]; var b: Vector2 = poly[i + 1]
			var steps := int(a.distance_to(b) / 1.0) + 1
			for s in steps + 1:
				var c := a.lerp(b, float(s) / steps)
				var gx := int(round((c.x + HALF) / RES)); var gz := int(round((c.y + HALF) / RES))
				for dz in range(-4, 5):
					for dx in range(-4, 5):
						var ix := gx + dx; var iz := gz + dz
						if ix < 0 or iz < 0 or ix >= N or iz >= N: continue
						var d := Vector2(dx, dz).length() * RES
						var w := 1.0 - _ss(2.2, 7.0, d)
						var k := iz * N + ix
						if w <= _path_mask[k]: continue
						if _path_mask[k] == 0.0: _path_cells.append(k)
						_path_mask[k] = w

static func generate() -> void:
	var n1 := FastNoiseLite.new(); n1.seed = 3; n1.frequency = 0.0045; n1.fractal_octaves = 4
	var n2 := FastNoiseLite.new(); n2.seed = 8; n2.frequency = 0.03; n2.fractal_octaves = 3
	var n3 := FastNoiseLite.new(); n3.seed = 21; n3.frequency = 0.006; n3.fractal_octaves = 5; n3.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	build_paths(); _stamp_paths()
	if World.valley_remake: Massif.setup()
	Vistas.list()   # built here, once: the height rows below read it from many threads at once
	var raw := func(p: Vector2) -> float: return _raw(p.x, p.y, n1, n2, n3)
	Landmarks.frames = {}; Grounds.levels = []; Domains.clear(); _lay_sites(n1, n2)
	Landmarks.survey(raw); Domains.survey(); Grounds.survey(raw)
	# rows on worker threads: each writes its own row array, joined afterwards
	_rows.resize(N)
	var task := WorkerThreadPool.add_group_task(Terrain._height_row.bind(n1, n2, n3), N, -1, true, "terrain heights")
	WorkerThreadPool.wait_for_group_task_completion(task)
	heights = PackedFloat32Array()
	for r: PackedFloat32Array in _rows: heights.append_array(r)
	_rows.clear()
	# press roads in: smooth along the road by averaging a neighbourhood, weighted by the mask
	var src := heights.duplicate()
	for k in _path_cells:
		var s := 0.0
		for d in range(-3, 4): s += src[k + d * N] + src[k + d]
		heights[k] = lerpf(src[k], s / 14.0 - 0.08, _path_mask[k])
	_stairs()
	_bake_splat(n2)

## A straight ramp up to the sect for the great stairway.
static func _stairs() -> void:
	for iz in range(ceili((STAIR_TOP.y - 8.0 + HALF) / RES), floori((STAIR_BOT.y + 6.0 + HALF) / RES) + 1):
		var z := iz * RES - HALF
		for ix in range(floori((HALF - 11.0) / RES), ceili((HALF + 11.0) / RES) + 1):
			var x := ix * RES - HALF
			var w := 1.0 - _ss(6.0, 11.0, absf(x))
			if w <= 0.0: continue
			var t := clampf((z - STAIR_BOT.y) / (STAIR_TOP.y - STAIR_BOT.y), 0.0, 1.0)
			var hb := h_at_grid(ix, int(round((STAIR_BOT.y + 6.0 + HALF) / RES)))
			var target := lerpf(hb, SECT_H, t)
			var k := iz * N + ix
			heights[k] = lerpf(heights[k], target, w)
			# sink the ground under the stone steps so it never pokes through them
			if absf(x) < 5.0:
				heights[k] -= 1.3 * _ss(0.0, 0.06, t) * (1.0 - _ss(0.94, 1.0, t))

static func h_at_grid(ix: int, iz: int) -> float:
	return heights[clampi(iz, 0, N - 1) * N + clampi(ix, 0, N - 1)]

## Bilinear height at world x, z.
static func h(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / RES, 0.0, N - 1.001); var fz := clampf((z + HALF) / RES, 0.0, N - 1.001)
	var ix := int(fx); var iz := int(fz); var u := fx - ix; var v := fz - iz
	var k := iz * N + ix
	return lerpf(lerpf(heights[k], heights[k + 1], u), lerpf(heights[k + N], heights[k + N + 1], u), v)

## The water's level at x, z: a lake's where one lies, the river's everywhere else.
static func water(x: float, z: float) -> float:
	for q in Landmarks.lakes:
		if absf(x - q.p.x) > q.r or absf(z - q.p.y) > q.r: continue
		var l := Landmarks.local(Landmarks.frames[q.kind], Vector2(x, z))
		if Landmarks.shore(q.kind, l.x, l.y) < 0.5: return q.y
	if x < -776.0:
		var s := Domains.stream_at(Vector2(x, z))
		if s.x < Domains.STREAM_W: return s.y
	return WATER

static func normal(x: float, z: float) -> Vector3:
	return Vector3(h(x - 1, z) - h(x + 1, z), 2.0, h(x, z - 1) - h(x, z + 1)).normalized()

static func path_at(x: float, z: float) -> float:
	var ix := clampi(int(round((x + HALF) / RES)), 0, N - 1); var iz := clampi(int(round((z + HALF) / RES)), 0, N - 1)
	return _path_mask[iz * N + ix]

## The same without the steps of its grid: what must keep off a road exactly.
static func road(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / RES, 0.0, N - 1.001); var fz := clampf((z + HALF) / RES, 0.0, N - 1.001); var ix := int(fx); var iz := int(fz); var u := fx - ix; var k := iz * N + ix
	return lerpf(lerpf(_path_mask[k], _path_mask[k + 1], u), lerpf(_path_mask[k + N], _path_mask[k + N + 1], u), fz - iz)

## Point on the compound wall's ellipse at angle a (a = PI/2 is the front, at the stairs).
static func sect_wall_point(a: float) -> Vector2:
	var r := SECT_R - SECT_WALL_IN
	return SECT + Vector2(cos(a) * r.x, sin(a) * r.y)

static func in_sect(x: float, z: float, margin := 1.0) -> bool:
	return _ell(Vector2(x, z), SECT, SECT_R) < margin

## R = road dirt, G = forest litter, B = paved stone, A = river stones.
static func _bake_splat(n2: FastNoiseLite) -> void:
	_rows.resize(N)
	var task := WorkerThreadPool.add_group_task(Terrain._splat_row.bind(n2), N, -1, true, "terrain splat")
	WorkerThreadPool.wait_for_group_task_completion(task)
	var data := PackedByteArray()
	for r: PackedByteArray in _rows: data.append_array(r)
	_rows.clear()
	splat = Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, data)

static func _splat_row(iz: int, n2: FastNoiseLite) -> void:
	var row := PackedByteArray(); row.resize(N * 4); var z := iz * RES - HALF
	var towns_ := settlements().filter(func(t: Dictionary) -> bool: return absf(z - t.pos.y) < t.r); var courts := []   # what this row crosses
	for k in ["blood", "fang"]: courts.append(SECT_HOMES[k].pos)
	for k in PATH_HALLS: courts.append(PATH_HALLS[k].pos)
	courts = courts.filter(func(c: Vector2) -> bool: return absf(z - c.y) < RIVAL_R)
	for ix in N:
		var x := ix * RES - HALF; var p := Vector2(x, z); var r := p.length(); var road := _path_mask[iz * N + ix]; var hh := heights[iz * N + ix]
		var fn := n2.get_noise_2d(x * 0.4, z * 0.4) * 0.5 + 0.5; var forest := _ss(0.25, 0.65, fn) * 0.5; var river := 1.0 - _ss(0.3, 1.5, hh); var paved := 0.0; var shrine := 0.0
		if r < 560.0:
			forest = maxf(forest, 1.0 - _ss(70.0, 140.0, p.distance_to(FOREST))); shrine = 1.0 - _ss(30.0, 52.0, p.distance_to(SHRINE))
			paved = maxf((1.0 - _ss(5.5, 7.5, absf(x))) * float(z < STAIR_BOT.y + 3.0 and z > STAIR_TOP.y - 4.0), 1.0 - _ss(1.0, 1.05, _ell(p, SECT, SECT_R - SECT_WALL_IN)))
		else:   # beaten earth in the settlements, paving in the rival compounds
			for t in towns_: road = maxf(road, 0.8 * (1.0 - _ss(t.r * 0.55, t.r * 0.95, p.distance_to(t.pos))))
			for c: Vector2 in courts: paved = maxf(paved, 1.0 - _ss(RIVAL_R * 0.7, RIVAL_R * 0.82, p.distance_to(c)))
			if not World.valley_remake: for v in Vistas.list(): paved = maxf(paved, 1.0 - _ss(Vistas.R * 0.75, Vistas.R * 0.9, p.distance_to(v.pos)))
			river = maxf(river, maxf(Landmarks.strand(p), Domains.strand(p))); paved *= 1.0 - river
			if r < 1060.0:
				road = maxf(road, LongWall.trodden(p))
				if Landmarks.barren(p): forest = 0.0; river = maxf(river, 0.62)   # the stone forest: gravel and bare rock
		var col := Color(maxf(road * 0.95, shrine * 0.5 * fn), forest * (1.0 - road), paved, river)
		row[ix * 4] = col.r8; row[ix * 4 + 1] = col.g8; row[ix * 4 + 2] = col.b8; row[ix * 4 + 3] = col.a8
	_rows[iz] = row

# ───────────── node: render chunks + collision ─────────────
const CHUNK := 64  # quads per chunk side → 128 m

## A chunk's points and normals, with the skirt that hangs from its edges (made on worker threads).
static func _chunk(i: int, chunks: int, out: Array) -> void:
	var cx := i % chunks; var cz := i / chunks; var w := CHUNK + 1; var v := PackedVector3Array(); v.resize(w * w + 4 * w); var nn := PackedVector3Array(); nn.resize(w * w + 4 * w); var o := 0
	for iz in range(cz * CHUNK, cz * CHUNK + w):
		var up := maxi(iz - 1, 0) * N; var dn := mini(iz + 1, N - 1) * N; var row := iz * N; var z := iz * RES - HALF
		for ix in range(cx * CHUNK, cx * CHUNK + w):
			v[o] = Vector3(ix * RES - HALF, heights[row + ix], z); nn[o] = Vector3(heights[row + maxi(ix - 1, 0)] - heights[row + mini(ix + 1, N - 1)], 2.0 * RES, heights[up + ix] - heights[dn + ix]).normalized(); o += 1
	for side in 4:
		for k in w:
			var e: int = [k, CHUNK * w + k, k * w, k * w + CHUNK][side]; v[o] = v[e] - Vector3(0, 4.0, 0); nn[o] = nn[e]; o += 1
	out[i] = [v, nn]

func build(mat: Material) -> void:
	var t := Time.get_ticks_msec(); var chunks := (N - 1) / CHUNK; var w := CHUNK + 1
	var parts := []; parts.resize(chunks * chunks)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(Terrain._chunk.bind(chunks, parts), chunks * chunks, -1, true, "terrain chunks"))
	var idx := PackedInt32Array()
	for j in CHUNK:
		for i in CHUNK:
			var a := j * w + i
			# alternate the diagonal for a less striped look
			if (i + j) % 2 == 0: idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
			else: idx.append_array([a, a + w + 1, a + w, a, a + 1, a + w + 1])
	# distant chunks use every 2nd, then every 4th height; a skirt hangs from their edges so no gap shows between levels
	var coarse := {}
	for step: int in [2, 4]:
		var ix2 := PackedInt32Array(); var c2 := CHUNK / step
		for j in c2:
			for i in c2:
				var a := (j * w + i) * step; var r := a + step; var d := a + w * step
				if (i + j) % 2 == 0: ix2.append_array([a, r, d, r, d + step, d])
				else: ix2.append_array([a, d + step, d, a, r, d + step])
		for side in 4:   # skirt vertices follow the grid, one row per side
			for i in c2:
				var e0: int = [i * step, CHUNK * w + i * step, i * step * w, i * step * w + CHUNK][side]
				var e1: int = [(i + 1) * step, CHUNK * w + (i + 1) * step, (i + 1) * step * w, (i + 1) * step * w + CHUNK][side]
				var s0 := w * w + side * w + i * step; var s1 := s0 + step
				ix2.append_array([e0, s0, e1, e1, s0, s1] if side == 0 or side == 3 else [e0, e1, s0, e1, s1, s0])
		coarse[Builder.lod_edge(130.0 if step == 2 else 300.0)] = ix2
	for i in parts.size():
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = parts[i][0]; arr[Mesh.ARRAY_NORMAL] = parts[i][1]; arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], coarse)
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # self-shadowing acnes under vertex lighting
		if not Landmarks.frames.is_empty() and Landmarks.fine(Vector2(i % chunks, i / chunks) * CHUNK * RES - Vector2(HALF, HALF), CHUNK * RES): mi.lod_bias = 6.0   # carved ground: its ledges must not melt in the distance
		mi.visibility_range_end = 1000.0   # past this the fog has swallowed it (scaled by the view-distance option)
		add_child(mi)
	var body := StaticBody3D.new(); body.name = "TerrainBody"; body.collision_layer = 1
	var shape := HeightMapShape3D.new(); shape.map_width = N; shape.map_depth = N; shape.map_data = heights
	var cs := CollisionShape3D.new(); cs.shape = shape; cs.scale = Vector3(RES, 1, RES)
	body.add_child(cs); add_child(body)
	print("terrain meshes in %d ms" % (Time.get_ticks_msec() - t))
