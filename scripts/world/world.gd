class_name World
extends Node3D
## Builds the valley: terrain, water, atmosphere, the sect, the camps and ruins, flora and far mountains.

## The redesigned Azure Cloud Sect (scripts/world/azure_sect.gd) is the default; `-- sect_classic` builds the original.
var sect_remake := not "sect_classic" in OS.get_cmdline_user_args()
## The summit, tea house, shrine and floating isles in the same style (scripts/world/inner_valley.gd, isles.gd);
## `-- valley_classic` builds the originals.
static var valley_remake := not "valley_classic" in OS.get_cmdline_user_args()
## Built-over ground, [centre, radius]: no grass grows, no herbs sprout and no foes appear there.
static var bare := []
static var mown := []   # as bare, but only for the grass
## Ground gone to ash: x, z, radius (0: none). See the terrain and grass shaders.
static var blight := Vector3.ZERO
static func is_bare(x: float, z: float) -> bool:
	for q in bare: if (q[0] as Vector2).distance_squared_to(Vector2(x, z)) < q[1] * q[1]: return true
	return false
var atmo: Atmosphere
var terrain: Terrain
var flora: Flora
var water_mat: ShaderMaterial
var arrays := []        # qi zones: [{pos, r, mult, mat, name, req}], req = Qi realm needed to draw on it
var signs := []         # [Label3D, Callable giving its text]: zone signs, rewritten when realm names/numbers switch
var train_zones := []   # body zones: [{pos, r, mult, req, tire, name}], req = Body realm needed to bear it
var dummies := []       # training dummies in the sect yard
var pickups := []       # chests and herb patches
var npc_spots := {}     # id -> Transform3D
var folk: Array = []      # villagers of the outer lands: {id, xf, look, name, anim}
var spawn_zones := []   # [{pos, r, kinds, max, lv_add, id}]
var trib_mats := []
var macro_tex: NoiseTexture2D
var fire_spots := []

func h(x: float, z: float) -> float: return Terrain.h(x, z)
func at(x: float, z: float, dy := 0.0) -> Vector3: return Vector3(x, Terrain.h(x, z) + dy, z)

func build(progress: Callable) -> void:
	progress.call(0.05, "Raising the mountains")
	Taiji.prewarm(G.path)   # cultivation seal textures, on a worker thread
	await get_tree().process_frame
	var tg := Time.get_ticks_msec()
	Glow.points = []; bare = []; mown = []; blight = Vector3.ZERO
	Isles.clear()
	Terrain.generate()
	print("terrain generated in %d ms" % (Time.get_ticks_msec() - tg))
	Mats.setup_globals()
	macro_tex = NoiseTexture2D.new(); macro_tex.width = 512; macro_tex.height = 512; macro_tex.seamless = true
	var mn := FastNoiseLite.new(); mn.frequency = 0.008; mn.fractal_octaves = 4; macro_tex.noise = mn
	await macro_tex.changed
	progress.call(0.3, "Carving the valley")
	await get_tree().process_frame
	atmo = Atmosphere.new(); add_child(atmo)
	terrain = Terrain.new(); terrain.name = "Terrain"; add_child(terrain)
	var tm := _terrain_mat()
	terrain.build(tm)
	atmo.terrain_mat = tm
	_water()
	_far_mountains()
	progress.call(0.45, "Raising the sect halls")
	await get_tree().process_frame
	_sect()
	await get_tree().process_frame   # a frame between places keeps the loading screen alive on slow phones
	_valley(); _camp(); _shrine(); _summit()
	progress.call(0.5, "Raising the outer sects")
	await get_tree().process_frame
	var to := Time.get_ticks_msec()
	await Outlands.build(self)
	progress.call(0.55, "Carving the great sights")
	await get_tree().process_frame
	await Vistas.build(self)
	if valley_remake: RiverEnds.build(self); Grounds.build(self); LandSites.build(self)
	folk = Outlands.folk_of(self) + Outlands.path_folk(self) + LongWall.folk()
	print("outlands in %d ms" % (Time.get_ticks_msec() - to))
	_mist()
	_snowfall()
	progress.call(0.6, "Growing the forests")
	await get_tree().process_frame
	flora = Flora.new(); flora.name = "Flora"; flora.macro_tex = macro_tex; add_child(flora)
	flora.populate()
	_zones()
	progress.call(0.9, "Lighting the lanterns")
	_more_lights()
	Glow.build(self)
	atmo.apply_gfx()   # view distance reaches the trees and grass placed above
	await get_tree().process_frame
	await _free_herbs()

func _terrain_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/terrain.gdshader")
	var splat_tex := ImageTexture.create_from_image(Terrain.splat)
	m.set_shader_parameter("splat", splat_tex)
	m.set_shader_parameter("map_half", Terrain.HALF + Terrain.RES * 0.5); m.set_shader_parameter("map_size", Terrain.N * Terrain.RES)   # a texel lies round its grid point
	m.set_shader_parameter("macro", macro_tex); m.set_shader_parameter("lands", Domains.tint())
	for pair in [["grass", "leafy_grass"], ["road", "stony_dirt_path"], ["forest", "forest_leaves_02"], ["paved", "monastery_stone_floor"], ["river", "river_small_rocks"], ["rock", "cliff_side"]]:
		var d := "res://assets/textures/%s/%s" % [pair[1], pair[1]]
		m.set_shader_parameter(pair[0] + "_d", load(d + "_diff.jpg"))
	return m

