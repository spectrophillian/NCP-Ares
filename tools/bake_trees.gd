extends SceneTree
## Bakes light distance versions of the tree scans: godot --headless --path . -s tools/bake_trees.gd [-- only=pine_tree_01_0]
## Writes assets/models/trees/<name>.res, which Flora loads in place of the glTF scans.
##
## The scans are made of thousands of separate leaves and needles (a pine: 14,000 pieces, 232,000 triangles). The importer
## can't thin those out, so every pine within ~120 m was drawn in full. Here the leaf surfaces get detail levels of their own:
## first each piece as a simple outline, then fewer and fewer pieces, each made larger so a crown always covers the same area.
## Bark is simplified with its texture seams welded, which the importer won't do either. Level 0 has every leaf and needle,
## as a simple outline: a tree is at level 0 whenever you are under its crown, and the raw scan cost 345,000 triangles there.

const OUT := "res://assets/models/trees/"
## Distance (m) at which a level takes over, for a tree at scale 1 with the default detail setting (28 px at 1920x1080),
## and the share of the pieces it keeps
const LEAF := [[0.0, 1.0], [14.0, 0.4], [30.0, 0.17], [52.0, 0.08], [90.0, 0.04], [170.0, 0.02]]
const NEEDLE := [[0.0, 0.999], [8.0, 0.5], [18.0, 0.2], [32.0, 0.09], [54.0, 0.045], [95.0, 0.022], [180.0, 0.011]]
const WOOD := [[0.0, 0.35], [12.0, 0.15], [26.0, 0.07], [50.0, 0.03], [100.0, 0.012]]
const TRUNK := [[0.0, 0.15], [20.0, 0.07], [45.0, 0.03], [100.0, 0.012]]   # at 0.15 the bark is within 4 mm of the scan
const BOUGHS := [[7.0, 1.0], [18.0, 0.7], [40.0, 0.4], [80.0, 0.2], [150.0, 0.1]]   # share of separate branches kept, biggest first (the crown hides the rest)
var fov := 62.0
var _done := false

func edge_for(dist: float) -> float:   # the engine's rule (mesh_surface_get_lod): use a level once edge / (distance * view width) < px / 1920
	return dist * 2.0 * tan(deg_to_rad(fov) * 0.5) * 16.0 / 9.0 * 28.0 / 1920.0

func _init() -> void:
	process_frame.connect(func(): if not _done: quit(1))   # after a script error, don't sit there
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for kind in ["pine_tree_01_0", "pine_tree_01_1", "pine_tree_01_2", "fir_tree_01_0", "fir_tree_01_1", "fir_tree_01_2", "island_tree_01_0", "island_tree_02_0", "tree_small_02_0", "jacaranda_tree_0"]:
		if only != "" and kind != only: continue
		var t := Time.get_ticks_msec()
		var s: Node = load("res://assets/models/%s/%s.gltf" % [kind.substr(0, kind.length() - 2), kind]).instantiate()
		var mis := s.find_children("*", "MeshInstance3D", true, false)
		assert(mis.size() == 1)
		var src: Mesh = mis[0].mesh; var xf: Transform3D = mis[0].transform
		assert(xf.is_equal_approx(Transform3D.IDENTITY))
		var out := ArrayMesh.new()
		for i in src.get_surface_count():
			var mat := src.surface_get_material(i) as BaseMaterial3D; var nm := mat.resource_name.to_lower()
			var arr := src.surface_get_arrays(i); var line: String
			var lods: Dictionary
			if "twig" in nm or "leaves" in nm: lods = _leafy(arr, NEEDLE if "twig" in nm else LEAF)
			else: lods = _wood(arr, arr[Mesh.ARRAY_INDEX], TRUNK if "trunk" in nm or nm in ["island_tree_01", "island_tree_02"] else WOOD)
			line = "   %-28s %6d" % [nm, arr[Mesh.ARRAY_INDEX].size() / 3]
			var ks := lods.keys(); ks.sort()
			for k in ks: line += "  > %d" % (lods[k].size() / 3)
			print(line)
			var base: PackedInt32Array = lods[0.0]; lods.erase(0.0)
			var pk := _pack(arr, base, lods)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pk[0], [], pk[1])
			var m := mat.duplicate() as BaseMaterial3D; m.resource_name = mat.resource_name   # textures stay references to the imported files
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED   # the textures are JPEGs: nothing in them is see-through
			out.surface_set_material(i, m)
		ResourceSaver.save(out, OUT + kind + ".res", ResourceSaver.FLAG_COMPRESS)
		s.free()
		print("%s baked in %.1f s, %.1f MB" % [kind, (Time.get_ticks_msec() - t) / 1000.0, FileAccess.get_file_as_bytes(OUT + kind + ".res").size() / 1e6])
	for kind in ["fern_02", "shrub_02", "shrub_04", "grass_medium_01", "grass_medium_02", "dandelion_01", "celandine_01"]:
		if only != "" and kind != only: continue
		_plants(kind)
	_done = true; quit()

