extends Node
## Progression, inventory, missions and saving. Autoloaded as `G`.

signal banner(title: String, sub: String, dur: float)
signal toast(text: String, color: Color)
signal changed

# ───────────── tuning: change these to rebalance ─────────────
# Both ladders: 300 major realms of 9 stages each, the first twelve written out here. Requirements climb exponentially (see qi_need) and every
# major realm closes with a heavenly tribulation. Art unlocks key on the major realm index (ARTS.r).
const REALMS := [
	{n = "Mortal", z = "凡人", robe = Color("8d7a5c"), trim = Color("4a3526"), aura = Color("c8d8c0"), art = ""},
	{n = "Qi Condensation", z = "炼气", robe = Color("5f8f80"), trim = Color("1d4446"), aura = Color("4fe0a8"),
		art = "New art: Mountain Fall (E). You can now double jump. Elder Wen will speak with you about your path."},
	{n = "Foundation Establishment", z = "筑基", robe = Color("dfe3dc"), trim = Color("1c6f7d"), aura = Color("7fe0ff"),
		art = "New art: Flying Swords (R). Jump a third time in the air to ride your sword."},
	{n = "Golden Core", z = "金丹", robe = Color("f3ead2"), trim = Color("c08a1e"), aura = Color("ffd35a"),
		art = "Your core shines across the valley. The Crimson Elder waits on the Summit of Severed Clouds."},
	{n = "Nascent Soul", z = "元婴", robe = Color("e8e2f0"), trim = Color("5a3e8a"), aura = Color("c9a8ff"), art = "A soul is born within your core."},
	{n = "Spirit Severing", z = "化神", robe = Color("dfe9ee"), trim = Color("2b5f7a"), aura = Color("9ad8ff"), art = "You sever the mortal threads of your spirit."},
	{n = "Void Refinement", z = "炼虚", robe = Color("d6d8de"), trim = Color("2a2f3a"), aura = Color("b0c4de"), art = "The void bends to your breath."},
	{n = "Body Integration", z = "合体", robe = Color("efe6d8"), trim = Color("7a3a1e"), aura = Color("ffb27a"), art = "Spirit and flesh become one."},
	{n = "Great Ascension", z = "大乘", robe = Color("f5efe0"), trim = Color("9a7a2a"), aura = Color("ffe9a8"), art = "The heavens begin to take notice."},
	{n = "Tribulation Crossing", z = "渡劫", robe = Color("e6ecf2"), trim = Color("2a4a8a"), aura = Color("8ab8ff"), art = "Every step now invites the lightning."},
	{n = "True Immortal", z = "真仙", robe = Color("fbf8f0"), trim = Color("3a8a7a"), aura = Color("aaffe8"), art = "You stand beyond death."},
	{n = "Golden Immortal", z = "金仙", robe = Color("fff6dc"), trim = Color("c8961e"), aura = Color("ffe070"), art = "Your name is written in the heavens."},
]
const MINORS := 9
# After the twelve realms written out above come 24 orders of twelve realms each, and the last realm of all has a name of its
# own: 300 realms on either ladder. An order shares a title (QB, BB: they rise in rank), its realms have their epithets (QA, BA).
const NREALMS := 300
const LAST := NREALMS * 9 - 1     # the end of the Qi ladder
const K_TAIL := 12 * 9            # first stage past the written realms: the qi requirement eases off from here so numbers stay finite
const LAST_QI := {n = "True Ascendance", z = "真升", art = "The last gate of heaven stands open. There is no realm above you."}
const LAST_BODY := {n = "True Divine Body", z = "真神体"}
const QA := ["Starfall", "Void", "Chaos", "Primordial", "Nine Heavens", "Eternal", "Origin", "Dao", "Myriad", "Celestial",
	"Moon-Swallowing", "Sun-Forging", "Star-Plucking", "World-Shaping", "Abyssal", "Thunder", "Samsara", "Boundless", "Ancient", "Supreme",
	"Heaven-Defying", "Profound", "Yin-Yang", "Five Elements", "Sea-Boiling", "Mountain-Moving", "Soul-Splitting", "Time-Severing", "River-of-Stars", "Ten Thousand Dao",
	"Desolate", "Radiant", "Silent", "Crimson", "Azure", "Golden", "Jade", "Ashen", "Frozen", "Burning"]
const QB := ["Lord", "Overlord", "Patriarch", "Ancestor", "Venerable", "Exalted", "Sage", "Saint", "True Saint", "Monarch", "Sovereign", "Emperor",
	"Paragon", "Undying", "Transcendent", "Primeval", "Immortal King", "Divine King", "Star Lord", "Void King", "Dharma King", "Dao Lord", "Origin Lord", "Heavenly Emperor"]
const QZA := "星虚混太九永元道万天月日摘界渊雷轮无古至逆玄阴五沸移裂断河千荒耀寂赤苍金玉灰冰焚"
const QZB := "尊君祖圣帝仙主皇极霸王道天真升贤超始灭宗神星虚混源"
const BA := ["Starsteel", "Void-Iron", "Dragonbone", "Phoenix-Blood", "Thunder-Forged", "Mountain-Spine", "Black Tortoise", "Qilin", "Primal Chaos", "Nine-Sun",
	"Stellar", "Abyssal", "Adamant", "Sky-Bearing", "World-Pillar", "Ancient Titan", "Unbreakable", "Heaven-Tempered", "Starfire", "Moonsilver",
	"Obsidian", "Crimson Jade", "Golden Crow", "White Tiger", "Azure Dragon", "Vermilion Bird", "Earth Vein", "Sea-Deep", "Storm-Hide", "Ember-Heart",
	"Glacier", "Sunstone", "Shadowsteel", "Bronze God", "Myriad-Scar", "Thousand-Blade", "Ironwood", "Rune-Etched", "Star-Marrow", "Eternal"]
const BB := ["Hide", "Flesh", "Sinews", "Bones", "Marrow", "Blood", "Shell", "Husk", "Frame", "Skeleton", "Form", "Vessel",
	"Physique", "Constitution", "Bulwark", "Colossus", "Titan Form", "Avatar", "Saint Body", "King Body", "Ancestor Body", "Dao Body", "Immortal Body", "God Body"]

## What a realm is called on screen: its name, or (Options: realm numbers) "Qi Rank 7" / "Body Rank 7".
static var rank_nums := false
func qname(r := -1) -> String:
	if r < 0: r = realm()
	return ("Qi Rank %d" % (r + 1)) if rank_nums else str(realm_data(r).n)
func bname(r := -1) -> String:
	if r < 0: r = brealm()
	return ("Body Rank %d" % (r + 1)) if rank_nums else str(body_data(r).n)

## The stage l by name; the first of a realm by the realm's name alone. (What a ground asks for: see Tiers.ground.)
func at_name(l: int, body: bool) -> String:
	return (bname(l / MINORS) if body else qname(l / MINORS)) + ("" if l % MINORS == 0 else " " + NUMERALS[l % MINORS])
func open_to_me(z: Dictionary, body: bool) -> bool: return (blvl if body else lvl) >= z.at

## A realm's name, glyphs, colours and breakthrough text; the first twelve are written out, the rest composed.
func realm_data(r := -1) -> Dictionary:
	if r < 0: r = realm()
	if r < REALMS.size(): return REALMS[r]
	var e := r - REALMS.size()
	var h := fposmod(e * 0.137, 1.0)
	var d := {n = "%s %s" % [QA[e % QA.size()], QB[e / 12 % QB.size()]], z = QZA[e % QZA.length()] + QZB[e / 12 % QZB.length()],
		robe = Color.from_hsv(h, 0.12, 0.92), trim = Color.from_hsv(h, 0.6, 0.45), aura = Color.from_hsv(h, 0.45, 1.0),
		art = "Realm %d of %d. The heavens grow quieter, and harder." % [r + 1, NREALMS]}
	if r >= NREALMS - 1: d.merge(LAST_QI, true)
	return d
func body_data(r := -1) -> Dictionary:
	if r < 0: r = brealm()
	if r < BODY.size(): return BODY[r]
	var e := r - BODY.size()
	return LAST_BODY if r >= NREALMS - 1 else {n = "%s %s" % [BA[e % BA.size()], BB[e / 12 % BB.size()]], z = QZA[(e + 7) % QZA.length()] + "身"}
## a stage index split into the steep written part and the gentle rest
static func _ex(x: int, base: float, tail: float) -> float:
	return pow(base, mini(x, K_TAIL - 1)) * pow(tail, maxi(0, x - K_TAIL + 1))
const NUMERALS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
const BOSS_LVL := 27        # Golden Core I: the Crimson Elder comes down to meet you
const BOSS_FIGHT_LVL := 99 * 9 # ...but he fights at Qi Rank 100, a third of the way up: only a cultivator who has climbed that far can win

# Body realms: a separate ladder (health and damage), raised by training, fighting and taking blows.
const BODY := [
	{n = "Skin Tempering", z = "炼皮"}, {n = "Flesh Forging", z = "锻肉"}, {n = "Sinew Binding", z = "缚筋"},
	{n = "Bone Refining", z = "炼骨"}, {n = "Marrow Washing", z = "洗髓"}, {n = "Blood Renewal", z = "换血"},
	{n = "Bronze Body", z = "铜身"}, {n = "Iron Body", z = "铁身"}, {n = "Jade Body", z = "玉身"}, {n = "Diamond Body", z = "金刚"},
	{n = "Golden Body", z = "金身"}, {n = "Undying Body", z = "不灭"},
]
const BLAST := NREALMS * 9 - 1

# Paths, chosen from Qi Condensation on. Each has two leanings.
const PATHS := {
	righteous = {n = "Righteous Path", g = "正", col = Color("f0e6c0"),
		desc = "Cultivation deepens the longer you sit or train without stopping (up to 3×). Good deeds (reputation) raise all cultivation. 1.25× breakthrough speed.",
		subs = {radiant = {n = "Radiant Heart", d = "1.5× breakthrough speed, 0.8× health"}, steadfast = {n = "Steadfast Heart", d = "1.25× health"}}},
	demonic = {n = "Demonic Path", g = "魔", col = Color("e0465a"),
		desc = "1.5× health, 1.25× damage, 1.25× spirit stones; 0.75× qi and breakthrough speed. Infamy raises health (up to 3×). Foes drop blood stones: burn them to speed up qi, training and breakthroughs.",
		subs = {ruthless = {n = "Ruthless Heart", d = "a further 1.4× health, but 0.8× damage"}, abyssal = {n = "Abyssal Heart", d = "a further 1.5× spirit stones"}}},
	beast = {n = "Beast Path", g = "妖", col = Color("e0a050"),
		desc = "Grows a beast core: each refinement multiplies qi by 1.48, at ten times the stones of the last. Kills feed you more essence. 0.7× health and damage, 0.75× spirit stones.",
		subs = {feral = {n = "Feral Heart", d = "1.15× health, 0.85× spirit stones"}, primal = {n = "Primal Heart", d = "1.2× spirit stones, 0.8× health"}}},
}

# Cultivation methods: one is practised at a time; tiers unlock with the Qi realm.
const METHODS := {
	gather = {n = "Cloud-Drinking Sutra", g = "吞", qi = [1.25, 2.5, 3.75, 5.0, 6.5], bt = [0.8, 1.5, 2.25, 3.0, 4.0],
		desc = "Drinks qi greedily, but the barriers resist."},
	pierce = {n = "Barrier-Piercing Sutra", g = "破", qi = [0.9, 1.6, 2.4, 3.2, 4.2], bt = [1.4, 2.6, 4.0, 5.3, 6.8],
		desc = "Gathers slowly, but breaks barriers swiftly."},
	still = {n = "Still Water Sutra", g = "静", qi = [1.0, 2.0, 3.0, 4.0, 5.0], bt = [1.0, 2.0, 3.0, 4.0, 5.0],
		desc = "Even in all things."},
}
const METHOD_TIERS := ["Novice", "Adept", "Advanced", "Expert", "Peak"]
const METHOD_REQ := [0, 2, 3, 5, 8]          # major Qi realm needed per tier
const METHOD_COST := [2, 6, 15, 35, 70]      # sect merit per tier

