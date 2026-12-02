extends Node
## First-person stills of the blink room through the player and the input map, to STILL_DIR: before, a blink held into
## rock (refused), the preview held at dial 2, after landing; GPU ms at rest and held, CPU us of a held tick; then quit.

const ROOM := preload("res://rooms/blink.gd")

var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	var room: Room4 = ROOM.new()
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	var lofts: Array = Pack4.read("res://pack/chamber.glb").lofts.filter(func(lo: Pack4.Loft) -> bool: return lo.drawn)
	for lo in lofts + ROOM.lofts():
		var body := Loft4.new()
		body.build(lo)
		stage.add_child(body)
	add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	p = Player4.new(room.space(), room.start)
	p.walker.slice.yaw(room.heading)
	p.walker.slice.look(-0.3)
	p.set_physics_process(false)
	add_child(p)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_feed([], 30)
	await _still("1-before")
	var rest := await _gpu()
	_key(KEY_SPACE, true)
	for n in 4:
		_wheel()
	_feed([], 1)
	await _still("4-refused")
	_key(KEY_SPACE, false)
	_feed([], 1)
	print("STILL refused: events %s feet %s" % [p.walker.events, p.walker.feet])
	_key(KEY_SPACE, true)
	_key(KEY_E, true)
	_feed([], 50)
	_key(KEY_E, false)
	_feed([], 1)
	await _still("2-preview")
	var held := await _gpu()
	var t0 := Time.get_ticks_usec()
	_feed([], 100)
	var tick := (Time.get_ticks_usec() - t0) / 100.0
	_key(KEY_SPACE, false)
	_feed([], 1)
	var t1 := Time.get_ticks_usec()
	_feed([], 100)
	var tick_rest := (Time.get_ticks_usec() - t1) / 100.0
	await _still("3-after")
	print("STILL cost gpu_ms rest %.2f held %.2f; player tick us held %.0f rest %.0f" % [rest, held, tick, tick_rest])
	get_tree().quit()

func _feed(_k: Array, ticks: int) -> void:
	Input.flush_buffered_events()
	for t in ticks:
		p.step()

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

static func _wheel() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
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
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s feet %s slice_w %.2f" % [name, p.walker.feet, Loft4.w])
