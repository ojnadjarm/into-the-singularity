"""The fortress (T2318): the broken, floating masses about every room, by rule. A library of designs (keeps, arcades,
great stairs, islands, bridges, colossi, gates, hall shards, debris) built from the kits' stones at a building's scale,
fractured (sheared, split and hung apart), each at two levels of detail (0: its stones and ornament, drawn near; 1: its
masses, always), written once to game/pack/fortress.glb; and each room's own placing of them in the void about its
boxes (game/pack/fortress.json), read by the game's rooms/fortress4.gd, which draws a design wherever it is placed.

A piece is [material, V, F, tone, convex]; a design's axes: x along, y across, z up, about its own middle.
python fortress.py: the library and every room's placing."""
import glob
import json
import os
import sys

import numpy as np
from scipy.spatial import ConvexHull

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import geo as G  # noqa: E402
import kit  # noqa: E402
import pack  # noqa: E402
import ruin  # noqa: E402

PACK = os.path.join(HERE, "..", "..", "game", "pack")
ROUTES = os.path.join(HERE, "..", "..", "game", "dress", "routes.json")  # his walk through each room (dress/route_tool.gd)
LOD = {0: {"course": 0.62, "block": 1.35, "proud": 0.07, "inset": 0.0},
       1: {"course": 1.9, "block": 3.4, "proud": 0.0, "inset": 0.07}}
SPAN = 3.0  # a design's half span along w, about where it is placed
DESIGNS = [("keep", 3), ("arcade", 3), ("stairs", 3), ("island", 3), ("bridge", 2), ("colossus", 3), ("gate", 2), ("shard", 2), ("debris", 3)]
RULE = {
    "clear": 1.5,  # m about a room's boxes nothing of it enters
    "rings": [  # how many, m off the room's box, their size, the kinds (off: its own share off his w)
        {"n": 12, "gap": (1.5, 8.0), "reach": (7.0, 20.0), "size": (0.9, 1.4), "off": 0.1, "kinds": ("stairs", "island", "colossus", "debris", "arcade", "shard", "bridge")},
        {"n": 14, "gap": (14.0, 38.0), "reach": (28.0, 62.0), "size": (0.9, 1.4), "kinds": ("keep", "arcade", "gate", "bridge", "stairs", "island", "shard", "colossus", "debris")},
        {"n": 8, "gap": (55.0, 110.0), "reach": (85.0, 170.0), "size": (1.7, 2.8), "kinds": ("keep", "gate", "arcade", "bridge", "keep", "island")},
    ],
    "ahead": 0.65,  # the share hung on the ways ahead of him
    "near": 42.0,  # m (by the root of its size) within which a placing's stones and ornament are drawn
    "off": 0.3,  # the share placed off his w: there only once he slides
    "askew": 0.3,  # the share turned onto another up
    "walk": 5.0,  # m of his walk between two eyes; the most eyes a room's walk gives
    "eyes": 6,
    # the ways out his eyes still see bare take a thing each, the widest first: at most n, until this share of them is hung;
    # the rad about a way that are one gap, m off the eye, their size, the kinds
    "fill": {"n": 8, "share": 0.5, "wide": 0.3, "reach": (9.0, 24.0), "size": (0.8, 1.3), "kinds": ("shard", "debris", "island", "stairs", "arcade", "bridge")},
}


class Bag(list):
    """Pieces gathered as the kits lay them."""

    def add(self, mat, V, F, fr=None, tone=1.0):
        self.append([mat, np.asarray(V, float) if fr is None else fr(V), np.asarray(F), float(tone), True])

    def take(self, made, M=None, p=(0, 0, 0), k=1.0, convex=None):
        """A ruin maker's pieces, scaled k, through M, at p."""
        M = np.eye(3) if M is None else np.asarray(M, float)
        for mat, V, F, tone, kind in made:
            V = np.asarray(V, float) * k @ M.T + p
            self.append(["stone" if mat == "dark" else mat, V, np.asarray(F), 0.16 if mat == "dark" else float(tone),
                         is_convex(V, F) if convex is None else convex])


def is_convex(V, F):
    V, F = np.asarray(V, float), np.asarray(F)
    vol = abs(np.einsum("ij,ij->i", V[F[:, 0]], np.cross(V[F[:, 1]], V[F[:, 2]])).sum()) / 6
    try:
        return vol > 0.985 * ConvexHull(V).volume
    except Exception:
        return False


def sub(m):
    """A rng of its own for a maker, the same at both levels of detail."""
    return np.random.default_rng(int(m.integers(1 << 30)))


def face(a, out_):
    """A wall face's axes for the ruin kit's makers (x along a, y out, z up)."""
    return np.column_stack([a, out_, (0, 0, 1.0)])


# ---- elements ----

def wall(s, lod, x0, x1, z0, z1, T, hole=None, gone=0.05, tone=(0.8, 1.2), g=1.0):
    """A wall of stones through its thickness (about y 0), round hole = (centre x, half(z))."""
    L, bag = LOD[lod], Bag()
    i = L["inset"]
    if x1 - x0 < 2 * i + 0.1 or z1 - z0 < 2 * i + 0.1:
        return bag
    if hole is not None and i:
        cx, half = hole
        hole = (cx, lambda z, half=half: half(z) + i if half(z) > 0 else 0.0)
    kit.ashlar(bag, None, x0 + i, x1 - i, z0 + i, z1 - i, -T / 2 + i, T / 2 - i, s, ch=L["course"] * (g if lod == 0 else 1.0), bl=L["block"] * (g if lod == 0 else 1.0), hole=hole, proud=L["proud"],
               tone=tone if lod == 0 else (0.7, 0.8), gone=gone if lod == 0 else 0.0)
    for pc in bag:
        if s.random() < 0.5:
            pc[1] = pc[1] * [1, -1, 1]
    return bag


def pier(s, lod, w, d, h, x=0.0, y=0.0):
    """A pier from z 0 to h about (x, y): a plinth, coursed stones, an impost."""
    out, i = Bag(), LOD[lod]["inset"]
    if lod:
        out.add("stone", *G.box([x - w / 2 + i, y - d / 2 + i, i], [x + w / 2 - i, y + d / 2 - i, h - i]), tone=0.75)
        return out
    for e, za, zb, t in ((0.16, 0.0, 0.42, 0.85), (0.08, 0.42, 0.6, 1.1), (0.1, h - 0.34, h - 0.14, 1.1), (0.2, h - 0.14, h, 1.2)):
        out.add("stone", *G.box([x - w / 2 - e, y - d / 2 - e, za], [x + w / 2 + e, y + d / 2 + e, zb]), tone=t * s.uniform(0.9, 1.1))
    zs = np.linspace(0.6, h - 0.34, max(int(round((h - 0.94) / 0.62)), 1) + 1)
    for k, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        if k % 2 and w > 1.0:
            c = x + s.uniform(-0.15, 0.15) * w
            for xa, xb in ((x - w / 2, c - 0.008), (c + 0.008, x + w / 2)):
                e = s.uniform(0.0, 0.04)
                out.add("stone", *G.box([xa, y - d / 2 - e, za + 0.008], [xb, y + d / 2 + e, zb - 0.008]), tone=s.uniform(0.82, 1.18))
        else:
            e = s.uniform(0.0, 0.04)
            out.add("stone", *G.box([x - w / 2 - e, y - d / 2 - e, za + 0.008], [x + w / 2 + e, y + d / 2 + e, zb - 0.008]), tone=s.uniform(0.82, 1.18))
    return out


