"""The Passages' pieces (T2186), for a room's dress(room, kit): see README.md beside this file.
Below HEAD (2.2 m over a floor) a piece stands at most RELIEF off its collider; from the ledge up depth is free, inside
the room's own footprint. A Wall's own axes are kit's: x along it, y into its stone, z up."""
import numpy as np
from scipy.spatial import ConvexHull

HEAD, RELIEF = 2.2, 0.038
LEDGE = (0.15, 0.125)  # the string course: how far it stands out, its height
JETTY = 0.10  # the upper wall stands this far out on the ledge
SPRING = HEAD + LEDGE[1]
RIB = (0.13, 0.15)  # a vault rib: width, depth
DARK = 0.38  # every stone's tone: the Passages' stone is dark, their own lights strong, so his lamp is a pool
UP = np.array([0, 0, 1.0])


class Wall:
    """A wall face from p0 (its foot) along `along`, its stone toward `into`, L long."""

    def __init__(self, p0, along, into, L, span=(-60.0, 60.0)):
        self.p0, self.along, self.into, self.L = np.asarray(p0, float), np.asarray(along, float), np.asarray(into, float), L
        self.span, self.gain = np.asarray(span, float), 1.0  # gain: its stones' tone, where a key lands

    def __call__(self, P):
        P = np.asarray(P, float)
        return self.p0 + P[:, :1] * self.along + P[:, 1:2] * self.into + P[:, 2:3] * UP

    def local(self, W):
        d = np.asarray(W, float) - self.p0
        return np.column_stack([d @ self.along, d @ self.into, d @ UP])


class Level:
    """A floor at height z as a Wall's axes: x is world x, the wall's z is world y, its stone is down."""

    def __init__(self, z, span=(-60.0, 60.0)):
        self.z, self.span = z, np.asarray(span, float)

    def __call__(self, P):
        P = np.asarray(P, float)
        return np.column_stack([P[:, 0], P[:, 2], self.z - P[:, 1]])


def hull(P):
    """The convex solid about the points."""
    P = np.asarray(P, float)
    h = ConvexHull(P)
    F = h.simplices.copy()
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    flip = np.einsum("ij,ij->i", n, h.equations[:, :3]) < 0
    F[flip] = F[flip][:, ::-1]
    return P, F


def put(room, wall, mat, V, F, tone=1.0, kind="stone"):
    """A piece in the wall's axes (wall None: world), on the wall's span."""
    room.span, room.kind, room.face = (wall.span if wall is not None else np.array([-60.0, 60.0])), kind, None
    room.add(mat, V, F, fr=wall, tone=tone * (DARK * getattr(wall, "gain", 1.0) if mat == "stone" else 1.0))


class _Dark:
    """The room for kit's makers: their stones' tones darkened as put()'s."""

    def __init__(self, room, gain):
        self.room, self.gain = room, gain

    def add(self, mat, V, F, fr=None, tone=1.0):
        self.room.add(mat, V, F, fr=fr, tone=tone * DARK * self.gain)


def use(room, wall):
    room.span, room.kind, room.face = wall.span, "stone", None
    return _Dark(room, wall.gain)


def clear(room, wall):
    """The rule's stones off the wall's face (within its span), to lay it by hand."""
    def mine(pc):
        f = pc["face"]
        if f is None or pc["kind"] == "core" or pc["span"][0] < wall.span[0] - 1e-6 or pc["span"][1] > wall.span[1] + 1e-6 or f.n @ wall.into > -0.9:
            return False
        x, y, z = wall.local(pc["V"].mean(0)[None])[0]
        return abs(y) < 0.25 and -0.01 < x < wall.L + 0.01
    room.pieces = [pc for pc in room.pieces if not mine(pc)]


def courses(room, kit, wall, rng, x0, x1, z0, z1, out, tone=(0.8, 1.0), ch=0.45, bl=0.95, proud=0.006, bevel=0.006, hole=None, gone=0.0):
    """Coursed stones standing `out` off the face."""
    kit.ashlar(use(room, wall), wall, x0, x1, z0, z1, -out, 0.06, rng, ch=ch, bl=bl, hole=hole, proud=proud, bevel=bevel, tone=tone, gone=gone)


