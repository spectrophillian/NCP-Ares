class_name Outlands
## The lands beyond the valley's mountain wall: settlements on a ring road, the Blood River Sect in the west
## and the Iron Fang Hall in the east. Villagers talk about whichever sect weighs on them most: the nearer
## a sect's home, the more of their talk is about it.

const SURNAMES := ["Liu", "Ma", "Zhou", "Gao", "Xu", "Tang", "Song", "Lin", "He", "Pan", "Cao", "Fu", "Jiang", "Deng", "Ren", "Qiu"]
const ROLES := ["Farmer", "Old", "Ferryman", "Weaver", "Herb-picker", "Woodcutter", "Widow", "Potter", "Fisher", "Shepherd", "Brother", "Granny", "Carter", "Innkeeper"]

## [sect id] -> lines about that sect's pressure on common folk. {s} is the speaker's settlement.
const SECT_TALK := {
	azure = [
		"The Azure Cloud disciples used to walk the roads every spring. Now they keep to their valley and we keep to ourselves.",
		"An Azure Cloud elder cured my father's cough once, for nothing. People forget that when they grumble about the sect's levy.",
		"They say the Azure Cloud gate admits one child in a thousand. My nephew waited at the passes three winters and was sent home.",
		"When bandits come, we light the beacon and pray the Azure Cloud sees it. Sometimes a sword comes down from the sky. Sometimes not.",
		"The sect's grain levy is light, but the roads through the passes are not safe enough to haul it. We pay in coin and debt.",
		"You wear the valley's robes. Will the Azure Cloud finally do something about the Blood River, or the Iron Fang?",
	],
	blood = [
		"Three girls from {s} went to the Blood River Sect to be 'disciples'. One came back. She will not speak, and her hair has gone white.",
		"The river runs red at the new moon. My grandmother says that is when the Blood River elders bathe in what they have taken.",
		"Blood River men took the miller in broad daylight. They said his blood had 'a fine fire'. We have no flour since.",
		"Do not drink from the western streams after dusk. The Blood River Sect pours its leavings into them.",
		"A Blood River disciple paid for his wine with a pouch of teeth. The innkeeper took it. What else could he do?",
		"They hang red lanterns on the road west. Follow them and you reach the Blood River gate. Nobody who follows them comes back to say so.",
		"The Blood River Sect wants {s} for a 'herb garden'. They mean us as the soil.",
		"I keep a knife under my pillow, not for bandits. For the night a Blood River cultivator knocks and asks to be let in.",
	],
	fang = [
		"The Iron Fang Hall demands a tribute of beasts each season: oxen, dogs, once a horse. When we had none, they took the young men instead.",
		"Iron Fang brothers wrestle tigers bare-handed for sport. Then they come down and wrestle us for our harvest.",
		"My son joined the Iron Fang to fill his belly. He came home last winter with yellow eyes and a growl for his own mother.",
		"The Iron Fang Hall respects strength and nothing else. Show them a strong body and they will pass you by. Show them fear and they feed on it.",
		"They raided the caravans from Red Lantern Market twice this moon. The merchants hire guards, and the guards join the Iron Fang.",
		"At night you can hear the Iron Fang drums all the way from the eastern hills. The dogs of {s} howl until dawn.",
		"An Iron Fang brother broke my cart axle with one kick, laughing. 'A test of your craft,' he said. I am a potter.",
		"They say the Iron Fang master eats the hearts of spirit beasts to grow his core. The wolves have gone quiet in our hills.",
	],
}
const GENERAL := [
	"The harvest is thin. The qi in the soil goes to whoever is strongest, and that is never us.",
	"Bandits camp in the passes. Travel at noon and in numbers.",
	"A wandering cultivator bought all our eggs with a single spirit stone. My wife wept with joy.",
	"Spirit foxes take a chicken a night. Kill one and the whole village will cook for you.",
	"If you are going to the market, ask Peddler Gao for his pills. Cheaper than any sect alchemist, and only a little poison in them. A joke. Mostly.",
	"The old shrine at the crossroads lost its incense money to thieves. The gods will remember.",
	"My grandfather said the mountain wall was raised by a single sword stroke. I believe him. Look at the passes.",
	"Rain has not come in twenty days. The well tastes of iron.",
]
const AWE := [
	"Your qi is heavy as a mountain. Forgive me, honoured immortal, I did not see you there.",
	"A cultivator of your realm, in {s}? The children will talk of it for years.",
]

