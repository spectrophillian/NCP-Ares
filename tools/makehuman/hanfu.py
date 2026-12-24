"""Hanfu for MakeHuman bodies, built inside Blender from the body's own measurements.

Coordinates are Blender's: x = wearer's left, -y = front, z = up. The body is in its A-pose rest.
Every garment is a parametric surface over a measured "cross-section" profile of the body, so the
same code fits slim and broad characters. Torso parts take their skin weights from the nearest body
vertices; the long skirt, the sleeve bags, ribbons and the shawl are weighted to extra bone chains
(named cl_*) that the game simulates as cloth.

Pieces (each a material the game colours): g_outer (robe), g_inner (under-robe), g_trim (collar, cuffs,
hem and closure bands), g_sash, g_skirt (women's skirt), g_gauze (shawl), g_boots, g_pants, g_jade.
"""
import bpy, bmesh, math
import numpy as np
from mathutils import Vector, kdtree

TAU = math.tau

def smooth(a, b, x):
	if a == b: return 1.0 if x >= b else 0.0
	t = min(1.0, max(0.0, (x - a) / (b - a)))
	return t * t * (3 - 2 * t)

# ───────────── body measurements ─────────────
class Body:
	def __init__(self, body, arm):
		self.obj = body; self.arm = arm
		# positions with shape keys but without the mask/armature (keeps vertex indices)
		saved = [(m, m.show_viewport) for m in body.modifiers]
		for m, _ in saved: m.show_viewport = False
		dg = bpy.context.evaluated_depsgraph_get()
		ev = body.evaluated_get(dg); me = ev.to_mesh()
		self.co = np.array([tuple(v.co) for v in me.vertices])
		self.no = np.array([tuple(v.normal) for v in me.vertices])
		self.faces = [tuple(p.vertices) for p in me.polygons]
		ev.to_mesh_clear()
		for m, s in saved: m.show_viewport = s
		bones = set(b.name for b in arm.data.bones)
		gname = {g.index: g.name for g in body.vertex_groups}
		self.visible = np.zeros(len(self.co), bool)
		self.weights = []      # per vertex: {bone: w}
		self.dom = []          # dominant bone
		body_gi = body.vertex_groups["body"].index
		for v in body.data.vertices:
			w = {}
			for g in v.groups:
				if g.group == body_gi and g.weight > 0.5: self.visible[v.index] = True
				n = gname[g.group]
				if n in bones and g.weight > 0.001: w[n] = g.weight
			self.weights.append(w)
			self.dom.append(max(w, key=w.get) if w else "")
		self.bone = {b.name: (Vector(b.head_local), Vector(b.tail_local)) for b in arm.data.bones}
		dom = np.array(self.dom)
		armish = np.array([("upperarm" in d or "lowerarm" in d or "hand" in d or d.startswith(("thumb", "index", "middle", "ring", "pinky"))) for d in dom])
		headish = np.array([d == "Head" for d in dom])
		self.trunk = self.visible & ~armish & ~headish   # torso, neck and legs
		self.z_neck = self.bone["neck_01"][0].z
		self.z_hip = self.bone["thigh_l"][0].z
		self.z_knee = self.bone["calf_l"][0].z
		self.z_ankle = self.bone["foot_l"][0].z
		self.z_chest = self.bone["spine_03"][0].z + 0.08
		self._profile()

	def _profile(self):
		"""Convex cross-section of the trunk every centimetre: radius per angle around a centre line."""
		self.H = np.arange(0.0, 1.66, 0.01)
		self.A = 128
		P = self.co[self.trunk]
		self.yc = np.zeros(len(self.H)); self.R = np.full((len(self.H), self.A), np.nan)
		th = np.linspace(0, TAU, self.A, endpoint=False)
		dirs = np.stack([np.sin(th), -np.cos(th)], 1)
		for i, h in enumerate(self.H):
			sl = P[np.abs(P[:, 2] - h) < 0.012]
			if len(sl) < 8: continue
			pts = sl[:, :2]
			hull = _convex(pts)
			c = np.array([0.0, (pts[:, 1].min() + pts[:, 1].max()) * 0.5])
			self.yc[i] = c[1]
			self.R[i] = _ray_poly(c, dirs, hull)
		# fill missing heights (above the head / below the feet) from neighbours
		ok = ~np.isnan(self.R[:, 0])
		idx = np.arange(len(self.H))
		for a in range(self.A):
			self.R[:, a] = np.interp(idx, idx[ok], self.R[ok, a])
		self.yc = np.interp(idx, idx[ok], self.yc[ok])
		# light smoothing along height
		k = np.array([0.25, 0.5, 0.25])
		for a in range(self.A):
			self.R[1:-1, a] = np.convolve(self.R[:, a], k, "same")[1:-1]
		# the centre line jitters front-to-back between slices (legs, buttocks): smooth it hard
		sig = 5
		ker = np.exp(-0.5 * (np.arange(-3 * sig, 3 * sig + 1) / sig) ** 2); ker /= ker.sum()
		self.yc = np.convolve(np.pad(self.yc, 3 * sig, mode="edge"), ker, "valid")

	def r(self, z, th):
		"""Trunk radius at height z, angle th (0 = front, + towards the wearer's left)."""
		fi = np.clip(z / 0.01, 0, len(self.H) - 1.001); i = int(fi); u = fi - i
		fa = (th % TAU) / TAU * self.A; a = int(fa) % self.A; b = (a + 1) % self.A; v = fa - int(fa)
		r0 = self.R[i, a] * (1 - v) + self.R[i, b] * v
		r1 = self.R[i + 1, a] * (1 - v) + self.R[i + 1, b] * v
		return r0 * (1 - u) + r1 * u

	def ycen(self, z):
		return float(np.interp(z, self.H, self.yc))

def _convex(p):
	p = p[np.lexsort((p[:, 1], p[:, 0]))]
	def half(pts):
		h = []
		for q in pts:
			while len(h) >= 2 and np.cross(h[-1] - h[-2], q - h[-2]) <= 0: h.pop()
			h.append(q)
		return h
	lo = half(p); up = half(p[::-1])
	return np.array(lo[:-1] + up[:-1])

def _ray_poly(c, dirs, poly):
	out = np.zeros(len(dirs))
	n = len(poly)
	for k, d in enumerate(dirs):
		best = 0.0
		for i in range(n):
			a = poly[i] - c; b = poly[(i + 1) % n] - c
			e = b - a
			den = d[0] * e[1] - d[1] * e[0]
			if abs(den) < 1e-9: continue
			t = (a[0] * e[1] - a[1] * e[0]) / den
			s = (a[0] * d[1] - a[1] * d[0]) / den
			if 0 <= s <= 1 and t > best: best = t
		out[k] = best
	return out

# ───────────── mesh building ─────────────
class Piece:
	"""A grid surface: rows x cols of points, optional column wrap; carries uv and per-vertex bone weights."""
	def __init__(self, name, mat):
		self.name = name; self.mat = mat
		self.v = []; self.uv = []; self.w = []; self.faces = []

	def grid(self, P, UV, wrap=False, flip=False):
		rows = len(P); cols = len(P[0])
		base = len(self.v)
		for j in range(rows):
			for i in range(cols):
				self.v.append(Vector(P[j][i])); self.uv.append(UV[j][i]); self.w.append(None)
		cn = cols if wrap else cols - 1
		for j in range(rows - 1):
			for i in range(cn):
				i2 = (i + 1) % cols
				a = base + j * cols + i; b = base + j * cols + i2; c = base + (j + 1) * cols + i2; d = base + (j + 1) * cols + i
				self.faces.append((a, d, c, b) if flip else (a, b, c, d))
		return base

	def build(self, arm, coll):
		me = bpy.data.meshes.new(self.name)
		me.from_pydata([tuple(p) for p in self.v], [], self.faces)
		uvl = me.uv_layers.new(name="UVMap")
		for poly in me.polygons:
			for li in poly.loop_indices:
				uvl.data[li].uv = self.uv[me.loops[li].vertex_index]
		for p in me.polygons: p.use_smooth = True
		ob = bpy.data.objects.new(self.name, me)
		coll.objects.link(ob)
		m = bpy.data.materials.get(self.mat) or bpy.data.materials.new(self.mat)
		ob.data.materials.append(m)
		groups = {}
		for i, w in enumerate(self.w):
			for bn, wt in (w or {}).items():
				if wt <= 0.002: continue
				g = groups.get(bn) or ob.vertex_groups.new(name=bn); groups[bn] = g
				g.add([i], wt, "REPLACE")
		ob.parent = arm
		mod = ob.modifiers.new("Armature", "ARMATURE"); mod.object = arm
		return ob

def top4(w):
	items = sorted(w.items(), key=lambda kv: -kv[1])[:4]
	s = sum(v for _, v in items) or 1.0
	return {k: v / s for k, v in items}

