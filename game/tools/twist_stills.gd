extends Node
## First-person stills of the twist room through the player and the input map, to STILL_DIR, from one place half a metre
## before the bore: level, staked and slid ana 3 (G, E), the bowl tipped ana (R + E); GPU ms of the room and of the
## chamber at the L0 start, level and under a bowl of 0.4; CPU us of a tick on the bend; then quit.

const ROOM := preload("res://rooms/twist.gd")
const CHAMBER := Vector4(7.6, -8.5, -4.6, 0.0)

var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	var room: Room4 = ROOM.new()
	var stage := _stage(ROOM.lofts())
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
	p.walker.slice.look(-0.4)
	p.set_physics_process(false)
	add_child(p)
	var tw: Twist4
	for m in p.mechanics:
		if m is Twist4:
			tw = m
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_feed([KEY_W], 25)
	_feed([], 1)
	await _still("1-flat")
	var room_flat := await _gpu()
	_feed([KEY_G], 1)
	_feed([KEY_E], 150)
	_feed([], 1)
	await _still("2-staked")
	var room_bent := await _gpu()
	print("STILL staked at %s wb %.2f" % [tw.stake, tw.wb])
	_feed([KEY_G], 1)
	_feed([KEY_R, KEY_E], 60)
	await _still("3-bowl")
	print("STILL bowl k %.2f" % tw.k)
	_feed([KEY_R], 1)
	# a tick on the bend: staked again, walking
	_feed([], 60)
	_feed([KEY_G], 1)
	_feed([], 1)
	var t0 := Time.get_ticks_usec()
	_feed([KEY_W], 30)
	var tick := (Time.get_ticks_usec() - t0) / 30.0
	print("STILL ridden tick feet %s" % p.walker.feet)
	stage.free()
	p.free()
	# the chamber, from the L0 start facing the flight
	_stage(Pack4.read("res://pack/chamber.glb").lofts.filter(func(lo: Pack4.Loft) -> bool: return lo.drawn))
	var sp := Player4.new(Space4.read("res://pack/chamber.json"), CHAMBER)
	sp.walker.slice.yaw(PI)
	sp.set_physics_process(false)
	add_child(sp)
	sp._place()
	Loft4.slice_at(0.0)
	Twist4.flat(0.0).show()
	var ch_flat := await _gpu()
	await _save("4-chamber-flat")
	Twist4.bowl(CHAMBER, 0.4).show()
	var ch_bent := await _gpu()
	await _save("5-chamber-bowl")
	Twist4.flat(0.0).show()
	print("STILL cost gpu_ms room level %.2f staked %.2f; chamber level %.2f bowl 0.4 %.2f; ridden tick us %.0f" % [room_flat, room_bent, ch_flat, ch_bent, tick])
	get_tree().quit()

func _stage(lofts: Array) -> Node3D:
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in lofts:
		var body := Loft4.new()
		body.build(lo)
		stage.add_child(body)
	add_child(stage)
	return stage

## These keys down (the rest up) for some ticks.
func _feed(keys: Array, ticks: int) -> void:
	for k in [KEY_W, KEY_E, KEY_G, KEY_R]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = keys.has(k)
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	for t in ticks:
		p.step()

## Mean GPU ms of 60 frames as they are.
func _gpu() -> float:
	var s := 0.0
	for i in 60:
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	return s / 60.0

func _still(name: String) -> void:
	p._place()
	await _save(name)
	print("STILL %s feet %s" % [name, p.walker.feet])

func _save(name: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
