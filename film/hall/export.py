"""Writes the game's packs from the approved hall (hall/wide, T2063): game/pack/chamber.glb (one bay, the climbed
flight, the great trunk, a tesseract) and game/pack/hall.glb (the whole hall, the rig's lamps baked into its still
stone, its roots thinned and drawn by distance);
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
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import pack  # noqa: E402
import route  # noqa: E402
import ruin  # noqa: E402
import slicer as S  # noqa: E402
import tree  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "game", "pack")
BESIDE = ("ghost", "mist")  # what lies beside the cut: it shades and hazes, it is not drawn
BAY = (np.array([-7.0, -14.5, -6.5]), np.array([9.0, -1.0, 8.0]))  # the chamber's box: the bearer's bay and the flight he climbed
TESSERACT = (np.array([1.5, -6.0, 1.0, 0.4]), 0.5)  # its centre (w last) and half size
CELL, CHUNKED = 8.0, 20_000  # m; static lofts over this many triangles go to the hall in chunks of a CELL grid (T2124)
SOLID = ("step", "stone")  # materials one stands on or is stopped by
RIG = os.path.join(OUT, "rig.json")
REACH = 0.35  # m a lamp of 1 W lights, by the root of its watts (rig4.gd's REACH)
BAKED = ("stone", "step", "cloak", "wood")  # the same at every w: the lamps' light is baked into them (T2180); not iron: its cages sit between lamp and flame, lit from both sides
FINE, LEAST = 0.4, 0.04  # an edge near a lamp splits while longer than FINE of its distance to it and LEAST m
ROOTS = ((0.1, 0.0, CELL), (0.03, 25.0, CELL / 2), (0.0, 12.0, CELL / 2))  # roots of r m or more: drawn within m (0: always), in cells of m
FADE = 2.0  # m over which a root chunk fades out past its distance (loft4.gd's FADE)
RUIN = {"chamber": ((7.6, -8.5, -4.6, 0.0), {"cut": 18_000, "adrift": 14, "eyes": [(7.6, -8.5, -4.6, 1.4), (-1.0, -8.5, -0.02, 1.4)]}),  # the ruin kit over each pack's boxes (T2307): from his start, its rule
        "hall": ((9.0, -12.3, 0.5, 3.2), {"cut": 16_000, "adrift": 14, "treads": 150, "chains": 3, "cell": 8.0})}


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
    out = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, lo.keys[:, keep], rank[inv.ravel()][lo.F], lo.uv[keep], lo.tone[keep], lo.part[keep], far=lo.far)
    out.pairs, out.tris = pack.split(out.keys, out.F)
    return out


def subset(lo, faces):
    """The loft with only these faces and the vertices they use."""
    F = lo.F[faces]
    used, inv = np.unique(F, return_inverse=True)
    out = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, lo.keys[:, used], inv.reshape(-1, 3),
                    lo.uv[used], lo.tone[used], lo.part[used], far=lo.far)
    if lo.light is not None and np.any(lo.light[used, :3]):
        out.light, out.lamp = lo.light[used], lo.lamp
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


def thin(lo):
    """The roots, thinned, as one loft a thickness class of ROOTS (far: its distance): hair goes; every other ring and
    half the sides (the great trunk whole), the thin ones (under 9 sides) three sides and open ends, the thinnest every
    third ring."""
    pieces = []
    for i, s, m, r in tubes(lo):
        if s == 3:
            continue
        rings = np.arange(m) if s == 48 else np.unique(np.append(np.arange(0, m, 3 if s == 5 else 2), m - 1))
        sides = np.arange(s) if s == 48 else np.unique(np.round(np.linspace(0, s, 3 if s < 9 else -(-s // 2), endpoint=False)).astype(int))
        keep = np.append((i + rings[:, None] * s + sides[None]).ravel(), [i + m * s, i + m * s + 1])
        f = tube_faces(len(rings), len(sides))
        pieces.append((r, keep, f[:-2 * len(sides)] if s < 9 else f))
    out, top = [], np.inf
    for least, far, _ in ROOTS:
        V, F, off = [], [], 0
        for r, keep, f in pieces:
            if least <= r < top:
                V.append(keep), F.append(f + off)
                off += len(keep)
        top = least
        keep = np.concatenate(V)
        c = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, lo.keys[:, keep], np.vstack(F), lo.uv[keep], lo.tone[keep], lo.part[keep], far=far)
        c.pairs, c.tris = pack.split(c.keys, c.F)
        out.append(c)
        print("roots of %.2f m or more: %d tubes, %d triangles a cut, drawn %s" % (least, len(V), len(c.tris), "within %g m" % far if far else "always"))
    return out


def reach(lo):
    """The root chunk drawn out to its class's distance from any of its points: far counts from its box's centre."""
    if lo.far:
        box = np.array([lo.keys.reshape(-1, 3).min(0), lo.keys.reshape(-1, 3).max(0)])
        lo.far += np.linalg.norm(lo.keys - box.mean(0), axis=2).max() + FADE
    return lo


def lamps():
    """The rig's shadowless lamps as Rig4 lights them: places, energies (Light4.energy_of), ranges, linear colours."""
    with open(RIG) as f:
        L = [l for l in json.load(f)["lights"] if l["kind"] == "point" and l["name"] != "own"]
    W = np.array([l["watts"] for l in L])
    return np.array([l["pos"] for l in L]), W / (4 * np.pi ** 2), REACH * np.sqrt(W), np.array([l["color"] for l in L])


