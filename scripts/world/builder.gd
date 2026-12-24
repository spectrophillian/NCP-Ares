class_name Builder
extends RefCounted
## Accumulates primitive geometry per material and per 48 m block of ground, then commits one merged MeshInstance3D for each,
## plus collision. (One mesh per material for a whole site was never out of view, so all of it was drawn wherever you looked.)
## Roofs are far denser than anything else: each stays an instance of its own, with distance levels.

const BLOCK := 48.0
var tools := {}      # Material -> {block -> SurfaceTool}
var roofs := []      # [ArrayMesh, Material, Transform3D, casts shadow]
var shapes := []     # [Shape3D, Transform3D]
var lights := []     # [Vector3, Color, energy, range]
var root: Node3D

func _init(parent: Node3D, name := "Build") -> void:
	if parent == null: return   # a scratch builder (see roof): geometry only, never committed
	root = Node3D.new(); root.name = name; parent.add_child(root)

func _st(mat: Material, at := Vector3.ZERO) -> SurfaceTool:
	if not tools.has(mat): tools[mat] = {}
	var blocks: Dictionary = tools[mat]; var b := Vector2i(floori(at.x / BLOCK), floori(at.z / BLOCK))
	if not blocks.has(b):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); blocks[b] = st
	return blocks[b]

func mesh(m: Mesh, mat: Material, xf: Transform3D) -> void:
	for s in m.get_surface_count():
		_st(mat, xf.origin).append_from(m, s, xf)

## Share equal vertices (primitives and roofs come as loose triangles, each lit three times over) and drop the
## tangents: no surface in the game has a normal map.
static func _finish(st: SurfaceTool) -> Array:
	st.index()
	var a := st.commit_to_arrays(); a[Mesh.ARRAY_TANGENT] = null
	return a

static func xf(pos: Vector3, yaw := 0.0, scl := Vector3.ONE, pitch := 0.0, roll := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)).scaled(scl), pos)

func box(size: Vector3, pos: Vector3, mat: Material, yaw := 0.0, collide := true, pitch := 0.0, roll := 0.0) -> void:
	var b := BoxMesh.new(); b.size = size
	mesh(b, mat, xf(pos, yaw, Vector3.ONE, pitch, roll))
	if collide:
		var s := BoxShape3D.new(); s.size = size
		shapes.append([s, xf(pos, yaw, Vector3.ONE, pitch, roll)])

func cyl(r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, sides := 16, collide := true) -> void:
	var c := CylinderMesh.new(); c.top_radius = r_top; c.bottom_radius = r_bot; c.height = h; c.radial_segments = sides; c.rings = 1
	mesh(c, mat, xf(pos))
	if collide:
		if absf(r_top - r_bot) < 0.01:
			var s := CylinderShape3D.new(); s.radius = r_top; s.height = h
			shapes.append([s, xf(pos)])
		else:   # tapered (a cone, a rock's underside): a convex hull of its two rims, so the slope is solid where it shows
			var pts := PackedVector3Array()
			var n := mini(sides, 16)
			for k in n:
				var a := k * TAU / n
				pts.append(Vector3(cos(a) * r_top, h * 0.5, sin(a) * r_top)); pts.append(Vector3(cos(a) * r_bot, -h * 0.5, sin(a) * r_bot))
			var cv := ConvexPolygonShape3D.new(); cv.points = pts
			shapes.append([cv, xf(pos)])

func sphere(r: float, pos: Vector3, mat: Material, scl := Vector3.ONE) -> void:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 16 if r > 0.5 else (12 if r > 0.25 else 8); s.rings = s.radial_segments / 2
	mesh(s, mat, xf(pos, 0, scl))

func light(pos: Vector3, c := Color("ffb85c"), energy := 1.6, rng := 9.0) -> void:
	lights.append([pos, c, energy, rng])

