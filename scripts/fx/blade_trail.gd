extends MeshInstance3D
## A short ribbon between successive positions of the blade in world space.
## Sample after the animation tick so consecutive cuts never share a trail.
const LIFE := 0.105
var _ribbon := ImmediateMesh.new()
var _blade: Node3D
var _skel: Skeleton3D
var _hand: int
var _anim: AnimationPlayer
var _clip: String
var _hit: float
var _tip: Vector3
var _samples := []
var _time := 0.0

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	material_override = mat
	process_physics_priority = 1
	set_physics_process(false)

func start(skel: Skeleton3D, anim: AnimationPlayer, hit: float, color: Color, dao: bool) -> void:
	_blade = get_parent()
	_skel = skel
	_hand = skel.find_bone("RightHand")
	_anim = anim
	_clip = anim.current_animation
	_hit = hit
	_tip = Vector3(0.06, 0.87, 0) if dao else Vector3(0, 0.95, 0)
	(material_override as StandardMaterial3D).albedo_color = Color(color * 1.25, 1)
	_samples.clear()
	_ribbon.clear_surfaces()
	_time = 0.0
	set_physics_process(true)

func _physics_process(dt: float) -> void:
	_time += dt
	while _samples.size() and _time - _samples[0].time > LIFE: _samples.pop_front()
	var active := _anim.current_animation == _clip and _blade.is_visible_in_tree()
	var phase := _anim.current_animation_position - _hit if active else INF
	if absf(phase) <= 0.11:
		# BoneAttachment3D updates later. Read the current wrist directly so the
		# bright edge stays on the steel even during a very fast change of direction.
		var xf := _skel.global_transform * _skel.get_bone_global_pose(_hand) * _blade.transform
		var strength := 1.0 - smoothstep(0.065, 0.11, absf(phase))
		_samples.append({time = _time, tip = xf * _tip, base = xf * (_tip * 0.48), alpha = strength})
	_ribbon.clear_surfaces()
	if _samples.is_empty() and phase > 0.11: set_physics_process(false)
	if _samples.size() < 2: return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _samples.size():
		var a: Dictionary = _samples[i]
		var b: Dictionary = _samples[mini(i + 1, _samples.size() - 1)]
		var prev: Dictionary = _samples[maxi(0, i - 1)]
		var after: Dictionary = _samples[mini(i + 2, _samples.size() - 1)]
		for j in (1 if i == _samples.size() - 1 else 3):
			var k := j / 3.0
			var tip: Vector3 = a.tip.cubic_interpolate(b.tip, prev.tip, after.tip, k)
			var base: Vector3 = a.base.lerp(b.base, k)
			var fade := 1.0 - (_time - lerpf(a.time, b.time, k)) / LIFE
			var strength := fade * lerpf(a.alpha, b.alpha, k)
			_ribbon.surface_set_color(Color(1, 1, 1, strength * 0.84))
			_ribbon.surface_add_vertex(tip)
			_ribbon.surface_set_color(Color(1, 1, 1, 0))
			_ribbon.surface_add_vertex(tip.lerp(base, strength))
	_ribbon.surface_end()
