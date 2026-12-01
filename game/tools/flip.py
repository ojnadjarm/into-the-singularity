"""LDR-FLIP (Andersson et al. 2020, NVlabs/flip's reference maths) between two sRGB pictures: prints the mean.
Usage: flip.py reference.png test.png [--ppd 67.02] [--map out.png]"""
import argparse

import cv2
import numpy as np
from scipy.ndimage import convolve

XYZ = np.array([[10135552 / 24577794, 8788810 / 24577794, 4435075 / 24577794],
                [2613072 / 12288897, 8788810 / 12288897, 887015 / 12288897],
                [1425312 / 73733382, 8788810 / 73733382, 70074185 / 73733382]])
RGB = np.linalg.inv(XYZ)
WHITE = XYZ.sum(1)
QC, QF, PC, PT = 0.7, 0.5, 0.4, 0.95


def lin(srgb):
    return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)


def ycxcz(rgb):
    x, y, z = np.moveaxis(rgb @ XYZ.T / WHITE, -1, 0)
    return np.stack([116 * y - 16, 500 * (x - y), 200 * (y - z)], -1)


def rgb_of(yc):
    y = (yc[..., 0] + 16) / 116
    xyz = np.stack([yc[..., 1] / 500 + y, y, y - yc[..., 2] / 200], -1) * WHITE
    return xyz @ RGB.T


def lab(rgb):
    t = rgb @ XYZ.T / WHITE
    d = 6 / 29
    f = np.where(t > d ** 3, np.cbrt(t), t / (3 * d * d) + 4 / 29)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def hunt(c):
    return np.stack([c[..., 0], 0.01 * c[..., 0] * c[..., 1], 0.01 * c[..., 0] * c[..., 2]], -1)


def hyab(a, b):
    d = a - b
    return np.abs(d[..., 0]) + np.linalg.norm(d[..., 1:], axis=-1)


def csf(ppd):
    """The three contrast sensitivity filters (achromatic, red-green, blue-yellow)."""
    params = ((1, 0.0047, 0, 1e-5), (1, 0.0053, 0, 1e-5), (34.1, 0.04, 13.5, 0.025))
    r = int(np.ceil(3 * np.sqrt(max(max(p[1], p[3]) for p in params) / (2 * np.pi ** 2)) * ppd))
    x, y = np.meshgrid(np.arange(-r, r + 1), np.arange(-r, r + 1))
    z = (x * x + y * y) / ppd ** 2
    out = []
    for a1, b1, a2, b2 in params:
        s = a1 * np.sqrt(np.pi / b1) * np.exp(-np.pi ** 2 * z / b1) + a2 * np.sqrt(np.pi / b2) * np.exp(-np.pi ** 2 * z / b2)
        out.append(s / s.sum())
    return out


def features(y, ppd, kind):
    sd = 0.5 * 0.082 * ppd
    r = int(np.ceil(3 * sd))
    x, yy = np.meshgrid(np.arange(-r, r + 1), np.arange(-r, r + 1))
    g = np.exp(-(x * x + yy * yy) / (2 * sd * sd))
    gx = -x * g if kind == "edge" else (x * x / (sd * sd) - 1) * g
    gx = np.where(gx < 0, gx / -gx[gx < 0].sum(), gx / gx[gx > 0].sum())
    return np.hypot(convolve(y, gx, mode="nearest"), convolve(y, gx.T, mode="nearest"))


def flip(ref, test, ppd=0.7 * 3840 / 0.7 * np.pi / 180):
    """Per-pixel FLIP error in [0, 1] of two sRGB pictures (H, W, 3) in [0, 1]."""
    yr, yt = ycxcz(lin(ref)), ycxcz(lin(test))
    s = csf(ppd)
    filt = lambda yc: np.clip(rgb_of(np.stack([convolve(yc[..., i], s[i], mode="nearest") for i in range(3)], -1)), 0, 1)  # noqa: E731
    de = hyab(hunt(lab(filt(yr))), hunt(lab(filt(yt)))) ** QC
    cmax = hyab(hunt(lab(np.array([0.0, 1.0, 0.0]))), hunt(lab(np.array([0.0, 0.0, 1.0])))) ** QC
    pc = PC * cmax
    dc = np.where(de < pc, PT / pc * de, PT + (de - pc) / (cmax - pc) * (1 - PT))
    fr, ft = (yr[..., 0] + 16) / 116, (yt[..., 0] + 16) / 116
    df = np.maximum(np.abs(features(fr, ppd, "edge") - features(ft, ppd, "edge")), np.abs(features(fr, ppd, "point") - features(ft, ppd, "point")))
    return dc ** (1 - (df / np.sqrt(2)) ** QF)


def read(path):
    return cv2.imread(path, cv2.IMREAD_COLOR)[..., ::-1].astype(np.float64) / 255.0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("reference")
    ap.add_argument("test")
    ap.add_argument("--ppd", type=float, default=0.7 * 3840 / 0.7 * np.pi / 180)
    ap.add_argument("--map")
    a = ap.parse_args()
    e = flip(read(a.reference), read(a.test), a.ppd)
    if a.map:
        cv2.imwrite(a.map, (np.clip(e, 0, 1) * 255).astype(np.uint8))
    print("FLIP mean=%.6f max=%.4f" % (e.mean(), e.max()))


if __name__ == "__main__":
    main()
