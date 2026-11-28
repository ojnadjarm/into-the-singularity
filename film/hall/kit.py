"""Makers the hall designs share (numpy): solids through rings, cut blocks, coursed walls, arches of voussoirs.

A bay's own axes: x along the wall, y into it (the void is at -y), z up."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import geo as G  # noqa: E402

W, H = 6.5, 7.0  # a bay: width, and the tier's height


def outward(V, F):
    """The mesh with its triangles facing out."""
    V, F = np.asarray(V, float), np.asarray(F, np.int64)
    vol = np.einsum("ij,ij->", V[F[:, 0]], np.cross(V[F[:, 1]], V[F[:, 2]]))
    return V, (F if vol > 0 else F[:, ::-1])


def rings(*R):
    """A solid through convex rings of n points each, capped on the first and the last."""
    n, k = len(R[0]), len(R)
    b = (k - 1) * n
    F = [[0, i, i + 1] for i in range(1, n - 1)] + [[b, b + i + 1, b + i] for i in range(1, n - 1)]
    for r in range(k - 1):
        a, c = r * n, r * n + n
        for i in range(n):
            j = (i + 1) % n
            F += [[a + j, a + i, c + i], [a + j, c + i, c + j]]
    return outward(np.vstack(R), F)


def xz(p, y):
    p = np.asarray(p, float)
    return np.column_stack([p[:, 0], np.full(len(p), y), p[:, 1]])


def yz(p, x):
    p = np.asarray(p, float)
    return np.column_stack([np.full(len(p), x), p[:, 0], p[:, 1]])


def prism(poly, y0, y1):
    """A convex polygon of the wall's face (x, z) pushed from y0 to y1."""
    return rings(xz(poly, y0), xz(poly, y1))


def xprism(profile, x0, x1):
    """A convex section (y, z) run along the wall from x0 to x1."""
    return rings(yz(profile, x0), yz(profile, x1))


def zprism(plan, z0, z1, shrink=0.0):
    """A convex plan (x, y) raised from z0 to z1; with shrink, its top drawn in by that much (a chamfer)."""
    p = np.asarray(plan, float)
    c = p.mean(0)
    q = c + (p - c) * (1 - shrink / np.abs(p - c).max(0))
    return rings(np.column_stack([p, np.full(len(p), z0)]), np.column_stack([q, np.full(len(p), z1)]))


def circle(c, r, n=14):
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return np.column_stack([c[0] + r * np.cos(t), c[1] + r * np.sin(t)])


def block(poly, y0, y1, bevel=0.0):
    """A stone: the polygon from y1 out to y0; with a bevel its face stands that much further out, drawn in."""
    if not bevel:
        return prism(poly, y0, y1)
    p = np.asarray(poly, float)
    c = p.mean(0)
    d = p - c
    q = c + d * np.maximum(1 - 1.4 * bevel / np.abs(d).max(0), 0.3)
    return rings(xz(p, y1), xz(p, y0), xz(q, y0 - bevel))


def arch(x0, x1, spring, R=None):
    """A pointed arch's two arcs (R the radius; half the span is round): centre x, radius, crown height."""
    R = (x1 - x0) / 2 if R is None else R
    return x0 + R, x1 - R, R, spring + np.sqrt(R * R - (R - (x1 - x0) / 2) ** 2)


def arch_line(x0, x1, spring, R=None, n=8, grow=0.0):
    """Points along the arch from springing to springing, `grow` outside it."""
    cl, cr, R, _ = arch(x0, x1, spring, R)
    cx, r = (x0 + x1) / 2, R + grow
    ta = np.arccos(np.clip((cx - cl) / r, -1, 1))
    th = np.linspace(np.pi, ta, n)
    left = np.column_stack([cl + r * np.cos(th), spring + r * np.sin(th)])
    return np.vstack([left, left[::-1][1:] * [-1, 1] + [x0 + x1, 0]])


def arch_top(x0, x1, spring, R=None):
    """top(x): the arch's height at x."""
    cl, cr, R, _ = arch(x0, x1, spring, R)
    return lambda x: spring + np.sqrt(max(R * R - ((x - cl) if x <= (x0 + x1) / 2 else (x - cr)) ** 2, 0.0))


def half_open(x0, x1, spring, R=None, grow=0.0):
    """half(z): half the width a wall must leave free round the arch (grown by `grow`) at height z."""
    cl, _, R, _ = arch(x0, x1, spring, R)
    cx, r = (x0 + x1) / 2, R + grow

    def half(z):
        if z <= spring:
            return (x1 - x0) / 2 + grow
        if z - spring >= r:
            return 0.0
        return max(cx - (cl - np.sqrt(r * r - (z - spring) ** 2)), 0.0)
    return half


