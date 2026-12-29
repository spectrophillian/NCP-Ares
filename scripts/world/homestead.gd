class_name Homestead
extends RefCounted
## What villages are made of, whoever lives in them: cottages under thatch, tile, bark or hide, cabins of whole logs, houses on
## stilts, piers, boats' nets, racks, jars, tubs, stalls. Everything goes into a SiteKit (b: what is seen from afar, d: what only
## matters close by), so a place's `recolor` puts it into its own colours. Villages and SectTowns put them together.

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))
static func _s(slot: String) -> Material: return SiteKit.PIECE._surface(slot)
static func straw(col := Color(1.5, 1.25, 0.72), key := "thatch") -> Material: return SiteKit.tone("forest_leaves_02", 1.3, col, key, 0.5, 0.0)
static func timber(col := Color(0.8, 0.66, 0.5), key := "timber") -> Material: return SiteKit.tone("wood_floor_worn", 1.5, col, key, 0.6, 0.0)
static func rope() -> Material: return Mats.plain(Color("8f7c50"), 1.0, 0.0, "straw_rope")

# ───────────── roofs ─────────────
## A thick soft roof, ridge along the local x: straw, reeds, bark or turf. `hip`: how far the ends lean in (0 a gable, 0.5 a hip).
## `sag` lets the ridge hang a little, `pole`: crossed poles that hold the ridge down.
static func thatch(b: SiteKit, p: Vector3, yaw: float, hw: float, hd: float, rise: float, mat: Material, thick := 0.42, hip := 0.28, pole: Material = null, sag := 0.05) -> void:
	var B := Basis(Vector3.UP, yaw); var rings := []; var prof := [[1.0, 0.0], [1.04, thick * 0.7], [0.72, rise * 0.34 + thick], [0.34, rise * 0.74 + thick], [0.1, rise + thick * 0.96], [-0.1, rise + thick * 0.96], [-0.34, rise * 0.74 + thick], [-0.72, rise * 0.34 + thick], [-1.04, thick * 0.7], [-1.0, 0.0], [-0.5, rise * 0.45], [0.5, rise * 0.45]]
	for i in 7:
		var s: float = [-1.0, -0.94, -0.5, 0.0, 0.5, 0.94, 1.0][i]; var r := PackedVector3Array(); var end := 1.0 if i in [0, 6] else 0.0
		for q: Array in prof:
			var up: float = clampf(q[1] / (rise + thick), 0.0, 1.0); var y: float = q[1] - end * minf(q[1], 0.14) - rise * sag * (1.0 - s * s) * up
			r.append(p + B * Vector3(s * hw * (1.0 - hip * up), y, q[0] * hd * (1.0 - 0.04 * end)))
		rings.append(r)
	b.skin(rings, mat)
	var pts := PackedVector3Array(); for i: int in [0, 6]: for j: int in [0, 1, 3, 5, 6, 8, 9]: pts.append(rings[i][j])
	b._hull(pts)
	if pole:
		var n := maxi(2, int(hw * (1.0 - hip) / 0.8)); var top := rise + thick
		for i in n + 1:
			var x := lerpf(-1.0, 1.0, float(i) / n) * hw * (1.0 - hip) * 0.92
			for s: float in [-1.0, 1.0]: b.beam(p + B * Vector3(x, top + 0.42, -s * 0.2), p + B * Vector3(x, top - rise * 0.3, s * hd * 0.36), 0.09, pole)
		b.beam(p + B * Vector3(-hw * (1.0 - hip), top + 0.1, 0), p + B * Vector3(hw * (1.0 - hip), top + 0.1, 0), 0.16, pole)

## Two slopes of boards, split shingles or bark, with a log laid along the ridge.
static func boards(b: SiteKit, p: Vector3, yaw: float, hw: float, hd: float, rise: float, mat: Material, ridge: Material, rows := 5) -> void:
	var B := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		for i in rows:   # each course lies over the one below it
			var t0 := float(i) / rows; var t1 := float(i + 1) / rows + 0.05; var a := Vector3(0, rise * t0 + 0.1, s * hd * (1.0 - t0)); var z := Vector3(0, rise * t1 + 0.02, s * hd * (1.0 - t1)); var up := Vector3(0, 0.12, 0); var j := 0.05 * ((i * 7) % 3 - 1)
			var q := []; for x: float in [-hw + j, hw + j]: q.append(PackedVector3Array([p + B * (a + Vector3(x, 0, 0)), p + B * (a + up + Vector3(x, 0, 0)), p + B * (z + up + Vector3(x, 0, 0)), p + B * (z + Vector3(x, 0, 0))]))
			b.skin(q, mat)
	b.tube([p + B * Vector3(-hw - 0.25, rise + 0.16, 0), p + B * Vector3(hw + 0.25, rise + 0.16, 0)], [0.17, 0.15], ridge, 7)
	var pts := PackedVector3Array(); for x: float in [-hw, hw]: for q: Vector2 in [Vector2(-hd, 0.0), Vector2(hd, 0.0), Vector2(0, rise + 0.2)]: pts.append(p + B * Vector3(x, q.y, q.x))
	b._hull(pts)

