"""Dresses a hub room's boxes with the hall's kit (T2178): game/pack/rooms/<id>.json (tools/room_boxes.gd) to
game/pack/rooms/<id>.glb, read by the game's rooms/dressed4.gd.

The rule: every part of a stone box's face that no neighbour of a span holding its own buries is laid in stone from
kit.py, each stone inside its box's w span: upright faces in courses (0.45 m, blocks 0.95 m, running bond; a skirting
course where the face stands on a floor), level faces in flagstones; an opening between two boxes on one plane (a
lintel over two jambs) gets an arch of voussoirs over the lintel, pointed when it fits; a ceiling over 2.4 m clear
gets vault ribs, no lower than 2.2 m over the floor. Stones stand proud of the face at most 0.03 (and a 0.008 bevel),
the box itself stays as the core behind them; tone 25 % darker within 0.15 m of an inside corner. Other materials
are drawn as their boxes. rooms/<id>.py may change the rule (RULE) and add to it (dress(room, kit)); lofts it
leaves in room.moving are written as they are.
python dress.py [id ...]: those rooms (default all)."""
import glob
import importlib.util
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import breach  # noqa: E402
import geo as G  # noqa: E402
import kit  # noqa: E402
import pack  # noqa: E402
import ruin  # noqa: E402

ROOMS = os.path.join(HERE, "..", "..", "game", "pack", "rooms")
EPS = 1e-4
AX = {0: (1, 2), 1: (0, 2), 2: (0, 1)}  # a face's normal axis: its u and v axes
RULE = {
    "course": 0.45, "block": 0.95, "proud": 0.03, "bevel": 0.008, "tone": (0.85, 1.15), "deep": 0.15,
    "skirt": 0.3, "skirt_tone": (0.72, 0.88), "row": 0.7, "flag": 0.8, "flag_proud": 0.012, "flag_tone": (0.8, 1.1),
    "arch_tone": (0.95, 1.2), "tympanum_tone": (0.78, 0.98), "rib_tone": (0.95, 1.2),
    "crease": 0.15, "crease_tone": 0.75, "head": 2.2, "vault": 2.4, "rib_every": 2.8, "rib": (0.22, 0.2),
}


class Face:
    """A plane of a box face: normal axis a, side s (+1: the face looks along +a), at c. Called on kit-local points
    (x along u, y into the solid, z along v) it gives world points."""

    def __init__(self, a, s, c):
        self.a, self.s, self.c = a, s, c
        self.u, self.v = AX[a]
        self.n = np.eye(3)[a] * s

    def __call__(self, P):
        P = np.asarray(P, float)
        W = np.empty_like(P)
        W[:, self.u], W[:, self.a], W[:, self.v] = P[:, 0], self.c - self.s * P[:, 1], P[:, 2]
        return W

    def key(self):
        return (self.a, self.s, round(self.c, 4))


class Box:
    def __init__(self, i, d):
        self.i, self.name, self.material = i, d["name"], d["material"]
        self.span = np.array(d["span"], float)
        self.ws = np.array(d["ws"], float)
        self.keys = [(np.array(a, float), np.array(b, float)) for a, b in d["keys"]]
        self.lo, self.hi = self.keys[0]

    def holds(self, other):
        """Its span holds the other's."""
        return self.span[0] <= other.span[0] + EPS and self.span[1] >= other.span[1] - EPS


