class_name Massif
extends RefCounted
## The mountain ranges round the valley and round the outer lands: long crests with towers of rock along them, laid down in
## beds, so that every slope climbs in bands of cliff with green ledges between. Terrain asks `rise` for them (from many
## threads: the noises are made once, in `setup`). `-- valley_classic` keeps the old, spikier range.

const BED := 25.0        # metres from one ledge to the next
static var crest: FastNoiseLite
static var tower: FastNoiseLite
static var bend: FastNoiseLite
static var rough: FastNoiseLite
static var glades := []  # [middle, full radius, radius where the rock may stand again]: kept open by the range

static func setup() -> void:
	crest = FastNoiseLite.new(); crest.seed = 41; crest.frequency = 0.0046; crest.fractal_type = FastNoiseLite.FRACTAL_RIDGED; crest.fractal_octaves = 3; crest.fractal_gain = 0.42
	tower = FastNoiseLite.new(); tower.seed = 12; tower.noise_type = FastNoiseLite.TYPE_CELLULAR; tower.cellular_return_type = FastNoiseLite.RETURN_DISTANCE; tower.frequency = 0.0125; tower.fractal_type = FastNoiseLite.FRACTAL_NONE
	bend = FastNoiseLite.new(); bend.seed = 6; bend.frequency = 0.007; bend.fractal_octaves = 2
	rough = FastNoiseLite.new(); rough.seed = 90; rough.frequency = 0.045; rough.fractal_octaves = 3
	glades = []
	for t in Terrain.settlements(): glades.append([t.pos, 48.0, 92.0])
	for k in Terrain.PATH_HALLS: var c: Vector2 = Terrain.PATH_HALLS[k].pos; glades.append([c - c.normalized() * 70.0, 34.0, 74.0])
	for k in ["blood", "fang"]: var c: Vector2 = Terrain.SECT_HOMES[k].pos; glades.append([c - c.normalized() * 60.0, 34.0, 74.0])
	for q: Vector2 in Grounds.OUTER: glades.append([q, 26.0, 60.0])

## Metres of mountain at p where the range stands `w` high (0: its foot, 1: its full height).
static func rise(p: Vector2, w: float, low: float, high: float) -> float:
	for g: Array in glades:
		var d := p.distance_squared_to(g[0])
		if d < g[2] * g[2]: w *= smoothstep(g[1], g[2], sqrt(d))
	if w <= 0.0: return 0.0
	var q := p + Vector2(bend.get_noise_2d(p.x, p.y), bend.get_noise_2d(p.x + 900.0, p.y - 400.0)) * 34.0
	var c := clampf(crest.get_noise_2d(q.x, q.y) * 0.5 + 0.5, 0.0, 1.0)
	var t := clampf(-tower.get_noise_2d(q.x, q.y), 0.0, 1.0)          # 1 at a tower's middle
	var h := w * (low + (high - low) * (0.72 * c * c + 0.28 * smoothstep(0.1, 0.75, t)))
	return beds(h, p, w)

## Metres by which the outer range steps forward or draws back: spurs between coves, not one long curtain.
static func spur(p: Vector2) -> float: return 46.0 * bend.get_noise_2d(p.x * 1.9 - 700.0, p.y * 1.9) + 22.0 * crest.get_noise_2d(p.x * 1.6, p.y * 1.6)

## A slope laid down in beds: steep in the rock, nearly level on the ledges.
static func beds(h: float, p: Vector2, w: float) -> float:
	var tilt := bend.get_noise_2d(p.x * 0.6 + 300.0, p.y * 0.6) * 0.9 + 0.2; var r := rough.get_noise_2d(p.x, p.y)
	var b := h / BED + tilt + r * 0.1; var f := b - floorf(b)
	var stepped := (floorf(b) + smoothstep(0.42, 0.86, f) * 0.86 + f * 0.14 - tilt) * BED
	return maxf(0.0, lerpf(h, stepped, 0.82 * smoothstep(4.0, 20.0, h)) + r * 3.0 * w)
