"""The frame's sheet (T2055): the target and T2053's painted A small, the frame, two close-ups of it at full size,
and the same view with the cut at other w.
sheet84.py PAINTED.png OUT_DIR -> OUT_DIR/hall-A.jpg, hall-A-sheet.jpg"""
import os
import sys

import cv2
import numpy as np

from sheet import INK, PAPER, TARGET, fit, read, text

BEFORE = os.path.expanduser("~/agent-work/motion/T2053/a/oil-tight/f_0084.png")
WORK, STRIP = os.path.expanduser("~/agent-work/motion/T2055"), (0, 1.6, 3.2, 4.8)
CLOSE = ((470, 500, 940, 529), (860, 40, 940, 529))  # x, y, w, h in the 1920 frame: the bearer and the roots, the lit core


def main(painted, out):
    os.makedirs(out, exist_ok=True)
    mine = read(painted)
    cv2.imwrite(os.path.join(out, "hall-A.jpg"), mine[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 94])
    m, w = 40, 940
    h = round(w * 9 / 16)
    sheet = np.full((m + 5 * 44 + 2 * h + 1080 + 400 + m, 1920 + 2 * m, 3), PAPER, np.uint8)
    y = m
    for row in ((("the target", fit(read(TARGET), w)), ("T2053's painted A", fit(read(BEFORE), w))), (("frame 84 now", mine),),
                tuple(("close-up %d, full size" % (i + 1), mine[cy:cy + ch, cx:cx + cw]) for i, (cx, cy, cw, ch) in enumerate(CLOSE))):
        for i, (label, img) in enumerate(row):
            x = m + i * (w + m)
            text(sheet, (x, y), label, 26, INK)
            sheet[y + 44:y + 44 + img.shape[0], x:x + img.shape[1]] = img
        y += 44 + row[0][1].shape[0] + 20
    for i, w in enumerate(STRIP):  # the same view, the cut further along w: the roots are a 4D body
        img = fit(mine if not w else read(os.path.join(WORK, "w%s/draft/hall-air/f_0084.png" % w)), 450)
        x = m + i * (450 + m)
        text(sheet, (x, y), "the cut at w %s" % w, 26, INK)
        sheet[y + 44:y + 44 + img.shape[0], x:x + 450] = img
    y += 44 + img.shape[0] + 20
    cv2.imwrite(os.path.join(out, "hall-A-sheet.jpg"), sheet[:y + m][..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])


if __name__ == "__main__":
    main(os.path.expanduser(sys.argv[1]), os.path.expanduser(sys.argv[2]))
