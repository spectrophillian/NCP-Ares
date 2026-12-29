extends "res://scripts/fx/seal_art.gd"
## Each path paints the same rotating slots with its own emblems and borders.
## The first ten slots are qi, the others are body. Keep both inks in the
## texture so a single spinning plane can carry highlights and dark cutouts.

const BLUE := Color("338aff")
const SKY := Color("72ceff")
const GOLD := Color("ffca48")
const NAVY := Color("081e52")
const RED := Color("fa192f")
const SCARLET := Color("ff5245")
const BLOOD := Color("9c001e")
const BLACK := Color("09040c")
const YELLOW := Color("ffe315")
const LIGHT := Color("fff585")
const AMBER := Color("e6a10a")
const UMBER := Color("301802")
const COLORS := {
	righteous = [GOLD, BLUE, SKY, GOLD, BLUE],
	demonic = [RED, BLOOD, RED, SCARLET, BLOOD],
	beast = [YELLOW, LIGHT, AMBER, YELLOW, LIGHT],
}

static func draw_path(kind: String, path: String) -> Image:
	var art := ""
	match path:
		"righteous": art = _righteous(kind)
		"demonic": art = _demonic(kind)
		"beast": art = _beast(kind)
	if art.is_empty(): push_error("Missing seal %s/%s" % [path, kind])
	return _rasterize(path + "/" + kind, art)

static func _paint(mark: String, ink: Color) -> String:
	return ('<g fill="white">' + mark + '</g>').replace("white", "#" + ink.to_html(false))

static func _band(n: int, shape: String, ink: Color, detail: String, accent: Color) -> String:
	return _repeat(n, _paint(shape, ink) + _paint(detail, accent))

# Leave a wash of colour inside the fine outlines of the wider ornaments.
static func _etch(path: String) -> String:
	return '<path d="%s" fill-opacity="0.35" stroke="white" stroke-width="1.5" stroke-linejoin="round"/>' % path

static func _disc(r: float, ink: Color) -> String:
	return _paint(_dot(0, 0, r), ink)

# Righteous qi: 正, upright conduct, at the heart of a golden lotus.
static func _virtue() -> String:
	var petal := _fill("M0 -54 C-33 -67 -29 -93 0 -120 C29 -93 33 -67 0 -54Z")
	var vein := _stroke("M0 -64 Q-19 -78 0 -109 Q19 -78 0 -64Z", 3)
	vein += _fill("M0 -76 Q-9 -83 0 -99 Q9 -83 0 -76")
	var back := _fill("M0 -59 Q-18 -89 0 -108 Q18 -89 0 -59")
	var flower := _disc(111, NAVY) + _rotate(22.5, _band(8, back, BLUE, _dot(0,-95,4), SKY))
	flower += _band(8, petal, BLUE, vein, GOLD) + _paint(_rim(124, 3), GOLD)
	flower += _disc(57, NAVY) + _paint(_rim(56, 4), SKY)
	var zheng := _fill("M-34 -33 L22 -37 36 -29 7 -26 6 -5 26 -9 33 0 6 4 5 26 33 23 43 33 -38 37 -45 28 -25 28 -26 -9 -15 -3 -15 28 -5 27 -6 -25 -28 -23 Z")
	return flower + _paint(zheng, GOLD)

# Righteous body: an upright jian between two protective cloud scrolls.
static func _justice() -> String:
	var border := _stroke("M-45 -109 H45 L109 -45 V45 L45 109 H-45 L-109 45 V-45Z", 6)
	var ward := _disc(117, NAVY) + _paint(border + _rim(124, 3), BLUE)
	ward += _repeat(8, _paint(_fill("M0 -120 L17 -110 0 -102 -17 -110Z"), GOLD))
	var cloud := _fill("M19 11 Q47 13 59 -10 Q62 -18 50 -17 Q42 -9 48 -5 C27 -7 33 -34 55 -32 Q74 -32 74 -11 Q80 -21 96 -20 Q78 -11 73 4 Q61 28 28 22 Z")
	cloud += _fill("M23 -12 Q13 -52 63 -66 Q31 -51 23 -12 M34 53 Q69 37 81 10 Q79 48 34 68Z")
	ward += _paint(_mirror(cloud), BLUE)
	ward += _paint(_mirror(_stroke("M24 33 Q69 39 85 -5", 3) + _dot(54,-44,5)), SKY)
	var jian := _fill("M0 -97 L14 -58 10 20 44 14 53 24 11 34 6 34 6 70 14 80 0 96 -14 80 -6 70 -6 34 -11 34 -53 24 -44 14 -10 20 -14 -58 Z")
	return ward + _paint(jian, GOLD) + _paint(_fill("M0 -78 L4 -54 0 17 -4 -54Z") + _dot(0,80,5), NAVY)

