class_name Cataract
extends RefCounted
## Falling water in one piece: a sheet that leaves its pond or stream, bends over the lip, falls and goes to spray where it lands
## (shaders/cataract.gdshader). Its texture runs by time, not by length, so it slides along the level, quickens towards the edge
## and draws out into streaks on the way down, without a seam anywhere.

const G := 9.8
const CLEAR := {deep = Color("2c4a4c"), shallow = Color("486a68"), lo = Color("86a2a6"), hi = Color("d6e0e0"), mist = Color(0.8, 0.87, 0.89, 0.3)}
const BLOOD := {deep = Color("2a0306"), shallow = Color("6a1012"), lo = Color("5a0a0e"), hi = Color("c02a28"), mist = Color(0.55, 0.12, 0.11, 0.24)}

static var _mats := {}
static func water(look: Dictionary) -> ShaderMaterial:
	var k: String = str(look.deep) + str(look.hi)
	if not _mats.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/cataract.gdshader")
		for c: String in ["deep", "shallow", "lo", "hi"]: m.set_shader_parameter(c, look[c])
		m.set_shader_parameter("glow", look.get("glow", 0.0)); _mats[k] = m
	return _mats[k]

## The line water takes over an edge at `lip`, leaving it along `way` (level) at `speed`: points down to `drop` metres below.
static func leap(lip: Vector3, way: Vector3, speed: float, drop: float, n := 16) -> Array:
	var out := []; var T := sqrt(2.0 * drop / G)
	for i in range(1, n + 1): var t := T * pow(float(i) / n, 0.8); out.append(lip + way * speed * t - Vector3(0, G * 0.5 * t * t, 0))
	return out

