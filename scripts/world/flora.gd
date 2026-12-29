class_name Flora
extends Node3D
## Trees, rocks, undergrowth and the streaming grass field.

const TREES := {
	pine = ["pine_tree_01_0", "pine_tree_01_1", "pine_tree_01_2"],
	fir = ["fir_tree_01_0", "fir_tree_01_1", "fir_tree_01_2"],
	broad = ["island_tree_01_0", "island_tree_02_0", "tree_small_02_0"],
	blossom = ["jacaranda_tree_0"],
}
var _proto := {}   # key -> ArrayMesh
var _mats := {}    # material cache for foliage overrides
var _hulls := {}   # mesh -> convex collision shape
var rng := RandomNumberGenerator.new()
var grass: GrassField
var macro_tex: Texture2D

func _ready() -> void:
	rng.seed = 1234

func _foliage_mat(src: BaseMaterial3D, tint: Color, amount: float, sway: float) -> ShaderMaterial:
	var k := [src, tint, amount]
	if _mats.has(k): return _mats[k]
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("normal_tex", src.normal_texture)
	m.set_shader_parameter("tint", tint); m.set_shader_parameter("tint_amount", amount); m.set_shader_parameter("sway", sway)
	_mats[k] = m
	return m

## Instance a tree, swapping leaf materials for the wind/tint shader.
func tree(kind: String, pos: Vector3, scale := 1.0, tint := Color.WHITE, tint_amount := 0.0) -> Node3D:
	var key: String = TREES[kind][rng.randi() % TREES[kind].size()]
	if not _proto.has(key): _proto[key] = load("res://assets/models/trees/%s.res" % key)
	# the scans are ~200-350k triangles. tools/bake_trees.gd gave them distance levels that thin out leaves and needles
	# while keeping the crown full, so one instance serves every range (it used to take a second, denser copy up close)
	var t := MeshInstance3D.new(); t.mesh = _proto[key]
	t.position = pos; t.rotation.y = rng.randf() * TAU; t.scale = Vector3.ONE * scale
	t.visibility_range_end = 650.0; t.visibility_range_end_margin = 60.0; t.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for si in t.mesh.get_surface_count():
		var mat := t.mesh.surface_get_material(si) as BaseMaterial3D
		var nm := mat.resource_name.to_lower()
		if "twig" in nm or "leaves" in nm or "leaf" in nm:
			t.set_surface_override_material(si, _foliage_mat(mat, tint, tint_amount, 1.0 if kind == "broad" or kind == "blossom" else 0.6))
	t.add_to_group("tree")
	add_child(t)
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var c := CylinderShape3D.new()
	c.radius = 0.45 * scale; c.height = 6.0; cs.shape = c; cs.position = Vector3(0, 3, 0); body.add_child(cs); t.add_child(body)
	return t

## A meadow or forest-floor plant's meshes, as thinned out by tools/bake_trees.gd.
func plants(name: String, max_tris := 0) -> Array:
	var out := []; var n := 0
	while ResourceLoader.exists("res://assets/models/trees/%s_%02d.res" % [name, n]):
		var m: Mesh = load("res://assets/models/trees/%s_%02d.res" % [name, n]); n += 1
		if max_tris == 0 or int(m.get_meta("source_tris")) <= max_tris: out.append(m)
	return out

## Pull the individual meshes (with materials) out of a Poly Haven glTF so they can be instanced.
func meshes_of(name: String, max_tris := 0) -> Array:
	var s: Node = load("res://assets/models/%s/%s.gltf" % [name, name]).instantiate()
	var out := []
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if max_tris > 0:
			var tris := 0
			for si in m.get_surface_count(): tris += (m as ArrayMesh).surface_get_array_index_len(si) / 3
			if tris > max_tris: continue
		var xf := (mi as MeshInstance3D).transform
		if xf.basis.is_equal_approx(Basis.IDENTITY):
			out.append(m)   # keep the imported mesh and its automatic LODs
			continue
		# bake the node's own rotation/scale into a fresh mesh, then rebuild LODs for it
		var im := ImporterMesh.new()
		for si in m.get_surface_count():
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.append_from(m, si, Transform3D(xf.basis, Vector3.ZERO))
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, m.surface_get_material(si))
		im.generate_lods(25.0, 60.0, [])
		out.append(im.get_mesh())
	s.free()
	return out