static func _righteous(kind: String) -> String:
	match kind:
		"taiji": return _virtue()
		"ruyi": # Paired clouds and pearls
			var scroll := _fill("M0 -93 C-42 -94 -39 -119 -18 -116 Q-7 -114 -14 -104 Q-20 -101 -22 -109 Q-31 -103 0 -98Z")
			return _band(8, _mirror(scroll), BLUE, _fill("M0 -125 L9 -114 0 -102 -9 -114Z"), GOLD)
		"bagua": # Balanced feather fans
			var feather := _etch("M5 -95 Q18 -119 44 -115 L28 -107 35 -108 24 -102 31 -103 19 -98 Z")
			return _band(8, _mirror(feather), GOLD, _fill("M0 -124 L6 -111 0 -94 -6 -111Z"), SKY)
		"lotus":
			var bud := _stroke("M0 -104 Q-17 -113 0 -123 Q17 -113 0 -104 Z", 3)
			return _band(12, bud, SKY, _mirror(_fill("M7 -105 Q14 -116 25 -119 Q22 -107 7 -105")), BLUE)
		"dipper": # A pearl set beneath a temple roof
			return _band(8, _mirror(_etch("M0 -123 Q23 -111 41 -117 L33 -108 0 -116Z")), GOLD, _dot(0,-110,4), BLUE)
		"wuxing":
			var jade := _stroke("M0 -106 L11 -115 0 -124 -11 -115Z", 2.8)
			return _band(10, jade, GOLD, _mirror(_fill("M14 -119 L31 -114 28 -108 13 -111 18 -114Z")), BLUE)
		"moon":
			return _band(12, _fill("M-22 -110 Q0 -135 22 -110 Q0 -120 -22 -110"), SKY, _dot(0,-111,3), GOLD)
		"crane":
			var wing := _mirror(_etch("M0 -109 Q16 -125 45 -113 L27 -113 38 -110 19 -110 30 -107 Z"))
			return _band(6, wing, GOLD, _fill("M0 -124 L5 -116 0 -109 -5 -116Z"), BLUE)
		"mist":
			return _band(16, _stroke("M-18 -115 Q-9 -127 0 -115 T18 -115", 3), BLUE, _dot(-9,-113,2.7), SKY)
		"bloom":
			var crown := _mirror(_etch("M2 -110 L12 -123 16 -116 26 -119 Q21 -108 2 -110"))
			return _band(12, crown, GOLD, _fill("M0 -126 L6 -119 0 -112 -6 -119Z"), SKY)
		"wu": return _justice()
		"thunder": # Linked gold guard plates
			var plate := _etch("M-21 -116 L0 -123 21 -116 17 -100 0 -94 -17 -100Z")
			return _band(16, plate, GOLD, _stroke("M-13 -110 L0 -115 13 -110 0 -102Z", 4), NAVY)
		"mountain":
			var pass_wall := _stroke("M-34 -99 L-34 -106 -16 -110 -16 -119 16 -119 16 -110 34 -106 34 -99", 5)
			return _band(8, pass_wall, BLUE, _fill("M-9 -110 H9 V-97 L0 -93 -9 -97Z"), GOLD)
		"guardian":
			return _band(12, _mirror(_etch("M1 -105 L10 -122 27 -120 14 -116 25 -112Z")), SKY, _dot(0,-119,4), GOLD)
		"scales":
			return _band(20, _etch("M-15 -117 H15 L0 -105Z"), BLUE, _dot(0,-114,2.5), SKY)
		"jian": # Sword forms, point to pommel
			var edge := _fill("M-26 -115 H19 L41 -109 -26 -110Z")
			return _band(8, edge, SKY, _fill("M-41 -109 L-25 -114 -26 -119 -20 -120 -20 -106 -25 -106 -25 -110 -39 -105Z"), GOLD)
		"knot":
			return _band(12, _stroke("M-24 -111 L-10 -119 10 -110 24 -118 M-24 -118 L-10 -110 10 -119 24 -111", 3), BLUE, _dot(0,-115,3.5), GOLD)
		"flame":
			return _band(16, _mirror(_fill("M4 -109 Q8 -121 21 -122 L14 -112Z")), GOLD, _dot(0,-119,4), BLUE)
		"battlement":
			return _band(16, _stroke("M-18 -111 V-118 H-7 V-123 H7 V-118 H18 V-111", 3), SKY, _fill("M-5 -116 H5 V-110 H-5Z"), BLUE)
		"crest":
			var point := _etch("M0 -126 L10 -115 25 -115 17 -110 H-17 L-25 -115 -10 -115Z")
			return _band(12, point, GOLD, _fill("M0 -122 L5 -115 0 -111 -5 -115Z"), NAVY)
	return ""

