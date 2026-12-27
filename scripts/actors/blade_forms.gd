extends RefCounted
## Fighting forms. Each weapon has one form, and so do bare hands: a closed loop of moves on smooth curves
## (form_jian.gd, form_dao.gd, form_fist.gd). It is
## baked once per skeleton, with that body's own reach and stance, and cut into one clip per move. A move starts in the
## very pose and at the very speed the one before it ends, and the last flows into the first, so a chain never seams.
## Past its chain point every clip slows down, steps back into guard and stands: that is what a single tap shows.
##
## Form space: +Z ahead, +X to the fighter's left, centimetres for a body of motion scale 1, degrees.
const GRIP := 50.0                   # how far the hilt slants across the closed fist in guard
const FORMS := [preload("res://scripts/actors/form_jian.gd"), preload("res://scripts/actors/form_dao.gd"), preload("res://scripts/actors/form_fist.gd")]
const FPS := 60.0
const REACH := 54.0                 # the arm the wrist targets are written for

## A whole-body pose in form space.
class Pose:
	var face := 0.0                 # which way the body as a whole is turned: spins run on past 360
	var hip := Vector3.ZERO
	var pelvis := 0.0               # yaws of the model, not of the facing
	var chest := 0.0
	var bend := Vector2.ZERO        # lean ahead, tilt to the right
	var right := Vector4.ZERO       # wrist from the shoulder in the facing frame; w turns the elbow about that line
	var blade := Quaternion.IDENTITY   # +Z along the blade, -Y out of its edge, in the facing frame
	var grip := GRIP                # the hilt turns in the fist as the fingers open and close
	var left := Vector3.ZERO
	var hold := 0.0                 # 1: the left palm rides on the right wrist
	var elbow: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]  # bare hands, right and left: where the elbow points,
	var hand: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # and the hand: palm turned up, bent back, open (0 a fist, 1 a palm)
	var foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # right, left: where the ankle stands, y is lift
	var toe := [Vector2.ZERO, Vector2.ZERO]                   # yaw, pitch (heel up)

	func mix(b: Pose, w: float) -> Pose:
		var p := Pose.new()
		p.face = lerpf(face, b.face, w); p.hip = hip.lerp(b.hip, w); p.pelvis = lerpf(pelvis, b.pelvis, w); p.chest = lerpf(chest, b.chest, w)
		p.bend = bend.lerp(b.bend, w); p.right = right.lerp(b.right, w); p.blade = blade.slerp(b.blade, w); p.grip = lerpf(grip, b.grip, w); p.left = left.lerp(b.left, w); p.hold = lerpf(hold, b.hold, w)
		for i in 2: p.elbow[i] = elbow[i].lerp(b.elbow[i], w); p.hand[i] = hand[i].lerp(b.hand[i], w); p.foot[i] = foot[i].lerp(b.foot[i], w); p.toe[i] = (toe[i] as Vector2).lerp(b.toe[i], w)
		return p

var _scale: float
var _root: Transform3D
var _rest := {}
var _toes := {}
var _legs: Array
var _clip: Animation
var _tracks := {}
# the form being baked
var F: GDScript
var _t: PackedFloat32Array          # key times
var _q: Array[Quaternion]           # key blades
var _path: PackedVector2Array       # the ground the fighter's middle covers, per tick
var log_to: Array = []              # tools: one dictionary of measurements per baked tick
var measure := false

## The combo table the player fights with: when each move lands, chains and ends, and what it does.
static var _tables := {}
static func combo(form: int) -> Array:
	if not _tables.has(form):
		var out := []
		for m: Dictionary in FORMS[form].MOVES: out.append(_timed(FORMS[form], m, m.from, 0.0))
		_tables[form] = out
	return _tables[form]

## The first blow out of guard: the blade goes straight to where the form is `OPEN.y` in, and on from there.
static func opening(form: int) -> Dictionary:
	if not _tables.has(form + 10):
		var c := _timed(FORMS[form], FORMS[form].MOVES[0], FORMS[form].OPEN.y, FORMS[form].OPEN.x)
		c.anim += "_Open"; _tables[form + 10] = c
	return _tables[form + 10]

static func _timed(form: GDScript, m: Dictionary, from: float, ahead: float) -> Dictionary:
	var c := m.duplicate()
	c.hit = ahead + m.hit - from; c.chain = ahead + m.to - from; c.end = c.chain + form.SETTLE; c.length = c.chain + form.RECOVER
	return c

func build(lib: AnimationLibrary, skel: Skeleton3D, prefix: String) -> void:
	if lib.has_animation(prefix + FORMS[0].MOVES[0].anim): return
	_measure(skel)
	var guard := lib.get_animation("Sword_Idle")
	for form: GDScript in FORMS:
		take(form)
		for i in form.MOVES.size():
			_bake(lib, guard, prefix, i, false)
		_bake(lib, guard, prefix, 0, true)
		if form.BARE: _bake_guard(lib, guard, prefix + "Fist_Guard"); _bake_flying(lib, guard, prefix + "Fist_Fly")

