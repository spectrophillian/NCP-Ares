class_name SiteKit
extends Builder
## The Azure Cloud Sect's building style, made available to the rest of the valley (scripts/world/inner_valley.gd, isles.gd).
## It stamps the sect's own pieces (scenes/prefabs/courtyard) and adds the shaping tools they were modelled with in
## tools/blender/courtyard.py: closed skins, beams, turned profiles. Everything still ends up merged per material and
## block, so a place costs a few dozen draw calls however many pieces it has. `recolor` lays a place's own colours over the sect's.

const KIT := "res://scenes/prefabs/courtyard/"
const PIECE := preload("res://scripts/world/courtyard_piece.gd")

var recolor := {}      # Material -> Material
var far := 0.0         # metres past which this kit's meshes are not drawn (0: always drawn)
var halos := []        # [position, colour, size]: far glows, registered at commit
var live := false      # built after the world (the isles): the glows go on the site itself
var _raw := {}         # Material -> {block -> [vertices, normals]}
var _fires := []       # [Transform3D, Color]

## A surface of a place's own. `contact` 0 leaves out the darkening near the terrain.
static func tone(name: String, scale: float, tint: Color, key := "", grime := 0.55, contact := 1.0) -> ShaderMaterial:
	var m := Mats.pbr(name, scale, tint, -1.0, "site%s%.1f" % [key, contact], false, grime)
	m.set_shader_parameter("contact", contact)
	return m
static func snow() -> Material:
	return Mats.plain(Color("d9e0e8"), 1.0, 0.0, "snow")
static func crag_rock() -> ShaderMaterial:
	return tone("cliff_side", 6.0, Color(1.25, 1.5, 1.72), "crag", 0.35, 0.0)

func _st(mat: Material, at := Vector3.ZERO) -> SurfaceTool:
	return super(recolor.get(mat, mat), at)

func roof(pos: Vector3, yaw: float, hw: float, hd: float, h: float, ridge := 0.55, collide := true) -> void:
	var n := roofs.size()
	super(pos, yaw, hw, hd, h, ridge, collide)
	for i in range(n, roofs.size()): roofs[i][1] = recolor.get(roofs[i][1], roofs[i][1])

## A real light without the haze Builder's lights carry (they bloom in mist and hide what stands behind them).
func lamp(p: Vector3, col: Color, energy: float, rng: float, haze := 0.0) -> OmniLight3D:
	var o := OmniLight3D.new(); o.position = p; o.light_color = col; o.light_energy = energy; o.omni_range = rng; o.shadow_enabled = false; o.light_volumetric_fog_energy = haze
	o.distance_fade_enabled = true; o.distance_fade_begin = 80.0; o.distance_fade_length = 25.0; root.add_child(o); return o

func glow_at(p: Vector3, c: Color, size := 1.0) -> void:
	halos.append([p, c, size])

func commit(shadows := true) -> Node3D:
	for mat in _raw:
		for b in _raw[mat]:
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _raw[mat][b][0]; a[Mesh.ARRAY_NORMAL] = _raw[mat][b][1]
			a[Mesh.ARRAY_INDEX] = PackedInt32Array(range(_raw[mat][b][0].size()))   # the primitives are indexed: an unindexed part would be dropped
			var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			super._st(mat, Vector3((b.x + 0.5) * BLOCK, 0, (b.y + 0.5) * BLOCK)).append_from(m, 0, Transform3D.IDENTITY)
	_raw.clear()
	super(shadows)
	if not _fires.is_empty(): root.add_child(_fire_mesh())
	if far > 0.0:
		for ch in root.get_children(): if ch is GeometryInstance3D and ch.visibility_range_end == 0.0: ch.visibility_range_end = far
	if live:
		var big := halos.filter(func(g): return g[2] >= 3.0)   # these are all drawn at a beacon's size
		if not big.is_empty(): Glow.add_live(root, big)
	else:
		for g in halos: Glow.add(g[0], g[1], g[2])
	halos.clear()
	return root

# ───────────── shaping ─────────────
func _push(mat: Material, V: PackedVector3Array, N: PackedVector3Array) -> void:
	if V.is_empty(): return
	mat = recolor.get(mat, mat)
	if not _raw.has(mat): _raw[mat] = {}
	var k := Vector2i(floori(V[0].x / BLOCK), floori(V[0].z / BLOCK))
	if not _raw[mat].has(k): _raw[mat][k] = [PackedVector3Array(), PackedVector3Array()]
	_raw[mat][k][0].append_array(V); _raw[mat][k][1].append_array(N)

