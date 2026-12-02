#!/usr/bin/env bash
# sky_sheet.sh OUT.jpg [DIR]: the painted skies (FOURD_SKY a, b, c) at the hall, the slide, the raft and straight up
# (tools/art_cams), a labelled sheet; the stills kept in DIR
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=${2:-$(mktemp -d)}
for k in ${SKIES:-a b c}; do
	FOURD_SKY=$k "$game/tools/void_stills.sh" "$tmp/$k" "$game"/tools/art_cams/vista-{hall,slide,raft}.json "$game/tools/art_cams/sky-up.json"
done
python3 - "$tmp" "$(realpath -m "$1")" <<'PY'
import os, sys
from PIL import Image, ImageDraw, ImageFont
tmp, out = sys.argv[1:]
cols = [("a", "A  Nebula laid wet"), ("b", "B  Aurora veils hung"), ("c", "C  The turning eye")]
rows = [("vista-hall", "hall"), ("vista-slide", "slide"), ("vista-raft", "raft"), ("sky-up", "straight up")]
W, H, CAP = 1280, 720, 48
font = ImageFont.load_default(size=30)
sheet = Image.new("RGB", (len(cols) * W, len(rows) * (H + CAP)), (12, 13, 16))
d = ImageDraw.Draw(sheet)
for i, (k, label) in enumerate(cols):
    for j, (f, r) in enumerate(rows):
        path = "%s/%s/%s.png" % (tmp, k, f)
        if os.path.exists(path):
            sheet.paste(Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS), (i * W, j * (H + CAP)))
        d.text((i * W + 14, j * (H + CAP) + H + 8), "%s   %s" % (label, r), fill=(220, 214, 200), font=font)
sheet.save(out, quality=90)
PY
