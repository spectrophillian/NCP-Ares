class_name Landmarks
extends RefCounted
## The great sights of the outer lands at full size, and the land shaped to carry them: a mountain with a monastery cut into
## its face, a hillside of rice terraces, a lake wide enough to swim in, a forest of stone. Terrain asks `shape` for the ground
## (from many threads: everything it reads is laid out once, in `survey`), Vistas asks `build` for what stands on it.
## All of it in a place's own frame: x to the right, +z towards the valley, metres. `-- valley_classic` has none of this.

static var frames := {}   # kind -> {p, ax, az, y, r}: where a place lies, its axes on the map, its ground level, how far its land reaches
static var lakes := []    # [{kind, p, y, r}]: still water above the river's level (see Terrain.water)

static func survey(raw: Callable) -> void:
	frames = {}; lakes = []
	if not World.valley_remake: return
	var out := {}
	for v in Vistas.list(): if v.kind in ["hanging", "terraces", "pagoda", "spires"]: out[v.kind] = [v.pos, {hanging = 150.0, terraces = 185.0, pagoda = 130.0, spires = 0.0}[v.kind]]
	for k in Sects.PLAN: out[k] = [Sects.home(k), 72.0]
	for k: String in out:
		var B := Grounds._frame(out[k][0]); var p: Vector2 = out[k][0]
		out[k] = {p = p, ax = Vector2(B.x.x, B.x.z), az = Vector2(B.z.x, B.z.z), y = raw.call(p), r = out[k][1]}
	frames = out   # all at once: from here on `shape` works
	lakes = [{kind = "pagoda", p = out.pagoda.p, y = out.pagoda.y - 0.6, r = 120.0}, {kind = "demonic", p = out.demonic.p, y = out.demonic.y - 0.6, r = 48.0}]

## Does a square of terrain hold carved ground?
static func fine(corner: Vector2, size: float) -> bool:
	for k in ["hanging", "terraces"]:
		var c: Vector2 = frames[k].p + frames[k].az * -70.0
		if c.x > corner.x - 75.0 and c.y > corner.y - 75.0 and c.x < corner.x + size + 75.0 and c.y < corner.y + size + 75.0: return true
	return false

static func local(f: Dictionary, p: Vector2) -> Vector2: var d: Vector2 = p - f.p; return Vector2(d.dot(f.ax), d.dot(f.az))
static func _ss(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)

## The ground at p, given what lay there before.
static func shape(p: Vector2, h: float, n2: FastNoiseLite, n3: FastNoiseLite) -> float:
	for k: String in frames:
		var f: Dictionary = frames[k]
		if absf(p.x - f.p.x) > f.r or absf(p.y - f.p.y) > f.r: continue
		var q := local(f, p)
		match k:
			"hanging": h = _mountain(q, h, f.y, p, n2, n3)
			"terraces": h = _hill(q, h, f.y)
			"pagoda": h = _bed(k, q, h, f.y - 0.6, f.y)
			"demonic": h = _bed(k, q, Sects.shape(k, q, h, f.y), f.y - 0.6, f.y)
			"blood", "fang", "righteous", "beast": h = Sects.shape(k, q, h, f.y)
	return h

## Metres to the water's edge: below zero in the water.
static func shore(kind: String, x: float, z: float) -> float:
	if kind == "demonic": return Sects.abyss_shore(x, z)
	# a long lake bent round the meadow in front of it, its outline drawn by hand rather than compass
	var q := Vector2(x / 98.0, (z + 50.0) / 60.0); var a := atan2(q.y, q.x)
	var s := (q.length() - 1.0 - 0.06 * sin(a * 3.0 + 0.6) - 0.045 * sin(a * 5.0 + 2.1)) * lerpf(60.0, 98.0, absf(cos(a)))
	s = maxf(s, 28.0 - Vector2(x, z).length())
	for i: Vector3 in LAKE_ISLES: s = maxf(s, i.z - Vector2(x - i.x, z - i.y).length())
	return s
const LAKE_ISLES := [Vector3(8, -68, 18.0), Vector3(-46, -40, 10.0), Vector3(58, -44, 10.0)]   # the pagoda's, the moon's, the tea kiosk's

static func _bed(kind: String, q: Vector2, h: float, level: float, top: float) -> float:
	var s := shore(kind, q.x, q.y)
	if s > 18.0: return h
	if s < 0.0: return level - 0.12 - 3.0 * _ss(0.0, 10.0, -s)
	var isle := false
	if kind == "pagoda":
		for i: Vector3 in LAKE_ISLES: if Vector2(q.x - i.x, q.y - i.y).length() < i.z + 1.0: isle = true
	elif Sects.abyss_isle(q): isle = true
	return lerpf(level + 0.02 + (top - level) * _ss(0.0, 2.6, s), top if isle else h, _ss(3.0, 17.0, s))
## How much of the ground at p is lake bottom or strand (for the splat map).
static func strand(p: Vector2) -> float:
	for q in lakes:
		if absf(p.x - q.p.x) > q.r or absf(p.y - q.p.y) > q.r: continue
		var l := local(frames[q.kind], p); return 1.0 - _ss(0.6, 2.4, shore(q.kind, l.x, l.y))
	return 0.0

# ───────────── the mountain of the Hanging Cloud Monastery ─────────────
## Ledges cut into the face: [x from, x to, z back, z front, height].
const LEDGES := {gate = [-19.0, 19.0, -52.0, -35.0, 9.0], sutra = [33.0, 51.0, -60.0, -43.0, 17.0], cells = [-57.0, -39.0, -61.0, -45.0, 20.0], crown = [-15.0, 15.0, -75.0, -57.0, 37.0]}
## The slot the last stair climbs through: from, to (x, height, z).
const SLOT := [Vector3(-39.5, 20.0, -57.5), Vector3(-14.8, 37.0, -63.0)]
const FALL_X := 26.0

static func _mountain(q: Vector2, h: float, y0: float, p: Vector2, n2: FastNoiseLite, n3: FastNoiseLite) -> float:
	var x := q.x; var z := q.y; var side := absf(x)
	if z > -18.0 or side > 118.0: return h
	var chute := 1.0 - _ss(2.5, 6.0, absf(x - FALL_X))
	var face := -46.0 - 5.0 * _ss(20.0, 45.0, side) - 34.0 * _ss(54.0, 104.0, side) + n2.get_noise_2d(p.x * 1.3, p.y * 1.3) * 7.0 * (1.0 - chute) - 1.5 * chute
	var d := face - z
	if d > 0.0:
		var ridged := 1.0 - absf(n3.get_noise_2d(p.x * 1.7, p.y * 1.7))
		var up := 34.0 * _ss(-1.0, 8.0, d) + 4.0 * _ss(8.0, 24.0, d) + (34.0 + 26.0 * ridged * ridged) * _ss(23.0, 46.0, d) + 14.0 * _ss(46.0, 70.0, d)
		up *= (1.0 - 0.45 * _ss(36.0, 70.0, side)) * (1.0 - _ss(76.0, 116.0, side)) * (1.0 - 0.7 * _ss(72.0, 100.0, d))
		h = maxf(h, y0 + up)
	for k: String in LEDGES:
		var l: Array = LEDGES[k]
		var e := Vector2(maxf(maxf(l[0] - x, x - l[1]), 0.0), maxf(maxf(l[2] - z, z - l[3]), 0.0)).length()
		if e < 4.6: h = lerpf(y0 + l[4] - 0.3, h, _ss(0.4, 4.6, e))
	var a: Vector3 = SLOT[0]; var b: Vector3 = SLOT[1]; var ab := Vector2(b.x - a.x, b.z - a.z)
	var t := clampf((Vector2(x - a.x, z - a.z)).dot(ab) / ab.length_squared(), 0.0, 1.0); var off := Vector2(x, z).distance_to(Vector2(a.x, a.z) + ab * t); var lim := y0 + lerpf(a.y, b.y, t) - 0.7
	if off < 6.5 and h > lim: h = lerpf(lim, h, _ss(2.6, 6.5, off))
	return h

# ───────────── the hillside of the Dragon-Spine Terraces ─────────────
const HILL := Vector2(0.0, -100.0)
const STEPS := 20
const STEP_H := 1.7
const CROWN_R := 10.5
## How far out the edge of terrace i lies in direction a (0: towards the valley, growing to the right).
static func contour(a: float, i: float) -> float:
	# ridges and gullies run up the hill and wander as they climb, so no two terraces have the same line
	var t := i / float(STEPS - 1); var k := 1.0 - t; var g := a + 0.16 * sin(t * 4.0 + 0.6)
	return CROWN_R + (59.0 + 17.0 * sin(a) * sin(a)) * (1.0 - t) + k * (7.0 * sin(3.0 * g + 0.9) + 5.2 * sin(5.0 * g - 1.3) + 2.6 * sin(9.0 * g + 2.0)) + 0.5 * sin(6.0 * a + i * 1.1) * k
static func _hill(q: Vector2, h: float, y0: float) -> float:
	var o := q - HILL; var r := o.length(); var a := atan2(o.x, o.y); var foot := contour(a, 0.0); var over := r - foot
	if over > 16.0: return h
	# just under the paddies all the way up; behind, the hill grows out of the mountain
	var up := y0 + (STEP_H * (STEPS - 1.0) * (1.0 - (r - CROWN_R) / (foot - CROWN_R)) - 1.0 if r > CROWN_R else STEP_H * STEPS - 0.6)
	var front := _ss(-0.55, -0.2, cos(a))
	if over < 0.0: return lerpf(maxf(h, up), up, front)
	return lerpf(y0 - 0.15, h, _ss(1.0, 16.0, over)) if front > 0.5 else lerpf(maxf(h, y0 - 0.15), h, _ss(0.0, 16.0, over))

# ───────────── shared parts ─────────────
static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
static func _s(slot: String) -> Material: return SiteKit.PIECE._surface(slot)
## A crag of the mountain itself: a few blunt shoulders of rock round one that stands higher.
static func outcrop(b: SiteKit, p: Vector3, r: float, h: float, seed: int, mat: Material, cap: Material) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var a := rng.randf() * TAU
	for i in 4:
		var k: float = [1.0, 0.66, 0.5, 0.36][i]; var o := p + _dir(a + i * 2.2) * r * (0.0 if i == 0 else 0.62); var n := 11; var rings := []; var hull := PackedVector3Array(); var lean := _dir(rng.randf() * TAU) * h * k * 0.1
		var cleft := []; for j in n: cleft.append(rng.randf_range(0.74, 1.16))
		for q: Array in [[0.0, 1.0], [0.16, 0.94], [0.2, 0.86], [0.42, 0.78], [0.46, 0.68], [0.66, 0.6], [0.7, 0.48], [0.88, 0.36], [0.96, 0.2], [1.0, 0.06]]:
			var l := PackedVector3Array()
			for j in n: var t := j * TAU / n; var m: float = r * lerpf(1.0, k, 0.55) * 0.78 * q[1] * cleft[j] * rng.randf_range(0.93, 1.07); l.append(o + lean * q[0] * q[0] + _dir(t) * m + Vector3(0, h * k * clampf(q[0] + rng.randf_range(-0.03, 0.03), 0.0, 1.0), 0))
			rings.append(l)
			if q[0] in [0.0, 0.16, 0.42, 0.66, 0.88, 1.0]: hull.append_array(l)
		b.skin(rings, mat, cap, 0.5); b._hull(hull)

static func lit(col := Color("ffb45e"), energy := 0.8) -> Material: return Mats.glow(col, energy, 1.0, false)
static func rock(col := Color(0.92, 0.94, 0.92), key := "land", grey := 0.7) -> ShaderMaterial: var m := SiteKit.tone("cliff_side", 7.0, col, key, 0.5, 0.0); m.set_shader_parameter("grey", grey); return m
static func moss() -> Material: return SiteKit.tone("leafy_grass", 2.4, Color(0.62, 0.72, 0.48), "landmoss", 0.5, 0.0)

static func solid(b: Builder, size: Vector3, xf: Transform3D) -> void:
	var s := BoxShape3D.new(); s.size = size; b.shapes.append([s, xf])
static func post(b: Builder, p: Vector3, r: float, h: float) -> void:
	var s := CylinderShape3D.new(); s.radius = r; s.height = h; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0))])

## Steps from a (low) to z (high) over one smooth ramp. `deep` is how far each tread reaches down; 0: to a's own height.
static func stair(b: SiteKit, a: Vector3, z: Vector3, w: float, mat: Material, deep := 1.0, rise := 0.2) -> void:
	var run := Vector2(z.x - a.x, z.z - a.z).length(); var yaw := atan2(z.x - a.x, z.z - a.z); var n := maxi(2, roundi(absf(z.y - a.y) / rise))
	for i in n:
		var p := a.lerp(z, (i + 0.5) / n); var k := deep if deep > 0.0 else p.y - a.y + 0.8
		b.box(Vector3(w, k, run / n + 0.05), p + Vector3(0, 0.06 - k * 0.5, 0), mat, yaw, false)
	var dir := (z - a).normalized(); var side := Vector3.UP.cross(dir).normalized(); var up := dir.cross(side)
	solid(b, Vector3(w, 0.5, a.distance_to(z) + 0.12), Transform3D(Basis(side, up, dir), (a + z) * 0.5 - up * 0.25))
