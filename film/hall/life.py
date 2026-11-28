"""What lives in the hall and what time did to it: roots, rats, bats, lime drips, fallen stone."""
import numpy as np

import geo as G
from kit import at, rings

DOWN = np.array([0, 0, -1.0])


def root(g, fr, rng, p, d, L, r, pull=DOWN, kids=2, face=None, wild=0.5, grip=0.22):
    """A root from p heading d for L metres, thinning from r, drawn along `pull`, forking `kids` deep; with `face` it
    creeps on the wall's face y = face."""
    step = max(0.2, 2.2 * r)
    n = max(int(L / step), 3)
    p, d = np.array(p, float), np.array(d, float)
    rad = r * np.linspace(1, 0.3, n + 1)
    path, dirs = [p.copy()], [d.copy()]
    for i in range(n):
        d = d + wild * rng.normal(0, 0.45, 3) + grip * np.asarray(pull)
        if face is not None:
            d[1] = 0.0
        d /= np.linalg.norm(d)
        p = p + d * step
        if face is not None:
            p[1] = face - rad[i + 1] * (1.35 + 0.25 * np.sin(1.3 * i))  # on the wall, not in it
        path.append(p.copy())
        dirs.append(d.copy())
    g.add("root", *G.tube3(path, rad, 7 if r > 0.07 else 5), fr=fr, flat=False, tone=rng.uniform(1.2, 2.3))
    if kids and n > 3:
        for i in rng.choice(np.arange(1, n - 1), size=min(2, n - 2), replace=False):
            root(g, fr, rng, path[i], dirs[i] + rng.normal(0, 0.8, 3), 0.35 + 0.8 * L * (1 - i / n), 0.62 * rad[i], pull, kids - 1, face, wild, grip)


def veil(g, fr, rng, x0, x1, y, z, n, L, pull=DOWN):
    """n thin roots hanging from the edge (x0..x1, y, z), up to L long."""
    n = min(n, int((x1 - x0) / 0.15))
    for x in x0 + (np.arange(n) + rng.uniform(0.2, 0.8, n)) * (x1 - x0) / max(n, 1):  # apart: no two touch
        root(g, fr, rng, [x, y + rng.uniform(-0.05, 0.05), z], pull, rng.uniform(0.25, 1.0) * L, rng.uniform(0.02, 0.045), pull, int(rng.random() < 0.3),
             wild=0.13, grip=0.5)


def rat(g, fr, rng, s=1.0):
    """A rat standing at fr's origin, nose along x."""
    t = np.linspace(0, 1, 7)
    tail = G.tube3(np.column_stack([-0.14 - 0.32 * t, 0.09 * np.sin(3 * t + rng.uniform(0, 3)), 0.03 + 0.02 * t]), 0.016 * (1 - 0.7 * t), 4)
    V, F = G.join(G.ball([0, 0, 0.075], 0.1, 1, (1.5, 0.75, 0.75)), G.ball([0.16, 0, 0.08], 0.05, 1, (1.6, 0.9, 0.9)),
                  G.ball([0.15, 0.04, 0.13], 0.026), G.ball([0.15, -0.04, 0.13], 0.026), tail)
    g.add("cloak", V * s, F, fr=fr, flat=False, tone=rng.uniform(1.6, 3.0))


def rats(g, fr, rng, x0, x1, y, z, n, s=1.0):
    """n rats along the ledge (x0..x1, y, z), most of them going the same way."""
    way = rng.choice([0.0, np.pi])
    for x in rng.uniform(x0, x1, n):
        rat(g, at(fr, [x, y + rng.uniform(-0.04, 0.04), z], G.rotz(way + rng.normal(0, 0.35))), rng, s * rng.uniform(0.85, 1.25))


def bat(g, fr, rng, s=1.0):
    """A bat in flight at fr's origin, flying along x, its wings somewhere in their beat."""
    a = rng.uniform(-0.6, 0.7)
    parts = [G.ball([0, 0, 0], 0.06, 1, (1.7, 0.8, 0.8)), G.ball([0.1, 0.03, 0.035], 0.022), G.ball([0.1, -0.03, 0.035], 0.022)]
    for sy in (1, -1):
        R = G.rotx(sy * a)
        tri = np.array([(0.1, 0.0), (-0.1, 0.0), (-0.07, 0.26), (-0.12, 0.47), (0.06, 0.4)]) * (1, sy)
        V, F = rings(*[np.column_stack([tri, np.full(5, z)]) for z in (0.012, -0.012)])
        parts.append((V @ R.T, F))
    V, F = G.join(*parts)
    g.add("cloak", V * s, F, fr=fr, flat=False, tone=rng.uniform(1.2, 2.4))


