#!/usr/bin/env python3
"""sky_paint.py [a b c]: the void's painted skies (T2237) as pack/void/sky-<k>.jpg, oil strokes (the oil-paint skill's
engine) over a source drawn on the dome; a canvas is the dome seen from under, stereographic (void.gdshader reads it
by xz / (1 + y)), down to DIP under the level. Run with ~/.local/opt/inkwash/bin/python.
"""
import math
import os
import sys

import numpy as np
import cv2

sys.path.insert(0, os.path.expanduser("~/.claude/skills/oil-paint/scripts"))
import oilpaint as op  # noqa: E402

N = 3072
# the canvas ends this far under the level, degrees; void.gdshader's dome_reach is 2 tan((90 + DIP) / 2)
DIP = 10.0
REACH = 2.0 * math.tan(math.radians(90.0 + DIP) / 2.0)
SRC = 4
CHROMA = 0.78
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pack", "void")
# where the rooms' cameras mostly look (pack yaw 1.2), as a Godot direction's xz
AHEAD = np.array([math.cos(1.2), -math.sin(1.2)])


def dome(n):
    """A canvas's plane coordinates p, q (r = 2 tan(theta / 2)) and the directions (x, y up, z) it shows."""
    c = ((np.arange(n, dtype=np.float32) + 0.5) / n - 0.5) * 2.0 * REACH
    p, q = np.meshgrid(c, c)
    r2 = p * p + q * q
    return p, q, np.stack([4 * p / (4 + r2), (4 - r2) / (4 + r2), 4 * q / (4 + r2)], -1)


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


def nebula(p, q, d):
    """A: a river of nebula laid in wet across the dome, rising ahead: violet and blue banks, a rose heart, cold teal
    where it is brightest, dark lanes through it."""
    up = math.radians(34.0)
    pole = np.array([-AHEAD[0] * math.sin(up), math.cos(up), -AHEAD[1] * math.sin(up)], np.float32)
    off = d @ pole + 0.22 * (fbm(d, 1.1, 5, 3) - 0.5)
    river = np.exp(-(off / 0.34) ** 2)
    body = warped(d, 1.8, 11, 0.9)
    # filaments: where a slow noise crosses its middle
    fil = (1 - np.abs(2 * warped(d, 2.4, 23, 0.8, 3) - 1)) ** 3
    dust = smooth(0.5, 0.68, warped(d, 2.2, 51, 0.8, 3))
    heart = warped(d, 1.3, 37, 0.7, 3)
    t = (0.75 * smooth(0.34, 0.74, body) + 0.55 * fil * smooth(0.25, 0.6, body)) * (0.16 + 0.84 * river) * (1 - 0.85 * dust)
    # the brightest only in threads: a far place must read against it
    t = np.clip(0.62 * t + 0.3 * fil * fil * t, 0, 1)
    col = ramp(t, [(0.0, (0.03, 0.032, 0.1)), (0.2, (0.09, 0.08, 0.26)), (0.42, (0.3, 0.17, 0.5)), (0.62, (0.34, 0.36, 0.7)), (0.82, (0.42, 0.74, 0.76)), (1.0, (0.7, 0.9, 0.85))])
    rose = smooth(0.46, 0.7, heart) * smooth(0.12, 0.4, t) * (1 - smooth(0.5, 0.8, t))
    col = col + rose[..., None] * np.array([0.5, 0.02, 0.12], np.float32)
    return np.clip(col, 0, 1), None