## A stair wound round a rock (against the clock, seen from above): one smooth ramp under radial treads, level for its last stretch.
static func _spiral(b: SiteKit, m: Vector3, B: Basis, a0: float, sweep: float, r0: float, r1: float, h: float, mat: Material) -> void:
	var lift := func(t: float) -> float: return h * clampf(t / 0.93, 0.0, 1.0)
	var at := func(t: float, r: float, y: float) -> Vector3: return m + B * _dir(a0 - sweep * t) * r + Vector3(0, y, 0)
	var n := 36
	for i in range(-1, n):
		var hull := PackedVector3Array()
		for t: float in [float(i) / n, (i + 1.0) / n]:
			var y: float = lift.call(t) if i >= 0 else h / 0.93 * t   # the first piece dives under the ground
			for r: float in [r0, r1]: hull.append(at.call(t, r, y)); hull.append(at.call(t, r, y - 0.5))
		var cv := ConvexPolygonShape3D.new(); cv.points = hull; b.shapes.append([cv, Transform3D.IDENTITY])
	var steps := roundi(h / 0.2); var wide := sweep * 0.93 * r1 / steps
	for i in steps:
		var t := (i + 0.5) / steps * 0.93; var p: Vector3 = at.call(t, (r0 + r1) * 0.5, h * (i + 0.5) / steps + 0.06); var out: Vector3 = at.call(t, r1, 0.0) - at.call(t, r0, 0.0)
		b.box(Vector3(r1 - r0, 1.3, wide + 0.06), p - Vector3(0, 0.65, 0), mat, atan2(out.x, out.z) + PI * 0.5, false)
	for i in 4: var t := lerpf(0.94, 0.99, i / 3.0); var p: Vector3 = at.call(t, (r0 + r1) * 0.5, h); var out: Vector3 = at.call(t, r1, 0.0) - at.call(t, r0, 0.0); b.box(Vector3(r1 - r0, 1.1 - i * 0.004, 0.9), p - Vector3(0, 0.55, 0), mat, atan2(out.x, out.z) + PI * 0.5, false)
	for i in 14: hand_rail(b, at.call(i / 14.0, r1 - 0.1, lift.call(i / 14.0)), at.call((i + 1.0) / 14.0, r1 - 0.1, lift.call((i + 1.0) / 14.0)), 0.95)
	var e0: Vector3 = at.call(1.0, rr_in(r0, r1), h); hand_rail(b, at.call(1.0, r1 - 0.1, h), e0, 0.95)
	for i in range(1, 7): var t := i / 7.0; var y: float = lift.call(t); b.beam(at.call(t, r1 - 0.5, y - 1.2), at.call(t, r0 + 0.2, y - 3.6), 0.5, Mats.wall_stone())
static func rr_in(r0: float, r1: float) -> float: return lerpf(r0, r1, 0.12)

## A timber handrail along a slope.
static func hand_rail(b: SiteKit, a: Vector3, z: Vector3, h := 1.0, mat: Material = null) -> void:
	var m := mat if mat else Mats.lacquer(); var n := maxi(1, roundi(a.distance_to(z) / 2.0))
	for i in n + 1: var p := a.lerp(z, float(i) / n); b.box(Vector3(0.15, h + 0.16, 0.15), p + Vector3(0, h * 0.5, 0), m, 0.0, false)
	for y: float in [h * 0.48, h]: b.beam(a + Vector3(0, y, 0), z + Vector3(0, y, 0), 0.11, m, 0.09)
	var dir := (z - a).normalized(); var side := Vector3.UP.cross(dir).normalized(); var up := dir.cross(side)
	solid(b, Vector3(0.14, h, a.distance_to(z)), Transform3D(Basis(side, up, dir), (a + z) * 0.5 + Vector3(0, h * 0.5, 0)))

## A pine that has had to fight for its place: a bent trunk and flat shelves of needles.
static func cliff_pine(b: SiteKit, p: Vector3, s: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var bark := SiteKit.tone("wood_floor_worn", 1.5, Color(0.62, 0.56, 0.5), "pinebark", 0.6, 0.0)
	var dark := SiteKit.tone("leafy_grass", 1.1, Color(0.3, 0.42, 0.3), "needle", 0.4, 0.0); var top := SiteKit.tone("leafy_grass", 1.1, Color(0.5, 0.66, 0.42), "needletop", 0.35, 0.0)
	var way := _dir(rng.randf() * TAU); var pts := [p - Vector3(0, 0.6 * s, 0), p + way * 0.5 * s + Vector3(0, 1.5 * s, 0), p + way * 0.2 * s + Vector3(0, 3.0 * s, 0), p + way * 1.5 * s + Vector3(0, 4.4 * s, 0), p + way * 2.4 * s + Vector3(0, 5.2 * s, 0)]
	b.tube(pts, [0.36 * s, 0.28 * s, 0.22 * s, 0.15 * s, 0.05 * s], bark, 6)
	for q: Array in [[2, 1.5, -0.2, 1.7], [2, -1.3, 0.5, 1.5], [3, 1.0, 0.4, 1.9], [3, -1.2, 0.3, 1.5], [4, 0.2, 0.3, 1.7]]:
		var o: Vector3 = pts[q[0]]; var e: Vector3 = o + way.cross(Vector3.UP) * q[1] * s * rng.randf_range(0.7, 1.2) + way * rng.randf_range(-0.5, 0.8) * s + Vector3(0, q[2] * s, 0)
		b.beam(o, e, 0.13 * s, bark, -1.0, 0.5); b.lump(e, Vector3(q[3] * 1.5, 0.7, q[3] * 1.15) * s, seed * 9 + int(q[1] * 10.0), dark, top, 8)

static var _falls := {}
## Falling water, or whatever else a place lets fall: two cards from `top` down, leaning back by `lean` against the rock.
static func falling(lo := Color(0.42, 0.56, 0.62), hi := Color(0.88, 0.95, 0.98), foot := 0.86) -> ShaderMaterial:
	var k := "%s%s%s" % [lo, hi, foot]
	if not _falls.has(k): var m := ShaderMaterial.new(); m.shader = load("res://shaders/skyfall.gdshader"); m.set_shader_parameter("lo", lo); m.set_shader_parameter("hi", hi); m.set_shader_parameter("foot", foot); _falls[k] = m
	return _falls[k]
static func fall(b: SiteKit, top: Vector3, yaw: float, w: float, drop: float, lean := 0.0, lo := Color(0.42, 0.56, 0.62), hi := Color(0.88, 0.95, 0.98), foot := 0.86) -> void:
	var mat := falling(lo, hi, foot)
	for s: float in [0.0, 1.0]:
		var q := PlaneMesh.new(); q.orientation = PlaneMesh.FACE_Z; q.size = Vector2(w * (1.0 + s * 0.35), drop * (1.0 - s * 0.12) / cos(lean))
		var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var T := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -lean)
		mi.transform = Transform3D(T, top + T * Vector3(0, -q.size.y * 0.5, 0.12 + s * 0.3)); b.root.add_child(mi)

static var _still := {}
## The surface of a lake, in the river's own water.
static func sheet(w: World, b: SiteKit, kind: String, deep: Color, shallow: Color, sky: Color) -> void:
	var q: Dictionary = lakes.filter(func(l): return l.kind == kind)[0]; var f: Dictionary = frames[kind]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var R := int(q.r / 4.0)
	for i in range(-R, R):
		for j in range(-R, R):
			var near := INF
			for e: Vector2 in [Vector2(0, 0), Vector2(4, 0), Vector2(0, 4), Vector2(4, 4), Vector2(2, 2)]: near = minf(near, shore(kind, i * 4.0 + e.x, j * 4.0 + e.y))
			if near > 0.6: continue
			var c := []
			for e: Vector2 in [Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)]: var g: Vector2 = f.ax * (i * 4.0 + e.x) + f.az * (j * 4.0 + e.y); c.append(Vector3(g.x, 0, g.y))
			for k: int in [0, 1, 2, 0, 2, 3]: st.set_normal(Vector3.UP); st.add_vertex(c[k])
	var m: ShaderMaterial = w.water_mat.duplicate(); m.set_shader_parameter("deep", deep); m.set_shader_parameter("shallow", shallow); m.set_shader_parameter("sky_col", sky); m.set_shader_parameter("speed", 0.14)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.position = Vector3(f.p.x, q.y, f.p.y); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.root.add_child(mi)

## An eight-sided roof with its corners swept up.
static func roof8(b: SiteKit, p: Vector3, B: Basis, r: float, inner: float, rise: float) -> void:
	var tile := _s("tile"); var rings := []
	for q: Array in [[0.55, -0.12, 0.0], [1.0, -0.1, 1.0], [1.0, 0.1, 1.0], [0.72, 0.24, 0.35], [0.45, 0.55, 0.08], [0.0, 1.0, 0.0]]:
		var l := PackedVector3Array(); var m := lerpf(inner, r, q[0])
		for i in 16:
			var a := i * TAU / 16.0; var corner := i % 2 == 1
			l.append(p + B * (_dir(a) * m * ((1.0 + 0.07 * q[2]) if corner else 0.945) + Vector3(0, (q[1] * rise if q[1] > 0.0 and q[0] < 1.0 else q[1]) + (0.17 * r * q[2] * 0.6 if corner else 0.0), 0)))
		rings.append(l)
	b.skin(rings, tile)
	for i in range(1, 16, 2):
		for j in range(2, 5): b.beam(rings[j][i] + Vector3(0, 0.05, 0), rings[j + 1][i] + Vector3(0, 0.05, 0), 0.2, tile, 0.18)
		b.turn(rings[1][i] - Vector3(0, 0.42, 0), [[0, 0.12], [0.2, 0.1], [0.3, 0.03]], _s("gold"), 6)
## An eight-sided pagoda in the sect's timber, plaster and tile. Returns the height its spire stands on.
static func pagoda(b: SiteKit, p: Vector3, yaw: float, tiers: int, r: float, h0: float, glass: Material, shrink := 0.86, spire := 1.0) -> float:
	var B := Basis(Vector3.UP, yaw); var y := 1.1; var ph := PI / 8.0
	b.turn(p, [[-1.2, r + 2.4], [0.5, r + 2.4], [0.5, r + 2.0], [1.1, r + 2.0]], Mats.wall_stone(), 8, B, 1.0, ph); post(b, p - Vector3(0, 1.2, 0), r + 2.1, 2.3)
	b.ring(p + Vector3(0, 1.13, 0), r * 0.6, r + 1.95, Mats.court_floor(), 0.06, 32)
	for i in tiers:
		var m := r * pow(shrink, i); var h := h0 * pow(0.95, i); var q := p + Vector3(0, y, 0); var ap := m * cos(ph); var side := 2.0 * m * sin(ph)
		b.turn(q, [[0.0, m], [h + 0.3, m]], Mats.plaster(), 8, B, 1.0, ph); b.turn(q, [[0.0, m + 0.08], [0.3, m + 0.08]], Mats.dark_wood(), 8, B, 1.0, ph); b.turn(q, [[h - 0.42, m + 0.12], [h - 0.1, m + 0.12]], Mats.lacquer(), 8, B, 1.0, ph); b.turn(q, [[h - 0.02, m + 0.5], [h + 0.16, m + 0.72]], _s("trim"), 8, B, 1.0, ph)
		post(b, q, m, h + 0.4)
		for k in 8:
			var c := q + B * _dir(k * TAU / 8.0 + ph) * (m + 0.02); b.turn(c, [[0, 0.17], [h, 0.15]], Mats.lacquer(), 7)
			var a := k * TAU / 8.0; var face := q + B * _dir(a) * (ap + 0.05); var fy := yaw + PI * 0.5 - a
			if i == 0 and k % 2 == 0: b.box(Vector3(side * 0.56, h * 0.68, 0.14), face + Vector3(0, h * 0.36, 0), Mats.lacquer(), fy, false); b.box(Vector3(side * 0.1, h * 0.6, 0.18), face + Vector3(0, h * 0.34, 0), glass, fy, false)
			else: b.lattice(face + Vector3(0, h * 0.26, 0), fy, side * 0.56, h * 0.44, glass, 3, 4)
			if i > 0:   # a balcony round every storey but the first
				var e0 := q + B * _dir(a - ph) * (m + 0.95); var e1 := q + B * _dir(a + ph) * (m + 0.95); b.beam(e0 + Vector3(0, 0.8, 0), e1 + Vector3(0, 0.8, 0), 0.1, Mats.lacquer()); b.beam(e0 + Vector3(0, 0.45, 0), e1 + Vector3(0, 0.45, 0), 0.06, Mats.dark_wood()); b.box(Vector3(0.12, 0.95, 0.12), e0 + Vector3(0, 0.45, 0), Mats.lacquer(), 0.0, false)
		if i > 0: b.turn(q, [[-0.1, m + 1.05], [0.06, m + 1.05]], Mats.dark_wood(), 8, B, 1.0, ph)
		var rise := 1.15 + m * 0.16; roof8(b, q + Vector3(0, h + 0.2, 0), B, m + 1.9, m * shrink if i < tiers - 1 else 0.25, rise * (1.0 if i < tiers - 1 else 1.7)); y += h + 0.2 + rise * 0.86
		if i == tiers - 1: y += rise * 0.8
	var o := p + Vector3(0, y - 0.1, 0); b.turn(o, [[0, 0.5], [0.3, 0.55], [0.5, 0.25], [0.8, 0.4], [1.0, 0.2]] + range(5).map(func(i): return [1.2 + i * 0.42 * spire, (0.42 - i * 0.06) if i % 2 == 0 else 0.16]) + [[3.6 * spire + 0.4, 0.12], [4.6 * spire + 0.4, 0.01]], _s("gold"), 9)
	return y

