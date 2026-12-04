"""Tests of the fortress (T2318, fortress.py): every design has a cheaper far level, the rule hangs its share about every
room clear of the room's boxes, the same each run, and the written book is the rule's."""
import json
import os
import sys
import unittest

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import fortress  # noqa: E402
import pack  # noqa: E402

with open(os.path.join(fortress.PACK, "fortress.json")) as fh:
    BOOK = json.load(fh)
# Triangles a room's far masses may come to, all drawn at once.
FAR = 120000


class TestFortress(unittest.TestCase):
    def test_designs(self):
        self.assertEqual(len(BOOK["designs"]), sum(n for _, n in fortress.DESIGNS))
        names = {lo.name.rsplit("_", 2)[0] for lo in pack.read(os.path.join(fortress.PACK, "fortress.glb"))[0]}
        self.assertEqual(names, set(BOOK["designs"]))
        for name, d in BOOK["designs"].items():
            self.assertLess(d["tris"][1], 0.6 * d["tris"][0], "%s: its far level is no cheaper" % name)
            self.assertGreater(d["r"], 4.0, "%s is no mass" % name)

    def test_every_room(self):
        rooms = fortress.rooms()
        self.assertEqual(set(BOOK["rooms"]), set(rooms))
        want = sum(r["n"] for r in fortress.RULE["rings"])
        for rid, ps in BOOK["rooms"].items():
            self.assertGreaterEqual(len(ps), 0.8 * want, "%s: %d placings" % (rid, len(ps)))
            self.assertGreaterEqual(len({BOOK["designs"][p["design"]]["kind"] for p in ps}), 6, "%s: one kind over and over" % rid)
            far = sum(BOOK["designs"][p["design"]]["tris"][1] for p in ps)
            self.assertLessEqual(far, FAR, "%s: %d far triangles" % (rid, far))

    def test_clear(self):
        """No placing's ball comes within the rule's clear of a box of its room."""
        for rid, (boxes, _) in fortress.rooms().items():
            b = np.asarray(boxes, float)
            for p in BOOK["rooms"][rid]:
                r = BOOK["designs"][p["design"]]["r"] * np.linalg.norm(p["basis"][0])
                at = np.array(p["at"])
                gap = np.linalg.norm(np.maximum(np.maximum(b[:, :3] - at, at - b[:, 4:7]), 0.0), axis=1).min()
                self.assertGreaterEqual(gap, 0.6 * r + fortress.RULE["clear"] - 0.01, "%s: %s at %s" % (rid, p["design"], p["at"]))

    def test_same_each_run(self):
        for rid, (boxes, eyes) in fortress.rooms().items():
            self.assertEqual(fortress.place(rid, boxes, eyes, BOOK["designs"]), BOOK["rooms"][rid], rid)


if __name__ == "__main__":
    unittest.main()