def lower(room, kit, wall, rng, strips, plinth=0.32, tone=(0.65, 1.2)):
    """The wall under the ledge in upright strips [(x0, x1, kind)]: "wall", "pier" (a pilaster, proud and pale, on a
    base), "sunk" (a blind arch's field, flush and dark), "shaft" (a slim pale colonnette), "open" (nothing: a doorway), "shut" (a walled-up doorway)."""
    for x0, x1, kind in strips:
        if kind == "open":
            continue
        if kind == "pier":
            courses(room, kit, wall, rng, x0 - 0.03, x1 + 0.03, 0, plinth + 0.13, 0.03, (0.75, 0.9), ch=0.45, bl=2, proud=0.002)
            courses(room, kit, wall, rng, x0, x1, plinth + 0.13, HEAD - 0.13, 0.026, (1.05, 1.3), ch=0.36, bl=2, proud=0.004)
            courses(room, kit, wall, rng, x0 - 0.03, x1 + 0.03, HEAD - 0.13, HEAD, 0.03, (1.1, 1.3), bl=2, proud=0.002)
        elif kind == "sunk":
            courses(room, kit, wall, rng, x0, x1, 0, plinth, 0.026, (0.62, 0.78), bl=1.3)
            courses(room, kit, wall, rng, x0, x1, plinth, plinth + 0.1, 0.03, (1.0, 1.2), bl=2, proud=0.002)
            courses(room, kit, wall, rng, x0, x1, plinth + 0.1, HEAD, 0.0, (0.42, 0.56), ch=0.42, bl=0.7, proud=0.004, bevel=0.003)
        elif kind == "shaft":
            courses(room, kit, wall, rng, x0 - 0.02, x1 + 0.02, 0, plinth + 0.1, 0.03, (0.8, 1.0), bl=2, proud=0.002)
            courses(room, kit, wall, rng, x0, x1, plinth + 0.1, HEAD - 0.1, 0.028, (1.25, 1.6), ch=0.6, bl=2, proud=0.004)
            courses(room, kit, wall, rng, x0 - 0.02, x1 + 0.02, HEAD - 0.1, HEAD, 0.03, (1.2, 1.5), bl=2, proud=0.002)
        elif kind == "shut":
            courses(room, kit, wall, rng, x0, x1, 0, HEAD, 0.0, (0.6, 1.3), ch=0.27, bl=0.42, proud=0.014, bevel=0.004)
        else:
            courses(room, kit, wall, rng, x0, x1, 0, plinth, 0.026, (0.62, 0.78), bl=1.3)
            courses(room, kit, wall, rng, x0, x1, plinth, HEAD, 0.012, tone, ch=(HEAD - plinth) / 4)


def ledge(room, kit, wall, rng, x0=None, x1=None, tone=(1.0, 1.25)):
    """The string course at head height: chamfered under, in stones about 0.6 m long."""
    x0, x1 = 0.0 if x0 is None else x0, wall.L if x1 is None else x1
    d, h = LEDGE
    prof = [(0.0, HEAD), (-0.04, HEAD), (-d, HEAD + 0.55 * h), (-d, HEAD + h), (0.0, HEAD + h)]
    n = max(int(round((x1 - x0) / 0.6)), 1)
    cuts = np.linspace(x0, x1, n + 1)
    cuts[1:-1] += rng.uniform(-0.08, 0.08, n - 1)
    for a, b in zip(cuts[:-1], cuts[1:]):
        put(room, wall, "stone", *kit.xprism(prof, a, b), tone=rng.uniform(*tone))


