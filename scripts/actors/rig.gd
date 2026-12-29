class_name Rig
extends Node3D
## A humanoid character: retargeted mannequin, generated clothing, weapons, merged animation library
## with root motion pulled out of the hips so the game moves the body.

static var library: AnimationLibrary
static var blade_grip := {}    # clip name -> PackedFloat32Array: how the hilt lies in the fist, radians at 60 Hz
static var root_motion := {}   # anim name -> PackedVector2Array (x,z displacement at 60 Hz, model space +Z forward)
const RM_RATE := 60.0
const EXTRACT := ["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C", "Sword_Regular_A_Rec", "Sword_Regular_B_Rec", "Sword_Regular_Combo",
	"Sword_Attack", "Sword_Dash_RM", "Roll", "Roll_RM", "Hit_Knockback", "Hit_Knockback_RM", "Melee_Hook", "Melee_Hook_Rec", "Death01",
	"Punch_Cross", "Punch_Jab", "Zombie_Scratch", "Jump_Start", "NinjaJump_Start", "OverhandThrow", "Spell_Simple_Shoot", "Sword_Block"]
const LOOPS := ["Sword_Idle", "Idle", "Jog_Fwd", "Sprint", "Walk", "Walk_Formal", "Jump", "NinjaJump_Idle", "Slide", "Sitting_Idle", "Spell_Simple_Idle",
	"Idle_FoldArms", "Idle_Talking", "Crouch_Idle", "Zombie_Idle", "Zombie_Walk_Fwd", "Idle_No", "Idle_Lantern", "Swim_Idle", "Swim_Fwd"]

static func build_library() -> void:
	if library: return
	library = AnimationLibrary.new()
	for p in ["res://assets/chars/UAL1.glb", "res://assets/chars/UAL2.glb"]:
		var s: Node = load(p).instantiate()
		var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
		for n in ap.get_animation_list():
			if library.has_animation(n): continue
			var a: Animation = ap.get_animation(n).duplicate(true)
			if n in LOOPS: a.loop_mode = Animation.LOOP_LINEAR
			if n in EXTRACT: _extract(n, a)
			library.add_animation(n, a)
		s.free()
	_compose("Guard_Walk", "Walk", "Sword_Block")
	# motion capture (tools/mocap): real people walking, running and fighting, under the same names and with the same hit moments
	if ResourceLoader.exists(MOCAP):
		var cap: AnimationLibrary = load(MOCAP)
		for n in cap.get_animation_list():
			var a: Animation = cap.get_animation(n).duplicate(true)
			if a.get_meta("extract", false): _extract(n, a)
			else: root_motion.erase(n)
			if library.has_animation(n): library.remove_animation(n)
			library.add_animation(n, a)
	Carry.apply(library)

## A new loop: the legs (and hips) of `legs`, the upper body held in the final pose of `upper`.
## Guarding while moving steps with real footwork instead of gliding in a static pose.
static func _compose(n: String, legs: String, upper: String) -> void:
	if not (library.has_animation(legs) and library.has_animation(upper)): return
	var a: Animation = library.get_animation(legs).duplicate(true)
	var u: Animation = library.get_animation(upper)
	var hold := u.length
	for tr in range(a.get_track_count() - 1, -1, -1):
		var bone := str(a.track_get_path(tr)).get_slice(":", 1)
		var up := false
		for k in ["Spine", "Chest", "Neck", "Head", "Shoulder", "Arm", "Hand", "Thumb", "Index", "Middle", "Ring", "Little"]:
			if k in bone: up = true; break
		if not up: continue
		var ut := u.find_track(a.track_get_path(tr), a.track_get_type(tr))
		if ut < 0: continue
		var typ := a.track_get_type(tr)
		var v: Variant
		match typ:
			Animation.TYPE_ROTATION_3D: v = u.rotation_track_interpolate(ut, hold)
			Animation.TYPE_POSITION_3D: v = u.position_track_interpolate(ut, hold)
			Animation.TYPE_SCALE_3D: v = u.scale_track_interpolate(ut, hold)
			_: continue
		while a.track_get_key_count(tr) > 0: a.track_remove_key(tr, 0)
		a.track_insert_key(tr, 0.0, v)
	a.loop_mode = Animation.LOOP_LINEAR
	library.add_animation(n, a)

static func _extract(n: String, a: Animation) -> void:
	var tr := a.find_track(NodePath("%GeneralSkeleton:Hips"), Animation.TYPE_POSITION_3D)
	if tr < 0: return
	var p0: Vector3 = a.position_track_interpolate(tr, 0.0)
	var samples := PackedVector2Array()
	var steps := int(a.length * RM_RATE) + 1
	for i in steps + 1:
		var p: Vector3 = a.position_track_interpolate(tr, minf(i / RM_RATE, a.length))
		samples.append(Vector2(p.x - p0.x, p.z - p0.z))
	root_motion[n] = samples
	for k in a.track_get_key_count(tr):
		var v: Vector3 = a.track_get_key_value(tr, k)
		a.track_set_key_value(tr, k, Vector3(p0.x, v.y, p0.z))

static func rm_at(n: String, t: float) -> Vector2:
	if not root_motion.has(n): return Vector2.ZERO
	var s: PackedVector2Array = root_motion[n]
	var f := clampf(t * RM_RATE, 0.0, s.size() - 1.001)
	var i := int(f)
	return s[i].lerp(s[i + 1], f - i)

static var _models := {}
## Load every MakeHuman character up front (during the loading screen) so spawns don't hitch.
static func preload_models() -> void:
	build_library()
	var d := DirAccess.open("res://assets/chars/mh")
	if d == null: return
	for f in d.get_files():
		if f.ends_with(".gltf"): _models[f.get_basename()] = load("res://assets/chars/mh/" + f)

# ───────────── instance ─────────────
var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var body_mat: ShaderMaterial
var mats: Array[Material] = []
var cur := ""
var weapon: Node3D
var back_sword: Node3D
var _last_rm := Vector2.ZERO
var look := {}
var is_hero := false
var practice_uniform := false
var textured := false   # an imported model (mc_*, nc_*) with its hair and clothes in one painted mesh
var is_cast := false    # one of the people of the valley (nc_*, see cast.gd): lighter than a hero, with a shader of its own
var is_mh := false   # a MakeHuman body (real skin, eyes and hair) instead of the mannequin
var head_off := Vector3.ZERO   # MakeHuman head bones sit higher in the skull: shift head attachments to match
var head_pts := PackedVector3Array()   # head vertices in the Head attachment frame (for fitting beards)
var torso_pts := PackedVector3Array()  # MakeHuman torso and hip vertices in skeleton space (for fitting the robe)
var arm_r := {}                         # "Left"/"Right" -> upper-arm radius (MakeHuman)
var _arm_pts := {"Left": PackedVector3Array(), "Right": PackedVector3Array()}
const EYE_Y := 0.098
const EYE_Z := 0.098
const MOCAP := "res://assets/chars/mocap.res"
const GuardSteps := preload("res://scripts/actors/guard_steps.gd")
const Travel := preload("res://scripts/actors/travel.gd")
const Carry := preload("res://scripts/actors/carry.gd")
static var _travel := {}
const BladeForms := preload("res://scripts/actors/blade_forms.gd")
const BladeTrail := preload("res://scripts/fx/blade_trail.gd")
var blade_prefix := ""
var _trail: BladeTrail
var _grip := 0.0         # how the hilt lies in the fist now, what is left over from the clip before, and how fast that goes
var _grip_rest := 0.0
var _grip_rate := 0.0
var _guard_prefix := ""
var _cadence: Array = []