## Meadow and forest-floor plants: the same treatment, but level 0 is already the outline version. They stand in 64 m
## tiles that share one level, and the tile around you always gets level 0, so a 30 cm tuft used to cost up to 6,400 triangles.
const PLANT := [[4.0, 0.5], [18.0, 0.22], [40.0, 0.1], [85.0, 0.05]]
const SHRUB := [[6.0, 1.0], [10.0, 0.5], [20.0, 0.22], [40.0, 0.1], [85.0, 0.05]]
const BENT := 12   # triangles for a shrub leaf up close: they curl, and an outline of four straightens them
func _plants(kind: String) -> void:
	var s: Node = load("res://assets/models/%s/%s.gltf" % [kind, kind]).instantiate(); var n := 0; var line := ""
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var out := ArrayMesh.new(); var src := 0
		for i in mi.mesh.get_surface_count():
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.append_from(mi.mesh, i, Transform3D(mi.transform.basis, Vector3.ZERO))
			var arr := st.commit_to_arrays(); src += arr[Mesh.ARRAY_INDEX].size() / 3
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var leaves := []; var stems := []; var to := _weld(v); var hist := {}
			for p: PackedInt32Array in _pieces(v, arr[Mesh.ARRAY_INDEX], to):
				var f := _flat(p, v); hist[snappedf(f, 0.2)] = hist.get(snappedf(f, 0.2), 0) + 1
				if f < 0.45: stems.append(p); continue
				for part in (_split(p, uv) if p.size() / 3 > 40 else [p]):
					var q := _piece(part, v); leaves.append(q)
					var fine := _simplify(v, part, to, BENT * 3) if kind.begins_with("shrub") and part.size() / 3 > BENT * 2 else PackedInt32Array()
					q.near = fine if fine.size() >= 12 and fine.size() <= BENT * 6 else q.hexa
			var plan := SHRUB if kind.begins_with("shrub") else PLANT
			var base := PackedInt32Array(); var all := PackedInt32Array()
			for p in stems: all.append_array(p)
			if stems.size(): base = _simplify(v, all, to, int(all.size() * 0.3))
			for q in leaves: base.append_array(q.near)
			var lods := _thin(arr, leaves, plan, _wood_steps(v, stems, to, plan, 0.6) if stems.size() else [])
			if n == 0: line += " flatness %s, %d stems;" % [hist, stems.size()]
			line += "  %d>%d" % [src, base.size() / 3]
			for k in lods: line += ">%d" % (lods[k].size() / 3)
			var pk := _pack(arr, base, lods)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pk[0], [], pk[1])
			var mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var m := mat.duplicate() as BaseMaterial3D; m.resource_name = mat.resource_name; m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			out.surface_set_material(i, m)
		out.set_meta("source_tris", src)
		ResourceSaver.save(out, OUT + "%s_%02d.res" % [kind, n], ResourceSaver.FLAG_COMPRESS); n += 1
	s.free()
	print("%s: %d plants %s" % [kind, n, line])

