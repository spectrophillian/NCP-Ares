extends RefCounted
## The dao: "a fierce tiger". Five slow, heavy moves after the single-saber manuals (Cheng Zongyou, Jin Yiming, the Plum
## Blossom set): wrap the head and coil the brain (chan tou guo nao) into a chop, cut the waist, scoop up from the sea
## floor onto one leg, split the mountain with both hands, and the autumn wind that sweeps the leaves: a full turn whose
## end lays the back of the blade against the left shoulder, where the wrap begins again.
## Read by blade_forms.gd; centimetres and degrees, +Z ahead, +X to the left.
const BARE := false
const LOOP := 3.50
const TRAVEL := Vector3(-10, 0, 190)
const TURN := 360.0
const LEAD := Vector4(0.06, 0.035, 0.022, 0.03)
const GLIDE := 0.42
const RAISE := {right = Vector4(-26, 34, 16, -20), blade = Vector4(-12, 100, 0, 45)}
const GLIDE_OUT := 0.08
const RECOVER := 0.66
const SETTLE := 0.16
const OPEN := Vector2(0.2, 0.25)
const PALM := 48.0
const SWORD_FINGERS := false
const GAZE_DOWN := 0.03

const MOVES := [
	{anim = "Dao_Wrap", from = 0.00, hit = 0.47, to = 0.74, mul = 2.5, reach = 2.7, kb = 7.0, cone = 0.0},
	{anim = "Dao_Waist", from = 0.74, hit = 1.07, to = 1.30, mul = 2.2, reach = 2.8, kb = 6.0, cone = -0.1},
	{anim = "Dao_Scoop", from = 1.30, hit = 1.63, to = 1.91, mul = 2.3, reach = 2.8, kb = 6.0, cone = 0.1},
	{anim = "Dao_Split", from = 1.91, hit = 2.17, to = 2.50, mul = 3.4, reach = 3.0, kb = 11.0, cone = 0.2, heavy = true, dust = true},
	{anim = "Dao_Sweep", from = 2.50, hit = 3.23, to = 3.50, mul = 3.2, reach = 3.0, kb = 13.0, cone = -0.6, heavy = true, clear = Vector4(4, -4, 28, 0)},
]
const GUARD := {hip = Vector3(1, 88, 0), torso = Vector4(12, 5, 5, 0), right = Vector4(-18, -18, 37, 0), blade = Vector4(-9, 47, 5, 50), left = Vector3(-8, -9, 36),
	foot = [Vector3(-19, 0, 22), Vector3(23, 0, -24)], toe = [-5.0, 50.0]}
# when the left palm rides on the right wrist: from, to, how long it takes to come and go
const HOLD := [[0.48, 0.88, 0.12], [1.64, 2.54, 0.14]]

