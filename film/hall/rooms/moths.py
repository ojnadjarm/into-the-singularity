"""The moths' cell composed (T2187): the smallest room, shut. A low barrel vault in courses on two transverse ribs and
corbels, sprung from the ledge; blind arches low on its walls; the flue's mouth framed in pale jambs, sill and a
relieving arch, the stones about it blackened by soot, darkest in a plume over it and in the flue itself."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hand as H  # noqa: E402
import passage as P  # noqa: E402

LO, HI, CEIL = (150.0, -1.5), (156.0, 1.5), 2.8
MOUTH = (153.5, 154.1, 0.9, 1.5)  # the flue's mouth in his left wall: x0 x1 z0 z1
DOOR = (0.9, 2.1)  # along the far wall
RISE, THICK = 0.455, 0.1
RIBS = [150.0 + P.JETTY, 152.0, 154.0, 156.0 - P.JETTY]


def soot(p):
    """How much of a stone's tone the soot leaves at p: a plume up over the mouth, black inside it."""
    cx, cz = (MOUTH[0] + MOUTH[1]) / 2, (MOUTH[2] + MOUTH[3]) / 2
    if p[1] > HI[1] + 0.05:
        return 0.15
    dx, dz = p[0] - cx, p[2] - cz
    plume = np.exp(-(dx / (0.6 + 0.3 * max(dz, 0.0))) ** 2 - (max(dz, 0.0) / 2.0) ** 2 - (min(dz, 0.0) / 0.5) ** 2)
    return 1.0 - 0.92 * plume if p[1] > HI[1] - 0.3 else 1.0


def barrel(room, rng):
    """The vault across y: a segmental arc from the ledge on each side, in courses of stones along x, ribs at RIBS."""
    c = HI[1] - P.JETTY
    R = (c * c + RISE * RISE) / (2 * RISE)
    zc = P.SPRING + RISE - R
    th = np.arcsin(c / R)
    ang = np.linspace(-th, th, 8)
    arc = lambda r, t: (r * np.sin(t), zc + r * np.cos(t))  # noqa: E731
    x0, x1 = LO[0] + P.JETTY, HI[0] - P.JETTY
    for k, (ta, tb) in enumerate(zip(ang[:-1], ang[1:])):
        xs = np.r_[x0, np.arange(x0 + (0.35 if k % 2 else 0.65), x1 - 0.25, 0.62) + rng.uniform(-0.06, 0.06), x1]
        for xa, xb in zip(xs[:-1], xs[1:]):
            pts = [(x, *arc(r, t)) for x in (xa + 0.004, xb - 0.004) for t in (ta + 0.004, tb - 0.004) for r in (R, R + THICK)]
            P.put(room, None, "stone", *P.hull(pts), tone=rng.uniform(0.6, 0.95), kind="rib")
    for x in RIBS:
        w = 0.07 if x in (RIBS[0], RIBS[-1]) else 0.14
        xa, xb = (x, x + w) if x == RIBS[0] else ((x - w, x) if x == RIBS[-1] else (x - w / 2, x + w / 2))
        t = np.linspace(-th, th, 8)
        for ta, tb in zip(t[:-1], t[1:]):
            pts = [(xx, *arc(r, tt)) for xx in (xa, xb) for tt in (ta + 0.006, tb - 0.006) for r in (R - 0.11, R + 0.01)]
            P.put(room, None, "stone", *P.hull(pts), tone=rng.uniform(0.95, 1.25), kind="rib")
        if x not in (RIBS[0], RIBS[-1]):
            for s in (-1, 1):
                P.corbel(room, rng, (x, s * HI[1], 0.0), (0, -s, 0))


