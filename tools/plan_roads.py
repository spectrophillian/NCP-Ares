#!/usr/bin/env python3
"""Lays the roads of the world and writes scripts/world/roads.gd.

    godot --headless -s tools/road_survey.gd -- DIR && python3 tools/plan_roads.py DIR [picture.png]

The hand-drawn roads of the inner valley stay. From them the network grows, always to the place that is cheapest to reach
next, so side roads leave the main road as late as they can; then the ring round the outer lands is closed. Steep ground and
water cost a lot, buildings and grounds are closed, and every crossing of the river becomes a straight bridge.
With --lands the roads that roads.gd holds inside the old lands stay as they are, to the metre, and only those behind the sects are laid anew."""
import ast, heapq, json, math, os, re, sys
import numpy as np
LANDS_ONLY = "--lands" in sys.argv; sys.argv = [a for a in sys.argv if a != "--lands"]; ROADS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../scripts/world/roads.gd")
D = sys.argv[1]; HALF, CELL, N = 1280.0, 4.0, 640
H = np.fromfile(D + "/heights.f32", np.float32).reshape(1281, 1281)
B = np.fromfile(D + "/block.u8", np.uint8).reshape(N, N)
P = json.load(open(D + "/places.json")); LAND = np.fromfile(D + "/land.u8", np.uint8).reshape(N, N) > 0
h = (H[:-1:2, :-1:2] + H[1::2, 1::2] + H[2::2, 2::2]) / 3.0
yy, xx = np.mgrid[0:N, 0:N]; X = -HALF + (xx + .5) * CELL; Z = -HALF + (yy + .5) * CELL
riv = lambda x: -6.0 + 22.0 * math.sin(x / 95.0) + 8.0 * math.sin(x / 37.0 + 1.3)
rz = -6.0 + 22.0 * np.sin(X / 95.0) + 8.0 * np.sin(X / 37.0 + 1.3)
wet = np.abs(Z - rz) < 21.0
cost = np.ones((N, N)); near = B == 2
for dy in (-1, 0, 1):
    for dx in (-1, 0, 1): cost += 3.0 * np.roll(near, (dy, dx), (0, 1))
gy, gx = np.gradient(h, CELL); steep = np.hypot(gx, gy)
cost += (steep / 0.2) ** 2 * 1.5 + np.where(wet, 9.0, 0.0)
cost[(B > 0) | ((steep > 0.75) & ~wet)] = np.inf
whole = cost.copy(); cost[np.hypot(X, Z) > 800] = np.inf   # first the old lands, exactly as they were before there was anything behind the sects
def shut(p, r): cost[np.hypot(X - p[0], Z - p[1]) < r] = np.inf
def frame(p):
    l = math.hypot(*p); az = (-p[0] / l, -p[1] / l); return az
def local(p, z, x=0.0):
    az = frame(p); ax = (az[1], -az[0]); return (p[0] + ax[0] * x + az[0] * z, p[1] + ax[1] * x + az[1] * z)
IN = ["tea", "well", "camp"]; OWN = ["willow", "red", "ashen", "fangroot", "misty", "pine", "tea", "well", "camp", "fang", "plum", "blood"]
for k in OWN: shut(P["grounds"][k], 13.5)
for k, p in P["halls"].items(): shut(p, 42.0)
stops = {}
for k, p in P["towns"].items(): stops[k] = (p, 9.0)
stops.pop("Willow Ford"); HEADS = P["heads"]   # an island: the road comes to the ends of its bridges
for n, p in zip(("east", "south"), HEADS):
    stops["Willow Ford " + n] = (p, 5.0); m = np.hypot(X - p[0], Z - p[1]) < 7.0; cost[m & ~np.isfinite(cost)] = 1.0
P["towns"]["Willow Ford"] = HEADS[0]
for k, p in P["halls"].items(): stops[k + " gate"] = (local(p, 45.0), 5.0)
GATE = {"hanging": 52.0, "terraces": 52.0, "pagoda": 50.0, "wall": 30.0, "colossus": 30.0}
for k, z in GATE.items(): stops[k] = (local(P["vistas"][k], z), 7.0)
for k in OWN[1:]: stops["ground " + k] = (P["grounds"][k], 18.0)   # (the first lies in the lake)
stops["ridge shrine"] = ((-223.0, 279.0), 24.0)
HAND = [[(0, -38), (0, -18), (0, 6), (4, 40), (0, 70)], [(0, 70), (-60, 82), (-120, 98), (-165, 104), (-205, 105)], [(0, 70), (60, 60), (120, 30)],
        [(120, 30), (150, 80), (172, 125), (190, 135)], [(0, 70), (10, 140), (20, 200), (70, 206), (112, 210), (80, 238), (52, 266), (70, 284), (92, 292), (66, 333), (36, 330)]]
