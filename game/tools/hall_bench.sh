#!/usr/bin/env bash
# hall_bench.sh [--still DIR W,W,W]: the whole hall cut unlit (BENCH_LOOK=1: with the look) at 1920x1080 on the GPU, X11 on headless weston's Xwayland (BENCH lines)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
env=()
[ "${1:-}" = --still ] && env=(STILL_DIR="$(cd "$2" && pwd)" STILL_WS="$3")
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
# X11, not --display-driver wayland: Godot 4.7's Wayland driver can hang at exit (T2123)
env "${env[@]}" DISPLAY="$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")" timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy \
	--resolution 1920x1080 res://tools/hall_bench.tscn 2>&1 | grep -E "^BENCH|ERROR"
