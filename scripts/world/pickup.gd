class_name Pickup
extends Node3D
## Things in the world you press F at: treasure chests and herb patches. They share the "npc" group
## with people so the player's interact scan finds them; while spent they leave the group.

const CHEST_REFILL := {common = 300.0, rare = 720.0, treasure = 1800.0}
const CHEST_NAME := {common = "Weathered Chest", rare = "Bronze-Bound Chest", treasure = "Treasure Chest"}

var id := ""
var title := ""
var verb := "Open"
var kind := "chest"       # chest or herb
var rarity := "common"    # chests
var herb := ""            # herb id
var age_floor := 0        # herbs: how old herbs here tend to be
var ready_t := 0.0        # herbs: G.time when it regrows
var body: Node3D
var lid: Node3D
var glow: OmniLight3D

func setup_chest(cid: String, at: Vector3, r: String, yaw := 0.0) -> void:
	kind = "chest"; id = cid; rarity = r; title = CHEST_NAME[r]; verb = "Open"
	position = at; rotation.y = yaw
	var wood := Mats.dark_wood()
	var band: Material = {common = Mats.dark_wood(), rare = Mats.bronze(), treasure = Mats.gold()}[r]
	body = Node3D.new(); add_child(body)
	_box(body, Vector3(1.0, 0.55, 0.65), Vector3(0, 0.28, 0), wood)
	for x: float in [-0.38, 0.38]: _box(body, Vector3(0.08, 0.58, 0.68), Vector3(x, 0.28, 0), band)
	lid = Node3D.new(); lid.position = Vector3(0, 0.55, -0.32); body.add_child(lid)
	_box(lid, Vector3(1.04, 0.18, 0.68), Vector3(0, 0.09, 0.32), wood)
	_box(lid, Vector3(0.12, 0.2, 0.7), Vector3(0, 0.09, 0.32), band)
	glow = OmniLight3D.new(); glow.light_color = {common = Color("e8d0a0"), rare = Color("ffb060"), treasure = Color("ffe070")}[r]
	glow.light_energy = 0.6; glow.omni_range = 3.0; glow.position = Vector3(0, 0.9, 0); add_child(glow)
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.0, 0.7, 0.65)
	cs.shape = bs; cs.position.y = 0.35; sb.add_child(cs); add_child(sb)
	_refresh()

## A waystone: touch it once to attune, then travel between attuned stones (the major places only).
func setup_waystone(wid: String, at: Vector3, place: String) -> void:
	kind = "waystone"; id = wid; title = "Waystone · " + place; herb = place; verb = "Travel"
	position = at
	body = Node3D.new(); add_child(body)
	var st := Mats.wall_stone()
	_box(body, Vector3(1.6, 0.4, 1.6), Vector3(0, 0.2, 0), st)
	_box(body, Vector3(0.8, 2.6, 0.5), Vector3(0, 1.7, 0), st)
	_box(body, Vector3(0.5, 0.5, 0.52), Vector3(0, 2.4, 0), Mats.glow(Color("8fe9ff"), 3.0, 1.0, false))
	glow = OmniLight3D.new(); glow.light_color = Color("8fe9ff"); glow.light_energy = 1.0; glow.omni_range = 5.0; glow.position = Vector3(0, 2.4, 0.6); add_child(glow)
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.8, 3.0, 0.5)
	cs.shape = bs; cs.position.y = 1.5; sb.add_child(cs); add_child(sb)
	_refresh()

func setup_herb(hid: String, at: Vector3, kind_id: String, floor_age: int) -> void:
	kind = "herb"; id = hid; herb = kind_id; age_floor = floor_age; verb = "Gather"
	title = G.HERBS[herb].n
	position = at
	var col: Color = G.AFF[G.HERBS[herb].aff].col
	body = Node3D.new(); add_child(body)
	var leaf := Mats.plain(Color("4f7a3a"), 0.9)
	for i in 5:
		var a := i * TAU / 5.0 + randf() * 0.4
		var st := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.05, 0.45 + randf() * 0.2, 0.14); st.mesh = bm
		st.material_override = leaf; st.position = Vector3(cos(a) * 0.12, 0.22, sin(a) * 0.12); st.rotation = Vector3(sin(a) * 0.4, a, cos(a) * 0.4)
		body.add_child(st)
	for i in 3:
		var bl := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.07; sm.height = 0.14; sm.radial_segments = 6; sm.rings = 3
		bl.mesh = sm; bl.material_override = Mats.glow(col, 2.0, 1.0, false)
		bl.position = Vector3(randf_range(-0.15, 0.15), 0.5 + randf() * 0.15, randf_range(-0.15, 0.15)); body.add_child(bl)
	glow = OmniLight3D.new(); glow.light_color = col; glow.light_energy = 0.5; glow.omni_range = 2.5; glow.position.y = 0.6; add_child(glow)
	_refresh()

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; mi.mesh = bm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)

func available() -> bool:
	if kind == "waystone": return true
	if kind == "chest": return G.time >= float(G.chest_t.get(id, 0.0))
	return G.time >= ready_t

func _refresh() -> void:
	var on := available()
	if on and not is_in_group("npc"): add_to_group("npc")
	elif not on and is_in_group("npc"): remove_from_group("npc")
	if kind == "chest":
		lid.rotation.x = 0.0 if on else -1.6
		glow.visible = on
	else:
		body.visible = on; glow.visible = on

