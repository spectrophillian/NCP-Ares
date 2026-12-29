class_name Domains
extends RefCounted
## The lands behind the five outer sects, each reached by a pass beside its sect's hall. The three path lands are chains of
## seven stops (the first is the hall itself): every stop has a qi array and a training ring, a step stronger than the last
## (see Tiers), and three hunting grounds branch off the way. The lands of the Blood River and the Iron Fang are for hunting.
##
## Here: where everything lies, the land shaped to carry it, and what is found there. What stands on it: DomainLight,
## DomainAbyss, DomainWilds and DomainRivals. Terrain asks `field` and `carve` from many threads: everything they read is
## laid out once, in `survey`. `-- valley_classic` has none of this.

## `ways`: the floors of a land, as lines of [x, z, height, half its width]; between and round them the mountains stand.
## `stops`: x, z, height, the way it looks (towards x, z: where the visitor comes from). `hunts`: x, z, height, foes' realm, id.
const LANDS := {
	righteous = {n = "Vale of Clear Light", col = Color("ffd66e"), tint = Color(1.3, 1.14, 0.72), wash = 0.5,
		stops = [[60, 900, 26.0, 52, 800], [190, 935, 34.0, 60, 900], [300, 1020, 43.0, 190, 935], [235, 1145, 52.0, 300, 1020], [95, 1165, 61.0, 235, 1145], [-50, 1120, 72.0, 95, 1165]],
		names = ["Court of First Vows", "Lamp Orchard", "Mirror Pond", "Golden Ginkgo Terrace", "White Crane Steps", "Sunrise Stele", "The Undying Lantern"],
		hunts = [[-95, 965, 29.0, 4, "Broken Vow Hollow"], [385, 1115, 47.0, 8, "The Unlit Shrine"], [-195, 1140, 66.0, 12, "Ashen Bell Ridge"]],
		ways = [[[2, 745, 22.3, 40], [52, 792, 23.0, 25], [58, 850, 24.5, 27], [60, 900, 26.0, 50], [190, 935, 34.0, 50], [300, 1020, 43.0, 52], [235, 1145, 52.0, 50], [95, 1165, 61.0, 48], [-50, 1120, 71.0, 50]],
			[[60, 900, 26.0, 40], [-95, 965, 29.0, 42]], [[300, 1020, 43.0, 40], [385, 1115, 47.0, 40]], [[-50, 1120, 70.0, 40], [-195, 1140, 66.0, 42]], [[75, 1040, 31.5, 60], [150, 1046, 31.5, 60]]]},
	demonic = {n = "The Drowned Garden", col = Color("c46ef0"), tint = Color(0.72, 0.52, 0.86), wash = 0.72,
		stops = [[-160, -885, 27.0, -135, -790], [-295, -935, 25.0, -160, -885], [-375, -1055, 23.0, -295, -935], [-285, -1165, 21.5, -375, -1055], [-135, -1180, 20.0, -285, -1165], [-150, -1035, 4.0, -135, -1180]],
		names = ["Lotus Terrace", "Whispering Reeds", "Sunken Gate", "Bone Orchid Bed", "Drowned Bell", "Eclipse Altar", "Heart of the Abyss"],
		hunts = [[-10, -905, 28.0, 4, "Weeping Bank"], [-505, -985, 29.0, 8, "Court of the Drowned"], [20, -1140, 24.0, 12, "Black Tide Shelf"]],
		ways = [[[-115, -700, 19.7, 36], [-135, -790, 24.0, 26], [-160, -885, 27.0, 48], [-295, -935, 25.0, 50], [-375, -1055, 23.0, 50], [-285, -1165, 21.5, 48], [-135, -1180, 20.0, 46]],
			[[-160, -885, 27.0, 40], [-10, -905, 28.0, 40]], [[-375, -1055, 23.0, 40], [-505, -985, 29.0, 40]], [[-135, -1180, 20.0, 40], [20, -1140, 24.0, 40]], [[-151, -1035, 16.6, 104], [-149, -1035, 16.6, 104]]]},
	beast = {n = "The Roaring Wilds", col = Color("ff9a40"), tint = Color(1.34, 0.96, 0.58), wash = 0.62,
		stops = [[885, 245, 24.0, 770, 238], [1000, 185, 31.0, 885, 245], [1125, 235, 39.0, 1000, 185], [1165, 360, 46.0, 1125, 235], [1050, 435, 54.0, 1165, 360], [920, 405, 64.0, 1050, 435]],
		names = ["Den Court", "Trampled Ring", "Old Claw Rock", "Howling Hollow", "The Great Ribs", "Ancestor Tree", "Crown of the Beast King"],
		hunts = [[1012, 308, 35.0, 4, "Gnawed Meadow"], [1190, 115, 41.0, 8, "Red Maw Gully"], [930, 545, 58.0, 12, "Hunters' Graves"]],
		ways = [[[680, 215, 16.2, 40], [770, 238, 19.5, 28], [885, 245, 24.0, 52], [1000, 185, 31.0, 50], [1125, 235, 39.0, 50], [1165, 360, 46.0, 50], [1050, 435, 54.0, 50], [920, 405, 63.0, 48]],
			[[1000, 185, 31.0, 36], [1012, 308, 35.0, 44]], [[1125, 235, 39.0, 36], [1190, 115, 41.0, 36]], [[920, 405, 63.0, 36], [930, 545, 58.0, 42]]]},
	blood = {n = "Crimson Headwaters", col = Color("e83c34"), tint = Color(0.98, 0.56, 0.48), wash = 0.72, stops = [], names = [],
		hunts = [[-905, 45, 48.5, 5, "Bleeding Ford"], [-1035, 120, 52.5, 9, "Bone Kiln Bank"], [-1160, 30, 60.0, 13, "Red Spring"], [-1075, -105, 65.0, 17, "Altar of the First Vein"]],
		ways = [[[-742, 128, 19.5, 20], [-790, 134, 29.0, 17], [-850, 122, 44.0, 20], [-905, 45, 48.5, 42], [-1035, 120, 52.5, 50], [-1160, 30, 60.0, 48], [-1075, -105, 65.0, 46]],
			[[-850, 45, 47.4, 14], [-885, 6, 48.4, 14], [-935, -8, 49.8, 16], [-985, 12, 51.8, 20], [-1060, 5, 55.4, 20], [-1120, -22, 59.0, 20], [-1196, -48, 62.6, 18]]]},
	fang = {n = "The Iron Marches", col = Color("d8b888"), tint = Color(0.92, 0.76, 0.6), wash = 0.62, stops = [], names = [],
		hunts = [[905, -150, 24.0, 7, "Broken Palisade"], [1030, -225, 31.0, 11, "Slag Quarry"], [1160, -150, 38.0, 15, "Tusk Stockade"], [1130, -350, 47.0, 19, "The Beast Foundry"]],
		ways = [[[745, -146, 18.5, 20], [800, -149, 20.0, 19], [850, -150, 22.0, 23], [905, -150, 24.0, 46], [1030, -225, 31.0, 50], [1160, -150, 38.0, 48], [1170, -250, 43.0, 32], [1130, -350, 47.0, 46]]]},
}

