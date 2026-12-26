extends RefCounted
## Player sword forms. Bake the poses once per skeleton, using its own reach and stance.
## Model space is +Z forward, +X left. Wrist offsets from the shoulder and hip
## positions are in cm at unit motion scale. The sword turns about the thumb.
const GRIP := deg_to_rad(50.0)
const Steps := preload("res://scripts/actors/guard_steps.gd")

# [time, hips, torso (pelvis yaw, chest yaw, lean), right wrist,
#  blade (yaw, elevation, edge roll), left wrist, lead step (advance, lift, pivot)]
const READY := [0.0, Vector3(1,88,0), Vector3(12,5,5), Vector3(-18,-18,37), Vector3(-9,47,5), Vector3(-8,-9,36), Vector3.ZERO]
const CROSS := [0.26, Vector3(5,77,9), Vector3(51,92,16), Vector3(43,-25,-7), Vector3(111,-28,59), Vector3(11,14,-49), Vector3(0,0,16)]
const HIGH := [0.25, Vector3(-5,88,-3), Vector3(-12,-34,1), Vector3(-45,24,1), Vector3(-106,41,33), Vector3(9,-3,46), Vector3(0,0,-13)]
const SWEEP := [0.32, Vector3(6,76,10), Vector3(55,103,13), Vector3(48,-5,-15), Vector3(129,-5,83), Vector3(0,5,-51), Vector3(0,0,19)]
const LIFT := [0.34, Vector3(-6,86,-4), Vector3(-15,-40,1), Vector3(-46,19,-7), Vector3(-114,30,38), Vector3(5,0,48), Vector3(0,0,-14)]

