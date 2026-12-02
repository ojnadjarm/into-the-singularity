"""The tree Sow plants (M9, T2171; grown A11, T2183): one loft keyed along w, not along time, made with the film's
root generator (roots.tube), and its colliders. Tree-local: its base at the origin, z up, its step boughs climbing along
+x over his walk at y WALK. Nothing kata of where it is planted; at +0 a sprout with two leaves; at +1 a sapling with
three short forks; at +2 a leaning bone-pale trunk, fluted, its root flare gripping the bed's rim, whose step boughs
are flattened limbs worn level where he treads (whole from WHOLE), rootlets under each, a few cold-white blossoms; at
+3 a crown that roofs the court, held to LAST. Every limb grows from its place on its parent: a key is the trunk's
line at that age and each limb's size there.
game/pack/tree.glb: lofts tree and seed; game/pack/tree.json: boxes (x0 y0 z0 w0 x1 y1 z1 w1, w from where it was
planted), boughs bottom to top, then trunk."""
import json
import os

import numpy as np

import growth as Gr
import pack
import roots as R

RISE, RUN, N = 0.3, 0.35, 10  # the step boughs: a riser, a run, how many
HALF = (0.16, 0.11)  # a step bough's half width along x and half height
WALK = -0.55
OVER = (-0.95, -0.15)  # the step boughs' collider in y, over his walk
WS = (0.0, 1.0, 2.0, 3.0)
WHOLE, LAST = 2.0, 4.5
TALL = (0.3, 1.0)  # the sprout's and the sapling's height
SEED = np.array([-0.3, -0.2, 0.095])
BED = ((-0.75, 0.75), (-0.75, 0.6), 0.1, 0.14, 0.06)  # rooms/bed.gd's bed: x, y, its curb's width and top, the soil's top
CLEAR = ((-0.5, 4.8), (OVER[0], -0.08), (0.0, 5.2))  # where he climbs: no limb in it
GALLERY = (3.4, 2.5)  # past this x over this z stands the gallery at +2: nothing held grows there
TOP2 = 3.65  # nothing held stands higher (the tree at +2 is 3 to 3.8 m)
BLOSSOMS = 7


def _x(i):
    """Step bough i's middle along x: the trunk's lean line meets its centre."""
    return (RISE * (i + 1) - HALF[1]) * RUN / RISE


def _resample(P, step):
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    s = np.linspace(0, d[-1], max(int(d[-1] / step), 2) + 1)
    return np.column_stack([np.interp(s, d, P[:, j]) for j in range(3)]), s, d


def _clear(Q):
    """No point of Q where he climbs."""
    return not np.any(np.all([(Q[:, j] > CLEAR[j][0]) & (Q[:, j] < CLEAR[j][1]) for j in range(3)], axis=0))


def _held(Q):
    """A limb the tree has at +2: clear of his climb and of the gallery, under TOP2, inside the court."""
    return _clear(Q) and Q[:, 2].max() < TOP2 and Q[:, 2].min() > 0.1 and np.abs(Q[:, 1]).max() < 2.6 and not np.any((Q[:, 0] > GALLERY[0]) & (Q[:, 2] > GALLERY[1]))


def _crown(c):
    """Tells a limb of the roof grown from c: in the court, clear of his climb at every size it has while it grows,
    and as a stub at +2 not over his steps at all."""
    def free(Q):
        stub = c + 0.3 * (Q - c)
        return all(_clear(c + g * (Q - c)) for g in np.linspace(0.1, 1.0, 10)) and not np.any((stub[:, 1] > CLEAR[1][0] - 0.1) & (stub[:, 1] < CLEAR[1][1]))

    def ok(Q):
        return (np.abs(Q[:, 1]).max() < 2.75 and Q[:, 2].max() < 6.3 and Q[:, 2].min() > 3.3 and -4.6 < Q[:, 0].min() and Q[:, 0].max() < 3.75
                and free(Q))
    ok.free = free
    return ok