func _water() -> void:
	water_mat = ShaderMaterial.new(); water_mat.shader = load("res://shaders/water.gdshader")
	for k in ["wave_a", "wave_b"]:
		var nt := NoiseTexture2D.new(); nt.width = 128; nt.height = 128; nt.seamless = true
		var n := FastNoiseLite.new(); n.frequency = 0.05 if k == "wave_a" else 0.09; n.fractal_octaves = 2; n.seed = 5 if k == "wave_a" else 9
		n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		nt.noise = n; water_mat.set_shader_parameter(k, nt)
	var pm := PlaneMesh.new(); pm.size = Vector2(Terrain.SIZE, Terrain.SIZE); pm.subdivide_width = 64; pm.subdivide_depth = 64
	var mi := MeshInstance3D.new(); mi.mesh = pm; mi.material_override = water_mat; mi.position = Vector3(0, Terrain.WATER, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _far_mountains() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 99
	var n := FastNoiseLite.new(); n.seed = 4; n.frequency = 0.004; n.fractal_octaves = 5; n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var mat := Mats.pbr("cliff_side", 40.0, Color("8f9a93"))
	var forest := Mats.pbr("forest_leaves_02", 30.0, Color("6f8a6a"))
	for i in 46:
		var a := i * 2.399 + rng.randf_range(-0.2, 0.2)
		var d := rng.randf_range(650.0, 2600.0)
		var r := rng.randf_range(160.0, 420.0) * (0.7 + d / 2600.0)
		var hh := rng.randf_range(260.0, 720.0) * (0.6 + d / 2600.0)
		d = maxf(d, r * 1.2 + Terrain.HALF + 154.0)   # beyond the outer wall
		var g := CylinderMesh.new(); g.top_radius = r * 0.12; g.bottom_radius = r; g.height = hh; g.radial_segments = 40; g.rings = 24
		var arr := g.get_mesh_arrays(); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var p := v[k]; var t := p.y / hh + 0.5
			var w := clampf(1.0 + (n.get_noise_3d(p.x + i * 300.0, p.y, p.z) * 0.9), 0.4, 1.6)
			v[k] = Vector3(p.x * w, p.y + (n.get_noise_2d(p.x + i * 100.0, p.z) * hh * 0.15 if t > 0.9 else 0.0), p.z * w)
		arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = null; arr[Mesh.ARRAY_TANGENT] = null
		var st := SurfaceTool.new(); st.create_from_arrays(arr); st.generate_normals()
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat if i % 3 else forest
		mi.position = Vector3(sin(a) * d, hh * 0.5 - 90.0, cos(a) * d)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

# ───────────── the sect ─────────────
## A place to cultivate, as strong as its step (see Tiers). `look` fits the dais to its place: rim (a material), tex / tint / scale / grime of its top, motif (see the shader), dark, light.
func _array(pos: Vector3, radius: float, step: int, col := Color("73f2c6"), title := "Spirit Array", look := {}) -> void:
	var mult := Tiers.qi_mult(step); var req := Tiers.req(step, false)
	var rim: Material = look.get("rim", Mats.court_floor())
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/array.gdshader")
	m.set_shader_parameter("stone_d", load("res://assets/textures/%s/%s_diff.jpg" % [look.get("tex", "monastery_stone_floor"), look.get("tex", "monastery_stone_floor")]))
	for q: Array in [["tint", "stone_tint"], ["scale", "tex_scale"], ["grime", "grime"], ["motif", "motif"], ["dark", "ink_dark"], ["light", "ink_light"]]:
		if look.has(q[0]): m.set_shader_parameter(q[1], look[q[0]])
	m.set_shader_parameter("glow_col", col)
	var c := CylinderMesh.new(); c.top_radius = radius; c.bottom_radius = radius + 0.3; c.height = 0.5; c.radial_segments = 64
	var mi := MeshInstance3D.new(); mi.mesh = c; mi.position = pos + Vector3(0, 0.1, 0)
	mi.set_surface_override_material(0, rim)
	add_child(mi)
	var top := PlaneMesh.new(); top.size = Vector2(radius * 2, radius * 2)
	var tmi := MeshInstance3D.new(); tmi.mesh = top; tmi.material_override = m; tmi.position = pos + Vector3(0, 0.36, 0)
	add_child(tmi)
	# sloped stone rim so the dais can be walked onto (the player has no step-up)
	var bev := CylinderMesh.new(); bev.top_radius = radius + 0.32; bev.bottom_radius = radius + 1.6; bev.height = 0.34; bev.radial_segments = 48
	var bmi := MeshInstance3D.new(); bmi.mesh = bev; bmi.position = pos + Vector3(0, 0.17, 0); bmi.material_override = rim; add_child(bmi)
	var hull := PackedVector3Array()
	for k in 32:
		var a := k * TAU / 32.0
		hull.append(Vector3(cos(a) * (radius + 1.6), -0.3, sin(a) * (radius + 1.6)))
		hull.append(Vector3(cos(a) * (radius + 1.6), 0.0, sin(a) * (radius + 1.6)))
		hull.append(Vector3(cos(a) * (radius + 0.3), 0.35, sin(a) * (radius + 0.3)))
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := ConvexPolygonShape3D.new(); sh.points = hull
	cs.shape = sh; body.add_child(cs); body.position = pos; add_child(body)
	var l := OmniLight3D.new(); l.light_color = col; l.light_energy = 0.8; l.omni_range = radius * 1.8; l.position = pos + Vector3(0, 1.2, 0); add_child(l)
	arrays.append({pos = pos + Vector3(0, 0.36, 0), r = radius, mult = mult, mat = m, light = l, name = title, req = req, step = step})
	zone_sign(pos + Vector3(0, 4.2, 0), func(): return "%s\nQi cultivation ×%s\n%s" % [title, G.fmt(mult), "open to all" if req <= 0 else "needs " + G.qname(req)], col.lightened(0.3), null, 120.0, radius + 6.0)

## A floating sign over a cultivation or training ground: its name, multiplier and the realm it asks for.
## It hides once you are close (the HUD names the ground you stand in).
func zone_sign(pos: Vector3, text: Callable, col: Color, parent: Node = null, far := 120.0, near := 12.0) -> Label3D:
	var lb := Label3D.new(); lb.text = text.call(); lb.position = pos; lb.visibility_range_begin = near
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.font_size = 64; lb.pixel_size = 0.02; lb.modulate = col
	lb.outline_size = 14; lb.outline_modulate = Color(0, 0, 0, 0.85); lb.visibility_range_end = far
	(parent if parent else self).add_child(lb)
	signs.append([lb, text])
	return lb
func refresh_signs() -> void:
	signs = signs.filter(func(sg): return is_instance_valid(sg[0]))
	for sg in signs: sg[0].text = sg[1].call()

## Ornamental trees inside the compound, each in a stone planter (planted by Flora).
const SECT_BLOSSOMS := [Vector2(-18, -160), Vector2(18, -160), Vector2(-56, -185), Vector2(52, -180), Vector2(-20, -232), Vector2(20, -232)]
const SECT_PINES := [Vector2(-58, -122), Vector2(58, -122), Vector2(-62, -228), Vector2(62, -228)]

func _sect() -> void:
	var b: Builder = AzureSect.new(self, "Sect") if sect_remake else Builder.new(self, "Sect")
	var top := at(0, Terrain.STAIR_TOP.y)
	# great stairway
	var bot := at(0, Terrain.STAIR_BOT.y + 2.0)
	var run := bot.z - top.z; var rise := top.y - bot.y
	var n := int(rise / 0.22)
	var stone := Mats.stone()
	for i in n:
		var t := float(i) / n
		var p := Vector3(0, lerpf(bot.y, top.y, t), lerpf(bot.z, top.z, t))
		# tread top sits at p.y + 0.15; the block reaches well down so the lowered terrain never shows
		b.box(Vector3(10.6, 1.8, run / n + 0.02), p - Vector3(0, 0.75, 0), stone, 0, false)
		if i % 8 == 0:
			for sx: float in [-1.0, 1.0]: b.box(Vector3(0.6, 1.3, 0.6), p + Vector3(sx * 5.4, 0.45, 0), stone, 0, true)
	# one smooth walking ramp through the tread tops (the steps themselves have no collision)
	var along := Vector3(0, rise, -run).normalized()
	var up_n := Vector3.RIGHT.cross(along)
	# extended 3 m downhill so its lower end slides under the ground instead of forming a ledge
	var ramp := BoxShape3D.new(); ramp.size = Vector3(10.6, 0.5, Vector2(run, rise).length() + 3.0)
	var mid := (bot + top) * 0.5 + Vector3(0, 0.15 - 0.03, 0) - along * 1.5
	b.shapes.append([ramp, Transform3D(Basis(Vector3.RIGHT, up_n, -along), mid - up_n * 0.25)])
	var ang := atan2(rise, run)
	for sx: float in [-1.0, 1.0]:
		var bm := BoxMesh.new(); bm.size = Vector3(0.45, 2.0, Vector2(run, rise).length())
		var bxf := Transform3D(Basis(Vector3.RIGHT, ang), Vector3(sx * 5.4, (bot.y + top.y) * 0.5 - 0.25, (bot.z + top.z) * 0.5))
		b.mesh(bm, stone, bxf)
		var bs := BoxShape3D.new(); bs.size = Vector3(0.45, 3.0, Vector2(run, rise).length()); b.shapes.append([bs, bxf])
	b.paifang(at(0, Terrain.STAIR_BOT.y + 4.0), 0.0, 13.0, 8.5)
	for sx: float in [-1.0, 1.0]: b.beacon(at(sx * 10.0, Terrain.STAIR_BOT.y + 6.0), Color("ffc060"))   # the sect gate fires
	b.paifang(top + Vector3(0, 0, -3), 0.0, 12.0, 8.0)
	var cy := Terrain.SECT_H
	_sect_floor(b, cy)
	_sect_wall(b, cy)
	# processional walkway from the gate to the main hall, broken by the spirit array
	for seg: Vector2 in [Vector2(-101.5, -131.5), Vector2(-148.5, -191.5)]:
		var len := seg.x - seg.y
		b.box(Vector3(8.0, 0.3, len), Vector3(0, cy + 0.1, (seg.x + seg.y) * 0.5), Mats.stone(), 0, true)
		for sx: float in [-1.0, 1.0]: b.box(Vector3(0.35, 0.4, len), Vector3(sx * 4.1, cy + 0.1, (seg.x + seg.y) * 0.5), Mats.wall_stone(), 0, false)
	b.box(Vector3(15.0, 0.3, 4.6), Vector3(0, cy, -100.4), Mats.stone(), 0, true)   # gate threshold, flush with the floor
	for z in range(-104, -192, -12):
		if z < -128 and z > -152: continue
		for sx: float in [-1.0, 1.0]: b.lantern_post(Vector3(sx * 6.0, cy + 0.15, z))
	# bell tower (east) and drum tower (west) inside the gate
	for sx: float in [-1.0, 1.0]:
		var tp := Vector3(sx * 30.0, cy, -112.0)
		b.box(Vector3(7.0, 3.0, 7.0), tp + Vector3(0, 1.4, 0), Mats.wall_stone())
		b.steps(tp + Vector3(0, 0.15, 3.5), 0.0, 3.0, 2.75, 4.2)
		b.pavilion(tp + Vector3(0, 2.5, 0), 2.8, 3.0)      # its platform tops out flush with the tower (cy + 2.9)
		if sx > 0.0:
			b.cyl(0.75, 1.0, 1.7, tp + Vector3(0, 4.75, 0), Mats.bronze(), 16, false)       # bell
			b.cyl(0.08, 0.08, 0.6, tp + Vector3(0, 5.75, 0), Mats.bronze(), 6, false)
		else:
			var drum := CylinderMesh.new(); drum.top_radius = 1.0; drum.bottom_radius = 1.0; drum.height = 1.2; drum.radial_segments = 16
			b.mesh(drum, Mats.lacquer(), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), tp + Vector3(0, 4.25, 0)))
			for dx: float in [-1.1, 1.1]: b.box(Vector3(0.2, 1.0, 1.4), tp + Vector3(dx, 3.4, 0), Mats.dark_wood(), 0, false)
	# great incense burner on the axis before the main hall
	var ip := Vector3(0, cy + 0.25, -168.0)
	b.cyl(2.2, 2.4, 0.5, ip + Vector3(0, 0.25, 0), Mats.stone(), 16, true)
	if b is AzureSect:
		b.great_censer(ip + Vector3.UP * 0.5)
	else:
		b.cyl(1.3, 1.0, 1.4, ip + Vector3(0, 1.2, 0), Mats.bronze(), 16, true)
		b.cyl(1.45, 1.4, 0.18, ip + Vector3(0, 1.95, 0), Mats.bronze(), 16, false)
		for k in 3:
			var a := k * TAU / 3.0 + 0.3
			b.cyl(0.16, 0.12, 0.8, ip + Vector3(sin(a) * 0.85, 0.75, cos(a) * 0.85), Mats.bronze(), 8, false)
		b.cyl(0.9, 1.2, 1.1, ip + Vector3(0, 2.6, 0), Mats.bronze(), 8, false)
		b.roof(ip + Vector3(0, 3.2, 0), 0.0, 1.3, 1.3, 0.8, 0.05, false)
		_smoke(ip + Vector3(0, 2.2, 0))
	fire_spots.append(ip + Vector3(0, 2.0, 0))
	for p: Vector2 in SECT_BLOSSOMS + SECT_PINES:
		b.box(Vector3(3.2, 0.7, 3.2), Vector3(p.x, cy + 0.2, p.y), Mats.wall_stone())
		b.box(Vector3(2.6, 0.1, 2.6), Vector3(p.x, cy + 0.55, p.y), Mats.pbr("stony_dirt_path", 2.0, Color("6a5a48")), 0, false)
	# disciples' dormitories along the east and west walls
	b.hall(Vector3(-80, cy, -148), PI * 0.5, 10.0, 5.0, 4.5, 1)
	b.hall(Vector3(80, cy, -148), -PI * 0.5, 10.0, 5.0, 4.5, 1)
	# main hall, alchemy hall, scripture tower, pagoda, pond pavilion
	b.hall(Vector3(0, cy, -205), 0.0, 15.0, 10.0, 6.5, 2)
	b.hall(Vector3(-48, cy, -158), PI * 0.5, 9.0, 7.0, 5.0, 1)
	b.hall(Vector3(48, cy, -158), -PI * 0.5, 8.0, 7.0, 5.5, 2)
	b.hall(Vector3(-36, cy, -236), 0.0, 7.0, 5.0, 4.0, 1)
	b.hall(Vector3(36, cy, -236), 0.0, 7.0, 5.0, 4.0, 1)
	b.pagoda(Vector3(-76, cy, -205), 7, 5.0)
	b.pavilion(Vector3(68, cy, -200), 3.6)
	if b is AzureSect: b.courts()
	b.commit()
	# pond by the pavilion
	var pond := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 14); pond.mesh = pm; pond.material_override = water_mat
	pond.position = Vector3(70, cy + 0.55, -184); add_child(pond)   # a raised stone basin standing on the paving
	var rim := Builder.new(self, "Pond")
	rim.box(Vector3(20, 0.3, 14), Vector3(70, cy + 0.2, -184), Mats.wall_stone(), 0, false)
	for k in 4:
		var sx: int = [1, -1, 0, 0][k]; var sz: int = [0, 0, 1, -1][k]
		rim.box(Vector3(0.8 if sx else 20.8, 0.9, 0.8 if sz else 14.8), Vector3(70 + sx * 10.4, cy + 0.45, -184 + sz * 7.4), Mats.wall_stone(), 0, true)
	rim.commit()
	# alchemy cauldron
	var cb := Builder.new(self, "Cauldron")
	var cp := Vector3(-36, cy + 0.15, -158)
	cb.cyl(1.5, 1.1, 1.8, cp + Vector3(0, 1.25, 0), Mats.bronze(), 24)
	cb.cyl(1.65, 1.6, 0.2, cp + Vector3(0, 2.15, 0), Mats.bronze(), 24, false)
	for k in 3:
		var a := k * TAU / 3.0
		cb.cyl(0.18, 0.12, 1.0, cp + Vector3(sin(a) * 1.0, 0.45, cos(a) * 1.0), Mats.bronze(), 8, false)
	for sx: float in [-1.0, 1.0]: cb.box(Vector3(0.18, 0.7, 0.6), cp + Vector3(sx * 1.6, 2.45, 0), Mats.bronze(), 0, false)
	cb.light(cp + Vector3(0, 0.6, 0), Color("ff7a2a"), 2.5, 7.0)
	cb.commit()
	fire_spots.append(cp + Vector3(0, 0.4, 0))
	_smoke(cp + Vector3(0, 2.3, 0))
	# meditation arrays: sect array doubles refinement; a small one at the summit
	_array(Vector3(0, cy + 0.15, -140), 7.0, 0, Color("73f2c6"), "Sect Spirit Array")
	# training yard: dummies to strike while refining the body
	_train_ring(Vector3(24, cy + 0.15, -122), 6.0, Color("ffb070"), "Sect Training Yard", 0, false, not valley_remake)
	for i in 3: _dummy(Vector3(20 + i * 4.0, cy + 0.15, -125 + (i % 2) * 2.0), PI * 0.5 * (i - 1) * 0.3)
	npc_spots.elder = Transform3D(Basis(Vector3.UP, 0.0), Vector3(1.9, cy + 1.3, -194.2))   # on the main hall platform (top cy + 1.29), between the front columns
	npc_spots.alchemist = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-32.5, cy + 0.15, -155))
	npc_spots.herbmaster = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-32.5, cy + 0.15, -147))
	npc_spots.archivist = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(40.2, cy + 1.3, -156.0))   # on the scripture hall platform, between the front columns
	npc_spots.gate = Transform3D(Basis(Vector3.UP, PI), Vector3(4.85 if sect_remake else 4.0, cy + 0.15, -106))
	for i in 4:
		npc_spots["disciple%d" % i] = Transform3D(Basis(Vector3.UP, PI * (0.15 + 0.3 * i)), Vector3(-26 + (i % 2) * 6, cy + 0.15, -118 - (i / 2) * 6))