# ───────────── houses ─────────────
## A house of one room or two storeys, its front along yaw. p: the middle of its plan, on the ground (or the water, on stilts).
## o: hw, hd half its size, h the walls' height, storeys, lift (its floor above p; more than a metre: on stilts, `deep` metres long),
## porch (metres of deck before the door), wall, post, trim, cloth, light, roof ("thatch", "tile", "boards"), top (the roof's
## material), rise, eave, hip, lamp (a lantern's colour; alpha 0: none), stack (a chimney), seed.
static func cottage(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, o := {}) -> void:
	var B := Basis(Vector3.UP, yaw); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	var hw: float = o.get("hw", 3.0); var hd: float = o.get("hd", 2.4); var h: float = o.get("h", 2.5); var lift: float = o.get("lift", 0.35); var porch: float = o.get("porch", 0.0); var seed: int = o.get("seed", 1); var storeys: int = o.get("storeys", 1)
	var wall: Material = o.get("wall", Mats.plaster()); var post: Material = o.get("post", Mats.dark_wood()); var trim: Material = o.get("trim", post); var light: Color = o.get("light", Color("ffb060")); var lit := Landmarks.lit(light, 0.7); var stilts := lift > 1.0
	var y := lift
	if stilts:
		var deep: float = o.get("deep", 2.5)
		for x: float in [-1.0, 0.0, 1.0]: for z: float in [-1.0, 1.0]: b.turn(L.call(x * (hw - 0.1), 0, z * (hd - 0.1)), [[-deep, 0.2], [lift - 0.1, 0.16]], post, 7); Landmarks.post(b, L.call(x * (hw - 0.1), -deep, z * (hd - 0.1)), 0.2, deep + lift - 0.2)
		for x: float in [-1.0, 1.0]: b.beam(L.call(x * hw, lift * 0.2, -hd), L.call(x * hw, lift * 0.85, hd), 0.12, post)
	else: b.box(Vector3(hw * 2 + 0.5, lift + 1.4, hd * 2 + 0.5), L.call(0, lift * 0.5 - 0.7, 0), o.get("foot", Mats.wall_stone()), yaw)
	if stilts or porch > 0.0:   # a deck under it all, out before the door, with a rail and steps down
		var out := hd + maxf(porch, 0.6); b.box(Vector3(hw * 2 + 0.9, 0.18, out + hd + 0.4), L.call(0, lift - 0.09, (out - hd - 0.4) * 0.5), trim, yaw)
		if porch > 0.9:
			for x: float in [-1.0, 1.0]:
				b.box(Vector3(0.14, 2.4 if o.get("awn", true) else 1.0, 0.14), L.call(x * (hw + 0.2), lift + (1.2 if o.get("awn", true) else 0.5), out - 0.15), post, yaw, false); b.beam(L.call(x * (hw + 0.2), lift + 0.85, hd), L.call(x * (hw + 0.2), lift + 0.85, out - 0.15), 0.09, post); b.beam(L.call(x * (hw + 0.2), lift + 0.85, out - 0.15), L.call(x * 0.95, lift + 0.85, out - 0.15), 0.09, post); b.box(Vector3(0.1, 0.95, 0.1), L.call(x * 0.95, lift + 0.45, out - 0.15), post, yaw, false)
				if stilts: b.turn(L.call(x * (hw + 0.1), 0, out - 0.2), [[-float(o.get("deep", 2.5)), 0.17], [lift - 0.1, 0.13]], post, 7)
		var n := maxi(1, ceili(float(o.get("climb", lift)) / 0.3)); var fall: float = o.get("climb", lift)
		if fall > 0.25: for i in n: b.box(Vector3(1.7, 0.12, 0.42), L.call(0, lift - 0.1 - fall * (i + 1.0) / (n + 1.0), out + 0.2 + i * 0.36), trim, yaw, false)
		if fall > 0.45: var ramp := BoxShape3D.new(); var run := n * 0.36 + 0.4; ramp.size = Vector3(1.7, 0.2, sqrt(run * run + fall * fall)); b.shapes.append([ramp, Transform3D(B * Basis(Vector3.RIGHT, atan2(fall, run)), L.call(0, lift - fall * 0.5 - 0.12, out + run * 0.5))])
	var w := hw; var dd := hd
	for s in storeys:
		b.box(Vector3(w * 2 - 0.14, h, dd * 2 - 0.14), L.call(0, y + h * 0.5, 0), wall, yaw)
		var bays := 3 if w < 4.2 else 5
		for i in bays + 1:
			var x := lerpf(-w, w, float(i) / bays); b.box(Vector3(0.2, h, 0.2), L.call(x, y + h * 0.5, dd), post, yaw, false)
			if i in [0, bays]: b.box(Vector3(0.2, h, 0.2), L.call(x, y + h * 0.5, -dd), post, yaw, false)
		for z: float in [dd, -dd]: b.box(Vector3(w * 2 + 0.3, 0.2, 0.24), L.call(0, y + h - 0.08, z), post, yaw, false); b.box(Vector3(w * 2 + 0.1, 0.16, 0.2), L.call(0, y + 0.08, z), trim, yaw, false)
		for i in bays:
			var x := lerpf(-w, w, (i + 0.5) / bays); var bw := w * 2.0 / bays - 0.3
			if s == 0 and i == bays / 2:
				b.box(Vector3(bw, 2.05, 0.06), L.call(x, y + 1.03, dd - 0.03), lit, yaw, false); for k: float in [-1.0, 1.0]: b.box(Vector3(bw * 0.32, 2.0, 0.08), L.call(x + k * bw * 0.34, y + 1.0, dd + 0.03), trim, yaw, false)
				if o.has("cloth"): b.box(Vector3(bw, 0.6, 0.04), L.call(x, y + 1.85, dd + 0.1), o.cloth, yaw, false)
			elif (i + seed) % 3 != 0 or s > 0: b.box(Vector3(bw * 0.8, 0.9, 0.05), L.call(x, y + 1.45, dd - 0.04), lit, yaw, false); for k: float in [-0.25, 0.0, 0.25]: b.box(Vector3(0.05, 0.92, 0.07), L.call(x + k * bw * 0.8, y + 1.45, dd), trim, yaw, false)
			if (i + seed) % 3 != 0 or s > 0: b.box(Vector3(bw * 0.86, 0.07, 0.1), L.call(x, y + 0.97, dd), trim, yaw, false); b.box(Vector3(bw * 0.86, 0.07, 0.1), L.call(x, y + 1.93, dd), trim, yaw, false)
		for k: float in [-1.0, 1.0]: b.box(Vector3(0.05, 0.8, 1.0), L.call(k * (w - 0.05), y + 1.45, 0), lit, yaw, false); b.box(Vector3(0.08, 0.08, 1.1), L.call(k * (w - 0.03), y + 1.45, 0), trim, yaw, false)
		y += h
		if s < storeys - 1: b.roof(L.call(0, y, 0), yaw, w + 1.0, dd + 1.1, 0.7, 0.8, false); y += 0.35; w -= 0.4; dd -= 0.35
	var eave: float = o.get("eave", 0.9); var rise: float = o.get("rise", 1.9); var front := porch if porch > 0.9 and o.get("awn", true) and storeys == 1 else 0.0
	match o.get("roof", "thatch"):
		"thatch": thatch(b, L.call(0, y, front * 0.4), yaw, w + eave, dd + eave * 0.85 + front * 0.45, rise, o.get("top", straw()), o.get("thick", 0.42), o.get("hip", 0.28), post if o.get("poles", true) else null)
		"tile": b.roof(L.call(0, y, front * 0.4), yaw, w + eave, dd + eave + front * 0.45, rise * 0.85, 0.6, true)
		"boards": boards(b, L.call(0, y - 0.05, front * 0.4), yaw, w + eave, dd + eave * 0.9 + front * 0.45, rise, o.get("top", timber()), post)
	if o.get("roof", "thatch") != "tile":   # what closes the gables
		for k: float in [-1.0, 1.0]: b.skin([PackedVector3Array([L.call(k * (w - 0.1), y - 0.1, dd), L.call(k * (w - 0.1), y - 0.1, -dd), L.call(k * (w - 0.1), y + rise * 0.62, front * 0.25)]), PackedVector3Array([L.call(k * (w - 0.24), y - 0.1, dd), L.call(k * (w - 0.24), y - 0.1, -dd), L.call(k * (w - 0.24), y + rise * 0.62, front * 0.25)])], wall)
	if o.get("stack", false):
		var c: Vector3 = L.call(-w * 0.55, y, -dd * 0.45); b.turn(c, [[-0.4, 0.42], [rise + 1.0, 0.34], [rise + 1.05, 0.46], [rise + 1.25, 0.46], [rise + 1.25, 0.26], [rise + 0.9, 0.24]], o.get("brick", Mats.wall_stone()), 7)
	var lamp: Color = o.get("lamp", Color("ffb060"))
	if lamp.a > 0.0: d.lantern(L.call(hw * 0.52, lift + h - 0.1, hd + (maxf(porch, 0.0) if front > 0.0 else 0.0) + 0.35), yaw, 0.66, lamp, 0.55 if seed % 2 else 0.0)