## look: {female, robe, trim, pants, skin, hair, boots, hat, beard, sword, saber, mask, scale, sleeves, robe_len, crown}
func setup(l: Dictionary) -> void:
	look = l
	build_library()
	var mh: String = l.get("mh", "")
	var path := "res://assets/chars/mh/%s.gltf" % mh
	if mh == "" or "nomh" in OS.get_cmdline_user_args() or not ResourceLoader.exists(path):
		mh = ""; path = "res://assets/chars/Mannequin_F.glb" if l.get("female", false) else "res://assets/chars/UAL2.glb"
	is_mh = mh != ""
	is_cast = mh.begins_with("nc_")
	is_hero = mh.begins_with("hero_") or mh.begins_with("mc_")
	textured = mh.begins_with("mc_") or is_cast
	practice_uniform = mh.begins_with("hero_") or mh.begins_with("disciple")
	model = ((_models[mh] if _models.has(mh) else load(path)) as PackedScene).instantiate()
	model.rotation.y = PI
	add_child(model)
	scale = Vector3.ONE * l.get("scale", 1.0)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	if l.get("back_weapon", false):
		blade_prefix = (mh if mh != "" else path.get_file().get_basename()) + "_"
		BladeForms.new().build(library, skel, blade_prefix)
	if mh in CADENCE and library.has_animation("Sword_Block") and ResourceLoader.exists(MOCAP):
		_cadence = CADENCE[mh]
		_guard_prefix = "Guard_" + mh + "_"
		GuardSteps.build(library, skel, _guard_prefix)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size(): anim = aps[0]
	else:
		anim = AnimationPlayer.new(); model.add_child(anim); anim.root_node = NodePath("..")
	for lib in anim.get_animation_library_list(): anim.remove_animation_library(lib)
	if blade_prefix != "":
		if not _travel.has(blade_prefix):
			_travel[blade_prefix] = Travel.new().build(library, skel)
		anim.mixer_applied.connect(_hold_weapon)
		anim.add_animation_library("", _travel[blade_prefix])
	else:
		anim.add_animation_library("", library)
	anim.playback_default_blend_time = 0.15
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_dress(l)
	# clothes are layers a few millimetres apart: at the world's coarse detail setting the one beneath pokes through as grey patches
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false): g.lod_bias = 3.0 if is_cast else (5.0 if is_hero else 2.0)
	if (garments or textured) and not "nocloth" in OS.get_cmdline_user_args():
		cloth = ClothSim.new()
		cloth.long_robe = textured
		if practice_uniform: cloth.garment_skin = garments.skin
		skel.add_child(cloth)

func _bone_xf(name: String) -> Transform3D:
	return skel.get_bone_global_rest(skel.find_bone(name))

const FABRIC_DAMASK := preload("res://assets/textures/fabric/damask.png")
const FABRIC_BORDER := preload("res://assets/textures/fabric/border.png")
const FABRIC_WEAVE := preload("res://assets/textures/fabric/weave_n.png")
var garments: MeshInstance3D = null
var built_beard := false
var cloth: ClothSim = null

func _dress(l: Dictionary) -> void:
	var parts := skel.find_children("*", "MeshInstance3D", false, false)
	var body: MeshInstance3D = parts[0]
	for p: MeshInstance3D in parts:
		if p.name == "body": body = p
	var skin_tex: Texture2D = null
	if is_mh:
		var bm := body.mesh.surface_get_material(0) as BaseMaterial3D
		if bm: skin_tex = bm.albedo_texture
	if is_cast:   # everything they wear is in the paint
		body_mat = ShaderMaterial.new(); body_mat.shader = preload("res://shaders/cast.gdshader"); body_mat.set_shader_parameter("skin_tex", skin_tex)
		body_mat.set_shader_parameter("glow", l.get("glow", 0.0)); body_mat.set_shader_parameter("dye", l.get("dye", Color.WHITE)); body_mat.set_shader_parameter("dyed", l.get("dyed", 0.0))
		if l.has("aura"): body_mat.set_shader_parameter("aura_col", l.aura[0]); body_mat.set_shader_parameter("aura", l.aura[1])
		body.material_override = body_mat; mats.append(body_mat); _arm(l)
		return
	if is_mh:
		_mh_parts(parts, body, l)
		head_off = _measure_head(body)
	body_mat = ShaderMaterial.new(); body_mat.shader = preload("res://shaders/character.gdshader")
	if skin_tex:
		if practice_uniform: body_mat.set_shader_parameter("complexion", l.get("skin", Color("e6e3e1")))
		body_mat.set_shader_parameter("skin_tex", skin_tex); body_mat.set_shader_parameter("use_skin_tex", true)
	body_mat.set_shader_parameter("cloth_d", load("res://assets/textures/rough_linen/rough_linen_diff.jpg"))
	body_mat.set_shader_parameter("cloth_n", load("res://assets/textures/rough_linen/rough_linen_nor.jpg"))
	body.mesh = _recolor(body, l)
	if is_mh:
		for side in ["Left", "Right"]:
			var a := _bone_xf(side + "UpperArm").origin; var b := _bone_xf(side + "LowerArm").origin
			var r := 0.0
			for p: Vector3 in _arm_pts[side]:
				var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				if t > 0.12 and t < 0.9: r = maxf(r, p.distance_to(a.lerp(b, t)))
			arm_r[side] = r
	body.material_override = body_mat
	mats.append(body_mat)
	var robe: Color = l.get("robe", Color("8d7a5c")); var trim: Color = l.get("trim", Color("3a2a20"))
	var hair: Color = l.get("hair", Color("17130f"))
	if garments == null and not textured: _proc_clothes(l, robe, trim)
	var hm := Mats.plain(hair, 0.55, 0.0, "hair")
	_dress_head(l, hm, hair, trim)

func _proc_clothes(l: Dictionary, robe: Color, trim: Color) -> void:
	if l.get("robe_len", 0.85) > 0.0:
		var skirt := _skirt(l.get("robe_len", 0.85), l.get("flare", 0.33))
		skirt.material_override = _cloth(robe); add_child_skinned(skirt)
		var hem := _skirt(l.get("robe_len", 0.85), l.get("flare", 0.33) + 0.012, 0.92)
		hem.material_override = _cloth(trim); add_child_skinned(hem)
	# tunic over the torso, upper sleeves, sash, collar, cuffs, hair, hat
	var tunic := _tunic(l.get("female", false))
	tunic.material_override = _cloth(robe); add_child_skinned(tunic)
	_pm("Hips", _torus(0.215, 0.05, 1.0), _cloth(trim), Basis.IDENTITY.scaled(Vector3(1.0, 1.2, 0.8)), Vector3(0, 0.07, 0.0))
	for s: float in [-1.0, 1.0]:
		var cb := BoxMesh.new(); cb.size = Vector3(0.05, 0.34, 0.03)
		_pm("UpperChest", cb, _cloth(trim), Basis.from_euler(Vector3(-0.25, 0, s * 0.55)), Vector3(s * 0.055, 0.02, 0.155))
	for side in ["Left", "Right"]:
		var sgn := 1.0 if side == "Left" else -1.0
		var ua := CylinderMesh.new(); ua.top_radius = 0.085; ua.bottom_radius = 0.1; ua.height = 0.28
		if arm_r.get(side, 0.0) > 0.0:
			ua.top_radius = maxf(0.085, arm_r[side] + 0.022); ua.bottom_radius = maxf(0.1, arm_r[side] + 0.035); ua.radial_segments = 12; ua.cap_top = false; ua.cap_bottom = false
		_pa(side + "UpperArm", ua, _cloth(robe), Vector3(0, 0.15, 0))
		if l.get("sleeves", true):
			var cm := CylinderMesh.new(); cm.top_radius = 0.15; cm.bottom_radius = 0.075; cm.height = 0.3; cm.radial_segments = 14; cm.cap_top = false; cm.cap_bottom = false
			_pa(side + "LowerArm", cm, _cloth(robe), Vector3(0, 0.14, 0))
			var cr := CylinderMesh.new(); cr.top_radius = 0.155; cr.bottom_radius = 0.15; cr.height = 0.035; cr.radial_segments = 14; cr.cap_top = false; cr.cap_bottom = false
			_pa(side + "LowerArm", cr, _cloth(trim), Vector3(0, 0.29, 0))
		else:
			var wrap := CylinderMesh.new(); wrap.top_radius = 0.05; wrap.bottom_radius = 0.06; wrap.height = 0.14; wrap.radial_segments = 10
			_pa(side + "LowerArm", wrap, Mats.plain(Color("5a4a3a"), 0.9), Vector3(0, 0.18, 0))

