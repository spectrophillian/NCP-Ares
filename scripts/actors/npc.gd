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
var worn := {}   # what they look like

func setup(npc_id: String, xf: Transform3D, look: Dictionary, name_text: String, anim := "Idle", can_talk := true) -> void:
	id = npc_id; title = name_text; idle = anim; talk = can_talk; worn = look
	global_transform = xf
	base_yaw = xf.basis.get_euler().y
	_embody()
	if talk: add_to_group("npc")
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.35; cap.height = 1.8
	cs.shape = cap; cs.position.y = 0.9; body.add_child(cs); add_child(body)
	spar_t = randf() * 3.0
	if ROLES.has(id): _add_marker(ROLES[id])

func _embody() -> void:
	var at_ease := talk and duty.is_empty() and idle in ["Idle", "Idle_FoldArms", "Idle_Talking", "Meditate"]   # a blade in the hand would stick up past the face
	if at_ease: worn = worn.duplicate(); worn.sheathed = true
	rig = Rig.new(); add_child(rig); rig.setup(worn); if at_ease: rig.set_sheathed(true)
	rig.rotation.y = PI; rig.play(SEAT if idle == "Meditate" else idle, 0.0)
	if idle == "Meditate": var legs := LotusPose.new(); rig.skel.add_child(legs); legs.influence = 1.0   # cross-legged, as the player sits

## What some do all day, instead of standing about.
const WORK := ["Fixing_Kneeling", "TreeChopping", "Farm_Harvest", "Farm_PlantSeed", "Farm_Watering"]
var heed := false   # someone has come up to them
const SEAT := "Sitting_Idle"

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
	if id.begins_with("folk_") or id.begins_with("townfolk_") or (id.begins_with("walker_") and not id.begins_with("walker_righteous")): return "innocent"
	if id.begins_with("disciple") or id == "gate": return "sect"
	if id.begins_with("pathdisc_righteous") or id.begins_with("walker_righteous"): return "righteous"
	return ""
var slain_t := 0.0
var _clock := 0.0      # G.time when this last ran: out of the player's reach an Npc sleeps, but its relief is on the way all the same
## Cut down: gone for ten minutes, then someone else stands there.
func slay() -> void:
	Fx.burst(global_position + Vector3(0, 1.1, 0), Color("b01020"), 30, 4.0, 0.25, 0.8, 0.0, 6.0)
	Sfx.play("hit_heavy", -2.0, 0.9)
	rig.visible = false; slain_t = 600.0   # (not `visible`: the director's LOD owns that)
	_absent(true)
