extends SceneTree
## Every cultivation seal texture on one sheet: godot --headless -s tools/seal_sheet.gd  -> shots/seals.png
func _init():
	var kinds := []
	for L in Taiji.QI + Taiji.BODY: kinds.append(L[0])
	var n := Taiji.SIZE; var cols := 5
	var sheet := Image.create(n * cols, n * ceili(kinds.size() / float(cols)), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("15171a"))
	for i in kinds.size():
		var img := (Taiji.tex(kinds[i]) as ImageTexture).get_image(); img.clear_mipmaps(); img.convert(Image.FORMAT_RGBA8)
		var tint := Color("8ff0d2") if i < Taiji.QI.size() else Color("ffb070")
		for y in n:
			for x in n:
				var c := img.get_pixel(x, y)
				if c.a > 0.0: sheet.set_pixel((i % cols) * n + x, (i / cols) * n + y, Color("15171a").lerp(Color(c.r * tint.r, c.g * tint.g, c.b * tint.b), c.a))
	sheet.save_png("res://shots/seals.png")
	print("seals: ", kinds)
	quit()
