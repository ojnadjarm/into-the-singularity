#!/usr/bin/env bash
# hand_stills.sh OUT_DIR: tools/hand_stills.gd at 1920x1080 on the GPU under headless weston's Xwayland, PNGs to OUT_DIR,
# joined 3 a row into OUT_DIR/hand.jpg; MARK lines: the mark's pixels (magenta in the still's -mask twin) and their
# highest CIE L* in the still; exit 1 if one is over L 40.
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
mkdir -p "$out"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-hand-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*") STILL_DIR=$out timeout 300 \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/hand_stills.tscn 2>&1 | grep -E "^STILL|ERROR" || true
python3 - "$out" <<'PY'
import sys
import numpy as np
from PIL import Image
out = sys.argv[1]
names = ["1-bar", "1-bar-2m", "2-bar-held", "3-wheel", "4-wheel-turned", "5-bed", "6-sprout"]
def lstar(a):
    c = a / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    y = lin @ np.array([0.2126, 0.7152, 0.0722])
    return np.where(y > 216 / 24389, 116 * np.cbrt(y) - 16, y * 24389 / 27)
over = 0
tiles = []
for n in names:
    a = np.asarray(Image.open(f"{out}/{n}.png").convert("RGB")).astype(np.float64)
    m = np.asarray(Image.open(f"{out}/{n}-mask.png").convert("RGB")).astype(np.float64)
    mark = (m[..., 0] > 140) & (m[..., 2] > 140) & (m[..., 1] < 0.5 * np.minimum(m[..., 0], m[..., 2]))
    l = lstar(a)[mark]
    top = float(l.max()) if l.size else 0.0
    over += int((l > 40).sum())
    print(f"MARK {n} pixels={int(mark.sum())} L_max={top:.1f} over40={int((l > 40).sum())}")
    tiles.append(Image.open(f"{out}/{n}.png").convert("RGB"))
w, h = tiles[0].size
sheet = Image.new("RGB", (3 * w, -(-len(tiles) // 3) * h))
for k, t in enumerate(tiles):
    sheet.paste(t, ((k % 3) * w, (k // 3) * h))
sheet.save(f"{out}/hand.jpg", quality=98, subsampling=0)
print(f"MARK sheet {out}/hand.jpg over40={over}")
sys.exit(1 if over else 0)
PY
