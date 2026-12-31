class_name Touch
extends Node
## Touch controls and phone layout. In play: a stick that appears under the left thumb (light tilt walks, far
## pull sprints), drag anywhere else to look, two fingers to zoom, round buttons for everything the keys do.
## In menus: taps press, drags scroll, two fingers zoom the map. Everything is in the HUD's logical units
## (720 lines on a phone, about 10 to the millimetre). Test on a PC with:  godot --path . -- touch

static var on := false          # a phone or tablet (or the "touch" argument)
static var fast := false        # the stick is pulled far out: sprint, or full speed on the sword
static var body_break := false  # the body breakthrough button was the one pressed
static var test_inset := Vector2(24, 24)

const STICK_R := 92.0
const LOOK := 2.4               # a finger's logical pixel turns the camera like this many mouse pixels
const HOLD := ["atk", "jump", "dash", "guard", "descend"]

var hud
var pad := false                # a gamepad was used last: the buttons hide until the next touch
var drawer := false
var fingers := {}               # index -> {role, id, start, last, t}
var btns: Array[Dictionary] = []
var stick := Vector2.ZERO
var stick_at := Vector2.ZERO
var close_btn: Button
var inset := Vector2(24, 24)    # left and right room for the camera hole and round corners
var _atk_t := 0.0
var _inset_t := 0.0
var _fling: ScrollContainer = null
var _fling_v := 0.0
var _scroll_y := 0.0
var _pinch := 0.0
var _lift := 0.0

static func detect() -> void:
	on = OS.has_feature("mobile") or "touch" in OS.get_cmdline_user_args()

## The mouse is only captured or freed where there is one.
static func mouse(mode: int) -> void:
	if not on: Input.mouse_mode = mode as Input.MouseMode

func _init(h) -> void:
	hud = h

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.emulate_mouse_from_touch = false   # taps are turned into clicks here, after telling them from drags
	get_tree().quit_on_go_back = false
	close_btn = Button.new(); close_btn.text = "✕"; close_btn.focus_mode = Control.FOCUS_NONE; close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sb: StyleBoxTexture = hud.slot_sb.duplicate()
	for st in ["normal", "hover", "pressed", "focus"]: close_btn.add_theme_stylebox_override(st, sb)
	close_btn.add_theme_font_size_override("font_size", 48)
	close_btn.pressed.connect(func(): Sfx.play("click", -8.0); hud.back())
	close_btn.visible = false
	hud.lowres.add_child(close_btn)
	_read_inset()

func _read_inset() -> void:
	inset = test_inset
	if not OS.has_feature("mobile"): return
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0.0 or safe.size.x <= 0: return
	var k: float = hud.logical.x / win.x
	inset = Vector2(clampf(safe.position.x * k, 24.0, 110.0), clampf((win.x - safe.end.x) * k, 24.0, 110.0))

func playing() -> bool:
	return Main.I != null and Main.I.mode == "play" and hud.screen == "game" and Main.I.player != null

# ───────────── fingers ─────────────
func _to_logical(p: Vector2) -> Vector2:
	return p * hud.logical / hud.get_viewport().get_visible_rect().size

## Returns true when the event is dealt with.
func input(ev: InputEvent) -> bool:
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.5):
		if not pad: pad = true; release_all()
		return false
	if ev is InputEventScreenTouch:
		pad = false
		var p := _to_logical(ev.position)
		if ev.pressed: _down(ev.index, p)
		else: _up(ev.index, p, ev.canceled)
		return true
	if ev is InputEventScreenDrag:
		_move(ev.index, _to_logical(ev.position))
		return true
	return false

func _down(i: int, p: Vector2) -> void:
	if hud.screen == "title" and hud.title_stage == "press":
		hud.leave_press_stage(); return
	if not playing():
		_menu_down(i, p); return
	var f := {role = "look", id = "", start = p, last = p, t = 0.0}
	fingers[i] = f
	var b := _hit(p)
	if not b.is_empty():
		f.role = "btn"; f.id = b.id
		_press(b.id); return
	if drawer: drawer = false
	if p.x < hud.logical.x * 0.42 and p.y > hud.logical.y * 0.3 and not _has_role("stick"):
		f.role = "stick"; stick_at = p; stick = Vector2.ZERO
	elif _count("look") == 2: _pinch = _spread("look")