def blend(a, b, t):
	out = {}
	for k, v in a.items(): out[k] = out.get(k, 0) + v * (1 - t)
	for k, v in b.items(): out[k] = out.get(k, 0) + v * t
	return out

class Skinner:
	"""Nearest-body-vertex weights (inverse-distance over the k nearest) from a chosen region of the body."""
	def __init__(self, body, mask):
		self.body = body
		self.idx = np.nonzero(mask)[0]
		self.kd = kdtree.KDTree(len(self.idx))
		for n, i in enumerate(self.idx): self.kd.insert(Vector(body.co[i]), n)
		self.kd.balance()

	def at(self, p, k=6):
		out = {}; tot = 0.0
		for co, n, d in self.kd.find_n(p, k):
			wt = 1.0 / max(d, 0.004) ** 2; tot += wt
			for bn, w in self.body.weights[self.idx[n]].items(): out[bn] = out.get(bn, 0) + w * wt
		return {k: v / tot for k, v in out.items()}

# ───────────── chains (cloth bones) ─────────────
class Chains:
	def __init__(self, arm):
		self.arm = arm; self.new = []   # (name, head, tail, parent)

	def add(self, name, pts, parent):
		names = []
		for j in range(len(pts) - 1):
			n = "%s_%d" % (name, j)
			self.new.append((n, pts[j], pts[j + 1], parent if j == 0 else names[-1]))
			names.append(n)
		# a non-deforming tip gives the last bone a child, so the game knows where the chain ends
		d = pts[-1] - pts[-2]
		self.new.append((name + "_tip", pts[-1], pts[-1] + d * 0.3, names[-1], False))
		return names

	def commit(self):
		bpy.context.view_layer.objects.active = self.arm
		bpy.ops.object.mode_set(mode="EDIT")
		eb = self.arm.data.edit_bones
		for it in self.new:
			n, h, t, par = it[:4]
			b = eb.new(n); b.head = h; b.tail = t; b.use_deform = it[4] if len(it) > 4 else True
			b.parent = eb[par]; b.use_connect = par.startswith("cl_")
		bpy.ops.object.mode_set(mode="OBJECT")

def chain_w(names, heads, p_s):
	"""Weight along a chain by arc position p_s (0..1 over the whole chain): tent over bone midpoints."""
	n = len(names)
	f = min(max(p_s * n - 0.5, 0.0), n - 1.0)
	i = int(f); u = f - i
	if i >= n - 1: return {names[-1]: 1.0}
	return {names[i]: 1 - u, names[i + 1]: u}

# ───────────── garments ─────────────
class Robe:
	"""A wrap-collar garment (right side closure, left lapel over right) from the collar down to `hem`.
	The radius follows the body with ease, cinches at the sash and flares into an A-line below it."""
	def __init__(self, body, top_z, apex_z, apex_th, hem, ease=0.02, flare=0.14, sash_z=None, folds=0.085, open_w=0.85,
	             flat=False, hang=False, pleats=0, base=0.008):
		self.b = body; self.hem = hem; self.apex_z = apex_z; self.apex_th = apex_th; self.top_z = top_z
		self.sash_z = sash_z; self.folds = folds; self.open_w = open_w; self.flat = flat; self.pleats = pleats
		b = body
		Z = np.arange(0.0, 1.66, 0.005); self.Z = Z
		rr = np.zeros((len(Z), b.A))
		for a in range(b.A):
			th = a / b.A * TAU
			prev = None
			for i in range(len(Z) - 1, -1, -1):
				z = Z[i]
				br = b.r(z, th)
				e = ease * smooth(top_z, top_z - 0.12, z) + base   # snug at the collar, loose below
				r = br + e
				if sash_z is not None and z < sash_z + 0.1:
					cin = 1.0 - smooth(0.02, 0.06, abs(z - sash_z))
					r = max(br + base, r - (e - base) * cin)   # cinched under the sash
					if z < sash_z and prev is not None:
						r = max(r, prev + flare * 0.005 * smooth(sash_z, sash_z - 0.15, z))
				elif prev is not None and (hang or z < b.z_hip):
					r = max(r, prev + flare * 0.005 * (0.5 if hang and z > b.z_hip else 1.0))
				rr[i, a] = r; prev = r
		# measurement noise turns into horizontal ripples: smooth vertically (more below the sash)
		low = sash_z if sash_z is not None else b.z_hip
		sig = 8   # samples (4 cm)
		ker = np.exp(-0.5 * (np.arange(-3 * sig, 3 * sig + 1) / sig) ** 2); ker /= ker.sum()
		sm = np.array([np.convolve(np.pad(rr[:, a], 3 * sig, mode="edge"), ker, "valid") for a in range(b.A)]).T
		wt = np.clip((low - 0.02 - Z) / 0.08, 0, 1)[:, None]
		rr = rr * (1 - wt) + np.maximum(sm, rr * 0.985) * wt
		# and a little around the circumference
		rr = (np.roll(rr, 1, 1) + 2 * rr + np.roll(rr, -1, 1)) / 4
		self.rr = rr

	def R(self, z, th):
		b = self.b
		fi = np.clip(z / 0.005, 0, len(self.Z) - 1.001); i = int(fi); u = fi - i
		fa = (th % TAU) / TAU * b.A; a = int(fa) % b.A; c = (a + 1) % b.A; v = fa - int(fa)
		r0 = self.rr[i, a] * (1 - v) + self.rr[i, c] * v; r1 = self.rr[i + 1, a] * (1 - v) + self.rr[i + 1, c] * v
		r = r0 * (1 - u) + r1 * u
		# vertical folds that deepen towards the hem, a little blousing above the sash
		low = self.sash_z if self.sash_z is not None else self.b.z_hip
		amp = self.folds * smooth(low - 0.05, self.hem, z)
		# hanging folds: a few big ones, smaller ones between, drifting slightly with height
		f = 0.8 * math.sin(7 * th + 1.1 * math.sin(2 * th + 0.5) + z * 1.5)   # low-poly: only the big hanging folds
		if self.pleats:
			# knife pleats: a sharp sawtooth, softened by the drape folds
			x = (th * self.pleats / TAU) % 1.0
			pl = (x * 2 - 1) if x < 0.85 else (1 - (x - 0.85) / 0.15 * 2)
			amp_p = 0.012 + 0.025 * smooth(self.top_z, self.hem, z)
			r += amp_p * pl * 0.5
			amp *= 0.6
		r *= 1 + amp * f
		return r

	def at(self, th, z, out=0.0):
		r = self.R(z, th) + out
		return Vector((math.sin(th) * r, self.b.ycen(z) - math.cos(th) * r, z))

	def top(self, th):
		"""Collar line: around the neck at the back, a V in front whose apex sits right of centre."""
		if self.flat: return self.top_z
		th = (th + math.pi) % TAU - math.pi
		zl = self.top_z - 0.03
		ow = self.open_w
		if self.apex_th <= th <= ow:
			k = (th - self.apex_th) / (ow - self.apex_th)
			return self.apex_z + (zl - self.apex_z) * k ** 0.75
		if -ow <= th < self.apex_th:
			k = (self.apex_th - th) / (self.apex_th + ow)
			return self.apex_z + (zl - self.apex_z) * k ** 0.75
		# back of the neck
		k = (abs(th) - ow) / (math.pi - ow)
		return zl + 0.03 * smooth(0, 1, k)

	def piece(self, name, mat, cols=28, rows=12, skin=None, weigh=None, bot=None, rng=None, out=0.0):
		"""The garment from the collar down to `bot` (default the hem); `rng` = (th0, th1) cuts an open-front piece."""
		P = []; UV = []
		bot = self.hem if bot is None else bot
		if rng: ths = [rng[0] + (rng[1] - rng[0]) * i / cols for i in range(cols + 1)]
		else: ths = [self.apex_th + (i / cols) * TAU for i in range(cols)]   # seam sits at the closure apex
		for j in range(rows + 1):
			v = (j / rows) ** 1.15
			row = []; uvr = []
			for th in ths:
				z = self.top(th) + (bot - self.top(th)) * v
				row.append(self.at(th, z, out)); uvr.append(((th - self.apex_th) * 0.3, z))
			P.append(row); UV.append(uvr)
		pc = Piece(name, mat)
		base = pc.grid(P, UV, wrap=rng is None)
		cols = len(ths)
		if weigh:
			for j in range(rows + 1):
				for i in range(cols):
					k = base + j * cols + i
					pc.w[k] = weigh(pc.v[k], ths[i])
		return pc

	def band_top(self, name, mat, width, out=0.012, cols=28, weigh=None):
		"""Collar band along the top edge (its width measured along the surface)."""
		P = []; UV = []
		ths = [self.apex_th + (i / cols) * TAU for i in range(cols + 1)]
		acc = 0.0; prev = None
		rows = 1
		for j in range(rows + 1):
			P.append([]); UV.append([])
		for i, th in enumerate(ths):
			zt = self.top(th)
			dz = (self.top(th + 0.01) - self.top(th - 0.01)) / 0.02 / max(self.R(zt, th), 0.05)
			wz = width * math.sqrt(1 + dz * dz)
			p0 = self.at(th, zt, out)
			if prev is not None: acc += (p0 - prev).length
			prev = p0
			for j in range(rows + 1):
				z = zt - wz * j / rows
				P[j].append(self.at(th, z, out + 0.002 * math.sin(math.pi * j / rows)))
				UV[j].append((acc / width * 0.25, j / rows))
		pc = Piece(name, mat); base = pc.grid(P, UV)
		if weigh:
			for k in range(len(pc.v)): pc.w[k] = weigh(pc.v[k], None)
		return pc

	def band_rows(self, name, mat, z0, z1, out=0.012, cols=28, weigh=None, th0=None, th1=None):
		"""A horizontal band between heights z0 and z1 (hem trim, sash)."""
		if th0 is None: th0 = self.apex_th; th1 = th0 + TAU
		ths = [th0 + (th1 - th0) * i / cols for i in range(cols + 1)]
		P = []; UV = []
		rows = 1
		for j in range(rows + 1):
			z = z0 + (z1 - z0) * j / rows
			P.append([self.at(th, z, out + 0.002 * math.sin(math.pi * j / rows)) for th in ths])
			UV.append([((th - th0) * 0.3 / max(abs(z1 - z0), 0.01) * 0.25, j / rows) for th in ths])
		pc = Piece(name, mat); base = pc.grid(P, UV)
		if weigh:
			for k in range(len(pc.v)): pc.w[k] = weigh(pc.v[k], ths[k % (cols + 1)])
		return pc

	def band_closure(self, name, mat, width, out=0.014, rows=6, weigh=None, bot=None, th_end=None):
		"""The left panel's edge running from the collar apex down the wearer's right side to the hem (or `bot`,
		where it meets the front flap's edge at `th_end`)."""
		P = []; UV = []
		bot = self.hem if bot is None else bot
		dth_end = 0.32 if th_end is None else self.apex_th - th_end
		zs = [self.apex_z + (bot - self.apex_z) * j / rows for j in range(rows + 1)]
		for j, z in enumerate(zs):
			k = j / rows
			thc = self.apex_th - dth_end * k ** 1.3
			r = self.R(z, thc)
			dth = width / max(r, 0.05)
			P.append([self.at(thc + dth * q, z, out + 0.002 * math.sin(math.pi * q)) for q in (0.0, 1.0)])
			UV.append([(z / width * 0.25, q) for q in (0.0, 1.0)])
		pc = Piece(name, mat); pc.grid(P, UV)
		if weigh:
			for k in range(len(pc.v)): pc.w[k] = weigh(pc.v[k], None)
		return pc

