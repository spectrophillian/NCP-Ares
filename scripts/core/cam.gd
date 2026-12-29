class_name CamRig
extends Node3D
## Third-person orbit camera with collision, lock-on framing and shake.

var yaw := 0.3
var pitch := -0.18
var dist := 5.2
var target := Vector3.ZERO
var cam: Camera3D
var arm: SpringArm3D
var sens := 0.0025
var invert := false
var fov_kick := 0.0
var title_t := 0.0
var talk_to: Node3D = null   # dialog: frame this NPC's face over the player's shoulder

func _ready() -> void:
	arm = SpringArm3D.new(); arm.collision_mask = 1; arm.margin = 0.3; arm.spring_length = dist
	var sph := SphereShape3D.new(); sph.radius = 0.25; arm.shape = sph
	add_child(arm)
	cam = Camera3D.new(); cam.fov = 62.0; cam.near = 0.08; cam.far = 4500.0
	arm.add_child(cam)
	cam.make_current()

func look(dx: float, dy: float) -> void:
	yaw -= dx * sens
	pitch = clampf(pitch - dy * sens * (-1.0 if invert else 1.0), -1.15, 0.6)

## Meditating or training you may pull far back to take in the whole seal; standing up eases back in.
func max_dist() -> float:
	var m := Main.I
	if m == null or m.player == null or not m.player.state in ["sit", "train", "breach"]: return 12.0
	return maxf(24.0, m.player.taiji.reach() * 1.8) if m.player.taiji else 24.0

func zoom(d: float) -> void:
	dist = clampf(dist + d * maxf(1.0, dist / 12.0), 2.8, max_dist())   # (longer steps far out: a high seal is wide)

func _process(dt: float) -> void:
	var m := Main.I
	if m == null or m.player == null: return
	var p := m.player
	if dist > max_dist(): dist = move_toward(dist, max_dist(), dt * maxf(18.0, dist))
	if get_tree().paused and m.mode != "dialog": return   # pause menu: hold still
	var talking := m.mode == "dialog" and talk_to != null and is_instance_valid(talk_to)
	if talking:
		var rig: Rig = talk_to.get("rig")
		var face := talk_to.global_position + Vector3(0, 1.6, 0)
		if rig and rig.skel:
			face = rig.skel.global_transform * rig.skel.get_bone_global_pose(rig.skel.find_bone("Head")).origin + Vector3(0, 0.06, 0)
		var d := p.global_position - talk_to.global_position
		var want_yaw := atan2(d.x, d.z) + 0.55
		var k := 1.0 - exp(-4.0 * dt)
		yaw += angle_difference(yaw, want_yaw) * k
		pitch += (-0.06 - pitch) * k
		target = target.lerp(face.lerp(p.global_position + Vector3(0, 1.6, 0), 0.12), k)
		global_position = target
		rotation = Vector3(pitch, yaw, 0)
		arm.spring_length = lerpf(arm.spring_length, 1.7, k)
		cam.fov = lerpf(cam.fov, 48.0, k)
		cam.h_offset = 0.0; cam.v_offset = -0.4   # face sits above the dialogue panel
		return
	if m.mode == "title" or m.mode == "loading":
		title_t += dt
		yaw = 0.6 + sin(title_t * 0.06) * 0.35; pitch = -0.08; dist = 6.5
		target = p.global_position + Vector3(0, 1.3, 0)
	else:
		var rs := Input.get_vector("look_l", "look_r", "look_u", "look_d")
		if rs.length() > 0.1: look(rs.x * 900.0 * dt, rs.y * 600.0 * dt)
		if p.lock and is_instance_valid(p.lock):
			var d: Vector3 = p.global_position - p.lock.global_position
			yaw += angle_difference(yaw, atan2(d.x, d.z)) * (1.0 - exp(-7.0 * dt))
			pitch += (-0.3 - pitch) * (1.0 - exp(-2.0 * dt))
		var want := p.vis_pos + Vector3(0, 1.55 * (0.75 if p.state == "sit" else 1.0), 0)
		target = target.lerp(want, 1.0 - exp(-14.0 * dt))
	global_position = target
	rotation = Vector3(pitch, yaw, 0)
	var extra := 0.0
	if p.ride: extra = 2.5
	arm.spring_length = lerpf(arm.spring_length, dist + extra, 1.0 - exp(-6.0 * dt))
	fov_kick = lerpf(fov_kick, (6.0 if p.state == "dash" or p.sprint else 0.0) + (8.0 if p.ride else 0.0), 1.0 - exp(-6.0 * dt))
	cam.fov = 62.0 + fov_kick
	var s := Fx.I.shake if Fx.I and not m.calm else 0.0
	cam.h_offset = randf_range(-1, 1) * s * 0.25
	cam.v_offset = lerpf(cam.v_offset, 0.0, 1.0 - exp(-6.0 * dt)) + randf_range(-1, 1) * s * 0.25
