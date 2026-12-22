class_name LotusPose
extends SkeletonModifier3D
## Folds the legs into a cross-legged meditation pose on top of whatever animation plays.
## Blend in and out with `influence`.

var _ids := {}

func _ready() -> void:
	influence = 0.0

func _id(n: String) -> int:
	if not _ids.has(n): _ids[n] = get_skeleton().find_bone(n)
	return _ids[n]

func _aim(bone: String, child: String, dir: Vector3) -> void:
	var sk := get_skeleton()
	var b := _id(bone); var c := _id(child)
	if b < 0 or c < 0: return
	var gp := sk.get_bone_global_pose(b)
	var cur := (sk.get_bone_global_pose(c).origin - gp.origin).normalized()
	var want := dir.normalized()
	if cur.dot(want) > 0.9999: return
	gp.basis = Basis(Quaternion(cur, want)) * gp.basis
	sk.set_bone_global_pose(b, gp)

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null: return
	var h := _id("Hips")
	var hp := sk.get_bone_pose_position(h)
	sk.set_bone_pose_position(h, Vector3(hp.x, 0.2, hp.z + 0.02))
	for s: float in [1.0, -1.0]:
		var side := "Left" if s > 0.0 else "Right"
		_aim(side + "UpperLeg", side + "LowerLeg", Vector3(s * 0.82, -0.1, 0.56))
		_aim(side + "LowerLeg", side + "Foot", Vector3(-s * 0.9, -0.02, 0.28 if s > 0.0 else 0.4))
		_aim(side + "Foot", side + "Toes", Vector3(-s * 0.5, 0.15, 0.85))
