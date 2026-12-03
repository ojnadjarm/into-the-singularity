#!/usr/bin/env bash
# gpu-test.sh [GUT_TEST]: GUT tests that draw (default every test/*_gpu.gd) on the real GPU, X11 on headless weston's Xwayland
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
sel=(-gdir=res://test -gsuffix=_gpu.gd)
[ $# -gt 0 ] && sel=(-gtest="$1")
. "$(dirname "$0")/weston.sh"
rc=0
godot --path "$game" --display-driver x11 --audio-driver Dummy \
	-s addons/gut/gut_cmdln.gd "${sel[@]}" -gdisable_colors -gexit > "$game/gpu-test.log" 2>&1 || rc=$?
grep -E "FLIP|Failed|Passing|Failing|Pending|SHADER ERROR|SCRIPT ERROR" "$game/gpu-test.log" || true
grep -q -- "---- All tests passed! ----" "$game/gpu-test.log" && exit $rc
exit 1