func _move(i: int, p: Vector2) -> void:
	if not fingers.has(i): return
	var f: Dictionary = fingers[i]
	var d: Vector2 = p - f.last
	f.last = p
	match f.role:
		"stick": _steer(p)
		"look":
			if _count("look") >= 2:
				var s := _spread("look")
				if _pinch > 0.0: Main.I.cam.zoom((_pinch - s) * 0.02)
				_pinch = s
			else: Main.I.cam.look(d.x * LOOK, d.y * LOOK)
		"btn":   # a thumb on attack or guard can still turn the camera
			if f.id in HOLD and playing(): Main.I.cam.look(d.x * LOOK, d.y * LOOK)
		"menu", "grab", "scroll", "mapzoom": _menu_move(f, p, d)

func _up(i: int, p: Vector2, cancelled := false) -> void:
	if not fingers.has(i): return
	var f: Dictionary = fingers[i]; fingers.erase(i)
	match f.role:
		"stick": _steer(stick_at)
		"look": _pinch = 0.0
		"btn": _release(f.id)
		_: _menu_up(f, p, cancelled)

func _has_role(r: String) -> bool: return _count(r) > 0
func _count(r: String) -> int:
	var n := 0
	for k in fingers: if fingers[k].role == r: n += 1
	return n
func _spread(r: String) -> float:
	var ps := []
	for k in fingers: if fingers[k].role == r: ps.append(fingers[k].last)
	return ps[0].distance_to(ps[1]) if ps.size() >= 2 else 0.0

func release_all() -> void:
	for k in fingers.keys():
		var f: Dictionary = fingers[k]
		if f.role == "btn": _release(f.id)
		if f.role in ["stick", "look", "btn"]: fingers.erase(k)
	if stick != Vector2.ZERO or fast: _steer(stick_at)

# ───────────── play: stick and buttons ─────────────
## The stick sets the move actions. A light tilt walks, more runs, and pulled far out it sprints.
func _steer(p: Vector2) -> void:
	var v := (p - stick_at) / STICK_R
	var l := v.length()
	stick = v.limit_length(1.0)
	fast = l > (1.35 if fast else 1.6)
	var dir := v.normalized() if l > 0.18 else Vector2.ZERO
	for a: Array in [["move_l", -dir.x], ["move_r", dir.x], ["move_f", -dir.y], ["move_b", dir.y]]:
		if a[1] > 0.02: Input.action_press(a[0], a[1])
		elif Input.is_action_pressed(a[0]): Input.action_release(a[0])
	if l > 0.18 and l < 0.55: Input.action_press("walk")
	elif Input.is_action_pressed("walk"): Input.action_release("walk")

func _send(a: String, down: bool) -> void:
	var e := InputEventAction.new(); e.action = a; e.pressed = down; e.strength = 1.0 if down else 0.0
	Input.parse_input_event(e)

func _press(id: String) -> void:
	match id:
		"more": drawer = not drawer; Sfx.play("page", -14.0)
		"menu", "inv", "quests", "guide", "sheet", "map": pass      # on release
		"bodyb": body_break = true; _send("b", true)
		"b": body_break = false; _send("b", true)
		_: _send(id, true)
	if id == "atk": _atk_t = 0.0

func _release(id: String) -> void:
	match id:
		"more": pass
		"menu": Main.I.pause(true)
		"inv": hud.toggle_inv()
		"quests": hud.toggle_quests()
		"guide": hud.toggle_guide()
		"sheet": hud.toggle_sheet()
		"map": hud.toggle_map()
		"bodyb": _send("b", false)
		_: _send(id, false)

func _hit(p: Vector2) -> Dictionary:
	var best := {}; var bd := 1.0
	for b in btns:
		var d := INF
		if b.has("rect"): d = 0.5 if (b.rect as Rect2).grow(6.0).has_point(p) else INF
		else: d = p.distance_to(b.p) / (b.r + 9.0)
		if d < bd: bd = d; best = b
	return best

func _add(id: String, p: Vector2, r: float, g: String, n: String, more := {}) -> void:
	var b := {id = id, p = p, r = r, g = g, n = n}
	b.merge(more); btns.append(b)

