#!/usr/bin/env bash
# play.sh [SCENE]: a scene of the game (default the main scene) at 1920x1080 on the GPU, X11 on headless weston's Xwayland; env passes through (SMOKE_SECONDS, STILL_DIR)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
# X11, not --display-driver wayland: Godot 4.7's Wayland driver can hang at exit (T2123)
DISPLAY="$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")" timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy \
	--resolution 1920x1080 "${1:-res://main.tscn}" 2>&1 | grep -E "^(SMOKE|STILL)|ERROR"
