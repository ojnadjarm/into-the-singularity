"""The wide hall played (T2074): a demo of moving in 4D, in T2063's frame. The bearer is the player, moved by the
rules in rules.py: the flight runs askew through w, so only a few of its steps are ever in the cut; he climbs and slides
w at once, each step whole under his foot as he sets it down and gone behind him. The lamp's light finds the dust of the
steps that lie just beside the cut: the way on. Frames 0-155 (6.5 s)."""
import importlib.util
import os
from dataclasses import replace

import numpy as np

import rules

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("wide_scene", os.path.join(os.path.dirname(HERE), "wide", "scene.py"))
Wd = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(Wd)

S, A, G, E, world = Wd.S, Wd.A, Wd.G, Wd.E, Wd.world
well, shot, figure = S.well, S.shot, S.stage.figure
ST = world.STAIRS[Wd.CLIMBED]
DY, DZ = ST.run / ST.n, ST.rise / ST.n
DUR, LIFT = rules.DUR, 0.5  # s; how high he holds the lamp
DW = 0.02  # the keys' step along w
WK = (-60.0,) + tuple(np.round(np.arange(-DW, rules.ROUTE[1][-1] + 2 * DW, DW), 4)) + (60.0,)
DUST = {"color": (0.95, 0.84, 0.66), "haze": E("DUST_HAZE", 3.0), "anisotropy": 0.3, "emission": E("DUST_GLOW", 0.15)}
OWN_GAIN, RIM_GAIN = E("OWN_GAIN", 3.0), E("RIM_GAIN", 3.0)
MOVES = []  # (material, first point, points, o, a, L, step, rule): a part that is in the cut as rule(step, w) says
FOOT = figure._foot
CLIMB = {"s": rules.S0}  # where he is on the flight, in steps, for his feet


def w_at(t):
    return rules.place(t)[1]


def hero(t):
    """The player where the rules' route has him: the step under him, his walk, the lamp held up."""
    s = CLIMB["s"] = rules.place(t)[0]
    return dict(pos=ST.fr([ST.width * 0.5, s * DY, (s + 0.5) * DZ]), fwd=ST.fr.R[:, 1], phase=(s + 0.05) / 2, walk=0.53, lift=LIFT, look=0.0)


def foot(p, walk):
    """figure's foot, set on the treads: planted on the one under it, swung up two."""
    f, s, k = FOOT(p, walk), CLIMB["s"], min(walk / 0.5, 1.0)
    on = np.floor(s + f[1] / DY) + 1
    if p % 1.0 >= 0.55:
        u = (p % 1.0 - 0.55) / 0.45
        on = np.floor(s) + 1 + k * (np.floor(s - 0.9 * u - 0.55) + 2 * u * u * (3 - 2 * u) - np.floor(s)) + 0.5 * k * np.sin(np.pi * u)
    return f + [0.0, 0.0, (on - s - 0.5) * DZ]


shot.hero, figure._foot = hero, foot


class Cheek:
    """A Geo whose stone goes to "rail": the cheeks of a flight whose pieces come and leave."""

    def __init__(self, g):
        self.g = g

    def __getattr__(self, k):
        return getattr(self.g, k)

    def add(self, mat, *a, **k):
        self.g.add("rail" if mat == "stone" else mat, *a, **k)


def points(g, mat):
    return sum(len(p[0]) for p in g.parts.get(mat, []))


def steps(g, st):
    """The flight step by step, one painted thing, each step with its dust; a step comes and leaves wiped across its
    width (alternate sides), its dust thins out beside the cut."""
    w, first = st.width, None
    for i in range(st.n):
        if rules.span(i)[1] + rules.REACH_W < 0:
            continue
        lo, hi = np.array([0, i * DY, i * DZ - 0.5]), np.array([w, (i + 1) * DY + 0.03, (i + 1) * DZ])
        mid = st.fr([w / 2, (i + 0.5) * DY, (i + 0.5) * DZ - 0.25])
        n0 = points(g, "dust")
        g.add("dust", *G.box(lo + 0.03, hi - 0.03), fr=st.fr)
        MOVES.append(("dust", n0, points(g, "dust") - n0, mid, None, 0.0, i, rules.dust))
        n0 = points(g, "way")
        g.add("way", *G.box(lo, hi), fr=st.fr, tone=1.0)
        first = first or well.Tagged.count
        g.ids["way"][-1][:] = first
        x0, x1 = (0.0, w) if i % 2 else (w, 0.0)
        MOVES.append(("way", n0, points(g, "way") - n0, mid + st.fr.R[:, 0] * (x0 - w / 2), st.fr.R[:, 0] * np.sign(x1 - x0), w, i, rules.present))


