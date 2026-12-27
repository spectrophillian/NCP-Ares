extends RefCounted
## Bare hands: Shaolin boxing. Eight postures that run into each other the way the old manuals order them, after
## "Shaolin Boxing Illustrated" (Jin Jiafu & Jin Yiming, 1931), the Mountain-Guarding Luohan set (Zhu Xiatian, 1930) and
## Long Zixiang's Northern Shaolin lists: bow stance thrust punch, horse stance thrust punch, kick from the chest, double
## pouring fists, cannon firing into the sky, elbow strike to the chest, sweep from the crouching stance, double palms.
## "As soon as you extend, bend. As soon as you absorb, shoot out": every blow snaps out, stands for a breath, and draws in.
## Read by blade_forms.gd; centimetres and degrees, +Z ahead, +X to the left.
const BARE := true
const LOOP := 3.60                      # seconds at playback speed 1
const TRAVEL := Vector3(0, 0, 217)      # ground covered in one round
const TURN := 360.0                    # the sweep goes once round to the left
const LEAD := Vector4(0.032, 0.016, 0.0, 0.0)      # hips and chest ahead of the fists
const GLIDE := 0.3
const GLIDE_OUT := 0.07
const RECOVER := 0.5
const SETTLE := 0.1
const OPEN := Vector2(0.14, 0.08)
const GAZE_DOWN := 0.0

# limb: what lands, for the burst of dust and qi
const MOVES := [
	{anim = "Fist_Thrust", from = 0.00, hit = 0.17, to = 0.30, mul = 1.1, reach = 2.1, kb = 2.0, cone = 0.25, limb = ["LeftHand"]},
	{anim = "Fist_Horse", from = 0.30, hit = 0.45, to = 0.60, mul = 1.25, reach = 2.2, kb = 2.5, cone = 0.25, limb = ["RightHand"]},
	{anim = "Fist_Kick", from = 0.60, hit = 0.85, to = 1.04, mul = 2.0, reach = 2.4, kb = 4.0, cone = 0.2, limb = ["LeftFoot"]},
	{anim = "Fist_Pour", from = 1.04, hit = 1.24, to = 1.42, mul = 1.9, reach = 2.1, kb = 2.5, cone = 0.2, limb = ["LeftHand", "RightHand"], clear_left = Vector3(12, 0, 10)},
	{anim = "Fist_Cannon", from = 1.42, hit = 1.62, to = 1.80, mul = 1.9, reach = 2.1, kb = 3.0, cone = 0.25, limb = ["LeftHand"]},
	{anim = "Fist_Elbow", from = 1.80, hit = 2.00, to = 2.18, mul = 2.0, reach = 2.2, kb = 4.0, cone = 0.2, limb = ["RightLowerArm"], clear_left = Vector3(10, 0, 12)},
	{anim = "Fist_Sweep", from = 2.18, hit = 2.80, to = 2.94, mul = 3.0, reach = 2.6, kb = 3.0, cone = -1.0, limb = ["RightFoot"], heavy = true, low = true},
	{anim = "Fist_Palms", from = 2.94, hit = 3.22, to = 3.60, mul = 3.5, reach = 2.5, kb = 11.0, cone = -0.1, limb = ["LeftHand", "RightHand"], heavy = true, dust = true, clear_left = Vector3(13, 0, 9)},
]

# The Big Dipper position the set opens and closes with: one hand leads, the other waits at its elbow.
const GUARD := {hip = Vector3(1, 82, -2), torso = Vector4(16, 14, 4, 0),
	right = Vector3(6, -5, 40), right_elbow = Vector3(-0.35, -1, 0), right_hand = Vector3(-8, 28, 0.9),
	left = Vector3(-16, -17, 25), left_elbow = Vector3(0.5, -1, -0.1), left_hand = Vector3(-10, 28, 0.9),
	foot = [Vector3(-13, 0, 24), Vector3(17, 0, -26)], toe = [-6.0, 48.0]}
const HOLD := []
# The flying kick that breaks out of an attack: the front leg straight at the chest, the other tucked beneath.
const FLYING := {hip = Vector3(0, 116, 0), torso = Vector4(-34, -22, -20, 6),
	right = Vector3(-14, -20, 24), right_elbow = Vector3(-0.8, -0.6, -0.2), right_hand = Vector3(-10, 0, 0),
	left = Vector3(24, -30, 22), left_elbow = Vector3(0.6, -0.4, -0.6), left_hand = Vector3(-10, 0, 0),
	foot = [Vector3(-12, 66, -8), Vector3(0, 128, 86)], toe = [-25.0, 0.0], heel = [48.0, -50.0]}

