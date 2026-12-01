extends Node
## M10 stills, first person through the player and the input map as the game plays the moths' room (main.gd), to
## STILL_DIR: the shut cell dark, hooded; lamp lit, moths swelling out of the niche; the swarm past the seal (lit); at
## the door hooded, the swarm gone home, the door open. GPU ms with the swarm about his lamp; then quit.

const MAIN := preload("res://main.tscn")
const MOTHS := preload("res://rooms/moths.gd")
## His look toward the niche from the start, and from the door back to it (yaw, pitch).
const NICHE := Vector2(0.42, -0.12)
const BACK := Vector2(2.2, -0.12)
## From a step before the niche.
const NEAR := Vector2(0.8, -0.1)

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main.play(Hub.find("moths"))
	p = main.player
	p.set_physics_process(false)
	var room: Room4 = main.room
	var swarm: Moth4.Swarm = room.swarm
	_feed({"yaw": NICHE.x, "pitch": NICHE.y}, 1)
	await _still("1-dark")
	# a step from the niche, facing it, then the lamp
	_stand(Vector3(MOTHS.X0 + 2.5, 0.1, 0.0), NEAR)
	_tap(KEY_H)
	var t := 0
	while _seen(swarm) < 3 and t < 400:
		p.step()
		t += 1
	for k in 14:
		p.step()
	await _still("2-swell")
	for k in 150:
		p.step()
	await _still("5-about")
	var about := await _gpu()
	# on the way to the door, the swarm about him, then the hood; turned back to the niche
	_stand(Vector3(MOTHS.X0 + 4.7, 0.3, 0.0), Vector2.ZERO)
	for k in 120:
		p.step()
	_tap(KEY_H)
	_feed({"yaw": BACK.x, "pitch": BACK.y}, 1)
	t = 0
	while not room.seal.lit and t < 900:
		p.step()
		t += 1
	for k in 20:
		p.step()
	await _still("3-seal")
	while room.seal.lit and t < 1400:
		p.step()
		t += 1
	_stand(Vector3(MOTHS.X0 + 4.4, 0.0, 0.0), Vector2(0.0, -0.05))
	for k in 10:
		p.step()
	await _still("4-door")
	print("STILL cost gpu_ms swarm about his lamp %.2f" % about)
	get_tree().quit()

## Him standing at x y z, his w, facing +x turned by look (yaw, pitch).
func _stand(at: Vector3, look: Vector2) -> void:
	p.walker.place(Vector4(at.x, at.y, at.z, p.walker.feet.w))
	p.walker.slice.yaw(0.0)
	p.step()
	if look != Vector2.ZERO:
		_feed({"yaw": look.x, "pitch": look.y}, 1)

## Moths the slice cuts.
static func _seen(s: Moth4.Swarm) -> int:
	var n := 0
	for q in s.p:
		n += int(Moth4.shown(q.w - Loft4.w) > 0.0)
	return n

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

## Mean GPU ms of 60 frames, the moths flying a tick a frame.
func _gpu() -> float:
	var s := 0.0
	for i in 60:
		p.step()
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	return s / 60.0

func _still(name: String) -> void:
	p._place()
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	var room: Room4 = main.room
	print("STILL %s feet %s seen %d seal %s door %.2f" % [name, p.walker.feet, _seen(room.swarm), room.seal.lit, room.door.shift])
