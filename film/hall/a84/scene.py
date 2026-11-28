"""Design A, "Roots Took Hold", at frame 84 in light and air (T2055): one beam down the breach as the lit core, the
near masses left to the dark, a warm air that takes the far wall, and drawn lines only on the main turns of form.
T2058: the picture is the bearer before one great trunk that leaves the cut and comes back (cut clean, a drum of it
afloat, its shape still in the dust, its shadow whole); the beam falls on the two of them, the rest is left calm."""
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
import roots  # noqa: E402
import world  # noqa: E402
from kit import H, W, ashlar, at  # noqa: E402
import shot  # noqa: E402
import well  # noqa: E402
from atelier.scene import Light  # noqa: E402

E = lambda k, v: float(os.environ.get(k, v))  # noqa: E731  (look-dev knobs)
BEAM = np.array([E("BX", -0.02), E("BY", -0.4), -1.0])  # the way the breach's light travels
BREACH, BEAM_UP = np.array([2.0, 5.0, 21.0]), E("BEAM_UP", 80.0)  # the ceiling's hole; how far above it the light is
BEAM_COL, BEAM_W, BEAM_AIR = (1.0, 0.7, 0.42), E("BEAM", 1.5e6), E("BEAM_AIR", 0.0)
SHAFT_AT, SHAFT_R = np.array([E("TX", -1.65), E("TY", -2.6), E("TZ", 3.5)]), E("SHAFT_R", 3.0)  # the shaft of air the beam lights: down the breach onto trunk and bearer, m wide there
SHAFT_W, SHAFT_AIR, BEAM_R = E("SHAFT", 3e6), E("SHAFT_AIR", 5.0), E("BEAM_R", 3.5)
COOL = (0.34, 0.5, 1.0)
LAMP_AIR = E("LAMP_AIR", 0.25)
LAMP_W, LAMP_REACH, LAMP_OUT = E("LAMP", 4.0), 45.0, 0.3  # lamp gain over its listed watts; lamps past this from the camera cast no shadow
MARK_NEAR, MARK_FAR, MARK_FLOOR = 6.0, 15.0, 0.0  # m: a drawn line fades between these distances, down to the floor
TRUNKS = tuple(t for t in A.TRUNKS[1:] if t[:2] != (0.5, -1.5))  # the far ones; the first is the great one (GREAT)
GREAT, ARMS = (E("GX", -1.75), E("GY", -2.3), E("GR", 0.62)), 6  # the great trunk before the bearer: x, y, radius; arms to a far trunk
SMALL_REACH, MIN_LEN_PX = 8.0, 60.0  # small parts are drawn only this near; an edge shorter than this on the picture is not drawn


L_ROOT = roots.root
CAM = shot.camera(3.5)[0]
HAIR_REACH = 17.0  # hair roots are grown only this near the camera
roots.near = lambda p: np.linalg.norm(np.asarray(p) - CAM) < HAIR_REACH  # noqa: E731
FLOOR = np.array([[1.0, 0, 0], [0, 0, 1.0], [0, -1.0, 0]])  # a frame whose wall face is a floor: x, y down, z = the world's y
WS = (-60.0, 0.0, 1.6, 3.2, 4.8, 6.5, 60.0)  # the roots' keys along w; at w <= 0 they are design A's own
SLICE_W = os.environ.get("W")  # look-dev: this frame's view cut at another w
GAPS, SLIDE = ((15.9, 17.3), (18.4, 19.5)), 0.5  # m down the great trunk: where it is out of the cut at w 0; m they move per unit of w
CUT = np.array([E("CX", -0.15), E("CY", 0.5), 0.85])  # the cut tips this way: its under faces look at the eye and at his lamp
HEART, DOME = 8.0, E("DOME", 0.28)  # bare wood's tone over the bark's; m a cut end rounds out into its gap
GHOST, MIST, SHY = 0.95, E("MIST_R", 1.05), E("SHY", 0.3)  # the girth of what lies beside the cut: its shadow's caster, the dust in its shape; m the caster stops short of a cut face


def gone(P, c, gaps):
    """Which points of a tube's rings P (m, n, 3) about its line c lie in `gaps` (m along c, between planes across CUT);
    with them: where each point's plane meets the line (m), the line's way, its length so far."""
    t = np.gradient(c, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    s = np.append(0.0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1)))
    n = CUT / np.linalg.norm(CUT)
    a = s[:, None] + ((P - c[:, None]) @ n) / (t @ n)[:, None]
    return np.any([(a > a0) & (a < a1) for a0, a1 in gaps], axis=0), a, t, s