def arch(s, lod, x0, x1, spring, T, width=0.55, R=None, keep=(1.0, 1.0)):
    """A pointed arch through the wall's thickness: its voussoirs (keep: the share of each side still up, from its
    springing), under a hood mould."""
    out, i = Bag(), LOD[lod]["inset"]
    R = 0.72 * (x1 - x0) if R is None else R
    n = 7 if lod == 0 else 3
    for order, (r, wd, y, tn) in enumerate(((R, width, T / 2 + 0.06 - i, (0.95, 1.3)), (R + width, 0.14, T / 2 + 0.17, (1.1, 1.35)))):
        if order and lod:
            break
        polys = kit.voussoirs(x0 - (r - R), x1 + (r - R), spring, r, n=n, width=wd)
        for side in (0, 1):
            for k in range(n):
                if (k + 0.5) / n <= keep[side]:
                    out.add("stone", *kit.prism(polys[side * n + k], -y - (0.02 * s.random() if lod == 0 else 0), y), tone=s.uniform(*tn) if lod == 0 else 0.8)
    return out


def flight(s, lod, n, w, run=0.44, rise=0.25, wall_h=1.05):
    """n steps up +x from the origin (y across, about 0) on a raking slab, a parapet each side under its coping."""
    out, i = Bag(), LOD[lod]["inset"]
    for k in range(n):
        xa, xb, zt = k * run, (k + 1) * run + 0.05, (k + 1) * rise
        if lod:
            out.add("stone", *G.box([xa + i, -w / 2 + i, zt - 0.5], [xb - i, w / 2 - i, zt - i]), tone=0.8)
            continue
        cuts = np.r_[-w / 2, np.sort(s.uniform(-w / 2 + 0.6, w / 2 - 0.6, max(int(w / 1.6), 1))), w / 2]
        for ya, yb in zip(cuts[:-1], cuts[1:]):
            if yb - ya < 0.12:
                continue
            e = s.uniform(0.0, 0.035)
            out.add("stone", *G.box([xa, ya + 0.008, zt - 0.5], [xb + e, yb - 0.008, zt - e * 0.5]), tone=s.uniform(0.85, 1.25))
    for a in range(0, n, 3):  # the slab under them
        b = min(a + 3, n)
        P = [(a * run, a * rise - 1.25), (b * run, b * rise - 1.25), (b * run, b * rise - 0.5 + i), (a * run, a * rise - 0.5 + i)]
        out.add("stone", *kit.prism(P, -w / 2 + 0.2 + i, w / 2 - 0.2 - i), tone=0.7 * (s.uniform(0.85, 1.1) if lod == 0 else 1.0))
    if wall_h:
        for sg in (-1, 1):
            for a in range(0, n, 2):
                b = min(a + 2, n)
                ya, yb = sorted((sg * (w / 2), sg * (w / 2 + 0.38)))
                P = [(a * run, a * rise - 0.6), (b * run, b * rise - 0.6), (b * run, b * rise + wall_h), (a * run, a * rise + wall_h)]
                out.add("stone", *kit.prism(np.array(P) + [0, i], ya + i, yb - i), tone=s.uniform(0.85, 1.15) if lod == 0 else 0.78)
                if lod == 0:
                    P = [(a * run, a * rise + wall_h), (b * run, b * rise + wall_h), (b * run, b * rise + wall_h + 0.13), (a * run, a * rise + wall_h + 0.13)]
                    out.add("stone", *kit.prism(P, ya - 0.06, yb + 0.06), tone=s.uniform(1.1, 1.3))
    return out


def flags(s, lod, poly, z, size=1.15, thick=0.14):
    """Flagstones on a level convex polygon at z: those whose middle lies on it."""
    out = Bag()
    if lod:
        return out
    poly = np.asarray(poly, float)
    h = ConvexHull(poly)
    lo, hi = poly.min(0), poly.max(0)
    for k, y in enumerate(np.arange(lo[1], hi[1], size * 0.8)):
        x = lo[0] - s.uniform(0, size)
        while x < hi[0]:
            wd = s.uniform(0.7, 1.4) * size
            c = np.array([x + wd / 2, y + size * 0.4])
            if np.all(h.equations[:, :2] @ c + h.equations[:, 2] < -0.25) and s.random() > 0.07:
                e = s.uniform(0, 0.04)
                out.add("stone", *G.box([x + 0.012, y + 0.012, z - 0.05], [x + wd - 0.012, y + size * 0.8 - 0.012, z + thick - e]), tone=s.uniform(0.8, 1.2))
            x += wd
    return out


def keel(s, lod, poly, z, deep):
    """The broken underside of a mass over the polygon at z: courses stepping in to a ragged point."""
    out = Bag()
    poly = np.asarray(poly, float)
    c = poly.mean(0) + s.uniform(-0.15, 0.15, 2) * np.ptp(poly, axis=0)
    rows = 5 if lod == 0 else 3
    k0 = 0.92
    for r in range(rows):
        k1 = k0 * s.uniform(0.62, 0.8)
        za, zb = z - deep * (r + 1) / rows, z - deep * r / rows
        A, B = c + (poly - c) * k0, c + (poly - c) * k1 + s.uniform(-0.3, 0.3, 2)
        out.add("stone", *ruin.hull(np.vstack([np.column_stack([A, np.full(len(A), zb)]), np.column_stack([B, np.full(len(B), za)])])),
                tone=(0.75 - 0.1 * r) * (s.uniform(0.85, 1.1) if lod == 0 else 1.0))
        k0 = k1
    return out


def roots(m, lod, p, n, L, r=0.22):
    """Dead roots out of the stone at p, hanging and winding down L m: trunks, their forks."""
    out = Bag()
    for _ in range(n):
        ln = L * m.uniform(0.45, 1.0)
        k = max(int(ln / 0.9), 4)
        d = np.cumsum(m.normal(0, 0.28, (k + 1, 2)), axis=0) + m.uniform(-1.0, 1.0, 2)
        path = np.column_stack([d, -np.linspace(0, ln, k + 1) + 0.4]) + p
        rr = np.linspace(r * m.uniform(0.6, 1.0), 0.025, k + 1)
        fork = int(m.integers(1, k - 1))
        twig = path[fork:fork + 4] + np.cumsum(m.normal(0, 0.3, (len(path[fork:fork + 4]), 3)), axis=0) * [1, 1, 0.4]
        if lod == 0 or rr[0] > 0.15:
            out.append(["root", *G.tube3(path, rr, 6 if lod == 0 else 4), m.uniform(1.2, 2.0), False])
        if lod == 0 and len(twig) > 1:
            out.append(["root", *G.tube3(twig, np.linspace(rr[fork] * 0.6, 0.015, len(twig)), 4), m.uniform(1.2, 2.0), False])
    return out


def rubble(m, lod, n, lo, hi, size=(0.3, 1.6)):
    """Broken stones adrift in the box lo..hi."""
    out = Bag()
    for _ in range(n):
        sz = m.uniform(*size) * m.uniform(0.6, 1.0, 3)
        V, F = ruin.rock(m, sz, 9)
        p = m.uniform(lo, hi)
        if lod == 0 or sz.max() > 1.0:
            out.append(["stone", V @ ruin.turned(m).T + p, F, m.uniform(0.75, 1.2), True])
    return out


def great_chain(m, lod, p, L, end, k=6.0):
    """A chain from p down L m, its links k times a hand chain's."""
    out = Bag()
    out.take(ruin.chain(sub(m), L / k, end, fine=lod == 0), None, p, k, convex=False)
    for pc in out:
        if pc[0] == "bone":
            pc[0] = "stone"
    return out


def statue(m, lod, k, state=None, house=True):
    """A figure k times life (a cowled mourner, no face) in its house on a wall, or alone on its feet; y out."""
    r = sub(m)
    state = state or r.choice(["whole", "whole", "headless", "stump"])
    out = Bag()
    if house and lod == 0:
        out.take(ruin.aedicule(r, state=state, fine=True, gone=r.choice([0.0, 0.3])), None, (0, 0, 0), k)
    else:
        out.take(ruin.figure(r, 1.15 if house else 1.3, state, fine=lod == 0), None, (0, 0.115 * k if house else 0, 0.27 * k if house else 0), k)
    return out