sp = P["vistas"]["spires"]; FOREST = [local(sp, -31.0 + 5.0 * math.sin(x * .035), float(x)) for x in range(-100, 101, 10)]   # one road through the stone forest
cell = lambda p: (int((p[1] + HALF) / CELL), int((p[0] + HALF) / CELL))
place = lambda c: (-HALF + (c[1] + .5) * CELL, -HALF + (c[0] + .5) * CELL)
road = np.zeros((N, N), bool); roads = []
lx = (X - sp[0]) * -frame(sp)[1] * -1 + (Z - sp[1]) * -frame(sp)[0]   # across the stone forest: it fills the valley from wall to wall
near_f = np.hypot(X - sp[0], Z - sp[1]) < 260
cost[near_f & (np.abs(lx) < 96)] = np.inf
for a, b in zip(FOREST, FOREST[1:]):
    for s in np.linspace(0, 1, 12): cost[cell((a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s))] = 1.0
def lay(line):
    for a, b in zip(line, line[1:]):
        for s in np.linspace(0, 1, int(math.dist(a, b) / 2) + 2): road[cell((a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s))] = True
def search(src, goal, onroad=0.35):
    """Cheapest way from any cell of src to a cell for which goal() holds."""
    c = np.where(road, np.minimum(cost, 40.0) * onroad, cost).tolist(); dist = {s: 0.0 for s in src}; back = {}; q = [(0.0, s) for s in src]; heapq.heapify(q); done = set(); gs = goal
    while q:
        d, u = heapq.heappop(q)
        if u in done: continue
        done.add(u)
        if u in gs: 
            line = [u]
            while u in back: u = back[u]; line.append(u)
            return d, line
        for dy, dx, l in ((0, 1, 1), (1, 0, 1), (0, -1, 1), (-1, 0, 1), (1, 1, 1.414), (1, -1, 1.414), (-1, 1, 1.414), (-1, -1, 1.414), (1, 2, 2.236), (2, 1, 2.236), (-1, 2, 2.236), (-2, 1, 2.236), (1, -2, 2.236), (2, -1, 2.236), (-1, -2, 2.236), (-2, -1, 2.236)):
            v = (u[0] + dy, u[1] + dx)
            if not (0 <= v[0] < N and 0 <= v[1] < N) or v in done: continue
            w = c[v[0]][v[1]]
            if w == math.inf: continue
            nd = d + l * (w + c[u[0]][u[1]] if c[u[0]][u[1]] < math.inf else w * 2) * .5
            if nd < dist.get(v, math.inf): dist[v] = nd; back[v] = u; heapq.heappush(q, (nd, v))
    return math.inf, []
def cells_near(p, r): 
    m = (np.hypot(X - p[0], Z - p[1]) < max(r, 6.0)) & np.isfinite(cost); return set(map(tuple, np.argwhere(m)))
def held(name): t = open(ROADS).read(); return ast.literal_eval("[" + re.search(name + r" := \[(.*?)\n?\]\n(?:\n|##|$)", t, re.S).group(1) + "]")
if LANDS_ONLY:   # what is there already: every line that stays within the old lands
    KEPT = [list(zip(l[::2], l[1::2])) for l in held("LINES")]; KEPT = [l for l in KEPT if not any(math.hypot(*p) > 700 and LAND[cell(p)] for p in l)]; HAND = KEPT
for l in HAND: roads.append([l, True]); lay(l)
if not LANDS_ONLY: roads.append([FOREST, True])
todo = {} if LANDS_ONLY else dict(stops, **{"forest west": (FOREST[0], 6.0)})
net = set(); [net.add(c) for l in HAND for p in l for c in [cell(p)]]
for l in HAND:
    for a, b in zip(l, l[1:]):
        for s in np.linspace(0, 1, 40): net.add(cell((a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s)))
