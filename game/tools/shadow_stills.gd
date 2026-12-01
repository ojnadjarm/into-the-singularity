extends Node
## M8 stills, first person through the player and the input map as the game plays the seal room (main.gd), to
## STILL_DIR: the flight's shadow on the empty floor at w 0, one slide on the flight on it, the seal lit and its door
## shut, then the slab carried to 1.2 and its shadow on the seal, the door gone. GPU ms in the room with its twins
## casting and without, at rest and sliding; then quit.

const MAIN := preload("res://main.tscn")
const SEAL := preload("res://rooms/seal.gd")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main.play(Hub.find("seal"))
	p = main.player
	p.set_physics_process(false)
	var room: Room4 = main.room
	# at the door of the room: to the left, the teeth of a shadow on an empty floor
	_feed({}, 2)
	_feed({"yaw": 0.3, "pitch": -0.22}, 1)
	await _still("1-shadow")
	_feed({"slide": 1.0}, 60)
	_feed({}, 10)
	await _still("2-flight")
	_feed({"slide": -1.0}, 60)
	_feed({"yaw": -0.3, "pitch": 0.22}, 1)
	# the path: up to the seal, to the slab at 2.6, carried to 1.2, back to 0
	_feed(room.path[0][0], room.path[0][1])
	_feed({"pitch": -0.22}, 1)
	_feed({}, 10)
	await _still("3-seal-lit")
	_feed({"pitch": 0.22}, 1)
	for k in range(1, 9):
		_feed(room.path[k][0], room.path[k][1])
	_feed({"pitch": -0.22}, 1)
	_feed({}, 10)
	await _still("4-seal-shaded")
	var on := await _gpu()
	var sliding := await _sliding()
	for t in Shade4._one._twins:
		t[1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Light4.stir += 1
	var off := await _gpu()
	var sliding_off := await _sliding()
	print("STILL twins %d; gpu_ms rest with twins %.2f without %.2f; sliding with %.2f without %.2f" % [Shade4._one._twins.size(),
		on, off, sliding, sliding_off])
	get_tree().quit()

## Intent d as keys and mouse for n ticks through the player.
func _feed(d: Dictionary, n: int) -> void:
	_key(KEY_W, d.get("fwd", 0.0) > 0.0)
	_key(KEY_E, d.get("slide", 0.0) > 0.0)
	_key(KEY_Q, d.get("slide", 0.0) < 0.0)
	_key(KEY_F, d.get("use", false))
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

## Mean GPU ms of 60 frames with the slice moving every frame (shadows drawn again), back where it was.
func _sliding() -> float:
	var w := Loft4.w
	var s := 0.0
	for i in 60:
		Loft4.slice_at(w + 0.3 * sin(i * 0.2))
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	Loft4.slice_at(w)
	return s / 60.0

func _still(name: String) -> void:
	p._place()
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s feet %s seal lit %s door %.2f slab %.2f twins shown %d" % [name, p.walker.feet, main.room.seal.lit,
		main.room.door.shift, main.room.slab.shift, Shade4._one.count() if Shade4._one else -1])
