class_name RiverEnds
extends RefCounted
## Where the river comes from and where it goes. In the west it falls out of the mountains into a pool; in the east it
## slips under them, into a cave no one has come back from. (It used to run through the outer wall and off the map.)

static func build(w: World) -> void:
	var b := SiteKit.new(w, "RiverEnds"); b.far = 900.0; var rock := Landmarks.bones(w)
	_spring(w, b, rock); _cave(w, b, rock)
	b.commit()

static func _spring(w: World, b: SiteKit, rock: Material) -> void:
	var x0 := -Terrain.RIVER_END; var z := Terrain.river_z(x0); var line := []
	for i in 30:   # down the face, from as high as it goes without a ledge to rest on
		var y := lerpf(66.0, 0.0, i / 29.0); var x := x0 + 4.0
		while x > -Terrain.HALF + 34.0 and Terrain.h(x, z) < y: x -= 0.5
		if x > -Terrain.HALF + 34.0: line.append(Vector3(x, y, z))
	Landmarks.cascade(b, line, Vector3.BACK, 7.0, 11.0)
	for i in 15:   # what the water has brought down
		var a := i * 2.4; var p := Vector3(x0 + 3.0 + 5.5 * absf(cos(a)), -0.6, z + sin(a) * lerpf(6.0, 15.0, fposmod(i * 0.618, 1.0)))
		b.lump(p, Vector3(2.2 + (i % 3), 1.8 + 0.8 * (i % 4), 2.0 + (i % 2)), 300 + i, rock, null, 8, true)
	SkyIsle.cards(b, [[Vector3(x0 + 5.0, 3.0, z), 17.0, 0.5], [Vector3(x0 + 9.0, 2.0, z - 7.0), 13.0, 0.4], [Vector3(x0 + 9.0, 2.0, z + 8.0), 14.0, 0.4]])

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