class Room:
    """The room as dress.py sees it: its boxes, his start, the stones laid (pieces), the arches over its openings."""

    def __init__(self, data, rule):
        self.id, self.data, self.rule = data["id"], data, rule
        self.start = np.array(data["start"], float)
        self.boxes = [Box(i, b) for i, b in enumerate(data["boxes"])]
        self.solid = [b for b in self.boxes if len(b.keys) == 1]
        self.pieces = []  # dicts: material, V, F, tone, span, kind, face (for the crease) or None
        self.arches = []  # dicts: face, a0, a1, spring, R (pointed or round) or rise (segmental), width, span
        self.span, self.kind, self.face = np.array([-60.0, 60.0]), "stone", None

    def box(self, name):
        return next(b for b in self.boxes if b.name == name)

    def add(self, mat, V, F, fr=None, tone=1.0):
        """A convex piece (kit's g.add): in the room's current span, kind and face."""
        V = np.asarray(V, float) if fr is None else fr(V)
        V, F = kit.outward(V, F)
        self.pieces.append({"material": mat, "V": V, "F": F, "tone": float(tone), "span": self.span.copy(), "kind": self.kind,
                            "face": self.face})

    def inside(self, P, span):
        """Points inside any one-key box whose span meets the span."""
        out = np.zeros(len(P), bool)
        for b in self.solid:
            if b.span[0] <= span[1] and b.span[1] >= span[0]:
                out |= np.all((P > b.lo - EPS) & (P < b.hi + EPS), axis=1)
        return out


def subtract(rect, cuts):
    """The rect (u0 u1 v0 v1) less the cuts, as rects."""
    u0, u1, v0, v1 = rect
    cuts = [(max(a, u0), min(b, u1), max(c, v0), min(d, v1)) for a, b, c, d in cuts]
    cuts = [c for c in cuts if c[1] - c[0] > EPS and c[3] - c[2] > EPS]
    if not cuts:
        return [rect]
    us = sorted({u0, u1, *[c[0] for c in cuts], *[c[1] for c in cuts]})
    vs = sorted({v0, v1, *[c[2] for c in cuts], *[c[3] for c in cuts]})
    out, prev = [], {}
    for j in range(len(vs) - 1):
        vm = (vs[j] + vs[j + 1]) / 2
        runs, start = [], None
        for i in range(len(us) - 1):
            um = (us[i] + us[i + 1]) / 2
            free = not any(c[0] < um < c[1] and c[2] < vm < c[3] for c in cuts)
            if free and start is None:
                start = us[i]
            if not free and start is not None:
                runs.append((start, us[i]))
                start = None
        if start is not None:
            runs.append((start, us[-1]))
        cur = {}
        for r in runs:
            if r in prev:
                k = prev.pop(r)
                out[k] = (out[k][0], out[k][1], out[k][2], vs[j + 1])
                cur[r] = k
            else:
                out.append((r[0], r[1], vs[j], vs[j + 1]))
                cur[r] = len(out) - 1
        prev = cur
    return out


def faces(room):
    """Each stone box's laid faces: {(plane key, span): [rects]}, the planes' Face, and the (box, axis, side) laid."""
    stone = [b for b in room.solid if b.material == "stone"]
    shown = {}
    for b in stone:
        for a in range(3):
            u, v = AX[a]
            for s in (-1, 1):
                c = b.hi[a] if s > 0 else b.lo[a]
                if a == 2 and s < 0 and c <= room.start[2] + 0.01:
                    continue  # it stands on the ground
                cuts = []
                for o in room.solid:
                    if o is b or not o.holds(b):
                        continue
                    if (s > 0 and o.lo[a] <= c + EPS and o.hi[a] > c + EPS) or (s < 0 and o.hi[a] >= c - EPS and o.lo[a] < c - EPS):
                        cuts.append((o.lo[u], o.hi[u], o.lo[v], o.hi[v]))
                rects = subtract((b.lo[u], b.hi[u], b.lo[v], b.hi[v]), cuts)
                if rects:
                    shown[(b.i, a, s)] = rects
    out, planes, laid = {}, {}, set()
    for (i, a, s), rects in shown.items():
        b = room.boxes[i]
        f = Face(a, s, b.hi[a] if s > 0 else b.lo[a])
        owners = []
        for (j, a2, s2), r2 in shown.items():
            o = room.boxes[j]
            if j != i and a2 == a and s2 == s and abs((o.hi[a] if s > 0 else o.lo[a]) - f.c) < EPS and o.holds(b) and (not b.holds(o) or j < i):
                owners += r2
        rects = [q for r in rects for q in subtract(r, owners)]
        planes[f.key()] = f
        if rects:
            laid.add((i, a, s))
            out.setdefault((f.key(), tuple(b.span)), []).extend(rects)
    return out, planes, laid