def light_at(X, lamps_):
    """The lamps' light at points X as loft_lit.gdshader reads it: the sum of each one's energy by Godot's omni
    attenuation along the way to it, and their mean energy by attenuation (no occlusion, as the omnis)."""
    P, E, R, _ = lamps_
    out = np.zeros((len(X), 4))
    for a in range(0, len(X), 20_000):
        d = P[None] - X[a:a + 20_000, None]
        r = np.maximum(np.linalg.norm(d, axis=2), 1e-4)
        att = np.clip(1 - (r / R) ** 4, 0, None) ** 2 / r ** 2
        out[a:a + 20_000, :3] = ((E * att / r)[..., None] * d).sum(1)
        s = att.sum(1)
        out[a:a + 20_000, 3] = np.where(s > 0, (E * att).sum(1) / np.maximum(s, 1e-30), E.mean())
    return out


def refine(lo, lamps_):
    """The still loft with each edge in a lamp's range split while longer than FINE of its distance to the lamp (and
    LEAST): its light from the corners then holds across each face. An edge splits alike in every face that has it."""
    P, _, R, _ = lamps_
    near = cKDTree(P)
    V, F, uv, tone, part = lo.keys[0], lo.F, lo.uv, lo.tone, lo.part
    while True:
        E = np.stack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]], 1)
        a, b = V[E[..., 0]], V[E[..., 1]]
        length = np.linalg.norm(b - a, axis=2)
        d, i = near.query(((a + b) / 2).reshape(-1, 3), k=min(4, len(P)))
        d = np.where(d < R[i] + length.reshape(-1, 1) / 2, d, np.inf).min(1).reshape(length.shape)
        cut = (length > FINE * d) & (length > LEAST)
        if not cut.any():
            break
        pairs = np.sort(E[cut], axis=1)
        pairs, at = np.unique(pairs, axis=0, return_inverse=True)
        mid = np.full(F.shape, -1)
        mid[cut] = len(V) + at.ravel()
        V = np.vstack([V, (V[pairs[:, 0]] + V[pairs[:, 1]]) / 2])
        uv = np.vstack([uv, (uv[pairs[:, 0]] + uv[pairs[:, 1]]) / 2])
        tone = np.concatenate([tone, (tone[pairs[:, 0]] + tone[pairs[:, 1]]) / 2])
        part = np.concatenate([part, part[pairs[:, 0]]])
        # each face turned so its split edges come first (one: 0; two: 0 and 1), then cut into 2, 3 or 4
        n = cut.sum(1)
        turn = np.where(n == 1, np.argmax(cut, 1), np.where(n == 2, (np.argmin(cut, 1) + 1) % 3, 0))
        k = (np.arange(3)[None] + turn[:, None]) % 3
        v, m = np.take_along_axis(F, k, 1), np.take_along_axis(mid, k, 1)
        v0, v1, v2, m0, m1, m2 = v[:, 0], v[:, 1], v[:, 2], m[:, 0], m[:, 1], m[:, 2]
        one, two, three = n == 1, n == 2, n == 3
        F = np.vstack([F[n == 0],
                       np.column_stack([v0, m0, v2])[one], np.column_stack([m0, v1, v2])[one],
                       np.column_stack([m0, v1, m1])[two], np.column_stack([v0, m0, m1])[two], np.column_stack([v0, m1, v2])[two],
                       np.column_stack([v0, m0, m2])[three], np.column_stack([m0, v1, m1])[three], np.column_stack([m2, m1, v2])[three],
                       np.column_stack([m0, m1, m2])[three]])
    out = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, V[None], F, uv, tone, part, far=lo.far)
    out.pairs, out.tris = pack.split(out.keys, out.F)
    return out


def bake(lo, lamps_):
    """The still loft refined about the lamps, their light at each vertex (none where none reaches)."""
    out = refine(lo, lamps_)
    light = light_at(out.keys[0], lamps_)
    if np.any(light[:, :3]):
        assert np.allclose(lamps_[3], lamps_[3][0]), "the lamps share one colour"
        out.light, out.lamp = light, tuple(lamps_[3][0])
    return out


