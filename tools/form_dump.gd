extends SceneTree
## Measures the sword forms tick by tick for tools/form_rolls.py: godot --headless --path . -s tools/form_dump.gd -- <model> <out.json>
func _init() -> void:
	await process_frame
	var A := OS.get_cmdline_user_args(); var r = load("res://scripts/actors/rig.gd").new(); root.add_child(r); r.setup({mh = A[0], sword = true, back_weapon = true, female = A[0].ends_with("_f")})
	var f = r.BladeForms.new(); f.measure = true
	var lib := AnimationLibrary.new(); lib.add_animation("Sword_Idle", r.library.get_animation("Sword_Idle")); f.build(lib, r.skel, "dump_")
	var v := func(x: Vector3) -> Array: return [x.x, x.y, x.z]
	var out := []
	for e: Dictionary in f.log_to:
		out.append({clock = e.clock, opening = e.opening, past = e.past, face = e.face, fore = v.call(e.fore), way = v.call(e.way), right = e.right.map(v), mid = [e.middle.x, e.middle.y], hip = v.call(e.hip), chest = v.call(e.chest), head = v.call(e.head)})
	FileAccess.open(A[1], FileAccess.WRITE).store_string(JSON.stringify(out)); quit()