## Close a stack of matching point loops into a flat-faceted shell. With `cap` given, faces that look up take that
## material instead (snow on a crag, moss on a rock).
func skin(rings: Array, mat: Material, cap: Material = null, steep := 0.55) -> void:
	var n: int = rings[0].size(); var T := PackedVector3Array()
	for i in rings.size() - 1:
		var p: PackedVector3Array = rings[i]; var q: PackedVector3Array = rings[i + 1]
		for j in n:
			var k := (j + 1) % n
			T.append_array([p[j], p[k], q[k], p[j], q[k], q[j]])
	var a: PackedVector3Array = rings[0]; var z: PackedVector3Array = rings[-1]
	for j in range(1, n - 1): T.append_array([a[0], a[j + 1], a[j], z[0], z[j], z[j + 1]])
	var vol := 0.0; var o := a[0]   # which way the loops run
	for i in range(0, T.size(), 3): vol += (T[i] - o).dot((T[i + 1] - o).cross(T[i + 2] - o))
	var V := PackedVector3Array(); var N := PackedVector3Array(); var V2 := PackedVector3Array(); var N2 := PackedVector3Array()
	for i in range(0, T.size(), 3):
		var p0 := T[i]; var p1 := T[i + 1]; var p2 := T[i + 2]
		if vol < 0.0: var s := p1; p1 = p2; p2 = s
		var nr := (p1 - p0).cross(p2 - p0)
		if nr.length_squared() < 1e-10: continue
		nr = nr.normalized()
		if cap and nr.y > steep: V2.append_array([p0, p2, p1]); N2.append_array([nr, nr, nr])
		else: V.append_array([p0, p2, p1]); N.append_array([nr, nr, nr])
	_push(mat, V, N)
	if cap: _push(cap, V2, N2)

static func loop(c: Vector3, r: float, n: int, B := Basis.IDENTITY, squash := 1.0, phase := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := phase + i * TAU / n
		out.append(c + B * Vector3(cos(a) * r, 0, sin(a) * r * squash))
	return out

## A turned shape: [height, radius] pairs stacked on `p`. `B` tilts it, `squash` flattens it front to back.
func turn(p: Vector3, profile: Array, mat: Material, n := 10, B := Basis.IDENTITY, squash := 1.0, phase := 0.0) -> void:
	var rings := []
	for q: Array in profile: rings.append(loop(p + B * Vector3(0, q[0], 0), maxf(q[1], 0.001), n, B, squash, phase))
	skin(rings, mat)

## A squared timber from a to z; `taper` is the far end's size against the near one's.
func beam(a: Vector3, z: Vector3, width: float, mat: Material, depth := -1.0, taper := 1.0) -> void:
	var ax := (z - a).normalized(); var u := ax.cross(Vector3.UP)
	if u.length() < 0.001: u = Vector3.RIGHT
	u = u.normalized(); var v := ax.cross(u); var d := width if depth < 0.0 else depth
	var rings := []
	for e: Array in [[a, 1.0], [z, taper]]:
		var r := PackedVector3Array()
		for s: Array in [[1, 1], [-1, 1], [-1, -1], [1, -1]]: r.append(e[0] + (u * s[0] * width * 0.5 + v * s[1] * d * 0.5) * e[1])
		rings.append(r)
	skin(rings, mat)

## A round limb through points, with a radius at each: horns, ribs, roots, branches.
func tube(pts: Array, radii: Array, mat: Material, n := 7, cap: Material = null) -> void:
	var rings := []; var ref := Vector3.UP
	var span: Vector3 = (pts[-1] - pts[0]).normalized()
	if absf(span.y) > 0.8: ref = Vector3(0.31, 0, 0.95)
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(ref).normalized(); if x.length() < 0.5: x = Vector3.RIGHT
		rings.append(loop(pts[i], maxf(radii[i], 0.002), n, Basis(x, d, x.cross(d))))
	skin(rings, mat, cap)

## Rubble, a tooth of rock, a fallen block: a lumpy closed stone.
func lump(p: Vector3, size: Vector3, seed: int, mat: Material, cap: Material = null, n := 7, collide := false) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var B := Basis(Vector3.UP, rng.randf() * TAU); var rings := []; var hull := PackedVector3Array()
	for q: Array in [[-0.5, 0.62], [-0.12, 1.0], [0.24, 0.86], [0.5, 0.42]]:
		var r := PackedVector3Array()
		for i in n:
			var a := i * TAU / n; var k: float = q[1] * rng.randf_range(0.78, 1.14)
			r.append(p + B * Vector3(cos(a) * k * size.x * 0.5, (q[0] + rng.randf_range(-0.07, 0.07)) * size.y, sin(a) * k * size.z * 0.5))
		rings.append(r); hull.append_array(r)
	skin(rings, mat, cap)
	if collide: _hull(hull)

func _hull(pts: PackedVector3Array) -> void:
	var s := ConvexPolygonShape3D.new(); s.points = pts; shapes.append([s, Transform3D.IDENTITY])

## A needle of mountain rock: upright clefts, stepped ledges, a leaning broken top. h < 0 hangs down (an isle's underside).
func crag(p: Vector3, r: float, h: float, seed: int, mat: Material, cap: Material = null, collide := true, n := 9) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var cleft := []; for i in n: cleft.append(rng.randf_range(0.72, 1.2))
	var lean := Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.16, 0.16)) * absf(h)
	var rings := []; var hull := PackedVector3Array()
	for q: Array in [[0.0, 1.0], [0.2, 0.9], [0.23, 0.78], [0.46, 0.66], [0.5, 0.54], [0.74, 0.42], [0.78, 0.3], [0.94, 0.17], [1.0, 0.05]]:
		var ring := PackedVector3Array(); var t: float = q[0]
		for i in n:
			var a := i * TAU / n; var k: float = r * q[1] * cleft[i] * rng.randf_range(0.9, 1.1)
			ring.append(p + lean * t * t + Vector3(cos(a) * k, h * clampf(t + rng.randf_range(-0.035, 0.035), 0.0, 1.0), sin(a) * k))
		rings.append(ring)
		if q[0] in [0.0, 0.2, 0.46, 0.74, 1.0]: hull.append_array(ring)
	skin(rings, mat, cap, 0.42)
	if collide: _hull(hull)

