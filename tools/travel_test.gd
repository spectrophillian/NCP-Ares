extends Node
## Exercise the jump presses and the actual physics transitions without saving.
## godot --headless --fixed-fps 60 --path . -- run=travel_test
var bad := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		bad += 1

func ticks(count: int) -> void:
	for i in count: await get_tree().physics_frame

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	G.slot = ""
	Main.I.start(true)
	var p := Main.I.player
	p.god = true
	p.state = "move"
	await ticks(30)
	var r := p.rig
	for tier in 3:
		G.lvl = tier * G.MINORS
		p.qi = p.max_qi()
		p.press("jump")
		await ticks(8)
		check(r.cur == "Leap" and p.jumps == 1 and p.air, "First jump missing")
		p.press("jump")
		await ticks(8)
		if tier == 0:
			check(r.cur == "Leap" and p.jumps == 1, "Double jump unlocked too early")
		else:
			check(r.cur == "Cloud_Step" and p.jumps == 2, "Second jump missing")
			p.press("jump")
			await ticks(5)
			if tier == 1:
				check(not p.ride and r.cur == "Cloud_Step", "Flight unlocked too early")
			else:
				check(p.ride and p.board.visible and r.cur == "Mount", "Third press failed to mount")
				await ticks(25)
				check(r.cur == "Ride" and p.ride, "Missing riding stance")
				p.qi = 0.0
		var falling := false
		for i in 120:
			await ticks(1)
			if r.cur == "Fall": falling = true
			if not p.air: break
		check(falling and not p.air and p.jumps == 0 and r.cur == "Land", "Drop or landing failed at tier %d" % tier)
		await ticks(20)
		check(r.cur in ["Idle", "Sword_Idle"], "Landing did not recover")
	for enough_qi in [false, true]:
		p.qi = p.max_qi() if enough_qi else 0.0
		for i in 3:
			p.press("jump")
			await ticks(2)
		if enough_qi:
			check(p.ride and r.cur == "Mount", "Quick triple press failed")
		else:
			check(not p.ride and r.cur == "Cloud_Step", "Mounted without qi")
			await ticks(75)
	# the edge of the world holds, on foot and in full flight, and whoever ends up under the land comes back
	p.qi = p.max_qi()
	for q: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0.7, 0, -0.7)]:
		p.global_position = q * (p.EDGE - 12.0) / maxf(absf(q.x), absf(q.z)) + Vector3(0, 290, 0); p.ride = true; p.ride_y = 290.0; p.state = "move"
		for i in 60: p.velocity = q * 60.0 + Vector3(0, p.velocity.y, 0); await ticks(1)
		check(maxf(absf(p.global_position.x), absf(p.global_position.z)) <= p.EDGE + 0.01, "Flew over the edge of the world to %s" % p.global_position)
	p.ride = false; p.global_position = Vector3(791, -12.0, 5); p.velocity = Vector3(0, -5, 0); await ticks(60)
	check(p.global_position.y > -1.6, "Lost under the land at %s" % p.global_position)
	for sound in Sfx.get_children():
		if sound is AudioStreamPlayer: sound.stop()
	await ticks(12)
	print("travel FAIL %d" % bad if bad else "travel PASS")
	get_tree().quit(bad)