## Where a cottage's chimney lets out its smoke.
static func stack_top(p: Vector3, yaw: float, o: Dictionary) -> Vector3:
	return p + Basis(Vector3.UP, yaw) * Vector3(-float(o.get("hw", 3.0)) * 0.55, float(o.get("lift", 0.35)) + float(o.get("h", 2.5)) + float(o.get("rise", 1.9)) + 1.3, -float(o.get("hd", 2.4)) * 0.45)

## A cabin of whole logs, crossed at the corners, under split boards.
static func cabin(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, hw: float, hd: float, h: float, log_: Material, cut: Material, top: Material, o := {}) -> void:
	var B := Basis(Vector3.UP, yaw); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	var lit := Landmarks.lit(o.get("light", Color("ffb050")), 0.75); var wood := Mats.dark_wood(); var r := 0.19; var n := int(h / (r * 1.86))
	b.box(Vector3(hw * 2 + 0.7, 1.7, hd * 2 + 0.7), L.call(0, -0.6, 0), Mats.wall_stone(), yaw); b.box(Vector3(hw * 2 - 0.1, h, hd * 2 - 0.1), L.call(0, 0.25 + h * 0.5, 0), wood, yaw)
	for i in n:
		var y := 0.25 + r + i * r * 1.86; var e := 0.36 + 0.07 * ((i * 5) % 3)
		for s: float in [-1.0, 1.0]:
			b.tube([L.call(-hw - e, y, s * hd), L.call(hw + e, y, s * hd)], [r, r * 0.94], log_, 7); b.tube([L.call(s * hw, y + r * 0.93, -hd - e), L.call(s * hw, y + r * 0.93, hd + e)], [r * 0.94, r], log_, 7)
			for k: float in [-1.0, 1.0]: b.turn(L.call(k * (hw + e), y, s * hd), [[0, r * 0.84], [0.012, r * 0.8]] if k > 0.0 else [[-0.012, r * 0.8], [0, r * 0.84]], cut, 7, B * Basis(Vector3.BACK, -PI * 0.5))
	b.box(Vector3(1.25, 2.0, 0.2), L.call(0, 1.25, hd + 0.16), cut, yaw, false); b.box(Vector3(1.0, 1.85, 0.12), L.call(0, 1.2, hd + 0.24), wood, yaw, false); b.box(Vector3(0.12, 0.12, 0.1), L.call(0.32, 1.2, hd + 0.32), _s("iron"), yaw, false); b.box(Vector3(1.7, 0.24, 0.8), L.call(0, 0.1, hd + 0.75), Mats.wall_stone(), yaw)
	for x: float in ([-hw * 0.62, hw * 0.62] if hw > 2.7 else [hw * 0.66]):
		b.box(Vector3(1.05, 0.95, 0.12), L.call(x, 1.55, hd + 0.18), cut, yaw, false); b.box(Vector3(0.82, 0.72, 0.1), L.call(x, 1.55, hd + 0.23), lit, yaw, false); b.box(Vector3(0.06, 0.74, 0.08), L.call(x, 1.55, hd + 0.27), wood, yaw, false); b.box(Vector3(0.84, 0.06, 0.08), L.call(x, 1.55, hd + 0.27), wood, yaw, false)
	b.box(Vector3(0.1, 0.72, 0.82), L.call(hw + 0.22, 1.55, 0), lit, yaw, false); b.box(Vector3(0.08, 0.95, 0.1), L.call(hw + 0.27, 1.55, 0), wood, yaw, false)
	var rise: float = o.get("rise", 2.2); var y0 := 0.25 + n * r * 1.86 + r
	for k: float in [-1.0, 1.0]: b.skin([PackedVector3Array([L.call(k * hw, y0 - 0.2, hd), L.call(k * hw, y0 - 0.2, -hd), L.call(k * hw, y0 + rise * 0.84, 0)]), PackedVector3Array([L.call(k * (hw - 0.2), y0 - 0.2, hd), L.call(k * (hw - 0.2), y0 - 0.2, -hd), L.call(k * (hw - 0.2), y0 + rise * 0.84, 0)])], top)
	boards(b, L.call(0, y0 - 0.12, 0), yaw, hw + 0.75, hd + 0.95, rise, top, log_, 6)
	if o.get("stack", true): b.turn(L.call(-hw - 0.5, 0, 0), [[-0.5, 0.95], [1.6, 0.8], [2.2, 0.55], [y0 + rise + 0.7, 0.48], [y0 + rise + 0.75, 0.62], [y0 + rise + 1.0, 0.6], [y0 + rise + 1.0, 0.34]], Mats.wall_stone(), 7, B); Landmarks.post(b, L.call(-hw - 0.5, 0, 0), 0.8, 3.0)
	d.lantern(L.call(0.95, 2.45, hd + 0.62), yaw, 0.7, o.get("lamp", Color("ffb060")), 0.6)

