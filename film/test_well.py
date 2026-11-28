"""Tests of The Well as an atelier scene (run with the inkwash venv; needs ~/agents/skills/painted-film/scripts)."""
import os
import sys
import unittest

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.expanduser("~/agents/skills/painted-film/scripts"))

from atelier.scene import RULE_EMITTER, Camera, rule_of  # noqa: E402
import well  # noqa: E402

REF = os.path.expanduser("~/agent-work/motion/T2031/ref/f_0024")  # A3's reference of frame 24 (t 1 s, w 0)
GAP = 0.005  # m: faces nearer than this in depth fight in the reference
_IN = np.array([[1, 1], [2, 1], [1, 2], [4, 1], [1, 4], [2, 2], [3, 3], [5, 2], [2, 5], [6, 1], [1, 6]]) / 8.0


def shared_planes(meshes, gap=GAP):
    """{(ident a, ident b): m2} where faces of two parts lie in one plane within gap, facing the same way."""
    from collections import defaultdict
    T = np.concatenate([np.asarray(m.V, float)[m.F] for m in meshes if len(m.F)])
    I = np.concatenate([np.asarray(m.attrs["ident"])[m.F[:, 0]] for m in meshes if len(m.F)])
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    area = np.linalg.norm(n, axis=1) / 2
    k = area > 1e-6
    T, I, n, area = T[k], I[k], n[k] / (2 * area[k, None]), area[k]
    d = (n * T[:, 0]).sum(1)
    buckets = defaultdict(list)
    for i, key in enumerate(zip(*np.rint(n * 100).astype(np.int64).T, np.floor(d / gap).astype(np.int64))):
        buckets[key].append(i)
    out = defaultdict(float)
    for (a, b, c, kd), idx in buckets.items():
        cand = np.array(idx + buckets.get((a, b, c, kd + 1), []) + buckets.get((a, b, c, kd - 1), []))
        if len(np.unique(I[cand])) < 2:
            continue
        u = np.cross(n[idx[0]], [1.0, 0, 0] if abs(n[idx[0], 0]) < 0.9 else [0, 1.0, 0])
        u /= np.linalg.norm(u)
        v = np.cross(n[idx[0]], u)
        P = np.stack([T[cand] @ u, T[cand] @ v], -1)
        lo, hi = P.min(1), P.max(1)
        for r in range(len(idx)):
            i = idx[r]
            o = (I[cand] != I[i]) & (np.abs(d[cand] - d[i]) < gap) & (n[cand] @ n[i] > 0.9999)
            o &= (lo[:, 0] < hi[r, 0]) & (hi[:, 0] > lo[r, 0]) & (lo[:, 1] < hi[r, 1]) & (hi[:, 1] > lo[r, 1])
            if not o.any():
                continue
            S = _IN[:, :1] * P[r, 0] + _IN[:, 1:] * P[r, 1] + (1 - _IN.sum(1, keepdims=True)) * P[r, 2]
            B = P[o]
            e1, e2 = B[:, 1] - B[:, 0], B[:, 2] - B[:, 0]
            sg = np.sign(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0])
            inside = np.ones((len(S), len(B)), bool)
            for p, q in ((0, 1), (1, 2), (2, 0)):
                e = B[:, q] - B[:, p]
                inside &= (e[:, 0] * (S[:, None, 1] - B[:, p, 1]) - e[:, 1] * (S[:, None, 0] - B[:, p, 0])) * sg > 1e-7
            for j in np.nonzero(inside.any(0))[0]:
                pair = tuple(sorted((int(I[i]), int(I[cand][o][j]))))
                out[pair] += area[i] * inside[:, j].mean() / 2
    return dict(out)


