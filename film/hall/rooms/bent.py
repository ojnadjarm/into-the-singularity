"""The bent rooms' stone (T2188): masonry built askew along w, so a bent slice (Twist4: w a height over the floor plan)
cuts it as a curve of built stone. A Shell's stones are laid as the room stands at w `ref` and lean with w: a wall's
courses climb `sz` m a unit of w, walls and ribs run `sx` m along the room, the rows of flags and ceiling slabs veer
`sy` m across it. Every stone is
at most 0.5 m long, so the cut (bent a vertex) curves from stone to stone and each stays hard-edged. Pale bands among
dark courses and a rise by w squared (cz) make the curve the thing seen (T2205). The stones stand
over the rule's own (RULE below keeps those low); what leaves a face goes into the stone beside it."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo as G  # noqa: E402
import pack  # noqa: E402
import passage as P  # noqa: E402

# the rule's stones lie under the shell's: few, low
RULE = {"proud": 0.003, "bevel": 0.002, "vault": 99.0, "course": 1.4, "block": 2.8, "row": 2.8, "flag": 2.8}
OUT = 0.008  # a leaning stone's face off its wall, then up to PROUD more
PROUD = 0.012
HEAD = 2.2


class Roof:
    """A ceiling at height z as a Wall's axes: x is world x, the wall's z is world y, its stone is up."""

    def __init__(self, z):
        self.z = z

    def __call__(self, Q):
        Q = np.asarray(Q, float)
        return np.column_stack([Q[:, 0], Q[:, 2], self.z + Q[:, 1]])


class Shell:
    """Stones that lean with w between ws[0] and ws[1] (held beyond), each by its own shift a unit of w about ref."""

    def __init__(self, kit, rng, ws=(0.3, 5.7), ref=3.0, sx=0.35, sy=0.4, sz=0.25, cz=0.0, keys=2):
        """cz: a wall's courses also rise cz m a unit of w squared (either way from ref: a bowl); keys: the ws kept."""
        self.kit, self.rng, self.ws, self.ref, self.sx, self.sy, self.sz, self.cz = kit, rng, tuple(np.linspace(ws[0], ws[1], keys)), ref, sx, sy, sz, cz
        self.pieces = []

    def add(self, V, F, shift, tone, mat="stone", curl=(0, 0, 0)):
        V, F = self.kit.outward(V, F)
        self.pieces.append((mat, V, F, np.asarray(shift, float), float(tone), np.asarray(curl, float)))

    def reach(self, a, x0, x1, c=0.0):
        """The stretch laid at ref so that x0..x1 is covered at every w, for a shift a (and a curl c) along it."""
        d = np.array(self.ws) - self.ref
        t = a * d + c * d * d
        return x0 - t.max(), x1 - t.min()

    def courses(self, fr, x0, x1, z0, z1, shift, along=0.0, up=0.0, ch=0.3, bl=0.45, tone=(0.75, 1.2), out=OUT, proud=PROUD, bevel=0.004, band=None, curl=0.0):
        """Coursed stones on the frame's face over x0..x1, z0..z1 (its own axes), leaning `along` and `up` in them;
        band (every, gain, dim): one course in `every` is pale by gain, the others dimmed: the line the bend curls."""
        rng = self.rng
        x0, x1 = self.reach(along, x0, x1)
        z0, z1 = self.reach(up, z0, z1, curl)
        zs = np.linspace(z0, z1, max(int(round((z1 - z0) / ch)), 1) + 1)
        for c, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
            g = 1.0 if band is None else band[1] if c % band[0] == 0 else band[2]
            cuts = np.arange(x0 + bl * (0.5 if c % 2 else 1.0), x1 - 0.15, bl)
            cuts = cuts + rng.uniform(-0.12, 0.12, len(cuts)) * bl
            xs = [x0] + list(cuts) + [x1]
            for xa, xb in zip(xs[:-1], xs[1:]):
                poly = [(xa, za), (xb, za), (xb, zb), (xa, zb)]
                V, F = self.kit.block(poly, -out - proud * rng.random(), 0.0, bevel)
                self.add(fr(V), F, shift, rng.uniform(*tone) * g, curl=(0, 0, curl))

    def wall(self, wall, x0=0.0, x1=None, z0=0.0, z1=2.8, run=True, sz=None, **kw):
        """A wall's courses: they climb with w (sz, else the shell's), and run along the room when the wall lies along x."""
        a = self.sx * wall.along[0] if run else 0.0
        sz = self.sz if sz is None else sz
        self.courses(wall, x0, wall.L if x1 is None else x1, z0, z1, (a * wall.along[0], 0, sz), along=a, up=sz, curl=self.cz, **kw)

    def flags(self, x0, x1, y0, y1, z=0.0, row=0.5, tone=(0.9, 1.5), band=None):
        """Long rows of flagstones along x on the floor at z, veering across the room with w."""
        self.courses(P.Level(z), x0, x1, y0, y1, (0, self.sy, 0), up=self.sy, ch=row, tone=tone, out=0.008, proud=0.018, band=band)

    def slabs(self, x0, x1, y0, y1, z, row=0.5, tone=(0.45, 0.8)):
        """The ceiling's slabs at z, rows along x, veering with the flags."""
        self.courses(Roof(z), x0, x1, y0, y1, (0, self.sy, 0), up=self.sy, ch=row, tone=tone, out=0.01, proud=0.012, bevel=0.0)

    def rib(self, x, y0, y1, z, wide=0.22, deep=0.17, rise=0.5, tone=(1.0, 1.35), pier=True):
        """A rib across the room at x under the ceiling at z: a pier up each wall (a pilaster, 3 cm proud), a corbel
        at head height and a segmental arch between, in stones under 0.5 m; it runs along the room with w."""
        rng, shift = self.rng, (self.sx, 0, 0)
        half = (y1 - y0) / 2
        R = (half * half + rise * rise) / (2 * rise)
        zc = z - 0.04 - R
        al = np.arcsin(half / R)
        n = max(5, int(np.ceil(2 * al * R / 0.42)) | 1)
        th = np.linspace(np.pi / 2 + al, np.pi / 2 - al, n + 1)
        yc = (y0 + y1) / 2

        def ring(t, r0, r1):
            return [(x + s * a, yc + r * np.cos(t), zc + r * np.sin(t)) for r, a in ((r0, 0.6 * wide), (r1, wide)) for s in (-0.5, 0.5)]
        for ta, tb in zip(th[:-1], th[1:]):
            self.add(*P.hull(ring(ta, R - deep, R) + ring(tb, R - deep, R)), shift, rng.uniform(*tone))
            # its spandrel up to the ceiling
            top = [(x + s * 0.3 * wide, yc + R * np.cos(t), zz) for t in (ta, tb) for s in (-1, 1) for zz in (zc + R * np.sin(t), z)]
            if z - (zc + R * min(np.sin(ta), np.sin(tb))) > 0.03:
                self.add(*P.hull(top), shift, rng.uniform(tone[0] * 0.6, tone[1] * 0.6))
        if not pier:
            return
        foot = zc + R * np.sin(th[0])
        for s, y in ((1, y0), (-1, y1)):
            zs = np.linspace(0.0, HEAD, 6)
            for k, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
                w2 = wide / 2 + (0.03 if k == 0 else 0.0)
                V = [(x + a, y + s * b, zz) for a in (-w2, w2) for b in (-0.01, 0.036) for zz in (za, zb)]
                self.add(*P.hull(V), shift, rng.uniform(*tone) * (0.8 if k == 0 else 1.0))
            # the corbel: three steps out to the arch's foot
            for out, w2, za, zb in ((0.08, 0.1, HEAD, HEAD + 0.07), (0.15, 0.12, HEAD + 0.07, HEAD + 0.14), (0.22, 0.14, HEAD + 0.14, max(foot, HEAD + 0.2))):
                V = [(x + a, y + s * b, zz) for a in (-w2, w2) for b in (-0.01, out) for zz in (za, zb)]
                self.add(*P.hull(V), shift, rng.uniform(*tone))

    def lofts(self, name):
        """The stones as one loft a material: a key each w of ws."""
        out = []
        for mat in sorted({p[0] for p in self.pieces}):
            V, D, C, U, T, Q = [], [], [], [], [], []
            for part, (_, Vp, F, shift, tone, curl) in enumerate(p for p in self.pieces if p[0] == mat):
                Vf = Vp[F].reshape(-1, 3)
                U.append(G.planar_uv(Vf, np.arange(len(Vf)).reshape(-1, 3), True) + part * np.array([3.1, 1.7, 1.0]))
                V.append(Vf), D.append(np.tile(shift, (len(Vf), 1))), C.append(np.tile(curl, (len(Vf), 1))), T.append(np.full(len(Vf), tone)), Q.append(np.full(len(Vf), part, float))
            V, D, C, U, T, Q = np.vstack(V), np.vstack(D), np.vstack(C), np.vstack(U), np.concatenate(T), np.concatenate(Q)
            rows = np.column_stack([V, D, C, U, T, Q])
            _, first, inv = np.unique(np.round(rows, 6), axis=0, return_index=True, return_inverse=True)
            F = inv.ravel().reshape(-1, 3)
            V, D, C = V[first], D[first], C[first]
            keys = np.array([V + D * (w - self.ref) + C * (w - self.ref) ** 2 for w in self.ws])
            lo = pack.Loft("%s_bent_%s" % (name, mat), mat, True, np.array(self.ws, float), np.array([-60.0, 60.0]), 0.0, keys, F, U[first], T[first], Q[first])
            lo.pairs, lo.tris = pack.split(lo.keys, lo.F)
            out.append(lo)
        return out
