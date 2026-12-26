class_name InnerValley
extends RefCounted
## The inner valley's places, rebuilt in the Azure Cloud Sect's style, each with a character of its own:
## the Summit of Severed Clouds (a snowbound mountain court the Crimson Elder has taken), the tea house, the Sunken
## Shrine (the same architecture charred, broken and fed with blood). The Floating Isles are dressed in isles.gd.
## `-- valley_classic` builds the originals. Arrays, chests, people, foes and arenas stand where they always did.

const BLOOD := Color("ff3020")

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))

# ───────────── the Summit of Severed Clouds ─────────────
const SUMMIT_GATE := -1.6447      # the angle of the north gate, towards the sect
const SUMMIT_STAIR := 0.0831      # the angle of the east gate, where the Frost Pass stairway arrives

static func summit(w: World) -> void:
	var c := w.at(Terrain.SUMMIT.x, Terrain.SUMMIT.y); c.y = Terrain.SUMMIT_H
	var f := c + Vector3(0, 0.1, 0)      # the court's floor
	var b := SiteKit.new(w, "Summit"); var d := SiteKit.new(w, "SummitDetail"); d.far = 210.0
	var ember := Mats.glow(Color("d8341c"), 0.9, 1.0, false); var blood := Mats.glow(Color("d01c2c"), 1.6, 1.0, false)
	var dress := {
		SiteKit.PIECE._surface("silk"): Mats.cloth(Color("8a1218"), "summit"),
		SiteKit.PIECE._surface("lattice"): ember,                                  # someone is home
		SiteKit.PIECE._surface("wick"): Mats.glow(Color("ff6a3a"), 1.5, 1.0, false),
		Mats.plaster(): SiteKit.tone("white_plaster_rough_01", 2.5, Color("b9b4aa"), "summit", 0.8),
	}
	b.recolor = dress; d.recolor = dress
	var snow := SiteKit.snow(); var rock := SiteKit.crag_rock()
	var dark := SiteKit.tone("mossy_stone_wall", 2.4, Color("5c5a5c"), "dark")

	# the court: a round floor on a rock footing, sloping off under the snow so it can be walked onto from anywhere
	b.cyl(33.0, 33.0, 1.0, f - Vector3(0, 0.5, 0), Mats.court_floor(), 56, true)
	b.cyl(33.0, 36.2, 0.9, f - Vector3(0, 0.5, 0), snow, 56, false)
	var skirt := PackedVector3Array()   # solid right up to the floor, though the snow is drawn a little lower: nobody can step up
	for i in 56: skirt.append(f + _dir(i * TAU / 56.0) * 32.8); skirt.append(f + _dir(i * TAU / 56.0) * 36.6 - Vector3(0, 1.0, 0))
	b._hull(skirt)
	b.ring(f + Vector3(0, 0.05, 0), 28.7, 33.02, Mats.wall_stone(), 0.12, 64)
	b.ring(f + Vector3(0, 0.055, 0), 23.2, 23.7, Mats.wall_stone(), 0.12, 64)
	b.ring(f + Vector3(0, 0.05, 0), 7.2, 8.4, Mats.wall_stone(), 0.12, 48)
	var gd := _dir(SUMMIT_GATE); var sd := _dir(SUMMIT_STAIR)
	for e: Array in [[gd * 8.4, gd * 41.0, 6.0], [sd * 8.4, sd * 33.0, 5.0], [Vector3(0, 0, 8.4), Vector3(0, 0, 28.5), 7.0], [Vector3(-8.4, 0, 0), Vector3(-28.7, 0, 0), 4.0]]:
		b.lane(f + e[0] + Vector3(0, 0.035, 0), f + e[1] + Vector3(0, 0.035, 0), e[2])
	# the duelling circle: a channel of black stone, its script still burning
	b.ring(f + Vector3(0, 0.07, 0), 18.5, 21.6, dark, 0.12, 64)
	for r: float in [18.75, 21.3]: b.ring(f + Vector3(0, 0.085, 0), r, r + 0.12, blood, 0.02, 72)
	for k in 32:
		var a := k * TAU / 32.0; var o := f + _dir(a) * 20.05 + Vector3(0, 0.08, 0)
		if k % 4 == 0:   # a trigram: three strokes, whole or broken by the bits of its number
			for j in 3:
				var q := o + _dir(a) * (j - 1) * 0.62
				if (k / 4) & (1 << j): b.box(Vector3(1.9, 0.02, 0.26), q, blood, -a + PI * 0.5, false)
				else: for s: float in [-1.0, 1.0]: b.box(Vector3(0.78, 0.02, 0.26), q + _dir(a + PI * 0.5) * s * 0.56, blood, -a + PI * 0.5, false)
		else: b.box(Vector3(0.5, 0.02, 0.5), o, blood, -a + 0.785, false)

	# the ring wall, breached where the storms have torn it down, open at the two gates and before the hall
	var spans := [[SUMMIT_STAIR + 0.2, 1.10], [2.04, SUMMIT_GATE + TAU - 0.235], [SUMMIT_GATE + 0.235, SUMMIT_STAIR - 0.2]]
	var num := 0
	for sp: Array in spans:
		var n := roundi((sp[1] - sp[0]) * 31.6 / 4.9)
		for i in n:
			var p := f + _dir(lerpf(sp[0], sp[1], float(i) / n)) * 31.6; var q := f + _dir(lerpf(sp[0], sp[1], float(i + 1) / n)) * 31.6
			var yaw := atan2(-(q - p).z, (q - p).x); var torn := num % 6 == 3 or num == 13
			b.pier(p, 3.9, yaw); b.box(Vector3(0.72, 0.12, 0.72), p + Vector3(0, 4.28, 0), snow, yaw, false)
			b._panel(p, q, yaw, 3.3, torn, 40 + num, snow); num += 1
			if i == n - 1: b.pier(q, 3.9, yaw); b.box(Vector3(0.72, 0.12, 0.72), q + Vector3(0, 4.28, 0), snow, yaw, false)

	# the north gate and its lookout over the valley, watched by two stone guardians
	b.gate(f + gd * 31.6, PI * 0.5 - SUMMIT_GATE, 1.9)
	var look := PackedVector3Array(); var rim := PackedVector3Array()
	for i in 13:
		var a := SUMMIT_GATE + lerpf(-0.36, 0.36, i / 12.0); rim.append(f + _dir(a) * 41.0)
	look.append(f + _dir(SUMMIT_GATE + 0.42) * 30.0); look.append_array(PackedVector3Array(_back(rim))); look.append(f + _dir(SUMMIT_GATE - 0.42) * 30.0)
	var foot := PackedVector3Array(); for q in look: foot.append(q + (q - f) * 0.05 - Vector3(0, 9.0, 0))
	var slab := PackedVector3Array(); for q in look: slab.append(q - Vector3(0, 0.5, 0))
	b.skin([slab, look], Mats.court_floor()); b.skin([foot, slab], Mats.wall_stone()); b._hull(look + foot)
	b.rail_arc(f, 40.6, SUMMIT_GATE - 0.35, SUMMIT_GATE + 0.35)
	for s: float in [-1.0, 1.0]:
		var e := f + _dir(SUMMIT_GATE + s * 0.36)
		b.balustrade(f + _dir(SUMMIT_GATE + s * 0.35) * 40.6, f + _dir(SUMMIT_GATE + s * 0.385) * 34.0)
		guardian(b, f + _dir(SUMMIT_GATE + s * 0.235) * 36.3, PI * 0.5 - SUMMIT_GATE, 1.0, ember, snow)
		b.fire_bowl(f + _dir(SUMMIT_GATE + s * 0.21) * 28.4, BLOOD, 1.25)
	# the east gate, at the head of the Frost Pass stairway
	b.gate(f + sd * 31.8, PI * 0.5 - SUMMIT_STAIR, 1.5)
	for s: float in [-1.0, 1.0]:
		d.path_light(f + sd * 35.0 + _dir(SUMMIT_STAIR + PI * 0.5) * s * 4.4 - Vector3(0, 0.5, 0), 1.3, Color("ff8a4a"))
		b.fire_bowl(f + _dir(SUMMIT_STAIR + s * 0.2) * 28.4, BLOOD, 1.1, s > 0.0)

	# the Hall of Severed Clouds, set back into the cliff: once the sect's high retreat, now the Elder's seat
	var hs := Vector3(2.15, 1.75, 1.9); var hp := f + Vector3(0, 0, 37.6)
	b.great_hall(hp, PI, hs, 9.0, 1.35)
	kit_roof_snow(b, hp + Vector3(0, 1.44, 0), PI, hs, snow)
	for s: float in [-1.0, 1.0]:
		d.standard(hp + Vector3(s * 11.2, 1.35, -6.2), PI, 1.7)
		b.fire_bowl(f + Vector3(s * 6.4, 0, 27.6), BLOOD, 1.5)
		d.stamp("censer", hp + Vector3(s * 6.6, 1.38, -5.7), PI, Vector3.ONE * 1.25)
		# a low cloister on either hand, half buried by the drifts
		b.gallery(f + Vector3(s * 20.6, 0.1, 31.4), PI + s * 0.62, 3, 1.55, 3.62, false)
		b.beacon_tower(f + _dir(PI * 0.5 + s * 0.93) * 28.4, BLOOD, 3.2)
		b.beacon_tower(f + _dir(SUMMIT_GATE + s * 0.72) * 28.4, BLOOD, 3.2)
	# offering altar on the axis: a stepped plinth with the great three-legged censer
	b.turn(f + Vector3(0, 0, 12), [[0.0, 2.9], [0.3, 2.9], [0.3, 2.5], [0.62, 2.5]], Mats.wall_stone(), 8, Basis.IDENTITY, 1.0, PI / 8.0)
	b.turn(f + Vector3(0, 0, 12), [[0.6, 2.62], [0.76, 2.62]], Mats.court_floor(), 8, Basis.IDENTITY, 1.0, PI / 8.0)
	b.stamp("censer", f + Vector3(0, 0.74, 12), 0.0, Vector3.ONE * 1.95)
	var plinth := CylinderShape3D.new(); plinth.radius = 2.6; plinth.height = 0.76; b.shapes.append([plinth, Transform3D(Basis.IDENTITY, f + Vector3(0, 0.38, 12))])
	w._smoke(f + Vector3(0, 3.6, 12))

	# twelve cloud pillars round the court, some snapped, with the Elder's banners between them
	for k in 12:
		var a := (k + 0.5) * TAU / 12.0; var p := f + _dir(a) * 25.4
		if k == 2 or k == 3: p = f + _dir(a + (0.1 if k == 3 else -0.1)) * 25.4   # leave the hall's stair clear
		cloud_pillar(b, p, 8.2 if k % 3 else 9.6, k in [1, 5, 10], snow, 60 + k)
	for k in 8:
		var a := k * TAU / 8.0 + 0.36
		if absf(angle_difference(a, SUMMIT_GATE)) < 0.36 or absf(angle_difference(a, PI * 0.5)) < 0.5 or absf(angle_difference(a, SUMMIT_STAIR)) < 0.3: continue
		b.standard(f + _dir(a) * 29.6, atan2(-cos(a), -sin(a)), 2.5, Vector2(0.03 * (k % 3 - 1), 0.04 * (k % 2)))

	# needles of rock standing over the court, and crags breaking up the mountain's bare flanks
	for q: Array in [[-31, 40, 7.0, 27.0], [-41, 26, 5.5, 19.0], [33, 38, 6.5, 24.0], [43, 25, 5.0, 16.0], [-46, -6, 4.5, 13.0], [-44, 8, 3.4, 9.0], [-36, -26, 4.2, 11.0], [27, -34, 3.6, 9.0],
			[-58, -30, 6.0, 15.0], [-62, 14, 6.0, 17.0], [-30, -58, 6.5, 14.0], [-49, -52, 5.5, 13.0], [-2, -49, 5.0, 12.0], [13, -45, 4.2, 11.0], [-12, -47, 4.0, 10.0], [64, -16, 4.4, 12.0], [60, 14, 5.0, 14.0], [-14, -80, 5.0, 11.0]]:
		var x: float = c.x + q[0]; var z: float = c.z + q[1]; var low := minf(w.h(x, z), minf(w.h(x + q[2] * 0.6, z), minf(w.h(x - q[2] * 0.6, z), minf(w.h(x, z + q[2] * 0.6), w.h(x, z - q[2] * 0.6)))))
		b.crag(Vector3(x, low - 2.0, z), q[2], q[3] + 2.0, int(q[0]) * 31 + int(q[1]), rock, snow)
	# old pines the wind has stripped, clinging to the rim
	for q: Array in [[-37.5, 3, 1.1], [35.5, -14, 1.0], [-24, 36, 1.2], [-29, -31, 0.95], [38, 12, 1.15]]:
		d.stamp("pine", w.at(c.x + q[0], c.z + q[1], -0.2), q[0], Vector3.ONE * q[2])
	b.commit(); d.commit()

