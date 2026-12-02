#!/usr/bin/env bash
# vista_sheet.sh OUT.jpg: the far view's directions (Vista4: shipped, a, b, c) from tools/art_cams/vista-*.json, a
# labelled sheet
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for d in shipped a b c; do
	FOURD_VISTA=$d "$game/tools/void_stills.sh" "$tmp/$d" "$game"/tools/art_cams/vista-{hall,slide,raft}.json
done
python3 - "$tmp" "$(realpath -m "$1")" <<'PY'
import sys
from PIL import Image, ImageDraw, ImageFont
tmp, out = sys.argv[1:]
cols = [("shipped", "shipped: quiet dark"), ("a", "A  Well mouth above"), ("b", "B  Mist veils below"), ("c", "C  Pillar and stair")]
rows = ["hall", "slide", "raft"]
W, H, CAP = 960, 540, 48
font = ImageFont.load_default(size=30)
sheet = Image.new("RGB", (len(cols) * W, len(rows) * (H + CAP)), (12, 13, 16))
d = ImageDraw.Draw(sheet)
for i, (k, label) in enumerate(cols):
    for j, r in enumerate(rows):
        sheet.paste(Image.open("%s/%s/vista-%s.png" % (tmp, k, r)).convert("RGB").resize((W, H), Image.LANCZOS), (i * W, j * (H + CAP)))
        d.text((i * W + 14, j * (H + CAP) + H + 8), "%s   %s" % (label, r), fill=(220, 214, 200), font=font)
sheet.save(out, quality=90)
PY
