"""The wide frame's sheet (T2062): the target and T2059's frame small, the frame, close-ups of it.
sheet_wide.py PAINTED.png OUT_DIR -> OUT_DIR/hall-wide.jpg, hall-wide-sheet.jpg"""
import os
import sys

import cv2
import numpy as np

from sheet import INK, PAPER, fit, read, text

SMALL = (("the target (measured against, never copied)", "~/agent-work/evidence/T2015/target-B2.png"), ("T2059's frame", "~/drop/T2059/hall.jpg"))
CLOSE = (("the bearer at the foot of the light, the great trunk in pieces beside him", (560, 330, 800, 450)),
         ("the flight he climbed, a span of it afloat", (480, 600, 800, 450)))  # x, y, w, h


def main(painted, out):
    os.makedirs(out, exist_ok=True)
    mine = read(painted)
    cv2.imwrite(os.path.join(out, "hall-wide.jpg"), mine[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 95])
    m = 40
    w = (1920 - m) // 2
    rows = (tuple((label, fit(read(os.path.expanduser(f))[..., :3], w)) for label, f in SMALL), (("the hall seen whole (T2062)", mine),)) + tuple(
        (("close-up: " + label, cv2.resize(mine[y:y + ch, x:x + cw], (1920, 1080), interpolation=cv2.INTER_CUBIC)),) for label, (x, y, cw, ch) in CLOSE)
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
    main(os.path.expanduser(sys.argv[1]), os.path.expanduser(sys.argv[2]))