func commit(shadows := true) -> Node3D:
	for mat in tools:
		for b in tools[mat]:
			var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _finish(tools[mat][b]))
			_instance(m, mat, Transform3D.IDENTITY, shadows)
	for r in roofs: _instance(r[0], r[1], r[2], shadows and r[3])
	if shapes.size():
		var body := StaticBody3D.new(); body.collision_layer = 1
		for s in shapes:
			var cs := CollisionShape3D.new(); cs.shape = s[0]; cs.transform = s[1]; body.add_child(cs)
		root.add_child(body)
	for l in lights:
		var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = l[3]
		o.shadow_enabled = false; o.light_volumetric_fog_energy = 2.0; o.distance_fade_enabled = true; o.distance_fade_begin = 90.0; o.distance_fade_length = 30.0
		root.add_child(o)
		if l[2] >= 1.0: Glow.add(root.transform * (l[0] as Vector3), l[1], clampf(l[2] * 0.6, 0.6, 3.0))
	tools.clear(); shapes.clear(); lights.clear(); roofs.clear()
	return root

func _instance(m: Mesh, mat: Material, X: Transform3D, shadows: bool) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.transform = X
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

# ───────────── roofs ─────────────
## Hip-and-gable roof with concave slopes, lifted corners and real barrel-tile corrugation.
## Centered at `pos` (eave line height), half extents hw x hd, rise h. Ridge runs along local X.
## A curved tiled roof. Generating one is slow (a fine vertex grid, ridges, eave boards: ~20 ms), so each size is
## built once at the origin, cached, and then only copied into place.
static var _roof_cache := {}
func roof(pos: Vector3, yaw: float, hw: float, hd: float, h: float, ridge := 0.55, collide := true) -> void:
	var key := "%.2f|%.2f|%.2f|%.3f" % [hw, hd, h, ridge]
	if not _roof_cache.has(key):
		var sb = get_script().new(null)
		sb._roof_raw(Vector3.ZERO, 0.0, hw, hd, h, ridge, true)
		var parts := []
		for mat in sb.tools: for b in sb.tools[mat]: parts.append([mat, (sb.tools[mat][b] as SurfaceTool).commit()])
		_roof_cache[key] = {parts = parts, shape = sb.shapes[0][0], shells = sb.roofs}
	var rc: Dictionary = _roof_cache[key]
	var X := Transform3D(Basis(Vector3.UP, yaw), pos)
	for part in rc.parts: mesh(part[1], part[0], X)
	for sh in rc.shells: roofs.append([sh[0], sh[1], X, sh[3]])
	if collide: shapes.append([rc.shape, X])

