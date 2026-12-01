"""Tests of the dressed rooms (T2178): game/pack/rooms/<id>.glb (dress.py) against <id>.json (tools/room_boxes.gd).
What he sees is what stops him: below 2.2 m over its floors the dressed cut is solid where the boxes are, within 4 cm;
a cut stays inside 60 k triangles; no face of a stone box is left bare; every span keeps its pieces."""
import glob
import json
import os
import sys
import unittest

import numpy as np
from scipy.spatial import ConvexHull

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import pack  # noqa: E402

ROOMS = os.path.join(HERE, "..", "..", "game", "pack", "rooms")
POINTS, HEAD, NEAR, BUDGET = 500, 2.2, 0.04, 60_000
EPS = 1e-4


def rooms():
    return sorted(os.path.basename(f)[:-5] for f in glob.glob(os.path.join(ROOMS, "*.json")))


class Room:
    """A room's boxes (the json) and its dressed pieces (the glb), each piece a convex solid with its span."""

    def __init__(self, rid):
        with open(os.path.join(ROOMS, rid + ".json")) as fh:
            r = json.load(fh)
        self.id, self.start = rid, np.array(r["start"])
        one = [b for b in r["boxes"] if len(b["keys"]) == 1]
        self.lo = np.array([b["keys"][0][0] for b in one])
        self.hi = np.array([b["keys"][0][1] for b in one])
        self.span = np.array([b["span"] for b in one])
        self.mat = [b["material"] for b in one]
        self.lofts = pack.read(os.path.join(ROOMS, rid + ".glb"))[0]
        self.pieces = []  # (planes, lo, hi, span, core)
        for lo in self.lofts:
            if len(lo.ws) != 1:
                continue
            V = lo.keys[0]
            for p in np.unique(lo.part):
                Q = V[lo.part == p]
                h = ConvexHull(Q).equations
                a, b = Q.min(0), Q.max(0)
                core = len(np.unique(np.round(Q, 5), axis=0)) == 8 and any(
                    np.allclose(a, x, atol=1e-5) and np.allclose(b, y, atol=1e-5) for x, y, m in zip(self.lo, self.hi, self.mat) if m == "stone")
                self.pieces.append((h, a, b, lo.span, core))

    def alive(self, w):
        return (self.span[:, 0] <= w + EPS) & (self.span[:, 1] >= w - EPS)

    def in_boxes(self, P, w):
        m = self.alive(w)
        return np.any(np.all((P[:, None] >= self.lo[m][None] - EPS) & (P[:, None] <= self.hi[m][None] + EPS), axis=2), axis=1)

    def in_pieces(self, P, w):
        out = np.zeros(len(P), bool)
        for h, a, b, s, _ in self.pieces:
            if not s[0] - EPS <= w <= s[1] + EPS:
                continue
            m = ~out & np.all((P >= a - EPS) & (P <= b + EPS), axis=1)
            if m.any():
                out[m] = np.all(P[m] @ h[:, :3].T + h[:, 3] <= 1e-6, axis=1)
        return out

    def hit(self, o, d, w, far):
        """The first piece along o + t d (t in 0..far): whether it is a core, or None for none."""
        best, core = far, None
        for h, a, b, s, c in self.pieces:
            if not s[0] - EPS <= w <= s[1] + EPS:
                continue
            if np.any((np.minimum(o, o + d * far) > b + EPS) | (np.maximum(o, o + d * far) < a - EPS)):
                continue
            t0, t1 = 0.0, far
            for n, k in zip(h[:, :3], h[:, 3]):
                den, num = n @ d, -(n @ o + k)
                if abs(den) < 1e-12:
                    if num < 0:
                        t0, t1 = 1, 0
                        break
                elif den > 0:
                    t1 = min(t1, num / den)
                else:
                    t0 = max(t0, num / den)
            if t0 <= t1 and t0 < best:
                best, core = t0, c
        return core

    def ws(self):
        """Three ws: his start's and the middles of the first two narrow spans (else either side of his)."""
        w0 = float(self.start[3])
        mids = sorted({round(float(s.mean()), 3) for s in self.span if s[1] - s[0] < 100 and round(float(s.mean()), 3) != w0})
        return [w0] + (mids + [w0 - 0.5, w0 + 0.5])[:2]

    def floors(self):
        """Rects (x0 y0 x1 y1 z) he may stand over: each box's top, and his start's floor over the room."""
        out = [(a[0], a[1], b[0], b[1], b[2]) for a, b in zip(self.lo, self.hi)]
        out.append((self.lo[:, 0].min(), self.lo[:, 1].min(), self.hi[:, 0].max(), self.hi[:, 1].max(), self.start[2]))
        return np.array(out)