class Sleeve:
	"""Sleeve along the arm. `bag` is how far the wide sleeve hangs below the forearm at the cuff."""
	def __init__(self, body, side, bag=0.28, width=0.15, ease=0.03, cuff=0.065, extend=0.05):
		s = "l" if side > 0 else "r"
		self.s = s; self.b = body
		S, E0 = body.bone["upperarm_" + s]; E, W = body.bone["lowerarm_" + s]
		# start at mid-collarbone so the shoulder slopes straight into the sleeve (dropped, seamless shoulder)
		C = body.bone["clavicle_" + s][0]
		S = C.lerp(S, 0.45) + Vector((0, 0, 0.03))
		end = W + (W - E).normalized() * extend
		self.pts = [S, E, end]
		self.bag = bag; self.width = width; self.ease = ease; self.cuff = cuff
		self.len_u = (E - S).length; self.len = self.len_u + (end - E).length
		self.t_elbow = self.len_u / self.len

	def center(self, t):
		S, E, X = self.pts
		# quadratic Bezier through the elbow region, re-timed so t is roughly arc length
		if t <= self.t_elbow: p = S.lerp(E, t / self.t_elbow)
		else: p = E.lerp(X, (t - self.t_elbow) / (1 - self.t_elbow))
		k = 0.06
		if abs(t - self.t_elbow) < k:
			a = S.lerp(E, (self.t_elbow - k) / self.t_elbow); c = E.lerp(X, k / (1 - self.t_elbow))
			u = (t - (self.t_elbow - k)) / (2 * k)
			p = a.lerp(E, u).lerp(E.lerp(c, u), u)
		return p

	def frame(self, t):
		d = (self.center(min(t + 0.01, 1)) - self.center(max(t - 0.01, 0))).normalized()
		g = Vector((0, 0, -1)); g = (g - d * g.dot(d)).normalized()
		s = d.cross(g)
		return d, g, s

	def radii(self, t):
		arm = 0.058 - 0.018 * t
		up = arm + self.ease - 0.02 * (1 - smooth(0.0, 0.3, t))
		side = up + (self.width - up) * smooth(0.0, 0.7, t)
		bag = up + (self.bag - up) * smooth(0.12, 0.9, t)
		# the bag rounds off towards the cuff end
		return up, side, bag

	def point(self, t, phi, out=0.0):
		c = self.center(t); d, g, s = self.frame(t)
		up, side, bag = self.radii(t)
		cp = math.cos(phi)
		rv = up if cp > 0 else bag
		fold = 0.0
		if cp < 0: fold = 0.012 * smooth(0.25, 1.0, t) * math.sin(7 * phi + 5 * t) * (-cp)
		return c + s * (math.sin(phi) * (side + out + fold)) - g * (cp * (rv + out + fold))

	def pieces(self, mat, trim, inner, chains, skin):
		nt = 7; nphi = 10
		P = []; UV = []
		for j in range(nt + 1):
			t = j / nt
			P.append([self.point(t, TAU * i / nphi) for i in range(nphi)])
			UV.append([(i / nphi * 0.9, t * self.len) for i in range(nphi)])
		# end cap closes the bag below the cuff opening
		end = self.center(1.0); d, g, s = self.frame(1.0)
		ncap = 2
		for k in range(1, ncap + 1):
			u = k / ncap
			row = []
			for i in range(nphi):
				phi = TAU * i / nphi
				o = end + (s * math.sin(phi) - g * math.cos(phi)) * self.cuff + d * 0.004 * k
				row.append(self.point(1.0, phi).lerp(o, u ** 0.8))
			P.append(row); UV.append([(i / nphi * 0.9, self.len + u * 0.1) for i in range(nphi)])
		pc = Piece("sleeve_" + self.s, mat); base = pc.grid(P, UV, wrap=True, flip=True)
		# chain hanging from the middle of the forearm into the bag
		hang = self.bag - 0.06
		names = []
		if hang > 0.05:
			tm = (self.t_elbow + 1) * 0.5
			c = self.center(tm); dd, gg, ss = self.frame(tm)
			h0 = c - gg * 0.04
			pts = [h0 + Vector((0, 0, -hang * k / 3)) for k in range(4)]
			names = chains.add("cl_sleeve_" + self.s, pts, "lowerarm_" + self.s)
		up_n = "upperarm_" + self.s; lo_n = "lowerarm_" + self.s
		rows = len(P)
		for j in range(rows):
			t = min(j / nt, 1.0)
			arm_w = blend({up_n: 1.0}, {lo_n: 1.0}, smooth(self.t_elbow - 0.08, self.t_elbow + 0.08, t))
			for i in range(nphi):
				k = base + j * nphi + i
				w = arm_w
				if t < 0.4: w = blend(skin.at(pc.v[k]), arm_w, smooth(0.05, 0.4, t))
				if names:
					phi = TAU * i / nphi; cp = math.cos(phi)
					up, side, bag = self.radii(t)
					if cp < 0 and bag > up + 0.03:
						q = (-cp * bag - up) / (bag - up)
						if j > nt: q = 1.0 - (j - nt) / ncap * 0.5
						bw = smooth(0.1, 0.9, q) * smooth(self.t_elbow - 0.05, self.t_elbow + 0.2, t)
						w = blend(w, chain_w(names, None, max(q, 0.0)), bw)
				pc.w[k] = top4(w)
		out = [pc]
		# cuff trim around the opening, and the inner sleeve peeking out
		for nm, m, r0, r1, z0, z1 in (("cuff_" + self.s, trim, self.cuff + 0.002, self.cuff + 0.006, -0.01, 0.035),
		                             ("innercuff_" + self.s, inner, self.cuff - 0.006, self.cuff - 0.004, -0.04, 0.03)):
			Pc = []; UVc = []
			for k in range(4):
				u = k / 3
				r = r0 + (r1 - r0) * math.sin(math.pi * u)
				Pc.append([end + d * (z0 + (z1 - z0) * u) + (s * math.sin(TAU * i / nphi) - g * math.cos(TAU * i / nphi)) * r for i in range(nphi + 1)])
				UVc.append([(i / nphi * 2.0, u) for i in range(nphi + 1)])
			c2 = Piece(nm, m); c2.grid(Pc, UVc)
			for k in range(len(c2.v)): c2.w[k] = {lo_n: 1.0}
			out.append(c2)
		return out

