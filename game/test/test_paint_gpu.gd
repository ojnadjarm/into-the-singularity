extends GutTest
## A3: the paint. A lit wall shows decided strokes with crisp edges, the same pixels a second later; they ride the
## surface when w slides it aside, keep their size on the picture at any distance, and a room's box without an anchor
## has them too (GPU only: tools/gpu-test.sh).

const SIZE := Vector2i(480, 270)
## Pixels across the picture a metre of the wall takes, seen square on from 4 m.
const PX_M := 60.0
## A value step past this starts a new run.
const STEP := 0.03

var view: SubViewport
var cam: Camera3D
var stage: Node3D

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := Look4.dark()
	env.environment.adjustment_enabled = false
	view.add_child(env)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SIZE.y / PX_M
	view.add_child(cam)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.look_at_from_position(Pack4.TO_GODOT * Vector3(1, 1, 4), Vector3.ZERO, Vector3.FORWARD)
	stage = Node3D.new()
	stage.basis = Pack4.TO_GODOT
	view.add_child(stage)
	add_child(view)
	_see(4.0)

func after_all() -> void:
	if view:
		view.free()
	Loft4.slice_at(0.0)

func before_each() -> void:
	if view:
		for c in stage.get_children():
			c.free()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_see(4.0)
		Loft4.slice_at(0.0)

func test_a_lit_wall_is_decided_strokes_and_holds_still() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(_wall(Vector3.ZERO)))
	var a := await _shot()
	var r := _runs(a)
	gut.p("wall: mean run %.1f px, flat share %.2f" % [r[0], r[1]])
	assert_between(r[0], 2.0, 10.0, "strokes a few pixels across")
	assert_gt(r[1], 0.5, "a stroke is one tone: most pixels sit in a flat run")
	for i in 60:
		await RenderingServer.frame_post_draw
	var b := view.get_texture().get_image()
	assert_eq(a.get_data(), b.get_data(), "a second later, the same pixels")

func test_strokes_ride_a_wall_that_w_slides_aside() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	# at w 1 the wall lies 1 m along x: 60 pixels
	stage.add_child(_body(_wall(Vector3(1, 0, 0))))
	var a := await _shot()
	Loft4.slice_at(1.0)
	var b := await _shot()
	assert_between(_runs(a)[0], 2.0, 10.0, "painted")
	var same := 0
	var all := 0
	for y in range(40, SIZE.y - 40, 3):
		for x in range(100, SIZE.x - 160, 3):
			all += 1
			if absf(a.get_pixel(x, y).v - b.get_pixel(x + int(PX_M), y).v) < 0.02:
				same += 1
	gut.p("same after the slide, 60 px along: %d of %d" % [same, all])
	# the rest: stroke borders, drawn a part of a pixel aside
	assert_gt(same, 0.85 * all, "each stroke went with the wall")

func test_strokes_keep_their_size_on_the_picture() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(_wall(Vector3.ZERO)))
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 60.0
	var sizes := []
	for d in [2.0, 5.0, 12.0]:
		_see(d)
		sizes.append(_runs(await _shot())[0])
	gut.p("mean run at 2, 5, 12 m: %s px" % [sizes])
	for s in sizes:
		assert_between(s, 2.0, 10.0, "painted")
	assert_lt(sizes.max(), 2.0 * sizes.min(), "one stroke size on the picture, near or far")

func test_a_rooms_box_is_painted() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(Room4.box_loft("slab", "stone", Vector4(-6, -4, -0.5, -1), Vector4(6, 4, 0, 1))))
	var r := _runs(await _shot())
	gut.p("box: mean run %.1f px, flat share %.2f" % [r[0], r[1]])
	assert_between(r[0], 2.0, 10.0, "strokes a few pixels across")
	assert_gt(r[1], 0.5, "a stroke is one tone")

## The camera d over the wall, looking down on it.
func _see(d: float) -> void:
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(0, 0, d), Vector3.ZERO, Vector3.FORWARD)

func _shot() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

## The middle of the picture, its rows cut into runs of one value (a step over STEP starts the next): the mean run in pixels, the share of pixels
## in runs of 3 or more.
func _runs(img: Image) -> Array:
	var runs := 0
	var flat := 0
	var all := 0
	var x0 := SIZE.x * 3 / 10
	for y in range(SIZE.y * 3 / 10, SIZE.y * 7 / 10, 6):
		var n := 1
		var v := img.get_pixel(x0, y).v
		for x in range(x0 + 1, SIZE.x - x0):
			var p := img.get_pixel(x, y).v
			if absf(p - v) > STEP:
				runs += 1
				flat += n if n >= 3 else 0
				n = 0
				v = p
			n += 1
		runs += 1
		flat += n if n >= 3 else 0
		all += SIZE.x - 2 * x0
	return [float(all) / runs, float(flat) / all]

func _body(lo: Pack4.Loft) -> Loft4:
	var body := Loft4.new()
	body.build(lo)
	Look4.dress(body, "stone")
	body.mesh.surface_get_material(0).set_shader_parameter("albedo", Look4.shown(Color(0.5, 0.5, 0.5)))
	return body

## A wall in the plane z 0, 12 by 8 m, its anchor its own xy; at w 1 it has moved by slide.
func _wall(slide: Vector3) -> Pack4.Loft:
	var lo := Pack4.Loft.new()
	lo.name = "wall"
	lo.material = "stone"
	lo.drawn = true
	lo.ws = PackedFloat32Array([0.0, 1.0])
	lo.span = Vector2(0.0, 1.0)
	var k0 := PackedVector3Array([Vector3(-6, -4, 0), Vector3(6, -4, 0), Vector3(6, 4, 0), Vector3(-6, 4, 0)])
	lo.keys.append(k0)
	lo.keys.append(PackedVector3Array([slide, slide, slide, slide]))
	for p in k0:
		lo.uv.append(Vector2(p.x, p.y))
		lo.uv2.append(Vector2(0, 1))
		lo.part.append(7.0)
	lo.tris = PackedInt32Array([0, 1, 2, 0, 2, 3])
	return lo
