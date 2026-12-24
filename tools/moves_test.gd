extends Node
## Presses the real keys and checks which move plays: godot --path . -- run=moves_test   (throwaway slot, wiped at the end)
var bad := 0
const START := Vector3(0, 0, -20)
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func key(k: Key, down: bool, loc := KEY_LOCATION_UNSPECIFIED) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; e.location = loc
	Input.parse_input_event(e)
func tap(k: Key) -> void: key(k, true); await wait(0.05); key(k, false)
func check(what: String, clips: Array, state := "", blade := true) -> void:
	var p := Main.I.player; var shown: bool = p.rig.weapon.visible
	var ok: bool = p.rig.cur in clips and (state == "" or p.state == state) and shown == blade
	if not ok: bad += 1
	print("%s: %s x%.2f, state %s, %.2f m/s, blade in hand %s  %s" % [what, p.rig.cur, p.rig.anim.speed_scale, p.state, Vector2(p.velocity.x, p.velocity.z).length(), shown, "ok" if ok else "FAIL"])
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/moves_%s.png" % n)
func home() -> void:
	var p := Main.I.player; p.global_position = START + Vector3(0, Terrain.h(START.x, START.z) + 0.1, 0); p.velocity = Vector3.ZERO
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await wait(0.5)
	for girl in [true, false]:
		var f := "_F" if girl else ""
		G.slot = "zz_autotest"; G.reset(); G.char_name = "Moves"; G.female = girl; G.sheathed = false
		m.start(true); await wait(1.0)
		var p := m.player; p.god = true; p.state = "move"; home(); await wait(0.6)
		print("— ", "female" if girl else "male")
		key(KEY_W, true); await wait(0.5); check("run", ["Jog_Sword" + f])
		if girl: await shot("run")
		await tap(KEY_SHIFT); await wait(0.12); check("dodge", ["Roll" + f], "dash")
		if girl: await shot("roll")
		await wait(0.6); check("run on", ["Jog_Sword" + f]); home()
		key(KEY_ALT, true, KEY_LOCATION_LEFT); await wait(0.6); check("walk", ["Walk_Sword" + f])
		key(KEY_W, false); await wait(0.5); home()
		var foe: Node3D = m.director.spawn("bandit", p.global_position + p.fwd() * 9.0, 1)
		if foe:
			foe.set_physics_process(false); p.lock = foe; key(KEY_S, true); m.cam.yaw = p.yaw + PI; await wait(0.6)
			var facing: float = p.fwd().dot(p.dir_to(foe)); check("back away from a locked foe", ["Walk_Back_Sword_F" if girl else "Walk_Sword"])
			print("  facing the foe %.2f, moving toward it %.2f m/s, playback %.2f" % [facing, p.velocity.dot(p.dir_to(foe)), p.rig.anim.speed_scale])
			if facing < 0.9 or p.velocity.dot(p.dir_to(foe)) > -1.2 or p.rig.anim.speed_scale >= 0.0: bad += 1; print("  FAIL")
			if girl: await shot("back")
			key(KEY_S, false); p.lock = null; foe.queue_free()
		else: print("no spawn helper: back-step not checked"); bad += 1
		key(KEY_ALT, false, KEY_LOCATION_LEFT); await wait(0.5); home()
		var body0: float = G.bpts; await tap(KEY_T); await wait(0.6); check("train", ["Pushup_In"] if girl else ["Punch_Jab", "Punch_Cross"], "train", not girl)
		await wait(2.4); check("train on", ["Pushup"] if girl else ["Punch_Jab", "Punch_Cross"], "train", not girl)
		if girl: await shot("pushup")
		if G.bpts <= body0: bad += 1; print("  FAIL no body gained")
		await tap(KEY_T); await wait(0.5); check("stop training", ["Pushup_Out"] if girl else ["Idle", "Sword_Idle"], "move", not girl)
		await wait(2.2); check("standing", ["Idle", "Sword_Idle"], "move")
		await tap(KEY_J); await wait(1.7); check("flip", ["Flip_F"], "emote", false)
		await shot("flip" + f); await wait(2.4); check("flip over", ["Idle", "Sword_Idle"], "move")
		await tap(KEY_N); await wait(1.0); check("dance", ["Dance_F"], "emote", false)
		if girl: await shot("dance")
		key(KEY_W, true); await wait(0.5); check("moving ends it", ["Jog_Sword" + f], "move"); key(KEY_W, false); await wait(0.4)
	G.wipe(); print("moves FAIL %d" % bad if bad else "moves PASS"); get_tree().quit(bad)
