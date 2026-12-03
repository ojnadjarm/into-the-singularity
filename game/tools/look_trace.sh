#!/usr/bin/env bash
# look_trace.sh ROOM [LOOK]: T2254's hitch trace: ROOM at rest in LOOK (render) at 1920x1080 on the GPU (tools/look_trace.gd): a TRACE line
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/weston.sh"
FOURD_LOOK=${2:-render} TRACE_ROOM=$1 timeout 120 godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/look_trace.tscn 2>&1 | grep -E "^TRACE|SCRIPT ERROR|Parse Error"
