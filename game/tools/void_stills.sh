#!/usr/bin/env bash
# void_stills.sh OUT_DIR CAM.json...: each camera file (tools/art_sheet.gd's) as OUT_DIR/<name>.png at 1920x1080 on
# the GPU under headless weston's Xwayland; a VOID line a still (p50 ms at rest)
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
shift
mkdir -p "$out"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-voids-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
export DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")
for cam in "$@"; do
	name=$(basename "$cam" .json)
	room=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["room"])' "$cam")
	SMOKE_ROOM=$room ART_CAM=$(realpath "$cam") ART_OUT="$out/$name.png" ART_WARM=${ART_WARM:-1.5} ART_SECONDS=${ART_SECONDS:-1.5} timeout 120 \
		godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/art_sheet.tscn 2>&1 \
		| grep -E "^ART (done|state)|SCRIPT ERROR|SHADER ERROR|ERROR: [A-Za-z]" | sed "s/^ART/VOID $name/" | head -8
done
