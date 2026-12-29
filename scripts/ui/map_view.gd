class_name MapView
extends Control
## The map (M): a shaded relief of the valley with the sect, landmarks, people, qi pools and training grounds.
## Herbs and foes can be shown with the toggles (keys 1 and 2). Mouse wheel / + - zoom, drag or arrows pan,
## C centres on you, M or Esc closes.

static var relief: ImageTexture        # baked once per run from the heightfield
static var show_herbs := false
static var show_foes := false
static var best_for := -1      # the realm filter: -1 off, else the major realm whose best grounds are ringed
static var zoom := 1.6 * GROWN

const GROWN := Terrain.SIZE / 1792.0   # the world was 1,792 m wide when the zoom steps below were chosen; they are kept per metre
const NEAR := 2.2 * GROWN              # from here on a stop shows its two grounds instead of one ring

var hud
var pan := Vector2.ZERO               # world-space centre offset from the player
var follow := true
var drag := false
var hover := ""
var _canvas: Control
var _t := 0.0
var _btns := {}
var _kept := []
var _next := 0.0

const CROWD := 3.5 * GROWN            # and from here on each villager, disciple and patrol has a mark

const PLACES := [
	["宗", "Azure Cloud Sect", Vector2(0, -175), Color("f6eddb")],
	["寨", "Black Ridge Camp", Vector2(-205, 105), Color("e5a07a")],
	["林", "Eastern Pines", Vector2(210, -40), Color("a8dca0")],
	["祠", "Sunken Shrine", Vector2(205, 150), Color("e07a9a")],
	["巅", "Summit of Severed Clouds", Vector2(30, 330), Color("f0bf4c")],
	["茶", "Tea House", Vector2(30, 75), Color("d8c8a8")],
	["守", "Guard Post", Vector2(18, 36), Color("9ab0d0")],
	["桥", "Bridge", Vector2(0, -6), Color("c8c0b0")],
]

func _init(h) -> void:
	hud = h

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if relief == null: relief = ImageTexture.create_from_image(_bake())
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	var L: Vector2 = hud.logical
	var ph := minf(940.0, L.y - 40.0); var pw := minf(1520.0, L.x - 40.0)
	var fs: Vector2 = hud.fit_panel(pc, Vector2(pw, ph)) if Touch.on else Vector2(pw, ph)
	pw = fs.x; ph = fs.y
	if not Touch.on: pc.offset_left = -pw * 0.5; pc.offset_right = pw * 0.5; pc.offset_top = -ph * 0.5; pc.offset_bottom = ph * 0.5
	add_child(pc)
	var root := HBoxContainer.new(); root.add_theme_constant_override("separation", 20); pc.add_child(root)
	_canvas = Control.new(); _canvas.custom_minimum_size = Vector2(minf(1040.0, pw - 460.0), ph - 60.0); _canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP; _canvas.set_meta("drag", true)
	_canvas.draw.connect(_draw_map); _canvas.gui_input.connect(_map_input)
	root.add_child(_canvas)
	var side := VBoxContainer.new(); side.add_theme_constant_override("separation", 10); side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Touch.on:
		var ss := ScrollContainer.new(); ss.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ss.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; root.add_child(ss); ss.add_child(side)
	else: root.add_child(side)
	side.add_child(hud._label("Map of the Nine Cloud Lands", hud.serif, 34, hud.GOLD))
	side.add_child(hud._label("Drag to move  ·  pinch to zoom  ·  tap a mark to read it" if Touch.on else "Wheel or + / − to zoom  ·  drag or arrows to pan  ·  C to centre  ·  M or Esc to close", hud.sans, 16, hud.DIM))
	_btns.herbs = hud._btn(side, "", func(): show_herbs = not show_herbs; _relabel())
	_btns.foes = hud._btn(side, "", func(): show_foes = not show_foes; _relabel())
	_btns.best = hud._btn(side, "", func(): _cycle_best(1))
	_relabel()
	var hv: Label = hud._label("", hud.sans, 19, hud.PAPER); hv.name = "Hover"; hv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Touch.on:
		var zr := HBoxContainer.new(); side.add_child(zr)
		for z: Array in [["−", func(): _zoom(0.7)], ["+", func(): _zoom(1.4)], ["Centre", func(): pan = Vector2.ZERO]]: hud._btn(zr, z[0], z[1])
		side.add_child(hv)
	side.add_child(hud._label("Legend", hud.serif, 24, hud.GOLD))
	for row in [["◆", "You (arrow shows facing)", hud.GOLD], ["气", "Qi pool: meditate (C) here", hud.JADE], ["练", "Training ground: train (T) here", Color("ffb070")],
			["◎", "A path's own stop: a qi pool and a training ground", Color("e8d8a8")], ["人", "Person you can speak to", hud.PAPER], ["✦", "Herb patch (1)", Color("9be07a")], ["●", "Foe (2), red = awake", Color("e5341f")]]:
		side.add_child(hud._label("%s   %s" % [row[0], row[1]], hud.sans, 18, row[2]))
	side.add_child(hud._label("Faded marks need a higher realm.", hud.sans, 16, hud.DIM))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; side.add_child(sp)
	if not Touch.on: hv.custom_minimum_size.x = 380; side.add_child(hv); hud._btn(side, "Close (M)", hud.close_dialog)