class Well(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.s = well.scene()

    def test_figure_topology_fixed(self):
        """The residents (bearers, flames, banners) keep their vertex count and triangles at every t."""
        first = {m.name: m for m in self.s.meshes(1.0) if m.name.startswith("res_")}
        self.assertIn("res_cloak", first)
        for t in (0.0, 1.46, 3.3, 5.9):
            now = {m.name: m for m in self.s.meshes(t) if m.name.startswith("res_")}
            self.assertEqual(sorted(now), sorted(first))
            for name, m in now.items():
                self.assertEqual(m.V.shape, first[name].V.shape, name)
                np.testing.assert_array_equal(m.F, first[name].F, name)
                np.testing.assert_array_equal(m.attrs["ident"], first[name].attrs["ident"], name)

    def test_emitters_and_presence_have_their_rules(self):
        ms = self.s.meshes(1.0)
        rules = {m.material: set(rule_of(m.attrs["ident"]).tolist()) for m in ms if len(m.V)}
        self.assertEqual(rules["glow"], {RULE_EMITTER})
        for mat, r in rules.items():
            if mat != "glow":
                self.assertEqual(r, {0}, mat)
        self.assertEqual(self.s.materials["flesh"]["rule"], well.RULE_PRESENCE)
        self.assertNotEqual(well.RULE_PRESENCE, RULE_EMITTER)

    def test_no_chains_falls_dust(self):
        mats = {m.material for m in self.s.meshes(1.0) if len(m.V)}
        self.assertFalse(mats & {"water", "dust", "shaft"})
        iron = sum(len(m.F) for m in self.s.meshes(1.0) if m.material == "iron")
        self.assertLess(iron, 20000)  # T2015's iron with its chains: 119628 triangles

    def test_seeds(self):
        """Seeds for the view: unique ids; the hall's keep their places from frame to frame."""
        a, b = (self.s.seeds(t, self.s.camera(t), 12.0) for t in (1.0, 1.0 + 1 / 24))
        self.assertGreater(len(a.id), 1000)
        self.assertEqual(len(np.unique(a.id)), len(a.id))
        common, ia, ib = np.intersect1d(a.id, b.id, return_indices=True)
        hall = (a.ident[ia] & 0xFFFFF) < well.RES_BASE
        self.assertGreater(hall.sum(), 0.5 * len(a.id))
        np.testing.assert_array_equal(a.P[ia][hall], b.P[ib][hall])

    def test_no_two_parts_share_a_plane(self):
        """No two parts of the hall lie in one plane facing the same way where they overlap (they z-fight in the
        reference's ident and lit): on the walk-in (w 0) and as the slide starts. Later in the slide the tiers turn
        through one another and faces cross for a frame (T2044 ZFIGHT.md)."""
        for t in (1.0, 1.5, 2.0, 6.25):
            pairs = shared_planes([m for m in self.s.meshes(t) if not m.name.startswith("res_")])
            self.assertLess(sum(pairs.values()), 1e-3, "t %.2f: %d part pairs, e.g. %s" % (
                t, len(pairs), sorted(pairs.items(), key=lambda kv: -kv[1])[:5]))

    def test_lights_steady(self):
        a, b = self.s.lights(1.0), self.s.lights(1.3)
        self.assertEqual([l.watts for l in a], [l.watts for l in b])

    @unittest.skipUnless(os.path.exists(REF + ".lit.exr"), "needs the reference of frame 24 from T2031")
    def test_w_constant_equals_3d(self):
        """The Well is 4D, and at w 0 it paints like the 3D path it replaces (seed banks on the cut at w 0): its disc
        picture differs from that path's no more than the 3D path differs from itself with other seed ids."""
        import zlib
        import cv2
        from atelier import refio
        from atelier.anchor import SeedBank, concat
        from atelier.four import Scene4D
        from atelier.paint import solve
        sys.path.insert(0, os.path.expanduser("~/agents/skills/painted-film/tests"))
        from disc_medium import DiscMedium
        self.assertIsInstance(self.s, Scene4D)
        ref = refio.load(REF)
        t, size, px, look = ref.meta["t"], (480, 270), 6.0, {"max_px": 48, "size": 1.4, "aspect": 2.5}
        c = ref.camera
        cam = Camera(c.pos, c.R, c.lens_mm, c.sensor_mm, size)
        mats = sorted(well.MATERIALS)

        def three(salt):
            hall = [m for m in self.s.meshes(t) if not m.name.startswith("res_") and len(m.F)]
            banks = [SeedBank(m.V, m.F, mats.index(m.material), m.attrs["ident"], well.DIRECTION.get(m.material, "course"),
                              well.RHO0, zlib.crc32(("hall_" + m.material).encode()) + salt, well.OCTAVES) for m in hall]
            return concat([b.place(m.V, cam, px) for b, m in zip(banks, hall)] + [self.s.residents.seeds(t, cam, px)])

        def paint(seeds):
            img = DiscMedium().composite(solve(ref, seeds, look, size), ref, look, size).astype(np.float32) / 255
            return cv2.GaussianBlur(img, (0, 0), 2.0)

        four, a, b = paint(self.s.seeds(t, cam, px)), paint(three(0)), paint(three(1))
        base = np.abs(a - b).mean()
        self.assertGreater(base, 0)
        self.assertLessEqual(np.abs(four - a).mean(), 1.25 * base)


if __name__ == "__main__":
    unittest.main()