func _measure(skel: Skeleton3D) -> void:
	_scale = skel.motion_scale
	var root := skel.get_bone_parent(skel.find_bone("Hips"))
	_root = skel.get_bone_global_rest(root) if root >= 0 else Transform3D.IDENTITY
	_legs = [_leg(skel, "Right"), _leg(skel, "Left")]
	for i in skel.get_bone_count():
		_rest[skel.get_bone_name(i)] = skel.get_bone_rest(i)

func _leg(skel: Skeleton3D, side: String) -> Dictionary:
	var foot := skel.find_bone(side + "Foot"); var toes := skel.find_bone(side + "Toes")
	var ankle := skel.get_bone_global_rest(foot)
	return {side = side, socket = skel.get_bone_rest(skel.find_bone(side + "UpperLeg")).origin,
		upper = skel.get_bone_rest(skel.find_bone(side + "LowerLeg")).origin.length(), lower = skel.get_bone_rest(foot).origin.length(), ankle = ankle,
		toes = skel.get_bone_global_rest(toes).basis if toes >= 0 else Basis.IDENTITY, ball = 0.13}

# ───────────── the form as curves ─────────────
func take(form: GDScript) -> void:
	F = form
	_t = PackedFloat32Array(); _q = []
	for k: Array in F.KEYS:
		_t.append(k[0])
		if not F.BARE: _q.append(_aim(k[5]))
	# the capsule glides along under the hips instead of following every sway
	var n := roundi(F.LOOP * FPS); var wide := int(F.GLIDE * FPS); var raw := PackedVector2Array()
	for i in range(-2 * wide, n + 2 * wide + 1):
		var h: Vector3 = _curve(2, i / FPS); raw.append(Vector2(h.x, h.z))
	for pass_ in 2:
		var out := PackedVector2Array()
		for i in raw.size():
			var s := Vector2.ZERO; var c := 0
			for j in range(maxi(0, i - wide / 2), mini(raw.size(), i + wide / 2 + 1)): s += raw[j]; c += 1
			out.append(s / c)
		raw = out
	_path = raw.slice(2 * wide, 2 * wide + n + 1)

## A blade written as yaw, elevation, roll of the edge.
static func _aim(b: Vector4) -> Quaternion:
	return (Basis(Vector3.UP, deg_to_rad(b.x)) * Basis(Vector3.RIGHT, -deg_to_rad(b.y)) * Basis(Vector3.BACK, deg_to_rad(b.z))).get_rotation_quaternion()

func ground(t: float) -> Vector2:
	var loop: float = F.LOOP; var travel: Vector3 = F.TRAVEL; var turns := floorf(t / loop); var f := (t - turns * loop) * FPS; var i := mini(int(f), _path.size() - 2)
	return _path[i].lerp(_path[i + 1], f - i) + Vector2(travel.x, travel.z) * turns

## Key k of a column, k running on through earlier and later rounds of the loop.
func _key_at(k: int, col: int) -> Variant:
	var n := _t.size(); var turn := floori(float(k) / n); var v: Variant = F.KEYS[k - turn * n][col]
	if turn != 0 and col == 2: v += F.TRAVEL * turn
	if turn != 0 and col == 1: v += F.TURN * turn
	return v
func _time_at(k: int) -> float:
	var n := _t.size(); var turn := floori(float(k) / n)
	return _t[k - turn * n] + turn * F.LOOP
func _quat_at(k: int) -> Quaternion:
	return _q[posmod(k, _q.size())]
func _span(t: float) -> int:
	var turn := floori(t / F.LOOP); var u: float = t - turn * F.LOOP
	var i := _t.bsearch(u, false) - 1
	return i + turn * _t.size()

func _curve(col: int, t: float) -> Variant:
	var i := _span(t); var a: Variant = _key_at(i, col); var b: Variant = _key_at(i + 1, col); var p: Variant = _key_at(i - 1, col); var q: Variant = _key_at(i + 2, col)
	var t0 := _time_at(i); var d := _time_at(i + 1) - t0; var w := (t - t0) / d
	if a is float or a is int: return cubic_interpolate_in_time(a, b, p, q, w, d, _time_at(i - 1) - t0, _time_at(i + 2) - t0)
	return a.cubic_interpolate_in_time(b, p, q, w, d, _time_at(i - 1) - t0, _time_at(i + 2) - t0)

func _blade(t: float) -> Quaternion:
	var i := _span(t); var t0 := _time_at(i); var d := _time_at(i + 1) - t0
	return _quat_at(i).spherical_cubic_interpolate_in_time(_quat_at(i + 1), _quat_at(i - 1), _quat_at(i + 2), (t - t0) / d, d, _time_at(i - 1) - t0, _time_at(i + 2) - t0).normalized()

