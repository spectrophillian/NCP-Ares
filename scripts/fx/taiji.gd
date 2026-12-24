class_name Taiji
extends Node3D
## The seal that turns under a cultivator. Two families:
##   qi   (meditating, breaking through): yin-yang heart, trigrams, cloud scallops, lotus petals, runes, stars, seal script
##   body (training): earth-square heart, mountain peaks, chain links, hexagram, sun spikes, iron runes
## Every realm adds a ring, rings grow outward (about 1.4 m at the first realm to about 10 m at the last), and each
## ring has its own colour drawn from the realm's aura (qi) or from forge fire (body). Textures are generated once,
## on a worker thread during loading (prewarm), and shared.

static var _tex := {}
static var _mx := Mutex.new()

## [texture, radius m, spin rad/s (sign = direction), from realm, colour slot]
const QI := [
	["taiji", 1.4, 0.7, 0, 0],
	["ring", 2.0, -0.3, 1, 1],
	["bagua", 2.8, -0.45, 2, 2],
	["cloud", 3.5, 0.25, 3, 1],
	["runes", 4.3, 0.3, 4, 3],
	["lotus", 5.2, -0.16, 5, 2],
	["star8", 6.2, -0.18, 6, 4],
	["seal", 7.3, 0.12, 7, 3],
	["runes2", 8.6, 0.1, 9, 1],
	["star12", 10.0, -0.07, 11, 4],
]
const BODY := [
	["earth", 1.4, 0.5, 0, 0],
	["chain", 2.0, -0.35, 1, 1],
	["mountain", 2.8, 0.3, 2, 2],
	["hex", 3.5, -0.22, 3, 0],
	["runes_b", 4.3, 0.26, 4, 3],
	["squares", 5.2, -0.15, 5, 1],
	["sun", 6.2, 0.14, 6, 2],
	["chain2", 7.3, -0.11, 7, 3],
	["mountain2", 8.6, 0.09, 9, 1],
	["sun2", 10.0, -0.06, 11, 4],
]
const SIZE := 192

var family := ""
var tier := -1
var col := Color.WHITE
var style := ""
var shown := 0.0
var on := false
var spin := 1.0
var _layers: Array[MeshInstance3D] = []
var _defs: Array = []
var _ang: Array[float] = []
var _motes: GPUParticles3D   # rising from the seal, in its colours

func _ready() -> void:
	top_level = true

## Generate every texture off the main thread (call once while loading).
static func prewarm() -> void:
	WorkerThreadPool.add_task(func():
		for L in QI + BODY: tex(L[0])
		tex("star12"); tex("taiji"))

## Colours for each slot: qi rings wander around the realm's aura; body rings are forge fire.
## One major colour per major realm (cycling past the table), in shades only: no rainbow.
const QI_COLS := [Color("a8b4a8"), Color("6fc8a8"), Color("6fa8e0"), Color("e0b850"), Color("a98be0"), Color("9fd8e0"),
	Color("6a72d0"), Color("e09a58"), Color("f0e0b0"), Color("7fa0d8"), Color("e07060"), Color("f4f2ea")]
const BODY_COLS := [Color("c8a880"), Color("d08850"), Color("c09040"), Color("a0a4a8"), Color("d06a40"), Color("b8b070"),
	Color("c05038"), Color("d8b060"), Color("9a8a78"), Color("e0a070"), Color("b04030"), Color("f0d8a8")]

## The seal's five shades for a realm, styled by the cultivation path:
## righteous clean and light, beast wild and bright, demonic dark and ominous.
static func palette(kind: String, realm: int, path: String) -> Array:
	var base: Color = (BODY_COLS if kind == "body" else QI_COLS)[realm % 12]
	var out := []
	var shade := [[1.0, 1.0], [0.85, 0.82], [1.12, 0.7], [0.7, 1.08], [1.0, 0.55]]   # [value, saturation] steps
	for i in 5:
		var c := base
		c.v = clampf(c.v * shade[i][0], 0.0, 1.0); c.s = clampf(c.s * shade[i][1], 0.0, 1.0)
		match path:
			"righteous": c = c.lerp(Color.WHITE, 0.45); c.s *= 0.6
			"beast": c.s = clampf(c.s * 1.6 + 0.15, 0.0, 1.0); c.v = clampf(c.v * 1.15, 0.0, 1.0)
			"demonic": c = c.lerp(Color("7a0a18"), 0.6).darkened(0.35)
		out.append(c)
	return out

