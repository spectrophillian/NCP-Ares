extends Node
## Exercise buffered attacks, single taps and cancels without saving.
## godot --headless --fixed-fps 60 --path . -- run=blade_test
var bad := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		bad += 1

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	G.slot = ""
	Main.I.start(true)
	var p := Main.I.player
	p.god = true
	p.state = "move"
	for i in 30: await get_tree().physics_frame
	for weapon in ["jian", "dao"]:
		G.weapon = weapon
		G.sheathed = false
		p.dress()
		p.combo = 0
		p.press("atk")
		var hits := []
		var clips := []
		var skel := p.rig.skel
		var wrist := skel.find_bone("RightHand")
		var elbow := skel.find_bone("RightLowerArm")
		var spans := [Rect2(), Rect2()]
		for frame in 110:
			await get_tree().physics_frame
			if p.state != "atk": continue
			# Check lateral arm travel on the two cuts, independent of player movement
			# and blade rotation. The finishers travel forward or down instead.
			var first: bool = clips.is_empty() or clips[-1] != p.rig.cur
			if first: clips.append(p.rig.cur)
			if p.atk < 2:
				var x := Vector2(skel.get_bone_global_pose(wrist).origin.x, skel.get_bone_global_pose(elbow).origin.x)
				spans[p.atk] = Rect2(x, Vector2.ZERO) if first else spans[p.atk].expand(x)
			if p.did and hits.size() == p.atk:
				hits.append(frame)
				var c: Dictionary = p.combo_list()[p.atk]
				check(absf(p.rig.pos() - c.hit) < 0.045, c.anim + " impact out of sync")
				check(p.rig._trail.mesh.get_surface_count() == 1, c.anim + " missing trail")
				if hits.size() < 3: p.press("atk")
		print(weapon, " ", clips, " hit frames ", hits)
		for span: Rect2 in spans:
			print(weapon, " wrist and elbow travel ", span.size)
			check(span.size.x > 0.9 and span.size.y > 0.48, weapon + " cut lost its arm sweep")
		check(hits.size() == 3, weapon + " dropped buffered attack")
		check(clips == p.combo_list().map(func(c): return p.rig.blade_prefix + c.anim), weapon + " wrong clips")
		check(p.state == "move", weapon + " did not return to movement")
		check(p.rig.weapon.basis.is_equal_approx(Rig.WEAPON_BASIS), weapon + " grip did not reset")
		check(not p.rig._trail.is_physics_processing(), weapon + " trail did not finish")
		p.press("atk")
		for i in 50: await get_tree().physics_frame
		check(p.state == "move" and p.atk == 0, weapon + " single tap did not recover")
		p.press("atk")
		for i in 4: await get_tree().physics_frame
		p.press("dash")
		for i in 3: await get_tree().physics_frame
		check(p.state == "dash", weapon + " dash cancel failed")
		for i in 60: await get_tree().physics_frame
	for sound in Sfx.get_children():
		if sound is AudioStreamPlayer: sound.stop()
	for i in 6: await get_tree().process_frame
	print("blade FAIL %d" % bad if bad else "blade PASS")
	get_tree().quit(bad)
