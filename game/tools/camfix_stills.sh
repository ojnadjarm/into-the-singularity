#!/usr/bin/env bash
# camfix_stills.sh OUT_DIR SEGMENTS SHOTS: tools/camfix_stills.gd (T2361) at 480x270 on the GPU under headless weston's Xwayland, in the
# rendered look, one tick a frame; SEGMENTS: demo keys (hall,blink,...); SHOTS: key:tick,... (ticks from the segment's card); CAMFIX_ROOMS: rooms off the demo played instead
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
mkdir -p "$out"
tmp=$(mktemp -d)
mkdir "$tmp/game"
for f in "$game"/* "$game"/.godot; do ln -s "$f" "$tmp/game/"; done
printf '[display]\nwindow/size/viewport_width=480\nwindow/size/viewport_height=270\n' > "$tmp/game/override.cfg"
cleanup() { rm -rf "$tmp"; }
. "$game/tools/weston.sh"
DEMO_ONLY=$2 CAMFIX_ROOMS=${CAMFIX_ROOMS:-} CAMFIX_SHOTS=$3 CAMFIX_OUT=$out FOURD_LOOK=${FOURD_LOOK:-render} FOURD_DRESS=${FOURD_DRESS:-sync} timeout 600 godot --path "$tmp/game" \
	--display-driver x11 --audio-driver Dummy --resolution 480x270 --fixed-fps 60 res://tools/camfix_stills.tscn 2>&1 | grep -E "^CAMFIX|^DEMO|ERROR|at: " || true
