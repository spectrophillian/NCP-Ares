class_name ClothSim
extends SkeletonModifier3D
## Verlet cloth for the garment bone chains (cl_* bones built by tools/makehuman/hanfu.py).
## Each chain is a string of particles anchored at its animated root. The particles keep their
## lengths, are pulled softly toward the animated pose, and are pushed out of leg and torso
## capsules. The skirt chains are tied to their neighbours so the hem keeps its round shape.
## Simulation pauses beyond LOD_DIST from the camera.

const LOD_DIST := 16.0
const GRAVITY := Vector3(0, -9.8, 0)
const MARGIN := 0.04
const ITERS := 2
const LEG_FOLLOW := 0.8

class Chain:
	var bones: PackedInt32Array
	var lens: PackedFloat32Array
	var axes: PackedVector3Array    # each bone's direction to its child, in the bone's own space
	var p: PackedVector3Array      # world positions, bones.size() + 1 particles
	var prev: PackedVector3Array
	var stiff := 0.1               # per-frame pull toward the animated pose at 60 fps
	var damp := 0.92
	var collide := true
	var grav := 1.0
	var crad: Array = []
	var leg := -1                  # thigh bone the skirt chain partly follows
	var leg_w := PackedFloat32Array()
	var knee_height := 0.0
	var leg2 := -1                 # the other thigh, and how much of the follow it gets (front panels sit between the legs)
	var leg2_share := 0.0
	var rest_pts := PackedVector3Array()           # per particle: the radius each capsule may push it to (never inside its rest place)                # the animated shape already hangs; skirts only need a little extra weight
	var kind := ""

var chains: Array[Chain] = []
var rings: Array = []             # [chain a, chain b, rest distance per particle]
var caps: Array = []              # [bone a, bone b, radius]
var _skel: Skeleton3D
var _t := -1.0
var _reset := true
var wind := Vector3(0.6, 0, 0.3)
# Hero skirts use the original garment bind space. Retargeting pitches the pelvis
# relative to the thighs, which otherwise moves a long hem behind the calves.
var garment_skin: Skin
var long_robe := false             # one-piece robes (mc_* models): the skirt must open with a wide stance
var inertia := 0.15                # share of the character's own travel the cloth resists (1 = fully world-space)
var _last_root := Vector3.ZERO

