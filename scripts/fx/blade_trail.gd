extends MeshInstance3D
## The ribbon a blade draws through the air: one unbroken sheet for as long as blows follow each other, bright where
## the tip is fast and gone where it lingers. Sampled after the animation tick, so its edge stays on the steel.
const STEPS := 5            # pieces between two ticks
var life := 0.12            # seconds a piece hangs in the air
var _ribbon := ImmediateMesh.new()
var _blade: Node3D
var _skel: Skeleton3D
var _hand: int
var _anim: AnimationPlayer
var _forms: String
var _tip: Vector3
var _was := Vector3.INF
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

## `forms`: what the names of the clips begin with that leave a trail.
func start(skel: Skeleton3D, anim: AnimationPlayer, forms: String, color: Color, tip: Vector3) -> void:
	_blade = get_parent(); _skel = skel; _anim = anim; _forms = forms; _tip = tip
	_hand = skel.find_bone("RightHand")
	(material_override as StandardMaterial3D).albedo_color = Color(color * 1.25, 1)
	if is_physics_processing(): return
	_samples.clear(); _was = Vector3.INF
	set_physics_process(true)

func _physics_process(dt: float) -> void:
	_time += dt
	while _samples.size() and _time - _samples[0].time > life: _samples.pop_front()
	var active := _anim.is_playing() and _anim.current_animation.begins_with(_forms) and _blade.is_visible_in_tree()
	if active:
		# BoneAttachment3D updates later: read the wrist itself. Speed is measured on the body, so a dash draws nothing.
		var held := _skel.get_bone_global_pose(_hand) * _blade.transform; var tip := held * _tip
		var speed := tip.distance_to(_was) / dt if _was != Vector3.INF else 0.0
		_was = tip
		var xf := _skel.global_transform * held
		_samples.append({time = _time, tip = xf * _tip, base = xf * (_tip * 0.48), alpha = smoothstep(7.0, 19.0, speed)})
	else: _was = Vector3.INF
	_ribbon.clear_surfaces()
	if _samples.is_empty() and not active: set_physics_process(false)
	if _samples.size() < 2: return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _samples.size():
		var a: Dictionary = _samples[i]
		var b: Dictionary = _samples[mini(i + 1, _samples.size() - 1)]
		var prev: Dictionary = _samples[maxi(0, i - 1)]
		var after: Dictionary = _samples[mini(i + 2, _samples.size() - 1)]
		for j in (1 if i == _samples.size() - 1 else STEPS):
			var k := float(j) / STEPS
			var tip: Vector3 = a.tip.cubic_interpolate(b.tip, prev.tip, after.tip, k)
			var base: Vector3 = a.base.cubic_interpolate(b.base, prev.base, after.base, k)
			var fade := 1.0 - (_time - lerpf(a.time, b.time, k)) / life
			var strength := fade * lerpf(a.alpha, b.alpha, k)
			_ribbon.surface_set_color(Color(1, 1, 1, strength * 0.84))
			_ribbon.surface_add_vertex(tip)
			_ribbon.surface_set_color(Color(1, 1, 1, 0))
			_ribbon.surface_add_vertex(tip.lerp(base, strength))
	_ribbon.surface_end()