static func _back(a: PackedVector3Array) -> Array:
	var o := Array(a); o.reverse(); return o

## A temple guardian in stone: robed and armoured, both hands on a grounded greatsword. 8.6 m on its plinth, facing local +z.
static func guardian(b: SiteKit, p: Vector3, yaw: float, k: float, eyes: Material, cap: Material) -> void:
	var B := Basis(Vector3.UP, yaw); var st := Mats.wall_stone(); var pale := SiteKit.tone("mossy_stone_wall", 2.6, Color(1.2, 1.16, 1.08), "statue", 0.75); var gold := SiteKit.PIECE._surface("bronze")
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * (Vector3(x, y, z) * k)
	for q: Array in [[0.35, 4.6, 0.7], [0.95, 4.0, 0.5], [1.3, 4.3, 0.2]]: b.box(Vector3(q[1], q[2], q[1] * 0.92) * k, L.call(0, q[0], 0), st if q[0] != 1.3 else Mats.court_floor(), yaw, q[0] < 1.0)
	var body := func(prof: Array, mat: Material, n := 12) -> void:   # [height, half width, half depth, lean forward]
		var rings := []
		for q: Array in prof:
			var r := PackedVector3Array()
			for i in n: var a := (i + 0.5) * TAU / n; r.append(L.call(cos(a) * q[1], q[0], sin(a) * q[2] + (q[3] if q.size() > 3 else 0.0)))
			rings.append(r)
		b.skin(rings, mat)
	body.call([[1.4, 1.5, 1.15], [1.7, 1.42, 1.08], [3.2, 1.08, 0.86], [4.0, 0.98, 0.78]], pale)                       # robe
	for i in 7: b.beam(L.call(cos(i * 0.45 + 0.22) * 1.36, 1.5, sin(i * 0.45 + 0.22) * 1.04), L.call(cos(i * 0.45 + 0.22) * 0.98, 3.7, sin(i * 0.45 + 0.22) * 0.8), 0.17 * k, pale)   # its folds
	body.call([[3.55, 1.16, 0.92], [3.7, 1.2, 0.95], [4.1, 1.08, 0.86], [4.15, 1.02, 0.8]], st)                          # tassets
	body.call([[4.05, 1.08, 0.85], [4.3, 1.08, 0.85]], gold)                                                             # belt
	body.call([[4.2, 0.98, 0.78], [5.0, 1.16, 0.86], [5.7, 1.28, 0.84], [6.1, 1.0, 0.66], [6.3, 0.46, 0.46]], pale)        # chest
	body.call([[5.02, 0.52, 0.2, 0.74], [5.6, 0.44, 0.2, 0.78]], gold, 8)                                                  # heart mirror
	for s: float in [-1.0, 1.0]:
		b.lump(L.call(s * 1.36, 5.85, 0), Vector3(1.05, 0.95, 1.2) * k, 5, st)                                             # pauldrons
		b.tube([L.call(s * 1.42, 5.6, 0.05), L.call(s * 1.5, 4.7, 0.5), L.call(s * 0.75, 4.42, 1.18), L.call(s * 0.16, 4.5, 1.34)], [0.42 * k, 0.36 * k, 0.29 * k, 0.24 * k], pale, 8)
		b.beam(L.call(s * 0.17, 7.18, 0.52), L.call(s * 0.34, 7.24, 0.46), 0.1 * k, eyes)
	body.call([[6.2, 0.38, 0.4], [6.5, 0.5, 0.54, 0.04], [7.0, 0.55, 0.58, 0.03], [7.4, 0.5, 0.52]], pale, 10)             # head
	body.call([[7.05, 0.66, 0.68, -0.03], [7.2, 0.68, 0.7, -0.03], [7.34, 0.6, 0.62], [7.8, 0.36, 0.38], [8.0, 0.1, 0.1]], st, 10)   # helm
	b.beam(L.call(0, 7.9, 0), L.call(0, 8.75, -0.1), 0.2 * k, gold, 0.2 * k, 0.1)
	for s: float in [-1.0, 1.0]: b.beam(L.call(s * 0.5, 7.36, 0.2), L.call(s * 0.92, 8.2, 0.05), 0.2 * k, gold, 0.12 * k, 0.12)
	b.beam(L.call(0, 1.4, 1.42), L.call(0, 4.35, 1.42), 0.5 * k, SiteKit.PIECE._surface("iron"), 0.13 * k)                  # greatsword
	b.beam(L.call(-0.62, 4.36, 1.42), L.call(0.62, 4.36, 1.42), 0.2 * k, gold); b.beam(L.call(0, 4.3, 1.42), L.call(0, 5.1, 1.42), 0.15 * k, st); b.turn(L.call(0, 5.02, 1.42), [[0, 0.1 * k], [0.14 * k, 0.2 * k], [0.3 * k, 0.08 * k]], gold, 8)
	b.box(Vector3(2.0, 0.22, 1.2) * k, L.call(0, 6.18, -0.25), cap, yaw, false)
	var s2 := CylinderShape3D.new(); s2.radius = 1.4 * k; s2.height = 6.6 * k; b.shapes.append([s2, Transform3D(Basis.IDENTITY, L.call(0, 4.7, 0))])

## A free-standing pillar of the summit court: the sect's column in stone, under a little tiled cap.
static func cloud_pillar(b: SiteKit, p: Vector3, h: float, broken: bool, snow: Material, seed: int) -> void:
	var st := Mats.wall_stone(); var gold := SiteKit.PIECE._surface("gold"); var pale := Mats.court_floor()
	b.turn(p, [[0.0, 1.15], [0.42, 1.15], [0.42, 0.98], [0.7, 0.92]], st, 8, Basis.IDENTITY, 1.0, PI / 8.0)
	b.turn(p, [[0.68, 0.86], [0.9, 0.98], [1.12, 0.86], [1.2, 0.7]], pale, 12)
	var top := h * (0.5 if broken else 1.0)
	b.turn(p, [[1.1, 0.66], [top, 0.56]], st, 10)
	for y: float in [1.35, top * 0.5, top - 0.75]: b.turn(p, [[y, 0.7], [y + 0.16, 0.7]], gold, 10)
	if broken:
		b.lump(p + Vector3(0, top, 0), Vector3(1.05, 0.7, 1.05), seed, st, snow)
		var a := seed * 1.7; var o := p + _dir(a) * 2.1   # the fallen drum
		b.turn(o + Vector3(0, 0.55, 0), [[-1.5, 0.56], [1.3, 0.52]], st, 10, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5 - 0.06))
		b.box(Vector3(0.7, 0.1, 2.4), o + Vector3(0, 1.06, 0), snow, a, false)
	else:
		for q: Array in [[0.0, 1.35], [0.2, 1.75], [0.4, 2.15]]: b.box(Vector3(q[1], 0.2, q[1]), p + Vector3(0, top + q[0], 0), SiteKit.PIECE._surface("trim") if q[0] == 0.2 else Mats.dark_wood(), 0.0, false)
		b.turn(p + Vector3(0, top + 0.5, 0), [[0.0, 1.75], [0.12, 1.75], [0.5, 0.8], [0.95, 0.14]], SiteKit.PIECE._surface("tile"), 4, Basis.IDENTITY, 1.0, PI * 0.25)
		b.turn(p + Vector3(0, top + 0.62, 0), [[0.2, 1.16], [0.52, 0.72], [0.98, 0.08]], snow, 4, Basis.IDENTITY, 1.0, PI * 0.25)
		b.turn(p + Vector3(0, top + 1.45, 0), [[0.0, 0.16], [0.2, 0.22], [0.5, 0.04]], gold, 8)
	var s := CylinderShape3D.new(); s.radius = 0.8; s.height = top; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, top * 0.5, 0))])