## Not there to talk to, or to bump into.
func _absent(on: bool) -> void:
	if marker: marker.visible = not on
	if on and is_in_group("npc"): remove_from_group("npc")
	elif not on and talk: add_to_group("npc")
	for c in get_children():
		if c is StaticBody3D: (c as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

# ───────────── the garrison ─────────────
## A soldier of the Long Wall takes up arms when a demonic cultivator comes near: the same person, now one of the
## director's foes. When the danger has gone they go back to their post; one who falls is replaced after a while.
const MUSTER := 62.0
const STAND_DOWN := 80.0
const RELIEF := 45.0
var duty := {}         # {kind, lv}: how they fight. Empty: they don't. `all`: they attack anyone who comes (the rival sects' guards)
var armed: Foe = null
var up := false        # in arms (a freed foe also equals null, so `armed` alone does not tell)
var _fell := false
var _fell_at := 0.0    # G.time
func _watch(p: Player) -> bool:
	var d := p.global_position.distance_to(global_position); var foe: bool = duty.get("all", false) or G.path == "demonic"
	if not up:
		if foe and d < (32.0 if duty.has("all") else MUSTER): _muster()
	elif not is_instance_valid(armed):   # the body went with it
		up = false; armed = null; rig = null; slain_t = maxf(RELIEF - (G.time - _fell_at), 0.01) if _fell else 0.01
	elif armed.dead:
		if not _fell: _fell = true; _fell_at = G.time
	elif not armed.fade and (not foe or (armed.s == "idle" and d > (56.0 if duty.has("all") else STAND_DOWN))): _disarm(p)
	return up
func _muster() -> void:
	up = true; _fell = false; _absent(true)
	var dr: Director = Main.I.director
	armed = Foe.new(); dr.add_child(armed); dr.foes.append(armed)
	rig.reparent(armed, false); rig.position = Vector3.ZERO
	armed.setup(duty.kind, duty.lv, global_position, "garrison", rig)
	armed.stats = armed.stats.duplicate(); armed.stats.n = title; armed.yaw = rotation.y
func _disarm(p: Player) -> void:
	if p.lock == armed: p.lock = null
	rig.reparent(self, false); rig.position = Vector3.ZERO; rig.rotation.y = PI; rig.set_param("warn", 0.0); rig.play(idle, 0.3)
	Main.I.director.foes.erase(armed); armed.rig = null; armed.process_mode = Node.PROCESS_MODE_DISABLED; armed.queue_free(); armed = null; up = false
	_absent(false)

func _process(dt: float) -> void:
	var m := Main.I
	if m == null or m.player == null: return
	var gone := maxf(dt, G.time - _clock); _clock = G.time
	if slain_t > 0.0:
		slain_t -= gone
		if slain_t <= 0.0:
			if rig == null: _embody()
			rig.visible = true; _absent(false)
		return
	if duty and _watch(m.player): return
	if marker: marker.position.y = 2.45 + sin(Time.get_ticks_msec() * 0.003) * 0.06
	if not talk:
		# sparring disciples run sword forms
		spar_t += dt
		if rig.done() or spar_t > 3.2:
			spar_t = 0.0
			rig.play((["Sword_Regular_Combo", "Sword_Attack", "Sword_Regular_C", "Sword_Block"] if worn.get("sword", false) or worn.get("saber", false) else ["Punch_Cross", "Punch_Jab", "Melee_Hook", "Punch_Cross"])[randi() % 4], 0.2, 1.0, true)
		rig.take_root_motion()
		return
	var p := m.player
	var d := p.global_position - global_position; d.y = 0
	if beat.size() > 1: _stroll(dt, d); return
	var want := base_yaw; var near := d.length() < (7.0 if heed else 6.0)
	if idle.begins_with("Sitting") or idle == "Meditate": near = false   # who sits keeps their seat
	elif idle in WORK:   # who works lays it down for a visitor, and takes it up again after
		if near != heed: rig.play(("Idle" if worn.has("tool") else "Idle_Talking") if near else idle, 0.35)
		elif not near and rig.done(): rig.play(idle, 0.3, 1.0, true)
	heed = near
	if near: want = atan2(d.x, d.z)
	rotation.y += angle_difference(rotation.y, want) * (1.0 - exp(-4.0 * dt))

# ───────────── on the road ─────────────
## Someone who walks a stretch of road to its end and back again, keeping to their side of it. They stop for whoever comes up.
var beat := PackedVector2Array(); var side := 0.0
var _leg := 1; var _way := 1
func _stroll(dt: float, d: Vector3) -> void:
	var near := d.length() < (4.0 if heed else 3.2) and duty.is_empty(); heed = near
	if near: rig.play("Idle", 0.25); rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-5.0 * dt)); return
	var e := (beat[_leg] - beat[_leg - _way]).normalized(); var to := beat[_leg] + e.orthogonal() * side * float(_way) - Vector2(global_position.x, global_position.z)
	if to.length() < 0.4 or to.dot(e) < 0.0:
		if _leg + _way < 0 or _leg + _way >= beat.size(): _way = -_way
		_leg += _way; return
	var v := to.normalized() * minf(1.35 * dt, to.length()); global_position += Vector3(v.x, 0, v.y); global_position.y = Terrain.h(global_position.x, global_position.z) + 0.03
	rotation.y = lerp_angle(rotation.y, atan2(v.x, v.y), 1.0 - exp(-4.0 * dt)); rig.play("Walk", 0.3)
