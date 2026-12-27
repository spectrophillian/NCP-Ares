class_name Main
extends Node3D
## Boots the world, owns the player, camera, director, FX and HUD, and routes input.

static var I: Main
var mode := "loading"   # loading, title, play, pause, dialog, menu
var world: World
var player: Player
var cam: CamRig
var director: Director
var fx: Fx
var hud: Hud
var calm := false
var save_t := 0.0
var _hitstop := 0.0
var npcs := []

const KEYS := {
	move_f = [KEY_W, KEY_UP], move_b = [KEY_S, KEY_DOWN], move_l = [KEY_A, KEY_LEFT], move_r = [KEY_D, KEY_RIGHT],
	jump = [KEY_SPACE], descend = [KEY_CTRL], dash = [KEY_SHIFT], walk = [KEY_ALT], atk = [], guard = [], lock = [KEY_F], interact = [KEY_F],
	q = [KEY_Q], e = [KEY_E], r = [KEY_R], c = [KEY_C], t = [KEY_T], b = [KEY_B],
	heavy = [KEY_Z], burst = [KEY_X], refine = [KEY_V], pressure = [KEY_G], pause = [KEY_ESCAPE], sheet = [KEY_TAB], inv = [KEY_I], dance = [KEY_N], flip = [KEY_J], sheathe = [KEY_Y], map = [KEY_M], sense = [KEY_K], pace_down = [KEY_MINUS], pace_up = [KEY_EQUAL],
	hot1 = [KEY_1], hot2 = [KEY_2], hot3 = [KEY_3], hot4 = [KEY_4], hot5 = [KEY_5],
	look_l = [], look_r = [], look_u = [], look_d = [],
}
const PAD := {
	jump = JOY_BUTTON_A, dash = JOY_BUTTON_B, atk = JOY_BUTTON_X, lock = JOY_BUTTON_RIGHT_STICK, interact = JOY_BUTTON_Y,
	c = JOY_BUTTON_BACK, pause = JOY_BUTTON_START, q = JOY_BUTTON_DPAD_LEFT, e = JOY_BUTTON_DPAD_UP, r = JOY_BUTTON_DPAD_RIGHT, b = JOY_BUTTON_DPAD_DOWN,
	guard = JOY_BUTTON_LEFT_SHOULDER, descend = JOY_BUTTON_RIGHT_SHOULDER, t = JOY_BUTTON_LEFT_STICK,
}
const AXES := {move_l = [JOY_AXIS_LEFT_X, -1.0], move_r = [JOY_AXIS_LEFT_X, 1.0], move_f = [JOY_AXIS_LEFT_Y, -1.0], move_b = [JOY_AXIS_LEFT_Y, 1.0],
	look_l = [JOY_AXIS_RIGHT_X, -1.0], look_r = [JOY_AXIS_RIGHT_X, 1.0], look_u = [JOY_AXIS_RIGHT_Y, -1.0], look_d = [JOY_AXIS_RIGHT_Y, 1.0]}

static func setup_input() -> void:
	for a in KEYS:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.25)
		for k in KEYS[a]:
			var ev := InputEventKey.new(); ev.physical_keycode = k; ev.location = KEY_LOCATION_LEFT if k == KEY_ALT else KEY_LOCATION_UNSPECIFIED; InputMap.action_add_event(a, ev)
		if PAD.has(a):
			var jb := InputEventJoypadButton.new(); jb.button_index = PAD[a]; InputMap.action_add_event(a, jb)
		if AXES.has(a):
			var ja := InputEventJoypadMotion.new(); ja.axis = AXES[a][0]; ja.axis_value = AXES[a][1]; InputMap.action_add_event(a, ja)
	var lm := InputEventMouseButton.new(); lm.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("atk", lm)
	var rm := InputEventMouseButton.new(); rm.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("guard", rm)
	var mm := InputEventMouseButton.new(); mm.button_index = MOUSE_BUTTON_MIDDLE; InputMap.action_add_event("lock", mm)
	var lt := InputEventJoypadMotion.new(); lt.axis = JOY_AXIS_TRIGGER_LEFT; lt.axis_value = 1.0; InputMap.action_add_event("guard", lt)
	var rt := InputEventJoypadMotion.new(); rt.axis = JOY_AXIS_TRIGGER_RIGHT; rt.axis_value = 1.0; InputMap.action_add_event("q", rt)

