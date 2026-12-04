"""The ruin kit (T2307): what turns a room of dressed boxes into a broken, floating fortress, laid by rule on every
room dress.py dresses (apply, after the room's own dress()) and on the chamber's and the hall's boxes (over, from
export.py).

Makers (plain meshes in a frame's own axes: x along the wall, y out of its stone, z up): figure (a cowled mourner, no
face, whole or broken), aedicule (its shelf, dark field and gabled hood), lancet (a blind arch with its tracery),
respond (a pier with its corbel and weathering), strip, corbel_table, string, chain (with a hoop, a cage, a hook or a
slung stone), tendrils (dead roots hanging), teeth (the broken courses under a lip over the void), nosing (a step's
worn nose), ashlar (a bare face's courses), chunk (a drifting piece of arcade, stair or column), pebbles, and
chip/spall/sink/proud (a stone's wear).

The rule (RULE; a room's rooms/<id>.py may change it with RUIN = {...}): sites are read off the boxes. Nothing stands
where test_dress keeps the cut to its colliders (from 0.3 m under to 2.2 m over every box's top and his start's floor)
except within the relief; nothing stands in what the room's own dress() laid; every piece is counted against the cut's
triangles, the nearest his start first; small pieces are not drawn past `far` (and cast no shadow). Colliders are
never touched: over()'s lofts are named ruin_* and export.py's colliders() passes them by."""
import numpy as np
from scipy.spatial import ConvexHull

import geo as G
import kit
import pack

HEAD, RELIEF = 2.2, 0.036
ALL = (-60.0, 60.0)
RULE = {
    "cut": 56_000,  # triangles a cut the room may reach (test_dress allows 60 k)
    "least": 6_000,  # a room already near it still gets this many, if the test's 60 k hold
    "wear": {"chip": 0.3, "spall": 0.1, "sink": 0.05, "proud": 0.12},  # the share of a room's stones
    "bay": 2.6,  # m between responds along a free wall
    "statues": 5, "lancets": 6, "chains": 5, "falls": 7, "teeth": 60,
    "spans": 4, "span_every": 2.8,  # great arches across the room, m apart
    "colossi": 3,  # great figures on the walls
    "adrift": 6,  # masses of fallen roof and wall hung over the breach
    "curtains": 7,  # falls of thick root from the roof's broken edges
    "drift": 0,  # chunks adrift past the room (the room's haze is a box about its lofts: it grows with them)
    "treads": 140,  # m of step noses
    "near": 9.0,  # m from his start within which chains have open links and figures their folds
    "far": 26.0,  # m past which small pieces are not drawn
    "small": 9.0,  # m past which a step's nose and a face's ashlar are not drawn
    "cell": 4.0,  # m: pieces with a distance are drawn in cells of this size, each by its own
    "drift_off": (2.0, 4.0),  # m past the room's own box a chunk drifts (the room's haze is a box about its lofts)
    "drift_w": 1.6,  # a drifting chunk's half span along w (it tapers out of the cut beyond)
}


# ---- solids ----

def hull(P):
    """The convex solid about the points."""
    P = np.asarray(P, float)
    h = ConvexHull(P)
    F = h.simplices.copy()
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    flip = np.einsum("ij,ij->i", n, h.equations[:, :3]) < 0
    F[flip] = F[flip][:, ::-1]
    return P, F


def clip(V, n, d):
    """The convex solid's points on n . x <= d, with the plane's cut through its edges."""
    s = V @ n - d
    if np.all(s <= 1e-9):
        return V
    S = ConvexHull(V).simplices
    E = np.unique(np.sort(np.vstack([S[:, [0, 1]], S[:, [1, 2]], S[:, [2, 0]]]), axis=1), axis=0)
    a, b = E[:, 0], E[:, 1]
    x = (s[a] > 0) != (s[b] > 0)
    t = (s[a][x] / (s[a][x] - s[b][x]))[:, None]
    return np.vstack([V[s <= 0], V[a[x]] + (V[b[x]] - V[a[x]]) * t])


def turned(rng, most=np.pi):
    """A rotation by up to `most` about a random axis."""
    ax = rng.normal(size=3)
    ax /= np.linalg.norm(ax)
    a = rng.uniform(-most, most)
    K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
    return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K


def rock(rng, size, n=11):
    """A broken stone: points on a ball, pulled about, a side or two struck flat (convex)."""
    n = max(n, 7)
    P = rng.normal(size=(n, 3))
    P /= np.linalg.norm(P, axis=1, keepdims=True)
    P *= rng.uniform(0.34, 0.5, (n, 1))
    for _ in range(2):
        d = rng.normal(size=3)
        d /= np.linalg.norm(d)
        P -= np.outer(np.maximum(P @ d - rng.uniform(0.18, 0.3), 0.0), d)
    return hull(P * np.asarray(size, float))


# ---- wear: a stone's front, where its box's face lets it go ----

def _front(V, n, c):
    """The stone's height over its face plane at each vertex, and its front polygon (ordered round its middle)."""
    h = (V - c) @ n
    top = V[h > h.max() - 1e-4]
    if len(top) < 3:
        return h, None
    m = top.mean(0)
    eu = top[0] - m
    eu /= np.linalg.norm(eu) + 1e-12
    ev = np.cross(n, eu)
    order = np.argsort(np.arctan2((top - m) @ ev, (top - m) @ eu))
    return h, top[order]


def _cut(V, h, n, A, B, C):
    """The stone less what lies over the plane through A, B (on its front) and C (at its face): None if that would
    bare the face behind it."""
    m = np.cross(A - C, B - C)
    if np.linalg.norm(m) < 1e-9:
        return None
    m /= np.linalg.norm(m)
    if m @ n < 0:
        m = -m
    if np.any((V[h <= 0.0021] - C) @ m > 1e-7):
        return None
    try:
        return hull(clip(V, m, C @ m))
    except Exception:  # a sliver
        return None


def chip(V, n, c, rng, size=(0.04, 0.13)):
    """The stone with a corner knocked off, down to its face."""
    h, top = _front(V, n, c)
    if top is None or h.max() < 0.006:
        return None
    k = len(top)
    i = rng.integers(k)
    p0, p1, p2 = top[i], top[(i + 1) % k], top[(i - 1) % k]
    out = p0 - top.mean(0)
    out /= np.linalg.norm(out) + 1e-12
    A = p0 + (p1 - p0) * min(rng.uniform(*size) / (np.linalg.norm(p1 - p0) + 1e-9), 0.45)
    B = p0 + (p2 - p0) * min(rng.uniform(*size) / (np.linalg.norm(p2 - p0) + 1e-9), 0.45)
    for far in (0.014, 0.03, 0.05):
        got = _cut(V, h, n, A, B, p0 - n * (h.max() - 0.002) + out * far)
        if got is not None:
            return got
    return None


def spall(V, n, c, rng, size=(0.025, 0.06)):
    """The stone with an edge spalled off along its length."""
    h, top = _front(V, n, c)
    if top is None or h.max() < 0.006:
        return None
    k = len(top)
    i = rng.integers(k)
    p0, p1, p2, p3 = top[i], top[(i + 1) % k], top[(i - 1) % k], top[(i + 2) % k]
    out = (p0 + p1) / 2 - top.mean(0)
    out /= np.linalg.norm(out) + 1e-12
    A = p0 + (p2 - p0) * min(rng.uniform(*size) / (np.linalg.norm(p2 - p0) + 1e-9), 0.4)
    B = p1 + (p3 - p1) * min(rng.uniform(*size) / (np.linalg.norm(p3 - p1) + 1e-9), 0.4)
    for far in (0.014, 0.03, 0.05):
        got = _cut(V, h, n, A, B, (p0 + p1) / 2 - n * (h.max() - 0.002) + out * far)
        if got is not None:
            return got
    return None


def sink(V, n, c, to=0.003):
    """The stone's front gone: its bed left, just proud of the face (the box behind it is never bared)."""
    h = (V - c) @ n
    W = V - np.outer(np.where(h > to, h - to, 0.0), n)
    return hull(W)


def proud(V, n, c, to=RELIEF - 0.004):
    """The stone standing out to the relief's limit."""
    h = (V - c) @ n
    if h.max() < 1e-4 or h.max() >= to:
        return None
    return V + np.outer(np.where(h > 1e-6, to - h.max(), 0.0), n)


# ---- makers: lists of (material, V, F, tone, kind) in a frame's axes (x along, y out, z up) ----

