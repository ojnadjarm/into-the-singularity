"""The moon room composed (T2187): tall and bare, so the shadow is the subject. Worn flagstones a stride wide, the
seal's plate sunk among them; coursed walls between plain pilasters to the string course, the wall jettied over it up
to a corbel table and cornice; a dark slab ceiling round an oval oculus in a splayed ring, a boss over each of the
slab's four chains; an arch head over the far door."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hand as H  # noqa: E402
import passage as P  # noqa: E402

LO, HI, CEIL = (89.0, -3.0), (102.7, 3.0), 5.0
HOLE = (95.8, -1.5, 97.5, -0.5)  # the oculus in the ceiling (x0 y0 x1 y1)
PLATE = (97.95, 0.16, 99.31, 1.52)
CHAINS = [(97.6, -0.1), (98.88, -0.1), (97.6, 0.86), (98.88, 0.86)]
CORNICE = 4.45
DOOR = (2.4, 3.6)  # along the far wall
PIERS = [0.0, 3.35, 6.7, 10.05, 13.4]  # each 0.3 wide, along the long walls
POOL = (93.0, 100.5)  # x the moon lands between


def long_wall(room, kit, rng, w, pool):
    """A long wall: pilasters, coursed bays, the ledge, the jettied upper wall and its pilasters, the cornice; pool:
    its stretch (local x) the moon reaches, paler."""
    strips = []
    for a, b in zip(PIERS[:-1], PIERS[1:]):
        strips += [(a, a + 0.3, "pier"), (a + 0.3, b, "wall")]
    strips.append((PIERS[-1], PIERS[-1] + 0.3, "pier"))
    for x0, x1, kind in strips:
        w.gain = 2.0 if pool[0] < (x0 + x1) / 2 < pool[1] else 1.0
        P.lower(room, kit, w, rng, [(x0, x1, kind)], tone=(0.6, 1.3))
    w.gain = 1.0
    P.ledge(room, kit, w, rng)
    upper(room, kit, rng, w, [(a, a + 0.3) for a in PIERS])


def upper(room, kit, rng, w, piers, hole=None):
    """The wall over the ledge, jettied, its pilasters standing on, up to the cornice."""
    P.courses(room, kit, w, rng, 0, w.L, P.SPRING, CORNICE, P.JETTY, (0.45, 1.1), ch=0.53, bl=1.1, hole=hole)
    for a, b in piers:
        P.courses(room, kit, w, rng, a, b, P.SPRING, CORNICE, P.JETTY + 0.03, (0.9, 1.25), ch=0.42, bl=2, proud=0.004)
    H.cornice(room, kit, w, rng, 0, w.L, CORNICE)


def oculus(room, kit, rng):
    """The oval oculus: the hole's corners filled to an oval, a splayed ring of stones round it and a moulding."""
    x0, y0, x1, y1 = HOLE
    c, a, b = np.array([(x0 + x1) / 2, (y0 + y1) / 2]), (x1 - x0) / 2, (y1 - y0) / 2
    for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
        corner = c + (sx * a, sy * b)
        t = np.linspace(0, np.pi / 2, 7)
        e = c + np.column_stack([sx * a * np.cos(t), sy * b * np.sin(t)])
        for p, q in zip(e[:-1], e[1:]):
            P.put(room, None, "stone", *P.hull([(*v, z) for v in (corner, p, q) for z in (CEIL - 0.01, CEIL + 0.31)]), tone=0.4)
    for n, (ri, ro, zb, zt, splay, tone) in ((16, (0.0, 0.34, CEIL - 0.22, CEIL + 0.02, 0.08, (1.0, 1.3))),
                                              (12, (0.34, 0.45, CEIL - 0.15, CEIL + 0.01, 0.0, (0.8, 1.05)))):
        t = np.linspace(0, 2 * np.pi, n + 1) + rng.uniform(0, 0.3)
        for ta, tb in zip(t[:-1] + 0.012, t[1:] - 0.012):
            pts = []
            for u in (ta, tb):
                d = np.array([np.cos(u), np.sin(u)])
                for r, z in ((ri, zt), (ri + splay, zb), (ro, zb), (ro, zt)):
                    pts.append((*(c + d * (a + r, b + r)), z))
            P.put(room, None, "stone", *P.hull(pts), tone=rng.uniform(*tone), kind="rib")


