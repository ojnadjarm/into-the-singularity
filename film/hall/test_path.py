"""Tests of the played flight's rules (T2074): the route is lawful, and no single cut holds it."""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "path"))
import rules  # noqa: E402


class Route(unittest.TestCase):
    def test_every_step_under_him_is_whole(self):
        for t in np.arange(0.0, rules.DUR + 1e-9, 1 / 24):
            s, w = rules.place(t)
            for i in rules.under(s):
                self.assertEqual(rules.present(i, w), 1.0, "t %.3f s %.2f w %.3f step %d" % (t, s, w, i))

    def test_no_single_cut_holds_the_route(self):
        steps = range(int(rules.S0), int(rules.S1) + 1)
        for w in np.arange(-1.0, 2.0, 0.01):
            self.assertFalse(all(rules.present(i, w) == 1.0 for i in steps), "w %.2f" % w)

    def test_the_slide_is_smooth_and_one_way(self):
        w = np.array([rules.place(t)[1] for t in np.arange(0.0, rules.DUR, 1 / 24)])
        self.assertTrue((np.diff(w) >= 0).all())
        self.assertLess(np.abs(np.diff(w, 2)).max(), 0.002)


if __name__ == "__main__":
    unittest.main()
