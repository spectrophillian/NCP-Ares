class_name Outfits
extends RefCounted
## Each path wears its own cut (tools/makehuman/build_chars.py OUTFIT hero_<m|f>_<path>) and colours; the
## leaning picks the accents. The travelling sets pick up the realm colour in their edging.
const PATH_LOOK := {
	righteous = {robe = Color("eef0ec"), trim = Color("2c6f8a"), inner = Color("f7f5ef"), skirt = Color("e2eaee"), pants = Color("d9dcd4"),
		motif = 0.75, motif_col = Color("ffffff"), thread = Color("d8e6ee")},
	demonic = {robe = Color("1e1519"), trim = Color("8e1622"), inner = Color("2c0e14"), cape = Color("140e11"), pants = Color("171114"),
		leather = Color("2a1d1d"), motif = 0.5, motif_col = Color("43202a"), thread = Color("c8402e"), skirt = Color("2a1a1f")},
	beast = {robe = Color("7d4f2a"), trim = Color("3a2a1a"), inner = Color("c9b48e"), pants = Color("4a3a28"), leather = Color("4e3524"),
		fur = Color("4f3d2c"), wrap = Color("b3a383"), motif = 0.12, thread = Color("b08a4a")},
}
const SUB_LOOK := {
	radiant = {trim = Color("b8892a"), thread = Color("f6d98a")},
	steadfast = {trim = Color("24406e"), thread = Color("aac6ea")},
	ruthless = {trim = Color("b3141f"), thread = Color("ff6a3a")},
	abyssal = {robe = Color("171222"), trim = Color("4d2470"), thread = Color("a77ae6"), cape = Color("0f0c18"), motif_col = Color("2c1d44")},
	feral = {fur = Color("8e8b84"), trim = Color("2b2b2d"), leather = Color("3a3634")},
	primal = {fur = Color("b47a38"), trim = Color("5a2a14"), thread = Color("e0a050")},
}

static func hero_id(female: bool, path: String) -> String:
	var base := "hero_f" if female else "hero_m"
	var id := base + ("_" + path if path != "" else "")
	return id if ResourceLoader.exists("res://assets/chars/mh/%s.gltf" % id) else base

## The player and the model viewer share the same layered colours.
static func hero_look(female: bool, path: String, sub: String, realm: Dictionary) -> Dictionary:
	var look := {mh = hero_id(female, path), female = female, hair = Color("1c191a")}
	if PATH_LOOK.has(path):
		look.merge(PATH_LOOK[path])
	elif female:
		look.merge({robe = Color("d3c9b2"), trim = Color("244141").lerp(realm.trim, 0.32),
			inner = Color("e6ddc8"), skirt = Color("426761"), sash = Color("763d37"), thread = Color("ae945e"),
			motif_col = Color("aa9472"), motif = 0.7, pants = Color("343737")})
	else:
		look.merge({robe = Color("394854"), trim = Color("18232a").lerp(realm.trim, 0.22),
			inner = Color("c3baa3"), cape = Color("252932"), sash = Color("793831"), thread = Color("967749"),
			motif_col = Color("6c7776"), motif = 0.52, leather = Color("4d352b"), pants = Color("26252a")})
	look.merge(SUB_LOOK.get(sub, {}), true)
	return look
