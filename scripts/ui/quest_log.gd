extends Control
## The quest log (L): every task under way, open or finished on the left, the chosen one on the right.

var hud
var pick := ""
var page: VBoxContainer
var list: VBoxContainer
var buttons := {}
var quests: Array[Dictionary] = []

func _init(h, id := "") -> void:
	hud = h; pick = id

## Every quest as {id, group (active / open / done), title, giver, text, where, n, count, reward, note, ready}.
static func collect() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var add := func(d: Dictionary) -> void:
		var q := {giver = "", text = "", where = "", n = 0, count = 0, reward = "", note = "", ready = false}
		q.merge(d, true); out.append(q)
	# your own road
	if not G.met_elder:
		add.call({id = "main", group = "active", title = "Speak with Elder Wen", text = "The sect's elder is waiting for the disciple who woke in the spirit array.", where = "Main hall, top of the sect"})
	elif G.realm() < 1:
		add.call({id = "main", group = "active", title = "Let qi stir", text = "Meditate (C) in the spirit array until your Max Qi meets the stage's requirement, then break through (B). Reach %s." % G.qname(1), where = "Sect spirit array", n = G.lvl, count = G.MINORS})
	elif G.lvl < G.BOSS_LVL and not G.won:
		add.call({id = "main", group = "active", title = "The road to %s" % G.qname(G.BOSS_LVL / G.MINORS), text = "Climb the Qi ladder. When you reach %s, the Crimson Elder comes down to the summit." % G.qname(G.BOSS_LVL / G.MINORS), where = "The best qi ground open to you", n = G.lvl, count = G.BOSS_LVL})
	elif not G.won:
		add.call({id = "main", group = "active", title = "Face the Crimson Elder", text = "The Crimson Elder waits on the summit. He fights at %s, far above most who climb to him." % G.qname(G.BOSS_FIGHT_LVL / G.MINORS), where = "Summit of Severed Clouds, far south"})
	elif G.lvl < G.LAST:
		add.call({id = "main", group = "active", title = "The road to %s" % G.qname(G.NREALMS - 1), text = "The Crimson Elder is broken, and the heavens are still far above: %s is the last of %d realms. Next: %s." % [G.qname(G.NREALMS - 1), G.NREALMS, G.qname(mini(G.realm() + 1, G.NREALMS - 1))], where = "The best grounds for your realm", n = G.lvl % G.MINORS, count = G.MINORS})
	if G.realm() >= 1 and G.path == "":
		add.call({id = "path", group = "active", title = "Choose your path", text = "Elder Wen teaches the Righteous and Beast paths. The third is taught by a veiled man at the Sunken Shrine.", where = "Elder Wen, or the Veiled Man at the shrine"})
	elif G.path != "" and G.sub == "" and G.realm() >= 2:
		add.call({id = "path", group = "active", title = "Deepen your path", text = "You have walked your path far enough to choose how you will walk the rest of it.", where = "The Veiled Man at the shrine" if G.path == "demonic" else "Elder Wen, main hall"})
	# Elder Wen's missions
	for k: String in G.MISSIONS:
		var m: Dictionary = G.MISSIONS[k]
		var pay := "%s spirit stones  ·  %d sect merit  ·  %s renown" % [G.fmt(G.mission_stones(m)), G.mission_merit(m), G.fmt(G.mission_rep(m))]
		var d := {id = "m_" + k, title = m.n, giver = "Elder Wen", text = m.text, where = m.where, reward = pay}
		var times := int(G.missions_done.get(k, 0))
		if G.mission == k:
			d.merge({group = "active", n = G.mission_n, count = m.count, ready = G.mission_ready()})
			if d.ready: d.where = "Return to Elder Wen, main hall"
		else:
			var need := int(m.get("req", 0))
			d.group = "open"
			d.note = "Needs %s." % G.qname(need) if G.realm() < need else ("Elder Wen gives one mission at a time." if G.mission != "" else "Ask Elder Wen in the main hall for it.")
			d.locked = G.realm() < need
		add.call(d)
		if times > 0: add.call({id = "d_" + k, group = "done", title = "%s  ×%d" % [m.n, times], giver = "Elder Wen", text = m.text, note = "Completed %d time%s. It can be taken again." % [times, "" if times == 1 else "s"]})
	# Herb-mistress Yun's three tasks
	for i in G.HERB_QUESTS.size():
		var h: Dictionary = G.HERB_QUESTS[i]
		var d := {id = "h_%d" % i, title = h.n, giver = "Herb-mistress Yun", text = h.text, reward = "A harvesting assistant (%d of 3)" % (i + 1), where = "Anywhere herbs grow"}
		if h.kind == "fox": d.where = "Eastern Pines"
		if i < G.assistants: d.merge({group = "done", note = "Completed: the assistant works for you.", reward = "", where = ""}, true)
		elif i > G.assistants: continue
		elif G.hq_on:
			var n := G.hq_n
			if h.kind == "deliver":
				n = 0
				for hk: String in G.herbs: if int(hk.get_slice(":", 1)) >= 2: n += int(G.herbs[hk])
			d.merge({group = "active", n = mini(n, h.count), count = h.count, ready = n >= h.count})
			if d.ready: d.where = "Return to Herb-mistress Yun, beside Alchemist Lu"
		else: d.merge({group = "open", note = "Ask Herb-mistress Yun, beside Alchemist Lu, for it."})
		add.call(d)
	# Alchemist Lu's five tasks, one meridian after another
	for i in mini(G.meridians + 1, G.PILL_QUESTS.size()):
		var q: Dictionary = G.PILL_QUESTS[i]
		var d := {id = "p_%d" % i, title = q.n, giver = "Alchemist Lu", text = q.text, where = q.where, reward = "%d timed pills at once" % (i + 2)}
		if i < G.meridians: d.merge({group = "done", note = "Completed: the meridian stands open.", reward = "", where = ""}, true)
		elif G.pq_on:
			d.merge({group = "active", n = G.pq_count(), count = q.count, ready = G.pq_ready()})
			if d.ready: d.where = "Return to Alchemist Lu, in the sect"
		else: d.merge({group = "open", locked = G.realm() < q.req, note = "Needs %s." % G.qname(q.req) if G.realm() < q.req else "Ask Alchemist Lu in the sect for it."})
		add.call(d)
	# the Veiled Man's contracts
	if G.path == "demonic":
		for k: String in G.DARK:
			var m: Dictionary = G.DARK[k]
			var d := {id = "k_" + k, title = m.n, giver = "The Veiled Man", text = m.text, reward = "%d blood stones  ·  %s infamy" % [G.dark_blood(m), G.fmt(G.dark_rep(m))]}
			if G.dark == k:
				d.merge({group = "active", n = G.dark_n, count = m.count, ready = G.dark_ready()})
				if d.ready: d.where = "Return to the Veiled Man at the shrine"
			else: d.merge({group = "open", note = "The Veiled Man gives one contract at a time." if G.dark != "" else "Ask the Veiled Man at the Sunken Shrine for it."})
			add.call(d)
	if G.won: add.call({id = "won", group = "done", title = "The Crimson Elder", text = "The Crimson Elder lies broken on the Summit of Severed Clouds.", note = "Completed."})
	return out

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.fit_panel(pc, Vector2(1360, 760))
	add_child(pc)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 10); pc.add_child(root)
	var head := HBoxContainer.new(); root.add_child(head)
	var t: Label = hud._label("Quest log", hud.serif, 34, hud.GOLD); t.autowrap_mode = TextServer.AUTOWRAP_OFF; head.add_child(t)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	var k: Label = hud._label("L or Esc to close", hud.sans, 18, hud.DIM); k.autowrap_mode = TextServer.AUTOWRAP_OFF; head.add_child(k)
	var body := HBoxContainer.new(); body.add_theme_constant_override("separation", 24); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(body)
	var ls := ScrollContainer.new(); ls.custom_minimum_size.x = 580; ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; ls.follow_focus = true; body.add_child(ls)
	list = VBoxContainer.new(); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 2); ls.add_child(list)
	var sc := ScrollContainer.new(); sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body.add_child(sc)
	page = VBoxContainer.new(); page.size_flags_horizontal = Control.SIZE_EXPAND_FILL; page.add_theme_constant_override("separation", 14); sc.add_child(page)
	_fill()

