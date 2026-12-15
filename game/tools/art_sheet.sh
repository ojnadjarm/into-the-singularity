#!/usr/bin/env bash
# art_sheet.sh OUT.jpg [room ...]: each room (default: the chamber, every hub room and the hall) from its camera file
# tools/art_cams/<room>.json at 1920x1080 on the GPU under headless weston's Xwayland, no HUD; a sheet of each still
# beside its target to OUT.jpg and an ART line a room (dark: % of pixels under L* 10, sharp: ratio to the approved
# still, p50_ms at rest); exit 1 when a hub room has no camera file or a room gives no still; ART_DEBUG: where each
# room's state leaves him (to author a camera file); a camera file's room is the room played, its view ("follow": him over
# the shoulder) the camera; ART_KEEP=DIR: each still kept there
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
shift
tmp=$(mktemp -d)
cleanup() { rm -rf "$tmp"; }
. "$(dirname "$0")/weston.sh"
# the look the game opens in
export FOURD_LOOK=${FOURD_LOOK:-render}
godot_run() {
	timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/art_sheet.tscn 2>&1
}
rc=0
hub=$(ART_LIST=1 godot_run | grep -o "^ART rooms=.*" | cut -d= -f2 | tr , ' ')
[ -n "$hub" ] || { echo "ART no hub rooms listed"; exit 1; }
for id in $hub; do
	[ -f "$game/tools/art_cams/$id.json" ] || { echo "ART room=$id no camera file tools/art_cams/$id.json"; rc=1; }
done
rooms=("$@")
[ ${#rooms[@]} -gt 0 ] || rooms=($hub hall)
: > "$tmp/ms"
for id in "${rooms[@]}"; do
	camf="$game/tools/art_cams/$id.json"
	[ -f "$camf" ] || continue
	read -r room view < <(python3 -c 'import json, sys; c = json.load(open(sys.argv[1])); print(c["room"], c.get("view", "eye"))' "$camf")
	log=$(SMOKE_ROOM=$room FOURD_VIEW=$view ART_CAM="$camf" ART_OUT="$tmp/$id.png" godot_run)
	[ -n "${ART_DEBUG:-}" ] && grep -E "^ART (state|room)" <<< "$log"
	p50=$(grep -o "^ART done .*" <<< "$log" | grep -o "p50_ms=[0-9.]*" | cut -d= -f2)
	if [ -z "$p50" ] || [ ! -s "$tmp/$id.png" ]; then
		echo "ART room=$id no still"; grep -E "ERROR|SCRIPT" <<< "$log" | head -5; rc=1; continue
	fi
	echo "$id $p50" >> "$tmp/ms"
	[ -z "${ART_KEEP:-}" ] || { mkdir -p "$ART_KEEP"; cp "$tmp/$id.png" "$ART_KEEP/"; }
done
PYTHONDONTWRITEBYTECODE=1 python3 - "$game" "$tmp" "$out" <<'PY' || rc=1
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
game, tmp, out = sys.argv[1:]
sys.path.insert(0, os.path.join(game, "tools"))
import sharp
approved = Image.open(sharp.APPROVED).convert("RGB")
ref = sharp.sharpness(approved)
rows = [l.split() for l in open(os.path.join(tmp, "ms")) if l.strip()]
W, H, CAP = 960, 540, 44
font = ImageFont.load_default(size=26)
sheet = Image.new("RGB", (2 * W, len(rows) * (H + CAP)), (12, 13, 16))
d = ImageDraw.Draw(sheet)
for i, (room, p50) in enumerate(rows):
    still = Image.open(os.path.join(tmp, room + ".png")).convert("RGB")
    tgt = os.path.expanduser(json.load(open(os.path.join(game, "tools/art_cams", room + ".json"))).get("target", ""))
    if not os.path.isfile(tgt):
        tgt = sharp.APPROVED
    dark, s = sharp.dark(still), sharp.sharpness(still) / ref
    print("ART room=%s dark=%.1f sharp=%.2f p50_ms=%s" % (room, dark, s, p50))
    y = i * (H + CAP)
    sheet.paste(still.resize((W, H), Image.LANCZOS), (0, y))
    sheet.paste(Image.open(tgt).convert("RGB").resize((W, H), Image.LANCZOS), (W, y))
    d.text((12, y + H + 8), "%s   dark %.1f %%   sharp %.2f   p50 %s ms" % (room, dark, s, p50), fill=(220, 214, 200), font=font)
    d.text((W + 12, y + H + 8), "target  " + os.path.basename(tgt), fill=(150, 150, 150), font=font)
os.makedirs(os.path.dirname(out), exist_ok=True)
sheet.save(out, quality=88)
PY
echo "ART sheet=$out rc=$rc"
exit $rc