## Keep only the vertices some level uses, those of the coarsest levels first. Returns [arrays, levels].
func _pack(arr: Array, base: PackedInt32Array, lods: Dictionary) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var u = arr[Mesh.ARRAY_TEX_UV]; var t = arr[Mesh.ARRAY_TANGENT]   # some twigs have neither
	var pv := PackedVector3Array(); var pn := PackedVector3Array(); var pt := PackedFloat32Array(); var pu := PackedVector2Array()
	var map := PackedInt32Array(); map.resize(v.size()); map.fill(-1)
	var ks := lods.keys(); ks.sort(); ks.reverse()
	var out := []
	for li: PackedInt32Array in ks.map(func(k): return lods[k]) + [base]:
		var o := PackedInt32Array(); o.resize(li.size())
		for i in li.size():
			var j := li[i]
			if map[j] < 0:
				map[j] = pv.size(); pv.append(v[j]); pn.append(n[j])
				if u != null: pu.append(u[j])
				if t != null: for e in 4: pt.append(t[j * 4 + e])
			o[i] = map[j]
		out.append(o)
	var pack := []; pack.resize(Mesh.ARRAY_MAX)
	pack[Mesh.ARRAY_VERTEX] = pv; pack[Mesh.ARRAY_NORMAL] = pn; pack[Mesh.ARRAY_TANGENT] = pt if t != null else null; pack[Mesh.ARRAY_TEX_UV] = pu if u != null else null; pack[Mesh.ARRAY_INDEX] = out[-1]
	var l2 := {}
	for i in ks.size(): l2[ks[i]] = out[i]
	return [pack, l2]

## Weld vertices that share a position, so pieces and simplification ignore texture seams.
func _weld(v: PackedVector3Array) -> PackedInt32Array:
	var seen := {}; var to := PackedInt32Array(); to.resize(v.size())
	for i in v.size():
		var k := Vector3i((v[i] * 20000.0).round())
		if not seen.has(k): seen[k] = i
		to[i] = seen[k]
	return to

func _simplify(v: PackedVector3Array, idx: PackedInt32Array, to: PackedInt32Array, count: int) -> PackedInt32Array:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var map := {}; var back := PackedInt32Array(); var w := PackedInt32Array()
	for i in idx:
		var k := to[i]
		if not map.has(k): map[k] = back.size(); back.append(k); st.add_vertex(v[k])
		w.append(map[k])
	for i in w: st.add_index(i)
	var r := st.generate_lod(1e9, maxi(3, count / 3 * 3))
	var o := PackedInt32Array(); o.resize(r.size())
	for i in r.size(): o[i] = back[r[i]]
	return o

## Connected pieces of a surface, each a list of triangle corners.
func _pieces(v: PackedVector3Array, idx: PackedInt32Array, to: PackedInt32Array) -> Array:
	var par := PackedInt32Array(); par.resize(v.size())
	for i in par.size(): par[i] = i
	for t in range(0, idx.size(), 3):
		var a := to[idx[t]]
		while par[a] != a: par[a] = par[par[a]]; a = par[a]
		for k in [1, 2]:
			var b := to[idx[t + k]]
			while par[b] != b: par[b] = par[par[b]]; b = par[b]
			if a != b: par[b] = a
	var pieces := {}
	for t in range(0, idx.size(), 3):
		var a := to[idx[t]]
		while par[a] != a: a = par[a]
		if not pieces.has(a): pieces[a] = PackedInt32Array()
		var p: PackedInt32Array = pieces[a]; p.append(idx[t]); p.append(idx[t + 1]); p.append(idx[t + 2]); pieces[a] = p
	var out := []
	for p: PackedInt32Array in pieces.values():
		var ar := 0.0
		for t in range(0, p.size(), 3): ar += (v[p[t + 1]] - v[p[t]]).cross(v[p[t + 2]] - v[p[t]]).length()
		out.append([ar, p])
	out.sort_custom(func(x, y): return x[0] > y[0])
	return out.map(func(x): return x[1])

## The largest pieces (by surface area) worth drawing at this distance.
func _biggest(ps: Array, dist: float) -> PackedInt32Array:
	var share := 1.0
	for b in BOUGHS: if dist >= b[0]: share = b[1]
	var o := PackedInt32Array()
	for i in int(ceil(ps.size() * share)): o.append_array(ps[i])
	return o

func _wood(arr: Array, idx: PackedInt32Array, plan: Array) -> Dictionary:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var to := _weld(v)
	var lods := {}; var last := idx.size(); var ps := _pieces(v, idx, to)
	for l in plan:
		var r := _simplify(v, _biggest(ps, l[0]), to, int(idx.size() * l[1]))
		if r.size() > 0 and r.size() < last * 0.8: lods[edge_for(l[0])] = r; last = r.size()
	return lods

