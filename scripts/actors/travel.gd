extends RefCounted
## The player's standing and airborne poses in the retargeted +Z forward frame. Each body shares the
## captured clips (walking and running stay as they are), with its own planted stances and foot targets.
const Steps := preload("res://scripts/actors/guard_steps.gd")
const DEG := PI / 180.0
const SPINE := ["Spine", "Chest", "UpperChest"]

var _legs: Array
var _root: Transform3D
var _scale: float
var _rest := {}
var _tracks := {}
var _clip: Animation

func build(source: AnimationLibrary, skel: Skeleton3D) -> AnimationLibrary:
	var lib := source.duplicate(false) as AnimationLibrary
	_scale = skel.motion_scale
	_legs = Steps.measure_legs(skel)
	var root := skel.get_bone_parent(skel.find_bone("Hips"))
	_root = skel.get_bone_global_rest(root) if root >= 0 else Transform3D.IDENTITY
	for i in skel.get_bone_count():
		_rest[skel.get_bone_name(i)] = skel.get_bone_rest(i)
	for n in ["Idle", "Sword_Idle", "Leap", "Cloud_Step", "Fall", "Land", "Mount", "Ride"]:
		_begin(source.get_animation("Sword_Idle"), source.get_animation("Idle"))
		for empty: bool in [false, true]:   # with the sword in hand, and with it on the back
			var name: String = n + ("_Empty" if empty else "")
			if empty: _begin(source.get_animation("Sword_Idle"), source.get_animation("Idle"), true)
			if n in AIR:
				_air(n)
			else:
				_stance(n, empty)
			if lib.has_animation(name): lib.remove_animation(name)
			lib.add_animation(name, _clip)
	return lib

func _begin(guard: Animation, idle: Animation, empty := false) -> void:
	_clip = Animation.new()
	_tracks.clear()
	for i in guard.get_track_count():
		var path := guard.track_get_path(i)
		var bone := path.get_subname(0)
		var type := guard.track_get_type(i)
		var tr := _clip.add_track(type)
		_clip.track_set_path(tr, path)
		_clip.track_set_interpolation_loop_wrap(tr, false)
		if type == Animation.TYPE_POSITION_3D:
			_tracks.position = tr
			continue
		_tracks[bone] = tr
		if "Toes" in bone:
			_key(bone, 0, _rest[bone].basis)
		elif "Thumb" in bone or "Distal" in bone or "Proximal" in bone or "Intermediate" in bone:
			var relaxed := idle.find_track(path, type) if empty or bone.begins_with("Left") else -1
			var q := idle.rotation_track_interpolate(relaxed, 0) if relaxed >= 0 else guard.rotation_track_interpolate(i, 0)
			_clip.rotation_track_insert_key(tr, 0, q)

func _key(bone: StringName, t: float, b: Basis) -> void:
	_clip.rotation_track_insert_key(_tracks[bone], t, b.get_rotation_quaternion().normalized())

# Upper arm and forearm angles measured forward from hanging straight down,
# then outward spread. Turn the whole arm with the palm so the wrist stays
# in line. The blade always exits the thumb side of the right fist.
func _arm(t: float, chest: Basis, side: String, angles: Vector3, yaw: float, drop: float, wrist: float) -> void:
	var sign_x := -1.0 if side == "Right" else 1.0
	var sweep := -sign_x * clampf(angles.x * 0.003, -0.15, 0.2)
	var shoulder: Basis = Basis(Vector3.UP, sweep) * Basis(Vector3.BACK, -sign_x * drop * DEG) * _rest[side + "Shoulder"].basis
	_key(side + "Shoulder", t, shoulder)
	_pose_arm(t, chest * shoulder, side, angles, yaw, wrist)

func _pose_arm(t: float, shoulder: Basis, side: String, angles: Vector3, yaw: float, wrist: float) -> void:
	var sign_x := -1.0 if side == "Right" else 1.0
	var plane := Basis(Vector3.UP, yaw * DEG) * Basis(Vector3.BACK, sign_x * angles.z * DEG)
	var upper := plane * Basis(Vector3.RIGHT, -angles.x * DEG)
	var lower := plane * Basis(Vector3.RIGHT, -angles.y * DEG)
	var hand := lower * Basis(Vector3.RIGHT, wrist * DEG)
	# At rest the two upper arms and palms point in opposite directions.
	var hanging := Basis(Vector3.BACK * -sign_x, Vector3.DOWN, Vector3.RIGHT * -sign_x)
	var arm := upper * hanging
	var offset: Vector3 = _rest[side + "Hand"].origin
	var fore := lower * Basis(Vector3.LEFT, Vector3.DOWN, Vector3.BACK)
	fore *= Basis(Quaternion(offset.normalized(), Vector3.UP))
	_key(side + "UpperArm", t, shoulder.inverse() * arm)
	_key(side + "LowerArm", t, arm.inverse() * fore)
	_key(side + "Hand", t, fore.inverse() * hand * hanging)

