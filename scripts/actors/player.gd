class_name Player
extends Actor
## The cultivator. States: move, atk, dash, cast, call, slam, dive, hurt, dead, sit, train, breach, gather, tech, pill.

# The fighting forms and their timing are in scripts/actors/form_jian.gd, form_dao.gd and form_fist.gd (bare hands).
const ATK_SPEED := 1.25
const FIST_PACE := 0.8    # fists are the quickest weapon by their stats; the form was written for this much of that
const SWIM_SPEED := 6.2
const NO_BLADE := ["Pushup", "Flip_", "Dance_"]   # both hands needed: the blade waits on the back
const WALK_SPEED := 1.8   # held Left Alt: a stroll, however fast you have become
const FLIGHT_CEIL := 420.0   # absolute height sword flight can reach
const FATIGUE_RATE := 0.45   # training tires more slowly than it used to (was 1.0)
const ATK_MOVE := 3.2
const SWIM_SPRINT := 9.0

var state := "sit"
var t := 0.0
var hp := 100.0
var qi := 60.0
var inv := 0.0
var combo := 0
var combo_t := 0.0
var atk := 0
var blow := {}               # the move being struck: an entry of combo_list(), or the opening of a sword form
var did := false
var rush := 0.0
var _swung := false
var _aim := 0.0              # the way the blow goes, and at whom
var _mark: Node3D = null
var _blow_kind := ""
var _atk_held := 0.0
var follow := ""             # the clip of the last blow, while it is still following through
var _yaw_was := 0.0
var _hands_free := false
var buf := ""
var buf_t := 0.0
var cd := {q = 0.0, e = 0.0, r = 0.0, dash = 0.0, lunge = 0.0, heavy = 0.0, burst = 0.0, refine = 0.0, pressure = 0.0}
var jumps := 0
var ride := false
var ride_y := 0.0      # altitude the sword holds while no climb/sink key is held
var ride_fast := false # double-tapped forward on the sword
var _fwd_tap := -1.0
var block := false
var block_t := 0.0
var guard_held := false
var lock: Node3D = null
var sprint := false
var dash_dir := Vector3.FORWARD
var draw_t := 0.0
var heal_t := 0.0
var _bt_fx := 0.0       # breakthrough effects timer
var lift := 0.0         # how far the body floats while breaking through on the qi ladder
var heal_rate := 0.25   # share of max health per second while heal_t runs
var wish := Vector3.ZERO
var lotus: LotusPose
var board: Node3D
var aura_t := 0.0
var fall_from := 0.0
var interact_target: Node3D = null
var swimming := false
var punch := 0        # alternates jab and cross while training
var breach_body := false
var breach_from := "move"   # what you were doing before: a breakthrough returns you to it
var zone_note := ""   # what the place you stand in offers, for the HUD
var gather_node: Node = null
var slow_t := 0.0      # slowed by a foe's qi pressure or frost
var burn_t := 0.0      # burning from an ember nova
var god := false            # debug menu: take no damage
var vis_pos := Vector3.ZERO   # where the body is drawn: smoothed between physics ticks (the camera follows this)
var _prev_pos := Vector3.ZERO
var _board_base := Vector3.ZERO
var was_swimming := false
var air_dashed := false     # one air dash per jump
# stamina: every dodge-type move spends it, so they can be used often but not spammed
const STAM_MAX := 100.0
const STAM_REGEN := 26.0     # per second, after STAM_DELAY without spending
const STAM_DELAY := 0.5
var stamina := STAM_MAX
var stam_wait := 0.0
var stam_flash := 0.0        # the HUD bar flashes when a move was refused

## Spend stamina for a move; refuses (with a flash and a word) when there isn't enough.
func spend_stamina(cost: float) -> bool:
	if god: return true
	if stamina < cost:
		stam_flash = 0.6
		if stam_flash_t <= 0.0: Fx.say(chest(2.2), "Out of breath", Color("ffe08a"), 18); stam_flash_t = 1.2
		return false
	stamina -= cost; stam_wait = STAM_DELAY
	return true
var stam_flash_t := 0.0
func roll_cost() -> float:
	return 25.0 - 3.0 * G.manuals.step
var _dash_press := -9.0     # time of the last Shift press (Shadow Step: press again mid-roll)
var _lunge_hit := {}
var _lunge_k := 1.0
var lunge_target: Node3D = null

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2; collision_mask = 1
	make_shape()
	dress()
	board = Rig.jian(); board.scale = Vector3(3.2, 3.2, 3.2); board.visible = false; add_child(board)
	board.rotation = Vector3(PI * 0.5, 0, 0)
	var steel := (board.get_node("Blade") as MeshInstance3D).material_override.duplicate() as StandardMaterial3D
	steel.emission_enabled = true; steel.emission = Color("7fe0ff"); steel.emission_energy_multiplier = 1.4
	(board.get_node("Blade") as MeshInstance3D).material_override = steel

func dress() -> void:
	if rig: rig.queue_free(); remove_child(rig)
	var r: Dictionary = G.realm_data()
	var look := Outfits.hero_look(G.female, G.path, G.sub, r)
	look.merge({sword = G.weapon == "jian", saber = G.weapon == "dao", back_weapon = true,
		long_hair = G.realm() > 1, crown = G.realm() > 2 and G.path in ["", "righteous"]})
	if look.crown: look.metal = Color("dcaf5d")
	if G.pink():   # the price of more than ten permanent health or qi pills
		var hot := Color("ff3fb4")
		look.merge({robe = hot, trim = Color("ff8ad8"), sash = hot, pants = hot, skirt = Color("ff9ee0"), skin = Color("ff7ac8"), hair = Color("ff2aa0")}, true)
	make_rig(look)
	rig.set_sheathed(G.sheathed); _hands_free = false
	lotus = LotusPose.new(); rig.skel.add_child(lotus)
	rig.set_param("aura_col", r.aura)
	rig.set_param("aura", minf(0.7, 0.15 * G.realm()))

func max_hp() -> float: return G.max_hp()
func max_qi() -> float: return G.max_qi()

# ───────────── input ─────────────
func press(a: String) -> void:
	buf = a; buf_t = 0.25

func _wish() -> Vector3:
	var iv := Input.get_vector("move_l", "move_r", "move_f", "move_b")
	var cam := get_viewport().get_camera_3d()
	if cam == null: return Vector3.ZERO
	var f := -cam.global_basis.z; f.y = 0; f = f.normalized()
	var r := cam.global_basis.x; r.y = 0; r = r.normalized()
	return (f * -iv.y + r * iv.x).limit_length(1.0)

func free_to_act() -> bool:
	match state:
		"move", "sit", "train", "breach", "emote": return true
		"atk": return t * aspd() >= blow.chain
		"cast": return t > 0.32
		"tech": return t > 0.6
		"call": return t > 0.4
		"pill": return t > 0.12
	return false

## The blow has landed and the blade is through: anything but another blow may cut the rest of it short.
func _spent() -> bool:
	return state == "atk" and did and t * aspd() > blow.hit + 0.09