def figure(rng, h=1.3, state="whole", fine=True):
    """A cowled mourner, hands in the sleeves, head bowed, the cowl's mouth a dark hollow: never a face. state: whole,
    headless (broken at the neck), stump (broken at the knees or the waist)."""
    n = 14 if fine else 8
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    #       z,     rx,    ry,   forward, folds
    prof = [(0.0, 0.215, 0.185, 0.0, 0.12), (0.02, 0.21, 0.18, 0.0, 0.14), (0.16, 0.175, 0.15, 0.004, 0.14), (0.34, 0.15, 0.13, 0.008, 0.11),
            (0.5, 0.138, 0.118, 0.004, 0.07), (0.6, 0.142, 0.118, 0.006, 0.04), (0.7, 0.165, 0.12, 0.012, 0.02), (0.77, 0.178, 0.112, 0.016, 0.0),
            (0.81, 0.15, 0.102, 0.024, 0.0), (0.84, 0.108, 0.098, 0.036, 0.0), (0.875, 0.112, 0.118, 0.052, 0.0), (0.92, 0.108, 0.126, 0.058, 0.0),
            (0.96, 0.085, 0.108, 0.046, 0.0), (0.99, 0.045, 0.06, 0.02, 0.0), (1.0, 0.012, 0.016, 0.006, 0.0)]
    top = {"whole": 1.01, "headless": 0.83, "stump": rng.choice([0.36, 0.56])}[state]
    prof = [p for p in prof if p[0] < top]
    k = h / 1.3
    phase, lean = rng.uniform(0, 6), rng.uniform(-0.03, 0.03)
    R = []
    for z, rx, ry, fw, fold in prof:
        r = 1 + fold * np.cos(6 * t + phase + 2.0 * z) * (0.45 + 0.55 * np.sin(t) ** 2)
        R.append(np.column_stack([lean * z * h + rx * k * r * np.cos(t), fw * k + ry * k * r * np.sin(t), np.full(n, z * h)]))
    if state != "whole":  # the break: a ragged ring drawn in
        z, rx, ry, fw, _ = prof[-1]
        R.append(np.column_stack([lean * z * h + 0.6 * rx * k * np.cos(t), fw * k + 0.6 * ry * k * np.sin(t), z * h + rng.uniform(0.015, 0.08, n) * k]))
    out = [("stone", *kit.rings(*R), 1.0, "statue")]
    if top > 0.75:  # the sleeves: each arm down from its shoulder, the cuffs met over the breast, a fall of cloth under them
        for s in (-1, 1):
            path = np.array([(s * 0.145, 0.02, 0.775), (s * 0.15, 0.075, 0.69), (s * 0.105, 0.13, 0.63), (s * 0.02, 0.15, 0.62)]) * [k, k, h]
            path[:, 0] += lean * path[:, 2]
            out.append(("stone", *G.tube3(path, np.array([0.05, 0.058, 0.064, 0.07]) * k, 6 if fine else 4), 1.0, "statue"))
        P = [(lean * 0.6 * h + a * k, y * k, z * h) for a, y, z in ((-0.075, 0.1, 0.61), (0.075, 0.1, 0.61), (-0.07, 0.185, 0.6), (0.07, 0.185, 0.6), (-0.045, 0.12, 0.47),
                                                                    (0.045, 0.12, 0.47), (-0.03, 0.165, 0.46), (0.03, 0.165, 0.46))]
        out.append(("stone", *hull(P), 0.92, "statue"))
    if state == "whole":  # the cowl's mouth: dark, nothing in it, its hem a roll of stone
        a = np.linspace(0, 2 * np.pi, 9 if fine else 7)
        c = np.array([lean * 0.9 * h, 0.172 * k, 0.895 * h])
        rim = c + np.column_stack([0.062 * k * np.cos(a), -0.03 * k * np.sin(a), 0.05 * h / 1.3 * np.sin(a)])
        out.append(("dark", *hull(np.vstack([rim[:-1] + [0, 0.012 * k, 0], rim[:-1] - [0, 0.04 * k, 0]])), 1.0, "statue"))
    return out


def aedicule(rng, w=0.66, h=1.75, state="whole", fine=True, gone=0.0):
    """A figure's house on the wall, its foot at z 0: a corbelled shelf, a dark field, two colonnettes and a gabled
    hood with a finial; the figure on the shelf. gone: the share of the hood's stones fallen."""
    out, d = [], 0.3
    for o, wk, z0, z1 in ((0.1, 0.5, 0.0, 0.07), (0.19, 0.72, 0.07, 0.14), (0.27, 0.9, 0.14, 0.2)):
        out.append(("stone", *hull([(s * wk * w / 2, y, z) for s in (-1, 1) for y in (-0.02, o) for z in (z0, z1)]), rng.uniform(0.95, 1.2), "shelf"))
    prof = [(-0.02, 0.2), (d, 0.2), (d + 0.02, 0.225), (d + 0.02, 0.25), (d, 0.27), (-0.02, 0.27)]
    out.append(("stone", *kit.rings(*[np.column_stack([np.full(len(prof), x), [p[0] for p in prof], [p[1] for p in prof]]) for x in (-w / 2 - 0.04, w / 2 + 0.04)]),
                rng.uniform(1.05, 1.25), "shelf"))
    z0, z1 = 0.27, h - 0.42
    out.append(("stone", *hull([(s * (w / 2 - 0.03), y, z) for s in (-1, 1) for y in (-0.02, 0.012) for z in (z0, z1 + 0.3)]), 0.42, "field"))
    for s in (-1, 1):
        broken = rng.random() < gone
        V, F = kit.shaft(0.034, (z1 - z0) * (rng.uniform(0.25, 0.6) if broken else 1.0), n=6, base=0.07, cap=0.0 if broken else 0.08)
        out.append(("stone", V + [s * (w / 2 - 0.05), d - 0.07, z0], F, rng.uniform(1.1, 1.35), "shaft"))
    # the hood: an impost, two rakes of a gable over a pointed head, a finial
    if rng.random() >= gone:
        out.append(("stone", *hull([(s * (w / 2 + 0.02), y, z) for s in (-1, 1) for y in (-0.02, d + 0.01) for z in (z1, z1 + 0.05)]), rng.uniform(1.0, 1.2), "hood"))
    top = h - 0.1
    for s in (-1, 1):
        if rng.random() < gone:
            continue
        P = [(s * (w / 2 + 0.03), z1 + 0.05), (s * (w / 2 - 0.09), z1 + 0.05), (s * 0.02, top - 0.14), (0.0, top), (s * 0.06, top)]
        out.append(("stone", *hull([(x, y, z) for x, z in P for y in (-0.02, d - 0.02)]), rng.uniform(1.0, 1.25), "hood"))
    if rng.random() >= gone:
        V, F = G.lathe([(0, 0), (0.03, 0), (0.022, 0.04), (0.05, 0.07), (0.022, 0.1), (0.0, 0.13)], 6)
        out.append(("stone", V + [0, d / 2 - 0.02, top - 0.02], F, 1.2, "hood"))
    fh = min(z1 - z0 - 0.04, rng.uniform(1.0, 1.18))
    for mat, V, F, tone, kind in figure(rng, fh, state, fine):
        V = np.column_stack([V[:, 0], np.maximum(V[:, 1], -0.125), V[:, 2]])  # its back flat to the field
        out.append((mat, V + [rng.uniform(-0.02, 0.02), 0.115, z0], F, tone * rng.uniform(1.15, 1.3) if mat == "stone" else tone, kind))
    if state != "whole":  # what broke off lies on the shelf
        for _ in range(2):
            V, F = rock(rng, rng.uniform(0.05, 0.11, 3), 5)
            out.append(("stone", V + [rng.uniform(-0.2, 0.2), rng.uniform(0.2, 0.27), z0 + 0.04], F, rng.uniform(1.0, 1.3), "rubble"))
    return out


def lancet(rng, w=0.8, h=1.7, gone=0.0, fine=True):
    """A blind lancet on the wall from z 0: jambs, two orders of voussoirs, a sill, a dark field with a mullion."""
    out, R = [], 0.9 * w
    spring = h - np.sqrt(max(R * R - (R - w / 2) ** 2, 0.0)) - 0.12
    fr = _Flat()
    for polys, y0, tone in ((kit.voussoirs(-w / 2, w / 2, spring, R, n=4 if fine else 3, width=0.12), 0.1, (1.0, 1.3)),
                            (kit.voussoirs(-w / 2 + 0.06, w / 2 - 0.06, spring, R - 0.06, n=3, width=0.06), 0.055, (0.75, 0.95))):
        for p in polys:
            if rng.random() >= gone:
                out.append(("stone", *kit.block(p, -y0 - 0.012 * rng.random(), 0.02, 0.008), rng.uniform(*tone), "lancet"))
    for s in (-1, 1):  # jambs in courses
        zs = np.linspace(0.08, spring, 4)
        for za, zb in zip(zs[:-1], zs[1:]):
            if rng.random() >= gone * 0.6:
                x0, x1 = sorted((s * w / 2, s * (w / 2 + 0.12)))
                out.append(("stone", *kit.block([(x0, za), (x1, za), (x1, zb), (x0, zb)], -0.085 - 0.012 * rng.random(), 0.02, 0.008), rng.uniform(1.0, 1.3), "lancet"))
    out.append(("stone", *kit.block([(-w / 2 - 0.16, 0.0), (w / 2 + 0.16, 0.0), (w / 2 + 0.16, 0.08), (-w / 2 - 0.16, 0.08)], -0.13, 0.02, 0.012), 1.15, "lancet"))
    line = kit.arch_line(-w / 2 + 0.06, w / 2 - 0.06, spring, R - 0.06, n=5)
    a = line[0, 0]
    for poly in (np.vstack([line[:5], [[0.0, 0.08]], [[a, 0.08]]]), np.vstack([line[4:], [[-a, 0.08]], [[0.0, 0.08]]])):  # the dark field, a convex half each side
        out.append(("stone", *kit.block(poly, -0.012, 0.02), 0.4, "field"))
    fork = spring - 0.12 * w  # the tracery: a mullion forking to the arch at each side
    bars = [((0.0, 0.08), (0.0, fork))] + [((0.0, fork), (0.97 * line[i, 0], line[i, 1])) for i in (2, 6)]
    for (xa, za), (xb, zb) in bars if rng.random() >= gone else bars[:1]:
        d = np.array([zb - za, xa - xb]) / np.hypot(xb - xa, zb - za) * 0.026
        out.append(("stone", *hull([(x + q * d[0], y, z + q * d[1]) for x, z in ((xa, za), (xb, zb)) for q in (-1, 1) for y in (0.02, -0.05)]), 0.95, "lancet"))
    return [(m, fr(V), F, t, k) for m, V, F, t, k in out]


class _Flat:
    """kit's bay axes (y into the stone) as the makers' (y out of it)."""

    def __call__(self, V):
        return np.asarray(V, float) * [1, -1, 1]


