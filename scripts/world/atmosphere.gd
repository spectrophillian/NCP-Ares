class_name Atmosphere
extends Node3D
## Sun, sky, fog and the PS2-style presentation. `storm` (0..1) blends into a tribulation sky; `flash()` for lightning.

var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var storm := 0.0
var storm_target := 0.0
var _flash := 0.0
var fog_base := 0.0034
const FOG := Color("8e968f")
const SUN_COL := Color("e8dcc4")
var _post: CanvasLayer
var _post_mat: ShaderMaterial
var _hurt := 0.0
## Graphics options (set by the HUD's Options → Graphics; see apply_gfx).
static var gfx := {res = "448", upscale = "bilinear", aa = "off", shadows = "high", view = "normal", detail = "ps2", glow = true, retro = true, lighting = "enhanced"}

const SUN_DIR := Vector3(-0.55, -0.42, 0.72)  # direction light travels (from the low western sun)

func _ready() -> void:
	sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader")
	var cn := NoiseTexture2D.new(); cn.width = 128; cn.height = 128; cn.seamless = true
	var nz := FastNoiseLite.new(); nz.frequency = 0.035; nz.fractal_octaves = 3; nz.seed = 21; cn.noise = nz
	sky_mat.set_shader_parameter("clouds", cn)
	var sky := Sky.new(); sky.sky_material = sky_mat; sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env = Environment.new()
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 1.0; env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 1.0; env.tonemap_white = 4.0
	# PS2-era lighting: no screen-space or global illumination, flat fog that closes the view, a little bloom
	env.ssao_enabled = false; env.ssil_enabled = false; env.ssr_enabled = false; env.sdfgi_enabled = false
	env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_strength = 1.0; env.glow_bloom = 0.0; env.glow_hdr_threshold = 1.7
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(0, 0.0); env.set_glow_level(1, 0.6); env.set_glow_level(2, 1.0); env.set_glow_level(3, 0.8); env.set_glow_level(4, 0.6); env.set_glow_level(5, 0.4)
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = FOG; env.fog_density = fog_base; env.fog_aerial_perspective = 0.0; env.fog_sky_affect = 0.55
	env.fog_sun_scatter = 0.05; env.fog_height = 8.0; env.fog_height_density = 0.01
	env.volumetric_fog_enabled = false
	env.adjustment_enabled = true; env.adjustment_saturation = 1.0; env.adjustment_contrast = 1.0; env.adjustment_brightness = 1.0
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.light_color = SUN_COL; sun.light_energy = 1.6; sun.light_angular_distance = 0.6
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0; sun.directional_shadow_split_1 = 0.25
	sun.shadow_blur = 0.0; sun.shadow_normal_bias = 2.0; sun.shadow_bias = 0.08
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, SUN_DIR, Vector3.UP)
	_present()
	get_viewport().size_changed.connect(_present)

## ~448-line 3D image, upscaled with hard edges, run through a 15-bit colour / ordered dither / colour bleed
## filter (shaders/ps2.gdshader). Coarse mesh LODs and soft, unfiltered-looking textures. The HUD draws on its
## own half-resolution canvas above this (see Hud).
func _present() -> void:
	if _post == null:
		_post = CanvasLayer.new(); _post.layer = 1
		var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_post_mat = ShaderMaterial.new(); _post_mat.shader = load("res://shaders/ps2.gdshader"); r.material = _post_mat
		_post.add_child(r); add_child(_post)
	apply_gfx()