func build(kind: String, realm: int, path: String) -> void:
	if kind == family and realm == tier and path == style: return
	family = kind; tier = realm; style = path
	for l in _layers: l.queue_free()
	_layers.clear(); _ang.clear(); _defs.clear()
	var pal := palette(kind, realm, path)
	var glow: float = {righteous = 1.15, beast = 1.75, demonic = 1.0}.get(path, 1.25 if kind == "body" else 1.35)
	for L in (BODY if kind == "body" else QI):
		if realm < mini(L[3], 11): continue
		# kept under the glow threshold so a large seal doesn't bloom the whole screen
		var mi := Taiji.disc(L[0], L[1], pal[L[4]], 1.0 if _layers.is_empty() else 0.8, glow, path == "demonic")
		mi.position.y = 0.035 + _layers.size() * 0.006
		add_child(mi); _layers.append(mi); _ang.append(randf() * TAU); _defs.append(L)
	if tier < 2: return
	if _motes == null:   # beside the seal, not under it: the last ones rise on after it has faded
		_motes = Fx.stream(get_parent(), 0.1, 1.6)
		var pm := _motes.process_material as ParticleProcessMaterial
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING; pm.emission_ring_axis = Vector3.UP; pm.emission_ring_height = 0.0
	var m := _motes.process_material as ParticleProcessMaterial
	m.emission_ring_radius = _defs[-1][1]; m.emission_ring_inner_radius = 0.3 * float(_defs[-1][1])
	Fx.set_stream(_motes, 3.0 + tier * 1.5, 1.2 + tier * 0.12, _layers.map(func(l): return (l.material_override as StandardMaterial3D).albedo_color * 0.6))

static func disc(kind: String, radius: float, c: Color, alpha := 1.0, glow := 1.8, dark := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(radius * 2.0, radius * 2.0); mi.mesh = pm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS; m.albedo_texture = tex(kind)
	if dark:   # demonic: dark ink burnt into the ground, a dim ember glow
		m.albedo_color = Color(c, alpha * 0.9)
		m.emission_enabled = true; m.emission = c.lightened(0.2) * 0.6; m.emission_texture = m.albedo_texture
	elif kind in ["taiji", "earth"]:   # the heart is painted ink and light, not just added glow
		m.albedo_color = Color(c.lerp(Color.WHITE, 0.35) * 1.6, alpha)
	else:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = Color(c * glow, alpha)
	m.render_priority = 1
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func step(dt: float, active: bool, at: Vector3, zone_mult := 1.0) -> void:
	on = active
	if _motes: _motes.emitting = on and tier >= 2
	shown = move_toward(shown, 1.0 if on else 0.0, dt * (0.9 if on else 2.0))
	visible = shown > 0.001
	if not visible: return
	global_position = at
	spin = lerpf(spin, 1.0 + 0.35 * log(maxf(zone_mult, 1.0)) / log(2.0), dt * 2.0)
	var e := 1.0 - pow(1.0 - shown, 3.0)
	var n := _layers.size()
	var tm := Time.get_ticks_msec() * 0.001
	for i in n:
		_ang[i] += dt * float(_defs[i][2]) * spin
		var l := _layers[i]
		# rings open outward one after another
		var k := clampf(e * (1.0 + i * 0.3) - i * 0.3, 0.0, 1.0)
		l.rotation.y = _ang[i]
		l.scale = Vector3.ONE * maxf(0.01, k * (1.0 + 0.015 * sin(tm * 1.7 + i)))
		var m := l.material_override as StandardMaterial3D
		# a slow wave of light runs outward through the rings
		var wave := 0.5 + 0.5 * sin(tm * 2.2 - i * 0.9)
		m.albedo_color.a = k * (0.95 if i == 0 else 0.55 + 0.35 * wave)
	if _motes: _motes.global_position = at + Vector3(0, 0.1, 0)

# ───────────── textures ─────────────
static func tex(kind: String) -> Texture2D:
	_mx.lock()
	var have: Texture2D = _tex.get(kind)
	_mx.unlock()
	if have: return have
	var n := SIZE
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5) / (n * 0.5)
			img.set_pixel(x, y, _px(kind, p))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_mx.lock()
	if not _tex.has(kind): _tex[kind] = t
	t = _tex[kind]
	_mx.unlock()
	return t

static func _band(d: float, a: float, b: float) -> float:
	return 1.0 if d >= a and d <= b else 0.0

static func _line(d: float, r: float, w := 0.022) -> float:
	return clampf(1.0 - absf(d - r) / w, 0.0, 1.0)