def strip(name, mat, pts, widths, normals, uv_scale=1.0):
	"""A ribbon through pts, `widths` per point, lying across `normals` (its face direction)."""
	P = [[], [], []]; UV = [[], [], []]
	acc = 0.0
	for i, p in enumerate(pts):
		t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
		wv = t.cross(normals[i]).normalized() * widths[i]
		if i: acc += (p - pts[i - 1]).length
		for k, q in enumerate((-0.5, 0.0, 0.5)):
			P[k].append(p + wv * q + normals[i] * (0.002 if q == 0 else 0.0)); UV[k].append((acc * uv_scale, q + 0.5))
	pc = Piece(name, mat); pc.grid(P, UV)
	return pc

def catmull(ps, n):
	out = []
	for i in range(len(ps) - 1):
		p0 = ps[max(i - 1, 0)]; p1 = ps[i]; p2 = ps[i + 1]; p3 = ps[min(i + 2, len(ps) - 1)]
		for k in range(n):
			t = k / n
			out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
	out.append(ps[-1])
	return out

def shell(body, name, mat, pick, offset, grow=None, smooth_it=0):
	"""A copy of the body surface where pick(i) holds, pushed out along the normals; keeps the body's weights."""
	sel = set(i for i in range(len(body.co)) if body.visible[i] and pick(i))
	faces = [f for f in body.faces if all(v in sel for v in f)]
	used = sorted(set(v for f in faces for v in f))
	remap = {v: k for k, v in enumerate(used)}
	pc = Piece(name, mat)
	for v in used:
		o = offset + (grow(body.co[v]) if grow else 0.0)
		pc.v.append(Vector(body.co[v]) + Vector(body.no[v]) * o)
		pc.uv.append((body.co[v][0] * 2.0 + body.co[v][1] * 2.0, body.co[v][2] * 2.0))
		pc.w.append(top4(body.weights[v]))
	pc.faces = [tuple(remap[v] for v in f) for f in faces]
	if smooth_it:
		nb = [set() for _ in used]
		for f in pc.faces:
			for k in range(len(f)):
				nb[f[k]].add(f[k - 1]); nb[f[k]].add(f[(k + 1) % len(f)])
		for _ in range(smooth_it):
			pc.v = [pc.v[i] * 0.4 + sum((pc.v[j] for j in nb[i]), Vector()) * (0.6 / max(len(nb[i]), 1)) for i in range(len(pc.v))]
	return pc


# ───────────── panelled skirts ─────────────
# A closed tube skirt can't get out of a striding leg's way. Real hanfu is cut in panels: a robe has slits, a
# mamianqun is two overlapping aprons with pleated sides. Each panel here hangs on its own row of cloth chains
# (cl_fp<group><pos><leg><n>), and the game carries the front and back panels with their own thigh, so a step,
# a kick or a cross-legged sit swings the panel aside instead of pushing the leg through it.
LAYOUTS = {   # (pos F/B/S + leg L/R, th0, th1, stacking offset): larger offsets lie on top
	"slit4":  [("BR", math.pi - 0.22, TAU - 1.22, 0.0), ("BL", 1.22, math.pi + 0.22, 0.004),
	           ("FR", -1.42, 0.2, 0.008), ("FL", -0.58, 1.42, 0.013)],
	"mamian": [("BR", math.pi - 0.42, TAU - 1.0, 0.0), ("BL", 1.0, math.pi + 0.42, 0.004),
	           ("FR", -1.58, 0.36, 0.008), ("FL", -0.36, 1.58, 0.013)],
	"tasset": [("BR", math.pi - 0.08, TAU - 1.78, 0.0), ("BL", 1.78, math.pi + 0.08, 0.0),
	           ("SR", -2.0, -0.92, 0.004), ("SL", 0.92, 2.0, 0.004), ("FR", -1.0, -0.07, 0.008), ("FL", 0.07, 1.0, 0.008)],
}

class Under:
	"""A skirt worn under a jacket: never wider than the jacket (less a gap) above the jacket's hem, then
	easing back to its own shape below it."""
	def __init__(self, sk, jk, gap=0.022):
		self.sk = sk; self.jk = jk; self.gap = gap; self.b = sk.b; self.hem = sk.hem; self.top_z = sk.top_z

	def R(self, z, th):
		b = self.b; jh = self.jk.hem
		zc = max(z, jh)
		lim = min(self.sk.R(zc, th), self.jk.R(zc, th) - self.gap)
		r = lim if z >= jh else self.sk.R(z, th) - (self.sk.R(jh, th) - lim) * smooth(jh - 0.3, jh, z)
		return max(r, b.r(z, th) + 0.045)   # clear of the trousers (they grow to +0.024 at the ankle) and a stride

	def at(self, th, z, out=0.0):
		r = self.R(z, th) + out
		return Vector((math.sin(th) * r, self.b.ycen(z) - math.cos(th) * r, z))

def surf(name, mat, R, fn, nu, nv, uvf):
	"""A grid over a garment surface: fn(s, t) -> (th, z, out) for s, t in 0..1. Returns the piece and each vertex's angle."""
	P = []; UV = []; TH = []
	for j in range(nv + 1):
		row = []; uvr = []
		for i in range(nu + 1):
			th, z, o = fn(i / nu, j / nv)
			row.append(R.at(th, z, o)); uvr.append(uvf(th, z, i / nu, j / nv)); TH.append(th)
		P.append(row); UV.append(uvr)
	pc = Piece(name, mat); pc.grid(P, UV)
	return pc, TH

def _clip(a, b, rng):
	"""Overlap of the angle interval a..b with rng (lo, hi), trying rng shifted by whole turns."""
	best = None
	for k in (-1, 0, 1):
		lo = max(a, rng[0] + k * TAU); hi = min(b, rng[1] + k * TAU)
		if hi - lo > 0.05 and (best is None or hi - lo > best[1] - best[0]): best = (lo, hi)
	return best

def jag_fn(seed, amount):
	"""Torn hem: a ragged saw along the bottom edge, deterministic per panel."""
	if amount <= 0: return lambda th: 0.0
	def f(th):
		x = th * 7.3 + seed
		saw = abs((x % 1.0) * 2 - 1)
		return amount * (0.35 + 0.65 * saw * (0.6 + 0.4 * math.sin(th * 13.1 + seed * 2.7)))
	return f

def flaps(R, group, layout, ztop, hem, chains, skin, layers, attach=None, jag=0.0, segs=4, gap=0.42, rows=9, waist=None):
	"""Panels of the surface R from ztop to hem (`layout` from LAYOUTS). Every layer (a dict: mat, out, hem,
	clip=(th0, th1) to cut it, trim, edge, hem_w) is built over the same panels with the same weights, so stacked
	layers (an under-robe, a gauze over-vest, trims) move as one and never cut into each other.
	`attach` is the height below which the chains take over from the body (default just under ztop)."""
	att = ztop - 0.05 if attach is None else attach
	pieces = []
	for pi, (code, th0, th1, off) in enumerate(LAYOUTS[layout]):
		width = th1 - th0
		n = max(2, int(round(width / gap)) + 1)
		cth = [th0 + width * (k + 0.5) / n for k in range(n)]
		names = []
		for k, th in enumerate(cth):
			pts = [R.at(th, att + (hem + 0.02 - att) * q / segs, off - 0.012) for q in range(segs + 1)]
			names.append(chains.add("cl_fp%s%s%d" % (group, code, k), pts, "pelvis"))
		def weigh(p, th, names=names, cth=cth):
			ws = waist if waist is not None else skin.at(p)
			f = min(max((th - cth[0]) / (cth[-1] - cth[0]) * (len(cth) - 1), 0.0), len(cth) - 1.0)
			i = min(int(f), len(cth) - 2); u = f - i
			sp = min(max((att - p.z) / (att - hem), 0.0), 1.0)
			cw = blend(chain_w(names[i], None, sp), chain_w(names[i + 1], None, sp), u)
			return top4(blend(ws, cw, smooth(att + 0.03, att - 0.1, p.z)))
		jg = jag_fn(pi * 1.37 + len(group), jag)
		for li, L in enumerate(layers):
			a, b2 = th0, th1
			if L.get("clip"):
				c = _clip(th0, th1, L["clip"])
				if c is None: continue
				a, b2 = c
			o = off + L.get("out", 0.0); dh = L.get("hem", 0.0)
			zb = lambda th, dh=dh: hem + dh + jg(th)
			cols = max(3, int((b2 - a) / 0.1))
			tag = "%s%s%d" % (group, code, li)
			def body_fn(s, t, a=a, b2=b2, zb=zb, o=o):
				th = a + (b2 - a) * s
				return th, ztop + (zb(th) - ztop) * t ** 1.08, o
			pc, TH = surf("flap_" + tag, L["mat"], R, body_fn, cols, rows, lambda th, z, s, t: (th * 0.3, z))
			for k in range(len(pc.v)): pc.w[k] = weigh(pc.v[k], TH[k])
			if code == "FL": pc.weigh = weigh
			pieces.append(pc)
			if not L.get("trim", True): continue
			hw = L.get("hem_w", 0.06); tm = L.get("trim_mat", "g_trim")
			def hem_fn(s, t, a=a, b2=b2, zb=zb, o=o, hw=hw):
				th = a + (b2 - a) * s
				return th, zb(th) + hw * (1 - t), o + 0.003 + 0.002 * math.sin(math.pi * t)
			pc, TH = surf("fhem_" + tag, tm, R, hem_fn, cols * 2, 1,
			              lambda th, z, s, t, a=a, b2=b2, hw=hw: ((b2 - a) * s * 0.2 / hw * 0.25, t))
			for k in range(len(pc.v)): pc.w[k] = weigh(pc.v[k], TH[k])
			pieces.append(pc)
			ew = L.get("edge", 0.03)
			if ew <= 0: continue
			for side, eth in ((0, a), (1, b2)):
				def edge_fn(s, t, eth=eth, side=side, zb=zb, o=o, ew=ew):
					z = ztop + (zb(eth) - ztop) * t
					dth = ew / max(R.R(z, eth), 0.05)
					th = eth + dth * s if side == 0 else eth - dth * (1 - s)
					return th, z, o + 0.0025 + 0.0015 * math.sin(math.pi * s)
				pc, TH = surf("fedge_%s_%d" % (tag, side), tm, R, edge_fn, 1, rows,
				              lambda th, z, s, t, ew=ew: (z / ew * 0.25, s))
				for k in range(len(pc.v)): pc.w[k] = weigh(pc.v[k], TH[k])
				pieces.append(pc)
	return pieces

