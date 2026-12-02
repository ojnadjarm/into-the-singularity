#!/usr/bin/env bash
# cosmos_sheet.sh OUT.jpg BEFORE_DIR [DIR]: T2241's sheet under REF (a picture for the mood, if given): the hall, the
# slide, the raft, straight up and straight down (tools/art_cams) beside BEFORE_DIR's stills of them, the great black
# hole close, then the three designs (FOURD_HOLE a, b, c) close; the stills kept in DIR; BEFORE, AFTER: the columns'
# labels
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=${3:-$(mktemp -d)}
"$game/tools/void_stills.sh" "$tmp/after" "$game"/tools/art_cams/vista-{hall,slide,raft}.json "$game"/tools/art_cams/sky-{up,down}.json
for k in a b c; do
	FOURD_HOLE=$k "$game/tools/void_stills.sh" "$tmp/$k" "$game/tools/art_cams/hole-close.json"
done
python3 - "$tmp" "$(realpath "$2")" "$(realpath -m "$1")" "${REF:-}" <<'PY'
import os, sys
from PIL import Image, ImageDraw, ImageFont
tmp, before, out, ref = sys.argv[1:]
rows = [("vista-hall", "hall"), ("vista-slide", "slide"), ("vista-raft", "raft"), ("sky-up", "straight up"), ("sky-down", "straight down")]
holes = [("a", "A  The halo (shipped)"), ("b", "B  The maelstrom (FOURD_HOLE=b)"), ("c", "C  The gyre (FOURD_HOLE=c)")]
W, H, CAP = 1280, 720, 48
font = ImageFont.load_default(size=30)
top = H + CAP if ref else 0
sheet = Image.new("RGB", (2 * W, top + len(rows) * (H + CAP) + 2 * H + CAP + 480 + CAP), (12, 13, 16))
d = ImageDraw.Draw(sheet)
ink = (220, 214, 200)
if ref:
    im = Image.open(ref).convert("RGB")
    im = im.resize((im.width * H // im.height, H), Image.LANCZOS)
    sheet.paste(im, ((sheet.width - im.width) // 2, 0))
    d.text(((sheet.width - im.width) // 2, H + 8), "his reference: mood, palette and depth only", fill=ink, font=font)
y = top
for f, r in rows:
    for i, (src, label) in enumerate([(before, os.environ.get("BEFORE", "before (T2240)")), (tmp + "/after", os.environ.get("AFTER", "after (T2241)"))]):
        sheet.paste(Image.open("%s/%s.png" % (src, f)).convert("RGB").resize((W, H), Image.LANCZOS), (i * W, y))
        d.text((i * W + 14, y + H + 8), "%s   %s" % (label, r), fill=ink, font=font)
    y += H + CAP
sheet.paste(Image.open(tmp + "/a/hole-close.png").convert("RGB").resize((2 * W, 2 * H), Image.LANCZOS), (0, y))
d.text((14, y + 2 * H + 8), "the great black hole, close (the halo)", fill=ink, font=font)
y += 2 * H + CAP
for i, (k, label) in enumerate(holes):
    w = 2 * W // 3
    sheet.paste(Image.open("%s/%s/hole-close.png" % (tmp, k)).convert("RGB").resize((w, 480), Image.LANCZOS), (i * w, y))
    d.text((i * w + 14, y + 480 + 8), label, fill=ink, font=font)
sheet.save(out, quality=90)
PY
