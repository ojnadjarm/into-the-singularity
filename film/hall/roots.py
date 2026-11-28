"""Roots that read as roots (T2056): they taper to a point, bend in sweeps and knees, thin at every fork, are fluted
and knotted, fork into finer and finer rootlets and end in hair; curtains of hair; stone shoved out where they enter.

A tube is rings of n points, then its two ends at the first and last ring's centre (what hall/a84 reads back)."""
import numpy as np

import geo as G
import life as L
from kit import at

DOWN = np.array([0, 0, -1.0])
HAIR = 0.014  # a root thinner than this is hair: three sides, no forks
near = lambda p: True  # noqa: E731  (the scene sets it: is this world place near enough for hair)
own = False  # a tube made here is passing through g.add


def noise(rng, n, span):
    """n smooth values in about -1..1 that turn every `span` steps."""
    k = max(int(np.ceil(n / span)) + 3, 4)
    return np.interp(np.arange(n) / span + rng.random(), np.arange(k), rng.uniform(-1, 1, k))


def tube(path, rad, n, rng, flute=0.14, knots=(), fine=1.0):
    """A root's tube: its section has lobes that turn along it, it swells and pinches, and swells at `knots` (indices);
    `fine`: its rings are this many times closer than a root's own."""
    P = np.asarray(path, float)
    m = len(P)
    r = np.broadcast_to(np.asarray(rad, float), (m,)).copy()
    r *= 1.0 + 0.16 * noise(rng, m, 3.0 * fine)
    for k in knots:
        r = np.maximum(r, r[k] * (1.0 + 0.3 * np.exp(-0.5 * ((np.arange(m) - k) / (1.2 * fine)) ** 2)) * (np.abs(np.arange(m) - k) < 4 * fine))
    t = np.gradient(P, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-12
    u = np.cross(t[0], [0.3, 0.5, 0.81])
    u /= np.linalg.norm(u)
    ang = np.linspace(0, 2 * np.pi, n, endpoint=False)
    lobes = 2 if n < 9 else int(rng.integers(3, 5))
    turn = np.cumsum(rng.uniform(0.15, 0.5) * (2.0 / lobes) ** 2 * (1 + 0.5 * noise(rng, m, 5.0 * fine)) / fine) + rng.uniform(0, 6)
    V = []
    for i in range(m):
        u = u - t[i] * (u @ t[i])
        u /= np.linalg.norm(u)
        v = np.cross(t[i], u)
        f = 1.0 + flute * np.cos(lobes * ang + turn[i]) + 0.5 * flute * np.cos((lobes + 1) * ang - 0.7 * turn[i])
        if n >= 24:  # a great trunk: uneven ribs
            f = 1.0 + flute * (0.5 * np.cos(3 * ang + turn[i]) + 0.35 * np.cos(5 * ang - 0.7 * turn[i] + 1.0) + 0.22 * np.cos(8 * ang + 1.3 * turn[i]))
        V.append(P[i] + (r[i] * f)[:, None] * (np.cos(ang)[:, None] * u + np.sin(ang)[:, None] * v))
    V = np.vstack(V + [V[0].mean(0)[None], V[-1].mean(0)[None]])
    F = []
    for k in range(m - 1):
        for i in range(n):
            a, b, c, d = k * n + i, k * n + (i + 1) % n, (k + 1) * n + i, (k + 1) * n + (i + 1) % n
            F += [[a, b, d], [a, d, c]]
    b0, b1, last = len(V) - 2, len(V) - 1, (m - 1) * n
    for i in range(n):
        F += [[b0, (i + 1) % n, i], [b1, last + i, last + (i + 1) % n]]
    return V, np.array(F)


def sides(r):
    return 3 if r < HAIR else 5 if r < 0.035 else 7 if r < 0.12 else 9 if r < 0.2 else 16 if r < 0.3 else 24


def add(g, fr, rng, path, rad, knots=(), tone=None, flute=0.14, n=None, fine=1.0):
    global own
    own = True
    try:
        g.add("root", *tube(path, rad, n or sides(rad[0]), rng, (flute if rad[0] >= 0.12 else 0.6 * flute) if rad[0] >= HAIR else 0.0, knots, fine), fr=fr, flat=False,
              tone=rng.uniform(1.1, 2.3) if tone is None else tone)
    finally:
        own = False


def regrow(V, n, rng):
    """A plain tube (rings of n, two ends) made again as a root's: more rings, more sides, fluted."""
    c = V[:-2].reshape(-1, n, 3)
    r, c = np.linalg.norm(c - c.mean(1, keepdims=True), axis=2).mean(1), c.mean(1)
    m = (4 if r[0] >= 0.3 else 2) * (len(c) - 1) + 1  # the big ones in short rings: no long facet
    s = np.linspace(0, len(c) - 1, m)
    P = np.column_stack([np.interp(s, np.arange(len(c)), c[:, j]) for j in range(3)])
    P[1:-1] = 0.25 * P[:-2] + 0.5 * P[1:-1] + 0.25 * P[2:]
    rad = np.interp(s, np.arange(len(c)), r)
    return tube(P, rad, sides(rad[0]), rng, 0.2, rng.choice(m, max(len(c) // 10, 1), replace=False), (m - 1) / (2.0 * (len(c) - 1)))


def root(g, fr, rng, p, d, Lm, r, pull=DOWN, kids=2, face=None, wild=0.5, grip=0.22):
    """A root from p heading d for Lm metres from radius r to a point, drawn along `pull`; it forks `kids` deep and each
    fork takes its share of the girth; its end, and every last fork, goes to hair. With `face` it runs pressed on the
    wall's face y = face."""
    rng = np.random.default_rng(rng.integers(1 << 62))  # its own dice: a change in here does not move the rest of the hall
    hair = r < HAIR
    step = max(0.07 if hair else 0.11, 1.25 * r)
    n = max(int(Lm / step), 4)
    p, d = np.array(p, float), np.array(d, float)
    d /= np.linalg.norm(d)
    forks = []
    if kids and not hair and n > 5:
        forks = sorted(rng.choice(np.arange(2, n - 2), size=min(int(rng.integers(2, 5)), n - 4), replace=False))
    s = np.arange(n + 1) / n
    rad, girth, share = np.empty(n + 1), r, {}
    for i in range(n + 1):
        if i in forks:  # the fork takes its share: what goes on is thinner
            share[i] = girth * rng.uniform(0.45, 0.72)
            girth = np.sqrt(max(girth ** 2 - 0.7 * share[i] ** 2, (0.35 * girth) ** 2))
        rad[i] = girth
    rad *= (1.0 - s) ** 0.85  # to a point
    rad = np.maximum(rad, 0.0035)
    path, dirs, bend = [p.copy()], [d.copy()], np.zeros(3)
    for i in range(n):
        bend = 0.75 * bend + wild * rng.normal(0, 0.16, 3)
        if rng.random() < 0.12:  # a knee
            bend += wild * rng.normal(0, 0.8, 3)
        d = d + bend + grip * np.asarray(pull) * (0.6 if not hair else 1.0)
        if face is not None:
            d[1] = 0.0
        d /= np.linalg.norm(d)
        p = p + d * step
        if face is not None:
            p[1] = face - 0.7 * rad[i + 1]  # gripping the wall, half sunk in its joints
        path.append(p.copy())
        dirs.append(d.copy())
    add(g, fr, rng, path, rad, forks)
    for i in forks:
        side = np.cross(dirs[i], rng.normal(0, 1, 3))
        side /= np.linalg.norm(side) + 1e-9
        L.root(g, fr, rng, path[i], dirs[i] + rng.uniform(0.5, 1.1) * side, max(rng.uniform(0.35, 0.75) * Lm * (1 - s[i]), 0.5), share[i], pull,
               kids - 1, face, wild, grip)
    if not hair and near(fr(np.array(path[-1]))):  # the end goes to hair
        for i in rng.choice(np.arange(n * 2 // 3, n), size=int(rng.integers(2, 5))):
            L.root(g, fr, rng, path[i], dirs[i] + 0.5 * rng.normal(0, 1, 3), rng.uniform(0.2, 0.8), rng.uniform(0.005, 0.011), pull, 0, face, 0.7, 0.3)


def curtain(g, fr, rng, x0, x1, y, z, Lm, pull=DOWN, per_m=9.0):
    """Hair roots hanging from the edge (x0..x1, y, z) in locks, up to Lm long: long in the middle of a lock."""
    rng = np.random.default_rng(rng.integers(1 << 62))  # its own dice: a change in here does not move the rest of the hall
    x = x0
    while x < x1:
        w = rng.uniform(0.25, 1.1)
        long = rng.uniform(0.25, 0.7) * Lm
        for u in rng.uniform(0, 1, max(int(per_m * w), 2)):
            r = rng.uniform(0.004, 0.012) * (2.2 if rng.random() < 0.12 else 1.0)
            L.root(g, fr, rng, [x + u * w, y + rng.uniform(-0.05, 0.05), z], np.asarray(pull) + rng.normal(0, 0.12, 3),
                   long * (0.25 + 0.75 * np.sin(np.pi * u) ** 0.7) * rng.uniform(0.6, 1.0), r, pull, int(r > HAIR), None, 0.6, 0.3)
        x += w + rng.uniform(0.0, 1.2)


def pry(g, fr, rng, x, z, y=0.0, n=5, s=1.0, size=(0.8, 0.5, 0.42)):
    """Stones a root has shoved out of the wall's face about (x, y, z), and what fell from there on the ledge under."""
    rng = np.random.default_rng(rng.integers(1 << 62))  # its own dice: a change in here does not move the rest of the hall
    for _ in range(n):
        k = s * rng.uniform(0.6, 1.0)
        q = [x + rng.normal(0, 0.55 * s), y - rng.uniform(0.04, 0.22) * s, z + rng.normal(0, 0.4 * s)]
        R = G.rotz(rng.normal(0, 0.22)) @ G.rotx(rng.normal(0, 0.2)) @ G.roty(rng.normal(0, 0.12))
        g.add("stone", *G.cbox([0, 0, 0], k * np.asarray(size)), fr=at(fr, q, R), tone=rng.uniform(0.7, 1.4))
