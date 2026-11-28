"""Tests of the hall designs (run with the inkwash venv): no two parts of a design share a plane."""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, os.path.expanduser("~/agents/skills/painted-film/scripts"))

import stage  # noqa: E402
from test_well import shared_planes  # noqa: E402


class Designs(unittest.TestCase):
    def test_no_two_parts_share_a_plane(self):
        for name in "abc":
            s = stage.Hall(name, tiers=(0, 1), walls=(0, 1), flights=(0, 9))  # two tiers, a corner, two flights
            s.log = False
            pairs = shared_planes([m for m in s.meshes(3.5) if not m.name.startswith("res_")])
            self.assertLess(sum(pairs.values()), 1e-3, "%s: %d part pairs, e.g. %s" % (
                name, len(pairs), sorted(pairs.items(), key=lambda kv: -kv[1])[:8]))


if __name__ == "__main__":
    unittest.main()
