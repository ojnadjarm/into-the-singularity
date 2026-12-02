#!/usr/bin/env bash
# light_stills.sh DIR: A12's stills (tools/light_stills.gd) at 1920x1080 on the GPU, X11 on headless weston's Xwayland
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$1"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
STILL_DIR="$(cd "$1" && pwd)" DISPLAY="$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")" timeout 170 godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/light_stills.tscn 2>&1 | grep -E "^STILL|ERROR|at: "
