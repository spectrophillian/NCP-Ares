class_name Sage
extends RefCounted
## The Cliff of the Carved Sage: a figure 53 m tall left standing in a bay of the mountain, as at Leshan, the glory behind it cut
## into the rock, as at Longmen. The figure itself is sculpted by tools/blender/sage.py; this shapes the cliff round it and
## furnishes the ground at its feet. The lotus one cultivates on lies in its open hand (Grounds._palm). All of it in the
## place's own frame (see Landmarks): the valley lies at +z.

const Z := -82.0        # where the figure sits
const BIG := 1.2         # the sculpture is 44 m tall; it stands in the cliff at 53
const PALM := Vector3(0.0, 19.9, 14.1)   # the lotus in its hand, in the figure's own frame
const W := 28.5         # half the bay's width
const BACK := -91.6     # its back wall
const HIGH := 84.0

## Metres outside the bay (below 0: in it).
static func _bay(x: float, z: float) -> float:
	var a := absf(x) - (W - 9.0); var b := (BACK + 9.0) - z
	return Vector2(maxf(a, 0.0), maxf(b, 0.0)).length() + minf(maxf(a, b), 0.0) - 9.0

static func shape(q: Vector2, h: float, y0: float, p: Vector2, n2: FastNoiseLite, n3: FastNoiseLite) -> float:
	var x := q.x; var z := q.y; var side := absf(x)
	if z > -20.0 or side > 128.0: return h
	h = lerpf(y0, h, smoothstep(24.0, 42.0, side + maxf(0.0, z + 44.0) * 0.4))   # level ground before the feet
	var face := -69.0 - 7.0 * smoothstep(32.0, 60.0, side) - 30.0 * smoothstep(62.0, 112.0, side) + n2.get_noise_2d(p.x * 1.4, p.y * 1.4) * 5.0 * smoothstep(30.0, 44.0, side)
	var d := face - z
	if d > 0.0:
		var ridged := 1.0 - absf(n3.get_noise_2d(p.x * 1.6, p.y * 1.6))
		var up := 60.0 * smoothstep(-1.0, 9.0, d) + (18.0 + 14.0 * ridged) * smoothstep(9.0, 30.0, d) + 34.0 * smoothstep(40.0, 76.0, d)
		h = maxf(h, y0 + lerpf(up, Massif.beds(up, p, 1.0), smoothstep(8.0, 20.0, d)) * (1.0 - smoothstep(84.0, 126.0, side)))
	if z < -46.0:
		var e := _bay(x, z); if e < 14.0: h = minf(h, y0 + HIGH * smoothstep(0.0, 7.0, e) + maxf(0.0, e - 7.0) * 9.0)
	return h

static var _mat: ShaderMaterial
## Mountain rock under the chisel: the figure, the lotus in its hand, the small figures in the niches.
static func dressed(w: World) -> ShaderMaterial:
	var cliff := Landmarks.bones(w)
	if not _mat: _mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/carved_rock.gdshader")
	for k: String in ["macro", "rock_d", "grass_d"]: _mat.set_shader_parameter(k, cliff.get_shader_parameter(k))
	return _mat

static func _part(b: SiteKit, scene: Node3D, name: String, X: Transform3D, mat: Material) -> void:
	var src := scene.find_child(name, true, false) as MeshInstance3D
	var mi := MeshInstance3D.new(); mi.mesh = src.mesh; mi.material_override = mat; mi.transform = X; mi.name = name; mi.lod_bias = 9.0; b.root.add_child(mi)