## The body at a moment of the endless form. Hips lead, the chest follows, the arm after it, the blade last.
func pose(t: float) -> Pose:
	var p := Pose.new(); var lead: Vector4 = F.LEAD
	p.face = _curve(1, t)
	p.hip = _curve(2, t + lead.x)
	var low: Vector4 = _curve(3, t + lead.x); var high: Vector4 = _curve(3, t + lead.y)
	p.pelvis = float(_curve(1, t + lead.x)) + low.x
	p.chest = float(_curve(1, t + lead.y)) + high.y
	p.bend = Vector2(high.z, high.w)
	if F.BARE:
		var r: Vector3 = _curve(4, t); p.right = Vector4(r.x, r.y, r.z, 0); p.left = _curve(7, t)
		p.elbow = [_curve(5, t), _curve(8, t)]; p.hand = [_curve(6, t), _curve(9, t)]
		for i in 2: _step(p, i, t); _fly(p, i, t)
		return p
	p.right = _curve(4, t)
	p.blade = _blade(t - lead.z); var fist: Vector4 = _curve(5, t - lead.z); p.grip = clampf(fist.w, 15.0, 65.0)
	p.left = _curve(6, t - lead.w)
	for h: Array in F.HOLD:
		for turn: float in [-F.LOOP, 0.0, F.LOOP]:
			var s: float = t - turn
			p.hold = maxf(p.hold, smoothstep(h[0], h[0] + h[2], s) * (1.0 - smoothstep(h[1] - h[2], h[1], s)))
	for i in 2: _step(p, i, t)
	return p

## Feet stand where they are put until their next step: [lift, land, (x, height, z), yaw, heel, how far it bows on the way].
func _step(p: Pose, i: int, t: float) -> void:
	var steps: Array = F.FEET[i]; var n := steps.size()
	var k := n   # the last step begun by now, counting on from the round before
	while k > -n and _lift(steps, k) > t: k -= 1
	var s := _plant(steps, k); var was := _plant(steps, k - 1)
	var u := clampf((t - s.lift) / maxf(0.001, s.land - s.lift), 0.0, 1.0)
	var e := u * u * u * (10.0 - 15.0 * u + 6.0 * u * u)
	p.foot[i] = was.at.lerp(s.at, e) + s.arc * pow(sin(PI * u), 2.0)
	p.toe[i] = Vector2(lerpf(was.yaw, s.yaw, e), lerpf(was.heel, s.heel, e) + (28.0 * pow(sin(PI * minf(1.0, u * 1.35)), 2.0) * (1.0 - u) if s.arc.y > 0.0 else 0.0))
## A kick or a sweep: the foot leaves its steps for a curve of its own, and comes back to them where the curve ends.
func _fly(p: Pose, i: int, t: float) -> void:
	var turn := floorf(t / F.LOOP); var u: float = t - turn * F.LOOP
	for way: Dictionary in F.FLY:
		var k: Array = way.keys; var n := k.size()
		if way.foot != i or u < k[0][0] or u >= k[n - 1][0]: continue
		var j := 0
		while u >= k[j + 1][0]: j += 1
		var a: Array = k[j]; var b: Array = k[j + 1]; var d: float = b[0] - a[0]
		var before: Array = k[j - 1] if j > 0 else [a[0] - d, a[1], a[2]]; var after: Array = k[j + 2] if j + 2 < n else [b[0] + d, b[1], b[2]]
		var at: Vector3 = (a[1] as Vector3).cubic_interpolate_in_time(b[1], before[1], after[1], (u - a[0]) / d, d, before[0] - a[0], after[0] - a[0])
		var toe: Vector2 = (a[2] as Vector2).cubic_interpolate_in_time(b[2], before[2], after[2], (u - a[0]) / d, d, before[0] - a[0], after[0] - a[0])
		if way.has("about"): at = way.about + Vector3(sin(deg_to_rad(at.z)) * at.x, at.y, cos(deg_to_rad(at.z)) * at.x)
		p.foot[i] = Vector3(at.x, maxf(at.y, 0.0), at.z) + F.TRAVEL * turn; p.toe[i] = toe + Vector2(F.TURN * turn, 0)
func _lift(steps: Array, k: int) -> float:
	var turn := floori(float(k) / steps.size()); return steps[k - turn * steps.size()][0] + turn * F.LOOP
func _plant(steps: Array, k: int) -> Dictionary:
	var turn := floori(float(k) / steps.size()); var s: Array = steps[k - turn * steps.size()]
	return {lift = s[0] + turn * F.LOOP, land = s[1] + turn * F.LOOP, at = s[2] + F.TRAVEL * turn, yaw = s[3] + F.TURN * turn, heel = s[4], arc = s[5]}