# The end of each cut is the chamber for the next. The extra keys after the
# chain point give a single tap its own follow-through and return to guard.
const FORMS := {
	Jian_Cross = [
		READY,
		[0.065, Vector3(-5,86,-4), Vector3(-9,-32,1), Vector3(-46,16,4), Vector3(-106,36,49), Vector3(0,3,44), Vector3(0,0,-11)],
		[0.11, Vector3(-5,85,0), Vector3(12,-5,6), Vector3(-34,13,39), Vector3(-66,28,58), Vector3(23,8,33), Vector3(0,0,-4)],
		[0.16, Vector3(-2,82,6), Vector3(36,43,11), Vector3(15,-5,51), Vector3(-4,1,62), Vector3(42,8,-17), Vector3(0,0,6)],
		[0.21, Vector3(2,79,9), Vector3(48,77,15), Vector3(44,-19,23), Vector3(64,-22,64), Vector3(25,11,-42), Vector3(0,0,13)],
		CROSS,
		[0.38, Vector3(1,81,8), Vector3(35,60,10), Vector3(33,-30,18), Vector3(79,-28,44), Vector3(32,-9,-22), Vector3(0,0,6)],
		[0.57, Vector3(0,87,0), Vector3(13,9,5), Vector3(-14,-21,38), Vector3(0,32,12), Vector3(-4,-10,35), Vector3.ZERO],
	],
	Jian_Rise = [
		CROSS,
		[0.065, Vector3(4,75,9), Vector3(39,73,14), Vector3(39,-29,12), Vector3(92,-33,47), Vector3(30,16,-38), Vector3(0,0,10)],
		[0.11, Vector3(1,78,7), Vector3(25,46,9), Vector3(33,-23,35), Vector3(54,-20,45), Vector3(42,16,-4), Vector3(0,0,5)],
		[0.15, Vector3(-2,83,4), Vector3(7,13,6), Vector3(11,-9,52), Vector3(3,3,48), Vector3(37,12,22), Vector3.ZERO],
		[0.20, Vector3(-5,86,0), Vector3(-6,-19,3), Vector3(-33,12,40), Vector3(-62,27,42), Vector3(22,4,40), Vector3(0,0,-8)],
		HIGH,
		[0.36, Vector3(0,87,-6), Vector3(0,-18,3), Vector3(-35,10,24), Vector3(-84,48,19), Vector3(-5,-6,38), Vector3(0,0,-8)],
		[0.55, Vector3(1,88,0), Vector3(10,4,5), Vector3(-19,-16,35), Vector3(-14,50,6), Vector3(-8,-9,36), Vector3.ZERO],
	],
	Jian_Pierce = [
		HIGH,
		[0.06, Vector3(-3,85,-6), Vector3(-6,-30,3), Vector3(-39,-6,14), Vector3(-60,16,55), Vector3(5,4,46), Vector3(5,6,-10)],
		[0.12, Vector3(4,79,-10), Vector3(8,-12,7), Vector3(-12,-26,14), Vector3(12,9,69), Vector3(-2,2,51), Vector3(11,10,-6)],
		[0.23, Vector3(-8,69,24), Vector3(43,70,21), Vector3(7,-7,53), Vector3(0,4,73), Vector3(15,9,-50), Vector3(29,0,0)],
		[0.32, Vector3(-8,68,25), Vector3(44,72,22), Vector3(6,-8,53), Vector3(1,3,76), Vector3(17,12,-49), Vector3(29,0,0)],
		[0.47, Vector3(-4,77,10), Vector3(31,43,12), Vector3(0,-15,43), Vector3(-8,14,52), Vector3(30,2,-23), Vector3(20,6,0)],
		[0.65, Vector3(1,88,0), Vector3(12,5,5), Vector3(-18,-18,37), Vector3(-9,47,5), Vector3(-8,-9,36), Vector3.ZERO],
	],
	Dao_Sweep = [
		READY,
		[0.09, Vector3(-6,83,-4), Vector3(-15,-39,6), Vector3(-48,4,-12), Vector3(-129,9,76), Vector3(-2,2,47), Vector3(0,0,-13)],
		[0.15, Vector3(-6,80,0), Vector3(10,-6,10), Vector3(-40,-4,35), Vector3(-79,4,83), Vector3(28,4,33), Vector3(0,0,-4)],
		[0.21, Vector3(-2,78,5), Vector3(36,40,13), Vector3(13,-11,51), Vector3(-4,0,79), Vector3(40,0,-20), Vector3(0,0,6)],
		[0.27, Vector3(3,76,9), Vector3(52,85,14), Vector3(51,-10,15), Vector3(79,-6,81), Vector3(17,4,-48), Vector3(0,0,15)],
		SWEEP,
		[0.45, Vector3(1,80,7), Vector3(34,61,11), Vector3(34,-22,17), Vector3(88,-24,46), Vector3(34,-8,-18), Vector3(0,0,9)],
		[0.67, Vector3(1,88,0), Vector3(12,5,5), Vector3(-18,-18,37), Vector3(-9,47,5), Vector3(-8,-9,36), Vector3.ZERO],
	],
	Dao_Lift = [
		SWEEP,
		[0.09, Vector3(5,74,8), Vector3(42,79,15), Vector3(41,-27,7), Vector3(101,-35,49), Vector3(26,15,-42), Vector3(0,0,11)],
		[0.15, Vector3(2,75,6), Vector3(24,46,12), Vector3(35,-27,30), Vector3(59,-27,44), Vector3(42,13,-13), Vector3(0,0,6)],
		[0.20, Vector3(-2,79,4), Vector3(7,12,8), Vector3(12,-15,50), Vector3(4,-5,40), Vector3(38,11,15), Vector3.ZERO],
		[0.27, Vector3(-5,84,0), Vector3(-8,-22,4), Vector3(-37,5,38), Vector3(-70,17,42), Vector3(24,6,40), Vector3(0,0,-9)],
		LIFT,
		[0.45, Vector3(0,87,-6), Vector3(0,-18,3), Vector3(-34,6,26), Vector3(-79,41,12), Vector3(-5,-6,38), Vector3(0,0,-8)],
		[0.64, Vector3(1,88,0), Vector3(12,5,5), Vector3(-18,-18,37), Vector3(-9,47,5), Vector3(-8,-9,36), Vector3.ZERO],
	],
	Dao_Cleave = [
		LIFT,
		[0.08, Vector3(-4,88,-7), Vector3(-6,-26,-3), Vector3(-33,37,-9), Vector3(-84,88,49), Vector3(-1,4,46), Vector3(6,7,-10)],
		[0.14, Vector3(2,89,-5), Vector3(9,-6,-5), Vector3(-12,49,6), Vector3(-16,138,8), Vector3(3,1,46), Vector3(10,11,-7)],
		[0.21, Vector3(-2,81,6), Vector3(24,20,7), Vector3(-5,36,39), Vector3(-3,79,10), Vector3(37,-3,-9), Vector3(20,5,-3)],
		[0.27, Vector3(-5,72,19), Vector3(35,43,19), Vector3(12,0,52), Vector3(1,0,17), Vector3(26,-6,-39), Vector3(24,0,0)],
		[0.37, Vector3(2,68,22), Vector3(45,69,24), Vector3(36,-36,16), Vector3(63,-35,42), Vector3(14,3,-50), Vector3(24,0,7)],
		[0.53, Vector3(-4,76,11), Vector3(31,39,14), Vector3(16,-32,28), Vector3(27,-23,34), Vector3(31,-4,-26), Vector3(19,5,0)],
		[0.75, Vector3(1,88,0), Vector3(12,5,5), Vector3(-18,-18,37), Vector3(-9,47,5), Vector3(-8,-9,36), Vector3.ZERO],
	],
}

