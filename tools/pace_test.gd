extends SceneTree
## How long each stage takes at the realm's best public grounds with a plain method: godot --headless --path . -s tools/pace_test.gd
## Fails if a ninth stage (before a major breakthrough) takes much longer than the eighth, if a realm goes by faster than the
## one before it (the thirteenth may be a tenth shorter than the twelfth, which ends the steep part), if a whole ladder is not
## some 500 hours, or if a step of the grounds opens out of order, lasts too long, or grows by too much (Tiers).
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var T = load("res://scripts/core/tiers.gd"); var bad := 0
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
	for body in [false, true]:
		var was := 0.0; var line := ""; var sum := 0.0
		for r in G.NREALMS:
			var secs := 0.0; var place: float = G.PACE_K * (G.body_ref(r) if body else G.qi_ref(r))
			for l in range(r * 9, mini(r * 9 + 9, G.LAST)): secs += (G.body_need(l) if body else G.qi_need(l)) / (G.realm_rate(r, body) * G.peak_surge(l, body) * place)
			if (secs <= was * (0.88 if r == 12 else 1.0) and r < G.NREALMS - 1) or not is_finite(secs) or not is_finite(1000.0 * (G.body_req(r * 9 + 8) if body else G.qi_req(r * 9 + 8))): bad += 1; print("  realm %d goes by faster than the last" % (r + 1))
			if r + 1 in [12, 13, 14, 100, 200, 299]: line += "  %d: %.0f" % [r + 1, secs / 60.0]
			was = secs; sum += secs
		if absf(sum / 3600.0 - 500.0) > 25.0: bad += 1
		print("body" if body else "qi", " ladder %.0f hours; minutes by realm:" % (sum / 3600.0), line)
		var most := 0
		for t in range(1, T.N):
			var k: float = T.mult(t, body) / T.mult(t - 1, body); var gap: int = T.req(t, body) - T.req(t - 1, body); most = maxi(most, gap)
			if gap < 1 or gap > 10 or k < 1.3 or k > (1.7 if body else 2.7): bad += 1; print("  step %d: x%.2f after %d realms" % [t, k, gap])
			if T.of(T.req(t, body), body) != t or T.of(T.req(t, body) - 1, body) != t - 1 or T.last(t - 1, body) != T.req(t, body) - 1: bad += 1; print("  step %d does not open where it says" % t)
		print("   %d steps, the longest lasts %d realms" % [T.N, most])
	var names := {}
	for r in G.NREALMS:
		for n: String in [G.realm_data(r).n, G.body_data(r).n]:
			if names.has(n): bad += 1; print("  two realms are called ", n)
			names[n] = true
	print("pace FAIL %d" % bad if bad else "pace PASS"); quit(bad)
