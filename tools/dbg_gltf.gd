extends SceneTree
func _init():
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	var e := doc.append_from_file("res://assets/models/island_tree_02/island_tree_02_0.gltf", st)
	print("append err ", e)
	var n = doc.generate_scene(st)
	print("scene ", n)
	quit()
