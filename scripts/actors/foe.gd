class_name Foe
extends Actor
## Bandits, spirit foxes, demonic cultivators, valley guards and the Crimson Elder.
## A foe's lv is its Qi level on the player's ladder (its body matches), so its numbers come from the same formulas.

const TYPES := {
	bandit = {n = "Black Ridge Bandit", hp = 34.0, dmg = 12.0, spd = 4.6, mv = "chop", xp = 10.0, reach = 2.2, stones = 2},
	fox = {n = "Maddened Fox Spirit", hp = 26.0, dmg = 10.0, spd = 7.5, mv = "lunge", xp = 10.0, reach = 6.0, stones = 1},
	# the Frost Pass: ice-born beasts and wraiths
	frostfox = {n = "Rime Fox", hp = 36.0, dmg = 12.0, spd = 8.2, mv = "lunge", xp = 13.0, reach = 6.5, stones = 2, element = "ice"},
	icewraith = {n = "Frozen Wraith", hp = 42.0, dmg = 14.0, spd = 4.2, mv = "bolt", xp = 16.0, reach = 15.0, stones = 4, element = "ice",
		tech = [["nova", 0.0, 5.0, 0.4]]},
	demon = {n = "Demonic Cultivator", hp = 40.0, dmg = 13.0, spd = 4.0, mv = "bolt", xp = 15.0, reach = 15.0, stones = 4},
	guard = {n = "Valley Guard", hp = 52.0, dmg = 13.0, spd = 4.8, mv = "chop", xp = 12.0, reach = 2.3, stones = 3, calm = true, hunts_demonic = true, drops = {heavy = 0.08}},
	# the garrison of the Long Wall: talkative (see Npc), until a demonic cultivator comes near. `post`: shoots from where it stands
	soldier = {n = "Wall Soldier", hp = 54.0, dmg = 13.5, spd = 4.8, mv = "chop", xp = 13.0, reach = 2.3, stones = 3, calm = true, hunts_demonic = true, drops = {heavy = 0.06}},
	crossbow = {n = "Wall Crossbowman", hp = 40.0, dmg = 13.0, spd = 4.2, mv = "bolt", xp = 13.0, reach = 15.0, stones = 3, calm = true, hunts_demonic = true, post = true, sight = 30.0},
	wallcaptain = {n = "Garrison Captain", hp = 340.0, dmg = 17.0, spd = 5.0, mv = "chop", xp = 80.0, reach = 2.6, stones = 24, elite = true, calm = true, hunts_demonic = true,
		tech = [["slam", 4.5, 12.0, 0.4], ["burst", 0.0, 4.0, 0.35]], drops = {heavy = 0.15, gear = 0.5}},
	# the righteous path's own: peaceful, unless you walk the demonic path
	enforcer = {n = "Righteous Enforcer", hp = 58.0, dmg = 14.0, spd = 5.2, mv = "chop", xp = 15.0, reach = 2.4, stones = 4, calm = true, hunts_demonic = true,
		tech = [["blink", 5.0, 14.0, 0.3]], drops = {gear = 0.05}},
	# overworld bosses: one guards each hunting ground and returns 30 s after it falls
	banditking = {n = "Bandit King Zhao", hp = 520.0, dmg = 16.0, spd = 5.0, mv = "chop", xp = 90.0, reach = 2.8, stones = 30, elite = true,
		tech = [["slam", 4.0, 12.0, 0.45], ["burst", 0.0, 4.0, 0.5]], drops = {gear = 0.5}},
	foxqueen = {n = "Nine-Tailed Matriarch", hp = 480.0, dmg = 15.0, spd = 8.0, mv = "lunge", xp = 90.0, reach = 7.0, stones = 28, elite = true,
		tech = [["blink", 4.0, 16.0, 0.5], ["nova", 0.0, 5.0, 0.4]], drops = {gear = 0.5}},
	demonlord = {n = "Shrine Demon Lord", hp = 650.0, dmg = 17.0, spd = 4.4, mv = "bolt", xp = 120.0, reach = 16.0, stones = 40, elite = true,
		tech = [["fan", 7.0, 20.0, 0.45], ["nova", 0.0, 6.0, 0.5], ["blink", 4.0, 16.0, 0.3]], drops = {gear = 0.6, tier = 1}},
	riverpatriarch = {n = "Blood River Patriarch", hp = 800.0, dmg = 18.0, spd = 5.0, mv = "chop", xp = 150.0, reach = 2.8, stones = 50, elite = true, drain = true,
		tech = [["blink", 5.0, 16.0, 0.4], ["burst", 0.0, 4.5, 0.5], ["fan", 7.0, 18.0, 0.35]], drops = {gear = 0.8, tier = 1}},
	fangelder = {n = "Iron Fang Elder", hp = 900.0, dmg = 18.0, spd = 4.6, mv = "chop", xp = 150.0, reach = 2.9, stones = 50, elite = true,
		tech = [["slam", 4.0, 13.0, 0.5], ["burst", 0.0, 4.0, 0.45]], drops = {heavy = 0.2, gear = 0.8, tier = 1}},
	# foes with techniques. tech: [move, min dist, max dist, chance per decision]; drops: manual chances, gear chance, tier bonus
	rogue = {n = "Rogue Disciple", hp = 40.0, dmg = 13.0, spd = 5.0, mv = "chop", xp = 14.0, reach = 2.4, stones = 3,
		tech = [["bolt", 6.0, 15.0, 0.45]], drops = {sense = 0.12}},
	assassin = {n = "Shadow Assassin", hp = 30.0, dmg = 19.0, spd = 6.6, mv = "chop", xp = 20.0, reach = 2.2, stones = 5,
		tech = [["blink", 4.0, 18.0, 0.6]], drops = {refine = 0.1, gear = 0.06}},
	blood = {n = "Blood Cultivator", hp = 44.0, dmg = 14.0, spd = 4.2, mv = "bolt", xp = 16.0, reach = 15.0, stones = 4, drain = true,
		tech = [["burst", 0.0, 4.5, 0.6]]},
	tiger = {n = "Iron Tiger Wu", hp = 260.0, dmg = 17.0, spd = 5.0, mv = "chop", xp = 80.0, reach = 2.7, stones = 25, elite = true,
		tech = [["slam", 4.5, 13.0, 0.45], ["burst", 0.0, 4.0, 0.55]], drops = {burst = 0.35, gear = 0.5}},
	master = {n = "Renegade Sect Master", hp = 320.0, dmg = 16.0, spd = 5.2, mv = "chop", xp = 100.0, reach = 2.6, stones = 30, elite = true, pressure = true,
		tech = [["fan", 7.0, 20.0, 0.5], ["blink", 5.0, 16.0, 0.3]], drops = {pressure = 0.25, gear = 0.6}},
	ember = {n = "Ember Warden", hp = 900.0, dmg = 19.0, spd = 4.6, mv = "swing", xp = 300.0, reach = 3.3, stones = 80, elite = true, element = "fire",
		tech = [["nova", 0.0, 7.0, 0.55], ["fan", 7.0, 22.0, 0.4], ["slam", 4.0, 14.0, 0.35]], drops = {gear = 1.0, tier = 1}},
	frost = {n = "Frost Warden", hp = 900.0, dmg = 19.0, spd = 4.6, mv = "swing", xp = 300.0, reach = 3.3, stones = 80, elite = true, element = "ice",
		tech = [["nova", 0.0, 7.0, 0.55], ["fan", 7.0, 22.0, 0.4], ["slam", 4.0, 14.0, 0.35]], drops = {gear = 1.0, tier = 2}},
	# rival sects of the outer lands
	riverblade = {n = "Blood River Disciple", hp = 46.0, dmg = 15.0, spd = 5.0, mv = "chop", xp = 18.0, reach = 2.4, stones = 5, drain = true,
		tech = [["blink", 5.0, 14.0, 0.3]], drops = {gear = 0.05}},
	fang = {n = "Iron Fang Brother", hp = 62.0, dmg = 15.0, spd = 4.8, mv = "chop", xp = 18.0, reach = 2.5, stones = 5,
		tech = [["slam", 4.0, 11.0, 0.35]], drops = {heavy = 0.06, gear = 0.05}},
	boss = {n = "The Crimson Elder", hp = 6000.0, dmg = 24.0, spd = 6.2, mv = "swing", xp = 60.0, reach = 3.6, stones = 60, pressure = true},
}
const MOVES := {chop = [0.55, 0.3, 0.8], lunge = [0.5, 0.42, 1.0], bolt = [0.7, 0.25, 1.3], swing = [0.42, 0.28, 0.4], fan = [0.7, 0.3, 0.7], slam = [0.95, 0.3, 1.0],
	blink = [0.45, 0.12, 0.1], burst = [0.9, 0.25, 0.9], nova = [1.15, 0.3, 1.0]}

