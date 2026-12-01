"""The played hall's M1 papers (T2074): the 3 s clip's frames with the cut's w drawn small in a corner, and a sheet
(the approved still, a plain frame, the three 1 s loops' strips with their flicker maps, frames of the clip).
sheet_path.py CLIP_FRAMES_DIR LOOPS_DIR PLAIN.jpg OUT_DIR -> OUT_DIR/frames/f_NNNN.png, OUT_DIR/hall-path-sheet.jpg"""
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "path"))
import rules  # noqa: E402
from sheet import FONT, INK, PAPER, fit, read, text  # noqa: E402

FPS, FRAMES, SHOWN = 24, range(36, 108), (36, 71, 107)
LOOPS = (("join", "1 s loop: the lit edge where the path joins"), ("wall", "1 s loop: a still wall while the cut slides"),
         ("bearer", "1 s loop: the bearer"))
STILL = "~/drop/T2063/hall-wide.jpg"
WARM = (236, 190, 120)


def readout(img, t):
    """w as a number and a mark on a short scale, lower left, in the lamp's colour."""
    s, w = rules.place(t)
    k = img.shape[1] / 1920
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    x, y, L = 64 * k, img.shape[0] - 70 * k, 220 * k
    d.text((x, y - 44 * k), "w  %.2f" % w, font=ImageFont.truetype(FONT, round(26 * k)), fill=WARM)
    d.line([(x, y), (x + L, y)], fill=(120, 110, 96), width=max(round(2 * k), 1))
    m = x + L * w / rules.ROUTE[1][-1]
    d.line([(m, y - 8 * k), (m, y + 8 * k)], fill=WARM, width=max(round(3 * k), 1))
    return np.asarray(im)


def main(clip, loops, plain, out):
    os.makedirs(os.path.join(out, "frames"), exist_ok=True)
    pics = {}
    for f in FRAMES:
        img = readout(read(os.path.join(clip, "f_%04d.png" % f)), f / FPS)
        cv2.imwrite(os.path.join(out, "frames", "f_%04d.png" % f), img[..., ::-1])
        if f in SHOWN:
            pics[f] = img
    m = 40
    w = (1920 - m) // 2
    rows = [[("the approved still (T2063)", fit(read(os.path.expanduser(STILL)), w)), ("the plain render, 2.5 s", fit(read(plain), w))]]
    rows += [[(label + " (first, middle, last, flicker)", fit(read(os.path.join(loops, n, "strip.jpg")), 1920))] for n, label in LOOPS]
    rows += [[("the 3 s clip at %.1f s" % (f / FPS), fit(pics[f], w)) for f in SHOWN[:2]], [("the 3 s clip at %.1f s" % (SHOWN[2] / FPS), fit(pics[SHOWN[2]], w))]]
    sheet = np.full((m + sum(64 + r[0][1].shape[0] for r in rows) + m, 1920 + 2 * m, 3), PAPER, np.uint8)
    y = m
    for row in rows:
        for i, (label, img) in enumerate(row):
            x = m + i * (w + m)
            text(sheet, (x, y), label, 26, INK)
            sheet[y + 44:y + 44 + img.shape[0], x:x + img.shape[1]] = img
        y += 64 + row[0][1].shape[0]
    cv2.imwrite(os.path.join(out, "hall-path-sheet.jpg"), sheet[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])


if __name__ == "__main__":
    main(*(os.path.expanduser(a) for a in sys.argv[1:5]))
