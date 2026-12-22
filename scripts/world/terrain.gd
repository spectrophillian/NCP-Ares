class_name Terrain
extends Node3D
## Heightfield valley: generation, height queries, render chunks, collision and the splat map.

const SIZE := 1024.0
const RES := 2.0
const N := 513           # SIZE / RES + 1
const HALF := 512.0
const WATER := 0.0

# Landmarks (x, z). Everything else in the world is placed relative to these.
const SECT := Vector2(0, -175)          # plateau centre
const SECT_H := 38.0
const SECT_R := Vector2(105, 80)        # plateau half-extents (ellipse)
const SECT_WALL_IN := Vector2(6, 6)    # the compound wall runs this far inside the plateau edge
const STAIR_TOP := Vector2(0, -98)
const STAIR_BOT := Vector2(0, -38)
const CAMP := Vector2(-205, 105)
const CAMP_H := 14.0
const SHRINE := Vector2(205, 150)
const SHRINE_H := 3.0
const FOREST := Vector2(210, -40)
const SUMMIT := Vector2(30, 330)
const SUMMIT_H := 78.0
const BRIDGE := Vector2(0, -6)

static var heights := PackedFloat32Array()
static var splat := Image.new()
static var paths: Array = []   # Array of PackedVector2Array polylines
static var _path_mask := PackedFloat32Array()

static func river_z(x: float) -> float:
	return -6.0 + 22.0 * sin(x / 95.0) + 8.0 * sin(x / 37.0 + 1.3)

static func _ell(p: Vector2, c: Vector2, r: Vector2) -> float:
	var d := (p - c) / r
	return d.length()

static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

## Raw procedural height before paths are pressed in.
static func _raw(x: float, z: float, n1: FastNoiseLite, n2: FastNoiseLite, n3: FastNoiseLite) -> float:
	var p := Vector2(x, z)
	var r := p.length()
	var hills := (n1.get_noise_2d(x, z) * 0.5 + 0.5) * 16.0 + n2.get_noise_2d(x, z) * 3.0
	var h := 4.0 + hills
	# mountain wall around the valley
	var wall := _ss(300.0, 470.0, r + n1.get_noise_2d(x * 0.5, z * 0.5) * 60.0)
	var ridged := 1.0 - absf(n3.get_noise_2d(x, z))
	h += wall * (70.0 + ridged * ridged * 110.0)
	# river channel
	var dz := absf(z - river_z(x))
	var bank := _ss(7.0, 30.0, dz)
	h = lerpf(-2.6, h * (0.35 + 0.65 * _ss(20.0, 90.0, dz)), bank)
	# sect plateau: level ground for the walled compound, with rough cliffs
	var e := _ell(p, SECT, SECT_R)
	var cliff := _ss(1.0, 1.32 + n2.get_noise_2d(x * 2.0, z * 2.0) * 0.12, e)
	h = lerpf(SECT_H, h, cliff)
	if e > 1.0 and e < 1.5: h -= sin((e - 1.0) / 0.5 * PI) * 6.0 * (0.5 + 0.5 * n3.get_noise_2d(x * 3.0, z * 3.0))
	# camp ridge, sunken shrine bowl, summit mesa
	var ec := _ell(p, CAMP, Vector2(48, 40))
	h = lerpf(CAMP_H, h, _ss(0.75, 1.5, ec))
	var es := _ell(p, SHRINE, Vector2(42, 42))
	h = lerpf(SHRINE_H, h + 8.0 * (1.0 - _ss(1.0, 2.2, es)), _ss(0.8, 1.25, es))
	var em := _ell(p, SUMMIT, Vector2(36, 36))
	var lift := SUMMIT_H * (1.0 - _ss(1.0, 3.2, em))
	if lift > 0.0: h = maxf(h, lift)   # only near the summit; a bare maxf() flattened the river bed to 0
	h = lerpf(SUMMIT_H, h, _ss(0.85, 1.05, em))
	return h