var type := "bandit"
var lv := 0
var hp := 30.0
var max_hp := 30.0
var dmg := 10.0
var s := "idle"     # idle, chase, wind, act, rest
var t := 0.0
var stun := 0.0
var kb := Vector3.ZERO
var cdn := 1.0
var dead := false
var fade := false
var fd := 0.0
var awake := false
var dir := 1.0
var _skirt := Vector3.ZERO; var _skirt_t := 0.0   # the way round something it ran straight into
var home := Vector3.ZERO
var goal := Vector3.ZERO
var mv := ""
var w := 0.0; var a := 0.0; var r := 0.0
var hit := false
var n_chain := 0
var lunge_dir := Vector3.ZERO
var slam_from := Vector3.ZERO; var slam_to := Vector3.ZERO
var hop := 0.0
var zone := ""
var fox: Node3D
var fox_anim: AnimationPlayer
var fox_mat: StandardMaterial3D
var stats: Dictionary
var slow_t := 0.0       # slowed by the player's Qi Pressure
var backstab := false
var tech_wait := 0.0    # after a failed technique roll, fight plainly for a moment
var stun_res := 0.0     # builds with each stun and fades over a few seconds: no stunlocking

## Bosses and elites shrug off stuns.
func stun_immune() -> bool:
	return type == "boss" or stats.get("elite", false)

