#!/usr/bin/env bash
# play_clip.sh DIR room name "acts": the bearer in play (play_clip.gd) as DIR/nameNNN.png at 30 frames a second, on the real GPU under headless weston
set -uo pipefail
game=$(cd "$(dirname "$0")/../.." && pwd)
dir=$(realpath -m "$1")
mkdir -p "$dir"
. "$(dirname "$0")/../../tools/weston.sh"
SMOKE_ROOM=$2 FOURD_LOOK=render STILL_DIR="$dir" PLAY_NAME=$3 PLAY_ACTS="$4" timeout ${STILL_TIMEOUT:-300} godot --path "$game" --fixed-fps 30 \
	--display-driver x11 --audio-driver Dummy --resolution ${PLAY_RES:-1920x1080} res://characters/bearer/play_clip.tscn 2>&1 \
	| grep -E "^PLAY|SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR|   at:" | grep -v "_create_xic\|Pages in use\|never freed\|paged_allocator\|shader_rd\|utilities.cpp" | head -${STILL_LINES:-12}