func _torso(t: float, pelvis: Basis, turn: Vector3) -> Basis:
	var chest := Basis(Vector3.RIGHT, turn.z * DEG) * Basis(Vector3.UP, turn.y * DEG)
	var twist := Basis.IDENTITY.slerp(pelvis.inverse() * chest, 1.0 / 3.0)
	for bone in SPINE: _key(bone, t, twist)
	var gaze := Basis(Vector3.UP, turn.y * DEG * 0.17) * Basis(Vector3.RIGHT, 0.045)
	var neck := Basis.IDENTITY.slerp(chest.inverse() * gaze, 0.5)
	_key("Neck", t, neck)
	_key("Head", t, neck)
	return chest

# Ankle offsets and pelvis positions in cm, scaled to the current skeleton.
# Foot vector components are sideways, lift above rest and forward.
func _body(t: float, center: Vector3, turn: Vector3, right: Vector3, left: Vector3, pitch: Vector2) -> Basis:
	var hip := center * (_scale * 0.01)
	var pelvis := Basis(Vector3.UP, turn.x * DEG)
	_clip.position_track_insert_key(_tracks.position, t, (_root.affine_inverse() * hip) / _scale)
	_key("Hips", t, _root.basis.inverse() * pelvis)
	for leg in _legs:
		var front: bool = leg.side == "Right"
		var foot := (right if front else left) * (_scale * 0.01)
		foot.y += leg.ankle.origin.y
		var yaw: float = (turn.x * 0.52 + leg.sign_x * 13.0) * DEG
		Steps.pose_leg(_clip, _tracks, leg, t, pelvis, hip + pelvis * leg.socket, foot, yaw, (pitch.x if front else pitch.y) * DEG)
	return _torso(t, pelvis, turn)

func _stance(n: String, empty := false) -> void:
	var alert := n == "Sword_Idle"
	var riding := n == "Ride"
	_clip.loop_mode = Animation.LOOP_LINEAR
	_clip.length = 3.2 if alert else 4.4
	for i in 97:
		var t := _clip.length * i / 96.0
		var phase := TAU * i / 96.0
		var breath := sin(phase)
		var drift := cos(phase + 0.3)
		var chest: Basis
		if riding:
			chest = _body(t, Vector3(0, 90 + breath, 0), Vector3(40, 22 + 2 * drift, 10), Vector3(-5, 6, 26), Vector3(5, 6, -26), Vector2.ZERO)
			_arm(t, chest, "Right", Vector3(-28, 4, 33 + drift * 3), -29, 5, 30)
			_arm(t, chest, "Left", Vector3(25, 68 + 4 * drift, 39), -12, 3, 5)
		elif alert:
			chest = _body(t, Vector3(1 + drift, 90 + breath, 1 + drift), Vector3(20, 15 + drift * 2, 6 - breath), Vector3(-19, 0, 19), Vector3(19, 0, -17), Vector2.ZERO)
			_arm(t, chest, "Right", Vector3(4 + drift * 3, 61 + breath * 4, 13), -9, 8, 34)
			_arm(t, chest, "Left", Vector3(-12, 65 + drift * 3, 12), -35, 7, 5)
		else:
			chest = _body(t, Vector3(4 + 1.8 * drift, 96 + 0.45 * breath, -1), Vector3(12, 8 + drift * 2, 2 - breath), Vector3(-15, 0, 10), Vector3(14, 0, -8), Vector2.ZERO)
			if empty: _arm(t, chest, "Right", Vector3(-7 + drift * 2, 15 + breath * 3, 9), 6, 13 - breath, 3)   # hanging loose, palm to the thigh
			else: _arm(t, chest, "Right", Vector3(-9 + drift * 2, 12 + breath * 3, 12), -11, 14 - breath, 35 + drift * 2)
			_arm(t, chest, "Left", Vector3(-8 - drift * 3, 17 - breath * 3, 8), -8, 13 - breath, 2)