## Everything that can be pressed right now, laid out from the screen's corners.
func layout(S: Vector2) -> void:
	btns.clear()
	var m := Main.I; var p := m.player
	var R := S.x - inset.y; var B := S.y
	# top right: menus
	var tx := R - 36.0
	_add("menu", Vector2(tx, 46), 34, "≡", "Menu")
	_add("map", Vector2(tx - 80, 46), 34, "图", "Map")
	_add("inv", Vector2(tx - 160, 46), 34, "囊", "Bag")
	_add("quests", Vector2(tx - 240, 46), 34, "录", "Quests")
	_add("more", Vector2(tx - 320, 46), 34, "…", "More", {lit = drawer})
	if drawer:
		var i := 0
		for x: Array in [["sheet", "修", "Record"], ["guide", "书", "Guide"], ["sheathe", "鞘", "Sheathe"], ["sense", "感", "Sense"], ["dance", "舞", "Dance"], ["flip", "翻", "Flip"]]:
			if x[0] == "sense" and not G.techs.has("sense"): continue
			_add(x[0], Vector2(tx - 6 - (i % 3) * 104, 156 + (i / 3) * 104), 42, x[1], x[2], {lit = (x[0] == "sense" and G.sense_on) or (x[0] == "sheathe" and G.sheathed)}); i += 1
	_add("sheet", Vector2.ZERO, 0, "", "", {rect = Rect2(inset.x, 6, STATUS_W, STATUS_H), plain = true})
	# right thumb
	_add("atk", Vector2(R - 150, B - 150), 74, "拳" if G.sheathed else "斩", "Attack")
	_add("dash", Vector2(R - 294, B - 74), 50, "闪", "Dodge", {off = p.swimming})
	_add("jump", Vector2(R - 48, B - 278), 50, "升" if p.ride else "跃", "Rise" if p.ride else "Jump")
	if p.ride: _add("descend", Vector2(R - 172, B - 304), 50, "降", "Sink")
	else: _add("guard", Vector2(R - 172, B - 304), 50, "守", "Guard", {lit = p.block})
	_add("lock", Vector2(R - 288, B - 204), 50, "锁", "Lock", {lit = p.lock != null})
	# arts, on the next arc
	var spots := [Vector2(R - 404, B - 52), Vector2(R - 404, B - 156), Vector2(R - 398, B - 260)]
	var arts := G.ARTS.filter(func(a): return a.k in ["q", "e", "r"])
	for i in arts.size():
		var a: Dictionary = arts[i]
		var locked: bool = G.realm() < a.r
		_add(a.k, spots[i], 45, a.g, {q = "Palm", e = "Fall", r = "Swords"}[a.k], {off = locked or p.qi < a.qi * G.qi_k(), cd = 0.0 if locked else p.cd[a.k] / a.cd, left = p.cd[a.k]})
	# what is in front of you
	if p.interact_target:
		var n: Node3D = p.interact_target
		_add("interact", Vector2.ZERO, 0, "", str(n.verb) if n is Pickup else "Speak", {rect = Rect2(R - 640, B - 392, 230, 68)})
	# bottom centre: cultivation and pills, in one row where it fits
	var left := maxf(S.x * 0.27, 330.0); var right := R - 470.0
	var row := []
	row.append(["c", "坐", "Sit", {lit = p.state == "sit"}])
	row.append(["t", "练", "Train", {lit = p.state == "train"}])
	row.append(["b", "破", "Break", {lit = (G.full() or G.bfull()) and G.fatigue <= 20.0, off = not (G.full() or G.bfull())}])
	if G.full() and G.bfull(): row.append(["bodyb", "体", "Body", {lit = G.fatigue <= 20.0}])
	var pills := []
	for i in 5: if G.hotbar[i] != "": pills.append(i)
	var step := 88.0; var pstep := 72.0
	var one := row.size() * step + pills.size() * pstep <= right - left
	var x := right - (row.size() * step + (pills.size() * pstep if one else 0.0))
	for b: Array in row:
		_add(b[0], Vector2(x + 40, B - 48), 40, b[1], b[2], b[3]); x += step
	var py := B - 80.0 if one else B - 164.0
	if not one: x = right - pills.size() * pstep
	for i: int in pills:
		_add("hot%d" % (i + 1), Vector2.ZERO, 0, "", "", {rect = Rect2(x, py, 64, 64), pill = i}); x += pstep
	# learnt techniques above them
	var have := G.TECH_KEYS.filter(func(k): return G.techs.has(k))
	x = right - have.size() * step; var ty := B - (142.0 if one or pills.is_empty() else 218.0)
	for k: String in have:
		var tc: Dictionary = G.TECHS[k]; var ok := G.tech_ready(k)
		_add(k, Vector2(x + 40, ty), 40, tc.g, {heavy = "Fist", burst = "Burst", refine = "Boil", pressure = "Press"}[k], {off = not ok, cd = p.cd[k] / tc.cd if ok else 0.0, left = p.cd[k],
			lit = (k == "refine" and G.refine_t > 0.0) or (k == "pressure" and m.director.pressure_on)}); x += step

# ───────────── painting (called by the HUD) ─────────────
const STATUS_W := 470.0
const STATUS_H := 164.0

