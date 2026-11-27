"""The Well as an atelier Scene (A3: 3D at the walk-in): the hall cut at w = 0, steady lamps, haze, the code figures.

Chains, falls and dust wait for B2 (marks); the slide waits for B1 (Scene4D). Idents: one per part the set adds,
emitters with the engine's emitter rule, the presence with its own rule.
"""
import zlib

import numpy as np

import figure
import geo as G
import shot
import slicer as S
import world
from atelier.anchor import SeedBank, concat
from atelier.scene import RULE_EMITTER, Camera, Light, Mesh, ident_of

RULE_PRESENCE = 2
SIZE = (1920, 1080)
WARM = (1.0, 0.56, 0.2)
LAMP = 3.0
RES_BASE = 1 << 19  # residents' idents start here; the hall's are below
RHO0, OCTAVES = 0.25, 9  # seeds a m2 in the coarsest octave; octaves (density x4 each)
DIRECTION = {"cloth": "down", "flesh": "down"}  # stroke direction rule per material; the rest "course"

MATERIALS = {  # T2015's colours, flattened: the mean of its textures
    "stone": {"color": (0.103, 0.112, 0.131)},
    "step": {"color": (0.154, 0.158, 0.169)},
    "dark": {"color": (0.004, 0.005, 0.007), "rough": 1.0},
    "statue": {"color": (0.2, 0.2, 0.2), "rough": 0.7},
    "wood": {"color": (0.07, 0.04, 0.022), "rough": 0.7},
    "iron": {"color": (0.03, 0.03, 0.034), "rough": 0.45, "metal": 0.8},
    "glow": {"color": WARM, "emission": 60.0, "rule": RULE_EMITTER},
    "cloth": {"color": (0.2, 0.03, 0.025), "rough": 0.9},
    "root": {"color": (0.06, 0.042, 0.028)},
    "cloak": {"color": (0.022, 0.024, 0.032), "rough": 0.75},
    "skin": {"color": (0.5, 0.36, 0.28), "rough": 0.6},
    "flesh": {"color": (0.75, 0.62, 0.58), "rough": 0.27, "emission": 0.16, "rule": RULE_PRESENCE},
}


class Tagged(G.Geo):
    """A Geo that numbers every part it is given: the number rides along as the `ident` attribute."""
    count = 0

    def __init__(self):
        super().__init__()
        self.ids = {}

    def add(self, mat, V, F, fr=None, flat=True, tone=1.0, uv=None):
        super().add(mat, V, F, fr, flat, tone, uv)
        Tagged.count += 1
        self.ids.setdefault(mat, []).append(np.full((len(self.parts[mat][-1][0]), 1), Tagged.count))

    def merged_ids(self, mat):
        return np.vstack(self.ids[mat])

    def body(self, mat, ws=(-60.0, 60.0), key=None):
        V, F, U, T = self.merged(mat)
        keys = [V if key is None else key(V, w) for w in ws]
        return S.loft(keys, ws, F, {"uv": U, "tone": T, "ident": self.merged_ids(mat)})


def _no_chain(p0, p1, link=0.26):
    return np.zeros((0, 3)), np.zeros((0, 3), np.int64)


def hall(w=0.0):
    """The 4D set cut at w: one Mesh per material, idents from the parts; the presence is one thing."""
    geo, chain = G.Geo, G.link_chain
    G.Geo, G.link_chain, Tagged.count = Tagged, _no_chain, 0
    try:
        B, ex, _ = world.build()
    finally:
        G.Geo, G.link_chain = geo, chain
    out, sl = [], S.Slice(w)
    for m in sorted(B):
        V, F, A = S.cut(B[m], sl)
        rule = MATERIALS[m].get("rule", 0)
        index = np.rint(A["ident"][:, 0]).astype(np.int64) if "ident" in A else np.ones(len(V), np.int64)
        out.append(Mesh("hall_" + m, V.astype(np.float32), F.astype(np.int32), m,
                        {"tone": A["tone"][:, 0].astype(np.float32), "ident": ident_of(rule, index)}))
    return out, ex