def lunette(room, kit, wall, rng, x0, x1, R, holes=(), tone=(0.3, 0.6), ch=0.36, bl=0.7, pushed=0.0, high=0.8):
    """The upper wall on the ledge under the vault's wall arch (x0..x1 its span, R its radius), round the arches in
    `holes` [(a0, a1, R, width)]; `pushed` of its stones stand out askew; a backing `high` up the face. Then the wall arch."""
    put(room, wall, "stone", *kit.block([(0, HEAD), (wall.L, HEAD), (wall.L, HEAD + high), (0, HEAD + high)], -0.003, 0.03), tone=0.3)
    out = kit.half_open(x0 + RIB[0], x1 - RIB[0], SPRING, R - RIB[0])
    cx = (x0 + x1) / 2
    top = SPRING + np.sqrt((R - RIB[0]) ** 2 - (R - (x1 - x0) / 2) ** 2)
    hs = [((a0 + a1) / 2, kit.half_open(a0, a1, SPRING, r, grow=w)) for a0, a1, r, w in holes]
    zs = np.linspace(SPRING, top, max(int(round((top - SPRING) / ch)), 1) + 1)
    for c, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        edges = [(cx - out(za), cx - out(zb))]
        for hx, half in hs:
            if half(za) > 0:
                edges += [(hx - half(za), hx - half(zb)), (hx + half(za), hx + half(zb))]
        edges += [(cx + out(za), cx + out(zb))]
        for (la, lb), (ra, rb) in zip(edges[0::2], edges[1::2]):
            lo, hi = max(la, lb), min(ra, rb)
            if ra - la < 0.05:
                continue
            cuts = np.arange(lo + bl * (0.5 if c % 2 else 0.9), hi - 0.2, bl) + rng.uniform(-0.08, 0.08)
            cuts = cuts[(cuts > lo + 0.12) & (cuts < hi - 0.12)]
            es = [(la, lb)] + [(q, q) for q in cuts] + [(ra, rb)]
            for (a0, a1), (b0, b1) in zip(es[:-1], es[1:]):
                poly = np.array([(a0, za), (max(b0, a0 + 0.01), za), (max(b1, a1 + 0.01), zb), (a1, zb)])
                y = -JETTY - 0.012 * rng.random()
                if rng.random() < pushed:
                    c2 = poly.mean(0)
                    a = rng.uniform(-0.12, 0.12)
                    poly = (poly - c2) @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]]) * 0.93 + c2
                    y -= rng.uniform(0.04, 0.11)
                put(room, wall, "stone", *kit.block(poly, y, 0.0, 0.006), tone=rng.uniform(*tone))
    ring = kit.voussoirs(x0 + RIB[0], x1 - RIB[0], SPRING, R - RIB[0], n=max(3, int(round(0.8 * R / 0.3))), width=RIB[0])
    kit.stones(use(room, wall), wall, ring, -JETTY - RIB[1], -JETTY + 0.02, rng, proud=0.01, bevel=0.01, tone=(0.95, 1.2))


def arch_head(room, kit, wall, rng, a0, a1, R, width=0.13, field=(0.4, 0.55), gone=0.0, bars=0, shut=False):
    """An arch's head on the upper wall: two orders of voussoirs and a hood mould round a field as deep as the jetty
    (dark: a tympanum; `bars` stone mullions on it; shut: walled up); returns its hole for lunette()."""
    g = use(room, wall)
    kit.stones(g, wall, kit.voussoirs(a0, a1, SPRING, R, n=max(3, int(round(0.9 * R / 0.24))), width=width), -JETTY - 0.06, 0.0, rng,
               proud=0.012, bevel=0.01, tone=(1.0, 1.3), gone=gone)
    kit.stones(g, wall, kit.voussoirs(a0 + 0.07, a1 - 0.07, SPRING, R - 0.07, n=max(3, int(round(0.9 * R / 0.3))), width=0.07), -0.055, 0.0, rng,
               proud=0.006, bevel=0.006, tone=(0.8, 1.0), gone=gone)
    hood = kit.voussoirs(a0 - width, a1 + width, SPRING, R + width, n=max(3, int(round(0.9 * R / 0.4))), width=0.05)
    kit.stones(g, wall, hood, -JETTY - 0.1, -JETTY + 0.02, rng, proud=0.004, bevel=0.006, tone=(1.05, 1.3), gone=gone)
    for s, x in ((-1, a0 - width - 0.05), (1, a1 + width + 0.05)):  # label stops
        put(room, wall, "stone", *hull([(x + s * dx, -JETTY - dy, SPRING + dz) for dx, dy, dz in
                                        [(-0.06, 0, 0), (0.06, 0, 0), (-0.06, 0, 0.12), (0.06, 0, 0.12), (-0.04, 0.12, 0.04), (0.04, 0.12, 0.04),
                                         (-0.05, 0.11, 0.12), (0.05, 0.11, 0.12)]]), tone=rng.uniform(1.05, 1.3))
    b0, b1, r = a0 + 0.14, a1 - 0.14, R - 0.14
    half = kit.half_open(b0, b1, SPRING, r)
    cx, top = (a0 + a1) / 2, kit.arch(b0, b1, SPRING, r)[3]
    ch = 0.2 if shut else 0.3
    zs = np.linspace(SPRING, top, max(int(round((top - SPRING) / ch)), 2) + 1)
    for c, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        xs = [-half(za)] + ([0.0] if c % 2 and half(zb) > 0.1 else []) + [half(za)]
        for xa, xb in zip(xs[:-1], xs[1:]):
            poly = [(cx + xa, za), (cx + xb, za), (cx + min(xb, half(zb)), zb), (cx + max(xa, -half(zb)), zb)]
            poly = [p for i, p in enumerate(poly) if i == 0 or abs(p[0] - poly[i - 1][0]) + abs(p[1] - poly[i - 1][1]) > 1e-6]
            if len(poly) >= 3:
                put(room, wall, "stone", *kit.block(poly, -0.012 * rng.random() if shut else -0.003, 0.05), tone=rng.uniform(*field), kind="tympanum")
    for k in range(bars):
        x = b0 + (k + 1) * (b1 - b0) / (bars + 1)
        zt = SPRING + np.sqrt(max(r * r - (abs(x - cx) + r - (b1 - b0) / 2) ** 2, 0.0))
        put(room, wall, "stone", *hull([(x + dx, y, z) for dx in (-0.025, 0.025) for y in (-0.045, 0.0) for z in (SPRING, zt)]),
            tone=rng.uniform(0.85, 1.05))
    return (a0, a1, R, width)