## A flat ring (or part of one) of paving, laid on a floor. Its top is at c.y.
func ring(c: Vector3, r0: float, r1: float, mat: Material, thick := 0.08, n := 48, a0 := 0.0, a1 := TAU) -> void:
	var full := absf(a1 - a0 - TAU) < 0.001; var rings := []; r0 = maxf(r0, 0.05)   # (a disc is a ring with a very small hole)
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n); var d := Vector3(cos(a), 0, sin(a))
		rings.append(PackedVector3Array([c + d * r0, c + d * r1, c + d * r1 - Vector3(0, thick, 0), c + d * r0 - Vector3(0, thick, 0)]))
	if not full: skin(rings, mat); return
	# a closed ring has no ends to cap: emit the top and the two edges only
	var V := PackedVector3Array(); var N := PackedVector3Array()
	for i in n:
		var p: PackedVector3Array = rings[i]; var q: PackedVector3Array = rings[i + 1]
		for f: Array in [[p[0], q[0], q[1], p[1]], [p[1], q[1], q[2], p[2]], [q[0], p[0], p[3], q[3]]]:
			var nr: Vector3 = (f[2] - f[0]).cross(f[1] - f[0]).normalized()
			if nr.y < -0.5 or (absf(nr.y) < 0.5 and nr.dot((f[0] - c) * (1.0 if f[0] == p[1] else -1.0)) < 0.0): nr = -nr
			var order := [0, 1, 2, 0, 2, 3]
			if (f[1] - f[0]).cross(f[2] - f[0]).dot(nr) > 0.0: order = [0, 2, 1, 0, 3, 2]
			for k in order: V.append(f[k]); N.append(nr)
	_push(mat, V, N)

# ───────────── the sect's own pieces ─────────────
static var _kit := {}
static func kit(id: String) -> Dictionary:
	if _kit.has(id): return _kit[id]
	var n: Node3D = (load(KIT + id + ".tscn") as PackedScene).instantiate()
	var parts := []; var solid := []; var tiles := PackedVector3Array()
	for mi: MeshInstance3D in n.get_node("Model").find_children("*", "MeshInstance3D", true, false):
		var X := Transform3D.IDENTITY; var q: Node = mi
		while q != n: X = (q as Node3D).transform * X; q = q.get_parent()
		for s in mi.mesh.get_surface_count():
			var slot := mi.mesh.surface_get_material(s).resource_name
			parts.append([mi.mesh, s, slot, X])
			if slot == "tile":
				var a := mi.mesh.surface_get_arrays(s)
				for i in a[Mesh.ARRAY_INDEX]: tiles.append(X * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
	if n.has_node("Body"):
		for cs in n.get_node("Body").get_children(): solid.append([cs.shape, cs.transform])
	n.free()
	_kit[id] = {parts = parts, solid = solid, tiles = tiles}
	return _kit[id]

## Merge one of the sect's pieces into this place. `skip` leaves out surfaces by name, `lean` tips it over (x, z).
## `land` makes the tiled roof solid, so a sword rider can stand on it.
func stamp(id: String, p: Vector3, yaw := 0.0, size := Vector3.ONE, solid := true, lean := Vector2.ZERO, skip := [], land := false) -> Transform3D:
	var k := kit(id); var R := Basis(Vector3.UP, yaw) * Basis.from_euler(Vector3(lean.x, 0, lean.y))
	var X := Transform3D(R * Basis.from_scale(size), p)
	for q: Array in k.parts:
		if not q[2] in skip: _st(PIECE._surface(q[2]), p).append_from(q[0], q[1], X * (q[3] as Transform3D))
	if solid:
		for s: Array in k.solid: shapes.append([_scaled(s[0], size), Transform3D(R, X * (s[1] as Transform3D).origin)])
	if land:
		var f := PackedVector3Array(); f.resize(k.tiles.size())
		for i in f.size(): f[i] = k.tiles[i] * size
		var sh := ConcavePolygonShape3D.new(); sh.set_faces(f); sh.backface_collision = true
		shapes.append([sh, Transform3D(R, p)])
	return X

static func _scaled(s: Shape3D, k: Vector3) -> Shape3D:
	if s is BoxShape3D: var b := BoxShape3D.new(); b.size = (s as BoxShape3D).size * k; return b
	var c := CylinderShape3D.new(); c.radius = s.radius * k.x; c.height = s.height * k.y; return c

func lantern(p: Vector3, yaw := 0.0, size := 1.0, col := Color("ff9a5c"), halo := 0.6) -> void:
	stamp("lantern", p, yaw, Vector3.ONE * size, false)
	if halo > 0.0: glow_at(p - Vector3(0, 0.7 * size, 0), col, halo)

func path_light(p: Vector3, size := 1.16, col := Color("ffb070"), halo := 1.0) -> void:
	stamp("path_light", p, 0.0, Vector3.ONE * size)
	glow_at(p + Vector3(0, 1.53 * size, 0), col, halo)

func standard(p: Vector3, yaw := 0.0, size := 1.3, lean := Vector2.ZERO) -> void:
	stamp("standard", p, yaw, Vector3.ONE * size, true, lean)

# ───────────── fire ─────────────
static var _tongues: ArrayMesh
static func _tongue_mesh() -> ArrayMesh:
	if _tongues: return _tongues
	var k := SiteKit.new(null)
	for q: Array in [[Vector3.ZERO, 1.0, 0.3], [Vector3(0.2, 0.02, 0.06), 0.62, 0.19], [Vector3(-0.14, 0.02, 0.17), 0.7, 0.2], [Vector3(-0.08, 0.02, -0.2), 0.54, 0.19]]:
		k.turn(q[0], [[0.0, q[2] * 0.55], [q[1] * 0.2, q[2]], [q[1] * 0.45, q[2] * 0.72], [q[1] * 0.75, q[2] * 0.3], [q[1], 0.0]], null, 6)
	var V := PackedVector3Array(); var N := PackedVector3Array()
	for b in k._raw[null]: V.append_array(k._raw[null][b][0]); N.append_array(k._raw[null][b][1])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N
	_tongues = ArrayMesh.new(); _tongues.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _tongues

static var _flame_mat: ShaderMaterial
func _fire_mesh() -> MultiMeshInstance3D:
	if _flame_mat == null: _flame_mat = ShaderMaterial.new(); _flame_mat.shader = load("res://shaders/flame.gdshader")
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _tongue_mesh(); mm.instance_count = _fires.size()
	for i in _fires.size(): mm.set_instance_transform(i, _fires[i][0]); mm.set_instance_color(i, _fires[i][1])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _flame_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = "Fires"
	_fires.clear()
	return mi

## A flame `h` metres tall standing on p. `glare` sets its far glow (0: none).
func fire(p: Vector3, h: float, col: Color, glare := 1.0) -> void:
	_fires.append([Transform3D(Basis(Vector3.UP, p.x * 3.1 + p.z).scaled(Vector3(h * 0.8, h, h * 0.8)), p), col])
	if glare > 0.0: glow_at(p + Vector3(0, h * 0.5, 0), col, glare)

## A bronze fire bowl on a stone foot. Its rim is at 1.45 m times `size`.
func fire_bowl(p: Vector3, col := Color("ff9a40"), size := 1.0, lit := true) -> void:
	turn(p, [[0.0, 0.5 * size], [0.16 * size, 0.5 * size], [0.22 * size, 0.34 * size], [0.3 * size, 0.2 * size]], Mats.wall_stone(), 8)
	turn(p, [[0.28 * size, 0.17 * size], [0.62 * size, 0.12 * size], [0.7 * size, 0.2 * size], [0.78 * size, 0.12 * size], [1.04 * size, 0.18 * size]], PIECE._surface("bronze"), 8)
	turn(p, [[1.0 * size, 0.2 * size], [1.16 * size, 0.46 * size], [1.38 * size, 0.6 * size], [1.45 * size, 0.6 * size], [1.45 * size, 0.5 * size], [1.3 * size, 0.42 * size]], PIECE._surface("bronze"), 10)
	turn(p, [[1.38 * size, 0.6 * size], [1.44 * size, 0.63 * size]], PIECE._surface("gold"), 10)
	fire(p + Vector3(0, 1.3 * size, 0), 1.15 * size, col, 1.2 * size)
	if lit: lights.append([p + Vector3(0, 1.95 * size, 0), col, 0.99, 11.0 + 3.0 * size])   # under 1: its far glow is already set
	var s := CylinderShape3D.new(); s.radius = 0.5 * size; s.height = 1.5 * size
	shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.75 * size, 0))])

