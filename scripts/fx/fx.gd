class_name Fx
extends Node3D
## One-shot visual effects. `Fx.I` is the live instance.

static var I: Fx
var _soft: Texture2D
var _ring_tex: Texture2D
var _warn_tex: Texture2D
var _spark_mat: StandardMaterial3D
var _pool: Array[GPUParticles3D] = []
var _active := []   # [node, t, life, fn]
var floats := []    # damage numbers: {pos, text, col, size, t}
var shake := 0.0
var hitstop := 0.0

func _ready() -> void:
	I = self
	var soft := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 8.0
			var a := roundf(clampf(1.0 - d, 0.0, 1.0) * 4.0) / 4.0
			soft.set_pixel(x, y, Color(1, 1, 1, a))
	_soft = ImageTexture.create_from_image(soft)
	_ring_tex = _make_ring(false)
	_warn_tex = _make_ring(true)

## PS2-style: rings and particles are small, chunky textures (64 px, 32 px) with nearest sampling.
func _make_ring(filled: bool) -> Texture2D:
	var n := 64; var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			var a := 0.0
			if filled: a = (smoothstep(1.0, 0.92, d) * smoothstep(0.82, 0.92, d)) + 0.28 * smoothstep(1.0, 0.9, d) * (0.6 + 0.4 * sin(d * 30.0))
			else: a = smoothstep(1.0, 0.9, d) * smoothstep(0.66, 0.9, d)
			a = roundf(clampf(a, 0.0, 1.0) * 4.0) / 4.0   # posterised
			img.set_pixel(x, y, Color(a, a, a, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _process(dt: float) -> void:
	var i := 0
	while i < _active.size():
		var e: Array = _active[i]
		e[1] += dt
		var k: float = e[1] / e[2]
		if k >= 1.0 or not is_instance_valid(e[0]):
			if is_instance_valid(e[0]): e[0].queue_free()
			_active.remove_at(i); continue
		(e[3] as Callable).call(e[0], k)
		i += 1
	var j := 0
	while j < floats.size():
		floats[j].t += dt
		if floats[j].t > 1.0: floats.remove_at(j)
		else: j += 1
	shake = maxf(0.0, shake - dt * 2.8)

func _track(n: Node3D, life: float, fn: Callable) -> void:
	add_child(n); _active.append([n, 0.0, life, fn]); fn.call(n, 0.0)

static func say(pos: Vector3, text: String, col := Color.WHITE, size := 26.0) -> void:
	if I: I.floats.append({pos = pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), text = text, col = col, size = size, t = 0.0})

static func kick(s: float, stop := 0.0) -> void:
	if not I: return
	I.shake = maxf(I.shake, s)
	I.hitstop = maxf(I.hitstop, stop)

# ───────────── particles ─────────────
static func burst(pos: Vector3, col: Color, n := 16, speed := 6.0, size := 0.12, life := 0.45, grav := 6.0, up := 0.0, dust := false) -> void:
	if not I: return
	var cam := I.get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(pos) > size * 1200.0 + 20.0: return   # under a third of a pixel
	var key := [col, speed, size, grav, up, dust]
	if not I._kinds.has(key):
		if I._kinds.size() > 160: I._kinds.clear()
		I._kinds[key] = I._burst_kind(col, speed, size, grav, up, dust)
	var p := GPUParticles3D.new()
	p.one_shot = true; p.amount = n; p.lifetime = life; p.explosiveness = 1.0; p.position = pos
	p.process_material = I._kinds[key][0]; p.draw_pass_1 = I._kinds[key][1]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	I._track(p, life + 0.2, func(_n, _k): pass)

## The look of a burst: [process material, quad]. Made once per kind and shared, since a fight throws dozens of equal ones a second.
var _kinds := {}
func _burst_kind(col: Color, speed: float, size: float, grav: float, up: float, dust: bool) -> Array:
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP; m.spread = 180.0; m.initial_velocity_min = speed * 0.4; m.initial_velocity_max = speed
	m.gravity = Vector3(0, -grav, 0); m.damping_min = 2.0; m.damping_max = 4.0; m.scale_min = 0.6; m.scale_max = 1.3
	if up > 0.0: m.direction = Vector3.UP; m.spread = 70.0; m.initial_velocity_min += up
	if _shrink == null:
		var curve := Curve.new(); curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0)); _shrink = CurveTexture.new(); _shrink.curve = curve
	m.scale_curve = _shrink
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.albedo_texture = _soft; sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; sm.albedo_color = col * 1.4; sm.albedo_color.a = 1.0
	sm.proximity_fade_enabled = true; sm.proximity_fade_distance = 0.4
	if dust:
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX; sm.albedo_color = Color(col.r, col.g, col.b, 0.45); sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	q.material = sm
	return [m, q]
