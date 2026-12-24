"""PS2-style hair: solid sculpted shells instead of alpha-card hair, built in Blender from the body's own head.

A cap hugs the skull above the hairline (thin at the edge so it sits flush, fuller on the crown) and
style pieces hang from it: a ponytail or braid (a tapered tube) or long loose hair (a curved panel down
the back). The hanging pieces ride a cl_hair bone chain, so the game's cloth sim swings them.
Everything is material g_hair; UV v runs along the strands (the game paints strands along v).
"""
import math
import numpy as np
from mathutils import Vector, kdtree
from hanfu import Piece, smooth, top4, blend, chain_w, catmull

TAU = math.tau

class Head:
	"""Skull measurements from the visible head vertices (Blender axes: -y front, z up)."""
	def __init__(self, b):
		self.b = b
		idx = np.nonzero(b.visible & (np.array(b.dom) == "Head"))[0]
		self.idx = idx
		P = b.co[idx]
		self.P = P
		mid = P[np.abs(P[:, 0]) < 0.012]
		self.nose = Vector(mid[np.argmin(mid[:, 1])])
		self.top = float(P[:, 2].max())
		self.cx = 0.0
		self.cy = float(P[:, 1].mean())
		self.hairline = self.nose.z + 0.118
		self.back = float(P[:, 1].max())

	def line(self, c, low=0.0):
		"""Hairline height at this point's angle around the skull: forehead, temples, above the ears, nape."""
		th = abs(math.atan2(c[0] - self.cx, -(c[1] - self.cy)))
		n = self.nose.z
		keys = [(0.0, n + 0.106), (0.45, n + 0.1), (1.05, n + 0.085), (1.35, n + 0.088), (1.9, n + 0.085), (2.35, n + 0.02 - low), (math.pi, n - 0.035 - low)]
		for (a0, z0), (a1, z1) in zip(keys, keys[1:]):
			if th <= a1:
				return z0 + (z1 - z0) * smooth(a0, a1, th)
		return keys[-1][1]

	def r(self, z, th):
		"""Skull radius at height z, angle th around the vertical axis through (cx, cy); 0 = front."""
		d = self.P[:, :2] - np.array([self.cx, self.cy])
		ang = np.arctan2(d[:, 0], -d[:, 1])
		da = np.abs((ang - th + math.pi) % TAU - math.pi)
		m = (np.abs(self.P[:, 2] - z) < 0.012) & (da < 0.12)
		if not m.any(): return 0.07
		return float(np.percentile(np.linalg.norm(d[m], axis=1), 85))

	def at(self, z, th, out):
		r = self.r(z, th) + out
		return Vector((self.cx + math.sin(th) * r, self.cy - math.cos(th) * r, z))


def cap(b, h, low=0.0, bulk=0.014):
	"""Shell over the scalp. `low` lowers the hairline at the sides and back (bobs, long hair)."""
	def coverage(i):
		c = b.co[i]
		return c[2] - h.line(c, low)
	sel = set(int(i) for i in h.idx if coverage(i) > -0.004)
	faces = [f for f in b.faces if all(v in sel for v in f)]
	used = sorted(set(v for f in faces for v in f))
	remap = {v: k for k, v in enumerate(used)}
	pc = Piece("hair_cap", "g_hair")
	for v in used:
		c = Vector(b.co[v]); n = Vector(b.no[v])
		edge = smooth(-0.004, 0.012, coverage(v))       # flush at the hairline, full over the crown
		crown = smooth(h.hairline, h.top, c.z); back = smooth(-0.02, 0.06, c.y - h.cy)
		o = 0.006 + (bulk * 0.5 + 0.004 * crown + 0.005 * back) * edge   # close to the skull: no helmet
		p = c + n * o
		pc.v.append(p)
		th = math.atan2(c.x - h.cx, -(c.y - h.cy))
		pc.uv.append((th / TAU * 6.0, (h.top - c.z) * 6.0 + abs(th) * 0.15))
		pc.w.append(top4(b.weights[v]))
	pc.faces = [tuple(remap[v] for v in f) for f in faces]
	# round off the body mesh's detail (ears, skull bumps): a PS2 helmet of hair
	nb = [set() for _ in used]
	for f in pc.faces:
		for k in range(len(f)):
			nb[f[k]].add(f[k - 1]); nb[f[k]].add(f[(k + 1) % len(f)])
	for _ in range(6):
		pc.v = [pc.v[i] * 0.5 + sum((pc.v[j] for j in nb[i]), Vector()) * (0.5 / max(len(nb[i]), 1)) for i in range(len(pc.v))]
	return pc