## A stone beacon tower in the shape of the sect's garden lanterns, with a fire in its chamber.
func beacon_tower(p: Vector3, col: Color, size := 3.3) -> void:
	stamp("path_light", p, 0.0, Vector3.ONE * size, true, Vector2.ZERO, ["wick"])
	fire(p + Vector3(0, 1.34 * size, 0), 0.42 * size, col, 4.0)
	fire(p + Vector3(0.05 * size, 1.34 * size, 0.04 * size), 0.34 * size, col.lerp(Color("fff0a0"), 0.4), 0.0)
	lights.append([p + Vector3(0, 1.6 * size, 0), col, 0.99, 24.0])

# ───────────── architecture ─────────────
## The sect's column: stone foot, turned drum, dark lacquer shaft with bronze bands, and a stepped bracket set.
func column(p: Vector3, h: float, r := 0.19, brackets := true, collide := true, broken := false) -> void:
	var k := r / 0.19; var gold := PIECE._surface("gold")
	box(Vector3(0.68 * k, 0.26 * k, 0.68 * k), p + Vector3(0, 0.13 * k, 0), Mats.wall_stone(), 0.0, false)
	turn(p, [[0.24 * k, 0.32 * k], [0.39 * k, 0.25 * k], [0.48 * k, 0.31 * k], [0.54 * k, 0.25 * k]], Mats.court_floor(), 8)
	if broken:   # snapped off, the top splintered
		turn(p, [[0.5 * k, 1.08 * r], [h * 0.9, r]], Mats.lacquer(), 9)
		for i in 5: beam(p + Vector3(cos(i * 1.3) * r * 0.55, h * 0.86, sin(i * 1.3) * r * 0.55), p + Vector3(cos(i * 1.3) * r * 0.8, h * (1.0 + 0.09 * (i % 3)), sin(i * 1.3) * r * 0.8), r * 0.7, Mats.dark_wood(), -1.0, 0.15)
	else: turn(p, [[0.5 * k, 1.08 * r], [h, 0.95 * r]], Mats.lacquer(), 10)
	for y: float in [0.6 * k] + ([] if broken else [h - 0.83 * k, h - 0.68 * k]): turn(p, [[y, r * 1.13], [y + 0.062 * k, r * 1.13]], gold, 10)
	if brackets and not broken:
		for i in 3: box(Vector3(0.55 + i * 0.38, 0.17, 0.59 + i * 0.27) * k, p + Vector3(0, h - (0.52 - 0.17 * i) * k, 0), PIECE._surface("trim") if i != 1 else Mats.dark_wood(), 0.0, false)
	if collide:
		var s := CylinderShape3D.new(); s.radius = r * 1.3; s.height = h
		shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0))])

