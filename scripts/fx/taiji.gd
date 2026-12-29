class_name Taiji
extends Node3D
## Cultivation seals grow outwards from a taiji or a martial stamp.
## Each band turns independently. Both families share their art with breakthroughs.
## The ten bands here are complete with the twelfth realm; from there on SealCrown lays its rings round them.
const Art := preload("res://scripts/fx/path_seals.gd")

const SEAL_SHADER := preload("res://shaders/cultivation.gdshader")

static var _tex := {}
static var _mx := Mutex.new()

## [texture, radius m, spin rad/s (sign = direction), from realm, colour slot]
## The last two are laid narrow and reach their full width a realm later, so that every realm makes the seal wider.
const QI := [
	["taiji", 1.4, 0.7, 0, 0],
	["ruyi", 2.0, -0.3, 1, 1],
	["bagua", 2.8, -0.45, 2, 2],
	["lotus", 3.5, 0.25, 3, 1],
	["dipper", 4.3, 0.3, 4, 3],
	["wuxing", 5.2, -0.16, 5, 2],
	["moon", 6.2, -0.18, 6, 4],
	["crane", 7.3, 0.12, 7, 3],
	["mist", 8.6, 0.1, 8, 1],
	["bloom", 10.0, -0.07, 10, 4],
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
	["battlement", 8.6, 0.09, 8, 1],
	["crest", 10.0, -0.06, 10, 4],
]

var family := ""
var tier := -1
var col := Color.WHITE
var style := ""
var shown := 0.0
var on := false
var _pulse_time := 0.0
var _layers: Array[MeshInstance3D] = []
var _defs: Array = []
var _ang: Array[float] = []
var _crown: SealCrown        # the rings of the realms after the twelfth
var _motes: GPUParticles3D   # rising from the seal, in its colours

const GROUND := Vector2i(96, 24)   # where the ground is measured: round the seal, and outwards
var _ground: ImageTexture
var _laid := Vector3.INF           # where that was done last

func _ready() -> void:
	top_level = true

## Where the ground climbs the seal lies on it; where it falls away the seal stays level.
static func rise(y: float, x: float, z: float) -> float:
	return clampf(Terrain.h(x, z) - y + 0.06, 0.0, 5.0)

func _lay(at: Vector3) -> void:
	_laid = at; var R := reach(); var hs := PackedFloat32Array(); hs.resize(GROUND.x * GROUND.y)
	for j in GROUND.y:
		var r := R * (j + 0.5) / GROUND.y
		for i in GROUND.x: var a := TAU * (i + 0.5) / GROUND.x; hs[j * GROUND.x + i] = rise(at.y, at.x + cos(a) * r, at.z + sin(a) * r)
	var img := Image.create_from_data(GROUND.x, GROUND.y, false, Image.FORMAT_RF, hs.to_byte_array())
	if _ground == null: _ground = ImageTexture.create_from_image(img)
	else: _ground.update(img)
	for l in _layers: var m := l.material_override as ShaderMaterial; m.set_shader_parameter("ground", _ground); m.set_shader_parameter("ground_reach", R)
	if _crown: _crown.lie(_ground)

## A disc cut into rings and sectors, so that it can lie on uneven ground.
static var _sheet: ArrayMesh
static func sheet() -> ArrayMesh:
	if _sheet: return _sheet
	var at := PackedVector3Array(); var uv := PackedVector2Array(); var tris := PackedInt32Array(); const A := 64; const R := 8
	for j in R + 1:
		for i in A + 1: var a := TAU * i / A; var p := Vector2(cos(a), sin(a)) * j / R * (1.0 if j < R else 1.002); at.append(Vector3(p.x, 0, p.y)); uv.append(p * 0.5 + Vector2(0.5, 0.5))
	for j in R:
		for i in A: var k := j * (A + 1) + i; tris.append_array([k, k + A + 1, k + 1, k + 1, k + A + 1, k + A + 2])
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = at; arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_INDEX] = tris
	_sheet = ArrayMesh.new(); _sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays); _sheet.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 4, 2)); return _sheet

## Warm only the current path. A newly chosen path can also load on demand.
static func prewarm(path := "") -> void:
	WorkerThreadPool.add_task(func():
		for L in QI + BODY: tex(L[0], path)
		for kind in ["qi", "body"]: SealCrown.tiles(kind, path))

## Realm colors for cultivators who have not yet chosen a path.
const QI_COLS := [Color("a8b4a8"), Color("6fc8a8"), Color("6fa8e0"), Color("e0b850"), Color("a98be0"), Color("9fd8e0"),
	Color("6a72d0"), Color("e09a58"), Color("f0e0b0"), Color("7fa0d8"), Color("e07060"), Color("f4f2ea")]
const BODY_COLS := [Color("c8a880"), Color("d08850"), Color("c09040"), Color("a0a4a8"), Color("d06a40"), Color("b8b070"),
	Color("c05038"), Color("d8b060"), Color("9a8a78"), Color("e0a070"), Color("b04030"), Color("f0d8a8")]

## Path seals carry multiple inks in each texture. Their rising motes use the same palette.
static func palette(kind: String, realm: int, path: String) -> Array:
	if path in Art.COLORS: return Art.COLORS[path]
	var base: Color = (BODY_COLS if kind == "body" else QI_COLS)[realm % 12]
	var out := []
	var shade := [[1.0, 1.0], [0.85, 0.82], [1.12, 0.7], [0.7, 1.08], [1.0, 0.55]]   # [value, saturation] steps
	for i in 5:
		var c := base
		c.v = clampf(c.v * shade[i][0], 0.0, 1.0); c.s = clampf(c.s * shade[i][1], 0.0, 1.0)
		out.append(c)
	return out

