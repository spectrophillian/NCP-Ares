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
	if ROLES.has(id): _add_marker(ROLES[id])

## NPCs with a purpose wear a floating marker: [glyph, role, colour].
const ROLES := {
	elder = ["!", "Missions", Color("ffd35a")], veiled = ["!", "Dark path", Color("e05070")],
	alchemist = ["丹", "Alchemy", Color("8ff0d2")], archivist = ["书", "Methods · Manuals", Color("9fc8ff")],
	smith = ["铁", "Smith", Color("ffb070")], merchant = ["市", "Shop", Color("ffd35a")],
	keeper = ["茶", "Tea", Color("d8c8a8")], gate = ["?", "Advice", Color("e8e0d0")],
	herbmaster = ["!", "Hire assistants", Color("a8f0a0")], gambler = ["赌", "Dice · Stone gambling", Color("ffcf4a")], courier = ["行", "Fast travel", Color("c8b0ff")],
	righteous_master = ["!", "Righteous Hall", Color("f0f0ff")], beast_master = ["!", "Beast Hall", Color("ffb040")], demonic_master = ["!", "Demonic Hall", Color("e05070")],
}
var marker: Node3D
func _add_marker(r: Array) -> void:
	marker = Node3D.new(); marker.position.y = 2.45; add_child(marker)
	var font: Font = load("res://assets/fonts/FusionPixel12-zh_hans.woff2")
	for i in 2:
		var l := Label3D.new()
		l.text = r[0] if i == 0 else r[1]
		l.font = font; l.font_size = 72 if i == 0 else 36; l.pixel_size = 0.0075
		l.modulate = r[2]; l.outline_modulate = Color(0, 0, 0, 0.85); l.outline_size = 14
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		l.position.y = 0.32 if i == 0 else 0.0
		l.visibility_range_end = 70.0
		marker.add_child(l)

## Who a demonic cultivator may cut down: "innocent" (villagers), "sect" (sect disciples), "righteous"
## (Righteous Path disciples); quest-givers and masters never.
func victim_kind() -> String:
	if id.begins_with("folk_") or id.begins_with("wallguard_"): return "innocent"
	if id.begins_with("disciple") or id == "gate": return "sect"
	if id.begins_with("pathdisc_righteous"): return "righteous"
	return ""
var slain_t := 0.0
## Cut down: gone for ten minutes, then someone else stands there.
func slay() -> void:
	Fx.burst(global_position + Vector3(0, 1.1, 0), Color("b01020"), 30, 4.0, 0.25, 0.8, 0.0, 6.0)
	Sfx.play("hit_heavy", -2.0, 0.9)
	rig.visible = false; slain_t = 600.0   # (not `visible`: the director's LOD owns that)
	if marker: marker.visible = false
	if is_in_group("npc"): remove_from_group("npc")
	for c in get_children():
		if c is StaticBody3D: (c as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED

func _process(dt: float) -> void:
	var m := Main.I
	if m == null or m.player == null: return
	if slain_t > 0.0:
		slain_t -= dt
		if slain_t <= 0.0:
			rig.visible = true
			if marker: marker.visible = true
			if talk: add_to_group("npc")
			for c in get_children():
				if c is StaticBody3D: (c as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT
		return
	if marker: marker.position.y = 2.45 + sin(Time.get_ticks_msec() * 0.003) * 0.06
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
