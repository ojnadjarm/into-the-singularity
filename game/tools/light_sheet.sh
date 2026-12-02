#!/usr/bin/env bash
# light_sheet.sh OUT.jpg [DIR]: T2254's sheet at 1920x1080 on the GPU: the concept target on top, the raft as T2248 left it
# (BEFORE: its sheet, default ~/drop/T2248/compare.jpg) beside the raft now (tools/art_cams/look-raft-1, 2, 4), then every
# other room from its camera file, all rendered; a LIGHT line a still (p50_ms at rest); the stills kept in DIR
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
dir=${2:-$(mktemp -d)}
mkdir -p "$dir"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-light-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
export DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")
shoot() {
	log=$(FOURD_LOOK=render SMOKE_ROOM=$1 ART_CAM="$game/tools/art_cams/$2.json" ART_OUT="$dir/$2.png" timeout 120 godot --path "$game" \
		--display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/art_sheet.tscn 2>&1)
	grep -E "SCRIPT ERROR|Parse Error" <<< "$log" | head -4
	echo "LIGHT $2 p50_ms=$(grep -o "^ART done .*" <<< "$log" | grep -o "p50_ms=[0-9.]*" | cut -d= -f2)"
}
rooms=$(ART_LIST=1 timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy res://tools/art_sheet.tscn 2>&1 | grep -o "^ART rooms=.*" | cut -d= -f2 | tr , ' ')
rooms=${rooms//raft/}
for n in 1 2 4; do shoot raft look-raft-$n; done
for id in $rooms; do shoot "$id" "$id"; done
PYTHONDONTWRITEBYTECODE=1 python3 - "$dir" "$out" "${BEFORE:-$HOME/drop/T2248/compare.jpg}" $rooms <<'PY'
import os, sys
from PIL import Image, ImageDraw, ImageFont
d, out, before = sys.argv[1:4]
rooms = [r for r in sys.argv[4:] if os.path.isfile(os.path.join(d, r + ".png"))]
W, H, CAP = 1280, 720, 48
font = ImageFont.load_default(size=28)
ink = (200, 196, 186)
tgt = Image.open(os.path.expanduser("~/agent-work/evidence/T2015/target-B2.png")).convert("RGB")
TH = 2 * W * tgt.height // tgt.width
n = (len(rooms) + 1) // 2
sheet = Image.new("RGB", (2 * W, TH + CAP + 3 * H + CAP + n * (H + CAP)), (10, 11, 14))
dr = ImageDraw.Draw(sheet)
sheet.paste(tgt.resize((2 * W, TH), Image.LANCZOS), (0, 0))
dr.text((14, TH + 8), "the concept target (T2015 B2)", fill=ink, font=font)
y = TH + CAP
old = Image.open(before).convert("RGB") if os.path.isfile(before) else None
for i, k in enumerate((1, 2, 4)):
    if old:
        # T2248's sheet: the rendered look's column, a row a camera
        sheet.paste(old.crop((W, TH + CAP + (k - 1) * H, 2 * W, TH + CAP + k * H)), (0, y + i * H))
    sheet.paste(Image.open(os.path.join(d, "look-raft-%d.png" % k)).convert("RGB").resize((W, H), Image.LANCZOS), (W, y + i * H))
y += 3 * H
dr.text((14, y + 8), "the raft, T2248", fill=ink, font=font)
dr.text((W + 14, y + 8), "the raft now", fill=ink, font=font)
y += CAP
for i, r in enumerate(rooms):
    x, yy = (i % 2) * W, y + (i // 2) * (H + CAP)
    sheet.paste(Image.open(os.path.join(d, r + ".png")).convert("RGB").resize((W, H), Image.LANCZOS), (x, yy))
    dr.text((x + 14, yy + H + 8), r, fill=ink, font=font)
os.makedirs(os.path.dirname(out), exist_ok=True)
sheet.save(out, quality=88)
PY
echo "LIGHT sheet=$out"
