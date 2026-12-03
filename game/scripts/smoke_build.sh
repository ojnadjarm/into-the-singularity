#!/usr/bin/env bash
# smoke_build.sh BIN [SECONDS]: the exported build in every room (the chamber, then each the hub lists) on the GPU under
# headless weston's Xwayland, SMOKE_SECONDS each; prints SMOKE lines, exit 1 on an ERROR or a room that never finishes
set -uo pipefail
bin=$(realpath "$1") secs=${2:-4}
out=$(mktemp)
cleanup() { rm -f "$out"; }
. "$(dirname "$0")/../tools/weston.sh"
run() {
	SMOKE_ROOM=$1 SMOKE_SECONDS=$secs timeout 120 "$bin" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 > "$out" 2>&1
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
