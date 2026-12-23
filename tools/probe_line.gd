extends Node
## Heights and slopes along a line: godot --path . -- run=probe_line x0 z0 x1 z1 [n]
func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	var a := Array(OS.get_cmdline_user_args()).filter(func(s): return not s.begins_with("run="))
	var p0 := Vector2(float(a[0]), float(a[1])); var p1 := Vector2(float(a[2]), float(a[3])); var n := int(a[4]) if a.size() > 4 else 20
	var line := ""
	for i in n + 1:
		var q := p0.lerp(p1, float(i) / n)
		line += "%.0f(%.2f) " % [Terrain.h(q.x, q.y), Terrain.normal(q.x, q.y).y]
	print("L|", line)
	get_tree().quit()
