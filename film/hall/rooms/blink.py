"""The blink's room composed (T2186): the bar's bay under rock, a crypt's beamed ceiling, its doorway walled up; the ceiling is
broken where the root came through, and the moon falls through the break onto the blocking."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import passage as P  # noqa: E402
from bar import DOOR, HI, J, LO, bay  # noqa: E402

BREAK = ((-1.83, -6.15, 2.58), 0.36)


def dress(room, kit):
    rng = np.random.default_rng(2187)
    W = P.cell(LO, HI, spans={"front": (-1.5, 1.5)})
    f = W["front"]
    f.gain = 2.6  # the moon's wall
    a0, a1 = DOOR

    def front(R):
        P.lower(room, kit, f, rng, [(0, 0.14, "pier"), (0.14, 0.45, "wall"), (0.45, a0, "pier"), (a0, a1, "shut"), (a1, 1.75, "pier"),
                                    (1.75, 1.86, "wall"), (1.86, 2.0, "pier")])
        P.ledge(room, kit, f, rng)
        P.band(room, kit, f, rng, 2.44)
    bay(room, kit, rng, W, front, [BREAK], low=True)
