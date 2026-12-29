extends RefCounted
## Vector stamps for the cultivation discs. Coordinates are relative to the centre.
## Draw a motif at twelve o'clock, then turn copies around the disc. Leave the
## middle of each new band clear for the independently spinning earlier realms.
const SIZE := 512
const INK := "#10141a"

# For the outer rings (path_seals.gd, tile) a stamp is laid out straight instead of round. One thread draws at a time.
const MIDDLE := 110.0          # the middle of a band, in the units of the stamps
static var lock := Mutex.new()
static var _strip := false
static var _span := 0          # copies on either side of the middle one
static var _wide := 0.0        # how far apart they stand: read off the stamp

static func draw(kind: String) -> Image:
	return _rasterize(kind, _art(kind))

static func _rasterize(kind: String, art: String) -> Image:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="-128 -128 256 256">' % [SIZE, SIZE]
	svg += '<g fill="white">' + art + '</g></svg>'
	var img := Image.new()
	if img.load_svg_from_string(svg) != OK:
		push_error("Cannot rasterize seal: " + kind)
	return img

static func _fill(path: String) -> String:
	return '<path d="%s"/>' % path

static func _stroke(path: String, width: float) -> String:
	return '<path d="%s" fill="none" stroke="white" stroke-width="%s"/>' % [path, width]

static func _dot(x: float, y: float, r: float, color := "white") -> String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % [x, y, r, color]

static func _rim(r: float, width: float) -> String:
	if _strip: return '<rect x="-500" y="%s" width="1000" height="%s"/>' % [-r - width * 0.5, width]
	return '<circle r="%s" stroke="white" stroke-width="%s" fill="none"/>' % [r, width]

static func _rotate(degrees: float, stamp: String) -> String:
	return '<g transform="rotate(%s)">%s</g>' % [degrees, stamp]

static func _repeat(count: int, stamp: String, offset := 0.0) -> String:
	var band := ""
	if _strip:
		var step := TAU * MIDDLE / count
		if _wide == 0.0: _wide = step
		for j in range(-_span, _span + 1): band += '<g transform="translate(%s 0)">%s</g>' % [(offset / 360.0 * count + j) * step, stamp]
		return band
	for i in count:
		band += _rotate(offset + 360.0 * i / count, stamp)
	return band

static func _mirror(half: String) -> String:
	return half + '<g transform="scale(-1 1)">' + half + '</g>'

static func _art(kind: String) -> String:
	match kind:
		"taiji":
			var heart := _dot(0, 0, 92, INK) + _fill("M0 -92 A92 92 0 0 1 0 92 A46 46 0 0 0 0 0 A46 46 0 0 1 0 -92")
			heart += _dot(0, -46, 14, INK) + _dot(0, 46, 14)
			# Four trails of qi taper into the next pearl.
			var trail := _fill("M-66 -80 Q-39 -111 -9 -115 C6 -117 10 -99 -5 -99 Q-14 -99 -13 -108 Q-36 -103 -66 -80")
			trail += _dot(-5, -107, 3.5, INK) + _fill("M10 -116 Q45 -117 79 -83 Q43 -108 10 -116")
			return heart + _rim(92, 3) + _repeat(4, trail) + _rim(123, 4)
		"ruyi":
			var cloud := _stroke("M0 -94 C-6 -102 -24 -97 -24 -107 Q-24 -116 -13 -112 C-10 -128 10 -128 13 -112 Q24 -116 24 -107 C24 -97 6 -102 0 -94 Z", 3)
			cloud += _fill("M0 -102 Q-12 -115 0 -117 Q12 -115 0 -102")
			cloud += _mirror(_fill("M5 -95 Q29 -104 37 -96 Q25 -97 21 -94 Q14 -92 5 -95"))
			return _repeat(8, cloud) + _repeat(8, _dot(0, -110, 4), 22.5)
		"bagua":
			return _bagua()
		"lotus":
			var petal := _stroke("M0 -104 Q-18 -110 0 -124 Q18 -110 0 -104 Z", 2.4)
			petal += _fill("M0 -108 Q-5 -111 0 -118 Q5 -111 0 -108")
			petal += _mirror(_fill("M6 -104 Q12 -108 12 -116 L21 -117 Q17 -107 6 -104"))
			return _repeat(16, petal) + _repeat(16, _dot(0, -106, 2.5), 11.25)
		"dipper":
			var stars := [Vector2(-61, -96), Vector2(-40, -111), Vector2(-21, -112), Vector2(-5, -109),
				Vector2(9, -118), Vector2(32, -113), Vector2(27, -106)]
			var line := "M"
			var bowl := ""
			for star in stars:
				line += "%d %d " % [star.x, star.y]
				bowl += _dot(star.x, star.y, 3.6)
			bowl += _stroke(line + "%d %d" % [stars[3].x, stars[3].y], 1.8)
			bowl += _fill("M52 -105 L60 -103 67 -103 65 -99 71 -92 63 -94 56 -90 58 -98Z")
			return _repeat(4, bowl)
		"wuxing":
			return _wuxing()
		"moon":
			var moon := _fill("M4 -124 A8 8 0 1 0 4 -110 A7 8 0 0 1 4 -124")
			moon += _mirror(_fill("M12 -114 Q25 -115 37 -108 Q26 -111 12 -111"))
			return _repeat(8, moon) + _repeat(8, _dot(0, -114, 3), 22.5)
		"crane":
			# Extended neck, folded legs and two swept, split-feather wings.
			var crane := _fill("M-52 -101 L-18 -114 -43 -108 -12 -117 Q-4 -120 6 -116 Q19 -109 28 -112 Q32 -117 37 -112 L52 -104 35 -109 Q26 -105 6 -112 Q-5 -108 -17 -111 Z")
			crane += _fill("M8 -114 Q3 -127 -23 -122 L-12 -121 -20 -120 -6 -115 -26 -106 -14 -109 -17 -108 Q5 -108 8 -114")
			return _repeat(5, crane) + _repeat(5, _dot(0, -118, 3), 36)
		"mist":
			var mist := _fill("M-44 -106 Q-19 -123 1 -118 Q12 -116 18 -119 Q11 -112 0 -114 Q-16 -117 -44 -106")
			mist += _fill("M-12 -111 Q16 -113 38 -108 Q16 -108 8 -110 Q-3 -108 -12 -111")
			return _repeat(8, mist) + _rim(122, 2)
		"bloom":
			var bud := _fill("M0 -109 C-8 -112 -9 -116 0 -126 C9 -116 8 -112 0 -109")
			bud += _mirror(_stroke("M4 -110 Q12 -114 11 -121 Q17 -116 24 -116 Q19 -110 4 -110 Z", 2))
			return _repeat(12, bud) + _repeat(12, _dot(0, -114, 2.5), 15)
	return _body(kind)

