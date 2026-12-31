class_name Director
extends Node3D
## Runs the fight: spawning, hits, projectiles, flying swords, essence, tribulation and the boss.

var foes: Array[Foe] = []
var _lod_t := 0.0
const SLEEP_R := 170.0   # foes and villagers further than this from the player stop thinking and drawing
var shots := []     # {node, pos, vel, mine, dmg, mul, r, life, hit, foe, hand}
var blades := []    # {node, i, t, v, tgt, hit, yaw}
var orbs := []      # {node, pos, vel, xp, t, stone}
var strikes := []   # {at, t, r}
var trib = null     # {t, next, left, n}
var zone_t := {}
var boss: Foe = null
var boss_engaged := false
var boss_t := 0.0
var elite_dead := {}     # elite type -> G.time it died: they return only after ELITE_RESPAWN
const ELITE_RESPAWN := 30.0    # overworld bosses return 30 s after they fall
const FOE_RESPAWN := 4.0       # every regular foe: 4 s after one dies, another takes its place
const BOSS_RESPAWN := 240.0
var orb_mesh: Mesh
var stone_mesh: Mesh
var bolt_mesh: Mesh
var sword_mesh: Node3D
var _volley := []

func _ready() -> void:
	var om := SphereMesh.new(); om.radius = 0.1; om.height = 0.2; om.radial_segments = 8; om.rings = 4
	om.material = Mats.glow(Color("8ff5d0"), 6.0, 1.0, false); orb_mesh = om
	var sm := PrismMesh.new(); sm.size = Vector3(0.14, 0.2, 0.08); sm.material = Mats.glow(Color("ffd35a"), 4.0, 1.0, false); stone_mesh = sm
	var bm := SphereMesh.new(); bm.radius = 0.28; bm.height = 0.56; bm.material = Mats.glow(Color("ff4a2a"), 7.0, 1.0, false); bolt_mesh = bm

func world() -> World: return Main.I.world
func player() -> Player: return Main.I.player

# ───────────── queries ─────────────
func nearest_foe(at: Vector3, range: float, dir := Vector3.ZERO, min_dot := -1.0, awake_only := false) -> Foe:
	var best: Foe = null; var bd := range
	for e in foes:
		if not is_instance_valid(e) or not e.alive(): continue
		if awake_only and not e.awake: continue
		var d := e.global_position - at; d.y = 0
		var l := d.length()
		if l < bd and (dir == Vector3.ZERO or l < 1.6 or d.normalized().dot(dir.normalized()) > min_dot):
			best = e; bd = l
	return best

func attackers() -> int:
	var n := 0
	for e in foes:
		if is_instance_valid(e) and e.alive() and (e.s == "wind" or e.s == "act"): n += 1
	return n

# ───────────── spawning ─────────────
func spawn(kind: String, at: Vector3, lv: int, zone := "") -> Foe:
	var f := Foe.new(); add_child(f); f.setup(kind, lv, at, zone)
	foes.append(f)
	Fx.burst(at + Vector3(0, 1, 0), Color("bfe6ff") if kind == "fox" else Color("5a3a4a"), 16, 3.0, 0.35, 0.7)
	return f

func populate() -> void:
	for z in world().spawn_zones:
		for i in z.max: _spawn_in(z)

## True when a spot lies in or near a qi zone or training ground: nothing spawns there, and
## cultivating draws no foe to you.
func near_cultivation(x: float, z: float) -> bool:
	var w := world()
	for a in w.arrays:
		if Vector2(x - a.pos.x, z - a.pos.z).length() < a.r + a.get("near", 32.0): return true   # near: grounds held by foes keep them close by
	for t in w.train_zones:
		if Vector2(x - t.pos.x, z - t.pos.z).length() < t.r + t.get("near", 32.0): return true
	return false

## Something solid stands here (a stockade, a rock, a hall): no foe rises inside it.
static func walled(w: World, x: float, z: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.6; s.height = 1.8; q.shape = s; q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, Vector3(x, Terrain.h(x, z) + 1.7, z)); return not w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _spawn_in(z: Dictionary) -> void:
	for i in 40:
		var a := randf() * TAU; var rr := randf_range(0.0, z.r * (1.0 if z.has("y") else 1.0 + i / 20.0))   # widen the search if the middle is off limits
		var x: float = z.pos.x + sin(a) * rr; var zz: float = z.pos.y + cos(a) * rr
		if not z.has("y") and (Terrain.h(x, zz) < Terrain.water(x, zz) + (1.0 if Terrain.water(x, zz) == Terrain.WATER else 0.1) or near_cultivation(x, zz) or World.is_bare(x, zz) or walled(world(), x, zz)): continue
		if z.get("shelf", false) and Terrain._ell(Vector2(x, zz), Terrain.FROST, Terrain.FROST_R) > 0.8: continue   # Frost Pass foes stay on the shelf
		# every zone has its own fixed levels: foes no longer grow with you
		var lv: int = randi_range(z.lvr[0], z.lvr[1]) if z.has("lvr") else clampi(G.lvl + z.lv + randi_range(-1, 1), z.get("min", 0), G.LAST)
		var kind: String = z.kinds[randi() % z.kinds.size()]
		# elites: rarer, tougher foes that carry technique manuals; one of each per zone at a time
		# overworld bosses: each zone keeps its own; back 30 s after it falls
		if z.has("elite"):
			var ek: String = z.elite[0] if z.has("boss") else z.elite[randi() % z.elite.size()]
			var alive := foes.filter(func(f): return is_instance_valid(f) and f.alive() and f.stats.get("elite", false) and f.zone == z.id).size()
			var rested: bool = G.time - float(elite_dead.get(z.id, -9999.0)) > ELITE_RESPAWN
			if alive == 0 and rested and (z.has("boss") or randf() < maxf(0.35, z.get("elite_p", 0.15))):
				kind = ek; lv = clampi((z.lvr[1] + 2) if z.has("lvr") else lv + 1, 0, G.LAST)
		spawn(kind, Vector3(x, float(z.y) if z.has("y") else Terrain.h(x, zz) + 0.3, zz), lv, z.id)
		return