## The settlement of each land, halfway between two stops: its name, x, z, its ground's height, and where the road to it comes from.
const TOWNS := {
	righteous = ["Hundred Lamps Cloister", 128, 916, 30.4, 60, 900],
	demonic = ["Blackpetal Mere", -228, -906, 25.7, -160, -885],
	beast = ["Packmother's Camp", 942, 222, 26.6, 885, 245],
	blood = ["Redtithe", -970, 88, 51.3, -905, 45],
	fang = ["Kennelforge", 967, -186, 27.6, 905, -150],
}
static func town(k: String) -> Vector3: var t: Array = TOWNS[k]; return Vector3(t[1], t[3], t[2])
static func town_frame(k: String) -> Basis: var t: Array = TOWNS[k]; return Basis(Vector3.UP, atan2(float(t[4] - t[1]), float(t[5] - t[2])))
static func town_at(k: String, x: float, z: float) -> Vector2: var v := town(k) + town_frame(k) * Vector3(x, 0, z); return Vector2(v.x, v.z)

# still water: the vale's lake, and the black ring round the Heart of the Abyss (Landmarks.lakes)
const WATERS := {vale = [Vector2(115, 1045), 29.6, 80.0], abyss = [Vector2(-150, -1035), 15.4, 104.0]}   # middle, level, reach
const PIT := Vector2(-150, -1035)
const PIT_Y := 4.0
const PIT_R := 27.0      # its floor
const RIM_R := 40.0      # the isle's shore, with the rim just inside it
## The red stream: x, z, height of its water. It comes out of the rock in the west and falls behind the Blood River's hall.
const STREAM := [[-1204, -50, 61.4], [-1165, -32, 60.2], [-1120, -22, 57.8], [-1060, 5, 54.2], [-985, 12, 50.8], [-935, -8, 48.8], [-885, 6, 47.4], [-850, 45, 46.4], [-822, 72, 45.8], [-783, 74.6, 45.0]]
const STREAM_W := 3.4    # half its width
const RED_BRIDGE := [Vector2(-1140.4, -16.0), Vector2(-1135.6, -36.0)]   # the one way over it: bank to bank

