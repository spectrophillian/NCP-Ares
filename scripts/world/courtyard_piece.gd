extends Node3D
## Surface names are the contract with tools/blender/courtyard.py.
## Keep the Blender colours in the editor and use the world's shared materials in play.
@export var garden_soil := false

func _ready() -> void:
	for part: MeshInstance3D in $Model.find_children("*", "MeshInstance3D", true, false):
		# Retain the narrow lattice and thin rails at normal viewing distances.
		part.lod_bias = 8.0
		for i in part.mesh.get_surface_count():
			var slot := part.mesh.surface_get_material(i).resource_name
			if garden_soil and slot == "stone":
				slot = "soil"
			part.set_surface_override_material(i, _surface(slot))

static func _surface(slot: String) -> Material:
	match slot:
		"timber": return Mats.dark_wood()
		"lacquer": return Mats.lacquer()
		"trim": return Mats.pbr("wood_floor_worn", 1.75, Color("487774"))
		"tile": return Mats.pbr("grey_roof_tiles", 2.2, Color("424c50"))
		"plaster": return Mats.plaster()
		"stone": return Mats.court_floor()
		"rock": return Mats.wall_stone()
		"silk": return Mats.cloth(Color("68322a"))
		"cushion": return Mats.cloth(Color("835738"))
		"gold": return Mats.pbr("monastery_stone_floor", .65, Color("b4955c"))
		"bronze": return Mats.pbr("monastery_stone_floor", .85, Color("795d39"))
		"iron": return Mats.plain(Color("353336"), 0.62, 0.35)
		"steel": return Mats.plain(Color("8c9895"), 0.58, 0.28)
		"ash": return Mats.plain(Color("7e7462"))
		"bark": return Mats.pbr("wood_floor_worn", 1.5, Color("6c5a45"))
		"lattice": return Mats.cloth(Color("917955"))
		"soil": return Mats.pbr("leafy_grass", 5.2, Color("9a895e"))
		"wick": return Mats.glow(Color("ffd08a"), 1.65, 1.0, false)
		"paper": return Mats.glow(Color("e35432"), .95, 1.0, false)
	push_error("Unknown courtyard material " + slot)
	return null