func _roof_raw(pos: Vector3, yaw: float, hw: float, hd: float, h: float, ridge := 0.55, collide := true) -> void:
	var tile := Mats.roof(); var under := Mats.pbr("wood_floor_worn", 2.0, Color("6a4e3a"), -1.0, "under", true); var trim := Mats.lacquer()
	var nu := int(hw * 2.0 / 0.14) + 1; var nv := int(hd * 2.0 / 0.35) + 1
	nu = mini(nu, 260); nv = mini(nv, 60)
	var B := Basis(Vector3.UP, yaw)
	var hf := func(u: float, v: float) -> Vector2:
		var au := absf(u); var av := absf(v)
		var tu := clampf((au - ridge) / (1.0 - ridge), 0.0, 1.0)
		var t := maxf(av, tu)
		var y := h * pow(1.0 - t, 1.65)
		var c := au * av
		y += h * 0.32 * pow(c, 4.0) + h * 0.12 * pow(maxf(av, au), 6.0)
		return Vector2(y, 1.0 if av >= tu else 0.0)
	var grid := []
	for j in nv:
		var row := []
		for i in nu:
			var u := -1.0 + 2.0 * i / (nu - 1); var v := -1.0 + 2.0 * j / (nv - 1)
			var r: Vector2 = hf.call(u, v)
			var x := u * hw; var z := v * hd
			var cor := 0.0
			if r.y > 0.5: cor = 0.075 * pow(absf(sin(PI * x / 0.28)), 0.6)
			else: cor = 0.075 * pow(absf(sin(PI * z / 0.28)), 0.6)
			row.append(Vector3(x, r.x + cor * (1.0 - smoothstep(0.92, 1.0, maxf(absf(u), absf(v)))), z))
		grid.append(row)
	# The tiled top and the boarded underside, each with coarser versions for distance. The corrugation runs down the slope,
	# so close by the grid can be thinned that way first; past 40 m (under two pixels a tile) a smooth sheet at its mean height does.
	var at := func(u: float, v: float) -> Vector3: return Vector3(u * hw, (hf.call(u, v) as Vector2).x + 0.0375, v * hd)
	var smooth := func(n: int, m: int) -> Array:
		var g := []
		for j in m:
			var row := []
			for i in n: row.append(at.call(-1.0 + 2.0 * i / (n - 1), -1.0 + 2.0 * j / (m - 1)))
			g.append(row)
		return g
	var thin := []
	for j in range(0, nv - 1, 3): thin.append(grid[j])
	thin.append(grid[nv - 1])
	var mid_g: Array = smooth.call(clampi(int(hw * 1.8), 9, 33), clampi(int(hd * 1.8), 5, 21)); var far_g: Array = smooth.call(clampi(int(hw * 0.7), 7, 13), clampi(int(hd * 0.7), 5, 11))
	roofs.append([_shell([grid, thin, mid_g, far_g], [16.0, 40.0, 110.0], 0.0, B, pos), tile, Transform3D.IDENTITY, true])
	roofs.append([_shell([grid, mid_g, far_g], [12.0, 60.0], -0.22, B, pos), under, Transform3D.IDENTITY, false])   # the top already casts the shadow
	# fascia board around the eaves
	for side in 4:
		var n := clampi(int((hw if side < 2 else hd) * 2.0 / 0.6), 6, 48)
		for k in n:
			var s0 := -1.0 + 2.0 * k / n; var s1 := -1.0 + 2.0 * (k + 1) / n
			var u0: float; var v0: float; var u1: float; var v1: float
			match side:
				0: u0 = s0; v0 = 1.0; u1 = s1; v1 = 1.0
				1: u0 = s0; v0 = -1.0; u1 = s1; v1 = -1.0
				2: u0 = 1.0; v0 = s0; u1 = 1.0; v1 = s1
				_: u0 = -1.0; v0 = s0; u1 = -1.0; v1 = s1
			var y0: float = hf.call(u0, v0).x; var y1: float = hf.call(u1, v1).x
			var p0 := Vector3(u0 * hw, y0, v0 * hd); var p1 := Vector3(u1 * hw, y1, v1 * hd)
			var mid := (p0 + p1) * 0.5; var len := p0.distance_to(p1)
			var dir := (p1 - p0).normalized()
			var bas := Basis.looking_at(dir, Vector3.UP)
			var bm := BoxMesh.new(); bm.size = Vector3(0.12, 0.3, len + 0.04)
			_st(trim).append_from(bm, 0, Transform3D(B * bas, B * (mid - Vector3(0, 0.12, 0)) + pos))
	# main ridge and hip ridges
	var ridge_mat := Mats.plain(Color("3e4547"), 0.6)
	var rl := hw * ridge * 2.0
	box(Vector3(rl + 0.3, 0.34, 0.36), pos + B * Vector3(0, h + 0.12, 0), ridge_mat, yaw, false)
	for sx: float in [-1.0, 1.0]:
		# curled ridge-end ornaments
		var e := pos + B * Vector3(sx * (rl * 0.5 + 0.2), h + 0.45, 0)
		box(Vector3(0.3, 0.9, 0.3), e, ridge_mat, yaw, false, 0.0, sx * 0.35)
		sphere(0.16, e + B * Vector3(sx * 0.18, 0.45, 0), Mats.gold())
		for sz: float in [-1.0, 1.0]:
			var steps := clampi(int(hd * 2.0), 4, 10)
			for k in steps:
				var t0 := float(k) / steps; var t1 := float(k + 1) / steps
				var ua := lerpf(ridge, 0.98, t0) * sx; var va := t0 * 0.98 * sz
				var ub := lerpf(ridge, 0.98, t1) * sx; var vb := t1 * 0.98 * sz
				var pa := Vector3(ua * hw, hf.call(ua, va).x + 0.1, va * hd); var pb := Vector3(ub * hw, hf.call(ub, vb).x + 0.1, vb * hd)
				var bm := BoxMesh.new(); bm.size = Vector3(0.22, 0.2, pa.distance_to(pb) + 0.05)
				_st(ridge_mat).append_from(bm, 0, Transform3D(B * Basis.looking_at((pb - pa).normalized(), Vector3.UP), B * ((pa + pb) * 0.5) + pos))
			# little guardian figure at each corner tip
			var tip := Vector3(0.98 * sx * hw, hf.call(0.98 * sx, 0.98 * sz).x + 0.25, 0.98 * sz * hd)
			sphere(0.13, B * tip + pos, Mats.plain(Color("2f3536"), 0.5))
	if collide:
		var pts := PackedVector3Array()
		for j in range(0, nv, maxi(1, nv / 6)):
			for i in range(0, nu, maxi(1, nu / 10)):
				pts.append(grid[j][i] - Vector3(0, 0.05, 0))
		pts.append(Vector3(0, h, 0))
		var cs := ConvexPolygonShape3D.new(); cs.points = pts
		shapes.append([cs, Transform3D(B, pos)])