func scatter_mm(mesh: Mesh, xforms: Array, vis_end := 160.0, shadows := true) -> void:
	if xforms.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = xforms.size()
	for i in xforms.size(): mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm
	mmi.visibility_range_end = vis_end; mmi.visibility_range_end_margin = 20.0; mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

func rock(meshes: Array, pos: Vector3, scale: float, collide := true) -> void:
	var m: Mesh = meshes[rng.randi() % meshes.size()]
	var mi := MeshInstance3D.new(); mi.mesh = m
	mi.transform = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * scale), pos)
	mi.visibility_range_end = 700.0
	add_child(mi)
	if collide and scale * m.get_aabb().size.length() > 1.2:
		if not _hulls.has(m): _hulls[m] = m.create_convex_shape(true, true)
		var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = _hulls[m]
		body.add_child(cs); mi.add_child(body)

## A cliff piece about `size` metres across, sunk by `sink` of its height.
func rock_sized(meshes: Array, x: float, z: float, size: float, sink: float) -> void:
	var m: Mesh = meshes[rng.randi() % meshes.size()]
	var bb := m.get_aabb()
	var sc := size / maxf(0.01, maxf(bb.size.x, bb.size.z))
	var y := Terrain.h(x, z) - bb.size.y * sc * sink - bb.position.y * sc
	var mi := MeshInstance3D.new(); mi.mesh = m
	mi.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(x, y, z))
	mi.visibility_range_end = 900.0
	add_child(mi)

## Allowed spot for wild vegetation?
static func wild(x: float, z: float, max_slope := 0.45) -> bool:
	if Terrain.path_at(x, z) > 0.05: return false
	var hh := Terrain.h(x, z)
	if hh < 1.2: return false
	if Terrain.in_sect(x, z, 1.05): return false
	if Vector2(x, z).distance_to(Terrain.CAMP) < 32.0: return false
	if Vector2(x, z).distance_to(Terrain.SHRINE) < 30.0: return false
	if Vector2(x, z).distance_to(Terrain.SUMMIT) < 34.0: return false
	if Grounds.built_on(x, z): return false
	for q: Array in World.CHESTS: if absf(x - q[1].x) < 3.5 and absf(z - q[1].y) < 3.5: return false
	if absf(x) < 12.0 and z > Terrain.STAIR_TOP.y - 4 and z < Terrain.STAIR_BOT.y + 8: return false
	if Vector2(x, z).distance_to(Vector2(30, 75)) < 16.0: return false
	if Vector2(x, z).length() > 540.0:
		for t in Terrain.settlements(): if Vector2(x, z).distance_to(t.pos) < t.r + 4.0: return false
		if Landmarks.barren(Vector2(x, z)): return false
		for k in ["blood", "fang"]: if Vector2(x, z).distance_to(Terrain.SECT_HOMES[k].pos) < Terrain.RIVAL_R + 4.0: return false
		for v in Vistas.list(): if Vector2(x, z).distance_to(v.pos) < Vistas.R * 1.6: return false
	if 1.0 - Terrain.normal(x, z).y > max_slope: return false
	return true