var _t := randf()
func _process(dt: float) -> void:
	_t += dt
	if _t > 1.0: _t = 0.0; _refresh()
	if Main.I == null or Main.I.player == null or global_position.distance_squared_to(Main.I.player.global_position) > 4900.0: return   # no sparkles past 70 m
	if kind == "waystone":
		if randf() < dt * 2.0: Fx.motes(global_position + Vector3(randf_range(-0.4, 0.4), 2.0, randf_range(-0.4, 0.4)), glow.light_color, 1, 0.08, 1.2, 0.8)
	elif available() and randf() < dt * (1.5 if kind == "herb" else (0.6 if rarity == "common" else 2.0)):
		Fx.motes(global_position + Vector3(randf_range(-0.4, 0.4), 0.6, randf_range(-0.4, 0.4)), glow.light_color, 1, 0.08, 1.2, 0.8)

## Seconds of gathering this herb takes (beasts are quicker).
func gather_time() -> float:
	return float(G.HERBS[herb].time) * (0.5 if G.path == "beast" else 1.0) / G.mast_mult("gather") / (1.0 + G.beast_k())

func open_chest() -> void:
	if not available(): return
	G.chest_t[id] = G.time + CHEST_REFILL[rarity]
	var lines := []
	var lo: int; var hi: int; var gear_p: float
	match rarity:
		"common": lo = 0; hi = 1; gear_p = 0.45
		"rare": lo = 1; hi = 3; gear_p = 0.65
		_: lo = 3; hi = 5; gear_p = 0.9
	if randf() < gear_p:
		var slots := ["sword", "robe", "pendant", "ring"]
		lines.append(G.give_gear(slots[randi() % slots.size()], randi_range(lo, hi)))
	var st := int(G.stone_scale() * {common = 15.0, rare = 50.0, treasure = 200.0}[rarity] * randf_range(0.7, 1.3))
	G.stones += st; lines.append("%s spirit stones" % G.fmt(st))
	for i in {common = 2, rare = 3, treasure = 4}[rarity]:
		var hid: String = G.random_herb()
		var age := clampi(randi_range(lo - 1, hi - 1), 0, 5)
		G.add_herb(hid, age); lines.append("%s %s" % [G.AGES[age], G.HERBS[hid].n])
	if rarity != "common" and randf() < (0.12 if rarity == "rare" else 0.25):
		var tk: Array = G.TECHS.keys().filter(func(k): return not G.techs.has(k))
		if tk.size():
			var k: String = tk[randi() % tk.size()]
			G.learn_tech(k); lines.append("the manual of %s!" % G.TECHS[k].n)
	if rarity == "treasure" and randf() < 0.5:
		var mk: Array = G.METHODS.keys()
		var m: String = mk[randi() % mk.size()]
		var tier := mini(G.method_tier(m) + 1, 4)
		if tier <= 4 and G.method_tier(m) < tier: G.methods[m] = tier; lines.append("the %s tier of the %s" % [G.METHOD_TIERS[tier], G.METHODS[m].n])
	Sfx.play("coin", -2.0); Sfx.play("gong", -16.0, 1.6, 0.0)
	Fx.burst(global_position + Vector3(0, 0.8, 0), glow.light_color, 30, 4.0, 0.12, 0.8, -1.0)
	Main.I.hud.banner(title, ", ".join(lines.slice(0, 3)), 3.2)
	if lines.size() > 3:
		for l in lines.slice(3): Main.I.hud.toast(l, Color("f0bf4c"))
	G.changed.emit(); G.save()
	_refresh()

## Called when the gathering channel completes: roll the herb's age from the spot and your harvest mastery.
func harvest(by_assistant := false) -> void:
	if not available(): return
	var lvl := G.harvest_lvl()
	var age := age_floor
	var cap := mini(G.AGES.size() - 1, age_floor + 2 + lvl / 20)
	while age < cap and randf() < minf(0.6, 0.2 + 0.004 * lvl) * pow(0.75, age): age += 1   # every older tier is rarer
	var n := 1 + (1 if randf() < minf(0.6, 0.1 + 0.002 * lvl) else 0)
	G.add_herb(herb, age, n)
	ready_t = G.time + 60.0
	Fx.burst(global_position + Vector3(0, 0.5, 0), glow.light_color, 14, 2.0, 0.08, 0.6, -1.0)
	G.add_mast("gather", 10.0 * (age + 1) * (G.ASSIST_XP if by_assistant else 1.0))
	if by_assistant:
		Main.I.hud.toast("Assistant gathered %s%s %s" % ["2× " if n > 1 else "", G.AGES[age], title], G.AFF[G.HERBS[herb].aff].col.lerp(Color.WHITE, 0.3), true)
	else:
		G.harvest_xp += 1
		Sfx.play("orb0", -6.0, 1.2)
		Main.I.hud.toast("%s%s %s" % ["2× " if n > 1 else "", G.AGES[age], title], G.AFF[G.HERBS[herb].aff].col)
		if G.hq_on and G.assistants < 3 and G.HERB_QUESTS[G.assistants].kind == "gather": G.hq_progress()
		G.pq_progress("gather")
	G.changed.emit()
	_refresh()