## One continuous paved floor over the whole compound (top at cy + 0.15), reaching just under the wall.
## Elliptic polar grid so lanterns still have vertices to light (vertex shading).
func _sect_floor(b: Builder, cy: float) -> void:
	var rings := 30; var segs := 96
	var r := Terrain.SECT_R - Terrain.SECT_WALL_IN + Vector2(0.8, 0.8)
	var y := cy + 0.15
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	v.append(Vector3(Terrain.SECT.x, y, Terrain.SECT.y)); nn.append(Vector3.UP); uv.append(Vector2(Terrain.SECT.x, Terrain.SECT.y) / 3.0)
	for i in range(1, rings + 1):
		var k := float(i) / rings
		for j in segs:
			var a := j * TAU / segs
			var p := Vector3(Terrain.SECT.x + cos(a) * r.x * k, y, Terrain.SECT.y + sin(a) * r.y * k)
			v.append(p); nn.append(Vector3.UP); uv.append(Vector2(p.x, p.z) / 3.0)
	for j in segs: idx.append_array([0, 1 + (j + 1) % segs, 1 + j])
	for i in range(1, rings):
		var o0 := 1 + (i - 1) * segs; var o1 := 1 + i * segs
		for j in segs:
			var j1 := (j + 1) % segs
			idx.append_array([o0 + j, o0 + j1, o1 + j, o0 + j1, o1 + j1, o1 + j])
	# a skirt down the outer edge
	var o := v.size(); var outer := 1 + (rings - 1) * segs
	for j in segs:
		var p := v[outer + j]; v.append(p - Vector3(0, 0.6, 0)); nn.append((p - Vector3(Terrain.SECT.x, y, Terrain.SECT.y)).normalized()); uv.append(uv[outer + j] + Vector2(0, 0.2))
	for j in segs:
		var j1 := (j + 1) % segs
		idx.append_array([outer + j, o + j, outer + j1, outer + j1, o + j, o + j1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx
	var floor_mat := Mats.court_floor()
	if sect_remake:
		# The polar grid winds downward. Face the weathered surface upward while
		# preserving the original double-sided collision faces below.
		var top_indices := idx.duplicate()
		top_indices.reverse()
		arr[Mesh.ARRAY_INDEX] = top_indices
		floor_mat = Mats.pbr("leafy_grass", 6.0, Color("5c694f"), -1.0, "azure", false, .82)
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	b.mesh(am, floor_mat, Transform3D.IDENTITY)
	var faces := PackedVector3Array()
	for t in range(0, idx.size() - segs * 6, 3):    # walkable top only (not the skirt)
		faces.append(v[idx[t]]); faces.append(v[idx[t + 1]]); faces.append(v[idx[t + 2]])
	var sh := ConcavePolygonShape3D.new(); sh.set_faces(faces); sh.backface_collision = true
	b.shapes.append([sh, Transform3D.IDENTITY])

## The compound wall: all the way round the plateau, open only at the gate where the stairway arrives.
func _sect_wall(b: Builder, cy: float) -> void:
	var r := Terrain.SECT_R - Terrain.SECT_WALL_IN
	var gap := asin(7.5 / r.x)
	var a0 := PI * 0.5 + gap; var a1 := PI * 0.5 - gap + TAU
	var n := 56
	var pts := []
	for i in n + 1:
		var p := Terrain.sect_wall_point(lerpf(a0, a1, float(i) / n))
		pts.append(Vector3(p.x, cy + 0.15, p.y))
	for i in n:
		b.wall(pts[i], pts[i + 1], 4.2)
	for i in n + 1:   # piers hide the joints between straight runs
		var big := i == 0 or i == n
		var sz := 1.6 if big else 1.0
		b.box(Vector3(sz, 5.0 if big else 4.4, sz), pts[i] + Vector3(0, (2.5 if big else 2.2) - 0.4, 0), Mats.wall_stone())
		if big: b.box(Vector3(2.0, 0.3, 2.0), pts[i] + Vector3(0, 4.75, 0), Mats.stone(), 0, false)
	# corner watchtowers on the diagonals
	for a: float in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var p := Terrain.sect_wall_point(a)
		var tp := Vector3(p.x, cy + 0.15, p.y)
		var yaw := atan2(p.x - Terrain.SECT.x, p.y - Terrain.SECT.y)
		b.box(Vector3(6.0, 6.0, 6.0), tp + Vector3(0, 2.6, 0), Mats.wall_stone(), yaw)
		b.box(Vector3(6.6, 0.3, 6.6), tp + Vector3(0, 5.7, 0), Mats.stone(), yaw, false)
		for k in 4:
			var c := Basis(Vector3.UP, yaw) * Vector3([-2.6, 2.6, 2.6, -2.6][k], 0, [-2.6, -2.6, 2.6, 2.6][k])
			b.cyl(0.18, 0.2, 2.8, tp + c + Vector3(0, 7.2, 0), Mats.lacquer(), 8, false)
		b.roof(tp + Vector3(0, 8.6, 0), yaw, 3.8, 3.8, 1.8, 0.3, false)
		b.light(tp + Vector3(0, 7.0, 0), Color("ffb85c"), 1.2, 10.0)

func _smoke(p: Vector3) -> void:
	var pr := GPUParticles3D.new(); pr.amount = 40; pr.lifetime = 5.0; pr.position = p
	var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 12.0; m.initial_velocity_min = 0.6; m.initial_velocity_max = 1.2
	m.gravity = Vector3(0.25, 0.15, 0); m.scale_min = 1.0; m.scale_max = 2.5; m.damping_min = 0.1; m.damping_max = 0.3
	var curve := Curve.new(); curve.add_point(Vector2(0, 0.3)); curve.add_point(Vector2(1, 1.0)); var ct := CurveTexture.new(); ct.curve = curve; m.scale_curve = ct
	var grad := Gradient.new(); grad.set_color(0, Color(0.9, 0.88, 0.84, 0.0)); grad.add_point(0.15, Color(0.9, 0.88, 0.84, 0.35)); grad.set_color(grad.get_point_count() - 1, Color(0.85, 0.85, 0.85, 0.0))
	var gt := GradientTexture1D.new(); gt.gradient = grad; m.color_ramp = gt
	pr.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var sm := StandardMaterial3D.new(); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo = true; sm.albedo_texture = _soft_tex()
	q.material = sm; pr.draw_pass_1 = q
	add_child(pr)

static var _soft: Texture2D
static func _soft_tex() -> Texture2D:
	if _soft: return _soft
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 64; t.height = 64
	_soft = t
	return t

# ───────────── valley: bridge and tea house ─────────────
func _valley() -> void:
	var b := Builder.new(self, "Valley")
	var rz := Terrain.river_z(0.0)
	var a := at(0, rz - 17.0); var c := at(0, rz + 17.0)
	b.bridge(a + Vector3(0, -0.2, 0), c + Vector3(0, -0.2, 0), 5.5, 3.5)
	if valley_remake:
		for q: Array in Roads.BRIDGES: b.bridge(at(q[0], q[1]) + Vector3(0, -0.2, 0), at(q[2], q[3]) + Vector3(0, -0.2, 0), 5.5, 3.5)
		b.commit(); InnerValley.tea_house(self); return
	# the tea house stands on a slope: a stone plinth from below the lowest ground up to a level floor above the highest
	var lo := 1e9; var hi := -1e9
	for ix in 5:
		for iz in 5:
			var gy := h(30.0 - 7.6 + ix * 3.8, 75.0 - 6.1 + iz * 3.05)
			lo = minf(lo, gy); hi = maxf(hi, gy)
	var floor_y := hi + 0.35
	b.platform(Vector3(30, lo - 0.1, 75), 0.0, 7.6, 6.1, floor_y - lo + 0.1 + 0.6 - 0.25, Mats.wall_stone())
	var th := Vector3(30, floor_y - 0.3, 75)
	b.platform(th, 0.0, 7.0, 5.5, 0.9, Mats.dark_wood())
	var gf := h(30.0, 75.0 + 6.4)   # ground in front of the entrance (south side)
	if floor_y - gf > 0.25: b.steps(Vector3(30, gf - 0.05, 75.0 + 6.1), 0.0, 3.0, floor_y - gf + 0.05, (floor_y - gf) * 1.7)
	for i in 3:
		for j in 2:
			b.cyl(0.18, 0.2, 3.6, th + Vector3(-5.5 + i * 5.5, 2.1, -4.0 + j * 8.0), Mats.lacquer(), 10)
	b.roof(th + Vector3(0, 4.1, 0), 0.0, 8.0, 6.5, 2.6, 0.55)
	b.lantern_hang(th + Vector3(-4, 3.0, 4.4)); b.lantern_hang(th + Vector3(4, 3.0, 4.4))
	# signpost at the crossroads
	b.cyl(0.12, 0.14, 2.6, at(6, 66, 1.3), Mats.dark_wood(), 8)
	for k in 3:
		b.box(Vector3(1.6, 0.3, 0.06), at(6, 66, 2.2 - k * 0.42), Mats.plain(Color("c9b48a"), 0.8), [0.4, -0.9, 2.2][k], false)
	b.commit()
	var props := Flora.new(); add_child(props)
	var table: Mesh = props.meshes_of("chinese_tea_table")[0]; var stool: Mesh = props.meshes_of("chinese_stool")[0]
	for i in 3:
		var p := th + Vector3(-4.0 + i * 4.0, 0.3, 0.5)
		var mi := MeshInstance3D.new(); mi.mesh = table; mi.position = p; add_child(mi)
		for s: float in [-1.0, 1.0]:
			var si := MeshInstance3D.new(); si.mesh = stool; si.position = p + Vector3(s * 1.0, 0, 0); add_child(si)
	npc_spots.keeper = Transform3D(Basis(Vector3.UP, PI), th + Vector3(0, 0.3, -2.5))

# ───────────── Black Ridge bandit camp ─────────────
func _camp() -> void:
	var b := Builder.new(self, "Camp")
	var c := at(Terrain.CAMP.x, Terrain.CAMP.y)
	var log := Mats.pbr("wood_floor_worn", 1.5, Color("5a4434"))
	for k in 58:
		var a := k * TAU / 58.0
		if a > 0.9 and a < 1.75: continue   # gate faces east toward the road
		var p := Vector3(c.x + cos(a) * 27.0, 0, c.z + sin(a) * 27.0); p.y = h(p.x, p.z)
		b.cyl(0.22, 0.26, 4.2, p + Vector3(0, 1.6, 0), log, 7)
		b.cyl(0.0, 0.22, 0.6, p + Vector3(0, 4.0, 0), log, 7, false)
	var tent := Mats.cloth(Color("8d7a5c"), "tent")
	for k in 5:
		var a := 0.4 + k * 1.15
		var p := Vector3(c.x + cos(a) * 15.0, 0, c.z + sin(a) * 15.0); p.y = h(p.x, p.z)
		var yaw := -a + PI * 0.5
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(5.0, 0.06, 3.0), p + Basis(Vector3.UP, yaw) * Vector3(0, 1.1, s * 1.05), tent, yaw, false, s * 0.78)
		b.box(Vector3(0.12, 2.3, 0.12), p + Basis(Vector3.UP, yaw) * Vector3(2.4, 1.15, 0), log, yaw, true)
		b.box(Vector3(0.12, 2.3, 0.12), p + Basis(Vector3.UP, yaw) * Vector3(-2.4, 1.15, 0), log, yaw, true)
		var col := BoxShape3D.new(); col.size = Vector3(5, 2.0, 3.4)
		b.shapes.append([col, Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, 1.0, 0))])
	# watchtower
	var wt := Vector3(c.x - 14, 0, c.z - 16); wt.y = h(wt.x, wt.z)
	for k in 4:
		b.cyl(0.18, 0.2, 7.5, wt + Vector3((k % 2) * 3.0 - 1.5, 3.75, (k / 2) * 3.0 - 1.5), log, 7)
	b.box(Vector3(4.0, 0.25, 4.0), wt + Vector3(0, 6.0, 0), log, 0.0, true)
	b.roof(wt + Vector3(0, 7.6, 0), 0.0, 2.8, 2.8, 1.2, 0.1, false)
	b.light(c + Vector3(0, 1.0, 0), Color("ff8a3a"), 3.0, 14.0)
	b.brazier(wt + Vector3(0, 6.12, 0), Color("ff7a30"))   # a watch fire on the tower
	b.commit()
	var props := Flora.new(); add_child(props)
	var pit: Mesh = props.meshes_of("stone_fire_pit")[0]
	var mi := MeshInstance3D.new(); mi.mesh = pit; mi.position = c; mi.scale = Vector3.ONE * 1.4; add_child(mi)
	fire_spots.append(c + Vector3(0, 0.3, 0))
	_smoke(c + Vector3(0, 1.5, 0))
	var barrels := props.meshes_of("wooden_barrels_01"); var crates := props.meshes_of("wooden_crate_01")
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for k in 14:
		var a := rng.randf() * TAU; var r := rng.randf_range(6.0, 22.0)
		var p := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r); p.y = h(p.x, p.z)
		var m: Mesh = (barrels + crates)[rng.randi() % (barrels.size() + crates.size())]
		var pm := MeshInstance3D.new(); pm.mesh = m; pm.position = p; pm.rotation.y = rng.randf() * TAU; add_child(pm)