func _step_spawns(dt: float) -> void:
	if trib: return
	var p := player()
	var alive_in := {}   # one pass over the foes, not one per zone
	for e in foes:
		if is_instance_valid(e) and e.alive(): alive_in[e.zone] = int(alive_in.get(e.zone, 0)) + 1
	var spawned := false   # at most one foe a frame: a body is costly to build, and zones fall due together
	for z in world().spawn_zones:
		if int(alive_in.get(z.id, 0)) >= z.max: zone_t[z.id] = 0.0; continue
		# a ground far from you lies dormant (no point building bodies nobody sees); come near and it fills
		# straight up, a foe a frame, so it is always full when you arrive
		var zy: float = z.get("y", p.global_position.y)
		var dz: float = Vector3(p.global_position.x - z.pos.x, p.global_position.y - zy, p.global_position.z - z.pos.y).length() - z.r
		if dz > SLEEP_R + 40.0: zone_t[z.id] = FOE_RESPAWN + 1.0; continue
		zone_t[z.id] = zone_t.get(z.id, 0.0) + dt
		if zone_t[z.id] > FOE_RESPAWN and not spawned:
			zone_t[z.id] = 0.0 if dz < SLEEP_R * 0.5 else FOE_RESPAWN + 1.0; _spawn_in(z); spawned = true
	_arena_storm(dt, p)
	if G.lvl >= G.BOSS_LVL and not G.won and (boss == null or not is_instance_valid(boss)):
		boss_t += dt
		if boss_t > (2.0 if not elite_dead.has("boss") else BOSS_RESPAWN):
			var c := Terrain.SUMMIT
			boss = spawn("boss", Vector3(c.x, Terrain.SUMMIT_H + 0.5, c.y + 8.0), G.BOSS_FIGHT_LVL, "summit")
			boss_engaged = false

## The Crimson Elder's arena commands the sky: a thunderstorm while you stand in it, lightning striking the stones.
var arena_bolt_t := 0.0
func _arena_storm(dt: float, p: Player) -> void:
	var atmo = Main.I.world.atmo
	var c := Terrain.SUMMIT
	var inside := Vector2(p.global_position.x - c.x, p.global_position.z - c.y).length() < 36.0 and p.global_position.y > Terrain.SUMMIT_H - 6.0
	if inside:
		if atmo.forced != "thunder":
			atmo.forced = "thunder"
			Main.I.hud.toast("The sky over the summit boils into a storm.", Color("c8d6ff"))
		arena_bolt_t -= dt
		if arena_bolt_t <= 0.0:
			arena_bolt_t = randf_range(0.8, 2.2)
			var a := randf() * TAU; var r := randf_range(6.0, 30.0)
			var at := Vector3(c.x + cos(a) * r, Terrain.SUMMIT_H + 0.3, c.y + sin(a) * r)
			Fx.bolt(at); Fx.ring(at, Color("dff1ff"), 2.4, 0.3); atmo.flash(0.8)
			Sfx.play("thunder", -4.0, randf_range(0.8, 1.1), 0.0)
	elif atmo.forced == "thunder":
		atmo.forced = ""; atmo.weather_t = 30.0

## Debug: bring the Crimson Elder back to the summit right now (fresh, at full health), even after a win.
func respawn_boss() -> Foe:
	if boss != null and is_instance_valid(boss): boss.queue_free()
	G.won = false
	var c := Terrain.SUMMIT
	boss = spawn("boss", Vector3(c.x, Terrain.SUMMIT_H + 0.5, c.y + 8.0), G.BOSS_LVL + 4, "summit")
	boss_engaged = false; boss_t = 0.0
	return boss

func engage_boss() -> void:
	boss_engaged = true
	Main.I.hud.banner("The Crimson Elder", "He has come for your core.", 3.4)
	Sfx.play("gong", -2.0, 0.8, 0.0)

func calm_foes() -> void:
	for e in foes:
		if not is_instance_valid(e): continue
		e.awake = false; e.s = "idle"; if e.alive(): e.hp = e.max_hp
		if e.type == "boss": e.hp = e.max_hp; boss_engaged = false

func on_foe_killed(e: Foe) -> void:
	if lock_is(e): player().lock = null
	if e.type == "boss": elite_dead["boss"] = G.time
	elif e.stats.get("elite", false): elite_dead[e.zone] = G.time
	var rn := G.kill_renown(e.type)
	if rn > 0.0: Fx.say(e.chest(2.8), "+%s renown" % G.fmt(snappedf(rn, 0.1)), Color("f0d890"), 18)
	if e.type == "boss": G.rep += rn; boss_t = 0.0; win(); return
	G.on_kill(e.type)
	G.add_mast(G.WEAPONS[G.cur_weapon()].mast, 3.0)
	# essence: a share of a stage at the foe's own rank, so weaker foes give less and less
	var xp: float = G.qi_need(e.lv) * G.kill_scale(e.lv) * e.stats.xp / 100.0 * (1.4 if G.path == "beast" else 1.0)
	for i in 5: _orb(e.chest(), xp / 5.0, false)
	G.add_body(minf(G.body_need(e.lv), G.bneed()) * G.kill_scale_body(e.lv) * 0.03 * e.stats.xp / 10.0)
	var st: int = e.stats.stones + (randi() % 2)
	var worth := maxf(1.0, roundf(G.foe_stone_worth(e.lv) * G.stone_mult() * G.buff("stones")))
	_drops(e)
	for i in st: _orb(e.chest(), worth, true)
	if G.path == "demonic":
		var bg := G.gain_blood(0.35)
		if bg > 0: Fx.say(e.chest(2.4), "+%d blood stone%s" % [bg, "" if bg == 1 else "s"], Color("e0465a"), 18)

