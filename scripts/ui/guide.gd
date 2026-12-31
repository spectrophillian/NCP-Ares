class_name Guide
extends Control
## The guidebook (H): short pages on every system, a topic list on the left and the page on the right.

const PAGES := [
	["start", "First steps", [
		"You are a young disciple of the Azure Cloud Sect. Two ladders make you stronger: Qi (your realm) and Body.",
		"1.  Speak with Elder Wen in the main hall (F near people). He gives missions for spirit stones and sect merit.",
		"2.  Meditate (C) in a spirit array to gather qi. When the qi bar is full, break through (B).",
		"3.  Train your body (T) in the training yard by the gate. Fighting also trains it.",
		"4.  Brew pills at Alchemist Lu's cauldron (or buy the plain ones), open chests (F) and gather glowing herbs (F) in the wild. Take pills from the inventory (I).",
		"Press I for your inventory, Tab for your cultivation record, M for the map, L for your quest log, H for this guide and F8 to report a bug."]],
	["map", "The map", [
		"Press M for the map of the valley. It marks the sect, landmarks and the people you can speak to.",
		"气 marks qi pools to meditate in and 练 marks training grounds; faded ones need a higher realm. Hover a mark to read it.",
		"The rings are the stops of the three paths; the first lies in each path's own hall. Zoom in to see the two grounds of a stop.",
		"Press 1 to show herb patches and 2 to show foes (red ones are awake). Press 3 to ring the best grounds for your realm. The gold circle is your current goal.",
		"Mouse wheel or + / − zooms, drag or the arrow keys pan, C centres on you."]],
	["qi", "Qi and realms", [
		"Your Qi realm sets your strike and unlocks arts. There are 300 realms of 9 stages, from Mortal to True Ascendance. The first twelve grow longer one by one; from then on each takes about as long as the one before it.",
		"Meditate (C) to gather qi. Spirit arrays multiply it, in 45 steps: ×2 in the sect's own array, ×1.0K by Golden Immortal, and far more above. No two open grounds are alike: in the first realms a new, stronger one opens every few stages, near the top every ten realms.",
		"All arrays of one step are equally strong, wherever they lie. Sit where you like it best: in the valley, in a town, or in the land of your own path.",
		"Kills leave essence. Meditating also refines that essence into qi.",
		"When the bar is full, hold still and break through (B). It takes a few seconds; moving abandons it."]],
	["body", "Body training", [
		"Your Body realm sets most of your health. It has 300 realms of 9 stages, from Skin Tempering to True Divine Body.",
		"Train (T) to raise it. Training grounds multiply it, in 45 steps of their own that open a little after the qi's: ×1.5 in the sect's yard, ×20 by Starsteel Hide. A ground above your body realm only hurts you.",
		"All training grounds of one step are equally strong. None of them lies near foes, so you can train in peace.",
		"Landing hits, taking blows and kills also train the body.",
		"Training builds fatigue. See Fatigue."]],
	["fatigue", "Fatigue", [
		"Fatigue runs from 0 to 100 and is shown under your status panel.",
		"Training raises it. Meditating and resting lower it. Dying sets it to 100.",
		"Above 20 you cannot break through. At 100, body training gains are halved.",
		"Clear it at once with a Calm Spirit Pill (4) or tea from the tea house keeper by the bridge."]],
	["break", "Breakthroughs and tribulation", [
		"Meditating slowly raises your Max Qi; training slowly raises your Max Health. Each stage has a hard requirement (Max Qi 61 to leave Mortal I, about ×1.38 a stage and ×49 a realm; Max Health 50, about ×1.12 a stage and ×5.7 a realm). After the twelfth realm the qi asks for less: ×1.3 a stage and ×9.2 a realm. The bars under your health and qi show how far you are.",
		"Once you meet the requirement, press B to break through (Shift+B for the body). It never fails. Better rings and some pills make the channelling quicker.",
		"Pills that raise Max Qi (Qi Sea) or Max Health (Vitality) count towards the requirement.",
		"The last stage of every realm calls a Heavenly Tribulation: lightning falls on glowing circles around you. Keep moving and survive every strike to enter the next realm.",
		"A Thunder Ward pill, brewed or bought from Alchemist Lu, makes the next tribulation's lightning weaker. Your strongest one is swallowed by itself.",
		"Breakthroughs cost you: qi for the qi ladder, health for the body. The cost grows with every stage and realm (shown when the bar is full).",
		"After a breakthrough you go straight back to what you were doing: meditating or training.",
		"Past the requirement you keep gathering at a fifth of the speed. A great surplus makes a breakthrough skip stages: one if you are as strong as someone 2 stages ahead, two if 6 ahead, three if 12 ahead. Three is the most.",
		"No realm can be skipped, on either ladder: every leap stops at the ninth stage, and entering a new realm is always a breakthrough of its own.",
		"A seal turns beneath you while you cultivate: qi seals for meditation, body seals for training. It grows with every realm up to the last. After the twelfth every realm inks another twelfth of its outermost ring, every twelve realms begin a new and richer one, and small seals gather on its rim: the ninth only at the very end. Scroll out to see it whole.",
		"Flying from a tribulation (on the sword, or hanging high in the air) brings Heaven's Wrath: twice the strikes, twice as fast, twice as wide, three times the bolts."]],
	["combat", "Combat", [
		"Left mouse attacks, right mouse guards. Keep clicking or hold the button and the blows run on into each other. Guarding just before a hit parries it and reflects bolts.",
		"Shift dodges; hold it to sprint. Hold Left Alt to walk; with a foe locked you back away facing them. F (or middle mouse) locks on.",
		"Arts cost qi: Qi Palm (Q), Mountain Fall (E, from Qi Condensation) and Flying Swords (R, from Foundation).",
		"Every hunting ground has foes of its own levels, which never change; the map shows them. A foe's label shows their Qi and Body realm: red means above you.",
		"Elites (Iron Tiger Wu, the Renegade Sect Master, the Wardens) carry a big health bar and drop gear and manuals.",
		"Y sheathes your blade on your back and you fight bare-handed, a Shaolin form of eight moves: quicker blows, shorter reach, and your Body realm adds to them. Y again draws it.",
		"Swimming: you cannot dodge in the water. Hold Shift to swim faster.",
		"Health and qi slowly return by themselves, even in a fight (qi not while you fly). Meditating restores both quickly, and training restores health.",
		"Guarding slows you to a careful step: you can move while blocking. You can also steer a little while striking.",
		"Your Body realm adds 4% running speed per realm."]],
	["move", "Movement arts", [
		"Qi Condensation: Shift in the air dashes once per jump (Air Dash).",
		"Foundation: Shift while striking breaks into a Gale Lunge that cuts every foe in its path.",
		"Golden Core: Shift again during a roll vanishes you a few metres on (Shadow Step, 6 qi).",
		"Every dodge, dash, lunge and shadow step costs stamina (the thin pale bar under your health). It refills quickly once you stop: use them often, but you cannot spam them.",
		"Tab → Techniques lists every movement art and when it opens."]],
	["mast", "Weapons and masteries", [
		"Two blades: the Jian (balanced, quick) and the Dao (slower, wider cuts that bite deeper), sold by Forge-master Bo. Switch in Tab → Masteries.",
		"The Jian form has six moves, the Dao form five, and each runs back into its first. Turning cuts reach foes at your sides, and the last blows hit hardest.",
		"Masteries rise with use, to level 100: Sword, Blade and Bare Hands from landing blows, Qi Gathering from meditating, Body Training from training, Alchemy from brewing.",
		"Each level adds to what it governs: damage for weapons, qi gained, body points gained, and pill potency and success for alchemy.",
		"Ranks: Adept 10, Expert 25, Master 50, Grandmaster 75, Perfected 100."]],
	["techs", "Techniques", [
		"Manuals for techniques drop from particular foes or sit in chests. Learnt ones show above your arts bar.",
		"Qi Sense (Rogue Disciples) shows foe health and marks only the best cultivation spot and the best training spot open to you, on the compass and with pillars of light.",
		"Iron Mountain Fist (Z, Valley Guards), Dantian Burst (X, Iron Tiger Wu), Blood-Boiling Art (V, Shadow Assassins) and Qi Pressure (G, the Renegade Sect Master).",
		"Each has a requirement before you can use it; Tab → Techniques lists them."]],
	["paths", "Paths and reputation", [
		"From Qi Condensation you may choose a path. Each forks again at Foundation.",
		"Righteous (Elder Wen): unbroken cultivation builds up to ×3, and renown boosts qi.",
		"Beast (Elder Wen): eat herbs raw and refine beast cores at the alchemist.",
		"Demonic (the Veiled Man at the Sunken Shrine): more health, damage and stones; blood stones from kills can be burnt (Tab, or the inventory). Each stone burnt at once adds ×0.001 to qi, training and breakthrough speed for ten minutes; the same number again adds ten minutes. With different numbers the largest burns first and the rest wait.",
		"Each path has a hall at the edge of the valley and a land of its own behind it: the Vale of Clear Light in the south (Righteous), the Drowned Garden in the north (Demonic) and the Roaring Wilds in the east (Beast).",
		"A road leads past the stops of that land. Counting the hall there are seven, and each has a qi array and a training ring that open step by step, the last at Golden Immortal and Starsteel Hide. They are as strong as the public grounds of the same realm, and only the path's own walkers can draw on them. Three hunting grounds lie beside the road, open to all.",
		"Missions give renown, and so does every enemy you defeat; elites give five times as much. Guards and civilians never do: killing the valley guards or taking dark contracts gives infamy.",
		"On the demonic path enemies give far less renown, so your infamy lasts.",
		"The garrison of the Long Wall takes up arms against demonic cultivators, with crossbows from the battlements. Everyone else walks through in peace."]],
	["gear", "Gear and inventory", [
		"Press I for your inventory. Five gear slots: sword (strike), robe (health), pendant (qi), ring (breakthrough speed) and weights (training).",
		"Gear comes in six tiers and lies dormant until you reach its realm. A better find is equipped by itself and the worse is melted for stones.",
		"Forge-master Bo in the training yard forges weights and the first tiers of sword and robe.",
		"In the inventory, hover or arrow to an item to read it, and click or press Enter to use it."]],
	["herbs", "Herbs and alchemy", [
		"Herbs glow in patches in the wild. Stand by one and press F to gather it.",
		"Each herb has a nature (Earth, Heaven, Yin, Yang), a rarity and an age. Older and rarer herbs make stronger pills. The rare ones (Dragon-Bone Moss, Cloud-Veil Orchid, Nightbloom Cereus, Sun Peach) grow only in harsh places: the Frost Pass, the Scorched Ridge and the far outer lands.",
		"At Alchemist Lu's cauldron every pill has its own recipe of four named herbs (the cauldron lists them, green when you carry enough): healing, qi, calm, essence, thunder wards, faster breakthroughs, more qi, better training, strike, health, speed, mastery or stones. Every pill can be brewed, even the ones Alchemist Lu sells.",
		"A pill's grade follows from the age of its herbs alone: 1 year Low, 10 Middle, 100 High, 1,000 Expert, 10,000 Master, 100,000 and older Peak. Mixed ages count as their average, rounded down. Take pills from the inventory (I), one after another as fast as you like; meditating or training goes on.",
		"Instant pills (healing, qi, calm, essence) need no room. At first one timed pill works at a time. Alchemist Lu has five tasks that open one more meridian each, up to six pills at once: from Qi Condensation, Golden Core, Spirit Severing, Body Integration and Tribulation Crossing on. What works on you, and for how long, stands under the weather and your quest.",
		"The higher your Alchemy mastery when you brew, the stronger the pill and the longer a timed one lasts; rarer herbs help too. Mastery never changes the grade. See Weapons and masteries."]],
	["isles", "Floating Isles and waystones", [
		"From Spirit Severing on, every step of the grounds has a pair of places of its own: one with a qi array and a proving ring, and a hunting ground beside it with foes of your realm.",
		"In turn they float above the valley and lie at the six great sights of the outer lands. After Golden Immortal there are no others: every path shares them, up to True Ascendance.",
		"The isles near your realm appear above the valley as you climb. Fly to them; their signs and beacons show from far off.",
		"Waystones stand at the sect, the valley crossroads, every settlement, along each path's land and on every cultivation isle. Touch one to attune, then travel between attuned stones (not mid-fight)."]],
	["assist", "Harvesting assistants", [
		"Herb-mistress Yun stands beside Alchemist Lu. Finish her tasks to hire up to three assistants.",
		"Assistants gather from ready herb patches on their own, wherever you are. Tell each of them which herb to bring, to take whatever is ready, or to rest: in the record (Tab, Assistants) or with Herb-mistress Yun.",
		"At first each of them gathers once every 30 seconds. They get faster as your Herb Gathering mastery grows, up to once every 5 seconds at mastery 100. A patch grows back a minute after it is cut, so a rare herb keeps fewer hands busy.",
		"Every harvest of theirs teaches you a quarter of what the same harvest by your own hand would."]],
	["sword", "Sword flight", [
		"From Foundation, press jump three times to step onto your flying sword.",
		"Hold Space to rise and Ctrl to sink; it holds its height when you let go. Double-tap W for full speed.",
		"Sink to the ground to step off. The Cloud Sea Terrace floats east of the sect and can only be reached by sword."]],
	["sky", "Day, night and weather", [
		"A full day lasts 50 minutes: 25 of daylight, 25 of night. The clock and the weather show under your stones.",
		"The weather drifts every few minutes: clear, foggy, rain, heavy rain or a thunderstorm.",
		"Thunderstorm lightning far off is only noise and light. The lightning of a tribulation is not."]],
	["outer", "The outer lands", [
		"Four passes cut through the valley's mountain wall (north-west, north-east, south-west, south-east). A road leads through each of them to one great ring road, with a way off it to every town, sect, landmark and ground.",
		"Six settlements lie along the ring road. Their people talk about the sects that trouble them: the nearer a sect's home, the more they speak of it.",
		"Red Lantern Market (north-east): Peddler Gao sells everyday pills cheaper than the sect, and low-tier swords and robes.",
		"The Blood River Sect (far west) and the Iron Fang Hall (far east) are rival sects. Their disciples are strong, and their compounds hide treasure chests. Behind them lie the Crimson Headwaters and the Iron Marches, with four hunting grounds each: the Headwaters for the 5th to the 17th realm, the Marches for the 7th to the 19th.",
		"Bandits hold the passes; beasts and rival disciples roam the wilds between the settlements. New chests lie out there too."]],
	["missions", "Missions, merit and stones", [
		"Elder Wen's missions pay spirit stones and sect merit. Harder ones open at higher realms.",
		"Press L for the quest log: every task under way, open to you or finished, with its progress, reward and place.",
		"Stones buy pills, weights and gear. Merit buys cultivation methods from Archivist Shen.",
		"Methods change how you cultivate: Cloud-Drinking (more qi, slower breakthroughs), Barrier-Piercing (the reverse) and Still Water (even)."]],
	["chars", "Characters and saving", [
		"The game saves by itself every 20 seconds and when you quit. Pause → Save saves at once.",
		"Each character has their own save. On the title screen, Characters lets you play, rename or delete them, and New Cultivator starts another without touching the rest.",
		"Pause → Save and return to title lets you switch characters."]],
]

