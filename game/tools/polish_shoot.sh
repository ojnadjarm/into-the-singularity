#!/usr/bin/env bash
# polish_shoot.sh DIR LAMP [room ...]: each room's still from its camera file (default: every hub room and the hall),
# rendered, his lamp LAMP ("lit" or "hooded"), to DIR/<room>-LAMP.png; a SHOT line a still (p50_ms at rest);
# GAME: another checkout's game folder (the before)
set -uo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
game=${GAME:-$here}
dir=$(realpath -m "$1") lamp=$2
shift 2
mkdir -p "$dir"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-polish-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
export DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")
run() {
	FOURD_LOOK=${LOOK:-render} timeout 120 godot --path "$game" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://tools/art_sheet.tscn 2>&1
}
rooms=("$@")
[ ${#rooms[@]} -gt 0 ] || rooms=($(ART_LIST=1 run | grep -o "^ART rooms=.*" | cut -d= -f2 | tr , ' ') hall)
for id in "${rooms[@]}"; do
	log=$(SMOKE_ROOM=$id ART_LAMP=$lamp ART_CAM="$here/tools/art_cams/$id.json" ART_OUT="$dir/$id-$lamp.png" ART_SECONDS=${ART_SECONDS:-1.5} run)
	grep -E "SCRIPT ERROR|Parse Error|SHADER ERROR" <<< "$log" | head -4
	echo "SHOT $id $lamp p50_ms=$(grep -o "^ART done .*" <<< "$log" | grep -o "p50_ms=[0-9.]*" | cut -d= -f2)"
done