def corbel(room, rng, p, d, tone=(1.05, 1.3)):
    """A pier's corbel under a rib's foot: three steps out along d (level, unit) from p at the ledge's foot."""
    d = np.asarray(d, float)
    s = np.array([-d[1], d[0], 0.0])
    for k, (out, w, z0, z1) in enumerate([(0.1, 0.07, HEAD, HEAD + 0.05), (0.17, 0.1, HEAD + 0.05, HEAD + 0.1), (0.24, 0.13, HEAD + 0.1, SPRING + 0.03)]):
        P = [np.asarray(p, float) + d * a + s * b + UP * z for a in (-0.05, out) for b in (-w, w) for z in (z0, z1)]
        put(room, None, "stone", *hull(P), tone=rng.uniform(*tone))


def arc(a, b, n):
    """n + 1 points from a rising to b on a circle level at b."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d, h = np.linalg.norm((b - a)[:2]), b[2] - a[2]
    R = (d * d + h * h) / (2 * h)
    th = np.linspace(np.arcsin(min(d / R, 1.0)), 0.0, n + 1)
    e = (b - a) * [1, 1, 0] / d
    return a + np.outer(d - R * np.sin(th), e) + np.outer(h - R + R * np.cos(th), UP)


def rib(room, rng, path, tone=(0.95, 1.25), size=RIB, every=2):
    """A vault rib under a path: stones of `every` steps, chamfered to a narrow soffit."""
    P = np.asarray(path, float)
    w, dp = size
    t = np.gradient(P, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    side = np.cross(t, UP)
    side /= np.linalg.norm(side, axis=1, keepdims=True) + 1e-9
    dn = np.cross(t, side)
    dn *= np.where(dn[:, 2:3] > 0, -1, 1)

    def ring(i):
        return [P[i] + side[i] * a + dn[i] * b for a, b in ((-w / 2, -0.03), (w / 2, -0.03), (w / 2, 0.55 * dp), (0.3 * w, dp), (-0.3 * w, dp), (-w / 2, 0.55 * dp))]
    for i in range(0, len(P) - 1, every):
        j = min(i + every, len(P) - 1)
        put(room, None, "stone", *hull(ring(i) + ring(j)), tone=rng.uniform(*tone), kind="rib")


def vault(room, kit, rng, lo, hi, rise=1.3, boss=0.12, tone=(0.2, 0.42), holes=(), thick=0.1, m=5, ns=3, size=RIB):
    """A ribbed vault over the rect lo..hi (inside the jetties) springing at SPRING: wall arches `rise` high, two
    diagonal ribs to a boss, four webs in courses; holes [(centre xyz, radius)]: web stones fallen. Returns each
    wall arch's radius: [front (y lo), back, x lo side, x hi side]."""
    x0, y0, x1, y1 = lo[0], lo[1], hi[0], hi[1]
    B = np.array([(x0 + x1) / 2, (y0 + y1) / 2, SPRING + rise + boss])
    C = {k: np.array([x, y, SPRING]) for k, (x, y) in {"00": (x0, y0), "10": (x1, y0), "01": (x0, y1), "11": (x1, y1)}.items()}
    diag = {k: arc(c, B, 2 * m) for k, c in C.items()}
    for k in diag:
        rib(room, rng, diag[k], size=size)
    put(room, None, "stone", *hull([B + [0.17 * np.cos(a), 0.17 * np.sin(a), z] for a in np.arange(8) * np.pi / 4 for z in (-0.24, 0.0)]
                                    + [B + [0, 0, -0.3]]), tone=1.2, kind="rib")
    Rs = []
    for a, b in (("00", "10"), ("11", "01"), ("01", "00"), ("10", "11")):  # each wall arch from its left foot, seen from inside
        s = np.linalg.norm(C[b] - C[a])
        R = (rise * rise + s * s / 4) / s
        Rs.append(R)
        line = kit.arch_line(0, s, 0, R, n=m + 1)
        A = C[a] + np.outer(line[:, 0], (C[b] - C[a]) / s) + np.outer(line[:, 1], UP)
        D = np.vstack([diag[a][::2], diag[b][::2][::-1][1:]])
        S = np.array([A + (D - A) * u for u in np.linspace(0, 1, ns + 1)])  # (ns + 1, 2 m + 1, 3)
        for i in range(2 * m):
            for j in range(ns):
                q = np.array([S[j, i], S[j, i + 1], S[j + 1, i + 1], S[j + 1, i]])
                c = q.mean(0)
                if any(np.linalg.norm(c - np.asarray(h)) < r for h, r in holes):
                    continue
                n = np.cross(q[2] - q[0], q[3] - q[1])
                if np.linalg.norm(n) < 1e-6:
                    continue
                n /= np.linalg.norm(n)
                n *= 1 if n @ (c - (B - [0, 0, rise + 0.4])) > 0 else -1
                try:
                    put(room, None, "stone", *hull(np.vstack([q - n * 0.005, q + n * thick])), tone=rng.uniform(*tone), kind="rib")
                except Exception:  # a sliver at a foot
                    pass
    return Rs


