"""The breach (T2322): a room's shell broken open onto the void, by rule. A ruin line H(x, y) over the room's plan:
every stone box is cut off above it (the wall stands to its course there, the roof over it is gone), so what is drawn
is sheared walls, spans of roof left hanging and the sky between them. Over a floor he can reach (reach: the tops a
walk, a step up or any drop down takes him to from his start, and the bot's own walk) the line stands at head height
or over it, but in the sheared lumps, where a wall stands to a sill; a floor or a block under head height is never
cut. The game's colliders are the room's own boxes (the shell), untouched: what is gone still stops him, unseen.

open_(data): the room's drawn boxes cut at its line, and the line; sweep(room, line): what a room's own dress() laid
over the line taken away; mend(room, laid): the rule's stones laid back on faces that left bare. dress.py writes the
cut boxes as the room's `boxes` and keeps the whole ones as `shell`. A room's rooms/<id>.py may set BREACH = {...}."""
import numpy as np

RULE = {
    "head": 2.3,  # m over a floor he can reach under which nothing is cut
    "near": 0.9,  # m about a floor's edge its head height holds
    "step": 0.36,  # m he steps up
    "cell": 0.95,  # m: the line's own grid (a block's length)
    "course": 0.45,  # m: the line stands on a course
    "rise": 3.2,  # m over head height the line may stand
    "roof": 0.2,  # the share of the plan whose roof and walls are left whole
    "patch": 3.2,  # m: the size of what is left whole and of what is gone
    "over": 3.0,  # m behind his start over which the roof is likelier left (the frame he looks out of)
    "lamp": 0.9,  # m about a shaft's or a moon's foot the roof is left (its light is the room's)
    "thin": 0.2,  # m: a cut box thinner than this is gone
    "shear": 0.45,  # the share of the plan whose walls are sheared under head height (the game's own boxes still stop him)
    "sill": 1.1,  # m over a floor to which a sheared wall still stands
}


class Line:
    """The ruin line: H(x, y) m, inf where the room is left whole."""

    def __init__(self, x0, y0, cell, H, base):
        self.x0, self.y0, self.cell, self.H = x0, y0, cell, H
        self.base = base  # head height over the floors: what hangs over it stands only where the room is whole
        self.wall = np.zeros(H.shape, bool)  # cells a wall stands in

    def cells(self, lo, hi):
        """The grid's cells a rect meets: i0, i1, j0, j1 (ends not included)."""
        i0, j0 = int(np.floor((lo[0] - self.x0) / self.cell + 1e-6)), int(np.floor((lo[1] - self.y0) / self.cell + 1e-6))
        i1, j1 = int(np.ceil((hi[0] - self.x0) / self.cell - 1e-6)), int(np.ceil((hi[1] - self.y0) / self.cell - 1e-6))
        n, m = self.H.shape
        return max(i0, 0), min(max(i1, i0 + 1), n), max(j0, 0), min(max(j1, j0 + 1), m)

    def at(self, P):
        """The line over each point (inf off its grid)."""
        P = np.atleast_2d(np.asarray(P, float))
        i, j = np.floor((P[:, 0] - self.x0) / self.cell).astype(int), np.floor((P[:, 1] - self.y0) / self.cell).astype(int)
        n, m = self.H.shape
        ok = (i >= 0) & (i < n) & (j >= 0) & (j < m)
        out = np.full(len(P), np.inf)
        out[ok] = self.H[i[ok], j[ok]]
        return out

    def _hung(self, P):
        """The height to which something may hang at each point: the line where a wall stands or the room is whole, else head height."""
        P = np.atleast_2d(np.asarray(P, float))
        i, j = np.floor((P[:, 0] - self.x0) / self.cell).astype(int), np.floor((P[:, 1] - self.y0) / self.cell).astype(int)
        n, m = self.H.shape
        ok = (i >= 0) & (i < n) & (j >= 0) & (j < m)
        out = np.full(len(P), np.inf)
        a, b = i[ok], j[ok]
        out[ok] = np.where(self.wall[a, b] | ~np.isfinite(self.H[a, b]), self.H[a, b], self.base[a, b])
        return out

    def gone(self, P, pad=0.0, about=0.0):
        """The points are over the line (about: and nothing that far to any side holds them up)."""
        P = np.atleast_2d(np.asarray(P, float))
        H = self._hung(P)
        if about:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                H = np.maximum(H, self._hung(P + [dx * about, dy * about, 0.0]))
        return P[:, 2] > H + pad


