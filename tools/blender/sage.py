"""The Carved Sage: sculpts the colossus of the Cliff of the Carved Sage out of solid fields and writes assets/models/sage/sage.glb.

    blender -b --python tools/blender/sage.py [-- preview.png]

Looked at while modelling: the Leshan Giant Buddha (a figure left standing in a bay of the cliff, rows of curls, long ears) and
the Vairocana of Fengxian Temple at Longmen (robe folds hanging in bows, a halo of petals and flames cut into the rock behind).
Metres, in the statue's own frame: x to its left (the viewer's right), y up, z out of the cliff; it sits 44 m tall.
Vertex colours: red = how open the spot lies (occlusion), green = how finely it is dressed (0 raw rock, 1 smooth), blue = hollow (1) or edge (0)."""
import sys, os, numpy as np, bpy, openvdb as vdb
F = np.float32
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def smin(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ell(p, c, r):
    x, y, z = p[0] - c[0], p[1] - c[1], p[2] - c[2]
    k0 = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2); k1 = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-5)
def cap(p, a, b, ra, rb, flat=1.0):
    ab = [b[i] - a[i] for i in range(3)]; q = [p[i] - a[i] for i in range(3)]; q[2] = q[2]
    t = np.clip((q[0] * ab[0] + q[1] * ab[1] + q[2] * ab[2]) / (ab[0] ** 2 + ab[1] ** 2 + ab[2] ** 2), 0, 1)
    return np.sqrt((q[0] - ab[0] * t) ** 2 + (q[1] - ab[1] * t) ** 2 + (q[2] - ab[2] * t) ** 2) - (ra + (rb - ra) * t), t
def chain(p, pts, rad, k=0.12):
    d = None
    for i in range(len(pts) - 1):
        e = cap(p, pts[i], pts[i + 1], rad[i], rad[i + 1])[0]; d = e if d is None else smin(d, e, k)
    return d
def box(p, c, h, r): q = [np.abs(p[i] - c[i]) - h[i] + r for i in range(3)]; return np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - r
def ridge(v, w=0.24): f = v - np.floor(v); return np.exp(-((f - 0.5) / w) ** 2)      # cords of cloth, one to each whole number
def rough(p, f): return np.sin(p[0] * f + 1.3 * np.sin(p[1] * f * 0.7)) * np.sin(p[1] * f * 1.1 + np.sin(p[2] * f * 0.9)) * np.sin(p[2] * f + 0.7)

