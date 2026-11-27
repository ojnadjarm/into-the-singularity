"""The paint pass and grade on rendered frames, and the flicker measure. Run with ~/.local/opt/inkwash/bin/python.
  post.py paint IN_DIR OUT_DIR [workers]   |   post.py flicker DIR first last   |   post.py pair STILL TARGET OUT"""
import glob
import os
import sys
from multiprocessing import Pool

import cv2
import numpy as np

SECT = 8


def kernels(r):
    """Eight soft sectors of a disc, each a weight map."""
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    rad = np.sqrt(x * x + y * y)
    ang = np.arctan2(y, x)
    g = np.exp(-(rad / (0.55 * r)) ** 2) * (rad <= r)
    out = []
    for k in range(SECT):
        d = np.angle(np.exp(1j * (ang - k * 2 * np.pi / SECT)))
        w = g * np.exp(-(d / 0.5) ** 2)
        w[r, r] = g[r, r] / SECT
        out.append(w / w.sum())
    return out


def kuwahara(img, r=5, q=7.0):
    """Generalised Kuwahara: each pixel takes the calmest sectors' mean, so edges stay and flats turn to dabs."""
    lum = img.mean(2)
    num = np.zeros_like(img)
    den = np.zeros(img.shape[:2], np.float32)
    for k in kernels(r):
        m = cv2.filter2D(img, -1, k, borderType=cv2.BORDER_REFLECT)
        m1 = cv2.filter2D(lum, -1, k, borderType=cv2.BORDER_REFLECT)
        m2 = cv2.filter2D(lum * lum, -1, k, borderType=cv2.BORDER_REFLECT)
        w = 1.0 / (1.0 + (np.sqrt(np.maximum(m2 - m1 * m1, 0)) * 255.0 / 6.0) ** q)
        num += m * w[..., None]
        den += w
    return num / np.maximum(den, 1e-9)[..., None]


def paint(img):
    """Frame in, painted frame out (float BGR 0..1): a pure function of the frame, nothing random."""
    s = img.shape[1] / 1920.0
    a = kuwahara(img, max(int(round(6 * s)), 2))
    a = 0.75 * a + 0.25 * kuwahara(a, max(int(round(3 * s)), 1))
    hi = np.maximum(a - 0.62, 0)
    glow = cv2.GaussianBlur(hi, (0, 0), 22 * s) * 1.5 + cv2.GaussianBlur(hi, (0, 0), 70 * s) * 1.2
    a = 1 - (1 - a) * (1 - np.clip(glow, 0, 1))
    lum = a.mean(2, keepdims=True)
    a = lum + (a - lum) * 1.12
    a = a * a * (3 - 2 * a) * 0.55 + a * 0.45  # a soft S: deep darks, the lights kept
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    v = 1 - 0.42 * np.clip(((x / w - 0.5) ** 2 + (y / h - 0.5) ** 2) * 2.2, 0, 1) ** 1.3
    return np.clip(a * v[..., None], 0, 1)


def one(job):
    src, dst = job
    if not os.path.exists(dst):
        img = cv2.imread(src).astype(np.float32) / 255.0
        cv2.imwrite(dst, (paint(img) * 255 + 0.5).astype(np.uint8))
    return dst


def flicker(d, a, b):
    """Mean absolute frame-to-frame difference over frames a..b, in % of full scale."""
    prev, tot = None, []
    for f in range(a, b + 1):
        img = cv2.imread(os.path.join(d, "f_%04d.png" % f)).astype(np.float32)
        if prev is not None:
            tot.append(np.abs(img - prev).mean() / 255.0 * 100)
        prev = img
    return float(np.mean(tot)), float(np.max(tot))


def pair(still, target, out):
    a, b = cv2.imread(still), cv2.imread(target)
    h = 1080
    a = cv2.resize(a, (int(a.shape[1] * h / a.shape[0]), h), interpolation=cv2.INTER_AREA)
    b = cv2.resize(b, (int(b.shape[1] * h / b.shape[0]), h), interpolation=cv2.INTER_AREA)
    cv2.imwrite(out, np.hstack([a, np.zeros((h, 12, 3), np.uint8), b]), [cv2.IMWRITE_JPEG_QUALITY, 90])


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "paint":
        src, dst = sys.argv[2], sys.argv[3]
        os.makedirs(dst, exist_ok=True)
        jobs = [(p, os.path.join(dst, os.path.basename(p))) for p in sorted(glob.glob(os.path.join(src, "f_*.png")))]
        with Pool(int(sys.argv[4]) if len(sys.argv) > 4 else 6) as pool:
            pool.map(one, jobs)
        print("painted", len(jobs))
    elif cmd == "flicker":
        m, mx = flicker(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))
        print("flicker mean %.4f %% max %.4f %%" % (m, mx))
    elif cmd == "pair":
        pair(*sys.argv[2:5])
