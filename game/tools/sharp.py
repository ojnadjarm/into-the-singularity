#!/usr/bin/env python3
"""Sharpness of a still: the 90th percentile of the Sobel gradient of L* over pixels brighter than L* 10; with REF
also its ratio to REF's; dark: % of pixels under L* 10. Usage: sharp.py IMG [REF] | sharp.py --selftest"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

# the approved T2063 hall still (its ~/drop copy is gone)
APPROVED = os.path.expanduser(os.environ.get("FOURD_APPROVED", "~/agent-work/motion/T2063/sheet/hall-wide.jpg"))


def lightness(im):
    """CIE L* (0..100) of a PIL image."""
    c = np.asarray(im.convert("RGB"), np.float64) / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    y = c @ np.array([0.2126, 0.7152, 0.0722])
    return np.where(y > (6 / 29) ** 3, 116 * np.cbrt(y) - 16, y * (29 / 3) ** 3)


def sharpness(im):
    """p90 of the Sobel gradient magnitude of L* where L* > 10, the difference taken at the pixel pitch."""
    l = lightness(im)
    # Sobel's [1 2 1] across, a one-pixel difference along: the 3x3 one is blind at Nyquist
    dx = l[:, 1:] - l[:, :-1]
    dy = l[1:] - l[:-1]
    gx = (dx[:-2] + 2 * dx[1:-1] + dx[2:])[:, :-1]
    gy = (dy[:, :-2] + 2 * dy[:, 1:-1] + dy[:, 2:])[:-1]
    g = np.hypot(gx, gy)[l[1:-1, 1:-1] > 10]
    return float(np.percentile(g, 90)) if g.size else 0.0


def dark(im):
    """Percent of pixels under L* 10."""
    return float(100 * (lightness(im) < 10).mean())


def selftest():
    im = Image.open(APPROVED).convert("RGB")
    s = sharpness(im)
    blur = sharpness(im.filter(ImageFilter.GaussianBlur(2)))
    half = sharpness(im.resize((im.width // 2, im.height // 2), Image.BILINEAR).resize(im.size, Image.BILINEAR))
    ok = s > blur and half < 0.8 * s
    print("SHARP selftest approved=%.2f blur2px=%.2f half=%.2f (%.0f %%) %s" % (s, blur, half, 100 * half / max(s, 1e-9),
                                                                              "ok" if ok else "FAIL"))
    return 0 if ok else 1


def main(argv):
    if argv[:1] == ["--selftest"]:
        return selftest()
    if not 1 <= len(argv) <= 2:
        print(__doc__, file=sys.stderr)
        return 2
    im = Image.open(argv[0]).convert("RGB")
    s = sharpness(im)
    line = "SHARP sharp=%.2f dark=%.1f" % (s, dark(im))
    if len(argv) == 2:
        line += " ratio=%.3f" % (s / sharpness(Image.open(argv[1]).convert("RGB")))
    print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
