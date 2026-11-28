"""The place: a hall of seven tiers with no one down, as 4D bodies (tiers turn with w, masses are pointed in w)."""
import numpy as np

import geo as G
import slicer as S

HALF, TIER, RATE = 13.0, 7.0, np.radians(3.0)
W_END = 6.5
TW = (-60.0, 0.0, 0.8, 1.6, 2.4, 3.2, 4.0, 4.8, 5.6, 6.5, 60.0)
Z, X, Y = np.array([0, 0, 1.0]), np.array([1.0, 0, 0]), np.array([0, 1.0, 0])


def twist(tier, w):
    """Angle of a tier's ring at w: the hall is wrung about its axis as the slice slides."""
    return tier * RATE * float(np.clip(w, 0.0, W_END))


def turn_key(tier):
    return lambda V, w: V @ G.rotz(twist(tier, w)).T


def statue(h=1.9):
    """A hooded stone figure, hands folded, on its own up (local z)."""
    robe = [(0.0, 0), (0.36, 0), (0.34, 0.1), (0.27, 0.6), (0.24, 1.0), (0.27, 1.3), (0.25, 1.42), (0.12, 1.52), (0.0, 1.52)]
    k = h / 1.9
    parts = [G.lathe(robe, 10, 0.72), G.ball([0, 0, 1.63], 0.15, 1, (1, 1.1, 1.15)), G.ball([0, -0.2, 1.12], 0.13, 1, (1.5, 0.8, 0.8))]
    V, F = G.join(*parts)
    return V * k, F


def lantern(g, fr, s=1.0, tone=1.0):
    """A caged lamp hanging below fr's origin; its flame stands along fr's up. Returns the flame's place."""
    g.add("iron", *G.lathe([(0.0, -0.02), (0.16, -0.1), (0.13, -0.14), (0.0, -0.14)], 6), fr=fr.turn(np.eye(3) * s), flat=True)
    for a in range(4):
        c, sn = np.cos(a * np.pi / 2 + np.pi / 4) * 0.12, np.sin(a * np.pi / 2 + np.pi / 4) * 0.12
        g.add("iron", *G.cbox([c, sn, -0.3], [0.025, 0.025, 0.34]), fr=fr.turn(np.eye(3) * s))
    g.add("iron", *G.cbox([0, 0, -0.48], [0.26, 0.26, 0.04]), fr=fr.turn(np.eye(3) * s))
    return fr([0, 0, -0.32 * s])


