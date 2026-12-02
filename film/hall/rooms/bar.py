"""Hold fast's room, the barred door, composed (T2186): a vaulted bay of the Well. The door's pointed head and a blind
arcade stand on the ledge, a dead root has come through the vault and pried his right wall; a hood mould outside."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import passage as P  # noqa: E402

LO, HI, FLOOR = (-2.6, -6.9), (-0.6, -4.4), -0.00038
DOOR = (0.65, 1.55)  # along the front wall
J = P.JETTY


def bay(room, kit, rng, W, front, hole, low=False):
    """The cell both the bar and the blink stand in (its floor is the chamber's): three walls, the vault; front(R) lays the fourth.
    low: under rock (nothing over 2.7 m), a crypt's beamed ceiling and no arch heads."""
    for w in W.values():
        P.clear(room, w)
    x0, y0, x1, y1 = *LO, *HI
    if low:
        P.ceiling(room, rng, (x0 + J, y0 + J), (x1 - J, y1 - J), holes=hole)
        Rs = [None] * 4
    else:
        Rs = P.vault(room, kit, rng, (x0 + J, y0 + J), (x1 - J, y1 - J), holes=hole)

    def upper(w, R, holes, **kw):
        if low:
            P.band(room, kit, w, rng, 2.44)
        else:
            P.lunette(room, kit, w, rng, J, w.L - J, R, holes, **kw)

    def head(w, a0, a1, **kw):
        return [] if low else [P.arch_head(room, kit, w, rng, a0, a1, 0.6, **kw)]
    front(Rs[0])
    b = W["back"]
    P.lower(room, kit, b, rng, [(0, 0.14, "pier"), (0.14, 1.86, "wall"), (1.86, 2.0, "pier")])
    P.ledge(room, kit, b, rng)
    upper(b, Rs[1], head(b, 0.6, 1.4))
    arcade = [(0, 0.2, "pier"), (0.2, 0.35, "wall"), (0.35, 0.42, "shaft"), (0.42, 1.08, "sunk"), (1.08, 1.15, "shaft"),
              (1.15, 1.35, "pier"), (1.35, 1.42, "shaft"), (1.42, 2.08, "sunk"), (2.08, 2.15, "shaft"), (2.15, 2.3, "wall"),
              (2.3, 2.5, "pier")]
    left = W["xhi"]
    left.gain = 0.3  # the cold key lands here
    P.lower(room, kit, left, rng, arcade)
    P.ledge(room, kit, left, rng)
    upper(left, Rs[3], head(left, 0.35, 1.15) + head(left, 1.35, 2.15))
    # his right: the arch nearer the door is the one the root took
    r = W["xlo"]
    r.gain = 0.18  # his lamp's side: a tight pool
    P.lower(room, kit, r, rng, arcade[:6] + [(1.35, 2.15, "wall")] + arcade[9:])
    P.pried(room, kit, r, rng, 1.2, 2.3, 0.45, P.HEAD)
    P.ledge(room, kit, r, rng)
    heads = head(r, 0.35, 1.15) + head(r, 1.35, 2.15, gone=0.35)
    upper(r, Rs[2], heads, pushed=0.3)
    for c, d in (((x0, y0), (1, 1)), ((x1, y0), (-1, 1)), ((x0, y1), (1, -1)), ((x1, y1), (-1, -1))):
        P.corbel(room, rng, (*c, 0.0), np.array([*d, 0.0]) / np.sqrt(2))
    # the root: down through the vault's hole, into the wall over the ledge; rootlets under it
    h = np.asarray(hole[0][0])
    wx = x0 + J
    top = [h + (0.1, 0.05, 0.02)] if low else [h + (0.25, 0.1, 0.9), h + (0.05, 0.0, 0.35), h + (-0.12, -0.05, -0.1), (wx + 0.09, h[1] - 0.1, 3.0)]
    mid = (wx + 0.2, h[1] - 0.02, 2.55) if low else (wx + 0.06, h[1] - 0.02, 2.7)
    P.dead_root(room, rng, top + [mid, (wx + 0.07, h[1] + 0.1, 2.45), (wx - 0.03, h[1] + 0.13, 2.36)], 0.06 if low else 0.085, 0.04)
    P.dead_root(room, rng, [mid, (wx + 0.05, h[1] - 0.3, 2.5), (wx + 0.04, h[1] - 0.5, 2.55), (wx - 0.02, h[1] - 0.62, 2.45)], 0.045, 0.02)
    for x, z, lean in ((1.7, 2.19, -0.02), (2.05, 2.19, 0.015)):
        P.creep(room, r, rng, x, z, rng.uniform(0.2, 0.6), lean=lean)
    return Rs


def dress(room, kit):
    rng = np.random.default_rng(2186)
    W = P.cell(LO, HI)
    f = W["front"]
    f.gain = 2.4  # the cold comes in at its foot
    a0, a1 = DOOR

    def front(R):
        P.lower(room, kit, f, rng, [(0, 0.14, "pier"), (0.14, 0.45, "wall"), (0.45, a0, "pier"), (a0, a1, "open"), (a1, 1.75, "pier"),
                                    (1.75, 1.86, "wall"), (1.86, 2.0, "pier")])
        P.ledge(room, kit, f, rng)
        P.lunette(room, kit, f, rng, J, f.L - J, R, [P.arch_head(room, kit, f, rng, a0, a1, 0.66, bars=2, field=(0.2, 0.3))])
    bay(room, kit, rng, W, front, [((LO[0] + 0.5, LO[1] + 0.55, 3.25), 0.01)])
    for d in room.arches:  # outside: a hood mould round the rule's arch
        if d["kind"] != "segmental" and d["face"].s < 0:
            w = d["width"]
            room.span, room.face, room.kind = d["span"], d["face"], "arch"
            kit.stones(room, d["face"], kit.voussoirs(d["a0"] - w, d["a1"] + w, d["spring"], d["R"] + w, n=4, width=0.09), -0.03, 0.1, rng,
                       proud=0.0, bevel=0.008, tone=(1.0, 1.15))
