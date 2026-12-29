class_name LongWall
extends RefCounted
## The Long Wall: eight hundred metres of it, from the crest of the outer mountains down across the open land and up over the
## inner range, a tower at every bend, and one gate, where the road goes through. Behind the gate lies the garrison that keeps
## it, facing the Blood River Sect. All of it in the place's own frame (see Landmarks): x to the right, +z towards the valley,
## the sect's side at -x.

const TOP := 7.2      # the walk's height over the ground
const HALF := 2.5     # half its width
const GATE := 8       # the bend that is the gate
const END := 5.9      # the slope of the walk ends this far from a tower's middle: a level step leads in
const GATE_YAW := 0.32   # square to the road
## The bends: x, z, the ground's height over the place's own.
const LINE := [[168.0, -262.0, 114.0], [152.0, -212.0, 108.0], [100.0, -175.0, 78.0], [48.0, -158.0, 46.0], [0.0, -136.0, 28.0], [-34.0, -104.0, 6.0], [-46.0, -60.0, 0.0], [-41.0, -4.0, 0.0],
	[-42.5, 53.0, 0.0], [-48.0, 88.0, 0.0], [-78.0, 116.0, 16.0], [-98.0, 150.0, 33.0], [-100.0, 190.0, 52.0], [-76.0, 224.0, 54.0], [-42.0, 232.0, 56.0], [0.0, 236.0, 68.0], [42.0, 226.0, 88.0], [84.0, 216.0, 90.0], [112.0, 196.0, 93.0]]
const YARD := [-46.0, 52.0, -68.0, 68.0]   # level ground for the garrison: x from, to, z from, to

static func shape(q: Vector2, h: float, y0: float) -> float:
	var e := Vector2(maxf(maxf(YARD[0] - q.x, q.x - YARD[1]), 0.0), maxf(maxf(YARD[2] - q.y, q.y - YARD[3]), 0.0)).length()
	if e < 18.0: h = lerpf(y0, h, smoothstep(0.0, 18.0, e))
	var near := 26.0; var g := 0.0   # the crest the wall runs along
	for i in LINE.size() - 1:
		var a: Array = LINE[i]; var z: Array = LINE[i + 1]
		if q.x < minf(a[0], z[0]) - 26.0 or q.x > maxf(a[0], z[0]) + 26.0 or q.y < minf(a[1], z[1]) - 26.0 or q.y > maxf(a[1], z[1]) + 26.0: continue
		var ab := Vector2(z[0] - a[0], z[1] - a[1]); var t := clampf((q - Vector2(a[0], a[1])).dot(ab) / ab.length_squared(), 0.0, 1.0); var d := q.distance_to(Vector2(a[0], a[1]) + ab * t)
		if d < near: near = d; g = lerpf(a[2], z[2], t)
	return lerpf(y0 + g, h, smoothstep(5.5, 26.0, near)) if near < 26.0 else h

## How much of the ground at p the garrison has trodden bare (for the splat map).
static func trodden(p: Vector2) -> float:
	var f: Dictionary = Landmarks.frames.get("wall", {}); if f.is_empty() or absf(p.x - f.p.x) > 100.0 or absf(p.y - f.p.y) > 100.0: return 0.0
	var q := Landmarks.local(f, p); return 0.72 * (1.0 - smoothstep(0.0, 9.0, Vector2(maxf(absf(q.x - 9.0) - 32.0, 0.0), maxf(absf(q.y + 18.0) - 36.0, 0.0)).length()))

static func brick() -> Material: return SiteKit.tone("mossy_stone_wall", 2.6, Color(1.06, 1.0, 0.9), "longwall", 0.6)
static func _foot() -> Material: return SiteKit.tone("mossy_stone_wall", 4.2, Color(0.78, 0.76, 0.7), "longwallfoot", 0.7)
static func _cap() -> Material: return SiteKit.tone("monastery_stone_floor", 3.0, Color(0.92, 0.88, 0.8), "longwallcap", 0.6)

static func at(i: int) -> Vector3: return Vector3(LINE[i][0], LINE[i][2], LINE[i][1])

