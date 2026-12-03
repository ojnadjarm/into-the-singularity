#!/usr/bin/env bash
# light_stills.sh DIR: A12's stills (tools/light_stills.gd) at 1920x1080 on the GPU, X11 on headless weston's Xwayland
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$1"
. "$(dirname "$0")/weston.sh"
STILL_DIR="$(cd "$1" && pwd)" timeout 170 godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/light_stills.tscn 2>&1 | grep -E "^STILL|ERROR|at: "