var hud
var topic := "start"
var page_box: VBoxContainer
var buttons := {}

func _init(h, t := "") -> void:
	hud = h
	if t != "": topic = t

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", hud.frame_sb)
	pc.set_anchors_preset(Control.PRESET_CENTER); pc.grow_horizontal = Control.GROW_DIRECTION_BOTH; pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.fit_panel(pc, Vector2(1360, 760))
	add_child(pc)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 10); pc.add_child(root)
	var head := HBoxContainer.new(); root.add_child(head)
	var t: Label = hud._label("Guidebook", hud.serif, 34, hud.GOLD); t.autowrap_mode = TextServer.AUTOWRAP_OFF; head.add_child(t)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	var k: Label = hud._label("H or Esc to close", hud.sans, 18, hud.DIM); k.autowrap_mode = TextServer.AUTOWRAP_OFF; head.add_child(k)
	var body := HBoxContainer.new(); body.add_theme_constant_override("separation", 24); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(body)
	var list := VBoxContainer.new(); list.custom_minimum_size.x = 380; list.add_theme_constant_override("separation", 2)
	if Touch.on:
		var ls := ScrollContainer.new(); ls.custom_minimum_size.x = 400; ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body.add_child(ls); ls.add_child(list)
	else: body.add_child(list)
	for pg in PAGES:
		var b := Button.new(); b.text = pg[1]; b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_entered.connect(func(): b.grab_focus())
		b.focus_entered.connect(func(): _show(pg[0]))
		b.pressed.connect(func(): _show(pg[0]))
		list.add_child(b); buttons[pg[0]] = b
	var sc := ScrollContainer.new(); sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	page_box = VBoxContainer.new(); page_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; page_box.add_theme_constant_override("separation", 14); sc.add_child(page_box)
	_show(topic)
	(func(): if buttons.has(topic): buttons[topic].grab_focus()).call_deferred()

