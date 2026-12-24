extends Flora
## Same baked meshes, wind and autumn tint as the Azure Cloud Sect.
func _ready() -> void:
	super()
	tree("broad", Vector3(-8.6, 0, -.7), 1.28)
	tree("broad", Vector3(8.7, 0, -2.3), 1.46, Color("e0a83a"), .68)
	tree("pine", Vector3(-9.8, 0, -9.1), .74)
	tree("broad", Vector3(9.9, 0, 8.6), 1.06)