def respond(rng, h, w=0.3, out=0.13, weather=True):
    """A pier on the wall from z 0 to h: a stepped corbel under it, coursed stones, a weathered cap."""
    o = []
    for q, wk, z0, z1 in ((0.05, 0.6, 0.0, 0.06), (0.09, 0.82, 0.06, 0.12), (out, 1.0, 0.12, 0.2)):
        o.append(("stone", *hull([(s * wk * w / 2, y, z) for s in (-1, 1) for y in (-0.02, q) for z in (z0, z1)]), rng.uniform(1.0, 1.25), "respond"))
    top = h - (0.22 if weather else 0.0)
    zs = np.linspace(0.2, top, max(int(round((top - 0.2) / 0.42)), 1) + 1)
    for k, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        e = 0.012 * (k % 2)
        V, F = kit.block([(-w / 2 + e, za), (w / 2 - e, za), (w / 2 - e, zb), (-w / 2 + e, zb)], -out + 0.01 * rng.random(), 0.02, 0.008)
        o.append(("stone", V * [1, -1, 1], F, rng.uniform(0.9, 1.25), "respond"))
    if weather:
        o.append(("stone", *hull([(s * (w / 2 + 0.02), y, z) for s in (-1, 1) for y, z in ((-0.02, top), (out + 0.03, top), (out + 0.03, top + 0.05), (-0.02, h))]),
                  rng.uniform(1.05, 1.3), "respond"))
    return o


def strip(rng, h, w=0.3, plinth=0.3):
    """The respond's foot under head height: a pilaster within the relief, on a plinth."""
    o = []
    zs = np.r_[0.0, plinth, np.linspace(plinth, h, max(int(round((h - plinth) / 0.42)), 1) + 1)[1:]]
    for k, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        e = 0.03 if k == 0 else 0.0
        V, F = kit.block([(-w / 2 - e, za), (w / 2 + e, za), (w / 2 + e, zb), (-w / 2 - e, zb)], -(RELIEF - 0.012) + 0.008 * rng.random(), 0.02, 0.008)
        o.append(("stone", V * [1, -1, 1], F, rng.uniform(0.8, 0.95) if k == 0 else rng.uniform(1.0, 1.3), "strip"))
    return o


def corbel_table(rng, L, gone=0.08, every=0.5, drop=0.36, out=0.24):
    """A corbel table along x 0..L under a ceiling at z 0: brackets and the moulded course they carry, some fallen."""
    o = []
    n = max(int(round(L / every)), 1)
    xs = np.linspace(0, L, n + 1)
    prof = [(-0.02, -drop), (0.03, -drop), (0.11, -drop + 0.05), (out - 0.05, -0.19), (out - 0.02, -0.1), (-0.02, -0.1)]
    for xa, xb in zip(xs[:-1], xs[1:]):
        if rng.random() < gone:
            continue
        m, w = (xa + xb) / 2, rng.uniform(0.11, 0.14)
        o.append(("stone", *kit.rings(*[np.column_stack([np.full(len(prof), x), [p[0] for p in prof], [p[1] for p in prof]]) for x in (m - w / 2, m + w / 2)]),
                  rng.uniform(0.95, 1.3), "corbel"))
    cuts = np.r_[0.0, np.arange(rng.uniform(0.5, 0.9), L - 0.3, 0.85), L]
    cp = [(-0.02, -0.1), (out, -0.1), (out + 0.035, -0.06), (out + 0.035, 0.0), (-0.02, 0.0)]
    for xa, xb in zip(cuts[:-1], cuts[1:]):
        if rng.random() < gone * 0.6:
            continue
        o.append(("stone", *kit.rings(*[np.column_stack([np.full(len(cp), x), [p[0] for p in cp], [p[1] for p in cp]]) for x in (xa + 0.004, xb - 0.004)]),
                  rng.uniform(0.9, 1.2), "cornice"))
    return o


def string(rng, L, gone=0.1, out=0.13, high=0.11):
    """A string course along x 0..L from z 0 up: chamfered under, in stones, some fallen."""
    o = []
    cuts = np.r_[0.0, np.arange(rng.uniform(0.4, 0.7), L - 0.25, 0.62), L]
    prof = [(-0.02, 0.0), (0.035, 0.0), (out, 0.55 * high), (out, high), (-0.02, high)]
    for xa, xb in zip(cuts[:-1], cuts[1:]):
        if rng.random() < gone:
            continue
        o.append(("stone", *kit.rings(*[np.column_stack([np.full(len(prof), x), [p[0] for p in prof], [p[1] for p in prof]]) for x in (xa + 0.004, xb - 0.004)]),
                  rng.uniform(1.0, 1.25), "string"))
    return o


def links(p0, p1, link=0.1, fine=True):
    """Chain links from p0 to p1: open rings turned a quarter each (fine), else flat lozenges."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    L = np.linalg.norm(p1 - p0)
    R = G.basis(p1 - p0, [0.31, 0.2, 0.93] if abs((p1 - p0)[2]) < 0.9 * L else [1, 0, 0])
    k = max(int(L / (link * 0.72)), 1)
    t = np.linspace(0, 2 * np.pi, 6, endpoint=False)
    parts = []
    for i in range(k):
        if fine:
            ring = np.column_stack([0.33 * link * np.cos(t), np.zeros(6), 0.5 * link * np.sin(t)])
            V, F = G.tube3(np.vstack([ring, ring[:1]]), 0.1 * link, 3)
        else:
            V, F = hull([(0.3 * link * a, s * 0.08 * link, 0.5 * link * b) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1)) for s in (-1, 1)])
        if i % 2:
            V = V[:, [1, 0, 2]]
        parts.append((V @ R.T + p0 + (p1 - p0) * (i + 0.5) / k, F))
    return G.join(*parts)


def chain(rng, L, end="hook", fine=True):
    """A chain hanging from the origin down L m, and what hangs on it: hook, hoop (a corona on three chains, its
    prickets bare), cage (an iron cage, empty), stone (a broken voussoir in a sling), none (snapped)."""
    o = [("iron", *hull([(0.05 * np.cos(a), 0.05 * np.sin(a), z) for a in np.arange(6) * np.pi / 3 for z in (0.0, -0.035)]), 1.0, "chain")]
    sway = np.array([rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), 0.0]) * L
    foot = np.array([0, 0, -L]) + sway
    o.append(("iron", *links((0, 0, -0.03), foot, fine=fine), 1.0, "chain"))
    if end == "hook":
        path = foot + np.array([(0, 0, 0), (0, 0, -0.07), (0.03, 0, -0.12), (0.07, 0, -0.12), (0.09, 0, -0.07), (0.085, 0, -0.03)])
        o.append(("iron", *G.tube3(path, np.linspace(0.016, 0.006, 6), 4), 1.0, "chain"))
    elif end == "hoop":
        r, z = 0.34, foot[2] - 0.42
        t = np.linspace(0, 2 * np.pi, 13)
        ring = np.column_stack([foot[0] + r * np.cos(t), foot[1] + r * np.sin(t), np.full(13, z)])
        tilt = G.rotx(rng.uniform(-0.12, 0.12))
        ring = (ring - foot) @ tilt.T + foot
        for a, b in zip(ring[:-1], ring[1:]):
            m = (a + b) / 2 - foot
            m = m / np.linalg.norm(m[:2]) * [1, 1, 0]
            o.append(("iron", *hull([p + m * q + [0, 0, zz] for p in (a, b) for q in (-0.012, 0.012) for zz in (-0.035, 0.035)]), 1.0, "hoop"))
        for i in (0, 4, 8):
            o.append(("iron", *links(foot, ring[i], link=0.07, fine=False), 1.0, "chain"))
        for i in range(0, 12, 2):  # prickets, a stub of wax on some
            o.append(("iron", *hull([ring[i] + [x, y, zz] for x in (-0.012, 0.012) for y in (-0.012, 0.012) for zz in (0.03, 0.11)]), 1.0, "hoop"))
            if rng.random() < 0.6:
                V, F = G.lathe([(0, 0), (0.022, 0), (0.02, rng.uniform(0.03, 0.08)), (0, 0.09)], 5)
                o.append(("bone", V + ring[i] + [0, 0, 0.1], F, 0.6, "hoop"))
    elif end == "cage":
        r, hh = 0.16, 0.5
        top = foot + [0, 0, -0.1]
        for z, rr in ((0.0, 0.07), (-0.12, r), (-hh, r), (-hh - 0.07, 0.09)):
            t = np.linspace(0, 2 * np.pi, 9)
            ring = top + np.column_stack([rr * np.cos(t), rr * np.sin(t), np.full(9, z)])
            o.append(("iron", *G.tube3(ring, 0.009, 3), 1.0, "cage"))
        for a in np.arange(8) * np.pi / 4:
            d = np.array([np.cos(a), np.sin(a), 0])
            path = top + np.array([d * 0.07, d * r + [0, 0, -0.12], d * r + [0, 0, -hh], d * 0.09 + [0, 0, -hh - 0.07]])
            o.append(("iron", *G.tube3(path, 0.007, 3), 1.0, "cage"))
        o.append(("iron", *links(foot, top, link=0.05, fine=False), 1.0, "chain"))
    elif end == "stone":
        V, F = rock(rng, (0.34, 0.24, 0.2), 4)
        V = V @ turned(rng, 0.5).T + foot + [0, 0, -0.2]
        o.append(("stone", V, F, rng.uniform(0.9, 1.2), "slung"))
        for s in (-1, 1):
            path = foot + np.array([(0, 0, 0), (s * 0.13, 0, -0.1), (s * 0.19, 0, -0.2), (s * 0.13, 0, -0.31), (0, 0, -0.33)])
            o.append(("iron", *G.tube3(path, 0.011, 3), 1.0, "chain"))
    return o


def tendrils(rng, n, L, spread=0.25, r=0.028):
    """Dead roots hanging from about the origin, each down to as much as L m, winding, thinning to a hair."""
    o = []
    for _ in range(n):
        ln = L * rng.uniform(0.35, 1.0)
        k = max(int(ln / 0.16), 3)
        d = np.cumsum(rng.normal(0, 0.022, (k + 1, 2)), axis=0) * [1, 0.5] + [rng.uniform(-spread, spread), rng.uniform(0.0, spread)]
        path = np.column_stack([d[:, 0], np.maximum(d[:, 1], -0.01), -np.linspace(0.0, ln, k + 1)])
        rr = np.linspace(r * rng.uniform(0.5, 1.0), 0.004, k + 1)
        o.append(("root", *G.tube3(path, rr, 4), rng.uniform(1.4, 2.4), "root"))
    return o


def teeth(rng, L, deep=0.9, out=0.3, gone=0.25):
    """The broken courses under a floor's lip along x 0..L, from z 0 down: stones corbelled back into the dark, ragged."""
    o = []
    rows = max(int(round(deep / 0.24)), 1)
    for k in range(rows):
        za, zb = -deep * (k + 1) / rows, -deep * k / rows
        x = rng.uniform(-0.1, 0.2)
        reach = out * (1 - k / rows) ** 1.4
        while x < L:
            w = rng.uniform(0.3, 0.75)
            if rng.random() >= gone + 0.12 * k and x + w > 0.0:
                q = reach * rng.uniform(0.35, 1.0)
                xa, xb = max(x, 0.0), min(x + w, L)
                if xb - xa > 0.08:
                    P = [(xa, -0.02, za), (xb, -0.02, za), (xa, -0.02, zb), (xb, -0.02, zb), (xa + rng.uniform(0, 0.05), q, zb),
                         (xb - rng.uniform(0, 0.05), q * rng.uniform(0.7, 1.0), zb), (xa + rng.uniform(0, 0.08), q * rng.uniform(0.3, 0.8), za + rng.uniform(0, 0.08)),
                         (xb - rng.uniform(0, 0.08), q * rng.uniform(0.3, 0.8), za + rng.uniform(0, 0.08))]
                    o.append(("stone", *hull(P), rng.uniform(0.6, 1.1) * (1 - 0.5 * k / rows), "teeth"))
            x += w + 0.012
    return o


