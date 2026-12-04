#!/usr/bin/env bash
# bearer_anim.sh DIR room name "acts" [view]: a clip of the bearer in play (bearer_anim.gd) as DIR/nameNNN.png, on the real GPU under headless weston
set -uo pipefail
game=$(cd "$(dirname "$0")/../.." && pwd)
dir=$(realpath -m "$1")
mkdir -p "$dir"
. "$(dirname "$0")/../../tools/weston.sh"
declare -A at=([seal]="99.0 -0.5 0 0 0" [moths]="153.9 -0.2 0 0 0")
SMOKE_ROOM=$2 FOURD_LOOK=render STILL_AT="${STILL_AT:-${at[$2]}}" STILL_DIR="$dir" ANIM_NAME=$3 ANIM_ACTS="$4" ANIM_VIEW="${5:--2.2 -0.6 1.5}" timeout ${STILL_TIMEOUT:-300} godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution ${ANIM_RES:-1920x1080} res://characters/bearer/bearer_anim.tscn 2>&1 \
	| grep -E "^ANIM|SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR|   at:" | head -${STILL_LINES:-12}
