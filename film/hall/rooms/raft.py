"""The raft's room composed (T2186): the pillars carry a nave over the void, a pointed arch across at every pair and
an arcade arch between each two, all above head height; a second arcade down in the dark, brackets under the ledges'
lips, the far door's sill worn; a dead root hangs from the third arch."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import passage as P  # noqa: E402

X0 = 30.0
ROWS = [X0 + x for x in (-2.5, -0.5, 1.5, 3.5, 5.5)]
Y, SIDE = 1.6, 0.3  # a pillar's inner face, its side
SPRING = 2.45


def arch(room, kit, rng, wall, R, n, width, spring=SPRING, tone=(0.7, 1.3), gone=0.0):
    """An arch standing free in the wall's plane, as deep as a pillar."""
    kit.stones(P.use(room, wall), wall, kit.voussoirs(0, wall.L, spring, R, n=n, width=width), 0.03, SIDE - 0.03, rng, proud=0.015, bevel=0.012,
               tone=tone, gone=gone)
    kit.stones(P.use(room, wall), wall, kit.voussoirs(0.06, wall.L - 0.06, spring, R - 0.06, n=n - 1, width=0.06), 0.09, SIDE - 0.09, rng, proud=0.0,
               bevel=0.008, tone=(tone[0] * 0.7, tone[1] * 0.7), gone=gone)


def dress(room, kit):
    rng = np.random.default_rng(2188)
    for i, x in enumerate(ROWS):
        across = P.Wall((x, -Y, 0), (0, 1, 0), (1, 0, 0), 2 * Y)
        arch(room, kit, rng, across, 1.9, 7, 0.24, gone=0.2 if i == 3 else 0.0)
        for s in (-1, 1):
            P.corbel(room, rng, (x + SIDE / 2, s * Y, 0), (0, -s, 0))
        if i + 1 < len(ROWS):
            L = ROWS[i + 1] - x - SIDE
            for wall in (P.Wall((x + SIDE, -Y, 0), (1, 0, 0), (0, -1, 0), L), P.Wall((ROWS[i + 1], Y, 0), (-1, 0, 0), (0, 1, 0), L)):
                arch(room, kit, rng, wall, 1.0, 5, 0.18)
                arch(room, kit, rng, wall, 1.0, 4, 0.2, spring=-2.4, tone=(0.5, 0.9))
    # brackets under each ledge's lip, over the void
    for x, d, span in ((X0, -1, (-0.6, 0.6)), (X0 + 1.8, 1, (1.9, 2.9))):
        lip = P.Level(0.0, span)
        for y in (-0.95, 0.0, 0.95):
            for k, (out, z0, z1) in enumerate(((0.0, -0.55, -0.4), (0.08, -0.72, -0.55), (0.2, -0.95, -0.72))):
                xa, xb = sorted((x + d * out, x + d * 0.42))
                P.put(room, lip, "stone", *P.hull([(a, -z, b) for a in (xa, xb) for b in (y - 0.11, y + 0.11) for z in (z0, z1)]), tone=rng.uniform(0.8, 1.2))
    # the far door's sill, worn to a dish across his way
    sill = P.Level(0.0, (1.9, 2.9))
    ys = np.linspace(-0.6, 0.6, 6)
    for k, (ya, yb) in enumerate(zip(ys[:-1], ys[1:])):
        h = (0.036, 0.022, 0.012, 0.02, 0.036)[k]
        P.put(room, sill, "stone", *kit.block([(X0 + 4.55, ya), (X0 + 5.0, ya), (X0 + 5.0, yb), (X0 + 4.55, yb)], -h, 0.0), tone=(1.0, 1.3, 1.6, 1.4, 1.0)[k])
    top = np.array([ROWS[2] + SIDE / 2, 0.35, SPRING + 1.8])
    P.dead_root(room, rng, [top + (0, 0.1, 0.25), top, top + (0.04, -0.06, -0.5), top + (-0.03, -0.1, -1.0), top + (0.02, -0.04, -1.5), top + (0.0, -0.1, -1.9)], 0.07, 0.015)
    P.dead_root(room, rng, [top + (0.04, -0.06, -0.5), top + (0.12, 0.1, -0.9), top + (0.1, 0.22, -1.4)], 0.035, 0.012)
