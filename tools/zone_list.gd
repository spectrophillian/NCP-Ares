extends Node
## Prints every cultivation (qi) and training zone with its multiplier and realm requirement:
## godot --path . -- run=zone_list      (throwaway character, wiped at the end; your saves are never touched)

func _ready() -> void:
	var m := Main.I
	await get_tree().create_timer(0.5).timeout
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Zones"
	m.start(true)
	await get_tree().create_timer(1.0).timeout
	var w = m.world
	var q := []; var t := []
	for a in w.arrays:
		if int(a.req) < Isles.FIRST: q.append(a)
	for z in w.train_zones:
		if int(z.req) < Isles.FIRST: t.append(z)
	q.sort_custom(func(a, b): return a.mult < b.mult)
	t.sort_custom(func(a, b): return a.mult < b.mult)
	print("ZONES qi")
	for a in q: print("Z|qi|%s|%s|%s|%s" % [a.name, G.fmt(a.mult), G.realm_data(a.req).n, a.get("path", "")])
	print("ZONES train")
	for z in t: print("Z|train|%s|%s|%s|%s" % [z.name, G.fmt(z.mult), G.body_data(z.req).n, z.get("path", "")])
	for r in range(Isles.FIRST, Isles.FIRST + 12):
		var where: String = ("%s (ground)" % Isles.vista_of(r).n) if Isles.on_ground(r) else "%s Isle (sky)" % G.realm_data(r).n
		print("Z|isle|%s|%s|%s|%s|%s" % [where, G.fmt(Isles.qi_mult(r)), G.fmt(Isles.body_mult(r)), G.realm_data(r).n, ""])
	G.wipe()
	get_tree().quit()