func _relabel() -> void:
	_next = 0.0
	_btns.herbs.text = "✦ Herbs    %s   (1)" % ("SHOWN" if show_herbs else "hidden")
	_btns.foes.text = "● Foes    %s   (2)" % ("SHOWN" if show_foes else "hidden")
	_btns.best.text = "★ Best grounds for    %s   (3)" % ("off" if best_for < 0 else G.qname(best_for))
	for k in _btns: _btns[k].text = Touch.words(_btns[k].text)
	if _canvas: _canvas.queue_redraw()

func _process(dt: float) -> void:
	_t += dt
	if _canvas: _canvas.queue_redraw()

## Shaded relief from the heightfield: water, grass to rock to snow by height, lit from the north-west.
func _bake() -> Image:
	var n := Terrain.N; var rows := []; rows.resize(n); var wash: Image = Domains.tint().get_image() if Domains.on() else null
	var job := WorkerThreadPool.add_group_task(func(iz: int) -> void: rows[iz] = _bake_row(iz, wash), n, -1, true, "map relief")
	WorkerThreadPool.wait_for_group_task_completion(job)
	var data := PackedByteArray()
	for r: PackedByteArray in rows: data.append_array(r)
	return Image.create_from_data(n, n, false, Image.FORMAT_RGB8, data)

static func _bake_row(iz: int, wash: Image) -> PackedByteArray:
	var n := Terrain.N; var out := PackedByteArray(); out.resize(n * 3)
	var low := Color("3e5a3a"); var mid := Color("6b7a4e"); var high := Color("8a8070"); var snow := Color("e8e6e0"); var paper := Color("c9b994"); var wz := iz * Terrain.RES - Terrain.HALF
	for ix in n:
		var hh := Terrain.h_at_grid(ix, iz)
		var dx := Terrain.h_at_grid(ix + 1, iz) - Terrain.h_at_grid(ix - 1, iz)
		var dz := Terrain.h_at_grid(ix, iz + 1) - Terrain.h_at_grid(ix, iz - 1)
		var shade := clampf(0.8 - (dx + dz) * 0.035, 0.5, 1.12)
		var c: Color; var wx := ix * Terrain.RES - Terrain.HALF
		var level := Terrain.water(wx, wz)
		if hh < level - 0.3: c = Color("2e5468").lerp(Color("5f8fa0"), clampf(1.0 + (hh - level) / 4.0, 0.0, 1.0)); shade = 1.0
		elif hh < 20.0: c = low.lerp(mid, hh / 20.0)
		elif hh < 60.0: c = mid.lerp(high, (hh - 20.0) / 40.0)
		else: c = high.lerp(Color("6a6258"), clampf((hh - 60.0) / 60.0, 0.0, 1.0)).lerp(snow, clampf((hh - 140.0) / 80.0, 0.0, 0.7))
		if wash and hh < 90.0 and absf(dx) + absf(dz) < 5.0:   # the ground's own colour behind the sects
			var t := wash.get_pixel(clampi(roundi((wx + Terrain.HALF) / Domains.STEP), 0, Domains.M - 1), clampi(roundi((wz + Terrain.HALF) / Domains.STEP), 0, Domains.M - 1)); c = Color(c.r * (1.0 - t.a + t.r * 2.0), c.g * (1.0 - t.a + t.g * 2.0), c.b * (1.0 - t.a + t.b * 2.0))
		if Terrain.path_at(wx, wz) > 0.4: c = c.lerp(Color("b09a70"), 0.6)
		if Terrain.in_sect(wx, wz, 0.95): c = c.lerp(Color("a09a8c"), 0.5)
		c = (c * shade).lerp(paper, 0.18)   # a little ink-on-paper wash
		if fmod(hh + 1000.0, 10.0) < 0.6 and hh > 1.0 and absf(dx) + absf(dz) > 0.25: c = c.darkened(0.18)   # contour every 10 m
		out[ix * 3] = clampi(roundi(c.r * 255.0), 0, 255); out[ix * 3 + 1] = clampi(roundi(c.g * 255.0), 0, 255); out[ix * 3 + 2] = clampi(roundi(c.b * 255.0), 0, 255)
	return out