# ───────────── what stands on the land ─────────────
static func build(w: World, kind: String, c: Vector3, B: Basis) -> void:
	var b := SiteKit.new(w, "Sight_" + kind); var d := SiteKit.new(w, "Sight_%s_detail" % kind); d.far = 300.0; var yaw := B.get_euler().y
	match kind:
		"hanging": _monastery(b, d, c, B)
		"terraces": _paddies(w, b, d, c, B)
		"spires": _forest(b, d, c, B)
		"pagoda": _lake(w, b, d, c, B)
	if kind != "spires":   # the gate towards the valley
		b.gate(c + B * Vector3(0, 0, 27.0), yaw, 1.7)
		for s: float in [-1.0, 1.0]: d.fire_bowl(c + B * Vector3(s * 8.4, 0, 27.6), Color("ffb060"), 1.15, s > 0.0)
	b.commit(); d.commit()
## No wild plants, foes or herbs in these circles of a place: [x, z, radius].
static func _keep(kind: String, circles: Array, foes := true) -> void:
	var f: Dictionary = frames[kind]
	for q: Array in circles:
		var g: Vector2 = f.p + f.ax * float(q[0]) + f.az * float(q[1]); Grounds.sites.append([g, float(q[2])]); if foes: World.bare.append([g, float(q[2])])
## What needs the trees to exist first (called by Grounds.open).
static func open(w: World) -> void:
	var at := func(k: String, x: float, z: float) -> Vector3: var f: Dictionary = frames[k]; var g: Vector2 = f.p + f.ax * x + f.az * z; return Vector3(g.x, Terrain.h(g.x, g.y) - 0.2, g.y)
	for q: Array in [["terraces", -34.0, -30.0, "broad", 1.1, 0.0], ["terraces", 33.0, -27.0, "broad", 1.0, 0.7], ["terraces", -58.0, -44.0, "broad", 1.2, 0.0], ["terraces", 66.0, -46.0, "pine", 1.1, 0.0], ["pagoda", 27.0, 16.0, "blossom", 1.0, 0.8], ["pagoda", -29.0, 14.0, "blossom", 0.9, 0.8], ["pagoda", 18.0, -62.0, "pine", 0.9, 0.0], ["pagoda", -3.5, -78.0, "broad", 0.9, 0.7]]:
		w.flora.tree(q[3], at.call(q[0], q[1], q[2]), q[4], Color(1.5, 1.05, 1.25) if q[3] == "blossom" else Color("c4452a"), q[5])

static func _tri(V: PackedVector3Array, N: PackedVector3Array, p: Vector3, q: Vector3, r: Vector3, out: Vector3) -> void:
	var n := (q - p).cross(r - p).normalized()
	if n.dot(out) > 0.0: V.append_array([p, r, q]); N.append_array([n, n, n])
	else: V.append_array([p, q, r]); N.append_array([-n, -n, -n])
static func _quad(V: PackedVector3Array, N: PackedVector3Array, p: Vector3, q: Vector3, r: Vector3, t: Vector3, out: Vector3) -> void: _tri(V, N, p, q, r, out); _tri(V, N, p, r, t, out)

static var _tufts := {}
## A tuft of rice: a handful of leaning blades, one triangle each.
static func tuft(tall: float, wide: float) -> ArrayMesh:
	var k := "%s %s" % [tall, wide]
	if _tufts.has(k): return _tufts[k]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := i * 2.4; var o := _dir(a) * wide * 0.25; var s := _dir(a + PI * 0.5) * 0.055; var t := o + _dir(a) * wide * (0.5 + 0.3 * (i % 3)) + Vector3(0, tall * (0.75 + 0.12 * (i % 4)), 0)
		for v: Vector3 in [o - s, o + s, t]: st.set_normal((Vector3.UP + _dir(a) * 0.4).normalized()); st.add_vertex(v)
	_tufts[k] = st.commit(); return _tufts[k]
## Many of one small thing, in tiles, drawn only from near by.
static func strew(root: Node3D, m: Mesh, mat: Material, where: Array, far: float) -> void:
	var tiles := {}
	for t: Transform3D in where:
		var k := Vector2i(floori(t.origin.x / 48.0), floori(t.origin.z / 48.0)); if not tiles.has(k): tiles[k] = []
		tiles[k].append(t)
	for k in tiles:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = tiles[k].size()
		for i in tiles[k].size(): mm.set_instance_transform(i, tiles[k][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = far; root.add_child(mi)

# ───────────── the terraces ─────────────
## Where the stair up the spine crosses the edge of terrace i.
static func spine(i: float) -> float: return 0.085 * sin(i * 0.62 + 0.4)

## A whole hillside of paddies: sixteen steps bent round every fold of the hill, some flooded, some green, some ripe, with a
## stair winding up its back like a dragon's, stilt houses among the rice and a wheel turning at its foot.
static func _paddies(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var f: Dictionary = frames.terraces; var yaw := B.get_euler().y; var o := c + B * Vector3(HILL.x, 0, HILL.y); var rng := RandomNumberGenerator.new(); rng.seed = 1406
	var wall := SiteKit.tone("mossy_stone_wall", 2.6, Color(0.74, 0.72, 0.58), "paddywall", 0.7, 0.0); var bank := SiteKit.tone("leafy_grass", 2.2, Color(0.62, 0.62, 0.36), "paddybank", 0.75, 0.0); var bund := SiteKit.tone("leafy_grass", 1.6, Color(0.8, 0.9, 0.5), "bund", 0.5, 0.0); var soil := SiteKit.tone("stony_dirt_path", 2.4, Color(1.0, 0.86, 0.62), "paddysoil", 0.6, 0.0)
	var wet := Mats.plain(Color("5f7c7e"), 0.05, 0.42, "paddy"); var beds := [wet, wet, SiteKit.tone("leafy_grass", 1.0, Color(0.6, 0.82, 0.32), "paddygreen", 0.4, 0.0), SiteKit.tone("leafy_grass", 1.0, Color(1.35, 1.1, 0.42), "paddygold", 0.4, 0.0)]
	var P := func(i: float, a: float, y: float, inset := 0.0) -> Vector3: var r := contour(a, i) - inset; return o + B * Vector3(sin(a) * r, y, cos(a) * r)
	var M := 104; var A := 2.06; var solid_ := PackedVector3Array(); var rice := [[], [], [], []]; var houses := [[0.60, 4], [0.76, 4], [0.68, 6], [0.90, 6], [0.50, 6], [-0.66, 8], [-0.50, 9], [-0.98, 4], [-0.82, 4], [1.25, 9]]
	for i in STEPS:
		var y := (i + 1) * STEP_H; var last := i == STEPS - 1; var k := 0
		while k < M:   # one field after another along the terrace
			var n := mini(rng.randi_range(6, 13), M - k); if M - k - n < 4: n = M - k
			var roll := sin(i * 1.7 + k * 0.11) * 0.5 + 0.5 + rng.randf_range(-0.22, 0.22); var crop := 0 if roll < 0.3 else (1 if roll < 0.5 else (2 if roll < 0.84 else 3)); var V := PackedVector3Array(); var N := PackedVector3Array(); var R := PackedVector3Array(); var RN := PackedVector3Array(); var E := PackedVector3Array(); var EN := PackedVector3Array()
			for j in range(k, k + n):
				var a0 := lerpf(-A, A, float(j) / M); var a1 := lerpf(-A, A, float(j + 1) / M); var out := B * Vector3(sin(a0), 0, cos(a0))
				var foot0: Vector3 = P.call(i, a0, y - STEP_H - (0.8 if i == 0 else 0.1)); var foot1: Vector3 = P.call(i, a1, y - STEP_H - (0.8 if i == 0 else 0.1)); var lip0: Vector3 = P.call(i, a0, y, 0.34); var lip1: Vector3 = P.call(i, a1, y, 0.34); var up := Vector3(0, 0.17, 0)
				var back0: Vector3 = o + Vector3(0, y, 0) if last else P.call(i + 1, a0, y, 0.0); var back1: Vector3 = back0 if last else P.call(i + 1, a1, y, 0.0)
				_quad(R, RN, foot0, foot1, lip1 + up, lip0 + up, out); solid_.append_array([foot0, foot1, lip1, foot0, lip1, lip0])
				if last: _tri(E, EN, lip0, lip1, back0, Vector3.UP); solid_.append_array([lip0, lip1, back0]); continue
				var in0: Vector3 = P.call(i, a0, y, 0.84); var in1: Vector3 = P.call(i, a1, y, 0.84)
				_quad(E, EN, lip0 + up, lip1 + up, in1 + up, in0 + up, Vector3.UP); _quad(E, EN, in0 + up, in1 + up, in1 - up, in0 - up, -out); _quad(V, N, in0 + Vector3(0, 0.02, 0), in1 + Vector3(0, 0.02, 0), back1 + Vector3(0, 0.02, 0), back0 + Vector3(0, 0.02, 0), Vector3.UP); solid_.append_array([lip0, lip1, back1, lip0, back1, back0])
				if crop == 0: continue
				var wide := in0.distance_to(back0); var span := in0.distance_to(in1); var gap: float = [0.0, 1.15, 0.86, 0.86][crop]
				for r in int(wide / gap):
					for t in maxi(1, int(span / gap)):
						var u := (t + rng.randf_range(0.2, 0.8)) / maxi(1, int(span / gap)); var g: Vector3 = (in0.lerp(in1, u)).lerp(back0.lerp(back1, u), (r + rng.randf_range(0.3, 0.7)) * gap / wide)
						var am := lerpf(a0, a1, u); if absf(am - spine(i + 0.5)) * contour(am, i) < 4.2: continue
						if houses.any(func(q): return absi(q[1] - i) < 1 and absf(q[0] - am) * contour(am, i) < 4.4): continue
						rice[crop].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), g))
			b._push(wall if rng.randf() < 0.22 else bank, R, RN); b._push(bund if not last else soil, E, EN); if not last: b._push(beds[crop], V, N)
			if not last and k > 0: var a := lerpf(-A, A, float(k) / M); b.beam(P.call(i, a, y + 0.06, 0.6), P.call(i + 1, a, y + 0.06, 0.0), 0.5, bund, 0.24)
			k += n
	var sh := ConcavePolygonShape3D.new(); sh.set_faces(solid_); sh.backface_collision = true; b.shapes.append([sh, Transform3D.IDENTITY])
	for q: Array in [[1, 0.42, 0.34, Color(0.66, 0.95, 0.36)], [2, 0.8, 0.5, Color(0.62, 0.9, 0.34)], [3, 0.86, 0.6, Color(1.5, 1.2, 0.5)]]: strew(b.root, tuft(q[1], q[2]), Mats.pbr("leafy_grass", 0.8, q[3], -1.0, "tuft%d" % q[0], true, 0.3), rice[q[0]], 125.0)
	# the stair: ramp, landing on the terrace's edge, ramp
	var from: Vector3 = P.call(0, spine(0), 0.0, -5.2); from.y = Terrain.h(from.x, from.z) + 0.03
	for i in STEPS:
		var edge: Vector3 = P.call(i, spine(i), (i + 1) * STEP_H + 0.03, 0.2); var flat := Vector3(edge.x - from.x, 0, edge.z - from.z).normalized(); var near := edge - flat * 0.6
		stair(b, from, near, 2.7, Mats.stone(), 2.4); b.box(Vector3(2.9, 2.2, 0.95), edge - flat * 0.095 - Vector3(0, 1.1, 0), Mats.stone(), atan2(flat.x, flat.z)); var side := Vector3.UP.cross(flat)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(0.42, 1.5, 0.42), near + side * s * 1.62 - Vector3(0, 0.45, 0), Mats.wall_stone(), atan2(flat.x, flat.z), false)
			if i % 3 == 1: d.path_light(P.call(i, spine(i) + s * 3.4 / contour(spine(i), i), (i + 1) * STEP_H + 0.1, 0.6), 0.95, Color("ffd09a"), 0.8)
		from = edge + flat * 0.34
	# a stream from level to level, down to the wheel
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var run := PackedVector3Array(); var runn := PackedVector3Array(); var sa := -0.36
	for i in STEPS - 1:
		var y := (i + 1) * STEP_H; var hw := 1.0; var dr := contour(sa, i); var e := hw / dr
		var q := [P.call(i, sa - e, y + 0.22, -0.12), P.call(i, sa + e, y + 0.22, -0.12), P.call(i, sa + e, y - STEP_H, -0.45), P.call(i, sa - e, y - STEP_H, -0.45)]; var uv := [Vector2(0, 0.0), Vector2(1, 0.0), Vector2(1, 0.8), Vector2(0, 0.8)]
		for k: int in [0, 1, 2, 0, 2, 3]: st.set_normal(Vector3.UP); st.set_uv(uv[k]); st.add_vertex(q[k])
		_quad(run, runn, P.call(i, sa - e, y + 0.2, 0.0), P.call(i, sa + e, y + 0.2, 0.0), P.call(i + 1, sa + e, y + 0.2, 0.0), P.call(i + 1, sa - e, y + 0.2, 0.0), Vector3.UP)
		for s: float in [-1.0, 1.0]: b.lump(P.call(i, sa + s * e * 1.35, y + 0.1, 0.3), Vector3(0.9, 0.8, 1.1), i * 3 + int(s), Mats.wall_stone(), bund, 6)
	b._push(Grounds._water(Color("4a7476")), run, runn); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = falling(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.root.add_child(mi)
	_wheel(b, P.call(0, sa, 0.0, -2.7), yaw + sa)
	for q: Array in houses: var i: int = q[1]; _stilts(b, d, P.call(i, q[0], (i + 1) * STEP_H, 2.6), yaw + q[0], int(q[0] * 10.0) + i)
	_buffalo(b, P.call(1, 0.33, 2 * STEP_H, 2.6), yaw + 1.9); _buffalo(b, P.call(0, -0.22, STEP_H, 2.4), yaw - 1.2)
	for q: Array in [[2, -0.18], [5, 0.34], [8, -0.26], [11, 0.3]]: _scarecrow(b, P.call(q[0], q[1], (q[0] + 1) * STEP_H, 1.7), yaw + q[1])
	for q: Array in [[2, 0.36], [7, 0.42], [4, -0.52]]:   # sheaves drying on a rack
		var p: Vector3 = P.call(q[0], q[1], (q[0] + 1) * STEP_H, 2.2); var S := Basis(Vector3.UP, yaw + q[1]); var straw := SiteKit.tone("forest_leaves_02", 0.9, Color(1.5, 1.25, 0.72), "sheaf", 0.4, 0.0)
		for x: float in [-1.8, 1.8]: b.beam(p + S * Vector3(x, 0, 0.4), p + S * Vector3(x, 1.7, 0), 0.1, Mats.dark_wood()); b.beam(p + S * Vector3(x, 0, -0.4), p + S * Vector3(x, 1.7, 0), 0.1, Mats.dark_wood())
		b.beam(p + S * Vector3(-2.1, 1.65, 0), p + S * Vector3(2.1, 1.65, 0), 0.1, Mats.dark_wood()); for j in 7: b.turn(p + S * Vector3(-1.6 + j * 0.53, 0.55, 0), [[0, 0.26], [0.5, 0.2], [0.95, 0.09], [1.15, 0.12]], straw, 7)
	_keep("terraces", [[0, -92, 62], [-46, -92, 44], [46, -92, 44], [0, -50, 26], [-72, -84, 24], [72, -84, 24]])
	SkyIsle.cards(b, [[c + B * Vector3(-50, 26, -76), 34.0], [c + B * Vector3(46, 21, -70), 30.0], [c + B * Vector3(10, 37, -104), 40.0], [c + B * Vector3(-14, 16, -50), 22.0], [c + B * Vector3(76, 12, -60), 28.0]])

## A farmhouse on stilts, its back to the hill.
static func _stilts(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, seed: int) -> void:
	var B := Basis(Vector3.UP, yaw); var hw := 3.1 + 0.4 * (seed % 2); var hd := 1.9; var y := 1.9; var wood := Mats.dark_wood(); var L := func(x: float, h: float, z: float) -> Vector3: return p + B * Vector3(x, h, z)
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 1.0]: b.cyl(0.14, 0.16, y + 2.7, L.call(x * hw, (y + 2.7) * 0.5 - 0.2, z * hd + 0.5), wood, 7, z > 0.0)
	b.box(Vector3(hw * 2.0 + 0.7, 0.2, hd * 2.0 + 2.1), L.call(0, y, 0.9), wood, yaw); b.box(Vector3(hw * 2.0, 2.5, hd * 2.0 - 0.3), L.call(0, y + 1.3, 0.35), SiteKit.tone("wood_floor_worn", 1.8, Color(0.98, 0.78, 0.56), "farm", 0.6, 0.0), yaw); b.box(Vector3(hw * 1.2, 1.7, hd * 2.0 - 0.6), L.call(0.5, 0.85, 0.3), Mats.wall_stone(), yaw)
	for x: float in [-0.6, 0.55]: b.lattice(L.call(x * hw, y + 0.95, hd + 0.24), yaw, 1.3, 1.0, lit(Color("ffbe70"), 0.75), 3, 3)
	b.box(Vector3(0.95, 1.9, 0.1), L.call(-0.03 * hw, y + 1.05, hd + 0.23), wood, yaw, false); hand_rail(b, L.call(-hw - 0.3, y + 0.1, hd + 1.4), L.call(hw + 0.3, y + 0.1, hd + 1.4), 0.8, wood)
	Outlands._gable(b, L.call(0, y + 2.55, 0.5), yaw, hw + 0.9, hd + 1.35, 1.9, Outlands.thatch_mat); d.lantern(L.call(hw - 0.3, y + 2.3, hd + 0.9), yaw, 0.6)
	for i in 3: b.beam(L.call(-hw + 0.4 + i * 0.5, y + 2.2, hd + 0.7), L.call(-hw + 0.4 + i * 0.5, y + 1.3, hd + 0.7), 0.14, SiteKit.tone("forest_leaves_02", 0.9, Color(1.7, 1.2, 0.5), "corn", 0.3, 0.0))

