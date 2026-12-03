#!/usr/bin/env bash
# demo.sh OUT_DIR [FPS]: T2210's playthrough (tools/demo/demo.gd) at 1920x1080 by Godot's movie writer on the GPU under
# headless weston's Xwayland, no sound; env passes through (DEMO_ONLY, DEMO_STILLS); OUT_DIR/demo.mp4 (H.264, phone-friendly) and OUT_DIR/demo.jpg (6 stills)
set -euo pipefail
game=$(cd "$(dirname "$0")/../.." && pwd)
out=$(realpath -m "$1")
fps=${2:-30}
mkdir -p "$out"
tmp=$(mktemp -d)
# the movie writer takes the project's window size (1280x720), not --resolution: the game through links beside an
# override.cfg of its size
mkdir "$tmp/game"
for f in "$game"/* "$game"/.godot; do ln -s "$f" "$tmp/game/"; done
printf '[display]\nwindow/size/viewport_width=1920\nwindow/size/viewport_height=1080\n' > "$tmp/game/override.cfg"
cleanup() { rm -rf "$tmp"; }
. "$(dirname "$0")/../weston.sh"
timeout 3000 godot --path "$tmp/game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 --write-movie "$tmp/demo.avi" --fixed-fps "$fps" \
	res://tools/demo/demo.tscn 2>&1 | grep -E "^DEMO|ERROR|at: " | tee "$out/demo.log" || true
ffmpeg -v error -y -i "$tmp/demo.avi" -an -vf scale=out_range=tv -c:v libx264 -preset slow -crf 23 -maxrate 4M -bufsize 8M -profile:v high -pix_fmt yuv420p -color_range tv \
	-movflags +faststart "$out/demo.mp4"
len=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out/demo.mp4")
# the sheet's 6 stills at DEMO_STILLS (s, comma separated): by default slide, bar, tree, moths, raft, bowl
IFS=, read -ra at <<< "${DEMO_STILLS:-24,43,80,100,118,132}"
for k in "${!at[@]}"; do ffmpeg -v error -y -ss "${at[$k]}" -i "$out/demo.mp4" -frames:v 1 -vf scale=640:-1 "$tmp/s$k.png"; done
ffmpeg -v error -y -i "$tmp/s%d.png" -vf tile=3x2 -frames:v 1 -q:v 3 "$out/demo.jpg"
echo "DEMO mp4 $out/demo.mp4 $(du -h "$out/demo.mp4" | cut -f1) ${len}s"