## Folk that live in each settlement: [town index, slot] -> spot, look, name.
static func folk_of(world: World) -> Array:
	var out := []
	var towns := Terrain.settlements()
	for ti in towns.size():
		var tw: Dictionary = towns[ti]
		var rng := RandomNumberGenerator.new(); rng.seed = 700 + ti
		var n := 4 if tw.kind == "hamlet" else 6
		for j in n:
			var a := j * TAU / n + rng.randf_range(-0.3, 0.3)
			var r := rng.randf_range(5.0, 14.0)
			var p: Vector2 = tw.pos + Vector2(cos(a), sin(a)) * r
			var fem := rng.randf() < 0.45
			var mh: String = (["disciple_f", "keeper", "alchemist"] if fem else ["disciple_m", "disciple_m2", "bandit", "archivist"])[rng.randi() % (3 if fem else 4)]
			var robe := Color.from_hsv(rng.randf_range(0.05, 0.14), rng.randf_range(0.15, 0.4), rng.randf_range(0.3, 0.55))
			var look := {mh = mh, female = fem, robe = robe, trim = robe.darkened(0.5), pants = robe.darkened(0.35), sword = false, robe_len = rng.randf_range(0.45, 0.85),
				sleeves = rng.randf() < 0.7, skin = Color("c99a72").lerp(Color("a8744c"), rng.randf()), hair = Color("17130f").lerp(Color("bdb8ae"), 0.8 if rng.randf() < 0.2 else 0.0)}
			if rng.randf() < 0.3: look.hat = "douli"
			var name := "%s %s" % [ROLES[rng.randi() % ROLES.size()], SURNAMES[rng.randi() % SURNAMES.size()]]
			var anim: String = ["Idle", "Idle_FoldArms", "Idle_Talking", "Idle"][rng.randi() % 4]
			var yaw := rng.randf() * TAU
			out.append({id = "folk_%d_%d" % [ti, j], xf = Transform3D(Basis(Vector3.UP, yaw), world.at(p.x, p.y, 0.05)), look = look, name = name, anim = anim})
		if tw.kind == "market" and World.valley_remake:   # and the people in its streets
			for j in LanternTown.FOLK.size():
				var fem := rng.randf() < 0.5; var p := Grounds._in(tw.pos, LanternTown.FOLK[j][0], LanternTown.FOLK[j][1]); var robe := Color.from_hsv(rng.randf_range(0.0, 0.12), rng.randf_range(0.3, 0.62), rng.randf_range(0.3, 0.55))
				var look := {mh = (["disciple_f", "keeper", "alchemist"] if fem else ["disciple_m", "disciple_m2", "archivist"])[rng.randi() % 3], female = fem, robe = robe, trim = robe.darkened(0.5), pants = robe.darkened(0.35), sword = false, robe_len = rng.randf_range(0.6, 0.9), sleeves = true, skin = Color("c99a72").lerp(Color("a8744c"), rng.randf()), hair = Color("17130f")}
				out.append({id = "folk_%d_%d" % [ti, n + j], xf = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), world.at(p.x, p.y, 0.1)), look = look, name = "%s %s" % [["Innkeeper", "Lantern-maker", "Singer", "Porter", "Tea-seller", "Silk-dealer", "Dice-player", "Traveller"][j % 8], SURNAMES[rng.randi() % SURNAMES.size()]], anim = ["Idle", "Idle_Talking", "Idle_FoldArms"][j % 3]})
		if tw.kind == "market":
			var mp: Vector2 = tw.pos + Vector2(3.5, 0)
			out.append({id = "merchant", xf = Transform3D(Basis(Vector3.UP, PI * 0.5), world.at(mp.x, mp.y, 0.05)),
				look = {mh = "archivist", robe = Color("7a2a1e"), trim = Color("d0a040"), pants = Color("2a1a14"), beard = true, hair = Color("2a221c"), sword = false, hat = "douli"},
				name = "Peddler Gao", anim = "Idle_Talking"})
			var gp2: Vector2 = tw.pos + Vector2(-4.0, 3.0)
			out.append({id = "gambler", xf = Transform3D(Basis(Vector3.UP, -PI * 0.5), world.at(gp2.x, gp2.y, 0.05)),
				look = {mh = "bandit", robe = Color("2a2a4a"), trim = Color("e0b040"), pants = Color("1a1a2a"), hair = Color("17130f"), sword = false, robe_len = 0.8},
				name = "Gambler Qian", anim = "Idle_Talking"})
	return out

## Which sects weigh on a place, nearest first, with weights that sum to 1 (inverse square of distance).
static func sect_weights(p: Vector2) -> Array:
	var ws := []
	var tot := 0.0
	for k in Terrain.SECT_HOMES:
		var d := maxf(60.0, p.distance_to(Terrain.SECT_HOMES[k].pos))
		var w := 1.0 / (d * d)
		ws.append([k, w]); tot += w
	for w in ws: w[1] /= tot
	ws.sort_custom(func(a, b): return a[1] > b[1])
	return ws

