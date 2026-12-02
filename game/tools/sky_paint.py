#!/usr/bin/env python3
"""sky_paint.py [a d] [stars] [holes]: the void's painted skies (T2237, T2239) as pack/void/sky-<k>-{over,under}.jpg: a whole sphere
of night, nebula and stars, no level in it, oil strokes (the oil-paint skill's engine) over a source drawn on the
sphere and the farthest stars touched in after as dabs; the nearer stars as shells of their own (stars-<k>-*.png, T2241) and
the black holes (hole-<a|b|c>.png). A canvas is half the sphere seen from inside, stereographic
(void.gdshader reads it by xz / (1 + y)), DIP past the halves' seam; the sphere's axis leans by LEAN.
Run with ~/.local/opt/inkwash/bin/python.
"""
import math
import os
import sys

import numpy as np
import cv2

sys.path.insert(0, os.path.expanduser("~/.claude/skills/oil-paint/scripts"))
import oilpaint as op  # noqa: E402

N = 3072
# a canvas ends this far past the seam, degrees; void.gdshader's dome_reach is 2 tan((90 + DIP) / 2)
DIP = 10.0
REACH = 2.0 * math.tan(math.radians(90.0 + DIP) / 2.0)
# the sphere's axis off upright, about x, radians; void.gdshader's LEAN is its cos and sin
LEAN = 0.95
SRC = 4
CHROMA = 0.62
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pack", "void")
# where the rooms' cameras mostly look (pack yaw 1.2), as a Godot direction's xz
AHEAD = np.array([math.cos(1.2), -math.sin(1.2)])
HALVES = ["over", "under"]


def world(s):
    """Directions of the sphere's own frame (..., 3) as the world's."""
    c, sn = math.cos(LEAN), math.sin(LEAN)
    return np.stack([s[..., 0], c * s[..., 1] - sn * s[..., 2], sn * s[..., 1] + c * s[..., 2]], -1)


def dome(n, under):
    """A half's canvas: its plane coordinates p, q (r = 2 tan(theta / 2)) and the world directions it shows."""
    c = ((np.arange(n, dtype=np.float32) + 0.5) / n - 0.5) * 2.0 * REACH
    p, q = np.meshgrid(c, c)
    r2 = p * p + q * q
    y = (4 - r2) / (4 + r2)
    return p, q, world(np.stack([4 * p / (4 + r2), -y if under else y, 4 * q / (4 + r2)], -1))


def cast(d, under, N=N):
    """World directions (n, 3) on a half's canvas of N px: px x, y and the canvas's stretch there."""
    c, sn = math.cos(LEAN), math.sin(LEAN)
    y = c * d[:, 1] + sn * d[:, 2]
    z = -sn * d[:, 1] + c * d[:, 2]
    k = 2.0 / (1.0 + (-y if under else y) + 1e-9)
    p, q = d[:, 0] * k, z * k
    return (p / (2 * REACH) + 0.5) * N - 0.5, (q / (2 * REACH) + 0.5) * N - 0.5, 1.0 + (p * p + q * q) / 4.0


def unit(x, y, z):
    v = np.array([x, y, z], np.float32)
    return v / np.linalg.norm(v)