## Snow lying on the kit hall's two roofs: the same slopes as tools/blender/courtyard.py roof(), a hand higher and
## thinning out raggedly towards the eaves.
static func kit_roof_snow(b: SiteKit, base: Vector3, yaw: float, size: Vector3, snow: Material) -> void:
	var X := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), base); var rng := RandomNumberGenerator.new(); rng.seed = 9
	for q: Array in [[12.32, 8.35, 4.28, 1.68, 0.5], [10.98, 6.75, 6.86, 2.18, 0.0]]:
		var a: float = q[0] * 0.5; var hd: float = q[1] * 0.5; var ridge := a - hd * 0.78; var rise: float = q[3]
		for s: float in [-1.0, 1.0]:
			var V := []; var N := 20
			for i in N + 1:
				var u := lerpf(-1.0, 1.0, float(i) / N); var end := rng.randf_range(0.62, 0.96); var row := PackedVector3Array()
				for j in 5:
					var t := lerpf(q[4], end, j / 4.0)
					row.append(X * Vector3(u * 0.97 * (ridge + (a - ridge) * t), q[2] + rise * (pow(1.0 - t, 1.85) + (0.06 + 0.36 * t) * pow(absf(u * 0.97), 5.0)) + 0.05, s * hd * t))
				V.append(row)
			sheet(b, V, snow)

## A single sheet over a grid of points, facing up.
static func sheet(b: SiteKit, rows: Array, mat: Material) -> void:
	var V := PackedVector3Array(); var N := PackedVector3Array()
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			for t: Array in [[rows[i][j], rows[i + 1][j], rows[i + 1][j + 1]], [rows[i][j], rows[i + 1][j + 1], rows[i][j + 1]]]:
				var nr: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
				if nr.length_squared() < 1e-9: continue
				nr = nr.normalized()
				if nr.y > 0.0: V.append_array([t[0], t[2], t[1]]); N.append_array([nr, nr, nr])
				else: V.append_array([t[0], t[1], t[2]]); N.append_array([-nr, -nr, -nr])
	b._push(mat, V, N)