def tesseract():
    V, F = S.box([-1, -1, -1], [1, 1, 1])
    b = S.loft([V, V], [-1, 1], F, caps=True)
    c, h = TESSERACT
    P = b.P * h + c
    n = len(P)
    return pack.Tet("tesseract", "iron", True, P, b.T, b.N, np.zeros((n, 3)), np.ones(n), np.zeros(n))


def solids(lofts):
    """Each piece one stands on or is stopped by: its box (x0 y0 z0 w0 x1 y1 z1 w1), its material, its tone."""
    for lo in lofts:
        if not lo.drawn or lo.material not in SOLID or not np.allclose(lo.keys, lo.keys[:1]) or lo.name.startswith("ruin"):
            continue
        _, pid = np.unique(np.round(lo.keys[0], 6), axis=0, return_inverse=True)
        pid = pid.ravel()
        F, n = pid[lo.F], pid.max() + 1
        P, tone = np.zeros((n, 3)), np.zeros(n)
        P[pid], tone[pid] = lo.keys[0], lo.tone
        edges = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
        lab = connected_components(coo_matrix((np.ones(len(edges)), edges.T), (n, n)), directed=False)[1]
        for c in np.unique(lab[F[:, 0]]):
            E = edges[lab[edges[:, 0]] == c]
            Q = P[np.unique(E)]
            a, b = Q.min(0), Q.max(0)
            box = len(Q) == 8 and np.all(np.isclose(Q, a) | np.isclose(Q, b))
            if box or (lo.material == "step" and (b - a).min() > 0.01):
                yield [*a, lo.span[0], *b, lo.span[1]], lo.material, float(tone[np.unique(E)].mean())


def colliders(lofts, tets):
    """Boxes (x0 y0 z0 w0 x1 y1 z1 w1): each piece of a held solid loft that is an axis-aligned box, a step piece that is
    not one (flagstones that touch) as its bounding box unless flat (a face the chamber's bounds cut off), each tet
    body's 4D bounding box (the tesseract is one)."""
    out = [box for box, _, _ in solids(lofts)]
    for t in tets:
        out.append([*t.P.min(0), *t.P.max(0)])
    return {"boxes": [[round(float(x), 6) for x in b] for b in out]}


def ruined(name, lofts):
    """The ruin kit's lofts over the pack's boxes: dressing, never colliders."""
    start, rule = RUIN[name]
    still = [lo for lo in lofts if lo.drawn and len(lo.ws) == 1]
    found = list(solids(lofts))
    out, count = ruin.over("ruin", [box for box, _, _ in found], start, still, rule, [(mat, tone) for _, mat, tone in found])
    print("%s ruin: %s" % (name, ", ".join("%s %d" % kv for kv in sorted(count.items()))))
    return out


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
    chamber += ruined("chamber", chamber)
    if "--hall" not in sys.argv:  # the chamber pack as it is
        pack.write(os.path.join(OUT, "chamber.glb"), chamber, [tesseract()])
        with open(os.path.join(OUT, "chamber.json"), "w") as f:
            json.dump(colliders(chamber, [tesseract()]), f)
    if "--chamber" in sys.argv:  # the hall pack as it is
        return
    lit, whole = lamps(), []
    for lo in lofts + ruined("hall", lofts):
        if lo.name == "root":
            for (_, _, cell), c in zip(ROOTS, thin(lo)):
                whole += [reach(k) for k in chunks(c, cell)]
        elif lo.drawn and lo.material in BAKED and len(lo.keys) == 1:
            b = bake(lo, lit)
            whole += chunks(b) if len(b.tris) > CHUNKED else [b]
        else:
            whole += chunks(lo) if lo.drawn and len(lo.ws) == 1 and len(lo.tris) > CHUNKED else [lo]
    pack.write(os.path.join(OUT, "hall.glb"), whole)
    for name, ls in (("chamber", chamber), ("hall", whole)):
        p = os.path.join(OUT, name + ".glb")
        if name == "chamber" and "--hall" in sys.argv:
            continue
        print("%s: %.1f MB, %d triangles a cut (%d drawn), %s" % (
            name, os.path.getsize(p) / 1e6, sum(len(lo.tris) for lo in ls), sum(len(lo.tris) for lo in ls if lo.drawn),
            ", ".join("%s %d%s" % (n, sum(len(lo.tris) for lo in ls if lo.name == n), " in %d" % c if c > 1 else "")
                      for n, c in zip(*np.unique([lo.name for lo in ls], return_counts=True)))))
    print("export %.1f s" % (time.time() - t0))


if __name__ == "__main__":
    main()