# ───────────── view transform ─────────────
func _centre() -> Vector2:
	var p: Vector3 = Main.I.player.global_position
	return Vector2(p.x, p.z) + pan
func _scale() -> float:          # canvas px per world metre
	return _canvas.size.y / Terrain.SIZE * zoom
func _to_px(w: Vector2) -> Vector2:
	return _canvas.size * 0.5 + (w - _centre()) * _scale()
func _to_world(px: Vector2) -> Vector2:
	return _centre() + (px - _canvas.size * 0.5) / _scale()

func _zoom(f: float, at := Vector2(-1, -1)) -> void:
	if at.x < 0: at = _canvas.size * 0.5
	var before := _to_world(at)
	zoom = clampf(zoom * f, 1.0, 6.0 * GROWN)
	pan += before - _to_world(at)
	_clamp_pan()

func _clamp_pan() -> void:
	var p: Vector3 = Main.I.player.global_position
	var half := (Vector2.ONE * Terrain.HALF - _canvas.size * 0.5 / _scale()).max(Vector2.ZERO)
	var c := (Vector2(p.x, p.z) + pan).clamp(-half, half)
	pan = c - Vector2(p.x, p.z)

func _map_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom(1.25, ev.position)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom(0.8, ev.position)
		elif ev.button_index == MOUSE_BUTTON_LEFT: drag = true
	elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		drag = false
	elif ev is InputEventMouseMotion:
		if drag: pan -= ev.relative / _scale(); _clamp_pan()
		_hover_at(ev.position)

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed): return
	var step := 60.0 * GROWN / zoom
	match ev.keycode:
		KEY_1: show_herbs = not show_herbs; _relabel()
		KEY_2: show_foes = not show_foes; _relabel()
		KEY_3: _cycle_best(-1 if ev.shift_pressed else 1)
		KEY_EQUAL, KEY_KP_ADD, KEY_PLUS: _zoom(1.25)
		KEY_MINUS, KEY_KP_SUBTRACT: _zoom(0.8)
		KEY_LEFT: pan.x -= step; _clamp_pan()
		KEY_RIGHT: pan.x += step; _clamp_pan()
		KEY_UP: pan.y -= step; _clamp_pan()
		KEY_DOWN: pan.y += step; _clamp_pan()
		KEY_C: pan = Vector2.ZERO
		_: return
	get_viewport().set_input_as_handled()