## One mesh from several grids of points: the first is drawn close by, each next one from its distance (m) on.
## `dy` below zero turns it over: an underside that far below.
func _shell(grids: Array, dists: Array, dy: float, B: Basis, pos: Vector3) -> ArrayMesh:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var idx: PackedInt32Array; var lods := {}
	for g in grids.size():
		var grid: Array = grids[g]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row: Array in grid: for p: Vector3 in row: st.add_vertex(B * (p + Vector3(0, dy, 0)) + pos)
		var w: int = grid[0].size()
		for j in grid.size() - 1:
			for i in w - 1:
				var a := j * w + i
				# tiles face up, the boarded underside faces down
				for k: int in ([a, a + 1, a + w, a + 1, a + w + 1, a + w] if dy >= 0.0 else [a, a + w, a + 1, a + 1, a + w, a + w + 1]): st.add_index(k)
		st.generate_normals()
		var arr := st.commit_to_arrays(); var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if ix.is_empty(): for k in arr[Mesh.ARRAY_VERTEX].size(): ix.append(k)
		var base := V.size()
		V.append_array(arr[Mesh.ARRAY_VERTEX]); N.append_array(arr[Mesh.ARRAY_NORMAL])
		for k in ix.size(): ix[k] += base
		if g == 0: idx = ix
		else: lods[lod_edge(dists[g - 1])] = ix
	var out := []; out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = V; out[Mesh.ARRAY_NORMAL] = N; out[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], lods)
	return m

## The engine switches levels by size on screen; this gives the size that makes one take over at `dist` metres
## (at the default "PS2" detail setting, 62 degree view; farther with a finer setting).
static func lod_edge(dist: float) -> float:
	return dist * 2.0 * tan(deg_to_rad(62.0) * 0.5) * 16.0 / 9.0 * 28.0 / 1920.0

# ───────────── buildings ─────────────
func platform(pos: Vector3, yaw: float, hw: float, hd: float, h: float, mat: Material = null) -> void:
	box(Vector3(hw * 2, h, hd * 2), pos + Vector3(0, h * 0.5 - 0.6, 0), mat if mat else Mats.stone(), yaw)
	box(Vector3(hw * 2 + 0.3, 0.18, hd * 2 + 0.3), pos + Vector3(0, h - 0.6 + 0.0, 0), Mats.wall_stone(), yaw, false)

func steps(pos: Vector3, yaw: float, width: float, rise: float, run: float, mat: Material = null) -> void:
	var m := mat if mat else Mats.stone()
	var n := maxi(2, int(rise / 0.18)); var B := Basis(Vector3.UP, yaw)
	for i in n:
		var t := float(i) / n
		box(Vector3(width, rise / n, run * (1.0 - t)), pos + B * Vector3(0, rise * t + rise / n * 0.5, run * (1.0 - t) * 0.5), m, yaw, false)
	# invisible ramp for walking
	var ang := atan2(rise, run)
	var s := BoxShape3D.new(); s.size = Vector3(width, 0.2, sqrt(rise * rise + run * run))
	shapes.append([s, Transform3D(B * Basis(Vector3.RIGHT, ang), pos + B * Vector3(0, rise * 0.5 - 0.08, run * 0.5))])
	# balustrades
	for sx: float in [-1.0, 1.0]:
		var bb := BoxMesh.new(); bb.size = Vector3(0.3, 0.55, sqrt(rise * rise + run * run))
		mesh(bb, Mats.stone(), Transform3D(B * Basis(Vector3.RIGHT, ang), pos + B * Vector3(sx * (width * 0.5 + 0.15), rise * 0.5 + 0.3, run * 0.5)))

