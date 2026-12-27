extends SceneTree
func _walk(d: String, out: Array):
	for f in DirAccess.get_files_at(d): if f.ends_with(".gd"): out.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d): _walk(d.path_join(s), out)
func _init():
	await process_frame   # the game's globals (G, Sfx) exist from the first frame
	var files := []; _walk("res://scripts", files)
	for f in files:
		var s = load(f)
		if s == null or not s.can_instantiate(): print("FAIL ", f)
	for f in DirAccess.get_files_at("res://shaders"):
		if f.ends_with(".gdshader"):
			var sh: Shader = load("res://shaders/" + f)
			var m := ShaderMaterial.new(); m.shader = sh
	print("lint done")
	quit()
