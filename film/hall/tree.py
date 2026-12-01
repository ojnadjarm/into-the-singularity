"""The tree Sow plants (M9, T2171): one loft keyed along w, not along time, made with the film's root generator
(roots.tube), and its colliders. Tree-local: its base at the origin, z up, its step boughs climbing along +x over his
walk at y WALK. Nothing kata of where it is planted, a sprout at +0, waist-high at +1, a leaning trunk whose boughs are
steps to 3 m at +2 (whole from WHOLE), a roof of boughs at +3, held to LAST.
game/pack/tree.glb: lofts tree and seed; game/pack/tree.json: boxes (x0 y0 z0 w0 x1 y1 z1 w1, w from where it was
planted), boughs bottom to top, then trunk."""
import json
import os

import numpy as np

import pack
import roots as R

RISE, RUN, N = 0.3, 0.35, 10  # the step boughs: a riser, a run, how many
HALF = (0.16, 0.11)  # a step bough's half width along x and half height
WALK = -0.55
OVER = (-0.95, -0.15)  # the step boughs' collider in y, over his walk
WS = (0.0, 1.0, 2.0, 3.0)
WHOLE, LAST = 2.0, 4.5
TALL = (0.3, 1.0)  # the sprout's and the sapling's height
UPRIGHT = (0.6, 0.35)  # how much less they lean (rad)
SEED = np.array([-0.3, -0.2, 0.095])


def _x(i):
    """Step bough i's middle along x: the trunk's lean line meets its centre."""
    return (RISE * (i + 1) - HALF[1]) * RUN / RISE


def _resample(P, step):
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    s = np.linspace(0, d[-1], max(int(d[-1] / step), 2) + 1)
    return np.column_stack([np.interp(s, d, P[:, j]) for j in range(3)]), s, d


def _bough(rng, p, d, length, r0, up=0.0, wild=0.25, step=0.1):
    """A bending bough from p along d for length, radius r0 to a point; up: how much it rises along it."""
    d = np.asarray(d, float) / np.linalg.norm(d)
    n = max(int(length / step), 4)
    path, bend = [np.asarray(p, float)], np.zeros(3)
    for _ in range(n):
        bend = 0.7 * bend + wild * rng.normal(0, 0.12, 3)
        d = d + bend + np.array([0, 0, up / n])
        d /= np.linalg.norm(d)
        path.append(path[-1] + d * length / n)
    rad = r0 * (1.0 - np.linspace(0, 1, n + 1)) ** 0.8 + 0.006
    return np.array(path), rad


