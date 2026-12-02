"""Pieces the moon room, the court, the cell and the thicket add to passage.py's (T2187)."""
import numpy as np

import passage as P


class Ceil:
    """A ceiling's underside at z as a Wall's axes: x is world x, the wall's z is world y, its stone is up."""

    def __init__(self, z, span=(-60.0, 60.0), gain=1.0):
        self.z, self.span, self.gain = z, np.asarray(span, float), gain

    def __call__(self, Q):
        Q = np.asarray(Q, float)
        return np.column_stack([Q[:, 0], Q[:, 2], self.z + Q[:, 1]])


class Floor(P.Level):
    """passage.Level with a gain: its flags' tone where a key lands."""

    def __init__(self, z, span=(-60.0, 60.0), gain=1.0):
        super().__init__(z, span)
        self.gain = gain


def drop(room, test):
    """The pieces the test picks taken off the room."""
    room.pieces = [pc for pc in room.pieces if not test(pc)]


def on_plane(a, s, c, kinds=("stone", "arch", "rib", "tympanum")):
    """A test for drop(): the rule's pieces laid on the plane (normal axis a, side s, at c)."""
    return lambda pc: pc["face"] is not None and pc["kind"] in kinds and pc["face"].key() == (a, s, round(c, 4))


def minus(r, cuts):
    """The rect (x0 y0 x1 y1) less each cut rect, as rects no thinner than 6 cm."""
    out = [r]
    for c in cuts:
        nxt = []
        for x0, y0, x1, y1 in out:
            if c[0] >= x1 or c[2] <= x0 or c[1] >= y1 or c[3] <= y0:
                nxt.append((x0, y0, x1, y1))
                continue
            nxt += [(x0, y0, x1, c[1]), (x0, c[3], x1, y1), (x0, max(y0, c[1]), c[0], min(y1, c[3])), (c[2], max(y0, c[1]), x1, min(y1, c[3]))]
        out = [q for q in nxt if q[2] - q[0] > 0.06 and q[3] - q[1] > 0.06]
    return out


def slabs(room, kit, rng, fr, x0, y0, x1, y1, row=0.9, flag=1.2, tone=(1.0, 1.6), top=(0.012, 0.034), worn=None, cuts=()):
    """Flagstones over the rect on a Floor or Ceil frame, rows along x, none over the cuts; worn (y0, y1): the rows of
    his way, lower and paler."""
    ys = np.linspace(y0, y1, max(int(round((y1 - y0) / row)), 1) + 1)
    for ya, yb in zip(ys[:-1], ys[1:]):
        xs, x = [x0], x0 + rng.uniform(0.35, 0.9) * flag
        while x < x1 - 0.3:
            xs.append(x)
            x += rng.uniform(0.6, 1.2) * flag
        xs.append(x1)
        on = worn is not None and worn[0] < (ya + yb) / 2 < worn[1]
        for xa, xb in zip(xs[:-1], xs[1:]):
            for qa, pa, qb, pb in minus((xa, ya, xb, yb), cuts):
                h = rng.uniform(top[0], (top[0] + top[1]) / 2) if on else rng.uniform(*top)
                P.put(room, fr, "stone", *kit.block([(qa, pa), (qb, pa), (qb, pb), (qa, pb)], -h + 0.006, 0.02, 0.006),
                      tone=rng.uniform(*tone) * (1.2 if on else 1.0))


def cornice(room, kit, wall, rng, x0, x1, z0, tone=(1.0, 1.3), every=0.55):
    """A corbel table from z0 under a moulded cornice 0.31 high, standing 0.32 off the face (above any head)."""
    P.put(room, wall, "stone", *kit.block([(x0, z0), (x1, z0), (x1, z0 + 0.24), (x0, z0 + 0.24)], -0.003, 0.03), tone=0.3)
    for x in np.arange(x0 + every / 2, x1 - 0.1, every):
        P.put(room, wall, "stone", *P.hull([(x + dx, -y, z0 + dz) for dx in (-0.06, 0.06) for y, dz in
                                             ((0.0, 0.0), (0.0, 0.22), (0.08, 0.0), (0.2, 0.22), (0.2, 0.14))]), tone=rng.uniform(*tone))
    prof = [(0.0, z0 + 0.22), (-0.22, z0 + 0.22), (-0.32, z0 + 0.36), (-0.32, z0 + 0.5), (0.0, z0 + 0.53)]
    n = max(int(round((x1 - x0) / 0.7)), 1)
    cuts = np.linspace(x0, x1, n + 1)
    cuts[1:-1] += rng.uniform(-0.08, 0.08, n - 1)
    for a, b in zip(cuts[:-1], cuts[1:]):
        P.put(room, wall, "stone", *kit.xprism(prof, a, b), tone=rng.uniform(*tone))


def lancet(room, kit, wall, rng, a0, a1, z0, spring, R, out=0.03, field=(0.35, 0.5), tone=(1.05, 1.35)):
    """A blind lancet in relief from z0: shafts each side up to the spring, a ring of voussoirs over a sunk field."""
    for x in (a0, a1 - 0.08):
        P.courses(room, kit, wall, rng, x, x + 0.08, z0, spring, out, tone, ch=0.5, bl=2, proud=0.004)
    P.courses(room, kit, wall, rng, a0 + 0.08, a1 - 0.08, z0, spring, 0.0, field, ch=0.42, bl=0.6, proud=0.004, bevel=0.003)
    b0, b1, r = a0 + 0.08, a1 - 0.08, R - 0.08
    kit.stones(P.use(room, wall), wall, kit.voussoirs(b0, b1, spring, r, n=max(3, int(round(0.9 * R / 0.22))), width=0.1), -out, 0.03, rng,
               proud=0.006, bevel=0.006, tone=tone)
    half = kit.half_open(b0, b1, spring, r)
    cx, top = (a0 + a1) / 2, kit.arch(b0, b1, spring, r)[3]
    zs = np.linspace(spring, top, max(int(round((top - spring) / 0.3)), 2) + 1)
    for za, zb in zip(zs[:-1], zs[1:]):
        poly = [(cx - half(za), za), (cx + half(za), za), (cx + half(zb), zb), (cx - half(zb), zb)]
        poly = [p for i, p in enumerate(poly) if i == 0 or abs(p[0] - poly[i - 1][0]) > 1e-6 or abs(p[1] - poly[i - 1][1]) > 1e-6]
        if len(poly) >= 3:
            P.put(room, wall, "stone", *kit.block(poly, -0.003, 0.05), tone=rng.uniform(*field), kind="tympanum")
    crown = kit.arch(a0, a1, spring, R + 0.02)[3]
    P.put(room, wall, "stone", *kit.block([(cx - 0.14, crown - 0.16), (cx + 0.14, crown - 0.16), (cx + 0.14, crown + 0.12), (cx - 0.14, crown + 0.12)],
                                          -0.004, 0.05), tone=rng.uniform(*field))
    return (cx, kit.half_open(a0, a1, spring, R, grow=0.02))


def boss(room, rng, p, r=0.11, h=0.18, tone=(1.0, 1.3)):
    """A carved boss hanging h under a ceiling at p (its top's middle)."""
    p = np.asarray(p, float)
    a = np.arange(8) * np.pi / 4 + rng.uniform(0, 0.4)
    P.put(room, None, "stone", *P.hull([p + [r * np.cos(t), r * np.sin(t), z] for t in a for z in (-0.4 * h, 0.02)]
                                       + [p + [0.6 * r * np.cos(t), 0.6 * r * np.sin(t), -h] for t in a]), tone=rng.uniform(*tone), kind="rib")
