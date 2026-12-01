"""Writes test/fixtures/loft_cut.json (and loft_small.glb): film/hall/pack.py's cut at chosen w, the truth
addons/fourd/loft4.gd's CPU cut is tested against (T2118). Run: tools/loft_fixture.sh."""
import json
import os
import sys

import numpy as np

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(GAME, "..", "film"), os.path.join(GAME, "..", "film", "hall")]
import pack  # noqa: E402
import slicer as S  # noqa: E402

FIX = os.path.join(GAME, "test", "fixtures")
SAMPLES = 300


def small():
    """A box with three twisted keys, held past them and tapered: every branch of the cut."""
    V, F = S.box([-1, -1, -1], [1, 1, 1])
    turn = lambda a: np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])  # noqa: E731
    keys = np.stack([V, V @ turn(0.6).T * [1.0, 0.7, 1.3], V + [0.5, 0.0, -0.25]])
    n = len(V)
    lo = pack.Loft("box", "stone", True, np.array([0.0, 1.0, 2.0]), np.array([-1.0, 3.0]), 0.5, keys, F,
                   np.zeros((n, 3)), np.ones(n), np.zeros(n))
    lo.pairs, lo.tris = pack.split(lo.keys, lo.F)
    assert len(lo.pairs), "the twist must split faces"
    return lo


def case(res, lo, w, every):
    V, _ = pack.cut(lo, w)
    idx = np.arange(len(V)) if every else np.unique(np.linspace(0, len(V) - 1, SAMPLES).round().astype(int)) if len(V) else []
    return {"pack": res, "loft": lo.name, "w": w, "count": len(V), "idx": [int(i) for i in idx],
            "pos": [[float(x) for x in V[i]] for i in idx]}


def main():
    lo = small()
    pack.write(os.path.join(FIX, "loft_small.glb"), [lo])
    cases = [case("res://test/fixtures/loft_small.glb", lo, w, True) for w in (-1.6, -1.4, -1.0, -0.5, 0.0, 0.3, 1.0, 1.7, 2.0, 2.5, 3.2, 3.6)]
    lofts, _ = pack.read(os.path.join(GAME, "pack", "chamber.glb"))
    for lo in lofts:
        if lo.name in ("root", "iron"):
            cases += [case("res://pack/chamber.glb", lo, w, False) for w in (-5.0, 0.0, 0.4, 0.8, 2.0, 4.0, 6.5, 7.0)]
    with open(os.path.join(FIX, "loft_cut.json"), "w") as f:
        json.dump({"cases": cases}, f, separators=(",", ":"))
    print("loft_cut.json: %d cases" % len(cases))


if __name__ == "__main__":
    main()
