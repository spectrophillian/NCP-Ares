class_name Icons
## Inventory sprites, drawn pixel by pixel at 32 × 32 the first time each is asked for (no image files), then
## cached. Shown scaled up with nearest filtering for the chunky pixel look of the rest of the UI.
##   Icons.pill(colour, grade)      a shaded pill; higher grades get a gold halo
##   Icons.herb(id, age)            one plant per herb (HERBS[id].look); old herbs glow
##   Icons.item(kind, colour)       stones, blood, sword, robe, pendant, ring, weights, jian, dao, fist

const S := 32
const INK := Color(0.07, 0.055, 0.045)
static var _cache := {}
static var _light := Vector3(-0.45, -0.6, 0.66).normalized()

static func pill(col: Color, grade := 0, failed := false, mark := 0) -> ImageTexture:
	var key := "pill:%s:%d:%s:%d" % [col.to_html(), grade, failed, mark]
	if _cache.has(key): return _cache[key]
	var im := _img()
	_ball(im, Vector2(16.5, 28.0), 9.0, 2.2, Color(0, 0, 0, 0.35), 0.0, false)   # shadow
	if failed:
		_ball(im, Vector2(15, 18), 8.0, 7.0, col); _ball(im, Vector2(20, 20), 5.0, 4.5, col.darkened(0.1)); _ball(im, Vector2(11, 21), 4.0, 3.5, col.darkened(0.2))
	else:
		_ball(im, Vector2(16, 17), 9.5, 9.5, col)
		var dk := Color(col.darkened(0.45), 0.85)
		match mark % 5:   # each recipe its own marking
			1: _ring(im, Vector2(16, 30), 13.5, 0.8, col.darkened(0.35), PI * 1.22, PI * 1.78)   # a groove round the middle
			2: for sp in [Vector2i(13, 19), Vector2i(18, 14), Vector2i(20, 20), Vector2i(15, 23), Vector2i(11, 15), Vector2i(22, 17)]: _put(im, sp.x, sp.y, dk)
			3: _curve(im, [Vector2(11, 20), Vector2(14, 15), Vector2(19, 15), Vector2(21, 19), Vector2(17, 22)], 1.0, dk)   # a swirl
			4: _line(im, Vector2(16, 9), Vector2(16, 25), 1.0, dk); _line(im, Vector2(8, 17), Vector2(24, 17), 1.0, dk)
		if grade >= 1: _ring(im, Vector2(16, 17), 9.0, 0.9, col.lightened(0.45), 0.0, PI)   # a pale band round the belly
		if grade >= 3: for k in 5: _put(im, int(16 + cos(k * 1.3 + 0.4) * 5.0), int(17 + sin(k * 1.3 + 0.4) * 5.0), Color("ffe9a0"))
	_put(im, 12, 12, Color(1, 1, 1, 0.95)); _put(im, 13, 12, Color(1, 1, 1, 0.7)); _put(im, 12, 13, Color(1, 1, 1, 0.7))
	_outline(im, INK)
	if grade >= 2: _outline(im, Color("f0c85a", 0.55 + 0.1 * grade))
	return _done(key, im)

