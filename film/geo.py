"""3D mesh makers for the set (numpy): each returns verts and triangles; Geo gathers them per material."""
import numpy as np

import slicer as S

MATS = ("stone", "step", "dark", "statue", "wood", "iron", "glow", "water", "cloth", "root", "dust", "cloak", "skin")


class Fr:
    """A placement: rotation R (columns = local x, y, z in world) and origin t."""

    def __init__(self, R=None, t=(0, 0, 0)):
        self.R = np.eye(3) if R is None else np.asarray(R, float)
        self.t = np.asarray(t, float)

    def __call__(self, V):
        return np.asarray(V, float) @ self.R.T + self.t

    def at(self, p):
        return Fr(self.R, self(p))

    def turn(self, R2):
        return Fr(self.R @ R2, self.t)


def basis(up, fwd):
    """Rotation with local z = up and local y = fwd made square to it."""
    up = np.asarray(up, float) / np.linalg.norm(up)
    f = np.asarray(fwd, float)
    f = f - up * (f @ up)
    f /= np.linalg.norm(f)
    return np.column_stack([np.cross(f, up), f, up])


def rotz(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.0]])


def rotx(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1.0, 0, 0], [0, c, -s], [0, s, c]])


def roty(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1.0, 0], [-s, 0, c]])


class Geo:
    """Meshes gathered per material, with the paint anchor (uv) and a tone at every vertex."""

    def __init__(self):
        self.parts = {}
        self.seed = 0

    def add(self, mat, V, F, fr=None, flat=True, tone=1.0, uv=None):
        V = np.asarray(V, float)
        F = np.asarray(F, np.int64)
        if fr is not None:
            V = fr(V)
        if flat:  # every triangle its own corners: hard edges
            V = V[F].reshape(-1, 3)
            if uv is not None:
                uv = np.asarray(uv, float)[F].reshape(-1, 3)
            F = np.arange(len(V)).reshape(-1, 3)
        if uv is None:
            uv = planar_uv(V, F, flat) + self.seed * np.array([3.1, 1.7, 1.0])
            self.seed += 1
        tone = np.broadcast_to(np.asarray(tone, float).reshape(-1, 1), (len(V), 1))
        self.parts.setdefault(mat, []).append((V, F, uv, tone))

    def merged(self, mat):
        V, F, U, T, off = [], [], [], [], 0
        for v, f, u, t in self.parts[mat]:
            V.append(v); F.append(f + off); U.append(u); T.append(t)
            off += len(v)
        return np.vstack(V), np.vstack(F), np.vstack(U), np.vstack(T)

    def body(self, mat, ws=(-60.0, 60.0), key=None):
        """The material's meshes lofted along w; key(V, w) moves the vertices at each w."""
        V, F, U, T = self.merged(mat)
        keys = [V if key is None else key(V, w) for w in ws]
        return S.loft(keys, ws, F, {"uv": U, "tone": T})

    def tris(self):
        return sum(len(f) for p in self.parts.values() for _, f, _, _ in p)


def planar_uv(V, F, flat):
    """Paint anchor by the face's main axis: (u, v) lie in the face, courses stacked along world z."""
    if flat:
        n = np.repeat(np.cross(V[1::3] - V[0::3], V[2::3] - V[0::3]), 3, axis=0)
    else:
        fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
        n = np.zeros_like(V)
        for i in range(3):
            np.add.at(n, F[:, i], fn)
    ax = np.argmax(np.abs(n), axis=1)
    uv = np.zeros_like(V)
    for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))):
        m = ax == a
        uv[m, 0], uv[m, 1], uv[m, 2] = V[m, i], V[m, j], V[m, a]
    return uv


def box(lo, hi):
    return S.box(lo, hi)


def cbox(c, size):
    c, h = np.asarray(c, float), np.asarray(size, float) / 2
    return S.box(c - h, c + h)


def join(*meshes):
    V, F, off = [], [], 0
    for v, f in meshes:
        V.append(np.asarray(v, float)); F.append(np.asarray(f) + off)
        off += len(v)
    return np.vstack(V), np.vstack(F)