# ───────────── by the water ─────────────
## A straight timber bridge or jetty from a to z (its deck's height at both ends), on posts, `rail` on both sides, a lamp on every
## fourth pair of posts.
static func pier(b: SiteKit, d: SiteKit, a: Vector3, z: Vector3, w: float, o := {}) -> void:
	var wood: Material = o.get("wood", timber()); var post: Material = o.get("post", Mats.dark_wood()); var v := z - a; var len := v.length(); var e := v / len; var yaw := atan2(e.x, e.z); var side := Vector3(e.z, 0, -e.x).normalized(); var deep: float = o.get("deep", 3.2); var rail: bool = o.get("rail", true); var lamp: Color = o.get("lamp", Color("ffc070"))
	var n := int(len / 0.44)
	for i in n: b.box(Vector3(w + 0.1 * ((i * 7) % 3), 0.09, 0.4), a + v * ((i + 0.5) / n) + Vector3(0, -0.045 - 0.008 * (i % 2), 0), wood, yaw + 0.012 * ((i * 5) % 3 - 1), false, -asin(e.y))
	for s: float in [-1.0, 1.0]: b.beam(a + side * s * w * 0.4 - Vector3(0, 0.2, 0), z + side * s * w * 0.4 - Vector3(0, 0.2, 0), 0.22, post)
	Landmarks.solid(b, Vector3(w, 0.4, len), Transform3D(Basis.looking_at(e, Vector3.UP), (a + z) * 0.5 - Vector3(0, 0.2, 0)))
	var m := maxi(1, int(roundf(len / 3.2)))
	for i in m + 1:
		var p := a + v * (float(i) / m); var tall := 1.05 if rail else 0.45
		for s: float in [-1.0, 1.0]:
			var q := p + side * s * w * 0.5; b.turn(q, [[-deep, 0.17], [tall, 0.13], [tall + 0.04, 0.17], [tall + 0.12, 0.13]], post, 7)
			if i < m and rail: var q2 := a + v * (float(i + 1) / m) + side * s * w * 0.5; b.beam(q + Vector3(0, 0.95, 0), q2 + Vector3(0, 0.95, 0), 0.1, post); b.beam(q + Vector3(0, 0.5, 0), q2 + Vector3(0, 0.5, 0), 0.07, post)
			if lamp.a > 0.0 and i % 4 == (2 if m > 3 else 0) and rail: b.beam(q + Vector3(0, 1.0, 0), q + Vector3(0, 2.3, 0), 0.1, post); b.beam(q + Vector3(0, 2.25, 0), q - side * s * 0.45 + Vector3(0, 2.3, 0), 0.08, post); d.lantern(q - side * s * 0.42 + Vector3(0, 2.24, 0), yaw, 0.7, lamp, 0.6)
		b.beam(p + side * w * 0.5 - Vector3(0, 0.36, 0), p - side * w * 0.5 - Vector3(0, 0.36, 0), 0.18, post)

