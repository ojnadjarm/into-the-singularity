#!/usr/bin/env bash
# spell_stills.sh NAME ROOM PARTS OUT_DIR [SHOTS] [LOOP]: tools/spell_stills.gd for one play at 1920x1080 on the GPU
# under headless weston's Xwayland, in the rendered look (SPELL_YAW, SPELL_PITCH, SPELL_COST, FOURD_LOOK pass through)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$4")
mkdir -p "$out"
. "$game/tools/weston.sh"
SPELL_NAME=$1 SPELL_ROOM=$2 SPELL_PARTS=$3 SPELL_OUT=$out SPELL_SHOTS=${5:-} SPELL_LOOP=${6:-} FOURD_LOOK=${FOURD_LOOK:-render} timeout 170 \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/spell_stills.tscn 2>&1 | grep -E "^SPELL|ERROR|error" || true