func _leafy(arr: Array, plan: Array) -> Dictionary:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var to := _weld(v)
	# leaves and needles are small; the rest of the surface (twig wood, cones) is simplified like bark
	var small := []; var wood := []; var kept := 0; var closed := 0
	for p: PackedInt32Array in _pieces(v, idx, to):
		var lo := v[p[0]]; var hi := lo
		for i in p: lo = lo.min(v[i]); hi = hi.max(v[i])
		if p.size() / 3 > 6 and _flat(p, v) < 0.45: wood.append(p); kept += 1; closed += 1
		elif plan == LEAF and p.size() / 3 > 40 and p.size() / 3 <= 200 and lo.distance_to(hi) < 0.9:
			for leaf in _split(p, uv): small.append(_piece(leaf, v))   # several leaves on one stem
		elif p.size() / 3 <= 60 and lo.distance_to(hi) < 0.7: small.append(_piece(p, v))
		else: wood.append(p); kept += 1
	print("      %d leaves or needles, %d twigs and cones (%d by shape)" % [small.size(), kept, closed])
	var wl := _wood_steps(v, wood, to, plan)
	return _thin(arr, small, plan, wl)

## Detail levels that keep a shrinking share of the leaves, enlarged to cover the same area. Adds their vertices to `arr`;
## `wl` holds what else each level draws (twigs).
func _thin(arr: Array, small: Array, plan: Array, wl := []) -> Dictionary:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var tan_: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]; var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in range(small.size() - 1, 0, -1):   # shuffle: each level then keeps the first share of the list
		var j := rng.randi() % (i + 1); var x = small[i]; small[i] = small[j]; small[j] = x
	var lods := {}
	for li in plan.size():
		var share: float = plan[li][1]; var o := PackedInt32Array(wl[li]) if wl.size() else PackedInt32Array()
		var n := int(ceil(small.size() * share))
		for i in n:
			var q: Dictionary = small[i]
			if share >= 1.0:   # same leaf, its outline drawn with four triangles
				for k in q.hexa: o.append(k)
				continue
			# a diamond through the piece's tips and widest points, enlarged to stand in for its neighbours
			var need: float = q.area / share / maxf(1e-7, q.darea)
			var ws := minf(need, maxf(1.0, 0.45 * q.len / maxf(1e-5, q.wid)))   # first wider, up to a leaf-like shape,
			var ls := sqrt(need / ws)                                            # then larger all round
			var base := v.size()
			for k in 4:
				var s: int = q.dia[k]; var d: Vector3 = v[s] - q.c
				var al: float = d.dot(q.ax); var wd: float = d.dot(q.sd)
				v.append(q.c + q.ax * al * ls + q.sd * wd * ws * ls + (d - q.ax * al - q.sd * wd)); nrm.append(nrm[s]); uv.append(uv[s])
				for e in 4: tan_.append(tan_[s * 4 + e])
			o.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		lods[edge_for(plan[li][0])] = o
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nrm; arr[Mesh.ARRAY_TANGENT] = tan_; arr[Mesh.ARRAY_TEX_UV] = uv
	for k in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2]: arr[k] = null
	return lods

func _wood_steps(v: PackedVector3Array, ps: Array, to: PackedInt32Array, plan: Array, k := 2.5) -> Array:
	var out := []; var last := PackedInt32Array(); var total := 0
	for p in ps: last.append_array(p)
	total = last.size()
	for l in plan:
		if total == 0: out.append(PackedInt32Array()); continue
		var share := clampf(k / maxf(5.0, l[0]), 0.012, 1.0) if k > 1.0 else clampf(k / float(l[0]), 0.012, 1.0)
		var r := _simplify(v, _biggest(ps, l[0]), to, int(total * share))
		if r.size() == 0 or r.size() > last.size(): r = last
		out.append(r); last = r
	return out