## The sheet along `line`, its middle at every point, `half` its half width there. `side0`: which way is across, where the line
## itself does not say (it starts straight down). opts: `from` metres over which it fades in at its start (0: a hard edge, hidden
## in rock), `fray` the last part of it that breaks up into spray (0 to 1), `edge` how far its rims thin out, `cols` how many
## strips wide, `veil` a second, thinner sheet in front of the fall, `lift` how high it stands off the line, `far` its range.
static func pour(root: Node3D, line: Array, half: Array, look := CLEAR, opts := {}) -> MeshInstance3D:
	var P := []; var W := []   # evenly close points: a third of a metre near every bend, more on the straight
	for i in line.size() - 1:
		var a: Vector3 = line[i]; var z: Vector3 = line[i + 1]; var before: Vector3 = line[maxi(i - 1, 0)]; var after: Vector3 = line[mini(i + 2, line.size() - 1)]
		var n := clampi(ceili(a.distance_to(z) / float(opts.get("step", 1.2))), 1, 40)
		for k in n:
			var t := float(k) / n; P.append(a.cubic_interpolate(z, before, after, t)); W.append(lerpf(half[i], half[i + 1], smoothstep(0.0, 1.0, t)))
	P.append(line[-1]); W.append(half[-1])
	var N := P.size(); var across := []; var up := []; var time := PackedFloat32Array(); var steep := PackedFloat32Array(); var speed: float = opts.get("speed", 1.3); var ran := 0.0; var clock: float = opts.get("clock", 0.0); var length := 0.0; var along := PackedFloat32Array()
	var last: Vector3 = opts.get("side0", Vector3.ZERO); var ahead: Vector3 = opts.get("ahead", Vector3.ZERO)
	for i in N:
		var d: Vector3 = ((P[mini(i + 1, N - 1)] as Vector3) - P[maxi(i - 1, 0)]).normalized(); var flat := Vector3(d.x, 0, d.z); var s := last
		if flat.length() > 0.12 or last == Vector3.ZERO: s = Vector3(-flat.z, 0, flat.x).normalized()
		if last != Vector3.ZERO: s = last.slerp(s, 0.6) if last.dot(s) > -0.9 else last
		if flat.length() > 0.3: ahead = flat.normalized()
		var o := s.cross(d).normalized(); last = s; across.append(s); up.append(o if o.dot(Vector3.UP * 0.4 + ahead) >= 0.0 else -o)   # outward: up on the level, away from the rock on the way down
		if i > 0:
			var step: float = (P[i] as Vector3).distance_to(P[i - 1]); var down := maxf((P[i - 1] as Vector3).y - P[i].y, 0.0)
			speed = minf(sqrt(speed * speed + 2.0 * G * down * 0.8), 14.0); if down < step * 0.25: speed = move_toward(speed, opts.get("speed", 1.3), step * 1.5)
			ran += step / speed; length += step
		time.append(clock + ran); along.append(length); steep.append(smoothstep(0.12, 0.7, -d.y))
	var cols: int = opts.get("cols", 6); var from: float = opts.get("from", 1.0); var fray: float = opts.get("fray", 0.3); var edge: float = opts.get("edge", 0.5); var fall0 := 0.0; var fall1 := length
	for i in N: if steep[i] > 0.5: fall0 = along[i]; break
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var base := 0
	for v in (2 if opts.get("veil", true) else 1):
		var ids := []
		for i in N:
			if v == 1 and steep[i] < 0.35: ids.append(-1); continue
			ids.append(base); var into := clampf((along[i] - fall0) / maxf(fall1 - fall0, 0.1), 0.0, 1.0)
			var near := 1.0 if from <= 0.0 else smoothstep(0.0, from, along[i]); var gone := 1.0 if fray <= 0.0 else 1.0 - smoothstep(1.0 - fray, 1.0, into) * 0.96
			var lipfoam := 0.55 * exp(-pow((along[i] - fall0) / 1.1, 2.0)) if fall0 > 0.0 else 0.0
			for c in cols + 1:
				var u := 2.0 * c / cols - 1.0; var w: float = W[i] * (1.0 if v == 0 else 1.18); var wob := 0.05 * w * steep[i] * absf(u) * sin(along[i] * 0.42 + u * 7.0 + v * 1.7)
				var bulge := steep[i] * (0.22 * w * (1.0 - u * u) + 0.5 * v * smoothstep(0.0, 0.25, into)) + float(opts.get("lift", 0.0))
				var rim := 1.0 - smoothstep(1.0 - edge, 1.0, absf(u)) if steep[i] > 0.0 or opts.get("soft", false) else 1.0
				st.set_uv(Vector2((u * w + wob) + v * 5.3 + 20.0, time[i] + v * 0.4)); st.set_normal(up[i])
				st.set_color(Color(steep[i], clampf(lipfoam + (0.35 * into if fray > 0.0 else 0.0), 0.0, 1.0), 0.0, clampf(near * gone * lerpf(1.0, rim, maxf(steep[i], 1.0 if opts.get("soft", false) else 0.0)) * (1.0 if v == 0 else 0.62 * smoothstep(0.0, 0.2, into)), 0.0, 1.0)))
				st.add_vertex((P[i] as Vector3) + across[i] * (u * w + wob) + up[i] * bulge - Vector3(0, 0.1 * u * u * (1.0 - steep[i]) if not opts.get("soft", false) else 0.0, 0)); base += 1
		for i in N - 1:
			if ids[i] < 0 or ids[i + 1] < 0: continue
			for c in cols: for k: int in [ids[i] + c, ids[i] + c + 1, ids[i + 1] + c + 1, ids[i] + c, ids[i + 1] + c + 1, ids[i + 1] + c]: st.add_index(k)
	return _show(root, st, look, opts)

