class_name Actor
extends CharacterBody3D
## Shared body for the player and foes: rig, gravity, facing, hit flash.

const GRAV := 25.0
var rig: Rig
var yaw := 0.0          # facing; forward = (sin yaw, 0, cos yaw)
var flash := 0.0
var _flash_shown := 0.0
var air := false
var size := 1.0

func make_rig(look: Dictionary) -> void:
	rig = Rig.new(); rig.name = "Rig"; add_child(rig); rig.setup(look)
	size = look.get("scale", 1.0)

func make_shape(r := 0.35, h := 1.75) -> void:
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = r * size; cap.height = h * size
	cs.shape = cap; cs.position = Vector3(0, h * size * 0.5, 0); add_child(cs)
	floor_snap_length = 0.6; floor_max_angle = deg_to_rad(52.0); safe_margin = 0.02

func fwd() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))

func face(dir: Vector3, rate: float, dt: float) -> void:
	if Vector2(dir.x, dir.z).length() < 0.01: return
	var t := atan2(dir.x, dir.z)
	yaw += angle_difference(yaw, t) * (1.0 - exp(-rate * dt))

func chest(h := 1.15) -> Vector3:
	return global_position + Vector3(0, h * size, 0)

func flat_dist(o: Node3D) -> float:
	return Vector2(o.global_position.x - global_position.x, o.global_position.z - global_position.z).length()

func dir_to(o: Node3D) -> Vector3:
	var d := o.global_position - global_position; d.y = 0
	return d.normalized() if d.length() > 0.001 else fwd()

func sync_rig(dt: float) -> void:
	rig.rotation.y = yaw + PI
	flash = maxf(0.0, flash - dt * 5.0)
	if flash != _flash_shown: _flash_shown = flash; rig.set_param("flash", flash)   # every set re-uploads each of the body's ~14 materials

func ground_y() -> float:
	return Terrain.h(global_position.x, global_position.z)
