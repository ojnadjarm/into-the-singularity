"""The thicket composed (T2187): a passage of the Well the roots broke into. Coursed walls between pilasters, two
walled-up doorways, the ledge and a crypt's beamed ceiling; where the roots cross, the courses pried apart. The floor
ends at the pit in a broken lip, its courses fallen; over the pit the shaft rises in pale courses to a corbel table,
a flat arch of voussoirs across the passage at each side of its foot."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hand as H  # noqa: E402
import passage as P  # noqa: E402

X0, X1, Y = 57.0, 76.0, 1.0
PIT = (68.0, 71.0)  # the floors' ends
FOOT = (67.7, 71.3)  # the shaft's walls' outer faces
TOP, LOW = 7.0, 2.4  # the shaft's top; the passage's ceiling beams
ROOTS = (61.6, 64.4)  # x the roots cross between
# world x: (x0, x1, kind) under the ledge, the same on both walls
STRIPS = [(57.0, 57.14, "pier"), (57.14, 58.9, "wall"), (58.9, 59.2, "pier"), (59.2, 59.8, "wall"), (59.8, 61.0, "shut"),
          (61.0, 61.4, "wall"), (61.4, 61.6, "pier"), (61.6, 64.4, "open"), (64.4, 64.6, "pier"), (64.6, 67.7, "wall"),
          (67.7, 68.0, "pier"), (68.0, 71.0, "wall"), (71.0, 71.3, "pier"), (71.3, 72.2, "wall"), (72.2, 73.4, "shut"),
          (73.4, 74.7, "wall"), (74.7, 75.0, "pier"), (75.0, 75.86, "wall"), (75.86, 76.0, "pier")]


def gain(x):
    """A wall's tone at world x: pale under the shaft, dim between the flames."""
    return 1.8 if FOOT[0] <= x <= FOOT[1] else (1.6 if x < 64.6 or x > 74.5 else 1.2)


def side(s):
    """The passage's wall at y = s Y seen from inside, from x0 and from x1 (its local x is world x - X0 or X1 - x)."""
    return P.Wall((X0, -Y, 0), (1, 0, 0), (0, -1, 0), X1 - X0) if s < 0 else P.Wall((X1, Y, 0), (-1, 0, 0), (0, 1, 0), X1 - X0)


def clear(room, wall, below=-0.45):
    """The rule's stones off the wall's face down to `below` (the pit's depths keep the rule's)."""
    keep = [pc for pc in room.pieces if pc["V"][:, 2].mean() < below]
    P.clear(room, wall)
    left = {id(pc) for pc in room.pieces}
    room.pieces += [pc for pc in keep if id(pc) not in left]


def lintel(room, rng, x0, x1, n=9):
    """A flat arch of voussoirs across the passage between x0 and x1, its joints fanning from a point 1.6 m below."""
    zb, zt = P.SPRING, 2.6
    fan = (zt - zb + 1.6) / 1.6
    ys = np.linspace(-Y, Y, n + 1)
    for a, b in zip(ys[:-1], ys[1:]):
        ta, tb = np.clip(a * fan, -Y, Y), np.clip(b * fan, -Y, Y)
        pts = [(x, y, z) for x in (x0, x1) for y, z in ((a + 0.004, zb), (b - 0.004, zb), (ta + 0.004, zt), (tb - 0.004, zt))]
        P.put(room, None, "stone", *P.hull(pts), tone=rng.uniform(1.0, 1.3) * 2.0, kind="rib")


def string(room, kit, wall, rng, z, x0, x1):
    """A string course at z on the shaft's wall: chamfered under, stones 0.6 long."""
    prof = [(0.0, z), (-0.04, z), (-0.13, z + 0.07), (-0.13, z + 0.12), (0.0, z + 0.12)]
    cuts = np.linspace(x0, x1, max(int(round((x1 - x0) / 0.6)), 1) + 1)
    for a, b in zip(cuts[:-1], cuts[1:]):
        P.put(room, wall, "stone", *kit.xprism(prof, a, b), tone=rng.uniform(1.0, 1.3))


def shaft(room, kit, rng, w, x0, x1):
    """The shaft's wall from the passage's ceiling to its top: pale courses, two string courses, a corbel table."""
    P.courses(room, kit, w, rng, x0, x1, 2.6, 4.2, 0.012, (0.45, 0.8), ch=0.4, bl=0.8)
    string(room, kit, w, rng, 4.2, x0, x1)
    P.courses(room, kit, w, rng, x0, x1, 4.32, 5.6, 0.012, (0.6, 1.0), ch=0.4, bl=0.8)
    string(room, kit, w, rng, 5.6, x0, x1)
    P.courses(room, kit, w, rng, x0, x1, 5.72, 6.3, 0.012, (0.7, 1.1), ch=0.29, bl=0.8)
    H.cornice(room, kit, w, rng, x0, x1, 6.3)
    P.courses(room, kit, w, rng, x0, x1, 6.83, TOP, 0.012, (0.6, 0.9), ch=0.17, bl=0.8)


