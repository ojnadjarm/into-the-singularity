#!/usr/bin/env bash
# void_bake.sh [godot scene, default res://tools/void_bake.tscn]: a void tool on the GPU under headless weston's
# Xwayland at 1920x1080 (the bake writes pack/void/w<k>.png; env passes through)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-void-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*") timeout ${VOID_TIMEOUT:-1800} \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 "${1:-res://tools/void_bake.tscn}" 2>&1 | grep --line-buffered -E "^VOID|ERROR|error" || true