const ARTS := [
	{k = "q", n = "Qi Palm", g = "掌", qi = 14.0, cd = 0.9, r = 0},
	{k = "e", n = "Mountain Fall", g = "山", qi = 28.0, cd = 5.0, r = 1},
	{k = "r", n = "Flying Swords", g = "剑", qi = 38.0, cd = 9.0, r = 2},
	{k = "c", n = "Meditate", g = "坐"},
	{k = "t", n = "Train Body", g = "练"},
	{k = "b", n = "Break Through", g = "破"},
]

# Every pill is brewed (RECIPES). These five are also sold, at a plain low grade (quality SHOP_Q).
const SHOP_PILLS := ["heal", "spirit", "calm", "essence", "ward"]
const SHOP_Q := 50

const MANUALS := {
	palm = {n = "Azure Palm Scripture", g = "掌", cost = [3, 6, 10], desc = "Qi Palm deals 25% more and grows larger per level."},
	mountain = {n = "Collapsing Mountain Manual", g = "山", cost = [4, 8, 12], desc = "Mountain Fall's quake grows wider and harder per level."},
	swords = {n = "Myriad Swords Canon", g = "剑", cost = [5, 9, 14], desc = "Two more flying swords per level, each striking harder."},
	body = {n = "Bronze Bone Method", g = "骨", cost = [3, 6, 9], desc = "+12% health and +8% strike damage per level."},
	step = {n = "Cloud Step Treatise", g = "步", cost = [3, 6, 9], desc = "Dodges cost 3 less stamina and recover faster per level."},
}

const MISSIONS := {
	bandits = {n = "Scatter the Black Ridge Bandits", foe = "bandit", count = 6, stones = 14, merit = 3, where = "Black Ridge camp, south-west",
		text = "Bandits have been robbing pilgrims on the valley road. Break their camp on Black Ridge."},
	foxes = {n = "Cull the Maddened Fox Spirits", foe = "fox", count = 5, stones = 10, merit = 2, where = "Pine forest, east",
		text = "Spirit foxes in the eastern pines have tasted demonic qi and turned on travellers. Thin their numbers."},
	demons = {n = "Purge the Sunken Shrine", foe = "demon", count = 4, stones = 22, merit = 5, where = "Sunken Shrine ruins, south-east",
		text = "Heretic cultivators gather in the old shrine. Strike before their ritual matures. They shoot bolts: guard just before impact to throw them back."},
	ridge = {n = "Cleanse the Scorched Ridge", foe = "demon", count = 8, stones = 40, merit = 9, where = "Scorched Ridge, far south-west", req = 3,
		text = "Blood cultivators have made a camp in the ash on the Scorched Ridge. Only a Golden Core should go. Burn them out."},
	frost = {n = "Hold the Frost Pass", foe = "fox", count = 10, stones = 60, merit = 14, where = "Frost Pass, below the summit", req = 5,
		text = "Frost-maddened spirit beasts pour down the pass below the summit. Hold it."},
}

# ───────────── progression ─────────────
var lvl := 0             # Qi level: major realm × 9 + stage
var cult := 0.0
var ess := 0.0
var blvl := 0            # Body level
var bpts := 0.0
var fatigue := 0.0       # 0..100: training raises it, rest and meditation lower it; death sets it to 100
var path := ""           # "", righteous, demonic, beast
var sub := ""
var rep := 0.0           # reputation: positive from sect work, negative (infamy) from killing guards and dark contracts
var core := 0            # beast core refinements
var blood := 0           # blood stones (demonic)
var blood_fires := {}    # blood stones burning: how many at once (as text, for the save) -> seconds left
var method := "still"
var methods := {still = 0, gather = -1, pierce = -1}   # tier owned, -1 = not learnt
var serene := 0.0        # seconds of unbroken cultivation (righteous)
var dark := ""           # active demonic contract
var dark_n := 0
var kills := 0
var time := 0.0
var won := false
var sat := false
var stones := 0
var merit := 0
var manuals := {palm = 0, mountain = 0, swords = 0, body = 0, step = 0}
var mission := ""        # active mission id
var mission_n := 0
var missions_done := {}
var female := false
var met_elder := false

func realm(l := -1) -> int:
	return mini(NREALMS - 1, (lvl if l < 0 else l) / MINORS)
func brealm(b := -1) -> int:
	return mini(NREALMS - 1, (blvl if b < 0 else b) / MINORS)
# ── hard requirements: Max Qi / Max Health needed to break out of a stage ──
# Qi: 61 to leave Mortal I, ×1.378 a minor stage, ×3.72 more into the next realm (×49 a realm: 61, 3.0K, 148K,
# 7.3M, 360M, 17.8B, 878B ...). Body: 50 health, ×1.118 a stage, ×2.79 more into the next realm (×5.66 a realm).
# The body climbs like that all the way up. The qi does so for the twelve written realms and then by ×9.2 a realm: at ×49 the
# last of the 300 would need far more than the largest number there is (1.8e308; it comes to about 1e300).
const QI_HIGH_MINOR := 1.3
const QI_HIGH_PEAK := 1.1057      # 9.2 / 1.3^8 / 1.02: a realm starts a hair above the last one's end, as below
const QI_HIGH_REALM := 9.2
const QI_REQ0 := 61.0
const QI_MINOR := 1.378
const QI_PEAK := 3.72
const QI_REALM := 49.32          # 1.378^8 × 3.72 × 1.02
const BODY_REQ0 := 50.0
const BODY_MINOR := 1.118247
const BODY_PEAK := 2.7934
const BODY_REALM := 5.6585       # 1.118247^8 × 2.7934 × 0.82843
static func _req(l: int, r0: float, minor: float, peak: float, per_realm: float) -> float:
	if l < 0: return r0 / minor
	var s := l % MINORS
	return r0 * pow(per_realm, l / MINORS) * pow(minor, s) * (peak if s == MINORS - 1 else 1.0)
## Max qi needed to break out of qi stage l.
static func qi_req(l: int) -> float:
	if l < K_TAIL: return _req(l, QI_REQ0, QI_MINOR, QI_PEAK, QI_REALM)
	return _req(l - K_TAIL, QI_REQ0 * pow(QI_REALM, K_TAIL / MINORS), QI_HIGH_MINOR, QI_HIGH_PEAK, QI_HIGH_REALM)
## Max health needed to break out of body stage b.
static func body_req(b: int) -> float:
	return _req(b, BODY_REQ0, BODY_MINOR, BODY_PEAK, BODY_REALM)
## Where a stage starts: the requirement you met to reach it.
static func qi_floor(l: int) -> float:
	return qi_req(l - 1)
static func body_floor(b: int) -> float:
	return body_req(b - 1)
## Qi / health to gather through stage l (from its floor up to its requirement).
static func qi_need(l: int) -> float:
	return qi_req(l) - qi_floor(l)
static func body_need(b: int) -> float:
	return body_req(b) - body_floor(b)
## A smooth health curve over the body ladder (stage starts, without the jump at each new realm): rates foes.
static func body_curve(b: int) -> float:
	return BODY_REQ0 / BODY_MINOR * pow(BODY_REALM, float(b) / MINORS)
## The old needs, only to carry old saves' progress over: before there were requirements, and on the ladder of 1,012 realms.
static func _old_need(l: int, body: bool, tail: float) -> float:
	var last := body_req(K_TAIL - 1) if body else qi_req(K_TAIL - 1)
	return last * pow(tail, l - K_TAIL + 1) * (1.0 - 1.0 / tail)
static func _old_qi_need(l: int) -> float:
	return 30.0 * _ex(l, 1.45, 1.03) * pow(2.8, mini(l, K_TAIL - 1) / 9) * pow(1.3, maxi(0, l - K_TAIL + 1) / 9)
static func _old_body_need(b: int) -> float:
	return 60.0 * _ex(b, 1.34, 1.03) * pow(2.6, mini(b, K_TAIL - 1) / 9) * pow(1.3, maxi(0, b - K_TAIL + 1) / 9)
## Pace: a stage takes target_secs() at the best public grounds of its realm with a decent method (×2): 40 s at first, 4.2%
## longer each stage, 34 min for the last stage of the twelfth realm. From there on every realm takes about as long as the
## one before it, some 100 minutes: about 500 hours for either ladder. Poorer grounds are proportionally slower, pills faster.
const PACE_K := 2.0
const HIGH_REALM_SECS := 5900.0   # the thirteenth realm, from end to end
const PACE_TAIL := 1.00003        # and each stage after it this much longer than the last: 8% in all
static func target_secs(l: int, body := false) -> float:
	return 40.0 * pow(1.042, l) if l < K_TAIL else tail_start(body) * pow(PACE_TAIL, l - K_TAIL)
## The base pace that makes the thirteenth realm last HIGH_REALM_SECS (its ninth stage goes by faster: see peak_surge).
static var _tail_cache := {}
static func tail_start(body: bool) -> float:
	if not _tail_cache.has(body):
		var whole := 0.0; var spent := 0.0
		for i in MINORS:
			var n := body_need(K_TAIL + i) if body else qi_need(K_TAIL + i)
			whole += n; spent += n / peak_surge(K_TAIL + i, body)
		_tail_cache[body] = HIGH_REALM_SECS / MINORS * whole / spent
	return _tail_cache[body]
## The multiplier of the best grounds open to realm r (see Tiers).
static func qi_ref(r: int) -> float:
	return Tiers.qi_mult(Tiers.qi_of(r))
static func body_ref(r: int) -> float:
	return Tiers.body_mult(Tiers.body_of(r))
static func stage_secs(l: int) -> float:
	return target_secs(l) * PACE_K * qi_ref(l / MINORS)
static func body_secs(b: int) -> float:
	return target_secs(b, true) * PACE_K * body_ref(b / MINORS)
## Share of a stage a kill is worth: it shrinks as stages lengthen, and stays the same once they no longer do.
static func kill_scale(l: int) -> float:
	return 25.0 * _ex(l, 1.045, 1.0) / (40.0 * _ex(l, 1.08, 1.0))
static func kill_scale_body(b: int) -> float:
	return 25.0 * _ex(b, 1.045, 1.0) / (40.0 * _ex(b, 1.07, 1.0))
func need() -> float:
	return qi_need(lvl)
func bneed() -> float:
	return body_need(blvl)
## Ready: Max Qi (or Max Health) has reached the stage's requirement.
func full() -> bool:
	return lvl < LAST and qi_power() >= qi_req(lvl)
func bfull() -> bool:
	return blvl < BLAST and body_power() >= body_req(blvl)

# ── breakthroughs: hard requirements. Cultivating slowly raises Max Qi, training slowly raises Max Health; a
# breakthrough opens once it reaches the stage's requirement (qi_req / body_req) and never fails. Pills that
# magnify Max Qi / Max Health always count.
# A large surplus leaps stages (see leaps), but never past the ninth: no realm is ever skipped.
# Past the requirement gathering goes on at OVERFLOW speed. cult / bpts: gathered within the current stage.
const OVERFLOW := 0.2
const LEAP_MAX := 3   # stages one breakthrough can skip at most
## How much of the lasting health bonuses (path, infamy, robe, manuals) counts towards body breakthroughs, as a
## power: 0.5 = the square root, so a x3 bonus counts as x1.7. Max Health itself keeps the whole bonus.
const BODY_BONUS := 0.5
func qi_raw() -> float:
	return qi_floor(lvl) + cult
