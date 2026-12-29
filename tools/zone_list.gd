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
		if not a in Isles.live.values().map(func(d): return d.arr): q.append(a)
	for z in w.train_zones:
		if not z in Isles.live.values().map(func(d): return d.tz): t.append(z)
	q.sort_custom(func(a, b): return a.mult < b.mult)
	t.sort_custom(func(a, b): return a.mult < b.mult)
	print("ZONES qi")
	for a in q: print("Z|qi|%s|%s|%s|%s" % [a.name, G.fmt(a.mult), G.at_name(a.at, false), a.get("path", "")])
	print("ZONES train")
	for z in t: print("Z|train|%s|%s|%s|%s" % [z.name, G.fmt(z.mult), G.at_name(z.at, true), z.get("path", "")])
	for r in range(Isles.FIRST, Tiers.N):
		print("Z|isle|%s|%s|%s|%s|%s" % [Isles.title(r) + ("" if Isles.on_ground(r) else " (sky)"), G.fmt(Tiers.qi_mult(r)), G.fmt(Tiers.body_mult(r)), G.qname(Tiers.req(r, false)), G.bname(Tiers.req(r, true))])
	G.wipe()
	get_tree().quit()
