extends Node
## Screenshots the graphics menu on the title screen at UI scale 1 and the largest: godot --path . -- run=menu_shot
## Settings are changed only in memory (never saved).
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	await get_tree().create_timer(6.0).timeout
	var h: Hud = Main.I.hud
	var keep = h.settings.get("ui_scale", 1.0)
	for sc in [1.0, 1.25, 1.5]:
		h.settings.ui_scale = sc; h._fit(); h.show_graphics(func(): pass)
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://shots/menu_graphics_%s.png" % str(sc))
		var pc: Control = h.ui.get_child(h.ui.get_child_count() - 1)
		print("M|scale %s: logical %s, box top %.0f, height %.0f x %.2f, bottom %.0f" % [sc, h.logical, pc.offset_top, pc.size.y, pc.scale.y, pc.offset_top + pc.size.y * pc.scale.y])
	h.settings.ui_scale = keep; h._fit()
	get_tree().quit()