def aurora(p, q, d):
    """B: veils of cold light hung over the dark: each a ribbon about the dome, bright at its hem and thinning up in
    long rays to violet; their rays meet overhead."""
    az = np.arctan2(q, p)
    col = ramp(smooth(0.0, 2.4, np.sqrt(p * p + q * q)), [(0.0, (0.03, 0.03, 0.11)), (1.0, (0.04, 0.055, 0.15))])
    glow = np.zeros_like(p)
    for k, (mid, r0, wob, tall, lum, seed) in enumerate([((0.0, 0.0), 1.62, 0.3, 0.95, 0.75, 5), (AHEAD * 0.25, 1.22, 0.3, 0.8, 1.0, 9),
                                                         (-AHEAD * 0.2, 0.74, 0.26, 0.5, 0.6, 13)]):
        x, y = p - mid[0], q - mid[1]
        r = np.sqrt(x * x + y * y)
        a = np.arctan2(y, x)
        ring = np.stack([np.cos(a), np.sin(a), np.full_like(r, k * 3.0)], -1)
        # the hem meanders round the dome; the veil's strength comes and goes along it
        hem = r0 + wob * (fbm(ring, 1.3, seed, 3) - 0.5) * 2.0
        along = smooth(0.34, 0.6, fbm(ring, 0.8, seed + 50, 2))
        up = (hem - r) / tall
        veil = np.where(up > 0, np.exp(-2.6 * up) * (1 - smooth(0.7, 1.3, up)), np.exp(-(up * tall / 0.07) ** 2))
        # rays: broad folds along the ribbon, steady up its height
        rays = 0.4 + 0.6 * smooth(0.3, 0.7, fbm(ring * np.array([2.2, 2.2, 1.0], np.float32), 2.0, seed + 80, 2))
        v = veil * along * rays * lum
        tint = ramp(np.clip(up, 0, 1), [(0.0, (0.55, 0.95, 0.78)), (0.2, (0.2, 0.7, 0.72)), (0.5, (0.24, 0.34, 0.8)), (1.0, (0.44, 0.2, 0.66))])
        col = col + v[..., None] * tint
        glow = np.maximum(glow, v)
    # broad strokes along the veils, then long ones up their rays: radial on the canvas
    return np.clip(col, 0, 1), [az + np.pi / 2, np.where(glow > 0.04, az, np.nan)]


def maelstrom(p, q, d):
    """C: the false sky turns: one great whorl of cold light about a dark eye ahead, lesser eddies off it; no star."""
    col = np.zeros(p.shape + (3,), np.float32) + np.array([0.03, 0.032, 0.11], np.float32)
    ang = np.full(p.shape, np.nan, np.float32)
    best = np.zeros(p.shape, np.float32)
    turb = (np.stack([fbm(d, 1.6, 71 + k, 3) for k in range(2)], -1) - 0.5) * 0.5
    side = np.array([AHEAD[1], -AHEAD[0]])
    for (cx, cy), size, lum, spin, seed in [(AHEAD * 1.08 + side * 0.15, 0.8, 1.0, 1.0, 3), (-AHEAD * 1.25 + side * 0.5, 0.5, 0.6, -1.0, 7),
                                            (side * 1.6 - AHEAD * 0.1, 0.4, 0.5, 1.0, 9), (-side * 1.45 + AHEAD * 0.35, 0.34, 0.45, -1.0, 15)]:
        x = (p - cx + turb[..., 0] * size) / size
        y = (q - cy + turb[..., 1] * size) / size
        rr = np.sqrt(x * x + y * y) + 1e-6
        th = np.arctan2(y, x)
        # two arms winding out (a log spiral), broken along their length
        phase = spin * th * 2.0 - 5.2 * np.log(rr + 0.12)
        arm = 0.5 + 0.5 * np.cos(phase)
        arm = arm ** 1.6 * (0.5 + 0.5 * fbm(d, 2.4, seed + 30, 3))
        env = smooth(0.1, 0.3, rr) * np.exp(-(rr / 1.9) ** 2)
        rim = np.exp(-((rr - 0.3) / 0.11) ** 2)
        v = lum * np.clip(env * arm * 1.15 + 0.85 * rim * (0.6 + 0.4 * arm), 0, 1)
        tint = ramp(np.clip(rr / 1.5, 0, 1), [(0.0, (0.82, 0.95, 0.9)), (0.2, (0.36, 0.74, 0.8)), (0.38, (0.3, 0.36, 0.76)), (0.62, (0.5, 0.2, 0.62)), (1.0, (0.5, 0.1, 0.4))])
        col = col + v[..., None] * tint
        # the eye: dark, a little violet
        eye = (1 - smooth(0.12, 0.3, rr))[..., None]
        col = col * (1 - 0.92 * eye) + eye * np.array([0.02, 0.012, 0.05], np.float32)
        # strokes along the arms: across the phase's gradient
        gy, gx = np.gradient(phase.astype(np.float32))
        wrap = np.abs(gx) + np.abs(gy) > 1.0
        a = np.arctan2(gy, gx) + np.pi / 2
        w = lum * np.exp(-(rr / 1.5) ** 2)
        take = (w > best) & ~wrap
        ang = np.where(take, a, ang)
        best = np.maximum(best, w)
    return np.clip(col, 0, 1), ang