## Stun for `base` seconds, shortened by recent stuns. Returns whether it took.
func try_stun(base: float) -> bool:
	if stun_immune(): return false
	var d := base * clampf(1.0 - stun_res, 0.0, 1.0)
	stun_res = minf(1.2, stun_res + 0.34)
	if d < 0.08: return false
	stun = maxf(stun, d)
	return true

## `body`: someone who already stands there and takes up arms (Npc._muster).
func setup(kind: String, level: int, at: Vector3, zone_id := "", body: Rig = null) -> void:
	type = kind; lv = level; zone = zone_id; stats = TYPES[kind]
	max_hp = stats.hp * G.hp_at(lv, lv) / 100.0
	hp = max_hp
	dmg = stats.dmg * G.dmg_at(lv, lv) / 10.0
	home = at; goal = at
	yaw = randf() * TAU; dir = 1.0 if randf() < 0.5 else -1.0; cdn = randf_range(0.2, 1.0)
	add_to_group("foes")
	collision_layer = 4; collision_mask = 1
	if body: rig = body; size = body.look.get("scale", 1.0)
	match kind if body == null else "":
		"rogue":
			make_rig({mh = "disciple_m2", robe = Color("4a5a4c"), trim = Color("7a1e14"), pants = Color("2a2a26"), sword = true, robe_len = 0.75})
		"assassin":
			make_rig({mh = "disciple_f", female = true, robe = Color("1a1a20"), trim = Color("3a3a48"), pants = Color("141418"), mask = true, saber = true, robe_len = 0.5, sleeves = false})
		"blood":
			make_rig({mh = "demon", robe = Color("5a0c14"), trim = Color("1a0608"), pants = Color("220a0c"), hat = "demon", mask = true, flare = 0.3, robe_len = 0.95})
			rig.set_param("aura_col", Color("c01830")); rig.set_param("aura", 0.4)
		"tiger":
			make_rig({mh = "bandit", robe = Color("8a6a2a"), trim = Color("2a1a0a"), pants = Color("3a2a1a"), hat = "band", saber = true, blade_scale = 1.3, scale = 1.3, robe_len = 0.5, sleeves = false, skin = Color("b07a50")})
			rig.set_param("aura_col", Color("ffb040")); rig.set_param("aura", 0.35)
		"master":
			make_rig({mh = "archivist", robe = Color("2a3a5a"), trim = Color("c0a040"), pants = Color("1a2030"), hair = Color("3a3530"), beard = true, sword = true, crown = true, scale = 1.15})
			rig.set_param("aura_col", Color("7fa0ff")); rig.set_param("aura", 0.45)
		"ember", "frost":
			var fire := kind == "ember"
			make_rig({mh = "boss", robe = Color("b0401a") if fire else Color("c8dcec"), trim = Color("2a0a04") if fire else Color("1a3a5a"), pants = Color("2a1410") if fire else Color("2a3a4a"),
				hair = Color("1a1410") if fire else Color("eef4ff"), saber = true, blade_scale = 1.5, scale = 1.45, long_hair = true, mask = true})
			rig.set_param("aura_col", Color("ff6a1a") if fire else Color("8fd8ff")); rig.set_param("aura", 0.7)
		"riverblade":
			make_rig({mh = "disciple_m2", robe = Color("6a1018"), trim = Color("1a0608"), pants = Color("2a0c10"), saber = true, robe_len = 0.8, hair = Color("120c0c")})
			rig.set_param("aura_col", Color("c01830")); rig.set_param("aura", 0.2)
		"fang":
			make_rig({mh = "bandit", robe = Color("5a5a3a"), trim = Color("c08a2a"), pants = Color("2a2a1e"), hat = "band", sword = true, robe_len = 0.5, sleeves = false, skin = Color("a8744c"), scale = 1.08})
		"enforcer":
			make_rig({mh = "disciple_m", robe = Color("e8e4d8"), trim = Color("2a6a8a"), pants = Color("c8c4b8"), sword = true, robe_len = 0.85, crown = true})
			rig.set_param("aura_col", Color("9fe0ff")); rig.set_param("aura", 0.2)
		"banditking":
			make_rig({mh = "bandit", robe = Color("4a2a1a"), trim = Color("c08a2a"), pants = Color("2a1a10"), hat = "band", saber = true, blade_scale = 1.4, scale = 1.35, robe_len = 0.55, sleeves = false, skin = Color("a8744c"), beard = true})
			rig.set_param("aura_col", Color("ffb040")); rig.set_param("aura", 0.4)
		"demonlord":
			make_rig({mh = "demon", robe = Color("2a0a1a"), trim = Color("ff3a2a"), pants = Color("140810"), hat = "demon", mask = true, flare = 0.5, robe_len = 1.0, scale = 1.4})
			rig.set_param("aura_col", Color("ff2a3a")); rig.set_param("aura", 0.75)
		"riverpatriarch":
			make_rig({mh = "boss", robe = Color("7a0a14"), trim = Color("1a0406"), pants = Color("2a0a0c"), hair = Color("2a1a1a"), saber = true, blade_scale = 1.4, scale = 1.35, long_hair = true, beard = true})
			rig.set_param("aura_col", Color("c01830")); rig.set_param("aura", 0.7)
		"fangelder":
			make_rig({mh = "bandit", robe = Color("3a3a2a"), trim = Color("d0a040"), pants = Color("1e1e14"), hat = "band", sword = true, blade_scale = 1.3, scale = 1.4, robe_len = 0.6, sleeves = false, skin = Color("a06a44"), beard = true})
			rig.set_param("aura_col", Color("e0c060")); rig.set_param("aura", 0.55)
		"guard":
			make_rig({mh = "disciple_m", robe = Color("38506e"), trim = Color("16202c"), pants = Color("2a3038"), hat = "douli", saber = true, robe_len = 0.6, skin = Color("c99a72")})
		"bandit":
			make_rig({mh = "bandit", robe = Color("6e5238"), trim = Color("2e241c"), pants = Color("4a4038"), hat = "band", saber = true, robe_len = 0.42, sleeves = false, skin = Color("b9855e")})
		"demon":
			make_rig({mh = "demon", robe = Color("3f1428"), trim = Color("b9301f"), pants = Color("22141a"), hat = "demon", mask = true, flare = 0.4, robe_len = 0.95})
			rig.set_param("aura_col", Color("ff2a3a")); rig.set_param("aura", 0.5)
		"boss":
			make_rig({mh = "boss", robe = Color("8e1a12"), trim = Color("1d1414"), pants = Color("1d1414"), hair = Color("e8e4da"), beard = true, saber = true, blade_scale = 1.45, scale = 1.4, long_hair = true, crown = true})
			rig.set_param("aura_col", Color("ff3a1a")); rig.set_param("aura", 0.6)
		"fox", "frostfox", "foxqueen":
			_make_fox()
			if kind == "foxqueen":
				fox.scale *= 1.9
				fox_mat.albedo_color = Color("f8e8d0"); fox_mat.emission = Color("ff9a3a"); fox_mat.emission_energy_multiplier = 0.5
			if kind == "frostfox":
				fox.scale *= 1.25
				fox_mat.albedo_color = Color("eef6ff"); fox_mat.emission = Color("8fd8ff"); fox_mat.emission_energy_multiplier = 0.6
		"icewraith":
			make_rig({mh = "demon", robe = Color("bcd4e6"), trim = Color("3a5a7a"), pants = Color("6a8aa0"), hat = "demon", mask = true, flare = 0.5, robe_len = 1.0, hair = Color("eef4ff")})
			rig.set_param("aura_col", Color("8fd8ff")); rig.set_param("aura", 0.55)
	make_shape(0.45 if fox else 0.35, 1.0 if fox else 1.75)
	global_position = at