## Where the two grounds of a stop lie, in its own frame: [qi array x, z, training ring x, z], for stops 2 to 7.
const AT := {
	righteous = [[2, -12, 15, 8], [-13, 0, 13, 0], [-3, -11, -15, 10], [0, -13, -17, 11], [-12, -3, 13, 3], [-13, 4, 13, 4]],
	demonic = [[3, -11, 15, 9], [-13, -13, 17, 7], [-3, -12, -15, 10], [-4, -14, -15, 10], [-12, -8, 14, -9], [0, -10, 0, 13]],
	beast = [[-14, 2, 14, 2], [-12, -10, -14, 13], [0, -2, -18, 13], [-4, -12, -15, 11], [-1, -8, -14, 12], [-12, -8, 13, -8]],
}
## The training rings' names (the qi arrays carry the stop's own, but for the Trampled Ring's).
const RINGS := {
	righteous = ["Orchard Keepers' Ring", "Ring of Bronze Mirrors", "Ginkgo Weights Yard", "Crane Stance Court", "Sundial Ring", "Lantern Bearers' Ring"],
	demonic = ["Reedcutters' Ring", "Gatekeepers' Ring", "Ring of Pale Ribs", "Bell Ringers' Ring", "Umbral Ring", "Ring of the Abyss"],
	beast = ["Trampled Ring", "Claw-Marked Ring", "Ring of Howling Stones", "Rib Breakers' Ring", "Ancestors' Ring", "Ring of the Horned"],
}
static func qi_name(k: String, i: int) -> String: return "Herd Stone" if k == "beast" and i == 2 else stop_name(k, i)
static func ring_name(k: String, i: int) -> String: return RINGS[k][i - 2]
static func qi_at(k: String, i: int) -> Vector2: var q: Array = AT[k][i - 2]; return _at(k, i, q[0], q[1])
static func ring_at(k: String, i: int) -> Vector2: var q: Array = AT[k][i - 2]; return _at(k, i, q[2], q[3])
static func on() -> bool: return World.valley_remake
static func stop(k: String, i: int) -> Vector3: var q: Array = LANDS[k].stops[i - 2]; return Vector3(q[0], q[2], q[1])   # i: 2 to 7
## Where a land's name stands on the map: beside its stops, or amid its hunting grounds.
static func middle(k: String) -> Vector2:
	var box := Rect2(); for q: Array in (LANDS[k].stops if LANDS[k].stops.size() else LANDS[k].hunts): box = box.expand(Vector2(q[0], q[1])) if box.has_area() else Rect2(Vector2(q[0], q[1]), Vector2.ONE * 0.1)
	return box.get_center() if LANDS[k].stops.is_empty() else Vector2(box.get_center().x, box.position.y - 66.0 if k == "beast" else box.end.y + 66.0)
static func stop_name(k: String, i: int) -> String: return LANDS[k].names[i - 1]
## A stop's own frame: +z towards the way in.
static func frame(k: String, i: int) -> Basis: var q: Array = LANDS[k].stops[i - 2]; return Basis(Vector3.UP, atan2(float(q[3] - q[0]), float(q[4] - q[1])))