## 1 for a flat piece (a leaf), near 0 for a closed one (a stem, a cone, a seed head), whose faces point every way.
func _flat(p: PackedInt32Array, v: PackedVector3Array) -> float:
	var sum := Vector3.ZERO; var tot := 0.0
	for t in range(0, p.size(), 3):
		var x := (v[p[t + 1]] - v[p[t]]).cross(v[p[t + 2]] - v[p[t]]); sum += x; tot += x.length()
	return sum.length() / maxf(tot, 1e-12)

## Split a cluster into its leaves: each lies on its own patch of the texture, so group the triangles by where they sit there.
func _split(p: PackedInt32Array, uv: PackedVector2Array) -> Array:
	var n := p.size() / 3; var k := maxi(2, n / 14); var at := PackedVector2Array()
	for t in n: at.append((uv[p[t * 3]] + uv[p[t * 3 + 1]] + uv[p[t * 3 + 2]]) / 3.0)
	var cs := PackedVector2Array([at[0]])
	while cs.size() < k:   # start from points far from each other
		var bi := 0; var bd := -1.0
		for t in n:
			var d := 1e9
			for c in cs: d = minf(d, at[t].distance_squared_to(c))
			if d > bd: bd = d; bi = t
		cs.append(at[bi])
	var own := PackedInt32Array(); own.resize(n)
	for step in 8:
		var sum := []; sum.resize(k); sum.fill(Vector2.ZERO); var num := []; num.resize(k); num.fill(0)
		for t in n:
			var bd := 1e9
			for c in k:
				var d := at[t].distance_squared_to(cs[c])
				if d < bd: bd = d; own[t] = c
			sum[own[t]] += at[t]; num[own[t]] += 1
		for c in k: if num[c] > 0: cs[c] = sum[c] / num[c]
	var out := []; out.resize(k)
	for c in k: out[c] = PackedInt32Array()
	for t in n:
		var o: PackedInt32Array = out[own[t]]; o.append(p[t * 3]); o.append(p[t * 3 + 1]); o.append(p[t * 3 + 2]); out[own[t]] = o
	return out.filter(func(x): return x.size() > 0)

## Measure a leaf: its long axis, width, area seen face-on, a six-point outline and a four-point diamond (all existing vertices).
func _piece(p: PackedInt32Array, v: PackedVector3Array) -> Dictionary:
	var c := Vector3.ZERO; var n := Vector3.ZERO; var tot := 0.0
	for t in range(0, p.size(), 3):
		var x := (v[p[t + 1]] - v[p[t]]).cross(v[p[t + 2]] - v[p[t]]); var ar := x.length()
		if x.dot(n) < 0.0: x = -x
		n += x; tot += ar; c += (v[p[t]] + v[p[t + 1]] + v[p[t + 2]]) / 3.0 * ar
	c = c / maxf(tot, 1e-12); n = n.normalized() if n.length() > 1e-12 else Vector3.UP
	var e0 := p[0]; var far := -1.0
	for i in p:
		var d := v[i].distance_squared_to(c)
		if d > far: far = d; e0 = i
	var e1 := e0; far = -1.0
	for i in p:
		var d := v[i].distance_squared_to(v[e0])
		if d > far: far = d; e1 = i
	var ax := (v[e1] - v[e0]).normalized(); var sd := n.cross(ax).normalized(); var ln := v[e0].distance_to(v[e1])
	var L := [e0, e0, e0]; var R := [e0, e0, e0]; var lm := [-1e9, -1e9, -1e9]; var rm := [-1e9, -1e9, -1e9]   # widest: near half, far half, whole
	var mid := (v[e0] + v[e1]) * 0.5
	for i in p:
		var d := v[i] - mid; var w := d.dot(sd); var h := 0 if d.dot(ax) < 0.0 else 1
		for k: int in [h, 2]:
			if w > lm[k]: lm[k] = w; L[k] = i
			if -w > rm[k]: rm[k] = -w; R[k] = i
	var dia := [e0, L[2], e1, R[2]]
	var darea := absf((v[L[2]] - v[R[2]]).dot(sd)) * ln * 0.5
	return {c = c, ax = ax, sd = sd, len = ln, wid = maxf(lm[2] + rm[2], 1e-5), area = tot * 0.5, darea = darea, dia = dia,
		hexa = PackedInt32Array([e0, L[0], L[1], e0, L[1], e1, e0, e1, R[1], e0, R[1], R[0]])}
