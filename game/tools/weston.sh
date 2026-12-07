# weston.sh, sourced: headless weston at 1920x1080 with Xwayland for the script, DISPLAY exported; at exit it stops, then
# the script's own cleanup runs if it defines one. Godot runs on X11: its Wayland driver can hang at exit (T2123).
# A .glsl of $game changed since its import is imported first: a run alone never does it (T2476: a stale shock.glsl).
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
_wlog=$(mktemp)
weston --backend=headless --renderer=gl --width=1920 --height=1080 --socket=wl-fourd-$$ --idle-time=0 --xwayland > "$_wlog" 2>&1 &
_wp=$!
trap 'kill $_wp 2>/dev/null; rm -f "$_wlog"; ! declare -F cleanup > /dev/null || cleanup' EXIT
for _ in $(seq 400); do grep -q "listening on display" "$_wlog" && break; sleep 0.05; done
DISPLAY=$(grep -o "listening on display :[0-9]*" "$_wlog" | grep -o ":[0-9]*")
export DISPLAY
if [ -n "${game:-}" ]; then
	for _g in $(cd "$game" && find . -name "*.glsl" -not -path "./.godot/*" -not -path "./addons/*"); do
		_m=$(ls "$game/.godot/imported/$(basename "$_g")"-*.md5 2>/dev/null | head -1)
		grep -q "source_md5=\"$(md5sum < "$game/$_g" | cut -d' ' -f1)\"" "$_m" 2>/dev/null && continue
		godot --headless --path "$game" --import > /dev/null 2>&1
		break
	done
fi