# time, facing, hips, torso (pelvis yaw, chest yaw, lean, tilt),
# right wrist from the shoulder, where its elbow points, its hand (palm turned up +, bent back, open), and the left the same
const KEYS := [
	[0.00, 0.0, Vector3(0, 78, 8), Vector4(10, 28, 6, 0), Vector3(4, -4, 42), Vector3(-0.4, -1, 0), Vector3(-30, 40, 1), Vector3(2, -32, -6), Vector3(0.2, -0.2, -1), Vector3(80, 0, 0)],
	[0.08, 0.0, Vector3(-1, 77, 16), Vector4(12, 34, 8, 0), Vector3(6, -2, 44), Vector3(-0.4, -1, 0), Vector3(-10, 30, 0.8), Vector3(4, -25, 14), Vector3(0.6, -0.5, -0.75), Vector3(65, 0, 0)],
	[0.17, 0.0, Vector3(-2, 75, 26), Vector4(-22, -40, 11, 0), Vector3(-5, -33, -8), Vector3(-0.2, -0.2, -1), Vector3(75, 0, 0), Vector3(-8, 2, 53), Vector3(0.3, -1, 0), Vector3(0, 0, 0)],
	[0.23, 0.0, Vector3(-2, 74, 28), Vector4(-25, -44, 11, 0), Vector3(-5, -33, -8), Vector3(-0.2, -0.2, -1), Vector3(80, 0, 0), Vector3(-8, 2, 53.5), Vector3(0.3, -1, 0), Vector3(-6, 0, 0)],
	[0.30, 0.0, Vector3(-1, 71, 26), Vector4(-6, -14, 6, 0), Vector3(-5, -32, -4), Vector3(-0.2, -0.3, -1), Vector3(70, 0, 0), Vector3(-6, -4, 44), Vector3(0.4, -1, 0), Vector3(-10, 0, 0)],
	[0.38, 0.0, Vector3(0, 66, 18), Vector4(38, 40, 3, 0), Vector3(0, -20, 22), Vector3(-0.2, -1, -0.4), Vector3(40, 0, 0), Vector3(4, -8, 28), Vector3(0.6, -0.6, -0.6), Vector3(-30, 0, 0)],
	[0.45, 0.0, Vector3(0, 63, 15), Vector4(72, 82, 0, 0), Vector3(2, 0, 54), Vector3(0, -1, 0), Vector3(0, 0, 0), Vector3(19, 0, 3), Vector3(0, -0.1, -1), Vector3(-45, 0, 0)],
	[0.53, 0.0, Vector3(0, 62, 16), Vector4(75, 87, 0, 0), Vector3(2, 0, 54), Vector3(0, -1, 0), Vector3(-6, 0, 0), Vector3(19, 0, 2), Vector3(0, -0.1, -1), Vector3(-45, 0, 0)],
	[0.62, 0.0, Vector3(-4, 72, 30), Vector4(52, 50, 0, 0), Vector3(16, 2, 36), Vector3(-0.4, -1, 0), Vector3(-20, 0, 0), Vector3(0, -10, 26), Vector3(0.7, -0.7, -0.3), Vector3(-30, 0, 0)],
	[0.72, 0.0, Vector3(-8, 87, 52), Vector4(6, 6, 4, 0), Vector3(18, 7, 30), Vector3(-0.8, -0.6, 0), Vector3(-20, 0, 0), Vector3(-11, -8, 33), Vector3(0.7, -0.8, 0), Vector3(-20, 0, 0)],
	[0.85, 0.0, Vector3(-9, 95, 69), Vector4(-22, 6, -13, 0), Vector3(-42, 22, 10), Vector3(-0.2, -1, -0.4), Vector3(0, 0, 0), Vector3(42, -7, -8), Vector3(0, -1, -0.4), Vector3(0, 0, 0)],
	[0.91, 0.0, Vector3(-9, 95, 71), Vector4(-22, 6, -12, 0), Vector3(-43, 21, 9), Vector3(-0.2, -1, -0.4), Vector3(0, 0, 0), Vector3(43, -8, -10), Vector3(0, -1, -0.4), Vector3(0, 0, 0)],
	[1.04, 0.0, Vector3(-5, 87, 98), Vector4(-4, 0, 8, 0), Vector3(-26, -26, 4), Vector3(-0.4, -0.5, -0.8), Vector3(30, 0, 0), Vector3(26, -26, 4), Vector3(0.4, -0.5, -0.8), Vector3(30, 0, 0)],
	[1.14, 0.0, Vector3(0, 78, 114), Vector4(0, 0, 12, 0), Vector3(-36, -4, 16), Vector3(-0.8, -0.5, -0.5), Vector3(-20, 0, 0), Vector3(36, -4, 16), Vector3(0.8, -0.5, -0.5), Vector3(-20, 0, 0)],
	[1.24, 0.0, Vector3(2, 74, 124), Vector4(0, 0, 14, 0), Vector3(6, 9, 37), Vector3(-1, -0.2, 0), Vector3(-50, 0, 0), Vector3(-6, 9, 37), Vector3(1, -0.2, 0), Vector3(-50, 0, 0)],
	[1.31, 0.0, Vector3(2, 73, 126), Vector4(0, 0, 14, 0), Vector3(7, 8, 37), Vector3(-1, -0.2, 0), Vector3(-50, 0, 0), Vector3(-7, 8, 37), Vector3(1, -0.2, 0), Vector3(-50, 0, 0)],
	[1.42, 0.0, Vector3(1, 69, 127), Vector4(14, 20, 12, 0), Vector3(12, -2, 36), Vector3(-0.7, -0.8, 0), Vector3(-30, 0, 0), Vector3(11, -22, 17), Vector3(0.4, -0.6, -0.8), Vector3(40, 0, 0)],
	[1.52, 0.0, Vector3(0, 66, 131), Vector4(22, 30, 13, 3), Vector3(14, -8, 33), Vector3(-0.7, -0.8, 0), Vector3(-20, 0, 0), Vector3(9, -34, 3), Vector3(0.25, -0.3, -1), Vector3(85, 0, 0)],
	[1.62, 0.0, Vector3(1, 86, 146), Vector4(-12, -24, 3, 0), Vector3(16, -17, 31), Vector3(-0.9, -0.5, 0), Vector3(-15, 0, 0), Vector3(-12, 20, 40), Vector3(0.2, -1, 0.3), Vector3(80, 0, 0)],
	[1.70, 0.0, Vector3(2, 100, 152), Vector4(-18, -34, -2, 0), Vector3(17, -18, 31), Vector3(-0.9, -0.5, 0), Vector3(-15, 0, 0), Vector3(-6, 47, 23), Vector3(0.4, -0.6, 0.8), Vector3(70, 0, 0)],
	[1.80, 0.0, Vector3(2, 97, 156), Vector4(-8, -16, 1, 0), Vector3(18, -15, 25), Vector3(-0.8, -0.6, 0), Vector3(-20, 0, 0), Vector3(-2, 36, 34), Vector3(0.5, -0.8, 0.5), Vector3(20, 10, 0.6)],
	[1.90, 0.0, Vector3(1, 79, 176), Vector4(30, 30, 6, 0), Vector3(19, -6, 14), Vector3(-0.5, -0.4, 0.8), Vector3(-40, 0, 0), Vector3(4, 8, 44), Vector3(0.5, -1, 0), Vector3(-20, 15, 0.8)],
	[2.00, 0.0, Vector3(0, 64, 200), Vector4(72, 84, 6, 0), Vector3(18, -3, 4), Vector3(0, 0, 1), Vector3(-50, 0, 0), Vector3(27, -3, 31), Vector3(0.7, -1, -0.2), Vector3(-10, 25, 1)],
	[2.09, 0.0, Vector3(0, 62, 202), Vector4(74, 88, 6, 0), Vector3(18, -3, 4), Vector3(0, 0, 1), Vector3(-50, 0, 0), Vector3(27, -3, 31), Vector3(0.7, -1, -0.2), Vector3(-10, 25, 1)],
	[2.18, 0.0, Vector3(3, 55, 193), Vector4(72, 80, 9, -4), Vector3(10, -20, 31), Vector3(0, -0.4, 0.9), Vector3(-45, 10, 0.5), Vector3(26, 13, 18), Vector3(0.6, -0.8, -0.3), Vector3(-10, 20, 1)],
	[2.30, 1.0, Vector3(11, 43, 172), Vector4(66, 64, 16, -10), Vector3(6, -36, 36), Vector3(-0.2, -0.2, 0.8), Vector3(-40, 30, 1), Vector3(18, 34, -18), Vector3(0.8, -0.5, -0.4), Vector3(-20, 30, 1)],
	[2.38, 18.0, Vector3(15, 41, 168), Vector4(62, 58, 14, -10), Vector3(0, -26, 44), Vector3(-0.3, -0.6, 0.4), Vector3(-40, 35, 1), Vector3(16, 36, -22), Vector3(0.8, -0.5, -0.4), Vector3(-20, 30, 1)],
	[2.46, 64.0, Vector3(20, 40, 165), Vector4(62, 58, 12, -10), Vector3(-5, -17, 48), Vector3(-0.3, -0.8, 0.2), Vector3(-40, 35, 1), Vector3(16, 36, -22), Vector3(0.8, -0.5, -0.4), Vector3(-20, 30, 1)],
	[2.54, 124.0, Vector3(21, 40, 157), Vector4(62, 58, 11, -10), Vector3(-6, -16, 48), Vector3(-0.3, -0.8, 0.2), Vector3(-40, 35, 1), Vector3(16, 36, -22), Vector3(0.8, -0.5, -0.4), Vector3(-20, 30, 1)],
	[2.62, 188.0, Vector3(14, 40, 152), Vector4(62, 60, 11, -10), Vector3(-6, -16, 48), Vector3(-0.3, -0.8, 0.2), Vector3(-40, 35, 1), Vector3(16, 36, -22), Vector3(0.8, -0.5, -0.4), Vector3(-20, 30, 1)],
	[2.70, 250.0, Vector3(7, 41, 156), Vector4(64, 62, 11, -10), Vector3(-5, -17, 48), Vector3(-0.3, -0.8, 0.2), Vector3(-40, 35, 1), Vector3(16, 36, -20), Vector3(0.8, -0.5, -0.4), Vector3(-20, 30, 1)],
	[2.78, 304.0, Vector3(7, 42, 163), Vector4(66, 64, 12, -9), Vector3(-3, -20, 46), Vector3(-0.3, -0.8, 0.1), Vector3(-35, 30, 1), Vector3(17, 34, -14), Vector3(0.8, -0.5, -0.3), Vector3(-20, 30, 1)],
	[2.86, 344.0, Vector3(10, 44, 170), Vector4(66, 62, 13, -8), Vector3(-1, -26, 38), Vector3(-0.4, -0.8, 0), Vector3(-20, 25, 1), Vector3(17, 24, 8), Vector3(0.8, -0.6, -0.1), Vector3(-20, 25, 1)],
	[2.94, 358.0, Vector3(9, 50, 180), Vector4(50, 44, 13, -5), Vector3(-2, -32, 20), Vector3(-0.5, -0.8, -0.4), Vector3(10, 15, 1), Vector3(10, -2, 26), Vector3(0.8, -0.7, -0.3), Vector3(10, 20, 1)],
	[3.05, 360.0, Vector3(3, 59, 194), Vector4(8, 2, 10, 0), Vector3(-4, -30, -2), Vector3(-0.3, -0.2, -1), Vector3(50, 20, 1), Vector3(4, -30, -2), Vector3(0.3, -0.2, -1), Vector3(50, 20, 1)],
	[3.14, 360.0, Vector3(0, 67, 209), Vector4(0, 0, 14, 0), Vector3(2, -14, 28), Vector3(-0.7, -0.8, -0.4), Vector3(-20, 50, 1), Vector3(-2, -14, 28), Vector3(0.7, -0.8, -0.4), Vector3(-20, 50, 1)],
	[3.22, 360.0, Vector3(0, 73, 220), Vector4(0, 0, 15, 0), Vector3(8, 3, 50), Vector3(-0.8, -0.8, 0), Vector3(-65, 68, 1), Vector3(-8, 3, 50), Vector3(0.8, -0.8, 0), Vector3(-65, 68, 1)],
	[3.31, 360.0, Vector3(0, 74, 223), Vector4(0, 0, 14, 0), Vector3(8, 3, 51), Vector3(-0.8, -0.8, 0), Vector3(-70, 70, 1), Vector3(-8, 3, 51), Vector3(0.8, -0.8, 0), Vector3(-70, 70, 1)],
	[3.45, 360.0, Vector3(0, 76, 223), Vector4(3, 10, 9, 0), Vector3(7, 1, 47), Vector3(-0.6, -0.9, 0), Vector3(-55, 58, 1), Vector3(-2, -14, 28), Vector3(0.5, -0.8, -0.5), Vector3(20, 25, 0.5)],
]