## The great gate, its lanterns and standards (see AzureSect.paifang). Every measure follows `size`.
func gate(p: Vector3, yaw: float, size := 1.88, flags := true, lamps := true) -> void:
	stamp("gate", p, yaw, Vector3.ONE * size, true, Vector2.ZERO, [], true)
	var B := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		if lamps: lantern(p + B * Vector3(s * 2.35, 4.25, 1.02) * size, yaw, 0.77 * size)
		if flags: standard(p + B * Vector3(s * 3.3, 0.0, -0.48) * size, yaw, 0.78 * size)

## The two-storey hall on its stone platform, front towards local +z, `size` scaling the building alone.
func great_hall(p: Vector3, yaw: float, size: Vector3, stair := 8.0, rise := 1.2, lamps := true) -> void:
	var B := Basis(Vector3.UP, yaw); var hw := 4.9 * size.x; var hd := 2.75 * size.z
	platform(p, yaw, hw + 1.6, hd + 1.6, rise + 0.6)
	steps(p + B * Vector3(0, 0, hd + 1.6), yaw, stair, rise, rise * 2.2)
	var base := p + Vector3(0, rise + 0.09, 0)
	stamp("hall", base, yaw, size, false, Vector2.ZERO, [], true)
	var up := BoxShape3D.new(); up.size = Vector3(8.56, 2.85, 4.72) * size
	shapes.append([up, Transform3D(B, base + Vector3(0, 5.84 * size.y, 0))])
	var room := BoxShape3D.new(); room.size = Vector3(8.55, 4.25, 4.3) * size
	shapes.append([room, Transform3D(B, base + B * (Vector3(0, 2.125, -0.4) * size))])
	for x: float in [-4.2, -1.4, 1.4, 4.2]:
		var s := CylinderShape3D.new(); s.height = 4.25 * size.y; s.radius = 0.29 * size.x
		shapes.append([s, Transform3D(Basis.IDENTITY, base + B * (Vector3(x, 0, 2.45) * size) + Vector3(0, s.height * 0.5, 0))])
		if lamps: lantern(base + B * (Vector3(x, 4.18, 3.04) * size), yaw, size.y * 0.8)
	for s: float in [-1.0, 1.0]:
		balustrade(base + B * Vector3(s * (stair * 0.5 + 0.35), 0, hd + 1.27), base + B * Vector3(s * (hw + 1.25), 0, hd + 1.27))
		balustrade(base + B * Vector3(s * (hw + 1.25), 0, hd + 1.27), base + B * Vector3(s * (hw + 1.25), 0, -hd - 1.27))

## The sect's low stone rail: capped posts with a bar and a panel between them. Follows a slope.
func balustrade(a: Vector3, z: Vector3, gap := 2.2, collide := true, post: Material = null, rail: Material = null) -> void:
	var ps := post if post else Mats.stone(); var rl := rail if rail else Mats.wall_stone()
	var flat := Vector2(z.x - a.x, z.z - a.z); var n := maxi(1, roundi(flat.length() / gap)); var yaw := atan2(-flat.y, flat.x)
	for i in n + 1:
		var p := a.lerp(z, float(i) / n)
		box(Vector3(0.36, 1.06, 0.36), p + Vector3(0, 0.45, 0), ps, yaw, false)
		box(Vector3(0.46, 0.1, 0.46), p + Vector3(0, 1.02, 0), rl, yaw, false)
	beam(a + Vector3(0, 0.76, 0), z + Vector3(0, 0.76, 0), 0.2, rl, 0.16)
	beam(a + Vector3(0, 0.36, 0), z + Vector3(0, 0.36, 0), 0.12, ps, 0.42)
	if collide:
		var L := a.distance_to(z); var s := BoxShape3D.new(); s.size = Vector3(L + 0.3, 1.05, 0.36)
		var bx := (z - a) / L; var bz := bx.cross(Vector3.UP).normalized()
		shapes.append([s, Transform3D(Basis(bx, bz.cross(bx), bz), (a + z) * 0.5 + Vector3(0, 0.5, 0))])

## Balustrade round part of a circle.
func rail_arc(c: Vector3, r: float, a0: float, a1: float, collide := true, post: Material = null, rail: Material = null) -> void:
	var n := maxi(1, roundi(absf(a1 - a0) * r / 2.4))
	for i in n:
		var p := lerpf(a0, a1, float(i) / n); var q := lerpf(a0, a1, float(i + 1) / n)
		balustrade(c + Vector3(cos(p), 0, sin(p)) * r, c + Vector3(cos(q), 0, sin(q)) * r, 9.0, collide, post, rail)

