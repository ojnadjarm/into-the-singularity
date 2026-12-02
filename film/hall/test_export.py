"""Tests of the packs export.py writes (T2113): each pack's cut is the exact 4D cut, the hall fits its budgets, its
lamps' light is baked into its still stone and its roots are drawn by distance (T2180)."""
import os
import subprocess
import sys
import unittest

import numpy as np
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import export  # noqa: E402
import pack  # noqa: E402
import slicer as S  # noqa: E402

PACKS = os.path.join(HERE, "..", "..", "game", "pack")
WS = (0.0, 0.4, 0.8)
TOL = 1e-3  # m
# tools/hall_bench.gd's views: eye, what it looks at, horizontal field of view (16:9)
VIEWS = {"approved": ((9.0, -12.3, 0.5), (-3.0, -2.0, 2.6), 108.29), "foot": ((3.24, -8.5, -0.67), (-1.0, -8.5, 0.0), 90.0),
         "top": ((0.02, -8.5, 1.53), (-4.0, -2.0, 3.0), 90.0)}
NEAR = 12.0  # m: every root this near the camera is drawn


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


def box(lo):
    V = lo.keys.reshape(-1, 3)
    return V.min(0), V.max(0)


def drawn_at(lo, view):
    """Whether the camera of view draws the loft: within its distance (its fade too) and its box in the frustum."""
    eye, at, fov = (np.array(x) if i < 2 else x for i, x in enumerate(view))
    a, b = box(lo)
    if lo.far and np.linalg.norm(eye - (a + b) / 2) > lo.far + export.FADE:
        return False
    f = (at - eye) / np.linalg.norm(at - eye)
    r = np.cross(f, [0, 0, 1.0])
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    th = np.tan(np.radians(fov) / 2)
    tv = th * 9 / 16
    corners = np.array([[x, y, z] for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])]) - eye
    return not any(np.all(corners @ n < 0) for n in (th * f - r, th * f + r, tv * f - u, tv * f + u))


class Hall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lofts, cls.tets = pack.read(os.path.join(PACKS, "hall.glb"))

    def test_at_most_a_million_triangles_are_drawn_at_each_view(self):
        for name, view in VIEWS.items():
            n = sum(len(lo.tris) for lo in self.lofts if lo.drawn and drawn_at(lo, view))
            self.assertLessEqual(n, 1_000_000, name)

    def test_the_pack_holds_at_least_2500_roots(self):
        self.assertGreaterEqual(len(np.unique(np.concatenate([lo.part for lo in self.lofts if lo.name == "root"]))), 2500)

    def test_every_root_within_12_m_of_the_camera_is_drawn(self):
        for lo in self.lofts:
            if lo.name == "root" and lo.far:
                a, b = box(lo)
                self.assertLessEqual(np.linalg.norm(lo.keys - (a + b) / 2, axis=2).max() + NEAR + export.FADE, lo.far + 1e-6)

    def test_only_still_stone_is_baked_and_all_of_it_the_lamps_reach(self):
        P, _, R, _ = export.lamps()
        for lo in self.lofts:
            if lo.light is not None:
                self.assertIn(lo.material, export.BAKED, lo.name)
                self.assertEqual(len(lo.keys), 1, lo.name)
            elif lo.drawn and lo.material in export.BAKED and len(lo.keys) == 1:
                d = np.linalg.norm(lo.keys[0][:, None] - P[None], axis=2)
                self.assertTrue(np.all(d >= R), "%s: the lamps reach it, none baked" % lo.name)

    def test_the_lamps_light_holds_across_each_face(self):
        """Inside each face, the light the shader takes from its corners is the lamps' own within a quarter stop (p99)
        where it shows (0.05 of a lamp's energy at 1 m), within an eighth where it is bright (0.2)."""
        P, E, R, _ = export.lamps()
        rng = np.random.default_rng(3)
        got = []
        for lo in self.lofts:
            if lo.light is None:
                continue
            F = lo.F[rng.random(len(lo.F)) < 0.25]
            T, I = lo.keys[0][F], lo.light[F, :3]
            n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-30)
            b = rng.dirichlet([1, 1, 1], len(F))
            X, J = (T * b[..., None]).sum(1), (I * b[..., None]).sum(1)
            d = P[None] - X[:, None]
            r = np.maximum(np.linalg.norm(d, axis=2), 1e-4)
            att = np.clip(1 - (r / R) ** 4, 0, None) ** 2 / r ** 2
            for side in (n, -n):
                exact = (E * att * np.maximum((d / r[..., None] * side[:, None]).sum(2), 0)).sum(1)
                got.append(np.column_stack([exact, np.maximum((J * side).sum(1), 0)]))
        got = np.vstack(got)
        for shows, stops in ((0.05, 0.25), (0.2, 0.125)):
            m = got[:, 0] > shows
            self.assertGreater(m.sum(), 1000)
            self.assertLessEqual(np.percentile(np.abs(np.log2((got[m, 1] + 1e-4) / got[m, 0])), 99), stops)

    def test_the_hall_pack_is_at_most_80_mb(self):
        self.assertLessEqual(os.path.getsize(os.path.join(PACKS, "hall.glb")), 80e6)

    def test_the_packs_are_valid_gltf(self):
        tool = os.path.expanduser("~/.claude/skills/gamedev/scripts/asset-pipeline.sh")
        r = subprocess.run([tool, "--validate"] + [os.path.join(PACKS, n + ".glb") for n in ("chamber", "hall")], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(r.stdout.count("gltf warnings=0"), 2, r.stdout)


if __name__ == "__main__":
    unittest.main()