def pebbles(rng, n, L, y=(0.04, 0.2), size=(0.03, 0.09)):
    """Fallen bits along x 0..L on a shelf at z 0."""
    o = []
    for _ in range(n):
        s = rng.uniform(*size, 3) * [1.4, 1.0, 0.7]
        V, F = rock(rng, s, 4)
        o.append(("stone", V @ G.rotz(rng.uniform(0, 3)).T + [rng.uniform(0, L), rng.uniform(*y), s[2] / 2], F, rng.uniform(0.8, 1.3), "rubble"))
    return o


def chunk(rng, kind, size=1.0):
    """A piece of the fortress adrift, about the origin: arch (voussoirs of a broken arcade on its pier), stair (a few
    steps on their string), wall (ragged courses), column (drums and a capital), blocks (loose stones)."""
    o = []
    if kind == "arch":
        w, R = 1.9 * size, 1.5 * size
        vs = kit.voussoirs(-w / 2, w / 2, 0.0, R, n=5, width=0.28 * size)
        keep = int(rng.integers(4, 9))
        for p in vs[:keep]:
            o.append(("stone", *kit.block(p, -0.25 * size, 0.25 * size, 0.012), rng.uniform(0.8, 1.2), "drift"))
        zs = np.linspace(-1.9 * size, 0.0, 5)
        for za, zb in zip(zs[:-1], zs[1:]):
            e = rng.uniform(0, 0.04)
            o.append(("stone", *kit.block([(-w / 2 - 0.4 * size + e, za), (-w / 2 - e, za), (-w / 2 - e, zb), (-w / 2 - 0.4 * size + e, zb)], -0.27 * size, 0.27 * size, 0.012),
                      rng.uniform(0.8, 1.2), "drift"))
        o.append(("stone", *kit.block([(-w / 2 - 0.48 * size, -0.02), (-w / 2 + 0.08 * size, -0.02), (-w / 2 + 0.08 * size, 0.1 * size), (-w / 2 - 0.48 * size, 0.1 * size)],
                                      -0.31 * size, 0.31 * size, 0.012), 1.2, "drift"))
    elif kind == "stair":
        n, run, rise, w = int(rng.integers(3, 7)), 0.3 * size, 0.2 * size, 1.5 * size
        for i in range(n):
            P = [(0.0, i * run, i * rise - 0.26 * size), (0.0, (i + 1) * run + 0.03, (i + 1) * rise - 0.26 * size), (0.0, i * run, (i + 1) * rise),
                 (0.0, (i + 1) * run + 0.03, (i + 1) * rise)]
            jag = rng.uniform(-0.18, 0.0) * size
            o.append(("stone", *hull([(x, y, z) for x in (jag, w + rng.uniform(-0.15, 0.0) * size) for _, y, z in P]), rng.uniform(0.85, 1.25), "drift"))
            o.append(("stone", *hull([(x, (i + 1) * run + y, (i + 1) * rise + z) for x in (jag - 0.01, w) for y, z in ((0.0, 0.0), (0.035, -0.01), (0.035, -0.045), (0.0, -0.05))]),
                      1.3, "drift"))
        for x in (-0.2 * size, w) if rng.random() < 0.7 else (w,):  # a string wall beside the steps, its coping, broken short
            m = int(rng.integers(2, n + 1))
            P = [(0.0, -0.5 * size), (m * run, m * rise - 0.5 * size), (m * run, m * rise + 0.55 * size), (0.0, 0.55 * size)]
            o.append(("stone", *hull([(x + q, y, z) for y, z in P for q in (0.0, 0.2 * size)]), rng.uniform(0.8, 1.1), "drift"))
            P = [(0.0, 0.55 * size), (m * run, m * rise + 0.55 * size), (m * run, m * rise + 0.63 * size), (0.0, 0.63 * size)]
            o.append(("stone", *hull([(x + q, y, z) for y, z in P for q in (-0.03 * size, 0.23 * size)]), 1.25, "drift"))
    elif kind == "wall":
        rows, x0 = int(rng.integers(3, 6)), 0.0
        for k in range(rows):
            x, x1 = x0 + rng.uniform(-0.3, 0.3) * size, rng.uniform(1.4, 2.6) * size
            while x < x1:
                w = rng.uniform(0.5, 0.95) * size
                if rng.random() > 0.12:
                    V, F = kit.block([(x, k * 0.4 * size), (x + w, k * 0.4 * size), (x + w, (k + 1) * 0.4 * size), (x, (k + 1) * 0.4 * size)],
                                     -0.2 * size - rng.uniform(0, 0.03), 0.2 * size + rng.uniform(0, 0.03), 0.012)
                    o.append(("stone", V, F, rng.uniform(0.8, 1.2), "drift"))
                x += w + 0.01
    elif kind == "column":
        z = 0.0
        for k in range(int(rng.integers(2, 5))):
            hh = rng.uniform(0.45, 0.7) * size
            V, F = G.lathe([(0, 0), (0.26 * size, 0), (0.26 * size, hh), (0, hh)], 8)
            o.append(("stone", V @ G.rotz(rng.uniform(0, 1)).T + [rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), z], F, rng.uniform(0.85, 1.2), "drift"))
            z += hh + 0.01
        V, F = G.lathe([(0, 0), (0.26 * size, 0), (0.3 * size, 0.05 * size), (0.26 * size, 0.1 * size), (0.42 * size, 0.3 * size), (0.42 * size, 0.38 * size), (0, 0.38 * size)], 8)
        o.append(("stone", V + [0, 0, z], F, 1.25, "drift"))
    else:
        for _ in range(int(rng.integers(3, 7))):
            V, F = rock(rng, rng.uniform(0.25, 0.7, 3) * size, 3)
            o.append(("stone", V @ turned(rng).T + rng.uniform(-1.2, 1.2, 3) * size, F, rng.uniform(0.8, 1.2), "drift"))
    c = np.vstack([p[1] for p in o]).mean(0)
    return [(m, V - c, F, t, k) for m, V, F, t, k in o]


def great_arch(rng, S, deep=0.6, width=0.44, keep=(1.0, 1.0), point=0.74):
    """A great arch across x 0..S from z 0 (y its thickness; point: its radius over its span, 0.5 round): two orders
    of voussoirs, the share `keep` of each side standing, and the rag of wall each haunch still carries."""
    o, R, a0, a1 = [], point * (S - 2 * width), width, S - width
    n = max(int(round(0.5 * np.pi * R / 0.55)), 4)
    Ro = R + width
    for vs, y, tone in ((kit.voussoirs(a0, a1, 0.0, R, n=n, width=width), deep / 2, (0.95, 1.3)),
                        (kit.voussoirs(a0 + 0.16, a1 - 0.16, 0.0, R - 0.16, n=n, width=0.16), deep * 0.3, (0.7, 0.95))):
        for side, k in ((0, keep[0]), (1, keep[1])):
            for p in vs[side * n:side * n + int(round(k * n))]:
                o.append(("stone", *kit.block(p, -y - 0.03 * rng.random(), y + 0.03 * rng.random(), 0.02), rng.uniform(*tone), "span"))
    for side, k in ((0, keep[0]), (1, keep[1])):  # the haunch's wall, in courses, ragged at its top
        top = min(k, rng.uniform(0.35, 0.8)) * Ro * 0.9
        zs = np.arange(0.0, top, 0.5)
        for za, zb in zip(zs[:-1], zs[1:]):
            xa, xb = Ro - np.sqrt(Ro * Ro - za * za), Ro - np.sqrt(Ro * Ro - zb * zb)
            if xb < 0.12:
                continue
            P = np.array([(0.0, za), (xa, za), (xb, zb), (0.0, zb)])
            if xa < 0.02:
                P = P[[0, 2, 3]]
            if side:
                P = (P * [-1, 1] + [S, 0])[::-1]
            o.append(("stone", *kit.block(P, -deep * 0.42 - 0.03 * rng.random(), deep * 0.42, 0.015), rng.uniform(0.75, 1.1), "span"))
    return o


