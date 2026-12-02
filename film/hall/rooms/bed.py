"""The court composed (T2187): a walled court open upward into black. Its walls a blind arcade of tall lancets in
relief (the gallery's floor bars any depth under 5.2 m) up to a moulded coping, black stone above it; the high door an
arch of voussoirs; worn flagstones, the bed's rim of worn kerb stones; on the gallery's w its parapet on corbels,
open where the tree's boughs come up."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo as G  # noqa: E402
import hand as H  # noqa: E402
import pack  # noqa: E402
import passage as P  # noqa: E402

LO, HI, CEIL = (119.0, -3.0), (131.0, 3.0), 6.6
CURB = (123.25, -0.75, 124.75, 0.6)  # the bed's kerb outside (x0 y0 x1 y1), its top
TOP = 0.14
GALLERY, EDGE, FLOOR = (2.0, 2.5), 127.547, 3.0  # its w, its front, its floor's top
WAY = (-1.05, -0.05)  # y the boughs come up the gallery's edge between
DOOR, LINTEL = (2.4, 3.6), 5.2  # the high door along the far wall, its top
SPRING, R = 3.4, 1.0  # a lancet's
COPING = 5.55
BLACK = (0.04, 0.09)  # stone over the coping: open upward into black


def arcade(room, kit, rng, w, bays, piers=None, plain=()):
    """A wall's blind arcade: a plinth, lancets at bays [(a0, a1)], piers between (or at piers [(x0, x1)]), the wall
    over them to the coping, black stone over it; plain [(x0, x1, z0, z1)]: wall laid flat (a door's surround)."""
    P.courses(room, kit, w, rng, 0, w.L, 0, 0.32, 0.026, (0.62, 0.78), bl=1.3)
    edges = [0.0]
    for a0, a1 in bays:
        hole = H.lancet(room, kit, w, rng, a0, a1, 0.32, SPRING, R)
        P.courses(room, kit, w, rng, a0, a1, SPRING, COPING, 0.012, (0.55, 1.05), ch=0.48, bl=0.9, hole=hole)
        edges += [a0, a1]
    edges.append(w.L)
    for x0, x1 in piers if piers is not None else zip(edges[0::2], edges[1::2]):
        if x1 - x0 > 0.06:
            P.courses(room, kit, w, rng, x0, x1, 0.32, COPING, 0.02, (0.75, 1.2), ch=0.48, bl=2, proud=0.006)
    for x0, x1, z0, z1 in plain:
        P.courses(room, kit, w, rng, x0, x1, z0, z1, 0.012, (0.55, 1.05), ch=0.48, bl=0.9)
    prof = [(0.0, COPING), (-0.06, COPING), (-0.22, COPING + 0.08), (-0.22, COPING + 0.17), (-0.05, COPING + 0.25), (0.0, COPING + 0.25)]
    cuts = np.linspace(0, w.L, max(int(round(w.L / 0.8)), 1) + 1)
    for a, b in zip(cuts[:-1], cuts[1:]):
        P.put(room, w, "stone", *kit.xprism(prof, a, b), tone=rng.uniform(1.0, 1.35))
    P.courses(room, kit, w, rng, 0, w.L, COPING + 0.25, CEIL, 0.01, BLACK, ch=0.5, bl=1.1)


def bays(L, n, width=1.4):
    """n lancets evenly along a wall L long."""
    step = L / n
    return [(step * (k + 0.5) - width / 2, step * (k + 0.5) + width / 2) for k in range(n)]


def door(room, kit, rng, w):
    """The high door's surround: shafts up its jambs, a pointed arch of voussoirs, its spandrels filled in the doorway."""
    a0, a1 = DOOR
    spring = LINTEL - 0.62
    Rd = 0.75
    for x in (a0 - 0.1, a1):
        P.courses(room, kit, w, rng, x, x + 0.1, FLOOR, spring, 0.034, (1.1, 1.4), ch=0.6, bl=2, proud=0.004)
    kit.stones(P.use(room, w), w, kit.voussoirs(a0 - 0.02, a1 + 0.02, spring, Rd + 0.02, n=5, width=0.14), -0.034, 0.03, rng,
               proud=0.004, bevel=0.008, tone=(1.1, 1.4))
    half = kit.half_open(a0, a1, spring, Rd)
    cx = (a0 + a1) / 2
    zs = np.linspace(spring, LINTEL, 6)
    for za, zb in zip(zs[:-1], zs[1:]):
        for s in (-1, 1):
            P.put(room, w, "stone", *P.hull([(cx + s * x, y, z) for x, z in ((half(za), za), (a1 - cx, za), (a1 - cx, zb), (half(zb), zb))
                                             for y in (0.0, 0.3)]), tone=rng.uniform(0.5, 0.8))
    P.courses(room, kit, w, rng, a0 - 0.1, a1 + 0.1, spring, COPING, 0.012, (0.55, 1.05), ch=0.48, bl=0.9,
              hole=(cx, kit.half_open(a0 - 0.02, a1 + 0.02, spring, Rd + 0.02, grow=0.14)))
    return [(1.7, a0 - 0.1, 0.32, COPING), (a1 + 0.1, 4.3, 0.32, COPING), (a0 - 0.1, a1 + 0.1, 0.32, FLOOR)]


def gallery(room, kit, rng):
    """The gallery's faces in dark stone, a parapet at its edge but where the boughs come up, corbels under its lip."""
    sp = np.array(GALLERY)
    H.drop(room, lambda pc: np.allclose(pc["span"], sp) and pc["kind"] != "core")
    y0, y1 = LO[1], HI[1]
    H.slabs(room, kit, rng, H.Floor(FLOOR, GALLERY), EDGE, y0, HI[0], y1, row=0.8, flag=1.0, tone=(0.9, 1.3))
    H.slabs(room, kit, rng, H.Ceil(FLOOR - 0.3, GALLERY), EDGE, y0, HI[0], y1, row=0.7, flag=1.1, tone=(0.4, 0.6), top=(0.008, 0.016))
    face = P.Wall((EDGE, y1, 0), (0, -1, 0), (1, 0, 0), y1 - y0, GALLERY)
    P.courses(room, kit, face, rng, 0, face.L, FLOOR - 0.3, FLOOR, 0.02, (0.9, 1.2), ch=0.3, bl=0.7)
    for ya, yb in ((y0, WAY[0]), (WAY[1], y1)):
        lip = P.Wall((EDGE - 0.24, yb, 0), (0, -1, 0), (1, 0, 0), yb - ya, GALLERY)
        kit.ashlar(P.use(room, lip), lip, 0, lip.L, FLOOR - 0.3, FLOOR + 0.78, 0.0, 0.215, rng, ch=0.36, bl=0.65, proud=0.006,
                   bevel=0.006, tone=(0.8, 1.15))
        P.put(room, lip, "stone", *kit.xprism([(0.03, FLOOR + 0.78), (-0.03, FLOOR + 0.78), (-0.03, FLOOR + 0.84), (0.1, FLOOR + 0.9),
                                               (0.235, FLOOR + 0.9), (0.235, FLOOR + 0.78)], 0, lip.L), tone=1.25)
        for y in np.arange(ya + 0.35, yb - 0.2, 0.7):
            P.put(room, None, "stone", *P.hull([(EDGE - out, y + s * 0.08, z) for s in (-1, 1) for out, z in
                                                 ((0.0, FLOOR - 0.75), (0.0, FLOOR - 0.29), (0.26, FLOOR - 0.29), (0.26, FLOOR - 0.42))]),
                  tone=rng.uniform(1.0, 1.3))
    room.span = np.array([-60.0, 60.0])


def rim(room, kit, rng):
    """The bed's kerb capped and faced with worn stones, each about a third of a metre."""
    x0, y0, x1, y1 = CURB
    k, o = 0.1, 0.022  # the kerb's width, how far a stone stands out of it
    sides = [((x0, y0), (x1, y0), (0, -1)), ((x1, y0), (x1, y1), (1, 0)), ((x1, y1), (x0, y1), (0, 1)), ((x0, y1), (x0, y0), (-1, 0))]
    for a, b, n in sides:
        a, b, n = np.array(a), np.array(b), np.array(n, float)
        L = np.linalg.norm(b - a)
        d = (b - a) / L
        cuts = np.r_[0, np.cumsum(rng.uniform(0.26, 0.4, 8))]
        cuts = cuts[cuts < L - 0.15]
        cuts = np.r_[cuts, L]
        for s0, s1 in zip(cuts[:-1], cuts[1:]):
            h = TOP + rng.uniform(0.008, 0.026)
            pts = []
            for s in (s0 + 0.006, s1 - 0.006):
                for t, z in ((-k - 0.006, 0.0), (-k - 0.006, h - 0.01), (-k + 0.02, h), (o - 0.02, h), (o, h - 0.02), (o, 0.0)):
                    pts.append((*(a + d * s + n * t), z))
            P.put(room, None, "stone", *P.hull(pts), tone=rng.uniform(1.1, 1.6) * 1.6)


def dress(room, kit):
    rng = np.random.default_rng(2191)
    x0, y0, x1, y1 = *LO, *HI
    H.drop(room, lambda pc: pc["kind"] == "rib")
    H.drop(room, H.on_plane(2, 1, 0.0))
    H.drop(room, H.on_plane(2, -1, CEIL))
    W = P.cell(LO, HI)
    for w in W.values():
        P.clear(room, w)
    # his right: the way-in flame's wall, warm by him; his left, the gallery's end over it
    W["front"].gain = 1.2
    arcade(room, kit, rng, W["front"], bays(12.0, 5))
    W["back"].gain = 1.5
    arcade(room, kit, rng, W["back"], bays(12.0, 5))
    arcade(room, kit, rng, W["xlo"], bays(6.0, 2))
    f = W["xhi"]
    f.gain = 1.5  # the gallery flame's wall
    arcade(room, kit, rng, f, [(0.3, 1.7), (4.3, 5.7)], piers=[(0, 0.3), (5.7, 6.0)], plain=door(room, kit, rng, f))
    # the floor: worn flagstones, his way to the bed worn, pale where the moon lands; the bed's rim
    for xa, xb, g in ((x0, 121.8, 0.8), (121.8, 129.8, 1.8), (129.8, x1, 0.9)):
        H.slabs(room, kit, rng, H.Floor(0.0, gain=g), xa, y0, xb, y1, row=0.8, flag=1.1, tone=(0.9, 1.5), worn=(-1.0, -0.1),
                cuts=[(CURB[0] - 0.03, CURB[1] - 0.03, CURB[2] + 0.03, CURB[3] + 0.03)])
    rim(room, kit, rng)
    H.slabs(room, kit, rng, H.Ceil(CEIL), x0, y0, x1, y1, row=1.2, flag=1.5, tone=BLACK, top=(0.01, 0.02))
    gallery(room, kit, rng)
    # the lid over the court (its box, its slabs) is there and not drawn: the void (game Void4) shows over the walls
    lid = [pc for pc in room.pieces if pc["V"][:, 2].min() > CEIL - 0.05]
    room.pieces = [pc for pc in room.pieces if pc["V"][:, 2].min() <= CEIL - 0.05]
    V = np.vstack([pc["V"][pc["F"]].reshape(-1, 3) for pc in lid])
    F = np.arange(len(V)).reshape(-1, 3)
    lo = pack.Loft("bed_lid", "stone", False, np.array([0.0]), np.array([-60.0, 60.0]), 0.0, V[None], F, G.planar_uv(V, F, True),
                   np.ones(len(V)), np.zeros(len(V)))
    lo.tris = F
    room.moving = [lo]