static func _wheel(b: SiteKit, p: Vector3, yaw: float) -> void:
	var B := Basis(Vector3.UP, yaw + PI * 0.5); var wood := Mats.dark_wood(); var o := p + Vector3(0, 2.7, 0); var ax := B.z
	for s: float in [-0.55, 0.55]: SkyIsle.hoop(b, o + ax * s, B, 2.6, 0.17, wood, 20); SkyIsle.hoop(b, o + ax * s, B, 1.1, 0.12, wood, 10)
	for i in 12:
		var e := B * Vector3(cos(i * TAU / 12.0), sin(i * TAU / 12.0), 0); b.box(Vector3(0.12, 0.6, 1.2), o + e * 2.55, SiteKit.tone("wood_floor_worn", 1.6, Color(0.9, 0.72, 0.5), "paddle", 0.6, 0.0), 0.0, false)
		for s: float in [-0.5, 0.5]: b.beam(o + ax * s, o + ax * s + e * 2.6, 0.1, wood)
	b.beam(o - ax * 1.5, o + ax * 1.5, 0.26, wood); for s: float in [-1.35, 1.35]: b.beam(p + ax * s + B.x * 1.3 - Vector3(0, 0.3, 0), o + ax * s, 0.24, wood); b.beam(p + ax * s - B.x * 1.3 - Vector3(0, 0.3, 0), o + ax * s, 0.24, wood)
	solid(b, Vector3(4.6, 5.0, 1.6), Transform3D(B, o)); b.turn(p + Vector3(0, -0.05, 0), [[-0.3, 3.0], [0.06, 2.9]], Grounds._water(Color("4a7476")), 16); for i in 11: b.lump(p + _dir(i * TAU / 11.0) * 3.0, Vector3(1.1, 0.7, 0.9), 20 + i, Mats.wall_stone(), moss(), 7)

static func _buffalo(b: SiteKit, p: Vector3, yaw: float) -> void:
	var hide := SiteKit.tone("rough_linen", 0.9, Color(0.42, 0.36, 0.34), "buffalo", 0.5, 0.0); var horn := Mats.plain(Color("5c5346"), 0.8, 0.0, "horn"); var B := Basis(Vector3.UP, yaw); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	b.tube([L.call(0, 1.1, -1.25), L.call(0, 1.18, -0.9), L.call(0, 1.12, 0), L.call(0, 1.25, 0.75), L.call(0, 1.2, 1.15), L.call(0, 1.18, 1.5)], [0.3, 0.56, 0.62, 0.58, 0.36, 0.27], hide, 9); b.tube([L.call(0, 1.22, 1.4), L.call(0, 1.08, 1.8), L.call(0, 0.82, 2.12)], [0.3, 0.27, 0.17], hide, 8)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.85, 0.75]: b.tube([L.call(x * 0.33, 1.0, z), L.call(x * 0.34, 0.5, z), L.call(x * 0.34, -0.05, z + 0.05)], [0.24, 0.14, 0.13], hide, 6)
		b.tube([L.call(x * 0.18, 1.4, 1.6), L.call(x * 0.62, 1.5, 1.5), L.call(x * 0.86, 1.68, 1.15), L.call(x * 0.74, 1.8, 0.8)], [0.1, 0.09, 0.06, 0.01], horn, 6); b.lump(L.call(x * 0.36, 1.24, 1.55), Vector3(0.36, 0.14, 0.2), 4, hide, null, 5)
	b.tube([L.call(0, 1.3, -1.25), L.call(0.05, 0.95, -1.5), L.call(0.02, 0.5, -1.45)], [0.06, 0.05, 0.03], hide, 5); post(b, L.call(0, 0, 0), 0.8, 1.6)
static func _scarecrow(b: SiteKit, p: Vector3, yaw: float) -> void:
	var B := Basis(Vector3.UP, yaw + 0.3); var wood := Mats.dark_wood(); var rag := Mats.plain(Color("6a4630"), 1.0, 0.0, "rag"); var straw := SiteKit.tone("forest_leaves_02", 0.9, Color(1.5, 1.25, 0.72), "sheaf", 0.4, 0.0)
	b.beam(p, p + Vector3(0, 2.1, 0), 0.09, wood); b.beam(p + B * Vector3(-0.85, 1.5, 0), p + B * Vector3(0.85, 1.55, 0), 0.08, wood); b.turn(p, [[0.75, 0.42], [1.3, 0.24], [1.62, 0.2]], rag, 7); for s: float in [-1.0, 1.0]: b.box(Vector3(0.6, 0.36, 0.06), p + B * Vector3(s * 0.52, 1.4, 0), rag, yaw + 0.3, false)
	b.lump(p + Vector3(0, 1.86, 0), Vector3(0.36, 0.42, 0.36), 3, straw, null, 7); b.turn(p + Vector3(0, 1.95, 0), [[0, 0.52], [0.05, 0.5], [0.32, 0.04]], straw, 10)

# ───────────── the stone forest ─────────────
## A blade of limestone the rain has been at for ages: flutes down its sides, an edge for a top, waists where the soil once
## stood. `way` turns its flat side; every blade in the forest was split along the same joints, so they stand in ranks.
static func needle(b: SiteKit, p: Vector3, r: float, h: float, way: float, seed: int, mat: Material, cap: Material = null, n := 12, thin := 0.6, collide := true) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var S := Basis(Vector3.UP, way); var flute := []
	for i in n: flute.append((1.1 if i % 2 == 0 else 0.76) * rng.randf_range(0.88, 1.1))
	var lean := S * Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.05, 0.05)) * h; var split := rng.randf_range(-0.35, 0.35); var rings := []; var hull := PackedVector3Array()
	for q: Array in [[0.0, 1.12], [0.1, 0.9], [0.17, 0.98], [0.4, 0.93], [0.46, 0.82], [0.66, 0.8], [0.8, 0.64], [0.91, 0.42], [1.0, 0.13]]:
		var l := PackedVector3Array(); var t: float = q[0]
		for i in n:
			var a := i * TAU / n; var m: float = r * q[1] * lerpf(flute[i], 1.0, t * 0.35) * rng.randf_range(0.95, 1.05)
			var jag: float = (0.1 * sin(a + split * 5.0) + 0.07 * (1.0 if i % 2 == 0 else -1.0)) * smoothstep(0.62, 1.0, t)
			l.append(p + lean * t * t + S * Vector3(cos(a) * m, 0, sin(a) * m * thin) + Vector3(0, h * (t + jag), 0))
		rings.append(l); if t in [0.0, 0.17, 0.46, 0.8, 1.0]: hull.append_array(l)
	b.skin(rings, mat, cap, 0.5)
	if collide: b._hull(hull)