def arch_curve(x0, x1, spring, n=7, point=0.72):
    """Points of an arch from (x0, spring) over to (x1, spring); point 0.5 is round, more is pointed."""
    s = x1 - x0
    R = max(point, 0.5) * s
    ta = np.arccos(np.clip((s / 2 - R) / R, -1, 1))
    th = np.linspace(np.pi, ta, n)
    left = np.column_stack([x0 + R + R * np.cos(th), spring + R * np.sin(th)])
    right = left[::-1][1:] * [-1, 1] + [x0 + x1, 0]
    return np.vstack([left, right])


def arch_wall(W, H, T, x0, x1, spring, n=7, point=0.72, back=True):
    """A wall W x H in the x-z plane, front at y 0, T thick, pierced by an arch from the floor."""
    c = arch_curve(x0, x1, spring, n, point)
    m = len(c)
    V, F = [], []
    for y, flip in ((0.0, False), (T, True)) if back else ((0.0, False),):
        b = len(V)
        V += [[0, y, 0], [x0, y, 0], [x0, y, H], [0, y, H], [x1, y, 0], [W, y, 0], [W, y, H], [x1, y, H]]
        f = [[0, 1, 2], [0, 2, 3], [4, 5, 6], [4, 6, 7]]
        V += [[p[0], y, p[1]] for p in c] + [[p[0], y, H] for p in c]
        for i in range(m - 1):
            a0, a1, t0, t1 = b + 8 + i, b + 9 + i, b + 8 + m + i, b + 9 + m + i
            f += [[a0 - b, a1 - b, t1 - b], [a0 - b, t1 - b, t0 - b]]
        f = np.array(f) + b
        F.append(f[:, ::-1] if flip else f)
    b = len(V)  # the soffit and the jambs
    path = [[x0, 0]] + [list(p) for p in c] + [[x1, 0]]
    V += [[p[0], 0, p[1]] for p in path] + [[p[0], T, p[1]] for p in path]
    k = len(path)
    F.append(np.array([[b + i, b + k + i, b + k + i + 1] for i in range(k - 1)] +
                      [[b + i, b + k + i + 1, b + i + 1] for i in range(k - 1)]))
    V += [[0, 0, H], [W, 0, H], [W, T, H], [0, T, H], [0, 0, 0], [0, T, 0], [W, 0, 0], [W, T, 0]]
    e = len(V) - 8
    F.append(np.array([[e, e + 1, e + 2], [e, e + 2, e + 3], [e + 4, e, e + 3], [e + 4, e + 3, e + 5],
                       [e + 1, e + 6, e + 7], [e + 1, e + 7, e + 2]]))
    return np.array(V, float), np.vstack(F)