def colossus(rng, h=3.0, state="whole"):
    """A great cowled mourner on a bracket of three corbels, its feet at z 0, its back to the wall: never a face."""
    k, o = h / 1.3, []
    d = 0.42 * k
    for q, wk, z0, z1 in ((0.3 * d, 0.5, -0.56, -0.38), (0.65 * d, 0.76, -0.38, -0.2), (d, 1.0, -0.2, 0.0)):
        o.append(("stone", *hull([(sg * wk * 0.3 * k, y, z) for sg in (-1, 1) for y in (0.0, q) for z in (z0, z1 - 0.012)]), rng.uniform(0.95, 1.25), "colossus"))
    for mat, V, F, tone, _ in figure(rng, h, state, True):
        V = np.column_stack([V[:, 0], np.maximum(V[:, 1], -0.13 * k), V[:, 2]])
        o.append((mat, V + [0.0, 0.13 * k + 0.02, 0.0], F, tone * rng.uniform(1.1, 1.3) if mat == "stone" else tone, "colossus"))
    return o


def nosing(rng, L, out=0.034, deep=0.05, gone=0.12):
    """A step's nose along x from 0 to L, its edge at z 0 (y out of the riser): a roll worn low where feet fell, in
    lengths, some broken away."""
    prof = np.array([(0.0, -deep), (0.6 * out, -0.9 * deep), (out, -0.5 * deep), (0.88 * out, -0.12 * deep), (0.35 * out, 0.0), (0.0, 0.0)])
    xs = [0.0]
    while xs[-1] < L - 0.25:
        xs.append(min(xs[-1] + rng.uniform(0.3, 0.62), L))
    xs[-1] = L
    c, w = rng.uniform(0.35, 0.65) * L, max(0.28 * L, 0.3)  # where the feet fell
    worn = lambda x: 1.0 - rng.uniform(0.35, 0.6) * np.exp(-((x - c) / w) ** 2)  # noqa: E731
    o = []
    for a, b in zip(xs[:-1], xs[1:]):
        if rng.random() < gone or b - a < 0.06:
            continue
        a, b = a + rng.uniform(0.0, 0.02), b - rng.uniform(0.0, 0.02)
        P = [(x, y * k, z * (0.6 + 0.4 * k)) for x, k in ((a, worn(a)), (b, worn(b))) for y, z in prof]
        o.append(("stone", *hull(P), rng.uniform(1.05, 1.3), "nosing"))
    return o


def ashlar(rng, L, H, most=0.03, gone=0.14):
    """A bare face L by H (x along, z across, y out) faced in ashlar: courses of stones each a little proud, their
    joints open between them, corners knocked off, a stone here and there fallen from its bed."""
    n, up = np.array([0.0, 1.0, 0.0]), np.zeros(3)
    rows = max(int(round(H / rng.uniform(0.32, 0.46))), 1)
    zs = np.linspace(0, H, rows + 1)
    o = []
    for k, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        x = -rng.uniform(0.0, 0.5) if k % 2 else 0.0
        while x < L - 0.02:
            xb = min(x + rng.uniform(0.45, 1.05), L)
            if L - xb < 0.25:
                xb = L
            xa, x = max(x, 0.0), xb
            if rng.random() < gone or xb - xa < 0.08:
                continue
            V, F = G.box([xa + 0.007, 0.0, za + 0.007], [xb - 0.007, rng.uniform(0.4, 1.0) * most, zb - 0.007])
            r = rng.random()
            got = chip(V, n, up, rng) if r < 0.4 else spall(V, n, up, rng) if r < 0.52 else None
            if got is not None and rng.random() < 0.4:
                got = chip(got[0], n, up, rng) or got
            o.append(("stone", *(got or (V, F)), rng.uniform(0.82, 1.18), "ashlar"))
    return o


def top_ok(h, drop):
    """A wall this high has room for a string under its table."""
    return h - drop - HEAD >= 0.45


# ---- the rule ----

class Frame:
    """A place on a wall: x along `along`, y out of its stone along `out`, z up, from p."""

    def __init__(self, p, along, out):
        self.p, self.M = np.asarray(p, float), np.column_stack([along, out, (0, 0, 1.0)])

    def __call__(self, V):
        return np.asarray(V, float) @ self.M.T + self.p


