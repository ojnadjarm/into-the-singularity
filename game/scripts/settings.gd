class_name Settings
extends RefCounted
## The player's display settings (fullscreen, window size, render scale, brightness, the look), kept in a file.

const PATH := "user://settings.cfg"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
## Render scale and brightness, least and most.
const SCALE := Vector2(0.5, 1.0)
const BRIGHTNESS := Vector2(0.8, 2.0)
const KEYS := ["fullscreen", "size", "scale", "brightness", "seen", "rendered"]

var fullscreen := true
## The window's size when not fullscreen.
var size := SIZES[0]
## The 3D render's share of the window a side, FSR scaling it up.
var scale: float = ProjectSettings.get_setting("rendering/scaling_3d/scale")
## A gamma after the grade (Look4.lifted): 1 the look as made.
var brightness := 1.0
## The first launch's brightness card was shown.
var seen := false
## The rooms made in the rendered look (Look4.RENDERED) are drawn in it, not in oil.
var rendered := false
## Where save() writes; "" writes nothing.
var path := ""

## The settings in the file at p, each one missing, of the wrong kind or out of range at its default.
static func load_from(p := PATH) -> Settings:
	var s := Settings.new()
	s.path = p
	var c := ConfigFile.new()
	if c.load(p) != OK:
		return s
	for k in KEYS:
		var v = c.get_value("display", k, s.get(k))
		if typeof(v) == typeof(s.get(k)) and _fits(k, v):
			s.set(k, v)
	return s

static func _fits(k: String, v: Variant) -> bool:
	match k:
		"size":
			return v in SIZES
		"scale":
			return v >= SCALE.x and v <= SCALE.y
		"brightness":
			return v >= BRIGHTNESS.x and v <= BRIGHTNESS.y
	return true

func save(p := path) -> void:
	if p.is_empty():
		return
	var c := ConfigFile.new()
	for k in KEYS:
		c.set_value("display", k, get(k))
	c.save(p)

## The settings on the viewport and the grade; on the window too when window.
func apply(vp: Viewport, window := true) -> void:
	vp.scaling_3d_scale = scale
	Look4.brighten(brightness)
	if not window:
		return
	Look4.look = "render" if rendered else "oil"
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	DisplayServer.window_set_position(screen.position + ((screen.size - size) / 2).max(Vector2i.ZERO))
