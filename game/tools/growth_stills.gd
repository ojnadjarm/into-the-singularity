extends Node
## A11 stills, first person through the player and the input map as the game plays (main.gd), to STILL_DIR: the thicket
## by the flames' light, caught leaving by his lamp, a root where it leaves the wall, the bridge; the tree Sow plants at
## w 0, 1, 2.2 and 3 and its boughs close; GPU ms at rest in each; then quit. GROWTH=thicket or bed: that room alone.

const MAIN := preload("res://main.tscn")
const THICKET := preload("res://rooms/thicket.gd")
const BED := preload("res://rooms/bed.gd")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")
var only := OS.get_environment("GROWTH")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if only != "bed":
		await _thicket()
	if only != "thicket":
		await _bed()
	get_tree().quit()

func _thicket() -> void:
	main.play(Hub.find("thicket"))
	p = main.player
	p.set_physics_process(false)
	_study()
	_feed({}, 1)
	_stand(Vector3(THICKET.X0, 0, 0))
	_feed({}, 30)
	_look(0.0, -0.04)
	await _still("thicket-1-flame")
	var rest := await _gpu()
	_tap(KEY_H)
	_feed({}, 17)
	await _still("thicket-2-leaving")
	_tap(KEY_H)
	_feed({}, 90)
	# close: where the first roots leave the wall, by the flame behind him
	_stand(Vector3(THICKET.X0 + 1.25, -0.25, 0))
	_look(0.3, -0.05)
	await _still("thicket-3-loupe")
	_stand(Vector3(THICKET.X0 + 5.6, 0, 0))
	_look(0.0, -0.3)
	await _still("thicket-4-bridge")
	print("STILL cost gpu_ms thicket rest %.2f" % rest)

func _bed() -> void:
	main.play(Hub.find("bed"))
	_at = Vector2.ZERO
	p = main.player
	p.set_physics_process(false)
	_study()
	_feed({"fwd": 1.0}, BED.new().path[0][1])
	_look(0.0, BED.LOOK)
	_tap(KEY_F)
	_look(0.0, -0.6)
	await _still("tree-0-sprout")
	_stand(Vector3(BED.X0 + 2.2, -1.6, 0.0))
	_look(0.7, -0.38)
	_slide(KEY_E, 1.0)
	await _still("tree-1-sapling")
	_stand(Vector3(BED.X0 + 0.6, -2.0, 0.0))
	_look(0.5, 0.12)
	_slide(KEY_E, 1.2)
	await _still("tree-2-tree")
	var rest := await _gpu()
	_slide(KEY_E, 0.8)
	_look(0.5, 0.5)
	await _still("tree-3-crown")
	# close: its foot and first boughs at the gallery's w
	_slide(KEY_Q, -0.8)
	_stand(Vector3(BED.X0 + 2.7, -1.7, 0.0))
	_look(0.82, -0.3)
	await _still("tree-4-loupe")
	print("STILL cost gpu_ms bed tree %.2f" % rest)

var _at := Vector2.ZERO

## His look turned to yaw, pitch (from the way he came in).
func _look(yaw: float, pitch: float) -> void:
	# level first: a turn while he looks up or down rolls him
	_feed({"pitch": -_at.y}, 1)
	_feed({"yaw": yaw - _at.x}, 1)
	_feed({"pitch": pitch}, 1)
	_at = Vector2(yaw, pitch)

## A study light at his eye when GROWTH_STUDY gives its energy, for loupes of the form alone: never in the game.
func _study() -> void:
	if OS.get_environment("GROWTH_STUDY") == "":
		return
	var l := OmniLight3D.new()
	l.omni_range = 14.0
	l.light_energy = float(OS.get_environment("GROWTH_STUDY"))
	l.position = Vector3(0.5, 0.4, 0.0)
	get_viewport().get_camera_3d().add_child(l)

## Him standing at x y z, at his w.
func _stand(at: Vector3) -> void:
	p.walker.place(Vector4(at.x, at.y, at.z, p.walker.feet.w))
	_at = Vector2.ZERO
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
	print("STILL %s feet %s" % [name, p.walker.feet])