var _scale: float
var _root: Transform3D
var _rest := {}
var _legs: Array
var _clip: Animation
var _tracks := {}

func build(lib: AnimationLibrary, skel: Skeleton3D, prefix: String) -> void:
	if lib.has_animation(prefix + "Jian_Cross"): return
	_scale = skel.motion_scale
	var root := skel.get_bone_parent(skel.find_bone("Hips"))
	_root = skel.get_bone_global_rest(root) if root >= 0 else Transform3D.IDENTITY
	_legs = Steps.measure_legs(skel)
	for i in skel.get_bone_count():
		_rest[skel.get_bone_name(i)] = skel.get_bone_rest(i)
	var guard := lib.get_animation("Sword_Idle")
	for name: String in FORMS:
		var poses: Array = FORMS[name]
		_clip = Animation.new()
		_clip.length = poses[-1][0]
		for src in guard.get_track_count():
			var path := guard.track_get_path(src)
			var bone := path.get_subname(0)
			var type := guard.track_get_type(src)
			var tr := _clip.add_track(type)
			_clip.track_set_path(tr, path)
			if type == Animation.TYPE_POSITION_3D:
				_tracks.position = tr
			else:
				_tracks[bone] = tr
				if "Toes" in bone or "LeftIndex" in bone or "LeftMiddle" in bone:
					if _rest.has(bone): _key(bone, 0, _rest[bone].basis)
				elif "Thumb" in bone or "Distal" in bone or "Proximal" in bone or "Intermediate" in bone:
					_clip.rotation_track_insert_key(tr, 0, guard.rotation_track_interpolate(src, 0))
		# Sample the curved paths before solving the limbs to keep the feet planted.
		var count := ceili(_clip.length * 60)
		for frame in count + 1:
			var t := minf(frame / 60.0, _clip.length)
			_pose(t, _sample(poses, t))
		lib.add_animation(prefix + name, _clip)

func _sample(poses: Array, t: float) -> Array[Vector3]:
	# A shared chamber has the outgoing time in one clip and starts at zero in the next.
	var i := 0
	while i < poses.size() - 2 and t > poses[i + 1][0]: i += 1
	var start: float = poses[i][0] if i > 0 else 0.0
	var weight := inverse_lerp(start, poses[i + 1][0], t)
	var out: Array[Vector3] = []
	for j in range(1, 7):
		var a: Vector3 = poses[i][j]
		var b: Vector3 = poses[i + 1][j]
		var v := a.cubic_interpolate(b, poses[maxi(0, i - 1)][j], poses[mini(i + 2, poses.size() - 1)][j], weight)
		if j == 6:
			v = a.lerp(b, smoothstep(0, 1, weight))
		out.append(v)
	return out

func _key(bone: StringName, t: float, b: Basis) -> void:
	_clip.rotation_track_insert_key(_tracks[bone], t, b.get_rotation_quaternion().normalized())