def bay(g, fr, rng, tier):
    """One bay of an arcade: pierced wall, archivolt, pilaster, corbel course, gallery, and what stands in it."""
    W, H, T = 6.5, TIER, 1.3
    pointed = 0.5 if rng.random() < 0.3 else 0.72
    x0, x1, spring = 1.5, 5.0, 3.0 + 0.4 * rng.random()
    g.add("stone", *G.arch_wall(W, H - 0.5, T, x0, x1, spring, 7, pointed), fr=fr, tone=0.9 + 0.2 * rng.random())
    c = G.arch_curve(x0 - 0.18, x1 + 0.18, spring, 9, pointed)
    g.add("stone", *G.band(np.vstack([[x0 - 0.18, 0], c, [x1 + 0.18, 0]]), 0.36, 0.22), fr=fr, tone=1.15)
    c2 = G.arch_curve(x0 + 0.2, x1 - 0.2, spring, 9, pointed)
    g.add("stone", *G.band(c2, 0.14, 0.11, 0.45), fr=fr, tone=0.8)
    col = [(0, 0), (0.46, 0), (0.46, 0.35), (0.36, 0.45), (0.3, 0.6), (0.3, H - 1.5), (0.36, H - 1.4), (0.3, H - 1.3),
           (0.44, H - 0.95), (0.5, H - 0.6), (0, H - 0.6)]
    g.add("stone", *G.lathe(col, 10), fr=fr.at([0, -0.25, 0]), flat=False, tone=1.1)
    # cornice and floor are pinwheels along the wall (no two bays or walls overlap); the cornice tops out 2 cm under
    # the next tier's floor (z0 + TIER): no two faces in one plane
    g.add("stone", *G.box([0.5, -0.5, H - 0.5], [W + 0.5, T, H - 0.02]), fr=fr, tone=1.05)
    for j in range(9):
        g.add("stone", *G.box([0.45 + j * 0.7, -0.34, H - 0.85], [0.45 + j * 0.7 + 0.3, 0.02, H - 0.48]), fr=fr, tone=0.85)
    g.add("dark", *G.box([0.02, T + 0.02, 0], [W - 0.02, T + 3.5, H - 0.52]), fr=fr)
    g.add("step", *G.box([0.4, -0.4, -0.45], [W + 0.4, T + 0.2, 0]), fr=fr, tone=0.9)
    what = rng.random()
    mid = (x0 + x1) / 2
    if what < 0.3:
        g.add("stone", *G.cbox([mid, 0.55, 0.3], [1.0, 1.0, 0.6]), fr=fr, tone=1.1)
        g.add("statue", *statue(2.0 + 0.5 * rng.random()), fr=fr.at([mid, 0.55, 0.6]).turn(G.rotz(np.pi + 0.5 * (rng.random() - 0.5))), flat=False)
    elif what < 0.55:  # tracery: mullion, two lights, an oculus
        g.add("stone", *G.cbox([mid, 0.45, spring / 2 + 0.39], [0.16, 0.2, spring + 0.82]), fr=fr, tone=1.1)
        for a, b in ((x0, mid), (mid, x1)):
            g.add("stone", *G.band(G.arch_curve(a + 0.08, b - 0.08, spring - 0.2, 6, 0.8), 0.13, 0.14, 0.52), fr=fr, tone=1.1)
        g.add("stone", *G.band(G.circle([mid, spring + 1.75], 0.5, 14), 0.13, 0.14, 0.52, closed=True), fr=fr, tone=1.1)
        g.add("stone", *G.box([x0, 0.38, 0], [x1, 0.52, 0.9]), fr=fr, tone=0.95)
    elif what < 0.7:  # a door of planks under the arch
        for j in range(6):
            g.add("wood", *G.box([x0 + j * 0.583 + 0.02, 0.5, 0], [x0 + (j + 1) * 0.583 - 0.02, 0.62, spring + 2.6]), fr=fr, tone=0.8 + 0.4 * rng.random())
        for zz in (0.7, 2.4, 3.9):
            g.add("iron", *G.box([x0, 0.44, zz], [x1, 0.5, zz + 0.16]), fr=fr)
    elif what < 0.8:  # lamplight from within
        g.add("glow", *G.cbox([mid, T + 2.6, 1.6], [2.2, 0.1, 2.6]), fr=fr, tone=0.16)
    elif what < 0.9:
        for j in range(5):  # rubble on the sill
            s = 0.25 + 0.4 * rng.random()
            g.add("stone", *G.cbox([0, 0, 0], [s, s * 0.8, s * 0.6]),
                  fr=fr.at([x0 + 0.4 + rng.random() * 2.6, rng.random() * 0.8, s * 0.25]).turn(G.rotz(rng.random() * 3) @ G.rotx(rng.random())), tone=0.8 + 0.4 * rng.random())


def ring(tier, rng):
    """One tier of the hall: four arcaded walls, floor course, gallery shell."""
    g = G.Geo()
    z0 = tier * TIER
    for k in range(4):
        R = G.rotz(k * np.pi / 2)
        for b in range(4):
            bay(g, G.Fr(R, R @ np.array([-HALF + b * 6.5, HALF, z0])), rng, tier)
        # shell and course as a pinwheel, the course inside the shell, odd shells 2 cm higher and 4 cm lower: no two faces
        # in one plane where the tiers turn
        g.add("stone", *G.box([-HALF - 4.8, HALF + 4.8, z0 - 0.5 + 0.02 * (k % 2)], [19, 19, z0 + TIER - 0.04 * (k % 2)]), fr=G.Fr(R),
              tone=0.5)
        g.add("stone", *G.box([-HALF + 0.6, HALF - 0.6, z0 - 0.55], [HALF + 4.8, HALF + 4.8, z0 - 0.1]), fr=G.Fr(R), tone=1.0)
        g.add("stone", *G.cbox([HALF + 0.65, HALF + 0.65, z0 + TIER / 2 - 0.3], [1.9, 1.9, TIER]), fr=G.Fr(R), tone=0.95)
    return g


