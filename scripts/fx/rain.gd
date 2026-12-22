class_name Rain
extends GPUParticles3D
## Streaked rain that follows the camera; driven by the storm level through the "weather" group.

func _ready() -> void:
	add_to_group("weather")
	amount = 9000; lifetime = 1.1; preprocess = 1.0; visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	fixed_fps = 0; local_coords = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(30, 1, 30)
	m.direction = Vector3(0.15, -1, 0.05); m.spread = 2.0; m.initial_velocity_min = 26.0; m.initial_velocity_max = 32.0
	m.gravity = Vector3.ZERO
	process_material = m
	var q := QuadMesh.new(); q.size = Vector2(0.012, 0.7)
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.8, 0.86, 0.95, 0.28); sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = sm; draw_pass_1 = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitting = false; amount_ratio = 0.0

func set_storm(s: float) -> void:
	amount_ratio = s
	emitting = s > 0.03

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam: global_position = cam.global_position + Vector3(0, 16, 0) - cam.global_basis.z * 8.0