## What grows behind the sects: [how many trees, [kind, tint, how much of it, share] ..., rocks, undergrowth, its kinds].
const WOODS := {
	righteous = [105, [["broad", Color(1.35, 1.0, 0.34), 0.8, 0.5], ["broad", Color(1.4, 1.3, 0.95), 0.7, 0.2], ["pine", Color.WHITE, 0.0, 0.3]], 34, 1500, ["clump", "clump", "flower", "flower", "shrub"]],
	demonic = [90, [["fir", Color(0.72, 0.55, 1.05), 0.75, 0.45], ["pine", Color(0.7, 0.62, 0.95), 0.75, 0.2], ["broad", Color(1.05, 0.55, 1.4), 0.85, 0.35]], 40, 700, ["fern", "shrub"]],
	beast = [115, [["broad", Color(1.35, 0.78, 0.3), 0.8, 0.4], ["broad", Color(1.3, 0.5, 0.3), 0.8, 0.2], ["pine", Color.WHITE, 0.0, 0.4]], 52, 1500, ["clump", "clump", "fern", "shrub"]],
	blood = [70, [["broad", Color(1.35, 0.3, 0.28), 0.9, 0.6], ["fir", Color(0.72, 0.2, 0.2), 0.85, 0.4]], 40, 600, ["fern", "shrub"]],
	fang = [70, [["pine", Color.WHITE, 0.0, 0.55], ["fir", Color(0.62, 0.62, 0.42), 0.6, 0.45]], 60, 900, ["clump", "shrub"]],
}
## Draws of its own, so that nothing planted anywhere else moves.
func _lands(sets: Dictionary, buckets: Dictionary) -> void:
	if not Domains.on(): return
	var kept := rng; rng = RandomNumberGenerator.new(); rng.seed = 9091; var n := FastNoiseLite.new(); n.seed = 78; n.frequency = 0.014
	var rocks := meshes_of("rock_moss_set_01") + meshes_of("rock_moss_set_02"); var boulders := meshes_of("boulder_01") + meshes_of("stone_01"); var count := 0
	for k: String in WOODS:
		var w: Array = WOODS[k]; var box := Rect2()
		for line: Array in Domains.LANDS[k].ways: for q: Array in line: box = box.expand(Vector2(q[0], q[1])) if box.has_area() else Rect2(Vector2(q[0], q[1]), Vector2.ONE)
		box = box.grow(85.0); var trees := 0; var stones := 0; var low := 0
		for i in 14000:
			if trees >= w[0] and stones >= w[2] and low >= w[3]: break
			var x := rng.randf_range(box.position.x, box.end.x); var z := rng.randf_range(box.position.y, box.end.y)
			if Domains.land_at(x, z, 0.62) != k or x * x + z * z < 640000.0 or not wild(x, z, 0.5) or Terrain.h(x, z) < Terrain.water(x, z) + 0.4 or World.is_bare(x, z) or Domains.stream_at(Vector2(x, z)).x < 6.5: continue
			var y := Terrain.h(x, z); var dense := n.get_noise_2d(x, z) * 0.5 + 0.5 + smoothstep(0.0, 0.4, Domains.field(x, z).x) * 0.25   # thickest along the foot of the mountains
			if trees < w[0] and dense > 0.56 and rng.randf() < 0.5:
				var roll := rng.randf(); for t: Array in w[1]:
					roll -= t[3]
					if roll <= 0.0: tree(t[0], Vector3(x, y - 0.25, z), rng.randf_range(0.8, 1.3), t[1], t[2]); trees += 1; break
			elif stones < w[2] and rng.randf() < 0.06: var big := rng.randf() < 0.4; rock(boulders if big else rocks, Vector3(x, y - 0.25, z), rng.randf_range(0.9, 2.8)); stones += 1
			elif low < w[3]:
				var arr: Array = sets[w[4][rng.randi() % w[4].size()]]; var s := rng.randf_range(0.8, 1.5); buckets[arr[rng.randi() % arr.size()]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y - 0.05, z))); low += 1
		count += trees
	rng = kept; print("trees behind the sects: %d" % count)

