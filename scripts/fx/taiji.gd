class_name Taiji
extends Node3D
## Cultivation seals grow outwards from a taiji or a martial stamp.
## Each band turns independently. Both families share their art with breakthroughs.
const Art := preload("res://scripts/fx/seal_art.gd")

static var _tex := {}
static var _mx := Mutex.new()

## [texture, radius m, spin rad/s (sign = direction), from realm, colour slot]
const QI := [
	["taiji", 1.4, 0.7, 0, 0],
	["ruyi", 2.0, -0.3, 1, 1],
	["bagua", 2.8, -0.45, 2, 2],
	["lotus", 3.5, 0.25, 3, 1],
	["dipper", 4.3, 0.3, 4, 3],
	["wuxing", 5.2, -0.16, 5, 2],
	["moon", 6.2, -0.18, 6, 4],
	["crane", 7.3, 0.12, 7, 3],
	["mist", 8.6, 0.1, 9, 1],
	["bloom", 10.0, -0.07, 11, 4],
]
const BODY := [
	["wu", 1.4, 0.5, 0, 0],
	["thunder", 2.0, -0.35, 1, 1],
	["mountain", 2.8, 0.3, 2, 2],
	["guardian", 3.5, -0.22, 3, 0],
	["scales", 4.3, 0.26, 4, 3],
	["jian", 5.2, -0.15, 5, 1],
	["knot", 6.2, 0.14, 6, 2],
	["flame", 7.3, -0.11, 7, 3],
	["battlement", 8.6, 0.09, 9, 1],
	["crest", 10.0, -0.06, 11, 4],
]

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
		for L in QI + BODY: tex(L[0]))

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
	if dark:   # demonic: a dark heart, and rings like embers burnt into the ground (unshaded materials ignore emission)
		m.albedo_color = Color(c, alpha * 0.9) if kind in ["taiji", "wu"] else Color(c.r * 2.6, c.g * 1.1, c.b * 0.9, alpha * 0.9)
	elif kind in ["taiji", "wu"]:   # the heart is painted ink and light, not just added glow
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
	var img := Art.draw(kind)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_mx.lock()
	if not _tex.has(kind): _tex[kind] = t
	t = _tex[kind]
	_mx.unlock()
	return t
