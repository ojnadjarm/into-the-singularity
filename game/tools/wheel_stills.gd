extends Node
## M11 stills, first person through the player and the input map as the game plays the rooms (main.gd), to STILL_DIR:
## unfold: the stub at rest, the wheel turned 45 and 90 degrees (the bridge), walking the bridge; overturn: the flight
## upright, closing at 45, hanging upside down to the low door, walked on upside down. GPU ms at rest and through a
## quarter turn; then quit.

const MAIN := preload("res://main.tscn")
const UNFOLD := preload("res://rooms/unfold.gd")
const OVERTURN := preload("res://rooms/overturn.gd")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await _unfold()
	await _overturn()
	get_tree().quit()

func _unfold() -> void:
	main.play(Hub.find("unfold"))
	p = main.player
	p.set_physics_process(false)
	var wh: Wheel4.Wheel = main.room.wheel
	_stand(Vector3(UNFOLD.X0 + 1.4, 0.0, 0.0))
	_feed({"pitch": -0.22}, 1)
	await _still("1-stub")
	var rest := await _gpu()
	# to the wheel, F held and E pressed, then the look back over the gap while it turns
	_feed({"yaw": 1.01, "pitch": 0.22}, 1)
	_key(KEY_F, true)
	_tap(KEY_E)
	_feed({"yaw": -0.74, "pitch": -0.22}, 1)
	while wh.t < 0.5 - 1e-6:
		p.step()
	await _still("2-turn45")
	var turning := 0.0
	var n := 0
	while wh.turning != 0:
		p.step()
		await RenderingServer.frame_post_draw
		turning += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		n += 1
	_key(KEY_F, false)
	Input.flush_buffered_events()
	await _still("3-bridge")
	_feed({"yaw": -0.27}, 1)
	_key(KEY_W, true)
	Input.flush_buffered_events()
	while p.walker.feet.x < UNFOLD.MID.x - 0.6:
		p.step()
	_key(KEY_W, false)
	_feed({"pitch": -0.42}, 1)
	await _still("4-walk")
	print("STILL cost gpu_ms unfold rest %.2f turning %.2f (%d frames)" % [rest, turning / maxi(n, 1), n])

func _overturn() -> void:
	main.play(Hub.find("overturn"))
	p = main.player
	p.set_physics_process(false)
	var wh: Wheel4.Wheel = main.room.wheel
	_stand(Vector3(OVERTURN.X0 + 1.6, -0.9, 0.0))
	_feed({"yaw": 0.12, "pitch": 0.08}, 1)
	await _still("5-upright")
	var rest := await _gpu()
	_stand(Vector3(OVERTURN.X0 + 2.0, 0.0, 0.0))
	_feed({"yaw": 1.01}, 1)
	_key(KEY_F, true)
	_tap(KEY_E)
	_feed({"yaw": -1.01 + 0.52, "pitch": 0.05}, 1)
	var turning := 0.0
	var n := 0
	while wh.t < 0.5 - 1e-6:
		p.step()
		await RenderingServer.frame_post_draw
		turning += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		n += 1
	await _still("6-turn45")
	while wh.turning != 0:
		p.step()
	_feed({"yaw": -0.52 + 1.01}, 1)
	_tap(KEY_E)
	_feed({"yaw": -1.01}, 1)
	while wh.turning != 0:
		p.step()
	_key(KEY_F, false)
	Input.flush_buffered_events()
	_stand(Vector3(OVERTURN.EDGE - 1.5, -1.0, 0.0))
	_feed({"yaw": 0.2, "pitch": -0.28}, 1)
	await _still("7-hung")
	# onto it with the flip, down it upside down toward the door
	_stand(Vector3(OVERTURN.EDGE - 0.6, 0.0, 0.0))
	_key(KEY_W, true)
	Input.flush_buffered_events()
	for i in 400:
		if p.walker.up.z < 0.0 and p.walker.feet.x > OVERTURN.EDGE + 3.5 * OVERTURN.RUN:
			break
		p.step()
	_key(KEY_W, false)
	Input.flush_buffered_events()
	for i in 40:
		p.step()
	_feed({"pitch": -0.35}, 1)
	await _still("8-on-it")
	print("STILL cost gpu_ms overturn rest %.2f turning %.2f (%d frames)" % [rest, turning / maxi(n, 1), n])

## Him standing at x y z, at his w, facing +x level.
func _stand(at: Vector3) -> void:
	p.walker.place(Vector4(at.x, at.y, at.z, p.walker.feet.w))
	p.step()

func _tap(key: Key) -> void:
	_key(key, true)
	Input.flush_buffered_events()
	p.step()
	_key(key, false)
	Input.flush_buffered_events()

## Intent d as keys and mouse for n ticks through the player.
func _feed(d: Dictionary, n: int) -> void:
	if d.has("pitch") or d.has("yaw"):
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(-d.get("yaw", 0.0) / Player4.MOUSE, -d.get("pitch", 0.0) / Player4.MOUSE)
		Input.parse_input_event(m)
	Input.flush_buffered_events()
	for t in n:
		p.step()

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

## Mean GPU ms of 60 frames as they are.
func _gpu() -> float:
	var s := 0.0
	for i in 60:
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	return s / 60.0

func _still(name: String) -> void:
	p._place()
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	var wh: Wheel4.Wheel = main.room.wheel
	print("STILL %s feet %s up %s angle %.1f rest %d" % [name, p.walker.feet, p.walker.up, rad_to_deg(wh.body.angle), wh.rest])
