extends Node
## Prints the qi and body realm ladders with their requirements: godot --path . -- run=realm_list
func _ready() -> void:
	for r in 18:
		print("Q|%d|%s|%s|%s|%s" % [r + 1, G.realm_data(r).n, G.realm_data(r).z, G.fmt(G.qi_floor(r * 9)), G.fmt(G.qi_req(r * 9 + 8))])
	for r in 18:
		print("B|%d|%s|%s|%s" % [r + 1, G.body_data(r).n, G.fmt(G.body_floor(r * 9)), G.fmt(G.body_req(r * 9 + 8))])
	print("N|%d|%d" % [G.NREALMS, G.LAST + 1])
	get_tree().quit()
