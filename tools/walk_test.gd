extends Node
## Presses the real keys and checks walking: godot --path . -- run=walk_test   (throwaway slot, wiped at the end)
var bad := 0
const START := Vector3(0, 0, -20)
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func key(k: Key, down: bool, loc := KEY_LOCATION_UNSPECIFIED) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; e.location = loc
	e.alt_pressed = Input.is_key_pressed(KEY_ALT) or (k == KEY_ALT and down)
	Input.parse_input_event(e)
func check(what: String, lo: float, hi: float, clip: String) -> void:
	var p := Main.I.player; var v := Vector2(p.velocity.x, p.velocity.z).length(); var ok := v >= lo and v <= hi and p.rig.cur.begins_with(clip)
	if not ok: bad += 1
	print("%s: %.2f m/s, %s x%.2f, water %.2f m  %s" % [what, v, p.rig.cur, p.rig.anim.speed_scale, maxf(0.0, Terrain.WATER - p.global_position.y), "ok" if ok else "FAIL"])
	p.global_position = START + Vector3(0, Terrain.h(START.x, START.z) + 0.1, 0)   # back to dry ground (the river is near)
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await wait(0.5)
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Walk"; G.female = true
	m.start(true); await wait(1.0)
	var p := m.player; p.god = true; p.state = "move"
	p.global_position = START + Vector3(0, Terrain.h(START.x, START.z) + 0.3, 0); await wait(0.6)
	for lvl in [0, 30]:
		G.lvl = lvl; G.blvl = lvl; G.pace = 1.0
		print("realm level ", lvl)
		key(KEY_W, true); await wait(0.6); check("run", 5.0, 99.0, "Jog" if lvl == 0 else "")
		key(KEY_ALT, true, KEY_LOCATION_LEFT); await wait(0.7); check("Left Alt held", 1.5, 2.1, "Walk")
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/walk_%d.png" % lvl)
		key(KEY_ALT, false, KEY_LOCATION_LEFT); await wait(0.6); check("Alt let go", 5.0, 99.0, "Jog" if lvl == 0 else "")
		key(KEY_ALT, true, KEY_LOCATION_RIGHT); await wait(0.5); check("Right Alt does nothing", 5.0, 99.0, ""); key(KEY_ALT, false, KEY_LOCATION_RIGHT)
		key(KEY_W, false); await wait(0.6); check("stop", 0.0, 0.5, "")
	G.wipe(); print("walk FAIL %d" % bad if bad else "walk PASS"); get_tree().quit(bad)
