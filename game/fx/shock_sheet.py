#!/usr/bin/env python3
"""shock_sheet.py BEFORE AFTER OUT.jpg: a sheet from shock_stills' shots (Shock4 on) of two builds, a pair of rows a
mechanic (before over after), its anticipation, impact and aftermath across."""
import sys
from PIL import Image, ImageDraw

ROWS = [("slide", (14, 40, 84)), ("refused", (18, 22, 30)), ("bowl", (50, 90, 112)), ("twist", (52, 160, 200)), ("blink", (46, 53, 62))]
W, H = 640, 360
dirs, out = sys.argv[1:3], sys.argv[3]
sheet = Image.new("RGB", (3 * W, 2 * len(ROWS) * H))
draw = ImageDraw.Draw(sheet)
for r, (name, ticks) in enumerate(ROWS):
    for m, src in enumerate(dirs):
        for c, t in enumerate(ticks):
            im = Image.open(f"{src}/{name}-on-{t:03d}.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
            at = (c * W, (2 * r + m) * H)
            sheet.paste(im, at)
            draw.text((at[0] + W - 150, at[1] + 8), f"{name} {'after' if m else 'before'} t{t}", fill=(230, 230, 230))
sheet.save(out, quality=88)
