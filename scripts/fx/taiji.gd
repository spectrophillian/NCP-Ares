class_name Taiji
extends Node3D
## The circle that turns under a cultivator while they meditate: a yin-yang disc that gains rings,
## the eight trigrams, rune bands and stars as the realms climb. Textures are small and chunky (PS2 look),
## generated once and shared. Also used, scaled up, by the breakthrough effect.

static var _tex := {}

## Layers by realm: [texture, radius, spin (rad/s, sign = direction), from realm]
const LAYERS := [
	["taiji", 0.62, 0.7, 0],
	["ring", 0.86, -0.25, 1],
	["bagua", 1.25, -0.45, 2],
	["runes", 1.7, 0.3, 4],
	["star8", 2.15, -0.18, 6],
	["runes2", 2.6, 0.14, 8],
	["star12", 3.15, -0.1, 10],
]

var tier := -1
var col := Color.WHITE
var shown := 0.0          # 0..1 fade/scale in
var on := false
var spin := 1.0
var _layers: Array[MeshInstance3D] = []
var _ang: Array[float] = []
var _mote_t := 0.0

func _ready() -> void:
	top_level = true

## Rebuild for a realm (only when it changes).
func build(realm: int, c: Color) -> void:
	if realm == tier and c == col: return
	tier = realm; col = c
	for l in _layers: l.queue_free()
	_layers.clear(); _ang.clear()
	for L in LAYERS:
		if realm < L[3]: continue
		var mi := Taiji.disc(L[0], L[1], c, 1.0 if L[0] == "taiji" else 0.8)
		mi.position.y = 0.03 + _layers.size() * 0.004
		add_child(mi); _layers.append(mi); _ang.append(randf() * TAU)

static func disc(kind: String, radius: float, c: Color, alpha := 1.0, glow := 1.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(radius * 2.0, radius * 2.0); mi.mesh = pm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; m.albedo_texture = tex(kind)
	if kind == "taiji":   # yin-yang is painted ink and light, not just added glow
		m.albedo_color = Color(c.lerp(Color.WHITE, 0.45) * 1.6, alpha)
	else:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = Color(c * glow, alpha)
	m.render_priority = 1
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func step(dt: float, active: bool, at: Vector3, zone_mult := 1.0) -> void:
	on = active
	shown = move_toward(shown, 1.0 if on else 0.0, dt * (1.6 if on else 2.5))
	visible = shown > 0.001
	if not visible: return
	global_position = at
	spin = lerpf(spin, 1.0 + 0.35 * log(maxf(zone_mult, 1.0)) / log(2.0), dt * 2.0)
	var e := 1.0 - pow(1.0 - shown, 3.0)
	for i in _layers.size():
		_ang[i] += dt * LAYERS[_layer_idx(i)][2] * spin
		var l := _layers[i]
		# layers open outward one after another
		var k := clampf(e * (1.0 + i * 0.25) - i * 0.25, 0.0, 1.0)
		l.rotation.y = _ang[i]
		l.scale = Vector3.ONE * maxf(0.01, k)
		var m := l.material_override as StandardMaterial3D
		m.albedo_color.a = k * (0.95 if i == 0 else 0.75) * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.003 + i))
	# higher realms shed rising motes from the rim
	if on and tier >= 3:
		_mote_t += dt * (2.0 + tier * 0.8)
		while _mote_t > 1.0:
			_mote_t -= 1.0
			var a := randf() * TAU; var r: float = LAYERS[_layer_idx(_layers.size() - 1)][1] * randf_range(0.6, 1.0)
			Fx.motes(at + Vector3(cos(a) * r, 0.1, sin(a) * r), col, 1, 0.07, 1.4, 1.0 + tier * 0.1)

func _layer_idx(i: int) -> int:
	var n := -1
	for j in LAYERS.size():
		if tier >= LAYERS[j][3]:
			n += 1
			if n == i: return j
	return 0

# ───────────── textures ─────────────
static func tex(kind: String) -> Texture2D:
	if _tex.has(kind): return _tex[kind]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5) / (n * 0.5)
			img.set_pixel(x, y, _px(kind, p))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex[kind] = t
	return t

static func _band(d: float, a: float, b: float) -> float:
	return 1.0 if d >= a and d <= b else 0.0

static func _hash(i: int) -> int:
	var h := (i * 374761393 + 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h

static func _px(kind: String, p: Vector2) -> Color:
	var d := p.length()
	var ang := atan2(p.y, p.x)
	var a := 0.0
	var v := 1.0
	match kind:
		"taiji":
			if d > 1.0: return Color(0, 0, 0, 0)
			if d > 0.9: return Color(1, 1, 1, 1)       # bright rim
			var yang := p.x > 0.0
			if p.distance_to(Vector2(0, -0.45)) < 0.45: yang = true
			elif p.distance_to(Vector2(0, 0.45)) < 0.45: yang = false
			if p.distance_to(Vector2(0, -0.45)) < 0.13: yang = false
			elif p.distance_to(Vector2(0, 0.45)) < 0.13: yang = true
			return Color(1, 1, 1, 0.95) if yang else Color(0.04, 0.04, 0.06, 0.82)
		"ring":
			a = _band(d, 0.9, 0.98) + _band(d, 0.8, 0.83)
			var tick := fmod(ang / TAU * 36.0 + 36.0, 1.0)
			if d > 0.83 and d < 0.9 and tick < 0.18: a = 1.0
		"bagua":
			a = _band(d, 0.95, 0.99) * 0.8 + _band(d, 0.52, 0.55) * 0.6
			var k := int(roundf(ang / (TAU / 8.0))) % 8
			if k < 0: k += 8
			var dir := Vector2.from_angle(k * TAU / 8.0); var perp := Vector2(-dir.y, dir.x)
			var rr := p.dot(dir); var tt := p.dot(perp)
			for line in 3:
				var r0 := 0.62 + line * 0.11
				if rr > r0 and rr < r0 + 0.065 and absf(tt) < 0.2:
					var broken := (k >> line) & 1 == 0
					if not (broken and absf(tt) < 0.045): a = 1.0
		"runes", "runes2":
			var cells := 24 if kind == "runes" else 32
			a = _band(d, 0.95, 0.99) + _band(d, 0.72, 0.75)
			if d > 0.77 and d < 0.93:
				var c := fmod(ang / TAU * cells + cells, float(cells))
				var ci := int(c); var u := c - ci; var w := (d - 0.77) / 0.16
				var gx := int(u * 3.0); var gy := int(w * 3.0)
				var bits := _hash(ci + (100 if kind == "runes2" else 0))
				if u > 0.12 and u < 0.88 and (bits >> (gy * 3 + gx)) & 1 == 1: a = 1.0
		"star8", "star12":
			var pts := 8 if kind == "star8" else 12
			var seg := fmod(ang / TAU * pts + pts, 1.0)
			var rs := lerpf(0.98, 0.6, absf(seg - 0.5) * 2.0)
			a = clampf(1.0 - absf(d - rs) / 0.035, 0.0, 1.0)
			a = maxf(a, _band(d, 0.55, 0.58) * 0.8)
			if a < 0.5 and d < 0.97 and absf(seg - 0.5) < 0.04 and d > 0.6: a = 0.6
	a = roundf(clampf(a, 0.0, 1.0) * 4.0) / 4.0
	return Color(v, v, v, a)