func body_raw() -> float:
	return body_floor(blvl) + bpts
## What the requirement is checked against: Max Qi / Max Health as shown.
func qi_power() -> float:
	return max_qi()
## (body: lasting health bonuses count at BODY_BONUS strength only, pills in full; see body_power)
func body_power() -> float:
	return body_raw() * pow(hp_bonus(), BODY_BONUS) * buff("hp") * float(perm.hp)
## On the ninth stage, with a new realm ahead.
func at_gate(body: bool) -> bool:
	return (blvl if body else lvl) % MINORS == MINORS - 1
func bt_chance(body: bool) -> float:
	return 1.0 if (bfull() if body else full()) else 0.0
## Progress through the stage towards its requirement, 0..1 (the breakthrough bar).
func bt_progress(body: bool) -> float:
	var f := body_floor(blvl) if body else qi_floor(lvl)
	var rq := body_req(blvl) if body else qi_req(lvl)
	var pw := body_power() if body else qi_power()
	return clampf((pw - f) / maxf(1e-9, rq - f), 0.0, 1.0)
## What it takes to skip n stages when breaking out of stage l: every further stage asks for a far larger surplus.
## (Skipping 1, 2 or 3 stages asks for the strength of a cultivator 2, 6 or 12 stages on.)
static func leap_need(l: int, n: int, body: bool) -> float:
	var r0 := body_req(l) if body else qi_req(l)
	return r0 * pow((body_req(l + n) if body else qi_req(l + n)) / r0, n + 1)
## How many stages a breakthrough now would skip: LEAP_MAX at most, never past a ninth stage. Entering a realm skips none by
## surplus; the body's first stages there ask for less than the gate itself did, and those are passed with it.
func leaps(body: bool) -> int:
	var l := blvl if body else lvl
	var pw := body_power() if body else qi_power()
	var n := 0
	if at_gate(body):
		while n < LEAP_MAX and l + n + 1 < (BLAST if body else LAST) and (body_req(l + n + 1) <= body_req(l) if body else qi_req(l + n + 1) <= qi_req(l)): n += 1
		return n
	while n < LEAP_MAX and (l + n) % MINORS < MINORS - 2 and pw >= leap_need(l, n + 1, body): n += 1
	return n
## How many stages a breakthrough now would carry you, the skipped ones included.
func bt_reach(body: bool) -> int:
	return 1 + leaps(body) if (bfull() if body else full()) else 0
## Gathered qi: full speed up to the requirement, OVERFLOW speed past it.
func gain_cult(x: float) -> void:
	if lvl >= LAST or x <= 0.0: return
	var room := maxf(0.0, need() - cult)
	cult += minf(x, room) + maxf(0.0, x - room) * OVERFLOW
func major_next() -> bool:
	return lvl % MINORS == MINORS - 1

# combat numbers: the same formulas rate foes, so a fight between equal ranks is even
# Health keys on the body ladder, damage on the qi ladder, both on the body requirement curve: an equal-rank
# foe takes as many blows to fall as you do. (A rank-0 foe: 45 health, 4.5 damage.)
static func hp_at(b: int, _l: int) -> float:
	return body_curve(b)
static func dmg_at(l: int, _b: int) -> float:
	return 0.1 * body_curve(l)

func path_hp() -> float:
	var k := 1.0
	match path:
		"demonic":
			k = 1.5 * (1.0 + 2.0 * infamy_k())   # up to ×4.5 at the peak of infamy
			if sub == "ruthless": k *= 1.4
		"beast": k = 0.7 * (1.15 if sub == "feral" else 0.8 if sub == "primal" else 1.0)
		"righteous": k = 1.25 if sub == "steadfast" else 0.8 if sub == "radiant" else 1.0
	return k
func path_dmg() -> float:
	match path:
		"demonic": return 1.25 * (0.8 if sub == "ruthless" else 1.0)
		"beast": return 0.7
	return 1.0
func stone_mult() -> float:
	match path:
		"demonic": return 1.25 * (1.5 if sub == "abyssal" else 1.0)
		"beast": return 0.75 * (0.85 if sub == "feral" else 1.2 if sub == "primal" else 1.0)
	return 1.0

func hp_bonus() -> float:
	return (1.0 + 0.12 * manuals.body) * path_hp() * gear_mult("robe")
func max_hp(l := -1, b := -1) -> float:
	return (body_raw() if b < 0 else body_floor(b)) * hp_bonus() * buff("hp") * float(perm.hp)
func max_qi(l := -1) -> float:
	return (qi_raw() if l < 0 else qi_floor(l)) * float(perm.qi) * buff("maxqi")
## Arts and flight cost qi in proportion to the stage's pool (the old pool was 60 + 12 a stage).
func qi_k() -> float:
	return qi_floor(lvl) / (60.0 + 12.0 * lvl)
func power(l := -1) -> float:
	return dmg_at(lvl if l < 0 else l, blvl) * (1.0 + 0.08 * manuals.body) * path_dmg() * gear_mult("sword") * buff("str") * refine_mult() * float(perm.str)

func serene_mult() -> float:
	return 1.0 + minf(2.0, serene / 90.0) if path == "righteous" else 1.0
func rep_mult() -> float:
	return 1.0 + 0.2 * log(1.0 + maxf(0.0, rep)) / log(10.0) if path == "righteous" else 1.0
func core_mult() -> float:
	return pow(1.48, core) if path == "beast" else 1.0
func core_cost() -> int:
	return int(5 * pow(10, core))
func blood_mult() -> float:
	return blood_worth(blood_fire())
func method_tier(k := "") -> int:
	return int(methods.get(method if k == "" else k, -1))

## Gathering speed by realm: one rate for a whole major realm (its stages' needs over their times), so it
## rises only at a major breakthrough, and by as much as the requirements climb.
static var _rate_cache := {}
static func realm_rate(r: int, body: bool) -> float:
	var key := r * 2 + (1 if body else 0)
	if not _rate_cache.has(key):
		var need_sum := 0.0; var secs := 0.0
		for l in range(r * MINORS, mini((r + 1) * MINORS, (BLAST if body else LAST) + 1)):
			need_sum += body_need(l) if body else qi_need(l)
			secs += body_secs(l) if body else stage_secs(l)
		_rate_cache[key] = need_sum / maxf(secs, 0.001)
	return _rate_cache[key]
## The ninth stage asks for several times the whole realm before it, so at the realm's one rate it alone took about
## 80% of the realm. While short of its requirement you gather faster there, enough that it takes PEAK_TIME
## times as long as the eighth stage did. Past the requirement the rate is the usual one again.
const PEAK_TIME := 1.5
static func peak_surge(l: int, body: bool) -> float:
	if l % MINORS != MINORS - 1: return 1.0
	return maxf(1.0, (body_need(l) / body_need(l - 1) if body else qi_need(l) / qi_need(l - 1)) / PEAK_TIME)
## Qi gained per second while meditating, before the place's multiplier.
func qi_rate() -> float:
	var m := method_tier()
	var k: float = METHODS[method].qi[m] if m >= 0 else 1.0
	k *= serene_mult() * rep_mult() * core_mult() * blood_mult() * gear_mult("pendant") * buff("qi") * mast_mult("qi")
	if path == "demonic": k *= 0.75
	if cult < need(): k *= peak_surge(lvl, false)
	return realm_rate(realm(), false) * k
## Body points per second while training, before the place's multiplier and fatigue.
func body_rate() -> float:
	return realm_rate(brealm(), true) * (peak_surge(blvl, true) if bpts < bneed() else 1.0) * serene_mult() * blood_mult() * gear_mult("weights") * buff("body") * mast_mult("body") * (0.5 if fatigue >= 100.0 else 1.0)
## Breakthrough speed multiplier.
func btr() -> float:
	var m := method_tier()
	var k: float = METHODS[method].bt[m] if m >= 0 else 1.0
	match path:
		"righteous": k *= 1.25 * (1.5 if sub == "radiant" else 1.0)
		"demonic": k *= 0.75
	return k * blood_mult() * gear_mult("ring") * buff("bt")
## Seconds of channelling a breakthrough takes.
func bt_time(body := false) -> float:
	return 2.5 * _ex(blvl if body else lvl, 1.035, 1.0005) / btr()

func stage_name() -> String:
	return "Peak" if lvl >= LAST else NUMERALS[lvl % MINORS]
func body_name() -> String:
	return "%s %s" % [bname(), NUMERALS[blvl % MINORS]]

## What a breakthrough costs, as a share of max qi (qi) or max health (body): it climbs with every stage and realm.
func bt_cost_frac(body: bool) -> float:
	var l := blvl if body else lvl
	var f := 0.25 + 0.05 * (l % MINORS) + 0.015 * (l / MINORS)
	if not body and major_next(): f += 0.15   # a tribulation asks for more
	return clampf(f, 0.25, 0.92)
func rank_name(l: int, b: int) -> String:
	return "%s %s · %s %s" % [qname(realm(l)), NUMERALS[l % 9], bname(brealm(b)), NUMERALS[b % 9]]

## Big numbers the way cultivators count them: 1.2K, 34.5M, 6.7B, 8.9T, then Qa, Qi, Sx...
static func fmt(x: float) -> String:
	var u := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var a := absf(x); var i := 0
	if a >= 1e36: return ("-" if x < 0 else "") + "%.2fe%d" % [a / pow(10.0, floorf(log(a) / log(10.0))), int(floorf(log(a) / log(10.0)))]
	while a >= 1000.0 and i < u.size() - 1: a /= 1000.0; i += 1
	if i == 0: return str(int(roundf(x))) if absf(x) >= 10.0 or is_equal_approx(x, roundf(x)) else "%.1f" % x
	return ("-" if x < 0 else "") + ("%.1f" % a if a < 100.0 else "%d" % int(a)) + u[i]

func pill_price(k: String) -> int:
	return int(roundf(RECIPES[k].price * stone_scale()))

func add_body(x: float) -> void:
	if blvl >= BLAST or x <= 0.0: return
	var room := maxf(0.0, bneed() - bpts)
	bpts += minf(x, room) + maxf(0.0, x - room) * OVERFLOW

func add_essence(x: float) -> void:
	if lvl < LAST:
		ess += x
	changed.emit()

const DARK := {
	guards = {n = "Silence the Valley Guards", foe = "guard", count = 3, blood = 12, rep = 300.0,
		text = "The sect's guards walk the valley road as if they own it. Cut down three. No one will mourn them."},
	foxes = {n = "Harvest Fox Spirit Hearts", foe = "fox", count = 8, blood = 8, rep = 120.0,
		text = "Spirit fox hearts feed a blood ritual. Bring me eight."},
	bandits = {n = "Bleed the Black Ridge", foe = "bandit", count = 10, blood = 10, rep = 150.0,
		text = "Bandit blood is cheap but it is blood. Spill ten men's worth at the camp."},
}

## Renown earned grows by 0.01 with every major realm (×1 in the first, ×1.01 in the second).
func renown_scale() -> float:
	return 1.0 + 0.01 * realm()
## Infamy grows faster: 0.5 more with every major realm (×1, ×1.5, ×2 ...).
func infamy_scale() -> float:
	return 1.0 + 0.5 * realm()
## What a kill does to your name. Cutting down the good (guards, the righteous) is infamy; every other foe earns renown.
## On the demonic path it earns far less, since renown eats away the infamy that path lives on.
func kill_renown(foe: String) -> float:
	var k := infamy_scale()
	if foe in ["guard", "soldier", "crossbow", "wallcaptain"]: return -20.0 * k * (3.0 if foe == "wallcaptain" else 1.0)
	if foe == "enforcer": return -25.0 * k
	if not Foe.TYPES.has(foe) or Foe.TYPES[foe].get("calm", false): return 0.0
	var dark_path := path == "demonic"
	var x := 5.0 if not dark_path else 1.5
	if foe == "boss": x = 100.0 if not dark_path else 0.0
	elif Foe.TYPES[foe].get("elite", false): x = 25.0 if not dark_path else 6.0
	# the beast path earns more renown hunting the demonic sects
	if path == "beast" and foe in ["blood", "riverblade", "demon", "master", "ember"]: x += 25.0
	return x * renown_scale()