def cape(b, R, chains, skin, hem, width=1.15, jag=0.0, out=0.04, n=4, segs=5):
	"""A cape over the back, from the shoulders to `hem`, on its own chains (cl_cape<n>) hung from the upper spine."""
	z0 = b.z_neck - 0.035
	ths = [math.pi - width + 2 * width * i / 14 for i in range(15)]
	jg = jag_fn(3.1, jag)
	def rad(z, th):
		k = smooth(z0, z0 - 0.35, z)
		return max(R.R(z, th) + out, b.r(z0, th) + 0.05) + 0.03 * k + 0.05 * smooth(z0 - 0.3, hem, z)
	def pt(th, z):
		r = rad(z, th) * (1 - 0.18 * smooth(z0 - 0.15, z0 + 0.01, z) * abs(math.sin(th)))   # gathered at the shoulders
		return Vector((math.sin(th) * r, b.ycen(z) - math.cos(th) * r, z))
	att = z0 - 0.1
	cth = [math.pi - width * 0.75 + 1.5 * width * k / (n - 1) for k in range(n)]
	names = [chains.add("cl_cape%d" % k, [pt(th, att + (hem - att) * q / segs) - Vector((math.sin(th), -math.cos(th), 0)) * 0.02 for q in range(segs + 1)], "spine_03")
	         for k, th in enumerate(cth)]
	P = []; UV = []; TH = []
	rows = 12
	for j in range(rows + 1):
		t = j / rows
		row = []; uvr = []
		for th in ths:
			z = z0 + (hem + jg(th) - z0) * t ** 1.1
			row.append(pt(th, z)); uvr.append((th * 0.3, z)); TH.append(th)
		P.append(row); UV.append(uvr)
	pc = Piece("cape", "g_cape"); pc.grid(P, UV)
	for k in range(len(pc.v)):
		p = pc.v[k]; th = TH[k]
		f = min(max((th - cth[0]) / (cth[-1] - cth[0]) * (n - 1), 0.0), n - 1.0)
		i = min(int(f), n - 2); u = f - i
		sp = min(max((att - p.z) / (att - hem), 0.0), 1.0)
		cw = blend(chain_w(names[i], None, sp), chain_w(names[i + 1], None, sp), u)
		pc.w[k] = top4(blend(skin.at(p), cw, smooth(att + 0.03, att - 0.1, p.z)))
	# a trim along the bottom edge
	H = [[pt(th, hem + jg(th) + 0.05) for th in ths], [pt(th, hem + jg(th)) for th in ths]]
	H = [[q + Vector((math.sin(th), -math.cos(th), 0)) * 0.003 for q, th in zip(r, ths)] for r in H]
	tr = Piece("cape_hem", "g_trim"); tr.grid(H, [[(i * 0.6, 0) for i in range(len(ths))], [(i * 0.6, 1) for i in range(len(ths))]])
	for k in range(len(tr.v)):
		th = ths[k % len(ths)]
		f = min(max((th - cth[0]) / (cth[-1] - cth[0]) * (n - 1), 0.0), n - 1.0)
		i = min(int(f), n - 2); u = f - i
		tr.w[k] = top4(blend(chain_w(names[i], None, 1.0), chain_w(names[i + 1], None, 1.0), u))
	return [pc, tr]

def stand_collar(b, top_z, skin, h=0.07, gap=0.42):
	"""A high standing collar, open at the throat."""
	def fn(s, t):
		th = gap + (TAU - 2 * gap) * s
		z = top_z - 0.035 + h * (1 - t)
		return th, z, 0.0
	class Ring:
		def R(self, z, th): return b.r(top_z - 0.02, th) + 0.016 + 0.022 * smooth(top_z - 0.03, top_z + h, z)
		def at(self, th, z, out=0.0):
			r = self.R(z, th) + out
			return Vector((math.sin(th) * r, b.ycen(top_z - 0.02) - math.cos(th) * r, z))
	R = Ring()
	out = []
	for nm, mat, o in (("stand_collar", "g_trim", 0.0), ("stand_lining", "g_inner", -0.004)):
		pc, TH = surf(nm, mat, R, lambda s, t, o=o: fn(s, t)[:2] + (o,), 16, 2, lambda th, z, s, t: (s * 3.0, t))
		for k in range(len(pc.v)): pc.w[k] = top4(skin.at(Vector((pc.v[k].x, pc.v[k].y, min(pc.v[k].z, top_z - 0.01)))))
		out.append(pc)
	return out

# ───────────── outfits ─────────────
PIBO_N = 3   # path samples per shawl control segment
SLEEVES = {   # bag depth at the cuff, side half-width, ease around the arm, cuff opening radius
	"wide": (0.34, 0.1, 0.03, 0.07), "mid": (0.18, 0.085, 0.026, 0.065), "narrow": (0.0, 0.0, 0.018, 0.05),
}

def practice_sleeve(b, side, skin, rolled):
	"""Gather at the elbow, then fold back the cuff or bind the forearm."""
	sl = Sleeve(b, side, extend=-0.012)
	e = sl.t_elbow
	upper = "upperarm_" + sl.s
	lower = "lowerarm_" + sl.s
	out = []
	def rings(mat, profile):
		pc = Piece("sleeve_" + sl.s, mat)
		P = []; UV = []
		for t,r in profile:
			d,g,s = sl.frame(t)
			row = []
			for i in range(16):
				a = TAU*i/16
				fold = math.sin(5*a+11*t)*0.004*smooth(0.25, e, t) if mat=="g_outer" else 0
				row.append(sl.center(t) + (s*math.sin(a)-g*math.cos(a))*(r+fold))
			P.append(row); UV.append([(i/16,t) for i in range(16)])
		pc.grid(P, UV, wrap=True, flip=True)
		for j,(t,r) in enumerate(profile):
			w = blend({upper:1}, {lower:1}, smooth(e-0.09,e+0.09,t))
			for i in range(16):
				k = j*16+i
				pc.w[k] = top4(blend(skin.at(pc.v[k]),w,smooth(0,0.37,t))) if t<0.37 else w
		out.append(pc)
	end = e+0.09 if rolled else e+0.15
	rings("g_outer", [(0,0.051),(0.14,0.082),(0.26,0.088),(e-0.14,0.08),
	                  (e-0.07,0.073),(e-0.04,0.082),(e,0.077),(end-0.04,0.083),(end,0.061)])
	if rolled:
		rings("g_inner", [(end-0.04,0.084),(end-0.025,0.087),(end+0.025,0.077),(end+0.03,0.05)])
		rings("g_sash", [(0.86,0.047),(0.99,0.036)])
	else:
		rings("g_sash", [(end-0.012,0.069),(end+0.03,0.062),(0.89,0.044),(1,0.036)])
		for t,r in [(end+0.03,0.064),(0.86,0.051),(0.95,0.042)]:
			rings("g_inner", [(t,r),(t+0.012,r-0.001)])
	return out