def blind(m, lod, k, w=0.8, h=1.7):
    """A blind lancet k times the kit's, y out (far off: its dark field alone)."""
    r = sub(m)
    out = Bag()
    made = ruin.lancet(r, w=w, h=h, gone=r.choice([0.0, 0.0, 0.25]), fine=True)
    out.take([p for p in made if lod == 0 or p[4] == "field"], None, (0, 0, 0), k)
    if lod:
        for pc in out:
            pc[1] = pc[1] + [0, 0.1, 0]
    return out


def band(s, lod, x0, x1, z, T, out_=0.26, high=0.24):
    """A string course on both faces of a wall about y 0."""
    bag = Bag()
    if lod:
        return bag
    for sg in (-1, 1):
        made = ruin.string(s, (x1 - x0) / 2.0, gone=0.1)
        bag.take(made, face((1, 0, 0), (0, sg, 0)), (x0, sg * T / 2, z), 2.0)
    return bag


def table(s, lod, x0, x1, z, T, k=2.4):
    """A corbel table on both faces under z."""
    bag = Bag()
    if lod:
        return bag
    for sg in (-1, 1):
        bag.take(ruin.corbel_table(s, (x1 - x0) / k, gone=0.12), face((1, 0, 0), (0, sg, 0)), (x0, sg * T / 2, z), k)
    return bag


def arcade_core(m, s, lod, nb, bw, pw, T, Hp, upper, broken=None, dress=True):
    """nb bays of piers and pointed arches along x from 0, the wall over them `upper` m past the arches' crowns; broken:
    the bay whose arch has fallen in. Returns its pieces, its length and its height."""
    out = Bag()
    R = 0.72 * bw
    rise = np.sqrt(R * R - (R - bw / 2) ** 2)
    width = 0.55
    top = Hp + rise + width + upper
    step = bw + pw
    for k in range(nb + 1):
        out += [[a, V + [k * step, 0, 0], F, t, c] for a, V, F, t, c in pier(s, lod, pw, T + 0.1, Hp)]
    for k in range(nb):
        x0, x1 = k * step + pw / 2, (k + 1) * step - pw / 2
        f = (m.uniform(0.25, 0.6), m.uniform(0.15, 0.5))
        out += arch(s, lod, x0, x1, Hp, T, width, R, keep=f if k == broken else (1.0, 1.0))
        hole = ((x0 + x1) / 2, kit.half_open(x0, x1, Hp, R, grow=width))
        out += wall(s, lod, k * step - (pw / 2 if k == 0 else 0), (k + 1) * step + (pw / 2 if k == nb - 1 else 0), Hp, top, T, hole=hole)
    L = nb * step
    if dress:
        out += band(s, lod, -pw / 2, L + pw / 2, Hp + rise + width + 0.15, T)
        out += table(s, lod, -pw / 2, L + pw / 2, top, T)
        for k in range(nb + 1):  # a figure over every pier, a blind light over every arch
            for sg in (-1, 1):
                M = face((1, 0, 0), (0, sg, 0))
                if upper > 3.6 and sg < 0:
                    st = statue(m, lod, 2.0)
                    out += [[a, V @ M.T + [k * step, sg * T / 2, Hp + rise + width + 0.5], F, t, c] for a, V, F, t, c in st]
                if k < nb and upper > 4.2 and (sg < 0 or k % 2 == 0):
                    bl = blind(m, lod, 1.9)
                    out += [[a, V @ M.T + [(k + 0.5) * step, sg * T / 2, Hp + rise + width + 0.6], F, t, c] for a, V, F, t, c in bl]
    return out, L, top


# ---- fracture ----

def _clip(pc, n, d):
    try:
        V = ruin.clip(pc[1], n, d)
        if len(V) < 4:
            return None
        V, F = ruin.hull(V)
        return [pc[0], V, F, pc[3], True]
    except Exception:
        return None


def fracture(pieces, ops, lod, s):
    """The pieces after the breaks. shear: what lies past the plane n . x = d is gone, raggedly (where: of those whose
    middle it holds). split: the far side hangs apart, moved by (R, t) about its own middle."""
    for op in ops:
        n, d, rag = np.asarray(op["n"], float), op["d"], op.get("rag", 0.6)
        n = n / np.linalg.norm(n)
        where = op.get("where")
        out, far = [], []
        for pc in pieces:
            V = pc[1]
            c = V.mean(0)
            if where is not None and not where(c):
                out.append(pc)
                continue
            sd = V @ n - d
            big = pc[4] and (lod == 1 or np.ptp(V, axis=0).max() > 2.4)
            if op["op"] == "shear":
                if big:
                    got = _clip(pc, n, d - (rag + 0.7 if lod else 0.0))
                    if got:
                        out.append(got)
                elif c @ n - d < (s.uniform(-rag, rag) if lod == 0 else -rag):
                    out.append(pc)
            else:
                if big:
                    a, b = _clip(pc, n, d - 0.04 - (rag if lod else 0)), _clip(pc, -n, -d - 0.04 - (rag if lod else 0))
                    if a:
                        out.append(a)
                    if b:
                        far.append(b)
                elif lod == 0 and pc[4] and abs(c @ n - d) < rag and s.random() < 0.3:
                    continue  # a stone at the break fell
                else:
                    (far if c @ n - d > 0 else out).append(pc)
                del sd
        if op["op"] == "split" and far:
            R, t = op["move"]
            c = np.vstack([p[1] for p in far]).mean(0) if "about" not in op else np.asarray(op["about"], float)
            for pc in far:
                pc[1] = (pc[1] - c) @ np.asarray(R).T + c + t
            op["_c"] = c
        pieces = out + far
    return pieces


def moved(m, most=0.1):
    return ruin.turned(m, most)


# ---- designs: each returns (pieces, breaks, pieces laid after the breaks) ----