var _shrink: CurveTexture

## A steady trail of motes left behind a moving node (add it as a child; it emits in world space).
static func trail(col: Color, size := 0.15, life := 0.4, rate := 40) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(4, int(rate * life)); p.lifetime = life; p.local_coords = false
	var key := [col, 0.4, size, 0.0, 0.0, false]
	if not I._kinds.has(key): I._kinds[key] = I._burst_kind(col, 0.4, size, 0.0, 0.0, false)
	p.process_material = I._kinds[key][0]; p.draw_pass_1 = I._kinds[key][1]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

static func motes(pos: Vector3, col: Color, n := 1, size := 0.09, life := 1.0, rise := 1.2) -> void:
	burst(pos, col, n, 0.4, size, life, -rise)

## Motes that keep coming: one lasting emitter. (Motes thrown one at a time are a particle system each. At the thousandth
## realm that was 2,400 systems round a meditating cultivator, and 7 frames a second.) The caller sets where they rise.
static func stream(parent: Node, size: float, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.lifetime = life; p.local_coords = false; p.top_level = true; p.emitting = false
	var kind: Array = I._burst_kind(Color.WHITE, 0.4, size, 0.0, 0.0, false)
	var sm: StandardMaterial3D = (kind[1] as QuadMesh).material; sm.vertex_color_use_as_albedo = true
	p.process_material = kind[0]; p.draw_pass_1 = kind[1]; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p

## `rate` motes a second in these colours, speeding upward by `rise` m/s2.
static func set_stream(p: GPUParticles3D, rate: float, rise: float, cols: Array) -> void:
	var m := p.process_material as ParticleProcessMaterial
	p.amount = maxi(1, int(rate * p.lifetime)); m.gravity = Vector3(0, rise, 0)
	var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var at := PackedFloat32Array(); var cs := PackedColorArray()
	for i in cols.size(): at.append(float(i) / cols.size()); cs.append(Color(cols[i], 1.0))
	g.offsets = at; g.colors = cs
	var gt := GradientTexture1D.new(); gt.gradient = g; gt.use_hdr = true; m.color_initial_ramp = gt
	var h := 0.5 * rise * p.lifetime * p.lifetime + 4.0
	p.visibility_aabb = AABB(Vector3(-13, -3, -13), Vector3(26, h + 3.0, 26))

# ───────────── shapes ─────────────
static func ring(pos: Vector3, col: Color, radius: float, life := 0.45, energy := 4.0) -> void:
	if not I: return
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2, 2); mi.mesh = pm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = I._ring_tex; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; m.albedo_color = col; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = energy; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m; mi.position = pos + Vector3(0, 0.15, 0); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	I._track(mi, life, func(n: MeshInstance3D, k: float):
		var s := maxf(0.01, radius * (1.0 - pow(1.0 - k, 3.0))); n.scale = Vector3(s, 1, s)
		(n.material_override as StandardMaterial3D).albedo_color.a = 1.0 - k)

