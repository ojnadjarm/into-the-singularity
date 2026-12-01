extends Node
## M9 stills, first person through the player and the input map as the game plays the bed (main.gd), to STILL_DIR:
## the bare bed with its seed, the sprout just planted, a slide on (+1, waist-high), at the gallery's w (+2.2, the
## tree), kata of it (-0.5, nothing), the gallery reached looking back down its boughs. GPU ms at rest before planting and with the tree whole in
## view, and while sliding through it; then quit.

const MAIN := preload("res://main.tscn")
const BED := preload("res://rooms/bed.gd")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main.play(Hub.find("bed"))
	p = main.player
	p.set_physics_process(false)
	_feed({"fwd": 1.0}, BED.new().path[0][1])
	_feed({"pitch": -0.5}, 1)
	await _still("1-bare")
	var bare := await _gpu()
	_feed({"pitch": BED.LOOK + 0.5}, 1)
	_tap(KEY_F)
	_feed({"pitch": -BED.LOOK - 0.5}, 1)
	await _still("2-sprout")
	# aside, by the wall, to see the whole tree as it is along w
	_stand(Vector3(BED.X0 + 0.3, -2.6, 0.0))
	_feed({"yaw": 0.44, "pitch": 0.08}, 1)
	_slide(KEY_E, 1.0)
	await _still("3-plus1")
	var t0 := Time.get_ticks_msec()
	var sliding := await _slide_gpu(KEY_E, 1.2)
	print("STILL slide wall %d ms" % (Time.get_ticks_msec() - t0))
	await _still("4-tree")
	var tree := await _gpu()
	_slide(KEY_Q, -2.7)
	await _still("6-kata")
	# back at the bed, up the boughs onto the gallery, turned to look down them
	_slide(KEY_E, 2.7)
	_stand(Vector3(BED.X0 + 2.92, Sow4.WALK, 0.0))
	_key(KEY_W, true)
	Input.flush_buffered_events()
	while p.walker.feet.x < main.room.bed.boughs[-1].hi.x + 0.45:
		p.step()
	_key(KEY_W, false)
	_feed({"yaw": PI * 0.86, "pitch": -0.5}, 10)
	await _still("5-gallery")
	print("STILL cost gpu_ms bed rest bare %.2f tree %.2f sliding %.2f" % [bare, tree, sliding])
	get_tree().quit()

## Him standing at x y z, at his w, facing +x level.
func _stand(at: Vector3) -> void:
	p.walker.place(Vector4(at.x, at.y, at.z, p.walker.feet.w))
	p.step()

## The slide key held until he has slid dw.
func _slide(key: Key, dw: float) -> void:
	var w0 := p.walker.feet.w
	_key(key, true)
	Input.flush_buffered_events()
	while absf(p.walker.feet.w - w0) < absf(dw) - 1e-4:
		p.step()
	_key(key, false)
	Input.flush_buffered_events()

## Mean GPU ms of the frames of a slide of dw, a tick a frame.
func _slide_gpu(key: Key, dw: float) -> float:
	var w0 := p.walker.feet.w
	_key(key, true)
	Input.flush_buffered_events()
	var s := 0.0
	var n := 0
	while p.walker.feet.w < w0 + dw - 1e-4:
		p.step()
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		n += 1
	_key(key, false)
	Input.flush_buffered_events()
	return s / n

func _tap(key: Key) -> void:
	_key(key, true)
	Input.flush_buffered_events()
	p.step()
	_key(key, false)
	Input.flush_buffered_events()
	p.step()

## Intent d as keys and mouse for n ticks through the player.
func _feed(d: Dictionary, n: int) -> void:
	_key(KEY_W, d.get("fwd", 0.0) > 0.0)
	if d.has("pitch") or d.has("yaw"):
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(-d.get("yaw", 0.0) / Player4.MOUSE, -d.get("pitch", 0.0) / Player4.MOUSE)
		Input.parse_input_event(m)
	Input.flush_buffered_events()
	for t in n:
		p.step()
	_key(KEY_W, false)
	Input.flush_buffered_events()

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
	print("STILL %s feet %s planted %s at %.2f" % [name, p.walker.feet, main.room.bed.planted, main.room.bed.at()])