def band(room, kit, wall, rng, top, tone=(0.5, 0.9), high=0.8):
    """The upper wall under a low ceiling: one course on the ledge up to `top`, the backing behind it."""
    put(room, wall, "stone", *kit.block([(0, HEAD), (wall.L, HEAD), (wall.L, HEAD + high), (0, HEAD + high)], -0.003, 0.03), tone=0.3)
    courses(room, kit, wall, rng, 0, wall.L, SPRING, top, JETTY, tone, ch=top - SPRING, bl=0.6)


def ceiling(room, rng, lo, hi, z=2.44, beam=(0.16, 0.18), every=0.5, holes=(), tone=(0.35, 0.6)):
    """A crypt's flat ceiling over the rect, all under z + beam + 0.07: stone beams across x on the jetties, slabs
    over them; holes [(centre xyz, radius)]: a slab gone, the beam through it broken to two stubs."""
    x0, y0, x1, y1 = lo[0], lo[1], hi[0], hi[1]
    n = max(int(round((y1 - y0) / every)), 1)
    ys = np.linspace(y0, y1, n + 1)
    bw, bh = beam

    def box(xa, xb, ya, yb, za, zb, t, skew=0.0):
        put(room, None, "stone", *hull([(x, y + (skew if x == xb else 0), zz) for x in (xa, xb) for y in (ya, yb) for zz in (za, zb)]), tone=t, kind="rib")
    for i, y in enumerate(ys):
        hit = [h for h, r in holes if abs(y - h[1]) < r]
        ya, yb = max(y - bw / 2, y0), min(y + bw / 2, y1)
        if hit:
            h, r = hit[0], [r for hh, r in holes if hh is hit[0]][0]
            box(x0, h[0] - 0.7 * r, ya, yb, z, z + bh, rng.uniform(0.7, 1.0))
            box(h[0] + 0.8 * r, x1, ya, yb, z, z + bh, rng.uniform(0.7, 1.0))
        else:
            box(x0, x1, ya, yb, z, z + bh, rng.uniform(0.7, 1.0))
        if i < n:
            cuts = np.r_[x0, np.arange(x0 + rng.uniform(0.4, 0.8), x1 - 0.3, 0.7), x1]
            for xa, xb in zip(cuts[:-1], cuts[1:]):
                c = np.array([(xa + xb) / 2, (y + ys[i + 1]) / 2, z + bh])
                if not any(np.linalg.norm(c[:2] - np.asarray(h)[:2]) < r for h, r in holes):
                    box(xa + 0.004, xb - 0.004, y, ys[i + 1], z + bh - 0.01 * rng.random(), z + bh + 0.06, rng.uniform(*tone))


