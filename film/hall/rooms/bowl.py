"""The bowl's room composed (T2188): a hall built askew along w (bent.py), so the bowl he tips shows as stone built to
its curve: the walls' courses climb away from him, the ribs across the room every 2 m bow and spread, the long rows of
flagstones stretch with them."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import passage as P  # noqa: E402
from bent import RULE, Shell  # noqa: E402,F401

HALL, ALCOVE, Y, TOP = 9.0, 0.9, 2.0, 2.8


def dress(room, kit):
    S = Shell(kit, np.random.default_rng(2188), sx=0.5, sy=0.6, sz=0.5)
    S.wall(P.Wall((0, Y, 0), (1, 0, 0), (0, 1, 0), HALL))
    S.wall(P.Wall((HALL, -Y, 0), (-1, 0, 0), (0, -1, 0), HALL))
    S.wall(P.Wall((0, -Y, 0), (0, 1, 0), (-1, 0, 0), 2 * Y), run=False)
    # the alcoves' wall each side of them
    for y in (-Y, ALCOVE):
        S.wall(P.Wall((HALL, y, 0), (0, 1, 0), (1, 0, 0), Y - ALCOVE), run=False)
    S.flags(0, HALL + 2, -Y, Y)
    S.slabs(0, HALL, -Y, Y, TOP)
    for x in range(-1, 10, 2):
        S.rib(x, -Y, Y, TOP)
    room.moving = S.lofts(room.id)
