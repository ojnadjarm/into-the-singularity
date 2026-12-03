extends RefCounted
## Helpers the still tools share.

## A key pressed or let go, as from the keyboard.
static func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

## Mean GPU ms of vp's next 60 frames as they are.
static func gpu(vp: Viewport) -> float:
	var s := 0.0
	for i in 60:
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	return s / 60.0