## A net hung between two poles to dry.
static func net(b: SiteKit, a: Vector3, z: Vector3, h := 2.3) -> void:
	var cord := Mats.plain(Color("a89a78"), 1.0, 0.0, "net"); var n := maxi(5, int(a.distance_to(z) / 0.42)); var sag := func(t: float, y: float) -> Vector3: return a.lerp(z, t) + Vector3(0, h - 0.25 - 0.35 * sin(PI * t) - y * (h - 0.8) * (1.0 + 0.16 * sin(t * 9.0)), 0)
	for p: Vector3 in [a, z]: b.beam(p - Vector3(0, 0.3, 0), p + Vector3(0, h, 0), 0.12, Mats.dark_wood(), -1.0, 0.8)
	for i in n + 1: b.beam(sag.call(float(i) / n, 0.0), sag.call(minf(1.0, float(i) / n + 0.02), 1.0), 0.03, cord)
	for j in 6: for i in 6: b.beam(sag.call(i / 6.0, j / 5.0), sag.call((i + 1) / 6.0, j / 5.0), 0.03, cord)
	for i in 5: b.lump(sag.call((i + 0.5) / 5.0, 1.0), Vector3(0.16, 0.2, 0.16), i, Mats.plain(Color("b0603a"), 0.9, 0.0, "float"), null, 6)

