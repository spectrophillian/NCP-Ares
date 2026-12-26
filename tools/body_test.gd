extends Node
## Body breakthroughs with health bonuses: a leap must not pay for the next one. godot --path . -- run=body_test   (throwaway slot)
var bad := 0
func check(what: String, ok: bool, info = "") -> void:
	if not ok: bad += 1
	print("%s  %s  %s" % [what, info, "ok" if ok else "FAIL"])
func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var m := Main.I; await get_tree().create_timer(0.5).timeout
	G.slot = "zz_autotest"; G.reset(); G.char_name = "Body"; m.start(true); await get_tree().create_timer(1.0).timeout
	var p := m.player; p.god = true
	var d := m.director
	G.lvl = 26; G.path = "demonic"; G.sub = "abyssal"; G.rep = -1866.0; G.gear.robe = 2
	G.blvl = 35; G.bpts = 0.0
	print("bonus ×%.2f, counts as ×%.2f" % [G.hp_bonus(), G.body_power() / G.body_raw()])
	check("60K health at the peak is not ready", not G.bfull(), "%s, tempering %s / %s" % [G.fmt(G.max_hp()), G.fmt(G.body_power()), G.fmt(G.body_req(35))])
	while not G.bfull(): G.add_body(G.bneed() * 0.01)
	print("trained %.0f%% of the stage" % (100.0 * G.bpts / G.bneed()))
	var raw := G.body_raw(); var hp := G.max_hp()
	d.body_up()
	check("trained health is kept", is_equal_approx(G.body_raw(), raw) and is_equal_approx(G.max_hp(), hp), "body %d, health %s -> %s" % [G.blvl, G.fmt(hp), G.fmt(G.max_hp())])
	check("no second breakthrough without training", not G.bfull(), "%s, bar %.2f" % [Hud.odds_text(true), G.bt_progress(true)])
	var at := G.blvl; d.body_up(); check("and none is given", G.blvl == at)
	var b := G.bpts; G.save(); G.bpts = 0.0; G.load_game()
	check("save and load", absf(G.bpts - b) < 1.0, "%.1f" % G.bpts)
	var r0 := G.body_raw(); G.add_body(100.0); check("training still counts", G.body_raw() > r0)
	# a health pill may leap stages once, but not twice
	G.blvl = 37; G.bpts = 0.0; G.buffs = [{k = "vital", stat = "hp", mult = 2.0, t = 99.0}]
	d.body_up(); at = G.blvl; check("a pill leaps", at > 38, at); d.body_up(); d.body_up(); check("own strength may add one more, then the pill stops counting", G.blvl <= at + 4 and not G.pills_count(true) and not G.bfull(), G.blvl)
	# short of the requirement with more real health than it asks: the attempt must still fail
	G.buffs = []; G.blvl = 44; G.bpts = 0.6 * (G.body_req(44) / (G.body_power() / G.body_raw()) - G.body_floor(44)); G.fatigue = 0.0
	G.manuals.body = 0; p.god = false
	G.gear.robe = 2; G.rep = -50000.0
	if G.bfull(): G.bpts = 0.0
	p.hp = p.max_hp()
	check("real health above the requirement, not ready", p.max_hp() > G.body_req(44) and not G.bfull(), "%s vs %s" % [G.fmt(p.max_hp()), G.fmt(G.body_req(44))])
	p.breach_body = true; p.breach_from = "move"; p.state = "breach"; p.t = 0.0
	var lim := G.bt_time(true) + 12.0; var el := 0.0; var tr := 0.0
	while p.state == "breach" and el < lim:
		await get_tree().physics_frame; el += 1.0 / 60.0; tr += 1.0 / 60.0
		if tr > 0.5: tr = 0.0; print("  t %.1f of %.1f  hp %s  mode %s" % [p.t, G.bt_time(true), G.fmt(p.hp), m.mode])
	print("  ended: state %s, body %d, hp %s, mode %s" % [p.state, G.blvl, G.fmt(p.hp), m.mode])
	check("the failed attempt costs you", G.blvl == 44 and G.fatigue > 90.0, "fatigue %d" % int(G.fatigue))
	print("body_test: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad)); get_tree().quit()