# Demonic qi: five hungry currents feed a single blood pearl.
static func _vortex() -> String:
	var claw := _fill("M-71 -88 Q-28 -99 14 -75 L0 -87 Q59 -70 60 -27 C58 8 25 22 13 27 Q56 -21 16 -45 L29 -27 Q-13 -76 -71 -88Z")
	var vein := _fill("M-47 -81 Q-13 -83 16 -61 Q-18 -76 -47 -81 M41 -48 Q63 -20 36 7 Q51 -21 41 -48")
	var vortex := _disc(111, BLACK) + _band(5, claw, RED, vein, BLACK)
	vortex += _band(5, _fill("M-62 -107 Q-15 -131 36 -110 L8 -109 18 -101 Q-23 -116 -62 -107Z"), BLOOD, _dot(-6,-114,5), SCARLET)
	vortex += _disc(32, BLACK) + _paint(_rim(29, 3), RED) + _disc(22, BLOOD)
	vortex += _paint(_dot(-3, -3, 18), RED) + _paint(_dot(-9, -10, 6), SCARLET)
	return vortex + _paint(_rim(125, 2), RED)

# Demonic body: the insatiable jaws of a bronze taotie.
static func _maw() -> String:
	var face := _disc(115, BLACK) + _paint(_rim(117, 5), BLOOD)
	var horn := _fill("M5 -57 Q45 -56 49 -104 Q86 -80 63 -48 L91 -63 Q84 -31 40 -32 L52 -39 17 -29Z")
	horn += _fill("M13 -18 Q53 -50 97 -26 L71 -22 92 -10 54 -11 20 2Z M30 12 L84 -4 73 38 60 17 42 21Z")
	horn += _fill("M31 70 L54 49 63 58 22 95 5 71 14 55Z")
	var tooth := _fill("M27 21 L51 15 Q52 40 27 61 Q34 43 27 21 M8 29 L21 24 16 45Z")
	var mask := _paint(horn, RED) + _paint(tooth, SCARLET)
	mask += _paint(_fill("M22 4 L59 -8 48 7 28 11Z M28 -56 Q54 -61 56 -89 Q68 -65 28 -56"), SCARLET)
	mask += _paint(_fill("M36 -3 L43 -6 39 9Z"), BLACK)
	face += _mirror(mask) + _paint(_fill("M0 -92 L20 -72 0 -49 -20 -72Z M0 -38 L16 11 0 23 -16 11Z M0 82 L13 97 0 112 -13 97Z"), RED)
	return face + _paint(_repeat(8, _fill("M-23 -121 L0 -127 23 -121 0 -116Z")), RED)