def _one(boxes):
    return [b for b in boxes if len(b["keys"]) == 1]


def reach(data, rule=RULE):
    """The floors he can reach: rects (x0 y0 x1 y1 z), by steps up and drops down from the floor under his start, and
    a patch under every tick of the bot's walk."""
    B = _one(data["boxes"])
    lo, hi = np.array([b["keys"][0][0] for b in B]), np.array([b["keys"][0][1] for b in B])
    s = np.array(data["start"][:3])

    def open_top(i):  # air over some of its top
        xs, ys = np.linspace(lo[i, 0] + 0.05, hi[i, 0] - 0.05, 7), np.linspace(lo[i, 1] + 0.05, hi[i, 1] - 0.05, 7)
        P = np.array([(x, y, hi[i, 2] + 0.9) for x in xs for y in ys])
        return not np.all(np.any(np.all((P[:, None] > lo[None]) & (P[:, None] < hi[None]), axis=2), axis=1))
    tops = [i for i in range(len(B)) if open_top(i)]
    got = {i for i in tops if lo[i, 0] - 0.3 <= s[0] <= hi[i, 0] + 0.3 and lo[i, 1] - 0.3 <= s[1] <= hi[i, 1] + 0.3 and abs(hi[i, 2] - s[2]) < 0.4}
    grew = True
    while grew:
        grew = False
        for i in tops:
            if i in got:
                continue
            for j in list(got):
                beside = np.all(lo[i, :2] <= hi[j, :2] + 0.45) and np.all(hi[i, :2] >= lo[j, :2] - 0.45)
                if beside and hi[i, 2] <= hi[j, 2] + rule["step"]:
                    got.add(i)
                    grew = True
                    break
    out = [(lo[i, 0], lo[i, 1], hi[i, 0], hi[i, 1], hi[i, 2]) for i in sorted(got)]
    for p in data.get("walk", []):
        z = p[2] if p[6] > 0.5 else p[2] + 2.0  # on another up: his whole swing
        out.append((p[0] - 0.5, p[1] - 0.5, p[0] + 0.5, p[1] + 0.5, z))
    out.append((s[0] - 0.5, s[1] - 0.5, s[0] + 0.5, s[1] + 0.5, s[2]))
    return np.array(out)


def _noise(rng, n, m, cell, size):
    """Smooth noise 0..1 over an n by m grid of cells, its lumps `size` m."""
    k = max(int(np.ceil(n * cell / size)), 1) + 2, max(int(np.ceil(m * cell / size)), 1) + 2
    C = rng.random(k)
    x, y = (np.arange(n) + 0.5) * cell / size + rng.random(), (np.arange(m) + 0.5) * cell / size + rng.random()
    i, j = np.minimum(x.astype(int), k[0] - 2), np.minimum(y.astype(int), k[1] - 2)
    u, v = x - i, y - j
    u, v = (u * u * (3 - 2 * u))[:, None], (v * v * (3 - 2 * v))[None]
    return C[i][:, j] * (1 - u) * (1 - v) + C[i + 1][:, j] * u * (1 - v) + C[i][:, j + 1] * (1 - u) * v + C[i + 1][:, j + 1] * u * v


