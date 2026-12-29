class_name Crossbow
## A Song army hand crossbow (nu), after the Wujing Zongyao: a wooden tiller, a short composite bow lashed across its head,
## a bronze trigger box and a stirrup for the foot. One mesh with vertex colours, one draw call, shared by every soldier.
## Built for the fist: the grip is at the origin along +Y, the bolt leaves along +X, the bow lies along Z.
static var _mesh: ArrayMesh
static var _bolt: ArrayMesh
static var _mat: StandardMaterial3D
static var _quiver: ArrayMesh

static func build() -> Node3D:
	if _mesh == null:
		var st := _begin()
		var wood := Color("5a3a22"); var dark := Color("2b1c12"); var bronze := Color("8a6a34"); var horn := Color("3a2c22"); var cord := Color("b8a888")
		_box(st, Vector3(0.0, -0.045, 0.0), Vector3(0.036, 0.11, 0.03), dark)                    # grip
		_box(st, Vector3(0.10, 0.045, 0.0), Vector3(0.74, 0.042, 0.04), wood)                    # tiller
		_box(st, Vector3(-0.26, 0.03, 0.0), Vector3(0.10, 0.066, 0.044), wood)                   # butt
		_box(st, Vector3(0.01, 0.06, 0.0), Vector3(0.11, 0.036, 0.046), bronze)                  # trigger box
		_box(st, Vector3(-0.012, 0.092, 0.0), Vector3(0.012, 0.045, 0.012), bronze)              # sight
		_box(st, Vector3(0.43, 0.045, 0.0), Vector3(0.05, 0.062, 0.062), cord)                   # lashing
		for s: float in [-1.0, 1.0]:
			var q := [Vector3(0.44, 0.05, 0.0), Vector3(0.425, 0.05, 0.15 * s), Vector3(0.375, 0.05, 0.28 * s), Vector3(0.30, 0.05, 0.37 * s), Vector3(0.315, 0.05, 0.40 * s)]
			for i in 4: _rod(st, q[i], q[i + 1], [0.026, 0.022, 0.017, 0.012][i], horn)          # limb, drawn back
			_rod(st, q[3], Vector3(0.05, 0.072, 0.0), 0.004, cord)                               # string on the nut
			_rod(st, Vector3(0.47, 0.045, 0.025 * s), Vector3(0.55, 0.045, 0.045 * s), 0.007, dark)
		_rod(st, Vector3(0.55, 0.045, -0.045), Vector3(0.55, 0.045, 0.045), 0.007, dark)         # stirrup
		_mesh = st.commit()
	var n := Node3D.new(); n.name = "Crossbow"; n.add_child(_inst(_mesh)); return n

## The bolt, pointing along -Z.
static func quarrel() -> Node3D:
	if _bolt == null:
		var st := _begin()
		_rod(st, Vector3(0, 0, 0.3), Vector3(0, 0, -0.28), 0.011, Color("8a6a44"))
		_rod(st, Vector3(0, 0, -0.27), Vector3(0, 0, -0.36), 0.02, Color("9aa0a6"))
		_box(st, Vector3(0, 0, 0.24), Vector3(0.075, 0.004, 0.11), Color("c8c0b0")); _box(st, Vector3(0, 0, 0.24), Vector3(0.004, 0.075, 0.11), Color("c8c0b0"))
		_bolt = st.commit()
	var n := _inst(_bolt); n.scale = Vector3.ONE * 1.35; return n

## A lacquered bolt case with a dozen bolts in it, worn at the hip: mouth up, +Z the way its wearer looks.
static func quiver() -> Node3D:
	if _quiver == null:
		var st := _begin(); var hide := Color("4a2f1e"); var trim := Color("8a6a34"); var shaft := Color("8a6a44"); var vane := Color("c8c0b0")
		_box(st, Vector3(0, -0.12, 0), Vector3(0.085, 0.36, 0.15), hide); _box(st, Vector3(0, 0.05, 0), Vector3(0.097, 0.03, 0.162), trim); _box(st, Vector3(0, -0.28, 0), Vector3(0.093, 0.03, 0.158), trim); _box(st, Vector3(0, -0.12, 0.0), Vector3(0.097, 0.02, 0.162), trim)
		for i in 8:
			var p := Vector3(-0.022 + 0.044 * (i % 2), 0.06, -0.054 + 0.036 * (i / 2)); var top := p + Vector3(0.006 * (i % 3 - 1), 0.13 + 0.02 * (i % 3), 0.01)
			_rod(st, p, top, 0.0055, shaft); _box(st, top - Vector3(0, 0.03, 0), Vector3(0.026, 0.06, 0.003), vane); _box(st, top - Vector3(0, 0.03, 0), Vector3(0.003, 0.06, 0.026), vane)
		_quiver = st.commit()
	var n := Node3D.new(); n.name = "Quiver"; n.add_child(_inst(_quiver)); return n

static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st
static func _inst(m: Mesh) -> MeshInstance3D:
	if _mat == null:
		_mat = StandardMaterial3D.new(); _mat.vertex_color_use_as_albedo = true; _mat.vertex_color_is_srgb = true; _mat.roughness = 0.75
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = _mat; mi.visibility_range_end = 90.0; return mi
static func _box(st: SurfaceTool, c: Vector3, size: Vector3, col: Color) -> void:
	_hull(st, Transform3D(Basis.from_scale(size), c), col)
static func _rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var z := (b - a).normalized(); var x := (Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).cross(z).normalized(); var y := z.cross(x)
	_hull(st, Transform3D(Basis(x * r * 2.0, y * r * 2.0, b - a), (a + b) * 0.5), col)
static func _hull(st: SurfaceTool, xf: Transform3D, col: Color) -> void:
	for ax in 3:
		for s: float in [-0.5, 0.5]:
			var n := Vector3.ZERO; n[ax] = s; var u := Vector3.ZERO; u[(ax + 1) % 3] = 0.5; var v := Vector3.ZERO; v[(ax + 2) % 3] = 0.5
			if s < 0.0: var w := u; u = v; v = w
			var nn := (xf.basis * n).normalized()
			for q: Vector3 in [n - u - v, n + u + v, n + u - v, n - u - v, n - u + v, n + u + v]:
				st.set_color(col); st.set_normal(nn); st.add_vertex(xf * q)