func _ready() -> void:
	I = self
	Touch.detect()
	setup_input()
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = Hud.new(); add_child(hud)
	hud.show_loading()
	G.init_saves()
	G.load_game()
	_load_settings()
	await get_tree().process_frame
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	world = World.new(); world.name = "World"; world.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(world)
	await world.build(hud.loading_progress)
	hud.loading_progress.call(0.93, "Dressing the cast")
	await get_tree().process_frame
	Rig.preload_models()
	hud.loading_progress.call(0.96, "Waking the sect")
	await get_tree().process_frame
	var rain := Rain.new(); rain.name = "Rain"; add_child(rain)
	fx = Fx.new(); fx.name = "Fx"; fx.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(fx)
	director = Director.new(); director.name = "Director"; director.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(director)
	player = Player.new(); player.name = "Player"; player.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(player)
	player.global_position = world.arrays[0].pos + Vector3(0, 0.1, 0)
	player.yaw = PI
	player.hp = player.max_hp(); player.qi = player.max_qi()
	player.rig.play("Sitting_Idle", 0.0)
	player.lotus.influence = 1.0
	cam = CamRig.new(); cam.name = "Cam"; cam.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(cam)
	cam.target = player.global_position + Vector3(0, 1.3, 0)
	_spawn_npcs()
	hud.apply_settings()
	director.populate()
	print("world ready in %d ms" % (Time.get_ticks_msec() - t0))
	Sfx.start_ambience()
	# let grass and shaders settle before revealing
	for i in 20: await get_tree().process_frame
	mode = "title"
	hud.show_title()
	if G.pending != "":
		# chosen on the title screen before the world was rebuilt for this character
		var newg := G.pending == "new"; G.pending = ""
		hud.title_stage = ""; start(newg)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("run="):
			var tn: Node = load("res://tools/%s.gd" % arg.substr(4)).new(); tn.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(tn)
	if "profile" in OS.get_cmdline_user_args():
		var pf: Node = load("res://tools/profile.gd").new(); pf.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(pf)
	if "autotest" in OS.get_cmdline_user_args():
		var at: Node = load("res://tools/autotest.gd").new(); at.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(at)

func _spawn_npcs() -> void:
	var looks := {
		elder = [{mh = "elder", robe = Color("e9e4d6"), trim = Color("1c4f5d"), hair = Color("dcd8cf"), beard = true, crown = true, long_hair = true, sword = false}, "Elder Wen", "Idle_FoldArms", true],
		alchemist = [{mh = "alchemist", robe = Color("7a4a2a"), trim = Color("2e1e14"), hair = Color("3a3028"), female = true, sword = false}, "Alchemist Lu", "Idle", true],
		archivist = [{mh = "archivist", robe = Color("3e5a6e"), trim = Color("1a2630"), hair = Color("5a5550"), beard = true, sword = false}, "Archivist Shen", "Idle_FoldArms", true],
		gate = [{mh = "disciple_m2", robe = Color("5f8f80"), trim = Color("1d4446"), sword = true}, "Gate Disciple Han", "Sword_Idle", true],
		smith = [{mh = "disciple_m", robe = Color("5a4636"), trim = Color("2a2018"), pants = Color("3a3028"), sleeves = false, sword = false, robe_len = 0.45, skin = Color("b9855e")}, "Forge-master Bo", "Idle_FoldArms", true],
		veiled = [{mh = "bandit", robe = Color("1e1418"), trim = Color("6a1020"), pants = Color("140c10"), hat = "douli", mask = true, sword = false, robe_len = 0.95}, "The Veiled Man", "Idle_FoldArms", true],
		herbmaster = [{mh = "disciple_f", robe = Color("5a7a4a"), trim = Color("2a3a20"), hair = Color("2a2018"), female = true, sword = false, robe_len = 0.85, hat = "douli"}, "Herb-mistress Yun", "Idle_Talking", true],
		keeper = [{mh = "keeper", robe = Color("8a7458"), trim = Color("3b2c1f"), hair = Color("2a221c"), female = true, sword = false, robe_len = 0.9}, "Tea-house Keeper Mei", "Idle_Talking", true],
	}
	for id in looks:
		if not world.npc_spots.has(id): continue
		var n := Npc.new(); n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
		n.setup(id, world.npc_spots[id], looks[id][0], looks[id][1], looks[id][2], looks[id][3])
		npcs.append(n)
	for f in world.folk:
		var n := Npc.new(); n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
		n.setup(f.id, f.xf, f.look, f.name, f.anim, true); n.duty = f.get("duty", {})
		npcs.append(n)
	for i in 4:
		var k := "disciple%d" % i
		if not world.npc_spots.has(k): continue
		var n := Npc.new(); n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n)
		n.setup(k, world.npc_spots[k], {mh = ["disciple_m", "disciple_f", "disciple_m2", "disciple_m"][i], robe = Color("8d7a5c") if i % 2 else Color("5f8f80"), trim = Color("4a3526") if i % 2 else Color("1d4446"), sword = true, female = i == 1}, "", "Sword_Idle", false)
		npcs.append(n)