func _act() -> void:
	if buf == "": return
	var a := buf
	if a == "lock":
		buf = ""
		lock = null if lock else Main.I.director.nearest_foe(global_position, 30.0)
		return
	if a == "interact":
		buf = ""
		if interact_target and state in ["move", "sit", "train"]:
			if interact_target is Pickup:
				if interact_target.kind == "herb": start_gather(interact_target)
				elif interact_target.kind == "waystone": Main.I.hud.open_waystone(interact_target)
				else: interact_target.open_chest()
			else: Main.I.hud.open_npc(interact_target)
		return
	if a == "dash":
		if swimming: buf = ""; return     # no rolling in the water
		var now := Time.get_ticks_msec() * 0.001
		var again := now - _dash_press < 0.4
		_dash_press = now
		# Shadow Step: Shift again mid-roll (Golden Core)
		if state == "dash" and again and G.realm() >= 3 and qi >= 6.0 * G.qi_k():
			if spend_stamina(22.0): _shadow_step()
			buf = ""; return
		# Gale Lunge: Shift during a strike (Foundation)
		if state == "atk" and G.realm() >= 2 and cd.lunge <= 0.0:
			if spend_stamina(18.0): _lunge()
			buf = ""; return
		# Air Dash: Shift in mid-air, once per jump (Qi Condensation)
		if air and not ride and G.realm() >= 1 and not air_dashed and state in ["move", "atk"] and global_position.y - ground_y() > 0.8:
			if spend_stamina(20.0): _air_dash()
			buf = ""; return
		if (free_to_act() or state in ["atk", "cast", "hurt"]) and cd.dash <= 0.0:
			if spend_stamina(roll_cost()): _start_dash()
			buf = ""
		return
	if a == "sheathe":
		buf = ""
		if not ride and state in ["move", "sit", "train", "gather"]: toggle_sheathe()
		return
	if not free_to_act() and not (a != "atk" and _spent()): return
	if swimming and a != "jump": buf = ""; return
	buf = ""
	match a:
		"atk": strike()
		"jump": _jump()
		"c": _toggle_sit()
		"t": _toggle_train()
		"dance": _emote(rig.own("Dance"))
		"flip": _emote(rig.own("Flip"))
		"b": _breach()
		"q", "e", "r": _art(a)
		"heavy", "burst", "refine", "pressure": _tech(a)

## Space: jump, double jump (Qi Condensation), then a third press mounts the flying sword (Foundation).
## On the sword: hold Space to climb, hold Ctrl to sink, let go to hold that altitude; sink to the ground to step off.
func _jump() -> void:
	if ride: return
	if not air or swimming:
		velocity.y = 10.0; air = true; jumps = 1; swimming = false; state = "move"; Sfx.play("dash", -8.0, 1.2)
		rig.play("Leap", 0.075, 1.0, true)
	elif G.realm() > 0 and jumps < 2:
		velocity.y = 10.5; jumps = 2; state = "move"; Sfx.play("dash", -6.0, 1.4)
		Fx.ring(global_position, Color("d6fff0"), 1.6, 0.3)
		rig.play("Cloud_Step", 0.095, 1.0, true)
	elif G.realm() > 1 and qi > 5.0 * G.qi_k() and state == "move":
		ride = true; ride_y = global_position.y + 1.0
		rig.play("Mount", 0.11, 1.0, true)
		Sfx.play("cast", -6.0, 1.3); Fx.ring(global_position, Color("7fe0ff"), 2.2, 0.3)

## The world ends in the mountains that close the outer lands: even on the sword you go no further than their crests.
const EDGE := Terrain.HALF - 30.0
var _edge_t := -99.0
func _edge() -> void:
	var p := global_position
	var land := Terrain.h(p.x, p.z)
	if p.y < land - 3.0:   # under the land, however that came about: back on top of it
		global_position.y = maxf(land, Terrain.water(p.x, p.z)) + 0.6; velocity = Vector3.ZERO; ride_y = global_position.y
	if absf(p.x) < EDGE and absf(p.z) < EDGE: return
	if absf(p.x) >= EDGE: velocity.x = 0.0
	if absf(p.z) >= EDGE: velocity.z = 0.0
	global_position = Vector3(clampf(p.x, -EDGE, EDGE), global_position.y, clampf(p.z, -EDGE, EDGE))
	if G.time - _edge_t > 8.0: _edge_t = G.time; Main.I.hud.toast("Beyond these peaks there is only cloud. You turn back.", Color("bfe4ff"))

## Y: sheathe the blade on the back (and fight bare-handed) or draw it again.
func toggle_sheathe() -> void:
	G.sheathed = not G.sheathed
	rig.set_sheathed(G.sheathed or _hands_free)
	Sfx.play("clank", -8.0, 1.4 if G.sheathed else 1.1)
	Fx.say(chest(2.2), "Blade sheathed · bare hands" if G.sheathed else "%s drawn" % G.WEAPONS[G.weapon].n, Color("f6eddb"), 18)
	G.changed.emit()

func combo_list() -> Array:
	return Rig.BladeForms.combo(_form())
## Which form the hands know now: 0 jian, 1 dao, 2 bare hands.
func _form() -> int:
	return 2 if G.sheathed else (1 if G.weapon == "dao" else 0)
## Waiting for the next blow, in the guard of whatever is in hand.
func _stance() -> String:
	return "Sword_Idle" if not G.sheathed else (rig.blade_prefix + "Fist_Guard" if rig.blade_prefix != "" else "Idle")
func aspd() -> float:
	return ATK_SPEED * G.strike_speed() * (FIST_PACE if G.sheathed else 1.0)

func _toggle_sit() -> void:
	if state == "sit": _stand(); return
	if air or Main.I.director.trib: return
	state = "sit"; t = 0.0; G.sat = true; draw_t = 0.0; velocity = Vector3.ZERO
	rig.play("Sitting_Idle", 0.4)
	Sfx.play("gong", -18.0, 2.0, 0.0)

## T: body refining. Strikes at the air (or the dummies) raise the Body realm; the place sets how fast.
func _toggle_train() -> void:
	if state == "train":
		_stand()
		if rig.cur in [rig.own("Pushup_In"), rig.own("Pushup")]: rig.play(rig.own("Pushup_Out"), 0.25, 1.5, true); follow = rig.cur   # get up again
		return
	if air or swimming or ride or Main.I.director.trib: return
	state = "train"; t = 0.0; punch = 0; velocity = Vector3.ZERO; draw_t = 0.0
	_train_pose(0.2)

## The body is trained with push-ups (or blows at the air, should the clip be missing).
func _pushups() -> bool: return Rig.library.has_animation(rig.own("Pushup"))
func _train_pose(blend: float) -> void:
	if _pushups(): rig.play(rig.own("Pushup_In"), blend, 1.5, true)
	else: rig.play("Punch_Jab", blend, 1.1, true)

## N dances, J flips over the hands (his: a spin on one hand, a back flip into a sweeping kick). Moving, striking or guarding breaks it off.
func _emote(n: String) -> void:
	if state == "emote" and rig.cur == n: _stand(); return
	if air or swimming or ride or Main.I.director.trib or not Rig.library.has_animation(n): return
	state = "emote"; t = 0.0; velocity = Vector3.ZERO; follow = ""
	rig.play(n, 0.25, 1.0, true)

## Techniques from manuals: Z Iron Mountain Fist, X Dantian Burst, V Blood-Boiling Art, G Qi Pressure.
func _tech(k: String) -> void:
	var tc: Dictionary = G.TECHS[k]
	if not G.techs.has(k): Fx.say(chest(2.2), "You have not learnt this technique", Color("f6eddb"), 18); return
	if not G.tech_ready(k): Fx.say(chest(2.2), "%s needs %s" % [tc.n, tc.req], Color("f6eddb"), 18); return
	if cd[k] > 0.0 or air or swimming: return
	var d := Main.I.director
	match k:
		"heavy":
			if qi < tc.qi * G.qi_k(): Fx.say(chest(2.2), "Not enough qi", Color("8fe9cb"), 20); return
			qi -= tc.qi * G.qi_k()
			state = "tech"; t = 0.0; did = false; buf = ""
			var e := lock if lock else d.nearest_foe(global_position, 6.0, fwd(), 0.2)
			if e: yaw = atan2(dir_to(e).x, dir_to(e).z)
			rig.play("Punch_Cross", 0.06, 0.8, true); Sfx.play("dash", -4.0, 0.6)
		"burst":
			if qi < tc.qi * G.qi_k(): Fx.say(chest(2.2), "Not enough qi", Color("8fe9cb"), 20); return
			var spent := qi; qi = 0.0
			var radius := minf(12.0, 4.0 + spent / 40.0)
			state = "cast"; t = 0.0; did = true
			rig.play("Spell_Simple_Shoot", 0.05, 1.2, true)
			d.qi_burst(self, radius, minf(12.0, 1.0 + spent / 20.0))
		"refine":
			if qi < max_qi() * 0.3: Fx.say(chest(2.2), "Not enough qi", Color("8fe9cb"), 20); return
			qi -= max_qi() * 0.3
			var was := max_hp()
			G.refine_t = 10.0
			hp *= max_hp() / was if was > 0.0 else 1.0
			Sfx.play("gong", -6.0, 0.7, 0.0); Fx.ring(global_position, Color("ff4a3a"), 4.0, 0.5)
			Fx.burst(chest(), Color("ff5a4a"), 40, 6.0, 0.14, 0.6, -2.0)
			Fx.say(chest(2.4), "Blood boils ×%.1f" % G.refine_mult(), Color("ff7a6a"), 26)
		"pressure":
			if not d.pressure_on and qi < max_qi() * 0.1: Fx.say(chest(2.2), "Not enough qi", Color("8fe9cb"), 20); return
			d.start_pressure(self)
	cd[k] = tc.cd