class TestDress(unittest.TestCase):
    def test_rooms(self):
        self.assertGreaterEqual(len(rooms()), 11, "a json a hub room with lofts (tools/room_boxes.tscn)")
        for rid in rooms():
            self.assertTrue(os.path.isfile(os.path.join(ROOMS, rid + ".glb")), "%s has no dressed pack" % rid)

    def test_solid(self):
        """500 points a room below 2.2 m over its floors, at 3 ws: inside the cut is inside the boxes, within 4 cm."""
        D = np.array([[x, y, z] for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if x or y or z], float)
        D /= np.linalg.norm(D, axis=1, keepdims=True)
        for rid in rooms():
            r = Room(rid)
            rng = np.random.default_rng(2178)
            F = r.floors()
            area = (F[:, 2] - F[:, 0]) * (F[:, 3] - F[:, 1])
            for w in r.ws():
                f = F[rng.choice(len(F), POINTS, p=area / area.sum())]
                P = np.column_stack([rng.uniform(f[:, 0], f[:, 2]), rng.uniform(f[:, 1], f[:, 3]), f[:, 4] + rng.uniform(-0.3, HEAD, POINTS)])
                box, cut = r.in_boxes(P, w), r.in_pieces(P, w)
                bad = np.flatnonzero(box != cut)
                far = [i for i in bad if all(np.all(r.in_boxes(P[i] + D * s, w) == box[i]) for s in (NEAR / 2, NEAR))]
                self.assertFalse(far, "%s at w %.2f: %d of %d points differ further than 4 cm from a box's face, first %s (box %s)" % (
                    rid, w, len(far), POINTS, far and P[far[0]], far and box[far[0]]))

    def test_budget(self):
        for rid in rooms():
            r = Room(rid)
            for w in r.ws():
                n = sum(len(lo.tris) for lo in r.lofts if lo.span[0] <= w <= lo.span[1])
                self.assertLessEqual(n, BUDGET, "%s: %d triangles a cut at w %.2f" % (rid, n, w))

    def test_no_bare_face(self):
        """Points on every stone box's faces where nothing lies outside: the first piece in from 6 cm out is a stone."""
        for rid in rooms():
            r = Room(rid)
            rng = np.random.default_rng(1)
            for w in r.ws()[:1]:
                bare, seen = 0, 0
                for i in np.flatnonzero(r.alive(w)):
                    if r.mat[i] != "stone":
                        continue
                    lo, hi = r.lo[i], r.hi[i]
                    for a in range(3):
                        for s in (-1, 1):
                            if a == 2 and s < 0 and lo[2] <= r.start[2] + 0.01:
                                continue  # it stands on the ground
                            u, v = [x for x in range(3) if x != a]
                            P = np.zeros((8, 3))
                            P[:, a] = hi[a] if s > 0 else lo[a]
                            P[:, u] = rng.uniform(lo[u], hi[u], 8)
                            P[:, v] = rng.uniform(lo[v], hi[v], 8)
                            n = np.zeros(3)
                            n[a] = s
                            for p in P:
                                if r.in_boxes((p + 0.06 * n)[None], w)[0]:
                                    continue
                                seen += 1
                                bare += r.hit(p + 0.06 * n, -n, w, 0.08) is not False
                self.assertGreater(seen, 0, rid)
                self.assertEqual(bare, 0, "%s: %d of %d face points show a bare box" % (rid, bare, seen))

    def test_spans_kept(self):
        """Every stone box's span has its pieces: the lamp's dust finds what is not whole at every w."""
        for rid in rooms():
            r = Room(rid)
            spans = {tuple(np.round(lo.span, 4)) for lo in r.lofts}
            for s, m in zip(r.span, r.mat):
                self.assertIn(tuple(np.round(s, 4)), spans, "%s: no pieces on span %s" % (rid, s))


if __name__ == "__main__":
    unittest.main()
