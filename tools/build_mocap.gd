extends SceneTree
## clips.json (tools/mocap/clips.py) -> assets/chars/mocap.res, the motion-capture animation library Rig lays over the UAL one.
##   godot --headless --path . -s tools/build_mocap.gd -- /path/to/clips.json [new]     (new: only add clips the file lacks, leave the rest untouched)
func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var only_new := "new" in OS.get_cmdline_user_args()
	var lib: AnimationLibrary = load("res://assets/chars/mocap.res") if only_new else AnimationLibrary.new(); var meta := {}
	for n: String in d:
		if only_new and lib.has_animation(n): continue
		var c: Dictionary = d[n]; var a := Animation.new(); var k := int(c.n); var dt: float = 1.0 / float(c.fps)
		a.length = (k - 1) * dt; a.loop_mode = Animation.LOOP_LINEAR if c.loop else Animation.LOOP_NONE; a.step = dt
		for b: String in c.rot:
			var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, "%GeneralSkeleton:" + b); a.track_set_interpolation_loop_wrap(t, false)
			for i in k: var q: Array = c.rot[b][i]; a.rotation_track_insert_key(t, minf(i * dt, a.length), Quaternion(q[0], q[1], q[2], q[3]).normalized())
		var h := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(h, "%GeneralSkeleton:Hips"); a.track_set_interpolation_loop_wrap(h, false)
		for i in k: var p: Array = c.hip[i]; a.position_track_insert_key(h, minf(i * dt, a.length), Vector3(p[0], p[1], p[2]))
		for b: String in c.fing:
			var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, "%GeneralSkeleton:" + b); var q: Array = c.fing[b]
			a.rotation_track_insert_key(t, 0.0, Quaternion(q[0], q[1], q[2], q[3]).normalized())
		a.optimize(0.0008, 0.0008, 5); a.set_meta("extract", c.extract)
		if c.has("speed"): a.set_meta("speed", c.speed)
		lib.add_animation(n, a)
	print("saved ", ResourceSaver.save(lib, "res://assets/chars/mocap.res", ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list().size(), " clips")
	quit()
