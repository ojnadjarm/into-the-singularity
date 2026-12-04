"""Tests of the breach (T2322): the rooms' shells cut at their ruin lines (breach.py) against game/pack/rooms/<id>.json."""
import glob
import json
import os
import sys
import unittest

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import breach  # noqa: E402

ROOMS = os.path.join(HERE, "..", "..", "game", "pack", "rooms")


def rooms():
    out = []
    for f in sorted(glob.glob(os.path.join(ROOMS, "*.json"))):
        with open(f) as fh:
            out.append(json.load(fh))
    return out


def stone(boxes):
    return [np.array(b["keys"][0]) for b in boxes if b["material"] == "stone" and len(b["keys"]) == 1]


class TestBreach(unittest.TestCase):
    def test_every_room_is_open(self):
        """A fifth of every shell's plan or more has its roof and upper walls gone."""
        for d in rooms():
            _, L = breach.open_(dict(d, boxes=d["shell"]))
            self.assertGreaterEqual(np.isfinite(L.H).mean(), 0.2, d["id"])

    def test_the_same_each_run(self):
        d = rooms()[0]
        a, b = (breach.open_(dict(d, boxes=d["shell"]))[0] for _ in range(2))
        self.assertEqual(json.dumps(a), json.dumps(b))

    def test_only_cut_never_added(self):
        """Every cut box lies in a box of the shell: the game's colliders (the shell) hold all that is drawn."""
        for d in rooms():
            shell = stone(d["shell"])
            for k in stone(breach.open_(dict(d, boxes=d["shell"]))[0]):
                self.assertTrue(any(np.all(k[0] >= s[0] - 1e-6) and np.all(k[1] <= s[1] + 1e-6) for s in shell), d["id"])

    def test_his_floors_stand(self):
        """Under every tick of the bot's walk the floor he stands on is still a box."""
        for d in rooms():
            cut = stone(breach.open_(dict(d, boxes=d["shell"]))[0])
            for p in d["walk"]:
                if p[6] < 0.5:
                    continue  # on another up
                q = np.array([p[0], p[1], p[2] - 0.05])
                if any(np.all(q >= s[0]) and np.all(q <= s[1]) for s in stone(d["shell"])):
                    self.assertTrue(any(np.all(q >= s[0]) and np.all(q <= s[1]) for s in cut), "%s at %s" % (d["id"], q))

    def test_sheared_walls_keep_a_sill(self):
        """No wall that reached head height is cut under the sill."""
        for d in rooms():
            boxes, L = breach.open_(dict(d, boxes=d["shell"]))
            low = (L.base - breach.RULE["head"] + breach.RULE["sill"]).min()
            self.assertGreaterEqual(L.H.min(), low - 1e-6, d["id"])


if __name__ == "__main__":
    unittest.main()
