#!/usr/bin/env bash
# shock_stills.sh SEQ OUT_DIR [SHOTS] [LOOP]: fx/shock_stills.gd for one play at 1920x1080 on the GPU under headless
# weston's Xwayland; SHOTS "t,t,..." ticks shot, LOOP "from,count" every tick shot (SHOCK_COST passes through)
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$2")
mkdir -p "$out"
. "$game/tools/weston.sh"
SHOCK_SEQ=$1 SHOCK_OUT=$out SHOCK_SHOTS=${3:-} SHOCK_LOOP=${4:-} timeout 170 \
	godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://fx/shock_stills.tscn 2>&1 | grep -E "^SHOCK|ERROR|error" || true
