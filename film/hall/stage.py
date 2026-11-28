"""A hall design on show at frame 84 (S0): its tier stacked five high, the bearer on his landing, some flights in the
design's manner, the shot's camera and light. The design is the module named by $HALL (a, b, c)."""
import importlib
from dataclasses import replace
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import figure  # noqa: E402
import geo as G  # noqa: E402
import shot  # noqa: E402
import well  # noqa: E402
import world  # noqa: E402
from atelier.four import Scene4D  # noqa: E402
from atelier.scene import Light, Mesh, ident_of  # noqa: E402

TIERS = (-2, -1, 0, 1, 2)
FLIGHTS = (0, 1, 2, 4, 5, 9, 11)  # of world.STAIRS
HALF, SHELL = world.HALF, 5.2
GLOW, LAMP_AIR = float(os.environ.get("GLOW", 1.3)), float(os.environ.get("LAMP_AIR", 0.5))  # the lamps: gain over the film's, how much they light the air
LAMPS = ((-1.0, 2.5, 7.5), (5.5, -1.5, 5.0), (-5.0, -1.0, 9.5), (8.0, 7.0, 3.0), (1.5, 9.0, -3.5), (-8.5, 8.0, -1.0))


def build(name, tiers=TIERS, walls=(0, 1, 2, 3), flights=FLIGHTS):
    """The design's parts as one tagged Geo, and its lamps."""
    d = importlib.import_module(name)
    rng = np.random.default_rng(11)
    well.Tagged.count = 0
    g = well.Tagged()
    g.lamps = []
    for tier in tiers:
        for k in walls:
            R = G.rotz(k * np.pi / 2)
            for b in range(4):
                d.bay(g, G.Fr(R, R @ np.array([-HALF + b * 6.5, HALF, tier * world.TIER])), rng, tier, k, b)
            d.corner(g, G.Fr(R, R @ np.array([HALF, HALF, tier * world.TIER])), rng)
    for k in range(4):  # the shell behind the walls, a pinwheel
        g.add("dark", *G.box([-HALF - SHELL - 1, HALF + SHELL, TIERS[0] * 7.0], [HALF + SHELL, HALF + SHELL + 1, 21.0]), fr=G.Fr(G.rotz(k * np.pi / 2)))
    d.landing(g, rng)
    for x, y, z in LAMPS:  # hanging lamps, each on a plain rod
        g.add("iron", *G.box([x - 0.02, y - 0.02, z], [x + 0.02, y + 0.02, 21.0]))
        g.lamps.append((world.lantern(g, G.Fr(t=[x, y, z])), world.Z, 34, 0))
    for i in flights:
        d.flight(g, world.STAIRS[i], rng)
    d.life(g, rng, flights)
    geo, G.Geo = G.Geo, well.Tagged
    try:
        c = world.ceiling(rng)
    finally:
        G.Geo = geo
    for m in c.parts:
        g.parts.setdefault(m, []).extend(c.parts[m])
        g.ids.setdefault(m, []).extend(c.ids[m])
    return g


class Show(well.Residents):
    """The bearer and the lamps' flames; the shot's camera and lights, in a thicker air."""
    world = dict(well.Residents.world, haze=float(os.environ.get("HAZE", 0.035)))

    def lights(self, t):
        """The shot's lights; the lamps burn harder and light the air round them."""
        return [replace(L, watts=L.watts * GLOW, haze=LAMP_AIR) if L.kind == "point" else L for L in super().lights(t)]

    def _residents(self, t):
        g = well.Tagged()
        well.Tagged.count = well.RES_BASE
        h = shot.hero(t)
        fr = G.Fr(G.basis(world.Z, h["fwd"]), h["pos"])
        parts, lamp = figure.figure(h["phase"], h["walk"], h["lift"], t, h["look"])
        figure.add(g, parts, fr)
        g.add("glow", *figure.flame(0.0, 99, 1.0)[:2], fr=G.Fr(fr.R, fr(lamp)), flat=False)
        lights = [Light("point", tuple(fr(lamp)), color=well.WARM, watts=420.0, radius=0.05, shadow=True, haze=0.5)]
        for i, (p, up, wt, tier) in enumerate(self.ex["lamps"]):
            up = np.asarray(up, float)
            V, F, _ = figure.flame(0.0, i + 7, 2.2)
            g.add("glow", V, F, fr=G.Fr(G.basis(up, world.X if abs(up[0]) < 0.9 else world.Y), p), flat=False)
        out = []
        for m in sorted(g.parts):
            V, F, _, T = g.merged(m)
            out.append(Mesh("res_" + m, V.astype(np.float32), F.astype(np.int32), m,
                            {"tone": T[:, 0].astype(np.float32),
                             "ident": ident_of(well.MATERIALS[m].get("rule", 0), g.merged_ids(m)[:, 0])}))
        return out, lights


class Hall(Scene4D):
    rho0, octaves, direction = well.RHO0, well.OCTAVES, well.DIRECTION

    def __init__(self, name, **part):
        g = build(name, **part)
        self.parts = well.Tagged.count
        super().__init__({m: g.body(m) for m in g.parts}, well.slice_at, Show(dict(lamps=g.lamps, banners=[])))


def scene():
    return Hall(os.environ.get("HALL", "a"))