## Which realms' grounds lie at a vista (the next two from yours on).
func _vista_realms(v: Dictionary) -> String:
	var rs := []
	for t in range(maxi(Isles.FIRST, Tiers.qi_of(G.realm())), Tiers.N):
		if Isles.on_ground(t) and Isles.vista_of(t) == v: rs.append(G.qname(Tiers.req(t, false)))
		if rs.size() >= 2: break
	return ("  ·  grounds of %s" % " and ".join(rs)) if rs.size() else ""

## The realm filter steps through off, your own realm, then every major realm up to a couple past yours.
func _cycle_best(d: int) -> void:
	var top := maxi(11, G.realm() + 2)
	var order := [-1, G.realm()]
	for r in top + 1:
		if r != G.realm(): order.append(r)
	var i := order.find(best_for)
	best_for = order[posmod(i + d, order.size())]
	_relabel()

## Best grounds for major realm r (as both qi and body realm): [label, world xz, colour]. For your own realm: the best open to
## you at this stage. For another: the best it opens before it ends.
func _best_spots(r: int) -> Array:
	var w: World = Main.I.world
	var out := []
	for body: bool in [false, true]:
		var t := Tiers.of(r, body); var col: Color = Color("ffb070") if body else hud.JADE; var what := "Best training" if body else "Best qi pool"
		var l := r * G.MINORS + G.MINORS - 1; if r == (G.brealm() if body else G.realm()): l = G.blvl if body else G.lvl
		var mine: Array = (w.train_zones if body else w.arrays).filter(func(z): return z.at <= l and (not z.has("path") or z.path == G.path)); var top := Tiers.mult(t, body) if t >= Isles.FIRST else 0.0
		for z in mine: top = maxf(top, z.mult)
		for z in mine: if z.mult == top: out.append(["%s: %s" % [what, z.name], Vector2(z.pos.x, z.pos.z), col])
		if t >= Isles.FIRST and top == Tiers.mult(t, body) and not Isles.live.has(t):   # not built yet: where it will stand
			var c := Isles.spot(t); out.append(["%s: %s" % [what, Isles.title(t)], Vector2(c.x, c.z), col])
	var step := Tiers.qi_of(r)
	if step >= Isles.FIRST:   # from here on the best foes to hunt are there too
		var hs := Isles.hunt_spot(step)
		out.append(["Hunting ground" if Isles.on_ground(step) else "Hunting isle", Vector2(hs.x, hs.z), Color("ff8a6a")])
		return out
	var lo := r * G.MINORS; var hi := lo + G.MINORS - 1
	var bh := {}; var bd := 1e9
	for z in w.spawn_zones:
		if not z.has("lvr") or z.has("y"): continue
		var ov := mini(hi, z.lvr[1]) - maxi(lo, z.lvr[0])
		var d := absf((z.lvr[0] + z.lvr[1]) * 0.5 - (lo + hi) * 0.5) - ov * 0.5
		if d < bd: bd = d; bh = z
	if not bh.is_empty(): out.append(["Best hunting ground", bh.pos, Color("ff8a6a")])
	return out

