#!/usr/bin/env bash
# a13_stills.sh OUT_DIR: tools/a13_stills.gd at 1920x1080 on the GPU under headless weston's Xwayland, PNGs to OUT_DIR
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
mkdir -p "$out"
. "$(dirname "$0")/weston.sh"
STILL_DIR=$out timeout 300 \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/a13_stills.tscn 2>&1 | grep -E "^STILL|ERROR" || true