# ───────────── Sunken Shrine ─────────────
## Braziers and beacons at the valley's other lived-in places: the tea house crossroads, the guard post,
## the shrine (ghost fire) and the summit (blood fire).
func _more_lights() -> void:
	var b := Builder.new(self, "Lights")
	if not valley_remake: b.brazier(at(9.0, 64.0)); b.brazier(at(3.0, 68.5))
	for sx: float in [-1.0, 1.0]: b.brazier(at(18.0 + sx * 6.0, 42.0))
	b.beacon(at(26.0, 30.0), Color("ffb060"))
	var sh := Terrain.SHRINE
	for k in (0 if valley_remake else 4):
		var a := k * TAU / 4.0 + 0.4
		b.brazier(at(sh.x + cos(a) * 18.0, sh.y + sin(a) * 18.0), Color("b070ff"))
	var su := Terrain.SUMMIT
	for k in (0 if valley_remake else 8):
		var a := k * TAU / 8.0 + 0.2
		var p := Vector3(su.x + cos(a) * 30.0, Terrain.SUMMIT_H, su.y + sin(a) * 30.0)
		b.brazier(p, Color("ff3020"))
	b.commit(false)

func _shrine() -> void:
	if valley_remake: InnerValley.shrine(self); return
	var b := Builder.new(self, "Shrine")
	var c := at(Terrain.SHRINE.x, Terrain.SHRINE.y)
	var st := Mats.pbr("mossy_stone_wall", 2.0, Color("9a948a"))
	b.platform(c + Vector3(0, -0.3, -10), 0.0, 13.0, 9.0, 1.2, st)
	var rng := RandomNumberGenerator.new(); rng.seed = 13
	for i in 5:
		for j in 2:
			var hh := rng.randf_range(1.0, 5.5) if rng.randf() < 0.7 else 5.5
			b.cyl(0.32, 0.36, hh, c + Vector3(-10 + i * 5, 0.6 + hh * 0.5, -16 + j * 12), Mats.pbr("lacquered_cherry_wood", 1.5, Color("4a2a26"), -1.0, "dead"), 12)
	b.roof(c + Vector3(-3, 2.2, -12), 0.5, 7.0, 4.0, 2.0, 0.5, false)   # a collapsed roof slab
	b.box(Vector3(3.0, 1.2, 3.0), c + Vector3(0, 0.9, 2.0), st, 0.0, true)
	b.box(Vector3(2.0, 0.6, 2.0), c + Vector3(0, 1.8, 2.0), st, 0.785, false)
	b.sphere(0.5, c + Vector3(0, 2.6, 2.0), Mats.glow(Color("ff2a3a"), 5.0, 1.0, false))
	b.light(c + Vector3(0, 3.0, 2.0), Color("ff3030"), 3.5, 18.0)
	for k in 6:
		var a := k * TAU / 6.0
		b.box(Vector3(0.6, rng.randf_range(1.5, 3.0), 0.6), c + Vector3(cos(a) * 9.0, 1.0, 2.0 + sin(a) * 9.0), st, a, true, rng.randf_range(-0.2, 0.2))
	b.commit()
	var props := Flora.new(); add_child(props)
	var dead := props.meshes_of("dead_tree_trunk")
	for k in 7:
		var a := rng.randf() * TAU; var r := rng.randf_range(16.0, 30.0)
		var p := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r); p.y = h(p.x, p.z) - 0.3
		props.rock(dead, p, rng.randf_range(1.0, 1.6), true)
	# demonic miasma
	var fv := FogVolume.new(); fv.size = Vector3(70, 14, 70); fv.position = c + Vector3(0, 4, 0)
	var fm := FogMaterial.new(); fm.density = 0.06; fm.albedo = Color("7a1a22"); fm.emission = Color("2a0408"); fm.height_falloff = 0.25; fm.edge_fade = 0.4
	fv.material = fm; add_child(fv)
	var sig := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(16, 16); sig.mesh = pl
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/array.gdshader"); sm.set_shader_parameter("glow_col", Color("ff2a3a")); sm.set_shader_parameter("active", 0.6)
	sm.set_shader_parameter("stone_d", load("res://assets/textures/mossy_stone_wall/mossy_stone_wall_diff.jpg")); sm.set_shader_parameter("stone_n", load("res://assets/textures/mossy_stone_wall/mossy_stone_wall_nor.jpg"))
	sig.material_override = sm; sig.position = c + Vector3(0, 0.12, 2.0); add_child(sig)