def ceiling(rng):
    """The vault over the hall, broken open: the warm light comes through the breach."""
    g = G.Geo()
    z0, n = 3 * TIER + 0.02, 28  # 2 cm over the top tier's walls
    th = np.linspace(0, 2 * np.pi, n, endpoint=False)
    r = 5.0 + 2.2 * rng.random(n)
    c = np.array([2.0, 5.0])
    inner = c + np.column_stack([r * np.cos(th), r * np.sin(th)])
    outer = np.column_stack([np.cos(th), np.sin(th)]) / np.maximum(np.abs(np.cos(th)), np.abs(np.sin(th)))[:, None] * 19
    for i in range(n):
        j = (i + 1) % n
        a, b, d, e = inner[i], inner[j], outer[j], outer[i]
        V = np.array([[*a, z0], [*b, z0], [*d, z0], [*e, z0], [*a, z0 + 1.6], [*b, z0 + 1.6], [*d, z0 + 1.6], [*e, z0 + 1.6]])
        F = np.array([[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4]])
        g.add("stone", V, F, tone=0.9 + 0.2 * rng.random())
        if i % 3 == 0:  # pendants round the breach
            g.add("stone", *G.lathe([(0, -2.2), (0.18, -1.9), (0.42, -1.2), (0.3, -0.8), (0.5, -0.2), (0.6, 0), (0, 0)], 8),
                  fr=G.Fr(t=[*(a * 1.12 - c * 0.12), z0 + 0.02]), flat=False, tone=1.1)
    return g


class Stair:
    """A flight between two points for a given up, with a landing at each end."""

    def __init__(self, p0, p1, up, width=2.2, tier=0, wall=1.0):
        self.p0, self.p1, self.up, self.tier = np.asarray(p0, float), np.asarray(p1, float), np.asarray(up, float), tier
        d = self.p1 - self.p0
        self.rise = d @ self.up
        fwd = d - self.up * self.rise
        self.run = np.linalg.norm(fwd)
        self.n = max(int(round(self.rise / 0.2)), 2)
        self.R = G.basis(self.up, fwd)
        self.fr = G.Fr(self.R, self.p0 - self.R[:, 0] * width / 2)
        self.width, self.wall = width, wall

    def build(self, g, rng):
        g.add("step", *G.flight(self.n, self.run / self.n, self.rise / self.n, self.width, 0.55, self.wall), fr=self.fr,
              tone=0.95 + 0.15 * rng.random())
        w = self.width
        g.add("step", *G.box([-0.5, -3.0, -0.6], [w + 0.5, 0.02, 0]), fr=self.fr, tone=1.0)
        g.add("step", *G.box([-0.5, self.run + 0.03, self.rise - 0.6], [w + 0.5, self.run + 3.0, self.rise]), fr=self.fr, tone=1.0)
        g.add("stone", *G.box([-0.7, -3.2, -0.85], [w + 0.7, 0.0, -0.6]), fr=self.fr, tone=0.8)
        g.add("stone", *G.box([-0.7, self.run, self.rise - 0.85], [w + 0.7, self.run + 3.2, self.rise - 0.6]), fr=self.fr, tone=0.8)

    def at(self, s, side=0.5):
        """A standing frame s of the way up the flight (0 the low landing .. 1 the high one)."""
        L = self.run + 5.0
        y = -2.5 + s * L
        z = np.clip(y / self.run, 0, 1) * self.rise
        return G.Fr(self.R, self.fr([self.width * side, y, z]))

    def top(self, x=0.5, y=1.8):
        return G.Fr(self.R, self.fr([self.width * x, self.run + y, self.rise]))

    def low(self, x=0.5, y=-1.8):
        return G.Fr(self.R, self.fr([self.width * x, y, 0]))