## F at a herb: crouch and gather for a few seconds. Moving or being hit stops it.
func start_gather(pk: Node) -> void:
	if not pk.available(): return
	state = "gather"; t = 0.0; gather_node = pk; velocity = Vector3.ZERO
	yaw = atan2(pk.global_position.x - global_position.x, pk.global_position.z - global_position.z)
	rig.play("Crouch_Idle", 0.25)

func gather_k() -> float:
	return clampf(t / gather_node.gather_time(), 0.0, 1.0) if state == "gather" and is_instance_valid(gather_node) else 0.0

## B: break through once Max Qi (or Max Health, Shift+B or when only the body is ready) meets the stage's
## requirement. Fatigue above 20 refuses.
func _breach() -> void:
	var d := Main.I.director
	if d.trib or air or ride or swimming: return
	if G.lvl >= G.LAST and G.blvl >= G.BLAST: return
	var want_body := Input.is_key_pressed(KEY_SHIFT) or (Touch.on and Touch.body_break) or (G.bfull() and not G.full()) or G.lvl >= G.LAST
	if not want_body and not G.full():
		var cur := G.body_power() if want_body else G.qi_power()
		var rq := G.body_req(G.blvl) if want_body else G.qi_req(G.lvl)
		Fx.say(chest(2.2), "%s %s / %s needed" % ["Max health" if want_body else "Max qi", G.fmt(cur), G.fmt(rq)], Color("ff9080") if want_body else Color("9fe9ff"), 20)
		Main.I.hud.toast(("Train (T) to raise your max health." if want_body else "Meditate (C) to raise your max qi.") + "  Pills that raise it count too.", Color("e8dcc0")); return
	if G.fatigue > 20.0:
		Fx.say(chest(2.2), "Too fatigued to break through (%d)" % int(G.fatigue), Color("ffb080"), 20)
		Main.I.hud.toast("Rest, meditate or take a Calm Spirit Pill (4) to clear fatigue.", Color("ffb080")); return
	breach_body = want_body
	# the breakthrough is paid for: qi for the qi ladder, health for the body
	var cost := bt_cost(breach_body)
	if breach_body and not G.bfull():   # you may always try the body: short of the requirement it fails at 1 health
		Main.I.hud.toast("Body tempering %s of %s: the breakthrough will fail, leaving you at 1 health and exhausted." % [G.fmt(G.body_power()), G.fmt(G.body_req(G.blvl))], Color("ff9080"))
	if not breach_body and qi < cost:
		Fx.say(chest(2.2), "Not enough qi to break through (needs %s)" % G.fmt(cost), Color("9fe9ff"), 20); return
	breach_from = state if state in ["sit", "train"] else "move"
	if not breach_body and G.major_next():
		qi -= cost
		d.break_through(); return          # a major realm: straight into the tribulation
	state = "breach"; t = 0.0; velocity = Vector3.ZERO
	rig.play("Crouch_Idle" if breach_body else "Spell_Simple_Idle", 0.3)   # its own stance, not the meditation seat
	Sfx.play("gong", -14.0, 1.6, 0.0)

## Flight speed grows with your qi pool: +2.4% a qi stage (more with Max Qi pills), up to ×4.
func flight_mult() -> float:
	return clampf(1.0 + 0.024 * G.lvl * max_qi() / maxf(1.0, G.qi_raw()), 1.0, 4.0)

func bt_cost(body: bool) -> float:
	return G.bt_cost_frac(body) * (max_hp() if body else max_qi())

func breach_k() -> float:
	return clampf(t / G.bt_time(breach_body), 0.0, 1.0) if state == "breach" else 0.0

func _stand() -> void:
	state = "move"; t = 0.0

## After a breakthrough: back to meditating or training, whichever you were doing.
func _resume() -> void:
	match breach_from:
		"train": state = "train"; t = 0.0; punch = 0; draw_t = 0.0; _train_pose(0.25)
		"sit": state = "sit"; t = 0.0; draw_t = 0.0; rig.play("Sitting_Idle", 0.3)
		_: _stand(); rig.play("Idle", 0.3)

func _start_dash() -> void:
	state = "dash"; t = 0.0
	cd.dash = 0.62 - 0.08 * G.manuals.step
	inv = 0.34
	dash_dir = wish.normalized() if wish.length() > 0.1 else fwd()
	yaw = atan2(dash_dir.x, dash_dir.z)
	combo = 0
	rig.play(rig.own("Roll"), 0.05, 1.7, true)
	Sfx.play("dash", -4.0)
	Fx.burst(global_position + Vector3(0, 0.3, 0), Color("cfc4a8"), 12, 2.5, 0.5, 0.5, 0.0, 0.0, true)

## Air Dash: a burst sideways or forward through the air; you hang for a moment.
func _air_dash() -> void:
	air_dashed = true
	state = "airdash"; t = 0.0; inv = 0.2
	dash_dir = wish.normalized() if wish.length() > 0.1 else fwd()
	yaw = atan2(dash_dir.x, dash_dir.z)
	rig.play("NinjaJump_Start", 0.05, 2.0, true)
	Sfx.play("dash", -4.0, 1.3)
	Fx.ring(global_position, Color("d6fff0"), 1.4, 0.25)

## Gale Lunge: break off a strike into a long blade-first dash that cuts everything on its way.
func _lunge() -> void:
	state = "lunge"; t = 0.0; inv = 0.3; cd.lunge = 2.2 - 0.2 * G.manuals.step
	_lunge_hit.clear()
	var e: Node3D = lock if lock and is_instance_valid(lock) and flat_dist(lock) < 12.0 else Main.I.director.nearest_foe(global_position, 9.0, fwd(), 0.2)
	dash_dir = dir_to(e) if e else (wish.normalized() if wish.length() > 0.1 else fwd())
	dash_dir.y = 0.0; dash_dir = dash_dir.normalized()
	# reach the target: stop just past it (the base profile covers ~6.5 m)
	_lunge_k = clampf((flat_dist(e) + 1.2) / 6.5, 0.5, 1.5) if e else 1.0
	lunge_target = e
	yaw = atan2(dash_dir.x, dash_dir.z)
	if not G.sheathed: rig.play("Sword_Dash_RM", 0.04, 1.6, true)
	else: rig.play(rig.blade_prefix + "Fist_Fly", 0.06, 1.0, true)   # bare-handed it is a flying kick
	Sfx.play("swing", -2.0, 0.8); Sfx.play("dash", -4.0, 0.9)

## Shadow Step: vanish mid-roll and reappear a few metres on, leaving an afterimage.
func _shadow_step() -> void:
	qi -= 6.0 * G.qi_k()
	var from := global_position
	var dir := dash_dir if dash_dir.length() > 0.1 else fwd()
	var dist: float = 7.0 + 0.5 * G.manuals.step
	var q := PhysicsRayQueryParameters3D.create(chest(1.0), chest(1.0) + dir * dist, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit: dist = maxf(0.0, from.distance_to(Vector3(hit.position.x, from.y, hit.position.z)) - 0.8)
	var to: Vector3 = from + dir * dist
	to.y = maxf(to.y, ground_y_at(to) + 0.05)
	global_position = to; _prev_pos = to
	inv = maxf(inv, 0.35); cd.dash = 0.3
	var col: Color = G.realm_data().aura
	Fx.burst(from + Vector3(0, 1.0, 0), Color(0.1, 0.1, 0.12), 26, 3.0, 0.3, 0.5, -1.0, 0.0, true)
	Fx.burst(to + Vector3(0, 1.0, 0), col, 20, 4.0, 0.14, 0.35, 0.0)
	Fx.ring(to, col, 2.0, 0.3)
	Sfx.play("cast", -6.0, 1.6)
	state = "move"; t = 0.0

## Your chosen pace (- / =) only trims speed you have gained: the base walk and flight are never cut.
func _pace(riding: bool) -> float:
	var gained := flight_mult() if riding else G.move_mult()
	if gained <= 1.0: return 1.0
	return (1.0 + (gained - 1.0) * G.pace) / gained

## The ground below you: the terrain, or anything built over it (the Cloud Sea Terrace, roofs, bridges).
var _gy_f := -1; var _gy := 0.0
func ground_y() -> float:
	var f := Engine.get_physics_frames()
	if f == _gy_f: return _gy
	_gy_f = f
	_gy = Terrain.h(global_position.x, global_position.z)
	if global_position.y - _gy > 1.5 and is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), Vector3(global_position.x, _gy, global_position.z), 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty(): _gy = maxf(_gy, hit.position.y)
	return _gy