## A paved lane with stone borders, laid over a level floor (no collision: feet never catch on it).
func lane(a: Vector3, z: Vector3, width: float, mat: Material = null, edge: Material = null) -> void:
	var yaw := atan2(z.x - a.x, z.z - a.z); var L := Vector2(z.x - a.x, z.z - a.z).length(); var B := Basis(Vector3.UP, yaw)
	box(Vector3(width, 0.12, L), (a + z) * 0.5 - Vector3(0, 0.06, 0), mat if mat else Mats.stone(), yaw, false)
	for s: float in [-1.0, 1.0]: box(Vector3(0.27, 0.12, L), (a + z) * 0.5 + B * Vector3(s * (width * 0.5 + 0.13), -0.054, 0), edge if edge else Mats.wall_stone(), yaw, false)

## An open walk under a tiled roof (see AzureSect._gallery), its length along local x.
func gallery(c: Vector3, yaw: float, bays: int, depth := 1.55, h := 3.62, lamps := true) -> void:
	var B := Basis(Vector3.UP, yaw); var L := 3.8 * bays
	box(Vector3(L + 1.0, 0.7, depth * 2.0 + 0.9), c + Vector3(0, -0.26, 0), Mats.stone(), yaw)
	for s: float in [-1.0, 1.0]:
		box(Vector3(L + 0.8, 0.24, 0.24), c + B * Vector3(0, h - 0.08, s * depth), Mats.lacquer(), yaw, false)
		for i in bays + 1:
			var f := c + B * Vector3(3.8 * i - L * 0.5, 0.08, s * depth)
			cyl(0.165, 0.19, h, f + Vector3(0, h * 0.5, 0), Mats.dark_wood(), 10)
			box(Vector3(0.6, 0.44, 0.6), f + Vector3(0, 0.22, 0), Mats.wall_stone(), yaw, false)
			box(Vector3(0.68, 0.21, 0.76), f + Vector3(0, h + 0.05, 0), Mats.lacquer(), yaw, false)
			if lamps and s > 0.0 and (i == 0 or i == bays): lantern(f + B * Vector3(0, h + 0.1, 0.5), yaw, 0.81)
	roof(c + Vector3(0, h + 0.3, 0), yaw, L * 0.5 + 1.22, depth + 1.15, 1.53, 0.81)

## A compound wall from a to z on level ground, in panels with a capped pier at every joint. `broken` holds the
## numbers of the panels that have come down.
func panel_wall(a: Vector3, z: Vector3, h := 2.7, gap := 4.6, broken := [], seed := 1) -> void:
	var n := maxi(1, roundi(a.distance_to(z) / gap)); var d := (z - a) / n; var yaw := atan2(-d.z, d.x)
	for i in n + 1: pier(a + d * i, h)
	for i in n: _panel(a + d * i, a + d * (i + 1), yaw, h, i in broken, seed + i)

func pier(p: Vector3, h: float, yaw := 0.0) -> void:
	stamp("pier", p, yaw, Vector3(1.0, h / 2.65, 1.0) * Vector3(1.15, 1.0, 1.15))

func _panel(a: Vector3, z: Vector3, yaw: float, h: float, broken: bool, seed: int, cap: Material = null) -> void:
	var L := a.distance_to(z); var m := (a + z) * 0.5
	if not broken:
		stamp("wall", m, yaw, Vector3(L / 4.0, h / 2.7, 1.25))
		if cap: beam(a + Vector3(0, h * 1.01, 0), z + Vector3(0, h * 1.01, 0), 0.5, cap, 0.1)
		return
	# a breach: the footing survives, torn down in steps to the middle, with its stones lying about
	var rng := RandomNumberGenerator.new(); rng.seed = seed * 7 + 3
	var u := (z - a) / L; var side := u.cross(Vector3.UP); var N := 7; var rings := []
	for i in N + 1:
		var t := float(i) / N; var top := h * (0.16 + 0.8 * pow(absf(t * 2.0 - 1.0), 1.6)) * rng.randf_range(0.82, 1.12)
		var p := a + u * L * t
		rings.append(PackedVector3Array([p + side * 0.29, p + side * 0.27 + Vector3(0, top, 0), p - side * 0.27 + Vector3(0, top * rng.randf_range(0.86, 1.05), 0), p - side * 0.29]))
	skin(rings, Mats.wall_stone(), cap)
	for i in 5: lump(m + u * rng.randf_range(-L, L) * 0.36 + side * rng.randf_range(-1.5, 1.5) + Vector3(0, 0.14, 0), Vector3(rng.randf_range(0.4, 1.0), rng.randf_range(0.3, 0.6), rng.randf_range(0.4, 0.8)), seed * 11 + i, Mats.wall_stone(), cap)
	var s := BoxShape3D.new(); s.size = Vector3(L, h * 0.3, 0.6)
	shapes.append([s, Transform3D(Basis(Vector3.UP, yaw), m + Vector3(0, h * 0.15, 0))])
	for q: float in [-1.0, 1.0]:
		var e := BoxShape3D.new(); e.size = Vector3(L * 0.2, h * 0.8, 0.6)
		shapes.append([e, Transform3D(Basis(Vector3.UP, yaw), m + u * q * L * 0.4 + Vector3(0, h * 0.4, 0))])