WALL = HALF - 0.62  # wall flights' low landing: 2 cm proud of the floor course (HALF - 0.6)
STAIRS = [  # (low end, high end, up, tier): every way is up for someone
    Stair([6.5, -8.5, -4.6], [-0.2, -8.5, -0.02], Z, 2.6),  # its landing 2 cm under the hero's
    Stair([-10.5, 1.0, -5.5], [-2.0, 9.5, 3.4], Z, 2.4),
    Stair([10.0, -1.0, -9.0], [3.5, 8.5, -1.0], Z, 2.4),
    Stair([-3.0, 11.0, -9.0], [7.5, 11.0, -3.02], Z, 2.2),  # 2 cm off the landing of flight 13
    Stair([8.5, 2.0, 14.0], [0.5, 9.0, 6.5], -Z, 2.4),
    Stair([-9.5, -2.0, 12.5], [-3.5, 6.5, 6.0], -Z, 2.2),
    Stair([2.5, -4.5, 16.0], [9.5, -9.0, 10.5], -Z, 2.4),
    Stair([-WALL, 4.5, 1.5], [-5.5, 4.5, 8.5], X, 2.2, 0),
    Stair([-WALL, -3.5, 11.5], [-6.5, -3.5, 16.5], X, 2.2, 1),
    Stair([WALL, -4.5, 6.48], [5.5, -4.5, 0.5], -X, 2.4, 0),  # 2 cm off the cornice's underside
    Stair([WALL, 5.0, -2.0], [7.0, 5.0, -7.5], -X, 2.2, -1),
    Stair([4.0, WALL, 1.5], [4.0, 6.5, 6.5], -Y, 2.4, 0),
    Stair([-7.5, WALL, 9.5], [-1.5, 7.5, 9.5], -Y, 2.2, 1),
    Stair([8.0, WALL, -6.0], [8.0, 8.0, -11.5], -Y, 2.2, -1),
]
HERO = dict(start=np.array([-2.9, -7.6, 0.0]), fwd=np.array([0.18, 1.0, 0.0]))
WALKERS = [  # (stair, s at t 0, speed in s per second, lamp watts)
    (1, 0.25, 0.022, 26), (4, 0.6, -0.02, 26), (7, 0.35, 0.024, 30), (11, 0.5, 0.02, 30), (6, 0.2, 0.018, 22), (9, 0.55, -0.02, 22),
]


def root(g, rng, p, d, L, r0, up=Z, depth=0):
    """A root creeping from p along d, sagging against `up`, with side shoots."""
    n = max(int(L / 0.45), 4)
    P, q, v = [], np.asarray(p, float), np.asarray(d, float)
    for i in range(n):
        P.append(q.copy())
        v = v + 0.33 * rng.normal(size=3) - 0.07 * np.asarray(up)
        v /= np.linalg.norm(v)
        q = q + v * L / n
    P = np.array(P)
    rad = r0 * (1 - np.linspace(0, 1, n)) ** 0.8 + 0.012
    g.add("root", *G.tube3(P, rad, 6), flat=False, tone=0.8 + 0.4 * rng.random())
    if depth < 2:
        for k in rng.choice(np.arange(1, n - 2), size=min(3, n - 3), replace=False):
            root(g, rng, P[k], P[k + 1] - P[k] + 0.6 * rng.normal(size=3), L * 0.55, rad[k] * 0.7, up, depth + 1)