# ───────────── the land ─────────────
const STEP := 8.0        # the grid of the field, metres
const M := 321           # and its points a side
static var _field := PackedFloat32Array()   # for each point: how far into the mountains it lies (0: the floor's edge, 1: full rock), the floor's height
static var _which := PackedByteArray()      # and the land it belongs to: 1 + its place in LANDS, 0 for none
static var feats := []                      # what is carved into the floors, in order: [z from, z to, kind, ...]
static var _tint: ImageTexture

static func clear() -> void:
	_field.resize(M * M * 2); _which.resize(M * M); _which.fill(0); feats = []; _tint = null
	for i in M * M: _field[i * 2] = 9.0; _field[i * 2 + 1] = 0.0
static func survey() -> void:
	clear()
	if not on(): return
	var wide := FastNoiseLite.new(); wide.seed = 71; wide.frequency = 0.0052; wide.fractal_octaves = 2
	var out := []; out.resize(M)
	var task := WorkerThreadPool.add_group_task(func(iz: int) -> void: out[iz] = _row(iz, wide), M, -1, true, "the lands behind the sects"); WorkerThreadPool.wait_for_group_task_completion(task)
	for iz in M:
		var r: PackedFloat32Array = out[iz][0]; var l: PackedByteArray = out[iz][1]
		for i in r.size(): _field[iz * M * 2 + i] = r[i]
		for i in M: _which[iz * M + i] = l[i]
	for id: String in WATERS:
		var q: Array = WATERS[id]; Landmarks.frames[id] = {p = q[0], ax = Vector2(1, 0), az = Vector2(0, 1), y = q[1], r = 0.0}; Landmarks.lakes.append({kind = id, p = q[0], y = q[1], r = q[2]}); feats.append([q[0].y - q[2] - 26.0, q[0].y + q[2] + 26.0, 1, id, q[0], q[1], q[2] + 26.0])
	var lo := INF; var hi := -INF
	for q: Array in STREAM: lo = minf(lo, q[1]); hi = maxf(hi, q[1])
	feats.append([lo - 16.0, hi + 16.0, 2])
	for k: String in LANDS:
		for q: Array in LANDS[k].stops: if Vector2(q[0], q[1]) != PIT: _flat(Vector2(q[0], q[1]), q[2], 25.0, 44.0)
		for q: Array in LANDS[k].hunts: _flat(Vector2(q[0], q[1]), q[2], 20.0, 40.0)
	for k: String in TOWNS: _flat(Vector2(TOWNS[k][1], TOWNS[k][2]), TOWNS[k][3], 26.0, 42.0)
	_mound(Vector2(TOWNS.demonic[1], TOWNS.demonic[2]), -0.75, 18.5, 21.4)   # the mere under its village
	_mound(_at("righteous", 5, 0.0, -13.0), 6.0, 9.5, 22.0)       # the hill the White Crane Steps climb
	_mound(_at("beast", 4, 0.0, -2.0), -4.6, 8.4, 17.0)           # the Howling Hollow
	feats.append([PIT.y - RIM_R, PIT.y + RIM_R, 4])

static func _at(k: String, i: int, x: float, z: float) -> Vector2: var v := frame(k, i) * Vector3(x, 0, z); var s := stop(k, i); return Vector2(s.x + v.x, s.z + v.z)
static func _flat(c: Vector2, y: float, r0: float, r1: float) -> void: feats.append([c.y - r1, c.y + r1, 0, c, y, r0, r1])
static func _mound(c: Vector2, dh: float, r0: float, r1: float) -> void: feats.append([c.y - r1, c.y + r1, 3, c, dh, r0, r1])