def pieces(g, st, rng, spans):
    """The flight he climbs as a body in w: its steps, its cheeks in pieces (each goes with its middle step), its two
    landings."""
    count = well.Tagged.count
    Wd_pieces(well.Tagged(), st, rng, spans)  # the hall's dice fall as in wide
    well.Tagged.count = count
    rng = np.random.default_rng(74)
    w, s = st.width, st.rise / st.run
    steps(g, st)
    R, c = st.fr.R, Cheek(g)
    for i0, i1 in ((9, 12), (12, 15), (15, 18), (18, 21), (21, st.n)):
        y0, y1 = i0 * DY, i1 * DY
        n0 = points(g, "rail")
        A.girder(c, G.Fr(R @ np.array([[0, 1.0, 0], [-1, 0, 0], [-s, 0, 1]]), st.fr([-0.4, y1, i1 * DZ])), y1 - y0, rng)
        A.girder(c, G.Fr(R @ np.array([[0, -1.0, 0], [1, 0, 0], [s, 0, 1]]), st.fr([w + 0.4, y0, i0 * DZ])), y1 - y0, rng)
        MOVES.append(("rail", n0, points(g, "rail") - n0, st.fr([w / 2, (y0 + y1) / 2, (i0 + i1) / 2 * DZ]), None, 0.0, i0 + 1, rules.present))
    for y, z in ((-3.0, 0.0), (st.run + 0.03, st.rise)):
        g.add("step", *G.box([-0.5, y, z - 0.4], [w + 0.5, y + 2.99, z]), fr=st.fr, tone=1.0)
        g.add("stone", *A.xprism([(y - 0.08, z - 0.4), (y + 0.4, z - 1.0), (y + 2.6, z - 1.0), (y + 3.07, z - 0.4)], -0.58, w + 0.58), fr=st.fr, tone=0.85)


def key(mat):
    """The points of `mat` at w: a step is wiped across its width, then its last quarter pinches out; a cheek shrinks."""
    def f(V, w):
        out = V.copy()
        for m, n0, n, o, a, L, i, rule in MOVES:
            p = rule(i, w)
            if m != mat or p == 1.0:
                continue
            d = V[n0:n0 + n] - o
            if a is None:
                out[n0:n0 + n] = o + p * d
                continue
            x = d @ a
            keep, s = (0.25 + 0.75 * (p - 0.4) / 0.6, 1.0) if p >= 0.4 else (0.25 * p / 0.4, p / 0.4)
            out[n0:n0 + n] = o + np.outer(np.minimum(x, keep * L), a) + s * (d - np.outer(x, a))
        return out
    return f


Wd_pieces = Wd.pieces


class Air(Wd.Air):
    duration = DUR

    def lights(self, t):
        """wide's; his lamp burns harder (he is in the dark now), his rim follows him, and what lit stone or step
        lights the parts that move too."""
        at = shot.hero(t)["pos"] + [0, 0, 1.3]
        out = []
        for L in super().lights(t):
            if L.kind == "point" and L.radius == 0.02:
                L = replace(L, watts=L.watts * OWN_GAIN)
            if L.only == ("cloak",):
                L = replace(L, rot=S.aim(S.RIM_FROM, at), watts=L.watts * RIM_GAIN)
            if L.only:
                L = replace(L, only=L.only + tuple(m for k, m in (("stone", "rail"), ("step", "way")) if k in L.only))
            out.append(L)
        return out


class Frame(Wd.Frame):
    duration = DUR

    def __init__(self):
        del MOVES[:]
        Wd.pieces = pieces
        try:
            super().__init__()
        finally:
            Wd.pieces = Wd_pieces
        for mat in ("way", "rail", "dust"):
            b = self.bodies[mat]
            n = b.parts[0].n
            self.bodies[mat] = well.S.loft([key(mat)(b.P[:n, :3], w) for w in WK], WK, b.parts[0].F, {k: v[:n] for k, v in b.attrs.items()})
            self._wspan[mat] = (WK[0], WK[-1])
        self.slice_at = lambda t: well.S.Slice(float(S.SLICE_W) if S.SLICE_W else w_at(t))
        self.residents = Air(self.residents.ex)
        self.materials = dict(self.materials, way=self.materials["step"], rail=self.materials["stone"], dust=DUST)


def scene():
    return Frame()
