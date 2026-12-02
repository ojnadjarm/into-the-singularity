extends Node
## A12 stills to STILL_DIR, as the game plays (main.gd): a hall lantern and a room's sconce close up (the sconce's
## flame on four strokes running), his lantern in view lit and hooded, its bars on a wall, the seal awake and asleep;
## GPU ms of the seal room with and without the fittings, flames and seal; then quit.

const MAIN := preload("res://main.tscn")
const SEAL := preload("res://rooms/seal.gd")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")
var free := Camera3D.new()

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	add_child(free)
	free.fov = 40.0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main.readout.visible = false
	main._card.visible = false
	# the hall's lantern nearest his start in the chamber
	_room("chamber")
	var rig: Rig4 = main._stage.get_children().filter(func(n: Node) -> bool: return n is Rig4)[0]
	var start := Vector3(p.walker.feet.x, p.walker.feet.y, p.walker.feet.z)
	var at := Vector3.INF
	for f in rig.data.flames:
		if rig._v(f).distance_to(start) < at.distance_to(start):
			at = rig._v(f)
	print("STILL hall lantern at %s, start %s" % [at, start])
	_look(at + Vector3(0.9, 0.5, -0.12), at + Vector3(0, 0, 0.03))
	await _still("hall-lantern")
	p.camera.make_current()
	await _cost("hall", [rig.get_node("cages"), main.lantern], [main._his])
	_room("seal")
	var s: Vector3 = SEAL.FLAME[0]
	_look(s + Vector3(-0.85, 0.45, -0.1), s + Vector3(0, 0, -0.02))
	for k in 4:
		await _still("sconce-%d" % k, 8)
	_look(s + Vector3(-3.2, 1.3, -0.5), s + Vector3(0.2, 0.4, -0.5))
	free.fov = 70.0
	await _still("sconce-wide")
	free.fov = 40.0
	# his lantern, by a wall of the seal room
	p.camera.make_current()
	free.current = false
	_stand(Vector3(SEAL.X0 + 2.0, 1.6, 0.0), Vector2(1.2, -0.1))
	_tap(KEY_H)
	await _still("his-lit")
	# hooded by the far door's sconce, so the dark iron shows
	_stand(Vector3(s.x - 0.9, s.y + 0.75, 0.0), Vector2(-1.45, 0.05))
	await _still("his-by-flame")
	_tap(KEY_H)
	await _still("his-hooded")
	# the seal: lit, then the slab carried over it
	_room("seal")
	var room: Room4 = main.room
	_feed(room.path[0][0], room.path[0][1])
	_feed({"pitch": -0.75}, 1)
	_feed({}, 30)
	await _still("seal-awake")
	_feed({"pitch": 0.75}, 1)
	for k in range(1, 9):
		_feed(room.path[k][0], room.path[k][1])
	_feed({"pitch": -0.75}, 1)
	_feed({}, 60)
	await _still("seal-asleep")
	get_tree().quit()

func _room(id: String) -> void:
	main.play(Hub.find(id) if id != "chamber" else Hub.find(""))
	p = main.player
	p.set_physics_process(false)
	p.camera.make_current()
	main.readout.visible = false
	main._card.visible = false

## The free camera at from looking at to (pack).
func _look(from: Vector3, to: Vector3) -> void:
	free.look_at_from_position(Pack4.TO_GODOT * from, Pack4.TO_GODOT * to, Vector3.UP)
	free.make_current()

## Him at feet (pack), looking yaw and pitch from where he looked.
func _stand(feet: Vector3, look: Vector2) -> void:
	p.walker.place(Vector4(feet.x, feet.y, feet.z, p.walker.feet.w))
	_feed({"yaw": look.x, "pitch": look.y}, 1)

func _tap(code: Key) -> void:
	_key(code, true)
	Input.flush_buffered_events()
	p.step()
	_key(code, false)
	Input.flush_buffered_events()
	p.step()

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

## Prints the GPU ms of parts and of lights' projectors: median with, without the projectors, without all, in short turns.
func _cost(where: String, parts: Array, lights: Array) -> void:
	var tex := lights.map(func(l: Light3D) -> Texture2D: return l.light_projector)
	var ms := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for turn in 40:
		for state in 3:
			for i in lights.size():
				lights[i].light_projector = tex[i] if state == 0 else null
			for n in parts:
				n.visible = state < 2
			for i in 16:
				await RenderingServer.frame_post_draw
				if i >= 6:
					ms[state].append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	var mid := ms.map(func(m: PackedFloat32Array) -> float:
		m.sort()
		return m[m.size() / 2])
	print("STILL %s gpu_ms with %.2f, no projector %.2f, without %.2f" % [where, mid[0], mid[1], mid[2]])

func _still(name: String, frames := 20) -> void:
	p._place()
	for i in frames:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s" % name)
