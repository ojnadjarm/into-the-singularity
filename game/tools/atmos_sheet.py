#!/usr/bin/env python3
"""T2281's sheets from stills <room>-hooded.png, <room>-lit.png (tools/polish_shoot.sh; LOOK=oil for the painted ones).
Usage: atmos_sheet.py PAINT_DIR BEFORE_DIR AFTER_DIR ATMOSPHERE.jpg FLAGSHIP.jpg [flagship room ...]
ATMOSPHERE: every room before beside after, his lamp off; FLAGSHIP: each flagship room painted, before, after, his
lamp off then on."""
import glob
import os
import sys

from PIL import Image, ImageDraw, ImageFont

W, H, CAP = 960, 540, 44
paint, before, after, atmosphere, flagship = sys.argv[1:6]
flag = sys.argv[6:] or ["seal", "thicket", "raft"]
font = ImageFont.load_default(size=26)


def sheet(rows, cols, out):
    s = Image.new("RGB", (len(cols) * W, len(rows) * (H + CAP)), (12, 13, 16))
    d = ImageDraw.Draw(s)
    for i, (room, lamp) in enumerate(rows):
        y = i * (H + CAP)
        for j, (src, name) in enumerate(cols):
            s.paste(Image.open(os.path.join(src, "%s-%s.png" % (room, lamp))).convert("RGB").resize((W, H), Image.LANCZOS), (j * W, y))
            d.text((j * W + 12, y + H + 8), "%s   lamp %s   %s" % (room, "on" if lamp == "lit" else "off", name), fill=(220, 214, 200), font=font)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    s.save(out, quality=86)


rooms = [os.path.basename(f)[:-len("-hooded.png")] for f in sorted(glob.glob(os.path.join(after, "*-hooded.png")))]
sheet([(r, "hooded") for r in rooms if r != "hall"], [(before, "before"), (after, "after")], atmosphere)
sheet([(r, l) for r in flag for l in ("hooded", "lit")], [(paint, "painted"), (before, "rendered before"), (after, "after")], flagship)
