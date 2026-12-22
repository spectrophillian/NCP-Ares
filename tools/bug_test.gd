extends Node
## Smoke test for the F8 bug report: godot --path . -- run=bug_test
func _key(k: Key, uni := 0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.unicode = uni; e.pressed = down
		Input.parse_input_event(e); await get_tree().process_frame

func _ready() -> void:
	var m := Main.I
	var bak := ProjectSettings.globalize_path("user://save_bugtest.json")
	if FileAccess.file_exists(G.PATH): DirAccess.copy_absolute(ProjectSettings.globalize_path(G.PATH), bak)
	await get_tree().create_timer(1.0).timeout
	m.start(false)
	await get_tree().create_timer(1.0).timeout
	await _key(KEY_F8)
	await get_tree().create_timer(0.3, true, false, true).timeout
	print("screen after F8: ", m.hud.screen, " paused ", get_tree().paused, " mode ", m.mode)
	for ch in "test bug from bug_test":
		await _key(OS.find_keycode_from_string(ch.to_upper()) if ch != " " else KEY_SPACE, ch.unicode_at(0))
	var te: TextEdit = m.hud.bug_layer.find_children("*", "TextEdit", true, false)[0]
	print("typed: '", te.text, "'")
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("res://shots/bug_box.png")
	m.hud._bug_submit(te.text)
	await get_tree().process_frame
	print("screen after save: ", m.hud.screen, " paused ", get_tree().paused, " mode ", m.mode)
	if FileAccess.file_exists(bak): DirAccess.copy_absolute(bak, ProjectSettings.globalize_path(G.PATH)); DirAccess.remove_absolute(bak)
	get_tree().quit()