## A villager's talk: a greeting, then two or three lines drawn by sect closeness, varied each visit.
static func folk_talk(id: String) -> String:
	var parts := id.split("_")
	var ti := int(parts[1])
	var tw: Dictionary = Terrain.settlements()[ti]
	var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + int(G.time / 30.0)
	var ws := sect_weights(tw.pos)
	var lines := []
	if G.realm() >= 4 and rng.randf() < 0.5: lines.append(AWE[rng.randi() % AWE.size()])
	var used := {}
	for i in 2 + (rng.randi() % 2):
		var pick := ""
		var roll := rng.randf()
		if roll < 0.18:
			pick = GENERAL[rng.randi() % GENERAL.size()]
		else:
			roll = rng.randf(); var acc := 0.0
			for w in ws:
				acc += w[1]
				if roll <= acc:
					var arr: Array = SECT_TALK[w[0]]
					pick = arr[rng.randi() % arr.size()]; break
		if pick == "" or used.has(pick): continue
		used[pick] = true; lines.append(pick)
	var rival: String = ws[0][0] if ws[0][0] != "azure" else ws[1][0]
	var head := "This is %s. %s" % [tw.n, ("The Azure Cloud's valley is close, but the %s still reaches us." % Terrain.SECT_HOMES[rival].n) if ws[0][0] == "azure"
		else "The %s lies closest, and we feel it." % Terrain.SECT_HOMES[rival].n]
	return head + "\n\n" + "\n\n".join(lines).format({s = tw.n})

# ───────────── building ─────────────
static func build(world: World) -> void:
	var b := Builder.new(world, "Outlands")
	var wood := Mats.dark_wood()
	thatch_mat = Mats.pbr("forest_leaves_02", 3.0, Color("b09a68"))
	for ti in Terrain.settlements().size():
		var tw: Dictionary = Terrain.settlements()[ti]
		if tw.kind == "market" and World.valley_remake: await LanternTown.build(world, tw); continue
		var c: Vector2 = tw.pos
		var rng := RandomNumberGenerator.new(); rng.seed = 900 + ti
		var houses := 5 if tw.kind == "hamlet" else 8
		for k in houses:
			var a := k * TAU / houses + rng.randf_range(-0.2, 0.2)
			var r := rng.randf_range(17.0, 23.0)
			var p := Vector2(cos(a), sin(a)) * r + c
			if Terrain.path_at(p.x, p.y) > 0.3: p = Vector2(cos(a + 0.35), sin(a + 0.35)) * r + c
			var yaw := -a - PI * 0.5   # face the square
			var hw := rng.randf_range(2.6, 3.8); var hd := rng.randf_range(2.2, 2.9); var hh := rng.randf_range(2.6, 3.2)
			_house(b, world.at(p.x, p.y), yaw, hw, hd, hh, wood, rng.randf() < 0.5)
			var toward := (c - p).normalized()   # a lantern over every door
			b.lantern_hang(world.at(p.x, p.y) + Vector3(toward.x, 0, toward.y) * (hd + 0.45) + Vector3(0, hh * 0.8, 0))
		# the square: a well, a lantern post or two and a shrine tree stump
		var sq := world.at(c.x, c.y)
		b.cyl(1.1, 1.2, 0.9, sq + Vector3(-4, 0.45, -3), Mats.stone(), 12)
		b.cyl(0.08, 0.08, 2.2, sq + Vector3(-4.9, 1.1, -3), wood, 6, false); b.cyl(0.08, 0.08, 2.2, sq + Vector3(-3.1, 1.1, -3), wood, 6, false)
		b.roof(sq + Vector3(-4, 2.3, -3), 0.0, 1.3, 0.9, 0.5, 0.2, false)
		b.lantern_post(sq + Vector3(6, 0, 5)); b.lantern_post(sq + Vector3(-6, 0, 6))
		b.beacon(world.at(c.x + 8.0, c.y - 7.0))     # the town's beacon tower, seen from across the lands
		for k in 4:   # braziers on the edge of town, between the houses
			var ba := (k + 0.5) * TAU / 4.0 + 0.3
			var bp := c + Vector2(cos(ba), sin(ba)) * 29.0
			b.brazier(world.at(bp.x, bp.y))
		if tw.kind == "market":
			for k in 6:   # market stalls with cloth awnings
				var a := PI * 0.15 + k * 0.35
				var p := c + Vector2(cos(a), sin(a)) * 9.0
				var yaw := -a - PI * 0.5
				var sp := world.at(p.x, p.y)
				var B := Basis(Vector3.UP, yaw)
				b.box(Vector3(2.6, 0.9, 1.1), sp + Vector3(0, 0.45, 0), wood, yaw)
				for sx: float in [-1.2, 1.2]:
					b.box(Vector3(0.1, 2.4, 0.1), sp + B * Vector3(sx, 1.2, -0.5), wood, yaw, false)
				b.box(Vector3(3.0, 0.05, 1.8), sp + B * Vector3(0, 2.35, 0.1), Mats.cloth(Color.from_hsv(0.02 + k * 0.1, 0.6, 0.55), "awning%d" % k), yaw, false, 0.25)
			var gp: Vector2 = c - c.normalized() * 27.0   # a gate on the valley side
			b.paifang(world.at(gp.x, gp.y), atan2(-c.x, -c.y), 8.0, 6.0)
		b.light(sq + Vector3(0, 2.0, 0), Color("ffb85c"), 1.6, 12.0)
	b.commit()
	world.fire_spots.append(world.at(Terrain.settlements()[0].pos.x, Terrain.settlements()[0].pos.y, 0.3))
	if World.valley_remake:   # each sect built after its own mind (sects.gd)
		for k: String in Sects.PLAN: Sects.build(world, k); await world.get_tree().process_frame
		return
	_rival(world, "blood", Color("6a1018"), Color("1a0a0c"))
	_rival(world, "fang", Color("5a5a3a"), Color("c08a2a"))
	for k in Terrain.PATH_HALLS: _path_hall(world, k)