func _ready() -> void:
	if rig: rig.play("Idle", 0.0)

func _make_fox() -> void:
	fox = (load("res://assets/chars/Fox.glb") as PackedScene).instantiate()
	fox.scale = Vector3.ONE * 0.0115
	add_child(fox)
	fox_anim = fox.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["Survey", "Walk", "Run"]:
		var an := fox_anim.get_animation(n); an.loop_mode = Animation.LOOP_LINEAR
	var mi: MeshInstance3D = fox.find_children("*", "MeshInstance3D", true, false)[0]
	fox_mat = (mi.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
	fox_mat.albedo_color = Color("dde6ee"); fox_mat.roughness = 0.85
	fox_mat.rim_enabled = true; fox_mat.rim = 0.6; fox_mat.rim_tint = 0.2
	fox_mat.emission_enabled = true; fox_mat.emission = Color("6fb8ff"); fox_mat.emission_energy_multiplier = 0.0
	mi.material_override = fox_mat
	fox_anim.play("Survey")

func fplay(n: String, speed := 1.0) -> void:
	if fox_anim.current_animation != n: fox_anim.play(n, 0.2)
	fox_anim.speed_scale = speed

func play(n: String, blend := 0.15, speed := 1.0, restart := false) -> void:
	if rig: rig.play(n, blend, speed, restart)

func alive() -> bool:
	return not dead and not fade

func parried() -> void:
	s = "chase"
	if try_stun(1.7): play("Hit_Chest", 0.05, 1.0, true)

func hurt(amount: float, from: Vector3, knock: float, heavy: bool, crit: bool) -> void:
	if not alive(): return
	if type == "boss": amount *= 0.7   # his body is tempered past yours
	hp -= amount; flash = 1.0; awake = true
	if s == "idle": s = "chase"
	var dirv := global_position - from; dirv.y = 0; dirv = dirv.normalized() if dirv.length() > 0.01 else -fwd()
	kb = dirv * knock * (0.15 if type == "boss" else 1.0) * 1.5
	if (heavy or s != "act") and try_stun(0.7 if heavy else 0.32):
		if s == "wind": s = "chase"
		play("Hit_Knockback" if heavy else "Hit_Chest", 0.04, 1.3, true)
	if hp <= 0.0:
		dead = true; t = 0.0; kb *= 1.6
		play("Death01", 0.08, 1.2, true)
		Main.I.director.on_foe_killed(self)

var _warn_shown := -1.0
func _warn(k: float) -> void:
	if k == _warn_shown: return
	_warn_shown = k
	if rig: rig.set_param("warn", k)
	elif fox_mat: fox_mat.emission = Color("ff5030").lerp(Color("6fb8ff"), 1.0 - k); fox_mat.emission_energy_multiplier = k * 2.0

var _phase := 0
## The Crimson Elder fights in three phases: at 2/3 and 1/3 health he calls his blood disciples and his rage grows.
func _boss_phases(p: Player) -> void:
	var want := 0 if hp > max_hp * 0.66 else (1 if hp > max_hp * 0.33 else 2)
	if want <= _phase: return
	_phase = want
	dmg *= 1.35
	Main.I.hud.banner("The Crimson Elder", ["", "Blood answers blood. His disciples come.", "He burns his own core. Every blow could kill."][_phase], 2.6)
	Sfx.play("gong", -2.0, 0.6, 0.0); Fx.kick(0.5, 0.4)
	Fx.burst(chest(0.6), Color("c01830"), 40, 7.0, 0.35, 0.9, 0.0); Fx.ring(global_position, Color("c01830"), 9.0, 0.6)
	if rig: rig.set_param("aura_col", Color("ff2030")); rig.set_param("aura", 0.5 * _phase)
	for i in 2 + _phase:
		var a := TAU * i / (2 + _phase)
		var at := global_position + Vector3(cos(a) * 6.0, 0.0, sin(a) * 6.0)
		at.y = Terrain.h(at.x, at.z) + 0.4
		var m: Foe = Main.I.director.spawn("blood", at, lv - 2, "summit")
		m.awake = true; m.s = "chase"

func begin(move: String) -> void:
	mv = move; s = "wind"; t = 0.0; hit = false
	var m: Array = MOVES[move]
	var q := 0.75 if type == "boss" and hp < max_hp * 0.5 else 1.0
	w = m[0] * q; a = m[1]; r = m[2] * q
	var p: Player = Main.I.player
	match move:
		"chop": play("Sword_Attack", 0.1, 0.4 / w, true)
		"swing": play(["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C"][n_chain % 3], 0.08, [0.23, 0.27, 0.65][n_chain % 3] / w, true)
		"bolt" when type == "crossbow": play("Pistol_Aim_Neutral", 0.18)
		"bolt", "fan": play("Spell_Simple_Enter", 0.12, 0.5 / w, true)
		"blink":
			play("Crouch_Idle", 0.1)
			Fx.burst(chest(0.8), Color("2a2a3a"), 18, 3.0, 0.2, 0.5, -1.0)
		"burst", "nova":
			var rad := 5.0 if move == "burst" else 7.5
			Fx.warn(global_position, rad, w, _elem_col())
			play("Spell_Simple_Enter", 0.12, 0.5 / w, true)
		"slam":
			slam_from = global_position; slam_to = p.global_position
			Fx.warn(slam_to, 5.4, w)
			play("NinjaJump_Start", 0.08, 1.0, true)
		"lunge": fplay("Walk", 0.4)

## A sentry keeps to the wall, as long as nobody has thrown them off it.
func _posted() -> bool:
	return stats.has("post") and absf(global_position.y - home.y) < 1.5
func _clear_shot(p: Player) -> bool:
	# a sentry leans out over the parapet: what stands within two metres of the muzzle does not count
	var from := chest(1.35); var way := p.chest() - from
	if way.length() < 2.5: return true
	var q := PhysicsRayQueryParameters3D.create(from + way.normalized() * 2.0, p.chest(), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _elem_col() -> Color:
	return {fire = Color("ff6a1a"), ice = Color("8fd8ff")}.get(stats.get("element", ""), Color("c01830") if stats.get("drain", false) else Color("ffb040"))

## Pick a technique by distance and chance; returns true if one began.
func _try_tech(d: float) -> bool:
	if not stats.has("tech") or tech_wait > 0.0: return false
	for tc in stats.tech:
		if d >= tc[1] and d <= tc[2] and randf() < tc[3]:
			begin(tc[0]); return true
	tech_wait = 1.2
	return false

var _near := []          # foes within a few metres, looked up four times a second
var _near_t := randf() * 0.25
var _still := false

func _physics_process(dt: float) -> void:
	if Main.I == null or Main.I.mode != "play": return
	var p: Player = Main.I.player
	var f: Dictionary = stats
	var isb := type == "boss"
	t += dt; cdn -= dt; tech_wait -= dt; slow_t -= dt
	stun_res = maxf(0.0, stun_res - 0.22 * dt)
	var want := Vector3.ZERO; var face_to := Vector3.ZERO; var speed := 0.0
	var to_p := p.global_position - global_position; to_p.y = 0
	var d := maxf(to_p.length(), 0.001); var u := to_p / d
	var level := absf(p.global_position.y - global_position.y) < 2.4
	var up := p.state != "dead"
	kb *= exp(-6.0 * dt)
	_warn(0.0 if s != "wind" or stun > 0.0 or dead else 0.35 + 0.35 * sin(t * 26.0))
	if fade:
		fd += dt; want = -u * 9.0; face_to = want
		if fd > 1.6: queue_free(); return
	elif dead:
		if t > 2.6:
			Fx.burst(chest(0.4), Color("bfe6ff") if fox or stats.get("element", "") == "ice" else Color("6a5a6a"), 20, 2.0, 0.3, 0.8, -1.0)
			queue_free(); return
		if fox: fox.rotation.z = move_toward(fox.rotation.z, PI * 0.5, dt * 5.0)
	elif stun > 0.0:
		stun -= dt
	elif s == "idle":
		var g := goal - global_position; g.y = 0
		if g.length() > 1.0 and not _posted(): want = g.normalized() * 1.7; face_to = want; speed = 1.7
		if t > 5.0:
			t = 0.0; var ang := randf() * TAU; var q := randf_range(2.0, 9.0)
			goal = home + Vector3(sin(ang) * q, 0, cos(ang) * q)
		var peaceful: bool = f.get("calm", false) and not (G.path == "demonic" and f.get("hunts_demonic", false))   # guards and the righteous hunt the demonic
		if up and ((d < (float(f.get("sight", 22.0)) if f.get("hunts_demonic", false) else 14.0) and (p.state != "sit" or not peaceful and f.get("hunts_demonic", false)) and not peaceful) or (isb and d < 42.0) or awake):
			s = "chase"; awake = true
			if isb and not Main.I.director.boss_engaged: Main.I.director.engage_boss()
	elif s == "chase":
		face_to = u
		if not up: s = "idle"; awake = false; hp = max_hp
		var busy := Main.I.director.attackers() < 2 or isb
		if d > 48.0 and not isb and p.state != "sit":   # you left its range: it heals and walks home
			s = "idle"; awake = false; hp = max_hp; goal = home
		# bosses give up when you flee far or drag them from their ground, and recover
		if isb and (d > 55.0 or global_position.distance_to(home) > 60.0):
			s = "idle"; awake = false; goal = home; hp = max_hp
			Main.I.director.boss_engaged = false
			Fx.say(chest(2.4), "The Crimson Elder returns to the summit", Color("ffb0a0"), 20)
		if isb:
			_boss_phases(p)
			if d < 9.0:   # his killing intent presses on you
				p.slow_t = maxf(p.slow_t, 0.25)
			if cdn < 0.0:
				var c := randf()
				if d < f.reach and c < 0.25: begin("nova")
				elif d < f.reach: n_chain = 0; begin("swing")
				elif d > 12.0 and c < 0.35: begin("blink")
				elif d > 7.0 and c < 0.6: begin("fan")
				elif d > 4.0 and c < 0.9: begin("slam")
				else: cdn = 0.3
			if d > 2.6: want = u * f.spd
		elif f.mv == "bolt":
			var k := 1.0 if d > 12.0 else (-1.0 if d < 7.0 else 0.0)
			want = (u * k + Vector3(u.z, 0, -u.x) * dir * 0.5) * f.spd if not _posted() else Vector3.ZERO
			if cdn < 0.0 and (busy or f.get("elite", false)):
				if not _try_tech(d) and d < (32.0 if f.has("post") else 16.0):
					if f.has("post") and not _clear_shot(p): cdn = 0.4
					else: begin("bolt")
		else:
			var go: bool = cdn < 0.0 and (busy or f.get("elite", false))
			if f.get("pressure", false) and d < 8.0:
				p.slow_t = maxf(p.slow_t, 0.3)
				if randf() < dt * 10.0: Fx.motes(p.global_position + Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)), Color("7fa0ff"), 1, 0.1, 0.5, -0.6)
			if go and _try_tech(d): pass
			elif go and d < f.reach * size and level: begin(f.mv)
			elif d > (f.reach * 0.85 if go else 4.2): want = u * f.spd
			else: want = Vector3(u.z, 0, -u.x) * dir * f.spd * 0.45
		speed = want.length()
	elif s == "wind":
		if t < w * 0.75: face_to = u
		if mv == "bolt" or mv == "fan":
			if type != "crossbow" and randf() < 0.6: Fx.motes(chest(1.9), Color("ff6a3a"), 1, 0.2, 0.3, 0.5)
		if mv == "slam":
			var k := minf(1.0, t / w)
			var flat := slam_from.lerp(slam_to, k)
			global_position.x = flat.x; global_position.z = flat.z
			hop = sin(k * PI) * 6.0
		if t > w:
			s = "act"; t = 0.0; hop = 0.0
			lunge_dir = fwd()
			match mv:
				"chop", "swing":
					Sfx.play("swing", -4.0, 0.85)
					Fx.slash(chest(1.15), rig.global_basis, Color("ff9b78"), 1.9 * size, 2.2, 0.2)
				"lunge": Sfx.play("dash", -4.0, 1.2); fplay("Run", 2.0)
				"bolt" when type == "crossbow": play("Pistol_Shoot", 0.03, 1.0, true)
				"bolt", "fan": play("Spell_Simple_Shoot", 0.05, 1.4, true)
				"slam": play("Sword_Attack", 0.02, 1.5, true); rig.anim.seek(0.38, true)
				"blink":
					var behind := p.global_position - p.fwd() * 1.8
					behind.y = maxf(Terrain.h(behind.x, behind.z), p.global_position.y - 0.5) + 0.1
					global_position = behind; yaw = atan2(p.global_position.x - behind.x, p.global_position.z - behind.z)
					Fx.burst(chest(0.8), Color("2a2a3a"), 18, 3.0, 0.2, 0.5, -1.0); Sfx.play("dash", -4.0, 1.5)
				"burst", "nova": play("Spell_Simple_Shoot", 0.05, 1.4, true)
	elif s == "act":
		var front := fwd().dot(u) > 0.2
		match mv:
			"chop", "swing":
				if t < 0.12: want = lunge_dir * 7.0
				if not hit and t > 0.07:
					hit = true
					if d < f.reach * 1.1 * size and front and level: p.hurt(dmg * (1.6 if backstab else 1.0), global_position, false, self)
					backstab = false
			"lunge":
				want = lunge_dir * 17.0; hop = sin(minf(1.0, t / a) * PI) * 0.8
				if not hit and d < 1.5 and level:
					hit = true
					if p.hurt(dmg, global_position, false, self) and stats.get("element", "") == "ice": p.slow_t = maxf(p.slow_t, 1.5)   # frostbite
			"bolt":
				if not hit and type == "crossbow": hit = true; Main.I.director.fire_quarrel(self, atan2(u.x, u.z)); Sfx.play("swing", -5.0, 1.7)
				elif not hit: hit = true; Main.I.director.fire_bolt(self, atan2(u.x, u.z)); Sfx.play("cast", -6.0, 0.8)
			"fan":
				if not hit:
					hit = true; Sfx.play("cast", -2.0, 0.7)
					var n := 7 if hp < max_hp * 0.5 else 5
					for i in n: Main.I.director.fire_bolt(self, atan2(u.x, u.z) + (i - (n - 1) * 0.5) * 0.2, 15.0)
			"blink":
				if not hit: hit = true
			"burst", "nova":
				if not hit:
					hit = true
					var rad := 5.0 if mv == "burst" else 7.5
					Fx.ring(global_position, _elem_col(), rad, 0.5); Fx.burst(chest(0.6), _elem_col(), 50, rad * 1.4, 0.18, 0.5, 0.0)
					Sfx.play("thunder", -4.0, 1.15); Fx.kick(0.3)
					if d < rad and absf(p.global_position.y - global_position.y) < 2.5:
						if p.hurt(dmg * 1.5, global_position, true):
							match stats.get("element", ""):
								"ice": p.slow_t = maxf(p.slow_t, 3.0)
								"fire": p.burn_t = maxf(p.burn_t, 3.0)
			"slam":
				if not hit:
					hit = true; Fx.kick(0.6); Sfx.play("thunder", -2.0, 1.1)
					Fx.ring(global_position, Color("ff7a4a"), 6.0); Fx.burst(global_position + Vector3(0, 0.3, 0), Color("a89878"), 40, 8.0, 0.9, 1.0, 4.0, 2.0, true)
					if d < 5.4 and p.global_position.y - p.ground_y() < 1.2: p.hurt(dmg * 1.25, global_position, true)
		if t > a:
			hop = 0.0
			if mv == "swing" and n_chain < (3 if hp < max_hp * 0.5 else 2) and d < 5.0:
				n_chain += 1; begin("swing"); w *= 0.72
			elif mv == "blink":
				backstab = true; begin("chop"); w = 0.28
			else:
				s = "rest"; t = 0.0
	elif s == "rest":
		face_to = u
		if t > r:
			s = "chase"; cdn = randf_range(0.1, 0.5) if isb else randf_range(0.3, 1.2); dir *= -1.0 if randf() < 0.5 else 1.0
	# animation for locomotion states
	if not dead and stun <= 0.0 and not fade:
		if fox:
			if s in ["idle", "chase", "rest"]: fplay("Run" if speed > 4.0 else ("Walk" if speed > 0.5 else "Survey"), clampf(speed / 6.0, 0.6, 1.6) if speed > 4.0 else 1.0)
		elif s in ["idle", "chase", "rest"]:
			if speed > 0.5: rig.gait(speed, stats.mv != "bolt", 0.22)
			elif type == "crossbow": play("Idle" if not awake else ("Pistol_Reload" if cdn > 0.9 else "Pistol_Idle"), 0.25)
			elif stats.mv == "bolt": play("Spell_Simple_Idle", 0.3)
			else: play("Sword_Idle" if awake else "Idle", 0.3)
	# separation from other foes and the player
	if not dead:
		_near_t -= dt
		if _near_t <= 0.0:   # who is close enough to matter before the next look (a lunge covers 4 m in that time)
			_near_t = 0.25; _near.clear()
			for o in Main.I.director.foes:
				if is_instance_valid(o) and o != self and global_position.distance_squared_to(o.global_position) < 49.0: _near.append(o)
		for o in _near:
			if not is_instance_valid(o) or o.dead: continue
			var sep: Vector3 = global_position - o.global_position; sep.y = 0
			var l := sep.length()
			if l < 1.3 and l > 0.01: want += sep / l * (1.3 - l) * 6.0
	if face_to != Vector3.ZERO: face(face_to, 9.0 if isb else 7.0, dt)
	# running head-on into a pillar, a foe steps round it instead of pushing against it
	if s == "chase" and want.length() > 0.5:
		if is_on_wall():
			var n := get_wall_normal(); n.y = 0.0
			if n.length() > 0.5 and want.normalized().dot(n.normalized()) < -0.75:
				var side := Vector3(n.z, 0, -n.x).normalized()
				if side.dot(_skirt if _skirt_t > 0.0 else want) < 0.0: side = -side
				_skirt = side; _skirt_t = 0.45
		if _skirt_t > 0.0: _skirt_t -= dt; want = (want.normalized() * 0.35 + _skirt).normalized() * want.length()
	# foes will not wade into the deep river, or a lake
	if want.length() > 0.1:
		var ahead := global_position + want.normalized() * 1.5
		if Terrain.h(ahead.x, ahead.z) < Terrain.water(ahead.x, ahead.z) - 0.8: want = Vector3.ZERO
	if slow_t > 0.0: want *= 0.4
	velocity.x = want.x + kb.x; velocity.z = want.z + kb.z
	if is_on_floor() and velocity.y <= 0.0: velocity.y = -1.0
	else: velocity.y -= GRAV * dt
	if dead: velocity.x *= 0.3; velocity.z *= 0.3
	if velocity.x * velocity.x + velocity.z * velocity.z > 0.0004 or velocity.y != -1.0 or not _still or _near_t == 0.25: move_and_slide()   # standing still, four looks a second at the ground are enough
	_still = is_on_floor() and velocity.x * velocity.x + velocity.z * velocity.z <= 0.0004
	if rig: rig.position.y = hop
	elif fox: fox.position.y = hop
	if fox:
		fox.rotation.y = yaw
		flash = maxf(0.0, flash - dt * 5.0)
		if flash > 0.0: fox_mat.emission = Color.WHITE; fox_mat.emission_energy_multiplier = flash * 2.0
	else:
		sync_rig(dt)
