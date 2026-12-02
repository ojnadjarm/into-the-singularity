"""The fourd pack (T2113): 4D bodies as data in one glb, read by the game's addons/fourd/pack.gd.

Loft: a mesh with keys along w. glTF: POSITION is key 0, keys 1.. are morph targets (displacements), indices are the
faces; TEXCOORD_0 = uv.xy, TEXCOORD_1 = (uv.z, tone), _PART = part number, _LIGHT (optional) = the lamps' light baked at
each vertex (export.bake: their light's vector and its watts' mean). mesh.extras.fourd: ws (one per key), span
(where it exists; it holds its end keys out to there), taper (w past the span over which it shrinks to its centre; 0:
square ends), drawn, material, far (optional: m from the camera to its box's centre past which it is not drawn),
lamp (with _LIGHT: the lamps' colour), and the cut: a cut at w mixes keys k and k+1 about ws[k] <= w <= ws[k+1] at every
vertex, then at every pair (vertex i of key k, vertex j of key k+1); tris index the vertices, then the pairs. A face
with an edge whose plain mix would leave the exact cut's bend by more than SPLIT is cut as its three tets are (6
points, 4 triangles).
Tet: a body of tetrahedra; POINTS primitive, POSITION xyz and _W, extras.fourd.tets (4 per tet) and hints (outward)."""
import json
import struct
from dataclasses import dataclass, field

import numpy as np

import slicer as S

SPLIT = 5e-4  # m
VERSION = 1


@dataclass
class Loft:
    name: str
    material: str
    drawn: bool
    ws: np.ndarray  # (K,)
    span: np.ndarray  # (2,)
    taper: float
    keys: np.ndarray  # (K, n, 3) absolute
    F: np.ndarray  # (m, 3)
    uv: np.ndarray  # (n, 3)
    tone: np.ndarray  # (n,)
    part: np.ndarray  # (n,)
    pairs: np.ndarray = field(default_factory=lambda: np.zeros((0, 2), np.int64))
    tris: np.ndarray = field(default_factory=lambda: np.zeros((0, 3), np.int64))
    light: np.ndarray = None  # (n, 4) or none
    lamp: tuple = None  # the lamps' linear colour, with light
    far: float = 0.0  # 0: drawn at any distance


@dataclass
class Tet:
    name: str
    material: str
    drawn: bool
    P: np.ndarray  # (V, 4)
    T: np.ndarray  # (M, 4)
    N: np.ndarray  # (M, 4)
    uv: np.ndarray
    tone: np.ndarray
    part: np.ndarray


def lofts_of(body, name, material, drawn=True):
    """The body's parts as lofts: equal keys in a row become one, the outer ones' w the span."""
    out = []
    for p in body.parts:
        P = body.P[p.p0:p.p0 + p.K * p.n].reshape(p.K, p.n, 4)
        ws = P[:, 0, 3]
        assert np.all(P[:, :, 3] == ws[:, None]), "a key off one w is not a loft"
        ks = list(range(p.K))
        while len(ks) > 1 and np.array_equal(P[ks[0], :, :3], P[ks[1], :, :3]):
            ks.pop(0)  # held from the span's start
        while len(ks) > 1 and np.array_equal(P[ks[-1], :, :3], P[ks[-2], :, :3]):
            ks.pop()  # held to the span's end
        A = {k: v[p.p0:p.p0 + p.n] for k, v in body.attrs.items()}
        lo = Loft(name, material, drawn, ws[ks], np.array([ws[0], ws[-1]]), 0.0, P[ks, :, :3], np.asarray(p.F, np.int64),
                  A.get("uv", np.zeros((p.n, 3))), A.get("tone", np.ones((p.n, 1)))[:, 0], A.get("ident", np.zeros((p.n, 1)))[:, 0])
        lo.pairs, lo.tris = split(lo.keys, lo.F)
        assert np.array_equal(body_P(lo), body.P[p.p0:p.p0 + p.K * p.n]), "the loft does not give back its body"
        out.append(lo)
    return out