func populate() -> void:
	var t0 := Time.get_ticks_msec()
	var n := FastNoiseLite.new(); n.seed = 77; n.frequency = 0.012
	# forests: pines east and on the mountain walls, broadleaf groves in the valley
	var placed := 0
	for i in 9000:
		if placed > 520: break
		var x := rng.randf_range(-460, 460); var z := rng.randf_range(-460, 460)
		var r := Vector2(x, z).length()
		if r > 470: continue
		var dense := n.get_noise_2d(x, z) * 0.5 + 0.5
		var fd := 1.0 - smoothstep(60.0, 150.0, Vector2(x, z).distance_to(Terrain.FOREST))
		var wallz := smoothstep(280.0, 380.0, r)
		var p := maxf(fd * 0.9, wallz * 0.5) + dense * 0.25 - 0.3
		if rng.randf() > p and rng.randf() > 0.06: continue
		if not wild(x, z, 0.62): continue
		var y := Terrain.h(x, z)
		if y > 150.0: continue
		var conifer := fd > 0.3 or wallz > 0.3 or y > 40.0 or rng.randf() < 0.25
		if conifer:
			tree("pine" if rng.randf() < 0.55 else "fir", Vector3(x, y - 0.3, z), rng.randf_range(0.8, 1.25))
		else:
			var tint := Color.WHITE; var amt := 0.0
			var roll := rng.randf()
			if roll < 0.22: tint = Color("e0a83a"); amt = 0.75     # ginkgo gold
			elif roll < 0.38: tint = Color("c4452a"); amt = 0.7   # maple red
			tree("broad", Vector3(x, y - 0.2, z), rng.randf_range(0.8, 1.2), tint, amt)
		placed += 1
	# ornamental blossoming trees in the sect
	# broadleaf scans (the jacaranda scan's fine twigs vanished at the half-res PS2 look)
	var bi := 0
	for p: Vector2 in World.SECT_BLOSSOMS:
		# untinted like the forest's broadleaves (a pale blossom tint washed the leaf cards out into bare-looking twigs);
		# every other one turns ginkgo gold like the autumn trees outside the walls
		tree("broad", Vector3(p.x, Terrain.h(p.x, p.y) + 0.6, p.y), rng.randf_range(1.6, 1.8), Color("e0a83a") if bi % 2 == 1 else Color.WHITE, 0.75 if bi % 2 == 1 else 0.0)
		bi += 1
	for p: Vector2 in World.SECT_PINES:
		tree("pine", Vector3(p.x, Terrain.h(p.x, p.y) + 0.6, p.y), rng.randf_range(0.95, 1.1))
	# the outer lands: woods thickest away from the roads and the settlements
	var outer := 0
	for i in 9000:
		if outer > 460: break
		var a := rng.randf() * TAU; var r := rng.randf_range(540.0, 800.0)
		var x := cos(a) * r; var z := sin(a) * r
		var dense := n.get_noise_2d(x, z) * 0.5 + 0.5
		if rng.randf() > dense * 0.8 - 0.1 and rng.randf() > 0.04: continue
		if not wild(x, z, 0.62): continue
		var y := Terrain.h(x, z)
		if y > 150.0: continue
		var conifer := y > 40.0 or rng.randf() < 0.5
		if conifer: tree("pine" if rng.randf() < 0.55 else "fir", Vector3(x, y - 0.3, z), rng.randf_range(0.8, 1.25))
		else:
			var roll := rng.randf()
			tree("broad", Vector3(x, y - 0.2, z), rng.randf_range(0.8, 1.2), Color("c4452a") if roll < 0.25 else Color.WHITE, 0.7 if roll < 0.25 else 0.0)
		outer += 1
	placed += outer
	print("trees: %d in %d ms" % [placed, Time.get_ticks_msec() - t0])

	# rocks
	var rocks := meshes_of("rock_moss_set_01") + meshes_of("rock_moss_set_02")
	var boulders := meshes_of("boulder_01") + meshes_of("stone_01")
	var cliffs := boulders    # rock_face_01 is a one-sided facade scan: it showed as flat slabs on the hill
	for i in 260:
		var x := rng.randf_range(-440, 440); var z := rng.randf_range(-440, 440)
		if not wild(x, z, 0.9): continue
		var big := rng.randf() < 0.3
		rock(boulders if big else rocks, Vector3(x, Terrain.h(x, z) - 0.25, z), rng.randf_range(0.8, 2.6) if big else rng.randf_range(1.0, 3.0))
	for i in 220:
		var a := rng.randf() * TAU; var rr := rng.randf_range(540.0, 800.0)
		var x := cos(a) * rr; var z := sin(a) * rr
		if not wild(x, z, 0.9): continue
		var big := rng.randf() < 0.35
		rock(boulders if big else rocks, Vector3(x, Terrain.h(x, z) - 0.25, z), rng.randf_range(0.8, 2.6) if big else rng.randf_range(1.0, 3.0))
	# cliff dressing around the sect plateau rim and the summit
	for i in 70:
		var a := rng.randf() * TAU
		if absf(angle_difference(a, PI * 0.5)) < 0.35: continue   # keep the stairway clear
		var size := rng.randf_range(5.0, 11.0)
		var e := 1.1 + size * 0.5 / Terrain.SECT_R.y
		var x := Terrain.SECT.x + cos(a) * Terrain.SECT_R.x * e; var z := Terrain.SECT.y + sin(a) * Terrain.SECT_R.y * e
		rock_sized(cliffs, x, z, size, 0.45)
	var road := atan2(305.0 - Terrain.SUMMIT.y, 45.0 - Terrain.SUMMIT.x)
	for i in 30:
		var a := rng.randf() * TAU
		if absf(angle_difference(a, road)) < 0.45: continue      # keep the summit road clear
		var size := rng.randf_range(5.0, 10.0)
		var r := 41.0 + size * 0.5
		var x := Terrain.SUMMIT.x + cos(a) * r; var z := Terrain.SUMMIT.y + sin(a) * r
		rock_sized(cliffs, x, z, size, 0.7)

	# undergrowth: ferns in the forest, shrubs, grass clumps and flowers in meadows
	var sets := {fern = plants("fern_02"), shrub = plants("shrub_02") + plants("shrub_04", 12000), clump = plants("grass_medium_01") + plants("grass_medium_02"),
		flower = plants("dandelion_01", 6000) + plants("celandine_01", 6000)}
	var buckets := {}
	for kind in sets:
		for m in sets[kind]: buckets[m] = []
	for i in 26000:
		var x := rng.randf_range(-420, 420); var z := rng.randf_range(-420, 420)
		if not wild(x, z, 0.5): continue
		var fd := 1.0 - smoothstep(60.0, 150.0, Vector2(x, z).distance_to(Terrain.FOREST))
		var kind: String
		var r := rng.randf()
		if fd > 0.4: kind = "fern" if r < 0.6 else ("shrub" if r < 0.8 else "clump")
		else: kind = "clump" if r < 0.55 else ("flower" if r < 0.85 else ("shrub" if r < 0.95 else "fern"))
		var arr: Array = sets[kind]; var m: Mesh = arr[rng.randi() % arr.size()]
		var s := rng.randf_range(0.7, 1.4) * (1.6 if kind == "shrub" else 1.0)
		buckets[m].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, Terrain.h(x, z) - 0.05, z)))
	for i in 14000:   # the outer lands, a little sparser
		var a := rng.randf() * TAU; var rr := rng.randf_range(540.0, 790.0)
		var x := cos(a) * rr; var z := sin(a) * rr
		if not wild(x, z, 0.5): continue
		var r := rng.randf()
		var kind: String = "clump" if r < 0.5 else ("flower" if r < 0.75 else ("shrub" if r < 0.9 else "fern"))
		var arr: Array = sets[kind]; var m: Mesh = arr[rng.randi() % arr.size()]
		var s := rng.randf_range(0.7, 1.4) * (1.6 if kind == "shrub" else 1.0)
		buckets[m].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, Terrain.h(x, z) - 0.05, z)))
	_lands(sets, buckets)
	# split into 64 m tiles: a MultiMesh's visibility range is measured from the centre of its bounds, so one valley-wide
	# batch only ever showed near the valley's middle; and a tile is drawn at one level of detail, by its nearest edge
	for m in buckets:
		var tiles := {}
		for xf: Transform3D in buckets[m]:
			var key := Vector2i(floori(xf.origin.x / 64.0), floori(xf.origin.z / 64.0))
			if not tiles.has(key): tiles[key] = []
			tiles[key].append(xf)
		for key in tiles: scatter_mm(m, tiles[key], 150.0, false)
	print("flora done in %d ms" % (Time.get_ticks_msec() - t0))

	grass = GrassField.new(); grass.macro = macro_tex; add_child(grass)


