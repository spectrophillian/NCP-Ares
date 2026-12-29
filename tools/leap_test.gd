extends SceneTree
## Realm skipping: godot --headless --path . -s tools/leap_test.gd
## No breakthrough may skip a realm, a leap needs a steeply growing surplus, and pills always count.
var bad := 0
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print(("ok    " if ok else "FAIL  ") + what)

func _init() -> void:
	await process_frame
	var G = root.get_node("G")
	# the old rule, for comparison: every stage whose requirement is met, 60 at most
	var old := func(l: int, pw: float, body: bool) -> int:
		var n := 0; var x := l + 1
		while n < 60 and x < G.LAST and pw >= (G.body_req(x) if body else G.qi_req(x)) and (body or x % 9 != 8): x += 1; n += 1
		return n
	for body: bool in [false, true]:
		var what: String = "body" if body else "qi"
		var past := 0; var worst_old := 0; var most := 0; var wrong := 0
		for l in range(0, G.LAST, 1):
			if body: G.blvl = l; G.bpts = 0.0
			else: G.lvl = l; G.cult = 0.0
			var rq: float = G.body_req(l) if body else G.qi_req(l)
			for k: float in [1.0, 1.5, 3.0, 10.0, 400.0]:
				if not is_finite(rq * k * 4.0): continue
				if body: G.bpts = rq * k - G.body_floor(l)
				else: G.cult = rq * k - G.qi_floor(l)
				var n: int = G.leaps(body)
				most = maxi(most, n)
				if (l + 1 + n) / 9 > l / 9 + (1 if l % 9 == 8 else 0) or (l % 9 == 8 and (l + 1 + n) % 9 > 2): past += 1
				if n > old.call(l, rq * k, body): wrong += 1
				worst_old = maxi(worst_old, (l + 1 + old.call(l, rq * k, body)) / 9 - (l + 1) / 9) if k <= 10.0 else worst_old
		check(past == 0, "%s: no breakthrough from any of the %d stages skips a realm (the old rule skipped up to %d)" % [what, G.LAST, worst_old])
		check(most == G.LEAP_MAX and wrong == 0, "%s: at most %d stages skipped, never more than before" % [what, most])
		for l: int in [2, 38, 101, 902, 2600]:
			var line := []
			for n in [1, 2, 3]: line.append("%d: ×%.2f (was ×%.2f)" % [n, G.leap_need(l, n, body) / (G.body_req(l) if body else G.qi_req(l)), (G.body_req(l + n) / G.body_req(l)) if body else (G.qi_req(l + n) / G.qi_req(l))])
			print("        surplus needed at %s stage %d to skip  " % [what, l + 1], "   ".join(line))
	# pills always count, at a realm's ninth stage too; one pill never skips a realm in one go
	for body: bool in [false, true]:
		G.buffs = [{k = "test", stat = "hp" if body else "maxqi", mult = 400.0, t = 100.0, n = "test"}]
		for l: int in [40, 44]:
			if body: G.blvl = l; G.bpts = G.body_need(l) * 0.1
			else: G.lvl = l; G.cult = G.qi_need(l) * 0.1
			check(G.bfull() if body else G.full(), "%s: a strong pill opens stage %d" % ["body" if body else "qi", l % 9 + 1])
		G.buffs = []
		if body: G.blvl = 44; G.bpts = G.body_need(44)
		else: G.lvl = 44; G.cult = G.qi_need(44)
		check(G.bt_reach(body) == (3 if body else 1), "%s: at the full requirement the ninth stage opens as before" % ("body" if body else "qi"))
		# one pill, no cultivation in between: how far does it carry? It must end: what is gathered never grows by itself.
		for k: float in [2.0, 5.0, 50.0]:
			G.buffs = [{k = "test", stat = "hp" if body else "maxqi", mult = k, t = 100.0, n = "test"}]; var l := 37; var times := 0; var raw: float = G.body_floor(l) if body else G.qi_floor(l)
			while times < 60:
				if body: G.blvl = l; G.bpts = raw - G.body_floor(l)
				else: G.lvl = l; G.cult = raw - G.qi_floor(l)
				if G.bt_reach(body) == 0: break
				l += G.bt_reach(body); times += 1
			var pw: float = G.body_power() if body else G.qi_power()
			check(times < 60 and pw < (G.body_req(l) if body else G.qi_req(l)), "%s: a ×%.0f pill on realm 5 stage 2 carries you to realm %d stage %d in %d breakthroughs" % ["body" if body else "qi", k, l / 9 + 1, l % 9 + 1, times])
		G.buffs = []
	print("leap FAIL %d" % bad if bad else "leap PASS"); quit(bad)