func on_kill(foe: String) -> void:
	kills += 1
	rep += kill_renown(foe)
	# technique-users count toward tasks as their kin
	if hq_on and assistants < 3 and HERB_QUESTS[assistants].kind == "fox" and foe == "fox": hq_progress()
	if Foe.TYPES.has(foe) and Foe.TYPES[foe].get("elite", false): pq_progress("elite")
	foe = {blood = "demon", master = "demon", ember = "demon", rogue = "bandit", tiger = "bandit", assassin = "bandit", frost = "fox", frostfox = "fox", icewraith = "fox"}.get(foe, foe)
	if dark != "" and DARK[dark].foe == foe and dark_n < DARK[dark].count:
		dark_n += 1
		if dark_n >= DARK[dark].count: toast.emit("Contract fulfilled. Return to the Veiled Man at the shrine.", Color("e0465a"))
		else: toast.emit("%s  %d / %d" % [DARK[dark].n, dark_n, DARK[dark].count], Color("e0a0a0"))
	if mission != "" and MISSIONS[mission].foe == foe and mission_n < MISSIONS[mission].count:
		mission_n += 1
		if mission_n >= MISSIONS[mission].count:
			toast.emit("Mission complete. Report to Elder Wen at the sect.", Color("f0bf4c"))
		else:
			toast.emit("%s  %d / %d" % [MISSIONS[mission].n, mission_n, MISSIONS[mission].count], Color("f6eddb"))
	changed.emit()

func mission_ready() -> bool:
	return mission != "" and mission_n >= MISSIONS[mission].count

func mission_stones(m: Dictionary) -> int:
	return int(roundf(m.stones * 1.5 * stone_scale() * stone_mult()))
func mission_merit(m: Dictionary) -> int:
	return int(m.merit * (1 + realm() / 2))
func mission_rep(m: Dictionary) -> float:
	return 25.0 * m.merit * renown_scale()

func dark_ready() -> bool:
	return dark != "" and dark_n >= DARK[dark].count
func dark_blood(m: Dictionary) -> int:
	return int(m.blood * (1 + realm() / 2))
func dark_rep(m: Dictionary) -> float:
	return m.rep * infamy_scale()
func dark_turn_in() -> Dictionary:
	var m: Dictionary = DARK[dark]
	gain_blood(dark_blood(m)); rep -= dark_rep(m); stones += mission_stones({stones = m.blood})
	dark = ""; dark_n = 0
	changed.emit(); save()
	return m
## Burnt blood stones speed up qi, training and breakthroughs by 0.001 for every stone burnt at once, for ten minutes. The same
## number again adds ten minutes. Different numbers never mix: the largest fire burns first and the others wait for it.
const BLOOD_PER := 0.001
const BLOOD_TIME := 600.0
static func blood_worth(n: int) -> float:
	return 1.0 + BLOOD_PER * n
## The fire that burns now: how many stones went into it at once (0: none).
func blood_fire() -> int:
	var n := 0
	for k: String in blood_fires: n = maxi(n, int(k))
	return n
## Seconds left of a fire (the one burning now, if you name none).
func blood_left(n := -1) -> float:
	return float(blood_fires.get(str(blood_fire() if n < 0 else n), 0.0))
func burn_blood(n: int) -> bool:
	if n < 1 or blood < n: return false
	blood -= n; blood_fires[str(n)] = blood_left(n) + BLOOD_TIME
	changed.emit()
	return true
func tick_blood(dt: float) -> void:
	var n := blood_fire()
	if n == 0: return
	var left := blood_left(n) - dt
	if left > 0.0: blood_fires[str(n)] = left; return
	blood_fires.erase(str(n))
	var next := blood_fire()
	toast.emit("The blood stones have burnt out" if next == 0 else "The blood fire sinks to ×%.3f" % blood_worth(next), Color("ff5a6a"))

func turn_in() -> Dictionary:
	var m: Dictionary = MISSIONS[mission]
	stones += mission_stones(m); merit += mission_merit(m); rep += mission_rep(m)
	missions_done[mission] = int(missions_done.get(mission, 0)) + 1
	mission = ""; mission_n = 0
	changed.emit(); save()
	return m

# ───────────── gear, herbs, alchemy, techniques ─────────────
# Gear: one piece per slot, six tiers. A piece below its realm requirement lies dormant.
const GEAR := {
	sword = {n = "Sword", stat = "Strike", g = "剑", names = ["Iron Jian", "Spirit-Steel Jian", "Gold-Vein Jian", "Thunder-Forged Jian", "Jade Dragon Jian", "Starfall Jian"]},
	robe = {n = "Robe", stat = "Health", g = "袍", names = ["Quilted Robe", "Silk Battle Robe", "Gold-Thread Robe", "Cloudweave Robe", "Jade Scale Robe", "Starlight Robe"]},
	pendant = {n = "Pendant", stat = "Qi gathering", g = "坠", names = ["Bronze Pendant", "Silver Pendant", "Gold Pendant", "Platinum Pendant", "Jade Pendant", "Star-Jade Pendant"]},
	ring = {n = "Ring", stat = "Breakthrough speed", g = "戒", names = ["Bronze Ring", "Silver Ring", "Gold Ring", "Platinum Ring", "Jade Ring", "Star-Jade Ring"]},
	weights = {n = "Weights", stat = "Body training", g = "钧", names = ["10-Jin Weights", "100-Jin Weights", "1,000-Jin Weights", "10,000-Jin Weights", "100,000-Jin Weights", "Mountain Weights"]},
}
const GEAR_MULT := [1.2, 1.5, 2.0, 3.0, 5.0, 8.0]
const WEIGHT_MULT := [1.25, 2.0, 3.5, 6.0, 10.0, 18.0]
const GEAR_REQ := [0, 1, 2, 3, 5, 7]          # Qi realm (body realm for weights)
const GEAR_TIER_COL := [Color("b08050"), Color("c8ccd4"), Color("f0c050"), Color("d8e8f0"), Color("70e0a0"), Color("c8a8ff")]
const WEIGHT_COST := [40, 400, 4000, 25000, 120000, 600000]
const SMITH_COST := {sword = [30, 300], robe = [30, 300]}   # the smith only forges the first two tiers

# rar: 1 common, 2 uncommon, 3 rare. Rarer herbs brew stronger pills (RAR_MULT) and grow in harsher places.
# look: the shape of the herb's inventory sprite (see Icons).
const HERBS := {
	ginseng = {n = "Mountain Ginseng", aff = "earth", time = 3.0, rar = 1, look = "root"},
	stoneroot = {n = "Stoneroot Tuber", aff = "earth", time = 4.5, rar = 1, look = "tuber"},
	jadeleaf = {n = "Jade Dew Leaf", aff = "earth", time = 3.5, rar = 1, look = "leaf"},
	dragonmoss = {n = "Dragon-Bone Moss", aff = "earth", time = 8.0, rar = 3, look = "moss"},
	moonpetal = {n = "Moonpetal", aff = "heaven", time = 5.0, rar = 1, look = "flower"},
	skyreed = {n = "Sky Reed", aff = "heaven", time = 3.5, rar = 1, look = "reed"},
	starberry = {n = "Starberry Vine", aff = "heaven", time = 6.0, rar = 2, look = "berries"},
	cloudorchid = {n = "Cloud-Veil Orchid", aff = "heaven", time = 8.0, rar = 3, look = "orchid"},
	ghostgrass = {n = "Ghost-Whisper Grass", aff = "yin", time = 4.0, rar = 1, look = "grass"},
	frostlily = {n = "Frost Lily", aff = "yin", time = 5.5, rar = 2, look = "lily"},
	bloodlotus = {n = "Blood Lotus", aff = "yin", time = 6.0, rar = 2, look = "lotus"},
	nightbloom = {n = "Nightbloom Cereus", aff = "yin", time = 8.0, rar = 3, look = "bloom"},
	lingzhi = {n = "Sun Lingzhi", aff = "yang", time = 4.0, rar = 1, look = "mushroom"},
	embercap = {n = "Embercap", aff = "yang", time = 5.5, rar = 2, look = "cap"},
	flameorchid = {n = "Flame Orchid", aff = "yang", time = 7.0, rar = 2, look = "orchid"},
	sunpeach = {n = "Sun Peach", aff = "yang", time = 8.0, rar = 3, look = "peach"},
}
const RAR_MULT := [1.0, 1.0, 1.3, 1.7]
const RAR_N := ["", "common", "uncommon", "rare"]
const AFF := {earth = {n = "Earth", col = Color("c8a060")}, heaven = {n = "Heaven", col = Color("cfe6ff")}, yin = {n = "Yin", col = Color("b070e0")}, yang = {n = "Yang", col = Color("ff7a3a")}}
const AGES := ["1-year", "10-year", "100-year", "1,000-year", "10,000-year", "100,000-year", "1,000,000-year", "10,000,000-year", "100,000,000-year"]