# ───────────── marks ─────────────
## Every mark: [glyph, name, world xz, colour, note, size]
func _marks() -> Array:
	var w: World = Main.I.world
	var out := []
	for pl in PLACES: out.append([pl[0], pl[1], pl[2], pl[3], "", 30])
	for t in Terrain.settlements():
		var near: String = Terrain.SECT_HOMES[Outlands.sect_weights(t.pos)[0][0]].n
		out.append(["市" if t.kind == "market" else "村", t.n, t.pos, Color("e8d8a8") if t.kind == "market" else Color("d8c8a8"),
			("Market  ·  pills and gear from Peddler Gao" if t.kind == "market" else "Settlement") + "  ·  in the shadow of the %s" % near, 26])
	out.append(["血", "Blood River Sect", Terrain.SECT_HOMES.blood.pos, Color("e05050"), "Rival sect  ·  blood cultivators  ·  dangerous", 30])
	out.append(["牙", "Iron Fang Hall", Terrain.SECT_HOMES.fang.pos, Color("e0b050"), "Rival sect  ·  beast-path brothers  ·  dangerous", 30])
	for k in Terrain.PATH_HALLS:
		var ph: Dictionary = Terrain.PATH_HALLS[k]
		out.append([G.PATHS[k].g, ph.n, ph.pos, ph.fire, "Hall of the %s  ·  friendly to its walkers  ·  the first two grounds of its path, blessings" % G.PATHS[k].n, 30])
	var near := zoom >= NEAR
	if Domains.on() and not near:   # a path's stops, a ring each; closer in, their grounds have marks of their own
		for k: String in Domains.AT:
			for i in range(2, 8):
				var c := Domains.stop(k, i); var qr: int = Tiers.QI_AT[i]; var br: int = Tiers.BODY_AT[i]; var mine := G.path == k; var open := mine and (G.realm() >= qr or G.brealm() >= br); var col: Color = Domains.LANDS[k].col
				out.append(["◎", Domains.stop_name(k, i), Vector2(c.x, c.z), col if open else Color(col.lerp(Color.GRAY, 0.5), 0.8),
					"Ground of the %s\nQi pool from %s\nTraining ground from %s%s" % [G.PATHS[k].n, G.qname(qr), G.bname(br), "" if mine else "\nOnly its own walkers can draw on them"], 26])
	if Domains.on():
		for k: String in Domains.TOWNS:
			var tn: Array = Domains.TOWNS[k]; var rival: bool = SectTowns.GUARDS.has(k)
			out.append(["村", tn[0], Vector2(tn[1], tn[2]), Domains.LANDS[k].col, "Settlement in %s%s" % [Domains.LANDS[k].n.replace("The ", "the "), "\nIts people are peaceful. The guards at its gates are not" if rival else "\nEveryone is welcome"], 26])
	for v in Vistas.list(): out.append([v.g, v.n, v.pos, Color("e8dcc0"), "Vista  ·  a sight of the outer lands%s" % _vista_realms(v), 28])
	for i in 4: out.append(["关", "Mountain Pass", Terrain.PASSES[i] * 470.0, Color("c8c0b0"), "A way through the wall to the outer lands", 22])
	for z in w.spawn_zones:   # hunting grounds with their fixed foe levels
		if not z.has("lvr"): continue
		var lo: int = z.lvr[0]; var hi: int = z.lvr[1]
		var col := Color("9be07a") if hi < G.lvl - 3 else (Color("f0d060") if lo <= G.lvl + 3 else Color("ff6a4a"))
		out.append(["⚔", z.get("name", "Hunting ground"), z.pos, col,
			"Foes' qi: %s to %s\nFoes' body: %s to %s" % [hud.foe_rank(lo), hud.foe_rank(hi), hud.foe_body(lo), hud.foe_body(hi)] + ("\nEasy for you" if hi < G.lvl - 3 else ("\nYour match" if lo <= G.lvl + 3 else "\nBeyond you")), 22])
	for z in w.arrays:
		var ours: bool = not z.has("path") or z.path == G.path; if z.has("path") and z.step > 1 and not near: continue
		var ok: bool = ours and G.open_to_me(z, false)
		out.append(["气", z.name, Vector2(z.pos.x, z.pos.z), hud.JADE if ok else Color(1, 1, 1, 0.4),
			"Qi pool  ·  meditation ×%s%s" % [G.fmt(z.mult), "" if ok else ("  ·  needs %s" % G.at_name(z.at, false) if ours else "  ·  only for the %s" % G.PATHS[z.path].n)], 26])
	for z in w.train_zones:
		var ours: bool = not z.has("path") or z.path == G.path; if z.has("path") and z.step > 1 and not near: continue
		var ok: bool = ours and G.open_to_me(z, true)
		out.append(["练", z.name, Vector2(z.pos.x, z.pos.z), Color("ffb070") if ok else Color(1, 1, 1, 0.4),
			"Training ground  ·  body ×%s%s" % [G.fmt(z.mult), "" if ok else ("  ·  needs %s (it only hurts below that)" % G.at_name(z.at, true) if ours else "  ·  only for the %s" % G.PATHS[z.path].n)], 26])
	for n in Main.I.npcs:
		if not is_instance_valid(n) or n.title == "" or n.up: continue
		var many: bool = n.id.begins_with("folk_") or n.id.begins_with("townfolk_") or n.id.begins_with("walker_") or (n.id.begins_with("pathdisc_") and "_s" in n.id)
		if many and zoom < CROWD: continue   # their settlement or stop stands for them
		out.append(["人", n.title, Vector2(n.global_position.x, n.global_position.z), hud.PAPER, "Speak with them (F)", 18 if many else 20])
	for d in w.dummies:
		if is_instance_valid(d): out.append(["靶", "Training dummies", Vector2(d.global_position.x, d.global_position.z), Color("d0b090"), "Practise strikes", 16]); break
	for p in w.pickups:
		if not is_instance_valid(p): continue
		var at := Vector2(p.global_position.x, p.global_position.z)
		if p.kind == "chest": continue   # chests are found, not marked
		if show_herbs:
			var hd: Dictionary = G.HERBS.get(p.herb, {})
			out.append(["✦", hd.get("n", "Herb"), at, Color("9be07a") if p.available() else Color(1, 1, 1, 0.3), "Herb patch  ·  %s" % ("ripe" if p.available() else "regrowing"), 18])
	if show_foes:
		for e in Main.I.director.foes:
			if not is_instance_valid(e) or not e.alive(): continue
			var boss: bool = e.type == "boss"
			out.append(["●", e.stats.n, Vector2(e.global_position.x, e.global_position.z),
				Color("e5341f") if e.awake else Color("e5a07a"), "Qi: %s\nBody: %s\n%s" % [hud.foe_rank(e.lv), hud.foe_body(e.lv), "Awake and hunting" if e.awake else "Unaware of you"], 26 if boss else 14])
	return out