def split(keys, F, tol=SPLIT):
    """The cut's pairs and triangles: a face stays one triangle unless one of its edges bends in its tets' cut (the
    point on the edge's diagonal leaves the edge's line); a bent edge splits both faces on it, so no cracks."""
    F = np.asarray(F, np.int64)
    dev = np.zeros(len(F))
    for k in range(len(keys) - 1):
        lo, hi = keys[k][F], keys[k + 1][F]
        for i, j in ((0, 1), (1, 2), (2, 0)):
            dv = (hi[:, j] - lo[:, j]) - (hi[:, i] - lo[:, i])
            for t in (0.1, 0.3, 0.5, 0.7, 0.9):  # the diagonal's point is t (1 - t) dv off the mixed edge
                e = (lo[:, j] - lo[:, i]) * (1 - t) + (hi[:, j] - hi[:, i]) * t
                e /= np.maximum(np.linalg.norm(e, axis=1, keepdims=True), 1e-300)
                off = dv - e * (dv * e).sum(1, keepdims=True)
                dev = np.maximum(dev, t * (1 - t) * np.linalg.norm(off, axis=1))
    cut = dev > tol
    Fs = F[cut]
    order = np.argsort(Fs, axis=1, kind="stable")
    a, b, c = (np.take_along_axis(Fs, order, 1)[:, i] for i in range(3))
    m, n0 = len(Fs), len(keys[0])
    pairs = np.concatenate([np.column_stack([a, b]), np.column_stack([a, c]), np.column_stack([b, c])])
    ab, ac, bc = n0 + np.arange(m), n0 + m + np.arange(m), n0 + 2 * m + np.arange(m)
    # the three tets' cuts, counter-clockwise in the face's sorted corners (a, b, c)
    T = np.stack([np.column_stack([ac, bc, c]), np.column_stack([ab, b, bc]), np.column_stack([ab, bc, ac]), np.column_stack([a, ab, ac])], 1)
    odd = ~(((order[:, 1] - order[:, 0]) % 3 == 1) & ((order[:, 2] - order[:, 1]) % 3 == 1))  # the face's winding is the other way
    T[odd] = T[odd][:, :, ::-1]
    return pairs, np.vstack([F[~cut], T.reshape(-1, 3)])


def _stack(lo):
    """Keys and their ws as the slicer's loft has them: the span's ends held, the taper's ends a point."""
    keys, ws = list(lo.keys), list(lo.ws)
    if lo.span[0] < ws[0]:
        keys, ws = [keys[0]] + keys, [lo.span[0]] + ws
    if lo.span[1] > ws[-1]:
        keys, ws = keys + [keys[-1]], ws + [lo.span[1]]
    if lo.taper > 0:
        keys = [keys[0] * 0 + keys[0].mean(0)] + keys + [keys[-1] * 0 + keys[-1].mean(0)]
        ws = [ws[0] - lo.taper] + ws + [ws[-1] + lo.taper]
    return np.array(keys), np.array(ws)


def body_P(lo):
    keys, ws = _stack(lo)
    return np.concatenate([keys, np.broadcast_to(ws[:, None, None], keys.shape[:2] + (1,))], 2).reshape(-1, 4)


def body(lo):
    """The loft as the slicer's 4D body."""
    keys, ws = _stack(lo)
    return S.loft(keys, ws, lo.F)


def tet_body(t):
    return S.Body(t.P, t.T, t.N)


def cut(lo, w):
    """The pack's cut at w (what the game's shader does): verts (·, 3), triangles."""
    keys, ws = _stack(lo)
    if not ws[0] <= w <= ws[-1]:
        return np.zeros((0, 3)), np.zeros((0, 3), np.int64)
    k = min(int(np.searchsorted(ws, w, side="right")) - 1, len(ws) - 2)
    t = (w - ws[k]) / (ws[k + 1] - ws[k])
    lo_, hi = keys[k], keys[k + 1]
    V = np.vstack([lo_ * (1 - t) + hi * t, lo_[lo.pairs[:, 0]] * (1 - t) + hi[lo.pairs[:, 1]] * t])
    return V, lo.tris


