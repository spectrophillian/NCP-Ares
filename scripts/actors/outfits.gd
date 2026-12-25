class_name Outfits
extends RefCounted
## Each path wears its own cut (tools/makehuman/build_chars.py OUTFIT hero_<m|f>_<path>) and colours; the
## leaning picks the accents. The travelling sets pick up the realm colour in their edging.
const PATH_LOOK := {
	righteous = {robe = Color("eef0ec"), trim = Color("254479"), inner = Color("f7f5ef"),
		sash = Color("20263a"), pants = Color("bfc6d7"), thread = Color("d8e6ee")},
	demonic = {robe = Color("241921"), trim = Color("8e1622"), inner = Color("522436"),
		sash = Color("19141b"), pants = Color("17151e"), thread = Color("c8402e")},
	beast = {robe = Color("895834"), trim = Color("382927"), inner = Color("c9b48e"),
		pants = Color("463832"), wrap = Color("b3a383"), thread = Color("b08a4a")},
}
const SUB_LOOK := {
	radiant = {trim = Color("b8892a"), thread = Color("f6d98a")},
	steadfast = {trim = Color("24406e"), thread = Color("aac6ea")},
	ruthless = {trim = Color("b3141f"), thread = Color("ff6a3a")},
	abyssal = {robe = Color("171222"), trim = Color("704798"), thread = Color("a77ae6")},
	feral = {wrap = Color("8e8b84"), trim = Color("2b2b2d")},
	primal = {wrap = Color("b47a38"), trim = Color("5a2a14"), thread = Color("e0a050")},
}

## Heroes without a path wear the one-piece Meshy models (set to "" to go back to hero_m / hero_f).
const MALE_DEFAULT := "mc_fighter"
const FEMALE_DEFAULT := "mc_fighter_f"
## Heroes on a path wear theirs too: mc_<path> / mc_<path>_f (false goes back to hero_m_<path> / hero_f_<path>).
const PATH_MODELS := true

static func hero_id(female: bool, path: String) -> String:
	var own := FEMALE_DEFAULT if female else MALE_DEFAULT
	if path == "" and own != "" and ResourceLoader.exists("res://assets/chars/mh/%s.gltf" % own): return own
	var one := "mc_" + path + ("_f" if female else "")
	if PATH_MODELS and path != "" and ResourceLoader.exists("res://assets/chars/mh/%s.gltf" % one): return one
	var base := "hero_f" if female else "hero_m"
	var id := base + ("_" + path if path != "" else "")
	return id if ResourceLoader.exists("res://assets/chars/mh/%s.gltf" % id) else base

## The player and the model viewer share the same palette.
static func hero_look(female: bool, path: String, sub: String, realm: Dictionary) -> Dictionary:
	var look := {mh = hero_id(female, path), path = path, female = female, hair = Color("191c29")}
	if PATH_LOOK.has(path):
		look.merge(PATH_LOOK[path])
	elif female:
		look.merge({robe = Color("f2eee4"), trim = Color("164867").lerp(realm.trim, 0.32),
			inner = Color("e6ddc8"), sash = Color("202333"), thread = Color("ae945e"),
			pants = Color("323749")})
	else:
		look.merge({robe = Color("292b39"), trim = Color("b6374d").lerp(realm.trim, 0.22),
			inner = Color("f3ece0"), sash = Color("141620"), thread = Color("967749"),
			pants = Color("c8c6c3")})
	look.merge(SUB_LOOK.get(sub, {}), true)
	return look