static func _demonic(kind: String) -> String:
	match kind:
		"taiji": return _vortex()
		"ruyi": # Siphons curve inward
			var hook := _fill("M-44 -108 Q-9 -131 22 -115 Q37 -103 6 -92 Q18 -107 -2 -106 L-19 -102 -9 -112Z")
			return _band(8, hook, BLACK, _fill("M-38 -109 Q14 -129 20 -110 Q22 -104 12 -99 Q17 -116 -38 -109"), RED)
		"bagua": # Blood talismans
			var tag := _fill("M-14 -123 H14 V-95 L0 -102 -14 -95Z")
			var seal := _stroke("M-10 -115 H8 L6 -104 H1 M-2 -121 Q-1 -108 -10 -103", 3)
			return _band(12, tag, BLACK, seal + _fill("M18 -115 L28 -119 23 -101Z"), RED)
		"lotus":
			var lotus := _mirror(_etch("M2 -104 Q16 -110 15 -120 L26 -120 Q22 -104 2 -104"))
			return _band(12, lotus, BLOOD, _etch("M0 -126 Q-13 -115 0 -105 Q13 -115 0 -126Z"), RED)
		"dipper":
			return _band(10, _fill("M-30 -117 Q0 -106 30 -117 L0 -105Z"), BLACK, _dot(0,-118,6) + _dot(15,-116,3), RED)
		"wuxing": # Eclipses
			var moon := _fill("M7 -124 A10 10 0 1 0 7 -108 Q-8 -116 7 -124")
			return _band(10, _dot(0,-116,10) + _mirror(_fill("M9 -109 L31 -117 22 -110Z")), BLACK, moon, RED)
		"moon":
			return _band(16, _etch("M-20 -122 L8 -117 3 -122 19 -113 -10 -110 0 -115Z"), RED, _dot(-11,-115,3), BLACK)
		"crane":
			var spark := _fill("M-37 -115 Q-14 -119 8 -112 Q-2 -127 17 -120 L40 -110 Q15 -117 21 -106Z")
			return _band(8, spark, BLACK, _fill("M-28 -115 Q-13 -117 12 -110 L6 -117 29 -113 17 -107Z"), SCARLET)
		"mist":
			return _paint(_rim(117,9), BLACK) + _band(24, _fill("M-13 -120 L12 -122 4 -115 9 -110 -7 -115Z"), BLOOD, _dot(0,-118,2.5), RED)
		"bloom":
			var drain := _etch("M-24 -121 Q-6 -123 13 -113 L6 -125 25 -112 -6 -109 0 -115Z")
			return _band(12, drain, RED, _fill("M-17 -119 L0 -115 -8 -110Z"), BLACK)
		"wu": return _maw()
		"thunder": # Black iron fetters with red rivets
			var lock := _stroke("M-21 -114 L-12 -121 12 -121 21 -114 13 -98 -13 -98Z", 5)
			return _band(14, lock, BLACK, _fill("M-14 -111 H-6 L0 -118 6 -111 H14 V-106 H6 L0 -99 -6 -106 H-14Z"), RED)
		"mountain":
			var jaws := _etch("M-31 -116 L-13 -108 0 -123 13 -108 31 -116 16 -96 0 -102 -16 -96Z")
			return _band(10, jaws, RED, _fill("M-8 -111 L0 -116 8 -111 0 -94Z"), BLACK)
		"guardian":
			var eye := _fill("M-30 -119 L0 -124 30 -119 0 -103Z")
			return _band(10, eye, BLACK, _mirror(_fill("M4 -109 L21 -117 7 -118Z")) + _dot(0,-115,2.5), SCARLET)
		"scales":
			return _band(20, _etch("M-18 -120 L13 -124 0 -106Z"), BLOOD, _fill("M-7 -117 L13 -124 0 -110Z"), RED)
		"jian":
			return _band(12, _stroke("M-26 -115 H-12 L-5 -110 5 -120 12 -115 H26", 6), BLACK, _stroke("M-20 -115 H-12 L-5 -110 5 -120 12 -115 H20", 2.5), SCARLET)
		"knot":
			return _band(16, _etch("M-16 -120 L0 -125 16 -120 0 -107Z"), RED, _fill("M-9 -118 L0 -121 9 -118 0 -111Z"), BLACK)
		"flame":
			return _band(18, _mirror(_etch("M0 -109 Q14 -127 19 -119 L13 -116 17 -112Z")), RED, _dot(0,-120,4), BLACK)
		"battlement":
			return _paint(_rim(117, 11), BLACK) + _band(12, _stroke("M-24 -115 H-9 L-3 -122 4 -112 11 -117 H23", 3), RED, _dot(-27,-113,2), SCARLET)
		"crest":
			var fang := _mirror(_etch("M2 -110 L20 -124 14 -114 30 -119 23 -110Z"))
			return _band(12, fang, RED, _fill("M-6 -123 H6 L0 -111Z"), BLACK)
	return ""