# a layer of strokes: half its width at the top of the dome (canvas px), the detail it wants, length by width, opacity
LAYERS = {"a": [(22.0, 0.0, 3.4, 1.0), (10.0, 0.3, 3.2, 0.9)], "c": [(17.0, 0.0, 3.6, 1.0), (9.0, 0.28, 3.2, 0.9)], "b": [(17.0, 0.0, 3.6, 1.0), (7.0, 0.2, 7.0, 0.55)]}
SKIES = {"a": nebula, "b": aurora, "c": maelstrom}


def paint(key):
    n = N // SRC
    p, q, d = dome(n)
    src, ang = SKIES[key](p, q, d)
    src = cv2.GaussianBlur(src, (0, 0), 1.2)
    # the game's grade raises chroma in the dark: laid in under it
    src = (src @ op.LUMA)[..., None] * (1 - CHROMA) + src * CHROMA
    rng = np.random.default_rng(2237 + ord(key))
    bank = op.BrushBank(seed=7)
    loose = op.angle_noise(n, n, rng, 0.4, 1.2, 4)
    angs = ang if isinstance(ang, list) else [ang, ang]
    fields = [loose if a is None else np.where(np.isnan(a), loose, a).astype(np.float32) for a in angs]
    lin = op.Linen(N, N)
    lin.height[:] = 0.0
    frame = op.Frame(lin, bank, base=cv2.resize(src, (N, N), interpolation=cv2.INTER_CUBIC))
    r = np.sqrt(p * p + q * q)
    grow = 1.0 + r * r / 4.0
    blur = cv2.GaussianBlur(src, (0, 0), 10.0)
    detail = np.abs(src - blur).sum(-1)
    detail = cv2.GaussianBlur(detail / (np.percentile(detail, 96) + 1e-6), (0, 0), 3.0)
    # the dome's scale grows outward: strokes of one width in the sky, in rings by the canvas's stretch
    rings = [(1.0, 1.25), (1.25, 1.6), (1.6, 2.05), (2.05, 9.0)]
    for field, (radius, thresh, aspect, opacity) in zip(fields, LAYERS[key]):
        for lo, hi in rings:
            mask = ((grow >= lo) & (grow < hi)).astype(np.float32)
            s = op.seed_strokes(src, SRC, radius * 0.5 * (lo + min(hi, 2.45)), rng, mask=mask, detail=detail if thresh else None, thresh=thresh,
                                angle_field=field, aspect=aspect, spacing=0.5, coh_min=0.2 if ang is None else 0.95, bank=bank)
            c1 = op.broken(op.sample(src, SRC, s["x"], s["y"]), s["jit"], 0.55, tints=0)
            c2 = op.broken(op.sample(src, SRC, s["x"] + s["len"] * 0.4 * np.cos(s["ang"]), s["y"] + s["len"] * 0.4 * np.sin(s["ang"])), s["jit"], 0.55, tints=0)
            frame.paint(s["x"], s["y"], s["ang"], s["len"], s["wid"], s["var"], c1, c2, op=opacity, hs=0.8)
            print("SKY %s radius=%.0f ring=%.2f strokes=%d" % (key, radius, lo, len(s["x"])), flush=True)
    # wet into wet: the strokes' edges give a little
    img = cv2.GaussianBlur(frame.finish(relief=0.35, gloss=0.0, vignette=0.0), (0, 0), 0.7)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "sky-%s.jpg" % key)
    cv2.imwrite(path, img[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 93])
    with open(path + ".import", "w") as f:
        f.write('[remap]\n\nimporter="keep"\n')
    print("SKY %s %s reach=%.4f" % (key, os.path.realpath(path), REACH), flush=True)


if __name__ == "__main__":
    for k in sys.argv[1:] or sorted(SKIES):
        paint(k)