def tree():
    """The tree loft, the seed loft, and the colliders."""
    rng = np.random.default_rng(2171)
    tubes = []  # [V, F, kind, anchor index or point]: kind trunk, held (whole from +2), crown (only at +3)

    # the trunk: up its lean line through every step bough's centre, then up into the crown
    x9, c9 = _x(N - 1), RISE * N - HALF[1]
    line = np.array([[0, 0, -0.2], [0, 0, 0]] + [[_x(i), 0, RISE * (i + 1) - HALF[1]] for i in range(N)]
                    + [[x9 + 0.22, 0.04, c9 + 0.3], [x9 + 0.33, 0.05, 3.45], [x9 + 0.38, 0.0, 3.9], [x9 + 0.33, -0.05, 4.35], [x9 + 0.22, 0.0, 4.75]])
    P, s, d = _resample(line, 0.12)
    top2 = int(np.argmin(np.abs(s - d[N + 3])))  # its tip at +2
    P[:, 1] += 0.05 * R.noise(rng, len(P), 5.0) * (P[:, 2] > 0)
    rad = np.interp(s, [0, d[1], d[N + 1], s[-1]], [0.3, 0.25, 0.15, 0.05])
    V, F = R.tube(P, rad, 16, rng, 0.18, [int(np.argmin(np.abs(s - d[i + 2]))) for i in range(0, N, 2)])
    tubes.append([V, F, "trunk", (top2, P)])

    # the step boughs: their tops level over his walk, thinning outward and a little flattened, wandering a hand's
    # breadth along x, their ends forking: one curls up, one reaches out and down
    for i in range(N):
        x, h = _x(i), RISE * (i + 1)
        y = np.arange(0.0, OVER[0] - 0.02, -0.1)
        r = np.interp(y, [OVER[0], 0.0], [0.095, 0.13]) * (1.0 + 0.04 * R.noise(rng, len(y), 3.0))
        Q = np.column_stack([x + 0.03 * R.noise(rng, len(y), 4.0), y, h - r])
        V, F = R.tube(Q, r, 11, rng, 0.06)
        V[:, 0] = x + (V[:, 0] - x) * HALF[0] / 0.13
        V[:, 2] = np.minimum(V[:, 2], h)  # the tread: nothing stands proud of the step he walks on
        tubes.append([V, F, "held", None])
        for d, up, ln in (([rng.uniform(-0.3, 0.3), -0.5, 0.9], 0.6, rng.uniform(0.5, 0.9)), ([rng.uniform(-0.5, 0.5), -1.0, -0.2], -0.1, rng.uniform(0.4, 0.8))):
            Q2, r2 = _bough(rng, Q[-1], d, ln, r[-1] * 0.75, up, 0.35, 0.08)
            tubes.append([*R.tube(Q2, r2, 6, rng, 0.12), "held", None])
    # boughs on the far side, forking, and roots into the bed
    for i in range(N):
        x, c = _x(i), RISE * (i + 1) - HALF[1]
        Q, r = _bough(rng, [x, 0, c], [rng.uniform(-0.4, 0.4), 1.0, rng.uniform(0.1, 0.5)], rng.uniform(0.7, 1.4) * (1.0 - 0.04 * i), 0.1, 0.25, 0.3)
        tubes.append([*R.tube(Q, r, 7, rng, 0.12), "held", None])
        for k in (len(Q) // 3, 2 * len(Q) // 3):
            Q2, r2 = _bough(rng, Q[k], [rng.uniform(-0.8, 0.8), 0.5, rng.uniform(0.2, 0.8)], rng.uniform(0.3, 0.6), r[k] * 0.6, 0.2, 0.4, 0.08)
            tubes.append([*R.tube(Q2, r2, 5, rng, 0.1), "held", None])
    for a in np.linspace(0, 2 * np.pi, 6, endpoint=False) + 0.4:
        Q, r = _bough(rng, [0, 0, 0.12], [np.cos(a), np.sin(a), -0.35], rng.uniform(0.5, 0.8), 0.11, -0.2, 0.15)
        tubes.append([*R.tube(Q, r, 7, rng, 0.14), "held", None])

    # the roof: boughs from the trunk over the tip it has at +2, spread wide and drooping
    for k, a in enumerate(np.linspace(0, 2 * np.pi, 9, endpoint=False) + rng.uniform(0, 0.6)):
        j = int(rng.integers(top2 + 2, len(P) - 1))
        Q, r = _bough(rng, P[j], [np.cos(a), np.sin(a), 0.35], rng.uniform(1.8, 2.3), 0.09, -0.6, 0.2)
        Q[:, 1] = np.clip(Q[:, 1], -2.4, 2.4)
        tubes.append([*R.tube(Q, r, 7, rng, 0.12), "crown", j])
        for m in (len(Q) // 3, 2 * len(Q) // 3):
            Q2, r2 = _bough(rng, Q[m], [np.cos(a + rng.uniform(-1, 1)), np.sin(a + rng.uniform(-1, 1)), 0.2], 0.9, r[m] * 0.7, -0.3, 0.3)
            Q2[:, 1] = np.clip(Q2[:, 1], -2.5, 2.5)
            tubes.append([*R.tube(Q2, r2, 5, rng, 0.1), "crown", j])

    # key 3 (the roof) as made; key 2: the trunk over its tip and the roof drawn into that tip
    full, two, faces, tone, part, at = [], [], [], [], [], 0
    tip = P[top2]
    for t, (V, F, kind, a) in enumerate(tubes):
        V2 = V.copy()
        if kind == "trunk":
            n = (len(V) - 2) // len(P)
            V2[(top2 + 1) * n:len(P) * n] = tip
            V2[-1] = tip
        elif kind == "crown":
            V2[:] = tip
        full.append(V)
        two.append(V2)
        faces.append(F + at)
        tone.append(np.full(len(V), rng.uniform(1.1, 2.3)))
        part.append(np.full(len(V), t))
        at += len(V)
    K3, K2 = np.vstack(full), np.vstack(two)
    keys = []
    for tall, up in zip(TALL, UPRIGHT):
        c, s_ = np.cos(up), np.sin(up)
        rot = K2 @ np.array([[c, 0, s_], [0, 1, 0], [-s_, 0, c]])  # x toward z: it stands more upright
        keys.append(rot * tall / rot[:, 2].max())
    keys += [K2, K3]
    F = np.vstack(faces)
    lo = pack.Loft("tree", "root", True, np.array(WS), np.array([WS[0], LAST]), 0.0, np.array(keys), F, np.zeros((len(K3), 3)),
                   np.concatenate(tone), np.concatenate(part))
    lo.pairs, lo.tris = pack.split(lo.keys, lo.F)

    V, F = R.tube(SEED + np.array([[-0.05, 0, 0], [-0.03, 0.005, 0], [0, 0.008, 0], [0.03, 0.005, 0], [0.05, 0, 0]]),
                  np.array([0.006, 0.028, 0.034, 0.026, 0.006]), 9, rng, 0.08)
    seed = pack.Loft("seed", "step", True, np.array([0.0]), np.array([-60.0, 60.0]), 0.0, V[None], F, np.zeros((len(V), 3)),
                     np.ones(len(V)), np.zeros(len(V)))
    seed.tris = seed.F

    boughs = [[_x(i) - RUN / 2, OVER[0], RISE * (i + 1) - 0.26, WHOLE, _x(i) + RUN / 2, OVER[1], RISE * (i + 1), LAST] for i in range(N)]
    trunk = [[_x(i) - RUN / 2, -0.15, RISE * (i + 1) - HALF[1] - 0.2, WHOLE, _x(i) + RUN / 2, 0.15, RISE * (i + 1) - HALF[1] + 0.18, LAST]
             for i in range(N)]
    return lo, seed, {"boughs": [[round(float(v), 6) for v in b] for b in boughs], "trunk": [[round(float(v), 6) for v in b] for b in trunk]}


def write(out):
    lo, seed, boxes = tree()
    pack.write(os.path.join(out, "tree.glb"), [lo, seed])
    with open(os.path.join(out, "tree.json"), "w") as f:
        json.dump(boxes, f)
    with open(os.path.join(out, "tree.glb.import"), "w") as f:
        f.write('[remap]\n\nimporter="keep"\n')
    h = [pack.cut(lo, w)[0][:, 2].max() for w in WS]
    print("tree: %d vertices, %d triangles a cut, height %s m at +0 +1 +2 +3" % (len(lo.keys[0]), len(lo.tris), " ".join("%.2f" % x for x in h)))