def flags(room, kit, rng, x0, y0, x1, y1, z, span=(-60.0, 60.0), row=0.62, flag=0.8, tone=(1.0, 1.7), top=(0.012, 0.034), worn=None):
    """Worn flagstones over the rect on the floor at z, rows along x; worn (y0, y1): a path's rows, lower and paler."""
    lv = Level(z, span)
    ys = np.linspace(y0, y1, max(int(round((y1 - y0) / row)), 1) + 1)
    for c, (ya, yb) in enumerate(zip(ys[:-1], ys[1:])):
        cuts, x = [], x0 + rng.uniform(0.35, 0.9) * flag
        while x < x1 - 0.3:
            cuts.append(x)
            x += rng.uniform(0.6, 1.2) * flag
        xs = [x0] + cuts + [x1]
        for xa, xb in zip(xs[:-1], xs[1:]):
            on = worn is not None and worn[0] < (xa + xb) / 2 < worn[1]
            h = rng.uniform(top[0], (top[0] + top[1]) / 2) if on else rng.uniform(*top)
            poly = [(xa, ya), (xb, ya), (xb, yb), (xa, yb)]
            put(room, lv, "stone", *kit.block(poly, -h + 0.006, 0.02, 0.006), tone=rng.uniform(*tone) * (1.2 if on else 1.0))


def threshold(room, kit, rng, x0, x1, y0, y1, z, span=(-60.0, 60.0)):
    """A doorway's sill, worn to a dish: five strips along the way through, the middle ones low."""
    lv = Level(z, span)
    xs = np.linspace(x0, x1, 6)
    for k, (xa, xb) in enumerate(zip(xs[:-1], xs[1:])):
        h = (0.036, 0.02, 0.01, 0.018, 0.036)[k]
        put(room, lv, "stone", *kit.block([(xa, y0), (xb, y0), (xb, y1), (xa, y1)], -h, 0.02), tone=(0.95, 1.2, 1.4, 1.25, 0.95)[k])


