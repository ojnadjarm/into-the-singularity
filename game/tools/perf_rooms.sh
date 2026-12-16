#!/usr/bin/env bash
# perf_rooms.sh [BIN]: frame ms at rest, 1920x1080 on the GPU: every hub room (the exported BIN, or the project) and
# the whole hall (hall_bench); measures only, no gate: always exit 0
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
echo "PERF load $(cut -d' ' -f1 /proc/loadavg)"
bin=${1:-}
if [ -z "$bin" ]; then
	bin=$(mktemp)
	trap 'rm -f "$bin"' EXIT
	printf '#!/bin/sh\nexec godot --path "%s" "$@"\n' "$game" > "$bin"
	chmod +x "$bin"
fi
while read -r room p50; do
	echo "PERF $room rest_p50_ms=$p50"
done < <("$game/scripts/smoke_build.sh" "$bin" 6 | awk '/^SMOKE room=/ {sub("SMOKE room=", ""); r = $1} /^SMOKE done/ {for (i = 1; i <= NF; i++) if ($i ~ /^p50_ms=/) {sub("p50_ms=", "", $i); print r, $i}}')
hall=$(BENCH_LOOK=1 "$game/tools/hall_bench.sh" | grep -o " rest_p50_ms=[0-9.]*" | cut -d= -f2)
echo "PERF hall rest_p50_ms=${hall:-none}"
exit 0