def dress(body_obj, arm, spec):
	b = Body(body_obj, arm)
	coll = body_obj.users_collection[0]
	chains = Chains(arm)
	trunk_skin = Skinner(b, b.trunk & (b.co[:, 2] > b.z_ankle + 0.05))
	all_skin = Skinner(b, b.visible)
	pieces = []
	hero = spec.get("hero", False)
	training = spec.get("training", False)
	kind = spec.get("kind", "robe")
	z_chest = b.z_chest
	sash_w = spec.get("sash_w", 0.075)
	top_z = b.z_neck + (0.028 if training else 0.012)

	def skirt_chains(R, z0, n=16, segs=4):
		names = []
		for i in range(n):
			th = TAU * i / n
			pts = [R.at(th, z0 + (R.hem + 0.02 - z0) * k / segs, -0.02) for k in range(segs + 1)]
			names.append(chains.add("cl_skirt%d" % i, pts, "pelvis"))
		return names

	def skirt_weigh(R, z0, names, skin=trunk_skin):
		n = len(names)
		def w(p, th):
			ws = skin.at(p)
			if th is None: th = math.atan2(p.x, -(p.y - b.ycen(p.z)))
			f = (th % TAU) / TAU * n; i = int(f) % n; u = f - int(f)
			sp = min(max((z0 - p.z) / (z0 - R.hem), 0.0), 1.0)
			cw = blend(chain_w(names[i], None, sp), chain_w(names[(i + 1) % n], None, sp), u)
			return top4(blend(ws, cw, smooth(z0 + 0.04, z0 - 0.12, p.z)))
		return w

	trunk_w = lambda p, th: top4(trunk_skin.at(p))

	def hem_of(default):
		if "hem_k" in spec: return b.z_knee + spec["hem_k"]
		return spec.get("hem", default)
	jag = spec.get("jag", 0.0)
	vest = spec.get("vest", False)
	trim_w = spec.get("trim_w", 0.06)
	edge = spec.get("edge", 0.03)
	if kind in ("robe", "aoqun"):
		# a wrap-collar robe (or, for aoqun, a jacket to mid-thigh over a mamian skirt), cinched by the sash;
		# below the sash it is cut into slit panels
		hem = hem_of(0.1 if kind == "robe" else b.z_hip - 0.2)
		sash_z = b.z_hip + spec.get("sash_up", 0.1)
		# A common waist bind keeps the band, knot, ties and flap roots together
		# through the retargeted hip tilt. Blend back to the body up the chest.
		waist = None
		if training:
			waist = {"pelvis":0.55, "spine_01":0.45}
			def trunk_w(p, th):
				k = smooth(sash_z+0.05, sash_z+0.15, p.z)
				return top4(blend(waist, trunk_skin.at(p), k))
		apex_z = top_z - 0.38*(top_z-sash_z) if training else z_chest + 0.03
		outer = Robe(b, top_z, apex_z, 0 if training else -0.3, hem, ease=spec.get("ease", 0.022 if kind == "robe" else 0.05), flare=spec.get("flare", 0.14 if kind == "robe" else 0.22),
		             sash_z=sash_z, folds=spec.get("folds", 0.035),
		             pleats=spec.get("pleats", 0), base=0.017)
		if training:
			# Allow the front panel to clear the knee on the leading leg.
			outer.rr += (np.clip((sash_z - outer.Z) / 0.18, 0, 1) * 0.015)[:, None]
		cut = sash_z - 0.03
		lay = LAYOUTS[spec.get("layout", "slit4")]
		front_edge = [t for c, t, _, _ in lay if c == "FL"]
		if training:
			# Put the seam at the back. The shader draws the crossing lapel and
			# crest directly on the tunic, so neither can lift off the chest.
			tunic = outer.piece("robe", "g_tunic", weigh=trunk_w, bot=cut, rows=18, cols=48, rng=(-math.pi, math.pi))
			tunic.uv = [(th/0.3, (top_z-z)/(top_z-sash_z)) for th,z in tunic.uv]
			pieces.append(tunic)
		else:
			pieces.append(outer.piece("robe", "g_outer", weigh=trunk_w, bot=cut, rows=10, cols=32))
			pieces.append(outer.band_top("collar", "g_trim", 0.05, weigh=trunk_w))
			pieces.append(outer.band_closure("closure", "g_trim", 0.042, weigh=trunk_w, bot=sash_z, th_end=front_edge[0] if front_edge else None))
		layers = [dict(mat="g_outer", hem_w=trim_w, edge=edge, trim=not training)]
		if spec.get("hide_skirt"):
			layers.append(dict(mat="g_leather", out=0.024, hem=0.105, hem_w=0.03, edge=0.024, trim_mat="g_leather_trim"))
		if spec.get("jacket"):
			# Cut the pleated skirt and overlapping jacket on the same panel chains.
			layers[0]["mat"] = "g_skirt"
			layers.append(dict(mat="g_outer", out=0.021, hem=b.z_hip-0.18-hem, hem_w=0.036, edge=0.019))
		if vest:   # a sheer sleeveless over-robe, open down the front
			layers.append(dict(mat="g_gauze", out=0.012, hem=-0.03, clip=(0.62, TAU - 0.62), trim=True, hem_w=0.035, edge=0.022, trim_mat="g_gauze_trim"))
			pieces.append(outer.piece("vest", "g_gauze", weigh=trunk_w, bot=cut, rows=6, cols=22, rng=(0.62, TAU - 0.62), out=0.012))
		# Short tails hang from the pelvis, clear of the thigh weights at the waist.
		pieces += flaps(outer, "a", spec.get("layout", "slit4"), sash_z + 0.02, hem, chains, trunk_skin, layers,
		               attach=b.z_hip+0.02 if training else None, waist=waist, jag=jag, segs=2 if training and hem>b.z_knee else 4)
		if spec.get("tassets"):   # hide or lacquer tassets over the robe, hanging from the belt
			tz = b.z_knee + spec["tassets"]
			tR = Robe(b, top_z, apex_z, -0.3, tz, ease=spec.get("ease", 0.022) + 0.02, flare=0.2, sash_z=sash_z, folds=0.0)
			pieces += flaps(tR, "t", "tasset", sash_z + 0.02, tz, chains, trunk_skin,
			                [dict(mat="g_leather", hem_w=0.035, edge=0.018, trim_mat="g_leather_trim")], jag=spec.get("tasset_jag", 0.03), gap=0.5, rows=5)
		if not training:
			inner = Robe(b, top_z - 0.004, apex_z + 0.085, -0.14, sash_z - 0.05, ease=0.007, flare=0.0, folds=0.0, open_w=0.75)
			pieces.append(inner.piece("inner", "g_inner", rows=4, cols=20, weigh=trunk_w))
			pieces.append(inner.band_top("inner_collar", "g_inner", 0.03, out=0.007, weigh=trunk_w))
		if kind == "aoqun":   # the skirt below the jacket
			sk = Robe(b, sash_z, 0, 0, spec.get("skirt_hem", 0.03), ease=0.03, flare=spec.get("skirt_flare", 0.16), sash_z=sash_z, folds=0.02,
			          flat=True, pleats=spec.get("skirt_pleats", 13))
			pieces += flaps(Under(sk, outer, gap=0.014), "b", "mamian", sash_z - 0.01, sk.hem, chains, trunk_skin,
			                [dict(mat="g_skirt", hem_w=0.05, edge=0.025)], attach=sash_z - 0.06)
		sash_R = outer
		hide_lo = 0 if training else sash_z - 0.02
		hide_hi = apex_z + (-0.045 if training else 0.06)
	else:   # ruqun: short wrap top under a chest-high mamian skirt (two overlapping aprons, pleated at the sides)
		sash_z = z_chest - 0.01
		apex_z = z_chest + 0.06
		top = Robe(b, top_z, apex_z, -0.26, sash_z - 0.06, ease=0.018, flare=0.0, folds=0.0, base=0.017)
		pieces.append(top.piece("top", "g_outer", rows=6, weigh=trunk_w))
		pieces.append(top.band_top("collar", "g_trim", 0.045, weigh=trunk_w))
		inner = Robe(b, top_z - 0.004, apex_z + 0.07, -0.12, sash_z - 0.06, ease=0.007, flare=0.0, folds=0.0, open_w=0.75)
		pieces.append(inner.piece("inner", "g_inner", rows=3, cols=20, weigh=trunk_w))
		pieces.append(inner.band_top("inner_collar", "g_inner", 0.028, out=0.007, weigh=trunk_w))
		skirt = Robe(b, sash_z + sash_w * 0.5 - 0.005, 0, 0, hem_of(0.015), ease=0.04, flare=spec.get("flare", 0.12),
		             folds=0.03, flat=True, hang=True, pleats=spec.get("pleats", 13))
		# the skirt follows the body down to the hips (so a bow or a lean takes it along) and hangs below
		pieces += flaps(skirt, "a", "mamian", skirt.top_z, skirt.hem, chains, trunk_skin,
		                [dict(mat="g_skirt", hem_w=trim_w * 0.85, edge=0.025)], attach=b.z_hip + 0.02, jag=jag, rows=11)
		if vest:
			layers = [dict(mat="g_gauze", out=0.012, hem=0.12, clip=(0.62, TAU - 0.62), trim=True, hem_w=0.03, edge=0.02, trim_mat="g_gauze_trim")]
			pieces += flaps(skirt, "v", "mamian", skirt.top_z, skirt.hem, chains, trunk_skin, layers, attach=b.z_hip + 0.02)
		sash_R = skirt
		hide_lo = sash_z - 0.02
		hide_hi = apex_z + 0.05
	if spec.get("collar") == "stand":
		pieces += stand_collar(b, top_z, trunk_skin)

	dom = b.dom
	# sash, knot and ribbons
	sz = sash_z if kind == "robe" else sash_z + sash_w * 0.5 - 0.005
	sash_out = 0.018 + (0.016 if vest else 0.0) + (0.024 if spec.get("tassets") else 0.0)
	sash_mat = "g_leather" if spec.get("belt") else "g_sash"
	pieces.append(sash_R.band_rows("sash", sash_mat, sz - sash_w * 0.5, sz + sash_w * 0.5, out=sash_out, weigh=trunk_w))
	kth = spec.get("knot_th", 0.12)
	K = sash_R.at(kth, sz, sash_out + 0.008)
	rad = Vector((math.sin(kth), -math.cos(kth), 0)); tan = Vector((math.cos(kth), math.sin(kth), 0))
	size = 0.58 if training else 1.0
	for side in (-1, 1):
		loop = [K + tan * side * size * (0.04 + 0.038 * math.cos(a)) + Vector((0, 0, size * 0.026 * math.sin(a))) + rad * (0.008 * math.cos(a) + 0.004)
		        for a in [TAU * k / 8 for k in range(9)]]
		if spec.get("belt"): break
		pc = strip("knot%d" % side, "g_sash", loop, [0.032] * len(loop), [rad] * len(loop), 4.0)
		for k in range(len(pc.v)): pc.w[k] = trunk_w(K, None)
		pieces.append(pc)
	L = spec.get("ribbons", 0.5)
	if L > 0:
		for side, dth, ln in ((-1, -0.05, L), (1, 0.06, L * 0.85)):
			th = kth + dth
			n = 10 if training else 6
			pts = []; nrm = []
			for k in range(n + 1):
				z = sz - 0.02 - ln * k / n
				out = sash_out - 0.002 + 0.02 * k / n
				if training:
					th = kth + dth*(1+2*k/n)
					out = sash_out + 0.020
				pts.append(sash_R.at(th, z, out)); nrm.append(Vector((math.sin(th), -math.cos(th), 0)))
			cpts = [pts[0], pts[n // 4], pts[n // 2], pts[3 * n // 4], pts[n]]
			cn = None if training else chains.add("cl_ribbon%d" % (0 if side < 0 else 1), cpts, "pelvis")
			rw = spec.get("ribbon_w", 0.042)
			wd = [rw * (1.0 - 0.55 * smooth(0.6, 1.0, k / n) if jag else 1.0) for k in range(n + 1)]
			pc = strip("ribbon%d" % side, "g_sash", pts, wd, nrm, 4.0)
			for k in range(0 if training else len(pc.v)):
				sp = (k % (n + 1)) / n
				pc.w[k] = top4(blend(trunk_w(pts[0], None), chain_w(cn, None, sp), smooth(0.0, 0.12, sp)))
			pieces.append(pc)
	if spec.get("jade", False):
		th = -0.83 if hero else 0.8
		z0 = sz - sash_w * 0.5
		top_p = sash_R.at(th, z0, sash_out - 0.004)
		# hang clear of the flaring skirt below
		lay_out = 0.035 + (0.016 if vest else 0.0) + (0.03 if spec.get("tassets") else 0.0)
		cord = [sash_R.at(th, z0 - 0.14 * k / 6, sash_out - 0.004 + (lay_out - sash_out + 0.004) * smooth(0, 6, k)) for k in range(7)]
		disc_c = cord[-1] + Vector((0, 0, -0.03))
		tail = [sash_R.at(th, disc_c.z - 0.03 - 0.11 * k / 6, lay_out + 0.004) for k in range(7)]
		cn = chains.add("cl_jade", [top_p, cord[-1], tail[-1]], "pelvis")
		rad = Vector((math.sin(th), -math.cos(th), 0))
		pc = strip("cord", "g_sash", cord, [0.006] * 7, [rad] * 7, 4.0)
		for k in range(len(pc.v)): pc.w[k] = chain_w(cn, None, (k % 7) / 6 * 0.5)
		pieces.append(pc)
		pc = strip("tassel", "g_sash", tail, [0.012 + 0.012 * k / 6 for k in range(7)], [rad] * 7, 8.0)
		for k in range(len(pc.v)): pc.w[k] = chain_w(cn, None, 0.5 + (k % 7) / 6 * 0.5)
		pieces.append(pc)
		up = Vector((0, 0, 1)); side_v = rad.cross(up)
		P = []; UV = []
		for j in range(3):
			rr = 0.03 * (j / 2)
			P.append([disc_c + (side_v * math.cos(TAU * i / 8) + up * math.sin(TAU * i / 8)) * max(rr, 0.006 if j else 0.0) + rad * 0.004 * math.cos(j / 2 * 1.5) for i in range(8)])
			UV.append([(0.5 + 0.5 * math.cos(TAU * i / 8) * j / 2, 0.5 + 0.5 * math.sin(TAU * i / 8) * j / 2) for i in range(8)])
		pc = Piece("jade", "g_jade"); pc.grid(P, UV, wrap=True)
		for k in range(len(pc.v)): pc.w[k] = {cn[0]: 0.3, cn[1]: 0.7}
		pieces.append(pc)

	if training:
		# Use the same interpolation as the front flap across each ribbon row.
		panel = next(pc for pc in pieces if pc.name == "flap_aFL0")
		for pc in pieces:
			if not pc.name.startswith("ribbon"): continue
			count = len(pc.v)//3
			for j in range(count):
				p = pc.v[j+count]
				th = math.atan2(p.x, -(p.y-b.ycen(p.z)))
				pc.w[j] = pc.w[j+count] = pc.w[j+2*count] = panel.weigh(p, th)
	# sleeves
	sleeves = spec.get("sleeves", "wide")
	if training:
		for side in (1, -1):
			pieces += practice_sleeve(b, side, all_skin, sleeves == "rolled")
	elif sleeves != "none":
		bag, width, ease, cuff = SLEEVES[sleeves]
		for side in (1, -1):
			sl = Sleeve(b, side, bag=max(bag, 0.0) if bag > 0 else 0.07, width=max(width, 0.07), ease=ease, cuff=cuff)
			if bag <= 0: sl.bag = sl.radii(1.0)[0]; sl.width = sl.radii(1.0)[0]
			pieces += sl.pieces("g_outer", "g_trim", "g_inner", chains, all_skin)
			if spec.get("bracers"):   # wrist guard laced over the sleeve, from mid-forearm to the cuff
				t0 = sl.t_elbow + (1 - sl.t_elbow) * 0.3; nphi = 10
				P = []; UV = []
				for j in range(5):
					t = t0 + (0.97 - t0) * j / 4
					P.append([sl.point(t, TAU * i / nphi, 0.011 + 0.003 * math.sin(math.pi * j / 4)) for i in range(nphi)])
					UV.append([(i / nphi, t * 3.0) for i in range(nphi)])
				pc = Piece("bracer_" + sl.s, "g_leather"); pc.grid(P, UV, wrap=True, flip=True)
				for k in range(len(pc.v)): pc.w[k] = {"lowerarm_" + sl.s: 1.0}
				pieces.append(pc)
				if hero:
					for mid, half, mat in [(t0+0.02,0.018,"g_trim"),(t0+0.04,0.005,"g_gold"),
					                       (0.875,0.008,"g_trim"),(0.94,0.006,"g_gold"),(0.96,0.013,"g_trim")]:
						ts = [mid-half, mid+half]
						P = [[sl.point(t, TAU*i/nphi, 0.017) for i in range(nphi)] for t in ts]
						pc = Piece("bracer_band",mat); pc.grid(P, UV[:2], wrap=True, flip=True)
						pc.w = [{"lowerarm_"+sl.s:1.0}] * len(pc.v)
						pieces.append(pc)
	if spec.get("bracers") and sleeves == "none":
		# leather wrist guards from mid-forearm to the wrist, over a narrow sleeve or the bare arm
		def fore_t(i):
			d = dom[i]
			if not d.startswith("lowerarm"): return -1.0
			E, W = b.bone["lowerarm_" + d[-1]]
			return (Vector(b.co[i]) - E).dot(W - E) / (W - E).length_squared
		ft = [fore_t(i) for i in range(len(b.co))]
		bo = 0.012
		pieces.append(shell(b, "bracers", "g_leather", lambda i: 0.38 < ft[i] < 1.02, bo, smooth_it=10))

	# shawl (pibo): over the upper back, across both forearms, hanging at the sides
	if spec.get("pibo", False):
		zb = z_chest + 0.03
		yb = b.ycen(zb) + b.r(zb, math.pi) + 0.035
		path = []
		for side in (-1, 1):
			s = "l" if side > 0 else "r"
			E = b.bone["lowerarm_" + s][0]
			pts = [Vector((0, yb, zb)), Vector((side * 0.16, yb - 0.01, zb - 0.02)), Vector((side * 0.27, b.ycen(zb) + 0.05, zb - 0.1)),
			       E + Vector((side * 0.05, 0.03, 0.03)), E + Vector((side * 0.07, -0.03, -0.12)), E + Vector((side * 0.09, -0.06, -0.4)),
			       E + Vector((side * 0.1, -0.07, -0.72))]
			path.append(catmull(pts, PIBO_N))
		full = list(reversed(path[0][1:])) + path[1]
		mid = len(path[0]) - 1
		nrm = []
		for p in full:
			c = Vector((0, b.ycen(min(p.z, 1.6)), p.z))
			o = p - c; o.z = 0
			nrm.append(o.normalized() if o.length > 1e-4 else Vector((0, 1, 0)))
		widths = [0.26 - 0.1 * abs(i - mid) / mid for i in range(len(full))]
		pc = strip("pibo", "g_gauze", full, widths, nrm, 2.0)
		# chains on both hanging ends, from the elbow down
		hang = {}
		for side, pth in ((-1, path[0]), (1, path[1])):
			s = "l" if side > 0 else "r"
			k0 = 3 * PIBO_N   # index of the elbow control point (3rd segment end)
			seg = pth[k0:]
			cps = [seg[int(i * (len(seg) - 1) / 5)] for i in range(6)]
			hang[side] = (chains.add("cl_pibo_" + s, cps, "lowerarm_" + s), k0, len(pth) - 1)
		n = len(full)
		for k in range(len(pc.v)):
			i = k % n
			p = pc.v[k]
			if i < mid: side = -1; pi = mid - i
			else: side = 1; pi = i - mid
			names, k0, last = hang[side]
			if pi <= k0 - 2:
				pc.w[k] = top4(all_skin.at(p))
			else:
				sp = max(0.0, (pi - k0) / (last - k0))
				pc.w[k] = top4(blend(all_skin.at(p), chain_w(names, None, sp), smooth(k0 - 2, k0 + 1, pi)))
		pieces.append(pc)

	if spec.get("cape"):
		pieces += cape(b, sash_R if kind != "ruqun" else top, chains, trunk_skin, spec["cape"], width=spec.get("cape_w", 1.15), jag=spec.get("cape_jag", jag))
	if spec.get("fur"):
		# a beast-pelt mantle over the shoulders and upper back
		sh_z = b.bone["upperarm_l"][0].z
		def furpick(i):
			d = dom[i]; z = b.co[i][2]
			if d.startswith("upperarm"): return z > sh_z - 0.05
			return d.startswith(("clavicle", "spine_03", "neck")) and z > b.z_chest - 0.04 and z < top_z - 0.01
		pieces.append(shell(b, "fur", "g_fur", furpick, 0.05, grow=lambda c: 0.025 * smooth(b.z_chest, sh_z + 0.02, c[2]), smooth_it=14))

	# feet and legs
	if spec.get("boots", True):
		# under trousers ankle boots; under a long robe or skirt tall boots to the knee, so a stride shows boot, not a gap
		# (trousers tuck into the boot: it overlaps their hem and sits a little wider)
		pants = spec.get("pants", False)
		top = b.z_ankle + 0.21 if pants else b.z_knee - 0.03
		pieces.append(shell(b, "boots", "g_boots", lambda i: (dom[i].startswith(("foot", "ball", "calf"))) and b.co[i][2] < top, (0.019 if training else 0.032) if pants else 0.022, smooth_it=8 if training else 24))
	# trousers for everyone: full-length for trouser outfits, from inside the knee boot up under a robe or skirt,
	# so a kick, a stride or a cross-legged sit shows cloth legs instead of a gap (the bare legs stay hidden)
	full = spec.get("pants", False)
	lo = b.z_ankle + 0.1 if full else b.z_knee - 0.12
	def trouser_ease(z):
		if training: return 0.026 * smooth(b.z_hip, b.z_knee, z) * smooth(lo, lo+0.15, z)
		return 0.012 * smooth(b.z_knee + 0.1, b.z_ankle + 0.15, z) if full else 0.0
	pieces.append(shell(b, "pants", "g_pants", lambda i: dom[i].startswith(("thigh", "calf", "pelvis")) and lo < b.co[i][2] < b.z_hip + 0.08, 0.012 if full else 0.008,
	                    grow=lambda c: trouser_ease(c[2])))

	if spec.get("wraps"):   # cloth bindings round the shins, over the trousers
		wl, wh = b.z_ankle + 0.17, b.z_knee - 0.03
		pieces.append(shell(b, "wraps", "g_wrap", lambda i: dom[i].startswith("calf") and wl < b.co[i][2] < wh, 0.03,
		                    grow=lambda c: 0.012 * smooth(b.z_knee + 0.1, b.z_ankle + 0.15, c[2]), smooth_it=10))

	# hide body skin that the clothes always cover
	# legs under a long robe, a skirt or trousers: the low-poly legs would poke through the cloth when striding
	legs_hidden = True
	g = body_obj.vertex_groups["body"]
	hide = [i for i in range(len(b.co)) if (b.trunk[i] and dom[i].startswith(("pelvis", "spine", "clavicle")) and hide_lo < b.co[i][2] < hide_hi)
	        or (sleeves != "none" and dom[i].startswith("upperarm"))   # sleeves always cover the upper arm
	        or (spec.get("boots", True) and dom[i].startswith(("foot", "ball")))   # the low-poly body's toes would poke through
	        or (legs_hidden and dom[i].startswith(("thigh", "calf")) and (hero or b.co[i][2] > b.z_ankle + 0.06))]
	g.remove(hide)

	if spec.get("hair"):
		import hair as hairmod
		if training:
			import portrait
			pieces.append(portrait.head(b, hairmod.Head(b), spec["female"]))
		pieces += hairmod.make(b, chains, spec["hair"])   # the scalp stays under the cap: the game measures the skull for hats and masks

	# the parametric surfaces are wound inconsistently: turn each to face away from the body's centre line, or
	# the game shades its outside as the dark inside of a fold and the AO bake records the inside
	for pc in pieces:
		if pc.name.startswith(("sleeve_", "cuff_", "innercuff_", "bracer_", "boots", "pants", "bracers", "fur", "wraps")) or pc.mat in ("g_hair", "g_beard"):
			continue
		tot = 0.0
		for f in pc.faces:
			a, b2, c = pc.v[f[0]], pc.v[f[1]], pc.v[f[2]]
			n = (b2 - a).cross(c - a)
			cen = (a + b2 + c) / 3
			rad = Vector((cen.x, cen.y - b.ycen(min(max(cen.z, 0.0), 1.6)), 0))
			tot += n.x * rad.x + n.y * rad.y
		if tot < 0: pc.faces = [tuple(reversed(f)) for f in pc.faces]

	chains.commit()
	obs = [pc.build(arm, coll) for pc in pieces]
	for o in obs:   # body-copy shells come in at body resolution: thin them to the low-poly budget
		if o.name.startswith(("boots", "pants", "bracers", "fur", "wraps")):
			m = o.modifiers.new("lp", "DECIMATE"); m.decimate_type = "COLLAPSE"; m.ratio = 0.32 if hero else 0.12
			bpy.context.view_layer.objects.active = o
			bpy.ops.object.modifier_move_to_index(modifier="lp", index=0)
			bpy.ops.object.modifier_apply(modifier="lp")
	# sheer layers are a mesh of their own: the AO bake must not see them (they'd darken the robe beneath)
	def join(group, name):
		if not group: return None
		bpy.ops.object.select_all(action="DESELECT")
		for o in group: o.select_set(True)
		bpy.context.view_layer.objects.active = group[0]
		bpy.ops.object.join()
		ob = bpy.context.view_layer.objects.active
		ob.name = name
		return ob
	sheer = [o for o in obs if o.data.materials[0].name.startswith("g_gauze")]
	g_ob = join([o for o in obs if o not in sheer], "garments")
	join(sheer, "garments_sheer")
	return g_ob