# Alchemy: four named herbs in, one pill out (each pill has its own recipe). The grade follows from the herbs' age
# alone (see grade_of). The quality is their total potency (10 per age step, times the herb's rarity) times alchemy
# mastery: a pill's strength and a timed pill's duration grow with it.
# inst: taken at once (no meridian slot); price: also sold by Alchemist Lu and Peddler Gao.
const RECIPES := {
	heal = {n = "Jade Marrow Pill", g = "愈", need = ["jadeleaf", "jadeleaf", "ginseng", "ginseng"], inst = "heal", price = 6, d = "restores health over two seconds", col = Color("6fd88a")},
	spirit = {n = "Spirit Gathering Pill", g = "气", need = ["skyreed", "skyreed", "moonpetal", "ginseng"], inst = "qi", price = 5, d = "refills qi", col = Color("6fd0f0")},
	calm = {n = "Calm Spirit Pill", g = "静", need = ["frostlily", "ghostgrass", "ghostgrass", "moonpetal"], inst = "calm", price = 8, d = "clears fatigue", col = Color("a898f0")},
	essence = {n = "Essence Condensing Pill", g = "精", need = ["cloudorchid", "starberry", "skyreed", "jadeleaf"], inst = "essence", price = 14, d = "adds essence (meditate to refine it)", col = Color("f0c850")},
	ward = {n = "Thunder Ward Pill", g = "雷", need = ["embercap", "embercap", "dragonmoss", "stoneroot"], inst = "ward", price = 20, d = "weakens the next tribulation's lightning", col = Color("9fb8ff")},
	focus = {n = "Clear Mind Pill", g = "明", need = ["nightbloom", "cloudorchid", "frostlily", "moonpetal"], stat = "mast", dur = 600.0, d = "mastery gained", col = Color("e8f0ff")},
	fortune = {n = "Golden Fortune Pill", g = "福", need = ["sunpeach", "nightbloom", "starberry", "jadeleaf"], stat = "stones", dur = 600.0, d = "spirit stones from foes", col = Color("ffd84a")},
	breach = {n = "Barrier-Breaking Pill", g = "破", need = ["ginseng", "ginseng", "stoneroot", "stoneroot"], stat = "bt", dur = 600.0, d = "breakthrough speed", col = Color("e8a050")},
	breath = {n = "Heaven's Breath Pill", g = "天", need = ["moonpetal", "moonpetal", "ginseng", "ginseng"], stat = "qi", dur = 600.0, d = "qi gathering", col = Color("cfe6ff")},
	marrow = {n = "Iron Marrow Pill", g = "髓", need = ["lingzhi", "lingzhi", "flameorchid", "flameorchid"], stat = "body", dur = 600.0, d = "body training", col = Color("d87a4a")},
	tide = {n = "Blood Tide Pill", g = "血", need = ["bloodlotus", "bloodlotus", "lingzhi", "lingzhi"], stat = "war", dur = 300.0, d = "strike and health", col = Color("d83a3a")},
	serene = {n = "Serene Heart Pill", g = "宁", need = ["ghostgrass", "ghostgrass", "ghostgrass", "moonpetal"], stat = "calm", dur = 600.0, d = "clears fatigue and halves new fatigue", col = Color("b8a0e0")},
	swift = {n = "Swift Wind Pill", g = "风", need = ["starberry", "starberry", "lingzhi", "moonpetal"], stat = "speed", dur = 300.0, d = "movement speed", soft = 0.2, col = Color("9ff0d0")},
	stone = {n = "Stone Skin Pill", g = "石", need = ["stoneroot", "stoneroot", "stoneroot", "ghostgrass"], stat = "def", dur = 300.0, d = "toughness (damage taken divided)", soft = 0.4, col = Color("a8a090")},
	# stat pills: timed, and their strength and duration grow with herb age and alchemy mastery (the pill's quality)
	vital = {n = "Ox-Blood Vitality Pill", g = "元", need = ["flameorchid", "ginseng", "dragonmoss", "bloodlotus"], stat = "hp", scaled = true, dur = 120.0, d = "max health", col = Color("e05a6a")},
	qisea = {n = "Qi Sea Pill", g = "海", need = ["starberry", "cloudorchid", "moonpetal", "ghostgrass"], stat = "maxqi", scaled = true, dur = 120.0, d = "max qi", col = Color("4a8ae8")},
	tiger = {n = "Tiger Fang Pill", g = "虎", need = ["flameorchid", "sunpeach", "embercap", "stoneroot"], stat = "str", scaled = true, dur = 120.0, d = "strike damage", col = Color("f08a30")},
	failed = {n = "Failed Pill", g = "渣", need = [], stat = "qi", dur = 300.0, d = "a little qi gathering", col = Color("707070")},
	# blessings of the path halls (not brewed: bought with merit from the hall masters)
	bless_righteous = {n = "Radiant Virtue Blessing", g = "正", need = [], stat = "bt", dur = 900.0, d = "breakthrough speed"},
	bless_demonic = {n = "Abyssal Lotus Blessing", g = "魔", need = [], stat = "str", dur = 900.0, d = "strike damage"},
	bless_beast = {n = "Wildroar Blessing", g = "妖", need = [], stat = "hp", dur = 900.0, d = "max health"},
}
var perm := {hp = 1.0, qi = 1.0, str = 1.0}     # permanent multipliers from stat pills (the pills are gone; kept at 1)
# harvesting assistants, hired through Herb-mistress Yun's three tasks
var assistants := 0
var hq_on := false     # a task is running
var hq_n := 0          # its progress
## Alchemist Lu's five tasks: each opens one more meridian, so one more timed pill can work beside the others. `req`: the qi
## realm that unlocks it. Pills brewed count from grade `grade` up, herbs handed over from age `age` up (see GRADES, AGES).
const PILL_QUESTS := [
	{n = "The second meridian", req = 1, kind = "brew", count = 3, where = "Alchemist Lu's cauldron",
		text = "One pill at a time is all an untrained body can bear. Brew three pills yourself, any kind, so you know what you are asking your blood to carry."},
	{n = "The third meridian", req = 3, kind = "gather", count = 20, where = "Anywhere herbs grow",
		text = "A golden core burns hot enough to feed three. Gather from twenty herb patches with your own hands; your assistants' work does not count."},
	{n = "The fourth meridian", req = 5, kind = "deliver", count = 8, age = 2, where = "Old herbs grow in the outer lands",
		text = "The fourth has to be washed open. Bring me eight herbs of a hundred years or older for the bath. I keep them."},
	{n = "The fifth meridian", req = 7, kind = "elite", count = 5, where = "Elites carry a big health bar",
		text = "This one opens only under strain. Defeat five elite foes, and let your blood learn to move while you fight."},
	{n = "The sixth meridian", req = 9, kind = "brew", grade = 2, count = 6, where = "Alchemist Lu's cauldron",
		text = "The last. Brew six pills of High grade or better, from herbs a hundred years old. After this I have nothing left to teach your blood."},
]
const HERB_QUESTS := [
	{n = "Learn the fields", text = "Gather twelve herbs with your own hands, anywhere. An assistant must see how it is done.", count = 12, kind = "gather"},
	{n = "Proof of age", text = "Bring me six herbs of a hundred years or older. Only old roots teach patience.", count = 6, kind = "deliver"},
	{n = "Clear the fields", text = "Maddened fox spirits trample the herb beds. Drive off fifteen of them.", count = 15, kind = "fox"},
]
var crew := ["", "", ""]   # what each assistant gathers: a herb's id, "" for whatever is ready, "rest" for nothing
const ASSIST_SLOW := 30.0  # seconds an assistant takes for one harvest while you are a novice at it
const ASSIST_FAST := 5.0   # and at best, from Herb Gathering mastery ASSIST_LVL on
const ASSIST_LVL := 100
const ASSIST_XP := 0.25    # the share of a harvest's mastery you get when an assistant makes it
## Seconds each assistant takes for one harvest: they learn from you.
func assistant_time() -> float:
	return lerpf(ASSIST_SLOW, ASSIST_FAST, minf(1.0, float(mast_lvl("gather")) / ASSIST_LVL))
var perm_n := {hp = 0, qi = 0, str = 0}         # how many of each were taken (kept: see pink())

## Cultivators who swallowed more than ten of the old permanent health or qi pills glow bright pink, for ever.
func pink() -> bool:
	return int(perm_n.hp) > 10 or int(perm_n.qi) > 10

## Stat pills: quality q is the brewing potency (herb ages × alchemy mastery). 4 one-year herbs by a novice = 40.
static func stat_mult(q: int) -> float:
	return 1.0 + 0.12 * pow(maxf(q, 1) / 40.0, 0.7)
static func stat_dur(q: int) -> float:
	return minf(3600.0, 120.0 * sqrt(maxf(q, 1) / 40.0))

## A pill's inventory key: recipe, grade and quality.
static func pill_key(rid: String, gr: int, q: int) -> String:
	return "%s:%d:%d" % [rid, gr, q]
static func pill_q(key: String) -> int:
	return int(key.get_slice(":", 2))
## How hard an instant pill works for its quality: 1 at quality 40 (four one-year herbs by a novice), ×2 at 160.
static func inst_power(q: int) -> float:
	return sqrt(maxf(q, 1) / 40.0)
## What an instant pill does at quality q: the fraction (heal, qi, calm: of health / qi / fatigue; essence: of a
## stage; ward: lightning damage taken away).
static func inst_amount(kind: String, q: int) -> float:
	var s := inst_power(q)
	match kind:
		"heal": return minf(1.0, 0.5 * s)
		"qi": return minf(1.0, 0.6 * s)
		"calm": return minf(1.0, 0.7 * s)
		"essence": return minf(0.6, 0.2 * s)
		"ward": return minf(0.75, 0.3 * s)
	return 0.0
## A timed pill's duration grows with quality, up to an hour.
static func timed_dur(rid: String, q: int) -> float:
	var r: Dictionary = RECIPES[rid]
	if r.get("scaled", false): return stat_dur(q)
	return maxf(r.dur, minf(3600.0, float(r.dur) * sqrt(maxf(q, 1) / 40.0)))
## How strong a pill is, to compare pills of one recipe: by effect, then by quality.
func pill_power(key: String) -> float:
	var rid := key.get_slice(":", 0); var q := pill_q(key)
	if rid == "failed" or RECIPES[rid].has("inst") or RECIPES[rid].get("scaled", false): return q
	return elixir_mult(rid, int(key.get_slice(":", 1)), q) * 1e6 + q
## Your best pill of a recipe (the strongest), or "" if you have none.
func best_pill(rid: String) -> String:
	var best := ""
	for k: String in elixirs:
		if k.get_slice(":", 0) == rid and (best == "" or pill_power(k) > pill_power(best)): best = k
	return best
## The pill a hotkey (0-4) would take: the one assigned, or once those run out the strongest of the same kind.
func hot_pill(i: int) -> String:
	var k: String = hotbar[i]
	if k == "": return ""
	if int(elixirs.get(k, 0)) > 0: return k
	return best_pill(k.get_slice(":", 0))
## Put a pill on hotkey `i` (0-4), or take it off if it is already there. It leaves any other key it was on.
func set_hot(i: int, key: String) -> void:
	var was: String = hotbar[i]
	for j in 5: if hotbar[j] == key: hotbar[j] = ""
	if was != key: hotbar[i] = key
	changed.emit()
## Fill empty hotkeys with the pills you carry, the everyday kinds first (new characters and older saves).
func auto_hotbar() -> void:
	for rid in ["heal", "spirit", "calm", "essence", "focus"]:
		var k := best_pill(rid)
		if k == "" or hotbar.has(k): continue
		var free := hotbar.find("")
		if free < 0: return
		hotbar[free] = k
func pill_count(rid: String) -> int:
	var n := 0
	for k: String in elixirs: if k.get_slice(":", 0) == rid: n += int(elixirs[k])
	return n
func add_pill(rid: String, gr: int, q: int, n := 1) -> void:
	var k := pill_key(rid, gr, q); elixirs[k] = int(elixirs.get(k, 0)) + n; changed.emit()
func use_pill(key: String) -> void:
	elixirs[key] = int(elixirs[key]) - 1
	if elixirs[key] <= 0: elixirs.erase(key)

## The strength of a timed elixir: set by its grade, and raised by what its quality has over a novice's brew of common
## herbs of that grade (mastery ×2.5 at level 50 makes the bonus a third larger, ×4 at level 100 half). Soft stats (speed, toughness) take only part of the grade's multiplier.
func elixir_mult(rid: String, gr: int, q: int) -> float:
	if rid == "failed": return 1.1
	var gm: float = GRADE_MULT[mini(gr, GRADE_MULT.size() - 1)]
	var r: Dictionary = RECIPES[rid]
	var skill := pow(maxf(1.0, q / (40.0 * (gr + 1))), 0.3)
	return 1.0 + (gm - 1.0) * float(r.get("soft", 1.0)) * skill

## One line saying what a pill in the inventory does.
func elixir_text(key: String) -> String:
	return pill_text(key.get_slice(":", 0), int(key.get_slice(":", 1)), pill_q(key))
func pill_text(rid: String, gr: int, q: int) -> String:
	var r: Dictionary = RECIPES[rid]
	if r.has("inst"):
		var a := inst_amount(r.inst, q)
		match r.inst:
			"heal": return "restores %d%% of your health over two seconds" % roundi(a * 100.0)
			"qi": return "refills %d%% of your qi at once" % roundi(a * 100.0)
			"calm": return "clears %d%% of your fatigue" % roundi(a * 100.0)
			"essence": return "adds %d%% of a stage as essence (meditate to refine it)" % roundi(a * 100.0)
			"ward": return "your next tribulation's lightning deals %d%% less (taken by itself when it strikes)" % roundi(a * 100.0)
	var mult := stat_mult(q) if r.get("scaled", false) else elixir_mult(rid, gr, q)
	var dur := timed_dur(rid, q)
	return "%s ×%.2f for %s" % [r.d, mult, ("%d min" % roundi(dur / 60.0)) if dur >= 90.0 else "%d s" % roundi(dur)]