def runs_of(rects, va, vb):
    """The u intervals the rects cover over all of va..vb, joined where they touch."""
    iv = sorted((r[0], r[1]) for r in rects if r[2] <= va + EPS and r[3] >= vb - EPS)
    out = []
    for a, b in iv:
        if out and a <= out[-1][1] + EPS:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def lay(room, f, rects, edges, rng, holes):
    """Stones over the rects of one plane and span: courses on upright faces, flagstones on level ones."""
    R = room.rule
    level = f.a == 2
    ch, bl = (R["row"], R["flag"]) if level else (R["course"], R["block"])
    proud = R["flag_proud"] if level else R["proud"]
    for va, vb in zip(edges[:-1], edges[1:]):
        if vb - va < EPS:
            continue
        for ua, ub in runs_of(rects, va, vb):
            deep = min(R["deep"], 0.45 * min(room_depth(room, f, (ua + ub) / 2, (va + vb) / 2), 1.0))
            skirt = not level and vb - va >= R["skirt"] + 0.3 and on_floor(room, f, (ua + ub) / 2, va)
            zs = [va, va + R["skirt"]] if skirt else [va]
            n = max(int(round((vb - zs[-1]) / ch)), 1)
            zs += list(np.linspace(zs[-1], vb, n + 1)[1:])
            for c, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
                first = skirt and c == 0
                course(room, f, ua, ub, za, zb, deep, rng, ch, bl * (1.4 if first else 1.0), proud,
                       R["skirt_tone"] if first else (R["flag_tone"] if level else R["tone"]), holes, level)


def room_depth(room, f, u, v):
    """How deep the box behind the plane at (u, v) is along its normal."""
    p = np.zeros(3)
    p[f.u], p[f.v], p[f.a] = u, v, f.c - f.s * EPS * 10
    best = 0.0
    for b in room.solid:
        if np.all(p >= b.lo - EPS) and np.all(p <= b.hi + EPS):
            best = max(best, b.hi[f.a] - b.lo[f.a])
    return best if best > 0 else 0.3


def on_floor(room, f, u, v):
    """The upright plane stands on something at (u, v): a box under its foot, just out from it."""
    p = np.zeros(3)
    p[f.u], p[f.v], p[f.a] = u, v - 0.05, f.c + f.s * 0.05
    return bool(room.inside(p[None], room.span)[0])


def course(room, f, ua, ub, za, zb, deep, rng, ch, bl, proud, tone, holes, level):
    """One course from ua to ub between za and zb, round any arch on its plane (kit.ashlar's joints and holes; a stone
    over the arch's crown takes its point)."""
    runs = [([(ua, za), (ua, zb)], [(ub, za), (ub, zb)])]  # a run: its left and right edges, bottom to top
    for cx, half, spring, crown in holes:
        if za < spring - EPS or za >= crown - EPS or ub <= cx - half(za) or ua >= cx + half(za):
            continue
        ha = half(za)
        top = [(0.0, crown), (0.0, zb)] if zb > crown + EPS else [(half(zb), zb)]
        nxt = []
        for left, right in runs:
            inner = [(cx - ha, za)] + [(cx - h, z) for h, z in top]
            nxt.append((left, [(min(p[0], q[0]), p[1]) for p, q in zip(right, inner)] if len(right) == len(inner) else inner))
            inner = [(cx + ha, za)] + [(cx + h, z) for h, z in top]
            nxt.append(([(max(p[0], q[0]), p[1]) for p, q in zip(left, inner)] if len(left) == len(inner) else inner, right))
        runs = nxt
    odd = int(np.floor(za / ch + 0.5)) % 2
    for left, right in runs:
        lo, hi = max(p[0] for p in left), min(p[0] for p in right)
        wide = (right[0][0] - left[0][0], right[-1][0] - left[-1][0])
        if max(wide) < 0.06 or min(wide) < -EPS:
            continue
        if level:
            cuts, x = [], lo + rng.uniform(0.3, 1.0) * bl
            while x < hi - 0.3:
                cuts.append(x)
                x += rng.uniform(0.65, 1.3) * bl
            cuts = np.array(cuts)
        else:
            cuts = np.arange(lo + bl * (0.5 if odd else 1.0), hi - 0.25, bl)
            cuts = cuts + rng.uniform(-0.1, 0.1, len(cuts)) * bl
        cuts = np.round(cuts / 0.02) * 0.02 + 0.01
        cuts = cuts[(cuts > lo + 0.05) & (cuts < hi - 0.05)]
        edges = [left] + [[(q, za), (q, zb)] for q in cuts] + [right]
        for e1, e2 in zip(edges[:-1], edges[1:]):
            poly = [e1[0]] + e2 + e1[1:][::-1]
            room.add("stone", *kit.block(poly, -proud * rng.random(), deep, room.rule["bevel"]), fr=f, tone=rng.uniform(*tone))