# ───────────── the tea house ─────────────
## Two storeys on a stone terrace above the river road, open to the garden, warm light in its upper windows.
static func tea_house(w: World) -> void:
	var lo := 1e9; var hi := -1e9   # the house stands on a slope: a footing from below the lowest ground, a floor above the highest
	for ix in 5:
		for iz in 5:
			var gy := w.h(30.0 - 7.6 + ix * 3.8, 75.0 - 6.1 + iz * 3.05); lo = minf(lo, gy); hi = maxf(hi, gy)
	var t := Vector3(30, hi + 0.35, 75)
	var b := SiteKit.new(w, "TeaHouse"); var d := SiteKit.new(w, "TeaHouseDetail"); d.far = 150.0
	var wood := SiteKit.tone("wood_floor_worn", 2.0, Color(1.45, 1.2, 0.95), "tea", 0.4); var pane := Mats.glow(Color("d9984e"), 0.7, 1.0, false)
	var cream := Mats.cloth(Color(1.75, 1.2, 0.62), "tea"); var warm := {Mats.dark_wood(): SiteKit.tone("wood_floor_worn", 2.0, Color(0.74, 0.56, 0.42), "teadark", 0.45), SiteKit.PIECE._surface("silk"): cream}
	b.recolor = warm; d.recolor = warm
	var L := func(x: float, y: float, z: float) -> Vector3: return t + Vector3(x, y, z)

	# terrace: battered stone, a moulded lip, a plank floor flush with it
	var H := t.y - lo + 0.6
	b.skin([PackedVector3Array([L.call(-8.0, -H, -6.5), L.call(8.0, -H, -6.5), L.call(8.0, -H, 6.5), L.call(-8.0, -H, 6.5)]), PackedVector3Array([L.call(-7.6, -0.28, -6.1), L.call(7.6, -0.28, -6.1), L.call(7.6, -0.28, 6.1), L.call(-7.6, -0.28, 6.1)])], Mats.wall_stone())
	b.box(Vector3(15.6, 0.26, 12.6), L.call(0, -0.17, 0), Mats.stone(), 0.0, false)
	for i in 5:   # buttresses along the river side and down the flanks
		b.beam(L.call(-7.4 + i * 3.7, -H, -6.75), L.call(-7.4 + i * 3.7, -0.3, -6.18), 0.62, Mats.stone(), 0.5)
		if i < 4: for s: float in [-1.0, 1.0]: b.beam(L.call(s * 8.25, -H, -5.9 + i * 3.9), L.call(s * 7.68, -0.3, -5.9 + i * 3.9), 0.62, Mats.stone(), 0.5)
	b.box(Vector3(12.4, 0.08, 9.6), L.call(0, -0.02, 0), wood, 0.0, false)
	for i in 13: b.box(Vector3(0.035, 0.012, 9.6), L.call(-6.0 + i, 0.022, 0), b.recolor[Mats.dark_wood()], 0.0, false)
	var slab := BoxShape3D.new(); slab.size = Vector3(15.6, H, 12.6); b.shapes.append([slab, Transform3D(Basis.IDENTITY, L.call(0, -H * 0.5, 0))])
	var gs := w.h(30.0, 75.0 + 7.4)
	if t.y - gs > 0.12: b.steps(Vector3(30, gs - 0.05, 75.0 + 6.3), 0.0, 3.4, t.y - gs + 0.05, maxf(0.9, (t.y - gs) * 2.0))
	var gw := w.h(20.6, 77.0); b.steps(Vector3(22.2, gw - 0.05, 77.0), -PI * 0.5, 3.2, t.y - gw + 0.05, (t.y - gw) * 1.9)
	for e: Array in [[-7.4, -5.9, 7.4, -5.9], [7.4, -5.9, 7.4, 5.9], [-7.4, -5.9, -7.4, 0.2], [-7.4, 3.8, -7.4, 5.9], [-7.4, 5.9, -1.9, 5.9], [1.9, 5.9, 7.4, 5.9]]: b.balustrade(L.call(e[0], 0, e[1]), L.call(e[2], 0, e[3]))

	# ground floor: a post-and-beam room, walled at the back and east, open where the guests come in
	var hh := 3.5
	for x: float in [-5.4, -1.8, 1.8, 5.4]:
		for z: float in [-4.0, 4.0]: b.column(L.call(x, 0, z), hh, 0.155)
	for x: float in [-5.4, 5.4]: b.column(L.call(x, 0, 0), hh, 0.155)
	for z: float in [-4.0, 4.0]:
		b.box(Vector3(11.6, 0.34, 0.3), L.call(0, hh - 0.36, z), Mats.lacquer(), 0.0, false); b.box(Vector3(11.2, 0.12, 0.34), L.call(0, hh - 0.62, z), SiteKit.PIECE._surface("trim"), 0.0, false)
	for x: float in [-5.4, 5.4]: b.box(Vector3(0.3, 0.34, 8.6), L.call(x, hh - 0.36, 0), Mats.lacquer(), 0.0, false)
	for x: float in [-1.8, 1.8]: b.box(Vector3(0.24, 0.3, 8.2), L.call(x, hh - 0.1, 0), Mats.dark_wood(), 0.0, false)
	b.box(Vector3(11.0, 0.1, 8.2), L.call(0, hh + 0.1, 0), wood, 0.0, false)   # ceiling
	b.box(Vector3(7.0, hh - 0.6, 0.18), L.call(1.8 + 1.8, (hh - 0.6) * 0.5, -4.0) - Vector3(1.8, 0, 0), Mats.plaster())
	for x: float in [0.0, 3.6]: b.box(Vector3(3.3, 0.14, 0.26), L.call(x, 0.95, -4.0), Mats.dark_wood(), 0.0, false)
	for z: float in [-2.0, 2.0]:
		b.box(Vector3(0.16, 1.0, 3.7), L.call(5.4, 0.5, z), Mats.plaster()); b.lattice(L.call(5.4, 1.05, z), PI * 0.5, 3.4, 1.75, pane, 6, 4)
	b.rail(L.call(-5.2, 0, -4.0), L.call(-2.0, 0, -4.0)); b.rail(L.call(-5.4, 0, -3.8), L.call(-5.4, 0, -0.2)); b.rail(L.call(-5.2, 0, 4.0), L.call(-2.0, 0, 4.0)); b.rail(L.call(2.0, 0, 4.0), L.call(5.2, 0, 4.0))

	# upper floor under a second roof, its windows lit
	b.roof(L.call(0, hh + 0.35, 0), 0.0, 8.1, 6.6, 2.5, 0.55)
	b.box(Vector3(7.4, 2.7, 5.0), L.call(0, 6.25, 0), Mats.plaster(), 0.0, true)
	for x: float in [-3.7, -1.25, 1.25, 3.7]:
		for z: float in [-2.5, 2.5]: b.box(Vector3(0.24, 2.7, 0.24), L.call(x, 6.25, z), Mats.lacquer(), 0.0, false)
	for y: float in [5.4, 7.15]:
		for z: float in [-2.56, 2.56]: b.box(Vector3(7.7, 0.2, 0.2), L.call(0, y, z), Mats.dark_wood() if y < 6.0 else SiteKit.PIECE._surface("trim"), 0.0, false)
		for x: float in [-3.76, 3.76]: b.box(Vector3(0.2, 0.2, 5.3), L.call(x, y, 0), Mats.dark_wood() if y < 6.0 else SiteKit.PIECE._surface("trim"), 0.0, false)
	for z: float in [-2.55, 2.55]:
		for x: float in [-2.48, 0.0, 2.48]: b.lattice(L.call(x, 5.55, z), 0.0, 1.95, 1.45, pane, 5, 4)
	for x: float in [-3.75, 3.75]:
		for z: float in [-1.15, 1.15]: b.lattice(L.call(x, 5.55, z), PI * 0.5, 1.9, 1.45, pane, 5, 4)
	b.roof(L.call(0, 7.45, 0), 0.0, 5.6, 4.3, 2.3, 0.55)
	b.glow_at(L.call(0, 6.2, 3.4), Color("ffc070"), 3.0); b.glow_at(L.call(0, 6.2, -3.4), Color("ffc070"), 3.0)
	b.light(L.call(-1.6, 2.6, 1.0), Color("ffb468"), 2.4, 12.0); b.light(L.call(2.6, 2.6, -1.6), Color("ffb468"), 1.6, 9.0)
	for x: float in [-6.3, -2.1, 2.1, 6.3]:
		for z: float in [-5.3, 5.3]: d.lantern(L.call(x, hh + 0.42, z), 0.0, 0.9)
	for p: Vector3 in [Vector3(-3.6, 3.0, 0.4), Vector3(0, 3.0, 1.4), Vector3(3.6, 3.0, 0.4)]: d.lantern(t + p, 0.0, 0.62, Color("ff9a5c"), 0.0)

	# the keeper's counter, shelves of tea, the stove
	b.box(Vector3(3.0, 0.92, 0.6), L.call(0, 0.46, -1.35), Mats.dark_wood()); b.box(Vector3(3.2, 0.09, 0.76), L.call(0, 0.96, -1.35), wood, 0.0, false)
	for i in 4: d.box(Vector3(0.6, 0.6, 0.04), L.call(-1.08 + i * 0.72, 0.46, -1.04), SiteKit.PIECE._surface("trim"), 0.0, false)
	tea_set(d, L.call(-0.95, 1.0, -1.3)); d.turn(L.call(1.1, 1.0, -1.4), [[0, 0.12], [0.1, 0.17], [0.26, 0.17], [0.33, 0.09], [0.4, 0.11]], SiteKit.PIECE._surface("bronze"), 8)
	var glaze := [Mats.plain(Color("5a7566"), 0.4), Mats.plain(Color("8a5a38"), 0.5), Mats.plain(Color("c9bfa6"), 0.5), SiteKit.PIECE._surface("trim")]
	for row in 3:
		d.box(Vector3(3.3, 0.06, 0.34), L.call(0, 1.25 + row * 0.62, -3.72), Mats.dark_wood(), 0.0, false)
		for i in 7: var r := 0.13 + 0.025 * ((i * 5 + row) % 3); d.turn(L.call(-1.35 + i * 0.45, 1.28 + row * 0.62, -3.7), [[0, r * 0.7], [r, r], [r * 1.9, r * 0.86], [r * 2.2, r * 0.5], [r * 2.5, r * 0.55]], glaze[(i * 3 + row) % 4], 8)
	b.box(Vector3(1.9, 0.85, 1.1), L.call(4.2, 0.42, -3.2), Mats.wall_stone()); d.turn(L.call(3.8, 0.85, -3.2), [[0, 0.3], [0.14, 0.36], [0.3, 0.3], [0.36, 0.12], [0.44, 0.05]], SiteKit.PIECE._surface("iron"), 10)
	d.fire(L.call(4.55, 0.82, -3.15), 0.32, Color("ff8a3a"), 0.0); w._smoke(L.call(4.3, 9.0, -3.0)); b.box(Vector3(0.7, 2.6, 0.7), L.call(4.4, 5.6, -3.4), Mats.wall_stone(), 0.0, false); b.box(Vector3(0.95, 0.16, 0.95), L.call(4.4, 6.9, -3.4), Mats.stone(), 0.0, false)

	# guests' tables indoors and one on the terrace over the river; another under the maple
	var props := Flora.new(); props.name = "TeaProps"; w.add_child(props)
	var table: Mesh = props.meshes_of("chinese_tea_table")[0]; var stool: Mesh = props.meshes_of("chinese_stool")[0]; var top := table.get_aabb().end.y
	var patio := Vector2(22.6, 88.6); var py := -1e9
	for i in 8: var q := patio + Vector2.from_angle(i * TAU / 8.0) * 2.6; py = maxf(py, w.h(q.x, q.y))
	for p: Vector3 in [L.call(-3.6, 0, 1.3), L.call(3.6, 0, 1.4), L.call(-3.6, 0, -2.0), L.call(-0.6, 0, -5.0), Vector3(patio.x, py + 0.06, patio.y)]:
		var mi := MeshInstance3D.new(); mi.mesh = table; mi.position = p; props.add_child(mi); tea_set(d, p + Vector3(0, top, 0))
		for s: float in [-1.0, 1.0]: var si := MeshInstance3D.new(); si.mesh = stool; si.position = p + Vector3(s * 1.0, 0, 0); props.add_child(si)

	# the garden: a paved round under a red maple, rows of tea on the slope, drying racks, a lotus jar
	b.cyl(3.2, 3.9, 1.4, Vector3(patio.x, py + 0.04 - 0.7, patio.y), Mats.court_floor(), 24, true); b.ring(Vector3(patio.x, py + 0.06, patio.y), 2.75, 3.15, Mats.wall_stone(), 0.08, 24)
	props.tree("broad", w.at(18.8, 91.0, -0.2), 1.5, Color("c4452a"), 0.72); props.tree("pine", w.at(17.0, 81.5, -0.2), 0.8)
	var tea := []; var leaf := SiteKit.tone("leafy_grass", 1.3, Color(0.62, 0.74, 0.42), "tea", 0.5, 0.0); var dark_leaf := SiteKit.tone("leafy_grass", 1.3, Color(0.4, 0.52, 0.28), "teadeep", 0.5, 0.0)
	for r in 5:
		for i in 15:
			var x := 35.5 + i * 1.02 + r * 0.6; var z := 91.0 + r * 2.1 + sin(i * 0.35) * 0.9
			tea.append([w.at(x, z), Vector3(1.5, 0.95 + 0.12 * ((i * 7 + r) % 3), 1.5), i * 2.4 + r])
	Landmarks.bushes(d.root, tea)
	for k in 2:
		var rp := w.at(37.2 + k * 2.6, 86.2)
		for sx: float in [-0.9, 0.9]:
			for sz: float in [-0.45, 0.45]: d.beam(rp + Vector3(sx, -0.2, sz), rp + Vector3(sx, 1.7, sz * 0.55), 0.08, Mats.dark_wood())
		for y: float in [0.55, 1.05, 1.55]:
			d.box(Vector3(2.0, 0.05, 0.9 - y * 0.25), rp + Vector3(0, y, 0), Mats.dark_wood(), 0.0, false)
			for sx: float in [-0.48, 0.48]: d.turn(rp + Vector3(sx, y + 0.03, 0), [[0, 0.4], [0.09, 0.45], [0.05, 0.4]], cream, 12); d.turn(rp + Vector3(sx, y + 0.06, 0), [[0, 0.38], [0.04, 0.3]], dark_leaf, 10)
	for s: float in [-1.0, 1.0]:
		var jp := w.at(30.0 + s * 3.4, 83.2); b.turn(jp, [[-0.2, 0.42], [0.35, 0.62], [0.72, 0.6], [0.8, 0.68], [0.88, 0.66], [0.82, 0.54]], glaze[0], 12)
		d.turn(jp + Vector3(0, 0.8, 0), [[0, 0.56], [0.02, 0.56]], Mats.plain(Color("1e2a26"), 0.2), 12)
		for i in 4: d.turn(jp + _dir(i * 1.7) * 0.28 + Vector3(0, 0.85 + 0.05 * i, 0), [[0, 0.03], [0.03, 0.24]], leaf, 8)
		for i in 5: d.beam(jp + Vector3(0, 0.95, 0), jp + Vector3(0, 1.12, 0) + _dir(i * TAU / 5.0) * 0.17, 0.05, Mats.plain(Color("d99a9a")), 0.11, 0.4)
	for i in 12: d.turn(w.at(39.2, 70.6 + (i % 6) * 0.3, 0.16 + (i / 6) * 0.27) , [[0, 0.14], [1.2, 0.14]], Mats.dark_wood(), 7, Basis(Vector3.BACK, PI * 0.5))   # firewood by the kitchen wall
	b.stepping_stones([Vector2(9.5, 67.5), Vector2(14.5, 72.5), Vector2(19.8, 76.8)], 2.0, 3); b.stepping_stones([Vector2(30, 84.6), Vector2(27.0, 87.4), Vector2(25.4, 88.2)], 1.8, 4); b.stepping_stones([Vector2(30.4, 85.2), Vector2(35.5, 89.0), Vector2(43.0, 85.2)], 1.8, 5)
	d.cane_fence([Vector2(13.4, 75.0), Vector2(15.4, 84.0), Vector2(16.2, 93.2), Vector2(16.6, 102.0), Vector2(20.4, 109.0), Vector2(25.6, 111.4)]); d.cane_fence([Vector2(46.0, 88.0), Vector2(52.4, 90.0), Vector2(55.0, 101.0), Vector2(44.0, 107.0), Vector2(36.4, 109.6), Vector2(31.0, 111.2)])   # round the steeping garden too (Grounds)
	for q: Array in [[17.8, 74.0], [20.9, 80.0], [27.2, 85.6], [34.2, 86.6], [41.4, 87.4]]: d.path_light(w.at(q[0], q[1], -0.04), 0.95)
	# strings of lanterns from the eaves to poles in the garden
	for e: Array in [[Vector3(-7.4, hh + 0.5, 6.0), Vector2(20.2, 85.0)], [Vector3(-7.4, hh + 0.5, 6.0), Vector2(27.4, 91.6)], [Vector3(7.4, hh + 0.5, 6.0), Vector2(40.4, 88.6)]]:
		var a: Vector3 = t + e[0]; var foot := w.at(e[1].x, e[1].y); var z := foot + Vector3(0, 4.3, 0); b.turn(foot, [[-0.3, 0.1], [4.4, 0.07], [4.55, 0.12], [4.62, 0.02]], Mats.dark_wood(), 7)
		var last := a; var n := maxi(4, int(a.distance_to(z) / 1.9))
		for i in range(1, n + 1):
			var k := float(i) / n; var p := a.lerp(z, k) - Vector3(0, 3.2 * k * (1.0 - k), 0); d.beam(last, p, 0.045, Mats.dark_wood()); last = p
			if i < n: d.lantern(p + Vector3(0, 0.05, 0), i * 0.7, 0.55, Color("ffa060"), 0.4)
	# the tea banner by the road, and the signpost and fires at the crossroads
	for q: Array in [[Vector2(17.2, 71.6), -2.2, 1.75], [Vector2(26.4, 83.6), 0.0, 1.3]]:
		var p := w.at(q[0].x, q[0].y); b.standard(p, q[1], q[2]); var B := Basis(Vector3.UP, q[1])
		for s: float in [1.0, -1.0]:
			var lb := Label3D.new(); lb.text = "茶"; lb.font = load("res://assets/fonts/MaShanZheng-Regular.ttf"); lb.font_size = 96; lb.pixel_size = 0.0062 * q[2]; lb.modulate = Color("7a1c14"); lb.outline_size = 0; lb.double_sided = false; lb.shaded = true; lb.name = "Tea"
			lb.transform = Transform3D(B * Basis(Vector3.UP, 0.0 if s > 0.0 else PI), p + B * Vector3(0.0, 3.0 * q[2], (0.13 + s * 0.075) * q[2])); lb.visibility_range_end = 120.0; b.root.add_child(lb)
	var sp := w.at(6, 66); b.box(Vector3(0.9, 0.5, 0.9), sp + Vector3(0, 0.1, 0), Mats.wall_stone(), 0.3); b.turn(sp, [[0.2, 0.14], [3.1, 0.11]], Mats.lacquer(), 8)
	b.turn(sp + Vector3(0, 3.0, 0), [[0, 0.95], [0.1, 0.95], [0.42, 0.4], [0.75, 0.07]], SiteKit.PIECE._surface("tile"), 4, Basis.IDENTITY, 1.0, PI * 0.25)
	for k in 3:
		var a: float = [0.4, -0.9, 2.2][k]; var B := Basis(Vector3.UP, a); var o := sp + Vector3(0, 2.55 - k * 0.42, 0)   # boards cut to a point
		b.skin([PackedVector3Array([o + B * Vector3(-0.35, -0.15, 0.1), o + B * Vector3(1.25, -0.15, 0.1), o + B * Vector3(1.55, 0, 0.1), o + B * Vector3(1.25, 0.15, 0.1), o + B * Vector3(-0.35, 0.15, 0.1)]), PackedVector3Array([o + B * Vector3(-0.35, -0.15, 0.16), o + B * Vector3(1.25, -0.15, 0.16), o + B * Vector3(1.55, 0, 0.16), o + B * Vector3(1.25, 0.15, 0.16), o + B * Vector3(-0.35, 0.15, 0.16)])], wood)
	b.fire_bowl(w.at(9.0, 64.0)); b.fire_bowl(w.at(3.0, 68.5))
	World.bare.append([Vector2(30, 75), 9.0]); World.bare.append([patio, 3.4])
	for q: Vector2 in [Vector2(38.0, 94.5), Vector2(43.5, 95.0), Vector2(49.0, 95.5)]: World.bare.append([q, 4.4])
	b.commit(); d.commit()
	w.npc_spots.keeper = Transform3D(Basis(Vector3.UP, PI), t + Vector3(0, 0, -2.5))