const KEYS := [
	[0.00, 0.0, Vector3(-4, 84, 0), Vector4(28, 66, 2, -4), Vector4(38, 8, 12, 10), Vector4(150, 4, -136, 48), Vector3(30, -8, 30)],
	[0.11, 0.0, Vector3(-3, 87, 5), Vector4(22, 50, 0, -4), Vector4(29, 41, -11, -9), Vector4(174, -58, 174, 22), Vector3(34, -12, 26)],
	[0.19, 0.0, Vector3(-3, 89, 9), Vector4(8, 18, -2, -2), Vector4(12, 48, -17, -48), Vector4(-178, -72, 157, 20), Vector3(36, -8, 26)],
	[0.28, 0.0, Vector3(-3, 88, 16), Vector4(-10, -24, -2, 3), Vector4(-18, 46, -8, -80), Vector4(-160, -56, 132, 24), Vector3(28, 2, 36)],
	[0.34, 0.0, Vector3(-2, 84, 26), Vector4(-8, -34, 4, 4), Vector4(-37, 34, 8, -76), Vector4(-118, 4, 126, 42), Vector3(22, 4, 42)],
	[0.40, 0.0, Vector3(0, 80, 34), Vector4(6, -14, 9, 2), Vector4(-26, 26, 36, -57), Vector4(-56, 38, 80, 52), Vector3(24, 0, 38)],
	[0.45, 0.0, Vector3(4, 76, 40), Vector4(20, 16, 14, 0), Vector4(-2, 6, 52, -35), Vector4(-2, 8, 41, 59), Vector3(28, -8, 28)],
	[0.52, 0.0, Vector3(7, 73, 46), Vector4(32, 38, 18, -3), Vector4(22, -18, 42, -7), Vector4(42, -22, 27, 62), Vector3(20, -20, 24)],
	[0.61, 0.0, Vector3(9, 68, 50), Vector4(36, 50, 20, -5), Vector4(35, -32, 14, 10), Vector4(86, -36, -6, 62), Vector3(8, -30, 22)],
	[0.74, 0.0, Vector3(9, 69, 51), Vector4(36, 54, 18, -5), Vector4(36, -29, 8, 10), Vector4(108, -28, -71, 62), Vector3(8, -28, 20)],
	[0.88, 0.0, Vector3(10, 72, 55), Vector4(30, 72, 12, -4), Vector4(37, -14, 12, 10), Vector4(132, -4, -86, 62), Vector3(16, -10, 30)],
	[0.98, 0.0, Vector3(14, 75, 62), Vector4(8, 42, 11, -2), Vector4(27, -8, 40, 10), Vector4(74, 2, -82, 62), Vector3(30, 0, 34)],
	[1.06, 0.0, Vector3(17, 75, 72), Vector4(-12, 0, 11, 2), Vector4(-8, -5, 53, 9), Vector4(0, 0, -79, 62), Vector3(42, 4, 18)],
	[1.12, 0.0, Vector3(18, 75, 77), Vector4(-24, -32, 10, 4), Vector4(-36, -5, 38, -3), Vector4(-54, 0, -69, 62), Vector3(46, 6, 2)],
	[1.20, 0.0, Vector3(19, 76, 82), Vector4(-32, -56, 8, 5), Vector4(-50, -6, 14, -31), Vector4(-98, 2, -21, 62), Vector3(46, 8, -6)],
	[1.32, 0.0, Vector3(20, 77, 86), Vector4(-32, -62, 8, 5), Vector4(-49, -12, -10, -43), Vector4(-138, -4, 15, 62), Vector3(42, 4, 10)],
	[1.44, 0.0, Vector3(22, 77, 92), Vector4(-22, -48, 12, 4), Vector4(-39, -28, -6, -91), Vector4(-162, -36, 15, 62), Vector3(32, 0, 34)],
	[1.53, 0.0, Vector3(24, 82, 101), Vector4(-8, -22, 13, 2), Vector4(-27, -36, 20, -110), Vector4(-100, -76, 73, 62), Vector3(24, -4, 42)],
	[1.58, 0.0, Vector3(25, 82, 106), Vector4(0, -6, 9, 0), Vector4(-14, -24, 45, -110), Vector4(-4, -34, 142, 62), Vector3(20, -4, 42)],
	[1.62, 0.0, Vector3(26, 85, 110), Vector4(4, 4, 4, 0), Vector4(-6, -4, 53, -108), Vector4(1, 8, 136, 62), Vector3(14, 6, 42)],
	[1.68, 0.0, Vector3(27, 89, 112), Vector4(6, 8, -2, -1), Vector4(0, 26, 45, -95), Vector4(4, 54, 115, 62), Vector3(-4, 30, 38)],
	[1.78, 0.0, Vector3(27, 93, 111), Vector4(4, 6, -8, -1), Vector4(8, 45, 20, -76), Vector4(6, 108, 69, 57), Vector3(-10, 44, 18)],
	[1.91, 0.0, Vector3(27, 94, 113), Vector4(2, 2, -10, 0), Vector4(10, 47, 6, -52), Vector4(4, 134, 17, 50), Vector3(-10, 46, 6)],
	[2.02, 0.0, Vector3(26, 91, 126), Vector4(2, 0, -8, 0), Vector4(8, 48, 2, -39), Vector4(2, 142, 6, 50), Vector3(-10, 46, 4)],
	[2.09, 0.0, Vector3(25, 83, 146), Vector4(4, 0, 2, 0), Vector4(8, 42, 26, -29), Vector4(0, 98, 6, 51), Vector3(-8, 40, 26)],
	[2.13, 0.0, Vector3(24, 74, 158), Vector4(2, -4, 14, 0), Vector4(9, 16, 43, -24), Vector4(0, 44, 6, 57), Vector3(-6, 16, 46)],
	[2.16, 0.0, Vector3(23, 67, 166), Vector4(0, -8, 22, 0), Vector4(10, -8, 46, -21), Vector4(0, 2, 10, 59), Vector3(-4, -6, 50)],
	[2.22, 0.0, Vector3(22, 62, 172), Vector4(-2, -12, 27, 0), Vector4(10, -28, 36, -20), Vector4(1, -28, 33, 62), Vector3(-2, -24, 44)],
	[2.32, 0.0, Vector3(22, 61, 173), Vector4(-2, -12, 28, 0), Vector4(10, -33, 32, -20), Vector4(0, -33, 32, 62), Vector3(-2, -30, 40)],
	[2.48, 4.0, Vector3(21, 64, 173), Vector4(6, 4, 23, 0), Vector4(2, -31, 37, -20), Vector4(-6, -28, 39, 62), Vector3(4, -22, 40)],
	[2.61, 40.0, Vector3(18, 67, 175), Vector4(20, 16, 17, -2), Vector4(-22, -28, 38, -20), Vector4(-36, -22, 56, 62), Vector3(26, -6, 34)],
	[2.77, 126.0, Vector3(12, 68, 181), Vector4(22, 16, 13, -3), Vector4(-34, -24, 28, -20), Vector4(-60, -14, 72, 62), Vector3(42, 4, 16)],
	[2.92, 224.0, Vector3(2, 69, 188), Vector4(22, 16, 11, -2), Vector4(-36, -19, 28, -20), Vector4(-64, -7, 71, 62), Vector3(44, 8, 6)],
	[3.06, 294.0, Vector3(-6, 71, 191), Vector4(22, 14, 10, 0), Vector4(-32, -14, 37, -20), Vector4(-48, -2, 63, 62), Vector3(44, 8, 2)],
	[3.16, 334.0, Vector3(-11, 74, 192), Vector4(24, 20, 9, 0), Vector4(-12, -8, 51, -20), Vector4(-10, 0, 63, 62), Vector3(43, 6, 0)],
	[3.23, 350.0, Vector3(-13, 76, 191), Vector4(28, 40, 8, -2), Vector4(18, -3, 47, -12), Vector4(36, 2, 55, 62), Vector3(40, 2, 8)],
	[3.30, 358.0, Vector3(-14, 78, 190), Vector4(30, 60, 6, -4), Vector4(37, 2, 27, 6), Vector4(88, 4, -5, 62), Vector3(34, -2, 22)],
	[3.40, 360.0, Vector3(-14, 81, 190), Vector4(30, 68, 4, -4), Vector4(40, 5, 14, 10), Vector4(128, 6, -93, 53), Vector3(30, -6, 30)],
]