def line(data, rule=RULE):
    """The room's ruin line."""
    rng = np.random.default_rng(2322 + sum(ord(c) for c in data["id"]))
    B = [b for b in _one(data["boxes"]) if b["material"] == "stone"]
    lo, hi = np.array([b["keys"][0][0] for b in B]), np.array([b["keys"][0][1] for b in B])
    cell = rule["cell"]
    x0, y0 = lo[:, 0].min() - rng.uniform(0, cell), lo[:, 1].min() - rng.uniform(0, cell)
    n, m = int(np.ceil((hi[:, 0].max() - x0) / cell)), int(np.ceil((hi[:, 1].max() - y0) / cell))
    cx, cy = x0 + (np.arange(n) + 0.5) * cell, y0 + (np.arange(m) + 0.5) * cell
    s = np.array(data["start"][:3])
    # what is left whole: lumps, likelier over him, sure about a light that falls from above
    keep = _noise(rng, n, m, cell, rule["patch"])
    d = np.hypot(cx[:, None] - s[0], cy[None] - s[1])
    a = data.get("heading", 0.0)
    back = -((cx[:, None] - s[0]) * np.cos(a) + (cy[None] - s[1]) * np.sin(a))
    keep += 0.4 * np.clip(back / rule["over"] + 0.3, 0.0, 1.0)
    whole = keep > np.quantile(keep, 1 - rule["roof"])
    lit = np.zeros((n, m), bool)
    for l in data.get("lights", []):
        if l["kind"] in ("shaft", "moon"):
            lit |= np.hypot(cx[:, None] - l["at"][0], cy[None] - l["at"][1]) < rule["lamp"]
    # the line: head height over the floors under and beside a cell, then a rise in courses
    floor = np.full((n, m), s[2])
    for fx0, fy0, fx1, fy1, z in reach(data, rule):
        near = ((cx + cell / 2 > fx0 - rule["near"]) & (cx - cell / 2 < fx1 + rule["near"]))[:, None] & ((cy + cell / 2 > fy0 - rule["near"]) & (cy - cell / 2 < fy1 + rule["near"]))[None]
        floor = np.where(near, np.maximum(floor, z), floor)
    rise = _noise(rng, n, m, cell, rule["patch"] * 0.6) * 0.65 + rng.random((n, m)) * 0.35
    rise = np.round(rise ** 2.0 * rule["rise"] / rule["course"]) * rule["course"]
    H = np.where(whole | lit, np.inf, floor + rule["head"] + rise)
    low = _noise(rng, n, m, cell, rule["patch"] * 0.45)  # short lumps: no long wall stands unbroken
    low = low > np.quantile(low, 1 - rule["shear"])
    H = np.where(low & ~lit, floor + rule["sill"] + rng.integers(0, 3, (n, m)) * rule["course"], H)
    return Line(x0, y0, cell, H, floor + rule["head"])


def _merge(parts):
    """Boxes (x0 y0 z0 x1 y1 z1) that meet face to face with the same section made one."""
    parts = [tuple(np.round(p, 6)) for p in parts]
    for a in (0, 1, 2):
        u, v = [x for x in range(3) if x != a]
        groups = {}
        for p in parts:
            groups.setdefault((p[u], p[v], p[u + 3], p[v + 3]), []).append(p)
        parts = []
        for g in groups.values():
            g.sort(key=lambda p: p[a])
            cur = list(g[0])
            for p in g[1:]:
                if abs(p[a] - cur[a + 3]) < 1e-6:
                    cur[a + 3] = p[a + 3]
                else:
                    parts.append(tuple(cur))
                    cur = list(p)
            parts.append(tuple(cur))
    return parts


def _cuts(a, b, x0, cell, least=0.3):
    """The grid's lines through a..b, none nearer an end than `least`: no slivers."""
    g = x0 + np.arange(np.ceil((a - x0) / cell), np.floor((b - x0) / cell) + 1) * cell
    return [a] + [float(x) for x in g if a + least < x < b - least] + [b]