# Beast qi: nine fox tails whirl out of a bright core.
static func _fox() -> String:
	var tail := _fill("M-12 -65 Q-32 -86 2 -104 Q16 -110 10 -126 C48 -109 4 -78 19 -67 L-1 -54Z")
	var tuft := _fill("M-14 -76 Q-10 -94 13 -104 Q18 -108 16 -116 Q28 -101 6 -89 L13 -90Z")
	var seal := _band(9, tail, YELLOW, tuft, AMBER) + _disc(68, UMBER) + _paint(_rim(67,3), LIGHT)
	var ear := _fill("M0 -23 L17 -28 44 -49 49 -6 38 3 57 7 28 24 11 41 0 51Z")
	var mark := _fill("M25 -25 L41 -42 41 -17Z M8 3 Q24 4 38 -10 Q31 17 11 13Z M14 23 L34 16 22 24Z")
	seal += _mirror(_paint(ear, YELLOW) + _paint(mark, UMBER) + _paint(_dot(23,7,3), LIGHT))
	seal += _paint(_fill("M0 39 L-9 29 9 29Z M0 -22 L8 -9 0 4 -8 -9Z"), UMBER)
	return seal + _paint(_dot(0,-44,11), YELLOW) + _paint(_dot(0,-44,6), LIGHT)

# Beast body: a tiger's 王 forehead, whiskers and bared fangs.
static func _tiger() -> String:
	var mask := _disc(110, UMBER)
	var fur := _fill("M0 -91 L37 -78 Q68 -109 83 -70 L73 -37 101 -15 75 -13 103 11 65 6 90 44 59 35 52 69 36 42 17 37 0 53Z")
	var stripes := _fill("M47 -67 Q77 -91 66 -45Z M28 -41 L59 -53 46 -30Z M8 -19 Q36 -20 65 -36 L46 -8 75 -5 39 5 16 1 Z M46 13 L80 23 55 26Z M22 11 L43 12 27 21Z")
	var eye := _fill("M15 -15 L46 -24 Q35 -5 21 -8Z")
	var whisker := _stroke("M19 30 L72 47 M24 37 L61 63", 3)
	mask += _mirror(_paint(fur, YELLOW) + _paint(stripes, UMBER) + _paint(eye + whisker, LIGHT) + _paint(_dot(29,-15,3), UMBER))
	var wang := _fill("M-32 -75 H32 L28 -67 H5 V-57 H23 L20 -50 H5 V-40 L33 -35 29 -28 0 -33 -29 -28 -33 -35 -5 -40 V-50 H-20 L-23 -57 H-5 V-67 H-28Z")
	mask += _paint(wang + _fill("M-19 6 Q0 0 19 6 L0 22Z M-36 37 Q0 14 36 37 L0 54Z"), UMBER)
	mask += _paint(_mirror(_fill("M14 37 L33 43 23 77Z M4 80 L14 63 18 86Z")), LIGHT)
	return mask + _band(12, _fill("M-27 -120 L-4 -113 0 -126 4 -113 27 -120 9 -107 -9 -107Z"), YELLOW, _dot(0,-114,2), UMBER)