def keep(m, s, lod):
    """A sheared tower: four walls on clasping buttresses, storeys of blind lights and figures, a corbelled parapet."""
    a, H, T = m.uniform(5.0, 6.6), m.uniform(26.0, 38.0), 0.95
    st = m.uniform(5.2, 6.4)
    out = Bag()
    for k in range(4):
        Rz = G.rotz(k * np.pi / 2)
        half = a / 2 if k % 2 == 0 else a / 2 - T
        w = wall(s, lod, -half, half, 0.0, H, T, g=1.5)
        out += [[q, (V + [0, -(a / 2 - T / 2), 0]) @ Rz.T, F, t, c] for q, V, F, t, c in w]
        M = face(Rz @ [1, 0, 0], Rz @ [0, -1, 0])
        o = Rz @ [0, -a / 2, 0]
        for j, z in enumerate(np.arange(st, H - 2.0, st)):
            if lod == 0:
                out.take(ruin.string(s, a / 2.0), M, o + Rz @ [-a / 2, 0, 0] + [0, 0, z - 0.3], 2.0)
            what = m.random()
            if z + 4.5 > H:
                continue
            if what < 0.3:
                out += [[q, V @ M.T + o + [0, 0, z + 0.5], F, t, c] for q, V, F, t, c in statue(m, lod, 2.1)]
            elif what < 0.85:
                for dx in ((-a / 5, a / 5) if a > 6.2 and j % 2 == 0 else (0.0,)):
                    out += [[q, V @ M.T + o + Rz @ [dx, 0, 0] + [0, 0, z + 0.5], F, t, c] for q, V, F, t, c in blind(m, lod, 2.1)]
        if lod == 0:
            out.take(ruin.corbel_table(s, a / 2.6, gone=0.1), M, o + Rz @ [-a / 2, 0, 0] + [0, 0, H], 2.6)
        par = wall(s, lod, -a / 2 - 0.5, a / 2 + 0.5, H, H + 1.2, 0.5, gone=0.12)  # the parapet on its corbels, its merlons
        for x in np.arange(-a / 2 - 0.3, a / 2, 2.3):
            par.add("stone", *G.box([x, -0.25, H + 1.2], [x + 1.15, 0.25, H + 2.15]), tone=s.uniform(0.85, 1.15) if lod == 0 else 0.78)
        out += [[q, (V + [0, -(a / 2 + 0.42), 0]) @ Rz.T, F, t, c] for q, V, F, t, c in par]
        cx = Rz @ [a / 2 + 0.2, -(a / 2 + 0.2), 0]  # the buttress clasping this corner, stepping back as it climbs
        for j, (za, zb) in enumerate(zip(np.r_[0.0, np.arange(st, H - 3.0, st)], np.r_[np.arange(st, H - 3.0, st), H - 3.0])):
            w_ = 1.7 - 0.22 * j
            if w_ < 0.7:
                break
            out += [[q, V + cx + [0, 0, za], F, t, c] for q, V, F, t, c in pier(s, lod, w_, w_, zb - za)]
    for z in np.arange(st, H, st):  # its floors, seen where it is sheared
        out.add("stone", *G.box([-a / 2 + T, -a / 2 + T, z - 0.45], [a / 2 - T, a / 2 - T, z]), tone=0.55)
    az = m.uniform(0, 2 * np.pi)
    tilt = m.uniform(0.9, 1.7)
    cut = H - m.uniform(-0.15, 0.5) * a * tilt  # the shear leaves the parapet's high side standing
    ops = [{"op": "shear", "n": (np.cos(az) * tilt, np.sin(az) * tilt, 1.0), "d": cut / np.hypot(tilt, 1.0), "rag": 0.9},
           {"op": "shear", "n": (m.uniform(-0.3, 0.3), m.uniform(-0.3, 0.3), -1.0), "d": -1.5, "rag": 0.9},
           {"op": "split", "n": (m.uniform(-0.25, 0.25), m.uniform(-0.25, 0.25), 1.0), "d": m.uniform(0.3, 0.45) * H, "rag": 0.5,
            "move": (moved(m, 0.12), np.array([m.uniform(-1.0, 1.0), m.uniform(-1.0, 1.0), m.uniform(1.4, 2.8)]))}]
    post = roots(m, lod, np.array([0, 0, 2.0]), 6, m.uniform(6.0, 11.0), 0.3)
    post += great_chain(m, lod, np.array([a / 2 + 0.7, m.uniform(-1, 1), 0.3 * H]), m.uniform(7.0, 12.0), m.choice(["cage", "stone", "hook"]))
    post += rubble(m, lod, 14, [-a, -a, -3.0], [a, a, 1.0])
    post += rubble(m, lod, 8, [-a / 2, -a / 2, 0.36 * H], [a / 2, a / 2, 0.45 * H + 2.0], (0.25, 0.8))
    return out, ops, post


def arcade(m, s, lod):
    """A run of a great hall's wall: piers and pointed arches, figures and blind lights over them, an end sheared off,
    an arch fallen in and the wall over it gone."""
    nb = int(m.integers(3, 6))
    bw, Hp, T = m.uniform(3.6, 4.6), m.uniform(5.5, 7.0), 1.3
    broken = int(m.integers(0, nb))
    out, L, top = arcade_core(m, s, lod, nb, bw, 1.3, T, Hp, m.uniform(4.4, 5.6), broken)
    xc = (broken + 0.5) * (bw + 1.3)
    k = m.uniform(0.35, 0.6)  # the fallen bay: a V open to the sky from its crown
    ops = [{"op": "shear", "n": (-1.0, 0, -k), "d": -xc - k * (Hp + 1.0), "rag": 0.5, "where": lambda c, xc=xc, Hp=Hp: c[0] > xc and c[2] > Hp + 0.6},
           {"op": "shear", "n": (1.0, 0, -k), "d": xc - k * (Hp + 1.0), "rag": 0.5, "where": lambda c, xc=xc, Hp=Hp: c[0] <= xc and c[2] > Hp + 0.6},
           {"op": "shear", "n": (1.0, 0, m.uniform(0.3, 0.8)), "d": L * m.uniform(0.8, 0.95) + 3.0, "rag": 0.8},
           {"op": "shear", "n": (m.uniform(-0.15, 0.15), 0, -1.0), "d": -0.3, "rag": 0.4},
           {"op": "split", "n": (1.0, m.uniform(-0.2, 0.2), m.uniform(-0.3, 0.3)), "d": xc + m.choice([-1, 1]) * (bw / 2 + 0.7), "rag": 0.4,
            "move": (moved(m, 0.14), np.array([m.uniform(1.0, 2.2), m.uniform(-1.5, 1.5), m.uniform(-2.0, 2.0)]))}]
    post = Bag()
    for k_ in range(0, nb + 1, 2):
        post += roots(m, lod, np.array([k_ * (bw + 1.3), 0, 0.5]), 3, m.uniform(4.0, 8.0), 0.2)
    post += rubble(m, lod, 16, [xc - bw, -3, Hp - 4.0], [xc + bw, 3, Hp + 3.0], (0.3, 1.1))
    post += great_chain(m, lod, np.array([xc + bw * 0.8, 0, Hp + 0.5]), m.uniform(4.0, 5.5), "hoop", 5.0)
    return out, ops, post


def stairs(m, s, lod):
    """A great stair between two landings and on past the second, turned; broken across and hung apart."""
    n, w = int(m.integers(14, 22)), m.uniform(3.0, 4.2)
    run, rise = 0.44, 0.25
    out = flight(s, lod, n, w, run, rise)
    i = LOD[lod]["inset"]
    for x0, x1, z in ((-w - 1.0, 0.0, 0.0), (n * run, n * run + w + 1.2, n * rise)):  # landings
        out.add("stone", *G.box([x0 + i, -w / 2 - 0.4 + i, z - 0.75], [x1 - i, w / 2 + 0.4 - i, z - 0.05 - i]), tone=0.75)
        out += flags(s, lod, [(x0, -w / 2 - 0.4), (x1, -w / 2 - 0.4), (x1, w / 2 + 0.4), (x0, w / 2 + 0.4)], z - 0.1)
        out += [[q, V + [(x0 + x1) / 2, 0, z - 0.75 - 7.0], F, t, c] for q, V, F, t, c in pier(s, lod, 1.5, 1.5, 7.0)]
    n2 = int(m.integers(8, 14))
    turn = G.rotz(m.choice([-1, 1]) * np.pi / 2)
    top = np.array([n * run + w / 2 + 0.6, 0, n * rise])
    out += [[q, (V + [w / 2 + 0.4, 0, 0]) @ turn.T + top, F, t, c] for q, V, F, t, c in flight(s, lod, n2, w * 0.8, run, rise)]
    st = statue(m, lod, 1.9, house=False)
    out.add("stone", *G.box([-w - 0.8, w / 2 - 0.9, 0.0], [-w + 0.4, w / 2 + 0.3, 1.3]), tone=0.9)
    out += [[q, V + [-w - 0.2, w / 2 - 0.3, 1.3], F, t, c] for q, V, F, t, c in st]
    xm = m.uniform(0.35, 0.65) * n * run
    ops = [{"op": "split", "n": (1.0, m.uniform(-0.3, 0.3), m.uniform(-0.2, 0.4)), "d": xm, "rag": 0.35,
            "move": (moved(m, 0.16), np.array([m.uniform(0.8, 1.8), m.uniform(-1.2, 1.2), m.uniform(-0.5, 1.6)]))},
           {"op": "shear", "n": (m.uniform(-0.2, 0.2), m.uniform(-0.2, 0.2), -1.0), "d": 4.5, "rag": 0.7}]
    post = roots(m, lod, np.array([-w / 2, 0, -1.0]), 4, m.uniform(4.0, 7.0), 0.2)
    post += rubble(m, lod, 12, [xm - 2, -w, xm / run * rise - 3], [xm + 3, w, xm / run * rise + 2], (0.25, 0.9))
    post += great_chain(m, lod, np.array([n * run + w / 2, w / 2, n * rise - 0.8]), m.uniform(5.0, 9.0), m.choice(["cage", "hook", "stone"]), 5.0)
    return out, ops, post