def join(line): 
    roads.append([[place(c) for c in line], False]); lay(roads[-1][0]); net.update(line)
while todo:   # one sweep over the map finds the nearest place that is not reached yet
    goals = {}; 
    for k, (p, r) in todo.items():
        for c in cells_near(p, r): goals.setdefault(c, k)
    d, line = search(net, goals)
    if not line: print("NOT REACHED", list(todo)); break
    k = goals[line[0]]; todo.pop(k); join(line)
    if k == "forest west": lay(FOREST); [net.add(cell(q)) for q in FOREST]
    print("%-16s %6.0f" % (k, d))
def near_net(p): return min(net, key=lambda c: math.dist(place(c), p))
order = sorted(list(P["towns"].values()) + [stops[k + " gate"][0] for k in P["halls"]] + [FOREST[0], FOREST[-1]] + [stops[k][0] for k in GATE], key=lambda p: math.atan2(p[1], p[0]))
SPOKES = [((120, 30), P["towns"]["Red Lantern Market"]), ((172, 125), P["towns"]["Fangroot"])]   # the two eastern passes
for a, b in ([] if LANDS_ONLY else SPOKES + list(zip(order, order[1:] + order[:1]))):   # close the ring wherever the way round is much longer than the way across
    s, g = near_net(a), near_net(b)
    keep = cost.copy(); alone, _ = search({s}, {g: 1}, 0.35); cost_road = np.where(road, 1.0, np.inf)
    cost[:] = np.where(road, np.minimum(keep, 40.0), np.inf); round_, _ = search({s}, {g: 1}, 1.0); cost[:] = keep
    direct, line = search({s}, {g: 1}, 0.8)
    if round_ > direct * 1.6 and direct < math.inf: join(line); print("closed %s - %s: %.0f instead of %.0f" % (np.round(a), np.round(b), direct, round_))
# ---- the lands behind the sects: from every hall on to its stops, one after the other, and to the hunting grounds
def seg(p, l):
    d = np.full((N, N), np.inf)
    for a, b in zip(l, l[1:]):
        ab = (b[0] - a[0], b[1] - a[1]); t = np.clip(((X - a[0]) * ab[0] + (Z - a[1]) * ab[1]) / (ab[0] ** 2 + ab[1] ** 2), 0, 1); d = np.minimum(d, np.hypot(X - a[0] - ab[0] * t, Z - a[1] - ab[1] * t))
    return d
old = len(roads); RED = seg(0, P["stream"]); RB = P["red_bridge"]; far = np.hypot(X, Z) > 690
cost = np.where(LAND & far, whole, cost); cost[RED < 6.5] = np.inf
for k, p in P["halls"].items(): shut(p, 42.0)
for s in np.linspace(0, 1, 30): cost[cell((RB[0][0] + (RB[1][0] - RB[0][0]) * s, RB[0][1] + (RB[1][1] - RB[0][1]) * s))] = 1.0
new_stops = {}
def through(k, l):
    """To a settlement's gate, down its street, and on from its other gate."""
    c, a, z = l["town"]; d, line = search(net, {cell(a): 1})
    if not line: print("NOT REACHED town of", k); return
    join(line); new_stops[k + " town"] = (a, 4.0); print("%-16s %6.0f" % (k + " town", d)); net.add(cell(z))
    if k == "demonic": return   # a boardwalk over its mere, no road
    roads.append([[a, c, z], True]); lay([a, c, z]); [net.add(cell((a[0] + (z[0] - a[0]) * s, a[1] + (z[1] - a[1]) * s))) for s in np.linspace(0, 1, 40)]
    if l["stops"] and math.dist(z, l["stops"][1][0]) < 16: roads.append([[z, l["stops"][1][0]], True]); lay([z, l["stops"][1][0]])   # the next stop lies at its gate
for k, l in P["lands"].items():
    shut(l["town"][0], 26.0)
    for i, (door, hub, qi, ring) in enumerate(l["stops"]):
        pit = k == "demonic" and i == 5; shut(qi, 8.6); shut(ring, 9.4)
        if pit: continue
        for s in np.linspace(0, 1, 30):   # the paved way in is there already
            c = cell((door[0] + (hub[0] - door[0]) * s, door[1] + (hub[1] - door[1]) * s)); cost[c] = 1.0