static func _beast(kind: String) -> String:
	match kind:
		"taiji": return _fox()
		"ruyi": # Fox fire
			var wisp := _etch("M-27 -100 Q-17 -126 13 -116 L33 -118 Q24 -107 1 -105 L12 -98Z")
			return _band(10, wisp, YELLOW, _fill("M-16 -104 Q-8 -116 11 -113 L-4 -106Z"), LIGHT)
		"bagua": # Pouncing paws
			var toes := _mirror(_dot(6,-118,5) + _dot(17,-109,4))
			var paw := _fill("M0 -109 Q7 -109 13 -100 Q14 -92 0 -96 Q-14 -92 -13 -100 Q-7 -109 0 -109Z")
			return _band(10, paw + toes, YELLOW, _mirror(_fill("M23 -96 L31 -118 32 -105Z")), AMBER)
		"lotus":
			var tuft := _etch("M-20 -105 Q-14 -120 9 -124 L0 -115 20 -119 Q16 -105 -20 -105")
			return _band(16, tuft, AMBER, _fill("M-16 -107 Q-4 -117 10 -112Z"), YELLOW)
		"dipper":
			return _band(12, _etch("M-23 -116 Q-7 -131 8 -116 L20 -118 Q5 -102 -3 -113Z"), YELLOW, _dot(-13,-111,3), LIGHT)
		"wuxing":
			return _band(16, _stroke("M-18 -108 Q-16 -124 0 -120 T18 -112", 4), YELLOW, _dot(-7,-111,4), AMBER)
		"moon":
			return _band(10, _etch("M-25 -117 L-12 -122 0 -113 12 -122 25 -117 0 -108Z"), AMBER, _dot(0,-119,5), LIGHT)
		"crane": # Leaping spirit beasts
			var leap := _etch("M-46 -110 Q-28 -125 -15 -114 L5 -116 17 -120 16 -124 32 -114 21 -112 16 -107 5 -111 -13 -109 -30 -104 -23 -113Z")
			return _band(6, leap, YELLOW, _dot(23,-115,2), UMBER)
		"mist":
			return _band(12, _fill("M-24 -109 Q-9 -125 25 -119 Q-3 -115 -7 -108Z"), LIGHT, _dot(11,-112,3), YELLOW)
		"bloom":
			var plume := _etch("M-16 -109 Q-23 -120 11 -126 L5 -118 18 -119 Q11 -107 -16 -109")
			return _band(18, plume, YELLOW, _fill("M-11 -112 L7 -116 -1 -112Z"), UMBER)
		"wu": return _tiger()
		"thunder": # Three claw marks rip through each band
			var claws := _etch("M-35 -91 Q-29 -113 -14 -120 L-21 -114 -24 -95Z M-17 -92 Q-12 -117 6 -126 L-1 -115 -3 -97Z M3 -93 Q10 -112 24 -118 L15 -96Z")
			return _band(8, claws, YELLOW, _fill("M22 -97 L34 -114 30 -99Z"), AMBER)
		"mountain":
			var tooth := _etch("M-16 -121 L0 -125 16 -121 Q5 -99 0 -93 Q-5 -99 -16 -121Z")
			return _band(16, tooth, LIGHT, _fill("M-13 -119 L0 -123 13 -119 0 -114Z"), AMBER)
		"guardian":
			var brow := _mirror(_fill("M5 -106 Q24 -110 36 -118 Q33 -104 11 -103Z M10 -112 L18 -122 29 -121Z"))
			return _band(8, brow, YELLOW, _fill("M-6 -124 H6 L0 -107Z"), LIGHT)
		"scales":
			return _band(20, _etch("M-15 -121 L15 -121 Q4 -98 -15 -121"), AMBER, _fill("M-12 -120 L10 -120 -2 -113Z"), YELLOW)
		"jian":
			return _band(12, _etch("M-26 -115 L-15 -121 5 -108 -5 -118 4 -122 22 -111 12 -113 6 -105 -14 -114 -6 -104Z"), YELLOW, _dot(20,-118,3), LIGHT)
		"knot":
			return _band(16, _etch("M-18 -117 L16 -123 11 -109 -10 -107Z"), YELLOW, _fill("M-9 -113 L9 -119 0 -110Z"), UMBER)
		"flame":
			return _band(16, _mirror(_etch("M2 -110 L8 -123 20 -121Z")), AMBER, _fill("M0 -126 L5 -114 0 -109 -5 -114Z"), LIGHT)
		"battlement":
			return _band(20, _stroke("M-15 -120 L1 -112 15 -120", 5), YELLOW, _dot(0,-122,3), LIGHT)
		"crest":
			var mane := _mirror(_etch("M1 -110 Q6 -117 21 -123 L16 -115 34 -119 21 -111Z"))
			return _band(10, mane, YELLOW, _fill("M0 -126 L6 -118 0 -112 -6 -118Z"), LIGHT)
	return ""

const INKS := {righteous = ["#ffca48", "#338aff"], demonic = ["#fa192f", "#ff5245"], beast = ["#ffe315", "#e6a10a"]}

# ── strips: the outer rings (SealCrown) repeat a tile of ornament instead of one picture of the whole ring

## A ring's tile: [image, its width in hundredths of the ring's]. rows: [stamp, share] from the inner edge outwards.
static func tile(rows: Array, order: int, path: String, px: Vector2i) -> Array:
	var inks: Array = INKS.get(path, ["white", "white"]); var main: Array = rows.reduce(func(m, r): return r if m == null or r[1] > m[1] else m)
	var wide := 0.0; var y := 100.0; var art := ""   # as wide as one copy of the main emblem; y down from the outer edge
	lock.lock()
	_strip = true; _span = 0; _wide = 0.0; _stamp(main[0], path); wide = _wide * main[1] * 100.0 / 36.0
	for i in rows.size():
		var r: Array = rows[i]; var tall: float = r[1] * 100.0; y -= tall
		if r[0][0] == "+": art += _border(int(r[0].substr(1)), wide, y, tall, inks[(i + 1) % 2])
		elif r[0] == "=": art += _hexagrams(order, wide, y, tall, inks[0])
		else:
			_span = 0; _wide = 0.0; _stamp(r[0], path); var n := maxi(1, roundi(wide / (_wide * tall / 36.0))); var s := wide / n
			_span = n / 2 + 1; art += '<g transform="translate(%s %s) scale(%s %s)">%s</g>' % [(n / 2 + 0.5) * s, y + 128.0 * tall / 36.0, s / _wide, tall / 36.0, _stamp(r[0], path)]
		if i > 0: art += '<rect x="0" y="%s" width="%s" height="0.9" fill="%s" fill-opacity="0.7"/>' % [y + tall - 0.45, wide, inks[0]]
	_strip = false
	lock.unlock()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><g transform="scale(%s %s)" fill="white">%s</g></svg>' % [px.x, px.y, px.x, px.y, px.x / wide, px.y / 100.0, art]
	var img := Image.new()
	if img.load_svg_from_string(svg) != OK or img.get_size() != px: push_error("Cannot draw ring %d of %s" % [order, path]); img = Image.create(px.x, px.y, false, Image.FORMAT_RGBA8)
	return [img, wide]