## The guard every blow comes from and goes back to, standing at a spot and facing a way.
func stance(at: Vector2, face: float, g: Dictionary = F.GUARD) -> Pose:
	var p := Pose.new(); var o := Vector3(at.x, 0, at.y)
	p.face = face; p.hip = g.hip + o; p.pelvis = face + g.torso.x; p.chest = face + g.torso.y; p.bend = Vector2(g.torso.z, g.torso.w)
	p.left = g.left
	if F.BARE: p.right = Vector4(g.right.x, g.right.y, g.right.z, 0); p.elbow = [g.right_elbow, g.left_elbow]; p.hand = [g.right_hand, g.left_hand]
	else: p.right = g.right; p.blade = _aim(g.blade); p.grip = g.blade.w
	for i in 2: p.foot[i] = g.foot[i] + o; p.toe[i] = Vector2(face + g.toe[i], g.heel[i] if g.has("heel") else 0.0)
	return p

# ───────────── clips ─────────────
func _bake(lib: AnimationLibrary, guard: Animation, prefix: String, i: int, opening: bool) -> void:
	var m: Dictionary = F.MOVES[i]; var from: float = m.from; var ahead := 0.0
	if opening: ahead = F.OPEN.x; from = F.OPEN.y
	var chain: float = ahead + m.to - from; from -= ahead            # the form's clock reads from + t
	_blank(guard, chain + F.RECOVER)
	var start := ground(_wind(from, ahead) if opening else from); var moved := PackedVector2Array(); var fist := PackedFloat32Array()
	var last: float = from + chain + F.GLIDE_OUT                    # where the form's own clock comes to rest
	var home := stance(ground(last), roundf(pose(last).face / 360.0) * 360.0)
	var set_off := stance(start, 0.0)
	var n := ceili(_clip.length * FPS)
	for f in n + 1:
		var t := minf(f / FPS, _clip.length); var past := t - chain; var clock := from + t; var p: Pose
		if opening and t < ahead: clock = _wind(from + t, ahead - t)
		if past <= 0.0: p = pose(clock)
		else:
			clock = from + chain + F.GLIDE_OUT * (1.0 - exp(-past / F.GLIDE_OUT))
			p = pose(clock); var feet := [p.foot.duplicate(), p.toe.duplicate()]
			var w := _ease(past / (F.RECOVER * 0.86)); p = p.mix(home, w)
			p.right += m.get("clear", Vector4.ZERO) * sin(PI * w)     # round the head and the body on the way back
			p.left += m.get("clear_left", Vector3.ZERO) * sin(PI * w)
			var first := 0 if feet[0][0].y > feet[0][1].y or (feet[0][0].y == feet[0][1].y and feet[0][0].distance_to(home.foot[0]) > feet[0][1].distance_to(home.foot[1])) else 1
			for k in 2: _walk(p, k, feet[0][k], feet[1][k], home, (past / F.RECOVER - (0.04 if k == first else 0.36)) / 0.44)
		if opening and t < ahead:
			var w := _ease(t / ahead); var o := set_off.mix(p, w)
			if not F.BARE:
				var via: Dictionary = F.RAISE; var over := _aim(via.blade)     # the blade swings up past the shoulder, not through it
				o.right = set_off.right.lerp(via.right, w).lerp(via.right.lerp(p.right, w), w)
				o.blade = set_off.blade.slerp(over, w).slerp(over.slerp(p.blade, w), w)
				o.grip = lerpf(lerpf(set_off.grip, via.blade.w, w), lerpf(via.blade.w, p.grip, w), w)
			else: o.left += Vector3(21, 0, 12) * sin(PI * w)      # the hand goes round the ribs to the waist
			for k in 2: _walk(o, k, set_off.foot[k], set_off.toe[k], p, t / ahead)
			p = o
		var here := ground(clock); moved.append((here - start) * _scale * 0.01); fist.append(deg_to_rad(p.grip))
		_solve(t, p, here)
		if measure: log_to[-1].merge({clock = clock, move = i, opening = opening, past = past, pose = p})
	var name: String = prefix + m.anim + ("_Open" if opening else "")
	Rig.root_motion[name] = moved
	if not F.BARE: Rig.blade_grip[name] = fist
	lib.add_animation(name, _clip)

func _blank(guard: Animation, length: float) -> void:
	_clip = Animation.new(); _clip.length = length; _fingers = [{}, {}]; _shut = [-1.0, -1.0]
	for src in guard.get_track_count():
		var path := guard.track_get_path(src); var bone := path.get_subname(0); var type := guard.track_get_type(src); var tr := _clip.add_track(type)
		_clip.track_set_path(tr, path)
		if type == Animation.TYPE_POSITION_3D: _tracks.position = tr; continue
		_tracks[bone] = tr
		if F.BARE and _is_finger(bone): _fingers[0 if bone.begins_with("Right") else 1][bone] = _bare_finger(guard, bone); continue
		var half: Quaternion = _finger(guard, bone)
		if half != Quaternion.IDENTITY: _clip.rotation_track_insert_key(tr, 0, half)

