#!/usr/bin/env bash
# geometry_stills.sh DIR [room ...]: each room's still (default: every hub room and the hall) from its camera file
# tools/art_cams/<room>.json at 1920x1080 on the GPU to DIR/<room>.png, and DIR/ms (room p50_ms at rest);
# GEO_PITCH, GEO_YAW: his look turned by that (radians) from the camera file's, to DIR/<room>-up.png
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
dir=$(realpath -m "$1")
shift
mkdir -p "$dir"
. "$(dirname "$0")/weston.sh"
export FOURD_LOOK=${FOURD_LOOK:-render}
godot_run() {
	timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/art_sheet.tscn 2>&1
}
rooms=("$@")
[ ${#rooms[@]} -gt 0 ] || rooms=($(ART_LIST=1 godot_run | grep -o "^ART rooms=.*" | cut -d= -f2 | tr , ' ') hall)
rc=0
tmp=$(mktemp)
cleanup() { rm -f "$tmp"; }
for id in "${rooms[@]}"; do
	cam="$game/tools/art_cams/$id.json" name=$id
	if [ -n "${GEO_PITCH:-}${GEO_YAW:-}" ]; then
		python3 -c 'import json, sys; c = json.load(open(sys.argv[1])); c["pitch"] += float(sys.argv[3] or 0); c["yaw"] += float(sys.argv[4] or 0); json.dump(c, open(sys.argv[2], "w"))' "$cam" "$tmp" "${GEO_PITCH:-}" "${GEO_YAW:-}"
		cam=$tmp name=$id-up
	fi
	log=$(SMOKE_ROOM=$id ART_CAM="$cam" ART_OUT="$dir/$name.png" godot_run)
	p50=$(grep -o "^ART done .*" <<< "$log" | grep -o "p50_ms=[0-9.]*" | cut -d= -f2)
	if [ -z "$p50" ] || [ ! -s "$dir/$name.png" ]; then
		echo "GEO room=$id no still"; grep -E "ERROR|SCRIPT" <<< "$log" | head -5; rc=1; continue
	fi
	sed -i "/^$name /d" "$dir/ms" 2>/dev/null
	echo "$name $p50" >> "$dir/ms"
	echo "GEO room=$name p50_ms=$p50"
done
exit $rc