def middle(rng):
    """What stands in the void and does not turn: the hero's landing, the flights, lamps, chains, roots, rubble."""
    g = G.Geo()
    g.lamps, g.falls, g.banners = [], [], []
    g.add("step", *G.box([-9.0, -12.6, -0.6], [-0.4, -3.4, 0.0]), tone=1.05)  # ends at the floor of tier 0
    g.add("stone", *G.box([-9.2, -13.0, -1.0], [-0.22, -3.2, -0.58]), tone=0.85)  # 2 cm into the landing
    g.add("stone", *G.box([-8.6, -12.8, -9.0], [-6.8, -6.5, -1.0]), tone=0.7)
    for x in (-8.7, -4.6, -0.8):  # parapet posts by the edge
        g.add("stone", *G.lathe([(0, 0), (0.3, 0), (0.3, 0.2), (0.2, 0.3), (0.2, 1.0), (0.3, 1.1), (0.3, 1.25), (0.12, 1.5), (0, 1.5)], 8),
              fr=G.Fr(t=[x, -3.8, 0]), flat=False, tone=1.1)
    for i in range(16):  # rubble near him
        s = 0.12 + 0.3 * rng.random()
        g.add("stone", *G.cbox([0, 0, 0], [s, s * 0.8, s * 0.6]),
              fr=G.Fr(G.rotz(rng.random() * 3) @ G.rotx(rng.random()), [-8.6 + rng.random() * 2.0, -12 + rng.random() * 6, s * 0.25]), tone=0.8 + 0.4 * rng.random())
    for i, st in enumerate(STAIRS):
        if st.tier == 0:
            st.build(g, rng)
            dress(g, st, i, rng)
    for x, y, zt, zb in ((-1.0, 2.5, 21, 7.5), (5.5, -1.5, 21, 5.0), (-5.0, -1.0, 21, 9.5), (8.0, 7.0, 21, 3.0), (1.5, 9.0, 21, -3.5), (-8.5, 8.0, 21, -1.0)):
        g.add("iron", *G.link_chain([x, y, zt], [x, y, zb]))
        g.lamps.append((lantern(g, G.Fr(t=[x, y, zb])), Z, 34, 0))
    for p, d, up in (([-13 + 1.3, -1.0, 4.0], X, X), ([13 - 1.3, 2.0, 9.0], -X, -X), ([0.0, 13 - 1.3, 12.0], -Y, -Y), ([-13 + 1.3, 8.0, -4.0], X, X)):
        L = 4.5 + 3 * rng.random()  # lamps hung "down" from a wall that is someone's ceiling
        e = np.asarray(p) + np.asarray(d) * L
        g.add("iron", *G.link_chain(p, e))
        R = G.basis(-np.asarray(d), Z if abs(d[2]) < 0.5 else X)
        g.lamps.append((lantern(g, G.Fr(R, e)), -np.asarray(d, float), 30, 0))
    for p, d, a, L, kind in (([-6.0, 3.0, 12.0], -Z, X, 16.0, "water"), ([5.0, 9.0, 3.0], -X, Y, 11.0, "water"), ([6.5, 6.0, -8.0], Z, X, 13.0, "water"),
                             ([-3.0, 11.0, 14.0], Y * -1, X, 9.0, "water"), ([-9.0, -4.0, 8.0], X, Y, 8.0, "dust"), ([9.0, 4.0, 15.0], -Z, Y, 12.0, "dust")):
        g.falls.append((np.array(p), np.asarray(d, float), np.asarray(a, float), L, 0, kind))
    for p, d, L in (([-12.2, -9.0, 6.5], [0.5, 0.2, -1], 9), ([-12.4, -6.0, 6.9], [0.4, 0.5, -1], 7), ([11.5, -12.0, 3.0], [-0.6, 0.5, -1], 8),
                    ([12.0, -8.0, 0.2], [-1, 0.2, -0.3], 6), ([3.0, 6.0, 21.0], [0.2, 0.1, -1], 9), ([0.0, 3.0, 21.0], [-0.3, 0.2, -1], 7),
                    ([-4.0, -5.4, -0.3], [0.2, 0.3, -1], 5), ([-12.3, 6.0, 0.2], [1, -0.2, -0.5], 6), ([6.0, 12.2, 6.8], [0.1, -0.6, -1], 8)):
        root(g, rng, p, d, L, 0.16)
    return g


