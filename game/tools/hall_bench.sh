#!/usr/bin/env bash
# hall_bench.sh [--still DIR W,W,W]: the whole hall cut unlit at 1920x1080 on the GPU under headless weston (BENCH lines)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
env=()
[ "${1:-}" = --still ] && env=(STILL_DIR="$(cd "$2" && pwd)" STILL_WS="$3")
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
sock=wl-fourd-$$
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=$sock --idle-time=0 > /dev/null 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null' EXIT
for _ in $(seq 400); do [ -S "$XDG_RUNTIME_DIR/$sock" ] && break; sleep 0.05; done
env "${env[@]}" WAYLAND_DISPLAY=$sock timeout 120 godot --path "$game" --display-driver wayland --audio-driver Dummy \
	--resolution 1920x1080 res://tools/hall_bench.tscn 2>&1 | grep -E "^BENCH|ERROR"