static func _show(root: Node3D, st: SurfaceTool, look: Dictionary, opts: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = water(look); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = "Water"
	if opts.has("far"): mi.visibility_range_end = opts.far
	root.add_child(mi); return mi

## A pond the water of a fall comes from: `r` its half width by angle (a Callable), everything on it drifting to `lip`, where it
## arrives as the sheet of pour() starts (give that the same `clock`).
static func pond(root: Node3D, c: Vector3, r: Callable, lip: Vector3, clock: float, look := CLEAR, opts := {}) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 28; var rows := 5; var way := Vector3(lip.x - c.x, 0, lip.z - c.z).normalized(); var side := Vector3(-way.z, 0, way.x)
	for j in rows + 1:
		for i in n:
			var a := i * TAU / n; var p: Vector3 = c + Vector3(cos(a), 0, sin(a)) * float(r.call(a)) * maxf(float(j) / rows, 0.01); var l := p - lip
			st.set_uv(Vector2(l.dot(side) + 20.0, clock + l.dot(way) / 1.3)); st.set_normal(Vector3.UP); var open := smoothstep(0.55, 0.9, cos(a - atan2(way.z, way.x)))   # no foam, and no edge, where the brook leaves it
			st.set_color(Color(0, 0.0 if j < rows else 0.5 * (1.0 - open), 0, 1.0 if j < rows - 1 else 1.0 - open * (1.0 if j == rows else 0.5))); st.add_vertex(p)
	for j in rows: for i in n: var k := (i + 1) % n; for q: int in [j * n + i, j * n + k, (j + 1) * n + k, j * n + i, (j + 1) * n + k, (j + 1) * n + i]: st.add_index(q)
	_show(root, st, look, opts)

## Where water is born: a cave in a wall of rock, `at` on its face at the height of the water, `way` out of it (level). `r` is half its
## width, `h` its height. The rock leans together over a dark throat, and a worn sill carries the water out to its edge.
## Returns the way of the water: deep in the throat, on the sill, at the lip.
static func spring(b: SiteKit, at: Vector3, way: Vector3, r: float, h: float, rock: Material, seed: int) -> Array:
	var side := Vector3.UP.cross(way).normalized(); var yaw := atan2(way.x, way.z); var out := r * 1.75   # how far the sill reaches
	b.box(Vector3(r * 2.0 + 0.3, h + 0.5, 0.5), at + way * 0.45 + Vector3(0, h * 0.5 - 0.3, 0), Mats.glow(Color("040607"), 0.0, 1.0, false), yaw, false)
	# an outcrop with a hole in it: [across, up, out of the wall, width, height], in halves of the mouth's width; big blocks, sunk deep in the wall
	for q: Array in [[1.5, 0.35, 0.3, 1.5, 2.9], [2.5, 0.0, 0.0, 1.5, 2.3], [3.3, -0.35, -0.2, 1.3, 1.5], [1.3, 1.5, 0.35, 1.5, 1.3], [2.1, 1.75, 0.0, 1.5, 1.5], [0.55, 2.1, 0.35, 1.6, 1.15], [1.3, 2.7, -0.05, 1.7, 1.6], [0.35, 3.3, -0.25, 1.6, 1.8], [1.75, -1.15, 0.25, 1.6, 2.0], [2.6, -1.7, -0.1, 1.3, 1.7]]:
		for s: float in [-1.0, 1.0]:
			var n := seed + int(q[0] * 10.0) + int(q[1] * 7.0) * 3 + (30 if s > 0.0 else 0); var v := 0.9 + 0.2 * fposmod(n * 0.618, 1.0)
			b.lump(at + side * s * float(q[0]) * r * v + way * float(q[2]) * r + Vector3(0, float(q[1]) * h * 0.5 * v, 0), Vector3(q[3] * r, q[4] * r * v, q[3] * r), n, rock, null, 10, true)
	for i in 4: var t := (i + 0.5) / 4.0 * 2.0 - 1.0; var l := h * (0.14 + 0.16 * fposmod(i * 0.618, 1.0)); b.turn(at + way * (1.5 + 0.3 * (i % 2)) + side * t * r * 0.75 + Vector3(0, h * sqrt(1.0 - t * t * 0.7) - l, 0), [[0.0, 0.03], [l * 0.5, 0.12], [l + 0.7, 0.32]], rock, 6)
	b.lump(at + way * out * 0.5 - Vector3(0, r * 0.52, 0), Vector3(r * 2.3, r, r * 2.3), seed + 40, rock, null, 12, true)   # the sill, and what carries it
	b.lump(at + way * (out * 0.4) - Vector3(0, r * 1.25, 0), Vector3(r * 2.0, r * 1.7, r * 1.9), seed + 41, rock, null, 11, true); b.lump(at + way * (out * 0.16) - Vector3(0, r * 2.3, 0), Vector3(r * 1.7, r * 2.2, r * 1.5), seed + 42, rock, null, 10, true)
	for s: float in [-1.0, 1.0]: b.lump(at + way * out * 0.72 + side * s * r * 0.86 - Vector3(0, r * 0.1, 0), Vector3(r * 0.8, r * 0.95, r * 1.1), seed + 46 + int(s), rock, null, 9, true)
	return [at + way * 0.8 + Vector3(0, 0.22, 0), at + way * out * 0.6 + Vector3(0, 0.14, 0), at + way * (out + 0.35) + Vector3(0, 0.02, 0)]

## Where it lands: foam running outward over the water at p, and spray hanging over it. `tall`: how high the spray stands.
static func splash(root: Node3D, p: Vector3, r: float, look := CLEAR, tall := 1.0, opts := {}) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 24; var rows := 6
	for j in rows + 1:
		var t := float(j) / rows
		for i in n + 1:
			var a := i * TAU / n; var d := Vector3(cos(a), 0, sin(a)) * r * t * (1.0 + 0.16 * sin(a * 3.0 + 1.0) + 0.09 * sin(a * 7.0))
			st.set_uv(Vector2(a / TAU * 21.0, t * r / 1.6)); st.set_normal(Vector3.UP); st.set_color(Color(0.9, 0.6 * (1.0 - t), 1.0, 0.92 * pow(1.0 - t, 0.75))); st.add_vertex(p + d + Vector3(0, 0.05 + 0.25 * exp(-t * 5.0), 0))
	for j in rows: for i in n: for q: int in [j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]: st.add_index(q)
	_show(root, st, look, opts); spray(root, p, r, look.mist, tall, opts)

static var _puff := {}
## Spray: soft puffs that rise, spread and drift off.
static func spray(root: Node3D, p: Vector3, r: float, col: Color, tall := 1.0, opts := {}) -> void:
	var pr := GPUParticles3D.new(); pr.amount = 18; pr.lifetime = 3.2; pr.preprocess = 3.0; pr.position = p + Vector3(0, 0.4, 0); pr.visibility_aabb = AABB(Vector3(-r * 3.0, -2.0, -r * 3.0), Vector3(r * 6.0, 6.0 + tall * 6.0, r * 6.0)); pr.visibility_range_end = opts.get("far", 160.0) if opts.get("far", 160.0) < 160.0 else 160.0; pr.name = "Spray"
	if not _puff.has(col):
		var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 1.0; m.direction = Vector3.UP; m.spread = 55.0; m.initial_velocity_min = 0.7; m.initial_velocity_max = 1.6; m.gravity = Vector3(0.12, -0.1, 0.05); m.damping_min = 0.3; m.damping_max = 0.6
		m.scale_min = 0.8; m.scale_max = 1.5; var cu := Curve.new(); cu.add_point(Vector2(0, 0.35)); cu.add_point(Vector2(1, 1.0)); var ct := CurveTexture.new(); ct.curve = cu; m.scale_curve = ct
		var g := Gradient.new(); g.set_color(0, Color(col, 0.0)); g.add_point(0.2, col); g.set_color(g.get_point_count() - 1, Color(col, 0.0)); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
		var sm := StandardMaterial3D.new(); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo = true; sm.albedo_texture = World._soft_tex()
		var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = sm; _puff[col] = [m, q]
	pr.process_material = _puff[col][0]; pr.draw_pass_1 = _puff[col][1]; pr.scale = Vector3(1.0, tall, 1.0) * maxf(r * 0.45, 0.6); root.add_child(pr)
