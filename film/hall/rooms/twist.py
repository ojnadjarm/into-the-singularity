"""The twist's room composed (T2188): two chambers and the bore between built askew along w (bent.py), so the bend he
stakes shows as stone built to its curve: courses climbing along the bore, ribs every 2 m and long rows of flagstones
running with them."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import passage as P  # noqa: E402
from bent import RULE, Shell  # noqa: E402,F401

X0, X1, END, Y, TOP = 3.0, 9.0, 12.0, 2.0, 2.8  # the wall between the chambers, the far chamber's end
BORE, BORE_Z, WAY = 0.5, 2.2, 0.7  # the bore's half width and height, the way out's half width
BAND, ROWS = (3, 2.6, 0.3), (2, 1.6, 0.3)  # a pale course in three, a pale row of flags in two


def dress(room, kit):
    S = Shell(kit, np.random.default_rng(2188))
    S.wall(P.Wall((0, Y, 0), (1, 0, 0), (0, 1, 0), END), band=BAND)
    S.wall(P.Wall((END, -Y, 0), (-1, 0, 0), (0, -1, 0), END), band=BAND)
    S.wall(P.Wall((0, -Y, 0), (0, 1, 0), (-1, 0, 0), 2 * Y), run=False, band=BAND)
    # the wall's two faces each side of the bore, the far end each side of the way out, the bore's own walls
    for y in (-Y, BORE):
        S.wall(P.Wall((X0, y, 0), (0, 1, 0), (1, 0, 0), Y - BORE), run=False, band=BAND)
        S.wall(P.Wall((X1, y, 0), (0, 1, 0), (-1, 0, 0), Y - BORE), run=False, band=BAND)
    for y in (-Y, WAY):
        S.wall(P.Wall((END, y, 0), (0, 1, 0), (1, 0, 0), Y - WAY), run=False, band=BAND)
    S.wall(P.Wall((X0, BORE, 0), (1, 0, 0), (0, 1, 0), X1 - X0), z1=BORE_Z, run=False, band=(3, 2.6, 0.8), sz=0.6)
    S.wall(P.Wall((X1, -BORE, 0), (-1, 0, 0), (0, -1, 0), X1 - X0), z1=BORE_Z, run=False, band=(3, 2.6, 0.8), sz=0.6)
    S.flags(0, END + 2.5, -Y, Y, band=ROWS)
    S.slabs(0, END, -Y, Y, TOP)
    for x in range(-1, 14, 2):
        S.rib(x, -Y, Y, TOP)
    room.moving = S.lofts(room.id)