# ───────────── the figure ─────────────
def body(p):
    x, y, z = p
    d = smin(ell(p, (0, 14.5, -0.3), (9.4, 9.2, 6.6)), ell(p, (0, 22.4, -0.4), (10.2, 7.0, 6.0)), 3.0)
    d = smin(d, cap(p, (-8.4, 25.6, -0.8), (8.4, 25.6, -0.8), 3.1, 3.1)[0], 2.6)
    d = smin(d, cap(p, (0, 26, -0.8), (0, 30, -0.2), 4.2, 2.9)[0], 1.6)
    for s in (-1, 1): d = smin(d, ell(p, (s * 4.0, 22.6, 3.4), (4.0, 2.9, 2.4)), 1.6)
    up = smin(cap(p, (-10.0, 25.0, -0.6), (-14.2, 16.4, 2.0), 3.1, 2.7)[0], cap(p, (10.0, 25.0, -0.6), (13.8, 15.8, 2.6), 3.1, 2.8)[0], 0.5)
    d = smin(d, up, 1.3)
    d = smin(d, ell(p, (0, 20, -7), (12, 15, 5)), 2.0)                      # the back never left the cliff
    # the robe over chest and arms: cords hanging in bows from shoulder to shoulder, an open neck with a broad hem
    neck = y - 0.17 * x ** 2; bow = y - 0.052 * x ** 2 - 0.35 * np.sin(x * 0.45)
    front = ss(-3.0, 0.5, z); skin = ss(20.2, 20.9, neck) * front * ss(9.5, 7.5, np.abs(x))
    d = d - 0.34 * ridge(bow / 1.45) * front * (1 - skin) * ss(8.5, 11.0, y) + 0.32 * skin
    d = d - 0.42 * np.exp(-((neck - 20.3) / 0.42) ** 2) * front * ss(9.5, 7.5, np.abs(x)) * ss(15, 18, y)
    under = y - 21.7 - 0.42 * x                                            # the under-robe, tied across the chest
    d = d - (0.16 * ss(0.2, -0.2, under) + 0.2 * np.exp(-((under) / 0.28) ** 2)) * skin * ss(26, 24.5, y)
    # legs crossed under the cloth, its cords running round the knees
    leg = None
    for s in (-1, 1):
        a = cap(p, (s * 4.5, 9.2, 0.5), (s * 15.2, 8.7, 6.0), 3.9, 3.3)[0]; b = cap(p, (s * 15.2, 8.5, 6.4), (-s * 2.5, 8.2, 10.6), 3.1, 2.5)[0]
        e = smin(a, b, 1.6); q = np.sqrt((x - s * 17.5) ** 2 + 1.7 * (y - 7.0) ** 2 + 0.8 * (z - 7.0) ** 2)
        e = e - 0.27 * ridge(q / 1.55 + 0.15 * np.sin(y), 0.23) * ss(2.0, 4.0, q); leg = e if leg is None else smin(leg, e, 0.8)
    d = smin(d, leg, 1.2)
    foot = chain(p, [(-6.5, 10.2, 9.6), (-3.2, 10.8, 11.2), (0.2, 10.6, 12.2)], [1.2, 1.35, 0.9]); d = smin(d, foot, 0.25)
    # forearms in wide sleeves, the cloth falling from them
    fr, tr = cap(p, (-14.2, 16.4, 2.0), (-13.1, 22.4, 7.0), 2.5, 1.75); fr = fr - 0.24 * ridge(tr * 4.6 + 0.1 * x, 0.25)
    fl, tl = cap(p, (13.8, 15.8, 2.6), (8.0, 13.2, 9.6), 2.6, 1.9); fl = fl - 0.24 * ridge(tl * 5.2, 0.25)
    d = smin(d, smin(fr, fl, 0.3), 0.7)
    for a, b, r0, r1 in (((-14.2, 17.0, 3.4), (-15.2, 10.4, 5.4), 2.3, 2.7), ((12.6, 14.6, 5.4), (13.6, 10.2, 7.2), 2.2, 2.4)):
        e = cap(p, a, b, r0, r1)[0]; d = smin(d, e - 0.17 * np.sin(x * 3.4 + z * 2.6 + 0.5 * np.sin(y)), 1.3)
    for a, r in (((-13.1, 22.6, 7.1), 2.05), ((7.8, 13.2, 9.8), 2.15)): d = smin(d, ell(p, a, (r, r * 0.62, r) if r < 2.1 else (0.9, r, r)), 0.2)   # cuffs
    d = np.maximum(d, 6.0 - y)
    # the hem laid in pleats over the edge of the throne
    rr = (np.sqrt((x / 20.0) ** 2 + ((z - 1.5) / 14.0) ** 2) - 1) * 15.5; pl = np.sin(x * 1.75 + 0.7 * np.sin(x * 0.5)); wide = ss(12.5, 9.5, np.abs(x))
    low = 2.5 + 0.02 * x ** 2 + 0.6 * np.abs(np.sin(x * 0.875 + 0.35 * np.sin(x * 0.5))); out_ = 1.35 + 0.35 * ss(6.6, 5.0, y) + 0.3 * pl * ss(7.2, 5.6, y) + 0.17 * np.exp(-((y - low - 0.55) / 0.22) ** 2)
    hem = np.maximum(np.maximum(rr - out_ * wide + 3.0 * (1 - wide), y - 7.6 + 0.9 * ss(-3.0, 0.5, rr)), 4.0 - z) * 0.85
    d = smin(d, smax(hem, low - y, 0.25), 0.5)
    return smin(d, throne(p), 0.25) + 0.05 * rough(p, 1.1)

