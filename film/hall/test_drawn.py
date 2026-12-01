"""Tests of what is drawn on the wide hall (run with the inkwash venv): its lines are a pure function of t."""
import os
import sys
import unittest

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "wide"), HERE, os.path.dirname(HERE), os.path.expanduser("~/agents/skills/painted-film/scripts")]

import drawn  # noqa: E402
import geo as G  # noqa: E402

BAYS = [G.Fr(G.rotz(k * np.pi / 2), [0.0, 13.0, 7.0 * k]) for k in range(2)]
LAMP = (G.Fr(t=[1.0, 2.0, 5.0]), 1.0, (np.array([1.0, 2.0, 21.0]), np.array([1.0, 2.0, 5.0])), np.array([1.0, 2.0, 4.68]), np.array([0.0, 0.0, 1.0]))
SHAFT = (np.array([2.0, 5.0, 21.0]), np.array([-1.65, -2.6, 3.5]), 3.4)


def at(t):
    return drawn.lines(BAYS, [LAMP], SHAFT, [2.6, 3.8, 21.0], t)


class Drawn(unittest.TestCase):
    def test_lines_pure(self):
        """The same t gives the same lines whatever was asked before; only dust moves with t, a little a frame."""
        a = at(1.0)
        at(7.3)
        b, c = at(1.0), at(1.0 + 1 / 24)
        for k in ("A", "B", "key", "flow", "tone", "width_m"):
            np.testing.assert_array_equal(getattr(a, k), getattr(b, k))
        self.assertEqual(len(np.unique(a.key)), len(a.key))
        np.testing.assert_array_equal(a.key, c.key)
        moved = np.abs(c.A - a.A).max(1) > 0
        self.assertEqual(moved.sum(), drawn.DUST_N)
        self.assertTrue((a.single[moved] > 0).all())
        self.assertLess(np.linalg.norm(c.A - a.A, axis=1).max(), 0.02)
        self.assertEqual(((c.flow - a.flow) > 0).sum(), 3)  # the trickle's strands run on


if __name__ == "__main__":
    unittest.main()
