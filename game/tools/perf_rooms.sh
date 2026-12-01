#!/usr/bin/env bash
# perf_rooms.sh [BIN]: frame gate at rest, 1920x1080 on the GPU: every hub room (the exported BIN, or the project) and
# the whole hall (hall_bench); exit 1 when a p50 passes 16.7 ms by more than the nightly's 10 %, 3 (SKIP) on a loaded machine
set -uo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
aim=16.7 tol=10
load=$(cut -d' ' -f1 /proc/loadavg)
awk -v l="$load" -v n="$(nproc)" 'BEGIN {exit !(l > n / 2)}' && { echo "PERF SKIP load $load"; exit 3; }
ceil=$(awk -v a=$aim -v t=$tol 'BEGIN {printf "%.2f", a * (1 + t / 100)}')
bin=${1:-}
if [ -z "$bin" ]; then
	bin=$(mktemp)
	trap 'rm -f "$bin"' EXIT
	printf '#!/bin/sh\nexec godot --path "%s" "$@"\n' "$game" > "$bin"
	chmod +x "$bin"
fi
rc=0
while read -r room p50; do
	verdict=ok
	awk -v p="$p50" -v c="$ceil" 'BEGIN {exit !(p > c)}' && { verdict=FAIL; rc=1; }
	echo "PERF $room rest_p50_ms=$p50 ceil=$ceil $verdict"
done < <("$game/scripts/smoke_build.sh" "$bin" 6 | awk '/^SMOKE room=/ {sub("SMOKE room=", ""); r = $1} /^SMOKE done/ {for (i = 1; i <= NF; i++) if ($i ~ /^p50_ms=/) {sub("p50_ms=", "", $i); print r, $i}}')
hall=$(BENCH_LOOK=1 "$game/tools/hall_bench.sh" | grep -o " rest_p50_ms=[0-9.]*" | cut -d= -f2)
verdict=ok
awk -v p="${hall:-999}" -v c="$ceil" 'BEGIN {exit !(p > c)}' && { verdict=FAIL; rc=1; }
echo "PERF hall rest_p50_ms=${hall:-none} ceil=$ceil $verdict"
echo "PERF rc=$rc"
exit $rc
