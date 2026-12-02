extends Node
## T2202 stills to STILL_DIR, first person through the player as the game plays (main.gd): the hand's mark on the bar,
## on the bar held and slid, on the wheel, on the wheel turned once, on the bare bed and on its sprout; each also saved
## with the mark in magenta through the same shader (<name>-mask) so the mark's own pixels can be measured; then quit.
## HAND_NATIVE: rendered at full scale without FSR (the chalk without the upscaler's sharpening).

const MAIN := preload("res://main.tscn")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")
var magenta := Shader.new()

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	if OS.has_environment("HAND_NATIVE"):
		get_viewport().scaling_3d_scale = 1.0
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	magenta.code = Slide4.CUE.code.replace("ALBEDO = COLOR.rgb * (0.8 + 0.2 * hash(tooth * 1.37));", "ALBEDO = vec3(1.0, 0.0, 1.0);")
	assert(magenta.code != Slide4.CUE.code)
	await _shot("bar", 2, [], "1-bar")
	await _shot("bar", 0, [[{"fwd": 1.0}, 2], [{"pitch": -0.45}, 1]], "1-bar-2m")
	await _shot("bar", 2, [[{"use": true, "slide": 1.0}, 20]], "2-bar-held")
	await _shot("unfold", 2, [], "3-wheel")
	await _shot("unfold", 5, [], "4-wheel-turned")
	await _shot("bed", 2, [], "5-bed")
	await _shot("bed", 4, [], "6-sprout")
	get_tree().quit()

## The room played from its start through its path's first n parts and then more, as keys; the still with and without the mark.
func _shot(id: String, n: int, more: Array, name: String) -> void:
	main.play(Hub.find(id))
	p = main.player
	p.set_physics_process(false)
	for part in main.room.path.slice(0, n) + more:
		_feed(part[0], part[1])
	_feed({}, 0)
	p._place()
	await _frames(6)
	_save(name)
	p.hand._mat.shader = magenta
	await _frames(3)
	_save(name + "-mask")
	p.hand._mat.shader = Slide4.CUE
	var e := p.walker.eye()
	var at: Vector3 = p.hand._frame[0] if not p.hand._frame.is_empty() else Vector3.ZERO
	print("STILL %s feet %s offer %s held %s room %s strokes %d eye to mark %.2f m" % [name, p.walker.feet, p.hand.now.kind,
		p.hand.now.held, p.hand.now.room, p.hand._drawn.size(), Vector3(e.x, e.y, e.z).distance_to(at)])

## Intent d as keys and mouse for n ticks through the player (yaw and pitch each tick, as Room4.play).
func _feed(d: Dictionary, n: int) -> void:
	var slide := float(d.get("slide", 0.0))
	_key(KEY_W, d.get("fwd", 0.0) > 0.0)
	_key(KEY_E, slide > 0.0)
	_key(KEY_Q, slide < 0.0)
	_key(KEY_F, d.get("use", false))
	for t in n:
		if d.has("pitch") or d.has("yaw"):
			var m := InputEventMouseMotion.new()
			m.relative = Vector2(-d.get("yaw", 0.0) / Player4.MOUSE, -d.get("pitch", 0.0) / Player4.MOUSE)
			Input.parse_input_event(m)
		Input.flush_buffered_events()
		p.step()
	Input.flush_buffered_events()

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func _frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw

func _save(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
