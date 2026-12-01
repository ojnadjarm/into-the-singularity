"""Tests of the packs export.py writes (T2113): each pack's cut is the exact 4D cut, the hall fits its budgets."""
import os
import subprocess
import sys
import unittest

import numpy as np
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import pack  # noqa: E402
import slicer as S  # noqa: E402

PACKS = os.path.join(HERE, "..", "..", "game", "pack")
WS = (0.0, 0.4, 0.8)
TOL = 1e-3  # m


def closest(p, a, b, c):
    """Distance from points p to triangles (a, b, c), row by row (Ericson's closest point on a triangle)."""
    ab, ac, ap = b - a, c - a, p - a
    d1, d2 = (ab * ap).sum(1), (ac * ap).sum(1)
    bp = p - b
    d3, d4 = (ab * bp).sum(1), (ac * bp).sum(1)
    cp = p - c
    d5, d6 = (ab * cp).sum(1), (ac * cp).sum(1)
    va, vb, vc = d3 * d6 - d5 * d4, d5 * d2 - d1 * d6, d1 * d4 - d3 * d2
    den = va + vb + vc
    den = np.where(np.abs(den) > 1e-30, den, 1e-30)
    v, w = vb / den, vc / den
    q = a + ab * v[:, None] + ac * w[:, None]  # inside
    e = lambda x, y, s: x + (y - x) * np.clip(s, 0, 1)[:, None]  # noqa: E731
    sab = d1 / np.maximum(d1 - d3, 1e-30)
    sac = d2 / np.maximum(d2 - d6, 1e-30)
    sbc = (d4 - d3) / np.maximum((d4 - d3) + (d5 - d6), 1e-30)
    out = [(va <= 0) & (d4 - d3 >= 0) & (d5 - d6 >= 0), (vb <= 0) & (d2 >= 0) & (d6 <= 0), (vc <= 0) & (d1 >= 0) & (d3 <= 0)]
    for m, x in zip(out, (e(b, c, sbc), e(a, c, sac), e(a, b, sab))):
        q = np.where(m[:, None], x, q)
    for m, x in (((d1 <= 0) & (d2 <= 0), a), ((d3 >= 0) & (d4 <= d3), b), ((d6 >= 0) & (d5 <= d6), c)):
        q = np.where(m[:, None], x, q)
    return np.linalg.norm(p - q, axis=1)


def distance(P, V, F):
    """Distance from each point P to the triangle mesh (V, F): triangles found by their centres, in size classes."""
    T = V[F]
    cen = T.mean(1)
    rad = np.linalg.norm(T - cen[:, None], axis=2).max(1)
    out = np.full(len(P), np.inf)
    for lo, hi in ((0, 0.05), (0.05, 0.3), (0.3, 2.0), (2.0, 10.0), (10.0, np.inf)):
        m = np.nonzero((rad >= lo) & (rad < hi))[0]
        if not len(m):
            continue
        if np.isinf(hi):
            pi, ti = np.repeat(np.arange(len(P)), len(m)), np.tile(m, len(P))
        else:
            near = cKDTree(cen[m]).query_ball_point(P, hi + TOL)
            pi = np.repeat(np.arange(len(P)), [len(x) for x in near])
            ti = m[np.concatenate([np.asarray(x, np.int64) for x in near])] if len(pi) else np.zeros(0, np.int64)
        if len(pi):
            d = closest(P[pi], T[ti, 0], T[ti, 1], T[ti, 2])
            np.minimum.at(out, pi, d)
    return out


def sample(V, F, n, rng):
    """n points on the mesh, by area."""
    T = V[F]
    area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1)
    i = rng.choice(len(F), n, p=area / area.sum())
    r1, r2 = rng.random(n), rng.random(n)
    s = np.sqrt(r1)
    return T[i, 0] * (1 - s)[:, None] + T[i, 1] * (s * (1 - r2))[:, None] + T[i, 2] * (s * r2)[:, None]


def mesh(parts):
    V, F, off = [], [], 0
    for v, f in parts:
        V.append(v), F.append(f + off)
        off += len(v)
    return (np.vstack(V), np.vstack(F)) if V else (np.zeros((0, 3)), np.zeros((0, 3), np.int64))


def gap(a, b, rng, n=1000):
    """The larger of the two ways' greatest distance, on n points sampled each way."""
    return max(distance(sample(*a, n, rng), *b).max(), distance(sample(*b, n, rng), *a).max())


class Cut(unittest.TestCase):
    """Each pack cut at w 0, 0.4, 0.8 is slicer.cut of the bodies it holds, within 1 mm on 1,000 points."""

    def check(self, name):
        lofts, tets = pack.read(os.path.join(PACKS, name + ".glb"))
        rng = np.random.default_rng(5)
        moving = [lo for lo in lofts if len(lo.ws) > 1]
        self.assertTrue(moving)
        for w in WS:
            sl = S.Slice(w)
            ours = mesh([pack.cut(lo, w) for lo in lofts] + [S.cut(pack.tet_body(t), sl)[:2] for t in tets])
            exact = mesh([S.cut(pack.body(lo), sl)[:2] for lo in lofts] + [S.cut(S.Body(t.P, t.T, t.N), sl)[:2] for t in tets])
            self.assertLessEqual(gap(ours, exact, rng), TOL, "%s whole w %.1f" % (name, w))
            ours = mesh([pack.cut(lo, w) for lo in moving])
            exact = mesh([S.cut(pack.body(lo), sl)[:2] for lo in moving])
            self.assertLessEqual(gap(ours, exact, rng), TOL, "%s moving w %.1f" % (name, w))

    def test_chamber(self):
        self.check("chamber")

    def test_hall(self):
        self.check("hall")

    def test_a_loft_keeps_its_last_key_through_its_span_and_tapers_past_it(self):
        V, F = S.box([0, 0, 0], [2, 1, 0.5])
        lo = pack.Loft("tread", "step", True, np.array([0.0, 1.0]), np.array([-2.0, 3.0]), 0.5, np.stack([V, V * [0.5, 1, 1]]), F,
                       np.zeros((8, 3)), np.ones(8), np.zeros(8))
        lo.pairs, lo.tris = pack.split(lo.keys, lo.F)
        rng = np.random.default_rng(1)
        for w in (-2.3, -1.0, 0.6, 2.0, 3.2):
            self.assertLessEqual(gap(pack.cut(lo, w), S.cut(pack.body(lo), S.Slice(w))[:2], rng), TOL, "w %.1f" % w)
        self.assertEqual(len(pack.cut(lo, 3.6)[1]), 0)


class Hall(unittest.TestCase):
    def test_a_cut_of_the_hall_is_at_most_a_million_triangles(self):
        lofts, tets = pack.read(os.path.join(PACKS, "hall.glb"))
        self.assertLessEqual(sum(len(lo.tris) for lo in lofts if lo.drawn) + sum(len(t.T) * 2 for t in tets if t.drawn), 1_000_000)

    def test_the_hall_pack_is_at_most_50_mb(self):
        self.assertLessEqual(os.path.getsize(os.path.join(PACKS, "hall.glb")), 50e6)

    def test_the_packs_are_valid_gltf(self):
        tool = os.path.expanduser("~/.claude/skills/gamedev/scripts/asset-pipeline.sh")
        r = subprocess.run([tool, "--validate"] + [os.path.join(PACKS, n + ".glb") for n in ("chamber", "hall")], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(r.stdout.count("gltf warnings=0"), 2, r.stdout)


if __name__ == "__main__":
    unittest.main()
