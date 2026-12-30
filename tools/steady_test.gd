extends Node
## The cultivation circles hold still while they turn: neither their size nor their brightness may swing. The turning rings are filmed from
## above for ten seconds; the light of the whole picture and the reach of every ring must stay the same. godot --path . -- run=steady_test (needs a display)
var bad := 0
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func belts(img: Image) -> Array:
	var sum := []; sum.resize(12); sum.fill(0.0); var n := sum.duplicate(); var W := img.get_width()
	for y in range(0, W, 2):
		for x in range(0, W, 2):
			var r := Vector2(x + 0.5 - W * 0.5, y + 0.5 - W * 0.5).length() / (W * 0.5) * 1.1
			if r < 1.0: sum[int(r * 12.0)] += img.get_pixel(x, y).get_luminance(); n[int(r * 12.0)] += 1.0
	return range(12).map(func(i): return sum[i] / n[i])
func _ready() -> void:
	AudioServer.set_bus_mute(0, true); var m := Main.I; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Steady"; m.start(true); await wait(0.6)
	var stage := Node3D.new(); add_child(stage); var vp := SubViewport.new(); vp.size = Vector2i(256, 256); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 60.0
	for q: Array in [["qi", 8, "demonic"], ["body", 8, "demonic"], ["qi", 40, "righteous"], ["body", 40, ""]]:
		var s := Taiji.new(); vp.add_child(s); s.build(q[0], q[1], q[2]); s.step(0.0, false, Vector3.ZERO)
		cam.look_at_from_position(Vector3(0, s.reach() * 1.9, 0.01), Vector3.ZERO); cam.current = true
		for i in 40: s.step(0.1, true, Vector3.ZERO)
		var light := []; var size := []   # light: for every shot the mean of twelve belts from the middle outwards (turning does not change those, a pulse does)
		for i in 25:   # ten seconds of its own time, more than three of the old pulse
			s.step(0.4, true, Vector3.ZERO); size.append(s._layers.map(func(l): return l.scale.x))
			await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; light.append(belts(vp.get_texture().get_image()))
		var worst := 0.0
		for b in 12:
			var v := light.map(func(x): return x[b]); if v.max() > 0.02: worst = maxf(worst, (v.max() - v.min()) / v.max())
		check("%s, realm %d, %s: size" % q, size.all(func(x): return x == size[0])); check("%s, realm %d, %s: light" % q, light[0].max() > 0.02 and worst < 0.08, "the belt that swings most: %.1f%%" % (worst * 100.0))
		s.queue_free(); await wait(0.1)
	G.wipe(); print("steady_test: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad)); get_tree().quit(1 if bad else 0)