def cut(P, c, gaps, beside=False, shy=0.0):
    """A tube's rings cut at `gaps`: what is in the gaps closes onto the cut ends (`beside`: all but the gaps does, flat).
    The trunk's own ends are no saw's: each rounds off into the gap as a lumpy, pinched cap, the body thinning out of
    the slice the way a ball leaves a plane."""
    ends = np.array([e + d for g in gaps for e, d in zip(g, (shy, -shy))])
    out_of, a, t, s = gone(P, c, ends.reshape(-1, 2))
    if beside:
        out_of = ~out_of
    C = np.column_stack([np.interp(ends, s, c[:, j]) for j in range(3)])
    step = s[-1] / (len(s) - 1)  # m between rings
    out, idx = P.copy(), np.arange(len(c))
    for j in range(P.shape[1]):
        here = idx[~out_of[:, j]]
        if not len(here):
            out[:, j] = C[0]
            continue
        k = np.searchsorted(here, idx).clip(1, len(here) - 1)
        k = np.where(np.abs(here[k - 1] - idx) <= np.abs(here[k] - idx), here[k - 1], here[k])  # the nearest ring that stays
        e = np.abs(ends[None] - a[k, j][:, None]).argmin(1)
        rim = P[:, j] + t * (ends[e] - a[:, j])[:, None]
        far = np.abs(k - idx)
        if beside:
            f = np.where(far > 2, 0.0, np.where(far == 2, 0.93, 1.0))[:, None]  # the face's edge, a ring just inside it, its middle
            out[:, j] = np.where(out_of[:, j][:, None], C[e] + f * (rim - C[e]), P[:, j])
            continue
        ang = 2 * np.pi * j / P.shape[1]
        D = DOME * (1.0 + 0.22 * np.sin(3 * ang + 1.7 * e) + 0.1 * np.sin(5 * ang - e))  # the cap's depth, lumpy round it
        u = np.clip((far - 1) * step / D, 0.0, 1.0)
        z = D * (1.0 - (1.0 - u) ** 2)  # out into the gap, a pinch at the rim, then round to its tip
        f = (np.sqrt(np.clip(1.0 - u ** 2, 0.0, 1.0)) * (1.0 - 0.12 * np.exp(-((u - 0.25) / 0.12) ** 2)))[:, None]
        way = np.sign(a[:, j] - ends[e])[:, None]
        out[:, j] = np.where(out_of[:, j][:, None], C[e] + t * (way * z[:, None]) + f * (rim - C[e]), P[:, j])
    return out

class Limbs:
    """The root system as a 4D body: every limb's reach and girth at each key of WS, so the moving cut makes limbs
    thin, thicken, withdraw to where they forked and grow out again. Filled while the design is built."""

    def __init__(self):
        self.recs, self.stack, self.great = [], [], False

    def root(self, g, *a, **k):
        self.stack.append(None)
        try:
            L_ROOT(g, *a, **k)
        finally:
            self.stack.pop()

    def added(self, V):
        """A root tube was added (world points: rings of n, then its two ends): keep its line and who bears it."""
        n = next(n for n in (3, 4, 5, 6, 7, 8, 9, 16, 24, 48) if (len(V) - 2) % n == 0 and np.allclose(V[:n].mean(0), V[-2], atol=1e-6))
        rec = dict(c=V[:-2].reshape(-1, n, 3).mean(1), n=n, parent=None, limb=bool(self.stack), at=0.0)
        rec["gaps"], self.great = (GAPS if self.great else None), False  # where its line is out of the cut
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
            if r["limb"] and rng.random() < 0.55:  # withdraws; some come back
                k = rng.integers(2, K - 1)
                reach[k:] = rng.uniform(0.0, 0.35)
                if rng.random() < 0.3:
                    reach[min(k + 2, K - 1):] = 1.0
            girth[-1], reach[-1] = girth[-2], reach[-2]
            r["reach"], r["girth"] = reach, girth

    def key(self, V, w, beside=0.0):
        """The roots' points at key w; with `beside`, what lies beside the cut there at that girth (only the cut roots)."""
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
            if beside and r["gaps"] is None:
                continue
            rings = V[o:o + m * n].reshape(m, n, 3) - c[:, None]
            if r["gaps"] is None:
                out[o:o + m * n] = (line[:, None] + rings * (r["girth"][k] * (s <= reach))[:, None, None]).reshape(-1, 3)
            else:
                gaps = np.asarray(r["gaps"]) + SLIDE * np.clip(w, 0.0, WS[-2])
                out[o:o + m * n] = cut(line[:, None] + rings * (beside or 1.0), line, gaps, bool(beside), SHY * (beside == GHOST)).reshape(-1, 3)
            out[o + m * n], out[o + m * n + 1] = line[0], line[-1]
            o += m * n + 2
        return out


