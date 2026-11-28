"""Design A, "Roots Took Hold", at frame 84 in light and air (T2055): one beam down the breach as the lit core, the
near masses left to the dark, a warm air that takes the far wall, and drawn lines only on the main turns of form."""
import os
import sys
from dataclasses import replace

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import stage  # noqa: E402  (first: it puts the film on the path)
import geo as G  # noqa: E402
import a as A  # noqa: E402
import life as L  # noqa: E402
import shot  # noqa: E402
import well  # noqa: E402
from atelier.scene import Light  # noqa: E402

E = lambda k, v: float(os.environ.get(k, v))  # noqa: E731  (look-dev knobs)
BEAM = np.array([E("BX", -0.25), E("BY", 0.15), -1.0])  # the way the breach's light travels
BREACH, BEAM_UP = np.array([2.0, 5.0, 21.0]), E("BEAM_UP", 80.0)  # the ceiling's hole; how far above it the light is
BEAM_COL, BEAM_W, BEAM_AIR = (1.0, 0.64, 0.3), E("BEAM", 1.5e6), E("BEAM_AIR", 20.0)
COOL = (0.34, 0.5, 1.0)
LAMP_AIR = E("LAMP_AIR", 0.25)
LAMP_W, LAMP_REACH, LAMP_OUT = E("LAMP", 4.0), 45.0, 0.3  # lamp gain over its listed watts; lamps past this from the camera cast no shadow
MARK_NEAR, MARK_FAR, MARK_FLOOR = 6.0, 14.0, 0.0  # m: a drawn line fades between these distances, down to the floor
TRUNKS = tuple((3.6, -3.0, r) if (x, y) == (0.5, -1.5) else (x, y, r) for x, y, r in A.TRUNKS)  # the near one off the middle
SMALL_REACH, MIN_LEN_PX = 8.0, 60.0  # small parts are drawn only this near; an edge shorter than this on the picture is not drawn


A_LIFE, L_ROOT = A.life, L.root
WS = (-60.0, 0.0, 1.6, 3.2, 4.8, 6.5, 60.0)  # the roots' keys along w; at w <= 0 they are design A's own
SLICE_W = os.environ.get("W")  # look-dev: this frame's view cut at another w
BORN = 60  # limbs that are not there at w 0 and grow in further along


class Limbs:
    """The root system as a 4D body: every limb's reach and girth at each key of WS, so the moving cut makes limbs
    thin, thicken, withdraw to where they forked and grow out again. Filled while the design is built."""

    def __init__(self):
        self.recs, self.stack, self.born = [], [], False

    def root(self, g, *a, **k):
        self.stack.append(None)
        try:
            L_ROOT(g, *a, **k)
        finally:
            self.stack.pop()

    def added(self, V):
        """A root tube was added (world points: rings of n, then its two ends): keep its line and who bears it."""
        n = next(n for n in (4, 5, 6, 7, 8) if (len(V) - 2) % n == 0 and np.allclose(V[:n].mean(0), V[-2], atol=1e-6))
        rec = dict(c=V[:-2].reshape(-1, n, 3).mean(1), n=n, parent=None, limb=bool(self.stack), born=self.born, at=0.0)
        if self.stack:
            up = [r for r in self.stack[:-1] if r is not None]
            if up:
                rec["parent"] = up[-1]
                c = up[-1]["c"]
                rec["at"] = float(np.linalg.norm(c - rec["c"][0], axis=1).argmin()) / (len(c) - 1)
            self.stack[-1] = rec
        self.recs.append(rec)

    def plan(self):
        """Each limb's reach (0..1 of its length) and girth at the keys of WS, from its number; all whole at w <= 0."""
        K = len(WS)
        for i, r in enumerate(self.recs):
            rng = np.random.default_rng(1000 + i)
            reach, girth = np.ones(K), np.ones(K)
            girth[2:-1] = rng.uniform(0.65, 1.45, K - 3)
            if r["born"]:
                k = rng.integers(2, K - 2)
                reach[:k] = 0.0
            elif r["limb"] and rng.random() < 0.55:  # withdraws; some come back
                k = rng.integers(2, K - 1)
                reach[k:] = rng.uniform(0.0, 0.35)
                if rng.random() < 0.3:
                    reach[min(k + 2, K - 1):] = 1.0
            girth[-1], reach[-1] = girth[-2], reach[-2]
            r["reach"], r["girth"] = reach, girth

    def key(self, V, w):
        """The roots' points at key w."""
        k, out, o = WS.index(w), V.copy(), 0
        for r in self.recs:
            c, n = r["c"], r["n"]
            m = len(c)
            p = r["parent"]
            gate = 1.0 if p is None else float(np.clip((p["_reach"] - r["at"]) * (len(p["c"]) - 1), 0.0, 1.0))
            reach = r["_reach"] = r["reach"][k] * gate
            at = lambda cl, s: np.column_stack([np.interp(s * (len(cl) - 1), np.arange(len(cl)), cl[:, j]) for j in range(3)])  # noqa: E731
            r["_move"] = 0.0 if p is None else p["_move"] + at(p["c"], np.array([min(r["at"], p["_reach"])]))[0] - at(p["c"], np.array([r["at"]]))[0]
            s = np.arange(m) / (m - 1)
            line = at(c, np.minimum(s, reach)) + r["_move"]
            rings = V[o:o + m * n].reshape(m, n, 3) - c[:, None]
            out[o:o + m * n] = (line[:, None] + rings * (r["girth"][k] * (s <= reach))[:, None, None]).reshape(-1, 3)
            out[o + m * n], out[o + m * n + 1] = line[0], line[-1]
            o += m * n + 2
        return out