static func herb(id: String, age := 0) -> ImageTexture:
	var key := "herb:%s:%d" % [id, mini(age, 5)]
	if _cache.has(key): return _cache[key]
	var im := _img()
	var look: String = G.HERBS[id].get("look", "leaf")
	var green := Color("4f9a48"); var dark := Color("2f6a34")
	match look:
		"root":   # ginseng: a forked pale root under a crown of leaves and red berries
			_line(im, Vector2(14, 24), Vector2(10, 30), 2.4, Color("c8a470")); _line(im, Vector2(18, 24), Vector2(22, 30), 2.4, Color("c8a470"))
			_ball(im, Vector2(16, 19), 4.8, 7.0, Color("e2c28c"))
			_line(im, Vector2(16, 12), Vector2(16, 7), 1.4, dark)
			for a in [-0.9, 0.0, 0.9]: _ball(im, Vector2(16, 7) + Vector2.from_angle(a - PI * 0.5) * 4.5, 1.8, 3.8, green, a)
			_ball(im, Vector2(16, 6), 1.7, 1.7, Color("d83a2a"))
		"tuber":
			_line(im, Vector2(17, 14), Vector2(18, 6), 1.3, dark); _ball(im, Vector2(21, 7), 3.5, 1.6, green, -0.4)
			_ball(im, Vector2(13, 21), 7.0, 5.5, Color("8a7a66")); _ball(im, Vector2(21, 19), 6.0, 5.0, Color("9c8b74"))
			for p in [Vector2i(10, 20), Vector2i(14, 23), Vector2i(20, 17), Vector2i(23, 21), Vector2i(16, 19)]: _put(im, p.x, p.y, Color("5a4c3e"))
		"leaf":
			_line(im, Vector2(7, 29), Vector2(13, 21), 1.6, dark)
			_ball(im, Vector2(18, 14), 11.0, 5.2, Color("5cb85a"), -0.8)
			_line(im, Vector2(11, 21), Vector2(25, 7), 1.0, Color("3a8a3e"))
			_ball(im, Vector2(21, 16), 2.2, 2.2, Color("c8f0ff"))
		"moss":   # a dragon's knuckle bone grown over with moss
			_line(im, Vector2(7, 22), Vector2(25, 14), 4.0, Color("e6dcc2"))
			for p in [Vector2(5, 20), Vector2(7, 25), Vector2(25, 11), Vector2(27, 16)]: _ball(im, p, 2.8, 2.8, Color("eee4cc"))
			for m in [[Vector2(12, 19), 3.2], [Vector2(18, 16), 3.8], [Vector2(23, 14), 2.6], [Vector2(9, 21), 2.2]]: _ball(im, m[0], m[1], m[1] * 0.8, Color("3f8a46"))
		"flower":
			_line(im, Vector2(16, 30), Vector2(16, 18), 1.4, dark)
			_ball(im, Vector2(12, 24), 3.5, 1.6, green, 0.6); _ball(im, Vector2(20, 23), 3.5, 1.6, green, -0.6)
			for k in 5:
				var a := k * TAU / 5.0 - PI * 0.5
				_ball(im, Vector2(16, 12) + Vector2.from_angle(a) * 4.6, 4.0, 2.6, Color("e6ecff"), a)
			_ball(im, Vector2(16, 12), 2.2, 2.2, Color("f0d060"))
		"reed":
			for st in [[Vector2(11, 30), Vector2(9, 9)], [Vector2(16, 30), Vector2(17, 5)], [Vector2(21, 30), Vector2(24, 9)]]:
				_line(im, st[0], st[1], 1.3, Color("88b090"))
				_ball(im, st[1] + Vector2(0, 2), 1.9, 4.2, Color("d2e4ff"))
			_line(im, Vector2(16, 26), Vector2(23, 20), 1.0, green); _line(im, Vector2(11, 25), Vector2(6, 19), 1.0, green)
		"berries":
			_curve(im, [Vector2(5, 28), Vector2(11, 21), Vector2(16, 15), Vector2(22, 10), Vector2(27, 5)], 1.5, Color("4a7a3a"))
			for lp in [[Vector2(9, 20), 0.9], [Vector2(20, 7), -0.6]]: _ball(im, lp[0], 3.2, 1.5, green, lp[1])
			for bp in [Vector2(9, 25), Vector2(14, 19), Vector2(18, 15), Vector2(23, 12), Vector2(13, 13), Vector2(25, 7)]: _ball(im, bp, 2.4, 2.4, Color("86aaff"))
		"orchid":
			var main := Color("eef3ff") if id == "cloudorchid" else Color("ff8a3a")
			var acc := Color("9ec2ff") if id == "cloudorchid" else Color("ffd04a")
			_curve(im, [Vector2(16, 30), Vector2(14, 22), Vector2(17, 15)], 1.4, dark)
			_ball(im, Vector2(11, 25), 4.0, 1.5, green, 0.4)
			_ball(im, Vector2(17, 6), 2.2, 4.6, main); _ball(im, Vector2(11, 12), 2.2, 4.6, main, 1.1); _ball(im, Vector2(23, 12), 2.2, 4.6, main, -1.1)
			_ball(im, Vector2(13, 16), 2.0, 3.8, main, 2.2); _ball(im, Vector2(21, 16), 2.0, 3.8, main, -2.2)
			_ball(im, Vector2(17, 14), 3.0, 2.6, acc)
		"grass":   # pale ghostly blades and drifting wisps
			for k in 6:
				var x0 := 7.0 + k * 3.6; var bend := (k - 2.5) * 1.6
				_curve(im, [Vector2(x0, 30), Vector2(x0 + bend * 0.4, 20), Vector2(x0 + bend, 8 + (k % 3) * 3)], 1.2, Color("b6a8d8", 0.9))
			for wp in [Vector2i(9, 7), Vector2i(23, 5), Vector2i(26, 12), Vector2i(5, 13)]: _put(im, wp.x, wp.y, Color("e0d8ff", 0.7))
		"lily":
			_curve(im, [Vector2(10, 30), Vector2(11, 16), Vector2(15, 9), Vector2(20, 9)], 1.3, dark)
			_ball(im, Vector2(9, 22), 1.4, 6.0, green, 0.2)
			_ball(im, Vector2(21, 15), 4.6, 5.2, Color("e8f4ff"))
			for tp in [Vector2(17.5, 20), Vector2(21, 21), Vector2(24.5, 20)]: _ball(im, tp, 1.7, 1.7, Color("dcecff"))
		"lotus":
			_ball(im, Vector2(16, 26), 11.5, 3.6, Color("3a8a4a"))
			_ball(im, Vector2(10, 17), 2.7, 6.2, Color("a82a3a"), -0.9); _ball(im, Vector2(22, 17), 2.7, 6.2, Color("a82a3a"), 0.9)
			_ball(im, Vector2(13, 17), 2.8, 6.4, Color("d84050"), -0.35); _ball(im, Vector2(19, 17), 2.8, 6.4, Color("d84050"), 0.35)
			_ball(im, Vector2(16, 15), 2.8, 7.0, Color("ee5a68"))
			_ball(im, Vector2(16, 20), 1.6, 1.4, Color("f0d050"))
		"bloom":   # night-blooming cereus: a great white star of petals
			_ball(im, Vector2(9, 25), 6.0, 2.0, Color("2a5a3a"), 0.5); _ball(im, Vector2(23, 26), 6.0, 2.0, Color("2a5a3a"), -0.5)
			for k in 8:
				var a := k * TAU / 8.0
				_ball(im, Vector2(16, 14) + Vector2.from_angle(a) * 6.0, 1.9, 5.2, Color("f4f0ff"), a + PI * 0.5)
			for k in 8:
				var a := k * TAU / 8.0 + 0.39
				_ball(im, Vector2(16, 14) + Vector2.from_angle(a) * 3.2, 1.4, 3.0, Color("c6a0f0"), a + PI * 0.5)
			_ball(im, Vector2(16, 14), 1.6, 1.6, Color("fff8c0"))
		"mushroom":   # lingzhi: a glossy banded shelf cap
			_line(im, Vector2(16, 30), Vector2(15, 20), 3.0, Color("c89a60"))
			_ball(im, Vector2(16, 16), 11.5, 6.2, Color("a8381a"))
			_ball(im, Vector2(16, 15), 7.5, 3.8, Color("d0582a"))
			_ball(im, Vector2(16, 14.5), 3.6, 1.9, Color("f0903c"))
		"cap":
			_line(im, Vector2(14, 30), Vector2(14, 18), 3.2, Color("e8d8b8")); _line(im, Vector2(23, 30), Vector2(23, 24), 2.2, Color("e8d8b8"))
			_ball(im, Vector2(14, 15), 8.5, 6.5, Color("c02818")); _ball(im, Vector2(23, 22), 4.5, 3.2, Color("c02818"))
			for sp in [Vector2i(11, 11), Vector2i(15, 9), Vector2i(18, 13), Vector2i(10, 16), Vector2i(22, 21), Vector2i(25, 22)]: _put(im, sp.x, sp.y, Color("ffc04a"))
		"peach":
			_line(im, Vector2(16, 9), Vector2(17, 5), 1.3, Color("6a4a2a")); _ball(im, Vector2(21, 6), 4.5, 1.9, green, -0.4)
			_ball(im, Vector2(16, 18), 10.0, 9.5, Color("f6a882"))
			_ball(im, Vector2(19, 20), 5.5, 5.0, Color("ff7c6c", 0.6), 0.0, false)
			_line(im, Vector2(16, 10), Vector2(15, 25), 1.0, Color("d07060", 0.7))
	_outline(im, INK)
	if age >= 3: _outline(im, Color("f0d070", minf(0.9, 0.35 + 0.12 * age)))   # old herbs glow
	return _done(key, im)

