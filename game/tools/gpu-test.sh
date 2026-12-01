#!/usr/bin/env bash
# gpu-test.sh [GUT_TEST]: GUT tests that draw (default every test/*_gpu.gd) on the real GPU, X11 on headless weston's Xwayland
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
sel=(-gdir=res://test -gsuffix=_gpu.gd)
[ $# -gt 0 ] && sel=(-gtest="$1")
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
# X11, not --display-driver wayland: Godot 4.7's Wayland driver can hang at exit (T2123)
rc=0
DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*") godot --path "$game" --display-driver x11 --audio-driver Dummy \
	-s addons/gut/gut_cmdln.gd "${sel[@]}" -gdisable_colors -gexit > "$game/gpu-test.log" 2>&1 || rc=$?
grep -E "FLIP|Failed|Passing|Failing|Pending|SHADER ERROR|SCRIPT ERROR" "$game/gpu-test.log" || true
grep -q -- "---- All tests passed! ----" "$game/gpu-test.log" && exit $rc
exit 1
