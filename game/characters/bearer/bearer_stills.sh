#!/usr/bin/env bash
# bearer_stills.sh DIR room [room ...]: the bearer's follow and wide stills in each room (seal, moths)
# to DIR (STILL_LIT=1: his lantern burning), rendered, on the real GPU under headless weston; a BEARER line a room (his GPU ms in STILL_ACT's state)
set -uo pipefail
game=$(cd "$(dirname "$0")/../.." && pwd)
dir=$(realpath -m "$1")
shift
mkdir -p "$dir"
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-bearer-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
export DISPLAY=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")
# where he stands (pack x y z w, yaw) and the views (name, m back, aside, high) a room
declare -A at=([seal]="99.0 -0.5 0 0 0" [moths]="153.9 -0.2 0 0 0")
declare -A views=([seal]="follow 2.4 0.7 1.75;wide 6.5 2.0 2.6;close -1.9 -0.9 1.5" [moths]="follow 2.4 0.6 1.75;wide 3.5 0.8 2.3;close -1.9 -0.8 1.5")
for id in "$@"; do
	SMOKE_ROOM=$id FOURD_LOOK=render STILL_AT="${at[$id]}" STILL_VIEWS="${STILL_VIEWS:-${views[$id]}}" STILL_DIR="$dir" timeout ${STILL_TIMEOUT:-300} godot --path "$game" \
		--display-driver x11 --audio-driver Dummy --resolution 1920x1080 res://characters/bearer/bearer_stills.tscn 2>&1 \
		| grep -E "^BEARER|SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR" | head -${STILL_LINES:-8}
done