LIMBS = Limbs()
BESIDE = dict(ghost=GHOST, **({"mist": MIST} if E("MIST", 4.0) else {}))  # light and air see a thick cut: a root beside ours shades and hazes it


def life(g, rng, flights):
    """The great trunk before the bearer, the far trunks and their arms, roots along the flights and off them; rats."""
    rng = np.random.default_rng(41)
    t = np.linspace(0, 1, 420)
    x, y, r = GREAT
    path = np.column_stack([x + 0.5 * np.sin(2.2 * t + 0.4) - 0.25, y + 0.4 * np.sin(1.7 * t + 2.0) - 0.3, 20.5 - 37 * t])
    LIMBS.great = True
    roots.add(g, G.Fr(), rng, path, r * (1 - 0.35 * t), rng.choice(420, 16, replace=False), tone=1.7, n=48, fine=3.4)
    for i in (40, 70, 95, 120, 300, 330, 370):  # its arms: over the picture and under the landing, none by the cuts
        L.root(g, G.Fr(), rng, path[i], [*rng.normal(0, 1, 2), -0.3], rng.uniform(4, 9), 0.4 * r, kids=2, wild=0.35, grip=0.1)
    for x, y, r in TRUNKS:
        t = np.linspace(0, 1, 60)
        ph = rng.uniform(0, 6, 2)
        path = np.column_stack([x + 0.9 * np.sin(5 * t + ph[0]) + 0.3 * np.sin(17 * t), y + 0.9 * np.sin(4 * t + ph[1]) + 0.3 * np.cos(13 * t), 20.5 - 37 * t])
        g.add("root", *G.tube3(path, r * (1 - 0.6 * t), 8), flat=False, tone=rng.uniform(1.3, 2.0))
        for i in rng.choice(np.arange(3, 56), ARMS, replace=False):  # arms: out and down
            L.root(g, G.Fr(), rng, path[i], [*rng.normal(0, 1, 2), -0.3], rng.uniform(4, 11), 0.55 * r * (1 - 0.6 * t[i]), kids=2, wild=0.35, grip=0.1)
    for i in flights:  # along the flights' cheeks, and hanging off them
        st = world.STAIRS[i]
        k = st.rise / st.run
        for x in (-0.45, st.width + 0.45):
            if rng.random() < 0.75:
                y = np.linspace(-2.5, st.run + 2.5, 30)
                z = np.clip(y, 0, st.run) * k + 0.15 + 0.12 * np.sin(2.1 * y + rng.uniform(0, 6))
                g.add("root", *G.tube3(np.column_stack([x + 0.12 * np.sin(1.3 * y + rng.uniform(0, 6)), y, z]), rng.uniform(0.08, 0.16), 6), fr=st.fr, flat=False,
                      tone=rng.uniform(1.3, 2.2))
            for y in rng.uniform(0, st.run, rng.integers(4, 12)):
                L.root(g, st.fr, rng, [x, y, y * k - 0.5], [0, 0, -1], rng.uniform(0.8, 4.5), rng.uniform(0.025, 0.06), kids=1, wild=0.15, grip=0.5)
    L.rats(g, G.Fr(), rng, -8.6, -0.8, -3.75, -0.02, 3, 0.8)
    rng = np.random.default_rng(21)
    for i in flights:  # hair under the flights' cheeks
        st = world.STAIRS[i]
        if np.linalg.norm(st.fr([st.width / 2, st.run / 2, st.rise / 2]) - CAM) < HAIR_REACH + 4:
            for x in (-0.45, st.width + 0.45):
                for y0 in np.arange(0.0, st.run - 1.0, 2.2):
                    y = y0 + rng.uniform(0, 1.2)
                    f = G.Fr(st.fr.R @ G.rotz(np.pi / 2), st.fr([x, y, y * st.rise / st.run - 0.55]))
                    roots.curtain(g, f, rng, 0.0, rng.uniform(0.6, 1.8), 0.0, 0.0, rng.uniform(0.8, 2.6), pull=f.R.T @ np.array([0, 0, -1.0]))