static func build(w: World, b: SiteKit, d: SiteKit, c: Vector3, B: Basis) -> void:
	var yaw := B.get_euler().y
	var L := func(x: float, y: float, z: float) -> Vector3: return c + B * Vector3(x, y, z)
	var cliff := Landmarks.bones(w)
	b.far = 1000.0
	var mat := dressed(w)
	mat.set_shader_parameter("key", B * Vector3(-0.55, 0.62, 0.55))
	var scene := (load("res://assets/models/sage/sage.glb") as PackedScene).instantiate(); var X := Transform3D(B * Basis.from_scale(Vector3.ONE * BIG), L.call(0, 0, Z))
	for k: String in ["sage_body", "sage_head", "sage_blessing", "sage_bearing", "sage_glory"]: _part(b, scene, k, X, mat)
	for s: float in [-1.0, 1.0]: _part(b, scene, "sage_monk", Transform3D(B * Basis(Vector3.UP, -s * 0.42) * Basis.from_scale(Vector3(-s, 1, 1) if s > 0.0 else Vector3.ONE), L.call(s * 23.4, 1.7, -65.0)), mat)
	scene.free()
	# what a sword rider can stand on or run into
	for q: Array in [[0, 3, 1.5, 20.6, 3.1, 14.6], [0, 8.6, 6, 18.0, 3.4, 8.0], [0, 17, -1, 11.0, 12.0, 6.8], [0, 36, 1, 4.6, 7.0, 5.0], [-13.2, 19, 4.5, 3.0, 9.0, 4.0], [-12.8, 27, 8, 2.4, 6.0, 1.4], [13, 15, 4, 3.2, 8.0, 5.5]]:
		var hull := PackedVector3Array()
		for t: float in [-1.0, -0.6, 0.0, 0.6, 1.0]:
			var m := sqrt(1.0 - t * t * 0.86) if q[1] > 4 else 1.0
			for k in 12: var a := k * TAU / 12.0; hull.append(X * Vector3(q[0] + cos(a) * q[3] * m, q[1] + t * q[4], q[2] + sin(a) * q[5] * m))
		b._hull(hull)
	for s: float in [-1.0, 1.0]: Landmarks.post(b, L.call(s * 23.4, 0, -65.0), 4.0, 2.0); Landmarks.post(b, L.call(s * 23.4, 1.6, -65.0), 2.7, 17.0)
	_walls(b, c, B, cliff)
	# the mouth of the bay, broken where the mountain gave way, and rubble along the walls
	var rng := RandomNumberGenerator.new(); rng.seed = 44
	for s: float in [-1.0, 1.0]:
		for q: Array in [[33.0, 14.0, -66.5, 12.0, 40.0], [32.6, 44.0, -68.6, 11.0, 38.0], [35.0, 68.0, -74.0, 13.0, 32.0], [41.0, 7.0, -64.6, 11.0, 26.0], [49.0, 4.0, -66.0, 12.0, 20.0]]: b.lump(L.call(s * q[0], q[1], q[2]), Vector3(q[3], q[4], 11.0), 910 + int(q[1]) + int(s) * 7, cliff, null, 11, true)
		for i in 9: b.lump(L.call(s * rng.randf_range(25.6, 27.6), rng.randf_range(0.0, 0.8), -61.0 - i * 3.0), Vector3(rng.randf_range(1.6, 3.6), rng.randf_range(1.2, 3.0), rng.randf_range(1.6, 3.4)), 960 + i + int(s) * 11, cliff, null, 8)
		for r in 5:   # rows of small lit niches up the side walls, one for everyone who gave to the carving
			for k in 5:
				if (r * 5 + k) % 7 == 4: continue
				Landmarks._niche(d, L.call(s * (W - 0.55), 6.0 + r * 4.6 + 0.7 * sin(k * 2.1 + r), -66.5 - k * 3.5), B * Basis(Vector3.UP, -s * PI * 0.5), yaw - s * PI * 0.5, 1.25 if (r + k) % 4 == 0 else 1.0, r * 11 + k + int(s) * 3, cliff, mat)
	# the way to its feet: flags, lamps, an altar, a censer as tall as a man
	var stone := Mats.stone(); var wall := Mats.wall_stone(); var gold := Landmarks._s("gold"); var red := Mats.lacquer()
	b.lane(L.call(0, 0.09, 21.0), L.call(0, 0.09, -40.0), 7.0); b.box(Vector3(46.0, 0.5, 22.0), L.call(0, -0.04, -51.0), Mats.court_floor(), yaw)
	for s: float in [-1.0, 1.0]:
		b.balustrade(L.call(s * 22.8, 0.2, -40.2), L.call(s * 4.6, 0.2, -40.2)); b.balustrade(L.call(s * 22.8, 0.2, -40.4), L.call(s * 22.8, 0.2, -56.0))
		for i in 6: b.path_light(L.call(s * 4.9, 0.0, 14.0 - i * 9.6), 1.2, Color("ffb070"), 0.8 if i % 2 else 0.0)
		for z: float in [-43.0, -58.0]: d.fire_bowl(L.call(s * 11.0, 0.2, z), Color("ffb060"), 1.5, z < -50.0)
		d.standard(L.call(s * 7.2, 0.2, -42.6), yaw, 1.7); b.stamp("censer", L.call(s * 6.4, 0.22, -50.0), yaw, Vector3.ONE * 1.15)
	b.stamp("censer", L.call(0, 0.22, -47.0), yaw, Vector3.ONE * 2.1)
	b.box(Vector3(9.0, 1.15, 1.9), L.call(0, 0.78, -58.6), red, yaw); b.box(Vector3(9.5, 0.16, 2.2), L.call(0, 1.42, -58.6), Mats.dark_wood(), yaw, false); b.box(Vector3(5.0, 0.03, 2.24), L.call(0, 1.51, -58.6), Mats.cloth(Color("a8782c"), "altar"), yaw, false); b.box(Vector3(5.0, 0.85, 0.04), L.call(0, 1.08, -57.46), Mats.cloth(Color("a8782c"), "altar"), yaw, false)
	for i in 9:
		var x := -4.0 + i; if i % 2 == 0: d.turn(L.call(x, 1.52, -58.5), [[0, 0.12], [0.1, 0.16], [0.35, 0.05], [0.42, 0.14], [0.46, 0.14]], gold, 8); d.fire(L.call(x, 1.98, -58.5), 0.34, Color("ffc870"), 0.0)
		else: d.turn(L.call(x, 1.52, -58.6), [[0, 0.1], [0.06, 0.32], [0.12, 0.34]], gold, 10); for k in 4: d.lump(L.call(x + 0.13 * cos(k * 1.9), 1.7 + 0.1 * (k / 3), -58.6 + 0.13 * sin(k * 1.9)), Vector3.ONE * 0.2, k, Mats.plain(Color("b8562c"), 0.8, 0.0, "persimmon"), null, 6)
	for i in 10: b.lump(L.call(-3.4 + (i % 5) * 1.7, 0.27, -53.6 - (i / 5) * 1.8), Vector3(0.9, 0.24, 0.9), 4, Mats.cloth(Color("7a2418"), "cushion"), null, 10)   # where people kneel
	var slab: Vector3 = L.call(9.4, 0.0, 12.0); b.box(Vector3(2.6, 4.2, 0.7), slab + Vector3(0, 2.6, 0), wall, yaw - 0.3); b.box(Vector3(3.4, 0.9, 1.5), slab + Vector3(0, 0.3, 0), stone, yaw - 0.3, false); b.roof(slab + Vector3(0, 4.75, 0), yaw - 0.3, 1.9, 0.9, 0.6, 0.5, false)
	for i in 2: Grounds._text(b, slab + Basis(Vector3.UP, yaw - 0.3) * Vector3(0, 3.5 - i * 1.6, 0.37), Basis(Vector3.UP, yaw - 0.3), ["大", "佛"][i], Color("a8281c"), 1.5)
	b.lamp(L.call(0, 7.0, -56.0), Color("ffc890"), 0.98, 30.0); b.glow_at(L.call(0, 20.0, -66.0), Color("ffc890"), 2.0)
	Landmarks._keep("colossus", [[0, -52, 26], [0, -78, 30], [0, -30, 14], [0, -10, 14], [0, 10, 14]])
	SkyIsle.cards(b, [[L.call(-34, 30, -62), 30.0], [L.call(38, 46, -66), 34.0], [L.call(4, 72, -88), 40.0], [L.call(-52, 12, -58), 24.0]])

