"""Grows a room's roots (A11, T2183): each root body of game/pack/rooms/<id>.json (its solid box, the end it grows
from, its twigs; tools/room_boxes.gd) to game/pack/growth/<id>.glb, drawn by the game's addons/fourd/growth4.gd.

A root is its limb inside its solid box (at most PROUD outside it): thick where it leaves the wall and tapering,
fluted, strands wound round it, a knuckle at each fork; toes that grip the stone at both ends; the room's twigs,
bending, tapering and forking; hair rootlets; a collar of blocks it pried out of the wall. Lofts a body: <name> (root),
<name>_hair (root), <name>_pry (stone). Keyed along w as the game's own tube: whole on its solid span, thinning to
TIP of itself into its anchor over THIN past it; the pried blocks sink back into the wall instead.
python growth.py [id ...]: those rooms (default every room with a root)."""
import glob
import json
import os
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import geo as G  # noqa: E402
import pack  # noqa: E402
import roots as R  # noqa: E402

ROOMS = os.path.join(HERE, "..", "..", "game", "pack", "rooms")
OUT = os.path.join(HERE, "..", "..", "game", "pack", "growth")
THIN, TIP = 0.35, 0.12  # Growth4's
PROUD = 0.025  # m the limb may stand outside its box
NARROW = 0.5  # the limb's girth at its far end
STEP = 0.06  # m a ring


def smooth(P, n=2):
    P = np.array(P, float)
    for _ in range(n):
        P[1:-1] = 0.25 * P[:-2] + 0.5 * P[1:-1] + 0.25 * P[2:]
    return P


def resample(P, step=STEP):
    P = np.asarray(P, float)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    s = np.linspace(0, d[-1], max(int(d[-1] / step), 3) + 1)
    return np.column_stack([np.interp(s, d, P[:, j]) for j in range(3)])


def wander(rng, p, d, length, wild=0.3, pull=(0, 0, 0), step=STEP):
    """A bending path from p heading d for length, drawn along pull."""
    d = np.asarray(d, float) / np.linalg.norm(d)
    n = max(int(length / step), 3)
    path, bend = [np.asarray(p, float)], np.zeros(3)
    for _ in range(n):
        bend = 0.7 * bend + wild * rng.normal(0, 0.14, 3)
        if rng.random() < 0.1:  # a knee
            bend += wild * rng.normal(0, 0.6, 3)
        d = d + bend + np.asarray(pull, float) * step
        d /= np.linalg.norm(d)
        path.append(path[-1] + d * length / n)
    return np.array(path)


def taper(n, r0, r1=0.004, power=0.8):
    return r1 + (r0 - r1) * (1.0 - np.linspace(0, 1, n)) ** power


