"""Writes the game's packs from the approved hall (hall/wide, T2063): game/pack/chamber.glb (one bay, the climbed
flight, the great trunk, a tesseract) and game/pack/hall.glb (the whole hall, its roots thinned to fit BUDGET);
game/pack/chamber.json: the chamber's colliders for addons/fourd/space4.gd (T2134); game/pack/tree.glb and tree.json
(tree.py; --tree: those alone)."""
import importlib.util
import json
import os
import sys
import time

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import pack  # noqa: E402
import route  # noqa: E402
import slicer as S  # noqa: E402
import tree  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "game", "pack")
BUDGET = 1_000_000  # triangles in a cut of the whole hall (T2153: 700 k kept 47 roots)
BESIDE = ("ghost", "mist")  # what lies beside the cut: it shades and hazes, it is not drawn
BAY = (np.array([-7.0, -14.5, -6.5]), np.array([9.0, -1.0, 8.0]))  # the chamber's box: the bearer's bay and the flight he climbed
TESSERACT = (np.array([1.5, -6.0, 1.0, 0.4]), 0.5)  # its centre (w last) and half size
CELL, CHUNKED = 8.0, 20_000  # m; static lofts over this many triangles go to the hall in chunks of a CELL grid (T2124)
SOLID = ("step", "stone")  # materials one stands on or is stopped by


def hall():
    """The approved hall's 4D bodies by material."""
    spec = importlib.util.spec_from_file_location("wide_scene", os.path.join(HERE, "wide", "scene.py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.scene().bodies


def weld(lo):
    """The loft with vertices that match in every key and attribute made one (flat faces share their corners)."""
    rows = np.column_stack([lo.keys.transpose(1, 0, 2).reshape(len(lo.uv), -1), lo.uv, lo.tone, lo.part])
    _, first, inv = np.unique(rows, axis=0, return_index=True, return_inverse=True)
    order = np.argsort(first)
    rank = np.empty_like(order)
    rank[order] = np.arange(len(order))
    keep = first[order]
    out = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, lo.keys[:, keep], rank[inv.ravel()][lo.F], lo.uv[keep], lo.tone[keep], lo.part[keep])
    out.pairs, out.tris = pack.split(out.keys, out.F)
    return out


def subset(lo, faces):
    """The loft with only these faces and the vertices they use."""
    F = lo.F[faces]
    used, inv = np.unique(F, return_inverse=True)
    out = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, lo.keys[:, used], inv.reshape(-1, 3),
                    lo.uv[used], lo.tone[used], lo.part[used])
    out.pairs, out.tris = pack.split(out.keys, out.F)
    return out


def chunks(lo, cell=CELL):
    """The loft as one loft a grid cell its faces' centres fall in: Godot culls each by its own box."""
    c = np.floor(lo.keys[0][lo.F].mean(1) / cell).astype(np.int64)
    which = np.unique(c, axis=0, return_inverse=True)[1].ravel()
    return [subset(lo, which == i) for i in range(which.max() + 1)]


def tubes(lo):
    """Each root tube (rings of s points, then its two ends; roots.tube): first vertex, sides, rings, mean radius."""
    out = []
    _, first, count = np.unique(lo.part, return_index=True, return_counts=True)
    for i, c in sorted(zip(first, count)):
        V = lo.keys[0, i:i + c]
        s = next(s for s in (3, 4, 5, 6, 7, 8, 9, 16, 24, 48) if (c - 2) % s == 0 and np.allclose(V[:s].mean(0), V[-2], atol=1e-6))
        R = V[:-2].reshape(-1, s, 3)
        out.append((i, s, len(R), float(np.linalg.norm(R - R.mean(1)[:, None], axis=2).mean())))
    return out


def tube_faces(m, s):
    """roots.tube's faces for m rings of s points and the two ends."""
    k, i = np.meshgrid(np.arange(m - 1), np.arange(s), indexing="ij")
    a, b, c, d = k * s + i, k * s + (i + 1) % s, (k + 1) * s + i, (k + 1) * s + (i + 1) % s
    F = np.stack([np.stack([a, b, d], -1), np.stack([a, d, c], -1)], 2).reshape(-1, 3)
    i = np.arange(s)
    b0, b1, last = m * s, m * s + 1, (m - 1) * s
    return np.vstack([F, np.column_stack([np.full(s, b0), (i + 1) % s, i]), np.column_stack([np.full(s, b1), last + i, last + (i + 1) % s])])


