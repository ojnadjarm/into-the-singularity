"""What is drawn on the wide hall, not built (S2): cracks, stains and chevron courses on the stone; chains, lamps and
their flames; dust in the breach's light and a trickle of it from the rim. Lines for atelier.marks, pure in t."""
import numpy as np

import a as A
from atelier.marks import ON, Lines, join
from kit import W, arch_line

CHAIN, IRON = 0.4, (0.014, 0.011, 0.008)  # a chain against the air behind it; a cage's own dark
GLASS, FLAME, CORE = (0.42, 0.17, 0.04), (1.0, 0.6, 0.2), (1.0, 0.9, 0.6)  # the lit cage's inside, the flame, its heart
CUT, LIP = 0.5, 1.45  # a carved line: its shadow, the lit lip under it
DUST_N, DUST_FALL = 170, 0.06  # motes in the shaft; m/s they sink


def poly(P, key, **kw):
    """A polyline's segments as Lines, keys from `key` on."""
    P = np.asarray(P, float)
    return Lines(P[:-1], P[1:], key + np.arange(len(P) - 1), **kw)


def zigzag(a, b, n0, n1):
    """Points going to and fro between two lines of points a and b (taken from n0 to n1 of each)."""
    out = np.empty((2 * len(a), 3))
    out[0::2], out[1::2] = a, b
    return out[n0:n1]


def stone(bays, rng):
    """On every bay's face: chevrons under the cornice and round the arch (a cut line and its lit lip), cracks down
    the ashlar, stains run from the corbel table."""
    out, key, n = [], 1 << 20, np.array([0.0, -1.0, 0.0])
    lip = np.array([0.016, 0.0, -0.026])
    for fr in bays:
        N = fr.R @ n
        x = np.linspace(0.0, W, 37)
        mid = 0.5 * (x[:-1] + x[1:])
        frieze = zigzag(np.column_stack([x[:-1], np.full(36, -0.004), np.full(36, 6.06)]), np.column_stack([mid, np.full(36, -0.004), np.full(36, 6.29)]), 0, 72)
        lo, hi = (arch_line(0.8, W - 0.8, A.S, A.R1, 21, grow=g) for g in (0.42, 0.64))
        m = 0.5 * (hi[:-1] + hi[1:])
        y = np.full(len(m), -0.016)
        hood = zigzag(np.column_stack([lo[:-1, 0], y, lo[:-1, 1]]), np.column_stack([m[:, 0], y, m[:, 1]]), 0, 2 * len(m))
        for P in (frieze, hood):
            out.append(poly(fr(P), key, kind=ON, tone=CUT, width_m=0.026, N=N))
            out.append(poly(fr(P + lip), key + 100, kind=ON, tone=LIP, width_m=0.02, N=N, opacity=0.8))
            key += 200
        for _ in range(rng.integers(1, 4)):  # cracks: down from the cornice or up from the arch, jogging
            p = np.array([rng.uniform(0.3, W - 0.3), -0.016, rng.uniform(3.6, 5.7)])
            d, P = rng.normal(0.0, 0.35), [p]
            for _ in range(rng.integers(8, 26)):
                d = np.clip(d + rng.normal(0.0, 0.5), -1.2, 1.2)
                P.append(P[-1] + 0.13 * np.array([np.sin(d), 0.0, -np.cos(d)]))
            P = np.array(P)
            out.append(poly(fr(P), key, kind=ON, tone=0.4, width_m=np.linspace(0.024, 0.008, len(P) - 1), N=N))
            if len(P) > 12:  # a branch
                k, s = rng.integers(3, len(P) - 6), rng.choice([-1.0, 1.0])
                B = P[k] + np.cumsum(0.11 * np.column_stack([s * np.abs(rng.normal(0.7, 0.3, 5)), np.zeros(5), -np.abs(rng.normal(0.5, 0.3, 5))]), 0)
                out.append(poly(fr(np.vstack([P[k], B])), key + 50, kind=ON, tone=0.45, width_m=0.01, N=N))
            key += 100
        for _ in range(rng.integers(2, 6)):  # stains: wide, faint, straight down
            x0, z0, L = rng.uniform(0.2, W - 0.2), rng.choice([5.82, 5.82, 6.33]), rng.uniform(0.6, 2.6)
            P = np.column_stack([x0 + 0.03 * np.sin(np.arange(5)), np.full(5, -0.016), z0 - L * np.linspace(0, 1, 5) ** 1.3])
            out.append(poly(fr(P), key, kind=ON, tone=rng.uniform(0.62, 0.78), width_m=rng.uniform(0.07, 0.2) * np.linspace(1.0, 0.45, 4), N=N,
                            opacity=np.linspace(0.75, 0.25, 4)))
            key += 10
    return out