class Skin:
    """Tubes gathered into one loft's mesh: each a part, its seam doubled so its uv (m along it, m round it) wraps."""

    def __init__(self):
        self.V, self.F, self.uv, self.tone, self.part, self.ring, self.n, self.parts = [], [], [], [], [], [], 0, 0

    def tube(self, rings, tone=1.6, ridge=2.0, ends=True, sky=0.0):
        """rings (m, n, 3); tone darker in its flutes and lighter on its ribs by ridge, lighter on top by sky. The
        part's number."""
        m, n = rings.shape[:2]
        c = rings.mean(1)
        rad = np.linalg.norm(rings - c[:, None], axis=2)
        mean = np.maximum(rad.mean(1, keepdims=True), 1e-9)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
        t = tone * np.clip(1.0 + ridge * (rad / mean - 1.0), 0.45, 1.7) * (1.0 + sky * (rings - c[:, None])[..., 2] / mean)
        V = np.concatenate([rings, rings[:, :1]], 1).reshape(-1, 3)
        t = np.concatenate([t, t[:, :1]], 1).reshape(-1)
        around = np.linspace(0, 2 * np.pi * float(mean.mean()), n + 1)
        uv = np.column_stack([np.repeat(s, n + 1), np.tile(around, m), np.zeros(m * (n + 1))])
        k, i = np.meshgrid(np.arange(m - 1), np.arange(n), indexing="ij")
        a = (k * (n + 1) + i).ravel()
        F = np.vstack([np.column_stack([a, a + 1, a + n + 2]), np.column_stack([a, a + n + 2, a + n + 1])])
        if ends:
            b0, b1, last, i = len(V), len(V) + 1, (m - 1) * (n + 1), np.arange(n)
            V = np.vstack([V, c[:1], c[-1:]])
            t = np.r_[t, tone, tone]
            uv = np.vstack([uv, [[s[0], 0, 0], [s[-1], 0, 0]]])
            F = np.vstack([F, np.column_stack([np.full(n, b0), i + 1, i]), np.column_stack([np.full(n, b1), last + i, last + i + 1])])
        return self.add(V, F, uv, t, np.r_[np.repeat(np.arange(m), n + 1), [0, m - 1][:2 * ends]])

    def add(self, V, F, uv=None, tone=1.0, ring=None):
        self.V.append(np.asarray(V, float))
        self.F.append(np.asarray(F) + self.n)
        self.uv.append(np.zeros((len(V), 3)) if uv is None else uv)
        self.tone.append(np.broadcast_to(tone, (len(V),)).astype(float))
        self.part.append(np.full(len(V), self.parts, float))
        self.ring.append(np.zeros(len(V), int) if ring is None else ring)
        self.n += len(V)
        self.parts += 1
        return self.parts - 1

    def arrays(self):
        return np.vstack(self.V), np.vstack(self.F), np.vstack(self.uv), np.concatenate(self.tone), np.concatenate(self.part)

    def loft(self, name, material, ws, keys):
        """keys: a function of the gathered vertices giving (K, n, 3)."""
        V, F, uv, tone, part = self.arrays()
        ws = np.asarray(ws, float)
        lo = pack.Loft(name, material, True, ws, ws[[0, -1]], 0.0, np.asarray(keys(V, part)), F, uv, tone, part)
        lo.pairs, lo.tris = pack.split(lo.keys, lo.F)
        return lo


def rings(path, rad, n, rng, flute=0.14, knots=()):
    """roots.tube's rings (m, n, 3)."""
    return R.tube(path, rad, n, rng, flute, knots)[0][:-2].reshape(len(path), n, 3)


class Stone:
    """The room's stone at the roots' w: is a place in it."""

    def __init__(self, room, w):
        b = [x for x in room["boxes"] if x["material"] in ("stone", "step") and len(x["keys"]) == 1 and x["span"][0] <= w <= x["span"][1]]
        self.lo, self.hi = np.array([x["keys"][0][0] for x in b]), np.array([x["keys"][0][1] for x in b])

    def __call__(self, p, grow=0.0):
        return bool(np.any(np.all((p >= self.lo - grow) & (p <= self.hi + grow), axis=1)))


def toe(rng, stone, start, land, e, r0, reach):
    """A toe's path and radius: from the limb at start to the stone at land (the wall's face, its normal e into the
    room), then creeping on that face while there is stone behind it, for up to reach; None when land has no stone."""
    if not stone(land - 0.04 * e):
        return None
    out = (land - start) - e * ((land - start) @ e)
    out /= np.linalg.norm(out) + 1e-9
    side = np.cross(e, out)
    path, p, d = [start, 0.5 * (start + land) + 0.35 * np.linalg.norm(land - start) * (0.5 * out + 0.2 * e), land + 0.5 * r0 * e], land.copy(), out
    crept = 0.0
    while crept < reach:
        for turn in rng.normal(0, 0.5, 6):
            d2 = d * np.cos(turn) + np.cross(e, d) * np.sin(turn)
            q = p + 0.07 * d2
            if stone(q - 0.04 * e) and not stone(q + 0.03 * e):
                break
        else:
            break
        p, d = q, 0.6 * d2 + 0.4 * out
        d /= np.linalg.norm(d)
        crept += 0.07
        path.append(p + 0.3 * r0 * (1.0 - crept / reach) * e)
    P = smooth(resample(path, 0.05), 2)
    P[0] = start
    return P, taper(len(P), r0, 0.006, 0.9) * (1.0 + 0.25 * np.exp(-0.5 * ((np.arange(len(P)) - 1) / 1.5) ** 2))


