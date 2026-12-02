#!/usr/bin/env bash
# sky_sheet.sh OUT.jpg [DIR]: the painted skies (FOURD_SKY a, d) at the hall, the slide, the raft, straight up and
# straight down (tools/art_cams), a labelled sheet under REF (a picture for the mood, if given); the stills kept in DIR
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=${2:-$(mktemp -d)}
for k in ${SKIES:-a d}; do
	FOURD_SKY=$k "$game/tools/void_stills.sh" "$tmp/$k" "$game"/tools/art_cams/vista-{hall,slide,raft}.json "$game"/tools/art_cams/sky-{up,down}.json
done
python3 - "$tmp" "$(realpath -m "$1")" "${REF:-}" <<'PY'
import os, sys
from PIL import Image, ImageDraw, ImageFont
tmp, out, ref = sys.argv[1:]
cols = [("a", "A  The nebula river"), ("d", "D  Blooms on every side")]
rows = [("vista-hall", "hall"), ("vista-slide", "slide"), ("vista-raft", "raft"), ("sky-up", "straight up"), ("sky-down", "straight down")]
W, H, CAP = 1280, 720, 48
font = ImageFont.load_default(size=30)
top = H + CAP if ref else 0
sheet = Image.new("RGB", (len(cols) * W, top + len(rows) * (H + CAP)), (12, 13, 16))
d = ImageDraw.Draw(sheet)
if ref:
    im = Image.open(ref).convert("RGB")
    im = im.resize((im.width * H // im.height, H), Image.LANCZOS)
    sheet.paste(im, ((sheet.width - im.width) // 2, 0))
    d.text(((sheet.width - im.width) // 2, H + 8), "his reference: mood, palette and depth only", fill=(220, 214, 200), font=font)
for i, (k, label) in enumerate(cols):
    for j, (f, r) in enumerate(rows):
        path = "%s/%s/%s.png" % (tmp, k, f)
        if os.path.exists(path):
            sheet.paste(Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS), (i * W, top + j * (H + CAP)))
        d.text((i * W + 14, top + j * (H + CAP) + H + 8), "%s   %s" % (label, r), fill=(220, 214, 200), font=font)
sheet.save(out, quality=90)
PY