func ground_y_at(p: Vector3) -> float:
	return Terrain.h(p.x, p.z)

func _art(k: String) -> void:
	var i := ["q", "e", "r"].find(k)
	var a: Dictionary = G.ARTS[i]
	if G.realm() < a.r: Fx.say(chest(2.2), "Needs " + G.qname(a.r), Color("f6eddb"), 20); return
	if cd[k] > 0.0: return
	if qi < a.qi * G.qi_k(): Fx.say(chest(2.2), "Not enough qi", Color("8fe9cb"), 20); return
	if k == "e" and air: return
	qi -= a.qi * G.qi_k(); cd[k] = a.cd
	var d := Main.I.director
	match k:
		"q":
			state = "cast"; t = 0.0; did = false
			var e := lock if lock else d.nearest_foe(global_position, 22.0, fwd(), 0.3)
			if e: yaw = atan2(dir_to(e).x, dir_to(e).z)
			rig.play("Punch_Cross", 0.06, 1.3, true); Sfx.play("cast", -4.0)
		"e":
			state = "slam"; t = 0.0; did = false; velocity.y = 13.0; air = true; inv = 0.8
			var e := lock if lock else d.nearest_foe(global_position, 12.0, fwd(), 0.1)
			if e:
				yaw = atan2(dir_to(e).x, dir_to(e).z); rush = minf(flat_dist(e), 11.0) / 0.62
			else: rush = 5.0
			rig.play("NinjaJump_Start", 0.05, 1.3, true); Sfx.play("dash", -2.0, 0.8)
		"r":
			state = "call"; t = 0.0
			rig.play("OverhandThrow", 0.08, 1.5, true); Sfx.play("swords", -2.0)
			d.flying_swords(self, 7 + 2 * G.manuals.swords)

## Swallow a pill from the inventory (key recipe:grade:quality). Returns "" or why it could not be taken.
## Any number may be taken one after another; meditating or training goes on while you swallow it.
## 1-5: take the pill on that hotkey (any time you are alive, even mid-fight or mid-meditation).
func hot_pill(i: int) -> void:
	if state == "dead": return
	var k := G.hot_pill(i)
	if k == "":
		Fx.say(chest(2.2), "No pill on key %d: assign one in the inventory (I)" % (i + 1) if G.hotbar[i] == "" else "None left", Color("f6eddb"), 18)
		return
	var nm: String = G.RECIPES[k.get_slice(":", 0)].n
	var msg := take_pill(k)
	if msg != "": Main.I.hud.toast(msg, Color("ff9070"))
	else: Fx.say(chest(2.2), nm, G.RECIPES[k.get_slice(":", 0)].get("col", Color("8ff0d2")), 16)

func take_pill(key: String) -> String:
	if int(G.elixirs.get(key, 0)) <= 0: return "None left."
	var rid := key.get_slice(":", 0); var q := G.pill_q(key)
	var r: Dictionary = G.RECIPES[rid]
	if r.has("inst"):
		if r.inst == "ward": return "A Thunder Ward is swallowed by itself when tribulation lightning strikes."
		G.use_pill(key)
		var a := G.inst_amount(r.inst, q)
		match r.inst:
			"heal":   # pills taken one after another add up: what is still to come plus this one, over two seconds
				var left := heal_rate * maxf(heal_t, 0.0) + a
				heal_t = 2.0; heal_rate = left / 2.0
			"qi": qi = minf(max_qi(), qi + max_qi() * a)
			"essence": G.add_essence(G.need() * a)
			"calm": G.fatigue = maxf(0.0, G.fatigue * (1.0 - a) - 0.01)
	else:
		var msg: String = G.take_elixir(key)
		if msg != "": return msg
	if not state in ["sit", "train", "breach"]:
		state = "pill"; t = 0.0
		rig.play("Consume", 0.1, 1.6, true)
	Fx.burst(chest(), r.get("col", Color("8ff0d2")), 20, 2.0, 0.15, 1.0, -1.0)
	Sfx.play("orb0", -6.0, 0.8)
	G.changed.emit()
	return ""

func strike() -> void:
	var d := Main.I.director
	var e: Node3D = lock if lock and flat_dist(lock) < 9.0 else d.nearest_foe(global_position, 5.5, wish if wish.length() > 0.1 else fwd(), -0.2)
	if e == null: e = d.nearest_foe(global_position, 3.0)
	if air and global_position.y - ground_y() > 1.1:
		state = "dive"; t = 0.0; ride = false
		if e: yaw = atan2(dir_to(e).x, dir_to(e).z)
		rush = clampf(flat_dist(e) * 3.0, 6.0, 15.0) if e else 10.0
		rig.play("Sword_Regular_C", 0.06, 2.2, true); Sfx.play("dash", -4.0)
		return
	var kind: String = "fist" if G.sheathed else G.weapon
	var list := combo_list()
	if kind != _blow_kind or combo >= list.size(): combo = 0; combo_t = 0.0
	_blow_kind = kind
	# how long the last blow has been over: the form runs on through it, or picks up again from where it came to rest
	var running: bool = rig.cur == rig.blade_prefix + blow.get("anim", "?") and rig.anim.is_playing()
	var over: float = rig.pos() - blow.chain if running else 1.0
	var fresh := combo_t <= 0.0 or (combo == 0 and not running)
	atk = combo; combo = (combo + 1) % list.size()
	blow = Rig.BladeForms.opening(_form()) if fresh else list[atk]
	combo_t = maxf(1.0, blow.chain / aspd() + 0.55)
	var from := clampf(over, 0.0, 0.05) if over < 0.08 else 0.0
	state = "atk"; t = from / aspd(); did = false; _swung = false; _mark = e
	_aim = yaw
	if e: _aim = atan2(dir_to(e).x, dir_to(e).z)
	elif wish.length() > 0.1: _aim = atan2(wish.x, wish.z)
	rush = minf(clampf(flat_dist(e) - (1.1 if G.sheathed else 1.4), 0.0, 3.4) / (blow.hit / aspd()), 18.0) if e else 0.0
	rig.blade_strike(blow, aspd(), G.realm_data().aura, 0.08 if fresh else (0.03 if from > 0.0 else 0.13), from)

## The whistle of the blow comes just before it lands, however long the wind-up is.
func _swing_sound() -> void:
	_swung = true
	if blow.has("limb"): Sfx.play("swing", -8.0 if blow.get("low", false) or "Foot" in blow.limb[0] or blow.get("heavy", false) else -11.0, 0.95 if blow.get("low", false) or "Foot" in blow.limb[0] else (1.1 if blow.get("heavy", false) else 1.3 + 0.06 * (atk % 3)))
	elif G.weapon == "dao": Sfx.play("swing", -5.0, 0.68 if blow.get("heavy", false) else 0.78)
	else: Sfx.play("swing", -7.0, 0.92 if blow.get("heavy", false) else 1.04 + 0.07 * (atk % 3))

