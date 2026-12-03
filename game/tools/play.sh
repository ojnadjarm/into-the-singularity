#!/usr/bin/env bash
# play.sh [SCENE]: a scene of the game (default the main scene) at 1920x1080 on the GPU, X11 on headless weston's Xwayland; env passes through (SMOKE_SECONDS, STILL_DIR)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/weston.sh"
timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy \
	--resolution 1920x1080 "${1:-res://main.tscn}" 2>&1 | grep -E "^(SMOKE|STILL)|ERROR"