def grown(g, fr, rng):
    """What the tree did to a bay: roots down its face from where they broke in, out of its arch, hair, a roost, fallen stone."""
    rng = np.random.default_rng(rng.integers(1 << 62))
    close = roots.near(fr([W / 2, 0, H / 2]))
    for _ in range(rng.integers(1, 4)):  # down the face from the cornice
        x = rng.uniform(0.3, W - 0.3)
        L.root(g, fr, rng, [x, -0.6, H - 0.05], [rng.normal(0, 0.3), 0, -1], rng.uniform(3, 9), rng.uniform(0.07, 0.2), face=-0.02, wild=0.55)
    for _ in range(rng.integers(0, 3)):  # out of a joint of the wall: the stones about it shoved out, the root fanning over the face
        x, z = rng.uniform(0.4, W - 0.4), rng.uniform(3.4, 5.6)
        roots.pry(g, fr, rng, x, z, 0.0, rng.integers(3, 7))
        for _ in range(rng.integers(2, 5)):
            L.root(g, fr, rng, [x + rng.normal(0, 0.2), -0.1, z], [rng.normal(0, 0.8), 0, -0.6], rng.uniform(1.5, 4.5), rng.uniform(0.04, 0.11), face=-0.02, wild=0.5,
                   grip=0.12)
    if rng.random() < 0.5:  # out of the aisle, over the sill, down into the void
        x = rng.uniform(1.4, W - 1.4)
        L.root(g, fr, rng, [x, A.BACK - 0.1, rng.uniform(0.6, 3.0)], [0, -1, -0.1], rng.uniform(5, 9), rng.uniform(0.12, 0.26), wild=0.4, grip=0.16)
    if rng.random() < 0.3:  # round the pier
        t = np.linspace(0, 1, 26)
        a = 2.5 * np.pi * t + rng.uniform(0, 6)
        g.add("root", *G.tube3(np.column_stack([0.74 * np.cos(a), 0.45 + 0.74 * np.sin(a), 5.6 - 5.2 * t]), 0.13 * (1 - 0.5 * t), 6), fr=fr, flat=False,
              tone=rng.uniform(1.3, 2.2))
    if close:
        roots.curtain(g, fr, rng, 0.2, W - 0.2, -0.58, H - 0.12, 3.2)
        if rng.random() < 0.6:
            roots.curtain(g, fr, rng, 1.6, W - 1.6, 0.1, 4.9, 2.2)
    else:
        L.veil(g, fr, rng, 0.2, W - 0.2, -0.58, H - 0.12, rng.integers(3, 12), 3.2)
    if rng.random() < 0.4:
        L.roost(g, at(fr, [A.CX + rng.normal(0, 0.4), 0.45, 5.0]), rng, rng.integers(6, 22), 0.6)
    if rng.random() < 0.35:
        L.rubble(g, fr, rng, [rng.uniform(1.5, W - 1.5), rng.uniform(0.2, 2.4), 0.05], rng.integers(3, 9))
    if rng.random() < 0.3:
        L.rats(g, fr, rng, 0.4, W - 0.4, -0.44, 1.02, rng.integers(1, 4))


A_LANDING = A.landing


def wind(g, rng, c, r0, z0, z1, turns, r):
    """A root winding up round a post at c from z0 to z1, with shoots that clasp it."""
    t = np.linspace(0, 1, 48)
    a = 2 * np.pi * turns * t + rng.uniform(0, 6)
    k = r0 + 0.5 * r + 0.25 * np.clip(0.25 - t, 0, 1)  # out of the void wide of the post, then tight on it
    path = np.column_stack([c[0] + k * np.cos(a), c[1] + k * np.sin(a), z0 + (z1 - z0) * t])
    rad = r * (1 - 0.5 * t) * np.clip((1 - t) / 0.12, 0, 1) ** 0.8 + 0.004
    roots.add(g, G.Fr(), rng, path, rad, (9, 22, 34))
    for i in rng.choice(np.arange(8, 44), 7, replace=False):
        d = np.array([-np.sin(a[i]), np.cos(a[i]), rng.normal(0, 0.5)]) * rng.choice([-1, 1])
        L.root(g, G.Fr(), rng, path[i], d, rng.uniform(0.5, 1.4), 0.45 * rad[i], pull=np.array([c[0] - path[i][0], c[1] - path[i][1], -0.3]) / r0, kids=1,
               wild=0.3, grip=0.5)


