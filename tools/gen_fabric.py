"""Generates the fabric textures used by shaders/fabric.gdshader (all tileable, original):
  damask.png   R: tone-on-tone woven motif (roundels with a five-petal flower and cloud scrolls)
               G: scattered small clouds, B: fine thread noise
  border.png   R: fret (key) border for trims, tiled along u; G: edge stripes
  weave_n.png  twill weave normal map
python3 tools/gen_fabric.py
"""
import numpy as np
from PIL import Image
import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "fabric")
rng = np.random.default_rng(7)
N = 1024
y, x = np.mgrid[0:N, 0:N] / N

def periodic_dist(px, py, cx, cy):
	dx = (px - cx + 0.5) % 1.0 - 0.5; dy = (py - cy + 0.5) % 1.0 - 0.5
	return dx, dy

def soft(v, w=0.004):
	return np.clip(0.5 + v / w, 0, 1)

# ── damask: staggered roundels on a lattice ──
R = np.zeros((N, N))
cells = 3
for i in range(cells):
	for j in range(cells):
		for (ox, oy, big) in ((0.0, 0.0, True), (0.5, 0.5, False)):
			cx = (i + ox) / cells; cy = (j + oy) / cells
			dx, dy = periodic_dist(x, y, cx, cy)
			r = np.hypot(dx, dy) * cells; a = np.arctan2(dy, dx)
			if big:
				ring = soft(0.012 - np.abs(r - 0.36)) + soft(0.006 - np.abs(r - 0.31))
				petals = 0.16 + 0.11 * np.abs(np.cos(2.5 * a))          # five-petal rose
				flower = soft(petals - r) * (1 - soft(0.035 - r) * 0.7)
				# cloud scrolls around the ring
				scroll = np.zeros_like(r)
				for k in range(6):
					ak = k / 6 * 2 * np.pi + 0.3
					sx = np.cos(ak) * 0.36 / cells; sy = np.sin(ak) * 0.36 / cells
					ddx, ddy = periodic_dist(x, y, cx + sx, cy + sy)
					rr = np.hypot(ddx, ddy) * cells; aa = np.arctan2(ddy, ddx)
					spiral = np.abs(((rr * 70 - aa * 1.6) % (2 * np.pi)) - np.pi) < 0.9
					scroll = np.maximum(scroll, spiral * soft(0.06 - rr))
				R = np.maximum(R, np.clip(ring + flower + scroll, 0, 1))
			else:
				# small cloud: three lobes
				m = np.zeros_like(r)
				for (lx, ly, lr) in ((-0.05, 0, 0.05), (0.03, 0.02, 0.065), (0.1, -0.005, 0.045)):
					ddx, ddy = periodic_dist(x, y, cx + lx / cells, cy + ly / cells)
					m = np.maximum(m, soft(lr - np.hypot(ddx, ddy) * cells))
				outline = m - soft(-0.01 + (1 - m))   # keep it filled
				R = np.maximum(R, m * 0.8)
G = np.zeros((N, N))
for k in range(40):
	cx, cy = rng.random(2)
	dx, dy = periodic_dist(x, y, cx, cy)
	G = np.maximum(G, soft(0.012 - np.hypot(dx, dy)))
B = rng.random((N, N))
B = (B + np.roll(B, 1, 0) + np.roll(B, 1, 1)) / 3
img = np.stack([R, G, B], -1)
Image.fromarray((img * 255).astype(np.uint8)).save(os.path.join(OUT, "damask.png"))

# ── border: a fret (key) band along u, 4 repeats per tile ──
W, H = 1024, 128
grid = np.zeros((16, 64), np.uint8)   # 16 rows across the band, 64 columns along (4 motifs of 16)
key = [
	"................",
	"................",
	".##############.",
	".#............#.",
	".#.##########.#.",
	".#.#........#.#.",
	".#.#.######.#.#.",
	".#.#.#....#.#.#.",
	".#.#.#.##.#.#.#.",
	".#...#..#...#...",
	".#####..#####...",
	"................",
	"................",
	"................",
	"................",
	"................",
]
for r, row in enumerate(key):
	for c, ch in enumerate(row):
		if ch == "#":
			for m in range(4): grid[r + 2 if r + 2 < 16 else r, c + m * 16] = 1
im = Image.fromarray(grid * 255).resize((W, H), Image.NEAREST)
fr = np.asarray(im, float) / 255
yy = np.mgrid[0:H, 0:W][0] / H
stripes = ((np.abs(yy - 0.07) < 0.025) | (np.abs(yy - 0.93) < 0.025)).astype(float)
bord = np.stack([fr, stripes, np.zeros_like(fr)], -1)
Image.fromarray((bord * 255).astype(np.uint8)).save(os.path.join(OUT, "border.png"))

# ── twill weave normal ──
M = 512
yy, xx = np.mgrid[0:M, 0:M] / M
threads = 96
h = 0.5 + 0.5 * np.sin(2 * np.pi * threads * (xx + yy))       # diagonal twill
h += 0.35 * np.sin(2 * np.pi * threads * 2 * xx) * 0.5
h += 0.15 * (rng.random((M, M)) - 0.5)
gy, gx = np.gradient(h)
s = 6.0
n = np.stack([-gx * s, -gy * s, np.ones_like(h)], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, "weave_n.png"))
print("fabric textures written")
