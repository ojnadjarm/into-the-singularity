"""The frame's sheet (T2056): the target and T2055's frame small, the frame, close-ups of it.
sheet84.py PAINTED.png OUT_DIR -> OUT_DIR/hall.jpg, hall-sheet.jpg"""
import os
import sys

import cv2
import numpy as np

from sheet import INK, PAPER, fit, read, text

TARGET = os.path.expanduser("~/agent-work/evidence/T2015/target-B2.png")
BEFORE = os.path.expanduser("~/drop/T2055/hall-A.jpg")
CLOSE = (("a root gripping stone", (300, 720, 640, 360)), ("the lit wall", (880, 330, 640, 360)), ("a dark corner", (0, 380, 640, 360)),
         ("a root leaves the cut: its haze and shadow stay", (520, 300, 640, 360)))  # x, y, w, h


def main(painted, out):
    os.makedirs(out, exist_ok=True)
    mine = read(painted)
    cv2.imwrite(os.path.join(out, "hall.jpg"), mine[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 95])
    m, w = 40, 940
    h = round(w * 9 / 16)
    rows = ((("the target", fit(read(TARGET), w)[:h]), ("T2055's frame", fit(read(BEFORE), w))), (("frame 84 now", mine),)) + tuple(
        (("close-up: " + label, cv2.resize(mine[y:y + ch, x:x + cw], (1920, 1080), interpolation=cv2.INTER_CUBIC)),) for label, (x, y, cw, ch) in CLOSE)
    sheet = np.full((m + sum(64 + r[0][1].shape[0] for r in rows) + m, 1920 + 2 * m, 3), PAPER, np.uint8)
    y = m
    for row in rows:
        for i, (label, img) in enumerate(row):
            x = m + i * (w + m)
            text(sheet, (x, y), label, 26, INK)
            sheet[y + 44:y + 44 + img.shape[0], x:x + img.shape[1]] = img
        y += 64 + row[0][1].shape[0]
    cv2.imwrite(os.path.join(out, "hall-sheet.jpg"), sheet[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])


if __name__ == "__main__":
    main(os.path.expanduser(sys.argv[1]), os.path.expanduser(sys.argv[2]))