## Waiting for the next blow with bare hands: the guard of the form, breathing.
func _bake_guard(lib: AnimationLibrary, guard: Animation, name: String) -> void:
	_blank(guard, 3.2); _clip.loop_mode = Animation.LOOP_LINEAR
	for f in 65:
		var t := f / 20.0; var b := 0.5 - 0.5 * cos(TAU * t / 3.2); var late := 0.5 - 0.5 * cos(TAU * (t / 3.2 - 0.08)); var p := stance(Vector2.ZERO, 0.0)
		p.hip += Vector3(0, -1.5 * b, 0.6 * b); p.bend.x -= 1.4 * b; p.right += Vector4(0, 1.3 * late, -0.7 * late, 0); p.left += Vector3(0, 1.1 * late, -0.4 * late)
		_solve(minf(t, 3.2), p, Vector2.ZERO)
		if measure: log_to.pop_back()
	lib.add_animation(name, _clip)

## Up out of the guard into the flying kick, and down again.
func _bake_flying(lib: AnimationLibrary, guard: Animation, name: String) -> void:
	_blank(guard, 0.6); var ground_pose := stance(Vector2.ZERO, 0.0); var flying := stance(Vector2.ZERO, 0.0, F.FLYING)
	for f in 37:
		var t := f / FPS; var up := _ease(t / 0.15) * (1.0 - _ease((t - 0.36) / 0.22)); var p := ground_pose.mix(flying, up)
		var kick := _ease((t - 0.04) / 0.13) * (1.0 - _ease((t - 0.33) / 0.2))      # the knee comes first, then the foot
		p.foot[1] = ground_pose.foot[1].lerp(Vector3(8, 70, 34), up).lerp(flying.foot[1], kick * up)
		_solve(minf(t, 0.6), p, Vector2.ZERO)
		if measure: log_to.pop_back()
	lib.add_animation(name, _clip)

var _fingers := [{}, {}]            # right, left: finger bone -> [closed, open]
var _shut := [-1.0, -1.0]           # how open each hand was when last written down
static func _is_finger(bone: String) -> bool: return "Thumb" in bone or "Distal" in bone or "Proximal" in bone or "Intermediate" in bone
## Bare hands close into a tight fist with the thumb across the fingers, or open into a palm with the fingers together.
func _bare_finger(guard: Animation, bone: String) -> Array:
	var rest: Quaternion = (_rest[bone].basis as Basis).get_rotation_quaternion()
	var grip := guard.rotation_track_interpolate(guard.find_track(NodePath("%GeneralSkeleton:" + bone.replace("Left", "Right")), Animation.TYPE_ROTATION_3D), 0)
	if bone.begins_with("Left"): grip = Quaternion(grip.x, -grip.y, -grip.z, grip.w)
	return [rest.slerp(grip, 1.0 if "Thumb" in bone else 1.18), rest.slerp(grip, 0.45 if "Thumb" in bone else 0.07)]
func _hand_shape(t: float, i: int, open: float) -> void:
	open = clampf(open, 0.0, 1.0)
	if absf(open - _shut[i]) < (0.04 if open > 0.0 and open < 1.0 else 0.0001): return
	for bone: String in _fingers[i]:
		var q: Array = _fingers[i][bone]
		if _shut[i] >= 0.0 and t > 0.02: _clip.rotation_track_insert_key(_tracks[bone], t - 1.0 / FPS, (q[0] as Quaternion).slerp(q[1], _shut[i]))
		_clip.rotation_track_insert_key(_tracks[bone], t, (q[0] as Quaternion).slerp(q[1], open))
	_shut[i] = open

## Before the opening blow the form's clock is only just starting to move.
func _wind(clock: float, left: float) -> float:
	return clock + left - 0.045 * (1.0 - exp(-left / 0.045))

## The right fist closes on the hilt. The left makes sword fingers (first two straight, the thumb over the others)
## or, for the saber, an open palm with the fingers together.
func _finger(guard: Animation, bone: String) -> Quaternion:
	if "Toes" in bone: return (_rest[bone].basis as Basis).get_rotation_quaternion() if _rest.has(bone) else Quaternion.IDENTITY
	if not ("Thumb" in bone or "Distal" in bone or "Proximal" in bone or "Intermediate" in bone): return Quaternion.IDENTITY
	var own := guard.find_track(NodePath("%GeneralSkeleton:" + bone), Animation.TYPE_ROTATION_3D)
	if bone.begins_with("Right"): return guard.rotation_track_interpolate(own, 0)
	var straight: Quaternion = (_rest[bone].basis as Basis).get_rotation_quaternion()
	if not F.SWORD_FINGERS: return straight if not "Thumb" in bone else straight.slerp(_fist(guard, bone), 0.4)
	return straight if "Index" in bone or "Middle" in bone else _fist(guard, bone)