## Render resolution, upscaler (bilinear, FSR 1.0, FSR 2.2), anti-aliasing, shadows, view distance,
## model detail, glow and the retro filter. The default is the PS2 look: 448 lines, coarse LODs.
func apply_gfx() -> void:
	var vp := get_viewport()
	var h := maxf(vp.get_visible_rect().size.y, 1.0)
	var lines: float = {"448": 448.0, "720": 720.0, "1080": 1080.0}.get(gfx.res, h)
	lines = minf(lines, h)
	var fsr2: bool = gfx.upscale == "fsr2"
	vp.scaling_3d_mode = {"bilinear": Viewport.SCALING_3D_MODE_BILINEAR, "fsr": Viewport.SCALING_3D_MODE_FSR, "fsr2": Viewport.SCALING_3D_MODE_FSR2}.get(gfx.upscale, Viewport.SCALING_3D_MODE_BILINEAR)
	vp.scaling_3d_scale = clampf(lines / h, 0.25, 1.0)
	vp.fsr_sharpness = 0.4
	vp.mesh_lod_threshold = 28.0 if gfx.detail == "ps2" else (8.0 if gfx.detail == "high" else 1.0)
	vp.texture_mipmap_bias = 0.0 if not fsr2 else log(lines / h) / log(2.0)
	vp.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED if gfx.retro else Viewport.ANISOTROPY_8X
	vp.use_taa = gfx.aa == "taa" and not fsr2      # FSR 2 brings its own temporal AA
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if gfx.aa == "fxaa" else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.msaa_3d = Viewport.MSAA_4X if gfx.aa == "msaa" else Viewport.MSAA_DISABLED
	# shadows
	var sh: String = gfx.shadows
	sun.shadow_enabled = sh != "off"
	sun.directional_shadow_max_distance = {"low": 40.0, "high": 60.0, "ultra": 120.0}.get(sh, 60.0)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if sh == "ultra" else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	RenderingServer.directional_shadow_atlas_set_size({"low": 1024, "high": 2048, "ultra": 4096}.get(sh, 4096), true)
	env.glow_enabled = gfx.glow
	# lighting: "ps2" is flat era lighting; "enhanced" adds contact shadows (SSAO), bounce light (SSIL),
	# sun shafts through volumetric fog and soft shadow edges. Cheap at the 448-line render size.
	var enh: bool = gfx.lighting == "enhanced"
	env.ssao_enabled = enh; env.ssao_radius = 1.4; env.ssao_intensity = 1.6; env.ssao_power = 1.4; env.ssao_light_affect = 0.15
	env.ssil_enabled = enh; env.ssil_radius = 4.0; env.ssil_intensity = 0.7
	env.volumetric_fog_enabled = enh
	env.volumetric_fog_density = 0.0011; env.volumetric_fog_albedo = Color("bfc2bb"); env.volumetric_fog_anisotropy = 0.75
	env.volumetric_fog_length = 64.0; env.volumetric_fog_sky_affect = 0.0; env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	sun.light_volumetric_fog_energy = 1.0
	sun.shadow_blur = 1.2 if enh else 0.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if enh else RenderingServer.SHADOW_QUALITY_HARD)
	env.ambient_light_energy = 0.62 if enh else 0.75   # SSIL brings its own bounce
	# view distance: fog and every object's fade-out range
	var vk: float = {"near": 0.6, "normal": 1.0, "far": 1.6}.get(gfx.view, 1.0)
	fog_base = 0.0034 / vk * (0.8 if gfx.lighting == "enhanced" else 1.0)
	var root := get_parent()
	if root:
		for gi in root.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = gi
			if (g.visibility_range_end <= 0.0 or g.visibility_range_end < 120.0) and not g.has_meta("vis0"): continue   # short ranges are near-detail swaps
			if not g.has_meta("vis0"): g.set_meta("vis0", g.visibility_range_end)
			g.visibility_range_end = float(g.get_meta("vis0")) * vk
	# the PS2 filter: off keeps the colour grade and hurt wash but drops pixelation, dither and scanlines
	if _post_mat:
		_post_mat.set_shader_parameter("lines", lines if gfx.retro else h)
		_post_mat.set_shader_parameter("levels", 32.0 if gfx.retro else 256.0)
		_post_mat.set_shader_parameter("dither", 0.8 if gfx.retro else 0.0)
		_post_mat.set_shader_parameter("scan", 0.05 if gfx.retro else 0.0)
		_post_mat.set_shader_parameter("bleed", 0.4 if gfx.retro else 0.0)
		_post_mat.set_shader_parameter("grain", 0.075 if gfx.retro else 0.03)

func flash(k := 1.0) -> void:
	_flash = maxf(_flash, k)

func _process(dt: float) -> void:
	storm = move_toward(storm, storm_target, dt * 0.45)
	# drain the colour from the screen as the player's health runs low
	var want := 0.0
	var main = get_tree().current_scene   # looked up dynamically so -s tools can build the world without Main
	if main and main.get("player") and main.get("mode") in ["play", "dialog", "pause"]:
		var pl = main.player
		want = 1.0 if pl.state == "dead" else clampf(1.0 - pl.hp / pl.max_hp() / 0.35, 0.0, 1.0)
	_hurt = move_toward(_hurt, want, dt * 2.0)
	if _post_mat: _post_mat.set_shader_parameter("hurt", _hurt)
	_flash = maxf(0.0, _flash - dt * 4.5)
	var s := smoothstep(0.0, 1.0, storm)
	sky_mat.set_shader_parameter("storm", s)
	sky_mat.set_shader_parameter("flash", _flash * 0.6)
	sun.light_energy = lerpf(1.6, 0.3, s) + _flash * 5.0
	sun.light_color = SUN_COL.lerp(Color("b9c6e6"), s).lerp(Color("e6f0ff"), minf(1.0, _flash))
	env.ambient_light_energy = lerpf(0.75, 0.5, s) + _flash * 1.5
	env.fog_light_color = FOG.lerp(Color("343a42"), s)
	env.fog_density = lerpf(fog_base, 0.009, s)
	env.adjustment_saturation = lerpf(1.0, 0.75, s)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx: sfx.storm = s
	get_tree().call_group("weather", "set_storm", s)