static var thatch_mat: Material

## A plain two-slope roof (village houses: cheaper to build than the sect's tiled roofs). Ridge along local X.
static func _gable(b: Builder, p: Vector3, yaw: float, hw: float, hd: float, rise: float, mat: Material) -> void:
	var slope := atan2(rise, hd)
	var len := sqrt(hd * hd + rise * rise)
	var B := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(hw * 2.0, 0.16, len + 0.1), p + B * Vector3(0, rise * 0.5, s * hd * 0.5), mat, yaw, false, s * slope)
	b.box(Vector3(hw * 2.0 + 0.2, 0.22, 0.3), p + Vector3(0, rise + 0.02, 0), Mats.dark_wood(), yaw, false)   # ridge beam
	# gable ends
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(0.1, rise * 0.9, hd * 1.1), p + B * Vector3(e * (hw - 0.75), rise * 0.4, 0), Mats.plaster(), yaw, false)

## A sect compound wall: plaster on a stone footing with a tiled coping.
static func _wall(b: Builder, a: Vector3, c: Vector3, h: float) -> void:
	var mid := (a + c) * 0.5; var len := a.distance_to(c) + 0.3; var yaw := atan2(c.x - a.x, c.z - a.z) + PI * 0.5
	b.box(Vector3(len, h, 0.7), mid + Vector3(0, h * 0.5 - 0.5, 0), Mats.plaster(), yaw)
	b.box(Vector3(len, 0.7, 0.8), mid + Vector3(0, -0.15, 0), Mats.wall_stone(), yaw, false)
	b.box(Vector3(len + 0.1, 0.22, 1.3), mid + Vector3(0, h - 0.4, 0), Mats.roof(), yaw, false)
	b.box(Vector3(len + 0.1, 0.16, 0.4), mid + Vector3(0, h - 0.22, 0), Mats.dark_wood(), yaw, false)

