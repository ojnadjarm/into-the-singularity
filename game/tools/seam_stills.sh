#!/usr/bin/env bash
# seam_stills.sh CAM.json OUT_DIR [godot args]: tools/seam_stills.gd for one camera file at 1920x1080 on the GPU under
# headless weston's Xwayland (SEAM_MOVE, SEAM_BENCH, SEAM_SECONDS, SEAM_SPANS pass through; --write-movie F.avi after)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
cam=$(realpath "$1") out=$(realpath -m "$2")
shift 2
mkdir -p "$out"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-seam-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
room=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["room"])' "$cam")
DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*") SMOKE_ROOM=$room SEAM_CAM=$cam SEAM_OUT=$out timeout 170 \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 "$@" res://tools/seam_stills.tscn 2>&1 | grep -E "^SEAM|ERROR" || true
