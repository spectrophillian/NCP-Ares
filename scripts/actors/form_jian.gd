extends RefCounted
## The jian: "a swimming dragon, a startled swan". Six moves in one breath, after the Startling Rainbow, Kunwu and
## Wudang sword sets: cleave (pi), whirl and sweep (sao), wipe back (mo), rising cut on one leg (liao), lunging thrust
## (ci), and a turn to the right that opens like a phoenix spreading its wings, back into the first cleave.
## Read by blade_forms.gd; centimetres and degrees, +Z ahead, +X to the left.
const BARE := false
const LOOP := 2.80                      # seconds at playback speed 1
const TRAVEL := Vector3(0, 0, 120)      # ground covered in one round
const TURN := 0.0                      # one full turn left, one right
const LEAD := Vector4(0.035, 0.018, 0.012, 0.02)   # hips and chest ahead of the arm, blade and left hand behind it
const GLIDE := 0.3                     # smoothing of the path the capsule takes
const RAISE := {right = Vector4(-28, 16, 26, -10), blade = Vector4(-10, 84, 20, 58)}   # what it passes on the way up
const GLIDE_OUT := 0.07                # how quickly the form comes to rest when no blow follows
const RECOVER := 0.46                  # from there back into guard
const SETTLE := 0.1                    # past the chain point: free to walk off
const OPEN := Vector2(0.13, 0.07)        # out of guard: how long, and how far into the first cleave it comes in
const PALM := 10.0                     # how far the free wrist is bent back
const SWORD_FINGERS := true            # first two fingers of the free hand stay straight: jianzhi
const GAZE_DOWN := 0.0

# hit: the edge crosses the enemy. reach m, kb knock, cone: how far to the side it still lands (dot), mul: damage
const MOVES := [
	{anim = "Jian_Cleave", from = 0.00, hit = 0.21, to = 0.34, mul = 1.15, reach = 2.6, kb = 4.0, cone = 0.2},
	{anim = "Jian_Whirl", from = 0.34, hit = 0.86, to = 0.99, mul = 1.85, reach = 2.7, kb = 5.0, cone = -0.4},
	{anim = "Jian_Wipe", from = 0.99, hit = 1.16, to = 1.32, mul = 1.15, reach = 2.6, kb = 3.0, cone = 0.2},
	{anim = "Jian_Rise", from = 1.32, hit = 1.49, to = 1.66, mul = 1.3, reach = 2.6, kb = 3.0, cone = 0.25},
	{anim = "Jian_Pierce", from = 1.66, hit = 1.93, to = 2.12, mul = 1.8, reach = 3.3, kb = 6.0, cone = 0.5},
	{anim = "Jian_Wings", from = 2.12, hit = 2.49, to = 2.80, mul = 2.05, reach = 2.9, kb = 11.0, cone = -0.4, heavy = true},
]
const GUARD := {hip = Vector3(1, 88, 0), torso = Vector4(12, 5, 5, 0), right = Vector4(-18, -18, 37, 0), blade = Vector4(-9, 47, 5, 50), left = Vector3(-8, -9, 36),
	foot = [Vector3(-19, 0, 22), Vector3(23, 0, -24)], toe = [-5.0, 50.0]}
const HOLD := []

