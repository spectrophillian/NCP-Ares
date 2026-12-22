class_name Npc
extends Node3D
## Sect residents. `id` selects the dialogue in the HUD.

var id := ""
var title := ""
var rig: Rig
var idle := "Idle"
var base_yaw := 0.0
var talk := true
var spar_t := 0.0

func setup(npc_id: String, xf: Transform3D, look: Dictionary, name_text: String, anim := "Idle", can_talk := true) -> void:
	id = npc_id; title = name_text; idle = anim; talk = can_talk
	global_transform = xf
	base_yaw = xf.basis.get_euler().y
	rig = Rig.new(); add_child(rig); rig.setup(look)
	rig.rotation.y = PI
	if talk: add_to_group("npc")
	rig.play(idle, 0.0)
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.35; cap.height = 1.8
	cs.shape = cap; cs.position.y = 0.9; body.add_child(cs); add_child(body)
	spar_t = randf() * 3.0

func _process(dt: float) -> void:
	var m := Main.I
	if m == null or m.player == null: return
	if not talk:
		# sparring disciples run sword forms
		spar_t += dt
		if rig.done() or spar_t > 3.2:
			spar_t = 0.0
			rig.play(["Sword_Regular_Combo", "Sword_Attack", "Sword_Regular_C", "Sword_Block"][randi() % 4], 0.2, 1.0, true)
		rig.take_root_motion()
		return
	var p := m.player
	var d := p.global_position - global_position; d.y = 0
	var want := base_yaw
	if d.length() < 6.0: want = atan2(d.x, d.z)
	rotation.y += angle_difference(rotation.y, want) * (1.0 - exp(-4.0 * dt))