## One row of the field, and whose land it is.
static func _row(iz: int, wide: FastNoiseLite) -> Array:
	var out := PackedFloat32Array(); out.resize(M * 2); var whose := PackedByteArray(); whose.resize(M); var z := iz * STEP - Terrain.HALF; var no := 0
	for i in M: out[i * 2] = 9.0
	for k: String in LANDS:
		no += 1; var legs := []; var x0 := INF; var x1 := -INF
		for w: Array in LANDS[k].ways:
			for i in w.size() - 1:
				var a: Array = w[i]; var b: Array = w[i + 1]
				if minf(a[1], b[1]) - 190.0 > z or maxf(a[1], b[1]) + 190.0 < z: continue
				legs.append([Vector2(a[0], a[1]), Vector2(b[0], b[1]) - Vector2(a[0], a[1]), a[2], b[2], a[3], b[3]]); x0 = minf(x0, minf(a[0], b[0]) - 190.0); x1 = maxf(x1, maxf(a[0], b[0]) + 190.0)
		if legs.is_empty(): continue
		for ix in range(maxi(0, floori((x0 + Terrain.HALF) / STEP)), mini(M - 1, ceili((x1 + Terrain.HALF) / STEP)) + 1):
			var p := Vector2(ix * STEP - Terrain.HALF, z); var best := 9.0; var sum := 0.0; var tot := 0.0
			for l: Array in legs:
				var ab: Vector2 = l[1]; var t := clampf((p - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0); var w := lerpf(l[4], l[5], t)
				var d := (p.distance_to(l[0] + ab * t) - w) / (34.0 + w * 0.9); best = minf(best, d); var g := pow(maxf(d + w / (34.0 + w * 0.9), 0.0) + 0.12, -4.0); sum += lerpf(l[2], l[3], t) * g; tot += g
			if best < 9.0: best += wide.get_noise_2d(p.x, p.y) * 0.42
			if best < out[ix * 2]: out[ix * 2] = best; out[ix * 2 + 1] = sum / tot; whose[ix] = no
	return [out, whose]

## At x, z: how far into the mountains (see _field) and the height of the floor there.
static func field(x: float, z: float) -> Vector2:
	var fx := clampf((x + Terrain.HALF) / STEP, 0.0, M - 1.001); var fz := clampf((z + Terrain.HALF) / STEP, 0.0, M - 1.001); var ix := int(fx); var iz := int(fz); var u := fx - ix; var v := fz - iz; var k := (iz * M + ix) * 2; var q := k + M * 2
	if _field[k] > 4.0 or _field[k + 2] > 4.0 or _field[q] > 4.0 or _field[q + 2] > 4.0: return Vector2(9.0, 0.0)
	return Vector2(lerpf(lerpf(_field[k], _field[k + 2], u), lerpf(_field[q], _field[q + 2], u), v), lerpf(lerpf(_field[k + 1], _field[k + 3], u), lerpf(_field[q + 1], _field[q + 3], u), v))

## Which land lies at x, z ("" for none): its floor, or the slopes that close it in.
static func land_at(x: float, z: float, slope := 0.6) -> String:
	if not on() or field(x, z).x > slope: return ""
	var no := _which[clampi(roundi((z + Terrain.HALF) / STEP), 0, M - 1) * M + clampi(roundi((x + Terrain.HALF) / STEP), 0, M - 1)]; return "" if no == 0 else LANDS.keys()[no - 1]

## Metres to the water's edge, below zero in the water (see Landmarks.shore).
static func shore(kind: String, x: float, z: float) -> float:
	var a := atan2(z, x)
	if kind == "vale":
		var q := Vector2(x / 62.0, z / 34.0); return (q.length() - 1.0 - 0.07 * sin(a * 3.0 + 0.8) - 0.05 * sin(a * 5.0 + 2.0)) * lerpf(34.0, 62.0, absf(cos(a)))
	var r := Vector2(x, z).length(); return maxf(r - 84.0 - 5.0 * sin(a * 3.0 + 1.1) - 3.0 * sin(a * 5.0), RIM_R + 1.4 * sin(a * 9.0) - r)

static func _near(z: float) -> Array: return feats.filter(func(q: Array) -> bool: return z >= q[0] and z <= q[1])
## The height at p after everything that is carved into the lands' floors.
static func carve(p: Vector2, h: float, near: Array) -> float:
	for q: Array in near:
		match q[2]:
			0:
				var d := p.distance_to(q[3])
				if d < q[6]: h = lerpf(q[4], h, smoothstep(q[5], q[6], d))
			1:
				var c: Vector2 = q[4]; if absf(p.x - c.x) > q[6]: continue
				var s := shore(q[3], p.x - c.x, p.y - c.y); var level: float = q[5]
				if s < 0.0: h = level - 0.12 - 3.4 * smoothstep(0.0, 11.0, -s)
				elif s < 24.0: h = lerpf(level + 0.05 + 0.45 * smoothstep(0.0, 3.0, s), h, smoothstep(2.5, 24.0, s))
			2: h = _stream(p, h)
			3:
				var d := p.distance_to(q[3])
				if d < q[6]: h += float(q[4]) * (1.0 - smoothstep(q[5], q[6], d))
			4:   # the pit: a low rim, then straight down
				var d := p.distance_to(PIT); if d > RIM_R - 1.0: continue
				h = lerpf(PIT_Y, WATERS.abyss[1] + 1.5, smoothstep(PIT_R, PIT_R + 4.6, d)); if d > 35.0: h = lerpf(h, WATERS.abyss[1] + 0.3, smoothstep(35.0, RIM_R - 1.0, d))
	return h

## The red stream at p: metres to the middle of its course, and the height of its water there (x is INF far from it).
static func stream_at(p: Vector2) -> Vector2:
	if p.x > -776.0 or p.x < -1222.0 or p.y < -75.0 or p.y > 100.0 or not on(): return Vector2(INF, 0.0)
	var best := INF; var y := 0.0
	for i in STREAM.size() - 1:
		var a := Vector2(STREAM[i][0], STREAM[i][1]); var ab := Vector2(STREAM[i + 1][0], STREAM[i + 1][1]) - a; var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0); var d := p.distance_to(a + ab * t)
		if d < best: best = d; y = lerpf(STREAM[i][2], STREAM[i + 1][2], t)
	if p.x > -783.0: best = maxf(best, (p.x + 783.0) * 3.0)   # it ends at the lip of the fall
	return Vector2(best, y)
