"""The hall seen whole (T2062): a84's hall and paint from low across the well, the bearer small at the foot of the
breach's light. The cut shows in quiet things: the great trunk in pieces, the flight he climbed in pieces (one span
afloat), and a flight beside the cut whose shadow lies in the lit air and on his landing with nothing to cast it."""
import copy
import importlib.util
import os

import numpy as np

# no light up at the cut ends, a smaller lamp; T2063: black first, then each light on purpose (no fill, no side wash, a
# faint sky), the far wall's light hard and strong for the beside flight's shadow, the cut ends near flat
for k, v in (("FLOOR", 0), ("OWN", 250), ("SIDE", 0), ("AMB", 0.5), ("FILL", 0), ("SKY", 300), ("BACK", 100), ("WALL", 90000), ("WALL_R", 0.02),
             ("DOME", 0.03)):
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
S.MARK_NEAR, S.MARK_FAR, S.SMALL_REACH = E("MARK_NEAR", 20.0), E("MARK_FAR", 20.0), 16.0  # the picture is all far off: its lines are drawn out to here; T2063: far lines only scratched the air
S.SHAFT_AIR = E("SHAFT_AIR", 8.0)
S.SHAFT_R, S.BEAM_R = E("SHAFT_R", 4.5), E("BEAM_R", 5.0)
CLIMBED, SPANS = 0, ((0, 6), (9, 15), (18, 23))  # of world.STAIRS; the steps of it that are in the cut
BESIDE = world.Stair(V3("G0", "-2.37,-5.34,3.33"), V3("G1", "-1.13,-3.06,5.33"), world.Z, 1.0)  # a flight beside the cut: only its shadow is here, on the far wall
MOON_FROM, MOON_AT = V3("MOON_FROM", "0,12,19"), V3("MOON_AT", "-13,-4,6")  # the sky's cool along the left arcade
RAKE_FROM, RAKE_AT = V3("RAKE_FROM", "-4,-8.5,10"), V3("RAKE_AT", "3,-8.5,-2.5")  # down the flight he climbed: treads lit, risers dark
PALE = (0.62, 0.72, 0.95)
A_FLIGHT, A84_LIFE, ROOTS_ADD = A.flight, S.life, S.roots.add
TRUNK_FINE, TRUNK_KNOTS = E("TRUNK_FINE", 7.0), int(E("TRUNK_KNOTS", 4))  # the great trunk's swells: rings a swell, how many knots


def pieces(g, st, rng, spans):
    """A flight only where it is in the cut: the spans of its steps, each ending square; its two landings."""
    w, s, dy, dz = st.width, st.rise / st.run, st.run / st.n, st.rise / st.n
    R = st.fr.R
    for i0, i1 in spans:
        y0, y1 = i0 * dy, i1 * dy
        g.add("step", *G.flight(i1 - i0, dy, dz, w, 0.5), fr=st.fr.at([0, y0, i0 * dz]), tone=rng.uniform(0.95, 1.1))
        A.girder(g, G.Fr(R @ np.array([[0, 1.0, 0], [-1, 0, 0], [-s, 0, 1]]), st.fr([-0.4, y1, i1 * dz])), y1 - y0, rng)
        A.girder(g, G.Fr(R @ np.array([[0, -1.0, 0], [1, 0, 0], [s, 0, 1]]), st.fr([w + 0.4, y0, i0 * dz])), y1 - y0, rng)
    for y, z in ((-3.0, 0.0), (st.run + 0.03, st.rise)):
        g.add("step", *G.box([-0.5, y, z - 0.4], [w + 0.5, y + 2.99, z]), fr=st.fr, tone=1.0)
        g.add("stone", *A.xprism([(y - 0.08, z - 0.4), (y + 0.4, z - 1.0), (y + 2.6, z - 1.0), (y + 3.07, z - 0.4)], -0.58, w + 0.58), fr=st.fr, tone=0.85)


def flight(g, st, rng):
    """A flight; the one he climbed in pieces."""
    if st is not world.STAIRS[CLIMBED]:
        return A_FLIGHT(g, st, rng)
    pieces(g, st, rng, SPANS)


def trunk(g, fr, rng, path, rad, knots=(), tone=None, flute=0.14, n=None, fine=1.0):
    """roots.add; the great trunk (48 sides) swells slower, with fewer knots: a trunk, not a stalactite."""
    if n != 48:
        return ROOTS_ADD(g, fr, rng, path, rad, knots, tone, flute, n, fine)
    mine = copy.deepcopy(rng)
    S.roots.tube(path, rad, n, rng, flute, knots, fine)  # the rest of the hall draws its dice as before
    ROOTS_ADD(g, fr, mine, path, rad, knots[:TRUNK_KNOTS], tone, flute, n, TRUNK_FINE)


def life(g, rng, flights):
    S.roots.add = trunk
    try:
        A84_LIFE(g, rng, flights)
    finally:
        S.roots.add = ROOTS_ADD
    g.add("sky", *G.box([-200.0, -200.0, 150.0], [200.0, 200.0, 151.0]))  # high over the breach: the day it opens on
    rng = np.random.default_rng(63)
    for a in np.radians(np.linspace(80.0, 280.0, int(E("BREACH_ROOTS", 14))) + rng.uniform(-6, 6, int(E("BREACH_ROOTS", 14)))):  # hung from the breach's rim into its light
        S.L.root(g, G.Fr(), rng, [2.0 + 7.3 * np.cos(a), 5.0 + 7.3 * np.sin(a), 21.0], [0, 0, -1.0], rng.uniform(3.0, 11.0), rng.uniform(0.04, 0.12), kids=2,
                 wild=0.3, grip=0.1)
    st = BESIDE  # its steps alone: their teeth show in the shadow
    g.add("ghost", *G.flight(st.n, st.run / st.n, st.rise / st.n, st.width, 0.3), fr=st.fr)


class Air(S.Air):
    def camera(self, t):
        return Camera.aim(EYE, LOOK_AT, 0.0, LENS, S.well.SIZE)

    def lights(self, t):
        """a84's, and the sky's cool on the left wall so the dark there keeps its arcades."""
        moon = Light("spot", tuple(MOON_FROM), S.aim(MOON_FROM, MOON_AT), S.COOL, E("MOON", 30000.0), 2.0, shadow=True, haze=0.0, cone=np.radians(E("MOON_CONE", 40.0)), blend=0.9)
        rake = Light("spot", tuple(RAKE_FROM), S.aim(RAKE_FROM, RAKE_AT), PALE, E("RAKE", 20000.0), E("RAKE_R", 0.3), shadow=True, haze=0.0,
                     cone=np.radians(E("RAKE_CONE", 40.0)), blend=0.8, only=("step",))
        return super().lights(t) + [x for x in (moon, rake) if x.watts]


class Frame(S.Frame):
    def __init__(self):
        A.flight, S.life = flight, life
        try:
            super().__init__()
        finally:
            A.flight, S.life = A_FLIGHT, A84_LIFE
        self.residents = Air(self.residents.ex)
        self.materials = dict(self.materials, sky={"color": (1.0, 0.86, 0.64), "emission": E("SKY_GLOW", 0.6)})


def scene():
    return Frame()