static func _house(b: Builder, p: Vector3, yaw: float, hw: float, hd: float, hh: float, wood: Material, tiled: bool) -> void:
	var B := Basis(Vector3.UP, yaw)
	b.box(Vector3(hw * 2.0 + 0.4, 0.5, hd * 2.0 + 0.4), p + Vector3(0, 0.0, 0), Mats.wall_stone(), yaw)
	b.box(Vector3(hw * 2.0, hh, hd * 2.0), p + Vector3(0, hh * 0.5 + 0.2, 0), Mats.plaster(), yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(Vector3(0.22, hh, 0.22), p + B * Vector3(sx * hw, hh * 0.5 + 0.2, sz * hd), wood, yaw, false)
	b.box(Vector3(1.0, 1.9, 0.08), p + B * Vector3(0, 1.15, hd + 0.02), wood, yaw, false)   # door
	_gable(b, p + Vector3(0, hh + 0.2, 0), yaw, hw + 0.7, hd + 0.8, 1.4 if tiled else 1.7, Mats.roof() if tiled else thatch_mat)

## A path's own hall: walled like the rival compounds, but its gates are open to those who walk that path.
## Inside: a hall, a pagoda, a meditation terrace and a proving ring only that path can use, and its disciples.
static func _path_hall(world: World, k: String) -> void:
	var ph: Dictionary = Terrain.PATH_HALLS[k]
	var b := Builder.new(world, "PathHall_" + k)
	var c: Vector2 = ph.pos
	var cp := world.at(c.x, c.y)
	var face := atan2(-c.x, -c.y)
	var B := Basis(Vector3.UP, face)
	var R := Terrain.RIVAL_R * 0.72
	for i in 24:
		var a0 := i * TAU / 24.0; var a1 := (i + 1) * TAU / 24.0
		if absf(angle_difference((a0 + a1) * 0.5, PI * 0.5 - face)) < 0.2: continue
		_wall(b, world.at(c.x + cos(a0) * R, c.y + sin(a0) * R), world.at(c.x + cos(a1) * R, c.y + sin(a1) * R), 3.6)
	var gp := Vector2(cos(PI * 0.5 - face), sin(PI * 0.5 - face)) * (R + 4.0) + c
	b.paifang(world.at(gp.x, gp.y), face, 10.0, 7.5)
	b.hall(cp + B * Vector3(0, 0, -14.0), face, 10.0, 6.5, 6.0, 2)
	b.pagoda(cp + B * Vector3(19.0, 0, -6.0), 7 if k == "righteous" else 5, 5.0)
	var fire: Color = ph.fire
	for s: float in [-1.0, 1.0]:
		b.beacon(cp + B * Vector3(s * 14.0, 0, 8.0), fire)
		var gq := gp + Vector2(cos(face), -sin(face)) * s * 7.0
		b.brazier(world.at(gq.x, gq.y) + B * Vector3(0, 0, 2.5), fire)
	for z in [-4.0, 6.0]:
		for s: float in [-1.0, 1.0]: b.lantern_post(cp + B * Vector3(s * 5.5, 0, z))
	b.commit()
	for s: float in [-1.0, 1.0]:   # banners in the path's colours
		var bp := world.at(gp.x, gp.y) + B * Vector3(s * 7.0, 0, 0)
		var pole := Builder.new(world, "Banner")
		pole.cyl(0.07, 0.09, 7.0, bp + Vector3(0, 3.5, 0), Mats.dark_wood(), 6, false)
		pole.box(Vector3(1.3, 3.4, 0.05), bp + Vector3(0.7, 5.0, 0), Mats.cloth(ph.robe, "pbanner_" + k), face, false)
		pole.box(Vector3(1.32, 0.25, 0.06), bp + Vector3(0.7, 6.6, 0), Mats.cloth(ph.trim, "pbannertrim_" + k), face, false)
		pole.commit(false)
	# the path's own grounds: rich, but only for its walkers
	var pname: String = G.PATHS[k].n
	world._array(cp + B * Vector3(-14.0, 0.0, -2.0), 5.0, 30.0, fire, "%s Meditation Terrace" % pname.replace(" Path", ""), 1, Grounds.look(k))
	world.arrays[-1].path = k
	# (the remake sets the ring on the other side of the court, well away from the terrace)
	world._train_ring(cp + B * (Vector3(15.0, 0.0, 18.0) if World.valley_remake else Vector3(-13.0, 0.0, 14.0)), 5.5, fire, "%s Proving Ring" % pname.replace(" Path", ""), 6.0, 1, 1.0, false, not World.valley_remake)
	world.train_zones[-1].path = k

const PATH_TALK := {
	righteous = ["The Hall of Radiant Virtue keeps no secrets. Only discipline.", "Every demon we put down is a village that sleeps tonight.",
		"Patience is a sword too. It simply cuts slower.", "Master Qinghe says the heavens weigh deeds, not words. I try to remember that.",
		"We light the beacons so the lost can find us, whoever they are."],
	demonic = ["Power is a debt. We simply choose who pays it.", "The lotus grows from the abyss. So do we.",
		"Do not stare at the terrace. It stares back.", "Madam Yexue tastes the qi of every visitor. Try not to taste afraid.",
		"The righteous call us monsters. They also come to us when their sects fail them."],
	beast = ["Smell that? Rain, iron and wolf. Home.", "We eat what we kill. You should try it. Raw.",
		"The Den has no walls inside. Only a pecking order.", "Old Hu once wrestled a tiger for its core. He says it was a fair fight. The tiger disagreed.",
		"Spirit stones taste like nothing. Our cores love them anyway."],
}
const PATH_MASTERS := {righteous = "Master Qinghe", demonic = "Madam Yexue", beast = "Old Hu"}

## The masters and disciples of the three path halls.
static func path_folk(world: World) -> Array:
	var out := []
	for k in Terrain.PATH_HALLS:
		var ph: Dictionary = Terrain.PATH_HALLS[k]
		var c: Vector2 = ph.pos
		var face := atan2(-c.x, -c.y)
		var B := Basis(Vector3.UP, face)
		var cp := world.at(c.x, c.y)
		var robe: Color = ph.robe; var trim: Color = ph.trim
		var mlook := {mh = {righteous = "archivist", demonic = "disciple_f", beast = "bandit"}[k], female = k == "demonic", robe = robe, trim = trim, pants = robe.darkened(0.4),
			sword = k != "beast", beard = k != "demonic", hair = Color("d8d4cc") if k == "righteous" else Color("17130f"), crown = true, robe_len = 0.9}
		var seat := cp + B * Vector3(0, 1.22, -8.5); if World.valley_remake: var q: Vector3 = Sects.PLAN[k].master; seat = Sects.spot(k, q.x, q.z, q.y)
		out.append({id = "%s_master" % k, xf = Transform3D(Basis(Vector3.UP, face + PI), seat), look = mlook, name = PATH_MASTERS[k], anim = "Idle_FoldArms"})
		var rng := RandomNumberGenerator.new(); rng.seed = hash(k)
		for j in 5:
			var p := cp + B * Vector3(rng.randf_range(-10.0, 10.0), 0.05, rng.randf_range(-4.0, 12.0))
			if World.valley_remake: var q: Vector2 = Sects.PLAN[k].folk[j]; p = Sects.spot(k, q.x, q.y, 0.08)
			else: p.y = Terrain.h(p.x, p.z) + 0.05
			var fem := rng.randf() < 0.5
			var look := {mh = "disciple_f" if fem else ["disciple_m", "disciple_m2"][j % 2], female = fem, robe = robe, trim = trim, pants = robe.darkened(0.35),
				sword = k == "righteous", saber = k == "demonic", robe_len = 0.75, mask = k == "demonic" and j % 2 == 0, hat = "band" if k == "beast" else ""}
			out.append({id = "pathdisc_%s_%d" % [k, j], xf = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), look = look,
				name = "%s Disciple %s" % [G.PATHS[k].n.replace(" Path", ""), SURNAMES[rng.randi() % SURNAMES.size()]], anim = ["Idle", "Idle_FoldArms", "Idle_Talking"][j % 3]})
	return out