static func tea_set(b: SiteKit, p: Vector3) -> void:
	var clay := Mats.plain(Color("6e3a28"), 0.5); var cup := Mats.plain(Color("d6d0be"), 0.4)
	b.box(Vector3(0.62, 0.03, 0.36), p + Vector3(0, 0.015, 0), Mats.dark_wood(), 0.0, false)
	b.turn(p + Vector3(-0.12, 0.03, 0), [[0, 0.07], [0.06, 0.11], [0.13, 0.08], [0.15, 0.03], [0.18, 0.02]], clay, 8); b.beam(p + Vector3(-0.03, 0.08, 0), p + Vector3(0.07, 0.15, 0), 0.035, clay, -1.0, 0.6)
	for i in 3: b.turn(p + Vector3(0.18 + 0.06 * (i % 2), 0.03, -0.11 + 0.11 * i), [[0, 0.025], [0.05, 0.045]], cup, 6)

# ───────────── the Sunken Shrine ─────────────
## A hall of the old sect that sank with its valley and was turned: charred timber, blood lacquer, a horned idol where the
## founders' tablets stood, and a ring of ribs around the altar that feeds it. The bowl's road leads in through a leaning gate.
const GHOST := Color("a45cff")
const HEART := Vector3(0, 0, 2)                   # the blood altar, from the shrine's centre
const TEMPLE := Vector3(8.0, 0, -15.0); const TEMPLE_YAW := -0.44   # the hall, facing the altar

static func demon_dress() -> Dictionary:
	var surf := SiteKit.PIECE._surface
	var paving := SiteKit.tone("monastery_stone_floor", 3.0, Color(0.86, 0.76, 0.82), "demon", 0.8, 0.0)
	return {
		surf.call("tile"): SiteKit.tone("grey_roof_tiles", 2.2, Color(0.74, 0.56, 0.64), "demon", 0.6, 0.0),
		Mats.dark_wood(): SiteKit.tone("wood_floor_worn", 2.0, Color(0.72, 0.56, 0.52), "demon", 0.6, 0.0),
		Mats.lacquer(): SiteKit.tone("lacquered_cherry_wood", 1.5, Color(1.25, 0.26, 0.2), "demon", 0.7, 0.0),
		surf.call("trim"): SiteKit.tone("wood_floor_worn", 1.75, Color(0.9, 0.36, 0.56), "demon", 0.6, 0.0),
		surf.call("gold"): SiteKit.tone("monastery_stone_floor", 0.65, Color(1.25, 0.78, 0.42), "demon", 0.6, 0.0),
		surf.call("bronze"): SiteKit.tone("monastery_stone_floor", 0.85, Color(0.92, 0.64, 0.5), "demon", 0.6, 0.0),
		Mats.plaster(): SiteKit.tone("white_plaster_rough_01", 2.5, Color(0.86, 0.72, 0.68), "demon", 0.95, 0.0),
		Mats.court_floor(): paving, Mats.stone(): paving,
		Mats.wall_stone(): SiteKit.tone("mossy_stone_wall", 2.6, Color(0.9, 0.78, 0.86), "demon", 0.8, 0.0),
		surf.call("silk"): Mats.cloth(Color(0.85, 0.1, 0.13), "demon"),
		surf.call("bark"): SiteKit.tone("wood_floor_worn", 1.5, Color(0.55, 0.47, 0.5), "demonbark", 0.6, 0.0),
		surf.call("paper"): Mats.glow(Color("b01824"), 0.9, 1.0, false),
		surf.call("wick"): Mats.glow(Color("b98aff"), 1.3, 1.0, false),
		surf.call("lattice"): Mats.glow(Color("a81820"), 0.8, 1.0, false),
		SiteKit.tone("mossy_stone_wall", 2.6, Color(1.2, 1.16, 1.08), "statue", 0.75): SiteKit.tone("mossy_stone_wall", 2.6, Color(1.2, 1.05, 1.12), "demonstatue", 0.8, 0.0),
	}