func hall(pos: Vector3, yaw: float, hw: float, hd: float, h := 5.0, tiers := 1, open := false, lanterns := true) -> void:
	var B := Basis(Vector3.UP, yaw)
	var ph := 1.2
	platform(pos, yaw, hw + 1.6, hd + 1.6, ph + 0.6)
	steps(pos + B * Vector3(0, -0.6, hd + 1.6), yaw, minf(hw, 6.0), ph, 2.2)
	var base := pos + Vector3(0, ph, 0)
	var cols_x := maxi(2, int(hw * 2.0 / 3.6) + 1); var cols_z := maxi(2, int(hd * 2.0 / 3.6) + 1)
	for i in cols_x:
		for j in cols_z:
			if i > 0 and i < cols_x - 1 and j > 0 and j < cols_z - 1: continue
			var x := lerpf(-hw, hw, float(i) / (cols_x - 1)); var z := lerpf(-hd, hd, float(j) / (cols_z - 1))
			cyl(0.26, 0.29, h, base + B * Vector3(x, h * 0.5, z), Mats.lacquer(), 14)
			cyl(0.42, 0.46, 0.35, base + B * Vector3(x, 0.17, z), Mats.stone(), 12, false)
			# bracket set on top of each column
			box(Vector3(0.75, 0.3, 0.75), base + B * Vector3(x, h + 0.15, z), Mats.dark_wood(), yaw, false)
			box(Vector3(1.3, 0.18, 0.4), base + B * Vector3(x, h + 0.38, z), Mats.plain(Color("2f6a6a"), 0.6), yaw, false)
			box(Vector3(0.4, 0.18, 1.3), base + B * Vector3(x, h + 0.38, z), Mats.plain(Color("2f6a6a"), 0.6), yaw, false)
	# beams
	for sz: float in [-1.0, 1.0]:
		box(Vector3(hw * 2 + 0.6, 0.45, 0.35), base + B * Vector3(0, h - 0.1, sz * hd), Mats.lacquer(), yaw, false)
		box(Vector3(hw * 2 + 0.6, 0.22, 0.3), base + B * Vector3(0, h - 0.55, sz * hd), Mats.plain(Color("1f4d4f"), 0.5), yaw, false)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.35, 0.45, hd * 2 + 0.6), base + B * Vector3(sx * hw, h - 0.1, 0), Mats.lacquer(), yaw, false)
	if not open:
		# walls inset from the colonnade, with lattice doors on the front
		var iw := hw - 1.2; var id := hd - 1.2
		box(Vector3(iw * 2, h - 0.6, 0.25), base + B * Vector3(0, (h - 0.6) * 0.5, -id), Mats.plaster(), yaw)
		for sx: float in [-1.0, 1.0]:
			box(Vector3(0.25, h - 0.6, id * 2), base + B * Vector3(sx * iw, (h - 0.6) * 0.5, 0), Mats.plaster(), yaw)
		var panels := maxi(3, int(iw * 2.0 / 1.4))
		for k in panels:
			var x := lerpf(-iw, iw, (k + 0.5) / panels)
			box(Vector3(iw * 2.0 / panels - 0.08, h - 0.6, 0.12), base + B * Vector3(x, (h - 0.6) * 0.5, id), Mats.dark_wood(), yaw, k == 0 or k == panels - 1)
			for r in 6:
				box(Vector3(iw * 2.0 / panels - 0.3, 0.04, 0.16), base + B * Vector3(x, h * 0.35 + r * 0.32, id + 0.02), Mats.plain(Color("c9b48a"), 0.8), yaw, false)
			box(Vector3(iw * 2.0 / panels - 0.3, 0.06, 0.16), base + B * Vector3(x, 0.6, id + 0.02), Mats.plain(Color("c9b48a"), 0.8), yaw, false)
		box(Vector3(iw * 2, 0.3, 0.3), base + B * Vector3(0, h - 0.65, id), Mats.lacquer(), yaw, false)
		var s := BoxShape3D.new(); s.size = Vector3(iw * 2, h, id * 2)
		shapes.append([s, Transform3D(B, base + B * Vector3(0, h * 0.5, 0))])
	var ry := base.y + h + 0.45
	roof(Vector3(base.x, ry, base.z), yaw, hw + 2.4, hd + 2.2, minf(hd, hw) * 0.55 + 1.2, 0.5)
	if tiers > 1:
		var uh := h * 0.55
		box(Vector3((hw - 1.5) * 2, uh, (hd - 1.5) * 2), Vector3(base.x, ry + uh * 0.5 + 0.6, base.z) + Vector3.ZERO, Mats.plaster(), yaw, false)
		for i in 4:
			var sx := -1.0 if i < 2 else 1.0; var sz := -1.0 if i % 2 == 0 else 1.0
			cyl(0.2, 0.2, uh, Vector3(base.x, ry + uh * 0.5 + 0.6, base.z) + B * Vector3(sx * (hw - 1.5), 0, sz * (hd - 1.5)), Mats.lacquer(), 10, false)
		roof(Vector3(base.x, ry + uh + 0.8, base.z), yaw, hw - 0.2, hd - 0.4, minf(hd, hw) * 0.6 + 1.0, 0.45)
	if lanterns:
		for sx: float in [-1.0, 1.0]:
			var lp := base + B * Vector3(sx * hw * 0.55, h - 1.0, hd + 0.6)
			lantern_hang(lp)

