#!/usr/bin/env bash
# dress_stills.sh DIR [room ...]: each room's still (default: the chamber and every hub room) from its camera file tools/art_cams/<room>.json at 1920x1080 on
# the GPU to DIR/<room>.png, and DIR/ms (room p50_ms at rest), DIR/given (what it was dressed with); FOURD_DRESS=off: bare.
# DRESS_VIEW "ex ey ez tx ty tz" with one room: that eye instead, to DIR/<room>-<DRESS_NAME>.png; a room named <room>-up: its look pitched up by DRESS_PITCH (0.55)
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
dir=$(realpath -m "$1")
shift
mkdir -p "$dir"
tmp=$(mktemp)
cleanup() { rm -f "$tmp"; }
. "$game/tools/weston.sh"
export FOURD_LOOK=${FOURD_LOOK:-render}
export FOURD_DRESS=${FOURD_DRESS:-sync}
godot_run() {
	timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 "$1" 2>&1
}
rooms=("$@")
[ ${#rooms[@]} -gt 0 ] || rooms=($(ART_LIST=1 godot_run res://tools/art_sheet.tscn | grep -o "^ART rooms=.*" | cut -d= -f2 | tr , ' '))
rc=0
for id in "${rooms[@]}"; do
	name=$id${DRESS_NAME:+-$DRESS_NAME}
	cam="$game/tools/art_cams/${id%-up}.json"
	if [ "$id" != "${id%-up}" ]; then
		id=${id%-up}
		python3 -c 'import json, sys; c = json.load(open(sys.argv[1])); c["pitch"] += float(sys.argv[3]); json.dump(c, open(sys.argv[2], "w"))' "$cam" "$tmp" "${DRESS_PITCH:-0.55}"
		cam=$tmp
	fi
	log=$(SMOKE_ROOM=$id ART_CAM="$cam" ART_OUT="$dir/$name.png" godot_run res://dress/dress_stills.tscn)
	p50=$(grep -o "^ART done .*" <<< "$log" | grep -o "p50_ms=[0-9.]*" | cut -d= -f2)
	grep -E "SCRIPT ERROR|Parse Error|SHADER ERROR|   at: " <<< "$log" | grep -v "Pages in use\|never freed\|paged_allocator\|shader_rd\|utilities.cpp\|resource.cpp\|object.cpp" | head -8
	if [ -z "$p50" ] || [ ! -s "$dir/$name.png" ]; then
		echo "DRESS room=$id no still"; rc=1; continue
	fi
	sed -i "/^$name /d" "$dir/ms" "$dir/given" 2>/dev/null
	echo "$name $p50" >> "$dir/ms"
	echo "$name $(grep -o "^DRESS room=.*" <<< "$log" | cut -d' ' -f3-)" >> "$dir/given"
	echo "DRESS room=$name p50_ms=$p50 $(grep -o "^DRESS room=.*" <<< "$log" | cut -d' ' -f3-)"
done
exit $rc
