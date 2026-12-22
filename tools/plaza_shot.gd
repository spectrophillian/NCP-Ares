extends Node
## Looks at the sect plaza trees and Elder Wen. Run: godot --audio-driver Dummy --path . -- run=plaza_shot
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var bak := ProjectSettings.globalize_path("user://save_backup.json")
	if FileAccess.file_exists(G.PATH): DirAccess.copy_absolute(ProjectSettings.globalize_path(G.PATH), bak)
	var m := Main.I
	while m.mode != "title": await get_tree().process_frame
	m.start(false)
	await get_tree().create_timer(0.5).timeout
	var cy := Terrain.h(0, -140)
	var cam := Camera3D.new(); cam.fov = 60; cam.far = 3000; m.add_child(cam)
	var ht := func(x: float, z: float) -> float: return Terrain.h(x, z)
	var sm := Terrain.SUMMIT
	var views := [["fix_teahouse", Vector3(44, ht.call(44, 96) + 5.0, 96), Vector3(30, ht.call(30, 75) + 1.0, 75)],
		["fix_altar", Vector3(sm.x + 6, ht.call(sm.x, sm.y) + 4.5, sm.y + 20), Vector3(sm.x, ht.call(sm.x, sm.y) + 2.0, sm.y + 12)],
		["fix_posts", Vector3(54.7, ht.call(54.7, 295) + 9.0, 312), Vector3(54.7, ht.call(54.7, 295), 295)]]
	for v in views:
		m.player.global_position = v[1] + Vector3(0, -2, 6)
		cam.global_position = v[1]; cam.look_at(v[2]); cam.make_current()
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % v[0])
	if FileAccess.file_exists(bak): DirAccess.rename_absolute(bak, ProjectSettings.globalize_path(G.PATH))
	get_tree().quit()