static func build_paths() -> void:
	var road := func(pts: Array) -> PackedVector2Array:
		var a := PackedVector2Array()
		for q in pts: a.append(q)
		return a
	paths = [
		road.call([STAIR_BOT, Vector2(0, BRIDGE.y - 12), Vector2(0, BRIDGE.y + 12), Vector2(4, 40), Vector2(0, 70)]),
		road.call([Vector2(0, 70), Vector2(-60, 82), Vector2(-120, 98), Vector2(-165, 104), CAMP]),
		road.call([Vector2(0, 70), Vector2(60, 60), Vector2(120, 30), Vector2(170, 10), Vector2(240, -20)]),
		road.call([Vector2(120, 30), Vector2(150, 80), Vector2(172, 125), SHRINE]),
		road.call([Vector2(0, 70), Vector2(10, 140), Vector2(20, 200), Vector2(55, 245), Vector2(62, 280), Vector2(45, 305), SUMMIT]),
	]

static func _stamp_paths() -> void:
	_path_mask.resize(N * N); _path_mask.fill(0.0)
	for poly in paths:
		for i in poly.size() - 1:
			var a: Vector2 = poly[i]; var b: Vector2 = poly[i + 1]
			var steps := int(a.distance_to(b) / 1.0) + 1
			for s in steps + 1:
				var c := a.lerp(b, float(s) / steps)
				var gx := int(round((c.x + HALF) / RES)); var gz := int(round((c.y + HALF) / RES))
				for dz in range(-4, 5):
					for dx in range(-4, 5):
						var ix := gx + dx; var iz := gz + dz
						if ix < 0 or iz < 0 or ix >= N or iz >= N: continue
						var d := Vector2(dx, dz).length() * RES
						var w := 1.0 - _ss(2.2, 7.0, d)
						var k := iz * N + ix
						if w > _path_mask[k]: _path_mask[k] = w

static func generate() -> void:
	var n1 := FastNoiseLite.new(); n1.seed = 3; n1.frequency = 0.0045; n1.fractal_octaves = 4
	var n2 := FastNoiseLite.new(); n2.seed = 8; n2.frequency = 0.03; n2.fractal_octaves = 3
	var n3 := FastNoiseLite.new(); n3.seed = 21; n3.frequency = 0.006; n3.fractal_octaves = 5; n3.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	build_paths(); _stamp_paths()
	heights.resize(N * N)
	for iz in N:
		var z := iz * RES - HALF
		for ix in N:
			var x := ix * RES - HALF
			heights[iz * N + ix] = _raw(x, z, n1, n2, n3)
	# press roads in: smooth along the road by averaging a neighbourhood, weighted by the mask
	var src := heights.duplicate()
	for iz in range(3, N - 3):
		for ix in range(3, N - 3):
			var w := _path_mask[iz * N + ix]
			if w <= 0.0: continue
			var s := 0.0
			for d in range(-3, 4):
				s += src[(iz + d) * N + ix] + src[iz * N + ix + d]
			heights[iz * N + ix] = lerpf(src[iz * N + ix], s / 14.0 - 0.08, w)
	_stairs()
	_bake_splat(n2)

## A straight ramp up to the sect for the great stairway.
static func _stairs() -> void:
	for iz in N:
		var z := iz * RES - HALF
		if z > STAIR_BOT.y + 6.0 or z < STAIR_TOP.y - 8.0: continue
		for ix in N:
			var x := ix * RES - HALF
			var w := 1.0 - _ss(6.0, 11.0, absf(x))
			if w <= 0.0: continue
			var t := clampf((z - STAIR_BOT.y) / (STAIR_TOP.y - STAIR_BOT.y), 0.0, 1.0)
			var hb := h_at_grid(ix, int(round((STAIR_BOT.y + 6.0 + HALF) / RES)))
			var target := lerpf(hb, SECT_H, t)
			var k := iz * N + ix
			heights[k] = lerpf(heights[k], target, w)
			# sink the ground under the stone steps so it never pokes through them
			if absf(x) < 5.0:
				heights[k] -= 1.3 * _ss(0.0, 0.06, t) * (1.0 - _ss(0.94, 1.0, t))

static func h_at_grid(ix: int, iz: int) -> float:
	return heights[clampi(iz, 0, N - 1) * N + clampi(ix, 0, N - 1)]

## Bilinear height at world x, z.
static func h(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / RES, 0.0, N - 1.001); var fz := clampf((z + HALF) / RES, 0.0, N - 1.001)
	var ix := int(fx); var iz := int(fz); var u := fx - ix; var v := fz - iz
	var k := iz * N + ix
	return lerpf(lerpf(heights[k], heights[k + 1], u), lerpf(heights[k + N], heights[k + N + 1], u), v)