func lock_is(e: Foe) -> bool:
	return player().lock == e

# ───────────── player techniques ─────────────
func qi_burst(p: Player, radius: float, mul: float) -> void:
	var col: Color = G.realm_data().aura
	Fx.ring(p.global_position, col, radius, 0.6); Fx.quake(p.global_position, radius)
	Fx.burst(p.chest(), col, 80, radius * 1.6, 0.2, 0.6, 0.0)
	Fx.kick(0.5, 0.08); Sfx.play("thunder", -4.0, 1.0)
	for e in foes:
		if is_instance_valid(e) and e.alive() and p.flat_dist(e) < radius + 0.5 * e.size:
			hurt_foe(e, mul, 16.0, p.global_position, true)

var pressure_t := 0.0     # > 0 while Qi Pressure is on (kept for the HUD); pressure_on is the switch
var pressure_on := false
var _pressure_ring := 0.0
## G switches Qi Pressure on and off.
func start_pressure(p: Player) -> void:
	pressure_on = not pressure_on
	pressure_t = 1.0 if pressure_on else 0.0
	if pressure_on:
		Sfx.play("thunder", -8.0, 0.6); Fx.ring(p.global_position, G.realm_data().aura, G.pressure_r(), 0.7)
		Main.I.hud.toast("Qi Pressure on: %d m. G again to release it." % roundi(G.pressure_r()), Color("cfe6ff"))
	else: Sfx.play("cast", -12.0, 0.6)

## Qi Pressure: slows and grinds foes in range; two realms below they wither, six below they die outright.
func _step_pressure(dt: float) -> void:
	if not pressure_on: pressure_t = 0.0; return
	var p := player()
	pressure_t = 1.0
	p.qi -= p.max_qi() * 0.05 * dt   # a twentieth of your qi a second
	if p.qi <= 0.0 or p.state == "dead":
		p.qi = maxf(p.qi, 0.0); pressure_on = false; pressure_t = 0.0
		Main.I.hud.toast("Your qi gives out: the pressure lifts.", Color("9fe9ff")); return
	var r := G.pressure_r()
	_pressure_ring -= dt
	if _pressure_ring <= 0.0:
		_pressure_ring = 0.5; Fx.ring(p.global_position + Vector3(0, 0.1, 0), G.realm_data().aura, r, 1.0, 1.2)   # always one on the ground
	if randf() < dt * (30.0 + r * 3.0):
		var a := randf() * TAU
		Fx.motes(p.global_position + Vector3(cos(a) * r * randf(), 0.3, sin(a) * r * randf()), G.realm_data().aura, 1, 0.12, 0.6, -0.5)
	for e in foes:
		if not is_instance_valid(e) or not e.alive() or p.flat_dist(e) > r: continue
		e.slow_t = 0.3
		var gap := G.realm() - e.lv / G.MINORS
		if gap >= 6 and e.type != "boss":
			e.hurt(e.hp + 1.0, p.global_position, 6.0, true, false); continue
		var dps := G.power() * 0.5 + (e.max_hp * 0.12 if gap >= 2 and e.type != "boss" else 0.0)
		e.hp -= dps * dt; e.awake = true
		if e.hp <= 0.0: e.hp = 1.0; e.hurt(2.0, p.global_position, 4.0, false, false)

# ───────────── drops ─────────────
func _drops(e: Foe) -> void:
	var dr: Dictionary = e.stats.get("drops", {})
	for k in dr:
		if k == "gear" or k == "tier": continue
		if G.TECHS.has(k) and not G.techs.has(k) and randf() < dr[k]:
			G.learn_tech(k)
			var tc: Dictionary = G.TECHS[k]
			Main.I.hud.banner("Technique Manual", "%s %s%s" % [tc.g, tc.n, ("  ·  key " + tc.key) if tc.key != "" else ""], 3.5)
			Sfx.play("gong", -6.0, 1.2, 0.0)
	var gp: float = dr.get("gear", 0.02)
	if randf() < gp:
		var tier := clampi(e.lv / 18 + int(dr.get("tier", 0)) + (1 if randf() < 0.25 else 0), 0, 5)
		var slots := ["sword", "robe", "pendant", "ring"]
		Main.I.hud.toast("Found: " + G.give_gear(slots[randi() % slots.size()], tier), Color("f0bf4c"))
	if randf() < 0.06:
		var hid: String = G.random_herb()
		var age := clampi(e.lv / 20 + randi_range(-1, 0), 0, 5)
		G.add_herb(hid, age); Main.I.hud.toast("Found: %s %s" % [G.AGES[age], G.HERBS[hid].n], G.AFF[G.HERBS[hid].aff].col)

# ───────────── player attacks ─────────────
## `swarm`: one of many quick hits (the flying swords): no hitstop of its own, a lighter shake and burst.
func hurt_foe(e: Foe, mul: float, knock: float, from: Vector3, heavy: bool, swarm := false) -> void:
	if not e.alive(): return
	var crit := randf() < 0.12
	var amount := maxf(1.0, roundf(G.power() * mul * randf_range(0.9, 1.1) * (1.8 if crit else 1.0) * (1.35 if e.stun > 0.3 else 1.0)))
	e.hurt(amount, from, knock, heavy, crit)
	G.add_body(G.bneed() * 0.0025 * mul)
	Fx.say(e.chest(2.0 * e.size), G.fmt(amount), Color("ffd35a") if crit else Color.WHITE, 36.0 if crit else (30.0 if heavy else 26.0))
	Fx.burst(e.chest(), Color("ffd35a") if crit else Color("fff1d0"), 6 if swarm else (22 if heavy else 12), 9.0 if heavy else 6.0, 0.11, 0.3, 6.0)
	Sfx.play("hit_heavy" if heavy else "hit", -8.0 if swarm else -2.0)
	if swarm: Fx.kick(0.06)
	else: Fx.kick(0.28 if heavy else 0.1, 0.085 if heavy else 0.045)
	var p := player(); p.qi = minf(p.max_qi(), p.qi + 2.0)