def dress(room, kit):
    rng = np.random.default_rng(2193)
    H.drop(room, lambda pc: pc["kind"] == "rib")
    H.drop(room, H.on_plane(2, 1, 0.0))
    H.drop(room, H.on_plane(2, -1, 2.6))
    ends = {"xlo": P.Wall((X0, Y, 0), (0, -1, 0), (-1, 0, 0), 2 * Y), "xhi": P.Wall((X1, -Y, 0), (0, 1, 0), (1, 0, 0), 2 * Y),
            "pit0": P.Wall((PIT[0], Y, 0), (0, -1, 0), (-1, 0, 0), 2 * Y), "pit1": P.Wall((PIT[1], -Y, 0), (0, 1, 0), (1, 0, 0), 2 * Y)}
    for s in (-1, 1):
        clear(room, side(s))
    for w in ends.values():
        clear(room, w)
    for s in (-1, 1):
        w = side(s)
        loc = (lambda x: x - X0) if s < 0 else (lambda x: X1 - x)
        for x0, x1, kind in STRIPS:
            w.gain = gain((x0 + x1) / 2)
            a, b = sorted((loc(x0), loc(x1)))
            P.lower(room, kit, w, rng, [(a, b, kind)])
        # the roots' stretch: plinth, pried courses, a course under the ledge
        a, b = sorted((loc(ROOTS[0]), loc(ROOTS[1])))
        w.gain = 1.4
        P.courses(room, kit, w, rng, a, b, 0, 0.32, 0.026, (0.62, 0.78), bl=1.3)
        P.pried(room, kit, w, rng, a, b, 0.32, 1.92)
        P.courses(room, kit, w, rng, a, b, 1.92, P.HEAD, 0.012, (0.65, 1.0), ch=0.28, bl=0.8)
        for x in rng.uniform(a + 0.3, b - 0.3, 2):
            P.creep(room, w, rng, x, 2.18, rng.uniform(0.9, 1.5))
        # the pit's walls under the floor, broken
        a, b = sorted((loc(PIT[0]), loc(PIT[1])))
        w.gain = 1.4
        P.pried(room, kit, w, rng, a, b, -0.45, 0.0, tone=(0.5, 0.8), gone=0.3)
        w.gain = 1.0
        P.ledge(room, kit, w, rng)
        # over the ledge: the passage's band; over the pit, the shaft
        for x0, x1 in ((X0, FOOT[0]), (FOOT[1], X1)):
            a, b = sorted((loc(x0), loc(x1)))
            part = P.Wall(w(np.array([[a, 0, 0]]))[0], w.along, w.into, b - a)
            part.gain = 1.2
            P.band(room, kit, part, rng, LOW + 0.2)
        a, b = sorted((loc(FOOT[0]), loc(FOOT[1])))
        w.gain = 2.4
        P.courses(room, kit, w, rng, a, b, P.SPRING, 2.6, P.JETTY, (0.6, 1.0), ch=0.275, bl=0.8)
        a, b = sorted((loc(PIT[0]), loc(PIT[1])))
        w.gain = 2.0
        shaft(room, kit, rng, w, a, b)
    # the passage's ends: a flame's wall each
    for k in ("xlo", "xhi"):
        w = ends[k]
        P.lower(room, kit, w, rng, [(0, 0.14, "pier"), (0.14, 1.86, "wall"), (1.86, 2.0, "pier")])
        P.ledge(room, kit, w, rng)
        P.band(room, kit, w, rng, LOW + 0.2)
    # the floors' broken ends over the pit; the shaft's walls over the passage's
    for k in ("pit0", "pit1"):
        w = ends[k]
        w.gain = 1.6
        P.pried(room, kit, w, rng, 0, w.L, -0.4, 0.0, tone=(0.6, 1.0), gone=0.25)
        for y in np.arange(0.15, w.L - 0.1, 0.32):
            d = rng.uniform(0.25, 0.7)
            P.put(room, w, "stone", *P.hull([(y + dy, out, z) for dy in (-0.13, 0.13) for out, z in
                                              ((0.0, -0.32), (0.0, -0.32 - d), (-rng.uniform(0.05, 0.2), -0.32 - 0.6 * d), (-0.05, -0.32))]),
                  tone=rng.uniform(0.5, 0.9))
        w.gain = 2.0
        shaft(room, kit, rng, w, 0, w.L)
    for x0, x1 in ((FOOT[0], PIT[0]), (PIT[1], FOOT[1])):
        lintel(room, rng, x0, x1)
    # the passage's ceiling, the floors with his way worn, paler at the pit's lip
    for x0, x1 in ((X0, FOOT[0]), (FOOT[1], X1)):
        P.ceiling(room, rng, (x0 + (P.JETTY if x0 == X0 else 0), -Y + P.JETTY), (x1 - (P.JETTY if x1 == X1 else 0), Y - P.JETTY), z=LOW, tone=(0.6, 1.0))
    for xa, xb, g in ((X0, 66.0, 1.5), (66.0, PIT[0], 1.8), (PIT[1], 73.0, 1.8), (73.0, X1, 1.2)):
        H.slabs(room, kit, rng, H.Floor(0.0, gain=g), xa, -Y, xb, Y, row=0.5, flag=0.8, tone=(0.9, 1.4), worn=(-0.5, 0.5))
