extends Node
## A13 stills to STILL_DIR, first person through the player as the game plays (main.gd): the moths at the flue, one
## moth entering the slice in 4 frames (STILL moth lines give its pixel), the swarm about his lamp; the slide cue in
## the slide room; the blink rim shut, open ana, open kata. Moth view CPU us a frame and GPU ms; then quit.

const MAIN := preload("res://main.tscn")
const MOTHS := preload("res://rooms/moths.gd")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await _moths()
	await _slide()
	await _blink()
	get_tree().quit()

func _moths() -> void:
	main.play(Hub.find("moths"))
	p = main.player
	p.set_physics_process(false)
	var swarm: Moth4.Swarm = main.room.swarm
	_stand(Vector3(MOTHS.X0 + 2.5, 0.1, 0.0), Vector2(0.8, -0.1))
	_tap(KEY_H)
	var t := 0
	while _seen(swarm) < 3 and t < 400:
		p.step()
		t += 1
	for k in 40:
		p.step()
	await _still("1-flue")
	# one moth, frozen, as the slice comes to its w: a point, then swelling
	var view: Moth4.View = _of(Moth4)._view
	var i := _central(swarm)
	var q := swarm.p[i]
	swarm.was[i] = q
	for k in 4:
		Loft4.slice_at(q.w + Moth4.DEPTH * [0.975, 0.9, 0.7, 0.0][k])
		await _frames(3)
		_save("2-enter-%d" % k)
		var at := p.camera.unproject_position(Pack4.TO_GODOT * Vector3(q.x, q.y, q.z))
		print("STILL moth %d frame %d px %.0f %.0f share %.2f" % [i, k, at.x, at.y, Moth4.shown(q.w - Loft4.w)])
	p._place()
	for k in 150:
		p.step()
	await _still("3-about")
	var us := 0
	for k in 120:
		var t0 := Time.get_ticks_usec()
		view._process(1.0 / 60.0)
		us += Time.get_ticks_usec() - t0
	var gpu := await _gpu()
	print("STILL cost moth view us a frame %.1f; gpu_ms swarm about his lamp %.2f" % [us / 120.0, gpu])

func _slide() -> void:
	main.play(Hub.find("slide"))
	p = main.player
	p.set_physics_process(false)
	_feed({"pitch": -0.75}, 2)
	await _still("4-cue")
	_key(KEY_E, true)
	_feed({}, 30)
	_key(KEY_E, false)
	_feed({"yaw": 0.6}, 4)
	await _still("5-cue-turned")

func _blink() -> void:
	main.play(Hub.find("blink"))
	p = main.player
	p.set_physics_process(false)
	_feed({}, 10)
	_key(KEY_SPACE, true)
	for k in 4:
		_wheel()
	_feed({}, 1)
	await _still("6-rim-shut")
	_key(KEY_E, true)
	_feed({}, 50)
	_key(KEY_E, false)
	await _still("7-rim-ana")
	_key(KEY_SPACE, false)
	_feed({}, 1)
	_feed({"fwd": 1.0}, 140)
	_key(KEY_SPACE, true)
	_key(KEY_Q, true)
	_feed({}, 50)
	_key(KEY_Q, false)
	await _still("8-rim-kata")
	_key(KEY_SPACE, false)
	_feed({}, 1)

## The moth nearest the middle of his view that the slice cuts whole.
func _central(s: Moth4.Swarm) -> int:
	var best := 0
	var d := INF
	var mid := get_viewport().get_visible_rect().size / 2.0
	for i in s.p.size():
		var g := Pack4.TO_GODOT * Vector3(s.p[i].x, s.p[i].y, s.p[i].z)
		if p.camera.is_position_behind(g) or Moth4.shown(s.p[i].w - Loft4.w) < 0.8:
			continue
		var e := p.camera.unproject_position(g).distance_to(mid) + 300.0 * p.camera.global_position.distance_to(g)
		if e < d:
			d = e
			best = i
	return best

func _of(kind: Variant) -> Mechanic4:
	for m in p.mechanics:
		if is_instance_of(m, kind):
			return m
	return null

## Him standing at x y z, his w, facing +x turned by look (yaw, pitch).
func _stand(at: Vector3, look: Vector2) -> void:
	p.walker.place(Vector4(at.x, at.y, at.z, p.walker.feet.w))
	p.walker.slice.yaw(0.0)
	p.step()
	_feed({"yaw": look.x, "pitch": look.y}, 1)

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

static func _wheel() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	Input.parse_input_event(e)

## Mean GPU ms of 60 frames, a tick a frame.
func _gpu() -> float:
	var s := 0.0
	for i in 60:
		p.step()
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	return s / 60.0

func _frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw

func _save(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])

func _still(name: String) -> void:
	p._place()
	await _frames(6)
	_save(name)
	var blink: Blink4 = _of(Blink4)
	var held := "held %s dial %.2f open %s" % [blink.held, blink.dial, Blink4.open(p.walker, blink.dial)] if blink else ""
	print("STILL %s feet %s slice_w %.2f %s" % [name, p.walker.feet, Loft4.w, held])