static func _hash(i: int) -> int:
	var h := (i * 374761393 + 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h

## Distance from p to segment ab.
static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Outline of a regular polygon (n sides, circumradius r, rotated by rot).
static func _poly(p: Vector2, n: int, r: float, rot: float, w := 0.02) -> float:
	var best := 9.0
	for i in n:
		var a := Vector2.from_angle(rot + i * TAU / n) * r; var b := Vector2.from_angle(rot + (i + 1) * TAU / n) * r
		best = minf(best, _seg(p, a, b))
	return clampf(1.0 - best / w, 0.0, 1.0)

## A ring of pseudo-glyphs: cells around the band, each a 3x3 (or 5x5 mirrored) bit pattern.
static func _glyphs(p: Vector2, d: float, ang: float, cells: int, r0: float, r1: float, salt: int, grid := 3) -> float:
	if d < r0 or d > r1: return 0.0
	var c := fmod(ang / TAU * cells + cells, float(cells))
	var ci := int(c); var u := c - ci; var w := (d - r0) / (r1 - r0)
	if u < 0.1 or u > 0.9 or w < 0.08 or w > 0.92: return 0.0
	var gx := int((u - 0.1) / 0.8 * grid); var gy := int((w - 0.08) / 0.84 * grid)
	if grid == 5: gx = mini(gx, 4 - gx)     # mirrored: reads like seal script
	var bits := _hash(ci + salt * 100)
	return 1.0 if (bits >> (gy * grid + gx)) & 1 == 1 else 0.0

static func _px(kind: String, p: Vector2) -> Color:
	var d := p.length()
	if d > 1.0: return Color(0, 0, 0, 0)
	var ang := atan2(p.y, p.x)
	var a := 0.0
	match kind:
		"taiji":
			if d > 0.92: return Color(1, 1, 1, 1)
			if d > 0.88: return Color(0, 0, 0, 0)
			var yang := p.x > 0.0
			if p.distance_to(Vector2(0, -0.44)) < 0.44: yang = true
			elif p.distance_to(Vector2(0, 0.44)) < 0.44: yang = false
			if p.distance_to(Vector2(0, -0.44)) < 0.12: yang = false
			elif p.distance_to(Vector2(0, 0.44)) < 0.12: yang = true
			return Color(1, 1, 1, 0.95) if yang else Color(0.04, 0.04, 0.06, 0.85)
		"earth":   # square within the circle, a turned square inside it, and the cross of the four directions
			if d > 0.93: return Color(1, 1, 1, 1)
			var ink := d < 0.9
			var lit := maxf(_poly(p, 4, 0.86, PI * 0.25, 0.035), _poly(p, 4, 0.6, 0.0, 0.035))
			lit = maxf(lit, clampf(1.0 - minf(absf(p.x), absf(p.y)) / 0.03, 0.0, 1.0) * _band(d, 0.0, 0.42))
			lit = maxf(lit, _line(d, 0.2, 0.03))
			if lit > 0.5: return Color(1, 1, 1, 1)
			return Color(0.06, 0.03, 0.02, 0.8) if ink else Color(0, 0, 0, 0)
		"ring":
			a = _line(d, 0.95) + _line(d, 0.82, 0.015)
			if d > 0.84 and d < 0.93 and fmod(ang / TAU * 48.0 + 48.0, 1.0) < 0.2: a = 1.0
		"bagua":
			a = _line(d, 0.97) * 0.8 + _line(d, 0.56) * 0.6
			var k := int(roundf(ang / (TAU / 8.0))) % 8
			if k < 0: k += 8
			var dir := Vector2.from_angle(k * TAU / 8.0); var perp := Vector2(-dir.y, dir.x)
			var rr := p.dot(dir); var tt := p.dot(perp)
			for line in 3:
				var r0 := 0.64 + line * 0.1
				if rr > r0 and rr < r0 + 0.06 and absf(tt) < 0.19:
					if not ((k >> line) & 1 == 0 and absf(tt) < 0.04): a = 1.0
		"cloud":   # scalloped cloud band with curls
			var rs := 0.86 + 0.07 * absf(sin(ang * 8.0))
			a = maxf(_line(d, rs, 0.025), _line(d, 0.72, 0.015))
			var seg := fposmod(ang * 8.0 / PI, 1.0)
			if absf(seg - 0.5) < 0.18 and _line(d, 0.79 + 0.04 * sin(seg * TAU * 2.0), 0.02) > 0.5: a = 1.0
		"runes", "runes2", "runes_b":
			var cells: int = {"runes": 28, "runes2": 40, "runes_b": 24}[kind]
			a = _line(d, 0.97) + _line(d, 0.74, 0.015)
			var salt: int = {"runes": 1, "runes2": 2, "runes_b": 3}[kind]
			a = maxf(a, _glyphs(p, d, ang, cells, 0.77, 0.94, salt))
			if kind == "runes_b": a = maxf(a, _line(d, 0.71, 0.03))
		"lotus":   # two staggered rings of petals
			for ring in 2:
				var pts := 12
				var off := 0.0 if ring == 0 else PI / pts
				var ph := fposmod((ang + off) / TAU * pts, 1.0) - 0.5
				var rp := (0.62 if ring == 0 else 0.5) + (0.36 if ring == 0 else 0.3) * pow(cos(ph * PI), 3.0)
				if d < rp + 0.02: a = maxf(a, _line(d, rp, 0.025))
			a = maxf(a, _line(d, 0.46, 0.015))
		"star8", "star12":
			var pts := 8 if kind == "star8" else 12
			var seg := fmod(ang / TAU * pts + pts, 1.0)
			var rs := lerpf(0.98, 0.62, absf(seg - 0.5) * 2.0)
			a = maxf(_line(d, rs, 0.03), _line(d, 0.57, 0.015))
			a = maxf(a, _line(d, 0.98, 0.012))
			if absf(seg - 0.5) < 0.035 and d > 0.62 and d < 0.97: a = maxf(a, 0.7)
		"seal":    # eight big seal-script squares in a band
			a = _line(d, 0.97) + _line(d, 0.62, 0.015)
			var k := int(roundf(ang / (TAU / 8.0))) % 8
			if k < 0: k += 8
			var dir := Vector2.from_angle(k * TAU / 8.0); var perp := Vector2(-dir.y, dir.x)
			var lp := Vector2(p.dot(perp), p.dot(dir) - 0.8) / 0.15
			if absf(lp.x) < 1.0 and absf(lp.y) < 1.0:
				if absf(absf(lp.x) - 0.95) < 0.07 or absf(absf(lp.y) - 0.95) < 0.07: a = 1.0
				else:
					var gx := mini(int((lp.x + 0.8) / 1.6 * 5.0), 4); var gy := int((lp.y + 0.8) / 1.6 * 5.0)
					gx = mini(gx, 4 - gx)
					if absf(lp.x) < 0.8 and absf(lp.y) < 0.8 and (_hash(k + 77) >> (gy * 3 + gx)) & 1 == 1: a = 1.0
		"chain", "chain2":   # a ring of links
			var links := 20 if kind == "chain" else 30
			var c := fmod(ang / TAU * links + links, float(links))
			var ci := int(c)
			var ca := (ci + 0.5) * TAU / links
			var cp := Vector2.from_angle(ca) * 0.86
			var lp2 := (p - cp).rotated(-ca)
			var e := Vector2(lp2.x / 0.07, lp2.y / (0.13 if ci % 2 == 0 else 0.1)).length()
			a = clampf(1.0 - absf(e - 1.0) / 0.3, 0.0, 1.0)
			a = maxf(a, _line(d, 0.7, 0.015))
		"mountain", "mountain2":   # peaks pointing outward
			var pts := 12 if kind == "mountain" else 18
			var seg := fmod(ang / TAU * pts + pts, 1.0)
			var rs := lerpf(0.97, 0.72, absf(seg - 0.5) * 2.0)
			if fmod(float(int(ang / TAU * pts + pts)), 2.0) == 0.0: rs = lerpf(0.88, 0.72, absf(seg - 0.5) * 2.0)
			a = maxf(_line(d, rs, 0.028), _line(d, 0.7, 0.02))
			if d < rs and d > 0.72 and absf(seg - 0.5) < 0.03: a = maxf(a, 0.6)
		"hex":     # hexagram in a double ring
			a = maxf(_poly(p, 3, 0.9, PI * 0.5, 0.025), _poly(p, 3, 0.9, -PI * 0.5, 0.025))
			a = maxf(a, maxf(_line(d, 0.95, 0.015), _line(d, 0.45, 0.02)))
		"squares": # two squares make an eight-point star, ringed
			a = maxf(_poly(p, 4, 0.95, 0.0, 0.022), _poly(p, 4, 0.95, PI * 0.25, 0.022))
			a = maxf(a, _line(d, 0.67, 0.02))
			a = maxf(a, _glyphs(p, d, ang, 16, 0.7, 0.86, 9))
		"sun", "sun2":   # long and short rays
			var rays := 16 if kind == "sun" else 24
			var seg := fmod(ang / TAU * rays + rays, 1.0)
			var long := int(ang / TAU * rays + rays) % 2 == 0
			var tip := 0.98 if long else 0.84
			var wdt := 0.5 * (1.0 - (d - 0.66) / (tip - 0.66))
			if d > 0.66 and d < tip and absf(seg - 0.5) < wdt * 0.5: a = 1.0 if absf(absf(seg - 0.5) - wdt * 0.5) < 0.06 else 0.35
			a = maxf(a, _line(d, 0.64, 0.02))
	a = roundf(clampf(a, 0.0, 1.0) * 4.0) / 4.0
	return Color(1, 1, 1, a)