def dress(g, st, i, rng):
    """Furnish a flight's landings in its own gravity: statue, lamp post, portal, fall of water, banner."""
    top, low = st.top(), st.low()
    if i == 0:
        pass
    elif i % 2 == 0:
        g.add("stone", *G.cbox([0, 0, 0.25], [0.9, 0.9, 0.5]), fr=top.at([0.9, 0.6, 0]), tone=1.1)
        g.add("statue", *statue(1.9), fr=top.at([0.9, 0.6, 0.5]).turn(G.rotz(np.pi)), flat=False)
    else:  # a portal standing on the landing
        V, F = G.arch_wall(3.0, 3.56, 0.5, 0.6, 2.4, 1.7, 6, 0.72)  # 2 cm under the cornice above
        g.add("stone", V, F, fr=top.at([-1.5, 1.0, 0]), tone=1.1)
        g.add("stone", *G.band(np.vstack([[0.45, 0], G.arch_curve(0.45, 2.55, 1.7, 8), [2.55, 0]]), 0.26, 0.14), fr=top.at([-1.5, 1.0, 0]), tone=1.2)
    post = low.at([-0.9, 0.9, 0])
    g.add("iron", *G.lathe([(0, 0), (0.12, 0), (0.05, 0.15), (0.04, 2.2), (0, 2.2)], 6), fr=post)
    g.add("iron", *G.box([-0.02, 0, 2.15], [0.02, 0.45, 2.18]), fr=post)
    g.lamps.append((lantern(g, post.at([0, 0.42, 2.15])), st.up, 26, st.tier))
    if i % 3 == 0:
        g.falls.append((top([1.2, 1.25, -0.2]), -st.up, st.R[:, 0], 9.0 + 6 * rng.random(), st.tier, "water"))
    if i % 3 == 1:
        g.falls.append((low([-1.3, -1.3, -0.2]), -st.up, st.R[:, 0], 6.0 + 4 * rng.random(), st.tier, "dust"))
    if i % 4 == 2:
        g.banners.append((top([0.0, 2.95, -0.7]), -st.up, st.R[:, 0], 3.2, st.tier))


def tier_extras(tier, rng):
    """The wall flights that turn with their tier, dressed."""
    g = G.Geo()
    g.lamps, g.falls, g.banners = [], [], []
    for i, st in enumerate(STAIRS):
        if st.tier == tier and tier != 0:
            st.build(g, rng)
            dress(g, st, i, rng)
    return g


def swell(anchor, w0, w1, axes=(1, 1, 1), split=None, w2=None, n=6):
    """Key function and keys: a mass pointed in w, nothing at w0, whole at w1 (and parting by `split` till w2)."""
    a, ax = np.asarray(anchor, float), np.asarray(axes, float)
    ws = list(np.linspace(w0, w1, n)) + ([w2] if split is not None else []) + [60.0]

    def key(V, w):
        u = np.clip((w - w0) / (w1 - w0), 0, 1)
        s = u * u * (3 - 2 * u)
        out = a + (V - a) * (1 - ax + ax * s)
        if split is not None and w > w1:
            out = out + np.asarray(split, float) * min((w - w1) / (w2 - w1), 1.0)
        return out
    return key, ws


def tower(g, c, z0, levels, rng, side=4.6):
    """A free tower of stacked arcades on four sides, corner shafts and courses."""
    for lv in range(levels):
        z = z0 + lv * 6.0
        g.add("stone", *G.cbox([c[0], c[1], z + 3.0], [side - 0.5, side - 0.5, 6.0]), tone=0.6)
        for k in range(4):
            R = G.rotz(k * np.pi / 2)
            f2 = G.Fr(R, np.array([c[0], c[1], z]) + R @ np.array([-side / 2, -side / 2, 0]))
            g.add("stone", *G.arch_wall(side, 5.5, 0.3, 1.0, side - 1.0, 2.5, 6, 0.72, back=False), fr=f2, tone=1.0 + 0.2 * rng.random())
            g.add("stone", *G.band(np.vstack([[0.85, 0], G.arch_curve(0.85, side - 0.85, 2.5, 8), [side - 0.85, 0]]), 0.3, 0.16), fr=f2, tone=1.25)
            g.add("dark", *G.box([1.0, 0.02, -0.02], [side - 1.0, 0.28, 4.3]), fr=f2)
            g.add("stone", *G.box([-0.25, -0.35, 5.5], [side + 0.25, 0.3, 6.0]), fr=f2, tone=1.05)
            g.add("stone", *G.lathe([(0, 0), (0.34, 0), (0.24, 0.4), (0.22, 5.0), (0.34, 5.5), (0, 5.5)], 8), fr=f2.at([0, 0, 0]), flat=False, tone=1.15)
            if rng.random() < 0.5:
                g.add("statue", *statue(2.2), fr=f2.at([side / 2, 0.1, 0.0]).turn(G.rotz(np.pi)), flat=False)
    top = z0 + levels * 6.0
    g.add("stone", *G.lathe([(0, top), (side * 0.72, top), (side * 0.5, top + 1.2), (0.2, top + 5.0), (0, top + 5.4)], 4),
          fr=G.Fr(G.rotz(np.pi / 4), [c[0], c[1], 0]), tone=0.9)


