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
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(448.0 / maxf(vp.get_visible_rect().size.y, 1.0), 0.25, 1.0)
	vp.mesh_lod_threshold = 28.0
	vp.texture_mipmap_bias = 0.0
	vp.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	vp.use_taa = false
	if _post == null:
		_post = CanvasLayer.new(); _post.layer = 1
		var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_post_mat = ShaderMaterial.new(); _post_mat.shader = load("res://shaders/ps2.gdshader"); r.material = _post_mat
		_post.add_child(r); add_child(_post)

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
