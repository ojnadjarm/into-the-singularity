"""The wide frame's sheet (T2062, T2063): the target and T2062's frame small, the frame, the plain render beside the
painted one, close-ups of it.
sheet_wide.py PAINTED.png PLAIN.png OUT_DIR -> OUT_DIR/hall-wide.jpg, hall-wide-sheet.jpg"""
import os
import sys

import cv2
import numpy as np

from sheet import INK, PAPER, fit, read, text

SMALL = (("the target (measured against, never copied)", "~/agent-work/evidence/T2015/target-B2.png"), ("T2062's frame", "~/drop/T2062/hall-wide.jpg"))
CLOSE = (("close-up: the bearer at the foot of the light, the great trunk in pieces, the shadow of a flight that is not there", (620, 300, 800, 450)),
         ("close-up: the flight he climbed, in spans", (560, 600, 800, 450)))  # x, y, w, h


def main(painted, plain, out):
    os.makedirs(out, exist_ok=True)
    mine = read(painted)
    cv2.imwrite(os.path.join(out, "hall-wide.jpg"), mine[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 95])
    m = 40
    w = (1920 - m) // 2
    pair = lambda a: tuple((label, fit(img, w)) for label, img in a)  # noqa: E731
    rows = (pair((label, read(os.path.expanduser(f))[..., :3]) for label, f in SMALL), (("the hall seen whole (T2063)", mine),),
            pair((("the plain render", read(plain)[..., :3]), ("the painted frame", mine)))) + tuple(
        ((label, cv2.resize(mine[y:y + ch, x:x + cw], (1920, 1080), interpolation=cv2.INTER_CUBIC)),) for label, (x, y, cw, ch) in CLOSE)
    sheet = np.full((m + sum(64 + r[0][1].shape[0] for r in rows) + m, 1920 + 2 * m, 3), PAPER, np.uint8)
    y = m
    for row in rows:
        for i, (label, img) in enumerate(row):
            x = m + i * (w + m)
            text(sheet, (x, y), label, 26, INK)
            sheet[y + 44:y + 44 + img.shape[0], x:x + img.shape[1]] = img
        y += 64 + row[0][1].shape[0]
    cv2.imwrite(os.path.join(out, "hall-wide-sheet.jpg"), sheet[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])


if __name__ == "__main__":
    main(*(os.path.expanduser(a) for a in sys.argv[1:4]))