const GRADES := ["Low", "Middle", "High", "Expert", "Master", "Peak"]
const GRADE_MIN := [40, 80, 120, 160, 200, 240]
const GRADE_MULT := [1.3, 1.6, 2.0, 2.6, 3.4, 4.5]

# Techniques: learnt from manuals that certain foes carry. Each has a requirement before it can be used.
const TECHS := {
	sense = {n = "Qi Sense", g = "感", key = "", d = "See foes' ranks and health, and sense qi and training grounds on the compass, the best ones for your level marked ★ with a pillar of light (K switches it on and off). Foes of a higher realm stay hidden.", from = "Rogue Disciples"},
	heavy = {n = "Iron Mountain Fist", g = "拳", key = "Z", qi = 10.0, cd = 6.0, d = "A slow, crushing blow for four times your strike.", from = "Valley Guards", req = "1 body breakthrough"},
	burst = {n = "Dantian Burst", g = "爆", key = "X", qi = 30.0, cd = 12.0, d = "Release all your qi at once. Range and damage grow with the qi spent.", from = "Iron Tiger Wu", req = "3 qi breakthroughs"},
	refine = {n = "Blood-Boiling Art", g = "沸", key = "V", cd = 25.0, d = "Burn 30% of your qi: for 10 s strike, speed and toughness surge (more with a stronger body).", from = "Shadow Assassins", req = "Skin Tempering complete"},
	pressure = {n = "Qi Pressure", g = "压", key = "G", cd = 0.5, d = "Press G to let your qi press down on everything around you, again to stop; it drains qi while it lasts. Foes inside slow and suffer; two realms below you they wither, six below they die. The higher your qi realm, the wider it reaches.", from = "the Renegade Sect Master", req = "10 qi breakthroughs"},
}
const TECH_KEYS := ["heavy", "burst", "refine", "pressure"]

# Weapons: the blade you fight with (its gear tier is the "sword" slot), or bare hands when it is sheathed.
const WEAPONS := {
	jian = {n = "Jian", g = "剑", mast = "sword", dmg = 1.0, speed = 1.0, reach = 1.0, d = "A straight double-edged sword: balanced and quick."},
	dao = {n = "Dao", g = "刀", mast = "blade", dmg = 1.3, speed = 0.85, reach = 1.12, price = 150, d = "A heavy curved saber: slower, wider cuts that bite deeper."},
	fist = {n = "Bare Hands", g = "拳", mast = "fist", dmg = 0.75, speed = 1.3, reach = 0.8, d = "Sheathe your blade (Y) to fight with fists: fast, short reach, and a stronger body hits harder."},
}
# Masteries rise with use. Each level adds to what it governs, up to level 100.
const MASTERIES := {
	sword = {n = "Sword", g = "剑", per = 0.01, d = "jian damage", how = "Strike with a jian."},
	blade = {n = "Blade", g = "刀", per = 0.01, d = "dao damage", how = "Strike with a dao."},
	fist = {n = "Bare Hands", g = "拳", per = 0.015, d = "unarmed damage and speed", how = "Fight with your blade sheathed, or train (T)."},
	qi = {n = "Qi Gathering", g = "气", per = 0.01, d = "qi gathered in meditation", how = "Meditate (C) and break through."},
	body = {n = "Body Training", g = "练", per = 0.01, d = "body points from training", how = "Train your body (T)."},
	alchemy = {n = "Alchemy", g = "丹", per = 0.03, d = "pill strength, duration and success", how = "Concoct pills at the cauldron."},
	gather = {n = "Herb Gathering", g = "采", per = 0.03, d = "herb gathering speed, older herbs and double finds", how = "Gather herbs (F). Assistants earn you a quarter."},
	swim = {n = "Swimming", g = "泳", per = 0.01, d = "swimming speed", how = "Swim (faster while sprinting)."},
}
const MAST_RANKS := [[0, "Novice"], [10, "Adept"], [25, "Expert"], [50, "Master"], [75, "Grandmaster"], [100, "Perfected"], [150, "Sage"], [200, "Saint"], [250, "Immortal"], [300, "Transcendent"]]
const MAST_MAX := 300

var gear := {sword = -1, robe = -1, pendant = -1, ring = -1, weights = -1}
var weapon := "jian"          # the equipped blade
var weapons := {jian = true}  # blades owned
var sheathed := false
var full_t := 0.0   # (old stage-leap timer; leaps now come from surplus power, see bt_reach)
var mast := {sword = 0.0, blade = 0.0, fist = 0.0, qi = 0.0, body = 0.0, alchemy = 0.0, gather = 0.0, swim = 0.0}   # mastery xp
var herbs := {}        # "ginseng:2" -> count
var elixirs := {}      # "breach:3" -> count  (recipe:grade)
var buffs := []        # [{k, stat, mult, t}]
var meridians := 0     # meridians opened for Alchemist Lu: each lets one more timed pill work (see PILL_QUESTS)
var pq_on := false     # the next of her tasks is under way, and how far it is
var pq_n := 0
var techs := {}        # id -> true
var seen := {}         # one-time tutorials already shown (id -> true)
var hotbar := ["", "", "", "", ""]   # pill keys on the 1-5 keys (assigned in the inventory)
var harvest_xp := 0
var alch_xp := 0
var chest_t := {}      # chest id -> G.time when it refills
var refine_t := 0.0    # Blood-Boiling Art seconds left

func gear_req(slot: String, tier: int) -> bool:
	return (brealm() if slot == "weights" else realm()) >= GEAR_REQ[tier]
func gear_mult(slot: String) -> float:
	var t := int(gear[slot])
	if t < 0 or not gear_req(slot, t): return 1.0
	return WEIGHT_MULT[t] if slot == "weights" else GEAR_MULT[t]
func gear_name(slot: String, tier: int) -> String:
	return GEAR[slot].names[tier]
## A new piece: kept if better, otherwise melted down for stones. Returns a line for the toast.
func give_gear(slot: String, tier: int) -> String:
	tier = clampi(tier, 0, 5)
	if tier > int(gear[slot]):
		gear[slot] = tier; changed.emit()
		return "%s %s" % [GEAR[slot].g, gear_name(slot, tier)] + ("" if gear_req(slot, tier) else " (dormant until %s)" % (BODY if slot == "weights" else REALMS)[GEAR_REQ[tier]].n)
	var st := int(stone_scale() * 20.0 * (tier + 1))
	stones += st; changed.emit()
	return "%s (melted for %s stones)" % [gear_name(slot, tier), fmt(st)]

## The weapon in hand: the equipped blade, or bare hands when sheathed.
func cur_weapon() -> String:
	return "fist" if sheathed else weapon
func mast_lvl(k: String) -> int:
	return mini(MAST_MAX, int(sqrt(float(mast.get(k, 0.0)) / 5.0)))
## xp at which level l starts
static func mast_xp(l: int) -> float:
	return 5.0 * l * l
func mast_rank(k: String) -> String:
	var r := ""
	for rk in MAST_RANKS: if mast_lvl(k) >= rk[0]: r = rk[1]
	return r
func mast_mult(k: String) -> float:
	return 1.0 + MASTERIES[k].per * mast_lvl(k)
func add_mast(k: String, x: float) -> void:
	var was := mast_lvl(k)
	mast[k] = float(mast.get(k, 0.0)) + x * buff("mast")
	var now := mast_lvl(k)
	if now > was:
		var rk := mast_rank(k)
		var new_rank := false
		for r in MAST_RANKS: if r[0] == now: new_rank = true
		toast.emit("%s %s mastery %d%s" % [MASTERIES[k].g, MASTERIES[k].n, now, "  ·  %s!" % rk if new_rank else ""], Color("f0bf4c") if new_rank else Color("8ff0d2"))
		if new_rank: banner.emit("%s Mastery: %s" % [MASTERIES[k].n, rk], "+%d%% %s" % [roundi(MASTERIES[k].per * now * 100.0), MASTERIES[k].d], 3.0)
		changed.emit()
## Damage multiplier of the weapon in hand (on top of power()).
func strike_mult() -> float:
	var w: Dictionary = WEAPONS[cur_weapon()]
	var k: float = w.dmg * mast_mult(w.mast)
	if cur_weapon() == "fist": k *= 1.0 + 0.04 * brealm()   # a tempered body is the weapon
	return k
func strike_speed() -> float:
	var w: Dictionary = WEAPONS[cur_weapon()]
	return w.speed * (1.0 + 0.003 * mast_lvl("fist") if cur_weapon() == "fist" else 1.0)
func weapon_name() -> String:
	var t := int(gear.sword)
	if cur_weapon() == "fist": return WEAPONS.fist.n
	if t < 0: return "Plain " + WEAPONS[weapon].n
	return gear_name("sword", t).replace("Jian", WEAPONS[weapon].n)

## Land speed: every body realm adds 4% (Undying Body runs ×1.44).
## Running speed from the body: +0.6% per body stage (×1.64 at the top of the ladder).
func move_mult() -> float:
	return (1.0 + 0.006 * blvl) * (1.0 + beast_k())

## Demonic infamy's gift (0..1): climbs exponentially with infamy up to its peak at INFAMY_PEAK, then fades
## slowly (×0.74 at ten times the peak, ×0.59 at a hundred). Raises blood stones gained (up to ×3) and health
## (up to ×4.5 with the path).
const INFAMY_PEAK := 50000.0
func infamy_k() -> float:
	if path != "demonic" or rep >= 0.0: return 0.0
	var x := -rep / INFAMY_PEAK
	if x <= 1.0: return (exp(3.0 * x) - 1.0) / (exp(3.0) - 1.0)
	return 1.0 / (1.0 + 0.35 * log(x) / log(10.0))
func blood_gain_mult() -> float:
	return 1.0 + 2.0 * infamy_k()
## Blood stones, magnified by infamy (fractions round by chance).
func gain_blood(n: float) -> int:
	var x := n * blood_gain_mult()
	var got := int(x) + (1 if randf() < x - int(x) else 0)
	blood += got
	return got
## Beast renown (0..0.8): +10% movement and gathering speed per tenfold renown.
func beast_k() -> float:
	if path != "beast" or rep <= 0.0: return 0.0
	return minf(0.8, 0.1 * log(1.0 + rep) / log(10.0))
## Strike down an innocent (demonic path only): villagers, sect disciples and righteous disciples.
func on_innocent(kind: String) -> void:
	var w: float = {innocent = 12.0, sect = 24.0, righteous = 36.0}.get(kind, 12.0)
	rep -= w * infamy_scale()
	var got := gain_blood(1.0 if kind == "innocent" else 2.0)
	toast.emit("%s falls. Infamy +%s%s" % [{innocent = "An innocent", sect = "A sect disciple", righteous = "A righteous disciple"}.get(kind, "Someone"), fmt(w * infamy_scale()), "  ·  +%d blood stone%s" % [got, "" if got == 1 else "s"] if got > 0 else ""], Color("e0465a"))
	changed.emit()
var pace := 1.0        # the share of your gained speed you choose to use (- and = keys), 0.01 to 1
var sense_on := true   # Qi Sense switched on (K)
var ways := {}         # waystones attuned: id -> true
func sense() -> bool:
	return sense_on and techs.has("sense")

func harvest_lvl() -> int:
	return 1 + mast_lvl("gather")
func alch_lvl() -> int:
	return 1 + mast_lvl("alchemy")
## A random herb for drops and chests: rare ones turn up a fifth as often as common ones.
static func random_herb() -> String:
	var tot := 0.0
	for k in HERBS: tot += [0.0, 1.0, 0.5, 0.2][int(HERBS[k].rar)]
	var r := randf() * tot
	for k in HERBS:
		r -= [0.0, 1.0, 0.5, 0.2][int(HERBS[k].rar)]
		if r <= 0.0: return k
	return "ginseng"
