class_name Blades
extends RefCounted
## The jian, after antiques of the Ming and Qing: a slender ridged blade inlaid with the seven brass stars of the Big
## Dipper, a winged guard, a grip bound in black cord between brass collars, a lobed pommel and a silk tassel; its
## scabbard is dark red lacquer with brass mounts.
## The dao, after oxtail sabers (niuweidao) of the 1850s to 1910s: a broad blade with two grooves along the back that
## sweeps up and flares before the point, an iron dish guard, a drooping grip bound in green cord with a lanyard; its
## scabbard is black leather with brass cloud mounts.
## Few faces and one small hand-dotted texture, as on a PS2.
## Built along +Y with the grip at the origin; the blade's flats face +-Z.
const TASSEL := preload("res://scripts/actors/tassel.gd")
const BASE := 0.128      # where the blade leaves the guard
const TIP := 0.955
static var _mats := {}
static var _parts := {}

## Patches of the texture, in pixels: the blade up the left side, then brass, cord, silk and lacquer.
const W := 128
const H := 128
const STEEL := Rect2(0, 0, 16, 128)
const BRASS := Rect2(16, 0, 24, 32)
const CORD := Rect2(16, 32, 24, 40)
const SILK := Rect2(16, 72, 24, 24)
const LACQUER := Rect2(40, 0, 24, 128)
const SABER := Rect2(64, 0, 24, 128)     # u from the cutting edge to the back
const IRON := Rect2(88, 0, 16, 32)
const GREEN := Rect2(88, 32, 16, 40)
const BAND := Rect2(88, 72, 16, 16)
const LEATHER := Rect2(104, 0, 24, 64)
const CLOUD := Rect2(104, 64, 24, 32)    # brass ending in cloud heads, leather beyond them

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

## s stretches the blade, for the great sabers of chiefs and demons; the hilt still fits a hand.
static func dao(s := 1.0) -> Node3D:
	var root := Node3D.new()
	if _parts.is_empty(): _build()
	var k := "dao%.2f" % s
	if not _parts.has(k): _parts[k] = _saber_blade(s); _parts[k + "g"] = _dish(lerpf(1.0, s, 0.6))
	_mesh(root, "Blade", _parts[k], _steel())
	_mesh(root, "Guard", _parts[k + "g"], _paint())
	_mesh(root, "Hilt", _parts.dao_hilt, _paint())
	var t := TASSEL.new(); t.name = "Tassel"; t.position = Vector3(0.026, -0.066, 0); root.add_child(t)
	t.basis = Basis(Vector3.RIGHT, PI)
	_mesh(t, "Cord", _parts.lanyard, _paint())
	return root

