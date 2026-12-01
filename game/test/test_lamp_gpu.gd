extends GutTest
## M2b (T2162): the lamp's dust draws the lower flight's shape, its nosings brighter than its faces, and bends with a
## twist (GPU only: tools/gpu-test.sh res://test/test_lamp_gpu.gd).

const SIZE := Vector2i(640, 360)

var view: SubViewport
var cam: Camera3D
var lo: Pack4.Loft
var lamp: Lamp4
var dust: MeshInstance3D

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	view = SubViewport.new()
	view.size = SIZE
	# the dust at the test's own pixels: the game's 3D scale (project.godot) would draw it at 480x270
	view.scaling_3d_scale = 1.0
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(Look4.dark())
	cam = Camera3D.new()
	view.add_child(cam)
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for l in Pack4.read("res://pack/chamber.glb").lofts:
		if l.name == "lower":
			lo = l
	var body := Loft4.new()
	body.build(lo)
	var light := Look4.lamp(0.85, 60.0)
	lamp = light.get_child(0)
	dust = lamp.dust_of(lo, body)
	stage.add_child(dust)
	view.add_child(stage)
	add_child(view)
	# in front of the flight and above it, the lamp at his eye
	cam.look_at_from_position(Pack4.TO_GODOT * (_box(0).get_center() + Vector3(2.5, 0, 1.5)), Pack4.TO_GODOT * _box(5).get_center(), Vector3.UP)
	light.position = cam.position
	view.add_child(light)

func after_all() -> void:
	Twist4.flat(0.0).show()
	Loft4.slice_at(0.0)
	if view:
		view.free()

## Step i's box (pack xyz).
func _box(i: int) -> AABB:
	var c := Loft4.cut(lo, lo.span.x)
	var b := AABB(c[lo.tris[36 * i]], Vector3.ZERO)
	for v in range(36 * i, 36 * (i + 1)):
		b = b.expand(c[lo.tris[v]])
	return b

## The slice at w, the lamp's dust shown there; the frame.
func _frame(w: float) -> Image:
	Loft4.slice_at(w)
	lamp._process(0.0)
	for i in 4:
		await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

## The brightest luminance within r px of pack point p.
func _peak(img: Image, p: Vector3, r := 2) -> float:
	var s := cam.unproject_position(Pack4.TO_GODOT * p)
	var m := 0.0
	for y in range(int(s.y) - r, int(s.y) + r + 1):
		for x in range(int(s.x) - r, int(s.x) + r + 1):
			if x >= 0 and y >= 0 and x < SIZE.x and y < SIZE.y:
				m = maxf(m, img.get_pixel(x, y).get_luminance())
	return m

## Pixels brighter than black.
func _lit(img: Image) -> int:
	var n := 0
	for y in SIZE.y:
		for x in SIZE.x:
			if img.get_pixel(x, y).get_luminance() > 0.02:
				n += 1
	return n

func test_the_nosings_shine_brighter_than_the_risers_and_the_flights_sides() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_lamp_gpu.gd")
		return
	var img := await _frame(0.75)
	var edge := 0.0
	var face := 0.0
	var n := 0
	for i in range(1, 6):
		var b := _box(i)
		var top := b.end.z
		var front := b.end.x
		for y in [0.25, 0.5, 0.75]:
			var at: float = b.position.y + y * b.size.y
			edge += _peak(img, Vector3(front, at, top))
			# the riser's middle, between this nosing and the one below
			face += _peak(img, Vector3(front, at, top - 0.1), 1)
			n += 1
	edge /= n
	face /= n
	gut.p("nosing peak %.4f, riser peak %.4f" % [edge, face])
	assert_gt(edge, 0.03, "the nosings show")
	assert_gt(edge, 3.0 * face, "the nosings over the riser between them")

func test_the_dust_bends_with_a_twist() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_lamp_gpu.gd")
		return
	await _frame(0.75)
	dust.visible = true
	# a bowl of 0: a bent slice at its centre's w everywhere; in the span the flight is whole, its dust gone
	Twist4.bowl(Vector4(0, 0, 0, 1.4), 0.0).show()
	var inside := _lit(await _frame(0.75))
	Twist4.bowl(Vector4(0, 0, 0, 0.75), 0.0).show()
	var beside := _lit(await _frame(0.75))
	Twist4.flat(0.0).show()
	gut.p("dust pixels: bent slice at w 1.4 %d, at w 0.75 %d" % [inside, beside])
	assert_eq(inside, 0, "whole there: the body, not its dust")
	assert_gt(beside, 300, "beside it: its dust")