func _show(id: String) -> void:
	if id == topic and page_box.get_child_count() > 0: return
	topic = id
	for c in page_box.get_children(): c.queue_free()
	for pg in PAGES:
		if pg[0] != id: continue
		page_box.add_child(hud._label(pg[1], hud.serif, 30, hud.GOLD))
		for para: String in (Touch.PAGES[id] if Touch.on and Touch.PAGES.has(id) else pg[2]): page_box.add_child(hud._label(para, hud.sans, 21, hud.PAPER))
		if id in ["qi", "body"] and Main.I and Main.I.world: _grounds(id == "body")
	for kk in buttons: buttons[kk].text = ("▸ " if kk == id else "") + _title(kk)
	Sfx.play("page", -22.0, 0.9)

## The grounds open to your path, weakest first, read off the world itself; the ones you may use in white, the best of them in gold.
func _grounds(body: bool) -> void:
	var here := {}; var stage := G.blvl if body else G.lvl; var best := Tiers.mult(Tiers.of(stage / G.MINORS, body), body); var top := 0.0
	for z: Dictionary in (Main.I.world.train_zones if body else Main.I.world.arrays):
		if z.step >= Isles.FIRST and Isles.live.has(z.step) and (z == Isles.live[z.step].arr or z == Isles.live[z.step].tz): continue
		if z.has("path") and z.path != G.path: continue
		if not here.has(z.at): here[z.at] = [z.mult, []]
		here[z.at][1].append(z.name); top = maxf(top, z.mult)
		if z.at <= stage: best = maxf(best, z.mult)
	page_box.add_child(hud._label("Training grounds" if body else "Spirit arrays", hud.serif, 24, hud.GOLD))
	var ats := here.keys(); ats.sort()
	for l: int in ats:
		page_box.add_child(hud._label("×%s   from %s:   %s" % [G.fmt(here[l][0]), G.at_name(l, body), ", ".join(here[l][1])], hud.sans, 19, hud.GOLD if here[l][0] == best and l <= stage else (hud.PAPER if l <= stage else hud.DIM)))
	page_box.add_child(hud._label("From %s on also on the Floating Isles and at the sights of the outer lands; above ×%s only there." % [G.bname(Tiers.req(Isles.FIRST, true)) if body else G.qname(Tiers.req(Isles.FIRST, false)), G.fmt(top)], hud.sans, 19, hud.DIM))

func _title(id: String) -> String:
	for pg in PAGES: if pg[0] == id: return pg[1]
	return id