func lantern_hang(p: Vector3) -> void:
	box(Vector3(0.03, 0.6, 0.03), p + Vector3(0, 0.55, 0), Mats.plain(Color("2a2420")), 0, false)
	sphere(0.32, p, Mats.glow(Color("ff5a3a"), 2.2, 1.0, false), Vector3(1, 1.25, 1))
	box(Vector3(0.36, 0.06, 0.36), p + Vector3(0, 0.38, 0), Mats.gold(), 0, false)
	box(Vector3(0.05, 0.3, 0.05), p + Vector3(0, -0.5, 0), Mats.plain(Color("c93a22")), 0, false)
	light(p, Color("ff9a5c"), 1.2, 7.0)

## A stone watchtower with a fire basket on top: the beacon of a town, seen from far off.
func beacon(p: Vector3, col := Color("ffa040")) -> void:
	box(Vector3(1.6, 0.6, 1.6), p + Vector3(0, 0.3, 0), Mats.stone(), 0, true)
	cyl(0.5, 0.65, 6.0, p + Vector3(0, 3.5, 0), Mats.stone(), 8, true)
	cyl(0.95, 0.6, 0.7, p + Vector3(0, 6.85, 0), Mats.plain(Color("3a2a1e")), 10, false)
	sphere(0.6, p + Vector3(0, 7.35, 0), Mats.glow(col, 4.0, 1.0, false), Vector3(1, 1.5, 1))
	sphere(0.35, p + Vector3(0, 8.0, 0), Mats.glow(col.lerp(Color("fff0a0"), 0.5), 5.0, 1.0, false), Vector3(1, 1.6, 1))
	light(p + Vector3(0, 7.6, 0), col, 3.0, 26.0)
	Glow.add(p + Vector3(0, 7.8, 0), col, 4.0)

## A brazier on a short stand: a fire bowl lighting a square or a gate.
func brazier(p: Vector3, col := Color("ff9a40")) -> void:
	cyl(0.12, 0.18, 1.2, p + Vector3(0, 0.6, 0), Mats.plain(Color("2a2420")), 6, true)
	cyl(0.55, 0.3, 0.4, p + Vector3(0, 1.35, 0), Mats.plain(Color("3a2a1e")), 10, false)
	sphere(0.35, p + Vector3(0, 1.7, 0), Mats.glow(col, 3.5, 1.0, false), Vector3(1, 1.4, 1))
	light(p + Vector3(0, 1.9, 0), col, 2.0, 14.0)

func lantern_post(p: Vector3) -> void:
	cyl(0.45, 0.55, 0.3, p + Vector3(0, 0.15, 0), Mats.stone(), 8, false)
	cyl(0.14, 0.18, 1.3, p + Vector3(0, 0.95, 0), Mats.stone(), 8)
	box(Vector3(0.75, 0.12, 0.75), p + Vector3(0, 1.65, 0), Mats.stone(), 0, false)
	box(Vector3(0.5, 0.5, 0.5), p + Vector3(0, 1.95, 0), Mats.glow(Color("ffd08a"), 2.5, 1.0, false), 0, false)
	for k in 4:
		box(Vector3(0.08, 0.55, 0.08), p + Vector3(0.27 * (1 if k < 2 else -1), 1.95, 0.27 * (1 if k % 2 else -1)), Mats.stone(), 0, false)
	box(Vector3(0.9, 0.14, 0.9), p + Vector3(0, 2.28, 0), Mats.stone(), 0, false)
	cyl(0.0, 0.55, 0.35, p + Vector3(0, 2.5, 0), Mats.stone(), 4, false)
	light(p + Vector3(0, 1.95, 0), Color("ffb070"), 1.4, 10.0)

