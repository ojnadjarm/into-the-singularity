"""Tests of the ruin kit (T2307, ruin.py): its makers are closed convex solids, a figure has no face, wear never bares
the box behind a stone, what lies where he walks stays within the relief, and the rule is the same each run."""
import os
import sys
import unittest

import numpy as np
from scipy.spatial import ConvexHull

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import geo as G  # noqa: E402
import kit  # noqa: E402
import ruin  # noqa: E402


def makers(rng):
    """Every maker's pieces, by its name."""
    out = {"lancet": ruin.lancet(rng, gone=0.2), "respond": ruin.respond(rng, 1.4), "strip": ruin.strip(rng, 2.2),
           "corbel_table": ruin.corbel_table(rng, 2.6), "string": ruin.string(rng, 2.6), "tendrils": ruin.tendrils(rng, 5, 1.5),
           "teeth": ruin.teeth(rng, 3.0), "pebbles": ruin.pebbles(rng, 4, 2.0), "nosing": ruin.nosing(rng, 2.6),
           "ashlar": ruin.ashlar(rng, 2.6, 0.5)}
    for state in ("whole", "headless", "stump"):
        out["aedicule " + state] = ruin.aedicule(rng, state=state)
    for end in ("hook", "hoop", "cage", "stone", "none"):
        out["chain " + end] = ruin.chain(rng, 1.6, end)
    for kind in ("arch", "stair", "column"):
        out["chunk " + kind] = ruin.chunk(rng, kind)
    return out


def stairs():
    """Five steps up a wall: boxes x0 y0 z0 w0 x1 y1 z1 w1."""
    steps = [[0.3 * i, 0.0, 0.18 * i - 0.5, -60.0, 0.3 * i + 0.33, 2.6, 0.18 * (i + 1), 60.0] for i in range(5)]
    return steps + [[-0.5, 2.6, -0.5, -60.0, 4.0, 3.0, 5.0, 60.0]]


class Makers(unittest.TestCase):
    def test_every_piece_is_a_closed_solid_with_its_faces_outward(self):
        for name, made in makers(np.random.default_rng(1)).items():
            self.assertTrue(made, name)
            for mat, V, F, tone, kind in made:
                V, F = kit.outward(np.asarray(V, float), np.asarray(F))  # as Room.add lays it
                E = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
                _, pid = np.unique(np.round(V, 7), axis=0, return_inverse=True)
                E = pid.ravel()[E]
                E = E[E[:, 0] != E[:, 1]]
                fwd = {(a, b) for a, b in E}
                self.assertTrue(all((b, a) in fwd for a, b in fwd), "%s %s: an open edge" % (name, kind))
                vol = np.einsum("ij,ij->i", V[F[:, 0]], np.cross(V[F[:, 1]], V[F[:, 2]])).sum() / 6
                self.assertGreater(vol, -1e-9, "%s %s: inside out" % (name, kind))  # a far link is a flat plate

    def test_a_figure_has_no_face(self):
        """Over its shoulders a whole figure is its cowl and the one dark hollow in it: nothing else is modelled there."""
        for seed in range(20):
            rng = np.random.default_rng(seed)
            h = rng.uniform(1.0, 1.3)
            made = ruin.figure(rng, h, "whole", fine=True)
            head = [(mat, V) for mat, V, F, tone, kind in made[1:] if np.asarray(V)[:, 2].mean() > 0.8 * h]
            self.assertEqual([mat for mat, _ in head], ["dark"])
            self.assertGreater(np.ptp(head[0][1][:, 0]), 0.08 * h / 1.3)  # a hollow as wide as the cowl's mouth: no eye, no mouth

    def test_wear_never_bares_the_face_behind_a_stone(self):
        rng = np.random.default_rng(2)
        n, c = np.array([0.0, 1.0, 0.0]), np.zeros(3)
        V, _ = G.box([0, 0, 0], [0.6, 0.03, 0.3])
        for _ in range(200):
            for worn in (ruin.chip, ruin.spall):
                got = worn(V, n, c, rng)
                if got is None:
                    continue
                bed = got[0][got[0][:, 1] < 0.0021][:, [0, 2]]
                self.assertAlmostEqual(ConvexHull(bed).volume, 0.6 * 0.3, places=6)
            self.assertGreaterEqual(ruin.sink(V, n, c)[0][:, 1].max(), 0.003 - 1e-9)

    def test_what_lies_where_he_walks_is_within_the_relief(self):
        rng = np.random.default_rng(3)
        for _ in range(20):
            for made in (ruin.nosing(rng, 2.6), ruin.ashlar(rng, 2.6, 0.5), ruin.strip(rng, 2.2)):
                self.assertLessEqual(max(np.asarray(V)[:, 1].max() for _, V, _, _, _ in made), ruin.RELIEF + 1e-9)


class Over(unittest.TestCase):
    def setUp(self):
        self.lofts, self.count = ruin.over("ruin", stairs(), (0.1, 1.3, 0.18, 0.0), rule={"cut": 9000})

    def test_every_step_gets_its_nose_and_the_bare_faces_their_ashlar(self):
        self.assertGreaterEqual(self.count.get("nosing", 0), 5)
        self.assertGreater(self.count.get("ashlar", 0), 10)

    def test_it_stays_inside_its_triangles(self):
        self.assertLessEqual(sum(len(lo.tris) for lo in self.lofts), 9000)

    def test_its_lofts_are_named_for_the_packs_to_know(self):
        self.assertTrue(all(lo.name.startswith("ruin") for lo in self.lofts))

    def test_small_pieces_are_not_drawn_far_off(self):
        """Each loft's distance counts from its own box's centre: its pieces within the rule's m of it are drawn."""
        for lo in self.lofts:
            V = lo.keys[0]
            r = np.linalg.norm(V - (V.min(0) + V.max(0)) / 2, axis=1).max()
            self.assertGreaterEqual(lo.far - r, ruin.RULE["small"] - 1e-5)
            self.assertLessEqual(lo.far - r, ruin.RULE["far"] + 1e-5)

    def test_nothing_stands_over_a_step_past_the_relief(self):
        """Up to his head over each tread, clear of the wall's own relief and the next step's."""
        B = np.array(stairs()[:5])
        for lo in self.lofts:
            V = lo.keys[0]
            for b in B:
                over = np.all((V[:, :2] > b[:2] + 0.05) & (V[:, :2] < b[4:6] - 0.05), axis=1) & (V[:, 2] > b[6]) & (V[:, 2] < b[6] + ruin.HEAD)
                over &= V[:, 0] < b[0] + 0.25
                self.assertLessEqual((V[over, 2] - b[6]).max(initial=0.0), ruin.RELIEF + 0.005)

    def test_the_rule_lays_the_same_each_run(self):
        again, count = ruin.over("ruin", stairs(), (0.1, 1.3, 0.18, 0.0), rule={"cut": 9000})
        self.assertEqual(count, self.count)
        for a, b in zip(self.lofts, again):
            np.testing.assert_array_equal(a.keys, b.keys)


if __name__ == "__main__":
    unittest.main()