static func _bagua() -> String:
	# Earlier Heaven, clockwise from Qian. The innermost bar is the first line.
	const TRIGRAMS := [7, 6, 2, 4, 0, 1, 5, 3]
	var band := _rim(124, 2.5)
	for i in 8:
		var bars := ""
		for line in 3:
			var bar := "h42" if TRIGRAMS[i] & (1 << line) else "h17 m8 0 h17"
			bars += _stroke("M-21 %s %s" % [-96 - 9 * line, bar], 5.5)
		band += _rotate(i * 45, bars)
	return band + _repeat(8, _fill("M0 -117 L5 -105 0 -93 -5 -105Z"), 22.5)

static func _wuxing() -> String:
	# Wood, fire, earth, metal and water in the generating cycle (木火土金水).
	const GLYPHS := [
		"M-7 0 H7 M0 -8 V8 M0 0 L-7 6 M0 0 L7 6",
		"M0 -8 Q1 4 -7 7 M0 -2 Q2 5 7 7 M-6 -5 L-4 0 M7 -5 L3 -1",
		"M0 -7 V6 M-6 -2 H6 M-8 6 H8",
		"M-8 -2 L0 -8 8 -2 M-4 -2 H4 M0 -2 V7 M-7 1 H7 M-6 3 L-4 5 M6 3 L4 5 M-8 7 H8",
		"M0 -8 V7 H-3 M-7 -2 H-3 Q-4 3 -8 6 M0 -4 Q2 2 7 6 M7 -5 L2 0",
	]
	var band := ""
	for i in 5:
		var stamp := _rim(10.8, 1.7) + _stroke(GLYPHS[i], 1.8)
		band += _rotate(72 * i, '<g transform="translate(0 -115)">' + stamp + '</g>')
	var flourish := _fill("M14 -113 Q34 -113 55 -104 Q46 -103 37 -107 Q32 -110 14 -113 M18 -108 Q42 -104 55 -96 Q30 -102 18 -108")
	return band + _repeat(5, _mirror(flourish)) + _repeat(5, _dot(0, -115, 3), 36)