def band(pts, width, depth, y0=0.0, closed=False):
    """A moulding: a ribbon `width` wide following 2D points in x-z, standing `depth` out of y0 toward -y."""
    p = np.asarray(pts, float)
    d = np.gradient(p, axis=0)
    if closed:
        d = np.roll(p, -1, 0) - np.roll(p, 1, 0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    nrm = np.column_stack([-d[:, 1], d[:, 0]])
    a, b = p - nrm * width / 2, p + nrm * width / 2
    n = len(p)
    ring = lambda q, y: np.column_stack([q[:, 0], np.full(n, y), q[:, 1]])
    V = np.vstack([ring(a, y0 - depth), ring(b, y0 - depth), ring(b, y0), ring(a, y0)])
    F = []
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        for s in range(4):
            p0, p1, q0, q1 = s * n + i, s * n + j, ((s + 1) % 4) * n + i, ((s + 1) % 4) * n + j
            F += [[p0, p1, q1], [p0, q1, q0]]
    return V, np.array(F)


def circle(c, r, n=20):
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return np.column_stack([c[0] + r * np.cos(t), c[1] + r * np.sin(t)])


def lathe(profile, n=12, sy=1.0):
    """A turned solid about z from (r, z) points; closed with points on the axis at both ends."""
    p = np.asarray(profile, float)
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    V = np.vstack([np.column_stack([r * np.cos(t), sy * r * np.sin(t), np.full(n, z)]) for r, z in p])
    V = np.vstack([V, [0, 0, p[0, 1]], [0, 0, p[-1, 1]]])
    F = []
    for k in range(len(p) - 1):
        for i in range(n):
            a, b, c, d = k * n + i, k * n + (i + 1) % n, (k + 1) * n + i, (k + 1) * n + (i + 1) % n
            F += [[a, b, d], [a, d, c]]
    b0, b1, last = len(V) - 2, len(V) - 1, (len(p) - 1) * n
    for i in range(n):
        F += [[b0, (i + 1) % n, i], [b1, last + i, last + (i + 1) % n]]
    return V, np.array(F)


def tube3(path, radii, n=7):
    """A round tube along a 3D path (roots, ropes, limbs)."""
    P = np.asarray(path, float)
    r = np.broadcast_to(np.asarray(radii, float), (len(P),))
    t = np.gradient(P, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-12
    u = np.cross(t[0], [0.3, 0.5, 0.81])
    u /= np.linalg.norm(u)
    ang = np.linspace(0, 2 * np.pi, n, endpoint=False)
    V = []
    for i in range(len(P)):
        u = u - t[i] * (u @ t[i])
        u /= np.linalg.norm(u)
        v = np.cross(t[i], u)
        V.append(P[i] + r[i] * (np.cos(ang)[:, None] * u + np.sin(ang)[:, None] * v))
    V = np.vstack(V + [P[:1], P[-1:]])
    F = []
    for k in range(len(P) - 1):
        for i in range(n):
            a, b, c, d = k * n + i, k * n + (i + 1) % n, (k + 1) * n + i, (k + 1) * n + (i + 1) % n
            F += [[a, b, d], [a, d, c]]
    b0, b1, last = len(V) - 2, len(V) - 1, (len(P) - 1) * n
    for i in range(n):
        F += [[b0, (i + 1) % n, i], [b1, last + i, last + (i + 1) % n]]
    return V, np.array(F)


def ball(c, r, n=1, s=(1, 1, 1)):
    V, F = S.icosphere(n)
    return V * r * np.asarray(s, float) + np.asarray(c, float), F


def flight(n, run=0.34, rise=0.19, width=2.2, slab=0.5, wall=0.0):
    """n steps climbing +y and +z from the origin, x across; optional parapets `wall` high."""
    parts = []
    for i in range(n):
        parts.append(box([0, i * run, i * rise - slab], [width, (i + 1) * run + 0.03, (i + 1) * rise]))
    if wall:
        for x in (-0.22, width):
            V, F = box([x, 0, 0], [x + 0.22, n * run, 1.0])
            V[:, 2] = np.where(V[:, 2] > 0.5, wall, -slab) + V[:, 1] / run * rise + rise
            parts.append((V, F))
    return join(*parts)


def ribbon(path, width, across, segs=1):
    """A flat strip along a path (water, cloth); uv = (across, along, 0) in metres."""
    P = np.asarray(path, float)
    a = np.asarray(across, float)
    a = a / np.linalg.norm(a)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    V, U = [], []
    for j in range(segs + 1):
        x = (j / segs - 0.5) * width
        V.append(P + a * x)
        U.append(np.column_stack([np.full(len(P), x), s, np.zeros(len(P))]))
    n = len(P)
    F = []
    for j in range(segs):
        for i in range(n - 1):
            p, q = j * n + i, (j + 1) * n + i
            F += [[p, q, q + 1], [p, q + 1, p + 1], [p, q + 1, q], [p, p + 1, q + 1]]
    return np.vstack(V), np.array(F), np.vstack(U)


def link_chain(p0, p1, link=0.26):
    """Chain links (flat rings turned a quarter each) from p0 to p1."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    L = np.linalg.norm(p1 - p0)
    R = basis(p1 - p0, [0.31, 0.2, 0.93] if abs((p1 - p0)[2]) < 0.9 * L else [1, 0, 0])
    k = max(int(L / (link * 0.75)), 1)
    t = np.linspace(0, 2 * np.pi, 6, endpoint=False)
    parts = []
    for i in range(k):
        ring = np.column_stack([0.35 * link * np.cos(t), np.zeros(6), 0.5 * link * np.sin(t)])
        if i % 2:
            ring = ring[:, [1, 0, 2]]
        V, F = tube3(np.vstack([ring, ring[:1]]), 0.028, 3)
        parts.append((V @ R.T + p0 + (p1 - p0) * (i + 0.5) / k, F))
    return join(*parts)