def root(body, stone, name):
    """A root body's lofts: limb and twigs, hair, pried blocks."""
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    lo4, hi4 = np.array(body["boxes"][0][0]), np.array(body["boxes"][0][1])
    lo, hi, solid = lo4[:3], hi4[:3], (lo4[3], hi4[3])
    size = hi - lo
    ax = int(np.argmax(size))
    iu, iv = (ax + 1) % 3, (ax + 2) % 3
    half = np.array([size[iu], size[iv]]) / 2
    mid = (lo + hi) / 2
    a, b = mid.copy(), mid.copy()
    a[ax], b[ax] = (lo[ax], hi[ax]) if body["from"] < 0 else (hi[ax], lo[ax])
    e = (b - a) / np.linalg.norm(b - a)
    U, Vv = np.eye(3)[iu], np.eye(3)[iv]
    length = float(size[ax])
    m = int(np.ceil(length / STEP)) + 1
    t = np.linspace(0, 1, m)
    s = t * length
    # a root he can walk on (lying, wider than tall): its top stays level with its box's
    zi = 0 if iu == 2 else 1  # which of (u, v) is up, for a lying root
    level = ax != 2 and half[zi] * 1.3 < half[1 - zi]
    k = 1.0 - (1.0 - NARROW) * t ** 0.8
    ku, kv = k.copy(), k.copy()
    slack = [half[0] * (1 - ku) + 0.02, half[1] * (1 - kv) + 0.02]
    off = [slack[j] * R.noise(rng, m, m / 2.6) * np.minimum(1.0, 6 * t) for j in range(2)]
    if level:
        kz = 1.0 - 0.2 * t
        (ku, kv)[zi][:] = kz
        off[zi] = half[zi] * (1 - kz)
    into = (s * (length + 2 * PROUD) / length - PROUD)  # its ends a little way into the stone
    line = a + np.outer(into, e)
    C = line + np.outer(off[0], U) + np.outer(off[1], Vv)

    def into_box(P, top=level):
        P = np.array(P, float)
        P = np.clip(P, lo - PROUD, hi + PROUD)
        if top:
            P[..., 2] = np.minimum(P[..., 2], hi[2])
        return P

    def place(i, ang, far=1.0):
        """A place on the limb's skin at ring i, ang round it (far: times its girth)."""
        return C[i] + far * (ku[i] * half[0] * np.cos(ang) * U + kv[i] * half[1] * np.sin(ang) * Vv)

    skin = Skin()
    # the limb: roots.tube of unit girth along its line, then shaped to its box
    forks = sorted({int(np.argmin(np.linalg.norm(line - np.array(tw[0]), axis=1))) for tw in body["twigs"]})
    unit = rings(line, np.full(m, 0.62), 12, rng, 0.2, [f for f in forks if 2 < f < m - 3])
    o = unit - line[:, None]
    ou, ov = (o @ U) * (ku * half[0])[:, None], (o @ Vv) * (kv * half[1])[:, None]
    # each ring drawn in until it fits its box: round, never cut flat
    ou *= np.minimum(1.0, (half[0] + PROUD - np.abs(off[0])) / np.abs(ou).max(1))[:, None]
    ov *= np.minimum(1.0, (half[1] + PROUD - np.abs(off[1])) / np.abs(ov).max(1))[:, None]
    limb = C[:, None] + ou[..., None] * U + ov[..., None] * Vv
    skin.tube(into_box(limb), 1.5, 2.6)
    limb_parts = 1
    # strands wound round it, each over its own stretch
    wind = rng.choice([-1, 1]) * rng.uniform(3.6, 5.2)
    turn0 = rng.uniform(0, 2 * np.pi)
    for j in range(3):
        ii = np.arange(m)
        ang = turn0 + 2 * np.pi * j / 3 + rng.normal(0, 0.3) + wind * s + 0.6 * R.noise(rng, m, 9.0)
        girth = rng.uniform(0.8, 1.0) * (1 + 0.12 * R.noise(rng, m, 8.0))
        P = np.array([place(i, g, 0.5) for i, g in zip(ii, ang)])
        r = 0.42 * girth * half.min() * k
        skin.tube(into_box(rings(P, r, 8, rng, 0.1)), rng.uniform(1.3, 2.0), 1.6)
        limb_parts += 1
    # toes gripping the stone where it leaves it and where it ends
    for end, count, girth in ((0, int(rng.integers(4, 7)), 1.0), (m - 1, int(rng.integers(2, 4)), 0.7)):
        n = e if end == 0 else -e
        wall = (a if end == 0 else b).copy()
        for g in np.linspace(0, 2 * np.pi, count, endpoint=False) + rng.uniform(0, 6):
            for _ in range(6):
                ang = g + rng.normal(0, 0.35)
                i = int(np.clip(end + (1 if end == 0 else -1) * rng.uniform(0.2, 0.5) / STEP, 1, m - 2))
                out = np.cos(ang) * U + np.sin(ang) * Vv
                land = wall + out * (np.array([half[0] * abs(np.cos(ang)) + half[1] * abs(np.sin(ang))]) + rng.uniform(0.1, 0.3))
                got = toe(rng, stone, place(i, ang, 0.8), land, n, girth * rng.uniform(0.28, 0.42) * half.min() * k[i], rng.uniform(0.25, 0.6))
                if got:
                    skin.tube(rings(got[0], got[1], 6, rng, 0.14), rng.uniform(1.2, 2.0), 1.5)
                    break
    # the room's twigs: bending, tapering, a knuckle and a fork or two on each
    hang = [(C[i], 0.8 * k[i] * half.min()) for i in range(2, m - 2)]
    for tw in body["twigs"]:
        p, q, r0 = np.array(tw[0]), np.array(tw[1]), 1.25 * tw[2]
        i = int(np.argmin(np.linalg.norm(line - p, axis=1)))
        n = max(int(np.linalg.norm(q - p) / STEP), 4)
        u = np.linspace(0, 1, n + 1)
        side = np.cross(q - p, rng.normal(0, 1, 3))
        side /= np.linalg.norm(side)
        P = C[i] + np.outer(u, q - C[i]) + np.outer(np.sin(np.pi * u) * rng.uniform(0.06, 0.12) * np.linalg.norm(q - p), side)
        P += 0.03 * np.column_stack([R.noise(rng, n + 1, 5.0) for _ in range(3)]) * np.sin(np.pi * u)[:, None]
        rad = r0 * (1.0 - 0.6 * u ** 0.7)
        kn = sorted(rng.choice(np.arange(n // 4, n - 2), size=min(int(rng.integers(1, 3)), n - 2 - n // 4), replace=False))
        skin.tube(rings(P, rad, 7, rng, 0.14, kn), rng.uniform(1.3, 2.0), 1.6)
        hang += [(P[j], rad[j]) for j in range(2, n - 1)]
        for j in kn:
            d = (P[j + 1] - P[j]) + rng.uniform(0.6, 1.1) * np.linalg.norm(P[j + 1] - P[j]) * side * rng.choice([-1, 1]) + rng.normal(0, 0.02, 3)
            Q = wander(rng, P[j], d, rng.uniform(0.3, 0.7), 0.45, (0, 0, -0.6), 0.05)
            keep = next((x for x in range(2, len(Q)) if stone(Q[x])), len(Q))
            if keep > 3:
                skin.tube(rings(Q[:keep], taper(keep, 0.6 * rad[j]), 5, rng, 0.1), rng.uniform(1.3, 2.0), 1.2)
                hang += [(Q[x], 0.0) for x in range(1, keep - 1)]
    V, _, _, _, part = skin.arrays()
    for i in range(limb_parts):  # the check: the limb in its box
        assert np.all(V[part == i] >= lo - PROUD - 1e-9) and np.all(V[part == i] <= hi + PROUD + 1e-9), name

    def thinned(P, _part=None):
        thin = a + (P - a) * TIP
        return [thin, P, P, thin]

    ws = [solid[0] - THIN, solid[0], solid[1], solid[1] + THIN]
    lofts = [skin.loft(name, "root", ws, thinned)]

    # hair rootlets hanging from it
    hair = Skin()
    for _ in range(int(rng.integers(24, 38))):
        p, r = hang[int(rng.integers(len(hang)))]
        p = p + np.array([*rng.normal(0, 0.4 * r, 2), -0.6 * r])
        r0 = rng.uniform(0.005, 0.009) * (1.8 if rng.random() < 0.2 else 1.0)
        Q = wander(rng, p, [*rng.normal(0, 0.35, 2), -1.0], rng.uniform(0.15, 0.7), 0.5, (0, 0, -2.0), 0.07)
        keep = next((x for x in range(1, len(Q)) if stone(Q[x])), len(Q))
        if keep > 2:
            hair.tube(rings(Q[:keep], taper(keep, r0, 0.003, 0.6), 3, rng, 0.0), rng.uniform(1.4, 2.4), 0.0, ends=False)
    lofts.append(hair.loft(name + "_hair", "root", ws, thinned))

    # the collar: blocks it pried out of the wall, sunk back in past its solid
    pry = Skin()
    sunk = []
    for end, count, far in ((0, int(rng.integers(5, 8)), 1.0), (m - 1, int(rng.integers(2, 4)), 0.75)):
        n = e if end == 0 else -e
        wall = (a if end == 0 else b)
        for g in np.linspace(0, 2 * np.pi, count, endpoint=False) + rng.uniform(0, 6):
            dims = rng.uniform(0.2, 0.34, 2) * far
            out = np.cos(g) * U + np.sin(g) * Vv
            c = wall + out * (half[0] * abs(np.cos(g)) + half[1] * abs(np.sin(g)) + 0.4 * dims.min() + rng.uniform(0.0, 0.05))
            if not stone(c - 0.04 * n) or stone(c + 0.05 * n):
                continue
            # leaning away from the root, shoved out
            lean = np.cross(n, out) * rng.uniform(0.1, 0.35) + out * rng.normal(0, 0.15) + n * rng.normal(0, 0.3)
            B, F = G.cbox([0, 0, 0], [dims[0], dims[1], 0.28])
            frame = np.column_stack([U, Vv, n]) @ rot(lean @ U, lean @ Vv, lean @ n)
            P = c + (B @ frame.T) + n * (rng.uniform(0.03, 0.09) * far - 0.14)
            P += n * max(0.0, 0.012 - ((P - wall) @ n).max())
            pry.add(P, F, None, rng.uniform(0.75, 1.3))
            sunk.append(np.broadcast_to(-n * (((P - wall) @ n).max() + 0.01), P.shape))
    if pry.parts:
        back = np.vstack(sunk)
        lofts.append(pry.loft(name + "_pry", "stone", ws, lambda P, _p: [P + back, P, P, P + back]))
    return lofts


def rot(x, y, z):
    return G.rotx(x) @ G.roty(y) @ G.rotz(z)


def grow(rid):
    """The room's grown lofts; none when it has no root."""
    with open(os.path.join(ROOMS, rid + ".json")) as fh:
        room = json.load(fh)
    out = []
    for i, body in enumerate(b for b in room["bodies"] if b["kind"] == "root"):
        name = body["lofts"][0]
        out += root(body, Stone(room, 0.5 * (body["boxes"][0][0][3] + body["boxes"][0][1][3])), name)
    return out


def main():
    ids = sys.argv[1:] or sorted(os.path.basename(f)[:-5] for f in glob.glob(os.path.join(ROOMS, "*.json")))
    os.makedirs(OUT, exist_ok=True)
    for rid in ids:
        lofts = grow(rid)
        if not lofts:
            continue
        pack.write(os.path.join(OUT, rid + ".glb"), lofts)
        with open(os.path.join(OUT, rid + ".glb.import"), "w") as f:  # Godot reads packs raw
            f.write('[remap]\n\nimporter="keep"\n')
        print("growth %s: %d roots, %d triangles a cut (%s)" % (rid, sum(lo.material == "root" and not lo.name.endswith("_hair") for lo in lofts),
              sum(len(lo.tris) for lo in lofts), ", ".join("%s %d" % (lo.name.split("_", 1)[1], len(lo.tris)) for lo in lofts)))


if __name__ == "__main__":
    main()