def noise3(d, freq, seed):
    """Smooth value noise 0..1 of the points d (..., 3) at freq cells a unit."""
    x = d * freq + 100.0
    i = np.floor(x).astype(np.int64)
    f = (x - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = (i[..., 0] + dx) * 73856093 ^ (i[..., 1] + dy) * 19349663 ^ (i[..., 2] + dz) * 83492791 ^ seed * 2654435761
                h = (h ^ (h >> 13)) * 1274126177
                v = ((h ^ (h >> 16)) & 0xFFFF).astype(np.float32) / 65535.0
                out = out + v * (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
    return out


def fbm(d, freq, seed, octaves=4, gain=0.5):
    out, amp, tot = 0.0, 1.0, 0.0
    for o in range(octaves):
        out = out + amp * noise3(d, freq * 2 ** o, seed + 17 * o)
        tot += amp
        amp *= gain
    return out / tot


def warped(d, freq, seed, by=0.5, octaves=4):
    """fbm of d pushed about by a slower fbm: clouds that billow, no cell shows."""
    w = np.stack([fbm(d, freq * 0.6, seed + 101 + k, 3) for k in range(3)], -1) - 0.5
    return fbm(d + by * w, freq, seed, octaves)


def ramp(t, stops):
    """Colour (sRGB) of t 0..1 along stops [(t, (r, g, b)), ...]."""
    ts = np.array([s[0] for s in stops], np.float32)
    cs = np.array([s[1] for s in stops], np.float32)
    return np.stack([np.interp(t, ts, cs[:, k]) for k in range(3)], -1).astype(np.float32)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def night(d, seed):
    """The body of the night: violet into blue and back as it goes round, deeper in places, never black; its veils of
    mist hung at angles of their own."""
    slow = fbm(d, 0.8, seed, 3)
    col = ramp(smooth(0.3, 0.7, slow), [(0.0, (0.04, 0.055, 0.15)), (0.5, (0.085, 0.08, 0.25)), (1.0, (0.19, 0.1, 0.33))])
    col = col * (0.24 + 0.86 * smooth(0.38, 0.72, fbm(d, 1.5, seed + 7, 2)))[..., None]
    for k, (n, off) in enumerate([(unit(0.3, 0.5, 0.8), 0.1), (unit(-0.8, 0.3, 0.2), -0.25), (unit(0.5, -0.7, 0.4), 0.3)]):
        veil = np.exp(-((d @ n - off + 0.12 * (fbm(d, 1.4, seed + 40 + k, 3) - 0.5)) / 0.045) ** 2) * smooth(0.45, 0.7, fbm(d, 1.1, seed + 60 + k, 2))
        col = col + (veil * (0.5 + 0.5 * fbm(d, 5.0, seed + 80 + k, 2)))[..., None] * np.array([0.07, 0.12, 0.17], np.float32)
    return col


def crowd(d, seed):
    """Where the stars crowd, 0..1: drifts and lanes of them."""
    return smooth(0.3, 0.75, warped(d, 1.6, seed, 0.8, 3))


def nebula(d):
    """A: a river of nebula laid in wet round the whole sphere on a leaning circle: violet and blue banks, rose hearts
    with a warm core, cold teal in its brightest threads, dark lanes through it."""
    up = math.radians(34.0)
    pole = np.array([-AHEAD[0] * math.sin(up), math.cos(up), -AHEAD[1] * math.sin(up)], np.float32)
    off = d @ pole + 0.22 * (fbm(d, 1.1, 5, 3) - 0.5)
    river = np.exp(-(off / 0.34) ** 2)
    body = warped(d, 1.8, 11, 0.9)
    # filaments: where a slow noise crosses its middle
    fil = (1 - np.abs(2 * warped(d, 2.4, 23, 0.8, 3) - 1)) ** 3
    dust = smooth(0.5, 0.68, warped(d, 2.2, 51, 0.8, 3))
    heart = warped(d, 1.3, 37, 0.7, 3)
    t = (0.75 * smooth(0.34, 0.74, body) + 0.55 * fil * smooth(0.25, 0.6, body)) * (0.1 + 0.9 * river) * (1 - 0.85 * dust)
    # the brightest only in threads: a far place must read against it
    t = np.clip(0.62 * t + 0.3 * fil * fil * t, 0, 1)
    cloud = ramp(t, [(0.0, (0.0, 0.0, 0.0)), (0.2, (0.07, 0.05, 0.17)), (0.42, (0.3, 0.15, 0.46)), (0.62, (0.36, 0.34, 0.7)), (0.82, (0.36, 0.6, 0.7)), (1.0, (0.5, 0.76, 0.76))])
    rose = smooth(0.46, 0.7, heart) * smooth(0.1, 0.36, t) * (1 - smooth(0.5, 0.8, t))
    core = rose * smooth(0.6, 0.85, heart) * smooth(0.2, 0.4, t)
    col = night(d, 3) * (1 - 0.6 * smooth(0.0, 0.5, t))[..., None] + cloud + rose[..., None] * np.array([0.5, 0.04, 0.2], np.float32) + core[..., None] * np.array([0.2, 0.22, 0.08], np.float32)
    return np.clip(col, 0, 1), np.clip(0.25 + 0.6 * crowd(d, 91) + 0.5 * river * (1 - dust), 0, 1.3) * (1 - 0.6 * dust)


# a bloom: where, its reach (radians), its strength, warm (rose to peach) or cold (blue to teal)
BLOOMS = [(unit(AHEAD[0], 0.42, AHEAD[1]), 0.85, 1.25, 1), (unit(-0.7, -0.55, 0.45), 0.6, 1.15, 1), (unit(0.2, 0.85, 0.5), 0.42, 0.7, 0),
          (unit(-AHEAD[0], 0.25, -AHEAD[1] + 0.5), 0.4, 0.75, 1), (unit(0.75, -0.6, -0.25), 0.46, 0.7, 0), (unit(-0.5, 0.5, -0.7), 0.3, 0.6, 0),
          (unit(0.1, -0.95, 0.3), 0.5, 1.15, 1)]
WARM = [(0.0, (0.0, 0.0, 0.0)), (0.18, (0.12, 0.05, 0.22)), (0.4, (0.36, 0.13, 0.44)), (0.6, (0.66, 0.24, 0.52)), (0.8, (0.86, 0.4, 0.52)), (1.0, (0.94, 0.6, 0.5))]
COLD = [(0.0, (0.0, 0.0, 0.0)), (0.2, (0.05, 0.07, 0.24)), (0.45, (0.16, 0.2, 0.56)), (0.7, (0.24, 0.42, 0.72)), (1.0, (0.42, 0.7, 0.76))]


def blooms(d):
    """D: blooms of nebula on every side of the sphere, none on a floor: rose with a warm core, some cold; torn by
    dark lanes, threads of light through them."""
    col = night(d, 3)
    dust = smooth(0.46, 0.74, warped(d, 1.7, 51, 0.8, 2))
    fil = (1 - np.abs(2 * warped(d, 2.2, 23, 0.8, 2) - 1)) ** 3
    lit = np.zeros(d.shape[:-1], np.float32)
    for k, (at, reach, lum, warm) in enumerate(BLOOMS):
        # torn: its middle wanders, its body comes and goes
        w = (np.stack([fbm(d, 1.5, 200 + 10 * k + j, 3) for j in range(3)], -1) - 0.5) * 0.5
        dd = d + w
        dd = dd / np.linalg.norm(dd, axis=-1, keepdims=True)
        g = np.exp(-(np.arccos(np.clip(dd @ at, -1, 1)) / reach) ** 2 * 2.2)
        t = 1.15 * lum * g * (0.32 + 0.68 * smooth(0.28, 0.72, warped(d, 1.8, 300 + 10 * k, 0.9, 3))) * (1 - 0.8 * dust)
        t = np.clip(t + 0.22 * fil * fil * t, 0, 1)
        col = col * (1 - 0.7 * smooth(0.0, 0.6, t))[..., None] + ramp(t, WARM if warm else COLD)
        lit = np.maximum(lit, t)
    band, cut = structure(d)
    # the band's unresolved light, cold, broken by its lanes
    col = col * (1 - 0.55 * (1 - cut))[..., None] + (band * cut)[..., None] * np.array([0.08, 0.09, 0.17], np.float32)
    # stars gather in the band and the blooms; lanes and voids empty them, the dark between is left quiet
    return np.clip(col, 0, 1), np.clip(0.02 + 0.2 * crowd(d, 91) ** 2 + band + 0.85 * lit, 0, 1) * (1 - 0.85 * dust) * cut


# the pole of the band the stars gather in (a great circle about it); clusters: where, reach (radians)
BAND = unit(0.35, 0.6, -0.72)
_k = np.random.default_rng(2240)
_c = _k.normal(size=(44, 3))
# two of three clusters in the band
_c[:30] -= np.outer(_c[:30] @ BAND, BAND) * 0.95
CLUSTERS = [(c / np.linalg.norm(c), r) for c, r in zip(_c.astype(np.float32), 0.012 + 0.05 * _k.random(44) ** 2)]


def structure(d):
    """Order in the stars: a band round the sphere (0..1) and what cuts it, 1 clear to 0: dark lanes down the band's
    middle and wide voids away from it."""
    off = d @ BAND + 0.1 * (fbm(d, 1.3, 71, 3) - 0.5)
    band = np.exp(-(off / 0.2) ** 2) * (0.55 + 0.45 * smooth(0.3, 0.7, warped(d, 2.4, 73, 0.8, 3)))
    lane = (1 - np.abs(2 * warped(d, 2.8, 131, 0.7, 3) - 1)) ** 6 * np.exp(-(off / 0.12) ** 2)
    void = smooth(0.58, 0.72, fbm(d, 1.1, 151, 3)) * (1 - band)
    return band, np.clip(1 - 1.6 * lane, 0, 1) * (1 - 0.8 * void)


# a star's light: cold blue, warm white, blue-white, rose, amber
TINTS = np.array([(0.72, 0.83, 1.0), (1.0, 0.92, 0.8), (0.88, 0.92, 1.0), (1.0, 0.75, 0.85), (1.0, 0.82, 0.6)], np.float32)
# the dome's own, the farthest: candidates, the least half width and what the largest add (radians), light from and to
FAR = (165000, 0.0006, 0.0013, 0.3, 0.75)
# the nearer, a shell each (void.gdshader's star_r), far to near: fewer and larger the nearer
SHELLS = [(52000, 0.0008, 0.002, 0.4, 0.9), (20000, 0.0011, 0.003, 0.45, 1.0), (6500, 0.0016, 0.0046, 0.5, 1.0)]
SHELL = 2048
# half a star's width (radians) over which it has a scumble of light about it: the brightest few
HALO = 0.0028


def stars(seed, sky, kind, clusters=()):
    """A depth's stars over the sphere, the same on both halves: direction, half its width (radians), light, tint; they
    crowd as sky's second field says, and about clusters."""
    count, w0, w1, l0, l1 = kind
    rng = np.random.default_rng(seed)
    d = rng.normal(size=(count, 3)).astype(np.float32)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    d = d[rng.random(count) < sky(d)[1]]
    for at, r in clusters:
        k = int(20 + 160 * rng.random() ** 2)
        c = at + r * rng.normal(size=(k, 3)).astype(np.float32)
        d = np.concatenate([d, c / np.linalg.norm(c, axis=1, keepdims=True)])
    n = len(d)
    # most small and faint, a few large and bright
    big = rng.random(n) ** 10
    return d, w0 + w1 * big ** 0.7, l0 + (l1 - l0) * big, TINTS[rng.choice(len(TINTS), n, p=[0.38, 0.32, 0.15, 0.09, 0.06])], rng


def touch(img, found, under):
    """The stars found (stars()) touched into a half's canvas: each a dab of its own turn and length, a scumble of light
    about the large."""
    d, wid, lum, tint, rng = found
    N = img.shape[0]
    ang = rng.random(len(d)) * math.pi
    asp = 1.0 + 0.6 * rng.random(len(d)) ** 2
    x, y, grow = cast(d, under, N)
    px = grow * N / (2 * REACH)
    for i in np.flatnonzero((x > -8) & (x < N + 8) & (y > -8) & (y < N + 8)):
        b = wid[i] * px[i]
        a = b * asp[i]
        halo = wid[i] > HALO
        m = int(math.ceil(4 * b if halo else a + 1.5))
        x0, y0 = int(round(x[i])), int(round(y[i]))
        xa, xb, ya, yb = max(x0 - m, 0), min(x0 + m + 1, N), max(y0 - m, 0), min(y0 + m + 1, N)
        if xa >= xb or ya >= yb:
            continue
        gx, gy = np.meshgrid(np.arange(xa, xb) - x[i], np.arange(ya, yb) - y[i])
        u = gx * math.cos(ang[i]) + gy * math.sin(ang[i])
        v = -gx * math.sin(ang[i]) + gy * math.cos(ang[i])
        # the brush came down at one end and lifted off the other
        e = np.sqrt((u / a) ** 2 + (v / (b * (1 - 0.3 * u / a))) ** 2)
        cov = np.clip((1 - e) * b / 0.8 + 0.5, 0, 1) * lum[i]
        part = img[ya:yb, xa:xb]
        if halo:
            part += (0.16 * lum[i] * np.exp(-(gx * gx + gy * gy) / (2 * (1.6 * b) ** 2)))[..., None] * tint[i]
        # a heap of paint: its lit side a little over, its far side under
        body = tint[i] * (1.0 + 0.12 * np.clip(-(gx + gy) / (b + a), -1, 1))[..., None]
        part += cov[..., None] * (body - part)
    return np.clip(img, 0, 1)


# a layer of strokes: half its width at the top of a canvas (px), the detail it wants, length by width, opacity
LAYERS = [(22.0, 0.0, 3.4, 1.0), (10.0, 0.3, 3.2, 0.9)]
SKIES = {"a": nebula, "d": blooms}
# the veils' canvases (px), each half; the hall's light raking their paint
VEIL = 1536


def far_veil(d):
    """Veils far off in front of the stars (void.gdshader's veil_r.y): thin cold sheets of light, soft: (light, cover)."""
    sheet = smooth(0.45, 0.72, warped(d, 1.2, 501, 1.0, 4)) * smooth(0.25, 0.6, fbm(d, 0.7, 511, 2))
    a = 0.6 * sheet * (0.6 + 0.4 * fbm(d, 4.0, 521, 2))
    return a[..., None] * np.array([0.2, 0.24, 0.5], np.float32), a


def near_veil(d, key):
    """Dust nearer (veil_r.x): clouds with body, dark and warm, cutting the blooms; their rims lit where a bloom is
    behind them: (light, cover)."""
    body = warped(d, 1.6, 401, 0.9, 4)
    cloud = smooth(0.5, 0.64, body) * smooth(0.2, 0.5, fbm(d, 0.6, 405, 2))
    fil = (1 - np.abs(2 * warped(d, 3.4, 411, 0.8, 3) - 1)) ** 5 * smooth(0.45, 0.6, body)
    behind = SKIES[key](d)[0] @ op.LUMA
    # most of it before the blooms
    a = np.clip(0.95 * cloud * (0.86 + 0.14 * fbm(d, 4.0, 421, 2)) + 0.5 * fil, 0, 0.95) * (0.3 + 0.7 * smooth(0.04, 0.2, behind))
    # a lane of it across the bloom the rooms mostly look at, torn along its length
    at = BLOOMS[0][0]
    cross = np.cross(at, unit(0.3, 1.0, -0.4))
    lane = np.exp(-((d @ (cross / np.linalg.norm(cross)) + 0.12 * (fbm(d, 2.2, 431, 3) - 0.5)) / 0.07) ** 2) * np.exp(-(np.arccos(np.clip(d @ at, -1, 1)) / 0.7) ** 2)
    a = np.maximum(a, np.clip(1.3 * lane * smooth(0.35, 0.65, fbm(d, 3.0, 441, 3)), 0, 0.95))
    rim = smooth(0.05, 0.2, a) * (1 - smooth(0.3, 0.55, a)) * smooth(0.08, 0.3, behind)
    light = a[..., None] * np.array([0.025, 0.015, 0.022], np.float32) + rim[..., None] * np.array([0.42, 0.24, 0.16], np.float32)
    return light, a


def lay(srcs, size, seed, under, layers, tag, jitter=0.9):
    """The same strokes laying each of srcs (n, n, 3, sRGB; the first leads them) on a half's canvas size px: its frames."""
    n = srcs[0].shape[0]
    p, q, _ = dome(n, under)
    src = srcs[0]
    scale = size / n
    rng = np.random.default_rng(seed)
    bank = op.BrushBank(seed=7)
    loose = op.angle_noise(n, n, rng, 0.4, 1.2, 4)
    lin = op.Linen(size, size)
    lin.height[:] = 0.0
    frames = [op.Frame(lin, bank, base=cv2.resize(s, (size, size), interpolation=cv2.INTER_CUBIC)) for s in srcs]
    r = np.sqrt(p * p + q * q)
    grow = 1.0 + r * r / 4.0
    blur = cv2.GaussianBlur(src, (0, 0), 10.0)
    detail = np.abs(src - blur).sum(-1)
    detail = cv2.GaussianBlur(detail / (np.percentile(detail, 96) + 1e-6), (0, 0), 3.0)
    # a canvas's scale grows outward: strokes of one width in the sky, in rings by the canvas's stretch
    rings = [(1.0, 1.25), (1.25, 1.6), (1.6, 2.05), (2.05, 9.0)]
    for radius, thresh, aspect, opacity in layers:
        for lo, hi in rings:
            mask = ((grow >= lo) & (grow < hi)).astype(np.float32)
            s = op.seed_strokes(src, scale, radius * size / N * 0.5 * (lo + min(hi, 2.45)), rng, mask=mask, detail=detail if thresh else None,
                                thresh=thresh, angle_field=loose, aspect=aspect, spacing=0.5, coh_min=0.2, bank=bank)
            for f, sc in zip(frames, srcs):
                c1 = op.broken(op.sample(sc, scale, s["x"], s["y"]), s["jit"], jitter, tints=0)
                c2 = op.broken(op.sample(sc, scale, s["x"] + s["len"] * 0.4 * np.cos(s["ang"]), s["y"] + s["len"] * 0.4 * np.sin(s["ang"])), s["jit"], 0.6 * jitter,
                               tints=0)
                f.paint(s["x"], s["y"], s["ang"], s["len"], s["wid"], s["var"], c1, c2, op=opacity, hs=0.8)
            print("SKY %s %s radius=%.0f ring=%.2f strokes=%d" % (tag, HALVES[under], radius, lo, len(s["x"])), flush=True)
    return frames


def keep(path):
    with open(path + ".import", "w") as f:
        f.write('[remap]\n\nimporter="keep"\n')


def paint(key, under):
    n = N // SRC
    src = SKIES[key](dome(n, under)[2])[0]
    src = cv2.GaussianBlur(src, (0, 0), 1.2)
    # the game's grade raises chroma in the dark: laid in under it
    src = (src @ op.LUMA)[..., None] * (1 - CHROMA) + src * CHROMA
    frame = lay([src], N, 2237 + ord(key) + under, under, LAYERS, key, 0.5)[0]
    # wet into wet: the strokes' edges give a little; the stars over them stay crisp
    img = cv2.GaussianBlur(frame.finish(relief=0.35, gloss=0.0, vignette=0.0), (0, 0), 0.9)
    img = touch(img.astype(np.float32) / 255.0, stars(2239 + ord(key), SKIES[key], FAR, CLUSTERS), under)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "sky-%s-%s.jpg" % (key, HALVES[under]))
    cv2.imwrite(path, (img[..., ::-1] * 255.0 + 0.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 95])
    keep(path)
    print("SKY %s %s reach=%.4f lean=%.4f %.4f" % (key, os.path.realpath(path), REACH, math.cos(LEAN), math.sin(LEAN)), flush=True)
    veils(key, under)


def veils(key, under):
    """The veils in front of the sky as pack/void/veil-<key>-{near,far}-<half>.png: light (premultiplied) and cover;
    the far one soft (broad strokes only), the near one with body."""
    d = dome(VEIL // SRC, under)[2]
    for name, (light, a), layers, relief in [("far", far_veil(d), LAYERS[:1], 0.0), ("near", near_veil(d, key), LAYERS, 0.5)]:
        light, a = cv2.GaussianBlur(light, (0, 0), 1.2), cv2.GaussianBlur(a, (0, 0), 1.2)
        fl, fa = lay([light, np.repeat(a[..., None], 3, -1)], VEIL, 2240 + ord(key) + under, under, layers, "veil-" + name)
        img = np.dstack([fl.finish(relief=relief, gloss=0.0, vignette=0.0), fa.finish(relief=0.0, gloss=0.0, vignette=0.0)[..., :1]])
        path = os.path.join(OUT, "veil-%s-%s-%s.png" % (key, name, HALVES[under]))
        cv2.imwrite(path, img[..., [2, 1, 0, 3]])
        keep(path)
        print("SKY %s" % os.path.realpath(path), flush=True)


def shells(key, under):
    """The nearer stars as pack/void/stars-<key>-<half>.png: a shell a channel (r the farthest), each star's light."""
    out = np.zeros((SHELL, SHELL, 3), np.float32)
    for k, kind in enumerate(SHELLS):
        out[..., k] = touch(np.zeros((SHELL, SHELL, 3), np.float32), stars(2241 + 7 * k + ord(key), SKIES[key], kind), under)[..., 1]
    path = os.path.join(OUT, "stars-%s-%s.png" % (key, HALVES[under]))
    cv2.imwrite(path, (out[..., ::-1] * 255.0 + 0.5).astype(np.uint8))
    keep(path)
    print("SKY %s" % os.path.realpath(path), flush=True)


# A black hole's canvas (px) and the half of it in the hole's own lengths (M); its shadow's edge (M): void.gdshader's
# SHADOW is CRIT / REACH_M.
HOLE = 1024
REACH_M = 30.0
CRIT = 5.196
FIRE = [(0.0, (0.0, 0.0, 0.0)), (0.12, (0.2, 0.03, 0.12)), (0.3, (0.62, 0.12, 0.1)), (0.5, (0.95, 0.38, 0.08)), (0.72, (1.0, 0.68, 0.26)), (1.0, (1.0, 0.95, 0.8))]
ICE = [(0.0, (0.0, 0.0, 0.0)), (0.12, (0.08, 0.04, 0.26)), (0.3, (0.2, 0.14, 0.6)), (0.5, (0.2, 0.42, 0.8)), (0.72, (0.4, 0.78, 0.86)), (1.0, (0.92, 1.0, 0.98))]
ROSE = [(0.0, (0.0, 0.0, 0.0)), (0.15, (0.2, 0.03, 0.2)), (0.4, (0.66, 0.14, 0.42)), (0.7, (0.98, 0.45, 0.5)), (1.0, (1.0, 0.86, 0.78))]


def tilt(deg, roll=0.0):
    """A disk's normal: deg off the line to the eye, rolled about it."""
    a, r = math.radians(deg), math.radians(roll)
    return np.array([math.sin(a) * math.cos(r), math.sin(a) * math.sin(r), math.cos(a)], np.float32)


# a design: its disks (normal, inner and outer edge (M), colours, light, arms, seed), jets or none (their bearing on the
# canvas, degrees)
HOLES = {
    # a: the halo: one disk of fire near edge on, its far side bent up over the shadow and under it
    "a": {"disks": [(tilt(80, 105), 5.6, 25.0, FIRE, 0.9, 0, 1)], "jets": None},
    # b: the maelstrom: a cold whirl seen from over it, arms winding in, a rose stream torn into it
    "b": {"disks": [(tilt(38, 60), 5.6, 27.0, ICE, 1.0, 2, 2)], "jets": None},
    # c: the gyre (the boldest): three rings on crossed planes, as a disk of four dimensions cut by ours, and a beam
    # through its poles
    "c": {"disks": [(tilt(78, 100), 5.6, 13.0, FIRE, 1.0, 0, 3), (tilt(66, 30), 14.5, 19.5, ICE, 0.6, 0, 4), (tilt(74, 160), 21.0, 26.0, ROSE, 0.55, 0, 5)],
          "jets": 12.0},
}


def trace(n, disks):
    """Light's paths past a hole (Schwarzschild; the eye far off) over a canvas n px: each disk's crossings, nearest
    first, as (turn, r, bearing in the disk, its matter's way toward the eye), and the paths the hole takes."""
    c = ((np.arange(n, dtype=np.float32) + 0.5) / n - 0.5) * 2.0 * REACH_M
    x, y = np.meshgrid(c, c)
    b = np.hypot(x, y) + 1e-6
    e = np.stack([x / b, y / b, np.zeros_like(b)], -1)
    eye = np.array([0, 0, 1], np.float32)
    want = []
    for j, disk in enumerate(disks):
        nrm = disk[0]
        first = np.arctan2(-(nrm @ eye) * np.ones_like(b), e @ nrm) % math.pi
        for m in range(3):
            want.append((j, first + m * math.pi, np.zeros_like(b)))
    u, v, phi, h = np.zeros_like(b), 1.0 / b, 0.0, 0.01
    alive, taken = np.ones(b.shape, bool), np.zeros(b.shape, bool)
    acc = lambda u: 3.0 * u * u - u  # noqa: E731
    while phi < 3.2 * math.pi and alive.any():
        for _, at, r in want:
            hit = alive & (at >= phi) & (at < phi + h)
            if hit.any():
                r[hit] = 1.0 / np.maximum(u[hit] + v[hit] * (at[hit] - phi), 1e-6)
        k1u, k1v = v, acc(u)
        k2u, k2v = v + 0.5 * h * k1v, acc(u + 0.5 * h * k1u)
        k3u, k3v = v + 0.5 * h * k2v, acc(u + 0.5 * h * k2u)
        k4u, k4v = v + h * k3v, acc(u + h * k3u)
        u = np.where(alive, u + h / 6.0 * (k1u + 2 * k2u + 2 * k3u + k4u), u)
        v = np.where(alive, v + h / 6.0 * (k1v + 2 * k2v + 2 * k3v + k4v), v)
        phi += h
        taken |= alive & (u > 0.5)
        alive &= (u <= 0.5) & (u >= 0.0)
    hits = []
    for j, at, r in want:
        nrm = disks[j][0]
        pos = np.cos(at)[..., None] * eye + np.sin(at)[..., None] * e
        a1 = np.cross(nrm, [0.0, 0.0, 1.0])
        a1 /= np.linalg.norm(a1)
        a2 = np.cross(nrm, a1)
        hits.append((j, at, r, np.arctan2(pos @ a2, pos @ a1), np.cross(nrm, pos) @ eye))
    return hits, taken, b, x, y


def hole_src(key, n):
    """A design's picture before the brush: its light (premultiplied) and what it hides, 0..1."""
    spec = HOLES[key]
    hits, taken, b, x, y = trace(n, spec["disks"])
    layers = []
    for j, at, r, az, toward in hits:
        _, lo, hi, colours, light, arms, seed = spec["disks"][j]
        t = (r - lo) / (hi - lo)
        # the matter winds faster further in: its streaks lie along its way round
        wound = az + 9.0 / np.sqrt(np.maximum(r, 1.0))
        p = np.stack([r * 0.55, 1.4 * np.cos(wound), 1.4 * np.sin(wound)], -1)
        streak = fbm(p, 1.0, 600 + seed, 3)
        dens = smooth(0.0, 0.08, t) * (1 - smooth(0.62, 1.0, t)) * (0.3 + 0.7 * smooth(0.32, 0.66, streak)) * (r > 0)
        if arms:
            dens = dens * (0.35 + 0.65 * smooth(-0.2, 0.7, np.cos(arms * az + 5.0 * np.log(np.maximum(r, 1.0))))) + (
                # the stream: an arm from past the rim
                0.8 * smooth(0.9, 1.0, np.cos(az - 2.6 * np.log(np.maximum(r, 1.0) / lo))) * smooth(0.5, 0.8, t) * (1 - smooth(1.05, 1.3, t)) * (r > 0))
        # hot toward its inner edge; the side coming at the eye the brighter
        heat = np.clip((lo / np.maximum(r, lo)) ** 0.8 * (1.0 + 0.42 * toward) ** 2.0, 0, 1.6) * (0.75 + 0.5 * streak)
        col = ramp(np.clip(heat * light, 0, 1), colours)
        if arms:
            col = np.where((t > 0.82)[..., None], ramp(np.clip(0.55 + 0.3 * streak, 0, 1), ROSE), col)
        layers.append((at, col, np.clip(dens * (0.45 + 0.9 * heat), 0, 1)))
    # nearest first along each path
    order = np.argsort(np.stack([l[0] for l in layers], -1), -1)
    cols = np.stack([l[1] for l in layers], -2)
    covs = np.stack([l[2] for l in layers], -1)
    light, through = np.zeros(b.shape + (3,), np.float32), np.ones(b.shape, np.float32)
    for k in range(len(layers)):
        i = order[..., k]
        a = np.take_along_axis(covs, i[..., None], -1)[..., 0]
        light += (through * a)[..., None] * np.take_along_axis(cols, i[..., None, None], -2)[..., 0, :]
        through *= 1 - a
    front = 1 - through
    # the ring of light that went round the hole: thin, broken
    d = np.stack([x, y, b * 0], -1) / REACH_M
    ring = np.exp(-((b - CRIT - 0.25) / 0.22) ** 2) * (0.5 + 0.5 * smooth(0.3, 0.6, fbm(d, 9.0, 640, 2)))
    light += (through * ring)[..., None] * np.array(spec["disks"][0][3][-1][1], np.float32)
    cover = np.where(taken, 1.0, np.clip(front + through * ring, 0, 1))
    if spec["jets"] is not None:
        a = math.radians(spec["jets"])
        along, off = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a)
        wide = 0.5 + 0.045 * np.abs(along)
        jet = np.exp(-(off / wide) ** 2) * smooth(CRIT, CRIT + 3.0, np.abs(along)) * (1 - smooth(0.6, 0.98, np.abs(along) / REACH_M)) * (
            0.45 + 0.55 * smooth(0.3, 0.7, fbm(np.stack([along * 0.5, off * 2.0, b * 0], -1), 0.5, 660, 3))) * (b > CRIT)
        light += (through * 0.75 * jet)[..., None] * np.array([0.62, 0.8, 1.0], np.float32)
        cover = np.clip(cover + through * 0.5 * jet, 0, 1)
    return np.clip(light, 0, 1), cover, np.where(taken, through, 0.0)


def hole(key):
    """A black hole as pack/void/hole-<key>.png: its disk's light (premultiplied) laid in strokes that go round it, what
    it hides, the shadow kept black and whole."""
    n = HOLE // 2
    light, cover, core = hole_src(key, 384)
    light, cover, core = (cv2.resize(m.astype(np.float32), (n, n), interpolation=cv2.INTER_LINEAR) for m in (light, cover, core))
    c = (np.arange(n, dtype=np.float32) + 0.5) - n / 2
    x, y = np.meshgrid(c, c)
    round_it = (np.arctan2(y, x) + math.pi / 2).astype(np.float32)
    rng = np.random.default_rng(2241 + ord(key))
    bank = op.BrushBank(seed=7)
    lin = op.Linen(HOLE, HOLE)
    lin.height[:] = 0.0
    srcs = [light, np.repeat(cover[..., None], 3, -1)]
    frames = [op.Frame(lin, bank, base=cv2.resize(s, (HOLE, HOLE), interpolation=cv2.INTER_CUBIC)) for s in srcs]
    lit = (cv2.GaussianBlur(cover, (0, 0), 6.0) > 0.02).astype(np.float32)
    for radius, aspect, opacity in [(11.0, 3.8, 1.0), (5.0, 3.4, 0.9), (2.6, 3.0, 0.85)]:
        s = op.seed_strokes(light, 2.0, radius, rng, mask=lit, angle_field=round_it, aspect=aspect, spacing=0.5, coh_min=0.3, bank=bank)
        for f, sc in zip(frames, srcs):
            c1 = op.broken(op.sample(sc, 2.0, s["x"], s["y"]), s["jit"], 0.8 if sc is light else 0.0, tints=0)
            c2 = op.broken(op.sample(sc, 2.0, s["x"] + s["len"] * 0.4 * np.cos(s["ang"]), s["y"] + s["len"] * 0.4 * np.sin(s["ang"])), s["jit"],
                           0.5 if sc is light else 0.0, tints=0)
            f.paint(s["x"], s["y"], s["ang"], s["len"], s["wid"], s["var"], c1, c2, op=opacity, hs=0.9)
        print("SKY hole-%s radius=%.0f strokes=%d" % (key, radius, len(s["x"])), flush=True)
    rgb = frames[0].finish(relief=0.5, gloss=0.0, vignette=0.0).astype(np.float32) / 255.0
    a = frames[1].finish(relief=0.0, gloss=0.0, vignette=0.0)[..., 0].astype(np.float32) / 255.0
    # the shadow: no paint strays into it, its edge a clean one; nothing at the canvas's rim
    c = ((np.arange(HOLE, dtype=np.float32) + 0.5) / HOLE - 0.5) * 2.0 * REACH_M
    x, y = np.meshgrid(c, c)
    b = np.hypot(x, y)
    dark = (1 - smooth(CRIT - 0.3, CRIT - 0.05, b)) * cv2.resize(core, (HOLE, HOLE), interpolation=cv2.INTER_LINEAR)
    rgb *= (1 - dark)[..., None]
    a = np.maximum(a, 1 - smooth(CRIT - 0.3, CRIT - 0.05, b))
    edge = 1 - smooth(0.9, 0.99, np.maximum(np.abs(x), np.abs(y)) / REACH_M)
    img = np.dstack([rgb * edge[..., None], a * edge])
    path = os.path.join(OUT, "hole-%s.png" % key)
    cv2.imwrite(path, (np.clip(img[..., [2, 1, 0, 3]], 0, 1) * 255.0 + 0.5).astype(np.uint8))
    keep(path)
    print("SKY %s shadow=%.4f" % (os.path.realpath(path), CRIT / REACH_M), flush=True)


if __name__ == "__main__":
    args = sys.argv[1:] or sorted(SKIES) + ["stars", "holes"]
    for k in args:
        if k == "holes":
            for h in sorted(HOLES):
                hole(h)
        elif k == "stars":
            for under in (0, 1):
                shells("d", under)
        else:
            for under in (0, 1):
                paint(k, under)
