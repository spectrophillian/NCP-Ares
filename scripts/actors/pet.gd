class_name Pet
extends Node3D
## A beast that belongs to somebody: it looks about, strolls round its pen, and is nobody's foe. Same bodies as the wild ones.
const SEEN := 110.0
var home := Vector3.ZERO; var roam := 0.0
var _anim: AnimationPlayer; var _body: Node3D
var _goal := Vector3.ZERO; var _rest := 0.0; var _look := 0.0; var _k := 1.0

func setup(at: Vector3, far: float, size: float, tint := Color.WHITE) -> void:
	home = at; roam = far; global_position = at; _goal = at; _k = size; rotation.y = randf() * TAU; _rest = randf_range(1.0, 7.0)
	_body = (load("res://assets/chars/nc_fox.glb") as PackedScene).instantiate(); _body.scale = Vector3.ONE * 0.0115 * size; add_child(_body)
	_anim = _body.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["Survey", "Walk"]: _anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var mi: MeshInstance3D = _body.find_children("*", "MeshInstance3D", true, false)[0]; mi.lod_bias = 2.0
	var m := (mi.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D; m.roughness = 0.9; m.metallic_specular = 0.1; m.emission_enabled = false; m.albedo_color = m.albedo_color * tint; mi.material_override = m
	_anim.play("Survey"); _anim.seek(randf() * 3.0); visible = false; _anim.active = false

func _process(dt: float) -> void:
	_look -= dt
	if _look <= 0.0:   # far off: neither seen nor moved
		_look = 0.4; var p: Node3D = Main.I.player if Main.I else null; var near := p != null and p.global_position.distance_to(global_position) < SEEN
		if near != visible: visible = near; _anim.active = near
	if not visible: return
	if _rest > 0.0:
		_rest -= dt
		if _rest <= 0.0 and roam > 0.4: var q := Vector2.from_angle(randf() * TAU) * roam * sqrt(randf()); _goal = home + Vector3(q.x, 0, q.y); _anim.play("Walk", 0.3)
		elif _rest <= 0.0: _rest = 5.0
		return
	var v := _goal - global_position; v.y = 0.0
	if v.length() < 0.15: _rest = randf_range(3.0, 11.0); _anim.play("Survey", 0.4); return
	rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), 1.0 - exp(-5.0 * dt)); global_position += v.normalized() * minf(1.05 * _k * dt, v.length()); global_position.y = Terrain.h(global_position.x, global_position.z) + 0.02