# ───────────── Summit of Severed Clouds ─────────────
func _summit() -> void:
	if valley_remake:
		InnerValley.summit(self)
		_array(at(Terrain.SUMMIT.x, Terrain.SUMMIT.y) + Vector3(0, 0.05, -4), 5.0, 3, Color("ffd35a"), "Summit Golden Array")
		return
	var b := Builder.new(self, "Summit")
	var c := at(Terrain.SUMMIT.x, Terrain.SUMMIT.y)
	var st := Mats.pbr("monastery_stone_floor", 3.0, Color("b9b3a7"))
	b.box(Vector3(56, 1.2, 56), c + Vector3(0, -0.5, 0), st, 0.785, true)
	for k in 12:
		if k == 9: continue   # this one stood right inside the gate (bug 20261223-005038)
		var a := k * TAU / 12.0
		var p := c + Vector3(cos(a) * 25.0, 0, sin(a) * 25.0)
		var hh := 6.5 if k % 3 else 9.0
		b.box(Vector3(1.4, hh, 1.4), p + Vector3(0, hh * 0.5, 0), Mats.wall_stone(), a, true)
		b.box(Vector3(1.8, 0.4, 1.8), p + Vector3(0, hh + 0.2, 0), st, a, false)
	b.paifang(c + Vector3(-2.0, 0.1, -27.0), 0.15, 9.0, 7.0)
	# offering altar: a stone plinth with a three-legged bronze ding and its two ear handles
	b.box(Vector3(4.0, 1.4, 4.0), c + Vector3(0, 0.6, 12), st, 0.0, true)
	var dp := c + Vector3(0, 1.3, 12)
	for k in 3:
		var a := k * TAU / 3.0
		b.cyl(0.12, 0.16, 0.6, dp + Vector3(cos(a) * 0.65, 0.3, sin(a) * 0.65), Mats.bronze(), 8, false)
	b.cyl(1.05, 0.8, 1.0, dp + Vector3(0, 1.05, 0), Mats.bronze(), 16, false)
	b.cyl(1.15, 1.1, 0.14, dp + Vector3(0, 1.58, 0), Mats.bronze(), 16, false)
	for sx: float in [-1.0, 1.0]:
		b.box(Vector3(0.12, 0.5, 0.5), dp + Vector3(sx * 0.85, 1.85, 0), Mats.bronze(), 0.0, false)
	_smoke(dp + Vector3(0, 1.7, 0))
	b.commit()
	_array(c + Vector3(0, 0.05, -4), 5.0, 3, Color("ffd35a"), "Summit Golden Array")
	_summit_arena(c, st)

