extends RefCounted
## In-place guard footwork. Bake once per fighter using its imported leg lengths.
## The source block and the skeleton's rest transforms are read-only.

const DIRECTIONS := ["Forward", "ForwardLeft", "Left", "BackLeft", "Back", "BackRight", "Right", "ForwardRight"]
const SECTOR := TAU / 8.0
const FRAMES := 64

static func build(lib: AnimationLibrary, skel: Skeleton3D, prefix: String) -> void:
	if lib.has_animation(prefix + "Hold"): return
	var block := lib.get_animation("Sword_Block")
	# The body is in the common retargeted frame, with +Z forward and +X to the fighter's left.
	var root := skel.get_bone_parent(skel.find_bone("Hips"))
	var base := skel.get_bone_global_rest(root) if root >= 0 else Transform3D.IDENTITY
	var legs := measure_legs(skel)
	for i in DIRECTIONS.size() + 1:
		var hold := i == DIRECTIONS.size()
		var dir := Vector3.ZERO if hold else Vector3(sin(i * SECTOR), 0, cos(i * SECTOR))
		var name: String = prefix + ("Hold" if hold else DIRECTIONS[i])
		var clip := _cycle(block, base, skel.motion_scale, legs, dir)
		lib.add_animation(name, clip)

static func measure_legs(skel: Skeleton3D) -> Array:
	var legs := []
	for side: String in ["Left", "Right"]:
		var thigh := skel.find_bone(side + "UpperLeg")
		var shin := skel.find_bone(side + "LowerLeg")
		var foot := skel.find_bone(side + "Foot")
		legs.append({
			side = side, sign_x = 1.0 if side == "Left" else -1.0,
			socket = skel.get_bone_rest(thigh).origin,
			upper = skel.get_bone_rest(shin).origin.length(),
			lower = skel.get_bone_rest(foot).origin.length(),
			ankle = skel.get_bone_global_rest(foot)
		})
	return legs

static func _cycle(block: Animation, base: Transform3D, scale: float, legs: Array, dir: Vector3) -> Animation:
	var hold := dir == Vector3.ZERO
	var clip := Animation.new()
	clip.length = 2.4 if hold else 0.5
	clip.loop_mode = Animation.LOOP_LINEAR
	var stride := scale * lerpf(1.19, 0.91, absf(dir.x))
	if not hold: clip.set_meta("speed", stride / clip.length)
	var tracks := {}
	var guard := {}
	for src in block.get_track_count():
		var path := block.track_get_path(src)
		var bone := path.get_subname(0)
		var type := block.track_get_type(src)
		var tr := clip.add_track(type)
		clip.track_set_path(tr, path)
		clip.track_set_interpolation_loop_wrap(tr, false)
		if type == Animation.TYPE_POSITION_3D:
			tracks["position"] = tr
			continue
		var q := block.rotation_track_interpolate(src, 0.34)
		guard[bone] = Basis(q)
		tracks[bone] = tr
		if bone not in [&"Hips", &"Spine", &"Neck", &"LeftUpperArm", &"RightUpperArm",
				&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"RightUpperLeg", &"RightLowerLeg", &"RightFoot"]:
			clip.rotation_track_insert_key(tr, 0, q)
	# Keep the blade on target while weight transfers between the two feet.
	var upper: Basis = guard.Hips * guard.Spine
	for i in FRAMES + 1:
		var phase := float(i) / FRAMES
		var t := phase * clip.length
		var a := TAU * phase
		var shift := 0.009 * sin(a) if hold else 0.035 * sin(a)
		var bob := 0.005 * sin(a) if hold else -0.024 * cos(2 * a)
		var hip := Vector3(shift, scale * (0.88 if hold else 0.855) + bob, 0.0)
		var pelvis := Basis(Vector3.UP, 0.15 - 0.09 * dir.z * cos(a)) * Basis(Vector3.BACK, -shift)
		var torso := Basis(Vector3.RIGHT, 0.09 - bob * 0.6) * Basis(Vector3.UP, shift) * upper
		var chest: Basis = torso * guard.Chest * guard.UpperChest
		# Recover from the initial high parry. Look over the guard at the opponent.
		var gaze := Basis(Vector3.UP, -0.09 + shift) * Basis(Vector3.RIGHT, 0.08)
		_key(clip, tracks.Neck, t, chest.inverse() * gaze * guard.Head.inverse())
		var lower := Basis(Vector3.RIGHT, 0.43 + 0.025 * sin(a + 0.4))
		clip.position_track_insert_key(tracks.position, t, (base.affine_inverse() * hip) / scale)
		_key(clip, tracks.Hips, t, base.basis.inverse() * pelvis)
		_key(clip, tracks.Spine, t, pelvis.inverse() * torso)
		for leg in legs:
			var arm: String = leg.side + "UpperArm"
			var shoulder: Basis = chest * guard[leg.side + "Shoulder"]
			_key(clip, tracks[arm], t, shoulder.inverse() * lower * shoulder * guard[arm])
			var side: float = leg.sign_x
			var foot := Vector3(side * 0.264 * scale, leg.ankle.origin.y, -side * 0.105 * scale)
			var pitch := 0.0
			if not hold:
				# During support the foot travels exactly opposite the body. The returning
				# foot eases into and out of swing with the same velocity at both contacts.
				var p := fposmod(phase + (0.5 if side < 0 else 0.0), 1.0)
				var u := clampf(2.0 * p - 1.0, 0.0, 1.0)
				foot += dir * stride * (0.25 - p + smoothstep(0.0, 1.0, u))
				foot.y += 0.105 * scale * pow(sin(PI * u), 2)
				pitch = 0.16 * sin(TAU * u) * dir.z
			var yaw := 0.18 * side + dir.x * 0.12
			pose_leg(clip, tracks, leg, t, pelvis, hip + pelvis * leg.socket, foot, yaw, pitch)
	return clip

static func _key(clip: Animation, track: int, t: float, b: Basis) -> void:
	clip.rotation_track_insert_key(track, t, b.get_rotation_quaternion().normalized())

## Two-link solve in the plane of the knee. Local +Y follows each bone.
static func pose_leg(clip: Animation, tracks: Dictionary, leg: Dictionary, t: float, pelvis: Basis,
		socket: Vector3, target: Vector3, yaw: float, pitch: float) -> void:
	var side: String = leg.side
	var axis := (target - socket).normalized()
	var length := minf(socket.distance_to(target), leg.upper + leg.lower - 0.001)
	var along: float = (leg.upper * leg.upper - leg.lower * leg.lower + length * length) / (2 * length)
	var bend := sqrt(maxf(0, leg.upper * leg.upper - along * along))
	var across := axis.cross(Vector3.BACK.rotated(Vector3.UP, yaw)).normalized()
	var to_knee := axis * along + across.cross(axis) * bend
	var thigh := to_knee.normalized()
	var calf := (axis * length - to_knee).normalized()
	var top := Basis(across, thigh, across.cross(thigh))
	var bottom := Basis(-across, calf, -across.cross(calf))
	var shoe: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * leg.ankle.basis
	_key(clip, tracks[side + "UpperLeg"], t, pelvis.inverse() * top)
	_key(clip, tracks[side + "LowerLeg"], t, top.inverse() * bottom)
	_key(clip, tracks[side + "Foot"], t, bottom.inverse() * shoe)