static func path_talk(id: String) -> String:
	var k := id.get_slice("_", 1)
	var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + int(G.time / 30.0)
	var lines: Array = PATH_TALK[k]
	var s: String = lines[rng.randi() % lines.size()]
	if G.path == k: return s + "\n\n(They nod to you as one of their own.)"
	if G.path == "": return s + "\n\nYou walk no path yet. The master inside might change that."
	return s + "\n\n(They watch your %s qi warily.)" % G.PATHS[G.path].n.to_lower()

static func _rival(world: World, k: String, robe: Color, trim: Color) -> void:
	var b := Builder.new(world, "Rival_" + k)
	var c: Vector2 = Terrain.SECT_HOMES[k].pos
	var cp := world.at(c.x, c.y)
	var face := atan2(-c.x, -c.y)        # the gate faces the valley
	var R := Terrain.RIVAL_R * 0.72
	for i in 24:
		var a0 := i * TAU / 24.0; var a1 := (i + 1) * TAU / 24.0
		var mid := (a0 + a1) * 0.5
		if absf(angle_difference(mid, PI * 0.5 - face)) < 0.2: continue   # gate gap
		var pa := world.at(c.x + cos(a0) * R, c.y + sin(a0) * R); var pb := world.at(c.x + cos(a1) * R, c.y + sin(a1) * R)
		_wall(b, pa, pb, 3.6)
	var gp := Vector2(cos(PI * 0.5 - face), sin(PI * 0.5 - face)) * (R + 4.0) + c
	b.paifang(world.at(gp.x, gp.y), face, 10.0, 7.5)
	b.hall(cp + Basis(Vector3.UP, face) * Vector3(0, 0, -12.0), face, 9.0, 6.0, 5.5, 2)
	b.pagoda(cp + Basis(Vector3.UP, face) * Vector3(-18.0, 0, -4.0), 5, 5.0)
	if not World.valley_remake: b.platform(cp + Basis(Vector3.UP, face) * Vector3(0, 0, 8.0), face, 8.0, 8.0, 0.6, Mats.stone())   # (now the sect's own ground: Grounds)
	b.lantern_post(cp + Basis(Vector3.UP, face) * Vector3(5, 0, 18)); b.lantern_post(cp + Basis(Vector3.UP, face) * Vector3(-5, 0, 18))
	var fire := Color("ff4030") if k == "blood" else Color("ffa040")
	b.beacon(cp + Basis(Vector3.UP, face) * Vector3(12.0, 0, -2.0), fire)
	b.beacon(cp + Basis(Vector3.UP, face) * Vector3(-12.0, 0, -2.0), fire)
	for s: float in [-1.0, 1.0]:
		var gq := gp + Vector2(cos(face), -sin(face)) * s * 7.0
		b.brazier(world.at(gq.x, gq.y) + Basis(Vector3.UP, face) * Vector3(0, 0, 2.5), fire)
	b.light(cp + Vector3(0, 4.0, 0), Color("ff5a3a") if k == "blood" else Color("ffb040"), 2.6, 22.0)
	b.commit()
	# banners in the sect colours
	for s: float in [-1.0, 1.0]:
		var bp := world.at(gp.x, gp.y) + Basis(Vector3.UP, face) * Vector3(s * 7.0, 0, 0)
		var pole := Builder.new(world, "Banner")
		pole.cyl(0.07, 0.09, 7.0, bp + Vector3(0, 3.5, 0), Mats.dark_wood(), 6, false)
		pole.box(Vector3(1.3, 3.4, 0.05), bp + Vector3(0.7, 5.0, 0), Mats.cloth(robe, "banner_" + k), face, false)
		pole.box(Vector3(1.32, 0.25, 0.06), bp + Vector3(0.7, 6.6, 0), Mats.cloth(trim, "bannertrim_" + k), face, false)
		pole.commit(false)