func _dress_head(l: Dictionary, hm: Material, hair: Color, trim: Color) -> void:
	var fz := 0.02 if l.get("female", false) and not is_mh else 0.0   # the female mannequin head sits further forward
	if not is_mh:
		var cap := SphereMesh.new(); cap.radius = 0.1; cap.height = 0.2; cap.radial_segments = 24; cap.rings = 12
		_pm("Head", cap, hm, Basis(Vector3.RIGHT, -0.55) * Basis.IDENTITY.scaled(Vector3(0.98, 1.08, 1.16)), Vector3(0, 0.168, -0.035 + fz))
	for s: float in ([] if is_mh else [-1.0, 1.0]):
		var eye := SphereMesh.new(); eye.radius = 0.012; eye.height = 0.012
		_pm("Head", eye, Mats.plain(Color("120e0c"), 0.2), Basis.IDENTITY, Vector3(s * 0.031, EYE_Y, EYE_Z + fz * 1.1))
		var brow := BoxMesh.new(); brow.size = Vector3(0.036, 0.008, 0.012)
		_pm("Head", brow, hm, Basis(Vector3.BACK, s * 0.15), Vector3(s * 0.034, EYE_Y + 0.022, EYE_Z + 0.004 + fz * 1.1))
	match l.get("hat", ""):
		"douli":
			var hat := CylinderMesh.new(); hat.top_radius = 0.0; hat.bottom_radius = 0.34; hat.height = 0.17; hat.radial_segments = 24
			_pm("Head", hat, Mats.pbr("wood_floor_worn", 0.3, Color("c9a86a"), -1.0, "straw"), Basis.IDENTITY, Vector3(0, 0.25, -0.01))
		"band":
			if is_mh:
				_mh_band(Color("b02a1c"))
			else:
				_pm("Head", _torus(0.114, 0.012, 1.0), Mats.plain(Color("b02a1c"), 0.7), Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.125, -0.012))
		"demon":
			var crown := CylinderMesh.new(); crown.top_radius = 0.12; crown.bottom_radius = 0.09; crown.height = 0.12; crown.radial_segments = 6
			_pm("Head", crown, Mats.plain(Color("1a1214"), 0.4, 0.4), Basis.IDENTITY, Vector3(0, 0.25, -0.02))
			for s: float in [-1.0, 1.0]:
				var horn := CylinderMesh.new(); horn.top_radius = 0.0; horn.bottom_radius = 0.025; horn.height = 0.16
				_pm("Head", horn, Mats.plain(Color("2a1a1a"), 0.3), Basis(Vector3.BACK, s * -0.5), Vector3(s * 0.08, 0.3, -0.02))
		_ when is_mh and (is_hero or textured or not l.get("topknot", true)):
			pass
		_:
			var bun := SphereMesh.new(); bun.radius = 0.055; bun.height = 0.1
			_pm("Head", bun, hm, Basis.IDENTITY, Vector3(0, 0.235, -0.04))
			var guan := CylinderMesh.new(); guan.top_radius = 0.033; guan.bottom_radius = 0.043; guan.height = 0.055
			_pm("Head", guan, Mats.gold() if l.get("crown", false) else _cloth(trim), Basis.IDENTITY, Vector3(0, 0.275, -0.04))
			var pin := CylinderMesh.new(); pin.top_radius = 0.006; pin.bottom_radius = 0.006; pin.height = 0.16
			_pm("Head", pin, Mats.jade(), Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.275, -0.04))
	if (l.get("female", false) or l.get("long_hair", false)) and not is_mh:
		var tail := CylinderMesh.new(); tail.top_radius = 0.05; tail.bottom_radius = 0.012; tail.height = 0.55
		_pm("Head", tail, hm, Basis(Vector3.RIGHT, 0.2), Vector3(0, -0.06, -0.13))
	if built_beard:
		pass
	elif l.get("beard", false) and is_mh:
		_mh_beard(l.get("hair", Color("17130f")), l.get("beard_len", 0.2))
	elif l.get("beard", false):
		var beard := CylinderMesh.new(); beard.top_radius = 0.055; beard.bottom_radius = 0.0; beard.height = 0.34
		_pm("Head", beard, hm, Basis(Vector3.RIGHT, 0.25), Vector3(0, -0.07, 0.075))
	if l.get("mask", false) and is_mh and not head_pts.is_empty():
		_mh_mask()
	elif l.get("mask", false):
		var mask := SphereMesh.new(); mask.radius = 0.104; mask.height = 0.208; mask.is_hemisphere = true
		_pm("Head", mask, Mats.plain(Color("d9d2c6"), 0.3), Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.085, 0.015))
		for s: float in [-1.0, 1.0]:
			var e := SphereMesh.new(); e.radius = 0.016; e.height = 0.02
			_pm("Head", e, Mats.glow(Color("ff2a2a"), 6.0, 1.0, false), Basis.IDENTITY, Vector3(s * 0.035, 0.095, 0.11))
	_arm(l)

## What they hold, and what hangs across their back.
func _arm(l: Dictionary) -> void:
	if l.get("sword", false):
		weapon = _part(_attach("RightHand"), Rig.jian(), null, Transform3D.IDENTITY)
		_orient_weapon(weapon)
	elif l.get("saber", false):
		weapon = _part(_attach("RightHand"), Rig.saber(l.get("blade_scale", 1.0)), null, Transform3D.IDENTITY)
		_orient_weapon(weapon)
	elif l.get("crossbow", false):
		weapon = _part(_attach("RightHand"), Crossbow.build(), null, Transform3D.IDENTITY)
		_orient_weapon(weapon)
	elif l.has("tool"):   # an axe, a hammer: work, not war
		weapon = _part(_attach("RightHand"), Rig.hand_tool(l.tool), null, Transform3D.IDENTITY)
		_orient_weapon(weapon)
	if l.get("quiver", false): _part(_attach("Hips"), Crossbow.quiver(), null, Transform3D(_bone_xf("Hips").basis.inverse() * Basis.from_euler(Vector3(-0.35, 0, -0.12)), _bone_xf("Hips").basis.inverse() * Vector3(-0.2, 0.0, -0.06)))
	if weapon and not l.has("tool") and (l.get("back_weapon", false) or l.get("sheathed", false)):
		# the same blade in a scabbard across the back: hilt over the right shoulder, tip at the left hip
		var bw := Rig.jian() if l.get("sword", false) else Rig.saber(l.get("blade_scale", 1.0))
		bw.add_child(Blades.scabbard() if l.get("sword", false) else Blades.dao_scabbard())
		bw.get_node("Blade").visible = false
		var chest_bone := "UpperChest" if skel.find_bone("UpperChest") >= 0 else "Chest"
		var back_z := -0.17
		if torso_pts.size():
			var cz := 0.0
			for q: Vector3 in torso_pts: cz = minf(cz, q.z) if absf(q.y - _bone_xf(chest_bone).origin.y) < 0.08 else cz
			if cz < -0.05: back_z = cz - 0.06
		back_sword = _part(_attach(chest_bone), bw, null, Transform3D(_bone_xf(chest_bone).basis.inverse() * Basis.from_euler(Vector3(0.0, 0.0, PI * 0.78)),
			_bone_xf(chest_bone).basis.inverse() * Vector3(0.1, 0.2, back_z)))   # centred: the scabbard crosses the spine
		back_sword.visible = false

## A tool for the hand, its handle along y like a hilt.
static func hand_tool(kind: String) -> Node3D:
	var root := Node3D.new(); var wood := Mats.plain(Color("6a4a2c"), 0.8, 0.0, "handle"); var iron := Mats.plain(Color("6c7074"), 0.4, 0.7, "toolhead")
	var part := func(m: Mesh, mat: Material, at: Vector3, roll := 0.0) -> void:
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.position = at; mi.rotation.z = roll; root.add_child(mi)
	var shaft := CylinderMesh.new(); shaft.top_radius = 0.016; shaft.bottom_radius = 0.02; shaft.radial_segments = 7; shaft.height = 0.8 if kind == "axe" else (1.5 if kind == "broom" else 0.5); part.call(shaft, wood, Vector3(0, shaft.height * 0.5 - (0.45 if kind == "broom" else 0.12), 0))
	match kind:
		"axe":
			var head := PrismMesh.new(); head.size = Vector3(0.19, 0.17, 0.045); part.call(head, iron, Vector3(0.085, 0.6, 0), PI * 0.5); var poll := BoxMesh.new(); poll.size = Vector3(0.08, 0.075, 0.05); part.call(poll, iron, Vector3(-0.015, 0.6, 0))
		"hammer":
			var head := BoxMesh.new(); head.size = Vector3(0.2, 0.085, 0.085); part.call(head, iron, Vector3(0, 0.35, 0))
		"broom":
			var twigs := CylinderMesh.new(); twigs.top_radius = 0.13; twigs.bottom_radius = 0.03; twigs.height = 0.42; twigs.radial_segments = 8; part.call(twigs, Mats.plain(Color("a08a50"), 0.95, 0.0, "twigs"), Vector3(0, 1.2, 0))
	return root

## The hand blade hides and the one on the back shows while sheathed.
func set_sheathed(on: bool) -> void:
	if weapon: weapon.visible = not on
	if back_sword: back_sword.visible = on
	if on == empty_hand: return
	empty_hand = on
	if cur != "" and anim.has_animation(cur + "_Empty"):   # let go of a hilt that is no longer there (or take it again)
		var at := pos(); var k := anim.speed_scale
		anim.play(_clip(cur), 0.25); anim.seek(at, true); anim.speed_scale = k