def dead_root(room, rng, path, r0, r1, tone=(1.6, 2.6), n=5):
    """A dead root as a plain loft along the path, thinning r0 to r1: one convex piece a step."""
    P = np.asarray(path, float)
    r = np.linspace(r0, r1, len(P))
    t = np.gradient(P, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    u = np.cross(t, [0.31, 0.52, 0.8])
    u /= np.linalg.norm(u, axis=1, keepdims=True)
    v = np.cross(t, u)
    ang = np.linspace(0, 2 * np.pi, n, endpoint=False) + rng.uniform(0, 1)
    ring = [P[i] + r[i] * (np.outer(np.cos(ang), u[i]) + np.outer(np.sin(ang), v[i])) for i in range(len(P))]
    k = rng.uniform(*tone)
    for i in range(len(P) - 1):
        put(room, None, "root", *hull(np.vstack([ring[i], ring[i + 1]])), tone=k, kind="root")


def creep(room, wall, rng, x, z0, z1, r=0.014, kids=1, lean=0.0):
    """A dead root creeping down the wall's face from (x, z0) to z1: a strap 4 r wide flat on the stone, within
    RELIEF of it, winding, forking `kids` deep."""
    n = max(int((z0 - z1) / 0.12), 2)
    d = lean + np.cumsum(rng.normal(0, 0.02, n))
    xs = x + np.cumsum(np.r_[0, d])
    zs = np.linspace(z0, z1, n + 1)
    wide = np.linspace(2.0, 0.8, n + 1) * r
    k = rng.uniform(1.6, 2.6)
    for i in range(n):
        P = [(xs[j] + s * wide[j], -y, zs[j]) for j in (i, i + 1) for s, y in ((-1, 0.012), (-0.5, 2 * r), (0.5, 2 * r), (1, 0.012), (0, 0.0))]
        put(room, wall, "root", *hull(P), tone=k, kind="root")
    if kids:
        i = rng.integers(n // 3, n - 1)
        creep(room, wall, rng, xs[i], zs[i], max(zs[i] - rng.uniform(0.5, 1.0), 0.02), 0.7 * r, kids - 1, d[i] + rng.choice([-0.05, 0.05]))


def pried(room, kit, wall, rng, x0, x1, z0, z1, tone=(0.75, 1.1), gone=0.18):
    """The courses a root pried apart: stones askew and proud to the relief's limit, dark gaps where one fell."""
    zs = np.linspace(z0, z1, max(int(round((z1 - z0) / 0.4)), 1) + 1)
    put(room, wall, "dark", *kit.block([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], -0.002, 0.05), kind="tympanum")
    for c, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        xs = np.r_[x0, np.arange(x0 + (0.3 if c % 2 else 0.55), x1 - 0.2, 0.55) + rng.uniform(-0.05, 0.05), x1]
        for xa, xb in zip(xs[:-1], xs[1:]):
            if rng.random() < gone:
                continue
            poly = np.array([(xa + 0.012, za + 0.012), (xb - 0.012, za + 0.012), (xb - 0.012, zb - 0.012), (xa + 0.012, zb - 0.012)])
            c2, a = poly.mean(0), rng.uniform(-0.06, 0.06)
            poly = (poly - c2) @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]]) * 0.95 + c2
            put(room, wall, "stone", *kit.block(poly, -rng.uniform(0.008, RELIEF - 0.008), 0.05, 0.006), tone=rng.uniform(*tone))


def flakes(room, rng, lv, x0, y0, x1, y1, n):
    """Spalled flakes lying on the floor within the rect, none thicker than the relief."""
    for _ in range(n):
        c = np.array([rng.uniform(x0, x1), rng.uniform(y0, y1)])
        a, s = rng.uniform(0, 3), rng.uniform(0.05, 0.14)
        pts = [(c[0] + s * k * np.cos(a + t), -h, c[1] + s * k * np.sin(a + t)) for t, k in zip(np.arange(5) * 1.26, rng.uniform(0.6, 1.0, 5))
               for h in (0.0, rng.uniform(0.015, RELIEF - 0.004))]
        put(room, lv, "stone", *hull(pts), tone=rng.uniform(0.8, 1.3))


def block_on(room, rng, p, size=(0.3, 0.2, 0.16), tone=(0.8, 1.2)):
    """A fallen block lying at p (its foot's middle), turned: only above HEAD or where he cannot stand."""
    a, b = rng.uniform(0, 3), rng.uniform(-0.25, 0.25)
    Rz = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
    Rx = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
    P = np.array([(x, y, z) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (0, 1)]) * size @ (Rz @ Rx).T
    P[:, 2] -= P[:, 2].min()
    put(room, None, "stone", *hull(P + np.asarray(p, float)), tone=rng.uniform(*tone))


def cell(lo, hi, z=0.0, spans=None):
    """The four walls of a cell lo..hi (x, y) seen from inside: front (y lo), back (y hi), xlo, xhi; spans by name."""
    x0, y0, x1, y1 = lo[0], lo[1], hi[0], hi[1]
    sp = {**dict.fromkeys(("front", "back", "xlo", "xhi"), (-60, 60)), **(spans or {})}
    return {"front": Wall((x0, y0, z), (1, 0, 0), (0, -1, 0), x1 - x0, sp["front"]), "back": Wall((x1, y1, z), (-1, 0, 0), (0, 1, 0), x1 - x0, sp["back"]),
            "xlo": Wall((x0, y1, z), (0, -1, 0), (-1, 0, 0), y1 - y0, sp["xlo"]), "xhi": Wall((x1, y0, z), (0, 1, 0), (1, 0, 0), y1 - y0, sp["xhi"])}