static func item(kind: String, col: Color) -> ImageTexture:
	var key := "item:%s:%s" % [kind, col.to_html()]
	if _cache.has(key): return _cache[key]
	var im := _img()
	match kind:
		"stones", "blood":
			var c := Color("f0bf4c") if kind == "stones" else Color("d8462c")
			var pts := [Vector2(16, 3), Vector2(25, 11), Vector2(23, 27), Vector2(10, 28), Vector2(6, 13)]
			var mid := Vector2(15, 16)
			var sh := [1.0, 0.7, 0.35, 0.55, 0.85]
			for i in 5: _tri(im, mid, pts[i], pts[(i + 1) % 5], _shade(c, sh[i]))
			_line(im, Vector2(13, 8), Vector2(11, 14), 1.0, Color(1, 1, 1, 0.8))
		"sword", "jian":
			var steel := Color("d6dce2")
			_line(im, Vector2(9, 23), Vector2(27, 5), 3.0, steel); _line(im, Vector2(10, 22), Vector2(26, 6), 1.0, Color("ffffff"))
			_line(im, Vector2(5, 18), Vector2(14, 27), 2.2, col)
			_line(im, Vector2(8, 24), Vector2(4, 28), 2.4, Color("4a3020"))
			_ball(im, Vector2(3.5, 28.5), 1.8, 1.8, col)
		"dao":
			# an oxtail saber: broad, swept up, flaring before the point; iron guard, green cord, iron cap
			_poly(im, PackedVector2Array([Vector2(9, 21), Vector2(16, 14), Vector2(21, 8), Vector2(25, 1), Vector2(28.5, 5), Vector2(27, 11), Vector2(20, 17.5), Vector2(12, 24)]), Color("c3cacb"))
			_curve(im, [Vector2(12.5, 23.5), Vector2(20, 17), Vector2(26.8, 10.5), Vector2(28, 5)], 1.2, Color("ffffff"))
			_line(im, Vector2(12, 20), Vector2(21, 10.5), 1.0, Color("7d8786"))
			_line(im, Vector2(6, 18), Vector2(14, 26), 2.6, Color("4b413a")); _curve(im, [Vector2(9, 23), Vector2(6, 26), Vector2(5, 28)], 3.0, Color("48624c"))
			_line(im, Vector2(4, 28), Vector2(6, 30), 2.8, Color("4b413a"))
		"fist":
			_ball(im, Vector2(16, 18), 9.0, 8.0, Color("e2b48e"))
			for k in 4: _line(im, Vector2(10 + k * 4, 11), Vector2(10 + k * 4, 16), 1.0, Color("a87a58"))
			_ball(im, Vector2(9, 22), 3.0, 4.0, Color("d8a880"), 0.5)
		"robe":
			var pts := PackedVector2Array([Vector2(11, 4), Vector2(21, 4), Vector2(30, 14), Vector2(26, 18), Vector2(22, 12), Vector2(25, 30), Vector2(7, 30), Vector2(10, 12), Vector2(6, 18), Vector2(2, 14)])
			_poly(im, pts, col)
			_line(im, Vector2(13, 4), Vector2(16, 12), 1.2, Color("f4ecd8")); _line(im, Vector2(19, 4), Vector2(16, 12), 1.2, Color("f4ecd8"))
			_line(im, Vector2(10, 16), Vector2(23, 16), 2.0, col.darkened(0.45))
		"pendant":
			_curve(im, [Vector2(7, 2), Vector2(11, 9), Vector2(16, 12)], 1.0, Color("8a6a40")); _curve(im, [Vector2(25, 2), Vector2(21, 9), Vector2(16, 12)], 1.0, Color("8a6a40"))
			_ball(im, Vector2(16, 20), 7.5, 7.5, col)
			_ball(im, Vector2(16, 20), 2.2, 2.2, Color(0, 0, 0, 0), 0.0, false, true)
			_line(im, Vector2(16, 27), Vector2(16, 31), 1.4, Color("c83a2a"))
		"ring":
			_ring(im, Vector2(16, 19), 8.0, 2.6, Color("e8c060"))
			_ball(im, Vector2(16, 10), 3.4, 3.4, col)
		"weights":
			_line(im, Vector2(4, 16), Vector2(28, 16), 2.0, Color("9a9aa2"))
			for x in [9.0, 23.0]: _ball(im, Vector2(x, 16), 3.2, 9.0, Color("5c5c64"))
			for x in [5.5, 26.5]: _ball(im, Vector2(x, 16), 2.0, 6.0, Color("6c6c74"))
			_ball(im, Vector2(9, 9), 1.2, 1.2, col); _ball(im, Vector2(23, 9), 1.2, 1.2, col)
		_:
			_ball(im, Vector2(16, 16), 9.0, 9.0, col)
	_outline(im, INK)
	return _done(key, im)

