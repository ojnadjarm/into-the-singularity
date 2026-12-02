#!/usr/bin/env bash
# a13_stills.sh OUT_DIR: tools/a13_stills.gd at 1920x1080 on the GPU under headless weston's Xwayland, PNGs to OUT_DIR
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
mkdir -p "$out"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-a13-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*") STILL_DIR=$out timeout 300 \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/a13_stills.tscn 2>&1 | grep -E "^STILL|ERROR" || true