func pagoda(pos: Vector3, tiers := 7, w := 6.0) -> void:
	var y := pos.y
	platform(pos, 0.0, w + 2.0, w + 2.0, 1.4)
	y += 0.8
	for i in tiers:
		var hh := 3.2 - i * 0.18; var ww := w * pow(0.88, i)
		box(Vector3(ww * 2, hh, ww * 2), Vector3(pos.x, y + hh * 0.5, pos.z), Mats.plaster(), PI / 8.0 * 0.0, true)
		for k in 4:
			var a := k * PI * 0.5
			var c := Vector3(sin(a) * ww, 0, cos(a) * ww)
			box(Vector3(ww * 0.7, hh * 0.65, 0.1), Vector3(pos.x, y + hh * 0.42, pos.z) + c * 1.005, Mats.dark_wood(), a, false)
			for s: float in [-1.0, 1.0]:
				cyl(0.16, 0.16, hh, Vector3(pos.x, y + hh * 0.5, pos.z) + Basis(Vector3.UP, a) * Vector3(s * ww, 0, ww), Mats.lacquer(), 8, false)
		roof(Vector3(pos.x, y + hh + 0.2, pos.z), 0.0, ww + 1.6, ww + 1.6, 1.4 + ww * 0.12, 0.08, false)
		y += hh + 1.0
	cyl(0.08, 0.2, 4.0, Vector3(pos.x, y + 1.6, pos.z), Mats.gold(), 8, false)
	for k in 5: sphere(0.35 - k * 0.04, Vector3(pos.x, y + 0.5 + k * 0.7, pos.z), Mats.gold())

func paifang(pos: Vector3, yaw: float, w := 10.0, h := 7.5, plaque := true) -> void:
	var B := Basis(Vector3.UP, yaw)
	for sx: float in [-1.0, -0.36, 0.36, 1.0]:
		var hh := h if absf(sx) < 0.5 else h * 0.78
		cyl(0.32, 0.36, hh, pos + B * Vector3(sx * w * 0.5, hh * 0.5, 0), Mats.lacquer(), 14)
		box(Vector3(1.1, 1.0, 1.1), pos + B * Vector3(sx * w * 0.5, 0.5, 0), Mats.stone(), yaw)
	box(Vector3(w * 0.36 + 1.2, 0.55, 0.5), pos + B * Vector3(0, h * 0.82, 0), Mats.lacquer(), yaw, false)
	box(Vector3(w * 0.36 + 1.0, 0.3, 0.45), pos + B * Vector3(0, h * 0.64, 0), Mats.plain(Color("1f4d4f"), 0.5), yaw, false)
	if plaque:
		box(Vector3(2.6, 1.1, 0.2), pos + B * Vector3(0, h * 0.73, 0.2), Mats.plain(Color("163b3d"), 0.4), yaw, false)
		box(Vector3(2.8, 0.1, 0.24), pos + B * Vector3(0, h * 0.73 + 0.6, 0.2), Mats.gold(), yaw, false)
		box(Vector3(2.8, 0.1, 0.24), pos + B * Vector3(0, h * 0.73 - 0.6, 0.2), Mats.gold(), yaw, false)
	roof(pos + Vector3(0, h + 0.1, 0), yaw, w * 0.2 + 1.2, 1.5, 1.2, 0.6, false)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(w * 0.32 + 0.3, 0.45, 0.45), pos + B * Vector3(sx * w * 0.68 * 0.5 + sx * 0.4, h * 0.66, 0), Mats.lacquer(), yaw, false)
		roof(pos + B * Vector3(sx * w * 0.36 + sx * 0.4, h * 0.78 + 0.1, 0), yaw, w * 0.16 + 0.7, 1.2, 0.9, 0.6, false)