def island(m, s, lod):
    """A piece of a court adrift: its flags, a doorway to nowhere, a row of broken columns, a figure on its plinth, the
    masonry under it stepping down to a ragged keel."""
    R, thick = m.uniform(6.0, 9.0), m.uniform(1.4, 2.2)
    t = np.sort(m.uniform(0, 2 * np.pi, 9))
    poly = np.column_stack([np.cos(t), np.sin(t) * m.uniform(0.6, 0.9)]) * R * m.uniform(0.75, 1.0, (9, 1))
    poly = poly[ConvexHull(poly).vertices]
    out = Bag()
    out.add("stone", *kit.zprism(poly, -thick, 0.0), tone=0.72)
    out += flags(s, lod, poly, 0.0)
    out += keel(s, lod, poly, -thick, m.uniform(3.0, 5.5))
    bw = m.uniform(2.4, 3.0)
    door, L, top = arcade_core(m, s, lod, 1, bw, 0.9, 0.9, m.uniform(3.2, 4.0), m.uniform(0.9, 1.6), dress=False)
    Rz = G.rotz(m.uniform(0, np.pi))
    at = np.array([*(poly.mean(0) + m.uniform(-0.2, 0.2, 2) * R), 0.1])
    out += [[q, (V - [L / 2, 0, 0]) @ Rz.T + at, F, t_, c] for q, V, F, t_, c in door]
    row = Rz @ [0, 1, 0]
    for k in range(-2, 3):  # columns before it, each broken at its own height
        if k == 0:
            continue
        h = m.uniform(0.8, 4.2)
        p = at + Rz @ [k * 1.9, 0, 0] + row * 2.6
        if np.all(ConvexHull(poly).equations[:, :2] @ p[:2] + ConvexHull(poly).equations[:, 2] < -0.6):
            V, F = kit.shaft(0.34, h, n=10 if lod == 0 else 6, base=0.45, cap=0.0)
            out.append(["stone", V + p, F, 1.05, False])
    st = statue(m, lod, 2.3, house=False)
    p = at - row * 2.4 + Rz @ [m.uniform(-1.5, 1.5), 0, 0]
    out.add("stone", *G.box(p - [0.8, 0.8, 0.0], p + [0.8, 0.8, 1.1]), tone=0.9)
    out += [[q, V @ Rz.T + p + [0, 0, 1.1], F, t_, c] for q, V, F, t_, c in st]
    a1, a2 = m.uniform(0, np.pi), m.uniform(0, np.pi)
    ops = [{"op": "split", "n": (np.cos(a1), np.sin(a1), m.uniform(-0.2, 0.2)), "d": m.uniform(0.25, 0.5) * R, "rag": 0.3,
            "move": (moved(m, 0.18), np.array([np.cos(a1), np.sin(a1), m.uniform(-1.2, 0.6)]) * m.uniform(1.0, 2.0))},
           {"op": "split", "n": (np.cos(a2), np.sin(a2), m.uniform(-0.2, 0.2)), "d": -m.uniform(0.3, 0.55) * R, "rag": 0.3,
            "move": (moved(m, 0.1), np.array([np.cos(a2), np.sin(a2), m.uniform(-0.4, 1.0)]) * m.uniform(0.3, 0.8))}]
    post = Bag()
    for _ in range(3):
        post += roots(m, lod, np.array([*(poly.mean(0) + m.uniform(-0.5, 0.5, 2) * R), -thick - 1.0]), 3, m.uniform(5.0, 9.0), 0.26)
    post += rubble(m, lod, 14, [-R, -R, 0.2], [R, R, 2.5], (0.2, 0.7))
    post += rubble(m, lod, 10, [-R, -R, -thick - 5], [R, R, -thick - 1], (0.4, 1.4))
    return out, ops, post


def bridge(m, s, lod):
    """A bridge of two or three great arches, its deck between parapets, both ends broken off, a cage on a chain."""
    nb = int(m.integers(2, 4))
    bw, T, Hp = m.uniform(6.0, 8.0), m.uniform(3.0, 3.6), m.uniform(6.0, 9.0)
    out, L, top = arcade_core(m, s, lod, nb, bw, 1.9, T, Hp, 0.9, dress=False)
    out += table(s, lod, -1.0, L + 1.0, top, T, 2.6)
    out += flags(s, lod, [(-1, -T / 2), (L + 1, -T / 2), (L + 1, T / 2), (-1, T / 2)], top - 0.05)
    for sg in (-1, 1):
        par = wall(s, lod, -1.0, L + 1.0, top, top + 1.15, 0.45, gone=0.1)
        out += [[q, V + [0, sg * (T / 2 + 0.3), 0], F, t, c] for q, V, F, t, c in par]
    ops = [{"op": "shear", "n": (1.0, m.uniform(-0.3, 0.3), m.uniform(-0.5, 0.5)), "d": L - m.uniform(0.2, 0.6) * bw, "rag": 0.8},
           {"op": "shear", "n": (-1.0, m.uniform(-0.3, 0.3), m.uniform(-0.6, 0.2)), "d": m.uniform(0.0, 0.4) * bw, "rag": 0.8},
           {"op": "shear", "n": (m.uniform(-0.2, 0.2), 0, -1.0), "d": -0.5, "rag": 0.6},
           {"op": "split", "n": (1.0, 0, m.uniform(-0.3, 0.3)), "d": L * m.uniform(0.4, 0.6), "rag": 0.5,
            "move": (moved(m, 0.1), np.array([m.uniform(1.2, 2.4), m.uniform(-1, 1), m.uniform(-1.6, 1.0)]))}]
    post = great_chain(m, lod, np.array([L * 0.3, 0, Hp + 1.0]), m.uniform(6.0, 10.0), "cage", 6.0)
    for k in range(nb + 1):
        post += roots(m, lod, np.array([k * (bw + 1.9), 0, 1.0]), 2, m.uniform(4, 8), 0.22)
    post += rubble(m, lod, 16, [0, -T, -2], [L, T, Hp], (0.3, 1.3))
    return out, ops, post


def colossus(m, s, lod):
    """A colossal mourner (cowled, no face) on its stepped plinth, whole or broken, before a pointed hood on two piers."""
    H = m.uniform(8.0, 13.0)
    k = H / 1.3
    r = sub(m)
    state = r.choice(["whole", "headless", "stump"], p=[0.55, 0.37, 0.08])
    out = Bag()
    out.take(ruin.figure(r, 1.3, state, fine=lod == 0), None, (0, 0, 2.1), k, convex=False)
    i = LOD[lod]["inset"]
    for j, (e, za, zb) in enumerate(((0.52, 0.0, 0.8), (0.42, 0.8, 1.5), (0.32, 1.5, 2.1))):
        e *= k
        cells = 3 if lod == 0 else 1
        xs = np.linspace(-e, e, cells + 1)
        for xa, xb in zip(xs[:-1], xs[1:]):
            for ya, yb in zip(xs[:-1], xs[1:]):
                q = s.uniform(0, 0.05) if lod == 0 else 0.0
                out.add("stone", *G.box([xa + 0.01 + i, ya + 0.01 + i, za + i], [xb - 0.01 - i, yb - 0.01 - i, zb - q - i]), tone=s.uniform(0.75, 1.1) if lod == 0 else 0.75)
    bw = 0.62 * k
    hood, L, top = arcade_core(m, s, lod, 1, bw, 1.1, 1.0, 2.1 + 0.62 * H, 0.8, broken=0 if m.random() < 0.6 else None, dress=False)
    out += [[q, V + [-L / 2, -0.33 * k, 0], F, t, c] for q, V, F, t, c in hood]
    ops = [{"op": "shear", "n": (m.uniform(-0.2, 0.2), m.uniform(-0.2, 0.2), -1.0), "d": -0.2, "rag": 0.3},
           {"op": "split", "n": (m.uniform(-0.3, 0.3), 1.0, m.uniform(-0.3, 0.3)), "d": -0.2 * k, "rag": 0.2, "where": lambda c: c[2] < 2.1,
            "move": (moved(m, 0.1), np.array([0, m.uniform(0.3, 0.9), m.uniform(-0.8, 0.2)]))}]
    post = roots(m, lod, np.array([0, 0, 0.5]), 5, m.uniform(4, 8), 0.24)
    post += rubble(m, lod, 14, [-0.6 * k, -0.6 * k, 1.0], [0.6 * k, 0.6 * k, H], (0.2, 0.9))
    return out, ops, post