## A rack of split fish, silver and brown. Or strips of meat, herbs: `col`.
static func fishrack(b: SiteKit, p: Vector3, yaw: float, w := 3.0, col := Color("b8b0a0"), rows := 2) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := Mats.dark_wood(); var fish := Mats.plain(col, 0.6, 0.0, "fish" + col.to_html())
	for x: float in [-1.0, 1.0]: for z: float in [-0.5, 0.5]: b.beam(p + B * Vector3(x * w * 0.5, -0.2, z), p + B * Vector3(x * w * 0.5, 2.0, z * 0.1), 0.1, wood)
	for r in rows:
		var y := 1.95 - r * 0.8; var z := 0.05 + r * 0.24
		for s: float in ([1.0] if r == 0 else [-1.0, 1.0]):
			b.beam(p + B * Vector3(-w * 0.5 - 0.15, y, s * z), p + B * Vector3(w * 0.5 + 0.15, y, s * z), 0.07, wood)
			for i in int(w / 0.36): var q := p + B * Vector3(-w * 0.5 + 0.22 + i * 0.36, y - 0.02, s * z); b.beam(q, q - Vector3(0, 0.46 + 0.07 * ((i * 3) % 3), 0), 0.17, fish, 0.05, 0.4)

# ───────────── in the yard ─────────────
static func clay(col := Color(0.8, 0.46, 0.3), key := "jar") -> Material: return SiteKit.tone("white_plaster_rough_01", 1.1, col, key, 0.6, 0.0)
static func jar(b: SiteKit, p: Vector3, k: float, mat: Material, lid := false) -> void:
	b.turn(p, [[0, 0.3 * k], [0.3 * k, 0.46 * k], [0.62 * k, 0.42 * k], [0.82 * k, 0.24 * k], [0.94 * k, 0.28 * k], [0.94 * k, 0.2 * k], [0.6 * k, 0.1 * k]], mat, 9)
	if lid: b.turn(p + Vector3(0, 0.92 * k, 0), [[0, 0.3 * k], [0.1 * k, 0.24 * k], [0.18 * k, 0.05 * k]], Mats.dark_wood(), 8)
## Jars on their sides, stacked in rows: the walls of a potters' village.
static func jar_wall(b: SiteKit, a: Vector3, z: Vector3, rows: int, mat: Material, seed := 1) -> void:
	var v := z - a; var len := v.length(); var e := v / len; var n := int(len / 0.86); var out := Vector3(e.z, 0, -e.x); var X := Basis(e, out, e.cross(out)); var dark := Mats.plain(Color("1a1412"), 1.0, 0.0, "jarmouth")
	for r in rows: for i in n - r % 2:
		if (i * 7 + r * 3 + seed) % 11 == 0 and r == rows - 1: continue
		var p := a + e * ((i + 0.5 + (r % 2) * 0.5) * len / n) + Vector3(0, 0.38 + r * 0.72, 0) - out * 0.42
		b.turn(p, [[0, 0.26], [0.2, 0.42], [0.55, 0.42], [0.76, 0.24], [0.84, 0.28]], mat, 8, X); b.turn(p, [[0.8, 0.2], [0.82, 0.01]], dark, 7, X)
	Landmarks.solid(b, Vector3(0.9, rows * 0.74, len), Transform3D(Basis.looking_at(e, Vector3.UP), (a + z) * 0.5 + Vector3(0, rows * 0.37, 0)))
