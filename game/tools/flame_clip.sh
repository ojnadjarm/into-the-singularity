#!/usr/bin/env bash
# flame_clip.sh OUT.mp4: T2199's 4 s flame clip (tools/flame_clip.gd) at 1920x1080, 60 fps, by Godot's movie writer on the GPU
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
cleanup() { rm -rf "$tmp"; }
. "$(dirname "$0")/weston.sh"
CLIP_FRAMES=120 timeout 170 godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 --write-movie "$tmp/clip.avi" --fixed-fps 60 res://tools/flame_clip.tscn 2>&1 | grep -E "ERROR|at: " || true
ffmpeg -v error -y -i "$tmp/clip.avi" -an -c:v libx264 -crf 16 -pix_fmt yuv420p "$1"
