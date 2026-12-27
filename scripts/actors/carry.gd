extends RefCounted
## Walking and running with a drawn sword. The captured gaits keep their legs, body and free arm; the sword arm is drawn
## here as a smooth swing against the free arm: elbow after shoulder, wrist after elbow. The fist holds the hilt upright
## (thumb to the guard), so the blade points ahead of the walker and never trails back like a reversed grip.
const DEG := PI / 180.0
const BODY := ["Hips", "Spine", "Chest", "UpperChest"]
const KEYS := 60
## degrees, [middle, swing]: upper arm ahead of straight down, forearm ahead of straight down, wrist bent down from square
## to the forearm; then how far the arm hangs out from the body and how far it turns outward.
const HOLD := {
	Walk = {upper = [-7.0, 11.0], fore = [15.0, 12.0], wrist = [35.0, 4.0], out = 13.0, turn = -10.0},
	Jog = {upper = [-17.0, 21.0], fore = [36.0, 17.0], wrist = [33.0, 6.0], out = 17.0, turn = -13.0},
	Sprint = {upper = [-22.0, 27.0], fore = [36.0, 22.0], wrist = [34.0, 7.0], out = 20.0, turn = -15.0},
}
## A closed fist round a hilt, degrees of bend from the open hand.
const FIST := {Proximal = 58.0, Intermediate = 78.0, Distal = 42.0}

static func apply(lib: AnimationLibrary) -> void:
	var rest := {}
	var profile := SkeletonProfileHumanoid.new()   # every imported character shares its rest pose
	for i in profile.bone_size: rest[String(profile.get_bone_name(i))] = profile.get_reference_pose(i)
	for n: String in lib.get_animation_list():
		if "Sword" in n or n == "Guard_Walk": close_fist(lib.get_animation(n), rest)
		if not "_Sword" in n: continue
		var kind := n.get_slice("_", 0)
		if kind in HOLD: _swing(lib.get_animation(n), HOLD[kind], rest)

static func _track(a: Animation, bone: String) -> int:
	return a.find_track(NodePath("%GeneralSkeleton:" + bone), Animation.TYPE_ROTATION_3D)

static func _only(a: Animation, tr: int, q: Quaternion) -> void:
	while a.track_get_key_count(tr) > 0: a.track_remove_key(tr, 0)
	a.rotation_track_insert_key(tr, 0.0, q)

static func close_fist(a: Animation, rest: Dictionary) -> void:
	for f: String in ["Index", "Middle", "Ring", "Little"]:
		for part: String in FIST:
			var bone := "Right" + f + part
			var tr := _track(a, bone)
			if tr >= 0: _only(a, tr, (rest[bone].basis * Basis(Vector3.RIGHT, FIST[part] * DEG)).get_rotation_quaternion())

static func _swing(a: Animation, hold: Dictionary, rest: Dictionary) -> void:
	var tracks := {}
	for b: String in ["RightUpperArm", "RightLowerArm", "RightHand"]:
		tracks[b] = _track(a, b)
		if tracks[b] < 0: return
	# where the free arm is in its swing: the sword arm goes the other way
	var wave := Vector2.ZERO
	for k in KEYS:
		var g := _global(a, BODY + ["LeftShoulder", "LeftUpperArm"], a.length * k / KEYS, rest)
		var d := g * Vector3.UP
		wave -= Vector2.from_angle(TAU * k / KEYS) * atan2(d.z, -d.y)
	var start := wave.angle()
	for b in tracks:
		while a.track_get_key_count(tracks[b]) > 0: a.track_remove_key(tracks[b], 0)
	for k in KEYS + 1:
		var t := a.length * k / KEYS
		var at := TAU * k / KEYS - start
		var chest := _global(a, BODY, t, rest)
		var frame := Basis(Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion(), 0.3))   # steadier than the chest itself
		var shoulder := chest * _local(a, "RightShoulder", t, rest)
		var upper: float = hold.upper[0] + hold.upper[1] * cos(at)
		var fore: float = hold.fore[0] + hold.fore[1] * cos(at - 0.45)
		var wrist: float = hold.wrist[0] + hold.wrist[1] * cos(at - 1.1)
		var plane := frame * Basis(Vector3.UP, (hold.turn + 3.0 * cos(at - 0.6)) * DEG) * Basis(Vector3.BACK, -hold.out * DEG)
		var low := plane * Basis(Vector3.RIGHT, -fore * DEG)
		var arm := plane * Basis(Vector3.RIGHT, -upper * DEG) * Basis(Vector3.BACK, Vector3.DOWN, Vector3.RIGHT)
		var elbow := low * Basis(Vector3.LEFT, Vector3.DOWN, Vector3.BACK)
		elbow *= Basis(Quaternion((rest.RightHand.origin as Vector3).normalized(), Vector3.UP))
		var hand := low * Basis(Vector3.RIGHT, wrist * DEG) * Basis(Vector3.BACK, Vector3.DOWN, Vector3.RIGHT)
		for q: Array in [["RightUpperArm", shoulder.inverse() * arm], ["RightLowerArm", arm.inverse() * elbow], ["RightHand", elbow.inverse() * hand]]:
			a.rotation_track_insert_key(tracks[q[0]], t, (q[1] as Basis).get_rotation_quaternion().normalized())

static func _local(a: Animation, bone: String, t: float, rest: Dictionary) -> Basis:
	var tr := _track(a, bone)
	return Basis(a.rotation_track_interpolate(tr, t)) if tr >= 0 else (rest[bone] as Transform3D).basis

static func _global(a: Animation, bones: Array, t: float, rest: Dictionary) -> Basis:
	var g := Basis.IDENTITY
	for b: String in bones: g *= _local(a, b, t, rest)
	return g