static func crates(b: SiteKit, p: Vector3, yaw: float, n: int, seed := 1) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed; var B := Basis(Vector3.UP, yaw); var wood := timber(Color(0.86, 0.68, 0.46), "crate")
	for i in n:
		var up := i / 3; var q := p + B * Vector3((i % 3 - 1 + 0.5 * (up % 2)) * 0.92, 0.38 + up * 0.76, 0.06 * (i % 2)); var y2 := yaw + rng.randf_range(-0.2, 0.2); b.box(Vector3(0.82, 0.74, 0.76), q, wood, y2); for s: float in [-0.3, 0.3]: b.box(Vector3(0.86, 0.08, 0.8), q + Vector3(0, s, 0), Mats.dark_wood(), y2, false)
static func tub(b: SiteKit, p: Vector3, r: float, h: float, water: Material, wood: Material = null) -> void:
	var w := wood if wood else timber(Color(1.0, 0.78, 0.52), "cedar"); b.turn(p, [[-0.1, r], [h, r * 1.06], [h, r * 0.94], [h - 0.12, r * 0.92]], w, 16); for y: float in [0.22, h - 0.2]: b.turn(p, [[y, r * 1.05], [y + 0.07, r * 1.07]], _s("bronze"), 16)
	b.turn(p, [[h - 0.14, r * 0.95], [h - 0.13, 0.01]], water, 16); var s := CylinderShape3D.new(); s.radius = r; s.height = h; b.shapes.append([s, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5 - 0.06, 0))])
static func woodpile(b: SiteKit, p: Vector3, yaw: float, w: float, rows: int, bark: Material, cut: Material) -> void:
	var B := Basis(Vector3.UP, yaw)
	for r in rows: for i in int(w / 0.3): var q := p + B * Vector3(-w * 0.5 + 0.15 + i * 0.3 + (r % 2) * 0.12, 0.14 + r * 0.25, 0.04 * ((i * 3 + r) % 3)); b.tube([q - B.z * 0.45, q + B.z * 0.45], [0.14, 0.14], bark, 6); b.turn(q + B.z * 0.45, [[0, 0.13], [0.012, 0.12]], cut, 6, B * Basis(Vector3.RIGHT, PI * 0.5))
	Landmarks.solid(b, Vector3(w, rows * 0.26, 0.9), Transform3D(B, p + Vector3(0, rows * 0.13, 0)))
static func cart(b: SiteKit, p: Vector3, yaw: float, wood: Material, load_: Material = null) -> void:
	var B := Basis(Vector3.UP, yaw); var L := func(x: float, y: float, z: float) -> Vector3: return p + B * Vector3(x, y, z)
	b.box(Vector3(1.5, 0.12, 2.5), L.call(0, 0.86, 0), wood, yaw); for s: float in [-1.0, 1.0]:
		b.box(Vector3(0.08, 0.5, 2.5), L.call(s * 0.75, 1.1, 0), wood, yaw, false); b.beam(L.call(s * 0.6, 0.86, 1.2), L.call(s * 0.42, 0.5, 3.3), 0.1, wood); var c: Vector3 = L.call(s * 0.92, 0.66, -0.1); SkyIsle.hoop(b, c, B * Basis(Vector3.UP, PI * 0.5), 0.64, 0.11, Mats.dark_wood(), 14)
		for i in 4: var a := i * PI / 4.0; b.beam(c + B * Vector3(0, sin(a), cos(a)) * 0.62, c - B * Vector3(0, sin(a), cos(a)) * 0.62, 0.06, wood)
	if load_: for i in 5: b.lump(L.call(0.35 * (i % 2 * 2 - 1), 1.25 + 0.2 * (i / 3), -0.8 + i * 0.42), Vector3(0.75, 0.55, 0.8), i, load_, null, 7)