func _fist(guard: Animation, bone: String) -> Quaternion:
	var q := guard.rotation_track_interpolate(guard.find_track(NodePath("%GeneralSkeleton:" + bone.replace("Left", "Right")), Animation.TYPE_ROTATION_3D), 0)
	return Quaternion(q.x, -q.y, -q.z, q.w)

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0); return u * u * u * (10.0 - 15.0 * u + 6.0 * u * u)
## Step a foot across to where another pose has it, lifting it only if it has a way to go.
func _walk(p: Pose, k: int, from: Vector3, toe: Vector2, to: Pose, u: float) -> void:
	var e := _ease(u); u = clampf(u, 0.0, 1.0); var far := Vector2(from.x - to.foot[k].x, from.z - to.foot[k].z).length()
	p.foot[k] = from.lerp(to.foot[k], e) + Vector3(0, minf(9.0, far * 0.35) * pow(sin(PI * u), 2.0), 0)
	p.toe[k] = toe.lerp(to.toe[k], e) + Vector2(0, minf(20.0, far * 0.7) * pow(sin(PI * u), 2.0) * (1.0 - u))

# ───────────── the body ─────────────
func _key(bone: StringName, t: float, b: Basis) -> void:
	_clip.rotation_track_insert_key(_tracks[bone], t, b.get_rotation_quaternion().normalized())
static func _yaw(deg: float) -> Basis: return Basis(Vector3.UP, deg_to_rad(deg))

func _solve(t: float, p: Pose, middle: Vector2) -> void:
	var unit := _scale * 0.01; var face := _yaw(p.face)
	var hip := (p.hip - Vector3(middle.x, 0, middle.y)) * unit
	var lean := Basis(face.x, deg_to_rad(p.bend.x)) * Basis(face.z, deg_to_rad(p.bend.y))
	var pelvis := Basis.IDENTITY.slerp(lean, 0.22) * _yaw(p.pelvis)
	var chest := lean * _yaw(p.chest)
	var stand := []
	for i in 2:
		var foot := (p.foot[i] - Vector3(middle.x, 0, middle.y)) * unit
		stand.append(_leg_to(t, _legs[i], pelvis, hip + pelvis * (_legs[i].socket as Vector3), foot, deg_to_rad(p.toe[i].x), deg_to_rad(p.toe[i].y)))
	_clip.position_track_insert_key(_tracks.position, t, (_root.affine_inverse() * hip) / _scale)
	_key("Hips", t, _root.basis.inverse() * pelvis)
	# the twist runs up the spine; the head keeps its eyes on the enemy and only whips round in a spin
	var twist := Basis.IDENTITY.slerp(pelvis.inverse() * chest, 1.0 / 3.0)
	for bone in ["Spine", "Chest", "UpperChest"]: _key(bone, t, twist)
	var away := deg_to_rad(-p.chest)
	var gaze := _yaw(p.chest) * Basis(Vector3.UP, deg_to_rad(66.0) * sin(away)) * Basis(Vector3.RIGHT, 0.07 + F.GAZE_DOWN)
	var neck := Basis.IDENTITY.slerp(chest.inverse() * gaze, 0.5)
	_key("Neck", t, neck); _key("Head", t, neck)
	# where the shoulders are
	var at: Vector3 = hip + pelvis * (_rest.Spine.origin as Vector3); var b := pelvis * twist
	at += b * (_rest.Chest.origin as Vector3); b = b * twist; at += b * (_rest.UpperChest.origin as Vector3)
	var info: Variant = {} if measure else null
	var r := face * Vector3(p.right.x, p.right.y, p.right.z)
	if F.BARE:
		for i in 2:
			_bare_arm(t, i, chest, at, face * p.left if i else r, face * p.elbow[i], p.hand[i], info); _hand_shape(t, i, p.hand[i].z)
		if measure:
			info.merge({t = t, hip = hip, feet = stand, chest = at, up = chest.y, face = p.face, head = at + chest * (_rest.Neck.origin as Vector3) + chest * (_rest.Head.origin as Vector3) + Vector3(0, 0.09, 0), middle = middle * unit})
			log_to.append(info)
		return
	var hand := _arm(t, "Right", chest, at, r, face * Basis(p.blade), p.right.w, info, p.grip)
	var l := face * p.left
	if p.hold > 0.0:   # the palm lies on the right wrist, or as far down the forearm as it can reach
		var elbow := _elbow; var above := (Vector3.UP * 0.6 + chest.x).slide((hand.origin - elbow).normalized()).normalized() * 0.06 * _scale
		var o := _shoulder(chest, "Left", l.normalized()); var from: Vector3 = at + chest * (_rest.LeftShoulder.origin as Vector3) + o * (_rest.LeftUpperArm.origin as Vector3)
		var arm: float = (_rest.LeftLowerArm.origin as Vector3).length() + (_rest.LeftHand.origin as Vector3).length()
		var target := Vector3.ZERO
		for k in 13:
			target = hand.origin.lerp(elbow, k * 0.06) + above
			if from.distance_to(target) < arm * 0.95: break
		l = l.lerp((target - from) / arm * REACH, p.hold)
	_arm(t, "Left", chest, at, l, null, 0.0, info)
	if measure:
		info.merge({t = t, hip = hip, feet = stand, chest = at, up = chest.y, face = p.face, hand = hand, head = at + chest * (_rest.Neck.origin as Vector3) + chest * (_rest.Head.origin as Vector3) + Vector3(0, 0.09, 0), middle = middle * unit})
		log_to.append(info)