## A point inside a rival compound, in the compound's own frame (its gate faces the valley; the pagoda stands at x -18).
static func _in_compound(k: String, local: Vector3) -> Vector2:
	var c: Vector2 = Terrain.SECT_HOMES[k].pos
	var v := Basis(Vector3.UP, atan2(-c.x, -c.y)) * local
	return c + Vector2(v.x, v.z)

## New chest sites: out at the settlements, the passes and the rival compounds, plus a few more hidden in the valley.
static func chests() -> Array:
	var out := [
		["willow", Terrain.settlements()[0].pos + Vector2(26, -12), "common"],
		["lantern", Terrain.settlements()[1].pos + Vector2(-20, 24), "common"],
		["ashen", Terrain.settlements()[2].pos + Vector2(18, 22), "common"],
		["fangroot", Terrain.settlements()[3].pos + Vector2(-25, -14), "common"],
		["misty", Terrain.settlements()[4].pos + Vector2(14, -26), "rare"],
		["pinex", Terrain.settlements()[5].pos + Vector2(-22, 10), "rare"],
		["bloodgate", _in_compound("blood", Vector3(18.0, 0, -4.0)), "treasure"],
		["fanghall", _in_compound("fang", Vector3(18.0, 0, -4.0)), "treasure"],
		["riverbank", Vector2(150, Terrain.river_z(150) + 14.0), "common"],
		["oldwell", Vector2(-147, -103) if World.valley_remake else Vector2(-150, -60), "common"],
		["wallnook", Vector2(-330, -40), "rare"],
	]
	for i in 4:
		var side := 12.0
		for d: float in [-12.0, 18.0, -18.0]: var q: Vector2 = Terrain.PASSES[i] * 470.0 + Terrain.PASSES[i].orthogonal() * side; if Terrain.road(q.x, q.y) > 0.1: side = d   # beside the road, not in it
		out.append(["pass%d" % i, Terrain.PASSES[i] * 470.0 + Terrain.PASSES[i].orthogonal() * side, "rare"])
	return out

## Foes of the outer lands: bandits in the passes, beasts between towns, the rival sects at home.
static func zones() -> Array:
	var z := []
	for i in 4:
		z.append({id = "pass%d" % i, lvr = [10, 16], pos = Terrain.PASSES[i] * 480.0, r = 22.0, kinds = ["bandit", "rogue"], max = 5, lv = 1, min = 9, elite = ["banditking"], boss = true})
	z.append({id = "bloodsect", lvr = [20, 26], pos = Terrain.SECT_HOMES.blood.pos, r = 30.0, kinds = ["riverblade", "riverblade", "blood"], max = 8, lv = 4, min = 18, elite = ["riverpatriarch"], boss = true})
	z.append({id = "fangsect", lvr = [20, 26], pos = Terrain.SECT_HOMES.fang.pos, r = 30.0, kinds = ["fang", "fang", "bandit"], max = 8, lv = 4, min = 18, elite = ["fangelder"], boss = true})
	var tw := Terrain.settlements()
	for i in tw.size():   # the wilds between neighbouring settlements
		var a: Vector2 = tw[i].pos; var bb: Vector2 = tw[(i + 1) % tw.size()].pos
		var mid := ((a + bb) * 0.5).normalized() * 700.0
		if World.valley_remake: mid = _wilds(mid)
		var near: String = sect_weights(mid)[0][0]
		var kinds := ["fox", "bandit"]
		if near == "blood": kinds = ["fox", "riverblade", "demon"]
		elif near == "fang": kinds = ["fox", "fang", "bandit"]
		z.append({id = "wild%d" % i, lvr = [14, 22], pos = mid, r = 40.0, kinds = kinds, max = 7, lv = 2, min = 9, elite = ["foxqueen"] if near == "" else (["riverpatriarch"] if near == "blood" else ["banditking"]), boss = true})
	return z

