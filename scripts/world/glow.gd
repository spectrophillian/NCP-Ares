class_name Glow
extends RefCounted
## Every lantern, brazier and beacon registers here; build() turns them into one MultiMesh of far-off
## glows (shaders/halo.gdshader), so the lit places of the map can be seen from a long way off at night.

static var points: Array = []      # [pos, colour, size]
static var mat: ShaderMaterial

static func add(p: Vector3, c: Color, size := 1.0) -> void:
	points.append([p, c, size])

static func build(parent: Node3D) -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/halo.gdshader")
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q
	mm.instance_count = points.size()
	for i in points.size():
		var pt: Array = points[i]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(pt[2])), pt[0]))
		mm.set_instance_color(i, pt[1])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.name = "FarLights"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1000, -200, -1000), Vector3(2000, 800, 2000))
	parent.add_child(mi)
	print("far lights: %d" % points.size())
	points = []

## Far glows for something built after the world (the Floating Isles): a small MultiMesh of their own.
static func add_live(parent: Node3D, pts: Array) -> void:
	if mat == null: return
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 4.0), pts[i][0]))
		mm.set_instance_color(i, pts[i][1])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1000, -400, -1000), Vector3(2000, 1200, 2000))
	parent.add_child(mi)

static func set_night(k: float, haze: float) -> void:
	if mat:
		mat.set_shader_parameter("night", k); mat.set_shader_parameter("haze", haze)
