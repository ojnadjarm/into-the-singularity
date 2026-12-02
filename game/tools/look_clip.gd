extends Node
## T2248's clip for --write-movie: the raft played by keys and mouse along PATH (he looks about, walks onto the slab,
## holds it and slides to the far ledge, walks off and looks about), a tick a frame, in the look FOURD_LOOK picks; then quit.

const MAIN := preload("res://main.tscn")
const KEYS := {"fwd": [KEY_W, KEY_S], "slide": [KEY_E, KEY_Q], "use": [KEY_F]}
## [intent (yaw, pitch: radians a tick), ticks] parts.
const PATH := [[{"yaw": 0.006}, 150], [{"pitch": 0.006}, 120], [{"yaw": -0.006, "pitch": -0.004}, 150], [{"pitch": -0.002}, 60],
	[{"fwd": 1.0}, 60], [{"pitch": -0.02}, 60], [{"use": true}, 1], [{"use": true, "slide": 1.0, "pitch": 0.01}, 120], [{}, 1],
	[{"fwd": 1.0}, 40], [{"yaw": 0.004, "pitch": 0.003}, 150], [{"yaw": -0.004}, 150], [{"pitch": -0.002}, 138]]
const WARM := 60

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	main.play(Hub.find("raft"))
	var p: Player4 = main.player
	p.set_physics_process(false)
	main.readout.visible = false
	main._card.visible = false
	for i in WARM:
		await RenderingServer.frame_post_draw
	for part in PATH:
		var d: Dictionary = part[0]
		for k in KEYS:
			var v := float(d.get(k, 0.0))
			_key(KEYS[k][0], v > 0.0)
			if KEYS[k].size() > 1:
				_key(KEYS[k][1], v < 0.0)
		for i in part[1]:
			if d.has("pitch") or d.has("yaw"):
				var m := InputEventMouseMotion.new()
				m.relative = Vector2(-d.get("yaw", 0.0) / Player4.MOUSE, -d.get("pitch", 0.0) / Player4.MOUSE)
				Input.parse_input_event(m)
			Input.flush_buffered_events()
			p.step()
			await RenderingServer.frame_post_draw
	print("CLIP feet=%s" % p.walker.feet)
	get_tree().quit()

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