static func shrine(w: World) -> void:
	var c := w.at(Terrain.SHRINE.x, Terrain.SHRINE.y); c.y = Terrain.SHRINE_H; var o := c + HEART
	var b := SiteKit.new(w, "Shrine"); var d := SiteKit.new(w, "ShrineDetail"); d.far = 150.0
	b.recolor = demon_dress(); d.recolor = b.recolor
	var red := Mats.glow(Color("d8182a"), 1.5, 1.0, false); var gore := Mats.glow(Color("4c060b"), 0.4, 1.0, false); var bone := SiteKit.tone("white_plaster_rough_01", 1.6, Color(0.86, 0.72, 0.68), "bone", 0.85, 0.0)
	var void_ := Mats.plain(Color("0c0708"), 1.0); var iron := SiteKit.PIECE._surface("iron"); var stone := Mats.wall_stone(); var floor_ := Mats.court_floor()
	var road := Vector3(-33, 0, -25).normalized(); var ry := atan2(road.x, road.z)

	# the altar court: cracked paving, a channel of blood, eight ribs of something that died here
	b.cyl(11.4, 12.9, 0.5, o - Vector3(0, 0.15, 0), floor_, 32, true)
	b.ring(o + Vector3(0, 0.13, 0), 10.5, 11.42, stone, 0.1, 40); b.ring(o + Vector3(0, 0.125, 0), 8.35, 8.6, stone, 0.1, 40); b.ring(o + Vector3(0, 0.125, 0), 9.6, 9.85, stone, 0.1, 40); b.ring(o + Vector3(0, 0.115, 0), 8.6, 9.6, gore, 0.02, 40)
	for q: Array in [[0.0, 3.5, 0.3], [0.3, 2.9, 0.34], [0.64, 2.3, 0.4]]:
		b.turn(o + Vector3(0, 0.1 + q[0], 0), [[0, q[1]], [q[2] - 0.08, q[1]], [q[2] - 0.08, q[1] + 0.12], [q[2], q[1] + 0.12]], stone if q[0] != 0.3 else floor_, 8, Basis.IDENTITY, 1.0, PI / 8.0)
	var al := CylinderShape3D.new(); al.radius = 2.7; al.height = 1.2; b.shapes.append([al, Transform3D(Basis.IDENTITY, o + Vector3(0, 0.6, 0))])
	for k in 2:   # a black lotus, open round the heart
		for i in 9:
			var a := (i + k * 0.5) * TAU / 9.0; var e := _dir(a); var r := 1.0 if k else 1.45; var up := 1.25 if k else 0.6
			b.tube([o + e * 0.35 + Vector3(0, 1.1, 0), o + e * r * 0.8 + Vector3(0, 1.22, 0), o + e * r * 1.2 + Vector3(0, 1.3 + up * 0.5, 0), o + e * r * 1.05 + Vector3(0, 1.3 + up, 0)], [0.16, 0.36, 0.25, 0.01], b.recolor[Mats.lacquer()] if k else b.recolor[SiteKit.PIECE._surface("trim")], 5)
	b.sphere(0.52, o + Vector3(0, 2.95, 0), Mats.glow(Color("ff2a3a"), 4.0, 1.0, false)); b.lamp(o + Vector3(0, 4.3, 0), Color("ff3a34"), 4.2, 21.0, 0.7); b.glow_at(o + Vector3(0, 3, 0), Color("ff3030"), 2.4)
	for i in 4:   # claws closing on it
		var e := _dir(i * TAU / 4.0 + 0.785); b.tube([o + e * 2.0 + Vector3(0, 1.0, 0), o + e * 2.35 + Vector3(0, 2.2, 0), o + e * 1.75 + Vector3(0, 3.6, 0), o + e * 0.7 + Vector3(0, 4.0, 0)], [0.3, 0.26, 0.17, 0.01], bone, 7)
	var tips := []
	for i in 8:
		var a := i * TAU / 8.0 + 0.36; var e := _dir(a); var h := 8.6 - 1.3 * (i % 3)
		if absf(angle_difference(a, atan2(road.z, road.x))) < 0.3 or absf(angle_difference(a, atan2(-17.0, 8.0))) < 0.3: continue
		b.tube([o + e * 11.9 - Vector3(0, 0.8, 0), o + e * 12.5 + Vector3(0, h * 0.3, 0), o + e * 11.6 + Vector3(0, h * 0.62, 0), o + e * 9.4 + Vector3(0, h * 0.9, 0), o + e * 6.6 + Vector3(0, h, 0)], [0.62, 0.54, 0.44, 0.28, 0.02], bone, 8)
		for j in 3: b.lump(o + e * (12.0 + j * 0.5) + _dir(a + 1.57) * (j - 1) * 0.9 + Vector3(0, 0.1, 0), Vector3(1.2, 0.8, 1.0), i * 9 + j, stone, null, 7, false)
		var cs := CylinderShape3D.new(); cs.radius = 0.6; cs.height = 5.0; b.shapes.append([cs, Transform3D(Basis.IDENTITY, o + e * 12.1 + Vector3(0, 2.3, 0))]); tips.append(o + e * 7.6 + Vector3(0, h * 0.965, 0))
	for i in tips.size(): if i % 2 == 0: d.chain(tips[i], o + Vector3(0, 3.5, 0), 0.7, iron, 0.46, 0.08)
	for i in 9: b.crack(o + _dir(i * 0.7 + 0.2) * 12.9 + Vector3(0, 0.05, 0), i * 0.7 + 0.2, 6.5 + 2.5 * (i % 3), 0.34, 300 + i, red)
	for i in 14: var a := i * 2.4; d.skull(o + _dir(a) * (3.1 + 0.5 * (i % 3)) + Vector3(0, 0.12, 0), 0.62 + 0.12 * (i % 3), PI * 0.5 - a + 0.4 * (i % 2), bone, void_)
	for i in 10: var a := i * TAU / 10.0 + 0.2; d.turn(o + _dir(a) * 2.62 + Vector3(0, 0.74, 0), [[0, 0.09], [0.24 + 0.08 * (i % 3), 0.07]], bone, 6); d.fire(o + _dir(a) * 2.62 + Vector3(0, 0.98 + 0.08 * (i % 3), 0), 0.26, Color("ff4a3a"), 0.0)

	# the leaning gate where the road comes down, horned, with a mask over the way in
	var g := c + road * 27.5 - Vector3(0, 0.35, 0); var gb := Basis(Vector3.UP, ry) * Basis.from_euler(Vector3(0.03, 0, -0.055))
	b.stamp("gate", g, ry, Vector3.ONE * 1.95, true, Vector2(0.03, -0.055), [], true)
	for s: float in [-1.0, 1.0]:
		b.tube([g + gb * Vector3(s * 5.0, 8.9, 0), g + gb * Vector3(s * 7.4, 9.6, 0.2), g + gb * Vector3(s * 8.4, 11.4, 0.4), g + gb * Vector3(s * 7.3, 13.4, 0.7)], [0.62, 0.5, 0.3, 0.01], bone, 8)
		d.lantern(g + gb * Vector3(s * 4.55, 8.1, 2.0), ry, 1.5, Color("ff4048")); b.standard(g + gb * Vector3(s * 7.0, 0.3, 0.4), ry, 1.7, Vector2(0.05 * s, 0.09 * s))
		d.chain(g + gb * Vector3(s * 4.4, 6.6, 0.6), g + gb * Vector3(s * 0.9, 6.0, 0.9), 0.9, iron)
		b.beam(g + gb * Vector3(s * 0.28, 6.72, 1.12), g + gb * Vector3(s * 0.78, 6.98, 1.0), 0.24, red, 0.12)
		b.tube([g + gb * Vector3(s * 0.75, 7.4, 0.8), g + gb * Vector3(s * 1.5, 8.0, 0.9), g + gb * Vector3(s * 1.35, 8.9, 1.2)], [0.26, 0.18, 0.01], bone, 6)
		b.tube([g + gb * Vector3(s * 0.42, 5.9, 1.1), g + gb * Vector3(s * 0.52, 5.5, 1.35), g + gb * Vector3(s * 0.44, 6.2, 1.55)], [0.13, 0.1, 0.01], bone, 5)
	b.lump(g + gb * Vector3(0, 6.6, 0.7), Vector3(2.1, 2.3, 1.0), 4, Mats.lacquer(), null, 9); b.beam(g + gb * Vector3(-0.95, 7.12, 1.05), g + gb * Vector3(0.95, 7.12, 1.05), 0.3, SiteKit.PIECE._surface("gold")); b.beam(g + gb * Vector3(-0.6, 5.9, 1.12), g + gb * Vector3(0.6, 5.9, 1.12), 0.34, void_)
	# the way down to the altar, its stones heaved apart, ghost lamps leaning on either hand
	var way := [Vector2(c.x, c.z) + Vector2(road.x, road.z) * 34.0, Vector2(c.x, c.z) + Vector2(road.x, road.z) * 13.0]
	b.stepping_stones(way, 2.6, 21, floor_); var side := Vector3(-road.z, 0, road.x)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var p := c + road * (22.6 - i * 4.4) + side * s * 3.0
			d.stamp("path_light", p - Vector3(0, 0.1, 0), i * 0.8, Vector3.ONE * 1.45, true, Vector2(0.09 * s, 0.07 * (i - 1))); d.glow_at(p + Vector3(0, 2.2, 0), GHOST, 1.0)
	d.light(c + road * 18.0 + Vector3(0, 2.4, 0), GHOST, 0.98, 10.0)

	_temple(w, b, d, c + TEMPLE, red, bone, void_)
	# ghost fires round the court
	for q: Array in [[Vector3(15.5, 0, 6.0), 1.2], [Vector3(-6.0, 0, 16.8), 1.2], [Vector3(-15.6, 0, 3.4), 1.2]]: b.fire_bowl(c + q[0], GHOST, q[1])
	# what is left of the precinct wall
	var n := 0
	for sp: Array in [[1.32, 3.42], [4.92, 6.98]]:
		var m := roundi((sp[1] - sp[0]) * 28.0 / 4.7)
		for i in m:
			n += 1; var a := lerpf(sp[0], sp[1], float(i) / m); var a2 := lerpf(sp[0], sp[1], float(i + 1) / m)
			if absf(angle_difference(a, 0.945)) < 0.2 or absf(angle_difference(a2, 0.945)) < 0.2: continue   # the south-east road leaves here
			var p := c + _dir(a) * 28.0; var q := c + _dir(a2) * 28.0; p.y = w.h(p.x, p.z) - 0.1; q.y = p.y
			var yaw := atan2(-(q - p).z, (q - p).x)
			b.stamp("pier", p, yaw, Vector3(1.2, 1.25, 1.2), true, Vector2(0.05 * (n % 3 - 1), 0.07 * (n % 2)))
			if n % 4 != 2: b._panel(p, q, yaw, 3.0, n % 4 != 0, n)
	# the founders' graves, and trees that never came back
	for i in 15:
		var p := c + Vector3(-20.5 + (i % 5) * 2.9 + (i / 5) * 0.8, 0, 9.0 + (i / 5) * 4.2 - (i % 5) * 0.5); p.y = w.h(p.x, p.z); var B := Basis.from_euler(Vector3(0.1 * sin(i * 2.0), 2.5 + 0.3 * sin(i * 5.0), 0.16 * sin(i * 3.1)))
		var hh := 1.25 + 0.35 * (i % 3); var f := PackedVector3Array(); var k := PackedVector3Array()
		for v: Vector2 in [Vector2(-0.45, -0.3), Vector2(0.45, -0.3), Vector2(0.45, hh * 0.82), Vector2(0.24, hh), Vector2(-0.24, hh), Vector2(-0.45, hh * 0.82)]: f.append(p + B * Vector3(v.x, v.y, 0.12)); k.append(p + B * Vector3(v.x, v.y, -0.12))
		if i == 7: continue
		d.skin([k, f], floor_); d.box(Vector3(1.3, 0.2, 0.8), p + Vector3(0, 0.05, 0), floor_, 2.5, false)
		if i % 3 == 0: for j in 3: d.beam(p + B * Vector3(0.0, hh * (0.72 - j * 0.2), 0.13), p + B * Vector3(0.0, hh * (0.6 - j * 0.2), 0.13), 0.22 - 0.05 * (j % 2), red, 0.03)
		if i % 4 == 1: d.turn(p + B * Vector3(0.0, 0.12, 0.6), [[0, 0.06], [0.2, 0.05]], bone, 6); d.fire(p + B * Vector3(0, 0.32, 0.6), 0.22, GHOST, 0.0)
	for q: Array in [[-24.5, 6, 1.5], [-10, 24.5, 1.7], [12.5, 23.5, 1.3], [24.5, 8.5, 1.6], [25, -9, 1.35], [19.5, 17.5, 1.15], [-23, -4.5, 1.2]]:
		var p := w.at(c.x + q[0], c.z + q[1], -0.15); d.stamp("pine", p, q[0], Vector3(q[2], q[2] * 0.9, q[2]))
		for j in 3: d.beam(p + Vector3(0.12 * q[2], (3.2 + j * 0.9) * q[2], 0.1) + _dir(j * 2.1) * 0.4, p + Vector3(0.12 * q[2], (3.2 + j * 0.9) * q[2] - 1.5, 0.1) + _dir(j * 2.1) * 0.55, 0.17, SiteKit.PIECE._surface("silk"), 0.03, 0.5)
	World.blight = Vector3(c.x, c.z, 46.0); w.atmo.terrain_mat.set_shader_parameter("blight", World.blight)
	World.bare.append([Vector2(194.0, 125.3), 6.3]); World.bare.append([Vector2(o.x, o.z), 12.6]); World.bare.append([Vector2(c.x + TEMPLE.x, c.z + TEMPLE.z), 12.5])
	for t: float in [16.0, 20.0, 24.0, 28.0]: World.bare.append([Vector2(c.x, c.z) + Vector2(road.x, road.z) * t, 3.2])
	b.commit(); d.commit()

	# demonic miasma, and the sigil turning under the altar
	var fv := FogVolume.new(); fv.size = Vector3(70, 14, 70); fv.position = c + Vector3(0, 4, 0)
	var fm := FogMaterial.new(); fm.density = 0.045; fm.albedo = Color("6a1a24"); fm.emission = Color("24040a"); fm.height_falloff = 0.25; fm.edge_fade = 0.4
	fv.material = fm; w.add_child(fv)
	var sig := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(16.6, 16.6); sig.mesh = pl
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/array.gdshader"); sm.set_shader_parameter("glow_col", Color("ff2a3a")); sm.set_shader_parameter("active", 0.6)
	sm.set_shader_parameter("stone_d", load("res://assets/textures/monastery_stone_floor/monastery_stone_floor_diff.jpg"))
	sig.material_override = sm; sig.position = o + Vector3(0, 0.14, 0); w.add_child(sig)

