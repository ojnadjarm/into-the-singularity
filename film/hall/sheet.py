"""sheet.py WORK OUT: the designs' sheet (target, then A, B, C: plain, painted, close-up) and each design alone at
1920 wide, from WORK/<a|b|c>/{ref,oil-tight}/f_0084.*; the plain picture is a head-lit clay of the reference passes."""
import importlib
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
from atelier import refio  # noqa: E402

TARGET = os.path.expanduser("~/agent-work/evidence/T2010/target-B2.png")
NOW = os.path.expanduser("~/agent-work/motion/T2044/still84/f_0084.png")  # the present hall, painted
CLOSE = (40, 400, 640, 360)  # the close-up: x, y, w, h in the 1920 frame
INK, PAPER = (236, 228, 208), (20, 21, 26)
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"


def clay(prefix):
    """A head-lit clay picture (H, W, 3) uint8 from a reference frame's normal, depth and albedo."""
    N, D, A = (refio.read_exr("%s.%s.exr" % (prefix, k)) for k in ("normal", "depth", "albedo"))
    n = np.stack([N[k] for k in "XYZ"], -1)
    with open(prefix + ".json") as fh:
        R = np.array(json.load(fh)["camera"]["R"])
    L = R @ np.array([-0.45, 0.55, 0.7])
    sh = np.clip(n @ (L / np.linalg.norm(L)), 0, 1) * 0.8 + 0.2 + 0.15 * n[..., 2]
    lum = np.clip(np.stack([A[k] for k in "RGB"], -1).mean(-1) / 0.13, 0.05, 1.6) ** 0.5
    fog = np.exp(-np.clip(D["V"], 0, 80) / 60.0)
    g = (np.clip(sh * lum * fog + (1 - fog) * 0.75, 0, 1.3) / 1.3) ** 0.8
    return (255 * np.repeat(g[..., None], 3, -1)).astype(np.uint8)


def fit(img, w):
    return cv2.resize(img, (w, round(w * img.shape[0] / img.shape[1])), interpolation=cv2.INTER_AREA if w < img.shape[1] else cv2.INTER_CUBIC)


def text(img, xy, s, size, fill=INK):
    im = Image.fromarray(img)
    ImageDraw.Draw(im).text(xy, s, font=ImageFont.truetype(FONT, size), fill=fill)
    img[:] = np.asarray(im)


def read(p):
    img = cv2.imread(p)
    if img is None:
        sys.exit("sheet: cannot read %s" % p)
    return img[..., ::-1]


def main(work, out):
    os.makedirs(out, exist_ok=True)
    x, y, w, h = CLOSE
    pics = {}
    for d in "abc":
        painted = read(os.path.join(work, d, "oil-tight", "f_0084.png"))
        pics[d] = (clay(os.path.join(work, d, "ref", "f_0084")), painted, painted[y:y + h, x:x + w], importlib.import_module(d).NAME)
    m, lw, cw = 40, 560, 1026
    ch = round(cw * 9 / 16)
    sheet = np.full((m + 100 + 3 * (ch + 16) + m, 5 * m + lw + 3 * cw, 3), PAPER, np.uint8)
    for i, (label, p) in enumerate((("the target", TARGET), ("the hall now, frame 84", NOW))):
        t = fit(read(p), lw)
        y0 = m + 100 + i * (t.shape[0] + 70)
        sheet[y0:y0 + t.shape[0], m:m + lw] = t
        text(sheet, (m, y0 - 38), label, 26)
    text(sheet, (m, m), "The Well: the hall", 40)
    text(sheet, (m, sheet.shape[0] - 3 * m - 60), "rows: plain (clay),\npainted (oil-tight),\nclose-up of the painted", 24, (150, 146, 136))
    for i, d in enumerate("abc"):
        plain, painted, close, name = pics[d]
        x0 = 2 * m + lw + i * (cw + m)
        text(sheet, (x0, m - 14), d.upper(), 84)
        text(sheet, (x0 + 90, m + 22), name, 44)
        for j, p in enumerate((plain, painted, close)):
            y0 = m + 100 + j * (ch + 16)
            sheet[y0:y0 + ch, x0:x0 + cw] = fit(p, cw)
        single = np.full((90 + 1080 + 540, 1920, 3), PAPER, np.uint8)
        text(single, (24, 0), d.upper(), 72)
        text(single, (110, 22), name, 40)
        single[90:1170] = painted
        single[1170:, :960] = fit(plain, 960)
        single[1170:, 960:] = fit(close, 960)
        cv2.imwrite(os.path.join(out, d.upper() + ".jpg"), single[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 92])
    cv2.imwrite(os.path.join(out, "hall-designs.jpg"), sheet[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])


if __name__ == "__main__":
    main(os.path.expanduser(sys.argv[1]), os.path.expanduser(sys.argv[2]))