var empty_hand := false
## The clip that shows a move: some have a version for a hand without a sword.
func _clip(n: String) -> String:
	return n + "_Empty" if empty_hand and anim.has_animation(n + "_Empty") else n

## Where this skull sits in its Head bone's frame, relative to the mannequin's.
func _measure_head(body: MeshInstance3D) -> Vector3:
	var hi := skel.find_bone("Head")
	var skin := body.skin
	var head_bind := -1
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0: bone = skel.find_bone(skin.get_bind_name(i))
		if bone == hi: head_bind = i
	if head_bind < 0: return Vector3.ZERO
	# vertices in the head bone's frame as skinning sees them, then expressed in the rest-global axes _pm uses
	var to_bone := skin.get_bind_pose(head_bind)
	var axes := skel.get_bone_global_rest(hi).basis
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := b.size() / v.size()
	var top := -9.0; var back := 9.0
	for i in v.size():
		var best := 0; var bw := -1.0
		for k in per:
			if w[i * per + k] > bw: bw = w[i * per + k]; best = b[i * per + k]
		if best != head_bind: continue
		var lp := axes * (to_bone * v[i])
		head_pts.append(lp)
		top = maxf(top, lp.y); back = minf(back, lp.z)
	# reference: the UAL mannequin's skull spans top 0.26, back -0.117 (anchor on the back: the nose skews the front)
	return Vector3(0, top - 0.26, back + 0.117)

