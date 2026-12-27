extends Node
## Plays the sword forms and the bare-handed one in the game without saving: a full round and on into the next, every seam between two moves,
## holding the button, single taps and cancels. godot --headless --fixed-fps 60 --path . -- run=blade_test [jian] [dao] [fist]
var bad := 0
var p: Player
var hand: int

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		bad += 1

## Where the wrist is and where the blade points, in the fighter's own frame.
func blade() -> Transform3D:
	return p.rig.model.transform * p.rig.skel.transform * p.rig.skel.get_bone_global_pose(hand) * p.rig.weapon.transform

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	G.slot = ""
	Main.I.start(true)
	p = Main.I.player
	p.god = true
	p.state = "move"
	for i in 30: await get_tree().physics_frame
	var only := ["jian", "dao", "fist"].filter(func(w): return w in OS.get_cmdline_user_args())
	for weapon in only if not only.is_empty() else ["jian", "dao", "fist"]:
		if weapon != "fist": G.weapon = weapon
		G.sheathed = weapon == "fist"
		p.dress()
		p.combo = 0; p.combo_t = 0.0
		hand = p.rig.skel.find_bone("RightHand")
		var form := ["jian", "dao", "fist"].find(weapon)
		var list: Array = p.combo_list()
		var want: Array = [Rig.BladeForms.opening(form)] + list.slice(1) + list   # out of guard, the rest of the round, and once more round
		# mash the button early in every move: each is remembered and starts when the one before it is through
		var clips := []; var hits := []; var was := blade(); var jump := Vector2.ZERO; var step := Vector2.ZERO; var trail := 0
		p.press("atk")
		for frame in 700:
			await get_tree().physics_frame
			var now := blade()
			if p.state == "atk":
				var seam: bool = clips.is_empty() or p.rig.cur != p.rig.blade_prefix + clips[-1]
				if seam: clips.append(p.rig.cur.trim_prefix(p.rig.blade_prefix))
				var moved := Vector2(now.origin.distance_to(was.origin), rad_to_deg(now.basis.y.angle_to(was.basis.y)))
				if seam and clips.size() > 1: jump = jump.max(moved)
				elif not seam: step = step.max(moved)
				if p.did and hits.size() < clips.size():
					hits.append(frame)
					var c: Dictionary = p.blow
					check(absf(p.rig.pos() - c.hit) < 2.0 / 60.0 * p.aspd() + 0.004, "%s impact out of sync: clip at %.3f, blow at %.3f" % [c.anim, p.rig.pos(), c.hit])
					trail += p.rig._trail.mesh.get_surface_count() if form < 2 else 1
				if clips.size() < want.size() and p.t > 0.05 and p.t < 0.08: p.press("atk")
			was = now
			if p.state != "atk" and clips.size() >= want.size(): break
		print(weapon, " ", clips, "\n  hit frames ", hits, "\n  fastest tick inside a move %.2f m %.0f deg, across a seam %.2f m %.0f deg" % [step.x, step.y, jump.x, jump.y])
		check(clips == want.map(func(c): return c.anim), weapon + " wrong clips")
		check(hits.size() == want.size(), weapon + " dropped a blow")
		check(trail == hits.size(), weapon + " missing trail")
		check(jump.x < step.x * 1.05 + 0.01 and jump.y < step.y * 1.05 + 1.0, weapon + " jumps between two moves")
		# back to standing
		for i in 60: await get_tree().physics_frame
		check(p.state == "move", weapon + " did not return to movement")
		check(p.rig.weapon.basis.is_equal_approx(Rig.WEAPON_BASIS), weapon + " grip did not reset")
		check(form == 2 or not p.rig._trail.is_physics_processing(), weapon + " trail did not finish")
		p.combo_t = 0.0
		p.press("atk")
		for i in 60: await get_tree().physics_frame
		check(p.state == "move" and p.atk == 0, weapon + " single tap did not recover")
		# hold the button: the form keeps turning
		p.combo_t = 0.0
		for i in 3: await get_tree().physics_frame
		p.press("atk"); Input.action_press("atk")
		var held := []
		for frame in 480:
			await get_tree().physics_frame
			check(p.state == "atk", weapon + " stopped while the button was held")
			if p.state != "atk": break
			if held.is_empty() or held[-1] != p.blow.anim: held.append(p.blow.anim)
		Input.action_release("atk")
		print("  held for eight seconds: ", held.size(), " blows")
		check(held.size() > list.size() + 2 and held[list.size()] == list[0].anim, weapon + " does not come round when held")
		for i in 90: await get_tree().physics_frame
		p.combo_t = 0.0
		p.press("atk")
		for i in 4: await get_tree().physics_frame
		p.press("dash")
		for i in 3: await get_tree().physics_frame
		check(p.state == "dash", weapon + " dash cancel failed")
		for i in 60: await get_tree().physics_frame
		# after a roll the form begins again out of guard; a jump asked for in mid-blow comes as soon as the blow has landed
		p.press("atk")
		for i in 4: await get_tree().physics_frame
		check(p.blow.anim == list[0].anim + "_Open", weapon + " did not start afresh after a roll")
		p.press("jump"); var landed := false
		for i in 60:
			await get_tree().physics_frame
			landed = landed or p.did
			if p.state != "atk": break
		check(landed and p.air and p.jumps == 1, weapon + " lost the jump asked for during a blow")
		for i in 90: await get_tree().physics_frame
	# putting the blade away in the middle of a long form must not leave the fists looking for its sixth move
	G.weapon = "jian"; G.sheathed = false; p.dress(); p.combo_t = 0.0; p.press("atk")
	for i in 60: await get_tree().physics_frame
	p.combo = 5; p.combo_t = 1.0; G.sheathed = true; p.state = "move"; p.press("atk")
	for i in 20: await get_tree().physics_frame
	check(p.blow.anim == "Fist_Thrust_Open", "bare hands did not start afresh"); G.sheathed = false
	for sound in Sfx.get_children():
		if sound is AudioStreamPlayer: sound.stop()
	for i in 6: await get_tree().process_frame
	print("blade FAIL %d" % bad if bad else "blade PASS")
	get_tree().quit(bad)