# ───────────── flow ─────────────
func start(new_game: bool) -> void:
	if new_game:
		var nm := G.char_name; var fem := G.female
		G.reset(); G.char_name = nm; G.female = fem
		player.dress()
		player.hp = player.max_hp(); player.qi = player.max_qi()
		player.global_position = world.arrays[0].pos + Vector3(0, 0.1, 0)
		G.save()
	mode = "play"
	player.state = "sit"; player.t = 0.0
	player.rig.play("Sitting_Idle", 0.0)
	hud.show_game()
	Touch.mouse(Input.MOUSE_MODE_CAPTURED)
	if new_game:
		hud.banner("Nine Cloud Peak", "You sit in the sect's spirit array. Rise when ready: move to stand.", 4.5)
		await get_tree().create_timer(4.6).timeout
		hud.toast("Elder Wen waits in the main hall. Press F near people to speak.", Color("f6eddb"))
		await get_tree().create_timer(3.0).timeout
		hud.toast("New to the path? Press H for the guidebook.", Color("8ff0d2"))
	else:
		hud.banner(G.char_name if G.char_name != "" else G.qname(), "%s %s  ·  %s" % [G.qname(), G.stage_name(), G.body_name()], 2.5)

## Play another character: the world is rebuilt around their save (opened chests, gear, NPCs), then play starts.
func switch_to(sl: String, new_game := false) -> void:
	if G.slot != "" and mode in ["play", "pause", "dialog"]: G.save()
	G.slot = sl; G.pending = "new" if new_game else "load"
	if not new_game: G.load_game()
	get_tree().paused = false
	# deferred: the click that asked for this is still being delivered to the HUD, which would leave the tree mid-event
	get_tree().reload_current_scene.call_deferred()

func show_menu(which: String) -> void:
	mode = "menu"
	Touch.mouse(Input.MOUSE_MODE_VISIBLE)
	hud.show_menu(which)

func pause(on: bool) -> void:
	if on:
		mode = "pause"; get_tree().paused = true
		Touch.mouse(Input.MOUSE_MODE_VISIBLE)
		hud.show_pause()
	else:
		mode = "play"; get_tree().paused = false
		Touch.mouse(Input.MOUSE_MODE_CAPTURED)
		hud.show_game()

func dialog(on: bool, npc: Node3D = null) -> void:
	mode = "dialog" if on else "play"
	get_tree().paused = on
	# the camera and the one you're talking to keep living while the world holds its breath
	if cam.talk_to and is_instance_valid(cam.talk_to): cam.talk_to.process_mode = Node.PROCESS_MODE_PAUSABLE
	cam.talk_to = npc if on else null
	if npc: npc.process_mode = Node.PROCESS_MODE_ALWAYS
	Touch.mouse(Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED)

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		for k in hud.settings: hud.settings[k] = cf.get_value("s", k, hud.settings[k])
	hud.apply_settings()

