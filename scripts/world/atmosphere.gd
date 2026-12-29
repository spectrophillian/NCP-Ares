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
var _full: ColorRect          # the filter over the whole window
var _sub: SubViewport         # or: 3D and filter at the picture's own size,
var _shown: TextureRect       # shown here
var _small := false
var _cam_rid := RID()
var _post_mat: ShaderMaterial
var _hurt := 0.0

# ───── day and night: 25 minutes of day, 25 of night, from the play clock (so it saves with the game)
const DAY_LEN := 3000.0
const CLOCK_START := 450.0      # a new game starts mid-morning
var day_k := 1.0                # 1 in daylight, 0 at night
# ───── weather: drifts between states every few minutes
const WEATHER := {
	# odds: clear ~74%, any rain ~23%, fog the rarest (~3%)
	clear = {n = "Clear", cover = 0.45, fog = 0.8, rain = 0.0, dark = 0.0, wet = 0.0, thunder = 0.0, w = 7.0},
	foggy = {n = "Foggy", cover = 0.85, fog = 3.2, rain = 0.0, dark = 0.12, wet = 0.15, thunder = 0.0, w = 0.3},
	rain = {n = "Rain", cover = 0.9, fog = 1.5, rain = 0.35, dark = 0.3, wet = 0.6, thunder = 0.0, w = 1.2},
	downpour = {n = "Heavy rain", cover = 0.95, fog = 2.0, rain = 0.8, dark = 0.5, wet = 1.0, thunder = 0.0, w = 0.6},
	thunder = {n = "Thunderstorm", cover = 0.97, fog = 1.8, rain = 1.0, dark = 0.72, wet = 1.0, thunder = 1.0, w = 0.4},
}
var weather := "clear"
var forced := ""                # a place that commands the sky (the Crimson Elder's arena): held while set
var weather_t := 240.0          # seconds until the weather next turns
var wx := {cover = 0.45, fog = 0.8, rain = 0.0, dark = 0.0, wet = 0.0, thunder = 0.0}   # blended values
var terrain_mat: ShaderMaterial

func clock_phase() -> float:
	return fposmod(G.time + CLOCK_START, DAY_LEN) / DAY_LEN   # 0 sunrise, 0.5 sunset

## "06:00".."05:59": sunrise at 06:00, sunset at 18:00.
func clock_text() -> String:
	var h := fposmod(6.0 + clock_phase() * 24.0, 24.0)
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]

func set_weather(k: String) -> void:
	weather = k; weather_t = randf_range(180.0, 420.0)

func _pick_weather() -> void:
	var tot := 0.0
	for k in WEATHER: tot += WEATHER[k].w
	var r := randf() * tot
	for k in WEATHER:
		r -= WEATHER[k].w
		if r <= 0.0: set_weather(k); return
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
		_post_mat = ShaderMaterial.new(); _post_mat.shader = load("res://shaders/ps2.gdshader")
		_full = ColorRect.new(); _full.material = _post_mat
		# the small view: 3D and filter at the picture's own size, enlarged in one go (see apply_gfx)
		_sub = SubViewport.new(); _sub.gui_disable_input = true; _sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var cl := CanvasLayer.new(); var r := ColorRect.new(); r.material = _post_mat; cl.add_child(r); _sub.add_child(cl); add_child(_sub)
		_shown = TextureRect.new(); _shown.texture = _sub.get_texture(); _shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _shown.stretch_mode = TextureRect.STRETCH_SCALE
		for c: Control in [_full, r, _shown]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_post.add_child(_full); _post.add_child(_shown); add_child(_post)
		RenderingServer.viewport_set_measure_render_time(_sub.get_viewport_rid(), true)
	apply_gfx()

func _exit_tree() -> void:
	get_viewport().disable_3d = false

## The small view has no camera of its own: it looks through whichever camera the game is using.
func _follow_camera() -> void:
	if not _small: return
	var c := get_viewport().get_camera_3d(); var id := c.get_camera_rid() if c else RID()
	if id != _cam_rid: _cam_rid = id; RenderingServer.viewport_attach_camera(_sub.get_viewport_rid(), id)

## GPU time of the last frame, in ms: the 3D picture plus the window it is shown in.
func gpu_ms() -> float:
	return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) + (RenderingServer.viewport_get_measured_render_time_gpu(_sub.get_viewport_rid()) if _small else 0.0)

func cpu_ms() -> float:
	return RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + (RenderingServer.viewport_get_measured_render_time_cpu(_sub.get_viewport_rid()) if _small else 0.0)

