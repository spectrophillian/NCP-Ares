extends "res://scenes/previews/courtyard.gd"
## F6. 1–4 change outfits, Tab cycles views, Space changes pose.
## P toggles PS2 presentation. R toggles rain. Arrow keys orbit and the mouse wheel zooms.
const PATHS := ["", "righteous", "demonic", "beast"]
const MOVES := ["Idle", "Sword_Idle", "Jog_Fwd", "Sitting_Idle"]
const CENTER := Vector3(0, 0, 6)
var pair: Array[Rig] = []
var angle := 0
var move := 0

var previous_gfx: Dictionary

func _ready() -> void:
	previous_gfx = Atmosphere.gfx.duplicate()
	Atmosphere.gfx.merge({res = "native", detail = "ultra", retro = false, lighting = "ps2", aa = "off"}, true)
	super()
	outfit(0)

func _exit_tree() -> void:
	Atmosphere.gfx = previous_gfx

func outfit(index: int) -> void:
	for rig in pair: rig.queue_free()
	pair.clear()
	for i in 2:
		var rig := Rig.new()
		add_child(rig)
		var look := Outfits.hero_look(i == 1, PATHS[index], "", {trim = Color("1c6f7d")})
		look.sword = true
		rig.setup(look)
		rig.position = CENTER + Vector3((i - 0.5) * 1.16, 0, 0)
		rig.rotation.y = PI + (0.11 if i else -0.1)
		rig.play(MOVES[move], 0.0)
		pair.append(rig)
	frame_pair(angle)

func frame_pair(index: int) -> void:
	angle = index
	cam.fov = 32
	target = CENTER + Vector3.UP * 0.94
	var offset := Vector3(0, 0.25, 3.78)
	if index in [1, 2]:
		var rig := pair[index-1]
		target = rig.global_position + Vector3.UP * (rig.skel.get_bone_global_rest(rig.skel.find_bone("Head")).origin.y + 0.025)
		offset = Vector3(0, 0.055, 0.95)
	elif index == 3:
		offset.z *= -1
	cam.look_at_from_position(target + offset, target)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			outfit(event.keycode - KEY_1)
		elif event.keycode == KEY_TAB:
			frame_pair((angle + 1) % 4)
		elif event.keycode == KEY_SPACE:
			move = (move + 1) % MOVES.size()
			for rig in pair: rig.play(MOVES[move])
		elif event.keycode == KEY_P:
			var retro := not bool(Atmosphere.gfx.retro)
			Atmosphere.gfx.merge({retro = retro, res = "448" if retro else "native",
				detail = "ps2" if retro else "ultra"}, true)
			sky.apply_gfx()
		elif event.keycode == KEY_R:
			set_rain(sky.forced != "downpour")
	elif event is InputEventMouseButton:
		super(event)