func build(kind: String, realm: int, path: String) -> void:
	if kind == family and realm == tier and path == style: return
	family = kind; tier = realm; style = path
	for l in _layers: l.queue_free()
	_layers.clear(); _ang.clear(); _defs.clear()
	var pal := palette(kind, realm, path)
	for L in (BODY if kind == "body" else QI):
		if realm < L[3]: continue
		if realm == L[3] and L[3] >= 8: L = L.duplicate(); L[1] -= 0.65
		var inner: float = _defs[-1][1] / L[1] if not _defs.is_empty() else 0.0
		var mi := Taiji.disc(L[0], L[1], pal[L[4]], path, inner)
		mi.mesh = sheet(); mi.position.y = 0.035 + _layers.size() * 0.006
		add_child(mi); _layers.append(mi); _ang.append(randf() * TAU); _defs.append(L)
	if realm >= SealCrown.FIRST:
		if _crown == null: _crown = SealCrown.new(); add_child(_crown)
		_crown.build(kind, realm, path, pal)
	if _crown: _crown.visible = realm >= SealCrown.FIRST
	_laid = Vector3.INF
	if tier < 2: return
	if _motes == null:   # beside the seal, not under it: the last ones rise on after it has faded
		_motes = Fx.stream(get_parent(), 0.1, 1.6)
		var pm := _motes.process_material as ParticleProcessMaterial
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING; pm.emission_ring_axis = Vector3.UP; pm.emission_ring_height = 0.0
	var m := _motes.process_material as ParticleProcessMaterial
	var R := reach(); m.emission_ring_radius = R; m.emission_ring_inner_radius = 0.3 * R
	var colors := pal if path in Art.COLORS else _defs.map(func(layer): return pal[layer[4]] * 0.6)
	var past := maxi(0, tier - 12)   # past the twelfth realm there is more ground to cover, but they rise no wilder
	Fx.set_stream(_motes, 3.0 + mini(tier, 12) * 1.5 + past * 0.35, 1.2 + mini(tier, 12) * 0.12 + past * 0.004, colors)
	_motes.visibility_aabb = AABB(Vector3(-R - 3.0, -3, -R - 3.0), Vector3(R * 2.0 + 6.0, _motes.visibility_aabb.size.y, R * 2.0 + 6.0))

## How far the seal goes, metres (the camera may pull back far enough to take it in).
func reach() -> float:
	return _crown.reach if _crown and tier >= SealCrown.FIRST else (float(_defs[-1][1]) if not _defs.is_empty() else 0.0)

static func disc(kind: String, radius: float, c: Color, path := "", inner := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(radius * 2.0, radius * 2.0); mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = SEAL_SHADER
	m.set_shader_parameter("motif", tex(kind, path))
	var heart := kind in ["taiji", "wu"]
	m.set_shader_parameter("heart", heart)
	m.set_shader_parameter("inner", inner)
	m.set_shader_parameter("double_rim", heart or kind in ["bagua", "mountain", "wuxing", "jian", "bloom", "crest"])
	var rim := c
	match path:
		"righteous": rim = Art.GOLD if kind in ["taiji", "wu", "bagua", "mountain", "crane", "flame"] else Art.BLUE
		"demonic": rim = Color("ff090c")
		"beast": rim = Art.YELLOW
		_: m.set_shader_parameter("tint", c.lerp(Color.WHITE, 0.35) if heart else c)
	m.set_shader_parameter("rim_color", rim)
	m.render_priority = 1
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func set_opacity(disc_mesh: MeshInstance3D, opacity: float) -> void:
	(disc_mesh.material_override as ShaderMaterial).set_shader_parameter("opacity", opacity)

## The seal turns at the same pace everywhere, whatever the place gives.
func step(dt: float, active: bool, at: Vector3) -> void:
	on = active
	if _motes: _motes.emitting = on and tier >= 2
	shown = move_toward(shown, 1.0 if on else 0.0, dt * (0.9 if on else 2.0))
	visible = shown > 0.001
	if not visible: return
	global_position = at
	if on and at.distance_squared_to(_laid) > 0.09: _lay(at)
	var e := 1.0 - pow(1.0 - shown, 3.0)
	var n := _layers.size()
	_pulse_time += dt
	for i in n:
		_ang[i] += dt * float(_defs[i][2])
		var l := _layers[i]
		# rings open outward one after another
		var k := clampf(e * (1.0 + i * 0.3) - i * 0.3, 0.0, 1.0)
		l.rotation.y = _ang[i]
		var wide := float(_defs[i][1]) * maxf(0.01, k * (1.0 + 0.015 * sin(_pulse_time * 1.7 + i))); l.scale = Vector3(wide, 1.0, wide)
		# a slow wave of light runs outward through the rings
		var wave := 0.5 + 0.5 * sin(_pulse_time * 2.2 - i * 0.9)
		var pulse := 0.65 + 0.35 * wave
		set_opacity(l, k * (1.0 if i == 0 else pulse))
	if _crown and _crown.visible: _crown.step(e, _pulse_time, at)
	if _motes: _motes.global_position = at + Vector3(0, 0.1, 0)

# ───────────── textures ─────────────
static func tex(kind: String, path := "") -> Texture2D:
	var key := path + "/" + kind
	_mx.lock()
	var have: Texture2D = _tex.get(key)
	_mx.unlock()
	if have: return have
	Art.lock.lock()
	var img := Art.draw_path(kind, path) if path in Art.COLORS else Art.draw(kind)
	Art.lock.unlock()
	img.fix_alpha_edges()
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_mx.lock()
	if not _tex.has(key): _tex[key] = t
	t = _tex[key]
	_mx.unlock()
	return t
