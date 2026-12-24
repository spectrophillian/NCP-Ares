extends Node3D
## F6 for a survey of the actual world with the alternative sect builder enabled.
signal built

const VIEWS := [
	[Vector3(-63,120,-26),Vector3(0,39,-173),45],
	[Vector3(0,217,-144),Vector3(0,38,-175),52],
	[Vector3(2,38,-85),Vector3(0,43,-103),51],
	[Vector3(4,41,-151),Vector3(0,45,-205),49],
	[Vector3(-5,41,-175),Vector3(0,47,-205),54],
	[Vector3(-39,53,-167),Vector3(-76,51,-205),45],
	[Vector3(59,43,-167),Vector3(70,40,-189),52],
	[Vector3(9,41,-118),Vector3(28,40,-125),54],
	[Vector3(81,101,-65),Vector3(0,40,-171),52],
]
var world := World.new()
var target: Vector3
var loaded := false
@onready var cam: Camera3D = $Camera3D

func _ready() -> void:
	view(0)
	world.sect_remake = true
	add_child(world)
	await world.build(func(_progress, title): $Loading/Status.text = title)
	for sign in world.signs: sign[0].hide()
	add_child(Rain.new())
	set_rain(false)
	$Loading.hide()
	loaded = true
	built.emit()

func set_rain(enabled: bool) -> void:
	var sky := world.atmo
	sky.forced = "downpour" if enabled else "clear"
	for key in sky.wx:
		sky.wx[key] = Atmosphere.WEATHER[sky.forced][key]

func view(index: int) -> void:
	var v: Array = VIEWS[index]
	target = v[1]
	cam.fov = v[2]
	cam.look_at_from_position(v[0],target)

func _unhandled_input(event: InputEvent) -> void:
	if not loaded: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			view(event.keycode-KEY_1)
		if event.keycode == KEY_R: set_rain(world.atmo.forced != "downpour")
	if event is InputEventMouseButton and event.pressed:
		var offset := cam.position-target
		var amount := 1.0
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: amount = .88
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: amount = 1.14
		cam.position = target+offset.normalized()*clampf(offset.length()*amount,1,345)
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_orbit(event.relative * .004)

func _orbit(turn: Vector2) -> void:
	var offset := cam.position-target
	var pitch := asin(offset.normalized().y)
	offset = offset.rotated(cam.basis.x,pitch-clampf(pitch+turn.y,-.35,1.56))
	cam.look_at_from_position(target+offset.rotated(Vector3.UP,-turn.x),target)

func _process(delta: float) -> void:
	if not loaded: return
	var orbit := Input.get_vector("ui_left","ui_right","ui_down","ui_up")
	if not orbit.is_zero_approx(): _orbit(orbit*delta)
	var direction := Vector3(
		int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var shift := cam.basis*direction.normalized()*delta*(45 if Input.is_key_pressed(KEY_SHIFT) else 12)
	cam.position += shift
	target += shift