## Returns how many foes were hit (masteries grow with hits).
func melee(p: Player, reach: float, mul: float, knock: float, heavy: bool, cone: float) -> int:
	var n := 0
	for e in foes:
		if not is_instance_valid(e) or not e.alive(): continue
		var d := p.flat_dist(e)
		if d < reach + (0.7 if e.size > 1.0 else 0.0) and absf(e.global_position.y - p.global_position.y) < 2.2 and (p.fwd().dot(p.dir_to(e)) > cone or d < 1.0):
			hurt_foe(e, mul, knock, p.global_position, heavy); n += 1
	if G.path == "demonic":   # the demonic path cuts down whoever stands in reach: villagers, disciples, the righteous
		for v in Main.I.npcs:
			if not is_instance_valid(v) or v.victim_kind() == "" or v.slain_t > 0.0: continue
			var dv := Vector2(v.global_position.x - p.global_position.x, v.global_position.z - p.global_position.z)
			if dv.length() < reach + 0.3 and absf(v.global_position.y - p.global_position.y) < 2.2 and (p.fwd().dot(Vector3(dv.x, 0, dv.y).normalized()) > cone or dv.length() < 1.0):
				v.slay(); G.on_innocent(v.victim_kind()); n += 1
	return n

func slam(p: Player, radius: float, mul: float, big: bool) -> void:
	Fx.kick(0.6 if big else 0.3, 0.06)
	Sfx.play("thunder" if big else "boom", -2.0, 1.0)
	var col: Color = G.realm_data().aura
	Fx.ring(p.global_position, col, radius, 0.45)
	if big: Fx.ring(p.global_position, Color.WHITE, radius * 0.7, 0.35); Fx.quake(p.global_position, radius)
	Fx.burst(p.global_position + Vector3(0, 0.2, 0), Color("a89878"), 40 if big else 16, 8.0 if big else 5.0, 0.9 if big else 0.6, 1.0, 4.0, 2.0, true)
	for e in foes:
		if is_instance_valid(e) and e.alive() and p.flat_dist(e) < radius + 0.4 and absf(e.global_position.y - p.global_position.y) < 4.0:
			hurt_foe(e, mul, 13.0 if big else 8.0, p.global_position, true)

func qi_palm(p: Player) -> void:
	var col: Color = G.realm_data().aura
	var lvlm: int = G.manuals.palm
	var m := Fx.palm_mesh(col, 0.9 + mini(G.realm(), 4) * 0.18 + lvlm * 0.15)
	add_child(m)
	var e := p.lock if p.lock else nearest_foe(p.global_position, 22.0, p.fwd(), 0.8)
	var dy := 0.0
	if e: dy = clampf((e.global_position.y - p.global_position.y) / maxf(3.0, p.flat_dist(e)), -0.6, 0.6)
	var v := (p.fwd() + Vector3(0, dy, 0)).normalized() * 25.0
	m.look_at_from_position(p.chest(1.05) + p.fwd(), p.chest(1.05) + p.fwd() + v, Vector3.UP)
	shots.append({node = m, pos = p.chest(1.05) + p.fwd(), vel = v, mine = true, mul = 2.4 * (1.0 + 0.25 * lvlm), r = 1.3 + mini(G.realm(), 4) * 0.15 + lvlm * 0.2, life = 1.1, hit = [], hand = true, dmg = 0.0, foe = null})
	Fx.kick(0.15); Fx.ring(p.chest(0.6), col, 1.6, 0.25)

func fire_bolt(e: Foe, ang: float, spd := 14.0) -> void:
	var elem: String = e.stats.get("element", "")
	var col: Color = {ice = Color("8fd8ff"), fire = Color("ff8a2a")}.get(elem, Color("c01830") if e.stats.get("drain", false) else Color("ff4a2a"))
	var m := MeshInstance3D.new(); m.mesh = bolt_mesh; add_child(m)
	if col != Color("ff4a2a"): m.material_override = Mats.glow(col, 7.0, 1.0, false)
	var l := OmniLight3D.new(); l.light_color = col; l.light_energy = 2.0; l.omni_range = 4.0; m.add_child(l)
	var p := player()
	var start := e.chest(1.25) + Vector3(sin(ang), 0, cos(ang)) * 0.8
	var dd := maxf(2.0, e.flat_dist(p))
	var vy := clampf((p.global_position.y + 1.1 - start.y) / dd, -0.7, 0.7)
	shots.append({node = m, pos = start, vel = Vector3(sin(ang), vy, cos(ang)) * spd, mine = false, dmg = e.dmg, r = 0.75, life = 2.4, hit = [], foe = e, hand = false, mul = 0.0, elem = elem})

## A crossbow quarrel: quick and plain, no glow and no trail. It can be dodged, blocked and turned like any bolt.
func fire_quarrel(e: Foe, ang: float) -> void:
	var p := player(); var spd := 26.0
	var start := e.chest(1.3) + Vector3(sin(ang), 0, cos(ang)) * 0.7
	var vy := clampf((p.global_position.y + 1.1 - start.y) / maxf(2.0, e.flat_dist(p)), -0.9, 0.7)
	var v := Vector3(sin(ang), vy, cos(ang)) * spd
	var n := Crossbow.quarrel(); add_child(n); n.global_transform = Transform3D(Basis.looking_at(v.normalized()), start)
	shots.append({node = n, pos = start, vel = v, mine = false, dmg = e.dmg, r = 0.55, life = 1.7, hit = [], foe = e, hand = false, mul = 0.0, elem = "", plain = true})