func _fill() -> void:
	for c in list.get_children(): list.remove_child(c); c.queue_free()
	buttons = {}; quests = collect()
	for g: Array in [["active", "Under way"], ["open", "Open to you"], ["done", "Finished"]]:
		var some := quests.filter(func(q): return q.group == g[0])
		if some.is_empty(): continue
		list.add_child(hud._label(g[1], hud.serif, 26, hud.GOLD))
		for q: Dictionary in some:
			var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true
			if g[0] == "done" or q.get("locked", false): b.add_theme_color_override("font_color", hud.DIM)
			elif q.ready: b.add_theme_color_override("font_color", hud.JADE)
			b.mouse_entered.connect(func(): b.grab_focus())
			b.focus_entered.connect(func(): _show(q.id))
			b.pressed.connect(func(): _show(q.id))
			list.add_child(b); buttons[q.id] = b
	if not buttons.has(pick): pick = quests[0].id if quests.size() else ""
	var first := pick; pick = ""
	if first != "":
		_show(first)
		(func(): if buttons.has(first): buttons[first].grab_focus()).call_deferred()

func _show(id: String) -> void:
	if id == pick: return
	pick = id
	for c in page.get_children(): page.remove_child(c); c.queue_free()
	for q in quests:
		var tail := "" if q.group != "active" or q.count == 0 else ("   done" if q.ready else "   %d / %d" % [q.n, q.count])
		buttons[q.id].text = ("▸ " if q.id == id else "") + q.title + tail
		if q.id != id: continue
		page.add_child(hud._label(q.title, hud.serif, 30, hud.GOLD))
		if q.giver != "": page.add_child(hud._label("From " + q.giver, hud.sans, 18, hud.DIM))
		page.add_child(hud._label(q.text, hud.sans, 21, hud.PAPER))
		if q.group == "active" and q.count > 0:
			page.add_child(hud._label("Done" if q.ready else "Progress  %d / %d" % [q.n, q.count], hud.sans, 21, hud.JADE))
			var bar := Control.new(); bar.custom_minimum_size = Vector2(0, 18); page.add_child(bar)
			var part: float = float(q.n) / float(q.count)
			bar.draw.connect(func(): hud._bar(bar, Rect2(4, 4, bar.size.x - 24, 10), part, hud.JADE if q.ready else hud.GOLD))
		if q.where != "": page.add_child(hud._label(("Next:  " if q.ready else "Where:  ") + q.where, hud.sans, 21, hud.PAPER))
		if q.reward != "": page.add_child(hud._label("Reward:  " + q.reward, hud.sans, 21, hud.GOLD))
		if q.note != "": page.add_child(hud._label(q.note, hud.sans, 19, hud.DIM))
		if id.begins_with("m_") and q.group == "active" and not q.ready:
			hud._btn(page, "Abandon this mission", func(): G.mission = ""; G.mission_n = 0; G.changed.emit(); _fill())
	Sfx.play("page", -22.0, 0.9)