func pavilion(pos: Vector3, r := 3.5, h := 3.4) -> void:
	platform(pos, 0.0, r + 0.6, r + 0.6, 1.0)
	var base := pos + Vector3(0, 0.4, 0)
	for k in 6:
		var a := k * TAU / 6.0
		cyl(0.17, 0.19, h, base + Vector3(sin(a) * r, h * 0.5, cos(a) * r), Mats.lacquer(), 10)
		var a2 := (k + 1) * TAU / 6.0
		var p0 := Vector3(sin(a) * r, 0, cos(a) * r); var p1 := Vector3(sin(a2) * r, 0, cos(a2) * r)
		box(Vector3(p0.distance_to(p1), 0.3, 0.25), base + (p0 + p1) * 0.5 + Vector3(0, h - 0.15, 0), Mats.lacquer(), atan2(p1.x - p0.x, p1.z - p0.z) - PI / 2, false)
		if k != 0:
			box(Vector3(p0.distance_to(p1), 0.12, 0.45), base + (p0 + p1) * 0.5 + Vector3(0, 0.5, 0), Mats.dark_wood(), atan2(p1.x - p0.x, p1.z - p0.z) - PI / 2, false)
	roof(base + Vector3(0, h + 0.05, 0), 0.0, r + 1.3, r + 1.3, r * 0.75, 0.04, false)
	cyl(0.0, 0.25, 1.0, base + Vector3(0, h + r * 0.75 + 0.5, 0), Mats.gold(), 8, false)

func wall(a: Vector3, b: Vector3, h := 2.8) -> void:
	var mid := (a + b) * 0.5; var len := a.distance_to(b); var yaw := atan2(b.x - a.x, b.z - a.z) + PI * 0.5
	box(Vector3(len, h, 0.6), mid + Vector3(0, h * 0.5 - 0.5, 0), Mats.plaster(), yaw)
	box(Vector3(len, 0.5, 0.6), mid + Vector3(0, 0.25 - 0.5, 0), Mats.wall_stone(), yaw, false)
	roof(mid + Vector3(0, h - 0.45, 0), yaw, snappedf(len * 0.5 + 0.2, 0.5), 0.75, 0.38, 0.97, false)   # sizes snapped so the roof cache serves them

func bridge(a: Vector3, b: Vector3, w := 5.0, arch := 3.2) -> void:
	var n := 24; var mat := Mats.stone()
	var dir := (b - a); var len := dir.length(); dir = dir / len; var yaw := atan2(dir.x, dir.z)
	var B := Basis(Vector3.UP, yaw)
	for i in n:
		var t0 := float(i) / n; var t1 := float(i + 1) / n
		var p0 := a.lerp(b, t0) + Vector3(0, sin(t0 * PI) * arch, 0); var p1 := a.lerp(b, t1) + Vector3(0, sin(t1 * PI) * arch, 0)
		var mid := (p0 + p1) * 0.5; var seg := p1 - p0
		var bas := Basis.looking_at(seg.normalized(), Vector3.UP)
		var bm := BoxMesh.new(); bm.size = Vector3(w, 0.7, seg.length() + 0.04)
		mesh(bm, mat, Transform3D(bas, mid - Vector3(0, 0.35, 0)))
		var s := BoxShape3D.new(); s.size = bm.size; shapes.append([s, Transform3D(bas, mid - Vector3(0, 0.35, 0))])
		for sx: float in [-1.0, 1.0]:
			var rail := BoxMesh.new(); rail.size = Vector3(0.25, 0.75, seg.length() + 0.04)
			mesh(rail, mat, Transform3D(bas, mid + bas * Vector3(sx * (w * 0.5 - 0.12), 0.38, 0)))
			var rs := BoxShape3D.new(); rs.size = rail.size; shapes.append([rs, Transform3D(bas, mid + bas * Vector3(sx * (w * 0.5 - 0.12), 0.38, 0))])
			if i % 4 == 0: box(Vector3(0.4, 1.1, 0.4), p0 + B * Vector3(sx * (w * 0.5 - 0.12), 0.45, 0), mat, yaw, false)
	# arch underside
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) + Vector3(0, sin(t * PI) * arch, 0)
		var depth := p.y - minf(a.y, b.y) + 1.5
		if t < 0.18 or t > 0.82: box(Vector3(w, depth, len / n + 0.02), p - Vector3(0, depth * 0.5 + 0.6, 0), mat, yaw, false)