class _Bin:
    """glTF accessors gathered into one buffer."""

    def __init__(self):
        self.data, self.views, self.accessors = bytearray(), [], []

    def add(self, a, kind, ctype=5126, target=None, minmax=False):
        a = np.ascontiguousarray(a, np.float32 if ctype == 5126 else np.uint32)
        view = {"buffer": 0, "byteOffset": len(self.data), "byteLength": a.nbytes}
        if target:
            view["target"] = target
        self.data += a.tobytes()
        self.data += b"\0" * (-len(self.data) % 4)
        self.views.append(view)
        acc = {"bufferView": len(self.views) - 1, "componentType": ctype, "count": len(a), "type": kind}
        if minmax:
            acc["min"], acc["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
        self.accessors.append(acc)
        return len(self.accessors) - 1


def write(path, lofts, tets=()):
    b, meshes = _Bin(), []
    for lo in lofts:
        idx = b.add(lo.F.reshape(-1), "SCALAR", 5125, 34963)
        prim = {"mode": 4, "indices": idx, "attributes": {
            "POSITION": b.add(lo.keys[0], "VEC3", target=34962, minmax=True), "TEXCOORD_0": b.add(lo.uv[:, :2], "VEC2", target=34962),
            "TEXCOORD_1": b.add(np.column_stack([lo.uv[:, 2], lo.tone]), "VEC2", target=34962), "_PART": b.add(lo.part, "SCALAR", target=34962)}}
        if lo.light is not None:
            prim["attributes"]["_LIGHT"] = b.add(lo.light, "VEC4", target=34962)
        if len(lo.keys) > 1:
            prim["targets"] = [{"POSITION": b.add(k - lo.keys[0], "VEC3", target=34962, minmax=True)} for k in lo.keys[1:]]
        tris = idx if len(lo.pairs) == 0 and np.array_equal(lo.tris, lo.F) else b.add(lo.tris.reshape(-1), "SCALAR", 5125)
        cut_ = {"tris": tris, "pairs": b.add(lo.pairs.reshape(-1), "SCALAR", 5125) if len(lo.pairs) else None}
        m = {"name": lo.name, "primitives": [prim], "extras": {"fourd": {
            "kind": "loft", "material": lo.material, "drawn": lo.drawn, "ws": [float(x) for x in lo.ws],
            "span": [float(x) for x in lo.span], "taper": float(lo.taper), "cut": cut_}}}
        if lo.light is not None:
            m["extras"]["fourd"]["lamp"] = [float(x) for x in lo.lamp]
        if lo.far > 0:
            m["extras"]["fourd"]["far"] = float(lo.far)
        if len(lo.keys) > 1:
            m["weights"] = [0.0] * (len(lo.keys) - 1)
        meshes.append(m)
    for t in tets:
        prim = {"mode": 0, "attributes": {
            "POSITION": b.add(t.P[:, :3], "VEC3", target=34962, minmax=True), "_W": b.add(t.P[:, 3], "SCALAR", target=34962),
            "TEXCOORD_0": b.add(t.uv[:, :2], "VEC2", target=34962), "TEXCOORD_1": b.add(np.column_stack([t.uv[:, 2], t.tone]), "VEC2", target=34962),
            "_PART": b.add(t.part, "SCALAR", target=34962)}}
        meshes.append({"name": t.name, "primitives": [prim], "extras": {"fourd": {
            "kind": "tet", "material": t.material, "drawn": t.drawn,
            "tets": b.add(t.T.reshape(-1), "SCALAR", 5125), "hints": b.add(t.N, "VEC4")}}})
    g = {"asset": {"version": "2.0", "generator": "fourd film/hall/export.py", "extras": {"fourd": VERSION}},
         "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [{"name": m["name"], "mesh": i} for i, m in enumerate(meshes)],
         "meshes": meshes, "accessors": b.accessors, "bufferViews": b.views, "buffers": [{"byteLength": len(b.data)}]}
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(b.data)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(b.data), 0x004E4942) + bytes(b.data))


def read(path):
    """The pack's lofts and tets."""
    with open(path, "rb") as f:
        raw = f.read()
    n = struct.unpack_from("<I", raw, 12)[0]
    g = json.loads(raw[20:20 + n])
    at = 20 + n + 8

    def acc(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        x = np.frombuffer(raw, np.float32 if a["componentType"] == 5126 else np.uint32, a["count"] * c, at + v["byteOffset"] + a.get("byteOffset", 0))
        return x.astype(np.float64 if a["componentType"] == 5126 else np.int64).reshape(a["count"], c) if c > 1 else x.astype(np.float64 if a["componentType"] == 5126 else np.int64)
    lofts, tets = [], []
    for m in g["meshes"]:
        e, p = m["extras"]["fourd"], m["primitives"][0]
        A = p["attributes"]
        uv = np.column_stack([acc(A["TEXCOORD_0"]), acc(A["TEXCOORD_1"])[:, 0]])
        tone, part = acc(A["TEXCOORD_1"])[:, 1], acc(A["_PART"])
        if e["kind"] == "tet":
            P = np.column_stack([acc(A["POSITION"]), acc(A["_W"])])
            tets.append(Tet(m["name"], e["material"], e["drawn"], P, acc(e["tets"]).reshape(-1, 4), acc(e["hints"]), uv, tone, part))
            continue
        k0 = acc(A["POSITION"])
        keys = np.stack([k0] + [k0 + acc(t["POSITION"]) for t in p.get("targets", [])])
        c = e["cut"]
        lofts.append(Loft(m["name"], e["material"], e["drawn"], np.array(e["ws"]), np.array(e["span"]), e["taper"], keys,
                          acc(p["indices"]).reshape(-1, 3), uv, tone, part,
                          acc(c["pairs"]).reshape(-1, 2) if c["pairs"] is not None else np.zeros((0, 2), np.int64), acc(c["tris"]).reshape(-1, 3),
                          acc(A["_LIGHT"]) if "_LIGHT" in A else None, tuple(e["lamp"]) if "lamp" in e else None, e.get("far", 0.0)))
    return lofts, tets