class Ruin:
    """A room's ruin: the kit laid by the rule, inside the room's triangles and off what is already there."""

    def __init__(self, room, rule, rng, moving=()):
        self.room, self.R, self.rng = room, rule, rng
        b = room.solid
        self.lo, self.hi = np.array([x.lo for x in b]), np.array([x.hi for x in b])
        self.sp = np.array([x.span for x in b])
        self.start = room.start[:3]
        zl = np.vstack([np.column_stack([self.lo[:, :2], self.hi[:, 2] - 0.3]), [[*self.lo[:, :2].min(0), self.start[2] - 0.3]]])
        zh = np.vstack([np.column_stack([self.hi[:, :2], self.hi[:, 2] + HEAD]), [[*self.hi[:, :2].max(0), self.start[2] + HEAD]]])
        self.zones = (zl, zh)  # where the cut must be its colliders
        held = [(pc["V"].min(0), pc["V"].max(0)) for pc in room.pieces if pc["kind"] != "core" and pc["face"] is None]
        for lo in moving:
            part = lo.part.astype(int)
            a, c = np.full((part.max() + 1, 3), np.inf), np.full((part.max() + 1, 3), -np.inf)
            for K in lo.keys:
                np.minimum.at(a, part, K)
                np.maximum.at(c, part, K)
            held += [(x, y) for x, y in zip(a, c) if np.isfinite(x[0])]
        self.held = (np.array([h[0] for h in held]).reshape(-1, 3), np.array([h[1] for h in held]).reshape(-1, 3))
        tones = [pc["tone"] for pc in room.pieces if pc["material"] == "stone" and pc["kind"] != "core"]
        tones += [float(np.median(lo.tone)) for lo in moving if lo.material == "stone"] * 500
        self.tone = float(np.median(tones)) if tones else 1.0
        base = sum(len(pc["F"]) for pc in room.pieces) + sum(len(lo.tris) for lo in moving)
        self.left = max(rule["cut"] - base, min(rule["least"], 59_000 - base), 0)
        self.keep = self.left * 0.55  # what wear leaves the other modules
        self.count, self.skins = {}, None

    # -- space --

    def _hits(self, box, lo, hi, pad):
        a, b = box
        return len(a) > 0 and bool(np.any(np.all((a < hi - pad) & (b > lo + pad), axis=1)))

    def free(self, lo, hi, relief=False, loose=False):
        """Nothing of the room in the box lo..hi: no collider zone (unless relief), and (unless loose) no box and
        nothing its dress() laid."""
        lo, hi = np.asarray(lo, float), np.asarray(hi, float)
        if not relief:
            zl, zh = self.zones
            for i in np.flatnonzero(np.all((zl < hi - 1e-4) & (zh > lo + 1e-4), axis=1)):
                a, b = np.maximum(lo, zl[i]), np.minimum(hi, zh[i])  # what of it is in the zone: fine if buried in a box
                if not np.any(np.all((self.lo <= a + 1e-3) & (self.hi >= b - 1e-3), axis=1)):
                    return False
        return loose or (not self._hits((self.lo, self.hi), lo, hi, 0.03) and not self._hits(self.held, lo, hi, 0.012))

    def hold(self, lo, hi):
        self.held = (np.vstack([self.held[0], lo]), np.vstack([self.held[1], hi]))

    def column(self, x, y, span):
        """The boxes over (x, y) alive in the span: their bottoms and tops."""
        m = (self.lo[:, 0] <= x) & (self.hi[:, 0] >= x) & (self.lo[:, 1] <= y) & (self.hi[:, 1] >= y) & (self.sp[:, 0] <= span[1]) & (self.sp[:, 1] >= span[0])
        return self.lo[m, 2], self.hi[m, 2]

    def ray(self, o, d, w):
        """How far o + t d runs to the first box alive at w (inf: it leaves the room)."""
        m = (self.sp[:, 0] <= w) & (self.sp[:, 1] >= w)
        with np.errstate(divide="ignore", invalid="ignore"):
            t1, t2 = (self.lo[m] - o) / d, (self.hi[m] - o) / d
        tn, tf = np.nanmax(np.minimum(t1, t2), axis=1), np.nanmin(np.maximum(t1, t2), axis=1)
        hit = (tn <= tf) & (tf > 0)
        return float(np.min(np.where(hit, np.maximum(tn, 0.0), np.inf))) if len(tn) else np.inf

    def sees(self, p):
        """His eye at the start sees the point."""
        eye = self.start + [0, 0, 1.6]
        d = np.asarray(p, float) - eye
        L = np.linalg.norm(d)
        return self.ray(eye, d / L, float(self.room.start[3])) >= L - 0.05

    # -- laying --

    def put(self, made, fr=None, span=ALL, tone=None, far=0.0, taper=0.0, relief=False, check=True, on=None, each=False):
        """The maker's pieces through the frame, if they fit the triangles left and stand free (check False: of the
        collider zones only); on: a point in the box they face, whose material and tone they take; True if laid."""
        made = [(m, (fr(V) if fr is not None else np.asarray(V, float)), F, t, k) for m, V, F, t, k in made]
        if each:  # a piece that cannot stand is left out: the rest stands broken
            made = [pc for pc in made if self.free(pc[1].min(0), pc[1].max(0), relief, not check)]
        if not made:
            return False
        need = sum(len(F) for _, _, F, _, _ in made)
        A = np.vstack([V for _, V, _, _, _ in made])
        lo, hi = A.min(0), A.max(0)
        if need > self.left or not (each or self.free(lo, hi, relief, not check)):
            return False
        tone, skin = self.tone if tone is None else tone, "stone"
        if on is not None and self.skins:
            i = np.flatnonzero(np.all((self.lo <= on) & (self.hi >= on), axis=1))
            if len(i):
                skin, tone = self.skins[i[0]]
        for mat, V, F, t, kind in made:
            self.room.span, self.room.kind, self.room.face = np.array(span, float), kind, None
            self.room.add(skin if mat == "stone" else mat, V, F, tone=t * tone if mat == "stone" else t)
            self.room.pieces[-1].update(far=far, taper=taper)
            self.count[kind] = self.count.get(kind, 0) + 1
        self.left -= need
        self.hold(lo, hi)
        return True

    def near(self, p, span=None):
        """m from the nearest of his starts (the rule's eyes too; with a span: those whose w it holds, else 30 m more)."""
        eyes = [self.room.start] + [np.asarray(e, float) for e in self.R.get("eyes", ())]
        return min(float(np.linalg.norm(np.asarray(p, float) - e[:3])) + (0.0 if span is None or span[0] - 0.3 <= e[3] <= span[1] + 0.3 else 30.0) for e in eyes)

    # -- sites --

    def walls(self, shown, planes, joined=False):
        """Each upright face's free runs: (frame of its foot, span, length, floor z, top z, open to the sky); joined:
        a wall the breach cut into columns as one run, to its lowest column's top."""
        out = []
        for (key, span), rects in sorted(shown.items()):
            f = planes[key]
            if f.a == 2:
                continue
            if joined:
                runs = []
                for r in sorted(rects):
                    if runs and abs(r[0] - runs[-1][1]) < 1e-6 and abs(r[2] - runs[-1][2]) < 1e-6 and min(r[3], runs[-1][3]) > self.start[2] + HEAD + 0.05:
                        runs[-1] = (runs[-1][0], r[1], r[2], min(runs[-1][3], r[3]))
                    else:
                        runs.append(tuple(r))
                rects = runs
            for u0, u1, v0, v1 in rects:
                us = np.arange(u0 + 0.1, u1, 0.2)
                sig = []
                for u in us:
                    p = np.zeros(3)
                    p[f.u], p[f.a] = u, f.c + f.s * 0.25
                    bot, top = self.column(p[0], p[1], span)
                    floors = top[(top >= v0 - 0.01) & (top < v1 - 0.4)]
                    row = []
                    for zf in np.unique(np.round(floors, 3)):
                        over = bot[bot > zf + 0.01]
                        zc = over.min() if len(over) else np.inf
                        row.append((float(zf), float(min(zc, v1)), not np.isfinite(zc)))
                    sig.append(tuple(row))
                i = 0
                while i < len(us):
                    j = i
                    while j + 1 < len(us) and sig[j + 1] == sig[i]:
                        j += 1
                    for zf, zt, sky in sig[i]:
                        ua, ub = us[i] - 0.1, us[j] + 0.1
                        p = np.zeros(3)
                        p[f.u], p[f.a], p[2] = ua, f.c, zf
                        along = np.eye(3)[f.u]
                        out.append({"fr": Frame(p, along, f.n), "span": span, "L": ub - ua, "zf": zf, "h": zt - zf, "sky": sky,
                                    "near": self.near(p + along * (ub - ua) / 2)})
                    i = j + 1
        return sorted(out, key=lambda s: s["near"])

    def lips(self, shown, planes):
        """Faces of a floor's edge over the void: (frame at the lip, span, length, how far down is free)."""
        out = []
        for (key, span), rects in sorted(shown.items()):
            f = planes[key]
            if f.a == 2:
                continue
            for u0, u1, v0, v1 in rects:
                if abs(v1 - self.start[2]) > 0.06:  # a lip is the edge of a floor at his own height
                    continue
                us = np.arange(u0 + 0.1, u1, 0.2)
                ok = []
                for u in us:
                    p = np.zeros(3)
                    p[f.u], p[f.a] = u, f.c + f.s * 0.25
                    bot, top = self.column(p[0], p[1], span)
                    under = top[top < v1 - 0.05]
                    free = v1 - (under.max() + HEAD if len(under) else -np.inf) if not np.any((bot < v1) & (top >= v1 - 0.01)) else 0.0
                    p[2] = v1 - 0.5
                    ok.append(free if self.sees(p) else 0.0)
                i = 0
                while i < len(us):
                    j = i
                    while j + 1 < len(us) and (ok[j + 1] > 0.8) == (ok[i] > 0.8):
                        j += 1
                    if ok[i] > 0.8:
                        p = np.zeros(3)
                        p[f.u], p[f.a], p[2] = us[i] - 0.1, f.c, v1 - 0.31
                        out.append({"fr": Frame(p, np.eye(3)[f.u], f.n), "span": span, "L": us[j] - us[i] + 0.2, "deep": min(min(ok[i:j + 1]) - 0.35, v1 - v0 - 0.31, 1.1),
                                    "near": self.near(p)})
                    i = j + 1
        return sorted(out, key=lambda s: s["near"])

    def soffits(self, shown, planes):
        """Places to hang from, over a floor with 2.9 m clear: (point, span, clear height), the nearest first."""
        out = []
        for (key, span), rects in sorted(shown.items()):
            f = planes[key]
            if f.a != 2 or f.s > 0:
                continue
            for x0, x1, y0, y1 in rects:
                for x in np.arange(x0 + 0.5, x1 - 0.4, 0.9):
                    for y in np.arange(y0 + 0.5, y1 - 0.4, 0.9):
                        q = np.array([x, y]) + self.rng.uniform(-0.2, 0.2, 2)
                        bot, top = self.column(q[0], q[1], span)
                        under = top[top < f.c - 0.01]
                        if not len(under):  # over the void: where he sees it
                            if not self.sees([q[0], q[1], f.c - 0.3]):
                                continue
                            under = np.array([f.c - 6.0])
                        if f.c - under.max() < 2.9:
                            continue
                        z = f.c
                        m = (self.held[0][:, 0] < q[0]) & (self.held[1][:, 0] > q[0]) & (self.held[0][:, 1] < q[1]) & (self.held[1][:, 1] > q[1]) & (self.held[0][:, 2] > under.max() + HEAD + 0.3)
                        if m.any():
                            z = float(self.held[0][m, 2].min()) + 0.01
                        out.append({"p": np.array([q[0], q[1], z]), "span": span, "clear": z - under.max(), "near": self.near([q[0], q[1], under.max()])})
        return sorted(out, key=lambda s: s["near"])

    # -- modules --

    def wear(self):
        """Every stone on a box's face may chip, spall, sink or stand proud."""
        W, rng = self.R["wear"], self.rng
        for pc in self.room.pieces:
            if pc["material"] != "stone" or pc["kind"] not in ("stone", "arch") or pc["face"] is None:
                continue
            f = pc["face"]
            n, c = f.n, np.eye(3)[f.a] * f.c
            r, V = rng.random(), pc["V"]
            got, tone = None, 1.0
            if r < W["chip"]:
                got = chip(V, n, c, rng)
                for _ in range(int(rng.integers(0, 3))):  # a corner breaks in more than one blow
                    got = got and (chip(got[0], n, c, rng) or got)
            elif r < W["chip"] + W["spall"]:
                got = spall(V, n, c, rng)
            elif r < W["chip"] + W["spall"] + W["sink"] and pc["kind"] == "stone":
                got, tone = sink(V, n, c), 0.55
            elif r < W["chip"] + W["spall"] + W["sink"] + W["proud"] and f.a != 2:
                P = proud(V, n, c)
                got = None if P is None else (P, pc["F"])
            if got is None or len(got[1]) - len(pc["F"]) > self.left - self.keep:
                continue
            self.left -= len(got[1]) - len(pc["F"])
            pc["V"], pc["F"], pc["tone"] = got[0], got[1], pc["tone"] * tone
            self.count["wear"] = self.count.get("wear", 0) + 1

    def wear_hand(self):
        """The stones the room's own dress() laid chip too: each from its flat front, down to its bed on a box."""
        W, rng = self.R["wear"], self.rng
        for pc in self.room.pieces:
            if pc["material"] != "stone" or pc["kind"] == "core" or pc["face"] is not None or not 8 <= len(pc["V"]) <= 16:
                continue
            V = pc["V"]
            size = V.max(0) - V.min(0)
            r = rng.random()
            if r >= W["chip"] + W["spall"] or np.sort(size)[1] < 0.16:
                continue
            m = V.mean(0)
            for a in np.argsort(size)[:2]:
                for sg in (1.0, -1.0):
                    n = np.eye(3)[a] * sg
                    back = m - n * ((m - V[np.argmin(V @ n)]) @ n)
                    q = back - n * 0.03
                    at = np.all((self.lo < q) & (self.hi > q), axis=1) & (self.sp[:, 0] <= pc["span"][1]) & (self.sp[:, 1] >= pc["span"][0])
                    if not at.any():
                        continue
                    face = float(((self.hi if sg > 0 else -self.lo)[at, a]).max())  # the bed: the box's face, if the stone is let into it
                    back = back + n * max(face - back @ n, 0.0)
                    thick = float((V @ n).max() - back @ n)
                    if not 0.012 <= thick <= 0.2 or self.room.inside((back + n * (thick + 0.03))[None], pc["span"])[0]:
                        continue
                    got = (chip if r < W["chip"] else spall)(V, n, back, rng)
                    if got is not None and len(got[1]) - len(pc["F"]) <= self.left - self.keep:
                        self.left -= len(got[1]) - len(pc["F"])
                        pc["V"], pc["F"] = got
                        self.count["wear"] = self.count.get("wear", 0) + 1
                    break
                else:
                    continue
                break

    def w_of(self, span):
        """A w the span holds, his own if it can be."""
        return float(np.clip(self.room.start[3], span[0], span[1]))

    def spans(self, walls):
        """Great arches thrown across the room over his head, wall to wall, most of them broken."""
        R, rng = self.R, self.rng
        used = []
        for s in walls:
            if len(used) >= R["spans"]:
                break
            if s["L"] < 1.0 or s["h"] < HEAD + 0.05:
                continue
            fr = s["fr"]
            along, n = fr.M[:, 0], fr.M[:, 1]
            for x in np.linspace(0.5, s["L"] - 0.5, max(int(s["L"] / 0.95), 1) + 1):
                p = fr([[x, 0.0, HEAD + 0.06]])[0]
                S = self.ray(p + n * 0.02, n, self.w_of(s["span"])) + 0.02
                if not 2.4 <= S <= 12.0:
                    continue
                mid = p + n * S / 2
                if any(np.linalg.norm(mid - q) < R["span_every"] * 0.85 for q in used):
                    continue
                bot, _ = self.column(mid[0], mid[1], s["span"])
                bot = bot[bot > p[2]]
                room = float(bot.min()) - p[2] - 0.5 if len(bot) else np.inf  # under a roof left whole: a lower arch
                point = next((k for k in (0.74, 0.6, 0.5) if np.sqrt(k * k - (k - 0.5) ** 2) * (S - 0.88) < room), None)
                if point is None:
                    continue
                keep = (1.0, 1.0) if rng.random() < 0.3 else tuple(rng.permutation([rng.uniform(0.45, 0.95), rng.uniform(0.0, 0.6)]))
                M = np.column_stack([n, along, (0, 0, 1.0)])
                if self.put(great_arch(rng, S, keep=keep, point=point), lambda V, M=M, p=p: np.asarray(V, float) @ M.T + p, s["span"], check=False, each=True):
                    used.append(mid)
                    if len(used) >= R["spans"]:
                        break

    def colossi(self, walls):
        """Great figures on brackets over head height, their backs to the walls."""
        R, rng = self.R, self.rng
        used = []
        for s in walls:
            if len(used) >= R["colossi"]:
                break
            if s["L"] < 1.5 or s["h"] < HEAD + 0.05:
                continue
            fr = s["fr"]
            p = fr([[s["L"] * rng.uniform(0.35, 0.65), 0.0, HEAD + 0.62]])[0]
            if any(np.linalg.norm(p - q) < 3.5 for q in used):
                continue
            up = self.ray(p + fr.M[:, 1] * 0.5, np.array([1e-9, 1e-9, 1.0]), self.w_of(s["span"]))
            h = min(rng.uniform(2.5, 3.5), up - 0.25)
            if h < 1.7:
                continue
            state = rng.choice(["whole", "whole", "headless"])
            if self.put(colossus(rng, h, state), Frame(p, fr.M[:, 0], fr.M[:, 1]), s["span"]):
                used.append(p)

    def adrift(self):
        """Masses of the fallen roof and walls hung in the air over the breach."""
        R, rng, L = self.R, self.rng, getattr(self.room, "line", None)
        kinds, got = ["wall", "arch", "column", "wall", "stair", "blocks"], 0
        if L is None:  # no shell to breach: about and over the boxes themselves
            a, b = self.lo.min(0), self.hi.max(0)
            for _ in range(R["adrift"] * 8):
                if got >= R["adrift"]:
                    break
                size = rng.uniform(2.2, 4.6)
                xy = rng.uniform(a[:2] - 3.0, b[:2] + 3.0)
                _, top = self.column(xy[0], xy[1], ALL)
                at = np.array([xy[0], xy[1], (top.max() if len(top) else self.start[2]) + HEAD + size * rng.uniform(1.2, 3.0)])
                Rm = turned(rng, 0.7)
                got += self.put([(m, V @ Rm.T + at, F, t, "adrift") for m, V, F, t, _ in chunk(rng, kinds[got % len(kinds)], size)], far=R["far"])
            return
        i, j = np.nonzero(np.isfinite(L.H))
        for k in rng.permutation(len(i))[:R["adrift"] * 8]:
            if got >= R["adrift"]:
                break
            size = rng.uniform(1.2, 2.1)
            at = np.array([L.x0 + (i[k] + rng.random()) * L.cell, L.y0 + (j[k] + rng.random()) * L.cell, L.H[i[k], j[k]] + size * rng.uniform(1.0, 2.6)])
            Rm = turned(rng, 0.7)
            made = [(m, V @ Rm.T + at, F, t, "adrift") for m, V, F, t, _ in chunk(rng, kinds[got % len(kinds)], size)]
            got += self.put(made)

    def curtains(self):
        """Thick dead roots let down through the breach from the roof's broken edges."""
        R, rng, L = self.R, self.rng, getattr(self.room, "line", None)
        if L is None:
            return
        H, sites = L.H, []
        n, m = H.shape
        for i in range(n):
            for j in range(m):
                if np.isfinite(H[i, j]):
                    continue
                for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    a, b = i + di, j + dj
                    if 0 <= a < n and 0 <= b < m and np.isfinite(H[a, b]):
                        c = np.array([L.x0 + (i + 0.5 + 0.5 * di) * L.cell, L.y0 + (j + 0.5 + 0.5 * dj) * L.cell])
                        sites.append((self.near([c[0], c[1], self.start[2]]), c, np.array([di, dj, 0.0]), H[a, b]))
        got = 0
        for _, c, out, h in sorted(sites, key=lambda q: q[0]):
            if got >= R["curtains"]:
                break
            q = c - out[:2] * 0.2
            bot, _ = self.column(q[0], q[1], ALL)
            bot = bot[bot > self.start[2] + HEAD]
            if not len(bot):
                continue
            z = float(bot.min())
            low = max(h - 0.2, self.start[2] + HEAD + 0.1)
            if z - low < 0.8:
                continue
            fr = Frame([c[0], c[1], z - 0.02], np.cross([0, 0, 1.0], out), out)
            got += self.put(tendrils(rng, int(rng.integers(4, 8)), min(z - low, 3.4), spread=0.42, r=0.085), fr, far=self.R["far"], check=False)

    def bays(self, walls):
        """Free walls in bays: a strip and a respond at each bay's side, a string at head height, a corbel table under
        the ceiling (a broken one under the sky), and in the bays figures in their aedicules and blind lancets by turns."""
        R, rng = self.R, self.rng
        figs = lans = 0
        for s in walls:
            fr, L, h, span = s["fr"], s["L"], s["h"], s["span"]
            if h < HEAD + 0.5 or L < 0.7:
                continue
            fine = s["near"] < R["near"]
            far = 0.0 if s["near"] < R["far"] - 8 else R["far"]
            at = lambda x, z: Frame(fr([[x, 0, z]])[0], fr.M[:, 0], fr.M[:, 1])  # noqa: E731
            drop = 0.36 if h - HEAD > 1.0 else 0.26
            n = max(int(round(L / R["bay"])), 1)
            xs = np.linspace(0, L, n + 1)
            table = 0
            for xa, xb in zip(xs[:-1], xs[1:]):
                table += self.put(corbel_table(rng, xb - xa, gone=0.3 if s["sky"] else 0.07, drop=drop, out=0.24 if drop > 0.3 else 0.17), at(xa, h), span, far=far)
                if top_ok(h, drop) and self.put(string(rng, xb - xa), at(xa, HEAD + 0.005), span, far=far):
                    self.put(pebbles(rng, int(rng.integers(0, 4)), xb - xa, y=(0.03, 0.1), size=(0.02, 0.06)), at(xa, HEAD + 0.115), span, far=R["far"] / 2, check=False)
            top = h - (drop if table else 0.0)
            if top - HEAD < 0.45:
                continue
            if L > 1.8:
                for x in xs:
                    x = min(max(x, 0.2), L - 0.2)
                    if self.put(respond(rng, top - HEAD - 0.125, weather=not table), at(x, HEAD + 0.125), span, far=far):
                        self.put(strip(rng, HEAD), at(x, 0.0), span, relief=True, far=far)
            for k, (xa, xb) in enumerate(zip(xs[:-1], xs[1:])):
                room, mid = top - HEAD - 0.2, (xa + xb) / 2
                if xb - xa < 1.3 or room < 1.1:
                    continue
                order = ("fig", "lan") if (k + int(fr.p[0] * 3 + fr.p[1] * 7)) % 2 == 0 else ("lan", "fig")
                for what in order:
                    if what == "fig" and figs < R["statues"] and room >= 1.55:
                        state = rng.choice(["whole", "whole", "headless", "stump"])
                        if self.put(aedicule(rng, h=min(room, rng.uniform(1.7, 1.95)), state=state, fine=fine, gone=rng.choice([0.0, 0.0, 0.35])),
                                    at(mid, HEAD + 0.16 + max(room - 1.95, 0) * 0.35), span):
                            figs += 1
                            break
                    if what == "lan" and lans < R["lancets"]:
                        if self.put(lancet(rng, w=min(0.85, (xb - xa) * 0.4), h=min(room, 1.9), gone=rng.choice([0.0, 0.0, 0.25]), fine=fine),
                                    at(mid, HEAD + 0.16), span, far=far):
                            lans += 1
                            break

    def hang(self, soffits, walls):
        """Chains from the ceilings, dead roots from the joints of wall and ceiling."""
        R, rng = self.R, self.rng
        ends = ["hoop", "cage", "stone", "hook", "none"]
        k = 0
        for s in soffits:
            if k >= R["chains"]:
                break
            end = ends[k % len(ends)]
            tail = {"hoop": 0.6, "cage": 0.75, "stone": 0.45, "hook": 0.16, "none": 0.05}[end]
            room = s["clear"] - HEAD - tail - 0.1
            if room < 0.3 or any(np.linalg.norm(s["p"][:2] - q) < 1.6 for q in self.count.get("_chains", [])):
                continue
            fr = Frame(s["p"], (1, 0, 0), (0, 1, 0))
            if self.put(chain(rng, rng.uniform(0.45, 1.0) * min(room, 2.6), end, fine=s["near"] < R["near"]), fr, s["span"],
                        far=0.0 if s["near"] < R["far"] - 8 else R["far"]):
                self.count.setdefault("_chains", []).append(s["p"][:2])
                k += 1
        self.count.pop("_chains", None)
        k = 0
        for s in walls:
            if k >= R["falls"]:
                break
            if s["sky"] or s["h"] < HEAD + 0.7 or s["L"] < 0.8:
                continue
            x = rng.uniform(0.3, s["L"] - 0.3)
            p = s["fr"]([[x, 0.07, s["h"] - 0.02]])[0]
            if self.put(tendrils(rng, int(rng.integers(3, 7)), min(s["h"] - HEAD - 0.1, 1.7), spread=0.18), Frame(p, s["fr"].M[:, 0], s["fr"].M[:, 1]), s["span"],
                        far=R["far"] * 0.7, check=False):
                k += 1

    def edges(self, lips):
        """The broken courses and dead roots under a floor's lip over the void."""
        left = self.R["teeth"]
        for s in lips:
            if left <= 0 or s["deep"] < 0.3:
                continue
            L = min(s["L"], left)
            if self.put(teeth(self.rng, L, deep=s["deep"]), s["fr"], s["span"], far=self.R["far"], check=False):
                left -= L
                if self.rng.random() < 0.5:
                    p = s["fr"]([[self.rng.uniform(0, L), 0.1, -0.1]])[0]
                    self.put(tendrils(self.rng, 4, s["deep"] * 1.6, spread=0.3), Frame(p, s["fr"].M[:, 0], s["fr"].M[:, 1]), s["span"], far=self.R["far"], check=False)

    def treads(self, shown, planes):
        """A worn nose along every step's edge: each narrow face (a riser, whichever way its flight lies) at its box's own
        arris."""
        R, rng = self.R, self.rng
        sites = []
        for (key, span), rects in sorted(shown.items()):
            f = planes[key]
            ax = (np.eye(3)[f.u], np.eye(3)[f.v])
            for r in rects:
                d = (r[1] - r[0], r[3] - r[2])
                k = int(d[1] < d[0])  # the narrow way
                if not 0.08 <= d[k] <= 0.32 or d[1 - k] < 0.5:
                    continue
                o = np.eye(3)[f.a] * f.c + ax[1 - k] * r[2 * (1 - k)]
                mid = o + ax[1 - k] * d[1 - k] / 2
                for e, t in ((r[2 * k + 1], ax[k]), (r[2 * k], -ax[k])):
                    q = mid + ax[k] * e + t * 0.02
                    if self.room.inside(np.array([q - f.n * 0.02, q + f.n * 0.02]), span).any():
                        continue  # the face runs on, or a tread meets it: no arris
                    sites.append((self.near(q, span), o + ax[k] * e, ax[1 - k], f.n, t, d[1 - k], span))
        left = R["treads"]
        for near, p, along, out, t, L, span in sorted(sites, key=lambda s: s[0]):
            if left <= 0:
                break
            M = np.column_stack([along, out, t])
            if self.put(nosing(rng, L), lambda V, M=M, p=p: np.asarray(V, float) @ M.T + p, span, far=R["small"], relief=True, check=False,
                        on=p + along * L / 2 - (out + t) * 0.02):
                left -= L

    def facing(self, shown, planes):
        """Bare boxes' faces in ashlar, the nearest first (over(): boxes nothing has dressed)."""
        R = self.R
        sites = []
        for (key, span), rects in sorted(shown.items()):
            f = planes[key]
            ax = (np.eye(3)[f.u], np.eye(3)[f.v])
            for r in rects:
                d = (r[1] - r[0], r[3] - r[2])
                k = int(d[1] > d[0])  # the long way
                if d[k] < 0.5 or d[1 - k] < 0.2:
                    continue
                p = np.eye(3)[f.a] * f.c + ax[0] * r[0] + ax[1] * r[2]
                sites.append((self.near(p + ax[0] * d[0] / 2 + ax[1] * d[1] / 2, span), p, np.column_stack([ax[k], f.n, ax[1 - k]]), d[k], d[1 - k], span, f.a == 2 and f.s > 0))
        for near, p, M, L, H, span, floor in sorted(sites, key=lambda s: s[0]):
            if self.left < R["cut"] * 0.3 or near > R["far"]:  # the rest is the treads'
                break
            self.put(ashlar(self.rng, L, H, most=0.014 if floor else 0.03), lambda V, M=M, p=p: np.asarray(V, float) @ M.T + p, span, far=R["small"], relief=True,
                     check=False, on=p + M @ [L / 2, -0.02, H / 2])

    def drift(self):
        """Pieces of the fortress adrift where he can see out: along the ways from his eye that leave the room."""
        R, rng = self.R, self.rng
        w = float(self.room.start[3])
        eye = self.start + [0, 0, 1.6]
        n = 600
        i = np.arange(n) + 0.5
        phi, th = np.arccos(1 - 2 * i / n), np.pi * (1 + 5 ** 0.5) * i
        D = np.column_stack([np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)])
        D = D[np.abs(D[:, 2]) < 0.75]
        a = self.room.data.get("heading", 0.0)
        ahead = np.array([np.cos(a), np.sin(a), 0.0])
        gone = [d for d in D if not np.isfinite(self.ray(eye, d, w))]
        picked = []
        for d in sorted(gone, key=lambda d: -(d @ ahead)):
            if len(picked) >= R["drift"]:
                break
            if all(d @ q < 0.93 for q in picked):
                picked.append(d)
        lo, hi = self.lo.min(0), self.hi.max(0)
        kinds = ["arch", "stair", "column"]
        for k, d in enumerate(picked):
            for _ in range(4):
                with np.errstate(divide="ignore"):
                    out = float(np.min(np.where(d > 0, (hi - eye) / d, (lo - eye) / d)))  # where the way leaves the room's box
                p = eye + d * (out + rng.uniform(*R["drift_off"]))
                Rm = turned(rng)
                size = rng.uniform(0.45, 0.8)
                made = [(m, V @ Rm.T + p, F, t * rng.uniform(0.9, 1.1), kd) for m, V, F, t, kd in chunk(rng, kinds[k % len(kinds)], size)]
                c = w + rng.uniform(-1.0, 1.0)
                if self.put(made, None, (c - R["drift_w"], c + R["drift_w"]), taper=1.2):
                    break


