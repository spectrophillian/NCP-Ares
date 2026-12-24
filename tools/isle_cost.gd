extends Node
## Times each part of building a floating isle: godot --path . -- run=isle_cost  (throwaway character, wiped)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I
	await get_tree().create_timer(0.5).timeout
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Isle"
	m.start(true)
	await get_tree().create_timer(1.5).timeout
	var w: World = m.world
	var c := Isles.spot(10); var hc := Isles.hunt_spot(10)
	var rock := Mats.pbr("cliff_side", 2.0, Color("9a948a")); var top := Mats.pbr("monastery_stone_floor", 3.0, Color("c8c2b6"))
	var steps := {
		"rock": func(b): Isles._rock(b, c, 24.0, rock, top, 3),
		"bridge": func(b): b.bridge(c + Vector3(21.5, 0.02, 0), hc + Vector3(-19.5, 0.02, 0), 4.6, 2.2),
		"dress_cult": func(b): Isles._dress_cult(w, b, c, Color.WHITE),
		"dress_hunt": func(b): Isles._dress_hunt(b, hc, 3),
		"brazier": func(b): b.brazier(c, Color.RED),
		"lantern": func(b): b.lantern_post(c),
		"roof": func(b): b.roof(c, 0.0, 3.0, 3.0, 2.0, 0.5, false),
		"wall": func(b): b.wall(c, c + Vector3(6, 0, 0), 2.0),
		"array": func(_b): w._array(c + Vector3(8.0, 0.0, -4.0), 5.0, 100.0, Color.WHITE, "x", 10),
	}
	for k in steps:
		var holder := Node3D.new(); w.add_child(holder)
		var t0 := Time.get_ticks_usec()
		var b := Builder.new(holder, k)
		steps[k].call(b)
		var t1 := Time.get_ticks_usec()
		b.commit()
		var t2 := Time.get_ticks_usec()
		print("C|%-12s build %6.1f ms   commit %6.1f ms" % [k, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
		holder.queue_free()
	var t3 := Time.get_ticks_usec(); w.flora.tree("pine", c, 0.55); print("C|one pine %.1f ms" % ((Time.get_ticks_usec() - t3) / 1000.0))
	t3 = Time.get_ticks_usec(); w.flora.tree("pine", c, 0.55); print("C|another pine %.1f ms" % ((Time.get_ticks_usec() - t3) / 1000.0))
	G.wipe(); get_tree().quit()
