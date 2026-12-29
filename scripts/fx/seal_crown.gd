class_name SealCrown
extends Node3D
## The outer rings of the cultivation seal, for the realms after the twelfth: it grows with every one of them, to the last.
## The realms from there on come in 24 orders of twelve. Each order lays one more ring round the seal; each realm in it
## inks a twelfth of that ring and spreads it a little wider. The orders' rings grow richer: a row of emblems at first, then
## a second and a third, hexagrams, and finer borders. A woven star ties them to the inner seal and gains points, and small
## seals come to ride on the rim, the ninth at the very last realm.
## All rings are one mesh in one draw call: the shader turns each at its own steady pace.

const FIRST := 12                    # the first realm (counted from 0) with a ring out here
const ORDERS := 24
const INNER := 10.0                  # the rim of the inner seal, metres
const WIDTHS := [1.35, 0.4, 1.1, 0.55]   # a broad ring of emblems, then a narrow one, in turns
const SEGMENTS := 128
const TILE := Vector2i(256, 192)     # pixels of one tile of ornament; a ring repeats its tile all the way round
const SHADER := preload("res://shaders/seal_crown.gdshader")
const Art := preload("res://scripts/fx/path_seals.gd")

static var _tiles := {}              # "body/demonic" -> [Texture2DArray, width of each tile in hundredths of its ring]
static var _mx := Mutex.new()

var reach := INNER                   # how far the seal goes now, metres
var _rings: MeshInstance3D
var _mat: ShaderMaterial
var _riders: Array[MeshInstance3D] = []

static func width(order: int) -> float: return WIDTHS[order % 4]
static func order_of(realm: int) -> int: return mini((realm - FIRST) / 12, ORDERS - 1)
## How much of its last ring a realm has inked: a twelfth to all of it.
static func share(realm: int) -> float: return ((realm - FIRST) % 12 + 1) / 12.0
## How far the seal of a realm goes, metres: a little more with every realm, some 30 m at the last.
static func radius(realm: int) -> float:
	if realm < FIRST: return INNER
	var r := INNER; var last := order_of(realm)
	for o in last: r += width(o)
	return r + width(last) * lerpf(0.4, 1.0, share(realm))
## The points of the star, and the small seals on the rim.
static func points(realm: int) -> int: return 0 if realm < FIRST + 24 else 7 + (realm - FIRST) / 12
static func riders(realm: int) -> int: return 0 if realm < FIRST else (realm - FIRST + 1) / 32

