extends Node
## M2 stills: first person in the dressed chamber on the L0 route, slid ana toward the lower flight until its dust
## shows (w STILL_W, default 0.76), the lamp on, off and without its dust; the flight's screen box mean and GPU ms of each, to STILL_DIR.

const MAIN := preload("res://main.tscn")
const KEYS := preload("res://test/test_player.gd")

var main: Node
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	var p: Player4 = main.player
	p.set_physics_process(false)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var at := float(OS.get_environment("STILL_W")) if OS.has_environment("STILL_W") else 0.76
	KEYS.feed(p, [{"slide": 1.0}, roundi(at / (Walker4.SLIDE / 60.0))])
	KEYS.feed(p, [{}, 1])
	var box := _box(p.camera)
	var on := await _shot("on", box)
	main.lamp.on = false
	var off := await _shot("off", box)
	main.lamp.on = true
	# the lamp's light without its dust: no body lies within so short a reach
	main.lamp.reach = 0.001
	var bare := await _shot("bare", box)
	main.lamp.reach = 0.3
	KEYS.feed(p, [{"slide": 1.0}, 10])
	KEYS.feed(p, [{}, 1])
	await _shot("whole", box)
	print("STILL box %s mean on %.4f off %.4f bare %.4f gpu_ms on %.2f off %.2f bare %.2f" % [box, on[0], off[0], bare[0], on[1], off[1], bare[1]])
	get_tree().quit()

## The lower flight's screen box, from its cut where it is first whole.
func _box(cam: Camera3D) -> Rect2:
	var lo: Pack4.Loft
	for l in Pack4.read("res://pack/chamber.glb").lofts:
		if l.name == "lower":
			lo = l
	var r := Rect2()
	var first := true
	for v in Loft4.cut(lo, lo.span.x):
		var s := cam.unproject_position(Pack4.TO_GODOT * v)
		r = Rect2(s, Vector2.ZERO) if first else r.expand(s)
		first = false
	return r.intersection(Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size))

## The frame saved as NAME.png; its mean luminance in box and its mean GPU ms over 60 frames.
func _shot(name: String, box: Rect2) -> Array:
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	var s := 0.0
	var n := 0
	for y in range(int(box.position.y), int(box.end.y), 4):
		for x in range(int(box.position.x), int(box.end.x), 4):
			s += img.get_pixel(x, y).get_luminance()
			n += 1
	var gpu := 0.0
	for i in 60:
		await RenderingServer.frame_post_draw
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print("STILL %s w %.3f slice %.3f" % [name, main.player.walker.feet.w, Loft4.w])
	return [s / maxi(n, 1), gpu / 60.0]