## Render resolution, upscaler (bilinear, FSR 1.0, FSR 2.2), anti-aliasing, shadows, view distance,
## model detail, glow and the retro filter. The default is the PS2 look: 448 lines, coarse LODs.
## Phones draw less of what fog and mountains hide anyway: buildings end at 560 m, trees and rocks at two thirds of
## their usual distance. Ground, water, the far mountains and close-up detail keep theirs.
func _phone_range(g: GeometryInstance3D) -> void:
	if g is Label3D: return
	if g.visibility_range_end <= 0.0:
		if (g.global_transform * g.get_aabb()).get_longest_axis_size() < 160.0: g.visibility_range_end = 560.0
	elif g.visibility_range_end >= 600.0 and get_parent().flora and get_parent().flora.is_ancestor_of(g): g.visibility_range_end *= 0.65

## Small things end where they would be a pixel or two (a chest at 200 m), larger ones where the fog has swallowed them.
## Only the ground, the great landmarks and whatever brings a range of its own are left alone.
func _own_range(g: GeometryInstance3D) -> void:
	if g is Label3D or g.visibility_range_end > 0.0: return
	var size := (g.global_transform * g.get_aabb()).get_longest_axis_size()
	if size > 0.01 and size < 60.0: g.visibility_range_end = clampf(size * 180.0, 200.0, 1000.0)

func apply_gfx() -> void:
	var win := get_viewport() as Window
	var h := maxf(win.size.y, 1.0)   # real pixels: the visible rect is in stretched units, 1080 high on every screen, so a 4K window drew 896 lines for "448"
	var lines: float = {"448": 448.0, "720": 720.0, "1080": 1080.0}.get(gfx.res, h)
	lines = minf(lines, h)
	var fsr2: bool = gfx.upscale == "fsr2"
	# The filter snaps the picture to `lines` rows of hard-edged pixels anyway. So draw, grade and filter it at that size and
	# enlarge it once, instead of doing glow, tone mapping, a screen copy and the filter for every pixel of the window.
	_small = gfx.retro and gfx.upscale == "bilinear" and gfx.aa != "fxaa" and lines < h
	win.disable_3d = _small; _full.visible = not _small; _shown.visible = _small
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _small else SubViewport.UPDATE_DISABLED
	var vp: Viewport = win
	if _small:
		vp = _sub; _sub.size = Vector2i(maxi(16, roundi(lines * win.size.x / h)), int(lines))   # a minimised window can be 0 wide
		for k in ["positional_shadow_atlas_size", "positional_shadow_atlas_16_bits", "positional_shadow_atlas_quad_0", "positional_shadow_atlas_quad_1",
			"positional_shadow_atlas_quad_2", "positional_shadow_atlas_quad_3", "use_debanding", "use_occlusion_culling"]: _sub.set(k, win.get(k))
		_cam_rid = RID(); _follow_camera()
	vp.scaling_3d_mode = {"bilinear": Viewport.SCALING_3D_MODE_BILINEAR, "fsr": Viewport.SCALING_3D_MODE_FSR, "fsr2": Viewport.SCALING_3D_MODE_FSR2}.get(gfx.upscale, Viewport.SCALING_3D_MODE_BILINEAR)
	vp.scaling_3d_scale = 1.0 if _small else clampf(lines / h, 0.25, 1.0)
	vp.fsr_sharpness = 0.4
	# meant for a window of 1080 lines. It counts the view's own pixels, so scale it with them: otherwise a 4K screen draws
	# about twice the triangles for the same 448-line picture
	vp.mesh_lod_threshold = (28.0 if gfx.detail == "ps2" else (8.0 if gfx.detail == "high" else 1.0)) * (vp.size.y / 1080.0 if _small else maxf(1.0, h / 1080.0))
	if Touch.on: vp.mesh_lod_threshold *= 1.5   # simpler distant shapes on a small screen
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
	var enh: bool = gfx.lighting == "enhanced" and RenderingServer.get_current_rendering_method() == "forward_plus"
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
			if not g.has_meta("vis0"):
				if Touch.on: _phone_range(g)
				_own_range(g)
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

## The sun, sky and fog move in steps this long. Any change to them makes the engine rebuild the sky's light map (2-3 ms on
## a laptop GPU), and the clouds drift less than one 448-line pixel a step. Lightning still updates every frame.
const SKY_STEP := 0.05
var _sky_clock := 0.0
var _sky_t := 1.0
var _lit := false