static func _stream(p: Vector2, h: float) -> float:
	var q := stream_at(p)
	if q.x > STREAM_W + 13.0: return h
	if q.x < STREAM_W: return q.y - 0.1 - 0.8 * (1.0 - q.x * q.x / (STREAM_W * STREAM_W))
	return lerpf(q.y + 0.25, h, smoothstep(STREAM_W, STREAM_W + 13.0, q.x))
## How much of the ground at p is gravel: the bed and banks of the red stream.
static func strand(p: Vector2) -> float: return 1.0 - smoothstep(STREAM_W + 0.4, STREAM_W + 3.0, stream_at(p).x)

## The cliff behind the Blood River's hall, over which its stream falls (q: in the sect's own frame, y0: the court's height).
static func fall_cliff(q: Vector2, h: float, y0: float) -> float:
	if q.y > -34.0 or q.y < -64.0 or absf(q.x) > 40.0: return h
	return lerpf(h, y0 + 25.7 * smoothstep(38.0, 48.0, -q.y), (1.0 - smoothstep(9.0, 36.0, absf(q.x))) * (1.0 - smoothstep(50.0, 64.0, -q.y)))

## The colour of the lands' ground, for the terrain and the grass: a how much of it, rgb the colour times a (halved).
static func tint() -> ImageTexture:
	if _tint: return _tint
	var data := PackedByteArray(); data.resize(M * M * 4); var lands := LANDS.values()
	for i in M * M:
		var d := _field[i * 2]; if _which[i] == 0 or d > 1.3: continue
		var c: Color = lands[_which[i] - 1].tint; var a: float = lands[_which[i] - 1].wash * (1.0 - smoothstep(0.1, 1.3, d)) * smoothstep(720.0, 800.0, Vector2(i % M, i / M).distance_to(Vector2.ONE * (M - 1) * 0.5) * STEP)
		data[i * 4] = int(c.r * 127.5 * a); data[i * 4 + 1] = int(c.g * 127.5 * a); data[i * 4 + 2] = int(c.b * 127.5 * a); data[i * 4 + 3] = int(255.0 * a)
	_tint = ImageTexture.create_from_image(Image.create_from_data(M, M, false, Image.FORMAT_RGBA8, data)); return _tint
