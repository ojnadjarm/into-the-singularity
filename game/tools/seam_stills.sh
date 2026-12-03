#!/usr/bin/env bash
# seam_stills.sh CAM.json OUT_DIR [godot args]: tools/seam_stills.gd for one camera file at 1920x1080 on the GPU under
# headless weston's Xwayland (SEAM_MOVE, SEAM_BENCH, SEAM_SECONDS, SEAM_SPANS pass through; --write-movie F.avi after)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
cam=$(realpath "$1") out=$(realpath -m "$2")
shift 2
mkdir -p "$out"
. "$(dirname "$0")/weston.sh"
room=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["room"])' "$cam")
SMOKE_ROOM=$room SEAM_CAM=$cam SEAM_OUT=$out timeout 170 \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 "$@" res://tools/seam_stills.tscn 2>&1 | grep -E "^SEAM|ERROR" || true