class Tree:
    """The tree's limbs as they are at +3 (a Skin part each) and how each stands at every key: its parent, its place
    on it, its size at each of WS."""

    def __init__(self, rng):
        self.rng, self.skin, self.recs = rng, Gr.Skin(), []

    def rec(self, part, parent, at, grow):
        self.recs.append({"part": part, "parent": parent, "at": np.asarray(at, float), "grow": grow})
        return len(self.recs) - 1

    def limb(self, parent, p, d, length, r0, grow, depth, ok, lift=0.3, sides=6, kids=None, tips=None, hair=0, drape=0.6):
        """A bending, tapering limb from p along d, forking depth deep; its tips go to tips; hair rootlets under it."""
        rng = self.rng
        for _ in range(40):
            Q = Gr.wander(rng, p, d, length, 0.42, (0, 0, lift), 0.09)
            if ok(Q[1:]):
                break
        else:
            return None
        rad = Gr.taper(len(Q), r0, 0.006, 0.8)
        forks = []
        if depth > 0 and len(Q) > 7:
            forks = sorted(rng.choice(np.arange(3, len(Q) - 3), size=min(int(rng.integers(1, 3)), len(Q) - 6), replace=False))
        me = self.rec(self.skin.tube(Gr.rings(Q, rad, sides, rng, 0.14 if sides > 4 else 0.0, forks), rng.uniform(0.85, 1.15), 1.4, sky=0.25), parent, p, grow)
        for j in forks:
            t = Q[j + 1] - Q[j]
            side = np.cross(t, rng.normal(0, 1, 3))
            side *= np.linalg.norm(t) / (np.linalg.norm(side) + 1e-9)
            self.limb(me, Q[j], t + rng.uniform(0.6, 1.1) * side, length * (1 - j / len(Q)) * rng.uniform(0.55, 0.85), 0.68 * rad[j],
                      grow if kids is None else kids, depth - 1, ok, lift, max(sides - 1, 4), kids, tips, hair // 2, drape)
        if tips is not None:
            tips.append((me, Q[-1], Q[-1] - Q[-3]))
        for j in rng.integers(2, len(Q) - 1, hair):
            self.hair(me, Q[j] - [0, 0, 0.7 * rad[j]], rng.uniform(0.25, 1.0) * drape, grow, free=getattr(ok, "free", _clear))
        return me

    def hair(self, parent, p, length, grow, floor=BED[4], free=_clear):
        """A rootlet hanging from p, no lower than floor."""
        rng = self.rng
        Q = Gr.wander(rng, p, [*rng.normal(0, 0.2, 2), -1.0], length, 0.4, (0, 0, -2.0), 0.08)
        keep = next((x for x in range(1, len(Q)) if Q[x, 2] < floor or not free(Q[x:x + 1])), len(Q))
        if keep > 2:
            self.rec(self.skin.tube(Gr.rings(Q[:keep], Gr.taper(keep, rng.uniform(0.005, 0.009), 0.003, 0.6), 3, rng, 0.0), rng.uniform(0.8, 1.1), 0.0, ends=False),
                     parent, p, grow)

    def blossom(self, parent, p, grow):
        """Five cold-white petals open at p."""
        rng = self.rng
        up = np.array([*rng.normal(0, 0.5, 2), 1.0])
        up /= np.linalg.norm(up)
        u = np.cross(up, [1, 0, 0])
        u /= np.linalg.norm(u)
        v = np.cross(up, u)
        V, F, r, a0 = [p], [], rng.uniform(0.05, 0.065), rng.uniform(0, 6)
        for k in range(5):
            a = a0 + 2 * np.pi * k / 5
            V += [p + r * (np.cos(a + da) * u + np.sin(a + da) * v) * f + up * r * h for da, f, h in ((-0.45, 0.6, 0.25), (0.0, 1.0, 0.5), (0.45, 0.6, 0.25))]
            F += [[0, 3 * k + 1, 3 * k + 2], [0, 3 * k + 2, 3 * k + 3]]
        self.rec(self.skin.add(np.array(V), np.array(F), None, 3.4), parent, p, grow)

    def keys(self, trunk):
        """Each key's vertices: trunk = (part, its line at +3, then each key's line and girth share a ring)."""
        V, _, _, _, part = self.skin.arrays()
        ring = np.concatenate(self.skin.ring).astype(int)
        t_part, P3, lines, shares = trunk
        out = []
        for k in range(len(WS)):
            K = np.empty_like(V)
            m = part == t_part
            K[m] = lines[k][ring[m]] + shares[k][ring[m], None] * (V[m] - P3[ring[m]])
            moved = {}  # a limb's place and size at this key: x goes to a + g (x - at)

            def place(i):
                if i not in moved:
                    r = self.recs[i]
                    if isinstance(r["parent"], str):  # on the trunk, at the ring its name gives
                        a = lines[k][int(r["parent"])]
                    else:
                        pa, pg, pat = place(r["parent"])
                        a = pa + pg * (r["at"] - pat)
                    moved[i] = (a, r["grow"][k], r["at"])
                return moved[i]
            for i, r in enumerate(self.recs):
                a, g, at = place(i)
                m = part == r["part"]
                K[m] = a + g * (V[m] - at)
            out.append(K)
        return np.array(out)


def tree():
    """The tree loft, the seed loft, and the colliders."""
    rng = np.random.default_rng(2183)
    T = Tree(rng)
    sk = T.skin

    # the trunk: up its lean line through every step bough's centre, then up into the crown
    x9, c9 = _x(N - 1), RISE * N - HALF[1]
    line = np.array([[0, 0, -0.2], [0, 0, 0]] + [[_x(i), 0, RISE * (i + 1) - HALF[1]] for i in range(N)]
                    + [[x9 + 0.22, 0.04, c9 + 0.3], [x9 + 0.3, 0.1, 3.5], [x9 + 0.2, 0.22, 3.95], [x9 - 0.02, 0.3, 4.4], [x9 - 0.3, 0.34, 4.8]])
    P, s, d = _resample(line, 0.12)
    top2 = int(np.argmin(np.abs(s - d[N + 2])))  # its tip at +2
    ground = int(np.argmin(np.abs(s - d[1])))
    P[:, 1] += (0.2 + 0.2 * R.noise(rng, len(P), 3.0)) * np.clip(P[:, 2] / 0.5, 0, 1) * (np.arange(len(P)) <= top2)
    P[:, 2] += 0.09 * R.noise(rng, len(P), 3.0) * np.clip(P[:, 2] / 0.5, 0, 1) * (np.arange(len(P)) <= top2)
    rad = np.interp(s, [0, d[1], d[2], d[N + 1], s[-1]], [0.56, 0.45, 0.35, 0.23, 0.05])
    at_bough = [int(np.argmin(np.abs(s - d[i + 2]))) for i in range(N)]
    rings = Gr.rings(P, rad, 14, rng, 0.24, at_bough)
    # its flank stays off his walk over the first step, so that step's top is the tread
    rings[..., 1] = np.where(rings[..., 2] > RISE, np.maximum(rings[..., 1], WALK + 0.21), rings[..., 1])
    trunk = sk.tube(rings, 1.0, 1.8, sky=0.2)
    # its line and girth at each age: a sprout, a sapling, the tree with its top drawn into its tip, the tree
    f = np.clip((s - s[ground]) / (s[top2] - s[ground]), -1.0, 1.0)
    up = np.maximum(f, 0.0)
    stem0 = np.column_stack([0.03 * np.sin(2.5 * up), 0.01 * np.sin(4 * up), np.where(f < 0, 0.15 * f, 0.2 * up)])
    stem1 = np.column_stack([0.16 * up + 0.04 * np.sin(5 * up), 0.03 * np.sin(4 * up), np.where(f < 0, 0.2 * f, 0.86 * up)])
    P2 = P.copy()
    P2[top2:] = P[top2]
    alive = np.arange(len(P)) < top2
    lines = [stem0, stem1, P2, P]
    shares = [alive * (0.011 * (1 - 0.5 * up) + 0.003) / rad, alive * (0.052 * (1 - 0.65 * up) + 0.007) / rad, alive * 1.0, np.ones(len(P))]
    on = lambda j: str(int(j))  # noqa: E731  (a limb on the trunk at ring j)
    held, sapling, roof = (0, 0, 1, 1), (0, 0.3, 1, 1), (0, 0, 0, 1)
    tips = []

    # two leaves on the sprout, smaller on the sapling, gone in the tree
    for sy in (-1, 1):
        base, n = P[top2], 8
        u = np.linspace(0, 1, n)
        out = np.array([0.25 * sy, sy, 0.55]) / np.linalg.norm([0.25, 1, 0.55])
        side, nor = np.cross(out, [0, 0, 1.0]), np.cross(np.cross(out, [0, 0, 1.0]), out)
        c = base + np.outer(u * 0.13, out) + np.outer(0.03 * np.sin(np.pi * u), [0, 0, 1.0])
        w = 0.036 * np.sin(np.pi * u ** 0.75) + 0.002
        ang = np.linspace(0, 2 * np.pi, 6, endpoint=False)
        blade = c[:, None] + w[:, None, None] * (np.cos(ang)[None, :, None] * side + 0.16 * np.sin(ang)[None, :, None] * nor)
        T.rec(sk.tube(blade, 1.3, 0.0), on(top2), base, (1, 0.7, 0, 0))

    # the step boughs: flattened limbs, their tops worn level where he treads, round under, then on past his walk
    # into a bending, forking end; rootlets under each
    ang = np.linspace(0, 2 * np.pi, 12, endpoint=False) + np.pi / 12
    for i in range(N):
        x, h = _x(i), RISE * (i + 1)
        y = np.r_[0.18, np.arange(0.0, OVER[0] + 0.01, -0.1), OVER[0] - 0.05, OVER[0] - 0.1]
        m = len(y)
        wide = np.r_[1.3, 1.2, np.full(m - 4, 1.0), 0.8, 0.45] * (1.0 + 0.07 * R.noise(rng, m, 3.0))
        deep = rng.uniform(0.11, 0.2) * (1.0 + 0.25 * R.noise(rng, m, 2.5)) * np.r_[1.4, 1.25, np.full(m - 4, 1.0), 0.8, 0.5]
        cx = x + rng.uniform(-0.08, 0.08) * (y - WALK) + 0.012 * R.noise(rng, m, 4.0)
        lump = (1 + 0.07 * R.noise(rng, 12, 2.0))[None]
        ring = np.stack([cx[:, None] + 0.2 * wide[:, None] * np.cos(ang)[None] * lump,
                         np.broadcast_to(y[:, None], (m, 12)),
                         h - 0.5 * deep[:, None] + deep[:, None] * np.sin(ang)[None] * lump], axis=2)
        ring[..., 2] = np.minimum(ring[..., 2], h)  # the tread: nothing stands proud of the step he walks on
        tread = T.rec(sk.tube(ring, 1.05, 0.0, sky=0.45), on(at_bough[i]), P[at_bough[i]], held)
        end = np.array([cx[-1], OVER[0] - 0.08, h - 0.5 * deep[-1]])
        if i < N - 1 and rng.random() < 0.6:  # a prop: it turns down and stands on the court's floor
            foot = np.array([end[0] + rng.uniform(-0.5, 0.5), rng.uniform(-1.9, -1.2), 0.0])
            u = np.linspace(0, 1, 5 + int(h / 0.25))[:, None]
            Q = (1 - u) ** 2 * end + 2 * u * (1 - u) * [end[0], foot[1] + rng.uniform(-0.2, 0.3), h + 0.05] + u ** 2 * foot
            Q[1:-1] += Gr.smooth(rng.normal(0, 0.07, (len(Q), 3)), 1)[1:-1]
            toe = foot + np.cumsum(rng.normal([0, -0.09, 0], 0.03, (4, 3)), axis=0) * [1, 1, 0]
            Q = np.vstack([Q, toe]) + [0, 0, 0.03]
            rr = np.r_[np.linspace(0.085, 0.05, len(Q) - 4), 0.05, 0.04, 0.028, 0.012]
            prop = T.rec(sk.tube(Gr.rings(Q, rr, 6, rng, 0.14, [len(Q) - 5]), rng.uniform(0.85, 1.1), 1.4, sky=0.25), tread, end, held)
            for j in rng.integers(1, len(Q) - 5, 2):
                T.hair(prop, Q[j], rng.uniform(0.15, 0.5), held, 0.03)
        else:
            T.limb(tread, end, [rng.uniform(-0.6, 0.6), -1.0, rng.uniform(-0.3, 0.8)], rng.uniform(0.5, 1.7), 0.085, held, 2, _held, rng.uniform(-0.2, 0.5), 6, tips=tips, hair=2)
        for yy in rng.uniform(OVER[0], -0.25, int(rng.integers(4, 7))):
            T.hair(tread, [x + rng.uniform(-0.1, 0.1), yy, h - deep[3] - 0.02], rng.uniform(0.12, 0.5), held, max(BED[4], h - 0.75))

    # two stems that leave the trunk on its far side and grow back into it
    for j0, j1, out, r0 in ((ground + 1, at_bough[5], [0, 0.62, -0.2], 0.17), (at_bough[4], top2 - 1, [-0.1, 0.5, 0.42], 0.12)):
        u = np.linspace(0, 1, j1 - j0 + 1)
        Q = P[j0:j1 + 1] + np.outer(np.sin(np.pi * u) ** 0.8, out) + Gr.smooth(rng.normal(0, 0.04, (len(u), 3)), 1) * np.sin(np.pi * u)[:, None]
        T.rec(sk.tube(Gr.rings(Q, r0 * (1 - 0.35 * u), 9, rng, 0.2, [len(u) // 2]), 1.0, 1.6, sky=0.2), on(j0), P[j0], held)

    # two creepers up the trunk's far side, grown into it
    t = np.gradient(P[ground:top2 + 1], axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    n2 = np.cross(t, [0, 1.0, 0])
    for ph in (0.0, 2.6):
        u = s[ground:top2 + 1]
        a = np.pi / 2 + 1.25 * np.sin(1.9 * u + ph)
        Q = P[ground:top2 + 1] + (0.92 * rad[ground:top2 + 1])[:, None] * (np.sin(a)[:, None] * [0, 1.0, 0] + np.cos(a)[:, None] * n2)
        T.rec(sk.tube(Gr.rings(Q, Gr.taper(len(Q), 0.075, 0.03, 1.0), 5, rng, 0.1), 0.95, 1.2, sky=0.3), on(ground), P[ground], held)

    # a few great limbs on the far side, forking twice
    for i in (2, 4, 6, 8):
        j = at_bough[i] + int(rng.integers(-1, 2))
        T.limb(on(j), P[j], [rng.uniform(-0.6, 0.3), 1.0, rng.uniform(0.2, 0.6)], rng.uniform(1.3, 1.9), 0.105, held, 2, _held, 0.35, 7, tips=tips, hair=3)

    # the root flare: roots from its foot over the soil, up over the bed's curb and down its outer face, none across his walk
    foot = int(np.argmin(np.abs(P[:, 2] - 0.18)))
    grown = []
    inside = lambda q, g: BED[0][0] + g < q[0] < BED[0][1] - g and BED[1][0] + g < q[1] < BED[1][1] - g  # noqa: E731
    for a in np.repeat(np.linspace(0.1, np.pi + 0.25, 8), 5)[np.r_[0:40:5, 1:40:5, 2:40:5]]:
        if any(abs(a - b) < 1e-9 for b in grown):  # one a direction; a second and third try when it strayed into his walk
            continue
        r0, q, pts = rng.uniform(0.075, 0.11), np.zeros(2), []
        turn = a
        while len(pts) < 40:
            rho = 0.07 * len(pts)
            r = r0 * max(1.0 - 0.75 * len(pts) / 22.0, 0.12)
            lie = (BED[4] if inside(q, BED[2]) else BED[3] if inside(q, 0.0) else 0.0) + 0.45 * r
            pts.append([q[0], q[1], lie + 0.3 * np.exp(-rho / 0.2)])
            if not inside(q, -0.07 - 0.2 * rng.random()) and lie < BED[4]:
                break
            turn += rng.normal(0, 0.12)
            q = q + 0.07 * np.array([np.cos(turn), np.sin(turn)])
        Q = Gr.smooth(np.array(pts), 1)
        if _clear(Q[4:]):
            rr = Gr.taper(len(Q), r0, 0.012, 0.9)
            T.rec(sk.tube(Gr.rings(Q, rr, 6, rng, 0.14), rng.uniform(0.85, 1.1), 1.4, sky=0.3), on(foot), P[foot], sapling)
            grown.append(a)

    # the roof: limbs from the trunk over the tip it has at +2, spread wide over the court and drooping; three of them
    # are the sapling's forks and stubs on the tree at +2
    for k, a in enumerate(np.linspace(0.4 * np.pi, 1.6 * np.pi, 10) + rng.normal(0, 0.1, 10)):
        j = int(rng.integers(top2 + 1, len(P) - 1))
        fork = k % 3 == 0
        T.limb(on(j), P[j], [np.cos(a), np.sin(a), 0.55], rng.uniform(3.4, 5.2), 0.15, (0, 0.12, 0.2, 1) if fork else roof, 3, _crown(P[j]), -0.22, 6,
               kids=(0, 0, 0.2, 1) if fork else roof, hair=3, drape=1.6)

    # blossoms on the tips it has at +2
    for i in rng.choice(len(tips), BLOSSOMS, replace=False):
        me, p, t = tips[i]
        T.blossom(me, p + 0.2 * t, held)

    keys = T.keys((trunk, P, lines, shares))
    V, F, uv, tone, part = sk.arrays()
    lo = pack.Loft("tree", "bone", True, np.array(WS), np.array([WS[0], LAST]), 0.0, keys, F, uv, tone, part)
    lo.pairs, lo.tris = pack.split(lo.keys, lo.F)

    rng = np.random.default_rng(2171)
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