## The Crimson Elder's arena: an outer ring wall, colossal guardian statues at the gate, blood banners,
## a rune circle burning in the floor and four blood-fire beacons.
func _summit_arena(c: Vector3, st: Material) -> void:
	var b := Builder.new(self, "Arena")
	var dark := Mats.plain(Color("2a1a18"), 0.8); var blood := Mats.glow(Color("c01830"), 2.5, 1.0, false)
	var gate_a := atan2(-27.0, -2.0)   # the paifang side
	for i in 32:   # broken ring wall around the summit floor
		var a0 := i * TAU / 32.0; var a1 := (i + 1) * TAU / 32.0
		var mid := (a0 + a1) * 0.5
		if absf(angle_difference(mid, gate_a)) < 0.3 or i % 5 == 3: continue
		var pa := c + Vector3(cos(a0), 0, sin(a0)) * 31.5; var pb := c + Vector3(cos(a1), 0, sin(a1)) * 31.5
		var hh := 3.0 + 1.5 * float((i * 7) % 3)
		b.box(Vector3(pa.distance_to(pb) + 0.3, hh, 1.4), (pa + pb) * 0.5 + Vector3(0, hh * 0.5 - 0.6, 0), Mats.wall_stone(), -mid + PI * 0.5, true)
		b.box(Vector3(pa.distance_to(pb) + 0.5, 0.35, 1.8), (pa + pb) * 0.5 + Vector3(0, hh - 0.4, 0), dark, -mid + PI * 0.5, false)
	b.cyl(32.5, 32.5, 1.0, c + Vector3(0, -0.4, 0), st, 40, true)   # the floor reaches out to the wall
	# two colossal seated guardians flank the gate
	var gdir := Vector3(cos(gate_a), 0, sin(gate_a))
	var side := Vector3(-gdir.z, 0, gdir.x)
	for s: float in [-1.0, 1.0]:
		var gp := c + gdir * 28.0 + side * s * 8.0
		var yaw := -gate_a + PI * 0.5
		b.box(Vector3(5.0, 2.0, 5.0), gp + Vector3(0, 0.5, 0), st, yaw, true)
		b.box(Vector3(3.6, 4.6, 2.6), gp + Vector3(0, 3.8, 0), Mats.wall_stone(), yaw, true)         # robed body
		b.box(Vector3(4.4, 1.4, 3.2), gp + Vector3(0, 2.2, 0.4) , Mats.wall_stone(), yaw, false)      # knees
		b.box(Vector3(1.8, 2.0, 1.8), gp + Vector3(0, 7.1, 0), Mats.wall_stone(), yaw, false)          # head
		b.box(Vector3(2.4, 0.5, 2.4), gp + Vector3(0, 8.3, 0), dark, yaw, false)                       # crown
		b.cyl(0.12, 0.12, 9.0, gp + side * s * 2.6 + Vector3(0, 6.5, 0), dark, 6, false)               # spear
		b.cyl(0.0, 0.35, 1.2, gp + side * s * 2.6 + Vector3(0, 11.6, 0), Mats.bronze(), 6, false)
		b.sphere(0.25, gp + Vector3(0, 7.3, 0) - gdir * 0.95 + side * 0.4, blood); b.sphere(0.25, gp + Vector3(0, 7.3, 0) - gdir * 0.95 - side * 0.4, blood)
	# blood banners on tall poles
	for k in 8:
		var a := k * TAU / 8.0 + 0.2
		if absf(angle_difference(a, gate_a)) < 0.35: continue
		var bp := c + Vector3(cos(a), 0, sin(a)) * 29.0
		b.cyl(0.14, 0.18, 12.0, bp + Vector3(0, 6.0, 0), dark, 6, true)
		b.box(Vector3(1.6, 6.0, 0.06), bp + Vector3(0, 8.0, 0) - Vector3(cos(a), 0, sin(a)) * 0.9, Mats.cloth(Color("7a0c10"), "blood_banner"), -a + PI * 0.5, false)
	# the rune circle burning in the floor around the duelling ground
	for k in 48:
		var a := k * TAU / 48.0
		b.box(Vector3(1.6 if k % 3 else 0.5, 0.04, 0.25), c + Vector3(cos(a), 0, sin(a)) * 19.0 + Vector3(0, 0.12, 0), blood, -a, false)
		if k % 4 == 0: b.box(Vector3(0.5, 0.04, 0.5), c + Vector3(cos(a), 0, sin(a)) * 21.0 + Vector3(0, 0.12, 0), blood, -a + 0.785, false)
	for k in 4:   # blood-fire beacons at the corners
		var a := k * TAU / 4.0 + 0.785
		b.beacon(c + Vector3(cos(a), 0, sin(a)) * 28.5, Color("ff3020"))
	b.commit()

## Stone steps up the Frost Pass stairways (the terrain beneath is the graded walking surface).
func _frost_stairs() -> void:
	if valley_remake: InnerValley.mountain_stairs(self); return
	var b := Builder.new(self, "FrostStairs")
	var st := Mats.pbr("monastery_stone_floor", 2.0, Color("c8ccd0"))
	for rp in Terrain.FROST_RAMPS:
		var a: Vector2 = rp[0]; var e: Vector2 = rp[1]
		var n := int(a.distance_to(e) / 0.9)
		var yaw := atan2(e.x - a.x, e.y - a.y)
		for k in n:
			var q := a.lerp(e, (k + 0.5) / n)
			var hy := lerpf(rp[2], rp[3], (k + 0.5) / n)
			b.box(Vector3(rp[4] * 2.0 - 0.6, 0.32, 0.95), Vector3(q.x, hy - 0.08, q.y), st, yaw, false)
		for sd in [-1.0, 1.0]:   # low balustrade posts every few metres
			var sv: Vector2 = Vector2(cos(-yaw), sin(-yaw)) * float(sd) * float(rp[4])
			for k in range(0, n, 4):
				var q: Vector2 = a.lerp(e, (k + 0.5) / n) + sv
				b.box(Vector3(0.35, 1.0, 0.35), Vector3(q.x, lerpf(rp[2], rp[3], (k + 0.5) / n) + 0.4, q.y), Mats.wall_stone(), yaw, false)
	b.commit()

## Snow drifting down over the Frost Pass and the summit.
func _snowfall() -> void:
	var ps := GPUParticles3D.new(); ps.name = "Snowfall"
	ps.amount = 2500; ps.lifetime = 9.0; ps.preprocess = 9.0
	ps.position = Vector3(62, Terrain.h(62, 300) + 28.0, 300)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(70, 2, 70)
	pm.direction = Vector3(0.2, -1, 0.1); pm.spread = 15.0; pm.initial_velocity_min = 2.0; pm.initial_velocity_max = 3.5
	pm.gravity = Vector3(0, -0.4, 0); pm.turbulence_enabled = true; pm.turbulence_noise_strength = 0.6
	ps.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.95, 0.97, 1.0, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m; ps.draw_pass_1 = q
	ps.visibility_aabb = AABB(Vector3(-75, -60, -75), Vector3(150, 70, 150))
	add_child(ps)

func _mist() -> void:
	# low valley mist along the river and in the forest; drifting cloud around the sect cliffs
	for x in range(-420, 440, 80):
		var fv := FogVolume.new(); fv.size = Vector3(110, 8, 60); fv.position = Vector3(x, 1.5, Terrain.river_z(x))
		var fm := FogMaterial.new(); fm.density = 0.01; fm.albedo = Color("eef2f0"); fm.height_falloff = 0.6; fm.edge_fade = 0.7
		fv.material = fm; add_child(fv)
	var cm := FogMaterial.new(); cm.density = 0.012; cm.albedo = Color("f6f5f1"); cm.edge_fade = 0.8; cm.height_falloff = 0.3
	for k in 10:
		var a := k * TAU / 10.0
		var fv := FogVolume.new(); fv.size = Vector3(70, 22, 50)
		fv.position = Vector3(Terrain.SECT.x + cos(a) * Terrain.SECT_R.x * 1.35, 18.0, Terrain.SECT.y + sin(a) * Terrain.SECT_R.y * 1.35)
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID; fv.material = cm; add_child(fv)