def throne(p):
    x, y, z = p; u = np.arctan2((z - 1.5) / 14.0, x / 20.0); rr = np.sqrt((x / 20.0) ** 2 + ((z - 1.5) / 14.0) ** 2); r = (rr - 1) * 15.5
    prof = np.where(y < 1.3, 1.3, np.where(y < 2.1, -0.9 + 0.5 * (y - 1.3), -1.2 + 0.42 * (y - 2.1)))
    def row(n, off, y0, y1, amp, tip):
        c = (u / (2 * np.pi) * n + off); f = 2 * (c - np.floor(c)) - 1; top = y1 - tip * np.abs(f) ** 1.7
        t = np.clip((y - y0) / (y1 - y0), 0, 1); leaf = np.sqrt(np.maximum(0, 1 - f ** 2)) * np.sin(np.pi * (0.16 + 0.72 * t)) + 0.16 * np.exp(-(f / 0.09) ** 2) - 0.1 * np.exp(-((np.abs(f) - 0.62) / 0.08) ** 2)
        return amp * leaf * ss(0.12, -0.12, y - top) * ss(-0.1, 0.25, y - y0)
    rel = np.maximum(row(26, 0.0, 2.2, 5.6, 1.35, 1.5), 0.55 * ss(3.4, 4.2, y) + row(26, 0.5, 3.1, 6.3, 1.0, 1.3)) - 0.0
    rel = rel + np.where(y < 1.2, 0.16 * np.sin(u * 60) * ss(0.25, 0.4, y) * ss(1.0, 0.85, y), 0)
    return np.maximum((r - prof - rel) * 0.8, y - 6.15)

# ───────────── the head: 10 m from chin to crown (own frame: the chin at y 0) ─────────────
def skull(p):
    d = smin(ell(p, (0, 5.8, -0.1), (3.95, 4.4, 4.35)), ell(p, (0, 2.95, 0.75), (3.3, 3.0, 3.15)), 1.7)
    for s in (-1, 1): d = smin(d, ell(p, (s * 1.85, 3.1, 2.3), (1.45, 1.4, 1.35)), 0.9)
    return smin(d, ell(p, (0, 0.85, 2.75), (1.15, 0.85, 0.95)), 0.8)
def front(x, y):
    z = np.full(1, 9.0, F)
    for _ in range(60): z = z - 0.7 * skull([np.full(1, x, F), np.full(1, y, F), z])
    return float(z[0])
def on(x, y, dz=0.0): return (x, y, front(x, y) + dz)
def arc(pts, dz): return [on(x, y, dz) for x, y in pts]
def curls():
    out = []
    for c, r, n, ush in (((0, 5.8, -0.1), (4.12, 4.57, 4.52), 620, False), ((0, 10.1, -0.5), (2.35, 2.15, 2.4), 170, True)):
        for i in range(n):
            yy = 1 - 2 * (i + 0.5) / n; a = i * 2.399963; q = np.sqrt(1 - yy * yy); v = (c[0] + r[0] * q * np.cos(a), c[1] + r[1] * yy, c[2] + r[2] * q * np.sin(a))
            if ush: ok = v[1] > 9.6
            else: ok = v[1] > hairline(v[0], v[2]) + 0.3 and (v[0] / 2.2) ** 2 + ((v[2] + 0.5) / 2.25) ** 2 > (1 if v[1] > 8 else 0) and not (abs(v[0]) > 3.4 and -1.5 < v[2] < 1.0 and v[1] < 6.4)
            if ok: out.append(v)
    return out