# time, facing, hips, torso (pelvis yaw, chest yaw, lean, tilt), right wrist from the shoulder (and elbow turn),
# blade (yaw, elevation, edge roll, slant of the hilt in the fist), left wrist
const KEYS := [
	[0.00, 0.0, Vector3(2, 86, 0), Vector4(-18, -48, -4, 4), Vector4(-47, 20, 0, -5), Vector4(-98, 40, 14, 62), Vector3(42, 14, 18)],
	[0.07, 0.0, Vector3(0, 85, 8), Vector4(-8, -42, 0, 2), Vector4(-36, 36, 6, -5), Vector4(-150, 62, 113, 62), Vector3(30, 10, 36)],
	[0.13, 0.0, Vector3(0, 81, 20), Vector4(8, -12, 6, 0), Vector4(-24, 30, 34, -5), Vector4(-35, 58, 30, 62), Vector3(28, 2, 32)],
	[0.19, 0.0, Vector3(2, 76, 33), Vector4(22, 20, 12, -2), Vector4(2, 4, 52, -4), Vector4(0, 8, -26, 62), Vector3(32, 0, 8)],
	[0.24, 0.0, Vector3(3, 71, 44), Vector4(34, 48, 15, -4), Vector4(26, -18, 38, 1), Vector4(48, -22, -101, 62), Vector3(30, 14, -24)],
	[0.30, 4.0, Vector3(3, 69, 50), Vector4(38, 66, 16, -4), Vector4(38, -28, 10, 9), Vector4(100, -30, -77, 62), Vector3(20, 32, -28)],
	[0.35, 28.0, Vector3(0, 69, 53), Vector4(30, 58, 15, -4), Vector4(38, -26, 8, 10), Vector4(104, -24, -66, 62), Vector3(15, 40, -16)],
	[0.45, 98.0, Vector3(-10, 70, 58), Vector4(18, 34, 13, -3), Vector4(30, -16, 30, 10), Vector4(66, -14, -73, 62), Vector3(14, 43, -8)],
	[0.58, 188.0, Vector3(-26, 69, 63), Vector4(14, 24, 11, 0), Vector4(8, -12, 49, 10), Vector4(22, -8, -77, 62), Vector3(14, 43, -6)],
	[0.70, 278.0, Vector3(-40, 71, 65), Vector4(14, 14, 9, 2), Vector4(-10, -8, 51, 10), Vector4(-2, -3, -79, 62), Vector3(16, 42, -8)],
	[0.80, 326.0, Vector3(-46, 74, 65), Vector4(16, 22, 8, 2), Vector4(0, -4, 53, 10), Vector4(14, 0, -79, 62), Vector3(18, 40, -10)],
	[0.86, 350.0, Vector3(-48, 76, 64), Vector4(20, 44, 8, 0), Vector4(20, 0, 46, 10), Vector4(50, 4, -85, 62), Vector3(22, 34, -14)],
	[0.93, 360.0, Vector3(-48, 78, 66), Vector4(26, 62, 7, -2), Vector4(36, 6, 26, 4), Vector4(90, 14, -69, 62), Vector3(28, 24, -10)],
	[1.00, 360.0, Vector3(-46, 80, 71), Vector4(28, 66, 5, -4), Vector4(37, 18, 10, -5), Vector4(128, 34, -109, 62), Vector3(30, 12, 16)],
	[1.06, 360.0, Vector3(-44, 80, 80), Vector4(18, 50, 6, -3), Vector4(29, 24, 27, -5), Vector4(102, 56, -113, 62), Vector3(22, 6, 34)],
	[1.11, 360.0, Vector3(-43, 78, 87), Vector4(4, 22, 9, 0), Vector4(10, 16, 48, -5), Vector4(42, 34, -65, 62), Vector3(26, 2, 32)],
	[1.15, 360.0, Vector3(-43, 77, 92), Vector4(-8, -4, 10, 2), Vector4(-12, 2, 52, -5), Vector4(-4, 6, -57, 62), Vector3(36, 2, 20)],
	[1.20, 360.0, Vector3(-43, 77, 96), Vector4(-18, -30, 9, 4), Vector4(-36, -14, 36, -5), Vector4(-58, -16, -68, 62), Vector3(43, 6, 2)],
	[1.27, 360.0, Vector3(-42, 79, 100), Vector4(-24, -46, 7, 5), Vector4(-45, -24, 8, -5), Vector4(-108, -30, -93, 62), Vector3(43, 10, -10)],
	[1.34, 360.0, Vector3(-40, 82, 104), Vector4(-22, -44, 8, 4), Vector4(-38, -34, -6, -5), Vector4(-152, -46, -157, 62), Vector3(38, 8, 14)],
	[1.40, 360.0, Vector3(-38, 85, 108), Vector4(-12, -26, 8, 2), Vector4(-26, -38, 16, -11), Vector4(-60, -80, -91, 62), Vector3(26, 2, 40)],
	[1.45, 360.0, Vector3(-37, 88, 111), Vector4(-2, -8, 4, 0), Vector4(-15, -26, 44, -18), Vector4(-4, -36, -28, 62), Vector3(16, 0, 48)],
	[1.49, 360.0, Vector3(-37, 90, 112), Vector4(4, 4, 0, -1), Vector4(-7, -1, 53, -20), Vector4(1, 10, -11, 62), Vector3(12, 1, 50)],
	[1.54, 360.0, Vector3(-37, 92, 112), Vector4(8, 12, -4, -2), Vector4(-2, 29, 43, -20), Vector4(6, 56, -5, 62), Vector3(10, 3, 51)],
	[1.60, 360.0, Vector3(-37, 93, 112), Vector4(6, 6, -6, -2), Vector4(-6, 46, 22, -20), Vector4(14, 106, -3, 62), Vector3(9, 4, 51)],
	[1.66, 360.0, Vector3(-38, 92, 114), Vector4(-2, -14, -4, 0), Vector4(-18, 48, 2, -19), Vector4(-150, 38, 110, 62), Vector3(10, 4, 51)],
	[1.73, 360.0, Vector3(-40, 87, 123), Vector4(-12, -34, 2, 2), Vector4(-37, 20, -10, -5), Vector4(-100, 18, 50, 62), Vector3(16, 4, 48)],
	[1.80, 360.0, Vector3(-42, 80, 138), Vector4(-8, -34, 8, 2), Vector4(-26, -16, -6, 9), Vector4(-28, 3, -47, 62), Vector3(22, 2, 42)],
	[1.87, 360.0, Vector3(-44, 73, 158), Vector4(14, 14, 12, 0), Vector4(-14, -12, 30, 10), Vector4(-3, 2, -82, 62), Vector3(30, 4, 12)],
	[1.95, 360.0, Vector3(-46, 66, 172), Vector4(36, 56, 15, -2), Vector4(4, -2, 53, 10), Vector4(0, 1, -76, 62), Vector3(18, 14, -42)],
	[2.02, 360.0, Vector3(-46, 64, 174), Vector4(40, 64, 16, -2), Vector4(6, -2, 53, 10), Vector4(0, 1, -76, 62), Vector3(14, 18, -44)],
	[2.10, 350.0, Vector3(-44, 67, 171), Vector4(20, 34, 12, 0), Vector4(-8, -5, 51, 10), Vector4(-12, -2, -88, 62), Vector3(24, 8, -26)],
	[2.19, 304.0, Vector3(-40, 71, 162), Vector4(-6, -8, 9, 3), Vector4(-32, -10, 40, 10), Vector4(-40, -8, -84, 62), Vector3(28, -2, 14)],
	[2.31, 214.0, Vector3(-33, 71, 146), Vector4(-16, -30, 9, 5), Vector4(-48, -14, 16, 10), Vector4(-70, -15, -89, 62), Vector3(12, -4, 32)],
	[2.42, 122.0, Vector3(-26, 73, 134), Vector4(-18, -34, 8, 5), Vector4(-50, -14, 4, 10), Vector4(-84, -14, -93, 62), Vector3(2, -4, 34)],
	[2.52, 62.0, Vector3(-18, 77, 127), Vector4(-16, -34, 6, 4), Vector4(-51, -7, 4, 10), Vector4(-82, -4, -101, 62), Vector3(12, 2, 34)],
	[2.59, 24.0, Vector3(-8, 82, 122), Vector4(-16, -38, 2, 4), Vector4(-50, 6, 4, 10), Vector4(-84, 14, -102, 62), Vector3(30, 8, 26)],
	[2.70, 4.0, Vector3(0, 86, 120), Vector4(-18, -46, -3, 4), Vector4(-48, 17, 2, -3), Vector4(-92, 33, -43, 62), Vector3(41, 13, 18)],
]