for k, l in P["lands"].items():
    todo = {"%s hunt %d" % (k, i): (p, 15.0) for i, p in enumerate(l["hunts"])}
    for i, (door, hub, qi, ring) in enumerate(l["stops"]):
        d, line = search(net, {c: 1 for c in cells_near(door, 3.0)})
        if not line: print("NOT REACHED", k, i + 2); continue
        join(line); new_stops["%s %d" % (k, i + 2)] = (door, 4.0); print("%-16s %6.0f" % ("%s %d" % (k, i + 2), d)); a = door
        if not (k == "demonic" and i == 5):
            for s in np.linspace(0, 1, 30): net.add(cell((door[0] + (hub[0] - door[0]) * s, door[1] + (hub[1] - door[1]) * s)))
        if i == 0: through(k, l)
    first = not l["stops"]
    while todo:
        goals = {}
        for t, (p, r) in ([("%s hunt 0" % k, todo["%s hunt 0" % k])] if first else todo.items()):
            for c in cells_near(p, r): goals.setdefault(c, t)
        d, line = search(net, goals)
        if not line: print("NOT REACHED", list(todo)); break
        t = goals[line[0]]; new_stops[t] = todo.pop(t); join(line); print("%-16s %6.0f" % (t, d))
        if first: through(k, l); first = False
stops.update(new_stops)
def cut(l):
    """Without the piece over the red stream: a bridge of its own stands there."""
    r = [[]]
    for a, b in zip(l, l[1:] + l[-1:]):
        for q in [(a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s) for s in np.arange(0, 1, 1.0 / max(1, int(math.dist(a, b) / 3)))]:
            if min(math.dist(q, e) for e in ((RB[0][0] + (RB[1][0] - RB[0][0]) * s, RB[0][1] + (RB[1][1] - RB[0][1]) * s) for s in (.1, .3, .5, .7, .9))) < 4.5 or RED[cell(q)] < 6.0: r[-1] and r.append([])
            else: r[-1].append(q)
    return [q for q in r if len(q) > 1]
# ---- from cells to lines: cut what runs along another road already, straighten, smooth, bridge
drawn = np.zeros((N, N), bool); out = []; bridges = [((a, b), (c, d)) for a, b, c, d in held("BRIDGES")] if LANDS_ONLY else []
def mark(l):
    for a, b in zip(l, l[1:]):
        for s in np.linspace(0, 1, int(math.dist(a, b)) + 2): drawn[cell((a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s))] = True
def clear(a, b, slack=1.25):
    n = int(math.dist(a, b) / 2) + 2; v = [min(1000.0, cost[cell((a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s))]) for s in np.linspace(0, 1, n)]; return sum(v) / n
def simplify(l):
    r = [l[0]]; i = 0
    while i < len(l) - 1:
        j = min(len(l) - 1, i + 14)
        while j > i + 1:
            way = sum(clear(p, q) * math.dist(p, q) for p, q in zip(l[i:j], l[i + 1:j + 1]))
            if clear(l[i], l[j]) * math.dist(l[i], l[j]) <= way * 1.04 + 1.0: break
            j -= 1
        r.append(l[j]); i = j
    return r
def smooth(l):
    for _ in range(3):
        r = [l[0]]
        for a, b in zip(l, l[1:]): r += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        l = r + [l[-1]]
    r = [l[0]]
    for p in l[1:-1]:
        if math.dist(p, r[-1]) > 7.0: r.append(p)
    return r + [l[-1]]
def smoothed(l):
    """Smoothed, but never through what the way was laid round."""
    fine = lambda q: all(clear(a, b) < 60.0 for a, b in zip(q[1:-1], q[2:-1]))
    s = simplify(l)
    for t in (smooth(s), smooth(l), s):
        if fine(t): return t
    return l
