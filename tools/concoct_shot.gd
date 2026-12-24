extends Node
## Screenshots Alchemist Lu's cauldron page (the pill recipes): godot --path . -- run=concoct_shot
## Throwaway character (slot zz_autotest), wiped at the end; settings changed only in memory.
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I
	await get_tree().create_timer(0.5).timeout
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Cauldron"
	m.start(true)
	await get_tree().create_timer(2.0).timeout
	for h in G.HERBS: G.herbs[G.herb_key(h, 2) if G.has_method("herb_key") else h] = 8
	var h: Hud = m.hud
	var keep = h.settings.get("ui_scale", 1.0)
	for sc in [1.0, 1.25]:
		h.settings.ui_scale = sc; h._fit()
		m.dialog(true); h._concoct_page("alchemist", "Alchemist Lu")
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://shots/concoct_%s.png" % str(sc))
		var pc: Control = h.ui.get_child(h.ui.get_child_count() - 1)
		var scs := pc.find_children("*", "ScrollContainer", true, false)
		print("C|scale %s: logical %s, panel top %.0f bottom %.0f, scroll h %.0f of list %.0f" % [sc, h.logical, pc.position.y, pc.position.y + pc.size.y,
			scs[0].size.y if scs.size() else -1.0, (scs[0].get_child(0) as Control).size.y if scs.size() else -1.0])
	h.settings.ui_scale = keep; h._fit(); h.close_dialog()
	G.wipe(); get_tree().quit()
