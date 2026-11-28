"""The frame's sheet (T2059): the three earlier frames small, the frame, close-ups of it.
sheet84.py PAINTED.png OUT_DIR -> OUT_DIR/hall.jpg, hall-sheet.jpg"""
import os
import sys

import cv2
import numpy as np

from sheet import INK, PAPER, fit, read, text

EARLIER = (("T2055's frame", "~/drop/T2055/hall-A.jpg"), ("T2056's frame", "~/drop/T2056/hall.jpg"), ("T2058's frame", "~/drop/T2058/hall.jpg"))
CLOSE = (("where the trunk leaves the cut: rounded, pinched ends, and the dust standing in the missing parts", (540, 120, 720, 405)),
         ("the trunk's shadow on the left wall stays whole across the gaps; the bearer below it, lit at the edge", (0, 200, 1100, 619)))  # x, y, w, h


def main(painted, out):
    os.makedirs(out, exist_ok=True)
    mine = read(painted)
    cv2.imwrite(os.path.join(out, "hall.jpg"), mine[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 95])
    m = 40
    w = (1920 - 2 * m) // 3
    rows = (tuple((label, fit(read(os.path.expanduser(f)), w)) for label, f in EARLIER), (("frame 84 now (T2059)", mine),)) + tuple(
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