def thin(lo, budget):
    """The roots, thinned: hair goes; every other ring and half the sides (the great trunk whole), the thin ones
    (under 9 sides) three sides and open ends, the thinnest every third ring; then the thickest first while their cut
    fits the budget."""
    pieces = []
    for i, s, m, r in tubes(lo):
        if s == 3:
            continue
        rings = np.arange(m) if s == 48 else np.unique(np.append(np.arange(0, m, 3 if s == 5 else 2), m - 1))
        sides = np.arange(s) if s == 48 else np.unique(np.round(np.linspace(0, s, 3 if s < 9 else -(-s // 2), endpoint=False)).astype(int))
        keep = np.append((i + rings[:, None] * s + sides[None]).ravel(), [i + m * s, i + m * s + 1])
        f = tube_faces(len(rings), len(sides))
        pieces.append((r, keep, f[:-2 * len(sides)] if s < 9 else f))
    pieces.sort(key=lambda p: -p[0])
    V, F, off, used = [], [], 0, 0
    for r, keep, f in pieces:
        pairs, tris = pack.split(lo.keys[:, keep], f)
        if used + len(tris) > budget:
            break
        V.append(keep), F.append(f + off)
        off, used = off + len(keep), used + len(tris)
    keep = np.concatenate(V)
    out = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, lo.keys[:, keep], np.vstack(F), lo.uv[keep], lo.tone[keep], lo.part[keep])
    out.pairs, out.tris = pack.split(out.keys, out.F)
    print("roots thinned: %d of %d tubes, %d triangles a cut, the thinnest %.3f m" % (len(V), len(pieces), len(out.tris), pieces[len(V) - 1][0]))
    return out


def tesseract():
    V, F = S.box([-1, -1, -1], [1, 1, 1])
    b = S.loft([V, V], [-1, 1], F, caps=True)
    c, h = TESSERACT
    P = b.P * h + c
    n = len(P)
    return pack.Tet("tesseract", "iron", True, P, b.T, b.N, np.zeros((n, 3)), np.ones(n), np.zeros(n))


def colliders(lofts, tets):
    """Boxes (x0 y0 z0 w0 x1 y1 z1 w1): each piece of a held solid loft that is an axis-aligned box, a step piece that is
    not one (flagstones that touch) as its bounding box unless flat (a face the chamber's bounds cut off), each tet
    body's 4D bounding box (the tesseract is one)."""
    out = []
    for lo in lofts:
        if not lo.drawn or lo.material not in SOLID or not np.allclose(lo.keys, lo.keys[:1]):
            continue
        _, pid = np.unique(np.round(lo.keys[0], 6), axis=0, return_inverse=True)
        pid = pid.ravel()
        F, n = pid[lo.F], pid.max() + 1
        P = np.zeros((n, 3))
        P[pid] = lo.keys[0]
        edges = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
        lab = connected_components(coo_matrix((np.ones(len(edges)), edges.T), (n, n)), directed=False)[1]
        for c in np.unique(lab[F[:, 0]]):
            E = edges[lab[edges[:, 0]] == c]
            Q = P[np.unique(E)]
            a, b = Q.min(0), Q.max(0)
            box = len(Q) == 8 and np.all(np.isclose(Q, a) | np.isclose(Q, b))
            if box or (lo.material == "step" and (b - a).min() > 0.01):
                out.append([*a, lo.span[0], *b, lo.span[1]])
    for t in tets:
        out.append([*t.P.min(0), *t.P.max(0)])
    return {"boxes": [[round(float(x), 6) for x in b] for b in out]}


def main():
    t0 = time.time()
    os.makedirs(OUT, exist_ok=True)
    tree.write(OUT)  # M9: the tree Sow plants (T2171)
    if "--tree" in sys.argv:
        return
    bodies = hall()
    print("hall built %.1f s" % (time.time() - t0))
    lofts = [weld(lo) for name, b in sorted(bodies.items()) for lo in pack.lofts_of(b, name, name, name not in BESIDE)]
    os.makedirs(OUT, exist_ok=True)
    for f in ("chamber.glb", "hall.glb"):  # Godot reads packs raw, never imports them, and ships them as they are
        with open(os.path.join(OUT, f + ".import"), "w") as fh:
            fh.write('[remap]\n\nimporter="keep"\n')
    chamber = []
    for lo in lofts:
        if lo.name == "root" or lo.name in BESIDE:
            great = [i for i, s, m, r in tubes(lo) if s == 48] if lo.name == "root" else []
            faces = np.isin(lo.part[lo.F[:, 0]], lo.part[great]) if great else np.ones(len(lo.F), bool)
        else:
            inside = np.all((lo.keys[0] >= BAY[0]) & (lo.keys[0] <= BAY[1]), axis=1)
            faces = inside[lo.F].all(1)
        if faces.any():
            chamber.append(subset(lo, faces))
    chamber = [subset(lo, route.keep(lo)) for lo in chamber] + route.pieces()  # L0: the chamber's 4D route (T2144)
    if "--hall" not in sys.argv:  # the chamber pack as it is
        pack.write(os.path.join(OUT, "chamber.glb"), chamber, [tesseract()])
        with open(os.path.join(OUT, "chamber.json"), "w") as f:
            json.dump(colliders(chamber, [tesseract()]), f)
    if "--chamber" in sys.argv:  # the hall pack as it is
        return
    rest = sum(len(lo.tris) for lo in lofts if lo.drawn and lo.name != "root")
    whole = [thin(lo, BUDGET - rest) if lo.name == "root" else lo for lo in lofts]
    whole = [c for lo in whole for c in (chunks(lo) if lo.drawn and (len(lo.ws) == 1 or lo.name == "root") and len(lo.tris) > CHUNKED else [lo])]
    pack.write(os.path.join(OUT, "hall.glb"), whole)
    for name, ls in (("chamber", chamber), ("hall", whole)):
        p = os.path.join(OUT, name + ".glb")
        print("%s: %.1f MB, %d triangles a cut (%d drawn), %s" % (
            name, os.path.getsize(p) / 1e6, sum(len(lo.tris) for lo in ls), sum(len(lo.tris) for lo in ls if lo.drawn),
            ", ".join("%s %d%s" % (n, sum(len(lo.tris) for lo in ls if lo.name == n), " in %d" % c if c > 1 else "")
                      for n, c in zip(*np.unique([lo.name for lo in ls], return_counts=True)))))
    print("export %.1f s" % (time.time() - t0))


if __name__ == "__main__":
    main()