def gate(m, s, lod):
    """A gatehouse front: a great pointed doorway between buttress piers, a gallery of figures over it, sheared."""
    L, H, T = m.uniform(14.0, 18.0), m.uniform(13.0, 17.0), 1.6
    bw, spring = m.uniform(4.2, 5.2), m.uniform(4.6, 5.6)
    R = 0.78 * bw
    crown = spring + np.sqrt(R * R - (R - bw / 2) ** 2)
    out = Bag()
    hole = (0.0, kit.half_open(-bw / 2, bw / 2, spring, R, grow=0.7))
    out += wall(s, lod, -L / 2, L / 2, 0.0, crown + 1.0, T, hole=hole, g=1.35)
    out += wall(s, lod, -L / 2, L / 2, crown + 1.0, H, T, g=1.35)
    out += arch(s, lod, -bw / 2, bw / 2, spring, T, 0.7, R)
    out += arch(s, lod, -bw / 2 + 0.3, bw / 2 - 0.3, spring, T - 0.5, 0.3, R - 0.3)
    for x in (-bw / 2 - 1.6, bw / 2 + 1.6, -L / 2 + 0.9, L / 2 - 0.9):
        for j, (za, zb) in enumerate(((0.0, 0.45 * H), (0.45 * H, 0.75 * H), (0.75 * H, 0.92 * H))):
            d = T + 2.2 - 0.6 * j
            out += [[q, V + [x, 0, za], F, t, c] for q, V, F, t, c in pier(s, lod, 1.5 - 0.15 * j, d, zb - za)]
    out += band(s, lod, -L / 2, L / 2, crown + 1.1, T)
    out += table(s, lod, -L / 2, L / 2, H, T, 2.6)
    n = int((L - 3.0) / 2.2)
    for k in range(n):  # the gallery
        x = (k - (n - 1) / 2) * 2.2
        if abs(abs(x) - bw / 2 - 1.6) < 1.0 or abs(x) > L / 2 - 1.9:
            continue
        M = face((1, 0, 0), (0, -1, 0))
        out += [[q, V @ M.T + [x, -T / 2, crown + 1.7], F, t, c] for q, V, F, t, c in statue(m, lod, 1.9)]
        M = face((1, 0, 0), (0, 1, 0))
        out += [[q, V @ M.T + [x, T / 2, crown + 1.7], F, t, c] for q, V, F, t, c in blind(m, lod, 1.9)]
    sg = m.choice([-1, 1])
    ops = [{"op": "shear", "n": (sg, 0, m.uniform(0.5, 1.1)), "d": m.uniform(0.3, 0.42) * L + 0.5 * H, "rag": 0.9},
           {"op": "shear", "n": (m.uniform(-0.15, 0.15), 0, -1.0), "d": -0.4, "rag": 0.6},
           {"op": "split", "n": (-sg, m.uniform(-0.2, 0.2), m.uniform(0.2, 0.7)), "d": m.uniform(0.15, 0.3) * L, "rag": 0.5,
            "move": (moved(m, 0.1), np.array([-sg * m.uniform(1.0, 2.0), m.uniform(-1.5, 1.5), m.uniform(0.5, 2.0)]))}]
    post = Bag()
    for x in (-L / 3, 0.0, L / 3):
        post += roots(m, lod, np.array([x, 0, 0.8]), 3, m.uniform(5, 10), 0.28)
    post += great_chain(m, lod, np.array([0, 0, crown - 0.4]), m.uniform(3.0, 4.5), "hoop", 5.0)
    post += rubble(m, lod, 20, [-L / 2, -4, -3], [L / 2, 4, H * 0.6], (0.3, 1.4))
    return out, ops, post


def shard(m, s, lod):
    """A corner of a vaulted hall: its floor, two walls with their responds and blind lights, the vault's ribs broken
    off short over it."""
    A, B, H, T = m.uniform(8.0, 11.0), m.uniform(6.0, 8.0), m.uniform(9.0, 12.0), 1.1
    out = Bag()
    i = LOD[lod]["inset"]
    out.add("stone", *G.box([i, i, -1.2], [A - i, B - i, -i]), tone=0.72)
    out += flags(s, lod, [(0, 0), (A, 0), (A, B), (0, B)], 0.0)
    out += keel(s, lod, np.array([(0, 0), (A, 0), (A, B), (0, B)]), -1.2, m.uniform(2.0, 4.0))
    out += [[q, V + [0, -T / 2, 0], F, t, c] for q, V, F, t, c in wall(s, lod, -T, A, 0.0, H, T)]
    Rz = G.rotz(np.pi / 2)
    out += [[q, V @ Rz.T + [-T / 2, 0, 0], F, t, c] for q, V, F, t, c in wall(s, lod, 0.0, B, 0.0, H, T)]
    spring = 0.62 * H
    for (a, o, L) in (((1.0, 0, 0), (0, 1.0, 0), A), ((0, 1.0, 0), (1.0, 0, 0), B)):
        a, o = np.array(a), np.array(o)
        M = face(a, o)
        nb = max(int(L / 3.4), 1)
        for k in range(nb + 1):
            p = a * (k * L / nb if k else 0.4)
            out += [[q, V + p + o * 0.35, F, t, c] for q, V, F, t, c in pier(s, lod, 0.8, 0.7, spring)]
            if k < nb:
                out += [[q, V @ M.T + a * ((k + 0.5) * L / nb) + [0, 0, 2.6], F, t, c] for q, V, F, t, c in blind(m, lod, 2.2)]
            # a rib from the respond, out over the floor, broken off
            d = (o + a * (0.6 if k < nb / 2 else -0.6))
            d /= np.linalg.norm(d)
            span = 2 * min(A, B) * 0.9
            f = m.uniform(0.25, 0.7)
            n = 8 if lod == 0 else 3
            for j, poly in enumerate(kit.voussoirs(0.0, span, spring, 0.6 * span, n=n, width=0.42)[:n]):
                if (j + 0.5) / n <= f:
                    V, F = kit.prism(poly, -0.22 + i, 0.22 - i)
                    out.add("stone", V @ np.column_stack([d, np.cross([0, 0, 1.0], d), (0, 0, 1.0)]).T + p + o * 0.5, F, tone=s.uniform(0.95, 1.3) if lod == 0 else 0.8)
        if lod == 0:
            out.take(ruin.string(s, L / 2.0), M, [0, 0, spring + 0.3], 2.0)
            out.take(ruin.corbel_table(s, L / 2.4, gone=0.15), M, [0, 0, H], 2.4)
    az = m.uniform(0.2, 1.3)
    ops = [{"op": "shear", "n": (np.cos(az), np.sin(az), m.uniform(0.2, 0.7)), "d": m.uniform(0.62, 0.8) * (A * np.cos(az) + B * np.sin(az)) + 2.0, "rag": 0.9},
           {"op": "shear", "n": (m.uniform(-0.6, 0.0), m.uniform(-0.6, 0.0), 1.0), "d": m.uniform(0.75, 0.95) * H, "rag": 0.9},
           {"op": "split", "n": (np.cos(az + 0.4), np.sin(az + 0.4), m.uniform(-0.2, 0.2)), "d": m.uniform(0.3, 0.45) * (A + B) / 2, "rag": 0.4,
            "move": (moved(m, 0.13), np.array([m.uniform(0.6, 1.6), m.uniform(0.6, 1.6), m.uniform(-1.5, 0.5)]))}]
    post = roots(m, lod, np.array([A / 3, B / 3, -1.5]), 5, m.uniform(5, 9), 0.25)
    post += rubble(m, lod, 18, [0, 0, 0.2], [A, B, 3.0], (0.2, 0.9))
    post += great_chain(m, lod, np.array([A * 0.4, 0.9, H * 0.9]), m.uniform(4.0, 7.0), m.choice(["hoop", "cage"]), 5.0)
    return out, ops, post


