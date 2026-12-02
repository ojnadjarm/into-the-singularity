#!/usr/bin/env python3
"""sky_paint.py [a d]: the void's painted skies (T2237, T2239) as pack/void/sky-<k>-{over,under}.jpg: a whole sphere
of night, nebula and stars, no level in it, oil strokes (the oil-paint skill's engine) over a source drawn on the
sphere and the stars touched in after as dabs. A canvas is half the sphere seen from inside, stereographic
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


def cast(d, under):
    """World directions (n, 3) on a half's canvas: px x, y and the canvas's stretch there."""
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
    col = col * (0.4 + 0.75 * smooth(0.3, 0.65, fbm(d, 1.7, seed + 7, 3)))[..., None]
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
    dust = smooth(0.48, 0.7, warped(d, 2.0, 51, 0.8, 3))
    fil = (1 - np.abs(2 * warped(d, 2.6, 23, 0.8, 3) - 1)) ** 3
    lit = np.zeros(d.shape[:-1], np.float32)
    for k, (at, reach, lum, warm) in enumerate(BLOOMS):
        # torn: its middle wanders, its body comes and goes
        w = (np.stack([fbm(d, 1.5, 200 + 10 * k + j, 3) for j in range(3)], -1) - 0.5) * 0.5
        dd = d + w
        dd = dd / np.linalg.norm(dd, axis=-1, keepdims=True)
        g = np.exp(-(np.arccos(np.clip(dd @ at, -1, 1)) / reach) ** 2 * 2.2)
        t = lum * g * (0.3 + 0.7 * smooth(0.3, 0.7, warped(d, 2.1, 300 + 10 * k, 0.9))) * (1 - 0.8 * dust)
        t = np.clip(t + 0.35 * fil * fil * t, 0, 1)
        col = col * (1 - 0.7 * smooth(0.0, 0.6, t))[..., None] + ramp(t, WARM if warm else COLD)
        lit = np.maximum(lit, t)
    band, cut = structure(d)
    # the band's unresolved light, cold, broken by its lanes
    col = col * (1 - 0.55 * (1 - cut))[..., None] + (band * cut)[..., None] * np.array([0.08, 0.09, 0.17], np.float32)
    # stars gather in the band and the blooms; lanes and voids empty them
    return np.clip(col, 0, 1), np.clip(0.1 + 0.25 * crowd(d, 91) + band + 0.9 * lit, 0, 1) * (1 - 0.85 * dust) * cut


# the pole of the band the stars gather in (a great circle about it); clusters: where, reach (radians)
BAND = unit(0.35, 0.6, -0.72)
_k = np.random.default_rng(2240)
_c = _k.normal(size=(70, 3))
# two of three clusters in the band
_c[:46] -= np.outer(_c[:46] @ BAND, BAND) * 0.95
CLUSTERS = [(c / np.linalg.norm(c), r) for c, r in zip(_c.astype(np.float32), 0.012 + 0.05 * _k.random(70) ** 2)]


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
STARS = 200000
# half a star's width (radians) over which it has a scumble of light about it: the brightest few
HALO = 0.0028


def stars(key, sky):
    """The sphere's stars, the same on both halves: direction, half its width (radians), light, tint; they crowd as
    sky's second field says."""
    rng = np.random.default_rng(2239 + ord(key))
    d = rng.normal(size=(STARS, 3)).astype(np.float32)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    d = d[rng.random(STARS) < sky(d)[1]]
    # and the clusters' own, close about their middles
    for at, r in CLUSTERS:
        k = int(30 + 220 * rng.random() ** 2)
        c = at + r * rng.normal(size=(k, 3)).astype(np.float32)
        d = np.concatenate([d, c / np.linalg.norm(c, axis=1, keepdims=True)])
    n = len(d)
    # most small and faint, a few large and bright
    big = rng.random(n) ** 10
    wid = 0.0006 + 0.0026 * big ** 0.7
    lum = 0.32 + 0.68 * big
    return d, wid, lum, TINTS[rng.choice(len(TINTS), n, p=[0.38, 0.32, 0.15, 0.09, 0.06])], rng


def touch(img, key, sky, under):
    """The stars touched into a painted half: each a dab of its own turn and length, a scumble of light about the large."""
    d, wid, lum, tint, rng = stars(key, sky)
    ang = rng.random(len(d)) * math.pi
    asp = 1.0 + 0.6 * rng.random(len(d)) ** 2
    x, y, grow = cast(d, under)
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
    a = np.clip(0.95 * cloud * (0.75 + 0.25 * fbm(d, 6.0, 421, 2)) + 0.8 * fil, 0, 0.95) * (0.3 + 0.7 * smooth(0.04, 0.2, behind))
    # a lane of it across the bloom the rooms mostly look at, torn along its length
    at = BLOOMS[0][0]
    cross = np.cross(at, unit(0.3, 1.0, -0.4))
    lane = np.exp(-((d @ (cross / np.linalg.norm(cross)) + 0.12 * (fbm(d, 2.2, 431, 3) - 0.5)) / 0.07) ** 2) * np.exp(-(np.arccos(np.clip(d @ at, -1, 1)) / 0.7) ** 2)
    a = np.maximum(a, np.clip(1.3 * lane * smooth(0.35, 0.65, fbm(d, 3.0, 441, 3)), 0, 0.95))
    rim = smooth(0.05, 0.2, a) * (1 - smooth(0.3, 0.55, a)) * smooth(0.08, 0.3, behind)
    light = a[..., None] * np.array([0.025, 0.015, 0.022], np.float32) + rim[..., None] * np.array([0.42, 0.24, 0.16], np.float32)
    return light, a


def lay(srcs, size, seed, under, layers, tag):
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
                c1 = op.broken(op.sample(sc, scale, s["x"], s["y"]), s["jit"], 0.9, tints=0)
                c2 = op.broken(op.sample(sc, scale, s["x"] + s["len"] * 0.4 * np.cos(s["ang"]), s["y"] + s["len"] * 0.4 * np.sin(s["ang"])), s["jit"], 0.55,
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
    frame = lay([src], N, 2237 + ord(key) + under, under, LAYERS, key)[0]
    # wet into wet: the strokes' edges give a little; the stars over them stay crisp
    img = cv2.GaussianBlur(frame.finish(relief=0.35, gloss=0.0, vignette=0.0), (0, 0), 0.7)
    img = touch(img.astype(np.float32) / 255.0, key, SKIES[key], under)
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


if __name__ == "__main__":
    for k in sys.argv[1:] or sorted(SKIES):
        for under in (0, 1):
            paint(k, under)