## A light timber railing with a lattice of slats.
func rail(a: Vector3, z: Vector3, h := 0.92, wood: Material = null) -> void:
	var m := wood if wood else Mats.dark_wood(); var L := a.distance_to(z); var n := maxi(2, roundi(L / 0.34)); var yaw := atan2(-(z - a).z, (z - a).x)
	for y: float in [0.14, h * 0.74, h]: beam(a + Vector3(0, y, 0), z + Vector3(0, y, 0), 0.1 if y < h else 0.15, m if y < h else Mats.lacquer(), 0.08)
	for i in n + 1: box(Vector3(0.055, h * 0.62, 0.05), a.lerp(z, float(i) / n) + Vector3(0, 0.14 + h * 0.3, 0), m, yaw, false)
	var s := BoxShape3D.new(); s.size = Vector3(L, h, 0.16); shapes.append([s, Transform3D(Basis(Vector3.UP, yaw), (a + z) * 0.5 + Vector3(0, h * 0.5, 0))])

## A lattice window or screen, `lit` from behind, standing on p (its middle), facing local z both ways.
func lattice(p: Vector3, yaw: float, w: float, h: float, lit: Material, cols := 4, rows := 5) -> void:
	var B := Basis(Vector3.UP, yaw); var m := Mats.dark_wood()
	box(Vector3(w, h, 0.05), p + Vector3(0, h * 0.5, 0), lit, yaw, false)
	for i in cols + 1: box(Vector3(0.1 if i in [0, cols] else 0.05, h, 0.13), p + B * Vector3(w * (float(i) / cols - 0.5), h * 0.5, 0), m, yaw, false)
	for i in rows + 1: box(Vector3(w, 0.1 if i in [0, rows] else 0.05, 0.13), p + Vector3(0, h * i / rows, 0), m, yaw, false)

## A fence of cane posts and rails following the ground through (x, z) points.
func cane_fence(pts: Array, h := 1.0, gap := 1.7) -> void:
	var cane := SiteKit.tone("wood_floor_worn", 1.4, Color("b8a46a"), "cane", 0.4)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var z: Vector2 = pts[i + 1]; var n := maxi(1, roundi(a.distance_to(z) / gap)); var last := Vector3.ZERO
		for k in n + 1:
			var q := a.lerp(z, float(k) / n); var p := Vector3(q.x, Terrain.h(q.x, q.y), q.y)
			turn(p, [[-0.3, 0.06], [h + 0.12, 0.05]], cane, 6)
			if k > 0:
				for y: float in [0.38, 0.86]: beam(last + Vector3(0, h * y, 0), p + Vector3(0, h * y, 0), 0.07, cane)
				beam(last + Vector3(0, h * 0.38, 0), p + Vector3(0, h * 0.86, 0), 0.05, cane)
			last = p

## A swept roof like the sect's great hall, but come apart: cells of tile where `gone(x, z)` (both -1..1 across the plan)
## is false, bare rafters where it is true. Centred on `base` at the eaves; the ridge runs along local x.
func ruined_roof(base: Vector3, yaw: float, w: float, d: float, rise: float, gone: Callable) -> void:
	var X := Transform3D(Basis(Vector3.UP, yaw), base); var a := w * 0.5; var hd := d * 0.5; var rg := a - hd * 0.78; var down := Vector3(0, -0.2, 0)
	var front := func(u: float, t: float, s: float) -> Vector3: return Vector3(u * (rg + (a - rg) * t), rise * (pow(1.0 - t, 1.85) + (0.06 + 0.36 * t) * pow(absf(u), 5.0)), s * hd * t)
	var flank := func(u: float, t: float, s: float) -> Vector3: return Vector3(s * (rg + (a - rg) * t), rise * (pow(1.0 - t, 1.85) + 0.06 * (1.0 - t) + 0.42 * t * pow(absf(u), 4.0)), u * t * hd)
	var tile := PIECE._surface("tile") as Material; var wood := Mats.dark_wood(); var top := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		for f: Array in [[front, 22], [flank, 10]]:
			var P: Callable = f[0]; var nu: int = f[1]; var nt := 6
			for i in nu:
				for j in nt:
					var u0 := -1.0 + 2.0 * i / nu; var u1 := -1.0 + 2.0 * (i + 1) / nu; var t0 := float(j) / nt; var t1 := float(j + 1) / nt
					var q := [P.call(u0, t0, s), P.call(u1, t0, s), P.call(u1, t1, s), P.call(u0, t1, s)]; var m: Vector3 = (q[0] + q[2]) * 0.5
					if gone.call(m.x / a, m.z / hd): continue
					var hi := PackedVector3Array(); var lw := PackedVector3Array()
					for v: Vector3 in q: hi.append(X * v); lw.append(X * (v + down))
					skin([lw, hi], tile); top.append_array([hi[0], hi[1], hi[2], hi[0], hi[2], hi[3]])
					if j == nt - 1: beam(X * q[3], X * q[2], 0.24, tile, 0.26)
					elif i % 2 == 0: beam(X * (q[0] + Vector3(0, 0.03, 0)), X * (q[3] + Vector3(0, 0.03, 0)), 0.16, tile, 0.16)   # a rib of cover tiles
			for i in range(0, nu + 1, 2):   # rafters, bared where the tiles are gone
				var u := -1.0 + 2.0 * i / nu
				for j in 3: beam(X * (P.call(u, j / 3.0, s) + Vector3(0, -0.34, 0)), X * (P.call(u, (j + 1) / 3.0, s) + Vector3(0, -0.34, 0)), 0.17, wood)
			for t: float in [0.36, 0.7, 0.985]:
				for i in range(0, nu, 2): beam(X * (P.call(-1.0 + 2.0 * i / nu, t, s) + Vector3(0, -0.48, 0)), X * (P.call(-1.0 + 2.0 * (i + 2) / nu, t, s) + Vector3(0, -0.48, 0)), 0.15, wood)
		for e: float in [-1.0, 1.0]:   # the four hips, ending in horns
			for j in 6:
				var m: Vector3 = front.call(e, (j + 0.5) / 6.0, s)
				if not gone.call(m.x / a, m.z / hd): beam(X * front.call(e, j / 6.0, s), X * front.call(e, (j + 1) / 6.0, s), 0.3, tile)
			var c: Vector3 = front.call(e, 1.0, s)
			if not gone.call(e * 0.97, s * 0.97): tube([X * c, X * (c + Vector3(e * 0.5, 0.35, s * 0.4)), X * (c + Vector3(e * 0.62, 0.95, s * 0.5)), X * (c + Vector3(e * 0.4, 1.5, s * 0.32))], [0.2, 0.17, 0.1, 0.01], tile, 6)
	for i in 10:
		var u := -1.0 + 0.2 * i; var m: Vector3 = front.call(u + 0.1, 0.0, 1.0)
		if not gone.call(m.x / a, 0.0): beam(X * front.call(u, 0.0, 1.0), X * front.call(u + 0.2, 0.0, 1.0), 0.36, tile, 0.42)
	var sh := ConcavePolygonShape3D.new(); sh.set_faces(top); sh.backface_collision = true; shapes.append([sh, Transform3D.IDENTITY])