def landing(g, rng):
    """The bearer's landing, paved, and what the tree did to it: roots over the flags, up the posts, the flags lifted."""
    A_LANDING(g, rng)
    rng = np.random.default_rng(31)
    f = G.Fr(FLOOR, [0, 0, 0])
    A.ashlar(g, f, -8.98, -0.42, -12.48, -3.42, 0.02, 0.3, rng, ch=0.95, bl=1.5, proud=0.02, gone=0.0, tone=(0.6, 1.4), mat="step")
    for x, z, d, Lm, r in ((-0.9, -3.5, (-0.5, 0, -1), 6.0, 0.15), (-4.6, -3.5, (0.6, 0, -1), 4.5, 0.11), (-0.5, -5.6, (-1, 0, -0.2), 4.0, 0.09),
                           (-6.5, -3.5, (0.2, 0, -1), 5.0, 0.12), (-2.2, -3.5, (0.1, 0, -1), 3.0, 0.08)):
        roots.pry(g, f, rng, x, z, 0.02, 3, 0.4, (1.3, 0.14, 0.9))  # flags lifted
        L.root(g, f, rng, [x, 0, z], d, Lm, r, pull=np.zeros(3), kids=2, face=-0.01, wild=0.55, grip=0.0)
    wind(g, rng, (-0.55, -3.55), 0.2, -1.6, 1.15, 1.6, 0.075)
    wind(g, rng, (-8.85, -3.55), 0.2, -1.6, 1.0, 1.3, 0.06)
    wind(g, rng, (-0.3, -7.02), 0.2, -1.4, 1.1, 1.4, 0.1)


STONE = [  # what time left on the stone: an ochre drift, stains run down, damp with moss in it, lime, a mottle
    {"color": (0.17, 0.135, 0.09), "scale": 0.13, "lo": 0.42, "hi": 0.62, "amount": 0.6},
    {"color": (0.016, 0.018, 0.024), "scale": (1.7, 1.7, 0.13), "lo": 0.44, "hi": 0.6, "amount": 0.85, "detail": 4.0},
    {"color": (0.025, 0.05, 0.03), "scale": 0.45, "lo": 0.52, "hi": 0.66, "amount": 0.8, "detail": 5.0, "rough": 0.3},
    {"color": (0.36, 0.35, 0.3), "scale": (2.6, 2.6, 0.22), "lo": 0.6, "hi": 0.72, "amount": 0.55},
    {"color": (0.24, 0.24, 0.25), "scale": 7.0, "lo": 0.45, "hi": 0.75, "amount": 0.35, "detail": 2.0},
    {"color": (0.2, 0.22, 0.19), "scale": 1.6, "lo": 0.55, "hi": 0.62, "amount": 0.6, "detail": 6.0, "grain": 0.7},  # lichen
]
BARK = [  # pale dry bark, wet dark, moss where it lies level
    {"color": (0.13, 0.095, 0.06), "scale": (2.5, 2.5, 0.7), "lo": 0.5, "hi": 0.7, "amount": 0.7},
    {"color": (0.012, 0.009, 0.008), "scale": 1.3, "lo": 0.55, "hi": 0.72, "amount": 0.8, "rough": 0.35},
    {"color": (0.03, 0.045, 0.02), "scale": 2.0, "lo": 0.45, "hi": 0.65, "amount": 0.6, "up": (0.2, 0.8)},
]


THROW_AT = np.array([E("WX", -1.65), E("WY", -2.6), E("WZ", 3.9)])  # the wall light aims here, between the cuts
WALL_FROM = np.array([E("LX", 3.85), E("LY", -7.05), E("LZ", 4.0)])  # the far stone's light: from the near right, level with the cuts
RIM_FROM, RIM_AT = np.array([E("RX", -1.0), E("RY", 0.5), E("RZ", 6.0)]), np.array([-2.2, -4.7, 1.3])
UP_FROM, UP_AT = np.array([-0.5, -8.5, 0.5]), np.array([-2.0, -2.6, 3.4])  # the lit landing's light thrown up at the cut's under faces


