extends Node
## Times the Homing Swords: godot --path . -- run=swords_cost
## Stands among a pack of foes and casts the full volley again and again, timing every frame.
## Throwaway character (slot zz_autotest), wiped at the end.

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I
	await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Swords"
	m.start(true)
	await wait(2.0)
	var p := m.player
	G.lvl = 60; G.blvl = 60; G.manuals.swords = 5; p.dress(); p.god = true
	var at := p.global_position
	for i in 8: m.director.spawn("bandit", at + Vector3(cos(i * 0.8) * 9.0, 0.5, sin(i * 0.8) * 9.0 - 6.0), 200)
	await wait(1.0)
	for pass_i in 2:
		var times := []; var frozen := 0
		var last := Time.get_ticks_usec()
		for v in 6:
			m.director.flying_swords(p, 7 + 2 * G.manuals.swords)
			for f in 150:   # 2.5 s a volley at 60 fps
				await get_tree().process_frame
				var now := Time.get_ticks_usec(); times.append((now - last) / 1000.0); last = now
				if Engine.time_scale < 0.5: frozen += 1
				if pass_i == 0 and v == 0 and f % 20 == 0 and m.director.blades.size():
					var bn: Node3D = m.director.blades[0].node; var ne = m.director.nearest_foe(bn.global_position, 99.0)
					print("S|f %d blades %d b0 %s tgt %s near %s" % [f, m.director.blades.size(), bn.global_position, m.director.blades[0].tgt, ne.chest(ne.size) if ne else null])
		times.sort()
		var hpsum := 0.0
		for e in m.director.foes: if is_instance_valid(e): hpsum += 1.0 if e.hp < e.max_hp else 0.0
		print("S|foes %d, foes hurt %.0f, time scale %.2f, mode %s, player %s" % [m.director.foes.size(), hpsum, Engine.time_scale, m.mode, p.global_position])
		var over := times.filter(func(x): return x > 25.0).size()
		print("S|pass %d: frames %d, median %.1f ms, p95 %.1f, p99 %.1f, worst %.1f, over 25 ms %d, frames in hitstop %d" % [pass_i, times.size(), times[times.size() / 2],
			times[int(times.size() * 0.95)], times[int(times.size() * 0.99)], times[-1], over, frozen])
	G.wipe(); get_tree().quit()