static func build(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	b.far = 1000.0; d.far = 260.0
	var n := LINE.size()
	for i in n - 1:
		var a := at(i); var z := at(i + 1); var dir := Vector3(z.x - a.x, 0, z.z - a.z).normalized()
		var A := a + dir * (10.4 if i == GATE else END) + Vector3(0, TOP, 0); var Z := z - dir * (10.4 if i + 1 == GATE else END) + Vector3(0, TOP, 0)
		_piece(b, c + B * A, c + B * Z, [0.36, 0.66] if i == 6 else [])
		var yaw := B.get_euler().y + atan2(dir.x, dir.z); var side := Vector3.UP.cross(dir)
		for q: Array in [[i, A - dir * 0.65], [i + 1, Z + dir * 0.65]]:
			if q[0] == GATE: continue
			var o: Vector3 = q[1]; b.box(Vector3(HALF * 2.0 + 0.5, TOP + 5.0, 1.36), c + B * (o - Vector3(0, (TOP + 5.0) * 0.5, 0)), brick(), yaw); b.box(Vector3(HALF * 2.0 - 0.6, 0.06, 1.36), c + B * o, Mats.court_floor(), yaw, false)
			for s: float in [-1.0, 1.0]: b.box(Vector3(0.46, 1.05, 1.4), c + B * (o + side * s * (HALF - 0.2) + Vector3(0, 0.52, 0)), brick(), yaw); b.box(Vector3(0.56, 0.1, 1.4), c + B * (o + side * s * (HALF - 0.2) + Vector3(0, 1.08, 0)), _cap(), yaw, false)
	for i in n:
		if i == GATE: continue
		var before := (at(i) - at(maxi(i - 1, 0))); var after := (at(mini(i + 1, n - 1)) - at(i)); before.y = 0; after.y = 0
		var dir := (before.normalized() + after.normalized()).normalized(); _tower(b, d, c + B * at(i), B * Basis(Vector3.UP, atan2(dir.x, dir.z)), i, i > 0, i < n - 1)
	_pass(b, d, c + B * at(GATE), B * Basis(Vector3.UP, GATE_YAW))
	_garrison(w, b, d, c, B)
	var keep := []
	for i in n - 1:
		var a := at(i); var z := at(i + 1); var k := ceili(Vector2(a.x, a.z).distance_to(Vector2(z.x, z.z)) / 7.0)
		for j in k + 1: var p := a.lerp(z, float(j) / k); keep.append([p.x, p.z, 7.5])
	for q: Array in [[-24, -22, 40], [10, -50, 22], [26, -14, 30], [0, 18, 16], [4, 62, 22], [38, -44, 16], [36, 14, 16]]: keep.append(q)
	Landmarks._keep("wall", keep)

## Wall between two towers, its walk from a to z (stepped where it is steep). `open`: where, along it, a stair comes up on the
## garrison's side.
static func _piece(b: SiteKit, a: Vector3, z: Vector3, open: Array) -> void:
	var dir := (z - a).normalized(); var flat := Vector3(dir.x, 0, dir.z).normalized(); var side := Vector3.UP.cross(flat); var L := a.distance_to(z); var yaw := atan2(flat.x, flat.z)
	var mat := brick(); var cap := _cap(); var n := maxi(1, roundi(L / 6.0)); var down := TOP + 6.0
	var body := []; var foot := []
	for i in n + 1:
		var p := a.lerp(z, float(i) / n)
		body.append(PackedVector3Array([p - side * HALF, p + side * HALF, p + side * (HALF + 0.75) - Vector3(0, down, 0), p - side * (HALF + 0.75) - Vector3(0, down, 0)]))
		var q := p - Vector3(0, TOP - 1.3, 0); foot.append(PackedVector3Array([q - side * (HALF + 0.55), q + side * (HALF + 0.55), q + side * (HALF + 0.95) - Vector3(0, 6.0, 0), q - side * (HALF + 0.95) - Vector3(0, 6.0, 0)]))
	b.skin(body, mat); b.skin(foot, _foot())
	var up := dir.cross(side); var S := Basis(side, up, dir); var mid := (a + z) * 0.5
	if absf(dir.y) > 0.07: Landmarks.stair(b, a if a.y < z.y else z, z if a.y < z.y else a, HALF * 2.0 - 0.9, Mats.stone(), 0.8, 0.3)
	else: b.beam(a - Vector3(0, 0.03, 0), z - Vector3(0, 0.03, 0), HALF * 2.0 - 0.9, Mats.court_floor(), 0.12)
	Landmarks.solid(b, Vector3(HALF * 2.0 + 0.5, down, L), Transform3D(S, mid - up * down * 0.5))
	for s: float in [-1.0, 1.0]:
		b.beam(a + side * s * (HALF + 0.06) - Vector3(0, 0.3, 0), z + side * s * (HALF + 0.06) - Vector3(0, 0.3, 0), 0.24, cap, 0.2)
		var spans := [[0.0, 1.0]] if s < 0.0 or open.is_empty() else [[0.0, open[0]], [open[1], 1.0]]
		for q: Array in spans:
			var p0 := a.lerp(z, q[0]) + side * s * (HALF - 0.2); var p1 := a.lerp(z, q[1]) + side * s * (HALF - 0.2); var l := p0.distance_to(p1)
			b.beam(p0 + Vector3(0, 0.45, 0), p1 + Vector3(0, 0.45, 0), 0.42, mat, 1.1); b.beam(p0 + Vector3(0, 1.03, 0), p1 + Vector3(0, 1.03, 0), 0.54, cap, 0.1)
			Landmarks.solid(b, Vector3(0.46, 1.7, l), Transform3D(S, (p0 + p1) * 0.5 + up * 0.75))
			if s > 0.0: continue
			var m := maxi(2, roundi(l / 2.7))   # merlons on the side the enemy comes from, a loophole in each
			for i in m:
				var p := p0.lerp(p1, (i + 0.5) / m)
				b.box(Vector3(0.44, 1.3, 1.7), p + Vector3(0, 1.3, 0), mat, yaw, false); b.box(Vector3(0.56, 0.12, 1.86), p + Vector3(0, 1.99, 0), cap, yaw, false); b.box(Vector3(0.48, 0.34, 0.24), p + Vector3(0, 1.45, 0), Mats.plain(Color("15120f"), 1.0, 0.0, "loophole"), yaw, false)

## A watchtower: solid up to the walk, one vaulted room the walk runs through, a crenellated roof.
static func _tower(b: SiteKit, d: SiteKit, p: Vector3, B: Basis, i: int, from: bool, to: bool) -> void:
	var yaw := B.get_euler().y; var mat := brick(); var cap := _cap()
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, TOP + y, z)
	var D := B * Basis(Vector3.UP, PI * 0.25); var dark := Mats.plain(Color("15120f"), 1.0, 0.0, "loophole"); var r2 := sqrt(2.0)
	b.turn(p, [[-6.0, 5.7 * r2], [1.2, 5.4 * r2], [1.25, 5.25 * r2], [TOP - 0.45, 4.8 * r2]], mat, 4, D); b.turn(p, [[TOP - 0.45, 4.95 * r2], [TOP - 0.2, 4.95 * r2]], cap, 4, D); b.turn(p, [[TOP - 0.2, 4.75 * r2], [TOP + 0.05, 4.75 * r2]], cap, 4, D)
	Landmarks.solid(b, Vector3(9.6, TOP + 6.0, 9.6), Transform3D(B, p + Vector3(0, (TOP - 6.0) * 0.5, 0)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]: b.box(Vector3(2.2, 4.6, 2.2), L.call(x * 3.5, 2.3, z * 3.5), mat, yaw)
	for k in 4:   # the four sides: two let the walk through, the others have three windows
		var S := B * Basis(Vector3.UP, k * PI * 0.5); var y2 := yaw + k * PI * 0.5; var o := p + Vector3(0, TOP, 0); var door := (k == 0 and to) or (k == 2 and from)
		b.box(Vector3(4.9, 1.5, 1.3), o + S * Vector3(0, 3.85, 3.85), mat, y2)
		for s: float in [-1.0, 1.0]: b.box(Vector3(0.7, 0.55, 1.2), o + S * Vector3(s * 2.15, 2.95, 3.85), mat, y2, false); b.box(Vector3(0.36, 0.3, 1.2), o + S * Vector3(s * 1.65, 3.05, 3.85), mat, y2, false)
		if door: continue
		b.box(Vector3(4.9, 1.15, 1.0), o + S * Vector3(0, 0.55, 3.85), mat, y2); for s: float in [-1.0, 1.0]: b.box(Vector3(0.75, 2.2, 1.0), o + S * Vector3(s * 0.85, 2.15, 3.85), mat, y2)
		b.box(Vector3(5.0, 0.12, 1.2), o + S * Vector3(0, 1.16, 3.9), cap, y2, false)
	b.box(Vector3(9.4, 0.5, 9.4), L.call(0, 4.75, 0), mat, yaw); b.box(Vector3(9.9, 0.22, 9.9), L.call(0, 4.95, 0), cap, yaw, false)
	for k in 4:
		var S := B * Basis(Vector3.UP, k * PI * 0.5); var y2 := yaw + k * PI * 0.5; var o := p + Vector3(0, TOP + 5.0, 0); b.box(Vector3(9.4, 0.8, 0.42), o + S * Vector3(0, 0.4, 4.45), mat, y2)
		for x: float in [-3.9, -1.3, 1.3, 3.9]: b.box(Vector3(1.6, 0.95, 0.42), o + S * Vector3(x, 1.2, 4.45), mat, y2, false); b.box(Vector3(1.76, 0.12, 0.54), o + S * Vector3(x, 1.72, 4.45), cap, y2, false); b.box(Vector3(0.24, 0.32, 0.46), o + S * Vector3(x, 1.05, 4.45), dark, y2, false)
	var o := L.call(0, 5.05, 0) as Vector3
	if i % 3 == 1:   # a signal fire
		b.turn(o, [[0, 1.5], [1.1, 1.25], [1.15, 1.45], [1.35, 1.45]], mat, 10); b.fire(o + Vector3(0, 1.3, 0), 2.4, Color("ffa040"), 4.5)
	else:            # the watch's own house
		for k in 3: var x := (k - 1) * 1.9; for z: float in [-1.5, 1.5]: b.box(Vector3(0.26, 2.3, 0.26), o + B * Vector3(x, 1.15, z), Mats.lacquer(), yaw, false)
		b.box(Vector3(3.6, 2.1, 2.7), o + Vector3(0, 1.1, 0), Mats.plaster(), yaw); for z: float in [-1.0, 1.0]: d.lattice(o + B * Vector3(0, 0.75, z * 1.38), yaw, 1.5, 1.1, Landmarks.lit(), 4, 3)
		b.roof(o + Vector3(0, 2.35, 0), yaw, 3.1, 2.5, 1.35, 0.5, false); b.glow_at(o + Vector3(0, 1.6, 0), Color("ffb060"), 1.6)
	d.lantern(L.call(0, 3.9, 0), yaw, 1.0); b.standard(L.call(-3.9, 5.05, 3.9), yaw, 1.05)

## The gate: a vault through the wall, wide enough for two carts, and a hall for the watch above it.
static func _pass(b: SiteKit, d: SiteKit, p: Vector3, B: Basis) -> void:
	var yaw := B.get_euler().y; var mat := brick(); var cap := _cap()
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	var DX := 7.4; var DZ := 11.0; var hole := 2.9
	for s: float in [-1.0, 1.0]:
		var w := DZ - hole; b.box(Vector3(DX * 2, TOP + 6.0, w), L.call(0, (TOP - 6.0) * 0.5, s * (hole + w * 0.5)), mat, yaw); b.box(Vector3(DX * 2 + 0.7, 7.3, w + 0.35), L.call(0, -2.35, s * (hole + 0.12 + w * 0.5 + 0.17)), _foot(), yaw, false)
		b.box(Vector3(DX * 2 - 0.1, 0.6, 0.9), L.call(0, 4.75, s * (hole - 0.45)), mat, yaw, false); b.box(Vector3(DX * 2 - 0.1, 0.45, 0.45), L.call(0, 4.25, s * (hole - 0.22)), mat, yaw, false)
	b.box(Vector3(DX * 2, TOP - 5.0, hole * 2.0 + 0.1), L.call(0, 5.0 + (TOP - 5.0) * 0.5, 0), mat, yaw)
	b.box(Vector3(DX * 2 + 0.5, 0.26, DZ * 2 + 0.5), L.call(0, TOP - 0.3, 0), cap, yaw, false); b.box(Vector3(DX * 2 - 0.4, 0.12, DZ * 2 - 0.4), L.call(0, TOP + 0.0, 0), Mats.court_floor(), yaw, false)
	for s: float in [-1.0, 1.0]:   # both faces: a ring of dressed stone, the leaves of the gate thrown open, lamps
		var F := B * Basis(Vector3.UP, s * PI * 0.5); var fy := F.get_euler().y; var o := p + F * Vector3(0, 0, DX); var X := func(x: float, y: float, z: float) -> Vector3: return o + F * Vector3(x, y, z)
		for k: float in [-1.0, 1.0]: b.box(Vector3(0.7, 3.4, 0.4), X.call(k * (hole + 0.3), 1.7, 0.1), cap, fy, false)
		SkyIsle.hoop(b, X.call(0, 3.0, 0.1), F, 3.2, 0.7, cap, 14, 0.0, PI); b.box(Vector3(4.6, 1.25, 0.2), X.call(0, 6.3, 0.16), Mats.dark_wood(), fy, false); b.box(Vector3(4.9, 0.12, 0.3), X.call(0, 6.98, 0.18), Landmarks._s("gold"), fy, false)
		for i in 3: Grounds._text(b, X.call((i - 1) * 1.35, 6.3, 0.28), F, ["镇", "河", "关"][i], Color("e8c070"), 1.05)
		for k: float in [-1.0, 1.0]:
			if s < 0.0:
				b.box(Vector3(0.24, 4.4, 2.6), X.call(k * (hole - 0.2), 2.2, -2.0), Mats.lacquer(), fy); for r in 4: for q in 3: d.box(Vector3(0.12, 0.16, 0.16), X.call(k * (hole - 0.36), 0.8 + r * 0.95, -2.8 + q * 0.8), Landmarks._s("gold"), fy, false)
			d.fire_bowl(X.call(k * 6.2, 0, 2.6), Color("ffa040"), 1.35, k > 0.0); d.lantern(X.call(k * 4.6, 5.0, 0.6), fy, 1.2); b.standard(X.call(k * 8.2, 0, 1.6), fy, 1.7)
	b.great_hall(p + Vector3(0, TOP - 0.02, 0), yaw - PI * 0.5, Vector3(1.22, 1.08, 1.14), 3.0, 0.28)
	for s: float in [-1.0, 1.0]:   # parapets, open towards the walk at both ends
		var q := p + B * Vector3(s * (DX - 0.22), TOP, 0); b.box(Vector3(0.42, 1.1, DZ * 2), q + Vector3(0, 0.5, 0), mat, yaw); b.box(Vector3(0.54, 0.1, DZ * 2), q + Vector3(0, 1.08, 0), cap, yaw, false)
		for i in 8: var m := q + B * Vector3(0, 0, -DZ + 1.4 + i * (DZ * 2 - 2.8) / 7.0); b.box(Vector3(0.44, 1.0, 1.7), m + Vector3(0, 1.55, 0), mat, yaw, false); b.box(Vector3(0.56, 0.12, 1.86), m + Vector3(0, 2.1, 0), cap, yaw, false)
	b.lamp(L.call(0, 3.8, 0), Color("ffb060"), 0.97, 12.0)

## The garrison: barracks along the wall, the captain's hall, stores and stables, and the drill ground between them.
static func _garrison(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var yaw := B.get_euler().y
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var wood := Mats.dark_wood(); var wall := Mats.wall_stone(); var straw := Mats.pbr("forest_leaves_02", 0.9, Color("c8ac68"), -1.0, "straw")
	var style := {wall = Mats.plaster(), post = SiteKit.tone("lacquered_cherry_wood", 1.5, Color(0.42, 0.5, 0.56), "garrisonpost", 0.5, 0.0), trim = wood, light = Color("ffb870"), cloth = Color("4a5a64")}
	b.great_hall(L.call(10, 0, -52), yaw, Vector3(1.35, 1.15, 1.2), 7.0, 1.0)
	for s: float in [-1.0, 1.0]: b.fire_bowl(L.call(10 + s * 6.4, 0, -41.0), Color("ffa040"), 1.3, false); b.standard(L.call(10 + s * 9.0, 0, -42.0), yaw, 1.7)
	for i in 4: LanternTown.house(b, d, L.call(-25.0, 0, -48.0 + i * 16.0), yaw + PI * 0.5, 6.2, 3.0, 1, 300 + i, style, "营" if i % 2 == 0 else "兵")
	LanternTown.house(b, d, L.call(43.0, 0, -46.0), yaw - PI * 0.5, 5.6, 3.2, 2, 310, style, "武"); LanternTown.house(b, d, L.call(43.0, 0, 4.0), yaw - PI * 0.5, 5.0, 3.0, 1, 311, style, "粮"); LanternTown.house(b, d, L.call(18.0, 0, 63.0), yaw + PI, 6.4, 3.0, 1, 312, style, "库")
	Sects._watchtower(b, d, L.call(41.0, 0, 20.0), yaw, 9.0)
	# the way up to the walk, on the inner side of the wall
	var a := at(6); var z := at(7); var dir := Vector3(z.x - a.x, 0, z.z - a.z).normalized(); var side := Vector3.UP.cross(dir); var A := a + dir * END; var len := a.distance_to(z) - END * 2.0
	var foot := A + dir * len * 0.08 + side * (HALF + 1.75); var head := A + dir * len * 0.4 + side * (HALF + 1.75) + Vector3(0, TOP, 0); var land := A + dir * len * 0.522 + side * (HALF + 1.6) + Vector3(0, TOP - 0.3, 0); var dy := yaw + atan2(dir.x, dir.z)
	Landmarks.stair(b, c + B * foot, c + B * head, 2.6, Mats.stone(), 0.0, 0.24); b.box(Vector3(3.2, TOP + 1.0, len * 0.24), c + B * (land - Vector3(0, (TOP + 1.0) * 0.5 - 0.2, 0)), brick(), dy, false)
	Landmarks.solid(b, Vector3(3.3, 0.6, len * 0.24), Transform3D(B * Basis(Vector3.UP, atan2(dir.x, dir.z)), c + B * land)); b.box(Vector3(3.3, 0.14, len * 0.24), c + B * (land + Vector3(0, 0.25, 0)), Mats.court_floor(), dy, false)
	var out := side * 1.45; b.balustrade(c + B * (foot + out), c + B * (head + out)); b.balustrade(c + B * (head + out), c + B * (A + dir * len * 0.625 + side * (HALF + 3.2) + Vector3(0, TOP, 0))); b.balustrade(c + B * (A + dir * len * 0.625 + side * (HALF + 3.2) + Vector3(0, TOP, 0)), c + B * (A + dir * len * 0.625 + side * (HALF + 0.1) + Vector3(0, TOP, 0)))
	# the yard wall, open at the gate towards the valley and all along the road
	for q: Array in [[-32, -66, 50, -66], [50, -66, 50, 28], [50, 28, 8.6, 28], [-8.6, 28, -30, 28]]: b.panel_wall(L.call(q[0], 0, q[1]), L.call(q[2], 0, q[3]), 2.8, 5.0)
	# stables: an open roof, four stalls, hay
	b.gallery(L.call(-14.0, 0.1, 66.0), yaw + PI, 4, 2.2, 3.4, false); for i in 5: b.box(Vector3(0.14, 1.3, 3.6), L.call(-21.6 + i * 3.8, 0.8, 66.4), wood, yaw)
	for i in 4: b.lump(L.call(-19.7 + i * 3.8, 0.45, 67.4), Vector3(2.0, 0.8, 1.2), 20 + i, straw, null, 9); b.box(Vector3(2.4, 0.6, 0.7), L.call(-19.7 + i * 3.8, 0.45, 64.6), wood, yaw, false)
	for i in 7: b.turn(L.call(29.0 + (i % 4) * 1.5, 0.0, 61.0 + (i / 4) * 1.7), [[0, 0.62], [0.2, 0.7], [1.0, 0.7], [1.2, 0.6]], straw if i % 3 == 0 else wood, 10)   # barrels and bales by the store
	for i in 8: b.box(Vector3(1.3, 0.8, 0.8), L.call(33.0 + (i % 3) * 1.4, 0.4 + 0.8 * (i / 3), 5.0 + 0.1 * i), SiteKit.tone("wood_floor_worn", 1.6, Color(0.9, 0.72, 0.5), "crate", 0.6), yaw + 0.05 * i, i < 3)
	for q: Array in [[4.0, -12.0], [4.0, -20.0], [4.0, -28.0]]:   # straw men to cut at
		var p: Vector3 = L.call(q[0], 0, q[1]); b.beam(p - Vector3(0, 0.3, 0), p + Vector3(0, 2.3, 0), 0.16, wood); b.beam(p + B * Vector3(0, 1.55, -0.8), p + B * Vector3(0, 1.55, 0.8), 0.13, wood); b.turn(p, [[0.75, 0.22], [1.0, 0.36], [1.7, 0.34], [1.85, 0.16]], straw, 9); b.turn(p, [[1.85, 0.14], [2.0, 0.24], [2.3, 0.22], [2.4, 0.08]], straw, 8); b.turn(p, [[1.1, 0.38], [1.2, 0.38]], Grounds._rope(), 9)
	for z2: float in [-36.0, -8.0]: b.stamp("sword_rack", L.call(-17.5, 0, z2), yaw + PI * 0.5, Vector3.ONE * 1.2)
	for q: Array in [[-6.0, 26.0], [6.0, 26.0], [-34.0, 44.0], [-34.0, 60.0], [0.0, -34.0]]: d.fire_bowl(L.call(q[0], 0, q[1]), Color("ffa040"), 1.2, q[1] == 26.0)
	b.lane(L.call(0, 0.08, 25.0), L.call(0, 0.08, -38.0), 4.6)

# ───────────── the garrison's people ─────────────
## Where they stand: x, z, height over the yard, which way they look (0: towards the valley), what they are.
const POSTS := [[-52.6, 51.9, 0.0, -1.25, "Gate Guard"], [-50.0, 59.9, 0.0, -1.25, "Gate Guard"], [-33.0, 45.5, 0.0, 1.9, "Gate Guard"], [-31.0, 57.0, 0.0, 1.9, "Gate Guard"],
	[-44.4, -30.0, 7.25, -1.5, "Wall Sentry"], [-42.6, -14.0, 7.25, -1.6, "Wall Sentry"], [-41.8, 20.0, 7.25, -1.6, "Wall Sentry"], [-46.0, -60.0, 7.3, -1.5, "Tower Watch"], [-41.0, -4.0, 7.3, -1.6, "Tower Watch"],
	[10.0, -40.6, 0.0, 0.0, "Captain"], [-2.4, 24.0, 0.0, 0.0, "Yard Guard"], [2.6, 24.0, 0.0, 0.0, "Yard Guard"], [6.6, -12.0, 0.0, -1.57, "Recruit"], [6.6, -20.0, 0.0, -1.57, "Recruit"], [6.6, -28.0, 0.0, -1.57, "Recruit"],
	[-19.0, -22.0, 0.0, 1.2, "Old Soldier"], [-18.4, -20.0, 0.0, 2.6, "Archer"], [36.0, -44.0, 0.0, -1.2, "Armourer"], [12.0, 58.0, 0.0, 3.0, "Quartermaster"]]
const SHOOTERS := ["Wall Sentry", "Tower Watch", "Archer", "Wall Archer"]
## The archers along the walk, from the shoulder of one mountain to the other. On the slopes they stand on the level step beside
## a tower ([the stretch, 0 its first end, 1 its last]), on the flat between two merlons ([the stretch, how far along it]), and
## on the open roofs of the towers with a signal fire ([the tower, -1, how far along its outer parapet]).
const ARCHERS := [[2, 1.0], [3, 1.0], [4, 1.0], [5, 1.0], [6, 0.82], [7, 0.12], [7, 0.86], [8, 0.3], [8, 0.8], [9, 1.0], [10, 0.5], [10, 1.0], [11, 1.0], [13, 0.0], [14, 1.0], [16, 0.0],
	[4, -1.0, 1.6], [7, -1.0, -2.6], [7, -1.0, 2.6], [10, -1.0, -2.0], [13, -1.0, 1.6]]
static var _posts := []
## Everyone on duty: where they stand in the wall's own frame, as in POSTS.
static func posts() -> Array:
	if not _posts.is_empty(): return _posts
	_posts = POSTS.duplicate()
	for n in ARCHERS.size():
		var q: Array = ARCHERS[n]; var i: int = q[0]; var p: Vector3; var out: Vector3
		if q[1] < 0.0:
			var before := at(i) - at(i - 1); var after := at(i + 1) - at(i); before.y = 0; after.y = 0
			var dir := (before.normalized() + after.normalized()).normalized(); out = dir.cross(Vector3.UP); p = at(i) + out * 3.45 + dir * q[2] + Vector3(0, TOP + 5.1, 0)
		else:
			var a := at(i); var z := at(i + 1); var dir := Vector3(z.x - a.x, 0, z.z - a.z).normalized(); out = dir.cross(Vector3.UP)
			var A := a + dir * (10.4 if i == GATE else END); var Z := z - dir * (10.4 if i + 1 == GATE else END)
			p = (A - dir * 0.65 if q[1] == 0.0 else (Z + dir * 0.65 if q[1] == 1.0 else A.lerp(Z, q[1]))) + out * 1.2 + Vector3(0, TOP + 0.05, 0)
		_posts.append([p.x, p.z, p.y, atan2(out.x, out.z) + 0.24 * sin(n * 2.3), "Wall Archer"])
	return _posts
static func folk() -> Array:
	var out := []; if not Landmarks.frames.has("wall"): return out
	var f: Dictionary = Landmarks.frames.wall; var B := Grounds._frame(f.p); var rng := RandomNumberGenerator.new(); rng.seed = 5150
	var men := posts()
	for i in men.size():
		var q: Array = men[i]; var p := Vector3(f.p.x, f.y, f.p.y) + B * Vector3(q[0], 0, q[1]); p.y = (f.y + q[2]) if q[2] > 0.0 else Terrain.h(p.x, p.z) + 0.05
		var cap: bool = q[4] == "Captain"; var look := Cast.look("captain" if cap else "wallguard", 0, {} if cap else {saber = not (q[4] in SHOOTERS), crossbow = q[4] in SHOOTERS, quiver = q[4] in SHOOTERS})
		out.append({id = "wallguard_%d" % i, xf = Transform3D(Basis(Vector3.UP, B.get_euler().y + q[3]), p), look = look, name = "%s %s" % [q[4], Outlands.SURNAMES[(i * 5 + 3) % Outlands.SURNAMES.size()]], anim = "Sword_Idle" if q[4] in ["Recruit"] else ["Idle", "Idle_FoldArms", "Idle"][i % 3],
			duty = {kind = "wallcaptain" if cap else ("crossbow" if q[4] in SHOOTERS else "soldier"), lv = 25 if cap else 17 + i % 5}})
	return out

const TALK := {
	"Gate Guard": ["The Pass that Holds the River. One gate in eight hundred paces of wall, and we are standing in it.", "Traders through by day, nobody by night. Cultivators we do not stop. We have tried.", "West of here is Blood River country. If you must go, go in daylight and come back the same way."],
	"Wall Sentry": ["From up here you can see the Blood River gate. Red lamps all night. They never seem to sleep.", "Follow the walk far enough and it climbs right up onto the mountain. My knees know every step.", "Fire on one tower means trouble. Fire on three means run."],
	"Tower Watch": ["Every tower keeps a bundle of dry wood and a man awake. That is the whole art of it.", "The wind up here takes your hat, your supper and your good temper."],
	"Wall Archer": ["Forty bolts, one loaf, one blanket. The mountain provides the rest, mostly wind.", "See the notch in the merlon? Hold the red gate in it and you will hit the road in front of it. My sergeant taught me that. His sergeant taught him.", "We stand in sight of each other, all the way up. If one of us stops waving, the next one lights the fire.", "Demonic walkers think walls are for climbing. We think they are for shooting from."],
	"Captain": ["Sixty men for a wall that wants six hundred. So we drill, and we keep the fires dry.", "Use the drill ground if your body can bear it. Bones thicken quickly here. So do heads.", "The Blood River Sect tests this gate every spring. It is still our gate."],
	"Recruit": ["A hundred cuts before breakfast. The straw man is winning.", "I joined for the rice. Nobody mentioned the sword."],
	"Old Soldier": ["My grandfather laid bricks in the third tower. He is still in it, some say. In the mortar.", "When I was young the wall was longer. Or I was faster."],
	"": ["Mind the racks. Everything here is sharp, and half of it is rusty.", "Stores are low, spirits are middling, and the wall is standing. A good day."],
}
static func talk(id: String) -> String:
	var kind: String = posts()[int(id.get_slice("_", 1))][4]; var lines: Array = TALK.get(kind, TALK[""]); var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + int(G.time / 30.0); var s: String = lines[rng.randi() % lines.size()]
	return s
