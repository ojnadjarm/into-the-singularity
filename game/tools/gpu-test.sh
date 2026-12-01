#!/usr/bin/env bash
# gpu-test.sh [GUT_TEST]: GUT tests that draw (default test/test_loft_gpu.gd) on the real GPU under headless weston
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
test=${1:-res://test/test_loft_gpu.gd}
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
sock=wl-fourd-$$
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=$sock --idle-time=0 > /dev/null 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null' EXIT
for _ in $(seq 400); do [ -S "$XDG_RUNTIME_DIR/$sock" ] && break; sleep 0.05; done
# Godot can hang at exit under weston (C2): a short timeout, and the verdict is the log's
WAYLAND_DISPLAY=$sock timeout 120 godot --path "$game" --display-driver wayland --audio-driver Dummy -s addons/gut/gut_cmdln.gd \
	-gtest="$test" -gdisable_colors -gexit > "$game/gpu-test.log" 2>&1 || true
grep -E "FLIP|Failed|Passing|Failing|Pending|SHADER ERROR|SCRIPT ERROR" "$game/gpu-test.log" || true
grep -q -- "---- All tests passed! ----" "$game/gpu-test.log"