## The collarbone slides ahead with the reach and lifts for high cuts.
func _shoulder(chest: Basis, side: String, axis: Vector3) -> Basis:
	var sign_x := -1.0 if side == "Right" else 1.0; var local := chest.inverse() * axis
	var sweep := -sign_x * clampf(local.z * 0.32, -0.18, 0.32); var lift := sign_x * clampf(local.y * 0.48, -0.13, 0.48)
	return chest * (Basis(Vector3.UP, sweep) * Basis(Vector3.BACK, lift) * (_rest[side + "Shoulder"].basis as Basis))

var _elbow := Vector3.ZERO      # of the arm solved last
## Two-link arm. The elbow hangs down and out of the way of the cut; `swivel` turns it about the line to the wrist.
func _arm(t: float, side: String, chest: Basis, at: Vector3, reach: Vector3, blade: Variant, swivel: float, info: Variant, grip := GRIP) -> Transform3D:
	var sign_x := -1.0 if side == "Right" else 1.0
	var upper: float = _rest[side + "LowerArm"].origin.length(); var forearm: Vector3 = _rest[side + "Hand"].origin; var lower := forearm.length()
	var axis := reach.normalized()
	var length := clampf(reach.length() / REACH, 0.32, 0.985) * (upper + lower)
	var along := (upper * upper - lower * lower + length * length) / (2.0 * length)
	# out to the side of the chest, whichever way the body is turned
	var out := chest.x * sign_x; var high := maxf(0.0, axis.y)     # and wide of the head when the hands are up
	var pole := Vector3(0, -1, 0) + out * (0.55 + 0.9 * high) + chest.z * 0.5 * high
	pole = pole.slide(axis).normalized().rotated(axis, deg_to_rad(swivel) * sign_x)
	var elbow := axis * along + pole * sqrt(maxf(0.0, upper * upper - along * along))
	var a := elbow.normalized(); var b := (axis * length - elbow).normalized()
	var normal := a.cross(b); normal = normal.normalized() if normal.length_squared() > 1e-8 else a.cross(pole).normalized()
	var arm := Basis(normal.cross(a) * -sign_x, a, normal * sign_x)
	var fore := Basis(normal, b, normal.cross(b)) * Basis(Quaternion(forearm.normalized(), Vector3.UP))
	var shoulder := _shoulder(chest, side, axis)
	_key(side + "Shoulder", t, chest.inverse() * shoulder)
	_key(side + "UpperArm", t, shoulder.inverse() * arm)
	var hand := Basis(-normal.cross(b), b, normal)
	if side == "Left": hand = hand * Basis(Vector3.RIGHT, -deg_to_rad(F.PALM))
	if blade != null:
		var way: Vector3 = blade.z; var edge: Vector3 = -blade.y
		hand = Basis(way, edge, way.cross(edge)) * Basis(Vector3.BACK, -deg_to_rad(grip))
		# the forearm turns over with the hand: half of it at the elbow, the rest at the wrist
		var rel := Basis(normal.cross(b), b, -normal).inverse() * hand; var q := rel.get_rotation_quaternion()
		var turn := wrapf(2.0 * atan2(q.y, q.w), -PI, PI)
		fore = Basis(b, turn * 0.5) * fore
		if info != null: info.fore = b; info.thumb = normal.cross(b); info.way = way; info.edge = edge; info.turn = rad_to_deg(turn); info.bend = rad_to_deg(acos(clampf(hand.y.dot(b), -1.0, 1.0))); info.bent = Vector2(hand.x.dot(b), hand.z.dot(b))
	_key(side + "LowerArm", t, arm.inverse() * fore)
	_key(side + "Hand", t, fore.inverse() * hand)
	var from: Vector3 = at + chest * (_rest[side + "Shoulder"].origin as Vector3) + shoulder * (_rest[side + "UpperArm"].origin as Vector3)
	_elbow = from + elbow
	if info != null: info[side.to_lower()] = [from, from + elbow, from + axis * length]
	return Transform3D(hand, from + axis * length)

