#!/usr/bin/env bash
# look_trace.sh ROOM [LOOK]: T2254's hitch trace: ROOM at rest in LOOK (render) at 1920x1080 on the GPU (tools/look_trace.gd): a TRACE line
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-trace-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
FOURD_LOOK=${2:-render} TRACE_ROOM=$1 DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*") timeout 120 godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/look_trace.tscn 2>&1 | grep -E "^TRACE|SCRIPT ERROR|Parse Error"