# ───────────── enemy zones ─────────────
## Qi zones and body zones out in the valley. Harder places need a higher realm and pay far more.
func _cultivation_sites() -> void:
	npc_spots.veiled = Transform3D(Basis(Vector3.UP, PI * 0.8), at(188.0, 119.0, 0.05))
	_array(at(234.7, -52.3, -0.1), 5.0, 1, Color("9ff0a8"), "Whispering Pine Glade", Grounds.look("glade"))
	_array(at(194.0, 125.3, -0.1), 5.0, 2, Color("ff6a8a"), "Sunken Ley Font", Grounds.look("font"))
	# the Cloud Sea Terrace floats east of the sect: reach it on the sword
	var tp := Vector3(120, 96, -150)
	if valley_remake: SkyIsle.terrace(self, tp)
	else: _terrace_classic(tp)
	_array(tp + Vector3(0, -0.25, 0), 6.0, 6, Color("bfe8ff"), "Cloud Sea Terrace", Grounds.look("sky"))
	var own := not valley_remake   # the old posts; the remake's places mark their own rings
	_train_ring(at(-28.3, 7.5), 6.0, Color("9fd8ff"), "Cold Torrent Ford", 1, false, own)
	_train_ring(at(94.0, 102.8), 6.0, Color("ff9a5a"), "Ember Spring", 2, true, own)
	_train_ring(at(-223.5, 279.0), 7.0, Color("ff5a2a"), "Scorched Ridge", 4, true, own)
	_train_ring(at(36.0, 278.0), 7.0, Color("dff4ff"), "Frost Pass", 6, false, own)
	if valley_remake: Grounds.open(self); LandSites.open(self)
	_frost_stairs()

func _terrace_classic(tp: Vector3) -> void:
	var b := Builder.new(self, "Terrace")
	var rock := Mats.pbr("cliff_side", 2.0, Color("9a948a"))
	b.cyl(10.5, 10.0, 2.4, tp + Vector3(0, -1.2, 0), Mats.wall_stone(), 20, true)
	b.cyl(10.0, 3.0, 9.0, tp + Vector3(0, -6.9, 0), rock, 14, true)   # solid underneath too
	b.cyl(3.0, 0.4, 6.0, tp + Vector3(0, -14.4, 0), rock, 10, true)
	for k in 8:
		var a := k * TAU / 8.0
		b.box(Vector3(0.9, 3.6, 0.9), tp + Vector3(cos(a) * 9.3, 1.8, sin(a) * 9.3), Mats.wall_stone(), a, true)
		b.box(Vector3(1.2, 0.3, 1.2), tp + Vector3(cos(a) * 9.3, 3.75, sin(a) * 9.3), Mats.gold(), a, false)
	b.commit()

const CHESTS := [
	["tea", Vector2(44, 84), "common"], ["road", Vector2(-62, 70), "common"], ["pines", Vector2(252, -18), "common"],
	["meadow", Vector2(104, 28), "common"], ["ford", Vector2(-40, -24), "common"],
	["camp", Vector2(-218, 96), "rare"], ["shrine", Vector2(214, 162), "rare"], ["south", Vector2(31, 189), "rare"], ["glade", Vector2(240, -60), "rare"],
	["ridge", Vector2(-230, 284), "treasure"], ["frost", Vector2(108, 288), "treasure"], ["summit", Vector2(40, 340), "treasure"],
]
## Treasure chests and herb patches. Chest ids are stable so their refill times survive in the save.
func _pickups() -> void:
	var cy := Terrain.h(0, -140)
	npc_spots.smith = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(32, cy + 0.15, -116))
	var chests := CHESTS + Outlands.chests() + LandSites.chests()
	# waystones at the major places: the sect, the valley crossroads and every settlement
	var ways := [["sect", "Azure Cloud Sect", at(8.5, Terrain.STAIR_BOT.y + 12.0)], ["valley", "Valley Crossroads", at(12.0, 61.0)]]
	for t in Terrain.settlements(): ways.append([t.id, t.n, at(t.pos.x + 2.0, t.pos.y - 9.0)])
	for k in Terrain.PATH_HALLS:
		var hp: Vector2 = Terrain.PATH_HALLS[k].pos
		var hb := Basis(Vector3.UP, atan2(-hp.x, -hp.y))
		ways.append(["hall_" + k, Terrain.PATH_HALLS[k].n, Sects.spot(k, Sects.PLAN[k].way.x, Sects.PLAN[k].way.y) if valley_remake else at(hp.x, hp.y) + hb * Vector3(4.0, 0, 18.0)])
	ways.append_array(LandSites.ways(self))
	for wy in ways:
		var ws := Pickup.new(); add_child(ws); ws.setup_waystone(wy[0], wy[2], wy[1]); pickups.append(ws)
	for c in chests:
		var pk := Pickup.new(); add_child(pk)
		var cp := at(c[1].x, c[1].y, -0.05)
		if c[0] == "summit": cp.y = maxf(cp.y, h(Terrain.SUMMIT.x, Terrain.SUMMIT.y) + 0.1)
		pk.setup_chest(c[0], cp, c[2], randf() * TAU)
		pickups.append(pk)
	var tp := Pickup.new(); add_child(tp)
	tp.setup_chest("terrace", Vector3(120, 96, -150) + Vector3(0, 0, 7.0), "treasure", PI)
	pickups.append(tp)
	# herb patches: [centre, radius, herbs, count, age floor]
	var patches := [
		[Vector2(220, -40), 55.0, ["ginseng", "moonpetal", "starberry", "jadeleaf", "skyreed"], 9, 0],
		[Vector2(70, 60), 40.0, ["ginseng", "stoneroot", "ghostgrass", "lingzhi", "jadeleaf"], 7, 0],
		[Vector2(-120, 90), 40.0, ["stoneroot", "lingzhi", "ghostgrass", "skyreed"], 5, 0],
		[Vector2(-30, 120), 30.0, ["jadeleaf", "skyreed", "moonpetal"], 5, 0],
		[Vector2(200, 140), 28.0, ["ghostgrass", "bloodlotus", "frostlily", "nightbloom"], 6, 1],
		[Vector2(94, 103), 14.0, ["lingzhi", "flameorchid", "embercap"], 4, 1],
		[Vector2(-223, 279), 24.0, ["flameorchid", "bloodlotus", "embercap", "sunpeach"], 5, 2],
		[Vector2(100, 268), 14.0, ["moonpetal", "starberry", "cloudorchid", "frostlily"], 5, 3],
		[Vector2(76, 296), 12.0, ["frostlily", "cloudorchid", "dragonmoss"], 4, 3],
	] + Outlands.herbs() + LandSites.herbs()
	var n := 0
	for pt in patches:
		for i in pt[3]:
			for tries in 30:
				var a := randf() * TAU; var r := randf_range(2.0, pt[1])
				var x: float = pt[0].x + cos(a) * r; var z: float = pt[0].y + sin(a) * r
				if h(x, z) < Terrain.water(x, z) + 0.6 or Terrain.in_sect(x, z, 1.4) or is_bare(x, z) or Terrain.road(x, z) > 0.2: continue
				var hp := Pickup.new(); add_child(hp)
				var kinds: Array = pt[2]
				hp.setup_herb("herb%d" % n, at(x, z, -0.02), kinds[randi() % kinds.size()], pt[4]); hp.set_meta("patch", pt)
				pickups.append(hp); n += 1
				break

## Herbs sprout at random: one that came up inside a wall, or walled in on most sides, comes up elsewhere in its patch.
func _free_herbs() -> void:
	await get_tree().physics_frame; await get_tree().physics_frame   # the new walls are solid from here on
	var space := get_world_3d().direct_space_state; var body := CapsuleShape3D.new(); body.radius = 0.45; body.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = body; q.collision_mask = 1
	var free := func(p: Vector3) -> bool:
		var open := 0
		for i in 12:   # can somebody stand beside it?
			var o := Vector2(p.x, p.z) + Vector2.from_angle(i * TAU / 12.0) * 1.4; q.transform = Transform3D(Basis.IDENTITY, Vector3(o.x, h(o.x, o.y) + 1.1, o.y))   # not on a slope too steep to stand on either
			if Terrain.normal(o.x, o.y).y > 0.85 and space.intersect_shape(q, 1).is_empty(): open += 1
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.1, 0)); return open >= 7 and space.intersect_shape(q, 1).is_empty()
	for hp in pickups:
		if hp.kind != "herb" or not hp.has_meta("patch") or free.call(hp.position): continue
		var pt: Array = hp.get_meta("patch")
		for tries in 150:
			var o: Vector2 = pt[0] + Vector2.from_angle(randf() * TAU) * randf_range(2.0, pt[1] * (1.0 + tries / 100.0)); var p := at(o.x, o.y, -0.02)
			if p.y < Terrain.water(o.x, o.y) + 0.6 or Terrain.in_sect(o.x, o.y, 1.4) or is_bare(o.x, o.y) or Terrain.road(o.x, o.y) > 0.2 or not free.call(p): continue
			hp.position = p; break