static var _strands: ImageTexture
## Vertical hair strands with ragged tips, for beard cards.
static func strand_tex() -> ImageTexture:
	if _strands: return _strands
	var w := 64; var h := 256
	var img := Image.create(w, h, true, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var cols := []
	for x in w: cols.append([rng.randf_range(0.55, 1.0), rng.randf_range(0.6, 1.0), rng.randf_range(0.3, 1.0)])
	for y in h:
		var v := float(y) / h
		for x in w:
			var c: Array = cols[x]
			var tip: float = c[1]   # where this strand ends
			var a := (1.0 - smoothstep(tip - 0.25, tip, v)) * float(c[2] > 0.35 or v < 0.4)
			a *= 0.75 + 0.25 * sin(x * 1.7 + v * 9.0)
			img.set_pixel(x, y, Color(c[0], c[0], c[0], clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	_strands = ImageTexture.create_from_image(img)
	return _strands

## A bone-white demon mask fitted over the measured face, with glowing eye slits.
func _mh_mask() -> void:
	var nose := Vector3(0, 0, -9); var cz := 0.0
	for p in head_pts:
		cz += p.z
		if absf(p.x) < 0.012 and p.z > nose.z: nose = p
	cz /= head_pts.size()
	var hw := 0.0
	for p in head_pts:
		if absf(p.y - nose.y - 0.02) < 0.02 and p.z > cz: hw = maxf(hw, absf(p.x))
	# a low-poly shell over the face: for each grid point the most forward skin point nearby, pushed out
	var nx := 8; var ny := 8
	var y0 := nose.y - 0.055; var y1 := nose.y + 0.075
	var grid := []
	for j in ny + 1:
		var row := []
		for i in nx + 1:
			var x := lerpf(-hw - 0.004, hw + 0.004, float(i) / nx); var y := lerpf(y0, y1, float(j) / ny)
			var z := cz; var best := 9.0
			for p in head_pts:   # the proxy face is sparse: take the nearest front point
				if p.z < cz: continue
				var d := Vector2(p.x - x, p.y - y).length() - (p.z - cz) * 0.15
				if d < best: best = d; z = p.z
			# round the outline: the corners fold back
			var e := maxf(absf(float(i) / nx * 2.0 - 1.0), absf(float(j) / ny * 2.0 - 1.0))
			row.append(Vector3(x, y, maxf(z, cz) + 0.012 - smoothstep(0.7, 1.0, e) * 0.02))
		grid.append(row)
	for it in 2:   # soften the sampled relief
		var g2 := []
		for j in ny + 1:
			var row := []
			for i in nx + 1:
				var acc: Vector3 = grid[j][i] * 2.0; var cnt := 2.0
				for o in [[0, 1], [0, -1], [1, 0], [-1, 0]]:
					var jj: int = j + o[0]; var ii: int = i + o[1]
					if jj >= 0 and jj <= ny and ii >= 0 and ii <= nx: acc += grid[jj][ii]; cnt += 1.0
				var p: Vector3 = grid[j][i]
				row.append(Vector3(p.x, p.y, (acc / cnt).z))
			g2.append(row)
		grid = g2
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny:
		for i in nx:
			var q: Array = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var u := (float(i) + 0.5) / nx * 2.0 - 1.0; var v := (float(j) + 0.5) / ny
			# eye holes, and red war paint down the cheeks and across the brow
			var eye := absf(absf(u) - 0.42) < 0.2 and absf(v - 0.72) < 0.08
			if eye: continue
			var paint := (absf(absf(u) - 0.42) < 0.14 and v < 0.62 and v > 0.2) or (v > 0.86 and absf(u) < 0.8)
			var col := Color("8a1610") if paint else Color("d9d2c6")
			for t in [[0, 2, 1], [0, 3, 2]]:
				for k in t:
					st.set_color(col); st.add_vertex(q[k])
	st.generate_normals()
	var mm := StandardMaterial3D.new(); mm.vertex_color_use_as_albedo = true; mm.vertex_color_is_srgb = true; mm.roughness = 0.5; mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mask := MeshInstance3D.new(); mask.mesh = st.commit(); mask.material_override = mm
	var att := _attach("Head")
	var to_bone := _bone_xf("Head").basis.inverse()
	mask.transform = Transform3D(to_bone, Vector3.ZERO)
	att.add_child(mask)
	for s: float in [-1.0, 1.0]:
		var e := SphereMesh.new(); e.radius = 0.011; e.height = 0.008; e.radial_segments = 6; e.rings = 2
		var eye := MeshInstance3D.new(); eye.mesh = e; eye.material_override = Mats.glow(Color("ff2a2a"), 6.0, 1.0, false)
		eye.transform = Transform3D(to_bone, to_bone * Vector3(s * 0.42 * (hw + 0.004), lerpf(y0, y1, 0.72), nose.z - 0.025))
		att.add_child(eye)

## A cloth headband traced around the skull just above the brows.
func _mh_band(col: Color) -> void:
	if head_pts.is_empty(): return
	var nose := Vector3(0, 0, -9); var top := -9.0
	for p in head_pts:
		top = maxf(top, p.y)
		if absf(p.x) < 0.012 and p.z > nose.z: nose = p
	var y_front := nose.y + 0.068   # forehead
	var y_back := y_front - 0.035   # slopes down to the nape
	var cz := 0.0
	for p in head_pts: cz += p.z
	cz /= head_pts.size()
	var n := 40; var ring := []
	for i in n + 1:
		var a := TAU * i / n
		var dir := Vector2(sin(a), cos(a))
		var y := lerpf(y_back, y_front, cos(a) * 0.5 + 0.5)
		var r := 0.0
		for p in head_pts:
			if absf(p.y - y) > 0.012: continue
			var d := Vector2(p.x, p.z - cz)
			if d.normalized().dot(dir) > 0.985: r = maxf(r, d.length())
		ring.append([dir, y, r])
	# fill gaps (hair-covered back of the head may be sparse)
	for i in ring.size():
		if ring[i][2] <= 0.0: ring[i][2] = 0.085
	# the skull is sparse where the hair cap replaced the scalp: smooth the ring and sit it on the hair
	for it in 4:
		var rs := []
		for i in ring.size(): rs.append(maxf(ring[i][2], (ring[(i + n - 1) % (n + 1)][2] + ring[i][2] * 2.0 + ring[(i + 1) % (n + 1)][2]) * 0.25))
		for i in ring.size(): ring[i][2] = rs[i]
	for i in ring.size(): ring[i][2] += lerpf(0.002, 0.02, 0.5 - 0.5 * cos(TAU * i / n))   # over the hair at the back
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hh := 0.011
	for i in n:
		var q := []
		for k in [i, i + 1]:
			var d: Vector2 = ring[k][0]; var r: float = ring[k][2] + 0.006
			var c := Vector3(d.x * r, ring[k][1], cz + d.y * r)
			q.append([c + Vector3(0, hh, 0), c - Vector3(0, hh, 0), Vector3(d.x, 0, d.y)])
		for tri in [[q[0][0], q[0][1], q[1][0]], [q[1][0], q[0][1], q[1][1]]]:
			for vv in tri:
				st.set_normal(q[0][2]); st.add_vertex(vv)
	# two tails at the back
	for s: float in [-1.0, 1.0]:
		var b: Array = ring[n / 2]
		var bd: Vector2 = b[0]
		var c := Vector3(bd.x * (b[2] + 0.01) + s * 0.012, b[1], cz + bd.y * (b[2] + 0.01))
		var dn := Vector3(s * 0.03, -0.16, -0.05)
		for vv in [c + Vector3(-0.012, 0, 0), c + Vector3(0.012, 0, 0), c + dn, c + Vector3(0.012, 0, 0), c + dn + Vector3(0.02, 0, 0), c + dn]:
			st.set_normal(Vector3(0, 0, -1)); st.add_vertex(vv)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _cloth(col)
	var att := _attach("Head")
	mi.transform = Transform3D(_bone_xf("Head").basis.inverse(), Vector3.ZERO)
	att.add_child(mi)

## A wispy beard and moustache of hair cards hung along the traced jawline, in the head's frame.
func _mh_beard(col: Color, length: float) -> void:
	if head_pts.is_empty(): return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a card of strands that narrows towards its tip
	var card := func(top: Vector3, down: Vector3, side: Vector3, width: float, u0: float, taper := 0.35) -> void:
		var a := top - side * width; var b := top + side * width
		var c := top + down - side * width * taper; var d := top + down + side * width * taper
		var nrm := side.cross(down).normalized()
		for p in [[a, Vector2(u0, 0)], [b, Vector2(u0 + 0.3, 0)], [c, Vector2(u0, 1)], [b, Vector2(u0 + 0.3, 0)], [d, Vector2(u0 + 0.3, 1)], [c, Vector2(u0, 1)]]:
			st.set_normal(nrm); st.set_uv(p[1]); st.add_vertex(p[0])
	# head centre axis, nose tip and the jawline (lowest face vertex per angle)
	var cz := 0.0; var nose := Vector3(0, 0, -9)
	for p in head_pts:
		cz += p.z
		if absf(p.x) < 0.012 and p.z > nose.z: nose = p
	cz /= head_pts.size()
	var bins := 13; var jaw := []
	for i in bins: jaw.append(Vector3(0, 9, 0))
	for p in head_pts:
		if p.y > nose.y - 0.02: continue
		var ang := atan2(p.x, p.z - cz)
		var k := int(round((ang / 1.25 * 0.5 + 0.5) * (bins - 1)))
		if k < 0 or k >= bins: continue
		if p.y < jaw[k].y: jaw[k] = p
	for i in bins:
		var j: Vector3 = jaw[i]
		if j.y > 5.0: continue
		var t := (i - (bins - 1) * 0.5) / ((bins - 1) * 0.5)
		var ang := t * 1.25
		var out := Vector3(sin(ang), 0, cos(ang))
		var side := Vector3(cos(ang), 0, -sin(ang))
		var hang := length * (1.0 - absf(t) * 0.7)
		var top := j + Vector3(0, 0.022, 0) + out * 0.004
		var down := Vector3(0, -hang, hang * 0.5) + out * 0.02
		# converge towards the chin so the beard comes to a point
		var to_mid := Vector3(-j.x, 0, 0) * 0.6
		for layer in 4:
			card.call(top - out * 0.005 * layer + Vector3(0, -0.005 * layer, 0), down * (1.0 - layer * 0.12) + to_mid, side, 0.026, fmod(i * 0.37 + layer * 0.29, 0.7), 0.3)
	# moustache: drooping strands from under the nose
	for s: float in [-1.0, 1.0]:
		var top := nose + Vector3(s * 0.014, -0.022, -0.006)
		card.call(top, Vector3(s * 0.036, -0.045 - length * 0.08, 0.0), Vector3(1, 0, -s * 0.5).normalized(), 0.007, 0.5, 0.2)
	var hm := ShaderMaterial.new(); hm.shader = preload("res://shaders/hair.gdshader")
	hm.set_shader_parameter("tex", Rig.strand_tex()); hm.set_shader_parameter("hair_col", col); hm.set_shader_parameter("cut", 0.3)
	mats.append(hm)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = hm
	var att := _attach("Head")
	mi.transform = Transform3D(_bone_xf("Head").basis.inverse(), Vector3.ZERO)
	att.add_child(mi)

## MakeHuman parts: tint hair, brows and lashes with the look's hair colour; keep eyes and teeth.
## Fabric materials for the Blender-built hanfu (surfaces are named by their g_* material).
func _garments(p: MeshInstance3D, l: Dictionary) -> void:
	var robe: Color = l.get("robe", Color("8d7a5c")); var trim: Color = l.get("trim", Color("3a2a20"))
	var inner: Color = l.get("inner", Color("ebe5d6"))
	var skirt: Color = l.get("skirt", robe.lerp(Color("f2efe6"), 0.55))
	var pants: Color = l.get("pants", (l.get("robe", Color("8d7a5c")) as Color).darkened(0.45))
	var hue_lift := func(c: Color, k: float) -> Color: return c.lerp(Color(1, 0.97, 0.88), k)
	var sash: Color = l.get("sash", trim)
	var leather: Color = l.get("leather", Color("3d2b1f"))
	var cape: Color = l.get("cape", robe.darkened(0.25))
	var thread: Color = l.get("thread", trim.lerp(Color("c9a45a"), 0.55))   # the trims' woven border colour
	var motif: float = l.get("motif", 0.55)
	var spec := {   # colour, motif colour, damask, border, sheen, roughness, alpha
		"g_outer": [robe, l.get("motif_col", hue_lift.call(robe, 0.16)), motif, 0.0, 0.45, 0.58, 1.0],
		"g_trim": [trim, thread, 0.0, 1.0, 0.35, 0.5, 1.0],
		"g_cape": [cape, l.get("motif_col", hue_lift.call(cape, 0.12)), motif * 0.6, 0.0, 0.3, 0.6, 1.0],
		"g_leather": [leather, leather.lightened(0.12), 0.0, 0.0, 0.2, 0.7, 1.0],
		"g_leather_trim": [leather.darkened(0.35), thread, 0.0, 0.6, 0.2, 0.7, 1.0],
		"g_wrap": [l.get("wrap", Color("b8ad96")), Color("8a7f6a"), 0.5, 0.0, 0.1, 0.8, 1.0],
		"g_gauze_trim": [hue_lift.call(trim, 0.2), thread, 0.0, 1.0, 0.4, 0.5, 0.7],
		"g_inner": [inner, inner.darkened(0.08), 0.4, 0.0, 0.35, 0.6, 1.0],
		"g_gold": [l.get("metal", thread), thread, 0.0, 0.0, 0.0, 0.35, 1.0],
		"g_sash": [sash, hue_lift.call(sash, 0.22), 0.7, 0.0, 0.5, 0.45, 1.0],
		"g_skirt": [skirt, skirt.lerp(robe, 0.35), 0.5, 0.0, 0.5, 0.55, 1.0],
		"g_gauze": [hue_lift.call(robe, 0.6), hue_lift.call(robe, 0.85), 0.6, 0.0, 0.6, 0.45, 0.45],
		"g_boots": [Color("1e1916"), Color("2a221c"), 0.0, 0.0, 0.1, 0.55, 1.0],
		"g_pants": [pants, pants.lightened(0.1), 0.0, 0.0, 0.2, 0.8, 1.0],
		"g_jade": [Color("6fae8c"), Color("cfe8d8"), 0.0, 0.0, 0.0, 0.15, 1.0],
	}
	for i in p.mesh.get_surface_count():
		var sm := p.mesh.surface_get_material(i)
		var key := sm.resource_name if sm else ""
		if key == "g_beard": built_beard = true
		if key == "g_hair" or key == "g_beard" or key == "g_fur":   # PS2 sculpted hair and beards (tools/makehuman/hair.py), pelts
			var hm := ShaderMaterial.new(); hm.shader = preload("res://shaders/hair_ps2.gdshader")
			hm.set_shader_parameter("hair_col", l.get("fur", Color("6e5a44")) if key == "g_fur" else l.get("hair", Color("17130f")))
			hm.set_shader_parameter("strands", strand_tex())
			if key == "g_fur": hm.set_shader_parameter("uv_scale", Vector2(4.0, 1.0))
			p.set_surface_override_material(i, hm); mats.append(hm)
			continue
		var sp: Array = spec.get(key, spec["g_outer"])
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fabric_gauze.gdshader") if sp[6] < 1.0 else preload("res://shaders/fabric.gdshader")
		m.set_shader_parameter("color", sp[0]); m.set_shader_parameter("motif_color", sp[1])
		if key == "g_tunic":
			m.set_shader_parameter("tunic", true)
			m.set_shader_parameter("lapel", trim)
		if practice_uniform:
			m.set_shader_parameter("dirt", 0.08)
		else:
			m.set_shader_parameter("motif", sp[2]); m.set_shader_parameter("border", sp[3])
		m.set_shader_parameter("sheen", sp[4]); m.set_shader_parameter("roughness", sp[5]); m.set_shader_parameter("alpha", sp[6])
		m.set_shader_parameter("damask", FABRIC_DAMASK); m.set_shader_parameter("border_tex", FABRIC_BORDER); m.set_shader_parameter("weave_n", FABRIC_WEAVE)
		if key == "g_jade": m.set_shader_parameter("weave_scale", 0.0)
		if key.begins_with("g_gauze"): m.set_shader_parameter("baked_ao", 0.0)   # sheer layers sit outside the AO bake
		p.set_surface_override_material(i, m)
		mats.append(m)

func _mh_parts(parts: Array, body: MeshInstance3D, l: Dictionary) -> void:
	var hair: Color = l.get("hair", Color("17130f"))
	for p: MeshInstance3D in parts:
		if p == body: continue
		var n := String(p.name).to_lower()
		if n.begins_with("garments"):
			_garments(p, l)
			if n.contains("sheer"): p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # would shade the robe beneath solid
			else: garments = p
			continue
		var src := p.mesh.surface_get_material(0) as BaseMaterial3D
		if n.begins_with("high-poly") or n.begins_with("low-poly"):
			var em := ShaderMaterial.new(); em.shader = preload("res://shaders/eye.gdshader")
			em.set_shader_parameter("detailed", practice_uniform)
			if src: em.set_shader_parameter("tex", src.albedo_texture)
			p.material_override = em; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mats.append(em)
			continue
		if n.begins_with("teeth"):
			if src:
				var m := src.duplicate() as BaseMaterial3D
				m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED; m.roughness = 0.3
				p.material_override = m
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var soft := n.begins_with("eyebrow") or n.begins_with("eyelash")
		var hm := ShaderMaterial.new(); hm.shader = preload("res://shaders/hair_soft.gdshader") if soft else preload("res://shaders/hair.gdshader")
		if src: hm.set_shader_parameter("tex", src.albedo_texture)
		hm.set_shader_parameter("hair_col", hair)
		hm.set_shader_parameter("cut", 0.35)
		p.material_override = hm
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if soft else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mats.append(hm)

## Weapons are built along +Y with the grip at the origin; turn that into the closed fist.
const WEAPON_BASIS := Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)

func _orient_weapon(w: Node3D) -> void:
	# blade out of the thumb side of the fist, edge toward the knuckles. The hilt lies in the crook of the closed fingers:
	# just under the knuckles, a finger's thickness off the palm, whatever the size of the hand.
	var at := Vector3(0.0, 0.085, 0.025)
	var k := skel.find_bone("RightMiddleProximal"); var next := skel.find_bone("RightMiddleIntermediate")
	if k >= 0 and next >= 0:
		var knuckle := skel.get_bone_rest(k).origin
		at = Vector3(0.0, knuckle.y + 0.1 * skel.get_bone_rest(next).origin.length(), knuckle.z + 0.55 * skel.get_bone_rest(next).origin.length())
	w.transform = Transform3D(WEAPON_BASIS, at)

func add_child_skinned(mi: MeshInstance3D) -> void:
	skel.add_child(mi)
	mi.skeleton = NodePath("..")

var _atts := {}
func _attach(bone: String) -> BoneAttachment3D:
	if _atts.has(bone): return _atts[bone]
	var ba := BoneAttachment3D.new(); ba.bone_name = bone; skel.add_child(ba); _atts[bone] = ba
	return ba

## Attach with a transform given in model space (x left, y up, z forward) relative to the bone's head.
func _pm(bone: String, m: Mesh, mat: Material, b: Basis, off: Vector3) -> Node3D:
	if bone == "Head": off += head_off
	var inv := _bone_xf(bone).basis.inverse()
	return _part(_attach(bone), m, mat, Transform3D(inv * b, inv * off))

## Attach along the bone: mesh +Y follows the bone toward its child.
func _pa(bone: String, m: Mesh, mat: Material, off: Vector3) -> Node3D:
	return _part(_attach(bone), m, mat, Transform3D(Basis.IDENTITY, off))

func _part(parent: Node3D, m: Variant, mat: Material, xf: Transform3D) -> Node3D:
	var n: Node3D
	if m is Mesh:
		var mi := MeshInstance3D.new(); mi.mesh = m
		if mat: mi.material_override = mat
		n = mi
	else:
		n = m
	n.transform = xf; parent.add_child(n)
	return n

func _cloth(c: Color) -> Material:
	return Mats.cloth(c, "char")

func _torus(r: float, t: float, _sz: float) -> TorusMesh:
	var m := TorusMesh.new(); m.inner_radius = r - t; m.outer_radius = r + t; m.rings = 24; m.ring_segments = 8
	return m

## Bake region colours into the mannequin from its skin weights.
func _recolor(body: MeshInstance3D, l: Dictionary) -> ArrayMesh:
	var src: Mesh = body.mesh
	var skin := body.skin
	var names := []
	for i in skin.get_bind_count():
		var bn := skin.get_bind_name(i)
		if bn == &"": bn = skel.get_bone_name(skin.get_bind_bone(i))
		names.append(String(bn))
	var robe: Color = l.get("robe", Color("8d7a5c")); var pants: Color = l.get("pants", Color("3b3a40"))
	var skin_c: Color = l.get("skin", Color("c8946e")); var boots: Color = l.get("boots", Color("231c1a")); var trim: Color = l.get("trim", Color("3a2a20"))
	# bind space -> rest space per bind (the importer's rest fixer moves the rest away from the bind pose)
	var to_rest := []
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0: bone = skel.find_bone(skin.get_bind_name(i))
		to_rest.append(skel.get_bone_global_rest(bone) * skin.get_bind_pose(i) if bone >= 0 else Transform3D.IDENTITY)
	# scalp under the hair: above the hairline, which slopes down towards the nape
	var head_o := skel.get_bone_global_rest(skel.find_bone("Head")).origin
	var hair_line := 9.0; var head_cz := 0.0
	var scalp_ok: bool = is_mh and not textured and not practice_uniform and not head_pts.is_empty() and not l.get("bald", false)
	if scalp_ok:
		var nose := Vector3(0, 0, -9)
		for p in head_pts:
			head_cz += p.z
			if absf(p.x) < 0.012 and p.z > nose.z: nose = p
		head_cz /= head_pts.size()
		hair_line = nose.y + 0.118
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var vtx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var per := bones.size() / vtx.size()
		var cols := PackedColorArray(); cols.resize(vtx.size())
		var baked: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()   # AO from the build
		for v in vtx.size():
			var best := 0; var bw := -1.0
			for k in per:
				if w[v * per + k] > bw: bw = w[v * per + k]; best = bones[v * per + k]
			var bn: String = names[best] if best < names.size() else ""
			if is_mh and (bn in ["Hips", "Spine", "Chest", "UpperChest"] or bn.ends_with("Shoulder") or bn.ends_with("UpperLeg")): torso_pts.append(to_rest[best] * vtx[v])
			if is_mh and bn.ends_with("UpperArm"): _arm_pts["Left" if bn.begins_with("Left") else "Right"].append(to_rest[best] * vtx[v])
			var c := Color(robe.r, robe.g, robe.b, 1.0)
			if practice_uniform or textured or bn in ["Head", "Neck"] or "Thumb" in bn or "Index" in bn or "Middle" in bn or "Ring" in bn or "Little" in bn or bn.ends_with("Hand"):
				c = Color(skin_c.r, skin_c.g, skin_c.b, 0.0)
				if is_mh:
					c = Color(1, 1, 1, 0)
					if bn == "Head" and scalp_ok:
						var lp: Vector3 = to_rest[best] * vtx[v] - head_o
						var scalp := smoothstep(hair_line - 0.008, hair_line + 0.016, lp.y + maxf(0.0, (head_cz - 0.01 - lp.z)) * 1.2)
						var hc: Color = l.get("hair", Color("17130f"))
						c = Color(1, 1, 1, 0).lerp(Color(hc.r * 1.6 + 0.05, hc.g * 1.6 + 0.05, hc.b * 1.6 + 0.05, 0), scalp)
			elif bn.ends_with("Foot") or bn.ends_with("Toes"):
				c = Color(boots.r, boots.g, boots.b, 1.0)
			elif bn.ends_with("UpperLeg") or bn.ends_with("LowerLeg"):
				c = Color(pants.r, pants.g, pants.b, 1.0)
			elif bn == "Neck" and vtx[v].y < 1.45:
				c = Color(trim.r, trim.g, trim.b, 1.0)
			if practice_uniform and baked.size() == vtx.size():
				# Authored socket, lip and hairline tones on the simplified skin.
				c *= Color(baked[v], 1.0)
			elif baked.size() == vtx.size():
				var ao := 0.4 + 0.6 * sqrt(baked[v].r)
				c = Color(c.r * ao, c.g * ao, c.b * ao, c.a)
			cols[v] = c
		arr[Mesh.ARRAY_COLOR] = cols
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	return out

## Body half-width (x), depth (z) and centre z at height y, from the MakeHuman torso; ZERO when unknown.
func _girth(y: float, band := 0.035) -> Vector3:
	if torso_pts.is_empty(): return Vector3.ZERO
	var mx := 0.0; var zmin := 9.0; var zmax := -9.0; var n := 0
	for p in torso_pts:
		if absf(p.y - y) > band: continue
		mx = maxf(mx, absf(p.x)); zmin = minf(zmin, p.z); zmax = maxf(zmax, p.z); n += 1
	if n < 6: return Vector3.ZERO
	return Vector3(mx, (zmax - zmin) * 0.5, (zmax + zmin) * 0.5)

## Long robe skirt, skinned to hips and legs so it follows strides and kicks.
func _skirt(length: float, flare: float, from := 0.0) -> MeshInstance3D:
	var hips := _bone_xf("Hips").origin
	var top_y := hips.y + 0.06; var bot_y := top_y - length * (top_y - 0.05)
	var rows := 14; var cols := 36
	var used := ["Hips", "LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg"]
	var skin := Skin.new()
	for n in used: skin.add_named_bind(n, _bone_xf(n).affine_inverse())
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var bi := PackedInt32Array(); var bw := PackedFloat32Array(); var idx := PackedInt32Array()
	for j in rows + 1:
		var t := lerpf(from, 1.0, float(j) / rows)
		var y := lerpf(top_y, bot_y, t)
		var r0 := 0.17
		if is_mh:
			var g := _girth(top_y - 0.02, 0.05)
			if g.x > 0.0: r0 = maxf(0.17, maxf(g.x / 1.12, g.y / 0.86) + 0.03)
		var r := lerpf(r0, maxf(flare, r0 + 0.08), pow(t, 0.8))
		for i in cols + 1:
			var a := TAU * i / cols
			var x := sin(a) * r * 1.12; var z := cos(a) * r * 0.86 + hips.z + 0.01
			v.append(Vector3(x, y, z)); nn.append(Vector3(sin(a), 0.2, cos(a)).normalized()); uv.append(Vector2(float(i) / cols, t))
			var s := sin(a)
			var wl := smoothstep(-0.35, 0.85, s); var wr := smoothstep(-0.35, 0.85, -s)
			var tot := wl + wr; wl /= tot; wr /= tot
			var wh := 1.0 - (1.0 - pow(1.0 - t, 1.6)) * 0.62
			var legs := 1.0 - wh
			var up := 1.0 - smoothstep(0.45, 0.95, t)
			var ws := [wh, legs * wl * up, legs * wl * (1.0 - up), legs * wr * up, legs * wr * (1.0 - up)]
			# keep the four largest
			var order := [0, 1, 2, 3, 4]
			order.sort_custom(func(p, q): return ws[p] > ws[q])
			var sum := 0.0
			for k in 4: sum += ws[order[k]]
			for k in 4:
				bi.append(order[k]); bw.append(ws[order[k]] / maxf(sum, 0.0001))
	for j in rows:
		for i in cols:
			var a := j * (cols + 1) + i
			idx.append_array([a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_BONES] = bi; arr[Mesh.ARRAY_WEIGHTS] = bw; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.skin = skin
	return mi

## Loose upper robe from the waist to the shoulders, skinned along the spine.
func _tunic(female: bool) -> MeshInstance3D:
	var hips := _bone_xf("Hips").origin
	var y0 := hips.y - 0.02; var y1 := _bone_xf("Neck").origin.y + 0.02
	var rows := 12; var cols := 32
	var used := ["Hips", "Spine", "Chest", "UpperChest"]
	var ys := [hips.y, _bone_xf("Spine").origin.y, _bone_xf("Chest").origin.y, _bone_xf("UpperChest").origin.y]
	var skin := Skin.new()
	for n in used: skin.add_named_bind(n, _bone_xf(n).affine_inverse())
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var bi := PackedInt32Array(); var bw := PackedFloat32Array(); var idx := PackedInt32Array()
	for j in rows + 1:
		var t := float(j) / rows
		var y := lerpf(y0, y1, t)
		# waist -> chest -> shoulders -> collar
		var rx := lerpf(0.175, 0.235, smoothstep(0.0, 0.65, t)) * (1.0 - smoothstep(0.78, 1.0, t) * 0.6)
		var rz := lerpf(0.15, 0.17, smoothstep(0.0, 0.6, t)) * (1.0 - smoothstep(0.8, 1.0, t) * 0.45)
		if female: rx *= 0.93
		var cz := hips.z + 0.02
		if is_mh:
			# wrap the real torso with a little ease; arms are excluded from the girth so sleeves stay separate.
			# Above the shoulders the girth would be the shoulder span: taper from there to a closed collar.
			var g := _girth(minf(y, lerpf(y0, y1, 0.8)))
			if g.x > 0.0:
				var close := smoothstep(0.8, 1.0, t)
				rx = maxf(rx, (g.x + 0.04) * (1.0 - close * 0.55)); rz = maxf(rz, (g.y + 0.05) * (1.0 - close * 0.4)); cz = g.z + 0.01
		for i in cols + 1:
			var a := TAU * i / cols
			v.append(Vector3(sin(a) * rx, y, cos(a) * rz + cz)); nn.append(Vector3(sin(a), 0, cos(a))); uv.append(Vector2(float(i) / cols, t))
			# weight by height between the four spine bones
			var ws := [0.0, 0.0, 0.0, 0.0]
			var k := 0
			while k < 3 and y > ys[k + 1]: k += 1
			if k >= 3: ws[3] = 1.0
			else:
				var f := clampf((y - ys[k]) / maxf(ys[k + 1] - ys[k], 0.001), 0.0, 1.0)
				ws[k] = 1.0 - f; ws[k + 1] = f
			for q in 4: bi.append(q); bw.append(ws[q])
	for j in rows:
		for i in cols:
			var a := j * (cols + 1) + i
			idx.append_array([a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_BONES] = bi; arr[Mesh.ARRAY_WEIGHTS] = bw; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.skin = skin
	return mi

# ───────────── weapons ─────────────
## Straight double-edged sword along +Y, grip at origin (scripts/actors/blades.gd).
static func jian() -> Node3D:
	return Blades.jian()

## Curved single-edged saber, the edge along +X; s stretches the blade.
static func saber(s := 1.0) -> Node3D:
	return Blades.dao(s)

# ───────────── playback ─────────────
## One move of a sword form. `from`: how far into it the move before has already run, so the two join without a seam.
func blade_strike(c: Dictionary, speed: float, color: Color, blend := 0.04, from := 0.0) -> void:
	var left := take_root_motion() if anim.is_playing() else Vector3.ZERO
	play(blade_prefix + c.anim, blend, speed, true, from)
	_rm_left = left
	if not weapon or not weapon.visible: return     # bare hands leave no ribbon
	if not _trail:
		_trail = BladeTrail.new()
		weapon.add_child(_trail)
	_trail.life = 0.19 if look.get("saber", false) else 0.13
	_trail.start(skel, anim, blade_prefix, color, Blades.DAO_TIP if look.get("saber", false) else Vector3(0, Blades.TIP, 0))

func play(n: String, blend := 0.15, speed := 1.0, restart := false, from := 0.0) -> void:
	if not anim.has_animation(n): return
	if n == cur and not restart and anim.is_playing():
		anim.speed_scale = speed
		return
	anim.speed_scale = speed
	cur = n
	_last_rm = rm_at(n, from)
	_grip_rest = _grip - grip_at(n, from); _grip_rate = absf(_grip_rest) / maxf(blend * RM_RATE, 1.0)
	anim.play(_clip(n), blend)
	if restart: anim.seek(from, true)

static func grip_at(n: String, t: float) -> float:
	if not blade_grip.has(n): return 0.0
	var s: PackedFloat32Array = blade_grip[n]; var f := clampf(t * RM_RATE, 0.0, s.size() - 1.001); var i := int(f)
	return lerpf(s[i], s[i + 1], f - i)

## The fist opens and closes on the hilt with the form; back in guard it lies straight across the palm.
func _hold_weapon() -> void:
	if not weapon or cur == "": return
	_grip_rest = move_toward(_grip_rest, 0.0, _grip_rate)
	var want := grip_at(cur, pos() if anim.is_playing() else 0.0) + _grip_rest
	if is_equal_approx(want, _grip): return
	_grip = want
	weapon.basis = WEAPON_BASIS if absf(want) < 0.0001 else Basis(Vector3.BACK, want) * WEAPON_BASIS

# ───────────── walking and running ─────────────
# Each captured gait knows the speed its feet really travel at, so the stride can follow the body and the planted foot
# stays put. All gaits start on the same footfall: changing pace keeps step.
const GAITS := [["Walk", 0.0, 0.7, 1.75], ["Jog_Fwd", 2.7, 0.62, 1.32], ["Sprint", 8.6, 0.78, 1.24]]   # name, from speed, slowest and fastest playback
# Retargeting changes the stride of the same capture. Cadence corrections from
# tools/gait_test.gd, ordered as GAITS. The two weapon variants share leg tracks.
const CADENCE := {
	"mc_fighter": [1.02, 1.0, 1.02],
	"mc_fighter_f": [1.08, 1.02, 1.08],
	"mc_righteous": [0.975, 0.93, 0.985],
	"mc_righteous_f": [0.925, 0.91, 0.91],
	"mc_beast": [0.98, 0.94, 0.975],
	"mc_beast_f": [1.0, 0.955, 0.965],
	"mc_demonic": [0.94, 0.885, 0.94],
	"mc_demonic_f": [0.925, 0.905, 0.9],
}
## A trained body runs faster than most people sprint, but it still runs: `sprinting` false keeps to the run at any speed.
const RUN_FASTEST := 1.65
var _gait := -1
func gait(speed: float, armed := false, blend := 0.2, sprinting := true) -> void:
	var v := speed / maxf(scale.x, 0.1)
	var g := 0
	for i in GAITS.size():
		if v >= GAITS[i][1] * (0.9 if i == _gait else 1.0) and (sprinting or GAITS[i][0] != "Sprint"): g = i   # a little stickiness at the borders
	var n: String = GAITS[g][0]
	if armed and anim.has_animation(n.trim_suffix("_Fwd") + "_Sword"): n = n.trim_suffix("_Fwd") + "_Sword"
	n = own(n)
	if not anim.has_animation(n): return
	var a := anim.get_animation(n)
	var k := clampf(v / float(a.get_meta("speed", 5.6)), GAITS[g][2], GAITS[g][3] if sprinting or GAITS[g][0] != "Jog_Fwd" else RUN_FASTEST)
	if not _cadence.is_empty() and a.has_meta("speed"): k *= _cadence[g]
	if n != cur:
		var same_step := _gait >= 0 and cur != "" and anim.has_animation(cur) and anim.get_animation(cur).has_meta("speed")
		var ph := fposmod(pos() / maxf(length(), 0.01), 1.0) if same_step else 0.0
		play(n, blend, k)
		if same_step: anim.seek(ph * a.length, true)
	else: play(n, blend, k)
	_gait = g

## Velocity is in the fighter's facing frame, before the rig's visual half turn.
func guard(velocity_local: Vector3, stepping: bool) -> void:
	if _guard_prefix.is_empty():
		if stepping:
			play("Guard_Walk", 0.15, -1.3 if velocity_local.normalized().z < -0.3 else 1.3)
		elif cur != "Sword_Block":
			var moving := cur == "Guard_Walk"
			play("Sword_Block", 0.15 if moving else 0.08, 2.0, true)
			if moving: anim.seek(length(), true)
		elif pos() > 0.32: anim.speed_scale = 0.0
		return
	var holding := cur.begins_with(_guard_prefix)
	if not holding and cur != "Sword_Block":
		play("Sword_Block", 0.08, 2.0, true)
		return
	if not holding and pos() < 0.32: return
	var speed := velocity_local.length() / maxf(scale.x, 0.1)
	if not stepping or speed < 0.15:
		play(_guard_prefix + "Hold", 0.14)
		return
	var angle := atan2(velocity_local.x, velocity_local.z)
	var index := posmod(roundi(angle / GuardSteps.SECTOR), GuardSteps.DIRECTIONS.size())
	var next: String = _guard_prefix + GuardSteps.DIRECTIONS[index]
	var clip := anim.get_animation(next)
	var rate := clampf(speed / float(clip.get_meta("speed")), 0.25, 1.65)
	if cur != next and holding and anim.get_animation(cur).has_meta("speed"):
		var phase := pos() / length()
		play(next, 0.11, rate)
		anim.seek(phase * clip.length, true)
	else:
		play(next, 0.12, rate)

## This character's own version of a move, where there is one: _F for women, _M for the male heroes (Meshy).
## Heroes on a path may have their own again: Dance_beast_F, Roll_demonic_M...
func own(n: String) -> String:
	var who := "_F" if look.get("female", false) else "_M"
	if textured and look.get("path", "") != "" and library.has_animation(n + "_" + look.path + who): return n + "_" + look.path + who
	var mine := n + who
	return mine if (look.get("female", false) or is_hero) and library.has_animation(mine) else n

## Stepping back with the eyes ahead. The clips are stored walking forward and played in reverse.
func gait_back(speed: float, armed := false) -> void:
	var n := own("Walk_Back_Sword" if armed else "Walk_Back")
	if not anim.has_animation(n): n = "Walk_Sword" if armed else "Walk"
	if not anim.has_animation(n): return
	play(n, 0.2, -clampf(speed / maxf(scale.x, 0.1) / float(anim.get_animation(n).get_meta("speed", 1.6)), 0.5, 1.75))
	_gait = -1

## Bodies lean: into a turn, forward when pushing off, back when braking. turn = yaw speed (rad/s), push = acceleration ahead (m/s²).
var _lean := Vector2.ZERO
func lean(turn: float, push: float, speed: float, dt: float) -> void:
	var want := Vector2(clampf(push * 0.012, -0.13, 0.16), clampf(turn * speed * 0.0055, -0.2, 0.2))
	_lean = _lean.lerp(want, 1.0 - exp(-7.0 * dt))
	if model: model.basis = Basis(Vector3.RIGHT, -_lean.x) * Basis(Vector3.BACK, _lean.y) * Basis(Vector3.UP, PI)

func pos() -> float:
	return anim.current_animation_position

func length() -> float:
	return anim.get_animation(cur).length if cur != "" else 0.0

func done() -> bool:
	return cur == "" or (not anim.is_playing()) or anim.current_animation_position >= length() - 0.001

## Root-motion delta since the last call, in the rig's local frame (x right, z forward after the model flip).
var _rm_left := Vector3.ZERO   # what the move before had yet to cover
func take_root_motion() -> Vector3:
	var left := _rm_left; _rm_left = Vector3.ZERO
	if not root_motion.has(cur): return Vector3.ZERO
	var now := rm_at(cur, pos())
	var d := now - _last_rm
	_last_rm = now
	if d.length() > 1.0: return Vector3.ZERO  # looped or restarted
	return Vector3(-d.x, 0, -d.y) * scale.x + left

## Animate every `k`th physics tick: far bodies are a few pixels tall, yet each pose moves ~200 bones and re-skins a dozen meshes.
var _rate := 1
var _rate_n := 0
var _rate_dt := 0.0
func set_rate(k: int) -> void:
	if k == _rate or anim == null: return
	_rate = k
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS if k == 1 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_rate_n = randi() % maxi(1, k); set_physics_process(k > 1)

func _physics_process(dt: float) -> void:
	if _rate <= 1: set_physics_process(false); return
	_rate_n += 1; _rate_dt += dt
	if _rate_n % _rate: return
	if anim: anim.advance(_rate_dt)
	_rate_dt = 0.0

func set_param(p: String, v: Variant) -> void:
	for m in mats:
		if m is ShaderMaterial: (m as ShaderMaterial).set_shader_parameter(p, v)
