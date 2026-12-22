extends SceneTree
func _init():
	var c := Camera3D.new(); root.add_child(c)
	var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.position = Vector3(0,0,-3); root.add_child(m)
	var l := DirectionalLight3D.new(); root.add_child(l)
	for i in 10: await process_frame
	root.get_texture().get_image().save_png("/tmp/claude-1000/s/863719636620/scratchpad/shot_test.png")
	print("saved ", root.get_texture().get_image().get_size(), " ", RenderingServer.get_video_adapter_name())
	quit()