## The arm of a bare hand: the wrist where it is asked for, the elbow on the side it points to. `shape`: how far the palm
## is turned up from facing inward, how far the wrist is bent back.
func _bare_arm(t: float, i: int, chest: Basis, at: Vector3, reach: Vector3, point: Vector3, shape: Vector3, info: Variant) -> void:
	var side: String = "Left" if i else "Right"; var sign_x := 1.0 if i else -1.0
	var upper: float = _rest[side + "LowerArm"].origin.length(); var forearm: Vector3 = _rest[side + "Hand"].origin; var lower := forearm.length()
	var axis := reach.normalized(); var length := clampf(reach.length() / REACH, 0.32, 0.985) * (upper + lower)
	var along := (upper * upper - lower * lower + length * length) / (2.0 * length)
	var pole := point.slide(axis).normalized(); var elbow := axis * along + pole * sqrt(maxf(0.0, upper * upper - along * along))
	var a := elbow.normalized(); var b := (axis * length - elbow).normalized(); var normal := pole.cross(axis).normalized()
	var arm := Basis(normal.cross(a) * -sign_x, a, normal * sign_x)
	var turn := -sign_x * deg_to_rad(shape.x)      # half of the turn of the hand comes from the elbow, the rest from the forearm
	var fore := Basis(b, turn * 0.5) * Basis(normal, b, normal.cross(b)) * Basis(Quaternion(forearm.normalized(), Vector3.UP))
	var hand := Basis(b, turn) * Basis(normal.cross(b) * -sign_x, b, normal * sign_x) * Basis(Vector3.RIGHT, -deg_to_rad(shape.y))
	var shoulder := _shoulder(chest, side, axis)
	_key(side + "Shoulder", t, chest.inverse() * shoulder); _key(side + "UpperArm", t, shoulder.inverse() * arm)
	_key(side + "LowerArm", t, arm.inverse() * fore); _key(side + "Hand", t, fore.inverse() * hand)
	if info != null:
		var from: Vector3 = at + chest * (_rest[side + "Shoulder"].origin as Vector3) + shoulder * (_rest[side + "UpperArm"].origin as Vector3)
		info[side.to_lower()] = [from, from + elbow, from + axis * length]; info[side.to_lower() + "_pole"] = pole; info[side.to_lower() + "_off"] = point.normalized().slide(axis).length()

## Two-link leg in the plane of the foot. A foot too far off to stand flat comes up on its ball.
func _leg_to(t: float, leg: Dictionary, pelvis: Basis, socket: Vector3, ground_at: Vector3, yaw: float, pitch: float) -> Array:
	var side: String = leg.side; var turn := Basis(Vector3.UP, yaw); var tall: float = leg.ankle.origin.y; var ball: float = leg.ball * _scale
	var most: float = (leg.upper + leg.lower) * 0.992; var target := Vector3.ZERO
	for i in 14:
		var tip := Basis(Vector3.RIGHT, pitch)
		target = ground_at + turn * (Vector3(0, 0, ball) + tip * Vector3(0, tall, -ball))
		if socket.distance_to(target) <= most or pitch > 1.05 or (F.BARE and ground_at.y > 0.25): break
		pitch += 0.075
	var axis := (target - socket).normalized(); var length := minf(socket.distance_to(target), most)
	var along: float = (leg.upper * leg.upper - leg.lower * leg.lower + length * length) / (2.0 * length)
	var bend := sqrt(maxf(0.0, leg.upper * leg.upper - along * along))
	# the knee points where the foot does, and a little where the hip does
	var knee_way := (turn.z + pelvis.z * 0.35).normalized()
	var across := axis.cross(knee_way).normalized()
	if F.BARE: across = -(turn.x + pelvis.x * 0.35).slide(axis).normalized()   # holds for a leg raised to the front as well
	var to_knee := axis * along + across.cross(axis) * bend
	var thigh := to_knee.normalized(); var calf := (axis * length - to_knee).normalized()
	var top := Basis(across, thigh, across.cross(thigh)); var bottom := Basis(-across, calf, -across.cross(calf))
	var shoe: Basis = turn * Basis(Vector3.RIGHT, pitch) * (leg.ankle.basis as Basis)
	_key(side + "UpperLeg", t, pelvis.inverse() * top)
	_key(side + "LowerLeg", t, top.inverse() * bottom)
	_key(side + "Foot", t, bottom.inverse() * shoe)
	if _tracks.has(side + "Toes"): _key(side + "Toes", t, shoe.inverse() * (turn * Basis(Vector3.RIGHT, lerpf(minf(pitch, 0.0), pitch * 0.6, smoothstep(0.0, 0.08, ground_at.y))) * (leg.toes as Basis)))
	return [socket, socket + to_knee, socket + axis * length, socket.distance_to(target) - length, pitch]
