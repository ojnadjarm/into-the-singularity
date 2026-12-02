#!/usr/bin/env bash
# look_compare.sh OUT.jpg [DIR]: T2248's sheet: the raft from tools/art_cams/look-raft-1..5.json (5: straight up at the arches against the sky) at 1920x1080 on the
# GPU, today's oil look left, the rendered look (FOURD_LOOK=render) right, the concept target on top; a LOOK line a
# still (p50_ms at rest); the stills kept in DIR; LOOKS="render": only those looks shot again
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
dir=${2:-$(mktemp -d)}
mkdir -p "$dir"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-look-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
export DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")
for look in ${LOOKS:-oil render}; do
	for n in ${CAMS:-1 2 3 4 5}; do
		log=$(FOURD_LOOK=$look SMOKE_ROOM=raft ART_CAM="$game/tools/art_cams/look-raft-$n.json" ART_OUT="$dir/$look-$n.png" timeout 120 godot --path "$game" \
			--display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/art_sheet.tscn 2>&1)
		grep -E "ERROR|SCRIPT|at: " <<< "$log" | head -8
		echo "LOOK $look cam=$n p50_ms=$(grep -o "^ART done .*" <<< "$log" | grep -o "p50_ms=[0-9.]*" | cut -d= -f2)"
	done
done
PYTHONDONTWRITEBYTECODE=1 python3 - "$dir" "$out" <<'PY'
import os, sys
from PIL import Image, ImageDraw, ImageFont
d, out = sys.argv[1:]
W, H, CAP = 1280, 720, 48
font = ImageFont.load_default(size=28)
tgt = Image.open(os.path.expanduser("~/agent-work/evidence/T2015/target-B2.png")).convert("RGB")
TH = 2 * W * tgt.height // tgt.width
sheet = Image.new("RGB", (2 * W, TH + CAP + 5 * H + CAP), (10, 11, 14))
dr = ImageDraw.Draw(sheet)
sheet.paste(tgt.resize((2 * W, TH), Image.LANCZOS), (0, 0))
dr.text((14, TH + 8), "the concept target (T2015 B2)", fill=(200, 196, 186), font=font)
y0 = TH + CAP
for i in range(5):
    for k, look in enumerate(("oil", "render")):
        p = os.path.join(d, "%s-%d.png" % (look, i + 1))
        if os.path.isfile(p):
            sheet.paste(Image.open(p).convert("RGB").resize((W, H), Image.LANCZOS), (k * W, y0 + i * H))
dr.text((14, y0 + 5 * H + 8), "today: oil paint", fill=(200, 196, 186), font=font)
dr.text((W + 14, y0 + 5 * H + 8), "rendered", fill=(200, 196, 186), font=font)
os.makedirs(os.path.dirname(out), exist_ok=True)
sheet.save(out, quality=90)
PY
echo "LOOK sheet=$out"