def debris(m, s, lod):
    """A stream of the fortress's wreck: broken stones, pieces of arcade, stair and column, a length of great chain."""
    out = rubble(m, lod, int(m.integers(26, 44)), [-11, -4, -3], [11, 4, 3], (0.4, 2.3))
    for kind in m.choice(["arch", "stair", "column", "wall", "arch", "column"], 4, replace=False):
        k = m.uniform(2.2, 3.6)
        made = ruin.chunk(sub(m), kind, 1.0)
        if lod:
            made = made[::3]
        out.take(made, ruin.turned(m), m.uniform([-9, -3, -2], [9, 3, 2]), k)
    out += great_chain(m, lod, m.uniform([-6, -2, 2], [6, 2, 4]), m.uniform(5, 9), "none", 6.0)
    return out, [], Bag()


KINDS = {"keep": keep, "arcade": arcade, "stairs": stairs, "island": island, "bridge": bridge, "colossus": colossus, "gate": gate, "shard": shard,
         "debris": debris}


def design(kind, seed, lod):
    """The design's pieces at a level of detail, about its own middle (the same middle at both)."""
    def made(lv):
        m, s = np.random.default_rng([2318, seed, sum(map(ord, kind))]), np.random.default_rng([seed, lv, 7])
        pieces, ops, post = KINDS[kind](m, s, lv)
        return fracture(list(pieces), ops, lv, s) + list(post)
    c = None
    if lod:
        V = np.vstack([p[1] for p in made(0)])
        c = (V.min(0) + V.max(0)) / 2
    pieces = made(lod)
    if c is None:
        V = np.vstack([p[1] for p in pieces])
        c = (V.min(0) + V.max(0)) / 2
    out = []
    for mat, V, F, tone, _ in pieces:
        V, F = kit.outward(V - c, F)
        out.append((mat, V, F, tone))
    return out


def radius(pieces):
    return float(np.linalg.norm(np.vstack([p[1] for p in pieces]), axis=1).max())


def lofts(name, pieces, lod):
    """A design's pieces as one loft a material."""
    out = []
    part = 0
    for mat in sorted({p[0] for p in pieces}):
        V, U, T, P = [], [], [], []
        for _, v, f, tone in (p for p in pieces if p[0] == mat):
            Vf = v[f].reshape(-1, 3)
            U.append(G.planar_uv(Vf, np.arange(len(Vf)).reshape(-1, 3), True) + part * np.array([3.1, 1.7, 1.0]))
            V.append(Vf), T.append(np.full(len(Vf), tone)), P.append(np.full(len(Vf), part, float))
            part += 1
        V = np.vstack(V)
        lo = pack.Loft("%s_%d_%s" % (name, lod, mat), mat, True, np.array([0.0]), np.array([-SPAN, SPAN]), 0.0, V[None],
                       np.arange(len(V)).reshape(-1, 3), np.vstack(U), np.concatenate(T), np.concatenate(P))
        rows = np.column_stack([lo.keys[0], lo.uv, lo.tone, lo.part])
        _, first, inv = np.unique(np.round(rows, 6), axis=0, return_index=True, return_inverse=True)
        order = np.argsort(first)
        rank = np.empty_like(order)
        rank[order] = np.arange(len(order))
        keep_ = first[order]
        lo = pack.Loft(lo.name, mat, True, lo.ws, lo.span, 0.0, lo.keys[:, keep_], rank[inv.ravel()][lo.F], lo.uv[keep_], lo.tone[keep_], lo.part[keep_])
        lo.pairs, lo.tris = np.zeros((0, 2), np.int64), lo.F
        out.append(lo)
    return out


def library():
    """Every design at both levels: its lofts, and {name: {kind, r, tris: [near, far]}}."""
    out, book = [], {}
    for kind, n in DESIGNS:
        for seed in range(n):
            name = "%s%d" % (kind, seed)
            a, b = design(kind, seed, 0), design(kind, seed, 1)
            la, lb = lofts(name, a, 0), lofts(name, b, 1)
            out += la + lb
            book[name] = {"kind": kind, "r": round(radius(a), 2), "tris": [sum(len(lo.tris) for lo in la), sum(len(lo.tris) for lo in lb)]}
    return out, book


# ---- the rule: where they hang about a room ----

def _ray(lo, hi, o, d):
    """How far o + t d runs to the first of the boxes (inf: none)."""
    with np.errstate(divide="ignore", invalid="ignore"):
        t1, t2 = (lo - o) / d, (hi - o) / d
    tn, tf = np.nanmax(np.minimum(t1, t2), axis=1), np.nanmin(np.maximum(t1, t2), axis=1)
    hit = (tn <= tf) & (tf > 0)
    return float(np.min(np.where(hit, np.maximum(tn, 0.0), np.inf))) if len(tn) else np.inf


def sphere(n):
    i = np.arange(n) + 0.5
    phi, th = np.arccos(1 - 2 * i / n), np.pi * (1 + 5 ** 0.5) * i
    return np.column_stack([np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)])