static func normal(x: float, z: float) -> Vector3:
	return Vector3(h(x - 1, z) - h(x + 1, z), 2.0, h(x, z - 1) - h(x, z + 1)).normalized()

static func path_at(x: float, z: float) -> float:
	var ix := clampi(int(round((x + HALF) / RES)), 0, N - 1); var iz := clampi(int(round((z + HALF) / RES)), 0, N - 1)
	return _path_mask[iz * N + ix]

## Point on the compound wall's ellipse at angle a (a = PI/2 is the front, at the stairs).
static func sect_wall_point(a: float) -> Vector2:
	var r := SECT_R - SECT_WALL_IN
	return SECT + Vector2(cos(a) * r.x, sin(a) * r.y)

static func in_sect(x: float, z: float, margin := 1.0) -> bool:
	return _ell(Vector2(x, z), SECT, SECT_R) < margin

## R = road dirt, G = forest litter, B = paved stone, A = river stones.
static func _bake_splat(n2: FastNoiseLite) -> void:
	splat = Image.create(N, N, false, Image.FORMAT_RGBA8)
	for iz in N:
		var z := iz * RES - HALF
		for ix in N:
			var x := ix * RES - HALF
			var p := Vector2(x, z)
			var road := _path_mask[iz * N + ix]
			var stair := (1.0 - _ss(5.5, 7.5, absf(x))) * float(z < STAIR_BOT.y + 3.0 and z > STAIR_TOP.y - 4.0)
			var paved := maxf(stair, 1.0 - _ss(1.0, 1.05, _ell(p, SECT, SECT_R - SECT_WALL_IN)))
			var fn := n2.get_noise_2d(x * 0.4, z * 0.4) * 0.5 + 0.5
			var forest := maxf(_ss(0.25, 0.65, fn) * 0.5, 1.0 - _ss(70.0, 140.0, p.distance_to(FOREST)))
			var hh := heights[iz * N + ix]
			var river := 1.0 - _ss(0.3, 1.5, hh)
			var shrine := 1.0 - _ss(30.0, 52.0, p.distance_to(SHRINE))
			splat.set_pixel(ix, iz, Color(maxf(road * 0.95, shrine * 0.5 * fn), forest * (1.0 - road), paved, river))

# ───────────── node: render chunks + collision ─────────────
const CHUNK := 64  # quads per chunk side → 128 m

func build(mat: Material) -> void:
	var t := Time.get_ticks_msec()
	var nrm := PackedVector3Array(); nrm.resize(N * N)
	for iz in N:
		for ix in N:
			var hl := h_at_grid(ix - 1, iz); var hr := h_at_grid(ix + 1, iz); var hd := h_at_grid(ix, iz - 1); var hu := h_at_grid(ix, iz + 1)
			nrm[iz * N + ix] = Vector3(hl - hr, 2.0 * RES, hd - hu).normalized()
	var chunks := (N - 1) / CHUNK
	for cz in chunks:
		for cx in chunks:
			var v := PackedVector3Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array()
			var w := CHUNK + 1
			for j in w:
				for i in w:
					var ix := cx * CHUNK + i; var iz := cz * CHUNK + j
					v.append(Vector3(ix * RES - HALF, heights[iz * N + ix], iz * RES - HALF)); nn.append(nrm[iz * N + ix])
			for j in CHUNK:
				for i in CHUNK:
					var a := j * w + i
					# alternate the diagonal for a less striped look
					if (i + j) % 2 == 0: idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
					else: idx.append_array([a, a + w + 1, a + w, a, a + 1, a + w + 1])
			var arr := []; arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # self-shadowing acnes under vertex lighting
			add_child(mi)
	var body := StaticBody3D.new(); body.name = "TerrainBody"; body.collision_layer = 1
	var shape := HeightMapShape3D.new(); shape.map_width = N; shape.map_depth = N; shape.map_data = heights
	var cs := CollisionShape3D.new(); cs.shape = shape; cs.scale = Vector3(RES, 1, RES)
	body.add_child(cs); add_child(body)
	print("terrain meshes in %d ms" % (Time.get_ticks_msec() - t))