func _train_ring(pos: Vector3, r: float, col: Color, title: String, step: int, smoke: bool, posts := true) -> void:
	var mult := Tiers.body_mult(step); var req := Tiers.req(step, true)
	var b := Builder.new(self, title)
	var cap := Mats.glow(col, 2.0)
	for k in (10 if posts else 0):   # without posts, the place marks its own ring (see Grounds)
		var a := k * TAU / 10.0
		var p := Vector3(pos.x + cos(a) * r, 0, pos.z + sin(a) * r)
		# planted in the ground: from below the lowest ground round its foot to 1.3 m above its own ground
		var gy := h(p.x, p.z); var low := gy
		for o: Vector2 in [Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]: low = minf(low, h(p.x + o.x, p.z + o.y))
		var bot := low - 0.4; var top := gy + 1.3
		b.box(Vector3(0.45, top - bot, 0.45), Vector3(p.x, (top + bot) * 0.5, p.z), Mats.wall_stone(), a, false)
		b.box(Vector3(0.3, 0.18, 0.3), Vector3(p.x, top + 0.04, p.z), cap, a, false)
	b.light(pos + Vector3(0, 1.6, 0), col, 0.9, r * 1.8)
	b.commit(false)
	if smoke:
		for k in 2: _smoke(pos + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)))
	train_zones.append({pos = pos, r = r, mult = mult, req = req, tire = Tiers.tire(step), name = title, step = step})
	zone_sign(pos + Vector3(0, 4.2, 0), func(): return "%s\nBody training ×%s\n%s" % [title, G.fmt(mult), "open to all" if req <= 0 else "needs " + G.bname(req)], col.lightened(0.3), null, 120.0, r + 6.0)

func _dummy(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = yaw; add_child(n)
	var wood := Mats.dark_wood()
	for part in [[Vector3(0.22, 1.7, 0.22), Vector3(0, 0.85, 0)], [Vector3(1.1, 0.14, 0.14), Vector3(0, 1.25, 0)], [Vector3(0.36, 0.4, 0.36), Vector3(0, 1.85, 0)], [Vector3(0.5, 0.5, 0.2), Vector3(0, 1.0, 0)]]:
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = part[0]; mi.mesh = bm; mi.position = part[1]; mi.material_override = wood
		n.add_child(mi)
	dummies.append(n)

## A training strike near a dummy makes it rock.
func knock_dummy(from: Vector3) -> void:
	for d: Node3D in dummies:
		if Vector2(d.position.x - from.x, d.position.z - from.z).length() < 2.6:
			var tw := d.create_tween()
			tw.tween_property(d, "rotation:x", 0.2, 0.06)
			tw.tween_property(d, "rotation:x", -0.08, 0.18)
			tw.tween_property(d, "rotation:x", 0.0, 0.3)

func qi_zone_at(p: Vector3) -> Dictionary:
	for a in arrays:
		if Vector2(p.x - a.pos.x, p.z - a.pos.z).length() < a.r and absf(p.y - a.pos.y) < 2.0: return a
	return {name = "", req = 0}

## The body zone the cultivator stands in. Below its realm the place only harms (harm = health lost per second).
func training_at(p: Vector3) -> Dictionary:
	for z in train_zones:
		if Vector2(p.x - z.pos.x, p.z - z.pos.z).length() < z.r and absf(p.y - z.pos.y) < 3.0:
			var under: bool = G.brealm() < z.req
			if z.has("path") and z.path != G.path:
				return {name = z.name + " (%s only)" % G.PATHS[z.path].n, mult = 1.0, tire = 1.0, req = 0, harm = 0.0}
			return {name = z.name, mult = z.mult, tire = z.tire, req = z.req, harm = 0.05 if under else 0.0}
	return {name = "", mult = 1.0, tire = 1.0, req = 0, harm = 0.0}

func _zones() -> void:
	_cultivation_sites()
	_pickups()
	spawn_zones = [
		{id = "camp", lvr = [0, 5], pos = Vector2(Terrain.CAMP.x, Terrain.CAMP.y), r = 24.0, kinds = ["bandit"], max = 8, lv = -2, elite = ["tiger"], boss = true},
		{id = "road", lvr = [1, 4], pos = Vector2(-80, 92), r = 22.0, kinds = ["bandit", "bandit", "rogue"], max = 5, lv = -2, elite = ["rogue", "assassin"]},
		{id = "forest", lvr = [2, 7], pos = Vector2(Terrain.FOREST.x, Terrain.FOREST.y), r = 70.0, kinds = ["fox"], max = 10, lv = -1, elite = ["foxqueen"], boss = true},
		{id = "meadow", lvr = [1, 5], pos = Vector2(80, 40), r = 30.0, kinds = ["fox", "bandit", "rogue"], max = 5, lv = -1, elite = ["banditking"], boss = true},
		{id = "shrine", lvr = [9, 15], pos = Vector2(Terrain.SHRINE.x, Terrain.SHRINE.y), r = 26.0, kinds = ["demon", "blood", "fox"], max = 8, lv = 2, min = 9, elite = ["demonlord"], boss = true},
		{id = "south", lvr = [12, 18], pos = Vector2(15, 190), r = 30.0, kinds = ["demon", "bandit", "fox"], max = 6, lv = 3, min = 9, elite = ["master"], boss = true},
		{id = "post", lvr = [6, 10], pos = Vector2(18, 36), r = 10.0, kinds = ["guard"], max = 4, lv = 4, min = 4},
		{id = "righteous", lvr = [10, 16], pos = Terrain.PATH_HALLS.righteous.pos, r = 22.0, kinds = ["enforcer"], max = 5, lv = 3, min = 9},
		{id = "ridge", lvr = [27, 33], pos = Vector2(-223, 279), r = 30.0, kinds = ["blood", "bandit", "demon"], max = 7, lv = 3, min = 27, elite = ["ember"], boss = true},
		{id = "pass", lvr = [45, 51], pos = Vector2(100, 282), r = 14.0, kinds = ["frostfox", "frostfox", "icewraith"], max = 9, lv = 4, min = 45, elite = ["frost"], boss = true, shelf = true},
		{id = "pass_low", lvr = [42, 47], pos = Vector2(82, 264), r = 10.0, kinds = ["frostfox", "icewraith"], max = 6, lv = 3, min = 45, shelf = true},
		{id = "pass_high", lvr = [49, 54], pos = Vector2(86, 300), r = 9.0, kinds = ["frostfox", "icewraith", "icewraith"], max = 5, lv = 5, min = 45, shelf = true},
	] + Outlands.zones() + LandSites.zones()

## The richest qi zone you can draw on, and the harshest training ground you can bear (Qi Sense). Of equals, the nearest.
func best_qi_zone() -> Dictionary: return _best(arrays, G.realm())
func best_train_zone() -> Dictionary: return _best(train_zones, G.brealm())
func _best(zones: Array, realm: int) -> Dictionary:
	var best := {}; var me: Vector3 = Main.I.player.global_position if Main.I and Main.I.player else Vector3.ZERO
	for z in zones:
		if realm < z.req or (z.has("path") and z.path != G.path): continue
		if best.is_empty() or z.mult > best.mult or (z.mult == best.mult and me.distance_squared_to(z.pos) < me.distance_squared_to(best.pos)): best = z
	return best

var _beacons := []
## Pillars of light over the best zones while Qi Sense is on.
func update_beacons() -> void:
	if _beacons.is_empty():
		for col in [Color("7fffd8"), Color("ffc070")]:
			var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
			cm.top_radius = 1.6; cm.bottom_radius = 2.6; cm.height = 140.0; cm.radial_segments = 12; cm.cap_top = false; cm.cap_bottom = false
			var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.albedo_color = Color(col, 0.22); mat.no_depth_test = false
			mi.mesh = cm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi); _beacons.append(mi)
	var zs := [best_qi_zone(), best_train_zone()]
	for i in 2:
		var z: Dictionary = zs[i]
		_beacons[i].visible = G.sense() and not z.is_empty()
		if _beacons[i].visible: _beacons[i].global_position = z.pos + Vector3(0, 70.0, 0)

func meditation_mult(p: Vector3) -> float:
	var a := qi_zone_at(p)
	if a.name == "" or G.realm() < a.req or (a.has("path") and a.path != G.path): return 1.0
	return a.mult

func set_array_active(p: Vector3, on: bool) -> void:
	for a in arrays:
		var near: bool = on and Vector2(p.x - a.pos.x, p.z - a.pos.z).length() < a.r
		(a.mat as ShaderMaterial).set_shader_parameter("active", 1.0 if near else 0.0)