func _ready() -> void:
	_skel = get_skeleton()
	if _skel == null: return
	var by_name := {}
	for b in _skel.get_bone_count():
		var n := _skel.get_bone_name(b)
		if not n.begins_with("cl_"): continue
		var base := n.substr(0, n.rfind("_"))
		if not by_name.has(base): by_name[base] = []
		by_name[base].append(b)
	var skirt := []
	var panels := {}
	for base: String in by_name:
		var c := Chain.new(); c.kind = base
		var ids: Array = by_name[base]
		var tip := -1
		for b in ids.duplicate():
			if _skel.get_bone_name(b).ends_with("_tip"): tip = b; ids.erase(b)
		if tip < 0 or ids.is_empty(): continue
		ids.sort_custom(func(a: int, b: int) -> bool: return int(_skel.get_bone_name(a).get_slice("_", _skel.get_bone_name(a).get_slice_count("_") - 1)) < int(_skel.get_bone_name(b).get_slice("_", _skel.get_bone_name(b).get_slice_count("_") - 1)))
		c.bones = PackedInt32Array(ids)
		for i in ids.size():
			var child: int = ids[i + 1] if i + 1 < ids.size() else tip
			var o := _skel.get_bone_rest(child).origin
			c.lens.append(o.length()); c.axes.append(o.normalized())
		if base.begins_with("cl_skirt"):
			c.stiff = 0.12; c.damp = 0.88; c.grav = 0.08; skirt.append(c)
		elif base.begins_with("cl_fp"):   # a skirt panel (see tools/makehuman/hanfu.py flaps)
			c.stiff = 0.13; c.damp = 0.87; c.grav = 0.1
			if not panels.has(base.left(8)): panels[base.left(8)] = []
			panels[base.left(8)].append(c)
		elif (garment_skin and base == "cl_hair") or (long_robe and base.begins_with("cl_hair")):
			# The high ponytail must recover quickly from turns and rolls.
			c.stiff = 0.19
			c.damp = 0.79
			c.grav = 0.32
		elif base.begins_with("cl_cape"):
			c.stiff = 0.045; c.damp = 0.9; c.grav = 0.6
		elif base.begins_with("cl_sleeve"):
			c.stiff = 0.07; c.damp = 0.88; c.grav = 0.15; c.collide = false
		else:
			c.stiff = 0.025; c.damp = 0.95
		chains.append(c)
	skirt.sort_custom(func(a: Chain, b: Chain) -> bool: return int(a.kind.trim_prefix("cl_skirt")) < int(b.kind.trim_prefix("cl_skirt")))
	for i in skirt.size():
		rings.append([skirt[i], skirt[(i + 1) % skirt.size()], PackedFloat32Array()])
	# a panel's chains hold its width; panels are free of each other, so a slit can open
	for key: String in panels:
		var ps: Array = panels[key]
		ps.sort_custom(func(a: Chain, b: Chain) -> bool: return int(a.kind.substr(8)) < int(b.kind.substr(8)))
		for i in ps.size() - 1: rings.append([ps[i], ps[i + 1], PackedFloat32Array()])
	for pair in [["LeftUpperLeg", "LeftLowerLeg", 0.1], ["RightUpperLeg", "RightLowerLeg", 0.1],
			["LeftLowerLeg", "LeftFoot", 0.075], ["RightLowerLeg", "RightFoot", 0.075], ["Hips", "Chest", 0.14]]:
		var a := _skel.find_bone(pair[0]); var b := _skel.find_bone(pair[1])
		if a >= 0 and b >= 0: caps.append([a, b, pair[2]])
	var thl := _skel.find_bone("LeftUpperLeg"); var thr := _skel.find_bone("RightUpperLeg")
	var to_bind := Transform3D.IDENTITY
	if garment_skin:
		var hips := _skel.find_bone("Hips")
		for i in garment_skin.get_bind_count():
			if garment_skin.get_bind_name(i) == &"Hips" or garment_skin.get_bind_bone(i) == hips:
				to_bind = (_skel.get_bone_global_rest(hips) * garment_skin.get_bind_pose(i)).affine_inverse()
				break
	for c in chains:
		var pts := PackedVector3Array()
		for b in c.bones: pts.append(_skel.get_bone_global_rest(b).origin)
		pts.append(_skel.get_bone_global_rest(c.bones[-1]) * (c.axes[-1] * c.lens[-1]))
		var panel := c.kind.begins_with("cl_fp")
		if garment_skin and panel:
			pts = to_bind * pts
			c.stiff = 0.29
			c.damp = 0.8
		c.rest_pts = pts
		if (c.kind.begins_with("cl_skirt") or panel) and thl >= 0 and thr >= 0:
			var hl := _skel.get_bone_global_rest(thl).origin; var hr := _skel.get_bone_global_rest(thr).origin
			var tip := pts[-1]
			var dl := Vector2(tip.x - hl.x, tip.z - hl.z).length(); var dr := Vector2(tip.x - hr.x, tip.z - hr.z).length()
			var follow := LEG_FOLLOW
			if panel:
				# the panel belongs to one leg: its name says which (cl_fp<group><F/B/S><L/R><n>)
				var left := c.kind[7] == "L"
				c.leg = thl if left else thr; c.leg2 = thr if left else thl
				c.leg2_share = 0.12
				if garment_skin:
					var shin := _skel.find_bone("LeftLowerLeg" if left else "RightLowerLeg")
					c.knee_height = _skel.get_bone_global_rest(shin).origin.y
				follow = {"F": 1.0, "B": 0.8, "S": 0.35}.get(c.kind[6], 0.8)
			else:
				c.leg = thl if dl < dr else thr
				c.leg2 = thr if dl < dr else thl
				var near := minf(dl, dr); var far := maxf(dl, dr)
				c.leg2_share = near * near / maxf(near * near + far * far, 1e-6)   # 0.5 right between the legs
			# panels in front of and behind the legs follow them; the ones over the hips barely move
			var hip := _skel.get_bone_global_rest(_skel.find_bone("Hips")).origin
			var dir := Vector2(tip.x - hip.x, tip.z - hip.z).normalized()
			var fb := absf(dir.y) if not panel else maxf(absf(dir.y), 0.6)
			if long_robe: fb = maxf(fb, 0.9); follow = 1.0
			# only the cloth below the hip joint swings with the thigh (a high-waisted skirt's top stays put)
			for k in pts.size():
				var below := clampf((hl.y - pts[k].y) / maxf(hl.y - tip.y, 0.05), 0.0, 1.0)
				c.leg_w.append(follow * fb * pow(below, 0.35 if panel or long_robe else 0.8))   # panels hug their thigh from just below the hip
		for k in pts.size():
			var rs := PackedFloat32Array()
			for cp in caps:
				var a := _skel.get_bone_global_rest(cp[0]).origin; var b := _skel.get_bone_global_rest(cp[1]).origin
				var ab := b - a
				var t := clampf((pts[k] - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
				rs.append(minf(cp[2] + MARGIN, maxf((pts[k] - (a + ab * t)).length() - 0.005, cp[2] * 0.7)))   # never so thin a leg pokes through
			c.crad.append(rs)

func _targets(c: Chain, xf: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	if c.kind.begins_with("cl_skirt") or c.kind.begins_with("cl_fp"):
		# a skirt hangs from the waist: it turns with the hips but doesn't tilt with them, or every hip
		# sway in an animation would swing the whole hem back and let the legs through the front
		var root_rest := _skel.get_bone_global_rest(c.bones[0]); var root_now := _skel.get_bone_global_pose(c.bones[0])
		var body := root_now * root_rest.affine_inverse()
		var fwd := body.basis * Vector3.FORWARD; fwd.y = 0.0
		var yaw := Basis.looking_at(fwd.normalized()) if fwd.length() > 0.05 else Basis.IDENTITY
		var hang := Transform3D(yaw, root_now.origin - yaw * c.rest_pts[0])
		for k in c.rest_pts.size(): out.append(xf * (hang * c.rest_pts[k]))
		if c.leg >= 0:
			var lx := _skel.get_bone_global_pose(c.leg) * _skel.get_bone_global_rest(c.leg).affine_inverse()
			var lx2 := _skel.get_bone_global_pose(c.leg2) * _skel.get_bone_global_rest(c.leg2).affine_inverse()
			var side := (yaw * Vector3.RIGHT).normalized()
			var front := yaw * Vector3.BACK
			var lift := (lx.basis * Vector3.DOWN).dot(front)
			for k in range(1, out.size()):
				if garment_skin and c.kind.begins_with("cl_fp"):
					# Drape down from the knee. Extending the thigh rotation through the
					# entire hem flings it upward during a high step or meditation.
					var p := c.rest_pts[k]
					p.y = maxf(p.y, c.knee_height)
					var d := lx * p - hang * p
					var leading := lift if c.kind[6] == "F" else -lift
					var follow := lerpf(0.35, 0.95, smoothstep(-0.2, 0.28, leading))
					d.y *= 0.74
					if c.kind[6] == "S": follow = 0.48
					d -= side * d.dot(side) * 0.32
					out[k] += xf.basis * d * follow
					continue
				var by_body := body * c.rest_pts[k]
				var d := (lx * c.rest_pts[k] - by_body) * (1.0 - c.leg2_share) + (lx2 * c.rest_pts[k] - by_body) * c.leg2_share
				# cloth swings with a leg's stride, but a wide stance shouldn't spread the panels apart
				d -= side * d.dot(side) * (0.25 if c.kind.begins_with("cl_fp") else 0.1 if long_robe else 0.65)   # a panel goes with its own leg
				out[k] = out[k] + xf.basis * d * c.leg_w[k]
		return out
	for i in c.bones.size():
		out.append(xf * _skel.get_bone_global_pose(c.bones[i]).origin)
	var last := _skel.get_bone_global_pose(c.bones[-1])
	out.append(xf * (last * (c.axes[-1] * c.lens[-1])))
	if c.leg >= 0:
		# skirt panels in front of / behind a leg are carried partly by that thigh
		var lx := _skel.get_bone_global_pose(c.leg) * _skel.get_bone_global_rest(c.leg).affine_inverse()
		var root_rest := _skel.get_bone_global_rest(c.bones[0]); var root_now := _skel.get_bone_global_pose(c.bones[0])
		var body := root_now * root_rest.affine_inverse()
		for k in range(1, out.size()):
			var by_leg := xf * (lx * c.rest_pts[k])
			var by_body := xf * (body * c.rest_pts[k])
			out[k] = out[k] + (by_leg - by_body) * c.leg_w[k]
	return out

func _process_modification() -> void:
	if _skel == null or chains.is_empty(): return
	var now := Time.get_ticks_usec() / 1e6
	var dt := clampf(now - _t, 0.0, 1.0 / 30.0) if _t > 0.0 else 0.0
	_t = now
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and (cam.global_position.distance_to(_skel.global_position) > LOD_DIST or not cam.is_position_in_frustum(_skel.global_position + Vector3.UP)):
		_reset = true
		return
	var xf := _skel.global_transform
	var sc := xf.basis.get_scale().x
	var all_t := []
	for c in chains: all_t.append(_targets(c, xf))
	if _reset or dt <= 0.0:
		for i in chains.size():
			chains[i].p = all_t[i].duplicate(); chains[i].prev = all_t[i].duplicate()
		for r in rings:
			var d := PackedFloat32Array()
			for k in r[0].p.size(): d.append(r[0].p[k].distance_to(r[1].p[k]))
			r[2] = d
		_reset = false
		_last_root = xf.origin
		if dt <= 0.0: return
	# capsule colliders in world space
	var cw := []
	for cp in caps:
		cw.append([xf * _skel.get_bone_global_pose(cp[0]).origin, xf * _skel.get_bone_global_pose(cp[1]).origin])
	# carry the particles along with most of the character's travel, so running doesn't sweep the skirt back
	var root := xf.origin
	var travel := root - _last_root
	_last_root = root
	# resist at most ~2 cm of travel a frame: at sword speed the cloth rides along instead of streaming off and
	# snapping back; a teleport (30 m+) carries everything over whole
	var resist := minf(travel.length() * inertia, 0.02) if travel.length() < 30.0 else 0.0
	var carry := travel - travel.normalized() * resist if travel.length() > 1e-6 else Vector3.ZERO
	for c in chains:
		for k in c.p.size():
			c.p[k] += carry; c.prev[k] += carry
	var t := Time.get_ticks_msec() / 1000.0
	var gust := wind * (0.6 + 0.4 * sin(t * 1.3) * sin(t * 0.37 + 1.0))
	for i in chains.size():
		var c: Chain = chains[i]; var tg: PackedVector3Array = all_t[i]
		if c.p[0].distance_to(tg[0]) > 2.0:
			c.p = tg.duplicate(); c.prev = tg.duplicate(); continue
		var pull := 1.0 - pow(1.0 - c.stiff, dt * 60.0)
		var damp := pow(c.damp, dt * 60.0)
		c.p[0] = tg[0]; c.prev[0] = tg[0]
		var acc := (GRAVITY * c.grav + gust * (2.5 if c.kind.begins_with("cl_rib") or c.kind.begins_with("cl_pibo") else 0.6)) * dt * dt
		for k in range(1, c.p.size()):
			var v := (c.p[k] - c.prev[k]) * damp
			v = v.limit_length(6.0 * dt)
			c.prev[k] = c.p[k]
			var np := c.p[k] + v + acc
			c.p[k] = np.lerp(tg[k], pull)
	for it in ITERS:
		for r in rings:
			var a: Chain = r[0]; var b: Chain = r[1]; var rest: PackedFloat32Array = r[2]
			for k in range(1, a.p.size()):
				var d := b.p[k] - a.p[k]; var l := d.length()
				if l < 1e-5: continue
				var lo := rest[k] * 0.7; var hi := rest[k] * 1.08
				var want := clampf(l, lo, hi)
				if want != l:
					var corr := d * ((l - want) / l * 0.5)
					a.p[k] += corr; b.p[k] -= corr
		for ch in chains.size():
			var c: Chain = chains[ch]; var tgs: PackedVector3Array = all_t[ch]
			for k in range(1, c.p.size()):
				var d := c.p[k] - c.p[k - 1]; var l := d.length()
				if l > 1e-5: c.p[k] = c.p[k - 1] + d * (c.lens[k - 1] * sc / l)
				if c.collide and it == ITERS - 1:
					var rs: PackedFloat32Array = c.crad[k]
					for ci in cw.size():
						if rs[ci] > 0.0: c.p[k] = _push_out(c.p[k], cw[ci][0], cw[ci][1], rs[ci] * sc, tgs[k])
	# never stray too far from the animated shape (keeps it stable and the legs covered)
	for i in chains.size():
		var c: Chain = chains[i]; var tg: PackedVector3Array = all_t[i]
		var reach := 0.0
		for k in range(1, c.p.size()):
			reach += c.lens[k - 1] * sc * (0.4 if c.kind.begins_with("cl_skirt") or c.kind.begins_with("cl_fp") else 0.9)
			var d := c.p[k] - tg[k]
			if d.length() > reach: c.p[k] = tg[k] + d.normalized() * reach
			if not c.p[k].is_finite(): c.p[k] = tg[k]; c.prev[k] = tg[k]
	# write the chains back as bone rotations, root first
	var inv := xf.affine_inverse()
	for c in chains:
		for k in c.bones.size():
			var b := c.bones[k]
			var g := _skel.get_bone_global_pose(b)
			var cur := (g.basis * c.axes[k]).normalized()
			var want := (inv.basis * (c.p[k + 1] - c.p[k])).normalized()
			if want.length_squared() < 0.5 or cur.dot(want) < -0.95: continue
			var q := Quaternion(cur, want)
			g.basis = Basis(q) * g.basis
			_skel.set_bone_global_pose(b, g)

## Push p out of the capsule a-b. `hint` (the animated target) says which side the cloth belongs on,
## so a particle that ended up behind a leg is sent back round to its own side rather than kept there.
static func _push_out(p: Vector3, a: Vector3, b: Vector3, r: float, hint: Vector3) -> Vector3:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	var c := a + ab * t
	var d := p - c; var l := d.length()
	if l >= r: return p
	var h := hint - c; h -= ab * (h.dot(ab) / maxf(ab.length_squared(), 1e-6))
	if h.length_squared() > 1e-6 and (l < 1e-6 or d.dot(h) < 0.0):
		return c + h.normalized() * r      # wrong side of the limb
	if l < 1e-6: return p
	return c + d * (r / l)