const MESA := Vector3(-41, 24, 5.6)    # x, z, radius of the tall rock with the pavilion on it
const POOL := Vector3(-35, -9, 8.0)    # the Sword-Washing Pool
const FOREST_PINES := [[-13.0, 36.0, 1.1], [17.0, 34.0, 0.9], [-24.0, -20.0, 1.0], [24.0, -19.0, 1.1], [42.0, 10.0, 0.9]]   # x, z, size
## Nine hundred and more blades of grey stone in close ranks, with lanes winding between them: a stone that never fell wedged
## over the way in, a pool with swords of rock standing in it, a rock to climb for the view.
static func _forest(b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var f: Dictionary = frames.spires; var yaw := B.get_euler().y; var rng := RandomNumberGenerator.new(); rng.seed = 10000; b.far = 900.0
	var stones := [rock(Color(1.04, 1.06, 1.06), "karst", 0.78), rock(Color(0.84, 0.87, 0.89), "karstdark", 0.8), rock(Color(1.2, 1.18, 1.12), "karstpale", 0.7)]; var green := moss(); var joint := yaw + 0.5
	var at := func(x: float, z: float, dy := 0.0) -> Vector3: var g: Vector2 = f.p + f.ax * x + f.az * z; return Vector3(g.x, Terrain.h(g.x, g.y) + dy, g.y)
	var road := func(x: float, z: float) -> bool: var g: Vector2 = f.p + f.ax * x + f.az * z; return Terrain.path_at(g.x, g.y) > 0.02
	var free := func(x: float, z: float, r: float) -> bool:   # how close stone may stand to the lanes and grounds
		var q := Vector2(x, z)
		if q.length() < 16.0 + r * 1.4 or q.distance_to(Vector2(30, 0)) < 11.6 + r or q.distance_to(Vector2(0, 62)) < 24.0 + r or q.distance_to(Vector2(MESA.x, MESA.y)) < MESA.z + 5.4 + r or q.distance_to(Vector2(POOL.x, POOL.y)) < POOL.z + 1.6 + r: return false
		if absf(x) < 4.6 + r and z > 0.0 and z < 64.0: return false                                   # in from the valley
		if absf(x - 0.35 * (z + 20.0) * sin(z * 0.06)) < 3.0 + r * 0.8 and z < -20.0: return false      # out at the back, past the road
		if absf(z - (0.13 * (x + 24.0) + 9.0)) < 2.4 + r * 0.6 and x < -20.0 and x > -46.0: return false   # to the pavilion's rock and the pool
		for p: Array in FOREST_PINES: if q.distance_to(Vector2(p[0], p[1])) < 3.4 + r: return false
		for k in 8: if road.call(x + cos(k * TAU / 8.0) * (r + 2.4), z + sin(k * TAU / 8.0) * (r + 2.4)): return false
		return not road.call(x, z)
	var put := []   # [x, z, r] of all that stands, so nothing grows into anything
	var stand := func(x: float, z: float, r: float, h: float, seed: int, near := 0.72) -> bool:
		if not free.call(x, z, r): return false
		for q: Array in put: if Vector2(x - q[0], z - q[1]).length() < (r + q[2]) * near: return false
		put.append([x, z, r]); var m: Material = stones[[0, 0, 1, 2][seed % 4]]; needle(b, at.call(x, z, -1.2), r, h + 1.2, joint + rng.randf_range(-0.22, 0.22), seed, m, green if h > 5.0 and seed % 3 != 0 else null, 12 if r > 1.6 else 8, rng.randf_range(0.5, 0.78)); return true
	var made := 0
	for i in 17:   # giants shoulder to shoulder round the clearing
		var a := i * TAU / 17.0 + 0.2; var h := rng.randf_range(24.0, 38.0); var r := h * 0.105; if stand.call(cos(a) * (26.5 + r + 3.0 * (i % 2)), sin(a) * (26.5 + r + 3.0 * (i % 2)), r, h, 9000 + i * 4 + (i % 3)): made += 1
	for i in 78:   # the ranks: a few giants, their seconds, and the splinters round their feet
		var a := i * 2.39996 + 0.4; var R := 31.0 + 96.0 * sqrt((i + 0.5) / 78.0); var x := cos(a) * R; var z := sin(a) * R
		if z > 82.0 or z < -112.0: continue
		var tall := lerpf(22.0, 46.0, clampf((R - 30.0) / 50.0, 0.0, 1.0)) * rng.randf_range(0.75, 1.15) * (1.0 if z < 40.0 else 0.62); var keep := made
		for k in 13:
			var u := rng.randf() * TAU; var o := (0.0 if k == 0 else rng.randf_range(3.5, 13.0)); var big := 1.0 if k == 0 else (rng.randf_range(0.5, 0.85) if k < 5 else rng.randf_range(0.12, 0.42)); var h := tall * big; var r := clampf(h * rng.randf_range(0.085, 0.12), 0.55, 4.6)
			if stand.call(x + cos(u) * o, z + sin(u) * o * 0.8, r, h, i * 40 + k): made += 1
		if made - keep > 2: _keep("spires", [[x, z, 10.0]])
	for i in 170:   # slim ones that stand out into the clearing and fill the gaps between the ranks
		var a := i * 2.39996 + 1.1; var R := 18.0 + 70.0 * sqrt((i + 0.5) / 170.0) + rng.randf_range(-2.0, 2.0); var h := rng.randf_range(7.0, 13.0) * lerpf(0.8, 2.0, clampf((R - 18.0) / 40.0, 0.0, 1.0))
		if stand.call(cos(a) * R, sin(a) * R, clampf(h * 0.1, 0.7, 2.4), h, 7000 + i, 0.95): made += 1
	for i in 560:   # and shards along every lane
		var a := rng.randf() * TAU; var R := rng.randf_range(17.0, 96.0); var h := rng.randf_range(1.6, 6.5)
		if stand.call(cos(a) * R, sin(a) * R, h * 0.15 + 0.15, h, 5000 + i, 1.0): made += 1
	print("Stone Forest: %d spires" % made)
	# the way in: two blades leaning together, and the stone that never fell
	for s: float in [-1.0, 1.0]:
		var foot: Vector3 = at.call(s * 6.4, 30.0, -1.0); var top: Vector3 = at.call(s * 2.9, 30.0, 15.5); var rings := []; var hull := PackedVector3Array()
		for q: Array in [[0.0, 3.1], [0.12, 2.7], [0.2, 2.9], [0.45, 2.5], [0.52, 2.15], [0.74, 1.9], [0.9, 1.3], [1.06, 0.5]]:
			var l := PackedVector3Array(); for i in 12: var a := i * TAU / 12.0; var m: float = q[1] * (1.12 if i % 2 == 0 else 0.8) * rng.randf_range(0.93, 1.07); l.append(foot.lerp(top, q[0]) + B * Vector3(cos(a) * m, 0, sin(a) * m * 0.8))
			rings.append(l); hull.append_array(l)
		b.skin(rings, stones[0], green, 0.5); b._hull(hull)
	b.lump(at.call(0.0, 30.0, 12.6), Vector3(5.2, 3.6, 4.2), 77, stones[2], green, 10, true)
	var slab: Vector3 = at.call(9.6, 33.6, -0.3); b.box(Vector3(3.6, 5.2, 0.9), slab + Vector3(0, 2.4, 0), stones[1], yaw - 0.25); b.box(Vector3(4.4, 0.7, 1.6), slab + Vector3(0, 0.3, 0), Mats.wall_stone(), yaw - 0.25, false)
	Grounds._text(b, slab + Basis(Vector3.UP, yaw - 0.25) * Vector3(0, 3.4, 0.47), Basis(Vector3.UP, yaw - 0.25), "石", Color("a8281c"), 1.7); Grounds._text(b, slab + Basis(Vector3.UP, yaw - 0.25) * Vector3(0, 1.6, 0.47), Basis(Vector3.UP, yaw - 0.25), "林", Color("a8281c"), 1.7)
	for s: float in [-1.0, 1.0]: d.fire_bowl(at.call(s * 3.9, 34.4), Color("ffb060"), 1.0, s < 0.0)
	# the Sword-Washing Pool: black water, blades standing in it
	var pool: Vector3 = at.call(POOL.x, POOL.y, 0.04); b.turn(pool, [[-0.3, POOL.z + 0.4], [0.03, POOL.z]], Grounds._water(Color("22444a")), 30)
	for i in 34:
		var a := i * TAU / 34.0; if absf(angle_difference(a, 0.9)) < 0.3: continue
		b.lump(pool + B * _dir(a) * (POOL.z + 0.25), Vector3(rng.randf_range(1.2, 2.2), rng.randf_range(0.7, 1.5), 1.2), 800 + i, stones[i % 3], green, 7)
	for q: Array in [[-2.6, -2.8, 1.9, 19.0], [1.6, -4.2, 1.2, 11.0], [-4.9, 0.2, 1.1, 9.0], [3.9, -1.2, 0.8, 6.0], [-1.0, 1.8, 0.5, 2.6]]: needle(b, pool + B * Vector3(q[0], -0.6, q[1]), q[2], q[3], joint, int(q[3]) * 7, stones[1] if q[3] > 10.0 else stones[0], green, 12, 0.6)
	var sw := pool + B * Vector3(1.0, 0.1, 3.4); b.beam(sw - Vector3(0, 0.4, 0), sw + B * Vector3(0.3, 1.5, 0.1), 0.16, _s("steel"), 0.05); b.beam(sw + B * Vector3(0.3, 1.5, 0.1), sw + B * Vector3(0.4, 2.0, 0.13), 0.07, Mats.lacquer()); b.beam(sw + B * Vector3(0.02, 1.53, 0.1), sw + B * Vector3(0.6, 1.44, 0.1), 0.09, _s("gold"))
	# the rock with the view, a stair cut round it, a bridge of planks to its neighbour
	var m0: Vector3 = at.call(MESA.x, MESA.y, 0.0); var H := 14.0; var rr := MESA.z
	var mr := []; var bite := []; for i in 18: bite.append(rng.randf_range(0.82, 1.0) if i % 2 else 1.0)
	for q: Array in [[-1.5, 1.14], [2.0, 1.04], [2.8, 0.96], [5.6, 1.0], [6.3, 0.92], [9.2, 0.98], [9.9, 0.9], [H - 0.9, 1.02], [H, 0.97]]:
		var l := PackedVector3Array(); for i in 18: var a := i * TAU / 18.0; l.append(m0 + _dir(a) * rr * q[1] * lerpf(bite[i], 1.0, 0.0 if q[0] < H - 1.0 else 0.8) + Vector3(0, q[0], 0))
		mr.append(l)
	b.skin(mr, stones[0], green, 0.6); post(b, m0 - Vector3(0, 1.5, 0), rr * 0.97, H + 1.5); b.ring(m0 + Vector3(0, H + 0.03, 0), 0.0, rr * 0.95, Mats.court_floor(), 0.1, 24)
	_spiral(b, m0, B, -0.35, 4.7, rr * 0.93, rr + 2.3, H + 0.03, Mats.stone())
	_kiosk(b, m0 + Vector3(0, H + 0.02, 0), 2.7, 3.5); d.lantern(m0 + Vector3(0, H + 3.1, 0), 0.0, 0.9)
	var m1: Vector3 = at.call(MESA.x - 17.0, MESA.y + 7.0, 0.0); m1.y = m0.y; b.turn(m1, [[-7.0, 4.8], [-1.5, 4.4], [H * 0.3, 3.7], [H * 0.36, 3.95], [H * 0.7, 3.4], [H - 0.4, 3.7], [H, 3.5]], stones[1], 12); post(b, m1 - Vector3(0, 7.0, 0), 3.6, H + 7.0); cliff_pine(b, m1 + B * Vector3(-1.2, H, 0.6), 1.05, 31); b.ring(m1 + Vector3(0, H + 0.03, 0), 0.0, 3.3, green, 0.1, 18); d.path_light(m1 + B * Vector3(0.6, H, -1.9), 0.9)
	var to := (m1 - m0); to.y = 0.0; to = to.normalized(); plank_bridge(b, m0 + to * (rr * 0.97 + 0.02) + Vector3(0, H + 0.03, 0), m1 - to * 3.62 + Vector3(0, H + 0.03, 0), 1.9, 0.75)
	var puffs := []
	for i in 26: var a := i * 2.4; var R := 26.0 + 84.0 * sqrt((i + 0.5) / 26.0); puffs.append([at.call(cos(a) * R, sin(a) * R, 3.0 + 5.0 * (i % 4)), rng.randf_range(16.0, 30.0), 0.26])
	SkyIsle.cards(b, puffs)
	for q: Array in FOREST_PINES: cliff_pine(d, at.call(q[0], q[1], 0.0), q[2], int(q[0]) + 90)
	_keep("spires", [[MESA.x, MESA.y, 9.0], [POOL.x, POOL.y, 9.0], [0, 30, 9.0], [m1.x * 0.0 + MESA.x - 17.0, MESA.y + 7.0, 5.0]])

## A pavilion with a step up into its open side (its floor lies 0.4 above p).
static func _kiosk(b: SiteKit, p: Vector3, r: float, h: float) -> void: SkyIsle.kiosk(b, p, r, h); b.steps(p - Vector3(0, 0, r + 0.6), PI, 2.2, 0.4, 0.95)

## Planks on ropes, sagging a little.
static func plank_bridge(b: SiteKit, a: Vector3, z: Vector3, w: float, sag: float) -> void:
	var n := maxi(4, roundi(a.distance_to(z) / 1.6)); var pts := []; var wood := SiteKit.tone("wood_floor_worn", 1.6, Color(0.86, 0.68, 0.5), "plank", 0.7, 0.0); var rope := Grounds._rope(); var yaw := atan2(z.x - a.x, z.z - a.z); var side := Vector3.UP.cross((z - a).normalized()).normalized() * w * 0.5
	for i in n + 1: var t := float(i) / n; pts.append(a.lerp(z, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	for i in n:
		var p: Vector3 = pts[i]; var q: Vector3 = pts[i + 1]; var dir := (q - p).normalized(); var x := Vector3.UP.cross(dir).normalized(); var up := dir.cross(x); solid(b, Vector3(w, 0.4, p.distance_to(q) + 0.14), Transform3D(Basis(x, up, dir), (p + q) * 0.5 - up * 0.2))
		for k in 4: b.box(Vector3(w, 0.09, p.distance_to(q) * 0.22), p.lerp(q, (k + 0.5) / 4.0) - Vector3(0, 0.05, 0), wood, yaw, false)
		for s: float in [-1.0, 1.0]:
			b.beam(p + side * s - Vector3(0, 0.08, 0), q + side * s - Vector3(0, 0.08, 0), 0.11, rope); b.beam(p + side * s + Vector3(0, 1.0, 0), q + side * s + Vector3(0, 1.0, 0), 0.09, rope); b.beam(p + side * s, p + side * s + Vector3(0, 1.0, 0), 0.05, rope)
			solid(b, Vector3(0.12, 1.1, p.distance_to(q)), Transform3D(Basis(x, up, dir), (p + q) * 0.5 + side * s + Vector3(0, 0.55, 0)))

# ───────────── the lake ─────────────
## Water enough to swim and row in. A seven-storeyed pagoda on its own isle, reached over a bridge like a rising moon; the
## Moonlit Islet at the end of nine turns; a tea kiosk halfway to the far shore, and three stone lamps standing in the deep.
static func _lake(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var yaw := B.get_euler().y; var rng := RandomNumberGenerator.new(); rng.seed = 77; var level := -0.6; var white := Grounds._pale(); var stone := Mats.wall_stone(); var red := Mats.lacquer(); var green := moss(); var cliff := rock()
	var f: Dictionary = frames.pagoda; var moon := Color("dfe6ff")
	var ground := func(x: float, z: float) -> Vector3: var g: Vector2 = f.p + f.ax * x + f.az * z; return Vector3(g.x, Terrain.h(g.x, g.y), g.y)
	sheet(w, b, "pagoda", Color("17323f"), Color("41696f"), Color("a4b4be"))
	pagoda(b, L.call(8, 0, -70), yaw + PI / 8.0, 7, 6.0, 4.5, lit(Color("ffc070"), 0.85), 0.88)
	for k in 16:   # the isle's rim: a white balustrade, open where the bridges land
		var a := k * TAU / 16.0; var a1 := (k + 1) * TAU / 16.0; var m := B.inverse() * (B * _dir((a + a1) * 0.5))
		if absf(m.x) < 0.24 and m.z > 0.0 or (m.x > 0.8 and m.z > 0.05): continue
		b.balustrade(L.call(8.0 + cos(a) * 14.6, 0.0, -68.0 + sin(a) * 14.6), L.call(8.0 + cos(a1) * 14.6, 0.0, -68.0 + sin(a1) * 14.6), 3.0, true, white, white)
	b.lane(L.call(7.4, 0.05, -52.6), L.call(8.0, 0.05, -60.6), 4.4); b.stamp("censer", L.call(8, 0.02, -56.8), yaw, Vector3.ONE * 1.3)
	var stair_a := L.call(8.0, 0.02, -58.9) as Vector3; stair(b, stair_a, L.call(8.0, 1.12, -61.86), 4.4, white, 0.0)
	for s: float in [-1.0, 1.0]: b.path_light(L.call(8.0 + s * 4.2, 0.0, -57.0), 1.2, moon); b.path_light(L.call(4.2 + s * 3.4, 0.0, -23.0), 1.2, moon)
	arch_bridge(b, L.call(4.2, 0.03, -25.0), L.call(7.2, 0.03, -52.4), 4.4, 5.4, white, level)
	# nine turns to the islet; a demon walks only in straight lines
	zigzag(b, d, L.call(-18.0, 0.05, -17.0), L.call(-40.4, 0.05, -33.6), 9, 2.3, 2.6, moon)
	# the long covered bridge to the kiosk, and the low one ashore
	var ka := L.call(21.6, 0.05, -62.3) as Vector3; var kz := L.call(52.0, 0.05, -46.9) as Vector3; var kd := (kz - ka).normalized(); var side := Vector3.UP.cross(kd); var span := ka.distance_to(kz); var ky := atan2(kd.x, kd.z); var bays := 9
	b.box(Vector3(3.6, 0.36, span), (ka + kz) * 0.5 - Vector3(0, 0.18, 0), Mats.dark_wood(), ky)
	for i in bays + 1:
		for s: float in [-1.0, 1.0]:
			var p := ka.lerp(kz, float(i) / bays) + side * s * 1.6; b.cyl(0.14, 0.16, 3.3, p + Vector3(0, 1.6, 0), red, 8); b.cyl(0.24, 0.26, 3.4, p - Vector3(0, 1.9, 0), stone, 8, false); b.box(Vector3(0.34, 0.3, 0.34), p + Vector3(0, 0.12, 0), stone, ky, false)
			if i < bays: var q := ka.lerp(kz, (i + 1.0) / bays) + side * s * 1.6; b.rail(p, q, 0.9); b.beam(p + Vector3(0, 3.1, 0), q + Vector3(0, 3.1, 0), 0.24, red); b.beam(p + Vector3(0, 2.75, 0), q + Vector3(0, 2.75, 0), 0.12, _s("trim"))
		if i % 2 == 1: d.lantern(ka.lerp(kz, float(i) / bays) + Vector3(0, 2.95, 0), ky, 0.8, Color("ffc98a"), 0.7)
	b.roof((ka + kz) * 0.5 + Vector3(0, 3.25, 0), ky + PI * 0.5, span * 0.5 + 0.7, 2.7, 1.5, 0.9)
	_kiosk(b, L.call(58.0, 0.02, -44.0), 3.0, 3.6); d.lantern(L.call(58.0, 3.2, -44.0), yaw, 1.0, Color("ffc98a")); d.path_light(L.call(61.8, 0.0, -47.0), 1.1, moon)
	var far_ := Vector2(63.6, -40.4); var step := Vector2(0.94, 0.34).normalized(); var reach := 4.0
	while shore("pagoda", far_.x + step.x * reach, far_.y + step.y * reach) < 2.8 and reach < 70.0: reach += 0.5
	var e0 := L.call(far_.x, 0.03, far_.y) as Vector3; var e1: Vector3 = ground.call(far_.x + step.x * reach, far_.y + step.y * reach); e1.y += 0.03; arch_bridge(b, e0, e1, 3.2, 2.2, white, level, 3)
	# three lamps in the deep water: the moon has a mirror in each
	for q: Vector2 in [Vector2(-22, -74), Vector2(-33, -66), Vector2(-20, -60)]:
		var p := L.call(q.x, level, q.y) as Vector3; b.turn(p, [[-2.6, 1.5], [0.1, 1.4], [0.35, 1.1], [0.5, 0.55], [1.1, 0.5], [1.25, 1.0], [1.7, 1.35], [2.4, 1.4], [3.0, 1.1], [3.2, 0.6], [3.35, 1.3], [3.55, 1.2], [3.95, 0.35], [4.3, 0.42], [4.8, 0.05]], white, 12); post(b, p - Vector3(0, 2.6, 0), 1.4, 6.8)
		for k in 6: b.turn(p + _dir(k * TAU / 6.0) * 1.28 + Vector3(0, 2.1, 0), [[0.0, 0.3], [0.16, 0.3]], Mats.glow(Color("fff0c8"), 1.1, 1.0, false), 9, Basis(Vector3.UP, -k * TAU / 6.0) * Basis(Vector3.BACK, -PI * 0.5))
		b.glow_at(p + Vector3(0, 2.2, 0), Color("ffe8b8"), 2.6)
	# boats, lotus, reeds, willows bending to it
	_boat(b, d, L.call(-8.0, level, -44.0), yaw + 0.7, 1.0, true); _boat(b, d, L.call(33.0, level, -30.0), yaw - 0.5, 0.8, false); _boat(b, d, L.call(-64.0, level, -58.0), yaw + 2.2, 0.8, false); _boat(b, d, L.call(37.0, level, -78.0), yaw + 1.4, 1.0, true)
	for q: Array in [[-33, -52, 7.5, 34], [26, -44, 6.0, 26], [-62, -28, 9.0, 40], [74, -62, 9.0, 40], [-12, -88, 8.0, 30], [44, -26, 6.0, 24]]: Grounds._pads(d, L.call(q[0], level + 0.02, q[1]), 0.5, q[2], q[3], int(q[0]) + 200)
	var petal := Mats.glow(Color("ffb8cc"), 0.8, 1.0, false)
	for i in 40:   # lamps set adrift
		var x := rng.randf_range(-60.0, 66.0); var z := rng.randf_range(-92.0, -22.0); if shore("pagoda", x, z) > -2.4: continue
		var q := L.call(x, level + 0.04, z) as Vector3; for j in 6: d.lump(q + _dir(j * TAU / 6.0) * 0.24 + Vector3(0, 0.12, 0), Vector3(0.18, 0.34, 0.34), i * 9 + j, petal, null, 5)
		d.fire(q + Vector3(0, 0.12, 0), 0.36, Color("ffd890"), 0.4)
	var planted := 0
	for i in 150:
		var a := i * 2.39996; var x := cos(a) * lerpf(30.0, 108.0, fposmod(i * 0.618, 1.0)); var z := -50.0 + sin(a) * lerpf(24.0, 72.0, fposmod(i * 0.618, 1.0)); var s := shore("pagoda", x, z)
		if s < -1.5 or s > 5.0 or (absf(x) < 26.0 and z > -34.0 and z < 0.0) or Vector2(x - 8, z + 68).length() < 19.0 or Vector2(x + 46, z + 40).length() < 12.0 or Vector2(x - 58, z + 44).length() < 10.0 or absf(z - (far_.y + (x - far_.x) * step.y / step.x)) < 5.0 and x > 60.0: continue
		var g: Vector3 = ground.call(x, z)
		if s > 2.2 and planted < 9 and i % 3 == 0: Grounds._willow_tree(b, g, rng.randf_range(6.5, 9.0), i); planted += 1
		elif s < 1.0: Grounds._reeds(d, g, 9, i, 1.9)
		else: b.lump(g + Vector3(0, 0.1, 0), Vector3(rng.randf_range(1.4, 3.0), rng.randf_range(0.8, 2.0), rng.randf_range(1.2, 2.4)), 300 + i, cliff, green, 8, true)
	for q: Vector2 in [Vector2(-24, -9), Vector2(24, -10)]: Grounds._willow_tree(b, ground.call(q.x, q.y), 8.5, int(q.x) + 60)
	for q: Array in [[18, -76, 2.6, 5.0], [15.5, -80, 2.0, 3.6], [-3, -76, 2.2, 3.4], [-6, -64, 1.8, 2.8]]: outcrop(b, L.call(q[0], -1.2, q[1]), q[2], q[3], int(q[0]) + 50, cliff, green)
	SkyIsle.cards(b, [[L.call(-60, 2.6, -70), 34.0, 0.16], [L.call(50, 2.2, -84), 40.0, 0.14], [L.call(8, 5.0, -100), 60.0, 0.16], [L.call(-30, 2.0, -52), 24.0, 0.14], [L.call(84, 2.4, -50), 28.0, 0.16]])
	b.lamp(L.call(8, 5, -60), Color("ffc080"), 1.0, 18.0); b.lamp(L.call(58, 3.5, -44), Color("ffc080"), 0.8, 12.0); b.glow_at(L.call(8, 20, -64), Color("ffb868"), 4.0)
	_keep("pagoda", [[8, -68, 19], [-46, -40, 11], [58, -44, 9], [-22, -14, 9], [4, -24, 7]])
	b.box(Vector3(0.1, 0.1, 0.1), L.call(0, -20, 0), stone, 0.0, false)

## A stone bridge from a to z: one great arch (or `holes` of them) under a deck that climbs and falls in a smooth curve.
static func arch_bridge(b: SiteKit, a: Vector3, z: Vector3, w: float, rise: float, mat: Material, level: float, holes := 1) -> void:
	var span := a.distance_to(z); var n := maxi(12, roundi(span / 1.6)); n += n % 2; var dir := z - a; dir.y = 0.0; dir = dir.normalized(); var side := Vector3.UP.cross(dir).normalized() * w * 0.5; var pts := []
	for i in n + 1:
		var t := float(i) / n; var p := a.lerp(z, t) + Vector3(0, rise * (0.5 - 0.5 * cos(TAU * t)) * 0.35 + rise * sin(PI * t) * 0.65, 0); pts.append(p)
	var fine_ := []; var m := n * 3
	for i in m + 1:
		var k := mini(i / 3, n - 1); var t := float(i) / m; var p: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], i / 3.0 - k); var u := t * (holes + 0.3) - 0.15; var o := 2.0 * fposmod(u, 1.0) - 1.0 if u > 0.0 and u < holes else 1.0
		var under := minf(level - 1.5 + (p.y - 0.7 - level + 1.5) * sqrt(maxf(0.0, 1.0 - o * o)), p.y - 0.7) if holes == 1 or absf(o) < 0.86 else level - 1.5
		fine_.append(PackedVector3Array([p + side, p - side, Vector3(p.x - side.x, under, p.z - side.z), Vector3(p.x + side.x, under, p.z + side.z)]))
	b.skin(fine_, mat)
	for i in n:
		var p: Vector3 = pts[i]; var q: Vector3 = pts[i + 1]; var dd := (q - p).normalized(); var x := Vector3.UP.cross(dd).normalized(); var up := dd.cross(x); solid(b, Vector3(w, 0.6, p.distance_to(q) + 0.16), Transform3D(Basis(x, up, dd), (p + q) * 0.5 - up * 0.3)); b.box(Vector3(w * 0.8, 0.05, 0.12), p + Vector3(0, 0.01, 0), Mats.wall_stone(), atan2(dir.x, dir.z), false)
	for i in range(0, n, 2):
		for s: float in [-0.94, 0.94]: b.balustrade(pts[i] + side * s, pts[i + 2] + side * s, 9.0, true, mat, mat)

## A plank walk over water that never goes straight.
static func zigzag(b: SiteKit, d: SiteKit, a: Vector3, z: Vector3, turns: int, w: float, swing: float, lamp_col: Color) -> void:
	var dir := (z - a).normalized(); var side := Vector3.UP.cross(dir); var pts := [a]; var wood := SiteKit.tone("wood_floor_worn", 1.8, Color(1.0, 0.84, 0.66), "walk", 0.6, 0.0)
	for i in turns: pts.append(a.lerp(z, (i + 1.0) / (turns + 1.0)) + side * swing * (1.0 if i % 2 == 0 else -1.0) * (0.6 if i in [0, turns - 1] else 1.0))
	pts.append(z); var off := func(i: int, s: float) -> Vector3:   # the corner of a rail
		var p: Vector3 = pts[i]; var u: Vector3 = (p - pts[i - 1]).normalized() if i > 0 else (pts[1] - p).normalized(); var v: Vector3 = (pts[i + 1] - p).normalized() if i < pts.size() - 1 else u; var nu := Vector3.UP.cross(u); var nv := Vector3.UP.cross(v); var m := (nu + nv).normalized(); return p + m * s * (w * 0.5) / maxf(0.35, m.dot(nu))
	for i in pts.size() - 1:
		var p: Vector3 = pts[i]; var q: Vector3 = pts[i + 1]; var ya := atan2(q.x - p.x, q.z - p.z); b.box(Vector3(w, 0.3, p.distance_to(q) + 0.5), (p + q) * 0.5 - Vector3(0, 0.15 + 0.004 * (i % 2), 0), wood, ya)
		for s: float in [-1.0, 1.0]: b.rail(off.call(i, s), off.call(i + 1, s), 0.86)
		b.cyl(w * 0.62, w * 0.62, 0.28, q - Vector3(0, 0.165, 0), wood, 14)
		for s: float in [-0.8, 0.8]: b.cyl(0.14, 0.16, 3.6, off.call(i + 1, s) - Vector3(0, 1.9, 0), Mats.dark_wood(), 7, false)
		if i % 3 == 1: d.path_light(off.call(i, 1.32) - Vector3(0, 0.1, 0), 0.9, lamp_col, 0.7); b.cyl(0.3, 0.3, 3.4, off.call(i, 1.32) - Vector3(0, 1.8, 0), Mats.wall_stone(), 8, false)

## A flat-bottomed boat, with or without a roof amidships.
static func _boat(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, s: float, covered: bool) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := SiteKit.tone("wood_floor_worn", 1.4, Color(0.74, 0.56, 0.42), "boat", 0.7, 0.0); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z) * s
	var rings := []; var inner := []
	for q: Array in [[-3.6, 0.5, 0.75, 0.55], [-2.6, 0.95, 0.45, 0.2], [0.0, 1.15, 0.4, 0.0], [2.4, 0.9, 0.48, 0.25], [3.7, 0.3, 0.95, 0.8]]:
		rings.append(PackedVector3Array([L.call(q[1], q[2] + 0.1, q[0]), L.call(-q[1], q[2] + 0.1, q[0]), L.call(-q[1] * 0.7, q[3] - 0.35, q[0]), L.call(q[1] * 0.7, q[3] - 0.35, q[0])]))
	b.skin(rings, wood)
	for x: float in [-1.0, 1.0]: b.tube([L.call(x * 0.5, 0.92, -3.6), L.call(x * 0.98, 0.64, -2.6), L.call(x * 1.18, 0.58, 0), L.call(x * 0.93, 0.66, 2.4), L.call(x * 0.3, 1.14, 3.7)], [0.08, 0.09, 0.09, 0.09, 0.06], Mats.dark_wood(), 5)
	solid(b, Vector3(2.2, 0.9, 6.6) * s, Transform3D(B, p + Vector3(0, 0.05, 0)))
	if covered:
		for z: float in [-1.3, 1.1]: for x: float in [-0.85, 0.85]: b.beam(L.call(x, 0.4, z), L.call(x, 2.1, z), 0.1, Mats.lacquer())
		b.roof(L.call(0, 2.1, -0.1), yaw + PI * 0.5, 1.9 * s, 1.35 * s, 0.7, 0.8, false); d.lantern(L.call(0, 2.0, 1.5), yaw, 0.6)
	else: b.beam(L.call(0.3, 0.6, -2.4), L.call(1.6, 2.2, -4.2), 0.07, Mats.dark_wood()); b.lump(L.call(-0.2, 0.6, 1.0), Vector3(0.9, 0.5, 0.8) * s, 3, SiteKit.tone("forest_leaves_02", 0.9, Color(1.5, 1.25, 0.72), "sheaf", 0.4, 0.0), null, 7)

## A monastery that went into the mountain instead of up it: a five-storey front with nothing but rock behind it, halls let into
## caves, monks' cells behind painted doors, and galleries hung over the drop between them.
static func _monastery(b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var f: Dictionary = frames.hanging; var yaw := B.get_euler().y; var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var stone := Mats.wall_stone(); var red := Mats.lacquer(); var wood := Mats.dark_wood(); var gold := _s("gold"); var cliff := rock(); var green := moss(); var glass := lit(); var rng := RandomNumberGenerator.new(); rng.seed = 61
	for k: String in LEDGES:   # the ledges' floors, a dressed edge towards the drop
		var l: Array = LEDGES[k]; var m := Vector3((l[0] + l[1]) * 0.5, l[4], (l[2] + l[3]) * 0.5)
		b.box(Vector3(l[1] - l[0], 1.6, l[3] - l[2]), L.call(m.x, m.y - 0.8, m.z), Mats.court_floor(), yaw); b.box(Vector3(l[1] - l[0] + 0.3, 0.5, 0.5), L.call(m.x, m.y - 0.27, l[3] + 0.02), stone, yaw, false)
		for x in range(int(l[0]) + 3, int(l[1]), 6):
			for z in range(int(l[2]) + 3, int(l[3]) + 1, 6): var g: Vector2 = f.p + f.ax * float(x) + f.az * float(z); World.bare.append([g, 5.2])
	# up from the meadow, between boulders
	stair(b, L.call(0, 0.0, -20.4), L.call(0, 9.0, -35.0), 6.4, Mats.stone(), 0.0)
	for s: float in [-1.0, 1.0]:
		b.balustrade(L.call(s * 3.4, 0.1, -20.6), L.call(s * 3.4, 9.0, -35.0)); b.balustrade(L.call(s * 3.4, 9.0, -35.2), L.call(s * 18.8, 9.0, -35.2)); b.balustrade(L.call(s * 18.8, 9.0, -35.2), L.call(s * 18.8, 9.0, -41.6))
		d.fire_bowl(L.call(s * 5.2, 0.0, -20.2), Color("ffb060"), 1.2); b.path_light(L.call(s * 4.4, 9.0, -36.4), 1.2)
		for i in 7: b.lump(L.call(s * (6.4 + i * 2.2), 1.6 + (i % 3) * 0.9, -31.6 - (i % 2) * 1.6), Vector3(rng.randf_range(3.4, 5.4), rng.randf_range(6.0, 9.5), rng.randf_range(3.2, 5.0)), 700 + i + int(s) * 20, cliff, green, 9, true)
	_face_tower(b, d, L.call(0, 9.0, -46.0), B, yaw, glass)
	for s: float in [-1.0, 1.0]:   # the rock closes round the upper storeys
		for q: Array in [[10.4, 24.0, -51.4, 6.0, 15.0], [8.4, 32.5, -51.6, 7.0, 12.0], [5.2, 38.4, -52.6, 8.0, 7.0]]: b.lump(L.call(s * q[0], q[1], q[2]), Vector3(q[3], q[4], 6.4), 640 + int(q[1]) + int(s) * 5, cliff, green, 10, true)
	b.stamp("censer", L.call(0, 9.02, -38.6), yaw, Vector3.ONE * 1.5)
	# caves beside it, and rows of small lit niches above: a figure for everyone who ever climbed here
	for s: float in [-1.0, 1.0]: _cave(b, d, L.call(s * 14.6, 9.0, -51.2), B, yaw, 3.0, 4.2, glass)
	for s: float in [-1.0, 1.0]:
		for r in 4:
			for k in 4:
				var x := s * (11.9 + k * 2.9 + 1.3 * (r % 2)); var y := 16.0 + r * 3.5 + 0.5 * sin(k * 2.0 + r); var big := 1.45 if (r * 4 + k) % 7 == 3 else 1.0; var z := face(f, x, y)
				if z > -44.0 or z < -60.0: continue
				_niche(d, L.call(x, y, z + 0.1), B, yaw, big, r * 9 + k, cliff)
	# the hall of sutras, set back into its own cave, and the gallery that hangs in front of the fall
	b.great_hall(L.call(42.0, 17.0, -55.2), yaw, Vector3(1.2, 1.1, 1.15), 6.0, 0.9)
	_ledge_rail(b, L, LEDGES.sutra, [-1.0]); _hang(b, d, f, L.call(18.9, 9.0, -43.6), L.call(32.98, 17.02, -45.35), B)
	fall(b, L.call(FALL_X, 33.5, -53.6), yaw, 4.6, 34.0, 0.235); fall(b, L.call(FALL_X, 63.0, -76.0), yaw, 3.2, 27.0, 0.6)
	var pool := L.call(FALL_X, 0.0, -41.6) as Vector3; b.turn(pool, [[-0.3, 5.0], [0.05, 4.9]], Grounds._water(Color("3a6468")), 18)
	for i in 13: b.lump(pool + _dir(i * TAU / 13.0) * 5.0 + Vector3(0, 0.1, 0), Vector3(1.9, 1.2 + 0.5 * (i % 3), 1.6), 40 + i, cliff, green, 7)
	# the monks' cells: doors in the rock under one long roof, a drum pavilion leaning out over the edge
	for i in 4: _cave(b, d, L.call(-55.0 + i * 4.6, 20.0, -60.4), B, yaw, 2.2, 3.0, glass)
	b.roof(L.call(-48.2, 24.0, -59.2), yaw, 9.4, 3.0, 1.5, 0.86); for i in 6: b.cyl(0.16, 0.18, 3.9, L.call(-56.6 + i * 3.4, 21.95, -57.0), red, 8); b.box(Vector3(0.5, 0.3, 0.5), L.call(-56.6 + i * 3.4, 20.14, -57.0), stone, yaw, false)
	b.beam(L.call(-57.2, 23.8, -57.0), L.call(-39.2, 23.8, -57.0), 0.3, red)
	_kiosk(b, L.call(-52.4, 20.0, -49.4), 2.4, 3.3); Grounds._drum(d, L.call(-52.4, 20.4, -49.4), yaw, 0.95)
	_ledge_rail(b, L, LEDGES.cells, [1.0])
	_hang(b, d, f, L.call(-18.9, 9.0, -43.6), L.call(-27.03, 14.42, -44.6), B); _hang(b, d, f, L.call(-30.6, 14.4, -45.0), L.call(-38.98, 20.02, -46.95), B)
	b.box(Vector3(3.9, 0.24, 2.6), L.call(-29.0, 14.28, -44.8), wood, yaw); b.roof(L.call(-29.0, 18.0, -45.0), yaw, 3.0, 2.3, 1.3, 0.5); for q: Vector2 in [Vector2(-1.7, 1.1), Vector2(1.7, 1.1), Vector2(-1.7, -1.1), Vector2(1.7, -1.1)]: b.cyl(0.13, 0.14, 3.8, L.call(-29.0 + q.x, 16.2, -44.8 + q.y), red, 8, false)
	hand_rail(b, L.call(-30.8, 14.4, -43.6), L.call(-27.2, 14.4, -43.6)); d.lantern(L.call(-29.0, 17.6, -44.8), yaw, 0.9)
	for x: float in [-30.4, -27.6]: b.beam(L.call(x, 14.2, -43.8), L.call(x, 9.0, face(f, x, 9.0) - 0.4), 0.24, red)
	# through the crack in the rock to the crown
	stair(b, L.call(SLOT[0].x, SLOT[0].y, SLOT[0].z), L.call(-15.7, SLOT[1].y + 0.02, SLOT[1].z + 0.2), 3.2, Mats.stone(), 1.6); b.box(Vector3(3.3, 1.2, 1.9), L.call(-15.7, SLOT[1].y - 0.59, SLOT[1].z + 0.2) + (L.call(24.7, 0, -5.5) - L.call(0, 0, 0)).normalized() * 0.98, Mats.stone(), yaw + PI * 0.5 + 0.22)
	for i in 5: var q: Vector3 = (SLOT[0] as Vector3).lerp(SLOT[1], (i + 0.5) / 5.0); d.path_light(L.call(q.x + 0.4, q.y + 0.05, q.z + 1.5), 0.85, Color("ffb878"), 0.6)
	b.great_hall(L.call(1.0, 37.0, -69.0), yaw, Vector3(1.05, 1.0, 1.0), 6.0, 1.0); b.stamp("censer", L.call(1.0, 37.02, -60.4), yaw, Vector3.ONE * 1.2)
	b.balustrade(L.call(-14.8, 37.0, -57.3), L.call(14.8, 37.0, -57.3)); b.balustrade(L.call(14.8, 37.0, -57.3), L.call(14.8, 37.0, -72.0))
	for q: Array in [[-10.5, 37.0, -70.5, 1.9, 3], [12.0, 37.0, -61.0, 1.15, 5], [-17.6, 9.0, -49.6, 0.95, 7], [48.6, 17.0, -46.0, 0.9, 9], [-41.4, 20.0, -49.5, 0.85, 11]]: cliff_pine(b, L.call(q[0], q[1], q[2]), q[3], q[4]); post(b, L.call(q[0], q[1], q[2]), 0.4 * q[3], 3.0)
	# the mountain's own bones, broken out of the slope, and buttresses under the ledges
	for q: Array in [[-25.0, -52.0, 5.0, 24.0], [31.5, -66.0, 7.0, 30.0], [60.0, -64.0, 9.0, 34.0], [-68.0, -66.0, 9.0, 36.0], [-31.0, -74.0, 8.0, 26.0], [-14.0, -88.0, 12.0, 34.0], [9.0, -94.0, 15.0, 44.0], [34.0, -92.0, 11.0, 30.0], [-42.0, -96.0, 13.0, 34.0], [58.0, -96.0, 12.0, 32.0]]:
		var g: Vector2 = f.p + f.ax * q[0] + f.az * q[1]; outcrop(b, Vector3(g.x, Terrain.h(g.x, g.y) - 8.0, g.y), q[2], q[3], int(q[0] * 7.0) + 900, cliff, green)
	for q: Array in [[LEDGES.sutra, 33.0, 52.0], [LEDGES.cells, -58.0, -38.0]]:
		for i in 6:
			var x := lerpf(q[1], q[2], (i + 0.5) / 6.0); var top: float = q[0][4] * [0.9, 0.55, 0.8, 0.42, 0.95, 0.6][i]
			b.lump(L.call(x, top * 0.5 - 1.0, q[0][3] + 1.6 - 1.2 * (i % 2)), Vector3(4.4, top + 2.4, 5.4), 760 + i + int(q[1]), cliff, green, 9, true)
	for i in 16:
		var x := rng.randf_range(-74.0, 74.0); var y := rng.randf_range(24.0, 60.0); var z := face(f, x, y, -30.0)
		if absf(x) < 17.0 and y < 44.0: continue
		if z > -95.0: cliff_pine(d, L.call(x, y, z + 0.4), rng.randf_range(0.8, 1.5), 70 + i)
	# the cloud it hangs in
	var puffs := []
	for i in 22: var x := -82.0 + i * 7.8; puffs.append([L.call(x, 12.0 + 7.0 * sin(i * 1.9) + (12.0 if absf(x) > 24.0 else -8.0), -30.0 - 6.0 * (i % 3) - absf(x) * 0.22), rng.randf_range(17.0, 30.0)])
	for i in 9: puffs.append([L.call(-56.0 + i * 14.0, 48.0 + 6.0 * sin(i * 2.3), -66.0 - 5.0 * (i % 2)), rng.randf_range(24.0, 40.0)])
	SkyIsle.cards(b, puffs)
	b.lamp(L.call(0, 13.0, -40.0), Color("ffb060"), 1.0, 20.0); b.lamp(L.call(42.0, 21.0, -47.0), Color("ffb060"), 0.9, 15.0); b.lamp(L.call(-48.0, 23.0, -55.0), Color("ffb060"), 0.9, 14.0); b.lamp(L.call(1.0, 41.0, -61.0), Color("ffb060"), 0.9, 15.0)
	for q: Array in [[0, 24.0, -43.0, 3.0], [42.0, 23.0, -50.0, 2.0], [1.0, 44.0, -62.0, 2.4], [-48.0, 23.0, -57.0, 1.8]]: b.glow_at(L.call(q[0], q[1], q[2]), Color("ffa850"), q[3])

## Where the rock at x reaches the height y (the place's own z), searched from the valley inwards.
static func face(f: Dictionary, x: float, y: float, from := -30.0) -> float:
	var z := from
	while z > -96.0:
		var g: Vector2 = f.p + f.ax * x + f.az * z
		if Terrain.h(g.x, g.y) - f.y >= y: return z
		z -= 0.35
	return -99.0

## Rails round a ledge's outer edges; `open` names the side (-1 left, 1 right) a gallery comes in from.
static func _ledge_rail(b: SiteKit, L: Callable, l: Array, open: Array) -> void:
	b.balustrade(L.call(l[0] + 0.2, l[4], l[3] - 0.25), L.call(l[1] - 0.2, l[4], l[3] - 0.25))
	for s: float in [-1.0, 1.0]:
		var x: float = l[0] + 0.2 if s < 0.0 else l[1] - 0.2; b.balustrade(L.call(x, l[4], l[3] - (3.9 if s in open else 0.25)), L.call(x, l[4], l[3] - 7.0))

## A plank gallery climbing along the rock, on props let into the face.
static func _hang(b: SiteKit, d: SiteKit, f: Dictionary, a: Vector3, z: Vector3, B: Basis) -> void:
	var red := Mats.lacquer(); var wood := Mats.dark_wood(); stair(b, a, z, 2.6, wood, 0.16); var side := Vector3.UP.cross((z - a).normalized()).normalized() * 1.24
	var n := maxi(2, roundi(a.distance_to(z) / 3.2))
	for s: float in [-1.0, 1.0]: hand_rail(b, a + side * s, z + side * s); b.beam(a + side * s - Vector3(0, 0.2, 0), z + side * s - Vector3(0, 0.2, 0), 0.24, wood)
	for i in n + 1:
		var p := a.lerp(z, float(i) / n) - Vector3(0, 0.3, 0); var q := B.inverse() * (p - Vector3(f.p.x, f.y, f.p.y)); var at := func(x: float, y: float, zz: float) -> Vector3: return Vector3(f.p.x, f.y, f.p.y) + B * Vector3(x, y, zz)
		b.beam(at.call(q.x, q.y, q.z + 1.5), at.call(q.x, q.y, minf(q.z - 1.5, face(f, q.x, q.y) - 0.6)), 0.2, wood)   # the beam in its socket
		if i in [0, n]: continue
		var g: Vector2 = f.p + f.ax * q.x + f.az * (q.z + 1.1); var ground: float = Terrain.h(g.x, g.y) - f.y
		b.beam(at.call(q.x, ground - 0.3, q.z + 1.1), at.call(q.x, q.y, q.z + 1.1), 0.22, red); b.beam(at.call(q.x, q.y - 3.0, q.z + 1.1), at.call(q.x, q.y - 0.1, q.z - 1.2), 0.15, red)
	d.lantern(a.lerp(z, 0.5) + side.normalized() * 1.3 + Vector3(0, 1.0, 0), 0.0, 0.6)

## The front of the great cave: five storeys of timber and plaster against the mountain, each set further into it.
static func _face_tower(b: SiteKit, d: SiteKit, p: Vector3, B: Basis, yaw: float, glass: Material) -> void:
	var red := Mats.lacquer(); var wood := Mats.dark_wood(); var trim := _s("trim"); var gold := _s("gold"); var stone := Mats.wall_stone(); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	b.box(Vector3(21.4, 1.4, 9.4), L.call(0, 0.3, -0.5), Mats.stone(), yaw); b.box(Vector3(21.7, 0.2, 9.7), L.call(0, 1.0, -0.5), stone, yaw, false); b.steps(L.call(0, 0.0, 4.2), yaw, 7.0, 1.0, 2.2); var y := 1.1
	for i in 5:
		var ww: float = [9.4, 8.1, 6.8, 5.4, 4.0][i]; var h: float = [5.0, 4.0, 3.7, 3.4, 3.1][i]; var zf := 1.9 - i * 0.8; var bays: int = [7, 5, 5, 3, 3][i]; var bw := ww * 2.0 / bays; var out := 1.5 if i == 0 else 0.2
		b.box(Vector3(ww * 2.0, h + 1.2, 7.0), L.call(0, y + h * 0.5 + 0.6, zf - 3.5), Mats.plaster(), yaw)
		for k in bays + 1:
			var x := -ww + k * bw; b.turn(L.call(x, y, zf + out), [[0, 0.34], [0.22, 0.34], [0.32, 0.22], [h, 0.19]], red, 9)
			for j in 3: b.box(Vector3(0.44 + j * 0.3, 0.16, 0.5 + j * 0.34), L.call(x, y + h - 0.34 + j * 0.17, zf + out), trim if j != 1 else wood, yaw, false)
			if i == 0: post(b, L.call(x, y, zf + out), 0.25, h)
		b.box(Vector3(ww * 2.0 + 0.6, 0.36, 0.34), L.call(0, y + h - 0.62, zf + out), red, yaw, false); b.box(Vector3(ww * 2.0 + 0.4, 0.2, 0.26), L.call(0, y + h - 1.0, zf + out), trim, yaw, false)
		for k in bays:
			var x := -ww + (k + 0.5) * bw
			if i == 0 and k == bays / 2:   # the doors, standing ajar
				for s: float in [-1.0, 1.0]: b.box(Vector3(bw * 0.42, 3.5, 0.16), L.call(x + s * bw * 0.25, y + 1.75, zf + 0.12), red, yaw, false); for g in 6: b.lump(L.call(x + s * bw * (0.18 + 0.14 * (g % 2)), y + 0.8 + 0.9 * (g / 2), zf + 0.24), Vector3(0.14, 0.14, 0.12), g, gold, null, 5)
				b.box(Vector3(bw * 0.1, 3.4, 0.2), L.call(x, y + 1.7, zf + 0.1), glass, yaw, false); b.box(Vector3(3.4, 1.0, 0.18), L.call(x, y + 4.0, zf + out + 0.24), wood, yaw, false); Grounds._text(b, L.call(x, y + 4.0, zf + out + 0.35), B, "悬云寺", Color("e8c878"), 0.8)
			else: b.lattice(L.call(x, y + h * 0.2, zf + 0.1), yaw, bw * 0.74, h * 0.52, glass, 4, 5)
		if i > 0:
			b.box(Vector3(ww * 2.0 + 1.6, 0.2, 1.6), L.call(0, y - 0.02, zf + 0.8), wood, yaw); b.rail(L.call(-ww - 0.7, y + 0.06, zf + 1.5), L.call(ww + 0.7, y + 0.06, zf + 1.5), 0.85)
		for s: float in [-1.0, 1.0]: d.lantern(L.call(s * (ww - bw * 0.5), y + h - 0.8, zf + out + 0.5), yaw, 0.95 - i * 0.06, Color("ff9a5c"), 0.8)
		b.roof(L.call(0, y + h + 0.1, zf - 1.3), yaw, ww + 2.0, 4.6, 2.1 if i < 4 else 3.0, 0.78 if i < 4 else 0.6); y += h + 1.25
	b.turn(L.call(0, y + 1.6, 1.9 - 4 * 0.8 - 1.3), [[0, 0.4], [0.4, 0.5], [0.8, 0.22], [1.3, 0.34], [1.6, 0.12], [2.8, 0.02]], gold, 9)

## A door in the rock: a stone arch, lit from inside, under a scrap of roof.
static func _cave(b: SiteKit, d: SiteKit, p: Vector3, B: Basis, yaw: float, w: float, h: float, glass: Material) -> void:
	var stone := Mats.wall_stone(); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	b.box(Vector3(w + 1.6, h + 1.4, 1.8), L.call(0, h * 0.5 + 0.7, -0.5), stone, yaw); b.box(Vector3(w, h * 0.86, 0.1), L.call(0, h * 0.43, 0.42), Mats.plain(Color("1c1410"), 1.0), yaw, false); b.lattice(L.call(0, 0.12, 0.46), yaw, w * 0.62, h * 0.72, glass, 4, 6)
	for s: float in [-1.0, 1.0]: b.box(Vector3(0.34, h, 0.4), L.call(s * (w * 0.5 + 0.1), h * 0.5, 0.52), Mats.lacquer(), yaw, false)
	b.box(Vector3(w + 1.1, 0.34, 0.5), L.call(0, h + 0.02, 0.54), Mats.lacquer(), yaw, false); b.box(Vector3(w + 0.8, 0.18, 0.4), L.call(0, h - 0.3, 0.52), _s("trim"), yaw, false); b.box(Vector3(w + 0.9, 0.12, 0.9), L.call(0, 0.06, 0.9), Mats.stone(), yaw, false)
	d.lantern(L.call(w * 0.5 + 0.5, h - 0.2, 0.95), yaw, 0.7)

## A small figure sitting in a lit hollow of the rock.
static func _niche(d: SiteKit, p: Vector3, B: Basis, yaw: float, s: float, seed: int, stone: Material) -> void:
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * (Vector3(x, y, z) * s)
	var fig := SiteKit.tone("mossy_stone_wall", 2.0, Color(1.3, 1.16, 0.95) if seed % 5 else Color(1.9, 1.4, 0.7), "niche", 0.5, 0.0); var glow := Mats.glow(Color("8a4c20"), 0.5, 1.0, false)
	var X := B * Basis(Vector3.RIGHT, PI * 0.5)
	d.turn(L.call(0, 0.85, -0.6), [[0.0, 1.45 * s], [0.62 * s, 1.36 * s], [0.74 * s, 1.16 * s]], stone, 11, X, 1.0, seed * 0.7)   # a boss of rock, hewn open
	d.turn(L.call(0, 0.95, 0.06), [[0.0, 0.62 * s], [0.12 * s, 0.62 * s]], glow, 12, X); d.box(Vector3(1.24, 0.86, 0.12) * s, L.call(0, 0.5, 0.12), glow, yaw, false)
	SkyIsle.hoop(d, L.call(0, 0.95, 0.2), B, 0.72 * s, 0.17 * s, stone, 9, 0.0, PI)
	for x: float in [-1.0, 1.0]: d.box(Vector3(0.18, 0.95, 0.22) * s, L.call(x * 0.72, 0.48, 0.2), stone, yaw, false)
	d.box(Vector3(1.7, 0.18, 0.62) * s, L.call(0, 0.0, 0.24), stone, yaw, false)
	d.turn(L.call(0, 0.08, 0.26), [[0, 0.42 * s], [0.18 * s, 0.4 * s], [0.3 * s, 0.24 * s], [0.62 * s, 0.26 * s], [0.74 * s, 0.1 * s], [0.84 * s, 0.17 * s], [1.02 * s, 0.15 * s], [1.14 * s, 0.03 * s]], fig, 8, B, 0.8)
