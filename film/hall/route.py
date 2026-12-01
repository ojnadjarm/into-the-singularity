"""The chamber's 4D route (L0, T2144; ROUTE.md): the climbed flight in two halves that stand upright each on its own w,
lying on its side or hanging upside down on the others; a low landing at its foot; a wall on the bearer's landing whose
door is open only about the start's w. Every piece is a box with its own span in w (export.py packs them, colliders()
reads them)."""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

import geo as G
import pack

FOOT, N, RUN, RISE = np.array([6.5, -8.5, -4.6]), 23, 6.7 / 23, 4.58 / 23  # world.STAIRS[0], the climbed flight
WIDTH, TH, LAP = 2.6, 0.5, 0.03
ALL = (-60.0, 60.0)
LOWER, TURN, UPPER = (0.85, 2.0), (0.85, 3.6), (2.4, 3.6)  # w where steps 0-9, step 10, steps 11-22 stand upright
SIDE, HUNG = (-60.0, 0.75), (-60.0, 2.35)  # w where the lower half lies on its side, the upper half hangs upside down
DOOR = 0.5  # the door is open on |w| < DOOR
OLD = {"step": (np.array([-0.24, -9.85, -5.3]), np.array([6.55, -7.15, 0.0])),  # the hall's flight pieces, replaced
       "stone": (np.array([-0.4, -10.3, -5.6]), np.array([7.0, -6.7, 1.2]))}  # and their girders


def flight(foot, along, up, steps, width=WIDTH):
    """Space4.Flight's boxes: step i runs i RUN .. (i + 1) RUN + LAP along, i RISE - TH .. (i + 1) RISE up, width across."""
    along, up = np.asarray(along, float), np.asarray(up, float)
    across = np.cross(along, up)
    out = []
    for i in steps:
        k = i - steps[0]
        c = [foot + along * a + up * u + across * s for a in (k * RUN, (k + 1) * RUN + LAP) for u in (k * RISE - TH, (k + 1) * RISE)
             for s in (-width / 2, width / 2)]
        out.append((np.min(c, 0), np.max(c, 0)))
    return out


def loft(name, material, boxes, span):
    """One drawn loft of these boxes, on the w of span."""
    g = G.Geo()
    for lo, hi in boxes:
        g.add(material, *G.box(lo, hi))
    V, F, U, T = g.merged(material)
    lo = pack.Loft(name, material, True, np.array([span[0]]), np.array(span, float), 0.0, V[None], F, U, T[:, 0], np.zeros(len(V)))
    lo.pairs, lo.tris = pack.split(lo.keys, lo.F)
    return lo


def pieces():
    """The route's lofts."""
    up = flight(FOOT, [-1, 0, 0], [0, 0, 1], list(range(N)))
    top = FOOT + np.array([-N * RUN, 0, N * RISE])
    # the door wall on the bearer's landing; its lintel overlaps both sides (no shared corner: three boxes, not one piece)
    wall = [([-7.0, -11.2, 0.0], [-2.1, -10.8, 3.0]), ([-0.9, -11.2, 0.0], [-0.2, -10.8, 3.0]), ([-2.2, -11.2, 2.2], [-0.8, -10.8, 3.0])]
    door = [([-2.1, -11.1, 0.0], [-0.9, -10.9, 2.2])]
    return [
        loft("landing", "step", [([6.5, -9.8, -5.0], [8.95, -7.2, -4.6])], ALL),
        loft("lower", "step", up[:10], LOWER),
        loft("turn", "step", up[10:11], TURN),
        loft("upper", "step", up[11:], UPPER),
        loft("side", "step", flight(np.array([6.5, -9.6, -3.8]), [-1, 0, 0], [0, 1, 0], list(range(10))), SIDE),
        loft("hung", "step", flight(top + [0, 0, 2.4], [1, 0, 0], [0, 0, -1], list(range(11, N))), HUNG),
        loft("wall", "stone", wall, ALL),
        loft("door", "stone", door, (-60.0, -DOOR)),
        loft("door", "stone", door, (DOOR, 60.0)),
    ]


def keep(lo):
    """Which faces of a chamber loft stay: all but the hall's climbed flight (its step pieces and girders, found by shared
    corners)."""
    if lo.material not in OLD:
        return np.ones(len(lo.F), bool)
    _, pid = np.unique(np.round(lo.keys[0], 6), axis=0, return_inverse=True)
    pid = pid.ravel()
    F, n = pid[lo.F], pid.max() + 1
    e = np.vstack([F[:, [0, 1]], F[:, [1, 2]]])
    lab = connected_components(coo_matrix((np.ones(len(e)), e.T), (n, n)), directed=False)[1]
    P = np.zeros((n, 3))
    P[pid] = lo.keys[0]
    lo_b, hi_b = np.full((lab.max() + 1, 3), np.inf), np.full((lab.max() + 1, 3), -np.inf)
    np.minimum.at(lo_b, lab, P)
    np.maximum.at(hi_b, lab, P)
    old = np.all((lo_b >= OLD[lo.material][0]) & (hi_b <= OLD[lo.material][1]), axis=1)
    return ~old[lab[F[:, 0]]]