def aim(p, q):
    """Euler XYZ of a light at p whose -z looks at q."""
    z = (p - q) / np.linalg.norm(p - q)
    x = np.cross([0, 0, 1.0], z)
    x /= np.linalg.norm(x)
    R = np.column_stack([x, np.cross(z, x), z])
    return (np.arctan2(R[2, 1], R[2, 2]), -np.arcsin(R[2, 0]), np.arctan2(R[1, 0], R[0, 0]))


class Air(stage.Show):
    """The frame's light and air."""
    world = {"color": (0.035, 0.065, 0.14), "strength": E("AMB", 2.4), "haze": E("HAZE", 0.03), "anisotropy": E("ANISO", 0.55),
             "haze_color": (0.9, 0.92, 0.95), "air": (0.62, 0.45, 0.24), "air_strength": E("AIR", 0.0)}

    materials = dict(well.MATERIALS, ghost={"color": (0, 0, 0), "unseen": True}, mist={"color": (0.95, 0.84, 0.66), "haze": E("MIST", 4.0), "anisotropy": 0.3, "emission": E("DUST", 1.0)}, root={"color": (0.042, 0.03, 0.021), "layers": BARK},
                     stone=dict(well.MATERIALS["stone"], layers=STONE), step=dict(well.MATERIALS["step"], layers=STONE))

    def lights(self, t):
        cam = self.camera(t).pos
        src = BREACH - BEAM / np.linalg.norm(BEAM) * BEAM_UP  # a lamp far above the breach: a sun dies in the world's haze
        beam = Light("spot", tuple(src), aim(src, SHAFT_AT), BEAM_COL, BEAM_W, 0.15, shadow=True, haze=BEAM_AIR,  # the middle of the hall, not the near stair
                     cone=2 * np.arctan(BEAM_R / np.linalg.norm(SHAFT_AT - src)), blend=0.7)
        way = (SHAFT_AT - BREACH) / np.linalg.norm(SHAFT_AT - BREACH)
        top = BREACH - way * BEAM_UP  # the air glows only in the shaft, not all over the hall
        shaft = Light("spot", tuple(top), aim(top, SHAFT_AT), BEAM_COL, SHAFT_W, 0.15, shadow=bool(E("SHAFT_SHADOW", 1)), haze=SHAFT_AIR,
                      cone=2 * np.arctan(SHAFT_R / np.linalg.norm(SHAFT_AT - top)), blend=E("SHAFT_BLEND", 0.6))
        fill = Light("area", (6.0, -13.0, 9.0), (np.radians(58), 0.0, np.radians(16)), COOL, E("FILL", 180.0), 14.0, shadow=False, haze=0.0)
        # the darks' own light, none of it in the air: the sky's cool down the shaft, the same from the left onto the near
        # arcade, and the lit wall's warm thrown back at the roots
        sky = Light("area", (1.0, 2.0, 20.0), (0.0, 0.0, 0.0), COOL, E("SKY", 1500.0), 18.0, shadow=True, haze=0.0)
        side = Light("spot", (4.0, -9.0, 7.5), (np.radians(72), 0.0, np.radians(80)), COOL, E("SIDE", 600.0), 0.5, shadow=True, haze=0.0,
                     cone=np.radians(95), blend=0.8)
        back = Light("area", (1.0, 11.5, 4.0), (np.radians(-90), 0.0, 0.0), BEAM_COL, E("BACK", 300.0), 16.0, shadow=True, haze=0.0)
        floor = Light("spot", UP_FROM, aim(UP_FROM, UP_AT), BEAM_COL, E("FLOOR", 7000.0), 0.3, shadow=True, haze=E("FLOOR_AIR", 0.0), cone=np.radians(30), blend=0.5)
        out = [beam, fill] + [x for x in (shaft, sky, side, back, floor) if x.watts]
        for p, up, wt, _ in self.ex["lamps"]:
            p = np.asarray(p, float)
            if np.linalg.norm(p - cam) < LAMP_REACH:  # under its cage (inside it the flame's own shape would shade it), and a little from the flame itself
                out.append(Light("point", tuple(p - LAMP_OUT * np.asarray(up, float)), color=well.WARM, watts=wt * LAMP_W, radius=0.05, shadow=True, haze=LAMP_AIR))
                wt = 0.2 * wt
            out.append(Light("point", tuple(p), color=well.WARM, watts=wt * LAMP_W, radius=0.07, shadow=False, haze=LAMP_AIR))
        own = self.residents(t)[1]
        fwd = shot.hero(t)["fwd"]  # the bearer's lamp: beside its flame, so the flame does not shade it
        lamp = np.asarray(own[0].pos) + 0.1 * fwd
        wall = Light("spot", tuple(WALL_FROM), aim(WALL_FROM, THROW_AT), BEAM_COL, E("WALL", 35000.0), E("WALL_R", 0.15), shadow=True, haze=0.0,
                     cone=np.radians(E("WALL_CONE", 40.0)), blend=0.8, only=("stone",))  # the trunk's whole shadow on the left wall, the cut parts' too
        rim = Light("spot", tuple(RIM_FROM), aim(RIM_FROM, RIM_AT), BEAM_COL, E("RIM", 25000.0), 0.1, shadow=False, haze=0.0,
                    cone=np.radians(20.0), blend=0.5, only=("cloak",))  # the bearer's edge, the beam's light behind him
        return out + [x for x in (wall, rim) if x.watts] + [replace(own[0], pos=tuple(lamp), watts=E("OWN", 500.0), radius=0.02, haze=0.5)] + own[1:]