class Well:
    fps, duration = shot.FPS, shot.DUR
    materials = MATERIALS
    world = {"color": (0.05, 0.075, 0.13), "strength": 0.5, "haze": 0.02, "anisotropy": 0.35,
             "haze_color": (0.82, 0.9, 1.0), "air": (0.3, 0.44, 0.66), "air_strength": 0.0012}

    def __init__(self):
        self.static, self.ex = hall(0.0)

    def residents(self, t):
        """The bearer, the far walkers, the lamps' flames (steady) and the banners, at t (kept for the last t asked)."""
        if getattr(self, "_res_t", None) != t:
            self._res_t, self._res = t, self._residents(t)
        return self._res

    def _residents(self, t):
        g = Tagged()
        Tagged.count = RES_BASE
        h = shot.hero(t)
        fr = G.Fr(G.basis(world.Z, h["fwd"]), h["pos"])
        parts, lamp = figure.figure(h["phase"], h["walk"], h["lift"], t, h["look"])
        figure.add(g, parts, fr)
        g.add("glow", *figure.flame(0.0, 99, 1.0)[:2], fr=G.Fr(fr.R, fr(lamp)), flat=False)
        lights = [Light("point", tuple(fr(lamp)), color=WARM, watts=420.0, radius=0.05, shadow=True, haze=0.5)]
        for i, (si, s0, sp, wt) in enumerate(world.WALKERS):
            st = world.STAIRS[si]
            f2 = st.at(s0 + sp * t)
            if sp < 0:
                f2 = f2.turn(G.rotz(np.pi))
            speed = abs(sp) * (st.run + 5.0)
            parts, wl = figure.figure((t * speed / figure.STRIDE + 0.37 * i) % 1.0, 0.8, 0.0, t)
            figure.add(g, parts, f2)
            g.add("glow", *figure.flame(0.0, i, 1.0)[:2], fr=G.Fr(f2.R, f2(wl)), flat=False)
            lights.append(Light("point", tuple(f2(wl)), color=WARM, watts=wt * LAMP, radius=0.07, shadow=False, haze=0.25))
        for i, (p, up, wt, tier) in enumerate(self.ex["lamps"]):
            up = np.asarray(up, float)
            V, F, _ = figure.flame(0.0, i + 7, 2.2)
            g.add("glow", V, F, fr=G.Fr(G.basis(up, world.X if abs(up[0]) < 0.9 else world.Y), p), flat=False)
        for j, (p, d, across, L, tier) in enumerate(self.ex["banners"]):
            s = np.linspace(0, 1, 12)
            path = p + np.outer(s * L, d) + np.outer(0.16 * s * np.sin(2 * np.pi * 0.3 * t + 3.0 * s + j), np.cross(d, across))
            V, F, uv = G.ribbon(path, 1.3, across, 3)
            g.add("cloth", V, F, flat=False, uv=uv)
        out = []
        for m in sorted(g.parts):
            V, F, _, T = g.merged(m)
            out.append(Mesh("res_" + m, V.astype(np.float32), F.astype(np.int32), m,
                            {"tone": T[:, 0].astype(np.float32),
                             "ident": ident_of(MATERIALS[m].get("rule", 0), g.merged_ids(m)[:, 0])}))
        return out, lights

    def meshes(self, t):
        return self.static + self.residents(t)[0]

    def lights(self, t):
        sun = Light("sun", rot=(np.radians(-13), np.radians(7), 0.0), color=(1.0, 0.66, 0.33), watts=30.0, radius=0.06,
                    shadow=True, haze=2.2)
        fill = Light("area", (5.0, -11.0, 12.0), (np.radians(52), 0.0, np.radians(12)), (0.5, 0.64, 1.0), 1700.0, 14.0,
                     shadow=False, haze=0.0)
        lamps = [Light("point", tuple(p), color=WARM, watts=wt * LAMP, radius=0.07, shadow=False, haze=0.25)
                 for p, _, wt, _ in self.ex["lamps"]]
        return [sun, fill] + lamps + self.residents(t)[1]

    def camera(self, t):
        pos, aim, roll, lens = shot.camera(t)
        return Camera.aim(pos, aim, roll, lens, SIZE)

    def seeds(self, t, cam, px_per_stroke):
        """Seeds of every mesh at t: the hall's banks on its fixed cut, the residents' on their moving vertices."""
        if not hasattr(self, "_banks"):
            mats = sorted(MATERIALS)
            self._banks = {m.name: SeedBank(m.V, m.F, mats.index(m.material), m.attrs["ident"],
                                            DIRECTION.get(m.material, "course"), RHO0, zlib.crc32(m.name.encode()), OCTAVES)
                           for m in self.meshes(0.0) if len(m.F)}
        return concat([self._banks[m.name].place(m.V, cam, px_per_stroke) for m in self.meshes(t) if m.name in self._banks])

    def events(self):
        return shot.events()


def scene():
    return Well()