def tube(name, pts, radii, sides=6, braid=False, twist=0.0, flat=1.0, mat="g_hair"):
	"""A tapered tube through pts (catmull-smoothed by the caller). Returns the Piece and its rings' arc positions."""
	P = []; UV = []
	acc = [0.0]
	for i in range(1, len(pts)): acc.append(acc[-1] + (pts[i] - pts[i - 1]).length)
	up = Vector((0, 0, 1))
	for i, p in enumerate(pts):
		t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
		if name == "fringe" and i:
			# Transport the flat lock's minor axis through bends without twisting.
			a = (a - t*a.dot(t)).normalized()
		else:
			a = t.cross(Vector((1, 0, 0)) if abs(t.x) < 0.9 else up).normalized()
		c = t.cross(a)
		r = radii[i]
		row = []; uvr = []
		for k in range(sides + 1):
			phi = TAU * k / sides + twist * i
			rr = r
			if braid:   # three plaits: lobes that wind along the length
				rr = r * (0.82 + 0.3 * max(0.0, math.cos(3 * phi - i * 2.1)))
			row.append(p + (a * math.cos(phi) * flat + c * math.sin(phi)) * rr)
			uvr.append((k / sides * 1.5, acc[i] * 6.0))
		P.append(row); UV.append(uvr)
	pc = Piece(name, mat); pc.grid(P, UV, flip=True)
	# close the tip
	tip_i = len(pc.v); pc.v.append(pts[-1] + (pts[-1] - pts[-2]).normalized() * radii[-1] * 0.6); pc.uv.append((0.5, acc[-1] * 6.0 + 0.2)); pc.w.append(None)
	base = (len(pts) - 1) * (sides + 1)
	for k in range(sides):
		pc.faces.append((base + k, tip_i, base + k + 1))
	return pc, [x / acc[-1] for x in acc]


def ponytail(b, h, chains, length, r0, low=False):
	"""A tail tied at the back of the crown (or the nape when `low`), hanging down the back."""
	z0 = (h.top - 0.035) if not low else (h.nose.z + 0.02)
	root = h.at(z0, math.pi, 0.012)
	lift = h.at(z0 - 0.04, math.pi, 0.05 if not low else 0.035)
	ctrl = [root, lift]
	zt = lift.z - length
	for k in range(1, 4):
		z = lift.z - length * k / 3
		y = max(b.ycen(min(z, 1.6)) + b.r(min(z, 1.6), math.pi) + 0.04, lift.y + 0.01 * k) if z < b.z_neck else lift.y + 0.01 * k
		ctrl.append(Vector((0.0, y, z)))
	pts = catmull(ctrl, 3)
	radii = [r0 * (0.75 + 0.35 * smooth(0.0, 0.15, i / (len(pts) - 1))) * (1.0 - 0.6 * smooth(0.4, 1.0, i / (len(pts) - 1))) for i in range(len(pts))]
	return _hang(b, h, chains, "ponytail", pts, radii, ctrl[1:], braid=False)


def braid(b, h, chains, length, r0):
	z0 = h.nose.z + 0.0
	root = h.at(z0, math.pi, 0.01)
	ctrl = [root, root + Vector((0, 0.03, -0.05))]
	for k in range(1, 4):
		z = ctrl[1].z - length * k / 3
		y = b.ycen(min(z, 1.6)) + b.r(min(z, 1.6), math.pi) + 0.035 if z < b.z_neck else ctrl[1].y
		ctrl.append(Vector((0.0, y, z)))
	pts = catmull(ctrl, 4)
	n = len(pts)
	radii = [r0 * (1.0 - 0.35 * (i / (n - 1))) for i in range(n)]
	pc_list = _hang(b, h, chains, "braid", pts, radii, ctrl[1:], braid=True)
	return pc_list