const STEP := Vector3(0, 7, 0)
const FEET := [
	[	# right
		[0.00, 0.19, Vector3(-14, 0, 70), 10.0, 0.0, Vector3(0, 7, 0)],         # into the cleave
		[0.31, 0.58, Vector3(-14, 0, 70), 152.0, 16.0, Vector3.ZERO],          # turns on the ball
		[0.59, 0.84, Vector3(-62, 0, 64), 350.0, 0.0, Vector3(4, 9, -26)],     # behind the left
		[1.05, 1.21, Vector3(-62, 0, 64), 326.0, 6.0, Vector3.ZERO],
		[1.32, 1.57, Vector3(-48, 46, 128), 358.0, 30.0, Vector3(0, 0, 0)],    # knee up: golden rooster
		[1.70, 1.93, Vector3(-56, 0, 210), 356.0, 0.0, Vector3(0, 4, 0)],      # lunge
		[2.13, 2.41, Vector3(-18, 0, 124), 168.0, 10.0, Vector3(-30, 9, -8)],   # drawn round behind
		[2.43, 2.72, Vector3(-18, 0, 124), -15.0, 0.0, Vector3.ZERO],
	],
	[	# left
		[0.05, 0.24, Vector3(16, 0, -8), 62.0, 16.0, Vector3.ZERO],
		[0.31, 0.58, Vector3(-38, 0, 62), 205.0, 10.0, Vector3(-4, 9, -10)],   # behind the right
		[0.59, 0.86, Vector3(-38, 0, 62), 388.0, 4.0, Vector3.ZERO],
		[0.98, 1.12, Vector3(-32, 0, 112), 374.0, 0.0, STEP],                   # steps into the wipe
		[1.70, 1.92, Vector3(-32, 0, 112), 412.0, 14.0, Vector3.ZERO],
		[2.15, 2.41, Vector3(-32, 0, 112), 212.0, 12.0, Vector3.ZERO],
		[2.43, 2.73, Vector3(16, 0, 112), 40.0, 0.0, Vector3(0, 9, -24)],
	],
]