# [time, hips, pelvis yaw / chest yaw / lean, right & left ankle,
#  toe pitches, sword arm, free arm, sword yaw / wrist bend / free arm yaw]
const AIR := {
	Leap = [
		[0.0, Vector3(0,83,3), Vector3(5,8,21), Vector3(-15,0,9), Vector3(14,0,-12), Vector2(0,18), Vector3(-26,12,16), Vector3(-38,23,14), Vector3(-19,32,-12)],
		[0.13, Vector3(0,98,1), Vector3(17,-14,14), Vector3(-15,29,25), Vector3(13,10,-29), Vector2(20,48), Vector3(-38,-6,25), Vector3(31,83,19), Vector3(-27,29,-12)],
		[0.32, Vector3(0,97,0), Vector3(26,-22,9), Vector3(-17,54,23), Vector3(13,25,-40), Vector2(25,58), Vector3(-41,-11,44), Vector3(50,91,28), Vector3(-33,20,-8)],
		[0.53, Vector3(0,96,0), Vector3(18,-8,6), Vector3(-15,40,22), Vector3(15,23,-34), Vector2(19,48), Vector3(-28,1,44), Vector3(28,65,41), Vector3(-32,27,6)]
	],
	Cloud_Step = [
		[0.0, Vector3(0,89,0), Vector3(18,-6,17), Vector3(-18,37,11), Vector3(16,23,-18), Vector2(14,35), Vector3(-28,9,38), Vector3(19,57,38), Vector3(-36,24,7)],
		[0.14, Vector3(0,99,0), Vector3(-21,32,12), Vector3(-13,15,-26), Vector3(22,58,22), Vector2(52,21), Vector3(15,68,31), Vector3(-38,-11,52), Vector3(-18,26,17)],
		[0.31, Vector3(0,98,0), Vector3(-33,46,5), Vector3(-16,29,-37), Vector3(26,63,18), Vector2(56,27), Vector3(37,74,45), Vector3(-42,-15,66), Vector3(-25,20,20)],
		[0.53, Vector3(0,96,0), Vector3(-15,21,6), Vector3(-16,23,-22), Vector3(20,40,17), Vector2(40,18), Vector3(9,43,48), Vector3(-10,22,55), Vector3(-28,28,13)]
	],
	Fall = [
		[0.0, Vector3(0,96,0), Vector3(10,6,6), Vector3(-17,19,14), Vector3(17,18,-22), Vector2(14,27), Vector3(-12,19,53), Vector3(1,34,58), Vector3(-30,32,18)],
		[0.24, Vector3(0,96,0), Vector3(13,9,9), Vector3(-17,4,13), Vector3(17,8,-15), Vector2(6,16), Vector3(-22,8,32), Vector3(8,46,37), Vector3(-25,30,0)],
		[0.7, Vector3(0,96,0), Vector3(13,9,8), Vector3(-17,4,13), Vector3(17,9,-15), Vector2(6,17), Vector3(-22,9,37), Vector3(7,44,42), Vector3(-26,30,0)]
	],
	Land = [
		[0.0, Vector3(0,92,0), Vector3(13,9,13), Vector3(-17,0,13), Vector3(17,0,-15), Vector2.ZERO, Vector3(-21,9,31), Vector3(9,43,36), Vector3(-25,30,0)],
		[0.085, Vector3(0,72,1), Vector3(13,3,33), Vector3(-17,0,13), Vector3(17,0,-15), Vector2.ZERO, Vector3(-42,1,30), Vector3(13,63,27), Vector3(-32,29,-15)],
		[0.26, Vector3(0,94,0), Vector3(13,8,4), Vector3(-17,0,13), Vector3(17,0,-15), Vector2.ZERO, Vector3(-17,5,14), Vector3(-6,24,11), Vector3(-20,34,-8)]
	],
	Mount = [
		[0.0, Vector3(0,96,0), Vector3(0,15,9), Vector3(-14,28,2), Vector3(14,29,-7), Vector2(32,26), Vector3(-5,30,42), Vector3(-6,36,49), Vector3(-25,29,14)],
		[0.18, Vector3(0,79,0), Vector3(40,28,19), Vector3(-5,6,26), Vector3(5,6,-26), Vector2.ZERO, Vector3(-32,2,54), Vector3(21,62,55), Vector3(-37,31,0)],
		[0.38, Vector3(0,90,0), Vector3(40,22,10), Vector3(-5,6,26), Vector3(5,6,-26), Vector2.ZERO, Vector3(-28,4,33), Vector3(25,68,39), Vector3(-29,30,-12)]
	]
}

func _air(n: String) -> void:
	var keys: Array = AIR[n]
	_clip.length = keys[-1][0]
	var frames := ceili(_clip.length * 60)
	var k := 0
	for i in frames + 1:
		var t := _clip.length * i / frames
		while k < keys.size() - 2 and t > keys[k + 1][0]: k += 1
		var u := inverse_lerp(keys[k][0], keys[k+1][0], t)
		var p := []
		for j in range(1, keys[k].size()):
			p.append(keys[k][j].cubic_interpolate(keys[k+1][j], keys[maxi(k-1,0)][j], keys[mini(k+2,keys.size()-1)][j], u))
		var chest := _body(t, p[0], p[1], p[2], p[3], p[4])
		_arm(t, chest, "Right", p[5], p[7].x, 5, p[7].y)
		_arm(t, chest, "Left", p[6], p[7].z, 4, 4)
