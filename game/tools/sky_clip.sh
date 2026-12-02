#!/usr/bin/env bash
# sky_clip.sh OUT.mp4: T2237's clip under the painted sky (tools/sky_clip.gd), 2 x 12.5 s at the project's 1280x720, 60 fps, by Godot's movie writer on the GPU;
# CLIP_DEPTH=1: T2240's one 18 s shot along w; CLIP_COSMOS=1: T2241's 24 s under the black hole;
# CLIP_SHOT=a|b|c|up: T2246's 15 s on a black hole or up the hall's shaft, at 1920x1080
set -euo pipefail
game=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
big=${CLIP_COSMOS:-}${CLIP_SHOT:-}
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-$$ --idle-time=0 --xwayland > "$tmp/weston.log" 2>&1 &
wp=$!
trap 'kill $wp 2>/dev/null; rm -rf "$tmp"; [ -n "$big" ] && rm -f "$game/override.cfg"' EXIT
# the movie writer shoots the project's own size (1280x720): the cosmos shot at 1920x1080
[ -n "$big" ] && printf '[display]\n\nwindow/size/viewport_width=1920\nwindow/size/viewport_height=1080\n' > "$game/override.cfg"
for _ in $(seq 400); do grep -q "listening on display" "$tmp/weston.log" && break; sleep 0.05; done
frames=$([ -n "${CLIP_SHOT:-}" ] && echo 900 || { [ -n "${CLIP_COSMOS:-}" ] && echo ${COSMOS_FRAMES:-1440}; } || { [ -n "${CLIP_DEPTH:-}" ] && echo 1080 || echo 750; })
keep=$([ -n "${CLIP_DEPTH:-}$big" ] && echo "gte(n,60)" || echo "gte(n,60)*(lt(n,810)+gte(n,870))")
CLIP_FRAMES=$frames DISPLAY="$(grep -o "listening on display :[0-9]*" "$tmp/weston.log" | grep -o ":[0-9]*")" timeout 540 godot --path "$game" \
	--display-driver x11 --audio-driver Dummy --resolution 1920x1080 --write-movie "$tmp/clip.avi" --fixed-fps 60 res://tools/sky_clip.tscn 2>&1 | grep -E "ERROR|at: " || true
ffmpeg -v error -y -i "$tmp/clip.avi" -an -vf "select='$keep',setpts=N/60/TB" -c:v libx264 -crf 20 -pix_fmt yuv420p "$1"