def voussoirs(x0, x1, spring, R=None, n=7, width=0.3, key=0.0):
    """The arch's stones as polygons, n a side (a round arch with key > 0: its keystone, that much taller, last)."""
    cl, cr, R, _ = arch(x0, x1, spring, R)
    cx, ro = (x0 + x1) / 2, R + width
    ta, to = np.arccos(np.clip((cx - cl) / R, -1, 1)), np.arccos(np.clip((cx - cl) / ro, -1, 1))
    kw = 0.5 * key / R if key else 0.0  # half the keystone's angle
    out = []
    for s, c in ((1, cl), (-1, cr)):
        ti, tt = np.linspace(np.pi, ta + kw, n + 1), np.linspace(np.pi, to + kw, n + 1)
        for i in range(n):
            p = [(R, ti[i]), (R, ti[i + 1]), (ro, tt[i + 1]), (ro, tt[i])]
            q = np.array([[cl + r * np.cos(a), spring + r * np.sin(a)] for r, a in p])
            out.append(q if s > 0 else (q * [-1, 1] + [x0 + x1, 0])[::-1])
    if key:
        a = np.array([np.pi / 2 + kw, np.pi / 2 - kw])
        lo, hi = R - 0.35 * key, ro + 0.5 * key
        out.append(np.array([[cx + lo * np.cos(a[0]), spring + lo * np.sin(a[0])], [cx + lo * np.cos(a[1]), spring + lo * np.sin(a[1])],
                             [cx + hi * np.cos(a[1]), spring + hi * np.sin(a[1])], [cx + hi * np.cos(a[0]), spring + hi * np.sin(a[0])]]))
    return out


def ashlar(g, fr, x0, x1, z0, z1, y0, y1, rng, ch=0.45, bl=0.95, hole=None, proud=0.03, bevel=0.0, tone=(0.85, 1.15),
           gone=0.0, mat="stone"):
    """Coursed stones filling x0..x1, z0..z1 from the face y0 back to y1, each its own part, round hole = (centre x,
    half(z)); `gone` of them missing."""
    zs = np.linspace(z0, z1, max(int(round((z1 - z0) / ch)), 1) + 1)
    for c in range(len(zs) - 1):
        za, zb = zs[c], zs[c + 1]
        runs = [((x0, x0), (x1, x1))]
        if hole is not None:
            cx, half = hole
            ha, hb = half(za), half(zb)
            if ha > 0 or hb > 0:
                runs = [((x0, x0), (cx - ha, cx - hb)), ((cx + ha, cx + hb), (x1, x1))]
        for (la, lb), (ra, rb) in runs:
            if max(ra - la, rb - lb) < 0.06:
                continue
            lo, hi = max(la, lb), min(ra, rb)
            cuts = np.arange(lo + bl * (0.5 if c % 2 else 1.0), hi - 0.25, bl)
            cuts = np.round((cuts + rng.uniform(-0.1, 0.1, len(cuts)) * bl) / 0.02) * 0.02 + 0.01  # joints on odd centimetres
            edges = [(la, lb)] + [(q, q) for q in cuts] + [(ra, rb)]
            for (a0, a1), (b0, b1) in zip(edges[:-1], edges[1:]):
                if rng.random() < gone:
                    continue
                poly = [(a0, za), (max(b0, a0 + 0.01), za), (max(b1, a1 + 0.01), zb), (a1, zb)]
                g.add(mat, *block(poly, y0 - proud * rng.random(), y1, bevel), fr=fr, tone=rng.uniform(*tone))


def stones(g, fr, polys, y0, y1, rng, proud=0.02, tone=(0.9, 1.2), bevel=0.0, gone=0.0, mat="stone"):
    """Each polygon a stone of its own between y0 and y1."""
    for p in polys:
        if rng.random() >= gone:
            g.add(mat, *block(p, y0 - proud * rng.random(), y1, bevel), fr=fr, tone=rng.uniform(*tone))


def shaft(r, h, n=8, base=0.0, cap=0.0, ring=None):
    """A round shaft h tall with a moulded base and a bell capital (their heights; 0: none)."""
    p = [(0, 0)]
    if base:
        p += [(1.7 * r, 0), (1.7 * r, 0.3 * base), (1.35 * r, 0.45 * base), (1.5 * r, 0.6 * base), (1.5 * r, 0.75 * base), (r, base)]
    else:
        p += [(r, 0)]
    if ring:
        p += [(r, ring - 0.05), (1.3 * r, ring - 0.03), (1.3 * r, ring + 0.03), (r, ring + 0.05)]
    if cap:
        p += [(r, h - cap), (1.25 * r, h - 0.93 * cap), (r, h - 0.86 * cap), (1.15 * r, h - 0.6 * cap), (1.8 * r, h - 0.25 * cap), (1.95 * r, h - 0.2 * cap),
              (1.95 * r, h), (0, h)]
    else:
        p += [(r, h), (0, h)]
    return G.lathe(p, n)


def at(fr, p, turn=None):
    """A frame at p of fr, turned."""
    f = fr.at(p)
    return f if turn is None else f.turn(turn)