def bridged(l):
    """Where a line goes over the river it goes straight over, bank to bank."""
    side = [p[1] - riv(p[0]) for p in l]; r = []; i = 0
    while i < len(l):
        if i + 1 < len(l) and side[i] * side[i + 1] < 0 or abs(side[i]) < 21 and any(side[j] * side[i] < 0 for j in range(i, min(len(l), i + 8))):
            a = i
            while a > 0 and abs(side[a]) < 21: a -= 1; r and r.pop()
            j = i + 1
            while j < len(l) - 1 and (abs(side[j]) < 21 or side[j] * side[a] > 0): j += 1
            m = min(range(a, j), key=lambda t: abs(side[t])); cx = (l[a][0] + l[j][0]) / 2; s = 1.0 if side[a] > 0 else -1.0
            k = (riv(cx + 4) - riv(cx - 4)) / 8; L = math.hypot(k, 1); u = (-k / L * s, 1 / L * s); c = (cx, riv(cx)); W = 17.0
            A = (c[0] + u[0] * W, c[1] + u[1] * W); Z_ = (c[0] - u[0] * W, c[1] - u[1] * W); far = lambda q, f: (c[0] + u[0] * f, c[1] + u[1] * f)
            r += [l[a]] if not r or r[-1] != l[a] else []; r += [far(0, W + 9), A, Z_, far(0, -W - 9)]; bridges.append((A, Z_)); i = j
        else: r.append(l[i]); i += 1
    return r
for no, (l, hand) in enumerate(roads):
    if hand: out.append(list(l)); mark(l); continue
    runs = []; cur = []
    for i, p in enumerate(l):
        c = cell(p); on = drawn[max(0, c[0] - 1):c[0] + 2, max(0, c[1] - 1):c[1] + 2].any()
        if not on: 
            if not cur and i: cur.append(l[i - 1])
            cur.append(p)
        elif cur: cur.append(p); runs.append(cur); cur = []
    if cur: runs.append(cur)
    for r in runs:
        if len(r) < 3 or sum(math.dist(a, b) for a, b in zip(r, r[1:])) < (14 if no < old else 7): continue
        # both ends run right into the road they leave
        for e in (0, -1):
            pts = [q for o in out for a, b in zip(o, o[1:]) for q in [(a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s) for s in np.linspace(0, 1, int(math.dist(a, b) / 2) + 2)]]
            n = min(pts, key=lambda q: math.dist(q, r[e]))
            if math.dist(n, r[e]) < 15: r.insert(0, n) if e == 0 else r.append(n)
        s = bridged(smoothed(r)) if no < old else smoothed(r)
        for t in ([s] if no < old else cut(s)): out.append(t); mark(t)
total = sum(math.dist(a, b) for l in out for a, b in zip(l, l[1:]))
print("%d roads, %.1f km, %d bridges" % (len(out), total / 1000, len(bridges)))
ps = lambda l: "PackedVector2Array([" + ", ".join("%.1f, %.1f" % (p[0], p[1]) for p in l) + "])"
flat = lambda l: "[" + ", ".join("%.1f, %.1f" % (p[0], p[1]) for p in l) + "]"
with open(ROADS, "w") as f:
    f.write("class_name Roads\n## The roads of the world. Written by tools/plan_roads.py: change the places or the costs there, not the numbers here.\n\n")
    f.write("## x, z, x, z, ... of each road.\nconst LINES := [\n" + "".join("\t%s,\n" % flat(l) for l in out) + "]\n")
    f.write("## Where one crosses the river: x, z of one bank, x, z of the other.\nconst BRIDGES := [\n" + "".join("\t[%.1f, %.1f, %.1f, %.1f],\n" % (a[0], a[1], b[0], b[1]) for a, b in bridges) + "]\n")
if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    g = np.clip(steep * 160, 0, 200); im = np.stack([60 + g * .5, 95 + g * .3, 50 + g * .5], -1); im[wet] = (50, 90, 180); im[B == 2] = (220, 220, 220); im[B == 1] = (60, 120, 200)
    im = Image.fromarray(np.clip(im, 0, 255).astype("uint8")).resize((1920, 1920), 0); d = ImageDraw.Draw(im); T = lambda p: ((p[0] + HALF) * .75, (p[1] + HALF) * .75)
    for l in out: d.line([T(p) for p in l], fill=(255, 200, 40), width=4)
    for a, b in bridges: d.line([T(a), T(b)], fill=(255, 60, 60), width=6)
    for k, (p, r) in stops.items(): q = T(p); d.ellipse([q[0] - 4, q[1] - 4, q[0] + 4, q[1] + 4], outline=(255, 0, 255), width=2); d.text((q[0] + 6, q[1] - 5), k, fill=(255, 255, 255))
    im.save(sys.argv[2])