# ───────────── drawing ─────────────
static func _img() -> Image:
	return Image.create(S, S, false, Image.FORMAT_RGBA8)

static func _done(key: String, im: Image) -> ImageTexture:
	var t := ImageTexture.create_from_image(im)
	_cache[key] = t
	return t

static func _put(im: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= S or y >= S: return
	if c.a >= 0.99: im.set_pixel(x, y, c)
	else: im.set_pixel(x, y, im.get_pixel(x, y).blend(c))

## Four flat tones, lit from the upper left.
static func _shade(base: Color, s: float) -> Color:
	var lv := clampf(floorf(s * 3.99) / 3.0, 0.0, 1.0)
	var c := base.darkened(0.5 * (1.0 - lv))
	if lv > 0.67: c = c.lightened(0.22)
	c.a = base.a
	return c

## A shaded ellipse (a ball seen from the front), rotated by rot. erase: punch a hole instead.
static func _ball(im: Image, c: Vector2, rx: float, ry: float, base: Color, rot := 0.0, lit := true, erase := false) -> void:
	var r := maxf(rx, ry) + 1.0
	for y in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x in range(floori(c.x - r), ceili(c.x + r) + 1):
			var d := (Vector2(x + 0.5, y + 0.5) - c).rotated(-rot)
			var nx := d.x / rx; var ny := d.y / ry
			var q := nx * nx + ny * ny
			if q > 1.0: continue
			if erase:
				if x >= 0 and y >= 0 and x < S and y < S: im.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			if not lit: _put(im, x, y, base); continue
			var n := Vector3(Vector2(nx, ny).rotated(rot).x, Vector2(nx, ny).rotated(rot).y, sqrt(1.0 - q))
			_put(im, x, y, _shade(base, clampf(n.dot(_light) * 1.1 + 0.1, 0.0, 1.0)))

## A ring (torus seen from the front), or an arc of it from a0 to a1.
static func _ring(im: Image, c: Vector2, rad: float, w: float, base: Color, a0 := 0.0, a1 := TAU) -> void:
	for y in S:
		for x in S:
			var d := Vector2(x + 0.5, y + 0.5) - c
			var t := (d.length() - rad) / w
			if absf(t) > 1.0: continue
			var a := fposmod(d.angle(), TAU)
			if a1 - a0 < TAU - 0.01 and (a < a0 or a > a1): continue
			var n := Vector3(d.normalized().x * t, d.normalized().y * t, sqrt(1.0 - t * t))
			_put(im, x, y, _shade(base, clampf(n.dot(_light) * 1.1 + 0.1, 0.0, 1.0)))

static func _line(im: Image, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var n := int(a.distance_to(b) * 2.0) + 1
	var done := {}
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for y in range(floori(p.y - w), ceili(p.y + w) + 1):
			for x in range(floori(p.x - w), ceili(p.x + w) + 1):
				if done.has(Vector2i(x, y)): continue
				if Vector2(x + 0.5, y + 0.5).distance_to(p) <= w * 0.5 + 0.35:
					done[Vector2i(x, y)] = true; _put(im, x, y, col)

## A smooth line through the points (Catmull-Rom).
static func _curve(im: Image, pts: Array, w: float, col: Color) -> void:
	var out := []
	for i in pts.size() - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]; var p1: Vector2 = pts[i]; var p2: Vector2 = pts[i + 1]; var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for k in 6: out.append(p1.cubic_interpolate(p2, p0, p3, k / 6.0))
	out.append(pts[-1])
	for i in out.size() - 1: _line(im, out[i], out[i + 1], w, col)

static func _tri(im: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_poly(im, PackedVector2Array([a, b, c]), col, false)

## A filled polygon, shaded left to right unless flat.
static func _poly(im: Image, pts: PackedVector2Array, col: Color, shaded := true) -> void:
	for y in S:
		for x in S:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				_put(im, x, y, _shade(col, 1.0 - x / float(S) * 0.8) if shaded else col)

## A one-pixel outline round everything drawn so far.
static func _outline(im: Image, col: Color) -> void:
	var src := im.duplicate()
	for y in S:
		for x in S:
			if src.get_pixel(x, y).a > 0.1: continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < S and q.y < S and src.get_pixel(q.x, q.y).a > 0.5:
					_put(im, x, y, col); break