## A crescent sword trail in front of `pos`, facing `yaw` (radians, Godot forward -Z rotated).
static func slash(pos: Vector3, basis: Basis, col: Color, radius := 1.8, arc := 2.4, tilt := 0.0, life := 0.2, thick := 0.28) -> void:
	if not I: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in n:
		var a0 := -arc * 0.5 + arc * i / n; var a1 := -arc * 0.5 + arc * (i + 1) / n
		var f0 := sin(PI * i / n); var f1 := sin(PI * (i + 1) / n)
		var o0 := Vector3(sin(a0), 0, -cos(a0)); var o1 := Vector3(sin(a1), 0, -cos(a1))
		var p0 := o0 * radius; var p1 := o1 * radius; var q0 := o0 * (radius - thick * f0); var q1 := o1 * (radius - thick * f1)
		for v in [[p0, Color(1, 1, 1, f0)], [q0, Color(1, 1, 1, 0)], [p1, Color(1, 1, 1, f1)], [p1, Color(1, 1, 1, f1)], [q0, Color(1, 1, 1, 0)], [q1, Color(1, 1, 1, 0)]]:
			st.set_color(v[1]); st.add_vertex(v[0])
	var mi := MeshInstance3D.new(); mi.mesh = st.commit()
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true; m.albedo_color = col * 2.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(basis * Basis(Vector3.FORWARD, tilt), pos)
	I._track(mi, life, func(nd: MeshInstance3D, k: float):
		(nd.material_override as StandardMaterial3D).albedo_color.a = 1.0 - k
		nd.scale = Vector3.ONE * (0.85 + k * 0.3))

## Ground warning circle projected onto terrain and buildings.
static func warn(pos: Vector3, radius: float, life: float, col := Color("e5341f")) -> Decal:
	if not I: return null
	var d := Decal.new(); d.texture_albedo = I._warn_tex; d.modulate = col; d.size = Vector3(radius * 2, 5, radius * 2); d.position = pos
	d.emission_energy = 3.0; d.texture_emission = I._warn_tex
	d.upper_fade = 0.2; d.lower_fade = 0.2; d.cull_mask = 1
	I._track(d, life, func(n: Decal, k: float): n.albedo_mix = 0.35 + k * 0.65; n.modulate.a = 0.4 + 0.6 * k; n.emission_energy = 1.0 + k * 5.0)
	return d

static func bolt(at: Vector3, col := Color("dff1ff")) -> void:
	if not I: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	var x := at.x; var z := at.z
	for i in 15:
		pts.append(Vector3(x, at.y + i * 4.5, z)); x += randf_range(-1.6, 1.6); z += randf_range(-1.6, 1.6)
	var cam := I.get_viewport().get_camera_3d()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]
		var side := (b - a).cross((cam.global_position - a) if cam else Vector3.BACK).normalized() * (0.35 - i * 0.012)
		for v in [a - side, a + side, b + side, a - side, b + side, b - side]: st.add_vertex(v)
		if i % 4 == 2:
			var c := b; var c2 := c + Vector3(randf_range(-4, 4), randf_range(-3, 1), randf_range(-4, 4))
			var sd := (c2 - c).cross(Vector3.UP).normalized() * 0.12
			for v in [c - sd, c + sd, c2 + sd, c - sd, c2 + sd, c2 - sd]: st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit()
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 16.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	I._track(mi, 0.32, func(n: MeshInstance3D, k: float): (n.material_override as StandardMaterial3D).albedo_color.a = 1.0 if k < 0.3 or (k > 0.45 and k < 0.7) else 0.25)
	var l := OmniLight3D.new(); l.light_color = Color("cfe4ff"); l.light_energy = 18.0; l.omni_range = 40.0; l.position = at + Vector3(0, 6, 0); l.shadow_enabled = true
	I._track(l, 0.35, func(n: OmniLight3D, k: float): n.light_energy = 18.0 * (1.0 - k))
	ring(at, Color("cfeaff"), 4.5, 0.45, 6.0)
	burst(at + Vector3(0, 0.3, 0), Color("bfe6ff"), 40, 12.0, 0.1, 0.5, 12.0, 4.0)
	burst(at + Vector3(0, 0.2, 0), Color("8a7d68"), 24, 5.0, 0.7, 0.9, 3.0, 2.0, true)

