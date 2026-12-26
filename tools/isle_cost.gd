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
	for old in [false, true, false, true]:   # a whole isle, as it is and as it was (one is built per second at most)
		World.valley_remake = not old
		for r in [6, 7]:
			if Isles.live.has(r): Isles._drop(w, r)
			var t := Time.get_ticks_usec(); Isles._build(w, r); print("C|isle %d %s %.1f ms" % [r, "classic" if old else "remake", (Time.get_ticks_usec() - t) / 1000.0]); await get_tree().process_frame
	World.valley_remake = not "valley_classic" in OS.get_cmdline_user_args()
	var c := Isles.spot(10); var hc := Isles.hunt_spot(10)
	var rock := Mats.pbr("cliff_side", 2.0, Color("9a948a")); var top := Mats.pbr("monastery_stone_floor", 3.0, Color("c8c2b6"))
	for k in 2:
		for part in ["rock", "rock2", "cult", "hunt", "clouds"]:
			var holder := Node3D.new(); w.add_child(holder); var b := SiteKit.new(holder, part); var d := SiteKit.new(holder, part + "d"); b.live = true; d.live = true; b.recolor = SkyIsle.dress(Color.CYAN); d.recolor = b.recolor
			var t0 := Time.get_ticks_usec()
			match part:
				"rock": SkyIsle.rock(b, c, 24.0, SkyIsle.turf(), Color.CYAN, 3)
				"rock2": SkyIsle.rock(b, hc, 22.0, SkyIsle.turf(), Color.RED, 4)
				"cult": SkyIsle.cult(w, b, d, c, Color.CYAN)
				"hunt": SkyIsle.hunt(b, d, hc, Color.CYAN, 3)
				"clouds": SkyIsle.clouds(b, c, 24.0, 5)
			var t1 := Time.get_ticks_usec(); b.commit(); d.commit(); print("C|%-12s build %6.1f ms   commit %6.1f ms" % [part, (t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0]); holder.queue_free()
	for k in 2:
		var holder := Node3D.new(); w.add_child(holder); var b := SiteKit.new(holder, "parts"); b.recolor = SkyIsle.dress(Color.CYAN); var o := c
		var parts := {hall = func(): b.great_hall(o, 0.0, Vector3(0.95, 1.0, 0.95), 4.2, 0.95), kiosk = func(): SkyIsle.kiosk(b, o), gate = func(): b.gate(o, 1.57, 1.75, true, true), hoop = func(): SkyIsle.hoop(b, o, Basis.IDENTITY, 3.0, 0.2, Mats.stone()),
			rails = func(): b.rail_arc(o, 22.5, 0.36, 2.35), falls = func(): SkyIsle.waterfall(b, o, 24.0, 2.5, 30.0), standard = func(): b.standard(o, 0.0, 1.2), path_light = func(): b.path_light(o, 1.1, Color.CYAN),
			seat = func(): b.stamp("meditation", o, 0.0), lane = func(): b.lane(o, o + Vector3(20, 0, 0), 4.0), bowl = func(): b.fire_bowl(o, Color.CYAN, 1.3), blossom = func(): w.flora.tree("blossom", o, 0.6, Color.RED, 0.9).reparent(holder), pine = func(): w.flora.tree("pine", o, 0.6).reparent(holder)}
		for n in parts: var t0 := Time.get_ticks_usec(); parts[n].call(); print("C|   %s %.1f ms" % [n, (Time.get_ticks_usec() - t0) / 1000.0])
		holder.queue_free()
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
