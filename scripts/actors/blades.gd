class_name Blades
extends RefCounted
## The jian, after antiques of the Ming and Qing: a slender ridged blade inlaid with the seven brass stars of the Big
## Dipper, a winged guard, a grip bound in black cord between brass collars, a lobed pommel and a silk tassel; its
## scabbard is dark red lacquer with brass mounts. Few faces and one small hand-dotted texture, as on a PS2.
## Built along +Y with the grip at the origin; the blade's flats face +-Z.
const TASSEL := preload("res://scripts/actors/tassel.gd")
const BASE := 0.128      # where the blade leaves the guard
const TIP := 0.955
static var _mats := {}
static var _parts := {}

## Patches of the texture, in pixels: the blade up the left side, then brass, cord, silk and lacquer.
const W := 64
const H := 128
const STEEL := Rect2(0, 0, 16, 128)
const BRASS := Rect2(16, 0, 24, 32)
const CORD := Rect2(16, 32, 24, 40)
const SILK := Rect2(16, 72, 24, 24)
const LACQUER := Rect2(40, 0, 24, 128)

static func jian() -> Node3D:
	var root := Node3D.new()
	if _parts.is_empty(): _build()
	_mesh(root, "Blade", _parts.blade, _steel())
	_mesh(root, "Hilt", _parts.hilt, _paint())
	var t := TASSEL.new(); t.name = "Tassel"; t.position = Vector3(0, -0.083, 0); root.add_child(t)
	t.basis = Basis(Vector3.RIGHT, PI)
	_mesh(t, "Silk", _parts.tassel, _paint())
	return root

static func scabbard() -> MeshInstance3D:
	if _parts.is_empty(): _build()
	var mi := MeshInstance3D.new(); mi.name = "Scabbard"; mi.mesh = _parts.scabbard; mi.material_override = _paint()
	return mi