static func dao_scabbard() -> MeshInstance3D:
	if _parts.is_empty(): _build()
	var mi := MeshInstance3D.new(); mi.name = "Scabbard"; mi.mesh = _parts.dao_scabbard; mi.material_override = _paint()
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
	_saber_paint(img, rng)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _saber_paint(img: Image, rng: RandomNumberGenerator) -> void:
	# steel: a bright ground edge, a cloudy temper line, then the flat with a wide groove and a narrow one along the back
	for y in H:
		for x in 24:
			var v := y / 127.0
			var c := Color("87918f").lerp(Color("a3adab"), smoothstep(0.1, 0.9, v))
			var temper := 5.5 + 0.9 * sin(y * 0.31) + 0.5 * sin(y * 0.83)
			if x < 2: c = Color("e0e6e2")
			elif x < temper: c = c.lerp(Color("bcc5c2"), 0.65)
			if v > 0.1 and v < (0.74 if x < 19 else 0.66):   # each groove: shadow on one lip, light on the other
				if x in [13, 20]: c = Color("59615f")
				elif x in [14, 15, 16]: c = Color("747e7c")
				elif x in [17, 22]: c = Color("ccd4d1")
				elif x == 21: c = Color("707a78")
			c = c.darkened(rng.randf() * 0.09)
			if x > 2 and rng.randf() < 0.045 * (1.25 - v): c = c.lerp(Color("544a3d"), 0.4)
			if v < 0.03: c = c.darkened(0.35)
			img.set_pixel(64 + x, y, c)
	# iron: brown-black patina, a rubbed rim
	for y in 32:
		for x in 16:
			var c := Color("3b332e").lerp(Color("51473f"), 0.5 + 0.5 * sin(x * 0.7 + sin(y * 0.6) * 1.6))
			if y < 2 or y > 29: c = Color("6d6259")
			if rng.randf() < 0.08: c = Color("5f3f2b")
			img.set_pixel(88 + x, y, c.darkened(rng.randf() * 0.14))
	# green cord wound round and round, crossing over at the front
	for y in 40:
		for x in 16:
			var c := Color("3f5442") if posmod(y + x / 5, 3) else Color("222e26")
			if x in [6, 7, 8, 9]: c = Color("586e55") if posmod(y + absi(x * 2 - 15), 6) < 3 else Color("28362c")
			img.set_pixel(88 + x, 32 + y, c.darkened(rng.randf() * 0.14))
	# a brass band
	for y in 16:
		for x in 16:
			var c := Color("94763c") if posmod(x + (y / 4) * 2, 5) else Color("6d5429")
			if y < 3 or y > 12: c = Color("b69451")
			img.set_pixel(88 + x, 72 + y, c.darkened(rng.randf() * 0.1))
	# leather: black, ribbed across, rubbed brown on the high side
	var hide := func(x: int, y: int) -> Color:
		var c := Color("201d1c").lerp(Color("393230"), exp(-pow((x - 10) / 5.0, 2.0)))
		if y % 3 == 0: c = c.darkened(0.3)
		if rng.randf() < 0.03: c = Color("4a3a2c")
		return c.darkened(rng.randf() * 0.14)
	for y in 64:
		for x in 24: img.set_pixel(104 + x, y, hide.call(x, y))
	# the mounts: engraved brass that breaks into curling cloud heads
	for y in 32:
		for x in 24:
			var rim := 19.0 + 6.0 * absf(sin(x * 0.27)) - (7.0 if x > 9 and x < 15 else 0.0)
			var hole := Vector2(x - 12, (y - 13) * 0.8).length()
			var c: Color = hide.call(x, y)
			if y < rim and hole > 3.6:
				c = Color("94763c")
				if absf(sin(x * 0.8 + 2.0 * sin(y * 0.5)) * sin(y * 0.7)) < 0.13: c = Color("7b6030")
				if y < 2 or y > rim - 2.0 or hole < 4.8: c = Color("bd9b57")
				c = c.darkened(rng.randf() * 0.1)
			img.set_pixel(104 + x, 64 + y, c)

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