LIMBS = Limbs()


def life(g, rng, flights):
    """Design A's life, and bats rising through the beam to the breach: dark against the lit air."""
    A_LIFE(g, rng, flights)
    t = np.linspace(0, 1, 30)
    a = 5.0 * t + 1.0
    path = np.column_stack([-1.0 + 3.0 * t + (3.2 - 1.5 * t) * np.cos(a), 5.5 + (3.2 - 1.5 * t) * np.sin(a), -3.0 + 23.0 * t])
    L.swarm(g, np.random.default_rng(5), path, 30, 0.6, 1.1)
    rng, LIMBS.born = np.random.default_rng(7), True
    trunks = [r for r in LIMBS.recs if not r["limb"] and len(r["c"]) == 60]
    for _ in range(BORN):  # limbs of further along w: out of the trunks, toward the walls and down
        c = trunks[rng.integers(len(trunks))]["c"]
        i = rng.integers(8, 50)
        L.root(g, G.Fr(), rng, c[i], [*rng.normal(0, 1, 2), -0.3], rng.uniform(5, 12), rng.uniform(0.12, 0.26), kids=2, wild=0.35, grip=0.1)
    LIMBS.born = False


class Air(stage.Show):
    """The frame's light and air."""
    world = {"color": (0.035, 0.065, 0.14), "strength": E("AMB", 1.1), "haze": E("HAZE", 0.022), "anisotropy": E("ANISO", 0.55),
             "haze_color": (0.9, 0.92, 0.95), "air": (0.62, 0.45, 0.24), "air_strength": E("AIR", 0.0)}

    materials = dict(well.MATERIALS, root={"color": (0.042, 0.03, 0.021)})

    def lights(self, t):
        cam = self.camera(t).pos
        src = BREACH - BEAM / np.linalg.norm(BEAM) * BEAM_UP  # a lamp far above the breach: a sun dies in the world's haze
        beam = Light("point", tuple(src), color=BEAM_COL, watts=BEAM_W, radius=0.15, shadow=True, haze=BEAM_AIR)
        fill = Light("area", (6.0, -13.0, 9.0), (np.radians(58), 0.0, np.radians(16)), COOL, E("FILL", 330.0), 14.0, shadow=False, haze=0.0)
        out = [beam, fill]
        for p, up, wt, _ in self.ex["lamps"]:
            p = np.asarray(p, float)
            if np.linalg.norm(p - cam) < LAMP_REACH:  # under its cage (inside it the flame's own shape would shade it), and a little from the flame itself
                out.append(Light("point", tuple(p - LAMP_OUT * np.asarray(up, float)), color=well.WARM, watts=wt * LAMP_W, radius=0.05, shadow=True, haze=LAMP_AIR))
                wt = 0.2 * wt
            out.append(Light("point", tuple(p), color=well.WARM, watts=wt * LAMP_W, radius=0.07, shadow=False, haze=LAMP_AIR))
        own = self.residents(t)[1]
        fwd = shot.hero(t)["fwd"]  # the bearer's lamp: beside its flame, so the flame does not shade it
        return out + [replace(own[0], pos=tuple(np.asarray(own[0].pos) + 0.1 * fwd), watts=E("OWN", 130.0), radius=0.02, haze=0.5)] + own[1:]


