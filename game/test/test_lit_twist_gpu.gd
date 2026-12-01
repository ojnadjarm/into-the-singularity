extends GutTest
## The lit loft under a bend (T2158 for M5): a loft is gone where the bent slice passes outside its span, as in the
## unlit cut (GPU only: tools/gpu-test.sh res://test/test_lit_twist_gpu.gd).

const SIZE := Vector2i(480, 270)

var view: SubViewport
var cam: Camera3D

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(Look4.dark())
	cam = Camera3D.new()
	view.add_child(cam)
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in Pack4.read("res://pack/chamber.glb").lofts:
		if lo.name == "lower":
			var body := Loft4.new()
			body.build(lo)
			# the sky's glow: seen with no light
			Look4.dress(body, "sky")
			stage.add_child(body)
			var box := AABB(Loft4.cut(lo, 1.4)[0], Vector3.ZERO)
			for v in Loft4.cut(lo, 1.4):
				box = box.expand(v)
			var c := box.get_center()
			cam.look_at_from_position(Pack4.TO_GODOT * (c + Vector3(0, -8, 4)), Pack4.TO_GODOT * c, Vector3.UP)
	view.add_child(stage)
	add_child(view)

func after_all() -> void:
	Twist4.flat(0.0).show()
	Loft4.slice_at(0.0)
	if view:
		view.free()

func test_a_lit_loft_outside_its_span_under_a_bend_draws_nothing() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_lit_twist_gpu.gd")
		return
	# the lower flight is whole on w 0.85..2.0; a bowl of 0 is a bent slice at its centre's w everywhere
	Loft4.slice_at(1.4)
	Twist4.bowl(Vector4(0, 0, 0, 1.4), 0.0).show()
	var inside := await _lit()
	Twist4.bowl(Vector4(0, 0, 0, 3.0), 0.0).show()
	var outside := await _lit()
	gut.p("lit pixels: bent slice at w 1.4 %d, at w 3.0 %d" % [inside, outside])
	assert_gt(inside, 500, "in its span it is drawn")
	assert_eq(outside, 0, "past its span it is gone")
	Twist4.flat(0.0).show()

## Pixels brighter than black.
func _lit() -> int:
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	var n := 0
	for y in SIZE.y:
		for x in SIZE.x:
			if img.get_pixel(x, y).get_luminance() > 0.02:
				n += 1
	return n