## Rock spikes erupting from the ground in a spiral (Mountain Fall).
static func quake(at: Vector3, radius: float) -> void:
	if not I: return
	var rock := Mats.pbr("cliff_side", 1.5, Color("9a9080"))
	for i in 15:
		var a := i * 2.4; var d := 1.4 + i * radius / 18.0
		var x := at.x + sin(a) * d; var z := at.z + cos(a) * d
		var y := Terrain.h(x, z)
		if absf(y - at.y) > 2.0: y = at.y
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.02; cm.bottom_radius = 0.3 + d * 0.05; cm.height = 1.2 + d * 0.22; cm.radial_segments = 5
		mi.mesh = cm; mi.material_override = rock
		mi.rotation = Vector3(cos(a) * 0.4, a, -sin(a) * 0.4)
		var h0 := cm.height
		I._track(mi, 1.0, func(n: MeshInstance3D, k: float): n.position = Vector3(x, y - h0 * 0.5 + h0 * 0.9 * smoothstep(0.0, 0.1, k) - h0 * smoothstep(0.65, 1.0, k), z))

## Glowing translucent palm that flies forward (Qi Palm).
static func palm_mesh(col: Color, s: float) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := [[Vector3(0, 0, 0), Vector3(0.9, 0.95, 0.25)]]
	for k in 4: parts.append([Vector3(-0.36 + k * 0.24, 0.8, 0), Vector3(0.19, [0.62, 0.8, 0.84, 0.66][k], 0.2)])
	parts.append([Vector3(0.62, 0.05, 0), Vector3(0.22, 0.6, 0.2)])
	for p in parts:
		var bm := BoxMesh.new(); bm.size = p[1]
		st.append_from(bm, 0, Transform3D(Basis.IDENTITY, p[0] + Vector3(0, p[1].y * 0.5 - 0.45, 0)))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit()
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(col.r, col.g, col.b, 0.55); m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 3.0; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m; mi.scale = Vector3.ONE * s; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Breakthrough: grows grander with the realm. tier = realm index (0..11), big = a new major realm.
## Low realms get a ring and a burst; then a pillar of light, repeated shockwaves, a vast turning
## trigram seal, a spiral of sparks, lightning around you, and at the top a sky-wide seal and petals.
static func ascend(at: Vector3, col: Color, tier: int, big: bool) -> void:
	if not I: return
	var t := float(mini(tier, 14)) * (1.0 if big else 0.45)   # made for twelve realms: at the thousandth it was 500 shockwaves and a pillar 7 km high
	var hot := col.lerp(Color.WHITE, 0.35)
	ring(at, col, 6.0 + t * 1.6, 0.7 + t * 0.05)
	burst(at + Vector3(0, 1.2, 0), hot, int(40 + t * 14), 7.0 + t * 0.8, 0.2, 0.9, -2.0)
	kick(0.25 + t * 0.05, 0.04 if big else 0.0)
	# pillar of light
	if t >= 0.9:
		var h := 14.0 + t * 7.0; var r := 0.7 + t * 0.22
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r * 0.6; cm.bottom_radius = r; cm.height = h; cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 10
		mi.mesh = cm
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(hot * 1.15, 1.0); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = at + Vector3(0, h * 0.5, 0)
		var life := 1.4 + t * 0.12
		I._track(mi, life, func(n: MeshInstance3D, k: float):
			var w := (1.0 - k) * (0.4 + 0.6 * smoothstep(0.0, 0.08, k))
			n.scale = Vector3(w + 0.1, smoothstep(0.0, 0.12, k), w + 0.1)
			(n.material_override as StandardMaterial3D).albedo_color.a = (1.0 - k) * 0.55)
		var l := OmniLight3D.new(); l.light_color = hot; l.omni_range = 18.0 + t * 3.0; l.position = at + Vector3(0, 3, 0)
		I._track(l, life, func(n: OmniLight3D, k: float): n.light_energy = (2.5 + t * 0.35) * (1.0 - k))
	# shockwaves, one after another
	var waves := int(t / 2.0)
	for i in waves:
		I.get_tree().create_timer(0.18 * (i + 1)).timeout.connect(func(): ring(at, col.lerp(Color.WHITE, 0.2 * i), 8.0 + t * 2.0 + i * 3.0, 0.6, 5.0))
	# a vast turning seal on the ground
	if t >= 2.5:
		var body := col.is_equal_approx(Color("ffb070"))
		var kinds := ["mountain" if body else "bagua"]
		if t >= 5.0: kinds.append("thunder" if body else "lotus")
		if t >= 7.0: kinds.append("crest" if body else "bloom")
		for i in kinds.size():
			var R := 3.2 + t * 0.4 + i * (1.2 + t * 0.13)   # the gap grows with the rings, so they never touch
			var d := Taiji.disc(kinds[i], R, col, 0.7, 1.1)
			d.position = at + Vector3(0, 0.06 + i * 0.01, 0)
			var sp := (1.5 if i % 2 == 0 else -1.1) * (1.0 + t * 0.05)
			I._track(d, 2.4 + t * 0.1, func(n: MeshInstance3D, k: float):
				n.rotation.y = sp * k * 4.0
				n.scale = Vector3.ONE * maxf(0.01, 1.0 - pow(1.0 - minf(k * 3.0, 1.0), 3.0))
				(n.material_override as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - smoothstep(0.55, 1.0, k)))
		var tj := Taiji.disc("wu" if body else "taiji", 1.6 + t * 0.25, col, 1.0)
		tj.position = at + Vector3(0, 0.08, 0)
		I._track(tj, 2.4, func(n: MeshInstance3D, k: float):
			n.rotation.y = -k * 9.0
			n.scale = Vector3.ONE * maxf(0.01, sin(minf(k * 1.6, 1.0) * PI * 0.5))
			(n.material_override as StandardMaterial3D).albedo_color.a = 1.0 - smoothstep(0.6, 1.0, k))
	# a rising spiral of sparks
	if t >= 4.5:
		var n := int(18 + t * 3)
		for i in n:
			var k := float(i) / n
			I.get_tree().create_timer(k * 1.2).timeout.connect(func():
				var a := k * TAU * 3.0; var r := 1.2 + k * 1.5
				burst(at + Vector3(cos(a) * r, 0.4 + k * (6.0 + t), sin(a) * r), hot, 6, 2.5, 0.16, 0.6, 0.0))
	# heaven answers: lightning falls around you (harmless)
	if t >= 6.5:
		for i in int(2 + (t - 6.5)):
			I.get_tree().create_timer(0.3 + i * 0.22).timeout.connect(func():
				var a := randf() * TAU; var r := randf_range(6.0, 10.0 + t)
				var x := at.x + cos(a) * r; var z := at.z + sin(a) * r
				bolt(Vector3(x, Terrain.h(x, z), z), hot.lerp(Color("dff1ff"), 0.5)))
	# the highest realms: a seal across the sky and drifting petals
	if t >= 9.0:
		var sky := Taiji.disc("bloom", 30.0 + t * 2.0, col, 0.7, 1.0)
		sky.position = at + Vector3(0, 40.0, 0)
		I._track(sky, 4.0, func(n: MeshInstance3D, k: float):
			n.rotation.y = k * 2.0
			n.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 0.25, k))
			(n.material_override as StandardMaterial3D).albedo_color.a = 0.35 * (1.0 - smoothstep(0.6, 1.0, k)))
		var sky2 := Taiji.disc("taiji", 12.0 + t, col, 0.8)
		sky2.position = at + Vector3(0, 40.2, 0)
		I._track(sky2, 4.0, func(n: MeshInstance3D, k: float):
			n.rotation.y = -k * 4.0
			n.scale = Vector3.ONE * maxf(0.01, smoothstep(0.05, 0.3, k))
			(n.material_override as StandardMaterial3D).albedo_color.a = 0.45 * (1.0 - smoothstep(0.6, 1.0, k)))
		for i in 6:
			I.get_tree().create_timer(0.4 * i).timeout.connect(func(): burst(at + Vector3(randf_range(-6, 6), 12.0, randf_range(-6, 6)), Color("ffc8d8"), 24, 3.0, 0.14, 3.0, 1.2, 0.0))
		kick(0.9, 0.12)
