#!/usr/bin/env python3
"""T2272's sheet: every room's still before beside after, his lamp off, then LIT rooms with it on (not the hall's:
the bench draws it painted).
Usage: polish_sheet.py BEFORE_DIR AFTER_DIR OUT.jpg (stills <room>-hooded.png, <room>-lit.png: tools/polish_shoot.sh)"""
import glob
import os
import sys

from PIL import Image, ImageDraw, ImageFont

LIT = ("bar", "raft", "unfold")
W, H, CAP = 960, 540, 44

before, after, out = sys.argv[1:]
rows = [(os.path.basename(f)[:-len("-hooded.png")], "hooded") for f in sorted(glob.glob(os.path.join(after, "*-hooded.png")))]
rows = [r for r in rows if r[0] != "hall"] + [(r, "lit") for r in LIT]
font = ImageFont.load_default(size=26)
sheet = Image.new("RGB", (2 * W, len(rows) * (H + CAP)), (12, 13, 16))
d = ImageDraw.Draw(sheet)
for i, (room, lamp) in enumerate(rows):
    y = i * (H + CAP)
    for x, src, name in ((0, before, "before"), (W, after, "after")):
        sheet.paste(Image.open(os.path.join(src, "%s-%s.png" % (room, lamp))).convert("RGB").resize((W, H), Image.LANCZOS), (x, y))
        d.text((x + 12, y + H + 8), "%s   lamp %s   %s" % (room, "on" if lamp == "lit" else "off", name), fill=(220, 214, 200), font=font)
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
sheet.save(out, quality=86)