def openings(room, shown, laid):
    """Lintels over two jambs on one plane: the arch drawn on each laid face of the lintel, and its hole in the courses."""
    R = room.rule
    stone = [b for b in room.solid if b.material == "stone"]
    holes = {}
    for L in stone:
        for n in (0, 1):
            u = 1 - n
            a0, a1, b = L.lo[u], L.hi[u], L.lo[2]
            if L.hi[n] - L.lo[n] > 1.0 or a1 - a0 < 0.4 or (L.i, 2, -1) not in laid:
                continue

            def jamb(end, side):
                return any(abs((J.hi[u] if side < 0 else J.lo[u]) - end) < EPS and J.lo[n] < L.hi[n] - EPS and J.hi[n] > L.lo[n] + EPS
                           and J.lo[2] <= b - 0.3 and J.hi[2] >= b - EPS for J in stone if J is not L)
            if not (jamb(a0, -1) and jamb(a1, 1)):
                continue
            arch = shape(a0, a1, b, L.hi[2])
            if arch is None:
                continue
            for s in (-1, 1):
                f = Face(n, s, L.hi[n] if s > 0 else L.lo[n])
                if (f.key(), tuple(L.span)) not in shown:
                    continue
                d = dict(arch, face=f, span=L.span.copy(), top=L.hi[2])
                room.arches.append(d)
                holes.setdefault(f.key(), []).append(((a0 + a1) / 2, d["half"], b, d["crown"]))
    return holes


def shape(a0, a1, spring, top):
    """The arch that fits between the springing and the top: pointed if it can, else round, else segmental."""
    s = a1 - a0
    for R_ in (s, 0.8 * s, 0.65 * s, 0.5 * s):
        rise = np.sqrt(R_ * R_ - (R_ - s / 2) ** 2)
        width = min(0.18 + 0.12 * s, top - spring - rise - 0.03)
        if width >= 0.18:
            return {"kind": "pointed" if R_ > 0.5 * s else "round", "a0": a0, "a1": a1, "spring": spring, "R": R_, "width": width,
                    "half": kit.half_open(a0, a1, spring, R_, grow=width), "crown": kit.arch(a0 - width, a1 + width, spring, R_ + width)[3]}
    width = 0.18
    rise = min(top - spring - width - 0.03, 0.35 * s)
    if rise < 0.08:
        return None
    Rs = (s * s / 4 + rise * rise) / (2 * rise)
    zc = spring + rise - Rs
    ro = Rs + width

    def half(z):
        return float(np.sqrt(max(ro * ro - (z - zc) ** 2, 0.0)))
    return {"kind": "segmental", "a0": a0, "a1": a1, "spring": spring, "rise": rise, "Rs": Rs, "zc": zc, "width": width, "half": half,
            "crown": zc + ro}