## The hall itself: open at the front, half its roof fallen in, the idol against the back wall.
static func _temple(w: World, b: SiteKit, d: SiteKit, p: Vector3, red: Material, bone: Material, void_: Material) -> void:
	var yaw := TEMPLE_YAW; var B := Basis(Vector3.UP, yaw); var fl := 0.95; var h := 5.7
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	var stone := Mats.wall_stone(); var wood := Mats.dark_wood(); var gold := SiteKit.PIECE._surface("gold")
	b.platform(p, yaw, 10.8, 7.0, fl + 0.6); b.steps(L.call(0, 0, 7.0), yaw, 7.0, fl, 2.3)
	b.box(Vector3(19.4, 0.1, 11.6), L.call(0, fl + 0.065, 0), wood, yaw, false)
	for s: float in [-1.0, 1.0]:
		b.balustrade(L.call(s * 3.9, fl, 6.7), L.call(s * (10.5 if s < 0.0 else 7.0), fl, 6.7)); b.balustrade(L.call(s * 10.5, fl, 6.7 if s < 0.0 else 1.0), L.call(s * 10.5, fl, -6.7))
		guardian(b, L.call(s * 7.6, -0.75, 10.4), yaw + s * 0.12, 0.72, red, stone)
		b.fire_bowl(L.call(s * 4.6, 0, 9.4), GHOST, 1.35, s > 0.0)
	# columns: the right front corner came down with the roof
	for i in 6:
		var x := -9.0 + i * 3.6
		for z: float in [-5.0, 5.0]:
			var down := z > 0.0 and i >= 4
			b.column(L.call(x, fl, z), h * (0.42 if i == 5 else 0.62) if down else h, 0.27, true, true, down)
	for x: float in [-9.0, 9.0]: b.column(L.call(x, fl, 0), h if x < 0.0 else h * 0.8, 0.27, true, true, x > 0.0)
	b.box(Vector3(18.6, 0.5, 0.4), L.call(0, fl + h + 0.05, -5.0), wood, yaw, false); b.box(Vector3(18.2, 0.2, 0.46), L.call(0, fl + h - 0.32, -5.0), SiteKit.PIECE._surface("trim"), yaw, false)
	b.box(Vector3(11.4, 0.5, 0.4), L.call(-3.5, fl + h + 0.05, 5.0), wood, yaw, false); b.box(Vector3(11.0, 0.2, 0.46), L.call(-3.6, fl + h - 0.32, 5.0), SiteKit.PIECE._surface("trim"), yaw, false); b.box(Vector3(0.4, 0.5, 10.4), L.call(-9.0, fl + h + 0.05, 0), wood, yaw, false)
	b.beam(L.call(2.0, fl + h + 0.1, 5.0), L.call(6.4, fl + 2.6, 5.7), 0.42, wood); b.beam(L.call(9.0, fl + h, -4.6), L.call(8.7, fl + 1.1, 3.2), 0.4, wood)   # broken lintels
	for i in 2: b.box(Vector3(0.3, 0.42, 10.0), L.call(-5.4 + i * 3.6, fl + h + 0.1, 0), wood, yaw, false)
	# walls: whole at the back and left, breached on the right
	for i in 5: b._panel(L.call(-9.0 + i * 3.6, fl, -5.1), L.call(-5.4 + i * 3.6, fl, -5.1), yaw, h - 0.5, i == 4, 700 + i)
	for i in 2: b._panel(L.call(-9.1, fl, -5.0 + i * 5.0), L.call(-9.1, fl, 0.0 + i * 5.0), yaw - PI * 0.5, h - 0.5, false, 710 + i)
	b._panel(L.call(9.1, fl, -5.0), L.call(9.1, fl, 0.0), yaw - PI * 0.5, h - 1.2, true, 720)
	for z: float in [-2.5, 2.5]: b.lattice(L.call(-9.42, fl + 1.5, z), yaw + PI * 0.5, 2.6, 2.2, SiteKit.PIECE._surface("lattice"), 6, 5)
	# the roof, and the piece of it that lies on the steps
	var noise := FastNoiseLite.new(); noise.seed = 5; noise.frequency = 1.6
	b.ruined_roof(L.call(0, fl + h + 0.55, 0), yaw, 23.6, 15.6, 3.7, func(x: float, z: float) -> bool: return (x - 0.18) * 1.25 + (z + 0.25) * 0.75 + noise.get_noise_2d(x, z) * 0.55 > 0.42 or Vector2(x + 0.45, z + 0.62).length() < 0.17)
	for q: Array in [[L.call(8.4, 1.5, 6.0), 0.5, 0.42, 4.6, 3.2], [L.call(11.4, 0.5, 2.6), 1.2, -0.5, 3.2, 2.4]]:
		var R := Basis(Vector3.UP, yaw + q[1]) * Basis.from_euler(Vector3(q[2], 0, 0.2)); var lo := PackedVector3Array(); var hi := PackedVector3Array()
		for v: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.1, -0.42), Vector2(0.52, -0.5), Vector2(0.44, 0.08), Vector2(0.5, 0.5), Vector2(-0.12, 0.38), Vector2(-0.46, 0.52)]: lo.append(q[0] + R * Vector3(v.x * q[3], -0.1, v.y * q[4])); hi.append(q[0] + R * Vector3(v.x * q[3], 0.1, v.y * q[4]))
		b.skin([lo, hi], SiteKit.PIECE._surface("tile"))
		for i in 5: b.beam(q[0] + R * Vector3((i - 2) * 0.2 * q[3], 0.13, -0.42 * q[4]), q[0] + R * Vector3((i - 2) * 0.2 * q[3], 0.13, 0.42 * q[4]), 0.17, SiteKit.PIECE._surface("tile"))
		for i in 3: b.beam(q[0] + R * Vector3((i - 1) * 0.3 * q[3], -0.2, -0.5 * q[4]), q[0] + R * Vector3((i - 1) * 0.3 * q[3], -0.2, 0.72 * q[4]), 0.18, wood)
		var bx := BoxShape3D.new(); bx.size = Vector3(q[3] * 0.9, 0.3, q[4] * 0.9); b.shapes.append([bx, Transform3D(R, q[0])])
	for i in 12: d.lump(L.call(6.0 + 0.62 * (i % 7), fl + 0.12 if i < 7 else 0.1, 2.0 + 1.1 * (i / 3)), Vector3(0.9, 0.55, 0.8), 800 + i, stone if i % 2 else SiteKit.PIECE._surface("tile"))
	# the idol, its candles, and long banners down the columns before it
	idol(b, L.call(0, fl, -2.9), yaw, 0.92, red, bone, void_)
	b.lamp(L.call(-1.2, fl + 2.6, 2.2), Color("ff4630"), 3.4, 13.0); b.lamp(L.call(0, fl + 6.0, -4.2), Color("ff2030"), 2.2, 9.0); b.lamp(L.call(-6.4, fl + 2.6, 1.5), GHOST, 1.6, 9.0)
	for i in 16: var x := -2.9 + 0.39 * i; var z := 0.35 + 0.35 * sin(i * 2.3); d.turn(L.call(x, fl + 0.05, z), [[0, 0.08], [0.18 + 0.1 * (i % 4), 0.06]], bone, 6); d.fire(L.call(x, fl + 0.2 + 0.1 * (i % 4), z), 0.24, Color("ff4030"), 0.0)
	for i in 9: d.skull(L.call(-2.4 + 0.6 * i, fl + 0.06, 1.0 + 0.2 * (i % 2)), 0.6, yaw + 0.3 * sin(i * 3.0), bone, void_)
	for x: float in [-5.4, -1.8, 1.8]:
		var a: Vector3 = L.call(x, fl + h - 0.45, 5.42); d.box(Vector3(1.2, 0.1, 0.1), a, wood, yaw, false)
		var rows := []
		for j in 7: var row := PackedVector3Array(); for i in 5: row.append(a + B * Vector3(-0.5 + 0.25 * i, -0.62 * j - (0.5 * absf(sin(i * 2.7 + x)) if j == 6 else 0.0), 0.05 * sin(j * 1.4 + i))) ; rows.append(row)
		InnerValley.sheet(d, rows, SiteKit.PIECE._surface("silk"))
	for s: float in [-1.0, 1.0]: d.stamp("censer", L.call(s * 4.4, fl + 0.05, -0.4), yaw, Vector3.ONE * 1.3); d.chain(L.call(s * 5.4, fl + h - 0.2, -4.6), L.call(s * 2.6, fl + 5.0, -3.6), 0.8, SiteKit.PIECE._surface("iron"))
	for i in 7:   # roots working up through the floor
		var a := i * 0.9 + 2.0; var q: Vector3 = L.call(-9.6 + 0.5 * i, -0.3, 7.4 - 0.2 * i) if i < 3 else L.call(-10.9, -0.3, 6.0 - (i - 3) * 2.6)
		b.tube([q, q + B * Vector3(0.4, 1.0, -0.5), q + B * Vector3(1.0, 1.55, -1.5 + 0.4 * sin(a)), q + B * Vector3(1.7, 1.2, -2.6), q + B * Vector3(2.2, 1.0, -3.4 + sin(a))], [0.3, 0.26, 0.2, 0.13, 0.02], SiteKit.PIECE._surface("bark"), 6)

