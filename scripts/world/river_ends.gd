class_name RiverEnds
extends RefCounted
## Where the river comes from and where it goes. In the west it falls out of the mountains into a pool; in the east it
## slips under them, into a cave no one has come back from. (It used to run through the outer wall and off the map.)

static func build(w: World) -> void:
	var b := SiteKit.new(w, "RiverEnds"); b.far = 900.0; var rock := Landmarks.bones(w)
	_spring(w, b, rock); _cave(w, b, rock)
	b.commit()

## The river is born in the rock: halfway up the wall a cave opens, and all of it comes out of there at once.
static func _spring(w: World, b: SiteKit, rock: Material) -> void:
	var x0 := -Terrain.RIVER_END; var z := Terrain.river_z(x0); var Y := 36.0; var R := 7.4; var H := 10.5
	var fx := x0 + 6.0
	while fx > x0 - 40.0 and Terrain.h(fx, z) < Y + 3.0: fx -= 0.25
	b.box(Vector3(0.8, H + 6.0, R * 2.0 + 6.0), Vector3(fx + 0.7, Y + H * 0.5 - 1.0, z), Mats.glow(Color("040607"), 0.0, 1.0, false), 0.0, false)
	for q: Array in [[1.4, -0.6, 15, 520, 4.6], [4.0, 1.8, 15, 540, 6.2]]:   # the throat, and the mouth it opens into
		for i in int(q[2]):
			var a := lerpf(-0.12, PI + 0.12, float(i) / (q[2] - 1)); var p := Vector3(fx + q[0], Y - 0.6, z) + Vector3(0, sin(a) * (H + q[1]), -cos(a) * (R + q[1]))
			b.lump(p, Vector3(q[4] * 1.3, q[4] * (0.9 + 0.24 * (i % 2)), q[4] * (0.86 + 0.2 * ((i + 1) % 3))), int(q[3]) + i, rock, null, 11, true)
	for i in 6: var t := (i + 0.5) / 6.0 * 2.0 - 1.0; var L := 1.2 + 1.6 * fposmod(i * 0.618, 1.0); var top := (H + 0.4) * sqrt(1.0 - t * t * 0.8); b.turn(Vector3(fx + 3.4 + 0.8 * (i % 2), Y + top - L, z + t * R * 0.8), [[0.0, 0.04], [L * 0.5, 0.26], [L + 1.4, 0.7]], rock, 7)
	# the sill it has worn, stepped down to the edge
	b.lump(Vector3(fx + 2.6, Y - 1.9, z), Vector3(8.4, 3.9, 15.5), 561, rock, null, 14, true); b.lump(Vector3(fx + 5.4, Y - 3.2, z), Vector3(6.4, 4.6, 12.6), 562, rock, null, 13, true)
	for s: float in [-1.0, 1.0]:
		b.lump(Vector3(fx + 5.8, Y - 0.7, z + s * 5.6), Vector3(5.0, 3.4, 3.6), 564 + int(s), rock, null, 10, true); b.lump(Vector3(fx + 4.0, Y - 5.4, z + s * 5.4), Vector3(6.0, 6.6, 6.0), 567 + int(s), rock, null, 10, true); b.lump(Vector3(fx + 2.6, Y - 11.0, z + s * 3.4), Vector3(4.6, 7.5, 6.4), 570 + int(s), rock, null, 10)
	var lip := Vector3(fx + 7.9, Y + 0.05, z); var line := [Vector3(fx + 1.0, Y + 0.75, z), Vector3(fx + 3.6, Y + 0.6, z), Vector3(fx + 6.2, Y + 0.4, z), lip]; var half := [4.6, 4.7, 4.3, 3.9]
	for p: Vector3 in Cataract.leap(lip, Vector3.RIGHT, 2.4, lip.y + 0.1, 18): line.append(p); half.append(lerpf(3.9, 6.2, 1.0 - p.y / lip.y))
	Cataract.pour(b.root, line, half, Cataract.CLEAR, {from = 0.0, fray = 0.1, cols = 10, speed = 2.2, veil = true})
	var foot: Vector3 = line[-1]; foot.y = 0.06; Cataract.splash(b.root, foot, 9.0, Cataract.CLEAR, 1.2, {far = 420.0})
	for i in 15:   # what the water has brought down
		var a := i * 2.4; var p := Vector3(x0 + 3.0 + 5.5 * absf(cos(a)), -0.6, z + sin(a) * lerpf(8.0, 15.0, fposmod(i * 0.618, 1.0)))
		b.lump(p, Vector3(2.2 + (i % 3), 1.8 + 0.8 * (i % 4), 2.0 + (i % 2)), 300 + i, rock, null, 8, true)
	SkyIsle.cards(b, [[foot + Vector3(0, 2.0, 0), 17.0, 0.36], [foot + Vector3(3.0, 1.2, -7.0), 12.0, 0.3], [foot + Vector3(3.0, 1.2, 8.0), 12.0, 0.3]])

static func _cave(_w: World, b: SiteKit, rock: Material) -> void:
	var x0 := Terrain.RIVER_END; var z := Terrain.river_z(x0); var R := 14.0; var H := 12.0
	# the dark behind the mouth, and nothing to swim through
	b.box(Vector3(0.6, H + 8.0, R * 2.0 + 4.0), Vector3(x0 + 1.5, H * 0.5 - 3.0, z), Mats.glow(Color("05080a"), 0.0, 1.0, false), 0.0)
	for i in 17:   # the arch: shoulders of rock leaning together
		var a := PI * i / 16.0; var out := Vector3(0, sin(a), -cos(a)); var p := Vector3(x0 - 1.0, -1.5, z) + Vector3(0, out.y * (H + 1.5), out.z * (R + 1.5))
		b.lump(p, Vector3(9.0, 6.5 + 1.5 * (i % 2), 6.5 + 1.2 * ((i + 1) % 3)), 420 + i, rock, null, 10, true)
	for i in 9:   # and teeth of it hanging in the opening
		var t := (i + 0.5) / 9.0 * 2.0 - 1.0; var top := (H + 0.5) * sqrt(1.0 - t * t * 0.86); var L := 1.6 + 2.2 * fposmod(i * 0.618, 1.0)
		b.turn(Vector3(x0 - 1.6, top - L, z + t * R * 0.9), [[0.0, 0.04], [L * 0.5, 0.32], [L + 1.6, 0.8]], rock, 7)
	for i in 10: var s := -1.0 if i % 2 else 1.0; b.lump(Vector3(x0 - 5.0 - i * 1.7, 0.0, z + s * (R + 1.0 + (i % 3) * 2.0)), Vector3(4.0, 3.4 + (i % 3), 3.8), 460 + i, rock, null, 9, true)
	SkyIsle.cards(b, [[Vector3(x0 - 4.0, 2.0, z), 12.0, 0.16]])