def cells(lofts, cell=RULE["cell"]):
    """Each loft with a distance as one loft a grid cell its pieces fall in, its distance from that cell's centre:
    Godot counts a loft's distance from its box's centre."""
    out = []
    for lo in lofts:
        if not lo.far or len(lo.ws) != 1:
            out.append(lo)
            continue
        V = lo.keys[0]
        _, inv = np.unique(lo.part, return_inverse=True)
        c = np.zeros((inv.max() + 1, 3))
        np.add.at(c, inv, V)
        c /= np.bincount(inv)[:, None]
        which = np.unique(np.floor(c / cell).astype(np.int64), axis=0, return_inverse=True)[1].ravel()[inv]
        if np.linalg.norm(V - (V.min(0) + V.max(0)) / 2, axis=1).max() <= lo.far:  # all of it within its distance of its centre: one loft
            which[:] = 0
        for i in range(which.max() + 1):
            used, F = np.unique(lo.F[which[lo.F[:, 0]] == i], return_inverse=True)
            P = lo.keys[:, used]
            far = lo.far + float(np.linalg.norm(P[0] - (P[0].min(0) + P[0].max(0)) / 2, axis=1).max())
            k = pack.Loft("%s_%d" % (lo.name, i), lo.material, lo.drawn, lo.ws, lo.span, lo.taper, P, F.reshape(-1, 3), lo.uv[used], lo.tone[used], lo.part[used], far=far)
            k.pairs, k.tris = pack.split(k.keys, k.F)
            out.append(k)
    return out


