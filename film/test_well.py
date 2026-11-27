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
            fills = [b.place(m.V, cam, px) for b, m in zip(banks, hall)]
            fills = [type(f)(*(getattr(f, k)[f.kind == 0] for k in f.__dataclass_fields__)) for f in fills]  # marks: B2
            return concat(fills + [self.s.residents.seeds(t, cam, px)])

        def paint(seeds):
            img = DiscMedium().composite(solve(ref, seeds, look, size), ref, look, size).astype(np.float32) / 255
            return cv2.GaussianBlur(img, (0, 0), 2.0)

        four, a, b = paint(self.s.seeds(t, cam, px)), paint(three(0)), paint(three(1))
        base = np.abs(a - b).mean()
        self.assertGreater(base, 0)
        self.assertLessEqual(np.abs(four - a).mean(), 1.25 * base)


if __name__ == "__main__":
    unittest.main()