## A stall: a counter under a cloth, with whatever `goods` lays on it (called with a place on the counter and a number).
static func stall(b: SiteKit, d: SiteKit, p: Vector3, yaw: float, cloth: Material, goods: Callable, lamp := Color("ffb060")) -> void:
	var B := Basis(Vector3.UP, yaw); var wood := Mats.dark_wood(); b.box(Vector3(2.8, 0.9, 1.0), p + Vector3(0, 0.45, 0), timber(), yaw)
	for x: float in [-1.3, 1.3]: for z: float in [-0.6, 0.75]: b.box(Vector3(0.1, 2.5 - z * 0.3, 0.1), p + B * Vector3(x, 1.25 - z * 0.15, z), wood, yaw, false)
	b.box(Vector3(3.2, 0.06, 2.1), p + B * Vector3(0, 2.45, 0.15), cloth, yaw, false, 0.16)
	for i in 7: goods.call(d, p + B * Vector3(-1.1 + i * 0.37, 0.9, -0.12 + 0.26 * (i % 2)), i)
	if lamp.a > 0.0: d.lantern(p + B * Vector3(1.3, 2.3, 1.05), yaw, 0.6, lamp, 0.0)
static func fence(b: SiteKit, pts: Array, h := 1.0, mat: Material = null) -> void:
	var m := mat if mat else timber(Color(0.7, 0.58, 0.44), "fence")
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]; var z: Vector3 = pts[k + 1]; var n := maxi(1, int(roundf(a.distance_to(z) / 1.9))); var last := Vector3.ZERO
		for i in n + 1:
			var p := a.lerp(z, float(i) / n); p.y = Terrain.h(p.x, p.z); b.beam(p - Vector3(0, 0.3, 0), p + Vector3(0.03 * (i % 3 - 1), h, 0), 0.13, m, -1.0, 0.8)
			if i > 0: for y: float in [0.4, 0.82]: b.beam(last + Vector3(0, h * y, 0), p + Vector3(0, h * y + 0.05 * (i % 2), 0), 0.08, m)
			last = p
## Washing on a line: cloths of these colours.
static func line(b: SiteKit, a: Vector3, z: Vector3, cols: Array, h := 2.1) -> void:
	for p: Vector3 in [a, z]: b.beam(p - Vector3(0, 0.3, 0), p + Vector3(0, h, 0), 0.09, Mats.dark_wood())
	var yaw := atan2(-(z - a).z, (z - a).x); b.beam(a + Vector3(0, h - 0.06, 0), z + Vector3(0, h - 0.06, 0), 0.03, rope())
	for i in cols.size(): var t := (i + 0.7) / (cols.size() + 0.4); b.box(Vector3(a.distance_to(z) / cols.size() * 0.72, 1.0 + 0.25 * (i % 2), 0.03), a.lerp(z, t) + Vector3(0, h - 0.62 - 0.12 * (i % 2), 0), Mats.cloth(cols[i], "wash" + (cols[i] as Color).to_html()), yaw, false, 0.05 * (i % 3 - 1))
static func well(b: SiteKit, p: Vector3, yaw: float, post: Material, top: Material) -> void:
	var B := Basis(Vector3.UP, yaw); b.turn(p, [[-0.4, 1.15], [0.75, 1.05], [0.82, 1.2], [0.95, 1.2], [0.95, 0.82], [0.5, 0.78]], Mats.wall_stone(), 12); Landmarks.post(b, p, 1.15, 0.95); b.turn(p, [[0.55, 0.8], [0.56, 0.01]], Mats.plain(Color("16282c"), 0.1, 0.2, "wellwater"), 12)
	for s: float in [-1.0, 1.0]: b.beam(p + B * Vector3(s * 1.05, 0.7, 0), p + B * Vector3(s * 1.05, 2.4, 0), 0.13, post)
	b.beam(p + B * Vector3(-1.2, 1.9, 0), p + B * Vector3(1.2, 1.9, 0), 0.14, post); b.beam(p + B * Vector3(0, 1.9, 0), p + B * Vector3(0, 1.15, 0), 0.04, rope()); b.turn(p + B * Vector3(0, 0.95, 0), [[0, 0.17], [0.28, 0.22]], post, 8); thatch(b, p + Vector3(0, 2.35, 0), yaw, 1.55, 1.05, 0.6, top, 0.2, 0.2)
## A tree that does not disturb the woods' own dice.
static func tree(w: World, root: Node3D, kind: String, p: Vector3, scale: float, seed: int, tint := Color.WHITE, much := 0.0) -> void:
	if w.flora == null: return
	var was: int = w.flora.rng.state; w.flora.rng.seed = seed; var t := w.flora.tree(kind, p, scale, tint, much); w.flora.rng.state = was
	if t and root: t.reparent(root)
