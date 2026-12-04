#!/usr/bin/env bash
# stir_stills.sh DIR room ["ex ey ez tx ty tz"]: stills of a room's world motion (stir_stills.gd), rendered, on the real GPU under headless weston
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
dir=$(realpath -m "$1")
mkdir -p "$dir"
. "$(dirname "$0")/../tools/weston.sh"
SMOKE_ROOM=$2 FOURD_LOOK=render STILL_DIR="$dir" STIR_VIEW="${3:-}" timeout ${STILL_TIMEOUT:-300} godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution ${STIR_RES:-1920x1080} res://anim/stir_stills.tscn 2>&1 \
	| grep -E "^STIR|SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR|   at:" | grep -v "Pages in use\|never freed\|paged_allocator\|shader_rd\|utilities.cpp" | head -${STILL_LINES:-12}