## A jagged crack in level ground, glowing from below.
func crack(a: Vector3, dir: float, length: float, width: float, seed: int, mat: Material) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var p := a; var ang := dir; var n := maxi(3, int(length / 1.1)); var l := PackedVector3Array(); var r := PackedVector3Array()
	for i in n + 1:
		var side := Vector3(-sin(ang), 0, cos(ang)); var w := width * (1.0 - float(i) / n) * rng.randf_range(0.6, 1.3)
		l.append(p + side * w * 0.5); r.append(p - side * w * 0.5)
		if i == n / 2 and length > 5.0: crack(p, ang + (0.8 if rng.randf() < 0.5 else -0.8), length * 0.42, width * 0.6, seed + 91, mat)
		ang = dir + rng.randf_range(-0.7, 0.7); p += Vector3(cos(ang), 0, sin(ang)) * length / n
	InnerValley.sheet(self, [l, r], mat)

func skull(p: Vector3, size: float, yaw: float, bone: Material, eye: Material) -> void:
	var B := Basis(Vector3.UP, yaw)
	turn(p, [[0.12 * size, 0.24 * size], [0.3 * size, 0.42 * size], [0.62 * size, 0.46 * size], [0.86 * size, 0.3 * size], [0.94 * size, 0.08 * size]], bone, 7, B, 1.15)
	box(Vector3(0.4, 0.26, 0.3) * size, p + B * Vector3(0, 0.14, 0.3) * size, bone, yaw, false)
	for s: float in [-1.0, 1.0]: box(Vector3(0.2, 0.19, 0.12) * size, p + B * Vector3(s * 0.17, 0.48, 0.43) * size, eye, yaw, false)

## Flat links between two hooks, sagging in the middle.
func chain(a: Vector3, z: Vector3, sag: float, mat: Material, link := 0.42, thick := 0.09) -> void:
	var n := maxi(3, int(a.distance_to(z) / (link * 0.82))); var last := a
	for i in range(1, n + 1):
		var t := float(i) / n; var p := a.lerp(z, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var over := (p - last) * 0.1
		if i % 2: beam(last - over, p + over, thick * 2.0, mat, thick * 0.7)
		else: beam(last - over, p + over, thick * 0.7, mat, thick * 2.0)
		last = p

## Flagstones set into sloping ground along a line of (x, z) points.
func stepping_stones(pts: Array, width: float, seed: int, mat: Material = null) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var z: Vector2 = pts[i + 1]; var n := maxi(1, int(a.distance_to(z) / 1.02)); var dir := (z - a).normalized()
		for k in n:
			for s: float in ([-0.26, 0.26] if width > 1.7 else [0.0]):
				var q := a.lerp(z, (k + 0.5) / n) + dir.orthogonal() * (s * width + rng.randf_range(-0.08, 0.08))
				var nr := Terrain.normal(q.x, q.y); var x := nr.cross(Vector3(dir.x, 0, dir.y)).normalized()
				var B := Basis(x, nr, x.cross(nr)) * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)); var w := width * (0.47 if width > 1.7 else 0.9)
				var c := Vector3(q.x, Terrain.h(q.x, q.y) + 0.035, q.y); var hw := w * 0.5; var hl := 0.45; var c0 := rng.randf_range(0.08, 0.2)
				var o := PackedVector3Array()
				for e: Vector2 in [Vector2(-hw + c0, -hl), Vector2(hw - c0, -hl), Vector2(hw, -hl + c0), Vector2(hw, hl - c0), Vector2(hw - c0, hl), Vector2(-hw + c0, hl), Vector2(-hw, hl - c0), Vector2(-hw, -hl + c0)]: o.append(c + B * Vector3(e.x, 0, e.y))
				var u := PackedVector3Array(); for e in o: u.append(e - nr * 0.16)
				skin([u, o], mat if mat else Mats.court_floor())
