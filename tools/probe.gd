extends Node
## Prints a terrain height/slope grid round a point: godot --path . -- run=probe x z [half] [step]
func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	var a := Array(OS.get_cmdline_user_args()).filter(func(s): return not s.begins_with("run="))
	var cx := float(a[0]); var cz := float(a[1]); var hf := float(a[2]) if a.size() > 2 else 80.0; var st := float(a[3]) if a.size() > 3 else 10.0
	var z := cz - hf
	while z <= cz + hf + 0.1:
		var row := "%6.0f |" % z
		var x := cx - hf
		while x <= cx + hf + 0.1:
			var n := Terrain.normal(x, z)
			row += " %4.0f%s" % [Terrain.h(x, z), "*" if n.y < 0.75 else ("~" if n.y < 0.88 else " ")]
			x += st
		print(row); z += st
	get_tree().quit()
