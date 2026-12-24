extends SceneTree
## How long each stage takes at the realm's best public grounds with a plain method: godot --headless --path . -s tools/pace_test.gd
## Fails if a ninth stage (before a major breakthrough) takes much longer than the eighth.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var bad := 0
	for body in [false, true]:
		print("— ", "body" if body else "qi")
		for r in 12:
			var t: Array[float] = []; var old := 0.0
			for s in 9:
				var l: int = r * 9 + s
				var need: float = G.body_need(l) if body else G.qi_need(l)
				if body: G.blvl = l; G.bpts = 0.0
				else: G.lvl = l; G.cult = 0.0
				var place: float = G.PACE_K * (G.body_ref(r) if body else G.qi_ref(r))
				t.append(maxf(0.0, need) / ((G.body_rate() if body else G.qi_rate()) * place))
				if s == 8:
					old = t[8] * G.peak_surge(l, body)
					if body: G.bpts = need
					else: G.cult = need
					if absf((G.body_rate() if body else G.qi_rate()) / G.realm_rate(r, body) - 1.0) > 0.35: bad += 1; print("  the surge goes on past the requirement")
			if t[8] > t[7] * 1.6 or t[8] < t[7]: bad += 1
			print("realm %2d minutes per stage: %s   (ninth was %.1f)" % [r + 1, "  ".join(t.map(func(x): return "%.1f" % (x / 60.0))), old / 60.0])
	print("pace FAIL %d" % bad if bad else "pace PASS"); quit(bad)
