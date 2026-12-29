extends SceneTree
## godot --headless -s tools/seal_sheet.gd [-- righteous|demonic|beast]
## Writes shots/seals.png or shots/seals_<path>.png, and shots/rings*.png: the 24 outer rings laid out straight, qi left and body right.
func _init():
	await process_frame
	var seal = load("res://scripts/fx/taiji.gd")
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else ""
	if path != "" and path not in seal.Art.COLORS:
		push_error("Unknown cultivation path")
		quit(1)
		return
	var kinds := []
	for L in seal.QI + seal.BODY: kinds.append(L[0])
	var n: int = seal.Art.SIZE; var cols := 5
	var sheet := Image.create(n * cols, n * ceili(kinds.size() / float(cols)), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("15171a"))
	for i in kinds.size():
		var img := (seal.tex(kinds[i], path) as ImageTexture).get_image(); img.clear_mipmaps(); img.convert(Image.FORMAT_RGBA8)
		var tint := Color.WHITE if path != "" else (Color("8ff0d2") if i < seal.QI.size() else Color("ffb070"))
		for y in n:
			for x in n:
				var c := img.get_pixel(x, y)
				if c.a > 0.0: sheet.set_pixel((i % cols) * n + x, (i / cols) * n + y, Color("15171a").lerp(Color(c.r * tint.r, c.g * tint.g, c.b * tint.b), c.a))
	DirAccess.make_dir_recursive_absolute("res://shots")
	var suffix := "_" + path if path != "" else ""
	if sheet.save_png("res://shots/seals%s.png" % suffix) != OK:
		quit(1)
		return
	print("seals: ", kinds); var Crown = load("res://scripts/fx/seal_crown.gd"); const TALL := 60
	var rings := Image.create(1840, 24 * (TALL + 6), false, Image.FORMAT_RGBA8); rings.fill(Color("15171a"))
	for side in 2:
		var kind := "body" if side else "qi"
		for o in 24:
			var tile: Array = Crown.Art.tile(Crown._rows(kind, path, o), o, path, Crown.TILE); var img: Image = tile[0]; img.convert(Image.FORMAT_RGBA8); var w := int(tile[1] * TALL / 100.0); img.resize(maxi(w, 4), TALL, Image.INTERPOLATE_LANCZOS); var x := 0
			while x < 900: rings.blend_rect(img, Rect2i(0, 0, mini(img.get_width(), 900 - x), TALL), Vector2i(side * 930 + x, o * (TALL + 6))); x += img.get_width()
	rings.save_png("res://shots/rings%s.png" % suffix)
	quit()