def swarm(g, rng, path, n, spread, s=1.0):
    """n bats strung along a path through the air, each heading its way."""
    P = np.asarray(path, float)
    for u in np.sort(rng.uniform(0, len(P) - 1.001, n)):
        i = int(u)
        d = P[i + 1] - P[i]
        p = P[i] + (u - i) * d + rng.normal(0, spread, 3)
        up = np.array([0, 0, 1.0]) + rng.normal(0, 0.35, 3)
        R = G.basis(up, d + rng.normal(0, 0.25, 3) * np.linalg.norm(d))  # columns: across, forward, up
        bat(g, G.Fr(R @ G.rotz(-np.pi / 2), p), rng, s * rng.uniform(0.45, 0.75))


def roost(g, fr, rng, n, r=0.5, pull=DOWN):
    """n bats hanging asleep under fr's origin, within r of it: one part."""
    R = G.basis(-np.asarray(pull, float), [0.31, 0.2, 0.1])
    parts = []
    for _ in range(n):
        c = np.array([*rng.normal(0, r / 2, 2), 0.0])
        k = rng.uniform(0.8, 1.2)
        T = G.rotz(rng.uniform(0, 6)) @ G.rotx(rng.normal(0, 0.15))  # each hangs its own way
        parts += [(V @ T.T + c, F) for V, F in (G.ball([0, 0, -0.13 * k], 0.055 * k, 1, (1.0, 0.8, 2.0)), G.ball([0, 0.02, -0.26 * k], 0.03 * k))]
    V, F = G.join(*parts)
    g.add("cloak", V @ R.T, F, fr=fr, flat=False, tone=rng.uniform(1.4, 2.4))


def drips(g, fr, rng, x0, x1, y, z, n, L=0.5, pull=DOWN):
    """n lime drips hanging from the edge (x0..x1, y, z)."""
    R = G.basis(-np.asarray(pull, float), [0.31, 0.2, 0.1])
    n = min(n, int((x1 - x0) / 0.2))
    for x in x0 + (np.arange(n) + rng.uniform(0.2, 0.8, n)) * (x1 - x0) / max(n, 1):  # apart: no two touch
        h, r = rng.uniform(0.25, 1.0) * L, rng.uniform(0.03, 0.07)
        R = R @ G.rotz(rng.uniform(0, 1.2))
        g.add("stone", *G.lathe([(0, -h), (0.45 * r, -0.4 * h), (r, 0.02), (0, 0.02 + 0.5 * r)], 5), fr=at(fr, [x, y + rng.uniform(-0.06, 0.06), z + rng.uniform(0, 0.03)], R), tone=rng.uniform(1.3, 1.8))


def rubble(g, fr, rng, p, n, s=0.35, mat="stone"):
    """n fallen stones heaped about p."""
    for _ in range(n):
        k = s * rng.uniform(0.4, 1.0)
        q = np.asarray(p, float) + [*rng.normal(0, 1.6 * s, 2), 0.36 * k]
        g.add(mat, *G.cbox([0, 0, 0], [1.6 * k, k, 0.8 * k]), fr=at(fr, q, G.rotz(rng.uniform(0, 3)) @ G.rotx(rng.uniform(-0.35, 0.35))), tone=rng.uniform(0.8, 1.25))


def flock(g, rng, n):
    """n bats in the air: a stream winding up the shaft past the bearer, strays by the lamps."""
    t = np.linspace(0, 1, 40)
    path = np.column_stack([-1.5 + 5.5 * np.cos(4.2 * t + 0.6), 1.0 + 6.0 * np.sin(4.2 * t + 0.6) - 4.0 * (1 - t), -6 + 24 * t])
    swarm(g, rng, path, n, 1.1)
    swarm(g, rng, [(-3.5, -3.5, 3.6), (0.5, -2.0, 5.0), (4.5, 0.0, 5.6)], max(n // 8, 2), 0.8)
