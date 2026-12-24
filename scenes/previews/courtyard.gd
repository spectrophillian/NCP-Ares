extends Node3D
## F6 in Godot. Use R for rain, 1–5 for fixed views, arrow keys and wheel for inspection.
const VIEWS := [
	[Vector3(1.7, 2.2, 20), Vector3(0, 2.77, 12), 54],
	[Vector3(-1.25, 1.73, 10.85), Vector3(0, 3.8, -5), 52],
	[Vector3(1.65, 1.85, .91), Vector3(2.85, 1.08, -2.72), 40],
	[Vector3(3.05, 1.52, 4.65), Vector3(7, .85, 3), 34],
	[Vector3(15, 20, 25), Vector3(0, .85, 0), 51],
]
var sky := Atmosphere.new()
var target: Vector3
@onready var cam: Camera3D = $Camera3D

func _ready() -> void:
	Terrain.heights.resize(Terrain.N * Terrain.N)
	Mats.setup_globals()
	add_child(sky)
	add_child(Rain.new())
	set_rain(false)
	_backdrop()
	view(0)

func set_rain(enabled: bool) -> void:
	sky.forced = "downpour" if enabled else "clear"
	# Jump directly to the weather preset so matching angles can be compared.
	for key in sky.wx:
		sky.wx[key] = Atmosphere.WEATHER[sky.forced][key]

func view(index: int) -> void:
	var v: Array = VIEWS[index]
	target = v[1]
	cam.fov = v[2]
	cam.look_at_from_position(v[0], target)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		set_rain(sky.forced != "downpour")
	if event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_5:
		view(event.keycode - KEY_1)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom(.88)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom(1.14)

func _zoom(amount: float) -> void:
	var offset := cam.position - target
	cam.position = target + offset.normalized() * clampf(offset.length() * amount, 1, 52)

func _process(delta: float) -> void:
	var orbit := Input.get_vector("ui_left", "ui_right", "ui_down", "ui_up")
	if orbit.is_zero_approx(): return
	var offset := (cam.position - target).rotated(Vector3.UP, orbit.x * delta)
	var pitch := asin(offset.normalized().y)
	offset = offset.rotated(cam.basis.x, pitch - clampf(pitch + orbit.y * delta, -.12, 1.48))
	cam.look_at_from_position(target + offset, target)

func _backdrop() -> void:
	# A folded ridgeline around the preview only. Fade the far peaks into mist.
	var noise := FastNoiseLite.new()
	noise.seed = 94
	noise.frequency = .013
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	const SEGMENTS := 240
	for j in 33:
		for i in SEGMENTS:
			var p := Vector3(0, 0, 65 + j * 14).rotated(Vector3.UP, i * TAU / SEGMENTS)
			var n := noise.get_noise_2d(p.x, p.z)
			p.y = -1 + smoothstep(0, 13, j) * (83 + 138 * n)
			surface.add_vertex(p)
	for j in 32:
		for i in SEGMENTS:
			var a := j * SEGMENTS + i
			var b := j * SEGMENTS + (i + 1) % SEGMENTS
			for index in [a, b, b + SEGMENTS, a, b + SEGMENTS, a + SEGMENTS]:
				surface.add_index(index)
	surface.generate_normals()
	var ridge := MeshInstance3D.new()
	ridge.mesh = surface.commit()
	ridge.material_override = Mats.pbr("cliff_side", 42, Color("475956"))
	add_child(ridge)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1050,1050)
	ground.mesh = plane
	ground.material_override = Mats.pbr("rocky_terrain_02", 5.0, Color("6c7768"))
	ground.position.y = -.24
	add_child(ground)