def hairline(x, z): t = np.clip((z + 1.6) / 3.0, 0, 1); t = t * t * (3 - 2 * t); return 1.4 + (7.75 - 0.15 * x * x - 1.4) * t
CURLS = None; FEAT = None
def head(p, monk=False):
    global CURLS, FEAT
    x, y, z = p
    if FEAT is None:
        FEAT = dict(brow=[arc([(s * 0.55, 5.85), (s * 1.25, 6.22), (s * 2.15, 6.25), (s * 3.1, 5.62)], -0.08) for s in (-1, 1)], eye=[front(s * 1.75, 4.8) for s in (-1, 1)], ur=front(0, 6.7), n0=front(0, 5.6), n1=front(0, 3.6),
            slit=[arc([(s * 0.7, 4.72), (s * 1.3, 4.5), (s * 2.0, 4.47), (s * 2.85, 4.78)], 0.0) for s in (-1, 1)], fold=[arc([(s * 0.75, 5.1), (s * 1.6, 5.5), (s * 2.3, 5.45), (s * 3.0, 5.0)], -0.05) for s in (-1, 1)],
            up=arc([(-1.45, 2.5), (-0.5, 2.62), (0, 2.54), (0.5, 2.62), (1.45, 2.5)], -0.16), lo=arc([(-1.0, 2.14), (0, 1.98), (1.0, 2.14)], -0.14), mouth=arc([(-1.72, 2.62), (-0.85, 2.33), (0, 2.36), (0.85, 2.33), (1.72, 2.62)], 0.08), nb=front(0.6, 3.5))
        CURLS = curls()
    f = FEAT; d = skull(p)
    for i, s in enumerate((-1, 1)):
        d = smax(d, -ell(p, (s * 1.8, 4.95, f['eye'][i] + 0.45), (1.32, 0.66, 0.6)), 0.8)
        d = smin(d, chain(p, f['brow'][i], [0.16, 0.26, 0.26, 0.1]), 0.22)
        d = smin(d, ell(p, (s * 1.78, 4.8, f['eye'][i] - 0.72), (1.22, 0.74, 0.98)), 0.1)
    d = smin(d, cap(p, (0, 5.75, f['n0'] - 0.12), (0, 3.72, f['n1'] + 0.72), 0.34, 0.5)[0], 0.34)
    d = smin(d, ell(p, (0, 3.62, f['n1'] + 0.7), (0.5, 0.42, 0.46)), 0.28)
    for s in (-1, 1): d = smin(d, ell(p, (s * 0.58, 3.56, f['nb'] + 0.12), (0.36, 0.3, 0.55)), 0.24); d = smax(d, -ell(p, (s * 0.32, 3.26, f['n1'] + 0.55), (0.17, 0.14, 0.24)), 0.08)
    d = smin(d, chain(p, f['up'], [0.1, 0.27, 0.22, 0.27, 0.1]), 0.2); d = smin(d, chain(p, f['lo'], [0.16, 0.34, 0.16]), 0.26)
    d = smax(d, -chain(p, f['mouth'], [0.05, 0.1, 0.1, 0.1, 0.05]), 0.1)
    # lids lowered: a line of shadow under each, a softer one above; measured on the lid as it now stands
    for i, s in enumerate((-1, 1)):
        yy = 4.5 + 0.13 * (np.abs(x) - 1.75) ** 2; eye = ss(1.3, 1.05, np.abs(np.abs(x) - 1.78)) * ss(1.5, 2.2, z)
        if i == 0: d = d + (0.2 * np.exp(-((y - yy) / 0.11) ** 2) + 0.09 * np.exp(-((y - 5.42 + 0.2 * (np.abs(x) - 1.8) ** 2) / 0.09) ** 2)) * eye
    for s in (-1, 1):   # ears down to the jaw, their lobes stretched by gold long since given away
        e = smin(ell(p, (s * 4.0, 4.5, -0.3), (0.62, 1.75, 1.15)), cap(p, (s * 4.0, 3.2, 0.1), (s * 3.92, 0.5, 0.35), 0.62, 0.55)[0], 0.3)
        e = smax(e, -ell(p, (s * 4.72, 4.6, -0.15), (0.5, 1.15, 0.62)), 0.14); e = smax(e, -cap(p, (s * 4.6, 2.4, 0.3), (s * 4.55, 1.0, 0.42), 0.22, 0.26)[0], 0.1); d = smin(d, e, 0.22)
    if not monk:
        d = smin(d, ell(p, (0, 6.7, f['ur'] - 0.02), (0.3, 0.3, 0.16)), 0.05)   # the mark between the brows
        d = d - 0.13 * ss(-0.1, 0.1, y - hairline(x, z)) * ss(7.2, 6.4, np.abs(x) + np.where(np.abs(z) < 1.2, ss(6.6, 5.8, y) * 5, 0)); d = smin(d, ell(p, (0, 10.0, -0.5), (2.25, 2.05, 2.3)), 0.35)
        for v in CURLS:
            m = (np.abs(x - v[0]) < 0.75) & (np.abs(y - v[1]) < 0.75) & (np.abs(z - v[2]) < 0.75)
            if m.any(): d[m] = smin(d[m], np.sqrt((x[m] - v[0]) ** 2 + (y[m] - v[1]) ** 2 + (z[m] - v[2]) ** 2) - 0.4, 0.07)
    n = cap(p, (0, -4.0, -1.3), (0, 1.4, -0.7), 3.1, 2.75)[0]
    for q in (-0.1, -1.2, -2.3): n = n + 0.17 * np.exp(-((y - q + 0.05 * x * x - 0.2) / 0.16) ** 2) * ss(-0.5, 1.0, z)
    return smin(d, n, 0.35)