# ───────────── damage ─────────────
## Returns false (ignored/parried), true (took the hit) or "reflect" (parried a projectile).
func hurt(dmg: float, src: Vector3, hard := false, foe: Node = null, shot := false) -> Variant:
	if state == "dead" or inv > 0.0 or god or Main.I.mode != "play": return false
	dmg /= sqrt(G.refine_mult()) * G.buff("def")
	if block and not hard:
		yaw = atan2(src.x - global_position.x, src.z - global_position.z)
		if block_t < 0.24:
			Sfx.play("parry", -2.0); Fx.kick(0.2, 0.1)
			Fx.burst(chest(1.3) + fwd() * 0.5, Color("ffd35a"), 30, 9.0, 0.14, 0.35, 4.0)
			Fx.say(chest(2.2), "Parry", Color("ffd35a"), 34)
			qi = minf(max_qi(), qi + 14.0 * G.qi_k()); inv = 0.25
			if foe and foe.has_method("parried"): foe.parried()
			rig.play("Sword_Block", 0.02, 2.0, true)
			return "reflect" if shot else false
		dmg *= 0.25
		Fx.burst(chest(), Color("bfe9dd"), 10, 5.0, 0.1, 0.25)
		Sfx.play("clank", -4.0); hp -= dmg; qi = maxf(0.0, qi - 4.0); inv = 0.15
		Fx.kick(0.12); Fx.say(chest(2.1), G.fmt(dmg), Color("bfe9dd"), 20)
	else:
		hp -= dmg; inv = 0.55; flash = 1.0
		Sfx.play("hurt", -2.0); Fx.kick(0.35, 0.05)
		Fx.say(chest(2.1), G.fmt(dmg), Color("ff8a6f"), 26)
		G.add_body(G.bneed() * 0.03 * minf(1.0, dmg / max_hp()))    # blows taken temper the body
		if state == "sit": Main.I.hud.banner("Meditation broken", "", 1.3)
		if state == "breach": Main.I.hud.banner("Breakthrough broken", "", 1.3)
		if not state in ["slam", "dive", "dash"]:
			state = "hurt"; t = 0.0
			var a := atan2(global_position.x - src.x, global_position.z - src.z)
			velocity.x = sin(a) * 6.0; velocity.z = cos(a) * 6.0
			rig.play("Hit_Knockback" if hard else "Hit_Chest", 0.05, 1.4, true)
	if hp <= 0.0: die()
	return true

func die() -> void:
	hp = 0.0; state = "dead"; t = 0.0; lock = null; ride = false
	var in_trib := Main.I.director.trib != null
	Main.I.director.end_trib(false)
	if G.cult > 0.0: G.cult *= 0.6 if in_trib else 0.5
	G.ess *= 0.5; G.fatigue = 100.0
	Main.I.hud.banner("The heavens reject you" if in_trib else "Qi deviation", "You wake in the spirit array with part of your cultivation lost.", 3.5)
	Sfx.play("gong", -4.0, 1.0, 0.0)
	rig.play("Death01", 0.1, 1.0, true)
	G.save()

## Health and qi come back slowly by themselves, whatever you are doing. A breakthrough's cost is left to drain, and
## flight still has to be paid for: at high stages it costs less than this would give back.
const REGEN := 0.005        # share of the full bar per second
const TRAIN_REGEN := 0.02   # health while training, on top of REGEN and of what the training itself adds
func _regen(H: float, Q: float, dt: float) -> void:
	if state in ["dead", "breach"]: return
	hp = minf(H, hp + H * REGEN * dt)
	if not ride: qi = minf(Q, qi + Q * REGEN * dt)

## Timers and drains that run whatever the cultivator is doing, and the note on what this place offers.
func _step_cultivation(dt: float) -> void:
	if G.blood_t > 0.0: G.blood_t = maxf(0.0, G.blood_t - dt)
	var was_hp := max_hp()
	G.tick_buffs(dt)
	if max_hp() < was_hp: hp = minf(hp, max_hp())
	slow_t = maxf(0.0, slow_t - dt)
	if burn_t > 0.0 and state != "dead":
		burn_t -= dt; hp -= max_hp() * 0.03 * dt
		if randf() < dt * 12.0: Fx.motes(chest(0.8), Color("ff6a2a"), 1, 0.1, 0.5, 1.0)
		if hp <= 0.0: die()
	if state in ["sit", "train", "breach"]: G.serene += dt
	elif state != "pill": G.serene = 0.0
	match state:
		"sit": G.fatigue = maxf(0.0, G.fatigue - 2.5 * dt)
		"move": if not Main.I.director.in_combat(): G.fatigue = maxf(0.0, G.fatigue - 0.5 * dt)
	var w: World = Main.I.world
	var z: Dictionary = w.training_at(global_position)
	zone_note = ""
	if z.name != "":
		zone_note = z.name + ("  ·  too harsh: needs %s" % G.bname(z.req) if z.harm > 0.0 else "  ·  body training ×%s (T)" % G.fmt(z.mult))
	if zone_note == "":   # hunting grounds: their foe levels, coloured by how they compare to you
		for hz in w.spawn_zones:
			if hz.has("lvr") and Vector2(global_position.x - hz.pos.x, global_position.z - hz.pos.y).length() < hz.r + 10.0:
				zone_note = "Hunting ground  ·  foes %s – %s  ·  %s" % [Hud.foe_rank(hz.lvr[0]), Hud.foe_rank(hz.lvr[1]), "easy for you" if hz.lvr[1] < G.lvl - 3 else ("your match" if hz.lvr[0] <= G.lvl + 3 else "beyond you: beware")]
				break
	var qz: Dictionary = w.qi_zone_at(global_position)
	if qz.name != "":
		var m := w.meditation_mult(global_position)
		if qz.has("path") and qz.path != G.path: zone_note = qz.name + "  ·  only the %s can draw on it" % G.PATHS[qz.path].n
		else: zone_note = qz.name + ("  ·  meditation ×%s (C)" % G.fmt(m) if m > 1.0 else "  ·  needs %s to draw on it" % G.qname(qz.req))

func respawn() -> void:
	var a: Dictionary = Main.I.world.arrays[0]
	global_position = a.pos + Vector3(0, 0.1, 0); velocity = Vector3.ZERO
	hp = max_hp(); qi = max_qi(); state = "sit"; t = 0.0; inv = 2.0
	rig.play("Sitting_Idle", 0.0)
	Main.I.director.calm_foes()

# ───────────── frame ─────────────
## The body moves at the physics rate (60 Hz); screens draw faster. Draw it between its last two ticks so it
## glides instead of stepping, which shows badly at sword speed.
func _process(_dt: float) -> void:   # (_dt is used for the breakthrough lift)
	if _prev_pos.distance_to(global_position) > 6.0: _prev_pos = global_position   # teleports and respawns snap
	vis_pos = _prev_pos.lerp(global_position, Engine.get_physics_interpolation_fraction())
	var off := vis_pos - global_position
	var want_lift := 0.0; var shake := Vector3.ZERO
	if state == "breach":
		if breach_body: shake = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.02 * (0.3 + breach_k())
		else: want_lift = 0.15 + 0.85 * smoothstep(0.0, 1.0, breach_k())
	lift = move_toward(lift, want_lift, _dt * 1.5)
	if rig: rig.position = off + Vector3(0, lift, 0) + shake
	if board: board.position = _board_base + off

var taiji: Taiji
func _step_taiji(dt: float) -> void:
	if taiji == null:
		taiji = Taiji.new(); add_child(taiji)
	var body := state == "train"
	var active := state in ["sit", "train"] and not air   # the breakthrough has its own effects
	if active:
		if body: taiji.build("body", G.brealm(), G.path)
		else: taiji.build("qi", G.realm(), G.path)
	taiji.step(dt, active, global_position)