class GrassField extends Node3D:
	## Streams MultiMesh cells of grass blades in a radius around the camera.
	const CELL := 16.0
	const RADIUS := 6        # cells (~90 m)
	const PER_CELL := 420    # clumps
	var macro: Texture2D
	var cells := {}          # Vector2i -> MultiMeshInstance3D
	var pool: Array[MultiMeshInstance3D] = []
	var blade: ArrayMesh
	var mat: ShaderMaterial
	var _queue: Array[Vector2i] = []
	var density := 1.0
	var _at := Vector2i(99999, 0)

	func _ready() -> void:
		blade = _blade_mesh()
		mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/grass.gdshader")
		mat.set_shader_parameter("macro", macro); mat.set_shader_parameter("lands", Domains.tint()); mat.set_shader_parameter("blight", World.blight); mat.set_shader_parameter("snow_zone", Vector3(60, 300, 120) if World.valley_remake else Vector3.ZERO)
		mat.set_shader_parameter("clump_tex", _clump_tex())
		mat.set_shader_parameter("fade_start", (RADIUS - 1.5) * CELL); mat.set_shader_parameter("fade_end", (RADIUS - 0.3) * CELL)

	## Two crossed quads, 1 wide and 1 tall, rooted at the origin.
	func _blade_mesh() -> ArrayMesh:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 2:
			var a := k * PI * 0.5 + 0.4
			var dx := Vector3(cos(a), 0, sin(a)) * 0.5
			var q := [[-dx, Vector2(0, 1)], [dx, Vector2(1, 1)], [dx + Vector3.UP, Vector2(1, 0)], [-dx + Vector3.UP, Vector2(0, 0)]]
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP); st.set_uv(q[i][1]); st.add_vertex(q[i][0])
		return st.commit()

	## A 64 px clump of tapered blades (R: shade variation, A: coverage).
	func _clump_tex() -> ImageTexture:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var r := RandomNumberGenerator.new(); r.seed = 17
		for b in 22:
			var x0 := r.randf_range(6, 58); var lean := r.randf_range(-14, 14); var top := r.randf_range(6, 30)
			var shade := r.randf_range(0.4, 1.0)
			for y in range(int(top), 64):
				var t := (64.0 - y) / (64.0 - top)
				var x := x0 + lean * t * t
				var w := 1.8 * (1.0 - t) + 0.4
				for xi in range(int(x - w), int(x + w) + 1):
					if xi >= 0 and xi < 64: img.set_pixel(xi, y, Color(shade, 0, 0, 1))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)

	func _build(c: Vector2i, mmi: MultiMeshInstance3D) -> void:
		var buf := grow(c); var mm := mmi.multimesh
		mm.instance_count = 0
		mm.instance_count = buf.size() / 12
		if buf.size() > 0: mm.buffer = buf
		mmi.custom_aabb = AABB(Vector3(c.x * CELL, -50, c.y * CELL), Vector3(CELL, 400, CELL))

	## Where the clumps of a cell stand: twelve numbers each, as a MultiMesh wants them.
	func grow(c: Vector2i) -> PackedFloat32Array:
		var r := RandomNumberGenerator.new(); r.seed = hash(c)
		var buf := PackedFloat32Array(); buf.resize(int(PER_CELL * density) * 12)
		var n := 0
		var ox := c.x * CELL; var oz := c.y * CELL; var stony := absf(ox) + absf(oz) > 500.0
		var bare: Array = (World.bare + World.mown).filter(func(q): return (q[0] as Vector2).distance_to(Vector2(ox + CELL * 0.5, oz + CELL * 0.5)) < q[1] + CELL * 0.75)
		for i in int(PER_CELL * density):
			var x := ox + r.randf() * CELL; var z := oz + r.randf() * CELL
			var hh := Terrain.h(x, z)
			if hh < 0.9 or hh < Terrain.water(x, z) + 0.1: continue
			if Terrain.road(x, z) > 0.16 or (stony and Landmarks.barren(Vector2(x, z))): continue   # nothing grows where people walk, or in the stone forest
			var sp := Terrain.splat.get_pixel(clampi(int((x + Terrain.HALF) / Terrain.RES), 0, Terrain.N - 1), clampi(int((z + Terrain.HALF) / Terrain.RES), 0, Terrain.N - 1))
			var keep := 1.0 - sp.r * 1.4 - sp.b * 2.0 - sp.a * 2.0 - sp.g * 0.75
			if Terrain.in_sect(x, z, 1.02): continue   # paved compound: no grass at all
			if Vector2(x - Terrain.SUMMIT.x, z - Terrain.SUMMIT.y).length() < 42.0: continue
			if not bare.is_empty() and bare.any(func(q): return (q[0] as Vector2).distance_squared_to(Vector2(x, z)) < q[1] * q[1]): continue
			if r.randf() > keep: continue
			var nrm := Terrain.normal(x, z)
			if nrm.y < 0.8: continue
			var s := r.randf_range(0.35, 0.7) * (1.0 + (1.0 - sp.g) * 0.3)
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s * r.randf_range(1.1, 1.6), s, s * r.randf_range(1.1, 1.6)))
			var k := n * 12
			buf[k] = b.x.x; buf[k + 1] = b.y.x; buf[k + 2] = b.z.x; buf[k + 3] = x
			buf[k + 4] = b.x.y; buf[k + 5] = b.y.y; buf[k + 6] = b.z.y; buf[k + 7] = hh - 0.03
			buf[k + 8] = b.x.z; buf[k + 9] = b.y.z; buf[k + 10] = b.z.z; buf[k + 11] = z
			n += 1
		return buf.slice(0, n * 12)

	func _process(_dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null: return
		var p := cam.global_position
		var pl = get_tree().get_first_node_in_group("player")
		mat.set_shader_parameter("player", pl.global_position if pl else p)
		var cc := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if cc == _at and _queue.is_empty(): return   # same cell, all built
		_at = cc
		var want := {}
		for dz in range(-RADIUS, RADIUS + 1):
			for dx in range(-RADIUS, RADIUS + 1):
				if dx * dx + dz * dz > RADIUS * RADIUS: continue
				want[cc + Vector2i(dx, dz)] = true
		for c in cells.keys():
			if not want.has(c):
				var m: MultiMeshInstance3D = cells[c]; m.visible = false; pool.append(m); cells.erase(c)
		for c in want:
			if not cells.has(c) and not _queue.has(c): _queue.append(c)
		_queue.sort_custom(func(a, b): return (a - cc).length_squared() < (b - cc).length_squared())
		var budget := 6
		while budget > 0 and not _queue.is_empty():
			var c: Vector2i = _queue.pop_front()
			if not want.has(c) or cells.has(c): continue
			var mmi: MultiMeshInstance3D
			if pool.is_empty():
				mmi = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = blade
				mmi.multimesh = mm; mmi.material_override = mat; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mmi)
			else:
				mmi = pool.pop_back()
			_build(c, mmi); mmi.visible = true; cells[c] = mmi
			budget -= 1