## Rings up the Y axis: [y, half width x, half depth z, middle x (0)]. A tapering, faceted tube.
static func _loft(st: SurfaceTool, rings: Array, sides: int, patch: Rect2, wrap := 2.0, tile := 1.0) -> void:
	var y0: float = rings[0][0]; var span: float = rings[-1][0] - y0
	var down := span < 0.0   # listed from the far end: the patch starts there, and the faces must still look outward
	for i in rings.size() - 1:
		var a: Array = rings[i]; var b: Array = rings[i + 1]
		var oa := Vector3(a[3] if a.size() > 3 else 0.0, 0, 0); var ob := Vector3(b[3] if b.size() > 3 else 0.0, 0, 0)
		var va := pingpong((a[0] - y0) / span * tile, 1.0); var vb := pingpong((b[0] - y0) / span * tile, 1.0)
		for k in sides:
			var q0 := TAU * (k + 0.5) / sides; var q1 := TAU * (k + 1.5) / sides
			var u0 := pingpong(float(k) / sides * wrap, 1.0); var u1 := pingpong(float(k + 1) / sides * wrap, 1.0)
			var q := [oa + Vector3(cos(q0) * a[1], a[0], sin(q0) * a[2]), ob + Vector3(cos(q0) * b[1], b[0], sin(q0) * b[2]), ob + Vector3(cos(q1) * b[1], b[0], sin(q1) * b[2]), oa + Vector3(cos(q1) * a[1], a[0], sin(q1) * a[2])]
			var t := [_uv(patch, u0, va), _uv(patch, u0, vb), _uv(patch, u1, vb), _uv(patch, u1, va)]
			if down: q.reverse(); t.reverse()
			_quad(st, q[0], q[1], q[2], q[3], t[0], t[1], t[2], t[3])
	for e in [0, rings.size() - 1]:
		var r: Array = rings[e]; var o: float = r[3] if r.size() > 3 else 0.0
		for k in sides:
			var q0 := TAU * (k + 0.5) / sides; var q1 := TAU * (k + 1.5) / sides
			var p := [Vector3(o, r[0], 0), Vector3(o + cos(q0) * r[1], r[0], sin(q0) * r[2]), Vector3(o + cos(q1) * r[1], r[0], sin(q1) * r[2])]
			if (e == 0) != down: p = [p[0], p[2], p[1]]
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
	_build_dao()

# ───────────── the dao ─────────────
# From guard to point: how far along, the back's x, the blade's width, half the thickness of the back. The edge faces +X.
const SWEEP := [[0.0, -0.0200, 0.0400, 0.0044], [0.2, -0.0185, 0.0405, 0.0038], [0.4, -0.0185, 0.0420, 0.0032], [0.58, -0.0215, 0.0455, 0.0027],
	[0.72, -0.0275, 0.0530, 0.0022], [0.82, -0.0345, 0.0595, 0.0018], [0.89, -0.0415, 0.0580, 0.0015], [0.95, -0.0490, 0.0450, 0.0012], [0.985, -0.0545, 0.0220, 0.0009], [1.0, -0.0575, 0.0, 0.0]]
const DAO_BASE := 0.12
const DAO_LENGTH := 0.75
const DAO_TIP := Vector3(-0.0575, DAO_BASE + DAO_LENGTH, 0)