func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in hud.settings: cf.set_value("s", k, hud.settings[k])
	cf.save("user://settings.cfg")

# ───────────── input ─────────────
func _unhandled_input(ev: InputEvent) -> void:
	if mode == "loading": return
	if ev.is_action_pressed("pause"):
		if mode == "play": pause(true)
		elif mode == "pause": pause(false)
		elif mode == "dialog": hud.close_dialog()
		get_viewport().set_input_as_handled(); return
	if ev.is_action_pressed("map") and hud.screen == "map":
		hud.toggle_map(); get_viewport().set_input_as_handled(); return
	if ev.is_action_pressed("inv") and (mode == "play" or hud.screen in ["inv", "sheet"]):
		hud.toggle_inv(); get_viewport().set_input_as_handled(); return
	if mode != "play": return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam.look(ev.relative.x, ev.relative.y)
	elif ev is InputEventMouseButton and ev.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Touch.mouse(Input.MOUSE_MODE_CAPTURED); return
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP: cam.zoom(-0.6)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam.zoom(0.6)
	if ev.is_echo(): return
	if ev.is_action_pressed("interact") and player.interact_target:
		player.press("interact"); return
	if ev.is_action_pressed("map"): hud.toggle_map(); get_viewport().set_input_as_handled(); return
	if ev.is_action_pressed("sense"):
		if not G.techs.has("sense"): hud.toast("You have not learnt Qi Sense (Rogue Disciples carry the manual)", Color(1, 1, 1, 0.7)); return
		G.sense_on = not G.sense_on; Sfx.play("click", -6.0, 1.3 if G.sense_on else 0.8)
		hud.toast("Qi Sense " + ("on: the best qi and training grounds for you glow" if G.sense_on else "off"), Color("8fe9cb")); return
	if ev.is_action_pressed("pace_down") or ev.is_action_pressed("pace_up"):
		# 10% steps down to 20%, then finer: 15, 10, 5, 2, 1%
		var steps := [0.01, 0.02, 0.05, 0.1, 0.15, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
		var i := 0
		for j in steps.size(): if absf(steps[j] - G.pace) < absf(steps[i] - G.pace): i = j
		G.pace = steps[clampi(i + (1 if ev.is_action_pressed("pace_up") else -1), 0, steps.size() - 1)]
		hud.toast("Pace %d%% of your speed" % roundi(G.pace * 100.0), Color("f6eddb")); return
	for a in ["atk", "jump", "dash", "lock", "q", "e", "r", "c", "t", "b", "heavy", "burst", "refine", "pressure", "sheathe", "dance", "flip"]:
		if ev.is_action_pressed(a): player.press(a); return
	for i in 5:
		if ev.is_action_pressed("hot%d" % (i + 1)): player.hot_pill(i); return
	if ev.is_action_pressed("sheet"): hud.toggle_sheet()

func _process(dt: float) -> void:
	if mode == "loading" or player == null: return
	player.guard_held = Input.is_action_pressed("guard")
	# hitstop: briefly slow time on heavy impacts
	if Fx.I and Fx.I.hitstop > 0.0 and mode == "play":
		_hitstop = Fx.I.hitstop; Fx.I.hitstop = 0.0
		Engine.time_scale = 0.08
	if _hitstop > 0.0:
		_hitstop -= dt / maxf(Engine.time_scale, 0.01)
		if _hitstop <= 0.0: Engine.time_scale = 1.0
	if mode == "play":
		world.set_array_active(player.global_position, player.state == "sit")
		Sfx.storm = world.atmo.storm
		save_t += dt
		if save_t > 20.0: save_t = 0.0; G.save()
	G.sat = player.state == "sit"

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and mode != "loading":
		G.save()
	elif what == NOTIFICATION_APPLICATION_PAUSED and mode in ["play", "dialog", "pause"]:   # a phone switching apps may never come back
		G.save()
		if mode == "play": pause(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		hud.back()