func build(kind: String, realm: int, path: String, pal: Array) -> void:
	for x in _riders: x.queue_free()
	_riders.clear(); reach = radius(realm)
	if _rings == null:
		_rings = MeshInstance3D.new(); _rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_rings)
		_mat = ShaderMaterial.new(); _mat.shader = SHADER; _mat.render_priority = 1; _rings.material_override = _mat
	var tex: Array = tiles(kind, path); var last := order_of(realm)
	var at := PackedVector3Array(); var uv := PackedVector2Array(); var cols := PackedColorArray(); var own := PackedFloat32Array(); var tris := PackedInt32Array(); var r0 := INNER
	for o in last + 1:
		var w := width(o); var r1 := r0 + (w if o < last else reach - r0); var mid := r0 + w * 0.5
		var copies := roundf(TAU * mid / (float(tex[1][o]) * 0.01 * w)); var spin := (1.0 if o % 2 else -1.0) * 0.55 / mid / TAU   # turns a second: every ring's edge goes at the same walking pace
		var c: Color = pal[(o * 2 + 1) % pal.size()]; var base := at.size()
		for i in SEGMENTS + 1:
			var a := TAU * i / SEGMENTS; var d := Vector3(cos(a), 0, sin(a))
			for e in 2: at.append(d * (r1 if e else r0)); uv.append(Vector2(float(i) / SEGMENTS, e)); cols.append(c); own.append_array([float(o), copies, spin, r1 if e else r0])
			if i < SEGMENTS: tris.append_array([base + i * 2, base + i * 2 + 1, base + i * 2 + 2, base + i * 2 + 1, base + i * 2 + 3, base + i * 2 + 2])
		r0 = r1
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = at; arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_COLOR] = cols; arrays[Mesh.ARRAY_CUSTOM0] = own; arrays[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb = AABB(Vector3(-reach, -0.5, -reach), Vector3(reach * 2.0, 6.0, reach * 2.0)); _rings.mesh = mesh
	var star := points(realm)
	for p: Array in [["motifs", tex[0]], ["inked", path in Art.COLORS], ["last", last], ["fill", share(realm)], ["reach", reach], ["points", star], ["star_color", pal[0]],
		["star_d", reach * cos(PI / maxi(star, 1) * floorf(acos(INNER / reach) / PI * star))]]: _mat.set_shader_parameter(p[0], p[1])
	for i in riders(realm):
		var x := Taiji.disc("wu" if kind == "body" else "taiji", 0.8 + reach * 0.055, pal[i % pal.size()], path); add_child(x); _riders.append(x)

## e: how far the seal has opened (0 to 1), beat: its clock, at: where it lies.
func step(e: float, beat: float, at: Vector3) -> void:
	if _rings == null: return
	_mat.set_shader_parameter("open", e); _mat.set_shader_parameter("beat", beat)
	var k := clampf(e * 8.0 - 7.0, 0.0, 1.0)
	for i in _riders.size():
		var a := TAU * i / _riders.size() + beat * 0.55 / reach; var x := _riders[i]; var p := Vector3(cos(a), 0, sin(a)) * reach
		p.y = Taiji.rise(at.y, at.x + p.x, at.z + p.z) + 0.16; x.position = p; x.rotation.y = -beat * 0.4; x.scale = Vector3.ONE * maxf(0.01, k); Taiji.set_opacity(x, k)

## The ground under the seal, measured by Taiji.
func lie(ground: Texture2D) -> void: _mat.set_shader_parameter("ground", ground)

# ───────────── ornament ─────────────
const QI := ["ruyi", "lotus", "crane", "bagua", "moon", "mist", "dipper", "bloom", "wuxing"]
const BODY := ["thunder", "guardian", "mountain", "scales", "jian", "flame", "knot", "battlement", "crest"]

## A path's 24 tiles, one to a ring. Called ahead of time from a worker thread (Taiji.prewarm).
static func tiles(kind: String, path: String) -> Array:
	var key := kind + "/" + path
	_mx.lock()
	if not _tiles.has(key):
		var imgs: Array[Image] = []; var wide := []
		for o in ORDERS:
			var t := Art.tile(_rows(kind, path, o), o, path, TILE)
			var img: Image = t[0]; img.fix_alpha_edges(); img.generate_mipmaps(); imgs.append(img); wide.append(t[1])
		var arr := Texture2DArray.new(); arr.create_from_images(imgs); _tiles[key] = [arr, wide]
	var out: Array = _tiles[key]
	_mx.unlock()
	return out

## The rows of a ring's ornament from its inner to its outer edge: [what, share of the width]. "+n" is border n, "=" hexagrams.
static func _rows(kind: String, path: String, o: int) -> Array:
	var own: Array = BODY if kind == "body" else QI; var other: Array = QI if kind == "body" else BODY
	if not path in Art.COLORS: own = own.filter(_flat); other = other.filter(_flat)
	var a: String = own[(o / 2) % own.size()] if o % 2 == 0 else other[(o / 2) % other.size()]; var b: String = other[(o + 3) % other.size()]; var c: String = own[(o + 5) % own.size()]
	var n := "+%d" % (o % 8); var m := "+%d" % ((o * 3 + 2) % 8)
	if o % 2 == 0:
		return [[[n, 0.14], [a, 0.86]], [[n, 0.13], [a, 0.55], [b, 0.32]], [[n, 0.11], ["=", 0.17], [a, 0.46], [b, 0.26]], [[n, 0.09], [c, 0.2], ["=", 0.14], [a, 0.36], [m, 0.08], [b, 0.13]]][o / 6]
	return [[[a, 1.0]], [[a, 0.7], [n, 0.3]], [["=", 0.4], [a, 0.6]], [[n, 0.2], ["=", 0.3], [a, 0.5]]][o / 6]

## (these two are drawn sign by sign round the whole ring, so there is no single stamp of them)
static func _flat(k: String) -> bool: return not k in ["bagua", "wuxing"]
