"""Tests of the grown things (A11, T2183): game/pack/growth/<room>.glb (growth.py) against the room's json, and
game/pack/tree.glb (tree.py). A root's limb is drawn within 3 cm of its solid box at its solid w; a thicket cut stays
inside 40 k triangles, the tree inside 30 k."""
import glob
import json
import os
import sys
import unittest

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import pack  # noqa: E402

PACK = os.path.join(HERE, "..", "..", "game", "pack")
NEAR, LIMB = 0.03, 4  # a limb's first parts: its core and three strands
ROOM, TREE = 40_000, 30_000


def grown():
    return sorted(os.path.basename(f)[:-4] for f in glob.glob(os.path.join(PACK, "growth", "*.glb")))


class Growth(unittest.TestCase):
    def test_a_room_with_roots_is_grown(self):
        self.assertIn("thicket", grown())

    def test_limb_in_its_box(self):
        for rid in grown():
            with open(os.path.join(PACK, "rooms", rid + ".json")) as fh:
                bodies = [b for b in json.load(fh)["bodies"] if b["kind"] == "root"]
            lofts = {lo.name: lo for lo in pack.read(os.path.join(PACK, "growth", rid + ".glb"))[0]}
            self.assertTrue(bodies)
            for b in bodies:
                lo4, hi4 = np.array(b["boxes"][0][0]), np.array(b["boxes"][0][1])
                loft = lofts[b["lofts"][0]]
                for w in (lo4[3], 0.5 * (lo4[3] + hi4[3]), hi4[3]):
                    V = pack.cut(loft, w)[0][:len(loft.part)][loft.part < LIMB]
                    self.assertGreater(len(V), 0)
                    out = max((lo4[:3] - V).max(), (V - hi4[:3]).max())
                    self.assertLessEqual(out, NEAR, "%s %s at w %.2f" % (rid, loft.name, w))
                    self.assertGreater(np.ptp(V, axis=0).max(), 0.9 * (hi4[:3] - lo4[:3]).max(), "%s fills its box" % loft.name)

    def test_room_budget(self):
        for rid in grown():
            lofts = pack.read(os.path.join(PACK, "growth", rid + ".glb"))[0]
            self.assertLessEqual(sum(len(lo.tris) for lo in lofts), ROOM, rid)

    def test_tree_budget(self):
        lofts = pack.read(os.path.join(PACK, "tree.glb"))[0]
        self.assertEqual([lo.name for lo in lofts], ["tree", "seed"])
        self.assertLessEqual(sum(len(lo.tris) for lo in lofts), TREE)


if __name__ == "__main__":
    unittest.main()