## One glowing sword is built once; each volley copies it (the copies share its meshes and materials) and gives
## every blade one trail emitter, instead of building swords and a fresh particle system per blade per frame.
func flying_swords(p: Player, n: int) -> void:
	if sword_mesh == null:
		sword_mesh = Rig.jian()
		var blade := sword_mesh.get_node("Blade") as MeshInstance3D
		var m := (blade.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.emission_enabled = true; m.emission = Color("7fe0ff"); m.emission_energy_multiplier = 2.5; blade.material_override = m
		for mi in sword_mesh.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in n:
		var s := sword_mesh.duplicate() as Node3D; s.scale = Vector3.ONE * 1.5; add_child(s)
		var trail := Fx.trail(Color("9fe9ff"), 0.18, 0.3); trail.emitting = false; s.add_child(trail)
		blades.append({node = s, i = i, n = n, t = 0.0, v = Vector3.ZERO, tgt = null, hit = false, yaw = p.yaw, trail = trail})

func _step_shots(dt: float) -> void:
	var p := player()
	var i := 0
	while i < shots.size():
		var s: Dictionary = shots[i]
		s.life -= dt; s.pos += s.vel * dt
		(s.node as Node3D).global_position = s.pos
		if not s.has("plain") and randf() < 0.8: Fx.motes(s.pos, G.realm_data().aura if s.mine else Color("ff5a3a"), 1, 0.3 if s.hand else 0.2, 0.35, 0.0)
		if s.mine:
			for e in foes:
				if is_instance_valid(e) and e.alive() and not (e in s.hit) and s.pos.distance_to(e.chest(e.size)) < s.r + 0.5 * e.size:
					s.hit.append(e); hurt_foe(e, s.mul, 9.0, s.pos - s.vel * 0.1, true)
					Fx.ring(s.pos, G.realm_data().aura, 2.0, 0.3)
					if not s.hand: s.life = 0.0
		elif s.pos.distance_to(p.chest()) < s.r:
			var h = p.hurt(s.dmg, s.pos - s.vel, false, null, true)
			if h and typeof(h) != TYPE_STRING and s.foe and is_instance_valid(s.foe) and s.foe.alive() and s.foe.stats.get("drain", false):
				s.foe.hp = minf(s.foe.max_hp, s.foe.hp + s.foe.max_hp * 0.08)
				Fx.burst(s.foe.chest(), Color("c01830"), 10, 2.0, 0.1, 0.5, -1.0)
			if h and typeof(h) != TYPE_STRING and s.get("elem", "") == "ice": p.slow_t = maxf(p.slow_t, 1.5)
			if h and typeof(h) != TYPE_STRING and s.get("elem", "") == "fire": p.burn_t = maxf(p.burn_t, 2.0)
			if typeof(h) == TYPE_STRING and h == "reflect":
				s.mine = true; s.mul = 2.0; s.life = 2.0
				if s.foe and is_instance_valid(s.foe) and s.foe.alive(): s.vel = (s.foe.chest() - s.pos).normalized() * 24.0
				else: s.vel *= -1.5
				if s.has("plain"): (s.node as Node3D).global_basis = Basis.looking_at(s.vel.normalized())
			elif h: s.life = 0.0
		if s.life <= 0.0 or s.pos.y < Terrain.h(s.pos.x, s.pos.z) - 0.2:
			if s.has("plain"): Fx.burst(s.pos, Color("8a7a64"), 5, 2.0, 0.07, 0.3)
			else: Fx.burst(s.pos, G.realm_data().aura if s.mine else Color("ff5a3a"), 10, 4.0, 0.12, 0.3)
			(s.node as Node3D).queue_free(); shots.remove_at(i); continue
		i += 1

func _step_blades(dt: float) -> void:
	var p := player()
	var i := 0
	while i < blades.size():
		var b: Dictionary = blades[i]
		b.t += dt
		var node: Node3D = b.node
		var go: float = 0.55 + b.i * 0.09
		if b.t < go:
			var spread: float = (b.i - (b.n - 1) * 0.5) * 0.34
			var k := smoothstep(0.0, 0.3, b.t)
			var B := Basis(Vector3.UP, p.yaw)
			var off := B * Vector3(sin(spread) * 2.1 * k, 1.2 + cos(spread) * 1.5 * k, -0.7)
			node.global_position = p.global_position + off
			node.global_basis = B * Basis(Vector3.RIGHT, lerpf(-0.2, PI * 0.5, smoothstep(go - 0.2, go, b.t)))
		else:
			if b.v == Vector3.ZERO:
				b.v = p.fwd() * 30.0 + Vector3(0, 0.5, 0)
				if b.i == 0:   # the nearest foes are found once per volley, not once per blade
					_volley = foes.filter(func(e): return is_instance_valid(e) and e.alive() and p.flat_dist(e) < 32.0)
					_volley.sort_custom(func(x, y): return p.flat_dist(x) < p.flat_dist(y))
				var c := _volley.filter(func(e): return is_instance_valid(e) and e.alive())
				b.tgt = p.lock if p.lock else (c[b.i % mini(3, c.size())] if c.size() else null)
				Sfx.play("swing", -8.0, 1.4)
			if b.tgt and (not is_instance_valid(b.tgt) or not b.tgt.alive()): b.tgt = nearest_foe(node.global_position, 26.0)
			if b.tgt and not b.hit:
				var want: Vector3 = (b.tgt.chest(b.tgt.size) - node.global_position).normalized() * 32.0
				b.v = (b.v as Vector3).lerp(want, 1.0 - exp(-11.0 * dt))
			node.global_position += b.v * dt
			if (b.v as Vector3).length() > 0.1: node.look_at(node.global_position + b.v, Vector3.UP); node.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
			(b.trail as GPUParticles3D).emitting = true
			if not b.hit:
				for e in foes:
					if is_instance_valid(e) and e.alive() and node.global_position.distance_to(e.chest(e.size)) < 1.1 * e.size:
						b.hit = true; hurt_foe(e, 1.4 * (1.0 + 0.2 * G.manuals.swords), 3.0, p.global_position, false, true); b.t = maxf(b.t, 2.2); break
		if b.t > 2.45:
			node.queue_free(); blades.remove_at(i); continue
		i += 1

func _orb(at: Vector3, xp: float, stone: bool) -> void:
	var m := MeshInstance3D.new(); m.mesh = stone_mesh if stone else orb_mesh; add_child(m)
	orbs.append({node = m, pos = at, vel = Vector3(randf_range(-4, 4), randf_range(3, 7), randf_range(-4, 4)), xp = xp, t = 0.0, stone = stone})

func _step_orbs(dt: float) -> void:
	var p := player()
	var c := p.chest(1.0)
	var i := 0
	while i < orbs.size():
		var o: Dictionary = orbs[i]
		o.t += dt
		if o.t < 0.55:
			o.vel.y -= 12.0 * dt; o.pos += o.vel * dt
			o.pos.y = maxf(o.pos.y, Terrain.h(o.pos.x, o.pos.z) + 0.3)
		else:
			o.pos = (o.pos as Vector3).lerp(c, 1.0 - exp(-(2.0 + o.t * 5.0) * dt))
		var n: Node3D = o.node
		n.global_position = o.pos; n.rotate_y(dt * 5.0)
		if randf() < 0.3: Fx.motes(o.pos, Color("ffd35a") if o.stone else Color("8ff5d0"), 1, 0.12, 0.35, 0.0)
		if o.t > 0.55 and o.pos.distance_to(c) < 0.7 and p.state != "dead":
			if o.stone:
				G.stones += int(o.xp); Sfx.play("coin", -10.0, 1.0, 0.1)
			else:
				G.add_essence(o.xp); Sfx.orb()
			p.hp = minf(p.max_hp(), p.hp + p.max_hp() * 0.012)
			G.changed.emit()
			n.queue_free(); orbs.remove_at(i); continue
		i += 1

# ───────────── cultivation ─────────────
func break_through() -> void:
	var p := player()
	if trib or G.lvl >= G.LAST: return
	if not G.full(): return   # hard requirement: Max Qi must reach the stage's requirement
	if not G.major_next(): level_up(); return
	var wk := G.best_pill("ward")   # the strongest Thunder Ward is swallowed by itself
	var ward := G.inst_amount("ward", G.pill_q(wk)) if wk != "" else 0.0
	if wk != "": G.use_pill(wk)
	trib = {t = 0.0, next = 2.6, left = mini(8 + G.realm() * 3 / 2, 20), n = 0, ward = ward, wrath = false, fly_t = 0.0}
	for e in foes:
		if is_instance_valid(e) and e.type != "boss": e.fade = true
	for s in shots: s.life = 0.0
	p.hp = p.max_hp()
	if p.state == "sit": p.state = "move"
	Main.I.hud.banner("Heavenly Tribulation", "Keep moving. Lightning falls on the marked circles. Do not flee into the sky." + (" Your Thunder Ward pill hums (lightning %d%% weaker)." % roundi(ward * 100.0) if ward > 0.0 else ""), 3.6)
	Sfx.play("gong", 0.0, 0.9, 0.0)
	world().atmo.storm_target = 1.0

## Flight seen during a tribulation: twice the duration from here on, and every later strike is wrathful.
func _trib_wrath() -> void:
	trib.wrath = true
	trib.left = trib.left * 2
	Main.I.hud.banner("Heaven's Wrath", "Fleeing the tribulation by flight angers the heavens. The lightning doubles.", 3.0)
	Sfx.play("thunder", 4.0, 0.6); Sfx.play("gong", -2.0, 0.6, 0.0)
	world().atmo.flash(1.0)

func end_trib(success: bool) -> void:
	if trib == null: return
	trib = null
	if not success: strikes.clear()
	world().atmo.storm_target = 0.0
	if success: level_up()

func level_up() -> void:
	var p := player()
	var from_lvl := G.lvl
	# your Max Qi stays yours; a great surplus carries you over a stage or more, up to the ninth at most (see G.leaps)
	var raw := G.qi_raw(); var leapt := G.leaps(false)
	G.lvl += 1 + leapt
	G.cult = raw - G.qi_floor(G.lvl)   # below zero when a pill carried you: filling it up for free let one pill pay for the whole realm
	G.full_t = 0.0
	p.hp = p.max_hp()   # qi stays spent: the breakthrough cost it
	var r: Dictionary = G.realm_data()
	var big := G.lvl % G.MINORS == 0
	Sfx.play("gong", 0.0, 1.0, 0.0)
	if big and G.realm() >= 3: Sfx.play("thunder", -6.0, 0.8, 0.0)
	Fx.ascend(p.global_position, r.aura, G.realm(), big, G.path)
	G.add_mast("qi", 30.0 if big else 6.0)
	for e in foes:
		if is_instance_valid(e) and e.alive() and p.flat_dist(e) < (12.0 if big else 6.0): hurt_foe(e, 0.6, 14.0, p.global_position, true)
	if big:
		p.dress()
		Main.I.hud.banner(r.n, r.art, 5.0)
	elif leapt > 0:
		var fr: Dictionary = G.realm_data(from_lvl / G.MINORS)
		Main.I.hud.banner("STAGE LEAP  ×%d" % leapt, "%d stage%s skipped!   %s %s  →  %s %s" % [leapt, "" if leapt == 1 else "s", fr.n, G.NUMERALS[from_lvl % G.MINORS], r.n, G.stage_name()], 5.0)
		Main.I.hud.toast("Stage Leap: skipped %d stage%s (%s → %s)" % [leapt, "" if leapt == 1 else "s", G.NUMERALS[from_lvl % G.MINORS], G.stage_name()], Color("ffe08a"))
		Sfx.play("gong", 0.0, 1.3, 0.0); Sfx.play("thunder", -8.0, 1.4, 0.0)
		for k in leapt: Fx.ascend(p.global_position, r.aura.lerp(Color("ffe08a"), 0.5), G.realm() + 2 + k, false, G.path)
	else:
		Main.I.hud.banner("Breakthrough", "%s %s" % [r.n, G.stage_name()], 2.6)
	_new_grounds(false, from_lvl); G.changed.emit(); G.save()

## The body ladder's breakthrough: no lightning, but a new body realm remakes the flesh.
func body_up() -> void:
	var p := player()
	if G.blvl >= G.BLAST: return
	if not G.bfull(): return   # hard requirement: Max Health must reach the stage's requirement
	var raw := G.body_raw(); var bleapt := G.leaps(true); var was := G.brealm(); var from_lvl := G.blvl
	G.blvl += 1 + bleapt   # health stays spent: the breakthrough cost it
	# trained health stays exactly what it was, so bpts may fall below zero when bonuses carried you here. (Lifting
	# it to the new stage's floor multiplied the bonuses in again: each breakthrough paid for the next.)
	G.bpts = raw - G.body_floor(G.blvl)
	if bleapt > 0: Main.I.hud.toast("Body leap: %d more stage%s tempered at once" % [bleapt, "" if bleapt == 1 else "s"], Color("ffb070"))
	var big := G.brealm() > was   # (a new body realm starts a stage or two in: see G.leaps)
	var col := Color("ffb070")
	Sfx.play("gong", -2.0, 0.8, 0.0); Sfx.play("hit_heavy", -4.0)
	Fx.ascend(p.global_position, col, G.brealm(), big, G.path)
	G.add_mast("body", 30.0 if big else 6.0)
	if big: Main.I.hud.banner(G.bname(), "Your body is remade. Health and strength surge.", 4.0)
	else: Main.I.hud.banner("Body Tempered", G.body_name(), 2.4)
	_new_grounds(true, from_lvl)
	G.changed.emit(); G.save()

## A stage that opens a new ground says so, and names it: your own path's first. `was`: the stage before this breakthrough.
func _new_grounds(body: bool, was: int) -> void:
	var now := G.blvl if body else G.lvl; var names := []; var best := 0.0
	for z: Dictionary in (world().train_zones if body else world().arrays):
		if z.at <= was or z.at > now or (z.has("path") and z.path != G.path) or (Isles.live.has(z.step) and z in [Isles.live[z.step].arr, Isles.live[z.step].tz]): continue
		best = maxf(best, z.mult)
		if z.has("path"): names.push_front(z.name)
		else: names.append(z.name)
	for t in range(Isles.FIRST, Tiers.N):
		var at := Tiers.req(t, body) * G.MINORS
		if at > was and at <= now: names.append(Isles.title(t).get_slice(" · ", 0)); best = maxf(best, Tiers.mult(t, body))
	if names.is_empty(): return
	var more := names.size() - 2
	var col := Color("ffb070") if body else Color("8fe9cb")   # (two short lines: one long one would run over the character)
	Main.I.hud.toast("%s ×%s open to you" % ["Training grounds" if body else "Spirit arrays", G.fmt(best)], col)
	Main.I.hud.toast(", ".join(names.slice(0, 2)) + (" and %d more" % more if more > 0 else ""), col)

func in_combat() -> bool:
	var p := player()
	for e in foes:
		if is_instance_valid(e) and e.alive() and e.awake and e.global_position.distance_to(p.global_position) < 30.0: return true
	return false

func _step_trib(dt: float) -> void:
	var p := player()
	var i := 0
	while i < strikes.size():
		var s: Dictionary = strikes[i]
		s.t -= dt
		if s.t <= 0.0:
			Fx.bolt(s.at)
			if s.get("big", false):   # a wrathful bolt: thicker, louder
				Fx.bolt(s.at + Vector3(0.6, 0, 0.4), Color("e8c8ff")); Fx.bolt(s.at + Vector3(-0.5, 0, -0.5), Color("e8c8ff"))
			Sfx.play("thunder", 3.0 if s.get("big", false) else 0.0); Fx.kick(0.6 if s.get("big", false) else 0.45)
			world().atmo.flash(1.0)
			if Vector2(p.global_position.x - s.at.x, p.global_position.z - s.at.z).length() < s.r:
				p.hurt(p.max_hp() * (0.24 if s.get("big", false) else 0.19) * (1.0 - float(trib.ward) if trib else 1.0), s.at, true)
			strikes.remove_at(i); continue
		i += 1
	if trib == null: return
	trib.t += dt; trib.next -= dt
	# Heaven's wrath: fleeing the lightning by flight (sword, cloud, or hanging high in the air) makes it far worse
	if not trib.wrath:
		var high: bool = p.global_position.y - _floor_at(p.global_position) > 8.0
		trib.fly_t = trib.fly_t + dt if (p.ride or high) else 0.0
		if p.ride or trib.fly_t > 0.5: _trib_wrath()
	var w: bool = trib.wrath
	if trib.next < 0.0 and trib.left > 0:
		trib.left -= 1; trib.n += 1
		# wrath: strikes come twice as fast and ramp up twice as quickly
		# a regular tribulation is a real test you can pass by moving well: readable strikes, at most five bolts at once.
		# Heaven's Wrath keeps its own, much harsher numbers.
		trib.next = maxf(0.62, 1.15 - trib.n * 0.08) * 0.5 if w else maxf(0.8, 1.35 - trib.n * 0.035)
		trib.next *= randf_range(0.7, 1.35)   # an uneven rhythm
		var n := (1 + (G.realm() if trib.n > 2 else 0)) * 3 if w else 1 + (mini(4, G.realm() / 2) if trib.n > 4 else 0)
		var r := 5.4 if w else 2.6
		# volleys take shapes the heavens pick at random, so no dance works twice: a bolt at where you will be,
		# a ring round you with one gap, a line across your path, a cross, or a scatter
		var pats := ["lead", "ring", "line", "cross", "scatter"] if (w or trib.n > 3) else ["lead", "scatter", "line"]
		var pat: String = pats[randi() % pats.size()]
		var pos := p.global_position; var vel := Vector3(p.velocity.x, 0, p.velocity.z)
		var fw := vel.normalized() if vel.length() > 0.5 else Vector3(sin(p.yaw), 0, cos(p.yaw))
		var side := fw.cross(Vector3.UP)
		var pts := []
		match pat:
			"lead":
				pts.append(pos + vel * randf_range(0.1, 0.9) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))
				for k in n - 1: pts.append(pos + Vector3(randf_range(-7.0, 7.0), 0, randf_range(-7.0, 7.0)))
			"ring":
				var m := maxi(4, n + 2); var gap := randi() % m; var rr := randf_range(3.5, 5.5) * (1.6 if w else 1.0)
				var a0 := randf() * TAU
				for k in m:
					if k != gap: pts.append(pos + Vector3(cos(a0 + k * TAU / m), 0, sin(a0 + k * TAU / m)) * rr)
			"line":
				var ahead := randf_range(2.0, 6.0)
				for k in maxi(3, n + 1): pts.append(pos + fw * ahead + side * (k - maxi(3, n + 1) * 0.5) * r * 1.4)
			"cross":
				var ctr := pos + vel * randf_range(0.2, 0.6)
				pts.append(ctr)
				for k in maxi(2, n / 2 + 1):
					var dd := (k + 1) * r * 1.3
					pts.append(ctr + fw * dd); pts.append(ctr - fw * dd); pts.append(ctr + side * dd); pts.append(ctr - side * dd)
			_:
				for k in n + 1: pts.append(pos + Vector3(randf_range(-9.0, 9.0), 0, randf_range(-9.0, 9.0)))
		if not w and pts.size() > 5: pts.resize(5)   # a regular tribulation: at most five bolts at once
		for at0 in pts:
			var at: Vector3 = at0
			at.y = _floor_at(at)
			var warn := (0.475 if w else 1.05) * randf_range(0.8, 1.25)
			Fx.warn(at, r, warn, Color("c04ae8") if w else Color("4aa8e8"))
			strikes.append({at = at, t = warn, r = r, big = w})
	if trib.left <= 0 and strikes.is_empty() and trib.next < -0.4:
		end_trib(true)