func _process(dt: float) -> void:
	_follow_camera()
	storm = move_toward(storm, storm_target, dt * 0.45)
	weather_t -= dt
	if forced != "":
		if weather != forced: weather = forced
		weather_t = maxf(weather_t, 20.0)
	elif weather_t <= 0.0: _pick_weather()
	var tw: Dictionary = WEATHER[weather]
	for k in wx: wx[k] = move_toward(wx[k], tw[k], dt * (0.02 if k == "fog" else 0.03) * maxf(1.0, absf(tw[k] - wx[k]) * 3.0))
	if wx.thunder > 0.3 and randf() < dt * 0.07 * wx.thunder:   # distant thunderstorm lightning: light and sound only
		flash(0.7); var sfx0 := get_node_or_null("/root/Sfx")
		if sfx0: sfx0.play("thunder", -10.0, randf_range(0.6, 0.9), 0.0)
	# drain the colour from the screen as the player's health runs low
	var want := 0.0
	var main = get_tree().current_scene   # looked up dynamically so -s tools can build the world without Main
	if main and main.get("player") and main.get("mode") in ["play", "dialog", "pause"]:
		var pl = main.player
		want = 1.0 if pl.state == "dead" else clampf(1.0 - pl.hp / pl.max_hp() / 0.35, 0.0, 1.0)
	_hurt = move_toward(_hurt, want, dt * 2.0)
	if _post_mat: _post_mat.set_shader_parameter("hurt", _hurt)
	_flash = maxf(0.0, _flash - dt * 4.5)
	_sky_t += dt; _sky_clock += dt
	if _sky_t < SKY_STEP and _flash <= 0.0 and not _lit: return
	_sky_t = 0.0; _lit = _flash > 0.0
	sky_mat.set_shader_parameter("clock", _sky_clock)
	var st := smoothstep(0.0, 1.0, storm)               # the tribulation's storm
	var s := maxf(st, wx.dark)                         # how dark and stormy the sky is overall
	var rain := maxf(st, wx.rain)
	# sun by day, moon by night, each arcing east to west
	var ph := clock_phase()
	var a := ph * TAU
	var up := sin(a)                                   # > 0 by day
	day_k = smoothstep(-0.08, 0.18, up)
	Glow.set_night(1.0 - day_k, clampf((wx.fog - 0.8) * 0.5 + wx.rain * 0.6, 0.0, 1.0))
	var arc := a if up >= 0.0 else a - PI
	var lp := Vector3(cos(arc) * 0.85, maxf(0.2, absf(sin(arc)) * 0.8), 0.4).normalized()
	sun.look_at_from_position(Vector3.ZERO, -lp, Vector3.UP)
	var dusk := clampf(1.0 - absf(up) * 4.0, 0.0, 1.0) * (1.0 - s)   # warm light near sunrise and sunset
	var light_e := lerpf(1.05, 1.6, day_k) * (1.0 - 0.15 * dusk)   # a bright moon: nights stay readable
	sun.light_energy = lerpf(light_e, light_e * 0.2, s) + _flash * 5.0
	var day_col := SUN_COL.lerp(Color("ffb070"), dusk * 0.7)
	sun.light_color = Color("aabde8").lerp(day_col, day_k).lerp(Color("b9c6e6"), s).lerp(Color("e6f0ff"), minf(1.0, _flash))
	sky_mat.set_shader_parameter("storm", s)
	sky_mat.set_shader_parameter("flash", _flash * 0.6)
	sky_mat.set_shader_parameter("night", 1.0 - day_k)
	sky_mat.set_shader_parameter("dusk", dusk)
	sky_mat.set_shader_parameter("cover", wx.cover)
	env.ambient_light_energy = lerpf(0.8, 0.75, day_k) * lerpf(1.0, 0.7, s) + _flash * 1.5
	var fog_c := Color("3c4a66").lerp(FOG.lerp(Color("c89a78"), dusk * 0.35), day_k)
	env.fog_light_color = fog_c.lerp(Color("343a42") * lerpf(0.5, 1.0, day_k), s)
	env.fog_density = lerpf(fog_base * wx.fog, 0.009, st)
	env.adjustment_saturation = lerpf(1.0, 0.75, s) * lerpf(0.8, 1.0, day_k)
	if terrain_mat: terrain_mat.set_shader_parameter("wet", wx.wet)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx: sfx.storm = rain
	get_tree().call_group("weather", "set_storm", rain)