## The nearest open country to p: no foes rise among the towns, before a sect's gate, or where people sit and train.
static func _wilds(p: Vector2) -> Vector2:
	var keep := []
	for k: String in Grounds.spots: keep.append([Grounds.spots[k], 78.0])
	for t in Terrain.settlements(): keep.append([t.pos, 84.0])
	for k: String in Terrain.PATH_HALLS: keep.append([Terrain.PATH_HALLS[k].pos, 112.0])
	for k: String in ["blood", "fang"]: keep.append([Terrain.SECT_HOMES[k].pos, 100.0])
	for v in Vistas.list(): keep.append([v.pos, 78.0])
	for i in 60:
		var a := p.angle() + 0.02 * ceilf(i / 2.0) * (1.0 if i % 2 else -1.0)
		for r: float in [668.0, 650.0, 632.0, 685.0]:
			var q := Vector2.from_angle(a) * r
			if absf(q.y - Terrain.river_z(q.x)) > 58.0 and keep.all(func(k: Array) -> bool: return q.distance_to(k[0]) > k[1]): return q
	return p

## Herb patches out there: [centre, radius, herbs, count, age floor].
static func herbs() -> Array:
	return [
		[Terrain.SECT_HOMES.blood.pos + Vector2(60, 40), 30.0, ["bloodlotus", "ghostgrass", "flameorchid", "nightbloom"], 6, 2],
		[Terrain.SECT_HOMES.fang.pos + Vector2(-50, 50), 30.0, ["stoneroot", "lingzhi", "starberry", "dragonmoss"], 6, 2],
		[Terrain.settlements()[4].pos + Vector2(-40, 0), 30.0, ["ginseng", "moonpetal", "lingzhi"], 5, 1],
		[Terrain.settlements()[5].pos + Vector2(40, 10), 30.0, ["ginseng", "stoneroot", "moonpetal"], 5, 1],
		# more in the valley
		[Vector2(-60, -60), 30.0, ["ginseng", "moonpetal", "ghostgrass", "jadeleaf"], 5, 0],
		[Vector2(140, 60), 30.0, ["stoneroot", "lingzhi", "starberry", "skyreed"], 5, 0],
		[Vector2(-150, 180), 30.0, ["ghostgrass", "bloodlotus", "ginseng"], 5, 1],
		[Vector2(260, 100), 28.0, ["moonpetal", "starberry", "flameorchid"], 4, 1],
		[Vector2(-250, -120), 30.0, ["stoneroot", "lingzhi", "moonpetal"], 5, 1],
		[Vector2(150, 260), 26.0, ["flameorchid", "bloodlotus", "starberry", "frostlily", "embercap"], 5, 2],
		# and out beyond the passes, older the further you go
		[Terrain.settlements()[0].pos + Vector2(40, 30), 30.0, ["ginseng", "ghostgrass", "lingzhi"], 5, 1],
		[Terrain.settlements()[1].pos + Vector2(-40, -30), 30.0, ["moonpetal", "starberry", "stoneroot"], 5, 1],
		[Terrain.settlements()[2].pos + Vector2(30, -40), 30.0, ["bloodlotus", "ghostgrass", "flameorchid"], 5, 2],
		[Terrain.settlements()[3].pos + Vector2(-30, 40), 30.0, ["lingzhi", "flameorchid", "stoneroot"], 5, 2],
		[Vector2.from_angle(1.0) * 740.0, 30.0, ["starberry", "cloudorchid", "nightbloom", "dragonmoss"], 6, 3],
		[Vector2.from_angle(3.9) * 740.0, 30.0, ["flameorchid", "sunpeach", "embercap", "dragonmoss"], 6, 3],
		[Vector2.from_angle(2.4) * 730.0, 30.0, ["sunpeach", "nightbloom", "cloudorchid", "jadeleaf"], 5, 3],
		[Vector2.from_angle(5.5) * 730.0, 30.0, ["dragonmoss", "frostlily", "skyreed", "embercap"], 5, 3],
	]