## The bay's walls: hewn rock, in beds, with the marks of the scaffolding, laid just before the steep ground behind them.
static func _walls(b: SiteKit, c: Vector3, B: Basis, mat: Material) -> void:
	var path := []   # [x, z, normal x, normal z] along the foot, from the right of the mouth round to the left
	var z := -60.0
	while z > BACK + 9.0: path.append([W, z, -1.0, 0.0]); z -= 2.4
	for i in 7: var a := i * PI * 0.5 / 6.0; path.append([W - 9.0 + cos(a) * 9.0, BACK + 9.0 - sin(a) * 9.0, -cos(a), sin(a)])
	var x := W - 11.4
	while x > 0.1: path.append([x, BACK, 0.0, 1.0]); x -= 2.4
	for i in range(path.size() - 1, -1, -1): var q: Array = path[i]; path.append([-q[0], q[1], -q[2], q[3]])
	var n := FastNoiseLite.new(); n.seed = 5; n.frequency = 0.05; n.fractal_octaves = 3; var rows := []; var ys := []
	var y := -1.5
	while y < 92.0: ys.append(y); y += 2.2
	for v: float in ys:
		var row := PackedVector3Array(); var bed := fposmod(v / 9.0 + 0.2, 1.0); var step_ := 0.55 * smoothstep(0.7, 0.98, bed) + 0.25 * smoothstep(0.3, 0.42, bed)
		var out := 0.55 - 0.028 * maxf(v, 0.0) * 0.4 - 7.0 * smoothstep(60.0, 92.0, v)   # leans back a little, more at the brow
		for q: Array in path:
			var g := Vector3(q[0], v, q[1]); var r := out + step_ * 0.8 + n.get_noise_3d(g.x * 1.5, g.y * 1.1, g.z * 1.5) * 1.5
			if absf(q[0]) < 21.0 and q[3] > 0.7 and v < 58.0: r = minf(r, 0.15)      # smooth behind the glory
			row.append(c + B * (g + Vector3(q[2], 0, q[3]) * r))
		rows.append(row)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var nn := []
	for j in rows.size():
		var l := PackedVector3Array()
		for i in path.size():
			var du: Vector3 = rows[j][mini(i + 1, path.size() - 1)] - rows[j][maxi(i - 1, 0)]; var dv: Vector3 = rows[mini(j + 1, rows.size() - 1)][i] - rows[maxi(j - 1, 0)][i]; var m := du.cross(dv).normalized(); var inw: Vector3 = B * Vector3(path[i][2], 0, path[i][3]); l.append(m if m.dot(inw) > 0.0 else -m)
		nn.append(l)
	for j in rows.size() - 1:
		for i in path.size() - 1:
			for k: Array in [[j, i], [j + 1, i], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j, i + 1]]: V.append(rows[k[0]][k[1]]); N.append(nn[k[0]][k[1]])
	if (V[1] - V[0]).cross(V[2] - V[0]).dot(N[0]) > 0.0:   # (front faces wind clockwise)
		for t in V.size() / 3: var o := V[t * 3 + 1]; V[t * 3 + 1] = V[t * 3 + 2]; V[t * 3 + 2] = o; var m := N[t * 3 + 1]; N[t * 3 + 1] = N[t * 3 + 2]; N[t * 3 + 2] = m
	b._push(mat, V, N)
	var yaw := B.get_euler().y
	for s: float in [-1.0, 1.0]: Landmarks.solid(b, Vector3(3.0, 70.0, 34.0), Transform3D(B, c + B * Vector3(s * (W + 1.0), 33.0, -76.0)))
	Landmarks.solid(b, Vector3(60.0, 70.0, 3.0), Transform3D(B, c + B * Vector3(0, 33.0, BACK - 1.2)))