func _physics_process(dt: float) -> void:
	_prev_pos = global_position
	_step_taiji(dt)
	if Main.I == null or Main.I.mode != "play":
		_idle_visual(dt); return
	t += dt; inv -= dt; combo_t -= dt
	stam_wait -= dt; stam_flash -= dt; stam_flash_t -= dt
	if stam_wait <= 0.0: stamina = minf(STAM_MAX, stamina + STAM_REGEN * dt)
	if combo_t < 0.0: combo = 0
	for k in cd: cd[k] = maxf(0.0, cd[k] - dt)
	if buf != "":
		if state != "atk": buf_t -= dt     # what is asked for during a blow waits its turn
		if buf_t < 0.0: buf = ""
	wish = _wish()
	if lock and (not is_instance_valid(lock) or lock.dead or flat_dist(lock) > 34.0): lock = null
	# holding the button keeps the form going
	_atk_held = _atk_held + dt if Input.is_action_pressed("atk") else 0.0
	if _atk_held > 0.2 and buf == "" and (state == "atk" or (state == "move" and not air and not ride)) and free_to_act(): press("atk")
	if state != "dead": _act()
	var H := max_hp(); var Q := max_qi()
	var want := Vector3.ZERO; var grip := 14.0
	block = state == "move" and guard_held and not air
	block_t = block_t + dt if block else 0.0
	sprint = (Input.is_action_pressed("dash") or Touch.fast) and state == "move" and not block and wish.length() > 0.3 and cd.dash < 0.3
	# on the sword: Shift still rolls (you stay on the blade); double-tap forward for full speed until you let go
	if Input.is_action_just_pressed("move_f"):
		var now := Time.get_ticks_msec() / 1000.0
		if ride and now - _fwd_tap < 0.3: ride_fast = true; Sfx.play("cast", -10.0, 1.8); Fx.ring(global_position, Color("7fe0ff"), 1.6, 0.25)
		_fwd_tap = now
	if ride and Touch.fast and not ride_fast: ride_fast = true; Sfx.play("cast", -10.0, 1.8)   # touch: the stick pulled far out
	if not ride or not (Input.is_action_pressed("move_f") or Touch.fast) or (Touch.on and not Touch.fast and not Input.is_action_pressed("move_f")): ride_fast = false
	if ride and (qi <= 0.5 or not state in ["move", "dash"] or G.realm() < 2): ride = false; jumps = 2
	if heal_t > 0.0: heal_t -= dt; hp = minf(H, hp + H * heal_rate * dt)
	_regen(H, Q, dt)
	lotus.influence = move_toward(lotus.influence, 1.0 if state == "sit" else 0.0, dt * 3.0)
	_step_cultivation(dt)
	match state:
		"move":
			var sp := (24.0 if ride_fast else 13.0) * flight_mult() if ride else ((SWIM_SPRINT if sprint else SWIM_SPEED) * G.mast_mult("swim") if swimming else (2.2 if block else (11.0 if sprint else 7.0) * G.move_mult()))
			sp *= (0.5 if slow_t > 0.0 else 1.0) * (1.25 if G.refine_t > 0.0 else 1.0) * (G.buff("speed") if not ride else 1.0)
			sp *= _pace(ride)
			if Input.is_action_pressed("walk") and not (sprint or ride or swimming or air or block): sp = minf(sp, WALK_SPEED)
			var tr = Main.I.director.trib
			if tr != null and tr.wrath: sp *= 0.1   # Heaven's Wrath: the heavens pin you down
			want = wish * sp
			var near: Node3D = lock if lock else (Main.I.director.nearest_foe(global_position, 9.0) if block else null)
			# strolling (Left Alt) with a foe locked: step back without turning your back on them
			var backing: bool = lock != null and Input.is_action_pressed("walk") and not (sprint or ride or swimming or air or block) and wish.length() > 0.1 and wish.normalized().dot(dir_to(lock)) < -0.35
			if block and near: face(dir_to(near), 18.0, dt)
			elif backing: face(dir_to(lock), 12.0, dt)
			elif wish.length() > 0.1: face(wish, 12.0, dt)
			if ride:
				qi -= 5.0 * G.qi_k() * dt; grip = 4.0
				if rig.cur != "Mount" or rig.done(): rig.play("Ride", 0.14)
			elif swimming:
				grip = 4.5
				if wish.length() > 0.1: G.add_mast("swim", dt * (1.6 if sprint else 1.0))
				rig.play("Swim_Fwd" if wish.length() > 0.1 else "Swim_Idle", 0.3, (1.5 if sprint else 1.15) if wish.length() > 0.1 else 1.0)
			elif air:
				grip = 5.0
				# Use vertical speed so stepping off a cliff or ending an air dash
				# never replays takeoff. Hold the last falling pose on long drops.
				if rig.cur != "Fall" and (velocity.y < -2.0 or rig.cur not in ["Leap", "Cloud_Step"]):
					rig.play("Fall", 0.16)
			elif block:
				grip = 20.0
				var horizontal := Vector3(velocity.x, 0, velocity.z)
				rig.guard(horizontal.rotated(Vector3.UP, -yaw), wish.length() > 0.15 and block_t > 0.12)
			elif rig.cur == "Land" and rig.pos() < (0.065 if wish.length() > 0.1 else 0.18):
				pass # movement is still live while the knees absorb the landing
			elif wish.length() > 0.1:
				follow = ""
				if backing: rig.gait_back(Vector2(velocity.x, velocity.z).length(), not G.sheathed)
				else: rig.gait(Vector2(velocity.x, velocity.z).length(), not G.sheathed, 0.2, sprint)
			else:
				var foes_near := Main.I.director.nearest_foe(global_position, 13.0, Vector3.ZERO, -1.0, true) != null
				if follow != "" and rig.cur == follow and not rig.done(): pass   # let the blow finish instead of snapping back to a stance
				else:
					follow = ""
					rig.play(_stance() if foes_near or lock else "Idle", 0.3)
				if rig.cur == "Sword_Idle" and rig.done(): rig.play("Sword_Idle", 0.2, 1.0, true)
			qi = minf(Q, qi + 2.2 * G.qi_k() * dt)
		"atk":
			var c := blow; var bare: bool = c.has("limb")   # the blow knows: the sword may be put away or drawn while it runs
			var at := t * aspd()
			yaw = lerp_angle(yaw, _aim, 1.0 - exp(-26.0 * dt))
			if not _swung and at > c.hit - (0.1 if bare else 0.13): _swing_sound()
			var wp: Dictionary = G.WEAPONS[G.cur_weapon()]
			grip = 40.0
			if at < c.hit: want = fwd() * rush
			want += wish * ATK_MOVE * G.move_mult()   # you can keep moving (slowly) while striking
			if not did and at >= c.hit:
				did = true
				var col: Color = G.realm_data().aura
				var reach: float = c.reach * (wp.reach if not bare else 1.0)
				if bare:
					var at_limb := Vector3.ZERO
					for bone: String in c.limb: at_limb += rig.skel.global_transform * rig.skel.get_bone_global_pose(rig.skel.find_bone(bone)).origin / c.limb.size()
					Fx.burst(at_limb + fwd() * 0.12, col.lerp(Color.WHITE, 0.5), int(6 + c.mul * 9.0), 3.0 + c.mul * 2.2, 0.09, 0.22, 0.0)
					if c.get("low", false) and is_on_floor(): Fx.burst(at_limb, Color("a89878"), 12, 3.5, 0.4, 0.6, 4.0, 0.8, true)
				elif c.anim == "Jian_Pierce": Fx.burst(chest(1.15) + fwd() * 2.0, col, 10, 3.0, 0.1, 0.15, 0.0)
				var n: int = Main.I.director.melee(self, reach, c.mul * G.strike_mult(), c.kb, c.get("heavy", false), c.get("cone", 0.25))
				if n > 0:
					G.add_mast(wp.mast, float(n) * c.mul * 0.95)
					if not bare: qi = minf(Q, qi + n * c.chain * 1.8)   # fewer, weightier blows bring in as much qi
				if c.get("dust", false) and is_on_floor():
					Fx.burst(global_position + fwd() * 1.3 + Vector3(0, 0.1, 0), Color("a89878"), 16, 4.5, 0.55, 0.7, 4.0, 1.2, true); Fx.kick(0.16)
			if at > c.end or (guard_held and _spent()):
				state = "move"; t = 0.0
				follow = rig.cur
		"dash":
			var k := clampf(t / 0.42, 0.0, 1.0)
			want = dash_dir * lerpf(19.0, 6.0, k); grip = 60.0
			if randf() < 0.6: Fx.motes(chest(0.9), G.realm_data().aura, 1, 0.2, 0.35, 0.0)
			if t > 0.42:
				state = "move"; velocity.x *= 0.45; velocity.z *= 0.45
		"airdash":
			want = dash_dir * 21.0; grip = 60.0
			velocity.y = maxf(velocity.y, 0.0) * 0.5
			if randf() < 0.7: Fx.motes(chest(0.9), Color("d6fff0"), 1, 0.16, 0.3, 0.0)
			if t > 0.26: state = "move"; velocity.x *= 0.6; velocity.z *= 0.6
		"lunge":
			want = dash_dir * lerpf(26.0, 10.0, clampf(t / 0.34, 0.0, 1.0)) * _lunge_k; grip = 60.0
			var col: Color = G.realm_data().aura
			if randf() < 0.8: Fx.motes(chest(1.0), col, 1, 0.18, 0.3, 0.0)
			for e in Main.I.director.foes:
				if not is_instance_valid(e) or not e.alive() or _lunge_hit.has(e): continue
				if flat_dist(e) < 2.6 + (0.6 if e.size > 1.0 else 0.0) and absf(e.global_position.y - global_position.y) < 2.4:
					_lunge_hit[e] = true
					Main.I.director.hurt_foe(e, 1.6 * G.strike_mult(), 7.0, global_position - dash_dir, true)
					G.add_mast(G.WEAPONS[G.cur_weapon()].mast, 1.5)
			if t > 0.36:
				if _lunge_hit.size() > 0: Fx.slash(chest(1.1), rig.global_basis, col, 2.4, 2.8, 0.0, 0.2, 0.4)
				state = "move"; velocity.x *= 0.4; velocity.z *= 0.4
		"cast":
			if not did and t > 0.15:
				did = true
				Main.I.director.qi_palm(self)
			if t > 0.48: state = "move"
		"call":
			if t > 0.6: state = "move"
		"slam":
			grip = 60.0
			if air:
				want = fwd() * rush
				if t > 0.4: velocity.y = minf(velocity.y, -26.0)
				if rig.cur == "NinjaJump_Start" and rig.pos() > 0.6: rig.play("NinjaJump_Idle", 0.1)
			elif not did:
				did = true; t = 0.0
				Main.I.director.slam(self, 6.5 + G.manuals.mountain * 1.2, 3.0 + G.manuals.mountain * 0.6, true)
				rig.play("Sword_Attack", 0.02, 1.5, true); rig.anim.seek(0.38, true)
			elif t > 0.55: state = "move"
		"dive":
			grip = 60.0
			if air:
				want = fwd() * rush; velocity.y = -20.0
			elif not did:
				did = true; t = 0.0
				Main.I.director.slam(self, 3.2, 1.6, false)
				rig.play("Sword_Attack", 0.02, 1.8, true); rig.anim.seek(0.38, true)
			elif t > 0.3: state = "move"
		"hurt":
			want = Vector3(velocity.x, 0, velocity.z); grip = 4.0
			if t > 0.35: state = "move"
		"dead":
			if t > 3.2: respawn()
		"sit":
			var mult := Main.I.world.meditation_mult(global_position)
			qi = minf(Q, qi + Q * 0.16 * dt); hp = minf(H, hp + H * 0.07 * dt)
			if G.lvl < G.LAST:
				var x := minf(G.ess, G.need() * 0.085 * mult * dt)
				G.ess -= x
				G.gain_cult(x + G.qi_rate() * mult * dt)
			if G.lvl < G.LAST: G.add_mast("qi", dt * (1.0 + 0.25 * log(mult) / log(2.0)))
			if randf() < dt * (34.0 if mult > 1.0 else 16.0):
				var a := randf() * TAU; var r := randf_range(1.6, 3.6)
				Fx.motes(global_position + Vector3(sin(a) * r, randf_range(0.2, 2.2), cos(a) * r), G.realm_data().aura, 1, 0.12, 0.9, 0.3)
			if wish.length() > 0.3 or guard_held: _stand()
			if G.lvl < G.LAST:
				draw_t += dt
				if draw_t > 14.0:
					draw_t = 0.0
					if Main.I.director.draw_challenger(global_position): Fx.say(chest(2.3), "Your qi draws a challenger", Color("f6eddb"), 20)
		"emote":
			var looping: bool = Rig.library.get_animation(rig.cur).loop_mode != Animation.LOOP_NONE   # a dance goes on until you move
			if wish.length() > 0.3 or guard_held or (rig.done() and not looping): _stand()
		"train":
			var z: Dictionary = Main.I.world.training_at(global_position)
			var push := _pushups()
			var tk := int(t / 1.24) if push else int(t * 1.9)
			if push and (rig.cur != rig.own("Pushup_In") or rig.done()): rig.play(rig.own("Pushup"), 0.12, 1.2)
			if tk != punch:
				punch = tk
				if not push: rig.play("Punch_Jab" if punch % 2 == 0 else "Punch_Cross", 0.06, 1.2, true)
				Sfx.play("step", -10.0, 0.8 + 0.1 * (punch % 3))
				Fx.burst(chest(0.15 if push else 1.2) + fwd() * 0.6, Color("ffd0a0") if z.mult > 1.0 else Color("e8dcc8"), 5, 2.5, 0.08, 0.25)
				Main.I.world.knock_dummy(global_position)
			if z.harm > 0.0:
				hp -= H * z.harm * dt; flash = maxf(flash, 0.3)
				if hp <= 0.0: die()
			else:
				G.add_body(G.body_rate() * z.mult * dt)
				var grown := max_hp()   # the health you gain comes filled, and old wounds close as you train
				hp = minf(grown, hp + maxf(0.0, grown - H) + grown * TRAIN_REGEN * dt)
				G.add_mast("body", dt * (1.0 + 0.25 * log(z.mult) / log(2.0)))
				G.add_mast("fist", dt * 0.25)
			if wish.length() > 0.3 or guard_held: _stand()
			draw_t += dt
			if draw_t > 18.0:
				draw_t = 0.0
				if Main.I.director.draw_challenger(global_position): Fx.say(chest(2.3), "Your training draws a challenger", Color("f6eddb"), 20)
		"gather":
			if not is_instance_valid(gather_node) or not gather_node.available() or wish.length() > 0.3 or guard_held:
				state = "move"
			elif gather_k() >= 1.0:
				gather_node.harvest(); state = "move"; gather_node = null
			elif randf() < dt * 6.0:
				Fx.motes(gather_node.global_position + Vector3(0, 0.4, 0), gather_node.glow.light_color, 1, 0.08, 0.6, 0.6)
		"tech":
			if not did and t > 0.32:
				did = true
				if Main.I.director.melee(self, 3.0, 4.0 * G.mast_mult("fist"), 15.0, true, 0.3) > 0: G.add_mast("fist", 3.0)
				Fx.kick(0.4, 0.06); Fx.ring(global_position + fwd() * 1.5, Color("ffd0a0"), 2.5, 0.3)
				Sfx.play("hit_heavy", -2.0, 0.7)
			if t > 0.75: state = "move"
		"breach":
			var k := breach_k()
			# the cost drains away over the channel
			# short of the body's requirement the whole requirement drains: the tempering kills you
			var cost := bt_cost(breach_body) if (not breach_body or G.bfull()) else maxf(G.body_req(G.blvl), max_hp()) * 1.05
			var drain := cost / maxf(0.2, G.bt_time(breach_body)) * dt
			if breach_body:
				hp -= drain
				if hp <= 1.0:   # the body gives out at the last breath: the tempering fails and leaves you spent
					hp = 1.0; G.fatigue = 100.0; _stand()
					rig.play("Hit_Knockback", 0.05, 1.0, true); state = "hurt"; t = 0.0
					Main.I.hud.banner("The tempering fails", "Your body gave out at its last breath. Exhausted: rest before trying again.", 3.2)
					Sfx.play("hit_heavy", -2.0, 0.6); Fx.burst(chest(), Color("c01830"), 24, 3.0, 0.12, 0.6, 4.0)
					G.changed.emit(); return
			else: qi = maxf(0.0, qi - drain)
			# qi: you rise off the ground in a tightening spiral of qi under a growing pillar of light;
			# body: you crouch and shake while blood-red sparks burst from the skin
			var bc: Color = Color("ff6a3a") if breach_body else G.realm_data().aura
			_bt_fx -= dt
			if _bt_fx <= 0.0:
				_bt_fx = lerpf(0.05, 0.015, k)
				var sa := t * (5.0 + 10.0 * k)
				for arm in 3:
					var a := sa + arm * TAU / 3.0; var r := lerpf(3.2, 0.5, k)
					Fx.motes(global_position + Vector3(cos(a) * r, lerpf(0.2, 2.6, fmod(t * 0.7 + arm * 0.33, 1.0)), sin(a) * r), bc, 1, 0.12, 0.5, -0.2 if breach_body else 2.5)
				if not breach_body and k > 0.25: Fx.motes(global_position + Vector3(randf_range(-0.3, 0.3), 2.0 + randf() * 3.0, randf_range(-0.3, 0.3)), Color(bc, 0.9).lightened(0.4), 1, 0.2, 0.7, 6.0)
				if breach_body and randf() < 0.3: Fx.burst(chest(), bc, 3, 3.0, 0.08, 0.3, 4.0)
			if fmod(t, 1.0) < dt: Fx.ring(global_position + Vector3(0, 0.05, 0), bc, lerpf(4.0, 1.5, k), 0.6, 1.0 + 2.0 * k)
			if wish.length() > 0.3 or guard_held:
				_stand(); Main.I.hud.banner("Breakthrough abandoned", "", 1.3)
			elif k >= 1.0:
				_resume()
				if breach_body: Main.I.director.body_up()
				else: Main.I.director.break_through()
		"pill":
			if t > 0.9: state = "move"
	var free := NO_BLADE.any(func(n): return rig.cur.begins_with(n))
	if free != _hands_free: _hands_free = free; rig.set_sheathed(free or G.sheathed)
	# root motion from attacks and reactions, on top of the steering velocity
	var rm := rig.take_root_motion()
	if rm != Vector3.ZERO and (state in ["atk", "hurt", "dead", "slam", "dive", "emote"] or (state == "move" and follow != "" and rig.cur == follow and wish.length() < 0.1)) and dt > 0.0:
		var form := not rig.blade_prefix.is_empty() and rig.cur.begins_with(rig.blade_prefix)   # its feet are planted: they must not slide
		if form and is_instance_valid(_mark) and flat_dist(_mark) < (0.95 if G.sheathed else 1.15) and rm.z < 0.0: rm.z *= 0.1   # not through the foe
		want += rig.global_basis * rm / dt * (1.0 if state == "emote" or form else 0.6)
	var k := 1.0 - exp(-grip * dt)
	var ahead := velocity.dot(fwd())
	velocity.x += (want.x - velocity.x) * k
	velocity.z += (want.z - velocity.z) * k
	var running := state == "move" and not ride and not air and not swimming
	rig.lean(angle_difference(_yaw_was, yaw) / maxf(dt, 0.001) if running else 0.0, (velocity.dot(fwd()) - ahead) / maxf(dt, 0.001) if running else 0.0, Vector2(velocity.x, velocity.z).length(), dt)
	_yaw_was = yaw
	# water: wade, then swim at chest depth (no attacks or arts while swimming)
	var level := Terrain.water(global_position.x, global_position.z)
	var water := level - global_position.y
	swimming = level - ground_y() > 1.35 and water > 0.5 and not ride and state != "dead"
	if water > 0.3 and not ride:
		if not swimming:   # wading slows you (frame-rate independent); swimming has its own pace
			var drag := clampf(water / 1.2, 0.0, 1.0) * 0.45
			var f := exp(-drag * 7.0 * dt)
			velocity.x *= f; velocity.z *= f
		if randf() < 0.25 and Vector2(velocity.x, velocity.z).length() > 1.0:
			Fx.motes(Vector3(global_position.x, level + 0.05, global_position.z), Color("dff1f0"), 1, 0.1, 0.5, -1.0)
	if swimming:
		velocity.y += ((level - 0.95 - global_position.y) * 6.0 - velocity.y) * (1.0 - exp(-6.0 * dt))
		if not was_swimming:
			Sfx.play("dash", -4.0, 0.6); Fx.ring(Vector3(global_position.x, level + 0.05, global_position.z), Color("e8f6f4"), 2.0, 0.5, 1.5)
	was_swimming = swimming
	if ride:
		var gy := maxf(ground_y(), level)
		var climb := Input.get_action_strength("jump") - Input.get_action_strength("descend")
		var want_vy := 0.0
		if absf(climb) > 0.05:
			want_vy = climb * 16.0 * (1.0 + 0.5 * (flight_mult() - 1.0)) * (1.5 if ride_fast else 1.0)   # fast enough to reach the isles
			ride_y = global_position.y          # let go and it holds right here
		else:
			want_vy = clampf((ride_y - global_position.y) * 4.0, -12.0, 12.0)
		# never into the ground; the ceiling is high enough for the Floating Isles (they float up to ~300 m)
		var ceil_y := maxf(gy + 120.0, FLIGHT_CEIL)
		ride_y = clampf(ride_y, gy + 1.0, ceil_y)
		if global_position.y > ceil_y: want_vy = minf(want_vy, 0.0)
		if global_position.y < gy + 1.0: want_vy = maxf(want_vy, 4.0)
		if climb < 0.0 and global_position.y - gy < 1.4:
			ride = false; jumps = 2; Sfx.play("step", -4.0)    # sank to the ground: step off
		else:
			velocity.y += (want_vy - velocity.y) * (1.0 - exp(-14.0 * dt))
	elif swimming:
		pass
	elif not is_on_floor() or velocity.y > 0.0:
		velocity.y -= GRAV * dt
	var was_air := air
	var landing_speed := -velocity.y
	if state in ["sit", "dead", "train", "breach", "gather"]: velocity.x = 0.0; velocity.z = 0.0
	move_and_slide()
	_edge()
	air = not is_on_floor()
	if was_air and not air:
		if state == "move" and not swimming and not ride and landing_speed > 4.0:
			rig.play("Land", 0.055, 1.0, true)
		jumps = 0; air_dashed = false
		Fx.burst(global_position + Vector3(0, 0.1, 0), Color("a89878"), 8, 2.0, 0.45, 0.5, 1.0, 0.0, true)
		Sfx.play("step", -6.0)
	if global_position.y < -20.0: global_position = Main.I.world.arrays[0].pos + Vector3(0, 1, 0)
	board.visible = ride
	if ride:
		# blade forward and flat, its middle under the feet (the hilt is the model's origin)
		board.rotation = Vector3(PI * 0.5, yaw, 0)
		_board_base = Vector3(0, 0.05, 0) - Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.75)
		if randf() < 0.5: Fx.motes(global_position + Vector3(0, 0.1, 0), Color("9fe9ff"), 1, 0.2, 0.5, 0.0)
	_step_aura()
	sync_rig(dt)
	rig.visible = not (inv > 0.33 and inv < 1.9 and state != "slam" and state != "dead" and fmod(t * 30.0, 1.0) > 0.7)
	_interact_scan()

## Motes of the realm's colour rising round you, more with every realm up to one a tick.
var _aura: GPUParticles3D
var _aura_of := -1
func _step_aura() -> void:
	var r := G.realm()
	if r > 0 and r != _aura_of:
		_aura_of = r
		if _aura == null:
			_aura = Fx.stream(self, 0.07, 0.9)
			var m := _aura.process_material as ParticleProcessMaterial
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(0.5, 0.55, 0.5)
		Fx.set_stream(_aura, minf(60.0, 2.0 + r * 4.0), 1.1, [G.realm_data().aura])
	if _aura: _aura.global_position = global_position + Vector3(0, 0.65, 0); _aura.emitting = r > 0

func _idle_visual(dt: float) -> void:
	if _aura: _aura.emitting = false
	if rig:
		lotus.influence = move_toward(lotus.influence, 1.0 if state == "sit" else 0.0, dt * 3.0)
		sync_rig(dt)

func _interact_scan() -> void:
	interact_target = null
	if state != "move" and state != "sit": return
	var best := 3.2
	for n in get_tree().get_nodes_in_group("npc"):
		var d := flat_dist(n)
		if d < best: best = d; interact_target = n