func _hover_at(px: Vector2) -> void:
	hover = ""
	var best := 44.0 if Touch.on else 22.0
	for mk in _marks():
		var d := _to_px(mk[2]).distance_to(px)
		if d < best: best = d; hover = "%s\n%s%s" % [mk[1], mk[4], "\n%d m away" % int(Vector2(Main.I.player.global_position.x, Main.I.player.global_position.z).distance_to(mk[2]))]
	var hv := find_child("Hover", true, false) as Label
	if hv: hv.text = Touch.words(hover)

func _draw_map() -> void:
	_clamp_pan()   # never centre past the world's edge (the player may stand near it)
	var c := _canvas
	var S := c.size
	c.draw_rect(Rect2(Vector2.ZERO, S), Color("1a1c1e"))
	var tl := _to_px(Vector2(-Terrain.HALF, -Terrain.HALF))
	c.draw_texture_rect(relief, Rect2(tl, Vector2.ONE * Terrain.SIZE * _scale()), false)
	var taken: Array[Rect2] = []   # where names stand already
	if Domains.on():   # the lands behind the sects, named across their ground
		for k: String in Domains.LANDS:
			var l: Dictionary = Domains.LANDS[k]; var at := _to_px(Domains.middle(k))
			if zoom < NEAR: hud._txt(c, hud.serif, at, l.n, 19, Color(l.col.lerp(hud.PAPER, 0.45), 0.85), HORIZONTAL_ALIGNMENT_CENTER, -1, 5); taken.append(Rect2(at - Vector2(l.n.length() * 5.5, 16), Vector2(l.n.length() * 11.0, 19)))
	# the cloud terrace and other far marks sit above it all
	if _t >= _next: _next = _t + 0.1; _kept = _marks()   # looked up ten times a second: there are some three hundred
	var marks := _kept
	# names under the big places
	for mk in marks:
		var p := _to_px(mk[2])
		if p.x < -30 or p.y < -30 or p.x > S.x + 30 or p.y > S.y + 30: continue
		var sz: int = mk[5]
		if mk[0] == "◎":   # a path's stop
			c.draw_circle(p, 9.0, Color(0.05, 0.05, 0.06, 0.8)); c.draw_arc(p, 9.0, 0.0, TAU, 24, mk[3], 2.0); c.draw_circle(p, 3.5, Color(mk[3].lerp(hud.PAPER, 0.3), mk[3].a))
		else: hud._txt(c, hud.brush if sz >= 18 else hud.sans_b, p + Vector2(0, sz * 0.35), mk[0], sz, mk[3], HORIZONTAL_ALIGNMENT_CENTER, -1, 5)
		if sz >= 30 or (zoom >= 2.4 * GROWN and sz >= 26) or (zoom >= CROWD and sz >= 20) or (zoom >= 6.0 * GROWN and sz >= 18) or (mk[0] == "✦" and zoom >= 1.6 * GROWN):   # herbs: named once zoomed in a little
			for drop: float in [22.0, 42.0]:   # a name that would land on another goes a line lower, or is left to the pointer
				var at := p + Vector2(0, sz * 0.35 + drop); var box := Rect2(at - Vector2(mk[1].length() * 4.6, 13), Vector2(mk[1].length() * 9.2, 19))
				if taken.any(func(o: Rect2) -> bool: return o.intersects(box)): continue
				taken.append(box); hud._txt(c, hud.sans, at, mk[1], 15, Color(mk[3], minf(1.0, mk[3].a + 0.2)), HORIZONTAL_ALIGNMENT_CENTER, -1, 4); break
	# the realm filter: pulsing gold rings round the best grounds for the chosen realm
	if best_for >= 0:
		for bs in _best_spots(best_for):
			var bp := _to_px(bs[1])
			var rr := 20.0 + 4.0 * sin(_t * 4.0)
			c.draw_arc(bp, rr, 0.0, TAU, 40, Color(bs[2], 0.95), 3.0)
			c.draw_arc(bp, rr + 6.0, 0.0, TAU, 40, Color(hud.GOLD, 0.6), 2.0)
			hud._txt(c, hud.sans_b, bp + Vector2(0, -rr - 10.0), "★ " + bs[0], 15, hud.GOLD, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
	# mission goal
	var goal := _goal()
	if goal != Vector2.INF:
		var gp := _to_px(goal)
		var r := 18.0 + 4.0 * sin(_t * 4.0)
		c.draw_arc(gp, r, 0, TAU, 32, hud.GOLD, 2.5)
	# the player: a gold arrow pointing the way the camera faces
	var pp := _to_px(Vector2(Main.I.player.global_position.x, Main.I.player.global_position.z))
	var f := -Main.I.cam.cam.global_basis.z
	var a := atan2(f.x, -f.z)
	var fw := Vector2(sin(a), -cos(a)); var rt := Vector2(-fw.y, fw.x)
	c.draw_colored_polygon(PackedVector2Array([pp + fw * 16, pp - fw * 9 + rt * 10, pp - fw * 4, pp - fw * 9 - rt * 10]), hud.GOLD)
	c.draw_arc(pp, 22, 0, TAU, 24, Color(hud.GOLD, 0.35 + 0.25 * sin(_t * 3.0)), 2.0)
	# compass rose and scale
	hud._txt(c, hud.serif, Vector2(S.x - 34, 44), "N", 24, hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)
	c.draw_line(Vector2(S.x - 34, 52), Vector2(S.x - 34, 80), hud.PAPER, 2.0)
	var m100 := 100.0 * _scale()
	c.draw_line(Vector2(24, S.y - 28), Vector2(24 + m100, S.y - 28), hud.PAPER, 2.0)
	hud._txt(c, hud.sans, Vector2(24 + m100 * 0.5, S.y - 38), "100 m", 15, hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, 4)

func _goal() -> Vector2:
	if G.mission_ready() or not G.met_elder: return Terrain.SECT
	if G.mission != "":
		return {bandits = Terrain.CAMP, foxes = Terrain.FOREST, demons = Terrain.SHRINE, ridge = Vector2(-223, 279), frost = Vector2(54, 295)}.get(G.mission, Vector2.INF)
	if G.lvl >= G.BOSS_LVL and not G.won: return Terrain.SUMMIT
	return Vector2.INF
