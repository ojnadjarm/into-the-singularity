#!/usr/bin/env bash
# hall_bench.sh [--still DIR W,W,W]: the whole hall cut unlit (BENCH_LOOK=1: with the look) at 1920x1080 on the GPU, X11 on headless weston's Xwayland (BENCH lines)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
env=()
[ "${1:-}" = --still ] && env=(STILL_DIR="$(cd "$2" && pwd)" STILL_WS="$3")
. "$(dirname "$0")/weston.sh"
env "${env[@]}" timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy \
	--resolution 1920x1080 res://tools/hall_bench.tscn 2>&1 | grep -E "^BENCH|ERROR"