static func _stamp(kind: String, path: String) -> String:
	match path:
		"righteous": return _righteous(kind)
		"demonic": return _demonic(kind)
		"beast": return _beast(kind)
	return _art(kind)

## Borders, eight kinds: a row of small signs t high from y on.
static func _border(kind: int, wide: float, y: float, t: float, ink: String) -> String:
	var n := maxi(2, roundi(wide / (t * [0.8, 1.0, 1.6, 1.5, 1.2, 1.3, 1.1, 1.0][kind]))); var s := wide / n; var out := ""
	for i in range(-1, n + 1):
		var x := (i + 0.5) * s; var m := y + t * 0.5; var h := t * 0.32; var q := s * 0.36
		match kind:
			0: out += '<circle cx="%s" cy="%s" r="%s"/>' % [x, m, t * 0.24]
			1: out += '<path d="M%s %s L%s %s L%s %sZ"/>' % [x - q, m + h, x, m - h, x + q, m + h]
			2: out += '<path d="M%s %s Q%s %s %s %s T%s %s" fill="none" stroke="%s" stroke-width="%s"/>' % [x - s * 0.5, m, x - s * 0.25, m - h * 1.8, x, m, x + s * 0.5, m, ink, t * 0.16]
			3: out += '<path d="M%s %s V%s H%s V%s H%s V%s" fill="none" stroke="%s" stroke-width="%s"/>' % [x - q, m + h, m - h, x + q, m + h * 0.6, x - q * 0.2, m, ink, t * 0.15]
			4: out += '<path d="M%s %s L%s %s L%s %s L%s %sZ"/>' % [x - q, m, x, m - h, x + q, m, x, m + h]
			5: out += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="%s"/><circle cx="%s" cy="%s" r="%s"/>' % [x - s * 0.5, m + h, x, m - h * 2.2, x + s * 0.5, m + h, ink, t * 0.15, x, m + h * 0.5, t * 0.12]
			6: out += '<path d="M%s %s H%s M%s %s V%s" stroke="%s" stroke-width="%s"/>' % [x - q, m, x + q, x, m - h, m + h, ink, t * 0.18]
			_: out += '<path d="M%s %s L%s %s L%s %s" fill="none" stroke="%s" stroke-width="%s"/>' % [x - q, m - h, x + q * 0.5, m, x - q, m + h, ink, t * 0.18]
	return '<g fill="%s">%s</g>' % [ink, out]

## Hexagrams of the Yijing, six lines whole or broken, others on every ring.
static func _hexagrams(order: int, wide: float, y: float, t: float, ink: String) -> String:
	var n := maxi(1, roundi(wide / (t * 1.25))); var s := wide / n; var w := s * 0.66; var out := ""
	for i in n:
		var sign_ := (order * 11 + i * 5) % 64; var x := i * s + (s - w) * 0.5
		for l in 6:
			var ly := y + t * (0.86 - l * 0.145)
			if sign_ & (1 << l): out += '<rect x="%s" y="%s" width="%s" height="%s"/>' % [x, ly, w, t * 0.075]
			else: out += '<rect x="%s" y="%s" width="%s" height="%s"/><rect x="%s" y="%s" width="%s" height="%s"/>' % [x, ly, w * 0.42, t * 0.075, x + w * 0.58, ly, w * 0.42, t * 0.075]
	return '<g fill="%s">%s</g>' % [ink, out]