def lamp(fr, s, rod, key):
    """A lamp's chain (its rod's line, link by link) and its cage: the lit inside, four thin bars, cap and foot."""
    a, b = rod
    L = np.linalg.norm(b - a)
    k = max(int(L / 0.17), 1)
    u = (np.arange(k)[:, None] + [0.01, 0.99]) / k
    links = Lines(a + u[:, :1] * (b - a), a + u[:, 1:] * (b - a), key + np.arange(k), width_m=np.where(np.arange(k) % 2, 0.014, 0.03), tone=CHAIN, rank=1)
    bars = np.array([[c * 0.085, d * 0.085, z] for c in (-1, 1) for d in (-1, 1) for z in (-0.13, -0.47)]).reshape(4, 2, 3) * s
    cross = np.array([[[-r, 0, z], [r, 0, z]] for r, z in ((0.16, -0.1), (0.13, -0.48))] + [[[0, -r, z], [0, r, z]] for r, z in ((0.16, -0.1), (0.13, -0.48))]) * s
    body = Lines(fr([[0, 0, -0.05 * s]]), fr([[0, 0, -0.5 * s]]), np.array([key + 900]), width_m=0.22 * s, tone=0.0, glow=GLASS, rank=1, lift=0.25 * s)
    cage = Lines(fr(bars[:, 0]), fr(bars[:, 1]), key + 910 + np.arange(4), width_m=0.012 * s, tone=0.0, glow=IRON, rank=3, lift=0.25 * s, opacity=0.7)
    ends = Lines(fr(cross[:, 0]), fr(cross[:, 1]), key + 920 + np.arange(4), width_m=np.array([0.07, 0.04, 0.07, 0.04]) * s, tone=0.0, glow=IRON, rank=3, lift=0.25 * s)
    return [links, body, cage, ends]


def flame(p, up, key, s=2.2, f=1.0):
    """A lamp's flame at p: its body and its core, steady as the lamp's own (well.Residents)."""
    p, up = np.asarray(p, float), np.asarray(up, float)
    at = lambda z: (p + up * z * s)[None]  # noqa: E731
    return [Lines(at(-0.045), at(0.1 * f), np.array([key]), width_m=0.04 * s, tone=0.0, glow=FLAME, rank=2, lift=0.25),
            Lines(at(-0.03), at(0.045 * f), np.array([key + 1]), width_m=0.018 * s, tone=0.0, glow=CORE, rank=2, lift=0.25)]


def dust(top, foot, radius, t, key):
    """Motes in the shaft of light from top to foot: specks that sink and sway, each on its own slow sines."""
    rng = np.random.default_rng(7)
    u, a, r, ph = rng.random(DUST_N), rng.uniform(0, 2 * np.pi, DUST_N), radius * rng.random(DUST_N), rng.uniform(0, 2 * np.pi, (3, DUST_N))  # thick at the core
    axis = foot - top
    L = np.linalg.norm(axis)
    e1 = np.cross(axis, [1.0, 0.0, 0.0])
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(axis / L, e1)
    s = (u + DUST_FALL * t / L) % 1.0
    P = top + s[:, None] * axis + (r * np.cos(a) + 0.12 * np.sin(0.5 * t + ph[0]))[:, None] * e1 + (r * np.sin(a) + 0.12 * np.sin(0.37 * t + ph[1]))[:, None] * e2
    d = 0.012 * np.column_stack([np.cos(ph[2]), np.sin(ph[2]), np.zeros(DUST_N)])
    return [Lines(P - d, P + d, key + np.arange(DUST_N), width_m=rng.uniform(0.006, 0.03, DUST_N), tone=rng.uniform(1.2, 1.6, DUST_N), single=True,
                  opacity=np.clip(np.minimum(s, 1 - s) / 0.1, 0, 1) * rng.uniform(0.25, 0.8, DUST_N))]


def trickle(rim, t, key):
    """Dust let go by the breach's rim: three thin strands falling through the light, their marks running down."""
    rng = np.random.default_rng(9)
    out = []
    for i in range(3):
        a = np.asarray(rim, float) + [*rng.normal(0, 0.25, 2), 0.0]
        L = rng.uniform(7.0, 11.0)
        out.append(Lines(a[None], (a - [0.1 * i, 0.0, L])[None], np.array([key + i]), width_m=rng.uniform(0.02, 0.035), tone=1.2, flow=2.6 * t + 3.0 * i,
                         opacity=0.35))
    return out


def lines(bays, lamps, shaft, rim, t):
    """All of it at t; lamps: (frame, scale, rod ends, flame place, up)."""
    if "still" not in _KEPT:
        _KEPT["still"] = join(stone(bays, np.random.default_rng(2100))
                              + [x for i, (fr, s, rod, p, up) in enumerate(lamps) for x in lamp(fr, s, rod, (2 << 20) + 1000 * i) + flame(p, up, (3 << 20) + 2 * i)])
    return join([_KEPT["still"]] + dust(*shaft, t, 4 << 20) + trickle(rim, t, 5 << 20))


_KEPT = {}