func herb_key(id: String, age: int) -> String:
	return "%s:%d" % [id, age]
func add_herb(id: String, age: int, n := 1) -> void:
	var k := herb_key(id, age); herbs[k] = int(herbs.get(k, 0)) + n; changed.emit()
## Pick four herbs for a recipe (best or weakest first). Returns [] if you lack them.
func pick_herbs(rid: String, best: bool) -> Array:
	var need: Array = RECIPES[rid].need
	var pool := {}
	for k in herbs:
		for i in int(herbs[k]): pool[k + "#" + str(i)] = k
	var used := []; var taken := {}
	for aff in need:
		var cand := []
		for kk in pool:
			var k: String = pool[kk]
			var hid := k.get_slice(":", 0)
			if taken.has(kk) or (hid != aff if HERBS.has(aff) else HERBS[hid].aff != aff): continue   # a herb by name (or, old style, by nature)
			cand.append(kk)
		if cand.is_empty(): return []
		cand.sort_custom(func(a, b): return int(pool[a].get_slice(":", 1)) > int(pool[b].get_slice(":", 1)) if best else int(pool[a].get_slice(":", 1)) < int(pool[b].get_slice(":", 1)))
		taken[cand[0]] = true; used.append(pool[cand[0]])
	return used
# ── gambling with Gambler Qian at Red Lantern Market: three-dice Big/Small and stone gambling (buy raw spirit
# ore, cut it open). Stakes grow with your realm; the house keeps a small edge.
func gamble_stakes() -> Array:
	var b := maxi(10, roundi(10.0 * stone_scale()))
	return [b, b * 10, b * 100]
## Big (11-17) or small (4-10) pay 1:1, any triple loses them; "triple" pays 30:1.
func dice(bet: String, stake: int) -> Dictionary:
	if stones < stake: return {ok = false}
	var d := [randi_range(1, 6), randi_range(1, 6), randi_range(1, 6)]
	var sum: int = d[0] + d[1] + d[2]
	var triple: bool = d[0] == d[1] and d[1] == d[2]
	var win := false; var gain := 0
	match bet:
		"big": win = sum >= 11 and not triple; gain = stake
		"small": win = sum <= 10 and not triple; gain = stake
		"triple": win = triple; gain = stake * 30
	stones += gain if win else -stake
	changed.emit(); save()
	return {ok = true, dice = d, sum = sum, triple = triple, win = win, net = gain if win else -stake}
## Cut a rough spirit stone bought at `price`. Most are duds; a few hold a fortune or an ancient herb.
func cut_stone(price: int) -> Dictionary:
	if stones < price: return {ok = false}
	stones -= price
	var r := randf(); var got := 0; var what := "dud"; var herb := ""
	if r < 0.57: pass
	elif r < 0.80: got = roundi(price * randf_range(0.3, 1.2)); what = "chips"
	elif r < 0.92: got = price * 2; what = "vein"
	elif r < 0.97: got = price * 5; what = "core"
	elif r < 0.99:
		var hid: String = random_herb()
		var age := mini(AGES.size() - 1, 3 + randi() % 4 + (1 if price >= gamble_stakes()[2] else 0))
		add_herb(hid, age); herb = "%s %s" % [AGES[age], HERBS[hid].n]; what = "herb"
	elif r < 0.998: got = price * 20; what = "heart"
	else: got = price * 80; what = "jackpot"
	stones += got
	changed.emit(); save()
	return {ok = true, got = got, what = what, herb = herb, net = got - price}

## The recipe's herbs as {herb id: count}.
func recipe_herbs(rid: String) -> Dictionary:
	var out := {}
	for h in RECIPES[rid].need: out[h] = int(out.get(h, 0)) + 1
	return out
## How many of a herb (any age) you carry; a nature name (earth, yin...) counts every herb of that nature.
func herb_count(hid: String) -> int:
	var n := 0
	for k in herbs:
		var h := str(k).get_slice(":", 0)
		if h == hid or (not HERBS.has(hid) and HERBS[h].aff == hid): n += int(herbs[k])
	return n
func potency(picked: Array) -> float:
	var p := 0.0
	for k: String in picked: p += 10.0 * (int(k.get_slice(":", 1)) + 1) * float(RAR_MULT[int(HERBS[k.get_slice(":", 0)].rar)])
	return p * mast_mult("alchemy")
## The grade a brew gives: the herbs' average age, rounded down (1-year Low, 10-year Middle ... 100,000-year and older
## Peak). Rarity and mastery don't change it.
func grade_of(picked: Array) -> int:
	var a := 0
	for k: String in picked: a += int(k.get_slice(":", 1))
	return mini(GRADES.size() - 1, a / maxi(1, picked.size()))
## The chance that a brew comes out right.
func brew_chance() -> float:
	return minf(0.98, 0.6 + 0.012 * alch_lvl())
## Concoct at the cauldron. Returns {ok, rid, grade}.
func concoct(rid: String, best: bool) -> Dictionary:
	var picked := pick_herbs(rid, best)
	if picked.is_empty(): return {ok = false}
	for k: String in picked:
		herbs[k] = int(herbs[k]) - 1
		if herbs[k] <= 0: herbs.erase(k)
	var gr := grade_of(picked)
	var ok := randf() < brew_chance()
	alch_xp += gr + 1
	add_mast("alchemy", 4.0 * (gr + 2))
	var key := pill_key(rid, gr, roundi(potency(picked))) if ok else "failed:0:0"
	elixirs[key] = int(elixirs.get(key, 0)) + 1
	if ok: pq_progress("brew", gr)
	changed.emit(); save()
	return {ok = ok, rid = rid if ok else "failed", grade = gr}
func hq_progress() -> void:
	var q: Dictionary = HERB_QUESTS[assistants]
	hq_n += 1
	if hq_n >= q.count: toast.emit("%s done. Return to Herb-mistress Yun." % q.n, Color("a8f0a0"))
	else: toast.emit("%s  %d / %d" % [q.n, hq_n, q.count], Color("d8f0d0"))

## How many timed pills work at once: one at first, one more for each of Alchemist Lu's meridian tasks, six at most.
func buff_limit() -> int:
	return 1 + meridians
## The timed pills at work. (A hall's blessing and a herb eaten raw are no pills and take no room.)
func pills_on() -> int:
	return buffs.filter(func(b): return is_pill(b.k)).size()
static func is_pill(k: String) -> bool:
	return k != "meal" and not k.begins_with("bless_")
func pills_full() -> String:
	var s := "Your meridians hold %d pill%s at a time." % [buff_limit(), "" if buff_limit() == 1 else "s"]
	if meridians >= PILL_QUESTS.size(): return s
	var q: Dictionary = PILL_QUESTS[meridians]
	return s + (" Alchemist Lu can open the next one." if realm() >= q.req else " The next opens from %s on." % qname(q.req))

## The meridian task under way or next (empty once all are open), and whether Alchemist Lu gives it yet.
func pill_quest() -> Dictionary:
	return PILL_QUESTS[meridians] if meridians < PILL_QUESTS.size() else {}
func pq_count() -> int:
	var q := pill_quest()
	return 0 if q.is_empty() else (mini(old_herbs(q.age).size(), q.count) if q.kind == "deliver" else pq_n)
func pq_ready() -> bool:
	return pq_on and pq_count() >= pill_quest().count
## Something was done that a meridian task may ask for: `kind` as in PILL_QUESTS, `grade` of a pill brewed.
func pq_progress(kind: String, grade := 0) -> void:
	var q := pill_quest()
	if not pq_on or q.is_empty() or q.kind != kind or grade < int(q.get("grade", 0)) or pq_n >= q.count: return
	pq_n += 1
	if pq_n >= q.count: toast.emit("%s done. Return to Alchemist Lu." % q.n, Color("a8f0a0"))
	else: toast.emit("%s  %d / %d" % [q.n, pq_n, q.count], Color("d8f0d0"))
## Every herb you carry of at least that age, one entry each, the youngest first.
func old_herbs(age: int) -> Array:
	var out := []
	for k: String in herbs: if int(k.get_slice(":", 1)) >= age: for i in int(herbs[k]): out.append(k)
	out.sort_custom(func(a, b): return int(a.get_slice(":", 1)) < int(b.get_slice(":", 1)))
	return out
## Hand in the task: the next meridian opens.
func open_meridian() -> bool:
	if not pq_ready(): return false
	var q := pill_quest()
	if q.kind == "deliver":
		for k: String in old_herbs(q.age).slice(0, q.count):
			herbs[k] = int(herbs[k]) - 1
			if herbs[k] <= 0: herbs.erase(k)
	meridians += 1; pq_on = false; pq_n = 0
	changed.emit(); save()
	return true

## Take a timed pill. Fails when every active slot is full (a stronger dose of the same pill replaces the old).
## Instant pills go through Player.take_pill.
func take_elixir(key: String) -> String:
	var rid := key.get_slice(":", 0); var gr := int(key.get_slice(":", 1))
	var r: Dictionary = RECIPES[rid]
	if r.has("inst"): return "%s works at once: take it from the inventory." % r.n
	var mult: float = elixir_mult(rid, gr, pill_q(key))
	var dur: float = timed_dur(rid, pill_q(key)) if rid != "failed" else float(r.dur)
	if r.get("scaled", false): mult = stat_mult(pill_q(key))
	for b in buffs:
		if b.k == rid:
			if b.mult > mult: return "A stronger %s is already working." % r.n
			buffs.erase(b); break
	if pills_on() >= buff_limit(): return pills_full()
	elixirs[key] = int(elixirs[key]) - 1
	if elixirs[key] <= 0: elixirs.erase(key)
	buffs.append({k = rid, stat = r.stat, mult = mult, t = dur})
	if r.stat == "calm": fatigue = 0.0
	changed.emit()
	return ""
## Beast path: eat a herb raw for a minute of extra qi.
func eat_herb(k: String) -> void:
	var age := int(k.get_slice(":", 1))
	herbs[k] = int(herbs[k]) - 1
	if herbs[k] <= 0: herbs.erase(k)
	for b in buffs:
		if b.k == "meal": buffs.erase(b); break
	buffs.append({k = "meal", stat = "qi", mult = 1.1 + 0.05 * (age + 1), t = 60.0})
	changed.emit()
func buff(stat: String) -> float:
	var m := 1.0
	for b in buffs:
		if b.stat == stat or (stat in ["str", "hp"] and b.stat == "war"): m *= b.mult
	return m
func tick_buffs(dt: float) -> void:
	var i := 0
	while i < buffs.size():
		buffs[i].t -= dt
		if buffs[i].t <= 0.0:
			var k: String = buffs[i].k
			buffs.remove_at(i)
			toast.emit("%s has worn off" % ("Your herb meal" if k == "meal" else RECIPES[k].n), Color(1, 1, 1, 0.7))
		else: i += 1
	if refine_t > 0.0: refine_t = maxf(0.0, refine_t - dt)
func refine_mult() -> float:
	return minf(3.0, 1.5 + 0.1 * brealm()) if refine_t > 0.0 else 1.0

## How far Qi Pressure reaches: 6 m, +2 m every qi realm, up to 60 m.
func pressure_r() -> float:
	return minf(6.0 + 2.0 * realm(), 60.0)
func tech_ready(k: String) -> bool:
	if not techs.has(k): return false
	match k:
		"heavy": return blvl >= 1
		"burst": return lvl >= 3
		"refine": return blvl >= 9
		"pressure": return lvl >= 10
	return true
func learn_tech(k: String) -> bool:
	if techs.has(k): return false
	techs[k] = true; changed.emit(); save()
	return true