## The horned idol: seated on a lotus, six-armed, a burning ring at its back. 7 m at k = 1, facing local +z.
static func idol(b: SiteKit, p: Vector3, yaw: float, k: float, red: Material, bone: Material, void_: Material) -> void:
	var B := Basis(Vector3.UP, yaw); var m := SiteKit.tone("monastery_stone_floor", 1.1, Color(1.36, 0.98, 0.9), "idol", 0.75, 0.0); var gold := SiteKit.PIECE._surface("gold"); var iron := SiteKit.PIECE._surface("iron")
	var L := func(x: float, y: float, z: float) -> Vector3: return p + B * (Vector3(x, y, z) * k)
	var body := func(prof: Array, mat: Material, n := 12) -> void:
		var rings := []
		for q: Array in prof:
			var r := PackedVector3Array()
			for i in n: var a := (i + 0.5) * TAU / n; r.append(L.call(cos(a) * q[1], q[0], sin(a) * q[2] + (q[3] if q.size() > 3 else 0.0)))
			rings.append(r)
		b.skin(rings, mat)
	b.turn(p, [[0, 2.7 * k], [0.3 * k, 2.7 * k], [0.3 * k, 2.3 * k], [0.75 * k, 2.2 * k]], Mats.wall_stone(), 8, B, 0.86, PI / 8.0)
	for i in 14: var a := i * TAU / 14.0; b.tube([L.call(cos(a) * 1.5, 0.75, sin(a) * 1.3), L.call(cos(a) * 2.2, 0.85, sin(a) * 1.9), L.call(cos(a) * 2.45, 1.35, sin(a) * 2.1)], [0.3 * k, 0.4 * k, 0.01], Mats.lacquer(), 5)
	body.call([[0.8, 1.7, 1.5], [1.2, 1.75, 1.5], [1.3, 1.4, 1.2]], gold)
	for s: float in [-1.0, 1.0]: b.tube([L.call(s * 0.4, 1.6, 0.1), L.call(s * 1.7, 1.75, 0.6), L.call(s * 1.55, 1.6, 1.25), L.call(-s * 0.3, 1.5, 1.5)], [0.62 * k, 0.66 * k, 0.5 * k, 0.28 * k], m, 9)
	body.call([[1.3, 1.1, 0.85], [2.2, 1.02, 0.82, 0.05], [3.0, 1.12, 0.8], [3.7, 1.42, 0.82], [4.05, 1.15, 0.7], [4.25, 0.5, 0.45]], m)
	body.call([[1.75, 1.14, 0.92], [2.0, 1.12, 0.92]], gold); body.call([[3.72, 1.22, 0.95], [3.9, 1.0, 0.9]], gold)
	for i in 5: b.skull(L.call(-0.8 + 0.4 * i, 3.02 - 0.12 * (2 - absi(i - 2)), 0.78), 0.36 * k, yaw, bone, void_)
	body.call([[4.15, 0.4, 0.42], [4.45, 0.62, 0.66, 0.08], [4.95, 0.72, 0.7, 0.05], [5.4, 0.62, 0.62], [5.7, 0.3, 0.32]], m, 10)
	b.beam(L.call(-0.62, 5.12, 0.62), L.call(0, 4.98, 0.8), 0.17 * k, m); b.beam(L.call(0.62, 5.12, 0.62), L.call(0, 4.98, 0.8), 0.17 * k, m)
	b.beam(L.call(-0.42, 4.5, 0.7), L.call(0.42, 4.5, 0.7), 0.18 * k, void_, 0.2 * k); b.beam(L.call(0, 5.2, 0.64), L.call(0, 5.5, 0.56), 0.14 * k, red)
	for s: float in [-1.0, 1.0]:
		b.beam(L.call(s * 0.16, 4.84, 0.74), L.call(s * 0.46, 4.94, 0.64), 0.15 * k, red)
		b.tube([L.call(s * 0.3, 4.48, 0.72), L.call(s * 0.4, 4.4, 0.86), L.call(s * 0.36, 4.86, 0.92)], [0.09 * k, 0.08 * k, 0.005], bone, 5)
		b.tube([L.call(s * 0.42, 5.4, 0.1), L.call(s * 1.15, 5.75, 0.1), L.call(s * 1.5, 6.5, 0.2), L.call(s * 1.1, 7.35, 0.45)], [0.27 * k, 0.24 * k, 0.15 * k, 0.01], bone, 8)
		for q: Array in [[Vector3(2.1, 2.9, 0.5), Vector3(0.75, 2.35, 1.35)], [Vector3(2.75, 3.75, 0.0), Vector3(3.0, 5.1, 0.55)], [Vector3(2.6, 3.0, -0.1), Vector3(3.35, 2.35, 0.75)]]:
			b.tube([L.call(s * 1.2, 3.75, 0), L.call(s * q[0].x, q[0].y, q[0].z), L.call(s * q[1].x, q[1].y, q[1].z)], [0.42 * k, 0.33 * k, 0.2 * k], m, 8)
			var wr: Vector3 = (q[0] as Vector3).lerp(q[1], 0.82); b.lump(L.call(s * wr.x, wr.y, wr.z), Vector3.ONE * 0.62 * k, 3, gold); b.lump(L.call(s * q[1].x, q[1].y, q[1].z), Vector3.ONE * 0.5 * k, 6, m)
	b.skull(L.call(0, 2.25, 1.45), 0.75 * k, yaw, bone, red)
	b.beam(L.call(3.0, 4.6, 0.6), L.call(3.0, 7.2, 0.75), 0.34 * k, iron, 0.09 * k, 0.25); b.beam(L.call(2.65, 5.25, 0.6), L.call(3.35, 5.25, 0.6), 0.14 * k, gold)
	b.fire(L.call(-3.0, 5.2, 0.55), 1.1 * k, Color("ff3a2a"), 1.0); b.chain(L.call(-3.35, 2.3, 0.75), L.call(-3.2, 0.2, 1.4), 0.1, iron); b.chain(L.call(3.35, 2.3, 0.75), L.call(3.1, 0.2, 1.4), 0.1, iron)
	for i in 18:   # the ring of fire behind the shoulders
		var a := i * TAU / 18.0; var a2 := (i + 1) * TAU / 18.0; var q := func(r: float, t: float) -> Vector3: return L.call(cos(t) * r, 4.3 + sin(t) * r, -0.95)
		if sin(a) < -0.75: continue
		b.beam(q.call(2.75, a), q.call(2.75, a2), 0.24 * k, gold, 0.16 * k); b.beam(q.call(2.88, a + 0.17), q.call(3.75 if i % 2 else 3.4, a + 0.3), 0.36 * k, red if i % 2 else Mats.lacquer(), 0.1 * k, 0.05)
	var s2 := CylinderShape3D.new(); s2.radius = 2.4 * k; s2.height = 5.0 * k; b.shapes.append([s2, Transform3D(Basis.IDENTITY, L.call(0, 2.5, 0))])

# ───────────── the Frost Pass stairways up the mountain ─────────────
## Broad steps between low walls, with lamps on their piers, a gate at the foot and a shelter on the shelf.
static func mountain_stairs(w: World) -> void:
	var b := SiteKit.new(w, "FrostStairs"); var d := SiteKit.new(w, "FrostStairsDetail"); d.far = 190.0
	var st := Mats.pbr("monastery_stone_floor", 2.0, Color("c8ccd0")); var snow := SiteKit.snow(); var rk := Mats.wall_stone()
	for i in Terrain.FROST_RAMPS.size():
		var rp: Array = Terrain.FROST_RAMPS[i]; var a: Vector2 = rp[0]; var e: Vector2 = rp[1]; var run := a.distance_to(e)
		var yaw := atan2(e.x - a.x, e.y - a.y); var hw: float = rp[4] - 0.35; var n := int(run / 0.9)
		var at := func(t: float, side: float) -> Vector3:
			var q := a.lerp(e, t) + Vector2(cos(-yaw), sin(-yaw)) * side
			return Vector3(q.x, lerpf(rp[2], rp[3], t), q.y)
		for k in n:
			var p: Vector3 = at.call((k + 0.5) / n, 0.0)
			b.box(Vector3(hw * 2.0, 0.34, 0.95), p - Vector3(0, 0.09, 0), st, yaw, false)
			if (k * 7) % 5 < 2: d.box(Vector3(hw * (0.35 + 0.1 * (k % 4)), 0.05, 0.5), p + Vector3(0, 0.09, 0) + Basis(Vector3.UP, yaw) * Vector3((k % 3 - 1) * hw * 0.55, 0, 0.18), snow, yaw, false)   # drifts in the corners of the treads
		var bays := roundi(run / 8.0)
		for s: float in [-1.0, 1.0]:
			for k in bays + 1:
				var t := clampf(float(k) / bays, 0.012, 0.988); var p: Vector3 = at.call(t, s * (hw + 0.35))
				b.box(Vector3(0.92, 3.4, 0.92), p + Vector3(0, -0.3, 0), rk, yaw, true); b.box(Vector3(1.12, 0.18, 1.12), p + Vector3(0, 1.45, 0), st, yaw, false)
				if k % 2 == 0: d.path_light(p + Vector3(0, 1.5, 0), 0.8)
				else: b.turn(p + Vector3(0, 1.5, 0), [[0.0, 0.3], [0.2, 0.42], [0.42, 0.26], [0.62, 0.05]], snow, 8)
				if k == bays: continue
				var q: Vector3 = at.call(clampf(float(k + 1) / bays, 0.012, 0.988), s * (hw + 0.35)); var u := (q - p).normalized()
				b.beam(p + u * 0.3 + Vector3(0, -0.35, 0), q - u * 0.3 + Vector3(0, -0.35, 0), 0.5, rk, 2.3)
				b.beam(p + u * 0.3 + Vector3(0, 0.86, 0), q - u * 0.3 + Vector3(0, 0.86, 0), 0.72, st, 0.2)
				b.beam(p + u * 0.6 + Vector3(0, 0.99, 0), q - u * 1.4 + Vector3(0, 0.99, 0), 0.5, snow, 0.1)
				var s3 := BoxShape3D.new(); s3.size = Vector3(0.5, 2.3, p.distance_to(q)); var bx := u.cross(Vector3.UP).normalized()
				b.shapes.append([s3, Transform3D(Basis(bx, bx.cross(u) * -1.0, -u), (p + q) * 0.5 - Vector3(0, 0.25, 0))])
	# the pilgrims' gate at the foot
	var r0: Array = Terrain.FROST_RAMPS[0]; var f0: Vector2 = r0[0]; var dir := ((r0[1] as Vector2) - f0).normalized(); var gy := atan2(-dir.x, -dir.y); var gp := f0 - dir * 3.4
	var G2 := Basis(Vector3.UP, gy); var ground := Vector3(gp.x, 0, gp.y); var low := 1e9; var high := -1e9
	for s: float in [-1.0, 1.0]:
		var q := ground + G2 * Vector3(s * 4.5, 0, 0); low = minf(low, w.h(q.x, q.z)); high = maxf(high, w.h(q.x, q.z))
	ground.y = high + 0.12
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(2.0, ground.y - low + 1.6, 2.0), ground + G2 * Vector3(s * 4.5, 0, 0) - Vector3(0, (ground.y - low + 1.6) * 0.5, 0), rk, gy)
		var q := ground + G2 * Vector3(s * 7.4, 0, 0.4); d.path_light(w.at(q.x, q.z), 1.3)
	b.gate(ground, gy, 1.9, false)
	# banners at the head of the stairs, and a wind shelter looking out over the shelf
	var top: Vector2 = Terrain.FROST_RAMPS[1][1]; var td := (top - (Terrain.FROST_RAMPS[1][0] as Vector2)).normalized()
	for s: float in [-1.0, 1.0]:
		var q := top + td * 2.0 + td.orthogonal() * s * 6.2; b.standard(w.at(q.x, q.y), atan2(-td.x, -td.y), 1.7)
	var sh := w.at(75.0, 262.0, 0.12); b.gallery(sh, 0.1, 3); d.stamp("censer", sh + Vector3(0.3, -0.05, 3.6), 0.1, Vector3.ONE)
	for s: float in [-1.0, 1.0]: d.stamp("meditation", sh + Basis(Vector3.UP, 0.1) * Vector3(s * 3.4, 0.09, 0), 0.0, Vector3(0.8, 0.8, 0.8))
	b.commit(); d.commit()