# ───────────── the hands ─────────────
def finger(p, pts, r0, r1):
    n = len(pts); d = chain(p, pts, [r0 + (r1 - r0) * i / (n - 1) for i in range(n)], 0.1)
    for q in pts[1:-1]: d = d + 0.05 * np.exp(-(((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2) / (r0 * 1.15) ** 2) ** 4)
    return d
def blessing(p):   # raised, palm out: fear nothing
    x, y, z = p; d = smin(ell(p, (-12.85, 25.3, 8.0), (2.25, 2.7, 1.0)), cap(p, (-13.1, 21.6, 6.6), (-12.95, 23.8, 7.7), 1.45, 1.35)[0], 0.8)
    d = smin(d, ell(p, (-11.6, 24.4, 8.6), (1.0, 1.5, 0.75)), 0.4); d = smin(d, ell(p, (-14.2, 24.6, 8.5), (0.9, 1.6, 0.65)), 0.4)
    for bx, ln, tilt in ((-14.5, 3.9, -0.05), (-13.4, 4.8, -0.015), (-12.25, 5.1, 0.01), (-11.1, 4.5, 0.04)):
        d = smin(d, finger(p, [(bx + tilt * ln * t, 27.1 + ln * t, 8.2 + 0.25 * np.sin(t * 3.0)) for t in (0, 0.36, 0.68, 1.0)], 0.7, 0.53), 0.1)
    d = smin(d, finger(p, [(-11.2, 23.9, 8.5), (-10.1, 25.3, 9.1), (-9.75, 27.1, 9.2)], 0.92, 0.6), 0.3)
    for c in ([(-14.6, 26.0), (-12.8, 25.9), (-11.4, 26.7)], [(-14.5, 25.2), (-12.6, 25.2), (-11.2, 25.7)]): d = smax(d, -chain(p, [(a, b, 9.05) for a, b in c], [0.1, 0.14, 0.08]), 0.1)
    return d
def bearing(p):    # open in the lap: it carries the lotus one may sit on
    d = smin(ell(p, (3.0, 13.0, 11.7), (3.9, 1.1, 2.9)), cap(p, (8.6, 13.2, 9.6), (5.4, 13.0, 10.9), 1.6, 1.5)[0], 0.8)
    for bz, ln in ((9.6, 5.0), (11.1, 5.9), (12.6, 5.7), (13.9, 4.6)):
        d = smin(d, finger(p, [(0.4 - ln * t, 12.9 + 1.9 * t ** 2.2, bz) for t in (0, 0.38, 0.7, 1.0)], 0.86, 0.66), 0.12)
    return smin(d, finger(p, [(4.6, 13.2, 13.9), (2.2, 13.7, 15.4), (0.4, 14.5, 15.9)], 0.9, 0.6), 0.35)

# ───────────── those who stand beside it: 17 m, hands joined ─────────────
def monk(p):
    x, y, z = p; k = 0.29; d = smin(cap(p, (0, 1.2, 0), (0, 9.4, 0), 2.9, 2.35)[0], ell(p, (0, 11.6, -0.1), (2.75, 2.3, 1.75)), 1.0); d = d + 0.28 * ss(0.0, 2.4, np.abs(z)) * 0
    d = d - 0.16 * ridge((x + 0.35 * np.sin(y * 0.4)) / 0.62, 0.26) * ss(9.5, 7.0, y) - 0.15 * ridge((y - 0.32 * x * x) / 0.72) * ss(6.5, 8.5, y) * ss(-0.6, 0.6, z)
    for s in (-1, 1):
        d = smin(d, cap(p, (s * 2.5, 12.3, -0.1), (s * 2.9, 9.4, 1.0), 1.0, 0.95)[0], 0.4); d = smin(d, cap(p, (s * 2.9, 9.4, 1.0), (s * 0.5, 10.6, 2.75), 0.9, 0.6)[0], 0.3)
        d = smin(d, cap(p, (s * 2.4, 9.2, 1.7), (s * 2.5, 4.6, 1.5), 0.95, 1.1)[0] - 0.1 * np.sin(x * 5 + z * 3), 0.35); d = smin(d, chain(p, [(s * 0.32, 10.5, 2.85), (s * 0.24, 11.5, 3.05), (s * 0.12, 12.6, 2.95)], [0.42, 0.4, 0.2]), 0.12)
        d = smin(d, ell(p, (s * 1.0, 0.45, 2.7), (0.75, 0.5, 1.1)), 0.2)
    h = head([(x) / k, (y - 14.0) / k, (z - 0.15) / k], True) * k
    d = np.maximum(smin(d, h, 0.25), -y); r = np.sqrt(x * x + (z * 1.05) ** 2) - 4.0 - 0.3 * np.abs(np.sin(np.arctan2(z, x) * 7)); return np.minimum(d, np.maximum(r, np.abs(y + 0.8) - 0.9)) + 0.02 * rough(p, 3.0)

# ───────────── the glory on the rock behind it ─────────────
def glory(x, y):
    ax = np.abs(x); up = np.maximum((y - 18) / 39.0, 0); s = ax / 20.0 + up ** 1.65; a = np.arctan2(y - 18, ax); h = np.zeros_like(x)
    edge = lambda q, w: np.exp(-((s - q) / w) ** 4)
    h += 0.7 * ss(1.0, 0.985, s) + 0.45 * edge(0.965, 0.018) + 0.4 * edge(0.75, 0.014) + 0.3 * edge(0.55, 0.012)
    t = np.clip((s - 0.765) / 0.18, 0, 1); fl = np.sin(a * 34 + 5.0 * t + 1.3 * np.sin(t * 5)); h += 0.75 * np.maximum(0, fl) ** 0.6 * np.abs(np.sin(np.pi * np.clip(t * 1.05, 0, 1))) ** 0.7 * (t > 0) * (t < 1)
    # a ring of small seated figures, each in its own niche
    c = np.where(y > 18, a * 15.0 / (np.pi / 2) , (y - 18) / 2.6); v = 2 * (c - np.floor(c)) - 1; m = (s > 0.565) & (s < 0.735); w = (s - 0.65) / 0.085
    fig = np.maximum(np.sqrt(np.maximum(0, 1 - (v / 0.5) ** 2 - ((w + 0.35) / 0.5) ** 2)) * 0.6, np.sqrt(np.maximum(0, 1 - (v / 0.26) ** 2 - ((w - 0.42) / 0.3) ** 2)) * 0.55)
    h += m * (fig - 0.5 * ss(1.0, 0.86, np.sqrt(v ** 2 + w ** 2)))
    r = np.sqrt(x ** 2 + (y - 36.0) ** 2); b = np.arctan2(y - 36.0, x); rel = 0.9 + 0.0 * r      # the halo proper: petals, a scroll, a rim
    g = 2 * ((b / (2 * np.pi) * 16) % 1) - 1; pet = np.sqrt(np.maximum(0, 1 - g ** 2)) * ss(7.5, 7.2, r + 0.9 * np.abs(g) ** 1.8) * ss(3.0, 4.6, r); rel += 0.55 * pet - 0.18 * np.exp(-(g / 0.08) ** 2) * pet
    rel += 0.4 * np.exp(-((r - 7.8) / 0.22) ** 4) + 0.45 * np.exp(-((r - 10.4) / 0.32) ** 4); q = r - 9.1 - 0.62 * np.sin(b * 14); rel += 0.42 * np.exp(-(q / 0.24) ** 2) + 0.4 * np.exp(-((r - 9.1 + 0.55 * np.sin(b * 14)) ** 2 + (np.cos(b * 14) * 1.0) ** 2) / 0.16)
    return np.where(r < 10.8, rel + 0.0, h)

# ───────────── from fields to meshes ─────────────
def everything(p):
    d = np.minimum(body(p), head([p[0], p[1] - 30.6, p[2] - 1.0])); d = np.minimum(d, np.minimum(blessing(p), bearing(p))); return np.minimum(d, p[2] + 7.0)
def openness(P, N, field):
    o = np.zeros(len(P), F)
    for t, w in ((0.35, 0.3), (0.9, 0.3), (2.0, 0.24), (4.2, 0.16)):
        q = (P + N * t).astype(F)
        for i in range(0, len(P), 60000): o[i:i + 60000] += w * np.clip(field([q[i:i + 60000, 0], q[i:i + 60000, 1], q[i:i + 60000, 2]]) / t, 0, 1)
    return np.clip(o, 0, 1)
def hollow(P, N, field, k):   # 0.5 on the flat, 1 in a groove, 0 on an edge
    o = np.zeros(len(P), F)
    for t in (0.22 * k, 0.5 * k):
        for i in range(0, len(P), 60000):
            p, m = P[i:i + 60000], N[i:i + 60000]; f = lambda q: field([q[:, 0].astype(F), q[:, 1].astype(F), q[:, 2].astype(F)]); u = np.cross(m, [0.31, 0.9, 0.3]); u /= np.maximum(np.linalg.norm(u, axis=1, keepdims=True), 1e-4); v = np.cross(m, u)
            o[i:i + 60000] += -(f(p + u * t) + f(p - u * t) + f(p + v * t) + f(p - v * t) - 4 * f(p)) / (4 * t)
    return np.clip(0.5 + 1.6 * o, 0, 1)
def sculpt(name, field, lo, hi, step, tris, whole):
    n = [int(round((hi[i] - lo[i]) / step)) + 1 for i in range(3)]; ax = [np.linspace(lo[i], lo[i] + step * (n[i] - 1), n[i], dtype=F) for i in range(3)]; vol = np.empty(n, F); st = 24
    for i in range(0, n[0], st):
        g = np.meshgrid(ax[0][i:i + st], ax[1], ax[2], indexing='ij'); sh = g[0].shape; vol[i:i + st] = field([v.ravel() for v in g]).reshape(sh)
    vol = np.clip(vol, -3 * step, 3 * step); edge = 3 * step
    for a in range(3):
        for e in (0, -1): sl = [slice(None)] * 3; sl[a] = e; vol[tuple(sl)] = edge    # closed at the block's sides
    g = vdb.FloatGrid(edge); g.copyFromArray(vol); pts, tri, quad = g.convertToPolygons(isovalue=0.0, adaptivity=0.0)
    return finish(name, pts * step + np.array(lo), quad, tris, whole)
def finish(name, P, faces, tris, whole, dressed=1.0):
    me = bpy.data.meshes.new(name); me.from_pydata([(p[0], -p[2], p[1]) for p in P], [], [tuple(int(v) for v in f) for f in faces]); ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob
    m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = min(1.0, tris / (len(faces) * 2.0)); bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    me = ob.data; n = len(me.vertices); V = np.empty(n * 3); me.vertices.foreach_get('co', V); V = V.reshape(-1, 3); P = np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1).astype(F); W = np.empty(n * 3); me.vertices.foreach_get('normal', W); W = W.reshape(-1, 3); N = np.stack([W[:, 0], W[:, 2], -W[:, 1]], 1).astype(F)
    e = 0.05; probe = whole([*(P + N * e).T]) - whole([*(P - N * e).T])
    if np.median(probe) < 0: me.flip_normals(); N = -N; print(name, 'turned right side out')
    ao = np.nan_to_num(openness(P, N, whole), nan=1.0); me.shade_smooth(); at = me.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT'); at.data.foreach_set('color', np.stack([ao, np.full(n, dressed), np.nan_to_num(hollow(P, N, whole, 0.4 if name == 'sage_monk' else 1.0), nan=0.5), ao * 0 + 1], 1).astype(F).ravel()); me.color_attributes.active_color = at
    print('%s: %d triangles, openness %.2f to %.2f' % (name, sum(len(f.vertices) - 2 for f in me.polygons), ao.min(), ao.max())); return ob

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True); out = []
    out.append(sculpt('sage_body', body, (-23, -0.4, -8.4), (23, 30.6, 18.4), 0.2, 44000, everything))
    out.append(sculpt('sage_head', lambda p: head([p[0], p[1] - 30.6, p[2] - 1.0]), (-5.4, 26.8, -5.8), (5.4, 43.4, 8.0), 0.09, 44000, everything))
    out.append(sculpt('sage_blessing', blessing, (-17.0, 20.6, 4.4), (-7.6, 33.4, 11.0), 0.1, 9000, everything))
    out.append(sculpt('sage_bearing', bearing, (-7.6, 10.4, 7.0), (10.6, 16.6, 17.8), 0.12, 8000, everything))
    out.append(sculpt('sage_monk', monk, (-5.0, -1.8, -4.8), (5.0, 17.6, 4.8), 0.08, 15000, monk))
    s = 0.17; gx, gy = np.meshgrid(np.arange(-21.5, 21.5 + s, s), np.arange(-0.5, 58.0 + s, s), indexing='ij'); h = glory(gx, gy); n0, n1 = gx.shape; P = np.stack([gx.ravel(), gy.ravel(), (-7.0 + h).ravel()], 1); I = np.arange(n0 * n1).reshape(n0, n1)
    faces = np.stack([I[:-1, :-1].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(), I[:-1, 1:].ravel()], 1); keep = (np.abs(gx) / 20.6 + np.clip((gy - 18) / 40.0, 0, None) ** 1.65)[:-1, :-1].ravel() < 1.0; faces = faces[keep]; used = np.unique(faces); back = np.full(n0 * n1, -1); back[used] = np.arange(len(used))
    out.append(finish('sage_glory', P[used], back[faces], 30000, lambda p: np.minimum((p[2] + 7.0 - glory(p[0], p[1])) * 0.7, body(p) if p[0].size < 70000 else 99)))
    d = os.path.join(ROOT, 'assets/models/sage'); os.makedirs(d, exist_ok=True); bpy.ops.object.select_all(action='SELECT')
    for o in out: o.data.validate()
    bpy.ops.export_scene.gltf(filepath=os.path.join(d, 'sage.glb'), export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_materials='NONE', export_animations=False)
    print('written', os.path.getsize(os.path.join(d, 'sage.glb')) // 1024, 'KB')
    if '--' in sys.argv: preview(sys.argv[sys.argv.index('--') + 1], out)

def preview(path, out):
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sh = sc.display.shading; sh.light = 'STUDIO'; sh.color_type = 'SINGLE'; sh.single_color = (0.62, 0.52, 0.42); sh.show_cavity = True; sh.show_shadows = True
    out[4].location = (26, 1.0, 0.8); cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; import mathutils
    sc.render.resolution_x = 1000; sc.render.resolution_y = 1000
    for i, (at, to, lens) in enumerate((((0, 6, 78), (0, 24, 0), 45), ((-9, 28, 34), (0, 36, 2), 60), ((-22, 26, 40), (-4, 20, 6), 50), ((26, 4, 34), (4, 12, 6), 40))):
        cam.location = (at[0], -at[2], at[1]); v = mathutils.Vector((to[0], -to[2], to[1])) - cam.location; cam.rotation_euler = v.to_track_quat('-Z', 'Y').to_euler(); cam.data.lens = lens; cam.data.clip_end = 500
        sc.render.filepath = path.replace('.png', '%d.png' % i); bpy.ops.render.render(write_still=True)
main()
