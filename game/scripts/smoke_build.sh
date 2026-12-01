#!/usr/bin/env bash
# smoke_build.sh BIN [SECONDS]: the exported build in every room (the chamber, then each the hub lists) on the GPU under
# headless weston's Xwayland, SMOKE_SECONDS each; prints SMOKE lines, exit 1 on an ERROR or a room that never finishes
set -uo pipefail
bin=$(realpath "$1") secs=${2:-4}
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
wlog=$(mktemp) out=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-smoke-$$ --idle-time=0 --xwayland > "$wlog" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -f "$wlog" "$out"' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$wlog" && break; sleep 0.05; done
disp=$(grep -o "listening on display :[0-9]*" "$wlog" | grep -o ":[0-9]*")
run() {
	DISPLAY=$disp SMOKE_ROOM=$1 SMOKE_SECONDS=$secs timeout 120 "$bin" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 > "$out" 2>&1
	grep -E "^SMOKE (room|done)|ERROR" "$out"
	grep -q "^SMOKE done" "$out" && ! grep -q "ERROR" "$out"
}
rc=0
run chamber || rc=1
for id in $(grep -o "rooms=.*" "$out" | cut -d= -f2 | tr , ' '); do
	run "$id" || rc=1
done
echo "SMOKE rc=$rc"
exit $rc
