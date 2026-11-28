"""The hall seen whole (T2062): a84's hall and paint from low across the well, the bearer small at the foot of the
breach's light. The cut shows in quiet things: the great trunk in pieces, the flight he climbed in pieces (one span
afloat), and a flight beside the cut whose shadow lies in the lit air and on his landing with nothing to cast it."""
import importlib.util
import os

import numpy as np

for k, v in (("FLOOR", 0), ("OWN", 250), ("SIDE", 250), ("AMB", 4), ("FILL", 400)):  # no light up at the cut ends, a smaller lamp, a calmer near wall
    os.environ.setdefault(k, str(v))
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("a84_scene", os.path.join(os.path.dirname(HERE), "a84", "scene.py"))
S = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(S)

from atelier.scene import Camera, Light  # noqa: E402

A, G, E, world = S.A, S.G, S.E, S.world
V3 = lambda k, v: np.array([float(x) for x in os.environ.get(k, v).split(",")])  # noqa: E731
EYE, LOOK_AT, LENS = V3("EYE", "9,-12.3,0.5"), V3("AT", "-3,-2,2.6"), E("LENS", 13.0)
S.HEART = E("HEART", 2.5)  # bare wood stays wood, no lantern
S.MARK_NEAR, S.MARK_FAR, S.SMALL_REACH = 20.0, 40.0, 16.0  # the picture is all far off: its lines are drawn out to here
S.SHAFT_AIR = E("SHAFT_AIR", 8.0)
S.SHAFT_R, S.BEAM_R = E("SHAFT_R", 4.5), E("BEAM_R", 5.0)
CLIMBED, SPANS = 0, ((0, 6), (9, 15), (18, 23))  # of world.STAIRS; the steps of it that are in the cut
BESIDE = world.Stair(V3("G0", "3.5,-1.45,8"), V3("G1", "-1.5,2.85,11"), world.Z, 1.0)  # a flight beside the cut: only its shadow is here
MOON_FROM, MOON_AT = np.array([4.0, 3.0, 20.0]), V3("MOON_AT", "-13,-6,5")
A_FLIGHT, A84_LIFE = A.flight, S.life


def pieces(g, st, rng, spans, ends=True):
    """A flight only where it is in the cut: the spans of its steps, each ending square; its two landings."""
    w, s, dy, dz = st.width, st.rise / st.run, st.run / st.n, st.rise / st.n
    R = st.fr.R
    for i0, i1 in spans:
        y0, y1 = i0 * dy, i1 * dy
        g.add("step", *G.flight(i1 - i0, dy, dz, w, 0.5), fr=st.fr.at([0, y0, i0 * dz]), tone=rng.uniform(0.95, 1.1))
        A.girder(g, G.Fr(R @ np.array([[0, 1.0, 0], [-1, 0, 0], [-s, 0, 1]]), st.fr([-0.4, y1, i1 * dz])), y1 - y0, rng)
        A.girder(g, G.Fr(R @ np.array([[0, -1.0, 0], [1, 0, 0], [s, 0, 1]]), st.fr([w + 0.4, y0, i0 * dz])), y1 - y0, rng)
    for y, z in ((-3.0, 0.0), (st.run + 0.03, st.rise)) if ends else ():
        g.add("step", *G.box([-0.5, y, z - 0.4], [w + 0.5, y + 2.99, z]), fr=st.fr, tone=1.0)
        g.add("stone", *A.xprism([(y - 0.08, z - 0.4), (y + 0.4, z - 1.0), (y + 2.6, z - 1.0), (y + 3.07, z - 0.4)], -0.58, w + 0.58), fr=st.fr, tone=0.85)


def flight(g, st, rng):
    """A flight; the one he climbed in pieces."""
    if st is not world.STAIRS[CLIMBED]:
        return A_FLIGHT(g, st, rng)
    pieces(g, st, rng, SPANS)


class Unseen:
    """A Geo's face that adds every part as the shadow caster."""

    def __init__(self, g):
        self.g, self.ids = g, g.ids

    def add(self, mat, *a, **k):
        self.g.add("ghost", *a, **k)


def life(g, rng, flights):
    A84_LIFE(g, rng, flights)
    g.add("stone", *G.box([-25.0, 20.0, 21.0], [25.0, 21.0, 40.0]))  # the well goes on above the breach: a wall for its light to lie on
    pieces(Unseen(g), BESIDE, np.random.default_rng(5), ((0, BESIDE.n),), ends=False)


class Air(S.Air):
    def camera(self, t):
        return Camera.aim(EYE, LOOK_AT, 0.0, LENS, S.well.SIZE)

    def lights(self, t):
        """a84's, and the sky's cool on the left wall so the dark there keeps its arcades."""
        moon = Light("spot", tuple(MOON_FROM), S.aim(MOON_FROM, MOON_AT), S.COOL, E("MOON", 18000.0), 2.0, shadow=True, haze=0.0, cone=np.radians(60), blend=0.9)
        return super().lights(t) + [moon]


class Frame(S.Frame):
    def __init__(self):
        A.flight, S.life = flight, life
        try:
            super().__init__()
        finally:
            A.flight, S.life = A_FLIGHT, A84_LIFE
        self.residents = Air(self.residents.ex)


def scene():
    return Frame()