def arch_stones(room, d, rng):
    """An arch's voussoirs (standing out) and its tympanum (flush) on its face."""
    R = room.rule
    f, a0, a1, b, w = d["face"], d["a0"], d["a1"], d["spring"], d["width"]
    cx = (a0 + a1) / 2
    room.span, room.face = d["span"], f
    if d["kind"] == "segmental":
        Rs, zc = d["Rs"], d["zc"]
        al = np.arcsin(min((a1 - a0) / 2 / Rs, 1.0))
        n = max(5, int(round(2 * al * Rs / 0.28)) | 1)
        th = np.linspace(np.pi / 2 + al, np.pi / 2 - al, n + 1)
        pin = np.column_stack([cx + Rs * np.cos(th), zc + Rs * np.sin(th)])
        pout = np.column_stack([cx + (Rs + w) * np.cos(th), zc + (Rs + w) * np.sin(th)])
        vous = [np.array([pin[i], pin[i + 1], pout[i + 1], pout[i]]) for i in range(n)]
        hs = d["half"](b)
        vous += [np.array([[cx - hs, b], [a0, b], pout[0]]), np.array([[a1, b], [cx + hs, b], pout[-1]])]
        tymp = [np.vstack([pin[: n // 2 + 1], [[pin[n // 2, 0], b]]]), np.vstack([pin[n // 2:], [[pin[n // 2, 0], b]]])]
    else:
        arc = 0.5 * np.pi * d["R"] + 1e-9
        vous = kit.voussoirs(a0, a1, b, d["R"], n=max(2, int(round(arc / 0.3))), width=w)
        line = kit.arch_line(a0, a1, b, d["R"], n=8)
        m = len(line) // 2
        tymp = [np.vstack([line[:m + 1], [[cx, b]]]), np.vstack([line[m:], [[cx, b]]])]
    room.kind = "arch"
    kit.stones(room, f, vous, -0.01, R["deep"], rng, proud=0.02, bevel=R["bevel"], tone=R["arch_tone"])
    room.kind = "tympanum"
    kit.stones(room, f, [t for t in tymp if len(t) >= 3], -0.002, R["deep"], rng, proud=0.004, tone=R["tympanum_tone"])
    room.kind = "stone"


def ribs(room, f, rects, rng):
    """Vault ribs under a ceiling's rects over 2.4 m clear: segmental arches across its short way every 2.8 m, their
    spandrels filled to the ceiling, none lower than 2.2 m over the floor."""
    R = room.rule
    thick, deep = R["rib"]
    room.kind, room.face = "rib", None
    for u0, u1, v0, v1 in rects:
        x0, x1, y0, y1 = u0, u1, v0, v1  # a level face: u is x, v is y
        c = f.c
        mid = np.array([(x0 + x1) / 2, (y0 + y1) / 2])
        tops = [b.hi[2] for b in room.solid if b.hi[2] <= c + EPS and b.lo[0] <= mid[0] <= b.hi[0] and b.lo[1] <= mid[1] <= b.hi[1]
                and b.span[0] <= room.span[1] and b.span[1] >= room.span[0]]
        floor = max(tops) if tops else room.start[2]
        if c - floor <= R["vault"]:
            continue
        across = 1 if (x1 - x0) >= (y1 - y0) else 0  # ribs span the short way
        along = 1 - across
        lo_a, hi_a = (x0, x1) if along == 0 else (y0, y1)
        lo_c, hi_c = (y0, y1) if along == 0 else (x0, x1)
        chord = hi_c - lo_c
        rise = min(0.3 * chord, c - deep - floor - R["head"] - 0.05)
        if rise < 0.1 or chord < 1.0 or hi_a - lo_a < 1.0:
            continue
        k = max(1, int((hi_a - lo_a) / R["rib_every"]))
        Rs = (chord * chord / 4 + rise * rise) / (2 * rise)
        zc = c - deep - Rs
        cx = (lo_c + hi_c) / 2
        al = np.arcsin(min(chord / 2 / Rs, 1.0))
        n = max(5, int(round(2 * al * Rs / 0.35)) | 1)
        th = np.linspace(np.pi / 2 + al, np.pi / 2 - al, n + 1)
        pin = np.column_stack([cx + Rs * np.cos(th), zc + Rs * np.sin(th)])
        pout = np.column_stack([cx + (Rs + deep) * np.cos(th), zc + (Rs + deep) * np.sin(th)])
        polys = [np.array([pin[i], pin[i + 1], pout[i + 1], pout[i]]) for i in range(n)]
        polys += [np.array([pout[i], pout[i + 1], [pout[i + 1, 0], c], [pout[i, 0], c]]) for i in range(n)
                  if c - min(pout[i, 1], pout[i + 1, 1]) > 0.02]
        for j in range(k):
            p = lo_a + (j + 0.5) * (hi_a - lo_a) / k
            fr = Face(along, 1, p)  # its u is the across axis
            kit.stones(room, fr, polys, -thick / 2, thick / 2, rng, proud=0.0, bevel=0.012, tone=R["rib_tone"])
    room.kind = "stone"


def crease(room, pc):
    """The piece's vertices' tone: 25 % darker within 0.15 m of an inside corner (a solid just out from its face)."""
    V, f = pc["V"], pc["face"]
    t = np.full(len(V), pc["tone"])
    if f is None or pc["kind"] not in ("stone", "arch"):
        return t
    near = np.zeros(len(V), bool)
    for d in (np.eye(3)[f.u], -np.eye(3)[f.u], np.eye(3)[f.v], -np.eye(3)[f.v]):
        for k in (0.05, 0.1, room.rule["crease"]):
            near |= room.inside(V + f.n * 0.05 + d * k, pc["span"])
    t[near] *= room.rule["crease_tone"]
    return t


def box_loft(b):
    """A box as the game's Room4.box_loft draws it (its keys kept)."""
    keys = []
    for lo, hi in b.keys:
        keys.append(np.array([[hi[0] if k & 4 else lo[0], hi[1] if k & 2 else lo[1], hi[2] if k & 1 else lo[2]] for k in range(8)]))
    F = np.array([q for q in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]])
    F = np.vstack([F[:, [0, 1, 2]], F[:, [0, 2, 3]]])
    lo = pack.Loft(b.name, b.material, True, b.ws, b.span, 0.0, np.array(keys), F, np.zeros((8, 3)), np.ones(8), np.zeros(8))
    lo.pairs, lo.tris = pack.split(lo.keys, lo.F)
    return lo


def weld(lo):
    """Vertices that match in place and every attribute made one."""
    rows = np.column_stack([lo.keys[0], lo.uv, lo.tone, lo.part])
    _, first, inv = np.unique(np.round(rows, 7), axis=0, return_index=True, return_inverse=True)
    order = np.argsort(first)
    rank = np.empty_like(order)
    rank[order] = np.arange(len(order))
    keep = first[order]
    out = pack.Loft(lo.name, lo.material, lo.drawn, lo.ws, lo.span, lo.taper, lo.keys[:, keep], rank[inv.ravel()][lo.F], lo.uv[keep],
                    lo.tone[keep], lo.part[keep], far=lo.far)
    out.pairs, out.tris = pack.split(out.keys, out.F)
    return out


def lofts(room):
    """The pieces as one loft a material and span (part: a piece), then the other materials' boxes as they are."""
    groups = {}
    for pc in room.pieces:
        groups.setdefault((pc["material"], tuple(pc["span"]), pc.get("taper", 0.0), pc.get("far", 0.0)), []).append(pc)
    out, part = [], 0
    for k, ((mat, span, taper, far), pcs) in enumerate(sorted(groups.items())):
        V, U, T, P = [], [], [], []
        for pc in pcs:
            Vf = pc["V"][pc["F"]].reshape(-1, 3)
            tone = crease(room, dict(pc, V=Vf))
            U.append(G.planar_uv(Vf, np.arange(len(Vf)).reshape(-1, 3), True) + part * np.array([3.1, 1.7, 1.0]))
            V.append(Vf), T.append(tone), P.append(np.full(len(Vf), part, float))
            part += 1
        V = np.vstack(V)
        lo = pack.Loft("%s_%s_%d" % (room.id, mat, k), mat, True, np.array([(span[0] + span[1]) / 2]), np.array(span), taper, V[None],
                       np.arange(len(V)).reshape(-1, 3), np.vstack(U), np.concatenate(T), np.concatenate(P), far=far)
        out.append(weld(lo))
    return out + [box_loft(b) for b in room.boxes if b.material != "stone" or len(b.keys) > 1]


def dress(data, extra=None):
    """The room's dressed lofts (extra: its rooms/<id>.py, or None); data's boxes become the shell's cut at its breach."""
    rule = dict(RULE, **(getattr(extra, "RULE", {}) or {}))
    data.setdefault("shell", data["boxes"])
    data["boxes"], line = breach.open_(dict(data, boxes=data["shell"]), dict(breach.RULE, **(getattr(extra, "BREACH", {}) or {})))
    room = Room(data, rule)
    room.line = line
    rng = np.random.default_rng(2178)
    shown, planes, laid = faces(room)
    holes = openings(room, shown, laid)
    for b in room.boxes:
        if b.material == "stone" and len(b.keys) == 1:
            room.span, room.kind, room.face = b.span, "core", None
            room.add("stone", *G.box(b.lo, b.hi))
    for (key, span), rects in sorted(shown.items()):
        f = planes[key]
        edges = sorted({round(v, 6) for (k2, _), rs in shown.items() if k2 == key for r in rs for v in (r[2], r[3])})
        room.span, room.kind, room.face = np.array(span), "stone", f
        lay(room, f, rects, edges, rng, holes.get(key, []))
        if f.a == 2 and f.s < 0:
            ribs(room, f, rects, rng)
    for d in room.arches:
        arch_stones(room, d, rng)
    laid_ = list(room.pieces)
    if extra is not None and hasattr(extra, "dress"):
        room.kind = "stone"
        extra.dress(room, kit)
    swept, room.moving = breach.sweep(room, line, getattr(room, "moving", []))
    breach.mend(room, laid_)
    count, left = ruin.apply(room, dict(ruin.RULE, **(getattr(extra, "RUIN", {}) or {})), getattr(room, "moving", []))
    print("%s breach: %d boxes of %d, %d pieces swept; ruin: %s, %d triangles left" % (
        room.id, len(data["boxes"]), len(data["shell"]), swept, ", ".join("%s %d" % kv for kv in sorted(count.items())), left))
    return ruin.cells(lofts(room)) + list(getattr(room, "moving", []))


def extra_of(rid):
    p = os.path.join(HERE, "rooms", rid + ".py")
    if not os.path.isfile(p):
        return None
    spec = importlib.util.spec_from_file_location("room_" + rid, p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def write(rid):
    with open(os.path.join(ROOMS, rid + ".json")) as fh:
        data = json.load(fh)
    ls = dress(data, extra_of(rid))
    with open(os.path.join(ROOMS, rid + ".json"), "w") as fh:
        json.dump(data, fh)
    pack.write(os.path.join(ROOMS, rid + ".glb"), ls)
    with open(os.path.join(ROOMS, rid + ".glb.import"), "w") as f:
        f.write('[remap]\n\nimporter="keep"\n')
    print("%s: %d lofts, %d triangles, %.1f MB" % (rid, len(ls), sum(len(lo.tris) for lo in ls), os.path.getsize(os.path.join(ROOMS, rid + ".glb")) / 1e6))


def main():
    ids = sys.argv[1:] or sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOMS, "*.json")))
    for rid in ids:
        write(rid)


if __name__ == "__main__":
    main()