const FEET := [
	[	# right
		[0.17, 0.44, Vector3(6, 0, 78), 8.0, 0.0, Vector3(-6, 10, 0)],         # into the chop
		[0.92, 1.12, Vector3(6, 0, 78), -34.0, 10.0, Vector3.ZERO],
		[1.42, 1.72, Vector3(14, 48, 130), 0.0, 36.0, Vector3(-4, 0, 0)],      # knee up, both hands overhead
		[1.97, 2.16, Vector3(18, 0, 206), 3.0, 0.0, Vector3(0, 6, 0)],         # and down with the whole weight
		[2.52, 2.85, Vector3(18, 0, 206), 150.0, 14.0, Vector3.ZERO],
		[2.87, 3.20, Vector3(-36, 0, 178), 340.0, 0.0, Vector3(2, 9, -26)],
	],
	[	# left
		[0.30, 0.53, Vector3(8, 0, -4), 54.0, 10.0, Vector3.ZERO],
		[0.76, 1.02, Vector3(30, 0, 114), -8.0, 0.0, Vector3(10, 8, 0)],       # through, into the waist cut
		[1.44, 1.68, Vector3(30, 0, 114), 20.0, 0.0, Vector3.ZERO],
		[2.05, 2.20, Vector3(30, 0, 114), 50.0, 14.0, Vector3.ZERO],
		[2.54, 2.85, Vector3(-2, 0, 198), 205.0, 8.0, Vector3(4, 9, -16)],     # behind the right
		[2.87, 3.20, Vector3(-2, 0, 198), 390.0, 0.0, Vector3.ZERO],
	],
]