def place(rid, boxes, eyes, book, rule=RULE):
    """The room's placings: [{design, at, basis (rows, its size in it), w, near}]. boxes: x0 y0 z0 w0 x1 y1 z1 w1; eyes:
    where he stands and looks (x y z w, heading). A placing hangs on a way one of his eyes sees out of the room, the
    ways ahead of him first, m from that eye by its ring (a shut room: past its box, on any side); none comes within
    the rule's clear of a box."""
    rng = np.random.default_rng([2318, sum(map(ord, rid))])
    boxes = np.asarray(boxes, float)
    blo, bhi = boxes[:, :3], boxes[:, 4:7]
    lo, hi = blo.min(0) - rule["clear"], bhi.max(0) + rule["clear"]
    mid = (lo + hi) / 2
    D = sphere(500)
    D = D[np.abs(D[:, 2]) < 0.88]
    ways = []  # (eye, w, the ways out, those ahead first)
    for e in eyes:
        alive = (boxes[:, 3] <= e[3]) & (boxes[:, 7] >= e[3])
        eye = np.asarray(e[:3], float) + [0, 0, 1.6]
        out_ = np.array([not np.isfinite(_ray(blo[alive], bhi[alive], eye, d)) for d in D])
        ahead = D @ [np.cos(e[4]), np.sin(e[4]), 0.0]
        ways.append((eye, float(e[3]), D[out_ & (ahead > 0.25)], D[out_]))
    names = {}
    for name, b in book.items():
        names.setdefault(b["kind"], []).append(name)
    out, used = [], {}
    for ring in rule["rings"]:
        got = 0
        for kth in range(ring["n"] * 240):
            if got >= ring["n"]:
                break
            eye, w0, front, any_ = ways[kth % len(ways)]
            kind = ring["kinds"][(got + kth // ring["n"]) % len(ring["kinds"])]
            name = min(names[kind], key=lambda q: (used.get(q, 0), rng.random()))
            size = rng.uniform(*ring["size"])
            r = book[name]["r"] * size
            pool = front if len(front) and rng.random() < rule["ahead"] else any_
            if len(pool) and rng.random() < len(pool) / 30.0:  # a chink is not a view: the rest goes round the room
                d = pool[rng.integers(len(pool))] + rng.normal(0, 0.05, 3)
                d /= np.linalg.norm(d)
                at = eye + d * (rng.uniform(*ring["reach"]) + r * 0.5)
            else:
                d = D[rng.integers(len(D))]
                with np.errstate(divide="ignore"):
                    leave = float(np.min(np.where(d > 0, (hi - mid) / d, (lo - mid) / d)))
                at = mid + d * (leave + rng.uniform(*ring["gap"]) + r * 0.85)
            gap = np.linalg.norm(np.maximum(np.maximum(blo - at, at - bhi), 0.0), axis=1).min()
            if gap < 0.6 * r + rule["clear"]:  # as large as its gap lets it be, down to half the ring's least
                size = (gap - rule["clear"]) / (0.6 * book[name]["r"]) * 0.98
                r = book[name]["r"] * size
                if size < 0.5 * ring["size"][0]:
                    continue
            room = min((np.linalg.norm(at - np.array(p["at"])) / 0.75 - p["_r"] for p in out), default=np.inf)
            if room < r:  # and as large as its neighbours let it be
                size *= room / r * 0.98
                r = book[name]["r"] * size
                if size < 0.5 * ring["size"][0]:
                    continue
            R = G.rotz(rng.uniform(0, 2 * np.pi)) @ ruin.turned(rng, 0.2)
            if rng.random() < rule["askew"]:
                R = ruin.turned(rng, np.pi) @ R if rng.random() < 0.3 else G.rotx(rng.choice([1, 2, 3]) * np.pi / 2) @ R
            off = rng.random() < ring.get("off", rule["off"])
            w = w0 + (rng.choice([-1, 1]) * rng.uniform(SPAN + 0.4, SPAN + 2.2) if off else rng.uniform(-1.4, 1.4))
            near = min(np.linalg.norm(at - e_) for e_, _, _, _ in ways) - r
            out.append({"design": name, "at": [round(float(x), 3) for x in at], "basis": [[round(float(x), 5) for x in row] for row in R * size],
                        "w": round(w, 3), "near": round(rule["near"] * np.sqrt(size) + r, 1) if near < rule["near"] else 0.0, "_r": r})
            used[name] = used.get(name, 0) + 1
            got += 1
    fill = rule["fill"]
    open_ = sum(len(a) for _, _, _, a in ways)
    for kth in range(fill["n"] * 6):
        if len(out) >= sum(r["n"] for r in rule["rings"]) + fill["n"]:
            break
        # each eye's ways out no placing at his w stands in
        bare = []
        for eye, w0, _, any_ in ways:
            keep = np.ones(len(any_), bool)
            for p in out:
                to = np.array(p["at"]) - eye
                far = np.linalg.norm(to)
                if abs(p["w"] - w0) < SPAN:
                    keep &= any_ @ (to / far) < np.cos(np.arctan2(0.6 * p["_r"], far))
            bare.append(any_[keep])
        if sum(map(len, bare)) <= (1.0 - fill["share"]) * open_:
            break
        # the way with the most bare ways about it
        k = max(range(len(ways)), key=lambda i: len(bare[i]))
        near = bare[k] @ bare[k].T > np.cos(fill["wide"])
        d = bare[k][np.argmax(near.sum(1))]
        eye, w0 = ways[k][0], ways[k][1]
        kind = fill["kinds"][kth % len(fill["kinds"])]
        name = min(names[kind], key=lambda q: (used.get(q, 0), rng.random()))
        size = rng.uniform(*fill["size"])
        r = book[name]["r"] * size
        at = eye + d * (rng.uniform(*fill["reach"]) + r * 0.5)
        gap = np.linalg.norm(np.maximum(np.maximum(blo - at, at - bhi), 0.0), axis=1).min()
        room = min((np.linalg.norm(at - np.array(p["at"])) / 0.75 - p["_r"] for p in out), default=np.inf)
        fit = min(1.0, (gap - rule["clear"]) / (0.6 * r) * 0.98, room / r * 0.98)
        if fit * size < 0.4 * fill["size"][0]:
            # no room for a thing on it: the way stays bare, the next widest is tried
            ways[k] = (eye, w0, ways[k][2], np.array([q for q in ways[k][3] if q @ d < np.cos(fill["wide"])]).reshape(-1, 3))
            continue
        size *= fit
        r = book[name]["r"] * size
        R = G.rotz(rng.uniform(0, 2 * np.pi)) @ ruin.turned(rng, 0.2)
        out.append({"design": name, "at": [round(float(x), 3) for x in at], "basis": [[round(float(x), 5) for x in row] for row in R * size],
                    "w": round(w0 + rng.uniform(-1.0, 1.0), 3), "near": round(rule["near"] * np.sqrt(size) + r, 1), "_r": r})
        used[name] = used.get(name, 0) + 1
    for p in out:
        del p["_r"]
    return out


def eyes_of(start, heading, route, rule=RULE):
    """Where he stands and looks: his start, then his walk every rule's walk m (route: x y z w ... each), looking on along it."""
    out = [(*start, heading)]
    last = np.asarray(start[:3], float)
    for i, q in enumerate(route[:-1]):
        p = np.asarray(q[:3], float)
        if len(out) < rule["eyes"] and np.linalg.norm(p - last) >= rule["walk"]:
            on = np.asarray(route[min(i + 3, len(route) - 1)][:3], float) - p
            out.append((*q[:4], float(np.arctan2(on[1], on[0])) if np.hypot(on[0], on[1]) > 0.05 else out[-1][4]))
            last = p
    return out


CHAMBER = [(7.6, -8.5, -4.6, 0.0, np.pi), (7.6, -8.5, -4.6, 1.4, np.pi), (-1.0, -8.5, -0.02, 1.4, 0.0)]  # its rooms' starts
HALL = [(9.0, -12.3, 0.5, 3.2, 2.43)]


def rooms():
    """Every room's boxes and eyes: the dressed rooms', the chamber's, the hall's (its stone lofts' boxes)."""
    out = {}
    with open(ROUTES) as fh:
        routes = json.load(fh)
    for f in sorted(glob.glob(os.path.join(PACK, "rooms", "*.json"))):
        with open(f) as fh:
            r = json.load(fh)
        out[r["id"]] = ([[*b["keys"][0][0], b["span"][0], *b["keys"][0][1], b["span"][1]] for b in r["boxes"] if len(b["keys"]) == 1],
                        eyes_of(r["start"], r.get("heading", 0.0), routes.get(r["id"], [])))
    with open(os.path.join(PACK, "chamber.json")) as fh:
        out["chamber"] = (json.load(fh)["boxes"], CHAMBER)
    hall = [lo.keys[0] for lo in pack.read(os.path.join(PACK, "hall.glb"))[0] if lo.drawn and lo.material in ("stone", "step") and not lo.name.startswith("ruin")]
    out["hall"] = ([[*V.min(0), -60.0, *V.max(0), 60.0] for V in hall if np.ptp(V, axis=0).max() < 60.0], HALL)
    return out


def main():
    ls, book = library()
    pack.write(os.path.join(PACK, "fortress.glb"), ls)
    with open(os.path.join(PACK, "fortress.glb.import"), "w") as f:
        f.write('[remap]\n\nimporter="keep"\n')
    placed = {rid: place(rid, boxes, eyes, book) for rid, (boxes, eyes) in rooms().items()}
    with open(os.path.join(PACK, "fortress.json"), "w") as f:
        json.dump({"span": SPAN, "designs": book, "rooms": placed}, f, separators=(",", ":"))
    for name, b in book.items():
        print("%s: r %.1f m, %d triangles near, %d far" % (name, b["r"], *b["tris"]))
    print("fortress: %d designs, %d lofts, %.1f MB; %s" % (len(book), len(ls), os.path.getsize(os.path.join(PACK, "fortress.glb")) / 1e6,
                                                         ", ".join("%s %d" % (k, len(v)) for k, v in placed.items())))


if __name__ == "__main__":
    main()
