extends SceneTree
## Build the world offscreen and save screenshots from named viewpoints.
var views := {
	"valley": [Vector3(20, 18, 60), Vector3(0, 30, -150)],
	"sect": [Vector3(30, 52, -95), Vector3(0, 40, -190)],
	"courtyard": [Vector3(12, 41, -122), Vector3(-8, 40, -170)],
	"stairs": [Vector3(6, 10, -20), Vector3(0, 30, -100)],
	"camp": [Vector3(-170, 26, 125), Vector3(-205, 14, 105)],
	"shrine": [Vector3(178, 16, 125), Vector3(205, 4, 152)],
	"forest": [Vector3(190, 12, -20), Vector3(230, 10, -60)],
	"river": [Vector3(40, 6, 20), Vector3(10, 0, -8)],
	"stairs_close": [Vector3(9, 22, -60), Vector3(0, 26, -75)],
	"summit": [Vector3(70, 92, 300), Vector3(30, 80, 330)],
	"teahouse": [Vector3(30.1, 10.0, 50.8), Vector3(28.5, 5.0, 75.0)],
	"teahouse_top": [Vector3(30, 40, 60), Vector3(30, 5, 75)],
	"array": [Vector3(-12.5, 40.2, -144.6), Vector3(0, 38, -141)],
	"sect_top": [Vector3(0, 230, -174), Vector3(0, 0, -175)],
	"sect_ne": [Vector3(120, 75, -60), Vector3(0, 38, -175)],
	"sect_sw": [Vector3(-130, 70, -290), Vector3(0, 38, -170)],
	"sect_back": [Vector3(20, 42, -225), Vector3(-60, 39, -230)],
	"sect_side": [Vector3(-60, 41, -130), Vector3(-90, 39, -190)],
}
func _init():
	await process_frame
	var w := World.new(); root.add_child(w)
	var only := OS.get_cmdline_user_args()
	await w.build(func(p, t): print("  ", p, " ", t))
	if "dbgwater" in only: w.water_mat.set_shader_parameter("debug_depth", true)
	var cam := Camera3D.new(); cam.fov = 60; cam.far = 4000; root.add_child(cam); cam.make_current()
	for k in views:
		if only.size() and not (k in only): continue
		var v: Array = views[k]
		cam.global_position = v[0]; cam.look_at(v[1], Vector3.UP if absf((v[1] - v[0]).normalized().y) < 0.99 else Vector3.FORWARD)
		w.flora.grass.set_process(true)
		for i in 50: await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % k)
		print("shot ", k)
	quit()