def masses(rng):
    """Architecture pointed in w: each swells from nothing as the slice slides, one after the other."""
    out = []
    for name, c, z0, lv, anchor, w0 in (("tower", [8.0, 1.5], -15.0, 4, [8.0, 1.5, -3.0], 0.35), ("tower2", [-7.5, 8.0], -13.0, 4, [-7.5, 8.0, 5.0], 1.7)):
        g = G.Geo()
        tower(g, c, z0, lv, rng)
        key, ws = swell(anchor, w0, w0 + 1.7)
        out.append((g, key, ws, name))
    for name, st, anchor, w0 in (("bridge", Stair([12.5, -1.5, 5.0], [3.0, -1.5, 9.5], -Z, 3.0), [12.8, -1.5, 5.0], 1.0),
                                 ("bridge2", Stair([-12.5, -1.5, 14.0], [0.5, -1.5, 9.5], -Z, 3.0), [-12.8, -1.5, 14.0], 1.3)):
        g = G.Geo()  # two flights let out of facing walls, upside down, that meet over the void
        st.build(g, rng)
        key, ws = swell(anchor, w0, w0 + 1.5, axes=(1, 0.6, 0.4))
        out.append((g, key, ws, name))
    return out


CORE = np.array([1.5, 6.5, 8.0])


def veil():
    """The body's bell: a veil that opens out of its core as the slice reaches it, and billows on along w."""
    n, m = 120, 40
    th = np.linspace(0, 2 * np.pi, n, endpoint=False)
    ws = np.array([5.2, 5.5, 5.8, 6.1, 6.5, 7.2, 8.0])
    keys = []
    for w in ws:
        u = np.clip((w - 5.2) / 1.3, 0, 1)
        op = u * u * (3 - 2 * u)
        rings = []
        for side in (0, 1):  # outer skin, then the inner skin back up: a closed thin shell
            for k in range(m):
                s = k / (m - 1) if side == 0 else 1 - k / (m - 1)
                lobe = 1 + 0.2 * np.sin(3 * th + 1.1 * w) * s + 0.1 * np.sin(7 * th + 2.0 * s - 0.9 * w) * s * s
                r = op * (0.2 + 3.9 * np.sin(s * np.pi / 2) ** 0.9) * lobe
                z = op * (1.9 * np.cos(s * np.pi / 2) ** 0.7 - 3.4 * s ** 2.4 * (1 + 0.3 * np.sin(4 * th - 0.8 * w)) - 0.5)
                thick = (0.05 + 0.3 * (1 - s) ** 2) * op * (1 if side == 0 else -1)
                rings.append(np.column_stack([r * np.cos(th), r * np.sin(th) * 0.85, z + thick]))
        keys.append(np.vstack(rings) @ G.rotx(-0.45).T @ G.roty(0.2).T + CORE)
    F = []
    R = 2 * m
    for k in range(R - 1):
        for i in range(n):
            a, b, c, d = k * n + i, k * n + (i + 1) % n, (k + 1) * n + i, (k + 1) * n + (i + 1) % n
            F += [[a, b, d], [a, d, c]]
    for i in range(1, n - 1):  # close the two small rings at the crown
        F += [[0, i, i + 1], [(R - 1) * n, (R - 1) * n + i + 1, (R - 1) * n + i]]
    uv = np.column_stack([np.tile(th * 2.0, R), np.repeat(np.concatenate([np.linspace(0, 6, m), np.linspace(6, 0, m)]), n), np.zeros(R * n)])
    return S.loft(np.array(keys), ws, np.array(F), {"uv": uv, "tone": np.full((R * n, 1), 0.35)})


