class_name Mats
## Shared materials, cached.

static var _cache := {}

static func tex(path: String) -> Texture2D:
	if not _cache.has(path): _cache[path] = load(path)
	return _cache[path]

## PS2-style world surface from a Poly Haven texture set (albedo only), world-triplanar so procedural meshes
## need no UVs. See shaders/ps2_surface.gdshaderinc for the grime and contact-shadow tricks.
static func pbr(name: String, scale := 1.0, tint := Color.WHITE, _rough := -1.0, key := "", two_sided := false, grime := 0.55) -> ShaderMaterial:
	var k := "pbr:%s:%s:%s:%s:%s:%s" % [name, scale, tint.to_html(), key, two_sided, grime]
	if _cache.has(k): return _cache[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ps2_surface_2s.gdshader" if two_sided else "res://shaders/ps2_surface.gdshader")
	m.set_shader_parameter("albedo_tex", tex("res://assets/textures/%s/%s_diff.jpg" % [name, name]))
	m.set_shader_parameter("tint", tint); m.set_shader_parameter("tex_scale", scale); m.set_shader_parameter("grime", grime)
	_cache[k] = m
	return m

## Global inputs for the world surfaces: the terrain height map and a grime noise texture.
static func setup_globals() -> void:
	var img := Image.create_from_data(Terrain.N, Terrain.N, false, Image.FORMAT_RF, Terrain.heights.to_byte_array())
	RenderingServer.global_shader_parameter_set("ps2_terrain_h", ImageTexture.create_from_image(img))
	var g := Image.create(128, 128, true, Image.FORMAT_RGB8)
	var blot := FastNoiseLite.new(); blot.seed = 3; blot.frequency = 0.06; blot.fractal_octaves = 4
	var st := FastNoiseLite.new(); st.seed = 8; st.frequency = 0.05; st.fractal_octaves = 2
	for y in 128:
		for x in 128:
			var b := clampf(blot.get_noise_2d(x, y) * 0.9 + 0.55, 0.0, 1.0)
			var s := clampf(st.get_noise_2d(x * 4.0, y * 0.25) * 1.1 + 0.6, 0.0, 1.0)   # stretched: vertical streaks
			g.set_pixel(x, y, Color(b, s, 0.0))
	g.generate_mipmaps()
	RenderingServer.global_shader_parameter_set("ps2_grime", ImageTexture.create_from_image(g))

static func plain(c: Color, rough := 0.7, metal := 0.0, key := "") -> StandardMaterial3D:
	var k := "plain:%s:%s:%s:%s" % [c.to_html(), rough, metal, key]
	if _cache.has(k): return _cache[k]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	_cache[k] = m
	return m

static func glow(c: Color, energy := 3.0, alpha := 1.0, additive := true) -> StandardMaterial3D:
	var k := "glow:%s:%s:%s:%s" % [c.to_html(), energy, alpha, additive]
	if _cache.has(k): return _cache[k]
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r, c.g, c.b, alpha); m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = energy
	if alpha < 1.0 or additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if additive: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	_cache[k] = m
	return m

static func lacquer() -> ShaderMaterial:
	return pbr("lacquered_cherry_wood", 1.5, Color("b8402a"), -1.0, "red")
static func dark_wood() -> ShaderMaterial:
	return pbr("wood_floor_worn", 2.0, Color("6a4e3a"))
static func plaster() -> ShaderMaterial:
	return pbr("white_plaster_rough_01", 2.5, Color("efe8da"))
static func stone() -> ShaderMaterial:
	return pbr("monastery_stone_floor", 3.0, Color("d8d2c4"))
## Courtyard paving (the sect floor and the spirit arrays' rims).
static func court_floor() -> ShaderMaterial:
	return pbr("monastery_stone_floor", 3.5, Color("cfc8b8"), -1.0, "court", false, 0.75)
static func wall_stone() -> ShaderMaterial:
	return pbr("mossy_stone_wall", 3.0)
static func roof() -> ShaderMaterial:
	return pbr("grey_roof_tiles", 2.2, Color("6f7a7c"))
static func bronze() -> StandardMaterial3D:
	return plain(Color("8a6a35"), 0.38, 0.9, "bronze")
static func gold() -> StandardMaterial3D:
	return plain(Color("d8a63a"), 0.3, 1.0, "gold")
static func jade() -> StandardMaterial3D:
	return plain(Color("5fbf9a"), 0.15, 0.0, "jade")
static func cloth(c: Color, key := "") -> ShaderMaterial:
	return pbr("rough_linen", 0.35, c, -1.0, "cloth" + key, true, 0.35)