func paint(c: Control, S: Vector2, m: Main) -> void:
	layout(S)
	_paint_status(c, m)
	if pad: return
	var held := {}
	for k in fingers: if fingers[k].role == "btn": held[fingers[k].id] = true
	for b in btns:
		if b.has("plain"): continue
		var down: bool = held.has(b.id)
		if b.has("pill"): _paint_pill(c, b, down); continue
		if b.has("rect"):
			c.draw_style_box(hud.frame_sb, b.rect)
			if down: c.draw_rect(b.rect, Color(hud.GOLD, 0.25))
			hud._txt(c, hud.pix, (b.rect as Rect2).get_center() + Vector2(0, 9), b.n, 24, hud.GOLD, HORIZONTAL_ALIGNMENT_CENTER); continue
		var lit: bool = b.get("lit", false); var off: bool = b.get("off", false)
		c.draw_circle(b.p, b.r, Color(0.45, 0.33, 0.12, 0.75) if down else (Color(0.3, 0.22, 0.08, 0.6) if lit else Color(0.03, 0.035, 0.04, 0.5)))
		c.draw_arc(b.p, b.r - 1.0, 0.0, TAU, 40, Color(0, 0, 0, 0.7), 6.0)
		c.draw_arc(b.p, b.r - 1.0, 0.0, TAU, 40, Color(hud.GOLD, 0.95 if lit or down else 0.55), 2.0)
		var col: Color = Color(1, 1, 1, 0.28) if off else (hud.GOLD if lit else hud.PAPER)
		var small: bool = b.r < 36.0
		var gs := int(b.r * (0.9 if small else 0.95))
		hud._txt(c, hud.brush if b.g.unicode_at(0) > 0x2fff else hud.pix, b.p + Vector2(0, gs * (0.36 if small else 0.18)), b.g, gs if b.g.unicode_at(0) > 0x2fff else 48, col, HORIZONTAL_ALIGNMENT_CENTER)
		if b.get("cd", 0.0) > 0.0:
			var k: float = clampf(b.cd, 0.0, 1.0)
			c.draw_arc(b.p, b.r * 0.5, -PI * 0.5, -PI * 0.5 + TAU * k, 32, Color(0, 0, 0, 0.6), b.r)
			hud._txt(c, hud.pix, b.p + Vector2(0, 4), "%.1f" % b.left if b.left < 10.0 else "%d" % ceili(b.left), 24, hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		hud._txt(c, hud.pix, b.p + Vector2(0, b.r + 20.0 if small else b.r * 0.68), b.n, 24, Color(1, 1, 1, 0.35 if off else 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	# the stick: where the thumb rests, or a faint hint of where to put it
	var on_stick := _has_role("stick")
	var at := stick_at if on_stick else Vector2(inset.x + 170.0, S.y - 170.0)
	c.draw_circle(at, STICK_R, Color(0.03, 0.035, 0.04, 0.35 if on_stick else 0.2))
	c.draw_arc(at, STICK_R, 0.0, TAU, 48, Color(hud.GOLD, 0.6 if on_stick else 0.25), 2.0)
	if on_stick: c.draw_arc(at, STICK_R * 1.6, 0.0, TAU, 48, Color(hud.JADE, 0.7 if fast else 0.15), 2.0)
	c.draw_circle(at + stick * STICK_R, 38.0, Color(hud.JADE if fast else hud.GOLD, 0.55 if on_stick else 0.18))

func _paint_pill(c: Control, b: Dictionary, down: bool) -> void:
	var r: Rect2 = b.rect
	c.draw_style_box(hud.slot_sb, r)
	if down: c.draw_rect(r, Color(hud.GOLD, 0.25))
	var k := G.hot_pill(b.pill)
	if k == "": hud._txt(c, hud.pix, r.get_center() + Vector2(0, 8), "none", 24, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER); return
	var rid := k.get_slice(":", 0); var rec: Dictionary = G.RECIPES[rid]
	c.draw_texture_rect(Icons.pill(rec.get("col", Color("c8a8ff")), int(k.get_slice(":", 1)), rid == "failed", G.RECIPES.keys().find(rid)), r.grow(-7), false)
	hud._txt(c, hud.pix, Vector2(r.end.x - 3, r.end.y - 4), G.fmt(int(G.elixirs.get(k, 0))), 24, hud.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)

## A compact status panel for the top-left corner (tap it for the cultivation record).
func _paint_status(c: Control, m: Main) -> void:
	var p := m.player; var t: float = hud.t
	var r := Rect2(inset.x, 6, STATUS_W, STATUS_H)
	c.draw_style_box(hud.frame_sb, r)
	var data: Dictionary = G.realm_data(); var z: String = data.z
	var sc := r.position + Vector2(56, 80)
	c.draw_circle(sc, 38, hud.CINNABAR.darkened(0.15)); c.draw_arc(sc, 41, 0, TAU, 40, Color(data.aura, 0.8), 2.0)
	hud._txt(c, hud.brush, sc + Vector2(0, -3), z.substr(0, 1), 32, hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	hud._txt(c, hud.brush, sc + Vector2(0, 28), z.substr(1, 1), 32, hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if G.path != "":
		var pd: Dictionary = G.PATHS[G.path]
		c.draw_circle(sc + Vector2(32, 34), 15, Color(0, 0, 0, 0.8)); hud._txt(c, hud.brush, sc + Vector2(32, 43), pd.g, 24, pd.col, HORIZONTAL_ALIGNMENT_CENTER)
	var x := r.position.x + 110.0; var y := r.position.y; var w := 250.0
	hud._txt(c, hud.pix, Vector2(x, y + 34), "%s %s" % [G.qname(), G.stage_name()], 24, hud.PAPER)
	var hk := p.hp / p.max_hp()
	hud._bar(c, Rect2(x, y + 46, w, 14), hk, Color("c0392b").lerp(Color("e8574a"), 0.5 + 0.5 * sin(t * 8.0)) if hk < 0.3 else Color("c4402e"), Color(0, 0, 0, 0.5), hud._smooth("hp", hk, 2.5), Color(1, 0.85, 0.7, 0.65))
	hud._txt(c, hud.pix, Vector2(x + w + 12, y + 62), G.fmt(ceilf(p.hp)), 24, hud.PAPER)
	var sk := p.stamina / p.STAM_MAX
	hud._bar(c, Rect2(x, y + 70, w * 0.6, 6), sk, Color("ff8060") if p.stam_flash > 0.0 and fmod(t * 10.0, 1.0) > 0.5 else Color("e8d890"))
	hud._bar(c, Rect2(x, y + 86, w, 10), p.qi / p.max_qi(), Color("3fc6a0"))
	hud._txt(c, hud.pix, Vector2(x + w + 12, y + 98), G.fmt(floorf(p.qi)), 24, hud.JADE)
	var ck := G.bt_progress(false) if G.lvl < G.LAST else 1.0; var bk := G.bt_progress(true) if G.blvl < G.BLAST else 1.0
	hud._bar(c, Rect2(x, y + 106, w, 6), hud._smooth("cult", ck, 4.0), Color(hud.GOLD, 0.7 + 0.3 * sin(t * 6.0)) if G.full() else Color("d8c890"))
	hud._bar(c, Rect2(x, y + 118, w, 6), hud._smooth("body", bk, 4.0), Color("ffd0a0") if G.bfull() else Color("e08850"))
	var line := "Qi %s · Body %s" % [hud.odds_text(false) if G.lvl < G.LAST else "peak", hud.odds_text(true) if G.blvl < G.BLAST else "peak"]
	if G.fatigue > 20.0: line = "Fatigue %d: rest first" % int(G.fatigue)
	hud._txt(c, hud.pix, Vector2(x, y + 146), line, 24, Color("ff9070") if G.fatigue > 20.0 else hud.odds_col(false, t))
	# pills at work, blood surge
	var bx := r.position.x + 20.0; var by := r.end.y + 26.0
	for b in G.buffs:
		c.draw_circle(Vector2(bx, by), 18, Color(0, 0, 0, 0.6))
		hud._txt(c, hud.brush, Vector2(bx, by + 9), "食" if b.k == "meal" else G.RECIPES[b.k].g, 24, Color("e0a050") if b.k == "meal" else hud.JADE, HORIZONTAL_ALIGNMENT_CENTER)
		hud._txt(c, hud.pix, Vector2(bx + 22, by + 8), "%dm" % ceili(b.t / 60.0) if b.t > 60.0 else "%ds" % int(b.t), 24, hud.DIM); bx += 80.0
	if G.blood_fire() > 0: hud._txt(c, hud.pix, Vector2(bx, by + 8), "Blood ×%.3f %s" % [G.blood_mult(), hud.clock(G.blood_left())], 24, Color("ff5a6a"))

# ───────────── menus: taps, scrolling, the map ─────────────
func _mouse_ev(ev: InputEventMouse, p: Vector2) -> void:
	ev.position = p * 0.5; ev.global_position = p * 0.5   # the HUD's canvas is drawn at half size
	hud.lowres.push_input(ev)

func _mouse_to(p: Vector2, rel := Vector2.ZERO, held := false) -> void:
	var e := InputEventMouseMotion.new(); e.relative = rel * 0.5; e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_mouse_ev(e, p)

func _mouse_btn(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	_mouse_ev(e, p)

## The front control under a point.
func _pick(n: Node, p: Vector2) -> Control:
	var kids := n.get_children()
	for i in range(kids.size() - 1, -1, -1):
		var k := kids[i]
		if k is CanvasItem and not k.visible: continue
		if k is Control:
			var inside: bool = (k as Control).get_global_rect().has_point(p)
			if (k is ScrollContainer or k.clip_contents) and not inside: continue
			var c := _pick(k, p)
			if c: return c
			if inside and k.mouse_filter != Control.MOUSE_FILTER_IGNORE: return k
	return null

func _menu_down(i: int, p: Vector2) -> void:
	_fling = null
	var c := _pick(hud.lowres, p)
	var f := {role = "menu", id = "", start = p, last = p, t = 0.0, ctl = c, sc = null}
	fingers[i] = f
	if _map() and _count("grab") + _count("menu") + _count("mapzoom") >= 2:   # two fingers on the map
		for k in fingers:
			if fingers[k].role == "grab": _mouse_btn(fingers[k].last, false)
			fingers[k].role = "mapzoom"
		_pinch = _spread("mapzoom"); return
	if c == null: return
	if c is Slider or c is TextEdit or c.has_meta("drag"):
		f.role = "grab"; _mouse_to(p); _mouse_btn(p, true); return
	var n: Node = c
	while n:
		if n is ScrollContainer:
			var bar: VScrollBar = n.get_v_scroll_bar()
			if bar.max_value > bar.page + 1.0: f.sc = n; break
		n = n.get_parent()

func _map() -> MapView:
	for c in hud.ui.get_children(): if c is MapView and not c.is_queued_for_deletion(): return c
	return null

func _menu_move(f: Dictionary, p: Vector2, d: Vector2) -> void:
	match f.role:
		"grab": _mouse_to(p, d, true)
		"mapzoom":
			var s := _spread("mapzoom"); var mv := _map()
			if mv and _pinch > 1.0 and s > 1.0: mv._zoom(s / _pinch)
			_pinch = s
		"menu":
			if p.distance_to(f.start) > 16.0:
				f.role = "scroll"
				if is_instance_valid(f.sc): _scroll_y = f.sc.scroll_vertical; _fling_v = 0.0
		"scroll":
			if is_instance_valid(f.sc):
				_scroll_y = clampf(_scroll_y - d.y, 0.0, f.sc.get_v_scroll_bar().max_value); f.sc.scroll_vertical = int(_scroll_y)
				_fling_v = lerpf(_fling_v, -d.y / maxf(get_process_delta_time(), 0.004), 0.4)

func _menu_up(f: Dictionary, p: Vector2, cancelled: bool) -> void:
	match f.role:
		"grab": _mouse_btn(p, false); _mouse_to(Vector2(-4000, -4000)); _type()
		"menu":
			if cancelled: return
			_mouse_to(p); _mouse_btn(p, true); _mouse_btn(p, false); _mouse_to(Vector2(-4000, -4000))
			_type()
		"scroll":
			if is_instance_valid(f.sc) and f.t < 0.08: _fling = f.sc
		"mapzoom": _pinch = 0.0

func _process(dt: float) -> void:
	_inset_t -= dt
	if _inset_t <= 0.0: _inset_t = 1.0; _read_inset()
	var play := playing()
	if not play: release_all(); drawer = false
	for k in fingers: if fingers[k].role == "stick": _steer(fingers[k].last)   # a connected gamepad's stick lets go of actions held by code
	for k in fingers:
		var f: Dictionary = fingers[k]
		f.t += dt
		if f.role == "scroll" and f.last != f.get("seen", Vector2.INF): f.seen = f.last; f.t = 0.0   # time since it last moved
		if f.role == "btn" and f.id == "atk":   # hold to keep striking
			_atk_t += dt
			if _atk_t > 0.22 and play: _atk_t = 0.0; Main.I.player.press("atk")
	if _fling:
		if not is_instance_valid(_fling) or absf(_fling_v) < 20.0: _fling = null
		else:
			_scroll_y = clampf(_scroll_y + _fling_v * dt, 0.0, _fling.get_v_scroll_bar().max_value); _fling.scroll_vertical = int(_scroll_y)
			_fling_v *= exp(-4.0 * dt)
	# the close button, for every page that Esc closes on a PC
	close_btn.visible = Main.I != null and not Main.I.mode in ["loading", "play"] and (hud.screen in ["inv", "map", "quests", "crew", "guide", "sheet", "dialog", "debug", "pause", "bug"])
	if close_btn.visible:
		close_btn.size = Vector2(72, 72); close_btn.position = Vector2(hud.logical.x - inset.y - 66, 10)
	_keyboard()

## Bring up the on-screen keyboard for a tapped text box (the engine doesn't for boxes on the HUD's own canvas),
## and put it away when another control is tapped.
var _typing := false
func _type() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): return
	var foc: Control = hud.lowres.gui_get_focus_owner()
	if foc is LineEdit:
		DisplayServer.virtual_keyboard_show(foc.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT, foc.max_length if foc.max_length > 0 else -1, foc.text.length()); foc.caret_column = foc.text.length(); _typing = true
	elif foc is TextEdit:
		DisplayServer.virtual_keyboard_show(foc.text, Rect2(), DisplayServer.KEYBOARD_TYPE_MULTILINE, -1, foc.text.length())
		foc.set_caret_line(foc.get_line_count() - 1); foc.set_caret_column(foc.get_line(foc.get_line_count() - 1).length()); _typing = true
	elif _typing: DisplayServer.virtual_keyboard_hide(); _typing = false

## Slide the page up when the on-screen keyboard would cover the box being typed in.
func _keyboard() -> void:
	var want := 0.0
	var kb := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	var foc: Control = hud.lowres.gui_get_focus_owner()
	if kb > 0 and foc and (foc is LineEdit or foc is TextEdit):
		var top: float = hud.logical.y * (1.0 - float(kb) / maxf(1.0, DisplayServer.window_get_size().y))
		want = maxf(0.0, foc.get_global_rect().end.y + _lift + 20.0 - top)
	if absf(want - _lift) > 1.0:
		_lift = want
		hud.ui.position.y = -_lift; hud.bug_layer.position.y = -_lift

# ───────────── words: what a key does becomes what a finger does ─────────────
static var _rx: RegEx
const SWAPS := [
	["Press F near people to speak.", "Walk up to people and tap Speak."],
	["Press H for the guidebook.", "The guidebook is under More."],
	["(Tab, Masteries)", "(tap your status panel, Masteries)"], ["(Tab, Assistants)", "(tap your status panel, Assistants)"],
	["from the Cultivation sheet (Tab)", "from your cultivation record"],
	["  (sheathed, Y to draw)", "  (sheathed)"], ["  (Y to sheathe and fight bare-handed)", ""],
	["Train (T) to raise", "Train to raise"], ["Hotkey  (press 1-5 in play to take it)", "Quick slot  (a button in play)"],
	["  (click, Enter or A)", ""], ["CULTIVATION RECORD    Tab", "CULTIVATION RECORD"], ["QUEST LOG    L", "QUEST LOG"], ["GUIDEBOOK    H", "GUIDEBOOK"], ["REPORT A BUG    F8", "REPORT A BUG"],
	["spend qi · Q E R", "spend qi"], ["manuals carried by certain foes · Z X V G", "manuals carried by certain foes"],
	["H or Esc to close", ""], ["L or Esc to close", ""], ["F9 or Esc to close", ""],
	[" on key ", " in slot "], ["Key ", "Slot "], ["key Q  ·  ", ""], ["key E  ·  ", ""], ["key R  ·  ", ""],
	["ready  ·  key Z", "ready"], ["ready  ·  key X", "ready"], ["ready  ·  key V", "ready"], ["ready  ·  key G", "ready"],
	["Space in the air", "Jump in the air"], ["Shift in the air", "Dodge in the air"], ["Space three times", "Jump three times"], ["Shift while striking", "Dodge while striking"], ["Shift again mid-roll", "Dodge again mid-roll"],
	["Space rises, Ctrl sinks, double-tap W for speed.", "Rise and Sink buttons, pull the stick far out for speed."],
	["Roll  ·  Shift", "Roll  ·  Dodge"],
	["Mouse sensitivity", "Look sensitivity"],
	["Hover a mark to read it.", "Tap a mark to read it."], ["Scroll out to see it whole.", "Pinch to zoom out and see it whole."],
	["press B to break through (Shift+B for the body)", "tap Break to break through (a Body button appears when both are ready)"],
	["Tab → ", "Record → "], ["Fist (Z, ", "Fist ("], ["Burst (X, ", "Burst ("], ["Art (V, ", "Art ("], ["Pressure (G, ", "Pressure ("],
	["Press I for your inventory.", "Tap Bag for your inventory."], ["Stand by one and press F to gather it.", "Stand by one and tap Gather."],
	["Press L for the quest log", "Tap Quests for the quest log"], ["Learnt ones show above your arts bar.", "Learnt ones show as buttons at the bottom of the screen."],
	["hover or arrow to an item to read it, and click or press Enter to use it", "tap an item to read it, then use it with the button on the right"],
	["press jump three times", "tap Jump three times"], ["shown under your status panel", "shown in your status panel above 20"],
	["Press G to let your qi", "Let your qi"], [", again to stop;", " until you tap it again;"],
]

static func words(s: String) -> String:
	if not on or s.length() < 3: return s
	for w: Array in SWAPS: s = s.replace(w[0], w[1])
	if _rx == null: _rx = RegEx.create_from_string(" ?\\((?:C|T|B|F|M|I|L|H|Q|Y|1|2|3|4|Tab|Shift\\+B)\\)")
	return _rx.sub(s, "", true)

## Guidebook pages that are all about controls, rewritten for fingers.
const PAGES := {
	"start": ["You are a young disciple of the Azure Cloud Sect. Two ladders make you stronger: Qi (your realm) and Body.",
		"Put your left thumb down on the left half of the screen to move: a light tilt walks, more runs, pulled far out you sprint. Drag anywhere on the right to look around. Pinch to zoom.",
		"1.  Speak with Elder Wen in the main hall: walk up to people and tap Speak. He gives missions for spirit stones and sect merit.",
		"2.  Tap Sit in a spirit array to gather qi. When the qi bar is full, tap Break to break through.",
		"3.  Tap Train in the training yard by the gate. Fighting also trains the body.",
		"4.  Brew pills at Alchemist Lu's cauldron (or buy the plain ones), open chests and gather glowing herbs in the wild. Take pills from the Bag, or give them a quick slot there.",
		"Menu, Map, Bag and Quests are at the top right. More holds this guide, your cultivation record, sheathing and emotes. Tapping your status panel also opens the record."],
	"map": ["Tap Map for the map of the valley. It marks the sect, landmarks and the people you can speak to.",
		"气 marks qi pools to meditate in and 练 marks training grounds; faded ones need a higher realm. Tap a mark to read it.",
		"The rings are the stops of the three paths; the first lies in each path's own hall. Zoom in to see the two grounds of a stop.",
		"The buttons beside the map show herb patches and foes (red ones are awake). The gold circle is your current goal.",
		"Drag to move the map, pinch to zoom."],
	"combat": ["Attack strikes: tap for each blow or hold to keep striking. Hold Guard to block. Guarding just before a hit parries it and reflects bolts.",
		"Dodge rolls; hold it, or pull the stick far out, to sprint. Lock keeps the camera on a foe. While holding Attack or Guard, slide the same thumb to turn the camera.",
		"Arts cost qi: Qi Palm, Mountain Fall (from Qi Condensation) and Flying Swords (from Foundation). They sit left of the attack buttons.",
		"Every hunting ground has foes of its own levels, which never change; the map shows them. A foe's label shows their Qi and Body realm: red means above you.",
		"Elites (Iron Tiger Wu, the Renegade Sect Master, the Wardens) carry a big health bar and drop gear and manuals.",
		"More → Sheathe puts your blade on your back and you fight bare-handed: quicker blows, shorter reach, and your Body realm adds to them. Tap it again to draw.",
		"Swimming: you cannot dodge in the water. Pull the stick far out to swim faster.",
		"Guarding slows you to a careful step: you can move while blocking. You can also steer a little while striking.",
		"Your Body realm adds 4% running speed per realm."],
	"move": ["Qi Condensation: Dodge in the air dashes once per jump (Air Dash).",
		"Foundation: Dodge while striking breaks into a Gale Lunge that cuts every foe in its path.",
		"Golden Core: Dodge again during a roll vanishes you a few metres on (Shadow Step, 6 qi).",
		"Every dodge, dash, lunge and shadow step costs stamina (the thin pale bar under your health). It refills quickly once you stop: use them often, but you cannot spam them.",
		"Record → Techniques lists every movement art and when it opens."],
	"sword": ["From Foundation, tap Jump three times to step onto your flying sword.",
		"Hold Rise and Sink to change height; it holds when you let go. Pull the stick far out for full speed.",
		"Sink to the ground to step off. The Cloud Sea Terrace floats east of the sect and can only be reached by sword."],
}