static func _body(kind: String) -> String:
	match kind:
		"wu":
			# Brush strokes of 武 inside a clipped-corner stamp.
			var glyph := _fill("M-53 -47 L-14 -53 -9 -43 -45 -37 Z M-76 -21 L64 -33 75 -21 -65 -8 Z")
			glyph += _fill("M-42 -9 L-27 -12 -29 34 -41 39 Z M-66 6 L-54 9 -52 44 -64 48 Z M-33 10 L-9 4 -5 16 -34 21 Z M-78 45 L3 23 -4 35 -66 62 Z")
			glyph += _fill("M0 -73 L18 -67 C14 -19 29 24 61 46 L73 20 Q73 47 78 61 Q75 78 56 65 Q8 38 0 -73 M34 -64 Q58 -62 56 -39 L33 -54 Z")
			glyph = '<g transform="scale(0.9)">' + glyph + '</g>'
			var frame := _stroke("M-53 -86 H53 L86 -53 V53 L53 86 H-53 L-86 53 V-53 Z", 5)
			frame += _repeat(4, _fill("M-49 -96 L-28 -109 H-13 L-20 -101 H20 L13 -109 H28 L49 -96 Z M0 -114 L6 -109 0 -105 -6 -109Z"))
			frame += _repeat(4, _fill("M0 -115 L12 -108 0 -102 -12 -108Z"), 45)
			return _dot(0, 0, 117, INK) + glyph + frame + _rim(118, 3) + _rim(124, 3)
		"thunder":
			var fret := _stroke("M-20 -94 L-24 -116 H-4 V-103 H-14 V-109 M20 -116 L16 -94 H-4 M5 -95 V-108 H12", 4)
			return _repeat(16, fret) + _rim(124, 3)
		"mountain":
			var peak := _fill("M-38 -91 L-21 -111 -15 -105 0 -122 12 -109 20 -115 39 -92 20 -105 14 -101 1 -114 -2 -103 -6 -108 -18 -96 -22 -103 Z")
			peak += _fill("M-18 -93 L0 -104 20 -92 0 -97 Z")
			return _repeat(8, peak) + _repeat(8, _dot(0, -111, 3.5), 22.5)
		"guardian":
			return _guardian()
		"scales":
			var scale_stamp := _stroke("M-15 -114 L0 -106 15 -114 M-15 -120 L0 -112 15 -120", 2.5)
			return _repeat(24, scale_stamp) + _repeat(24, _fill("M-6 -121 L0 -116 6 -121Z"), 7.5) + _rim(123, 2)
		"jian":
			var sword := _fill("M-48 -105 L-31 -115 -26 -113 -29 -119 -23 -119 -23 -114 24 -114 48 -105 24 -108 -23 -110 -24 -105 -28 -105 -26 -110 -43 -102 Z")
			sword += _stroke("M-23 -107 L23 -106", 1.8)
			return _repeat(6, sword) + _repeat(6, _dot(0, -117, 3), 30)
		"knot":
			var knot := _stroke("M0 -124 L14 -114 0 -106 -14 -114 Z M-6 -114 H6", 2.7)
			knot += _mirror(_fill("M15 -119 L42 -110 22 -111 12 -116 Z M16 -112 L32 -108 19 -107 12 -109 Z"))
			return _repeat(8, knot) + _repeat(8, _dot(0, -114, 3), 22.5)
		"flame":
			var fire := _fill("M-18 -109 Q-9 -111 -11 -118 Q-7 -118 -6 -114 Q-4 -123 10 -126 Q3 -119 4 -114 L15 -119 Q12 -110 2 -109 L0 -115 Q-1 -109 -18 -109")
			return _repeat(16, fire) + _repeat(16, _dot(0, -113, 2), 11.25)
		"battlement":
			var gate := _stroke("M-23 -108 L-24 -113 H-11 V-121 H11 V-113 H24 L23 -108 M-4 -110 V-114 H4 V-110", 3)
			return _repeat(12, gate) + _rim(124, 2)
		"crest":
			var horn := _fill("M1 -111 L10 -122 20 -123 14 -116 38 -119 30 -112 11 -111 16 -114 Z")
			return _repeat(8, _mirror(horn) + _fill("M0 -126 L5 -120 0 -114 -5 -120Z")) + _repeat(8, _dot(0, -119, 3), 22.5)
	push_error("Unknown seal: " + kind)
	return ""

static func _guardian() -> String:
	# Paired eyes and horns of a bronze taotie mask.
	var brow := _fill("M3 -115 L22 -121 39 -117 21 -117 8 -111 Z M5 -110 L19 -113 31 -111 20 -105 12 -104 9 -101Z")
	brow += _dot(18, -109, 2.5, INK)
	var horn := _stroke("M30 -104 L49 -105 59 -97 69 -98 54 -106 42 -111 41 -101 31 -97", 3)
	var nose := _fill("M0 -126 L9 -119 3 -116 0 -103 -3 -116 -9 -119 Z")
	return _repeat(4, nose + _mirror(brow + horn)) + _repeat(4, _fill("M0 -124 L6 -113 0 -104 -6 -113 Z"), 45)
