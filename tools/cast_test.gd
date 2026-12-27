extends Node
## The people and foxes of the valley (Cast, nc_* models): every one can be put in the world, is light enough, dressed, armed and moves.
##   xvfb-run -n 176 -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . --resolution 1280x720 -- run=cast_test [out=<png>: a picture of every foe] [people: of everyone else] [warn]     (throwaway slot)
const SHOT := Vector2i(300, 440)
var bad := 0
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	if not ok or info: print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func frames(n: int) -> void: for i in n: await get_tree().physics_frame

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var args := OS.get_cmdline_user_args(); var out := ""
	for a in args: if a.begins_with("out="): out = a.substr(4)
	var m := Main.I; await frames(30)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Cast"; m.start(true); await frames(40)
	var p := m.player; p.god = true; p.state = "move"; var at := Vector3(-1.8, 38.4, -120.0); p.global_position = at + Vector3(0, 0, 40)
	# ── everyone's body
	var most := 0; var all := 0; var worst := 0.0; var rigs: Array[Rig] = []
	for id: String in Cast.WHO:
		for n in (Cast.WHO[id].get("models", [id]) as Array).size():
			var l := Cast.look(id, n); var name: String = l.mh
			check(name + " has a model", ResourceLoader.exists("res://assets/chars/mh/%s.gltf" % name))
			var r := Rig.new(); m.add_child(r); var t := Time.get_ticks_usec(); r.setup(l); worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0); r.global_position = at + Vector3(rigs.size() % 10 * 1.5, 0, 8.0 + rigs.size() / 10 * 1.5); rigs.append(r); all += 1
			var tris := 0; var surf := 0
			for g: MeshInstance3D in r.model.find_children("*", "MeshInstance3D", true, false):
				if not g.mesh or g.skin == null: continue   # (weapons hang on a bone)
				surf += g.mesh.get_surface_count()
				for s in g.mesh.get_surface_count(): tris += (g.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			most = maxi(most, tris)
			check(name + " is one light piece", r.is_cast and surf == 1 and tris > 5000 and tris < 13000, "" if surf == 1 and tris < 13000 else "%d surfaces, %d triangles" % [surf, tris])
			check(name + " holds what it should", (r.weapon != null) == (l.get("sword", false) or l.get("saber", false) or l.get("crossbow", false)))
			for b in ["Head", "RightHand", "LeftFoot", "Hips"]: check(name + " has bone " + b, r.skel.find_bone(b) >= 0)
	for clip in ["Idle", "Jog_Fwd", "Sprint", "Sword_Regular_A", "Hit_Knockback", "Death01"]:
		for r in rigs: r.play(clip, 0.1)
		check_all_play(rigs, clip); await frames(24)
		for r in rigs:
			if r.cloth: for c in r.cloth.chains: for q: Vector3 in c.p: if not q.is_finite(): check(r.look.mh + " clothes in " + clip, false)
	print("%d bodies, the heaviest %d triangles, the slowest to put in the world %.1f ms" % [all, most, worst])
	for r in rigs: r.queue_free()
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var tries := 0
	for trade: String in Outlands.ROLES + Outlands.TOWN_ROLES:
		check(trade + " has clothes to wear", Cast.TRADES.has(trade))
		for i in 6: var l := Cast.villager(trade, rng); tries += 1; check(trade + " finds a body", ResourceLoader.exists("res://assets/chars/mh/%s.gltf" % l.mh))
	# ── every foe
	var kinds: Array = Foe.TYPES.keys().filter(func(k): return not Foe.TYPES[k].has("hunts_demonic") or k in ["guard", "enforcer"]); var foes: Array[Foe] = []
	for i in kinds.size():
		var e := m.director.spawn(kinds[i], at + Vector3((i % 9 - 4) * 2.6, 0.1, -(i / 9) * 3.2 - 40.0), 12); foes.append(e)
		check(kinds[i] + " stands there as one of the new cast", e.fox != null if kinds[i] in Foe.FOXES else (e.rig != null and e.rig.is_cast))
		if e.fox: for n in ["Survey", "Walk", "Run"]: check("%s has %s" % [kinds[i], n], e.fox_anim.has_animation(n))
	await frames(30)
	for e in foes:
		if not e.fox: continue
		var own := e.fox_mat.emission_energy_multiplier; e._warn(1.0); var hot := e.fox_mat.emission_energy_multiplier; e.flash = 1.0; await frames(40); e._warn(0.0)
		check(e.type + " flashes and calms down again", hot > 1.5 and absf(e.fox_mat.emission_energy_multiplier - own) < 0.02, "%.2f -> %.2f -> %.2f" % [own, hot, e.fox_mat.emission_energy_multiplier])
	for e in foes:   # each of them does every move it knows, right beside the player
		var moves := [e.stats.mv]
		for tq in e.stats.get("tech", []): moves.append(tq[0])
		if "blink" in moves: moves.append("chop")
		for mv: String in moves:
			if not is_instance_valid(e) or e.dead: break
			p.global_position = e.global_position + Vector3(0, 0, 3.0); p.hp = p.max_hp(); e.s = "idle"; e.awake = true; e.begin(mv); e.t = e.w; await frames(4)
			check("%s goes through with its %s" % [e.type, mv], is_instance_valid(e) and (e.s != "wind" or e.mv != mv))
	if out: await picture(out, foes, "people" in args, "warn" in args)
	print("CAST TEST ", "PASSED" if bad == 0 else "FAILED: %d" % bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/zz_autotest.json")); get_tree().quit(0 if bad == 0 else 1)

func check_all_play(rigs: Array[Rig], clip: String) -> void:
	for r in rigs: check(r.look.mh + " plays " + clip, r.anim.current_animation != "", r.anim.current_animation if r.anim.current_animation == "" else "")

## Everyone in the game's own light, one after another, a head taller than the frame needs.
func picture(out: String, foes: Array[Foe], people: bool, warn: bool) -> void:
	var m := Main.I; var at := Vector3(-1.8, 38.4, -120.0); m.hud.visible = false; m.player.visible = false; m.player.global_position = at + Vector3(0, 0, -14); m.director.process_mode = Node.PROCESS_MODE_DISABLED; m.set_process(false); m.cam.set_process(false); m.cam.set_physics_process(false)
	var cam := Camera3D.new(); m.add_child(cam); cam.fov = 28.0; cam.make_current(); var who: Array = []
	if people:
		for id: String in Cast.WHO: if not Foe.TYPES.has(id): who.append(id)
	else: who = foes
	for e in foes: e.process_mode = Node.PROCESS_MODE_DISABLED; e.visible = false
	for f in m.director.foes: if f is Foe: f.visible = false
	var cols := 11; var sheet := Image.create(SHOT.x * cols, SHOT.y * ceili(who.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in who.size():
		var n: Node3D; var k := 1.0; var tall := 1.0
		if people: n = Rig.new(); m.add_child(n); (n as Rig).setup(Cast.look(who[i])); (n as Rig).play("Idle", 0.0); n.rotation.y = 0.45
		else:
			var e: Foe = who[i]; n = e; e.visible = true; k = e.size if e.rig else Foe.FOXES[e.type][0] * 0.75; tall = 1.0 if e.rig else 0.6
			if e.rig: e.rig.process_mode = Node.PROCESS_MODE_ALWAYS; e.rig.rotation.y = 0.45; e.rig.position = Vector3.ZERO; e.rig.play("Idle", 0.0); e.rig.set_param("warn", 1.0 if warn else 0.0); e.rig.set_param("flash", 0.0)
			else: e.fox.rotation.y = PI + 0.9; e.fox.position = Vector3.ZERO; e._warn_shown = -1.0; e._warn(1.0 if warn else 0.0)
		n.global_position = at; cam.global_position = at + Vector3(0, 1.25 * k * tall, -4.6 * k); cam.look_at(at + Vector3(0, 0.95 * k * tall, 0))
		await frames(20); await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); var h := img.get_height(); var w := int(h * SHOT.x / float(SHOT.y))
		img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, h)); img.resize(SHOT.x, SHOT.y, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(img, Rect2i(Vector2i.ZERO, SHOT), Vector2i(i % cols * SHOT.x, i / cols * SHOT.y))
		if people: n.queue_free()
		else: n.visible = false
	sheet.save_png(out)