def _hang(b, h, chains, name, pts, radii, chain_pts, braid):
	names = chains.add("cl_hair", chain_pts, "Head")
	pc, arc = tube(name, pts, radii, sides=6, braid=braid)
	sides = 6
	# arc position of the chain's start along the tube
	acc = [0.0]
	for i in range(1, len(pts)): acc.append(acc[-1] + (pts[i] - pts[i - 1]).length)
	c_len = sum((chain_pts[i + 1] - chain_pts[i]).length for i in range(len(chain_pts) - 1))
	s0 = (chain_pts[0] - pts[0]).length
	for i in range(len(pts)):
		sp = max(0.0, (acc[i] - s0) / c_len)
		w = blend({"Head": 1.0}, chain_w(names, None, min(sp, 1.0)), smooth(0.0, 0.12, sp))
		for k in range(sides + 1): pc.w[i * (sides + 1) + k] = top4(w)
	pc.w[-1] = {names[-1]: 1.0}
	return [pc]


def long_hair(b, h, chains, length, width=0.2):
	"""Loose hair: a curved panel from the back of the skull down the back, thicker at the crown."""
	z_top = h.hairline - 0.01
	z_bot = b.z_neck - length
	rows = 9; cols = 6
	P = []; UV = []; S = []
	for j in range(rows + 1):
		v = j / rows
		z = z_top + (z_bot - z_top) * v
		if z > b.z_neck + 0.03:
			hw = width * 0.5 * (0.62 + 0.3 * v)
			r_mid = h.r(z, math.pi)
			row = []
			for i in range(cols + 1):
				u = i / cols * 2 - 1
				th = math.pi + u * hw / max(r_mid, 0.05)
				row.append(h.at(z, th, 0.012 + 0.008 * (1 - u * u)))
		else:
			zz = min(z, 1.6)
			hw = width * 0.5 * (1.0 + 0.25 * smooth(b.z_neck, z_bot, z))
			r_mid = b.r(zz, math.pi) + 0.03
			row = []
			for i in range(cols + 1):
				u = i / cols * 2 - 1
				th = math.pi + u * hw / max(r_mid, 0.05)
				r = b.r(zz, th) + 0.028 + 0.01 * (1 - u * u)
				row.append(Vector((math.sin(th) * r, b.ycen(zz) - math.cos(th) * r, z)))
		P.append(row); UV.append([(i / cols * 1.6, v * length * 6.0) for i in range(cols + 1)])
		S.append(v)
	# a ragged, tapered tip: the middle hangs lowest
	for i in range(cols + 1):
		u = i / cols * 2 - 1
		P[-1][i] = P[-1][i] + Vector((0, 0, 0.06 * u * u))
	pc = Piece("hair_long", "g_hair"); pc.grid(P, UV, flip=True)
	# chain down the middle, from the nape
	j0 = next(j for j in range(rows + 1) if P[j][cols // 2].z <= b.z_neck + 0.03)
	ctrl = [P[j0][cols // 2] + Vector((0, -0.02, 0))] + [P[j][cols // 2] + Vector((0, -0.02, 0)) for j in (j0 + (rows - j0) // 3, j0 + 2 * (rows - j0) // 3, rows)]
	names = chains.add("cl_hair", ctrl, "Head")
	for j in range(rows + 1):
		sp = max(0.0, (j - j0) / max(rows - j0, 1))
		w = blend({"Head": 1.0}, chain_w(names, None, sp), smooth(0.0, 0.15, sp)) if j >= j0 else {"Head": 1.0}
		for i in range(cols + 1): pc.w[j * (cols + 1) + i] = top4(w)
	return [pc]


def _front(h, x, z, tol=0.006):
	"""The skin surface point at (x, z) on the face: the most forward head vertex there."""
	m = (np.abs(h.P[:, 0] - x) < tol) & (np.abs(h.P[:, 2] - z) < tol) & (h.P[:, 1] < h.cy)
	if not m.any(): return Vector((x, h.nose.y + 0.02, z))
	return Vector(h.P[m][np.argmin(h.P[m][:, 1])])

def beard(b, h, chains, length):
	"""A drooping moustache and a chin beard (material g_beard; the game then skips its card beard).
	A beard longer than a hand's width hangs on a cl_beard chain."""
	zm = h.nose.z - 0.024                       # mouth line
	lip = _front(h, 0.0, zm + 0.013)
	out = []
	# moustache: over the upper lip, round the mouth corners, drooping past the chin line
	pts = []
	for s_ in (-1, 1):
		side = [_front(h, s_ * 0.03, zm - 0.03) + Vector((s_ * 0.004, -0.008, 0)), _front(h, s_ * 0.028, zm - 0.004) + Vector((0, -0.007, 0)),
		        _front(h, s_ * 0.014, zm + 0.011) + Vector((0, -0.007, 0))]
		pts.append(side)
	ctrl = pts[0] + [lip + Vector((0, -0.008, 0.001))] + list(reversed(pts[1]))
	path = catmull(ctrl, 3)
	n = len(path)
	radii = [0.0035 + 0.003 * math.sin(math.pi * i / (n - 1)) for i in range(n)]
	pc, _ = tube("moustache", path, radii, sides=5, mat="g_beard")
	for k in range(len(pc.v)): pc.w[k] = {"Head": 1.0}
	out.append(pc)
	# chin beard: from under the lower lip, over the chin, hanging
	chin = _front(h, 0.0, zm - 0.045, tol=0.008)
	top = _front(h, 0.0, zm - 0.018) + Vector((0, -0.005, 0))
	ctrl = [top, chin + Vector((0, -0.01, -0.005))]
	for k in range(1, 4):
		ctrl.append(chin + Vector((0, -0.012 - 0.025 * k / 3, -length * k / 3)))
	path = catmull(ctrl, 3)
	n = len(path)
	radii = [(0.012 + 0.016 * smooth(0.0, 0.3, i / (n - 1))) * (1.0 - 0.75 * smooth(0.35, 1.0, i / (n - 1))) for i in range(n)]
	pc, _ = tube("beard", path, radii, sides=6, flat=0.45, mat="g_beard")
	if length > 0.09:
		names = chains.add("cl_beard", ctrl[1:], "Head")
		acc = [0.0]
		for i in range(1, n): acc.append(acc[-1] + (path[i] - path[i - 1]).length)
		s0 = (ctrl[1] - ctrl[0]).length
		c_len = sum((ctrl[i + 1] - ctrl[i]).length for i in range(1, len(ctrl) - 1))
		for i in range(n):
			sp = max(0.0, (acc[i] - s0) / c_len)
			w = top4(blend({"Head": 1.0}, chain_w(names, None, min(sp, 1.0)), smooth(0.0, 0.15, sp)))
			for k in range(7): pc.w[i * 7 + k] = w
		pc.w[-1] = {names[-1]: 1.0}
	else:
		for k in range(len(pc.v)): pc.w[k] = {"Head": 1.0}
	out.append(pc)
	return out

def bangs(b, h, kind="straight", length=1.0):
	"""A fringe over the forehead, from under the cap's front edge.
	straight: see-through bangs to the brows, tips staggered and longer at the sides (framing the face);
	curtain: parted in the middle, sweeping out to the temples (the idol cut)."""
	n = h.nose.z
	cols = 16; rows = 6
	z_top = n + (0.135 if kind == "curtain" else 0.11)   # tucked under the cap's hairline: no bald strip
	P = []; UV = []
	r_front = max(h.r(n + 0.08, 0.0), 0.06)
	prev_r = None
	for j in range(rows + 1):
		v = j / rows
		row = []; uvr = []
		# skull radius along this row, gaps (no vertices found) filled from neighbours, then smoothed: no shards
		zs = []; ths = []
		for i in range(cols + 1):
			u = i / cols * 2 - 1
			if kind == "curtain":   # parted in the middle: high at the part, long strands sweeping to the cheekbones
				zb = n + 0.105 - (0.062 * abs(u) ** 0.7) * length - (0.007 if i % 2 else 0.0) * abs(u)
				xs = u * 0.07 + math.copysign(0.014, u) * abs(u) * v ** 1.4
			else:
				zb = n + 0.056 - (0.006 if i % 2 else 0.0) - 0.016 * abs(u) ** 3 * length
				xs = u * (0.07 + 0.006 * v)
			zs.append(z_top + (zb - z_top) * (v ** 0.9)); ths.append(xs / r_front)
		rr = [h.r(zs[i], ths[i]) for i in range(cols + 1)]
		good = [x for x in rr if abs(x - 0.07) > 1e-6]
		med = sorted(good)[len(good) // 2] if good else 0.085
		rr = [x if abs(x - 0.07) > 1e-6 and abs(x - med) < 0.02 else med for x in rr]
		rr = [(rr[max(i - 1, 0)] + 2 * rr[i] + rr[min(i + 1, cols)]) / 4 for i in range(cols + 1)]
		if prev_r: rr = [max(a, b - 0.004) for a, b in zip(rr, prev_r)]
		prev_r = rr
		for i in range(cols + 1):
			u = i / cols * 2 - 1
			if kind == "curtain":
				zb = n + 0.092 - (0.05 * abs(u) ** 0.8) * length
				xs = u * 0.066 + math.copysign(0.016, u) * abs(u) * v ** 1.4
			else:
				tip = 0.006 if i % 2 else 0.0
				zb = n + 0.056 - tip - 0.016 * abs(u) ** 3 * length
				xs = u * (0.07 + 0.006 * v)
			z = zs[i]; th = ths[i]
			out = 0.01 + 0.006 * (1 - v) + (0.004 * (1 - v) if kind == "curtain" else 0.0) + 0.003 * abs(u)
			r = rr[i] + out
			row.append(Vector((h.cx + math.sin(th) * r, h.cy - math.cos(th) * r, z)))
			uvr.append((i / cols * 2.0, (z_top - z) * 6.0))
		P.append(row); UV.append(uvr)
	pc = Piece("hair_bangs", "g_hair"); pc.grid(P, UV, flip=True)
	for k in range(len(pc.v)): pc.w[k] = {"Head": 1.0}
	return [pc]


def side_locks(b, h, length=0.1):
	"""Two face-framing locks falling in front of the ears to the jaw (or past it)."""
	n = h.nose.z
	out = []
	for s_ in (-1, 1):
		ctrl = []
		for k in range(5):
			t = k / 4
			z = n + 0.09 - (0.09 + length) * t
			th = s_ * (1.2 - 0.25 * t)
			off = 0.011 + 0.008 * t
			p = h.at(min(z, n + 0.09), th, off) if z > n - 0.07 else h.at(n - 0.07, th, off) + Vector((0, 0, z - (n - 0.07)))
			ctrl.append(p)
		pts = catmull(ctrl, 3)
		m = len(pts)
		radii = [0.012 * (1.0 - 0.6 * (i / (m - 1)) ** 1.5) for i in range(m)]
		pc, _ = tube("hair_lock", pts, radii, sides=5, flat=0.45)
		for k in range(len(pc.v)): pc.w[k] = {"Head": 1.0}
		out.append(pc)
	return out


def hero_hair(h, chains, style):
	"""Combed crown, loose tapered wisps, bound coil and a pinned fall of hair."""
	female = style["crown"].endswith("_f")
	student = style.get("student", False)
	out = []
	def sculpt(name, path, radii, mat="g_hair", sides=8):
		pc, _ = tube(name, path, radii, sides=sides, mat=mat)
		pc.faces = [tuple(reversed(f)) for f in pc.faces]
		pc.w = [{"Head": 1.0}] * len(pc.v)
		out.append(pc)
	z = h.top
	y = h.cy
	front = h.nose.y
	rx = 0.094 if female else 0.095
	ry = y - front + 0.014
	rz = z - h.nose.z - 0.008
	# A swept part with the parting offset from centre. Follow the skull to the nape.
	for s in (-1, 1):
		for layer in range(2):
			P = []; UV = []
			for j in range(10):
				v = j / 9
				row = []
				for i in range(25):
					u = i / 24
					a = s * u * math.pi + (0.07 if female else -0.32) * (1-u)**3
					# The side panels descend to the ear, then follow the nape.
					edge = 0.95 + 0.51 * math.sin(u * math.pi)**1.65 + 1.23 * smooth(0.52, 0.9, u)
					edge += (0.045 if female else 0.055) * math.sin(u * 10) * max(0, 1-u*2)
					p = edge * (0.01 + 0.99 * v) * (1 - layer * 0.18)
					a += s * (1-v) * math.sin(u*math.pi) * 0.53
					# Tuck the edge behind the temple wisps, with fine variation at the part.
					p += 0.027 * math.sin(64*u + 0.8*s) * v**5
					d = 0.0016 * math.sin(42*u + 3*v) + 0.003*layer - 0.004*v**5
					row.append(Vector(((rx+d)*math.sin(a)*math.sin(p), y-(ry+d)*math.cos(a)*math.sin(p),
					                   z-rz+(rz+0.014+d)*math.cos(p))))
				P.append(row); UV.append([(i/6 + 0.15*v, v*0.9) for i in range(25)])
			pc = Piece("sweep", "g_hair"); pc.grid(P, UV, flip=s>0)
			pc.w = [{"Head": 1.0}] * len(pc.v); out.append(pc)
		# The pulled-back part exposes the brow. Narrow, uneven locks drift
		# across the temples. Coordinates are millimetres from the nose.
		n = h.nose.z
		def fringe(points, radius):
			path = catmull([Vector((s*x/1000, front+d/1000, n+dz/1000)) for x,d,dz in points], 3)
			radii = [radius*(1-(i/(len(path)-1))**1.5)+0.00022 for i in range(len(path))]
			pc, _ = tube("fringe", path, radii, sides=5, flat=0.46)
			pc.faces = [tuple(reversed(f)) for f in pc.faces]
			pc.w = [{"Head":1.0}]*len(pc.v)
			out.append(pc)
		length = style["locks"]*1000
		fringe([(22,67,140),(68,59,109),(89,73,71),(88,105,49),(81,137,37)],0.009)
		fringe([(24,61,134),(62,47,105),(76,51,60),(76,58,14),(65,66,-length)],0.012)
		fringe([(16,48,141),(53,30,110),(72,32,74),(80,46,26),(76,57,-12)],0.009)
		fringe([(6,35,131),(28,14,109),(61,20,78),(68,36,49)],0.011)
		fringe([(0,41,131),(18,14,109),(46,13,91),(66,23,58)],0.009)
		fringe([(8,44,138),(38,19,113),(64,22,93),(76,39,48)],0.010)
		fringe([(2,43,146),(24,17,121),(48,12,100),(69,20,68),(70,31,44)],0.009)
		fringe([(3,45,144),(29,10,110),(56,11,88),(69,20,47)],0.005)
		# Fine strays break up the hairline, with a different arc on each side.
		fringe([(0,41,131),(17,11,101),(42,8,83),(56,21,48 if s==1 else 67)],0.0025)
		fringe([(3,44,138),(28,7,103),(55,12,79),(66,28,42),(57,37,-12)],0.0021)
		if student and not style.get("fringe"): continue
		if not female or s == 1:
			fringe([(8,40,130),(33,13,99),(54,14,70),(58,24,36),(47,27,-14)],0.005)
			fringe([(13,49,139),(37,14,105),(52,10,75),(54,18,42),(62,34,8)],0.0028)
			fringe([(17,38,127),(39,10,92),(47,9,65),(48,19,32)],0.0016)
		if not female:
			fringe([(12,36,137),(28,5,112),(55,3,87),(77,20,57),(90,57,38)],0.005)
			fringe([(14,36,128),(34,0,96),(55,8,60),(51,21,20),(46,27,-4)],0.0016)
			fringe([(4,22,121),(26,4,91),(40,5,64),(48,18,42),(54,22,13)],0.0028)
			fringe([(13,52,143),(42,15,121),(68,20,100),(84,30,59),(90,68,31)],0.006)
			fringe([(16,40,132),(50,19,116),(77,28,86),(86,38,60)],0.003)
			if s == -1:
				fringe([(-19,43,141),(5,6,112),(15,-1,97),(19,-1,73),(29,10,57)],0.0035)
				fringe([(4,29,118),(1,1,98),(-8,1,82),(-7,7,69)],0.0014)
			else:
				fringe([(0,38,135),(14,10,109),(21,6,85),(39,13,55)],0.0024)
		elif s == 1:
			fringe([(-14,38,132),(6,2,99),(40,1,77),(64,12,52),(73,29,16)],0.005)
			fringe([(-8,34,136),(13,1,94),(33,0,74),(57,13,44),(58,29,-5)],0.0017)
			fringe([(-12,39,133),(3,12,108),(31,3,87),(55,9,53),(58,29,1)],0.005)
			fringe([(-17,44,138),(21,8,107),(53,7,68),(70,29,10),(64,56,-length)],0.009)
			fringe([(-10,36,139),(25,1,99),(44,6,71),(49,20,34),(37,24,7)],0.0022)
			fringe([(-5,42,128),(34,9,97),(63,12,61),(77,24,-2),(96,66,-92)],0.003)
	if student:
		if style["kind"] == "braid":
			out += braid(h.b, h, chains, style["length"], style["r"])
		return out
	# A coiled knot sits on the swept layers. The band and pin share the garment metal.
	c = Vector((0, y + 0.037, z+0.038))
	up = Vector((0,0,1))
	sculpt("knot",[c+up*d for d in (-0.044,-0.016,0.012,0.032,0.042)], [0.026,0.04,0.046,0.036,0.009], sides=16)
	for j in range(3):
		pts = [c+Vector((0.04*math.sin(a),0.04*math.cos(a),0.012*j-0.007+0.01*math.sin(a+j))) for a in [TAU*i/18 for i in range(19)]]
		sculpt("coil", pts, [0.009]*19)
	for d,mat,r in [(-0.02,"g_trim",0.042),(-0.026,"g_gold",0.043),(-0.013,"g_gold",0.044)]:
		w = 0.009 if mat=="g_trim" else 0.002
		sculpt("binding", [c+up*(d-w),c+up*(d+w)], [r,r], mat, 16)
	axis = Vector((1,0,0.27 if female else 0.08))
	sculpt("pin", [c+axis*d for d in (-0.088,-0.06,0.068,0.078)], [0.0005,0.003,0.004,0.007],"g_gold")
	sculpt("finial",[c+axis*d for d in (0.075,0.087,0.099)], [0.004,0.012,0.001],"g_jade")
	if female:
		for x in (0.08,0.094):
			start = c+axis*x
			end = start-up*(0.1 if x==0.08 else 0.073)
			sculpt("chain", [start,end], [0.0014,0.0014],"g_gold",5)
			sculpt("drop", [end,end-up*0.016,end-up*0.022], [0.002,0.007,0.001],"g_jade")
	# Place the tail behind the collar and mantle even when the head pitches forward.
	root = Vector((0,h.back+0.077,z-0.08))
	length = style["length"]
	ctrl = [root+Vector((0,0.13*t-0.04*t*t,-length*t)) for t in (0,1/3,2/3,1)]
	names = chains.add("cl_hair", ctrl, "Head")
	count = 7 if style["kind"]=="long" else 3
	for k in range(count):
		u = (k-(count-1)*0.5) / (count*0.5)
		sweep = catmull([c-up*0.025, Vector((0,h.back+0.04,z+0.005))]+ctrl, 4)
		for j,p in enumerate(sweep):
			t = j/(len(sweep)-1)
			p.x += u*(0.045 if count==3 else 0.112)*t**0.7
			p.y -= u*u*t*0.032
			p.z += t**3*(0.105*u*u+0.023*math.sin(k*2))
		radii = [0.026 * (1-0.98*smooth(0.56,1,j/(len(sweep)-1))) for j in range(len(sweep))]
		pc, _ = tube("fall", sweep, radii, sides=7, braid=style["kind"]=="braid")
		pc.faces = [tuple(reversed(f)) for f in pc.faces]
		for i in range(len(pc.v)):
			t = min(1,max(0,(i//8-8)/12))
			pc.w[i] = top4(blend({"Head":1.0},chain_w(names,None,t),smooth(0,0.23,t)))
		out.append(pc)
	return out


def make(b, chains, style):
	"""style: dict(kind=short|ponytail|braid|long|bob, length=m)."""
	h = Head(b)
	if style.get("crown"):
		# Dense facial topology biases the mean towards the eyes. Use the skull bounds.
		h.cy = (h.nose.y + h.back) * 0.5
		return [cap(b, h, bulk=0.019)] + hero_hair(h, chains, style)
	kind = style.get("kind", "short")
	pieces = [cap(b, h, low=0.035 if kind in ("bob", "long") else style.get("low", 0.0) if isinstance(style.get("low", 0.0), float) else 0.0,
		bulk=0.02 if kind == "bob" else style.get("bulk", 0.014))]
	if style.get("bangs"): pieces += bangs(b, h, style["bangs"], style.get("bang_len", 1.0))
	if style.get("locks"): pieces += side_locks(b, h, style["locks"])
	ln = style.get("length", 0.4)
	if kind == "ponytail": pieces += ponytail(b, h, chains, ln, style.get("r", 0.032), low=style.get("low", False))
	elif kind == "braid": pieces += braid(b, h, chains, ln, style.get("r", 0.026))
	elif kind == "long": pieces += long_hair(b, h, chains, ln, style.get("width", 0.2))
	if style.get("beard"): pieces += beard(b, h, chains, style["beard"])
	return pieces
