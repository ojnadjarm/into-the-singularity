#!/usr/bin/env bash
# look_clip.sh LOOK OUT.mp4: T2248's 20 s clip of the raft (tools/look_clip.gd) in LOOK (oil, render) at 1920x1080, 60 fps,
# by Godot's movie writer on the GPU
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-$$ --idle-time=0 --xwayland > "$tmp/weston.log" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -rf "$tmp"; rm -f "$game/override.cfg"' EXIT
# the movie writer shoots the project's own size (1280x720)
printf '[display]\n\nwindow/size/viewport_width=1920\nwindow/size/viewport_height=1080\n' > "$game/override.cfg"
for _ in $(seq 400); do grep -q "listening on display" "$tmp/weston.log" && break; sleep 0.05; done
FOURD_LOOK=$1 DISPLAY="$(grep -o "listening on display :[0-9]*" "$tmp/weston.log" | grep -o ":[0-9]*")" timeout 540 godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 --write-movie "$tmp/clip.avi" --fixed-fps 60 res://tools/look_clip.tscn 2>&1 | grep -E "ERROR|SCRIPT|^CLIP" || true
ffmpeg -v error -y -i "$tmp/clip.avi" -an -vf "select='gte(n,60)',setpts=N/60/TB" -c:v libx264 -crf 22 -pix_fmt yuv420p "$2"
