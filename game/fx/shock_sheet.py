#!/usr/bin/env python3
"""shock_sheet.py DIR OUT.jpg: the T2314 sheet from shock_stills' shots in DIR, a pair of rows a mechanic (before over
after), its anticipation, impact and aftermath across."""
import sys
from PIL import Image, ImageDraw

ROWS = [("blink", (46, 53, 62)), ("twist", (49, 52, 160)), ("slide", (14, 40, 84)), ("refused", (18, 22, 25)), ("bowl", (70, 70, 112))]
W, H = 640, 360
src, out = sys.argv[1], sys.argv[2]
sheet = Image.new("RGB", (3 * W, 2 * len(ROWS) * H))
draw = ImageDraw.Draw(sheet)
for r, (name, ticks) in enumerate(ROWS):
    for m, mode in enumerate(("off", "on")):
        for c, t in enumerate(ticks):
            im = Image.open(f"{src}/{name}-{mode}-{t:03d}.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
            at = (c * W, (2 * r + m) * H)
            sheet.paste(im, at)
            draw.text((at[0] + W - 150, at[1] + 8), f"{name} {'after' if m else 'before'} t{t}", fill=(230, 230, 230))
sheet.save(out, quality=88)