def presence():
    """One body, closed in every slice and open along w: limbs that cross the slice apart and meet under its bell."""
    sv, sf = S.icosphere(2)
    rng = np.random.default_rng(7)
    bodies = [veil()]
    for j in range(30):
        a, el = rng.uniform(0, 2 * np.pi), rng.uniform(-0.9, 0.7)
        far = CORE + rng.uniform(9, 15) * np.array([np.cos(a) * np.cos(el), np.sin(a) * np.cos(el) * 0.8, np.sin(el)])
        far = np.clip(far, [-11.5, -4.0, -9.0], [11.5, 11.5, 16.0])
        s = np.linspace(0, 1, 90)
        d = CORE - far
        bend = np.cross(d, rng.normal(size=3))
        bend = bend / np.linalg.norm(bend) * np.linalg.norm(d) * rng.uniform(0.15, 0.4)
        wig = np.cross(d, bend)
        wig = wig / np.linalg.norm(wig)
        hang = np.array([0, 0, -1.0]) * rng.uniform(0.5, 2.0)
        xyz = (far + d * s[:, None] + bend * np.sin(np.pi * s)[:, None] + wig * (1.3 * np.sin(6 * s + j) * (1 - s) ** 0.5 * s)[:, None]
               + hang * (np.sin(np.pi * np.clip(s * 1.3, 0, 1)) * (1 - s))[:, None])
        flat = 0.55  # past here the limb lies in the last slice: an arm of the whole body
        wend, dw = W_END, rng.uniform(1.8, 3.4)
        w = wend - dw * (1 - np.clip(s / flat, 0, 1)) ** 1.6
        rad = (0.24 + 0.22 * s ** 1.3) * (1 + 0.3 * np.sin(41 * s + j) * (1 - s)) * (1 + 0.6 * np.clip((s - 0.85) / 0.15, 0, 1))
        rad[0] = 0.0
        w, xyz, rad = np.append(w, 8.0), np.vstack([xyz, CORE]), np.append(rad, rad[-1])
        n = len(rad)
        uv = np.stack([np.tile(sv[:, 0] * 2 + j * 3.3, (n, 1)), np.repeat(np.linspace(0, 20, n)[:, None], len(sv), 1) + sv[None, :, 1],
                       np.tile(sv[:, 2], (n, 1))], axis=2)
        bodies.append(S.tube(np.column_stack([xyz, w]), rad, sv, sf, {"uv": uv, "tone": np.ones((n, len(sv), 1))}))
    return S.merge(bodies), CORE


def build(seed=11):
    """Every 4D body of the hall, by material, and the 3D residents' lists (lamps, falls, banners)."""
    rng = np.random.default_rng(seed)
    bodies = {}
    extras = dict(lamps=[], falls=[], banners=[])
    events = {}

    def take(g, key, ws):
        for mat in g.parts:
            bodies.setdefault(mat, []).append(g.body(mat, ws, key))
        for k in extras:
            extras[k] += getattr(g, k, [])
    for tier in range(-4, 3):
        take(ring(tier, rng), turn_key(tier), TW)
        take(tier_extras(tier, rng), turn_key(tier), TW)
    take(ceiling(rng), None, (-60.0, 60.0))  # the vault holds
    take(middle(rng), None, (-60.0, 60.0))
    for g, key, ws, name in masses(rng):
        take(g, key, ws)
        events.setdefault(name, ws[0])
    pres, core = presence()
    events.update(presence=3.2, core=5.2, whole=6.4)
    out = {m: S.merge(b) for m, b in bodies.items()}
    out["flesh"] = pres
    return out, extras, events


if __name__ == "__main__":
    import time
    t = time.time()
    B, ex, ev = build()
    print("build", round(time.time() - t, 2), "s")
    for w in (0.0, 3.0, 6.5):
        t = time.time()
        n = {m: len(S.cut(b, S.Slice(w))[1]) for m, b in B.items()}
        print("w", w, round(time.time() - t, 2), "s", sum(n.values()), n)
    print({k: len(v) for k, v in ex.items()}, ev)