const FEET := [
	[	# right: [lift, land, where, yaw, heel, bow of the way]
		[0.00, 0.14, Vector3(-12, 0, 62), -4.0, 0.0, Vector3(0, 5, 0)],   # drives the first punch
		[0.30, 0.43, Vector3(-12, 0, 62), 66.0, 0.0, Vector3.ZERO],   # both turn into the horse stance
		[0.57, 0.74, Vector3(-12, 0, 62), -30.0, 0.0, Vector3.ZERO],   # stands for the kick
		[1.02, 1.18, Vector3(-12, 0, 62), -46.0, 0.0, Vector3.ZERO],
		[1.42, 1.62, Vector3(-13, 0, 148), -14.0, 0.0, Vector3(0, 8, 0)],   # gathers beside the left
		[1.80, 1.98, Vector3(-10, 0, 240), 66.0, 0.0, Vector3(0, 10, 0)],   # stamps ahead under the elbow
		[2.18, 2.92, Vector3(-12, 0, 254.5), 434.0, 0.0, Vector3.ZERO],   # the sweep, see FLY
		[2.95, 3.15, Vector3(-12, 0, 257), 355.0, 0.0, Vector3(0, 13, 0)],   # stamps
	],
	[	# left
		[0.06, 0.22, Vector3(14, 0, -36), 48.0, 0.0, Vector3(0, 3, 0)],
		[0.30, 0.43, Vector3(14, 0, -36), 92.0, 0.0, Vector3.ZERO],
		[0.60, 1.14, Vector3(14, 0, 160), 4.0, 0.0, Vector3.ZERO],   # the kick, see FLY
		[1.83, 2.00, Vector3(14, 0, 160), 88.0, 0.0, Vector3.ZERO],
		[2.18, 2.92, Vector3(14, 0, 160), 446.0, 0.0, Vector3.ZERO],   # what the sweep turns on
		[3.02, 3.20, Vector3(14, 0, 159), 405.0, 0.0, Vector3.ZERO],
	],
]
# A foot in the air, or sweeping: time, where, (yaw, heel). With `about` the way is a circle: (radius, height, angle).
const FLY := [
	{foot = 1, keys = [
		[0.60, Vector3(14, 0, -36), Vector2(92, 0)],
		[0.67, Vector3(14, 28, 6), Vector2(44, 40)],
		[0.74, Vector3(10, 56, 84), Vector2(8, 14)],
		[0.85, Vector3(2, 122, 156), Vector2(0, -55)],
		[0.90, Vector3(2, 122, 158), Vector2(0, -52)],
		[0.99, Vector3(8, 68, 124), Vector2(2, -8)],
		[1.07, Vector3(12, 20, 144), Vector2(4, -8)],
		[1.14, Vector3(14, 0, 160), Vector2(4, 0)]]},
	{foot = 0, about = Vector3(14, 0, 160), keys = [
		[2.18, Vector3(83.5, 0, -16.7), Vector2(66, 0)],
		[2.30, Vector3(94.5, 0, -14), Vector2(78, 0)],
		[2.38, Vector3(94.5, 0, 6), Vector2(97, 0)],
		[2.46, Vector3(94.5, 0, 52), Vector2(143, 0)],
		[2.54, Vector3(94.5, 0, 112), Vector2(203, 0)],
		[2.62, Vector3(94.5, 0, 176), Vector2(267, 0)],
		[2.70, Vector3(94.5, 0, 238), Vector2(329, 0)],
		[2.78, Vector3(94.5, 0, 292), Vector2(383, 0)],
		[2.86, Vector3(94.5, 0, 331), Vector2(422, 0)],
		[2.92, Vector3(94.5, 0, 344.6), Vector2(434, 0)]]},
	{foot = 1, keys = [
		[2.18, Vector3(14, 0, 160), Vector2(88, 0)],
		[2.30, Vector3(14, 0, 160), Vector2(90, 10)],
		[2.38, Vector3(14, 0, 160), Vector2(106, 14)],
		[2.46, Vector3(14, 0, 160), Vector2(152, 14)],
		[2.54, Vector3(14, 0, 160), Vector2(212, 14)],
		[2.62, Vector3(14, 0, 160), Vector2(276, 14)],
		[2.70, Vector3(14, 0, 160), Vector2(338, 14)],
		[2.78, Vector3(14, 0, 160), Vector2(392, 14)],
		[2.86, Vector3(14, 0, 160), Vector2(432, 8)],
		[2.92, Vector3(14, 0, 160), Vector2(446, 0)]]},
]
