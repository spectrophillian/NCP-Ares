class_name LandSites
extends RefCounted
## What stands in the lands behind the sects (Domains holds where, this builds it): their water, the stops of the three
## paths and the hunting grounds.

static func _dir(a: float) -> Vector3: return Vector3(cos(a), 0, sin(a))

static func build(w: World) -> void:
	if not Domains.on(): return
	_waters(w)

# ───────────── water ─────────────
static func _waters(w: World) -> void:
	var b := SiteKit.new(w, "LandWaters")
	Landmarks.sheet(w, b, "vale", Color("1d4a58"), Color("5fa0a0"), Color("d8e4d8"))
	Landmarks.sheet(w, b, "abyss", Color("07060c"), Color("140c1c"), Color("3a3048"), 3.0)
	b.commit()
	_red_stream(w, b.root)

## The red stream, a ribbon on the bed that Domains carves: square to the flow, mitred at every bend.
static func _red_stream(w: World, root: Node3D) -> void:
	var pts := []
	for q: Array in Domains.STREAM: pts.append(Vector3(q[0], q[2], q[1]))
	var side := []
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]; var z: Vector3 = pts[mini(i + 1, pts.size() - 1)]; var p: Vector3 = pts[i]
		var s := Vector3(-(z - a).z, 0, (z - a).x).normalized(); var one := Vector3(p.x - a.x, 0, p.z - a.z) if i > 0 else Vector3(z.x - p.x, 0, z.z - p.z)
		side.append(s * minf(1.0 / maxf(s.dot(Vector3(-one.z, 0, one.x).normalized()), 0.5), 1.6) * (Domains.STREAM_W + 0.45))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var n := maxi(1, int((pts[i] as Vector3).distance_to(pts[i + 1]) / 6.0))
		for k in n:
			var row := []
			for t: float in [float(k) / n, float(k + 1) / n]:
				var m: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], t); var e: Vector3 = (side[i] as Vector3).lerp(side[i + 1], t)
				row.append_array([m - e, m + e])
			for j: int in [0, 1, 3, 0, 3, 2]: st.set_normal(Vector3.UP); st.add_vertex(row[j])
	var mat: ShaderMaterial = w.water_mat.duplicate()
	mat.set_shader_parameter("deep", Color("2e0408")); mat.set_shader_parameter("shallow", Color("7a1614")); mat.set_shader_parameter("sky_col", Color("6a2a24")); mat.set_shader_parameter("speed", 0.5); mat.set_shader_parameter("murk", 4.0); mat.set_shader_parameter("foam", Vector3(0.16, 0.03, 0.025)); mat.set_shader_parameter("flecks", 0.35)
	var mi := MeshInstance3D.new(); mi.name = "RedStream"; mi.mesh = st.commit(); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