def dress(room, kit):
    rng = np.random.default_rng(2190)
    x0, y0, x1, y1 = *LO, *HI
    H.drop(room, lambda pc: pc["kind"] == "rib" and pc["V"][:, 0].mean() < x1)
    floor = H.on_plane(2, 1, 0.0)
    H.drop(room, lambda pc: floor(pc) and pc["V"][:, 0].max() < x1 + 0.01)
    H.drop(room, H.on_plane(2, -1, CEIL))
    W = P.cell(LO, HI)
    for w in W.values():
        P.clear(room, w)
    # the long walls; the moon reaches the foot of his left (back) wall
    long_wall(room, kit, rng, W["front"], (-1, -1))
    long_wall(room, kit, rng, W["back"], (x1 - POOL[1], x1 - POOL[0]))
    # behind him
    b = W["xlo"]
    b.gain = 0.3
    P.lower(room, kit, b, rng, [(0, 0.3, "pier"), (0.3, 5.7, "wall"), (5.7, 6.0, "pier")])
    P.ledge(room, kit, b, rng)
    upper(room, kit, rng, b, [(0, 0.3), (5.7, 6.0)])
    # the far wall: the door under an arch head; the doorway's fill off the door's w
    f = W["xhi"]
    f.gain = 2.0  # the flame's wall
    a0, a1 = DOOR
    P.lower(room, kit, f, rng, [(0, 0.3, "pier"), (0.3, 1.9, "wall"), (1.9, a0, "pier"), (a0, a1, "open"), (a1, 4.1, "pier"),
                                (4.1, 5.7, "wall"), (5.7, 6.0, "pier")])
    for span in ((-60.0, -0.5), (0.5, 60.0)):
        fill = P.Wall(f.p0, f.along, f.into, f.L, span)
        P.courses(room, kit, fill, rng, a0, a1, 0, 2.4, 0.012, (0.6, 1.0), ch=0.4, bl=0.6)
    P.ledge(room, kit, f, rng, 0, a0)
    P.ledge(room, kit, f, rng, a1, f.L)
    head = P.arch_head(room, kit, f, rng, a0, a1, 0.66, field=(0.25, 0.35))
    upper(room, kit, rng, f, [(0, 0.3), (5.7, 6.0)], hole=((a0 + a1) / 2, kit.half_open(a0, a1, P.SPRING, head[2], grow=head[3] + 0.05)))
    # the floor: a stride's flagstones, his way worn, the plate sunk among them; pale where the moon lands
    for xa, xb, g in ((x0, POOL[0], 0.7), (POOL[0], POOL[1], 2.2), (POOL[1], x1, 0.9)):
        H.slabs(room, kit, rng, H.Floor(0.0, gain=g), xa, y0, xb, y1, row=1.0, flag=1.4, tone=(0.9, 1.5), worn=(-0.6, 0.8),
                cuts=[(PLATE[0] - 0.01, PLATE[1] - 0.01, PLATE[2] + 0.01, PLATE[3] + 0.01)])
    # the ceiling: dark slabs round the oculus, a boss over each chain
    H.slabs(room, kit, rng, H.Ceil(CEIL), x0, y0, x1, y1, row=1.2, flag=1.5, tone=(0.3, 0.55), top=(0.01, 0.02), cuts=[HOLE])
    oculus(room, kit, rng)
    for x, y in CHAINS:
        H.boss(room, rng, (x, y, CEIL))