## Stone values grow with rank so prices keep pace: about ×2 per major realm.
## Spirit stones a defeated foe of level l is worth, per stone: ×3.2 a realm, so stronger foes pay far better.
func foe_stone_worth(l: int) -> float:
	return stone_scale(l) * pow(1.6, mini(l, K_TAIL) / 9.0) * (1.0 + maxi(0, l - K_TAIL) * 0.02)
func stone_scale(l := -1) -> float:
	var x := lvl if l < 0 else l
	return pow(2.0, mini(x, K_TAIL) / 9.0) * (1.0 + maxi(0, x - K_TAIL) * 0.02)

# ───────────── saving ─────────────
## One file per character in user://saves/. G.slot names the one being played; the newest file is the default.
const SAVE_DIR := "user://saves/"
const OLD_PATH := "user://save.json"   # the single save from before characters had names
var slot := ""
var char_name := ""
var pending := ""          # "new" or "load": after the scene reloads for another character, skip the title and start
var PATH: String:
	get: return SAVE_DIR + slot + ".json"

## Move the old single save in as the first character, then pick the most recently played one.
func init_saves() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	if FileAccess.file_exists(OLD_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(OLD_PATH))
		if typeof(d) == TYPE_DICTIONARY:
			if str(d.get("char_name", "")) == "": d.char_name = "Wanderer"
			var f := FileAccess.open(SAVE_DIR + "c_wanderer.json", FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify(d)); f.close()
				DirAccess.rename_absolute(ProjectSettings.globalize_path(OLD_PATH), ProjectSettings.globalize_path("user://save_pre_slots.json"))
	if slot == "":
		var all := list_saves()
		if all.size(): slot = all[0].slot

## Every character on disk, most recently played first: {slot, name, lvl, blvl, time, female, path, mtime}.
func list_saves() -> Array:
	var out := []
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null: return out
	for fn in dir.get_files():
		if not fn.ends_with(".json") or fn.begins_with("zz_"): continue
		var path := SAVE_DIR + fn
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(d) != TYPE_DICTIONARY: continue
		out.append({slot = fn.get_basename(), name = str(d.get("char_name", "Nameless")), lvl = int(d.get("lvl", 0)), blvl = int(d.get("blvl", 0)),
			time = float(d.get("time", 0.0)), female = bool(d.get("female", false)), path = str(d.get("path", "")), mtime = FileAccess.get_modified_time(path)})
	out.sort_custom(func(a, b): return a.mtime > b.mtime)
	return out

## A fresh file id for a new character (the name, made safe, plus the time so two of the same name can coexist).
func new_slot(nm: String) -> String:
	var safe := ""
	for ch in nm.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"): safe += ch
		elif safe != "" and not safe.ends_with("_"): safe += "_"
	return "c_%s_%d" % [safe.left(20).trim_suffix("_"), int(Time.get_unix_time_from_system())]

func delete_save(sl: String) -> void:
	var p := SAVE_DIR + sl + ".json"
	if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if sl == slot: slot = ""

const NAME_A := ["Lin", "Yun", "Shen", "Bai", "Qing", "Mo", "Xu", "Han", "Su", "Feng", "Lan", "Jiang", "Ye", "Wei", "Zhao", "Gu"]
const NAME_B := ["Feng", "Yue", "Hao", "Xue", "Chen", "Ming", "Ruo", "Tian", "Yan", "Lie", "Wu", "Ying", "Jing", "Xian", "Rong", "He"]
func random_name() -> String:
	return "%s %s" % [NAME_A[randi() % NAME_A.size()], NAME_B[randi() % NAME_B.size()]]

func to_dict() -> Dictionary:
	return {ver = 5, char_name = char_name, lvl = lvl, cult = cult, ess = ess, blvl = blvl, bpts = bpts, fatigue = fatigue, path = path, sub = sub, rep = rep, core = core,
		blood = blood, blood_fires = blood_fires, method = method, methods = methods, dark = dark, dark_n = dark_n,
		kills = kills, time = time, won = won, sat = sat, stones = stones, merit = merit,
		manuals = manuals, mission = mission, mission_n = mission_n, missions_done = missions_done, female = female, met_elder = met_elder,
		gear = gear, herbs = herbs, elixirs = elixirs, buffs = buffs, techs = techs, harvest_xp = harvest_xp, alch_xp = alch_xp, chest_t = chest_t, seen = seen,
		weapon = weapon, weapons = weapons, sheathed = sheathed, mast = mast, perm = perm, perm_n = perm_n, pace = pace, sense_on = sense_on, ways = ways, assistants = assistants, crew = crew, hq_on = hq_on, hq_n = hq_n, meridians = meridians, pq_on = pq_on, pq_n = pq_n, hotbar = hotbar}

func save() -> void:
	if slot == "": return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(to_dict()))

func has_save() -> bool:
	return slot != "" and FileAccess.file_exists(PATH)

func load_game() -> bool:
	if not has_save(): return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(d) != TYPE_DICTIONARY: return false
	reset()
	elixirs = {}
	for k in d:
		if k == "pills":   # before every pill was brewed: shop pills by name
			for kk in d[k]:
				var nr: String = {qi = "spirit"}.get(kk, kk)
				if RECIPES.has(nr) and int(d[k][kk]) > 0: add_pill(nr, 0, SHOP_Q, int(d[k][kk]))
		elif k in ["manuals", "methods", "gear", "herbs", "elixirs"]:
			var dst: Dictionary = get(k)
			for kk in d[k]: dst[kk] = int(d[k][kk])
		elif k in ["lvl", "blvl", "kills", "stones", "merit", "mission_n", "core", "blood", "dark_n", "harvest_xp", "alch_xp"]:
			set(k, int(d[k]))
		elif k == "hotbar":
			for i in mini(5, (d[k] as Array).size()): hotbar[i] = str(d[k][i])
		elif k in ["missions_done", "techs", "chest_t", "seen", "weapons", "ways"]:
			set(k, d[k])
		elif k == "mast":
			for kk in d[k]: if mast.has(kk): mast[kk] = float(d[k][kk])
		elif k == "perm":
			for kk in d[k]: if perm.has(kk): perm[kk] = float(d[k][kk])
		elif k == "perm_n":
			for kk in d[k]: if perm_n.has(kk): perm_n[kk] = int(d[k][kk])
		elif k in ["assistants", "hq_n", "meridians", "pq_n"]:
			set(k, int(d[k]))
		elif k == "crew":
			for i in mini(crew.size(), (d[k] as Array).size()): if HERBS.has(str(d[k][i])) or str(d[k][i]) == "rest": crew[i] = str(d[k][i])
		elif k == "blood_fires":
			for kk: String in d[k]: blood_fires[kk] = float(d[k][kk])
		elif k == "buffs":
			buffs = []
			for b in d[k]: buffs.append({k = str(b.k), stat = str(b.stat), mult = float(b.mult), t = float(b.t)})
		elif k in self:
			set(k, d[k])
	if int(d.get("ver", 1)) < 2:
		# old saves: 4 realms of 3 stages. Map each old stage onto three new ones and start the body where it was.
		lvl = lvl * 3; cult = 0.0; ess = 0.0; blvl = lvl / 2
	var ver := int(d.get("ver", 1))
	if ver < 5:   # the ladder of 1,012 realms became one of 300: the file as it was stays beside the new one
		DirAccess.copy_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(PATH + ".before300"))
		if lvl > LAST: cult = 0.0
		if blvl > BLAST: bpts = 0.0
		for w: String in ways.keys():   # isles were numbered by realm, now by step
			if not w.begins_with("isle"): continue
			var t := Tiers.qi_of(mini(int(w.trim_prefix("isle")), NREALMS - 1)); ways.erase(w)
			if t >= Isles.FIRST: ways["isle%d" % t] = true
	lvl = clampi(lvl, 0, LAST); blvl = clampi(blvl, 0, BLAST)
	if ver < 3:
		# before hard requirements: carry the share of the stage gathered over to the new needs
		cult = clampf(cult / _old_qi_need(lvl), 0.0, 1.0) * need()
		bpts = clampf(bpts / _old_body_need(blvl), 0.0, 1.0) * bneed()
	elif ver < 5:
		# past the twelfth realm the requirements changed (twice): keep the share of the stage gathered
		if lvl >= K_TAIL: cult *= need() / _old_need(lvl, false, 1.06 if ver < 4 else 1.075)
		if blvl >= K_TAIL: bpts *= maxf(0.0, bneed()) / _old_need(blvl, true, 1.03 if ver < 4 else 1.0375)
	# the permanent stat pills were removed: their bonuses go, leftover pills crumble (the count stays, see pink())
	perm = {hp = 1.0, qi = 1.0, str = 1.0}
	var pk := {}   # every pill key as recipe:grade:quality (older keys had no quality: take the grade's least)
	for ek in elixirs:
		var parts := str(ek).split(":")
		if not RECIPES.has(parts[0]): continue
		var gr := int(parts[1]) if parts.size() > 1 else 0
		var nk := pill_key(parts[0], gr, int(parts[2]) if parts.size() > 2 else int(GRADE_MIN[clampi(gr, 0, GRADE_MIN.size() - 1)]))
		pk[nk] = int(pk.get(nk, 0)) + int(elixirs[ek])
	elixirs = pk
	for bi in range(buffs.size() - 1, -1, -1):
		if buffs[bi].k != "meal" and not RECIPES.has(buffs[bi].k): buffs.remove_at(bi)
	if not METHODS.has(method): method = "still"
	if not d.has("hotbar"): auto_hotbar()
	if not d.has("meridians"): meridians = mini(4, brealm() / 3)   # the body used to open them: nobody loses one
	meridians = clampi(meridians, 0, PILL_QUESTS.size())
	if not d.has("mast"): mast.alchemy = alch_xp * 6.0   # alchemy xp from before masteries
	if not d.has("mast") or not d.mast.has("gather"): mast.gather = harvest_xp * 10.0   # harvesting from before it was a mastery
	if not WEAPONS.has(weapon) or weapon == "fist" or not weapons.has(weapon): weapon = "jian"
	changed.emit()
	return true

func reset() -> void:
	char_name = ""
	lvl = 0; cult = 0.0; ess = 0.0; kills = 0; time = 0.0; won = false; sat = false; stones = 0; merit = 0
	blvl = 0; bpts = 0.0; fatigue = 0.0; path = ""; sub = ""; rep = 0.0; core = 0; blood = 0; blood_fires = {}
	method = "still"; methods = {still = 0, gather = -1, pierce = -1}; serene = 0.0; dark = ""; dark_n = 0
	manuals = {palm = 0, mountain = 0, swords = 0, body = 0, step = 0}
	mission = ""; mission_n = 0; missions_done = {}; met_elder = false
	gear = {sword = -1, robe = -1, pendant = -1, ring = -1, weights = -1}; herbs = {}; elixirs = {}; buffs = []; techs = {}
	harvest_xp = 0; alch_xp = 0; chest_t = {}; refine_t = 0.0; seen = {}
	elixirs = {pill_key("heal", 0, SHOP_Q): 1, pill_key("spirit", 0, SHOP_Q): 1, pill_key("calm", 0, SHOP_Q): 1}   # a starting kit
	hotbar = ["", "", "", "", ""]; auto_hotbar()
	weapon = "jian"; weapons = {jian = true}; sheathed = false
	mast = {sword = 0.0, blade = 0.0, fist = 0.0, qi = 0.0, body = 0.0, alchemy = 0.0, gather = 0.0, swim = 0.0}
	perm = {hp = 1.0, qi = 1.0, str = 1.0}; perm_n = {hp = 0, qi = 0, str = 0}
	assistants = 0; crew = ["", "", ""]; hq_on = false; hq_n = 0; meridians = 0; pq_on = false; pq_n = 0; pace = 1.0; sense_on = true; ways = {}
	changed.emit()

func wipe() -> void:
	if has_save(): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	reset()