def flue(room, kit, rng, w):
    """The mouth's frame on the wall (w's x runs back along world x from x1): jambs, sill, lintel, relieving arch."""
    m0, m1 = HI[0] - MOUTH[1], HI[0] - MOUTH[0]  # along the wall
    z0, z1 = MOUTH[2], MOUTH[3]
    for a, b in ((m0 - 0.13, m0), (m1, m1 + 0.13)):
        P.courses(room, kit, w, rng, a, b, z0 - 0.12, z1, 0.03, (1.05, 1.35), ch=0.2, bl=2, proud=0.004)
    P.courses(room, kit, w, rng, m0 - 0.18, m1 + 0.18, z0 - 0.12, z0, 0.036, (1.0, 1.25), ch=0.12, bl=2, proud=0.002)
    P.courses(room, kit, w, rng, m0 - 0.16, m1 + 0.16, z1, z1 + 0.16, 0.034, (1.0, 1.3), ch=0.16, bl=0.3, proud=0.003)
    g = P.use(room, w)
    kit.stones(g, w, kit.voussoirs(m0 - 0.1, m1 + 0.1, z1 + 0.16, None, n=4, width=0.12), -0.03, 0.03, rng, proud=0.006, bevel=0.006,
               tone=(1.0, 1.3))
    return m0 - 0.22, m1 + 0.22


def dress(room, kit):
    rng = np.random.default_rng(2192)
    H.drop(room, lambda pc: pc["kind"] == "rib" and pc["V"][:, 0].mean() < HI[0])
    W = P.cell(LO, HI)
    for w in W.values():
        P.clear(room, w)
    n0 = len(room.pieces)
    # his left: the flue's wall (x along it runs from the door back to him)
    b = W["back"]
    b.gain = 2.6  # pale stone, so the soot reads
    a, z = flue(room, kit, rng, b)
    m0, m1 = HI[0] - MOUTH[1], HI[0] - MOUTH[0]
    P.lower(room, kit, b, rng, [(0, 0.14, "pier"), (0.14, a, "wall")])
    P.courses(room, kit, b, rng, a, z, 0, 0.32, 0.026, (0.62, 0.78), bl=1.3)
    for x0, x1, z0, z1 in ((a, z, 0.32, MOUTH[2]), (a, m0, MOUTH[2], MOUTH[3]), (m1, z, MOUTH[2], MOUTH[3]), (a, z, MOUTH[3], P.HEAD)):
        P.courses(room, kit, b, rng, x0, x1, z0, z1, 0.012, (0.65, 1.2), ch=0.3, bl=0.55)
    P.lower(room, kit, b, rng, [(z, 5.86, "wall"), (5.86, 6.0, "pier")])
    P.ledge(room, kit, b, rng)
    P.band(room, kit, b, rng, CEIL)
    # his right: two blind arches low in the wall
    f = W["front"]
    f.gain = 2.0
    P.lower(room, kit, f, rng, [(0, 0.14, "pier"), (0.14, 0.6, "wall"), (0.6, 0.67, "shaft"), (0.67, 2.53, "sunk"), (2.53, 2.6, "shaft"),
                                (2.6, 3.4, "pier"), (3.4, 3.47, "shaft"), (3.47, 5.33, "sunk"), (5.33, 5.4, "shaft"), (5.4, 5.86, "wall"),
                                (5.86, 6.0, "pier")])
    P.ledge(room, kit, f, rng)
    P.band(room, kit, f, rng, CEIL)
    # behind him, and the door's wall
    P.lower(room, kit, W["xlo"], rng, [(0, 0.14, "pier"), (0.14, 2.86, "wall"), (2.86, 3.0, "pier")])
    d = W["xhi"]
    d.gain = 1.4  # the cold comes in about the door
    P.lower(room, kit, d, rng, [(0, 0.14, "pier"), (0.14, 0.62, "wall"), (0.62, DOOR[0], "pier"), (DOOR[0], DOOR[1], "open"),
                                (DOOR[1], 2.38, "pier"), (2.38, 2.86, "wall"), (2.86, 3.0, "pier")])
    for w in (W["xlo"], d):
        P.ledge(room, kit, w, rng)
        P.band(room, kit, w, rng, CEIL)
    barrel(room, rng)
    flags = H.Floor(0.0, gain=1.8)
    H.slabs(room, kit, rng, flags, LO[0], LO[1], HI[0], HI[1], row=0.6, flag=0.75, tone=(0.8, 1.3), worn=(-0.4, 0.4))
    for pc in room.pieces[n0:] + [pc for pc in room.pieces[:n0] if pc["kind"] != "core" and pc["V"][:, 1].mean() > HI[1]]:
        if pc["material"] == "stone":
            pc["tone"] *= soot(pc["V"].mean(0))