def apply(room, rule, moving=()):
    """The rule over the room; returns what was laid by kind and the triangles left."""
    import dress  # the room's faces as dress.py lays them
    rng = np.random.default_rng(2307 + sum(ord(c) for c in room.id))
    r = Ruin(room, rule, rng, moving)
    shown, planes, _ = dress.faces(room)
    walls, runs = r.walls(shown, planes), r.walls(shown, planes, True)
    r.spans(runs)
    r.colossi(runs)
    r.adrift()
    r.curtains()
    r.wear()
    r.wear_hand()
    r.bays(walls)
    r.hang(r.soffits(shown, planes), walls)
    r.edges(r.lips(shown, planes))
    r.treads(shown, planes)
    r.drift()
    return r.count, r.left


def over(rid, boxes, start, lofts=(), rule=None, skins=None):
    """The rule over solid boxes that are already drawn (x0 y0 z0 w0 x1 y1 z1 w1; lofts: what else stands there; skins:
    each box's material and tone, for what is laid on its faces): the kit's lofts, and what was laid by kind."""
    import dress
    data = {"id": rid, "start": [float(x) for x in start], "boxes": [
        {"name": "%s_%d" % (rid, i), "material": "stone", "span": [b[3], b[7]], "ws": [0.0], "keys": [[list(b[:3]), list(b[4:7])]]} for i, b in enumerate(boxes)]}
    room = dress.Room(data, dress.RULE)
    rule = dict(RULE, **(rule or {}))
    r = Ruin(room, rule, np.random.default_rng(2307 + sum(ord(c) for c in rid)), lofts)
    r.left, r.skins = rule["cut"], skins
    own = np.array([np.any(np.all(np.abs(r.lo - a) < 1e-3, axis=1) & np.all(np.abs(r.hi - c) < 1e-3, axis=1)) for a, c in zip(*r.held)], bool)
    r.held = (r.held[0][~own], r.held[1][~own])  # the boxes' own pieces hold nothing off
    shown, planes, _ = dress.faces(room)
    walls = r.walls(shown, planes)
    r.spans(walls)
    r.colossi(walls)
    r.adrift()
    r.bays(walls)
    r.hang(r.soffits(shown, planes), walls)
    r.edges(r.lips(shown, planes))
    r.facing(shown, planes)
    r.treads(shown, planes)
    return cells(dress.lofts(room), rule["cell"]), r.count
