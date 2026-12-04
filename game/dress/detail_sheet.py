#!/usr/bin/env python3
"""detail_sheet.py OUT.jpg AFTER_DIR [BEFORE_DIR] [--cols N] [--wide PX]: the stills of AFTER_DIR (dress_stills.sh) on one sheet,
each beside the same name in BEFORE_DIR."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

opt = {a: b for a, b in zip(sys.argv[1:], sys.argv[2:]) if a.startswith("--")}
args = [a for i, a in enumerate(sys.argv[1:]) if not a.startswith("--") and sys.argv[i] not in opt]
cols, wide = int(opt.get("--cols", 2)), int(opt.get("--wide", 640))
out, after = args[0], Path(args[1])
before = Path(args[2]) if len(args) > 2 else None
names = sorted(p.stem for p in after.glob("*.png"))
high = wide * 9 // 16
per = 2 if before else 1
rows = -(-len(names) // cols)
sheet = Image.new("RGB", (cols * per * wide, rows * high), (12, 12, 16))
draw = ImageDraw.Draw(sheet)
for i, name in enumerate(names):
    x, y = (i % cols) * per * wide, (i // cols) * high
    shots = ([("before", before / (name + ".png"))] if before else []) + [("after", after / (name + ".png"))]
    for k, (label, path) in enumerate(shots):
        if path.exists():
            sheet.paste(Image.open(path).convert("RGB").resize((wide, high), Image.LANCZOS), (x + k * wide, y))
        draw.rectangle((x + k * wide, y, x + k * wide + 8 * len(name + label) + 16, y + 16), fill=(0, 0, 0))
        draw.text((x + k * wide + 4, y + 2), "%s %s" % (name, label), fill=(255, 255, 255))
sheet.save(out, quality=88)
print("SHEET %s %dx%d stills=%d" % (out, sheet.width, sheet.height, len(names)))
