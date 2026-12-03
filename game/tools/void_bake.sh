#!/usr/bin/env bash
# void_bake.sh [godot scene, default res://tools/void_bake.tscn]: a void tool on the GPU under headless weston's
# Xwayland at 1920x1080 (the bake writes pack/void/w<k>.png; env passes through)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/weston.sh"
timeout ${VOID_TIMEOUT:-1800} \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 "${1:-res://tools/void_bake.tscn}" 2>&1 | grep --line-buffered -E "^VOID|ERROR|error" || true
