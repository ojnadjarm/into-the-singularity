#!/usr/bin/env python3
"""hue_check.py IMG...: count pixels within 20 degrees of pure green or pure red at HSV saturation over 0.8 and value over
0.25 (the grade's near-black umber is saturated by construction); exit 1 if any."""
import sys

import numpy as np
from PIL import Image

bad = 0
for path in sys.argv[1:]:
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32) / 255.0
    mx, mn = a.max(axis=2), a.min(axis=2)
    c = mx - mn
    s = np.where(mx > 0, c / np.maximum(mx, 1e-6), 0.0)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    cs = np.maximum(c, 1e-6)
    h = np.where(mx == r, ((g - b) / cs) % 6, np.where(mx == g, (b - r) / cs + 2, (r - g) / cs + 4)) * 60.0
    near = lambda at: np.minimum(np.abs(h - at), 360 - np.abs(h - at)) <= 20
    hit = (s > 0.8) & (mx > 0.25) & (near(0) | near(120))
    n = int(hit.sum())
    bad += n
    print(f"HUE {path} red_or_green={n} of {hit.size}")
print(f"HUE total {bad}")
sys.exit(1 if bad else 0)
