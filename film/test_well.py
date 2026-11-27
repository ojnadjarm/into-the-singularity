"""Tests of The Well as an atelier scene (run with the inkwash venv; needs ~/agents/skills/painted-film/scripts)."""
import os
import sys
import unittest

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.expanduser("~/agents/skills/painted-film/scripts"))

from atelier.scene import RULE_EMITTER, rule_of  # noqa: E402
import well  # noqa: E402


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


if __name__ == "__main__":
    unittest.main()