class Frame(stage.Hall):
    def __init__(self):
        small, course = [], []

        def tagged(fn, into):
            def f(g, *a, **k):
                n0 = well.Tagged.count
                fn(g, *a, **k)
                into.append((n0 + 1, well.Tagged.count + 1))
                for ids in g.ids.values():  # one painted thing: its stones are tone, not parts with an outline each
                    for i in ids:
                        i[(i > n0) & (i <= well.Tagged.count)] = n0 + 1
            return f
        add, body = well.Tagged.add, well.Tagged.body

        def add_root(g, mat, *a, **k):
            add(g, mat, *a, **k)
            if mat == "root":
                LIMBS.added(g.parts[mat][-1][0])

        def body_4d(g, mat, ws=(-60.0, 60.0), key=None):
            if mat != "root":
                return body(g, mat, ws, key)
            LIMBS.plan()
            return body(g, mat, WS, LIMBS.key)
        well.Tagged.add, well.Tagged.body, L.root = add_root, body_4d, LIMBS.root
        keep = A.ashlar, A.stones, A.parapet, A.girder, A.TRUNKS, A.life
        A.TRUNKS, A.life = TRUNKS, life
        A.ashlar, A.stones, A.parapet, A.girder = tagged(A.ashlar, course), tagged(A.stones, course), tagged(A.parapet, small), tagged(A.girder, small)
        try:
            super().__init__("a")
        finally:
            A.ashlar, A.stones, A.parapet, A.girder, A.TRUNKS, A.life = keep
            well.Tagged.add, well.Tagged.body, L.root = add, body, L_ROOT
        if SLICE_W:
            self.slice_at = lambda t: well.S.Slice(float(SLICE_W))
        self.kind = np.zeros(max(self.parts, well.RES_BASE) + (1 << 12), np.uint8)  # per part: 0 plain, 1 small, 2 a course stone
        for k, spans in ((1, small), (2, course)):
            for i, j in spans:
                self.kind[i:j] = k
        self.residents = Air(self.residents.ex)
        self.world, self.materials = Air.world, Air.materials

    def seeds(self, t, cam, px_per_stroke):
        """The seeds, with the drawn lines a painter would leave out taken away: course joints, short edges, small parts
        far off; the rest thin out with distance."""
        s = super().seeds(t, cam, px_per_stroke)
        mark = s.kind > 0
        z = np.maximum(np.linalg.norm(s.P - cam.pos, axis=1), 0.1)
        kind = self.kind[np.minimum(s.ident & 0xFFFFF, len(self.kind) - 1)]
        f = cam.lens_mm / cam.sensor_mm * cam.size[0]
        long = f * s.length_m / z > MIN_LEN_PX * cam.size[0] / 1920.0
        fade = np.clip((MARK_FAR - z) / (MARK_FAR - MARK_NEAR), MARK_FLOOR, 1.0)
        op = np.where(mark, fade * long * (kind < 2) * ((kind == 0) | (z < SMALL_REACH)), 1.0)
        s.opacity = (s.opacity * op).astype(np.float32)
        return s


def scene():
    return Frame()