class Frame(stage.Hall):
    def __init__(self):
        small, course = [], []

        def tagged(fn, into):
            def f(g, *a, **k):
                if into is course:
                    k.setdefault("tone", (0.6, 1.4))  # stone by stone
                n0 = well.Tagged.count
                fn(g, *a, **k)
                into.append((n0 + 1, well.Tagged.count + 1))
                for ids in g.ids.values():  # one painted thing: its stones are tone, not parts with an outline each
                    for i in ids:
                        i[(i > n0) & (i <= well.Tagged.count)] = n0 + 1
            return f
        add, body = well.Tagged.add, well.Tagged.body

        def add_root(g, mat, *a, **k):
            if mat == "root" and not roots.own:  # a plain tube: made again as a root's
                V = np.asarray(a[0], float)
                n = next(n for n in (4, 5, 6, 7, 8) if (len(V) - 2) % n == 0 and np.allclose(V[:n].mean(0), V[-2], atol=1e-6))
                a = roots.regrow(V, n, np.random.default_rng(len(LIMBS.recs))) + a[2:]
            add(g, mat, *a, **k)
            if mat == "root":
                LIMBS.added(g.parts[mat][-1][0])
                if LIMBS.recs[-1]["gaps"] is not None:
                    V, F, uv, tone = g.parts[mat][-1]
                    n = LIMBS.recs[-1]["n"]
                    P = V[:-2].reshape(-1, n, 3)
                    pale = np.append(np.where(gone(P, P.mean(1), GAPS)[0], HEART, tone[:-2, 0].reshape(-1, n)).ravel(), tone[-2:, 0])
                    g.parts[mat][-1] = (V, F, uv, pale[:, None])  # the cut faces are bare wood
                    for other in BESIDE:
                        add(g, other, *a, **dict(k, tone=1.0))

        def body_4d(g, mat, ws=(-60.0, 60.0), key=None):
            if mat in BESIDE:
                return body(g, mat, WS, lambda V, w: LIMBS.key(V, w, BESIDE[mat]))
            if mat != "root":
                return body(g, mat, ws, key)
            LIMBS.plan()
            return body(g, mat, WS, LIMBS.key)
        well.Tagged.add, well.Tagged.body, L.root = add_root, body_4d, LIMBS.root
        keep = A.ashlar, A.stones, A.parapet, A.girder, A.life, A.grown, A.landing
        A.life, A.grown, A.landing = life, grown, landing
        A.ashlar, A.stones, A.parapet, A.girder = tagged(A.ashlar, course), tagged(A.stones, course), tagged(A.parapet, small), tagged(A.girder, small)
        try:
            super().__init__("a")
        finally:
            A.ashlar, A.stones, A.parapet, A.girder, A.life, A.grown, A.landing = keep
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
        root = s.material == sorted(self.materials).index("root")  # a root is round: no drawn edge, its hair is paint
        op = np.where(mark, fade * long * (kind < 2) * ((kind == 0) | (z < SMALL_REACH)) * ~root, 1.0)
        s.opacity = (s.opacity * op).astype(np.float32)
        return s


def scene():
    return Frame()