static func _saber_blade(s: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SWEEP.size() - 1:
		var a: Array = SWEEP[i]; var b: Array = SWEEP[i + 1]
		var rows := []
		for r: Array in [a, b]:
			var y: float = DAO_BASE + DAO_LENGTH * r[0] * s
			var back: float = r[1] * s; var wide: float = r[2] * s
			rows.append([Vector3(back + wide, y, 0), Vector3(back + wide * 0.62, y, r[3] * s * 0.85), Vector3(back, y, r[3] * s)])
		for sz: float in [-1.0, 1.0]:
			for k in 2:   # the bevel, then the flat
				var u0: float = [0.0, 0.38, 1.0][k]; var u1: float = [0.0, 0.38, 1.0][k + 1]
				var m := Vector3(1, 1, sz)
				var q := [rows[0][k] * m, rows[1][k] * m, rows[1][k + 1] * m, rows[0][k + 1] * m]
				var t := [_uv(SABER, u0, a[0]), _uv(SABER, u0, b[0]), _uv(SABER, u1, b[0]), _uv(SABER, u1, a[0])]
				if sz > 0.0: q.reverse(); t.reverse()
				_quad(st, q[0], q[1], q[2], q[3], t[0], t[1], t[2], t[3])
		var m2 := Vector3(1, 1, -1); var g := _uv(SABER, 0.45, a[0]); var h := _uv(SABER, 0.45, b[0])
		_quad(st, rows[0][2] * m2, rows[1][2] * m2, rows[1][2], rows[0][2], g, h, h, g)
	return st.commit()

## The guard: an oval iron dish, its rim turned up round the blade.
static func _dish(s: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, [[0.106, 0.026 * s, 0.022 * s], [0.109, 0.045 * s, 0.037 * s], [0.128, 0.048 * s, 0.040 * s], [0.128, 0.042 * s, 0.034 * s], [0.116, 0.037 * s, 0.029 * s]], 12, IRON)
	return st.commit()

## The middle of the scabbard at a height: it follows the blade.
static func _sheath(y: float, wide: float, deep: float) -> Array:
	var t := clampf((y - DAO_BASE) / DAO_LENGTH, 0.0, 1.0)
	return [y, wide, deep, 0.003 - 0.034 * pow(maxf(0.0, t - 0.3) / 0.7, 1.7)]

static func _build_dao() -> void:
	# hilt: iron ferrule, a cord-bound grip that droops toward the edge, a flaring iron cap with the tang's nut
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, [[0.080, 0.0172, 0.0140], [0.108, 0.0185, 0.0152]], 8, IRON)
	_loft(st, [[-0.046, 0.0160, 0.0128, 0.014], [-0.020, 0.0166, 0.0134, 0.006], [0.010, 0.0170, 0.0136, 0.001], [0.045, 0.0165, 0.0134], [0.081, 0.0158, 0.0128]], 8, GREEN, 2.0, 2.0)
	_loft(st, [[-0.080, 0.0225, 0.0175, 0.027], [-0.074, 0.0225, 0.0175, 0.025], [-0.044, 0.0170, 0.0138, 0.0135]], 8, IRON)
	_loft(st, [[-0.087, 0.0045, 0.0045, 0.029], [-0.079, 0.0065, 0.0065, 0.027]], 6, BAND)
	_parts.dao_hilt = st.commit()
	# lanyard: doubled green cord, a knot, two frayed ends
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-0.003, 0.003]: _loft(st, [[0.0, 0.0024, 0.0024, x], [0.045, 0.0024, 0.0024, -x], [0.085, 0.0024, 0.0024, x * 0.5]], 4, GREEN)
	_loft(st, [[0.080, 0.004, 0.004], [0.090, 0.0085, 0.0085], [0.102, 0.004, 0.004]], 5, GREEN)
	for x: float in [-1.0, 1.0]: _loft(st, [[0.100, 0.0026, 0.0026, 0.002 * x], [0.135, 0.0030, 0.0030, 0.007 * x], [0.165 + 0.012 * x, 0.0055, 0.0055, 0.008 * x]], 4, GREEN)
	_parts.lanyard = st.commit()
	# scabbard: leather over wood, throat and chape in brass, two bands under a hanger along the back
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := []
	for y: float in [0.135, 0.33, 0.5, 0.62, 0.74, 0.83, 0.895]: body.append(_sheath(y, lerpf(0.0285, 0.0325, smoothstep(0.4, 0.8, y)), 0.0135))
	_loft(st, body, 8, LEATHER, 2.0, 3.0)
	_loft(st, [_sheath(0.131, 0.0310, 0.0160), _sheath(0.215, 0.0305, 0.0155)], 8, CLOUD)
	_loft(st, [_sheath(0.918, 0.0170, 0.0095), _sheath(0.905, 0.0290, 0.0140), _sheath(0.870, 0.0345, 0.0155), _sheath(0.780, 0.0345, 0.0155)], 8, CLOUD)
	for y: float in [0.27, 0.43]: _loft(st, [_sheath(y, 0.0315, 0.0165), _sheath(y + 0.026, 0.0315, 0.0165)], 8, BAND)
	_loft(st, [[0.245, 0.002, 0.003, -0.030], [0.262, 0.007, 0.005, -0.034], [0.300, 0.007, 0.005, -0.036], [0.318, 0.0035, 0.004, -0.033], [0.408, 0.0035, 0.004, -0.033], [0.426, 0.007, 0.005, -0.036], [0.464, 0.007, 0.005, -0.034], [0.481, 0.002, 0.003, -0.030]], 6, BAND, 2.0, 5.0)
	_parts.dao_scabbard = st.commit()