static func _mesh(root: Node3D, name: String, m: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new(); mi.name = name; mi.mesh = m; mi.material_override = mat; root.add_child(mi)

# ───────────── paint ─────────────
static func _steel() -> StandardMaterial3D:
	if not _mats.has("steel"):
		var m := _paint().duplicate() as StandardMaterial3D
		m.metallic = 0.35; m.metallic_specular = 0.7; m.roughness = 0.38
		_mats.steel = m
	return _mats.steel
static func _paint() -> StandardMaterial3D:
	if not _mats.has("paint"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = _texture(); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = 0.62; m.metallic = 0.1; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats.paint = m
	return _mats.paint

static func _texture() -> ImageTexture:
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	# steel: v runs from the guard to the point, u from the edge to the ridge. Bright ground edge, darker flat, stains low down.
	for y in H:
		for x in 16:
			var v := y / 127.0
			var c := Color("8d9796").lerp(Color("a9b3b1"), smoothstep(0.1, 0.9, v))
			if x < 3: c = Color("dfe6e2")
			elif x == 3: c = Color("727c7c")
			elif x > 13: c = Color("c3cbc8")
			c = c.darkened(rng.randf() * 0.09)
			if x > 3 and rng.randf() < 0.05 * (1.2 - v): c = c.lerp(Color("5d5548"), 0.5)
			if v < 0.035: c = c.darkened(0.3)
			img.set_pixel(x, y, c)
	# the Big Dipper, handle first: brass dots beside the ridge
	for s: Vector2i in [Vector2i(12, 14), Vector2i(8, 23), Vector2i(12, 32), Vector2i(8, 42), Vector2i(12, 51), Vector2i(7, 58), Vector2i(12, 66)]:
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]: img.set_pixelv(s + d, Color("d2a548"))
		img.set_pixelv(s, Color("f3d587"))
	# brass: chased scrollwork, dirt in the hollows, a worn bright rim
	for y in 32:
		for x in 24:
			var k := sin(x * 0.9 + 2.2 * sin(y * 0.55)) * sin(y * 0.8 + 1.7 * sin(x * 0.45))
			var c := Color("94763c")
			if absf(k) < 0.16: c = Color("7b6030")     # engraved lines
			elif k > 0.6: c = Color("a68847")
			if y < 3 or y > 28: c = Color("b69451")
			img.set_pixel(16 + x, y, c.darkened(rng.randf() * 0.1))
	# cord binding: crossed black cords with the red cloth beneath showing as small diamonds
	for y in 40:
		for x in 24:
			var u := posmod(x + y, 8); var w := posmod(x - y, 8)
			var c := Color("23222a")
			if u == 0 or w == 0: c = Color("3b3a46")
			if u in [3, 4, 5] and w in [3, 4, 5]: c = Color("7a2018")
			if u == 4 and w == 4: c = Color("a5382a")
			img.set_pixel(16 + x, 32 + y, c.darkened(rng.randf() * 0.12))
	# silk threads
	for x in 24:
		var tone := rng.randf_range(0.0, 0.35)
		for y in 24: img.set_pixel(16 + x, 72 + y, Color("b3261c").darkened(tone + rng.randf() * 0.08) if y > 3 else Color("d3a950"))
	# lacquer: dark red worn black, a faint lengthwise sheen
	for y in H:
		for x in 24:
			var c := Color("3a1012").lerp(Color("5c1a18"), exp(-pow((x - 9) / 4.0, 2.0)))
			if x == 8: c = Color("7d2f28")
			c = c.darkened(rng.randf() * 0.14)
			if rng.randf() < 0.012: c = Color("1b0c0c")
			img.set_pixel(40 + x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# ───────────── shapes ─────────────
static func _uv(r: Rect2, u: float, v: float) -> Vector2:
	return Vector2(r.position.x + 0.5 + u * (r.size.x - 1.0), r.position.y + 0.5 + v * (r.size.y - 1.0)) / Vector2(W, H)

static func _tri(st: SurfaceTool, p: Array, uv: Array) -> void:
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if n.length_squared() < 1e-16: return
	st.set_normal(n.normalized())
	for i in 3: st.set_uv(uv[i]); st.add_vertex(p[i])
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	_tri(st, [a, b, c], [ua, ub, uc]); _tri(st, [a, c, d], [ua, uc, ud])

## Rings up the Y axis: [y, half width x, half depth z]. A tapering, faceted tube.
static func _loft(st: SurfaceTool, rings: Array, sides: int, patch: Rect2, wrap := 2.0, tile := 1.0) -> void:
	var y0: float = rings[0][0]; var span: float = maxf(0.001, rings[-1][0] - y0)
	for i in rings.size() - 1:
		var a: Array = rings[i]; var b: Array = rings[i + 1]
		var va := pingpong((a[0] - y0) / span * tile, 1.0); var vb := pingpong((b[0] - y0) / span * tile, 1.0)
		for k in sides:
			var q0 := TAU * (k + 0.5) / sides; var q1 := TAU * (k + 1.5) / sides
			var u0 := pingpong(float(k) / sides * wrap, 1.0); var u1 := pingpong(float(k + 1) / sides * wrap, 1.0)
			_quad(st, Vector3(cos(q0) * a[1], a[0], sin(q0) * a[2]), Vector3(cos(q0) * b[1], b[0], sin(q0) * b[2]), Vector3(cos(q1) * b[1], b[0], sin(q1) * b[2]), Vector3(cos(q1) * a[1], a[0], sin(q1) * a[2]),
				_uv(patch, u0, va), _uv(patch, u0, vb), _uv(patch, u1, vb), _uv(patch, u1, va))
	for e in [0, rings.size() - 1]:
		var r: Array = rings[e]
		for k in sides:
			var q0 := TAU * (k + 0.5) / sides; var q1 := TAU * (k + 1.5) / sides
			var p := [Vector3(0, r[0], 0), Vector3(cos(q0) * r[1], r[0], sin(q0) * r[2]), Vector3(cos(q1) * r[1], r[0], sin(q1) * r[2])]
			if e == 0: p = [p[0], p[2], p[1]]
			_tri(st, p, [_uv(patch, 0.5, 0.5), _uv(patch, 0.2, 0.2), _uv(patch, 0.8, 0.2)])

## A cast plate: the right half of an outline from the bottom to the top, mirrored, thick in the middle and thin at the rim.
static func _plate(st: SurfaceTool, half: Array, core: float, rim: float) -> void:
	var lo := Vector2(9, 9); var hi := Vector2(-9, -9)
	for p: Vector2 in half: lo = lo.min(p); hi = hi.max(p)
	for sx: float in [-1.0, 1.0]:
		for i in half.size() - 1:
			var a: Vector2 = half[i]; var b: Vector2 = half[i + 1]
			var uv := func(p: Vector2) -> Vector2: return _uv(BRASS, p.x / hi.x, (p.y - lo.y) / (hi.y - lo.y))
			for sz: float in [-1.0, 1.0]:
				var q := [Vector3(0, a.y, core * sz), Vector3(a.x * sx, a.y, rim * sz), Vector3(b.x * sx, b.y, rim * sz), Vector3(0, b.y, core * sz)]
				var t := [uv.call(Vector2(0, a.y)), uv.call(a), uv.call(b), uv.call(Vector2(0, b.y))]
				if sx * sz < 0.0: q.reverse(); t.reverse()
				_quad(st, q[0], q[3], q[2], q[1], t[0], t[3], t[2], t[1])
			var e := [Vector3(a.x * sx, a.y, -rim), Vector3(a.x * sx, a.y, rim), Vector3(b.x * sx, b.y, rim), Vector3(b.x * sx, b.y, -rim)]
			if sx < 0.0: e.reverse()
			var g := _uv(BRASS, 0.5, 0.0); _quad(st, e[0], e[3], e[2], e[1], g, g, g, g)

static func _build() -> void:
	# blade: a flattened diamond, tapering, with a short leaf-shaped point
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.0, 0.0195, 0.0042], [0.3, 0.0180, 0.0037], [0.62, 0.0162, 0.0031], [0.9, 0.0145, 0.0026], [0.955, 0.0095, 0.0018], [1.0, 0.0, 0.0]]
	for i in rows.size() - 1:
		var a: Array = rows[i]; var b: Array = rows[i + 1]
		var ya := lerpf(BASE, TIP, a[0]); var yb := lerpf(BASE, TIP, b[0])
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var q := [Vector3(a[1] * sx, ya, 0), Vector3(b[1] * sx, yb, 0), Vector3(0, yb, b[2] * sz), Vector3(0, ya, a[2] * sz)]
				var t := [_uv(STEEL, 0, a[0]), _uv(STEEL, 0, b[0]), _uv(STEEL, 1, b[0]), _uv(STEEL, 1, a[0])]
				if sx * sz > 0.0: q.reverse(); t.reverse()
				_quad(st, q[0], q[1], q[2], q[3], t[0], t[1], t[2], t[3])
	_parts.blade = st.commit()
	# hilt: guard with wings swept toward the blade, collar, bound grip, collar, lobed pommel
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_plate(st, [Vector2(0.0, 0.098), Vector2(0.022, 0.100), Vector2(0.046, 0.107), Vector2(0.060, 0.121), Vector2(0.062, 0.139), Vector2(0.050, 0.133), Vector2(0.036, 0.126), Vector2(0.024, 0.133), Vector2(0.0, 0.141)], 0.0165, 0.006)
	_loft(st, [[0.076, 0.0165, 0.0135], [0.082, 0.0180, 0.0145], [0.102, 0.0185, 0.0150]], 8, BRASS)
	_loft(st, [[-0.044, 0.0145, 0.0118], [-0.015, 0.0162, 0.0130], [0.03, 0.0166, 0.0134], [0.076, 0.0150, 0.0122]], 8, CORD, 2.0, 2.0)
	_loft(st, [[-0.056, 0.0170, 0.0140], [-0.044, 0.0162, 0.0132]], 8, BRASS)
	_plate(st, [Vector2(0.0, -0.092), Vector2(0.011, -0.090), Vector2(0.017, -0.083), Vector2(0.026, -0.078), Vector2(0.029, -0.067), Vector2(0.023, -0.057), Vector2(0.0, -0.053)], 0.0150, 0.0075)
	_parts.hilt = st.commit()
	# tassel, along +Y from the pommel: cord, knot, collar, fringe
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, [[0.0, 0.0028, 0.0028], [0.055, 0.0028, 0.0028]], 4, SILK)
	_loft(st, [[0.050, 0.003, 0.003], [0.060, 0.0095, 0.0095], [0.071, 0.003, 0.003]], 4, SILK)
	_loft(st, [[0.071, 0.0075, 0.0075], [0.083, 0.0085, 0.0085]], 6, BRASS)
	_loft(st, [[0.081, 0.0080, 0.0080], [0.11, 0.0125, 0.0125], [0.2, 0.0145, 0.0145]], 6, SILK, 4.0)
	_parts.tassel = st.commit()
	# scabbard: lacquered wood, with a throat, two hanger bands and a chape
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, [[0.142, 0.0265, 0.0135], [0.5, 0.0250, 0.0125], [0.965, 0.0215, 0.0110]], 8, LACQUER)
	_loft(st, [[0.140, 0.0295, 0.0165], [0.196, 0.0285, 0.0155]], 8, BRASS)
	for y: float in [0.33, 0.53]:
		_loft(st, [[y, 0.0288, 0.0162], [y + 0.028, 0.0286, 0.0160]], 8, BRASS)
		_plate(st, [Vector2(0.0, y - 0.012), Vector2(0.012, y - 0.004), Vector2(0.016, y + 0.014), Vector2(0.012, y + 0.032), Vector2(0.0, y + 0.040)], 0.0185, 0.0150)
	_loft(st, [[0.905, 0.0250, 0.0140], [0.965, 0.0240, 0.0135], [0.982, 0.0170, 0.0100]], 8, BRASS)
	_parts.scabbard = st.commit()
