class_name Cast
## Who wears which body. Every person of the valley has their own model, nc_<id>.gltf: body, clothes, hair and headgear
## in one painted mesh, about 12,000 triangles, one surface. Common folk come in several clothes colours (`dye`).
##   models: one is picked by `n`      size: height against an ordinary person      glow: burning cracks and eyes shine
const WHO := {
	# enemies
	"bandit": {models = ["bandit", "bandit2"], saber = true},
	"rogue": {sword = true},
	"assassin": {female = true, saber = true},
	"demon": {aura = [Color("ff2a3a"), 0.35]},
	"blood": {aura = [Color("c01830"), 0.4]},
	"riverblade": {saber = true, aura = [Color("c01830"), 0.2]},
	"fang": {sword = true, scale = 1.08},
	"icewraith": {glow = 0.8, aura = [Color("8fd8ff"), 0.55]},
	# bosses
	"tiger": {saber = true, blade_scale = 1.3, scale = 1.3, aura = [Color("ffb040"), 0.35]},
	"banditking": {saber = true, blade_scale = 1.4, scale = 1.35, aura = [Color("ffb040"), 0.4]},
	"demonlord": {scale = 1.4, glow = 2.2, aura = [Color("ff2a3a"), 0.6]},
	"riverpatriarch": {saber = true, blade_scale = 1.4, scale = 1.35, aura = [Color("c01830"), 0.6]},
	"fangelder": {sword = true, blade_scale = 1.3, scale = 1.4, aura = [Color("e0c060"), 0.5]},
	"master": {sword = true, scale = 1.15, aura = [Color("7fa0ff"), 0.45]},
	"ember": {saber = true, blade_scale = 1.5, scale = 1.45, glow = 2.6, aura = [Color("ff6a1a"), 0.6]},
	"frost": {saber = true, blade_scale = 1.5, scale = 1.45, glow = 1.6, aura = [Color("8fd8ff"), 0.6]},
	"boss": {saber = true, blade_scale = 1.45, scale = 1.4, aura = [Color("ff3a1a"), 0.6]},
	# guards
	"guard": {saber = true},
	"enforcer": {sword = true, aura = [Color("9fe0ff"), 0.2]},
	"wallguard": {},
	"captain": {saber = true},
	# the Azure Cloud Sect
	"elder": {}, "archivist": {}, "smith": {}, "veiled": {}, "alchemist": {female = true}, "herbmaster": {female = true}, "keeper": {female = true},
	"gate": {sword = true}, "disciple_m": {sword = true}, "disciple_f": {female = true, sword = true},
	# the three paths
	"righteous_master": {sword = true}, "demonic_master": {female = true, sword = true}, "beast_master": {},
	"righteous_m": {sword = true}, "righteous_f": {female = true, sword = true},
	"demonic_m": {saber = true}, "demonic_f": {female = true, saber = true}, "beast_m": {}, "beast_f": {female = true},
	# villages and the market
	"merchant": {}, "gambler": {},
	"farmer_m": {}, "farmer_f": {female = true}, "old_m": {}, "old_f": {female = true}, "worker_m": {}, "town_m": {}, "town_f": {female = true},
}
## Plant dyes: undyed first, then indigo, walnut, madder, iron grey, moss, weld.
const DYES := [Color.WHITE, Color("5a7496"), Color("8a6a4c"), Color("9a5646"), Color("77787c"), Color("6f7f56"), Color("b0935a")]

## The look Rig.setup() takes. `n` settles which face and which dye, `more` adds or overrides (a weapon in hand, a size).
static func look(id: String, n := 0, more := {}) -> Dictionary:
	var w: Dictionary = WHO[id]; var models: Array = w.get("models", [id])
	var l := {cast = id, mh = "nc_" + String(models[posmod(n, models.size())])}
	for k: String in w: if k != "models": l[k] = w[k]
	for k: String in more: l[k] = more[k]
	return l

## Someone from the villages, in clothes of their own colour. What people call themselves says how they look.
const TRADES := {"Kiln-keeper": ["worker_m", "old_m"], "Root-warden": ["old_m"], "Mushroom-seller": ["farmer_f", "old_f"], "Vow-keeper": ["town_f"], "Bath-keeper": ["town_f", "town_m"], "Tub-binder": ["worker_m"], "Sawyer": ["worker_m"], "Hunter": ["farmer_m"], "Carver": ["old_m", "worker_m"],
	"Farmer": ["farmer_m", "farmer_f"], "Old": ["old_m"], "Ferryman": ["worker_m"], "Weaver": ["town_f", "farmer_f"], "Herb-picker": ["farmer_f", "farmer_m"], "Woodcutter": ["worker_m", "farmer_m"],
	"Widow": ["old_f", "farmer_f"], "Potter": ["worker_m", "farmer_m"], "Fisher": ["farmer_m", "worker_m"], "Shepherd": ["farmer_m", "old_m"], "Brother": ["farmer_m", "worker_m"], "Granny": ["old_f"], "Carter": ["worker_m"],
	"Innkeeper": ["town_m", "town_f"], "Lantern-maker": ["town_m", "old_m"], "Singer": ["town_f"], "Porter": ["worker_m"], "Tea-seller": ["town_f", "town_m"], "Silk-dealer": ["town_m", "town_f"], "Dice-player": ["town_m", "worker_m"], "Traveller": ["town_m", "town_f", "farmer_m"]}
static func villager(trade: String, rng: RandomNumberGenerator) -> Dictionary:
	var of: Array = TRADES[trade]; var d := rng.randi() % DYES.size()
	return look(of[rng.randi() % of.size()], 0, {dye = DYES[d], dyed = 0.0 if d == 0 else rng.randf_range(0.55, 0.8)})