func _floor_at(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 30, 0), at - Vector3(0, 60, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else Terrain.h(at.x, at.z)

func win() -> void:
	G.won = true
	Fx.kick(0.7, 0.5); Sfx.play("gong", 0.0, 0.9, 0.0)
	Main.I.hud.banner("The Crimson Elder falls", "The peak is yours.", 4.5)
	Fx.burst(player().chest(), Color("ffd35a"), 160, 14.0, 0.26, 1.4, -3.0)
	for i in 40: _orb(boss.chest(), 0.0, true)
	boss = null
	G.save()
	await get_tree().create_timer(4.5).timeout
	if Main.I.mode == "play": Main.I.show_menu("win")

func _physics_process(dt: float) -> void:
	if Main.I == null or Main.I.mode != "play": return
	foes = foes.filter(func(e): return is_instance_valid(e))
	_step_assistants(dt)
	_beacon_t -= dt
	if _beacon_t <= 0.0: _beacon_t = 1.0; world().update_beacons(); Isles.update(world())
	_lod_t -= dt
	if _lod_t <= 0.0: _lod_t = 0.5; _step_lod()
	_rate_t -= dt
	if _rate_t <= 0.0: _rate_t = 0.2; _step_rates()
	_step_spawns(dt)
	_step_shots(dt)
	_step_blades(dt)
	_step_orbs(dt)
	_step_trib(dt)
	_step_pressure(dt)
	G.time += dt


var _asst := [0.0, 1.0 / 3.0, 2.0 / 3.0]   # how far each assistant is with the next harvest; apart, so they don't all come at once
var _beacon_t := 0.0
## Harvesting assistants: each gathers from a random ready patch of the herb they were given (or of any herb).
func _step_assistants(dt: float) -> void:
	for i in mini(G.assistants, G.crew.size()):
		var want: String = G.crew[i]
		if want == "rest": continue
		_asst[i] += dt / G.assistant_time()
		if _asst[i] < 1.0: continue
		var yours: Node = player().gather_node if player().state == "gather" else null   # not the patch you are at yourself
		var ready := []
		for pk in world().pickups:
			if is_instance_valid(pk) and pk.kind == "herb" and (want == "" or pk.herb == want) and pk != yours and pk.available(): ready.append(pk)
		if ready.is_empty(): _asst[i] = 1.0 - 1.0 / G.assistant_time(); continue   # all cut: look again in a second
		_asst[i] -= 1.0
		ready.pick_random().harvest(true)

## Bodies far away, or behind the camera, move their bones at 30 or 15 poses a second instead of 60.
var _rate_t := 0.0
func _step_rates() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	for e in foes + Main.I.npcs:
		if not is_instance_valid(e) or not e.visible or e.rig == null: continue
		var at: Vector3 = e.global_position + Vector3.UP; var d := at.distance_to(cam.global_position)
		e.rig.set_rate(4 if d > 70.0 or (d > 14.0 and not cam.is_position_in_frustum(at)) else (2 if d > 30.0 else 1))

## Far actors sleep: no AI, animation or drawing until the player comes near again.
func _step_lod() -> void:
	var pp := player().global_position
	for e in foes:
		var far: bool = e.global_position.distance_to(pp) > SLEEP_R and not e.awake and e.type != "boss"
		var pm := Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
		if e.process_mode != pm: e.process_mode = pm; e.visible = not far
	for n in Main.I.npcs:
		if not is_instance_valid(n): continue
		var far2: bool = n.global_position.distance_to(pp) > SLEEP_R
		var pm2 := Node.PROCESS_MODE_DISABLED if far2 else Node.PROCESS_MODE_PAUSABLE
		if n.process_mode != pm2: n.process_mode = pm2; n.visible = not far2
