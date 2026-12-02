#!/usr/bin/env bash
# holes_sheet.sh OUT.jpg [BEFORE.png] [DIR]: T2246's sheet: the three black holes close (tools/art_cams/hole-<k>),
# the hall, the slide and the raft under them, and up the hall's shaft (beside BEFORE.png, the lit haze that stood
# there, if given); the stills kept in DIR
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=${3:-$(mktemp -d)}
"$game/tools/void_stills.sh" "$tmp" "$game"/tools/art_cams/hole-{a,b,c}.json "$game"/tools/art_cams/vista-{hall,slide,raft}.json "$game/tools/art_cams/sky-shaft.json"
python3 - "$tmp" "$(realpath -m "$1")" "${2:-}" <<'PY'
import sys
from PIL import Image, ImageDraw, ImageFont
tmp, out, before = sys.argv[1:]
rows = [[("hole-a", "A  the halo, the great one"), ("hole-b", "B  the maelstrom"), ("hole-c", "C  the gyre")],
        [("vista-hall", "hall"), ("vista-slide", "slide"), ("vista-raft", "raft")],
        [(before, "up the hall's shaft, before: its lit haze"), ("sky-shaft", "after: the sky clear")]]
W, H, CAP = 1280, 720, 48
font = ImageFont.load_default(size=30)
sheet = Image.new("RGB", (3 * W, len(rows) * (H + CAP)), (12, 13, 16))
d = ImageDraw.Draw(sheet)
for j, row in enumerate(rows):
    for i, (f, label) in enumerate(row):
        if not f:
            continue
        path = f if f.endswith(".png") else "%s/%s.png" % (tmp, f)
        sheet.paste(Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS), (i * W, j * (H + CAP)))
        d.text((i * W + 14, j * (H + CAP) + H + 8), label, fill=(220, 214, 200), font=font)
sheet.save(out, quality=90)
PY