func _pose(t: float, p: Array[Vector3]) -> void:
	var hip := p[0] * (_scale * 0.01)
	var turn := p[1] * (PI / 180.0)
	var pelvis := Basis(Vector3.UP, turn.x)
	var chest := Basis(Vector3.RIGHT, turn.z) * Basis(Vector3.UP, turn.y)
	var step := p[5]
	for leg in _legs:
		var front: bool = leg.side == "Right"
		var foot := Vector3(-0.19, step.y * 0.01, 0.22 + step.x * 0.01) if front else Vector3(0.23, 0, -0.24)
		foot *= _scale
		foot.y += leg.ankle.origin.y
		var yaw := deg_to_rad(step.z - 5) if front else 0.78 + turn.x * 0.18
		Steps.pose_leg(_clip, _tracks, leg, t, pelvis, hip + pelvis * leg.socket, foot, yaw, 0)
	_clip.position_track_insert_key(_tracks.position, t, (_root.affine_inverse() * hip) / _scale)
	_key("Hips", t, _root.basis.inverse() * pelvis)
	# Distribute the twist up the spine. The head keeps sight of the target.
	var twist := Basis.IDENTITY.slerp(pelvis.inverse() * chest, 1.0 / 3.0)
	for bone in ["Spine", "Chest", "UpperChest"]: _key(bone, t, twist)
	var gaze := Basis(Vector3.UP, turn.y * 0.16) * Basis(Vector3.RIGHT, 0.06)
	var neck := Basis.IDENTITY.slerp(chest.inverse() * gaze, 0.5)
	_key("Neck", t, neck)
	_key("Head", t, neck)
	_arm(t, "Right", chest, p[2], p[3])
	_arm(t, "Left", chest, p[4], Vector3.ZERO)

## Solve the elbow toward the outside of the cut. Scale the wrist targets
## from the 54 cm reference arm, keeping a slight bend at full extension.
func _arm(t: float, side: String, chest: Basis, reach: Vector3, blade: Vector3) -> void:
	var right := side == "Right"
	var sign_x := -1.0 if right else 1.0
	var upper: float = _rest[side + "LowerArm"].origin.length()
	var forearm: Vector3 = _rest[side + "Hand"].origin
	var lower := forearm.length()
	var axis := reach.normalized()
	var length := clampf(reach.length() / 54.0, 0.32, 0.99) * (upper + lower)
	var along := (upper * upper - lower * lower + length * length) / (2 * length)
	var pole := Vector3(sign_x * axis.z * 0.85, -1, -sign_x * axis.x * 0.85)
	var elbow := axis * along + pole.slide(axis).normalized() * sqrt(maxf(0, upper * upper - along * along))
	var a := elbow.normalized()
	var b := (axis * length - elbow).normalized()
	var normal := a.cross(b).normalized()
	var arm := Basis(normal.cross(a) * -sign_x, a, normal * sign_x)
	var fore := Basis(normal, b, normal.cross(b)) * Basis(Quaternion(forearm.normalized(), Vector3.UP))
	# Slide the clavicle forward with the reach and raise it for high cuts.
	# Compute this in the turning chest frame, keeping the wrist arc in model space.
	var local := chest.inverse() * axis
	var sweep := -sign_x * clampf(local.z * 0.32, -0.18, 0.32)
	var lift := sign_x * clampf(local.y * 0.48, -0.13, 0.48)
	var clavicle: Basis = Basis(Vector3.UP, sweep) * Basis(Vector3.BACK, lift) * _rest[side + "Shoulder"].basis
	_key(side + "Shoulder", t, clavicle)
	var shoulder := chest * clavicle
	_key(side + "UpperArm", t, shoulder.inverse() * arm)
	_key(side + "LowerArm", t, arm.inverse() * fore)
	var hand := Basis(normal.cross(b) * -1, b, normal)
	if right:
		var angle := blade * (PI / 180.0)
		var aim := Basis(Vector3.UP, angle.x) * Basis(Vector3.RIGHT, -angle.y)
		var edge := aim * Vector3(sin(angle.z), -cos(angle.z), 0)
		# Slant the grip through the palm. Rig applies the opposite angle to the hilt.
		hand = Basis(aim.z, edge, aim.z.cross(edge)) * Basis(Vector3.BACK, -GRIP)
	_key(side + "Hand", t, fore.inverse() * hand)