def open_(data, rule=RULE):
    """The room's boxes cut at its line (a stone box of one key: what of it stands under the line, as boxes), and the line."""
    L = line(data, rule)
    L.shell = [(np.array(b["keys"][0][0]), np.array(b["keys"][0][1])) for b in data["boxes"] if b["material"] == "stone" and len(b["keys"]) == 1]
    out = []
    for b in data["boxes"]:
        if b["material"] != "stone" or len(b["keys"]) != 1:
            out.append(b)
            continue
        lo, hi = np.array(b["keys"][0][0]), np.array(b["keys"][0][1])
        i0, i1, j0, j1 = L.cells(lo, hi)
        if hi[2] <= L.H[i0:i1, j0:j1].min() and lo[2] < L.base[i0:i1, j0:j1].min() - 0.06:
            out.append(b)
            if hi[2] > L.base[i0:i1, j0:j1].max() - 0.06 and lo[2] < L.base[i0:i1, j0:j1].min() - 1.0:
                L.wall[i0:i1, j0:j1] = True
            continue
        parts = []
        if lo[2] > data["start"][2] + 1.0 and hi[2] - lo[2] <= 1.2 and (min(hi[0] - lo[0], hi[1] - lo[1]) <= 1.0 or lo[2] < L.base[i0:i1, j0:j1].min() - 0.06):  # a lintel: whole or gone (its arch needs it whole)
            if not np.isfinite(np.median(L.H[i0:i1, j0:j1])):
                out.append(b)
            continue
        xs, ys = _cuts(lo[0], hi[0], L.x0, L.cell), _cuts(lo[1], hi[1], L.y0, L.cell)
        for xa, xb in zip(xs[:-1], xs[1:]):
            for ya, yb in zip(ys[:-1], ys[1:]):
                c = [[(xa + xb) / 2, (ya + yb) / 2]]
                h = float(L.at(c)[0])
                i, j = int((c[0][0] - L.x0) // L.cell), int((c[0][1] - L.y0) // L.cell)
                if np.isfinite(h) and lo[2] >= L.base[i, j] - 0.06:  # it hangs: with the roof gone, so is it
                    continue
                top = min(hi[2], h if hi[2] > L.base[i, j] - 0.06 else max(h, L.base[i, j]))  # sheared: a wall, never a block under head height
                if top - lo[2] >= rule["thin"]:
                    parts.append((xa, ya, lo[2], xb, yb, top))
                    if lo[2] < L.base[i, j] - 1.0 and hi[2] > L.base[i, j] - 0.06:
                        L.wall[i, j] = True
        for k, p in enumerate(_merge(parts)):
            out.append(dict(b, name="%s_%d" % (b["name"], k), keys=[[[float(x) for x in p[:3]], [float(x) for x in p[3:]]]]))
    return out, L


def sweep(room, L, moving=(), rule=RULE):
    """What the room's own dress() laid over the breach is gone: a piece (a moving loft's part) over head height stays
    only where the room is whole, or on a wall that still stands to its height there (by its middle)."""
    import pack
    walls = [b for b in room.solid if b.material == "stone"]
    lo, hi, sp = np.array([b.lo for b in walls]), np.array([b.hi for b in walls]), np.array([b.span for b in walls])

    def gone(C, span):
        C = np.atleast_2d(C)
        h, base = L.at(C), L.at(C)
        i, j = np.floor((C[:, 0] - L.x0) / L.cell).astype(int), np.floor((C[:, 1] - L.y0) / L.cell).astype(int)
        ok = (i >= 0) & (i < L.H.shape[0]) & (j >= 0) & (j < L.H.shape[1])
        base[ok] = L.base[i[ok], j[ok]]
        out = np.isfinite(h) & (C[:, 2] > np.minimum(base, h) - 0.05)
        for k in np.flatnonzero(out):
            c = C[k]
            e = np.maximum(np.maximum(lo[:, :2] - c[:2], c[:2] - hi[:, :2]), 0.0)
            if np.any((e.max(1) < 0.045) & (lo[:, 2] < base[k] - 1.0) & (hi[:, 2] < c[2] - 0.05) & (hi[:, 2] > base[k] - rule["head"] + 0.5)):
                continue  # over a sheared wall's own top
            d = np.where(e.min(1) < 1e-3, e.max(1), np.inf)  # square off a face, not past its end
            held = (d < 0.16) & (lo[:, 2] < base[k] - 1.0) & (hi[:, 2] >= c[2] - 0.05) & (sp[:, 0] <= span[0] + 1e-6) & (sp[:, 1] >= span[1] - 1e-6)
            out[k] = not held.any()
        return out
    slo, shi = np.array([b[0] for b in L.shell]), np.array([b[1] for b in L.shell])

    def lost(c):  # it stood on a part of the shell that is gone
        far = lambda a, b: np.linalg.norm(np.maximum(np.maximum(a - c, c - b), 0.0), axis=1).min()
        return far(slo, shi) < 0.16 and far(lo, hi) > 0.16
    kept = []
    for pc in room.pieces:
        if pc["kind"] != "core" and pc["face"] is None and lost(pc["V"].mean(0)):
            continue
        c, V = pc["V"].mean(0), pc["V"][:: max(len(pc["V"]) // 16, 1)]
        if pc["kind"] != "core" and pc["face"] is None and gone(np.vstack([c, c + (V - c) * 0.85, c + ((V[:, None] + V[None]) / 2 - c).reshape(-1, 3) * 0.85]), pc["span"]).any():
            continue
        kept.append(pc)
    n = len(room.pieces) - len(kept)
    room.pieces[:] = kept
    out = []
    for lf in moving:
        if not lf.drawn:  # there and unseen already
            out.append(lf)
            continue
        mid = lf.keys.mean(0)
        part = lf.part.astype(int)
        c = np.zeros((part.max() + 1, 3))
        np.add.at(c, part, mid)
        c /= np.maximum(np.bincount(part, minlength=len(c)), 1)[:, None]
        g = gone(c, lf.span)[part]
        if not g.any():
            out.append(lf)
            continue
        n += len(np.unique(part[g]))
        used, F = np.unique(lf.F[~g[lf.F[:, 0]]], return_inverse=True)
        if not len(used):
            continue
        k = pack.Loft(lf.name, lf.material, lf.drawn, lf.ws, lf.span, lf.taper, lf.keys[:, used], F.reshape(-1, 3), lf.uv[used], lf.tone[used], lf.part[used],
                      light=None if lf.light is None else lf.light[used], lamp=lf.lamp, far=lf.far)
        k.pairs, k.tris = pack.split(k.keys, k.F)
        out.append(k)
    return n, out


def mend(room, rule_laid):
    """The rule's own stones a dress() took up for pieces now swept are laid back: no face is left bare."""
    have = {id(pc) for pc in room.pieces}
    hand = [pc for pc in room.pieces if pc["kind"] != "core" and pc["face"] is None]
    a = np.array([pc["V"].min(0) for pc in hand]).reshape(-1, 3) - 0.06
    b = np.array([pc["V"].max(0) for pc in hand]).reshape(-1, 3) + 0.06
    a, b = a - 0.1, b + 0.1
    n, eq = 0, {}
    for pc in rule_laid:
        f = pc["face"]
        if id(pc) in have or f is None:
            continue
        V = pc["V"]
        front = V[(V @ f.n) > (V @ f.n).max() - 1e-3]
        m = front.mean(0)
        Q = np.vstack([m, (front + m) / 2, m + (front - m) * 0.9, m + (front - m) * 0.985])
        if not all(_covered(q, f.n, hand, a, b, eq) for q in Q):
            room.pieces.append(pc)
            n += 1
    return n


def _covered(q, n, hand, a, b, eq):
    """A hand piece stands over the point q of a face with normal n: within 0.14 m out of it."""
    for i in np.flatnonzero(np.all((q >= a) & (q <= b), axis=1)):
        if i not in eq:
            from scipy.spatial import ConvexHull
            eq[i] = ConvexHull(hand[i]["V"]).equations
        for t in (0.004, 0.02, 0.05, 0.09, 0.14):  # proud of the face: a flush piece hides nothing
            if np.all(eq[i][:, :3] @ (q + n * t) + eq[i][:, 3] <= 2e-3):
                return True
    return False
