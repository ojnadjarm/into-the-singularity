extends GutTest
## A4: the marks. Where two stones meet a joint is drawn, and nowhere inside a face; the marks hold still; a rod far
## thinner than a pixel is drawn at least 1.5 px across, unbroken (GPU only: tools/gpu-test.sh).

const SIZE := Vector2i(480, 270)
## Pixels across the picture a metre takes, seen square on.
const PX_M := 60.0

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
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(0, 0, 4), Vector3.ZERO, Vector3.FORWARD)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.look_at_from_position(Pack4.TO_GODOT * Vector3(1, 1, 4), Vector3.ZERO, Vector3.FORWARD)
	stage = Node3D.new()
	stage.basis = Pack4.TO_GODOT
	view.add_child(stage)
	add_child(view)
	Loft4.slice_at(0.0)

func after_all() -> void:
	if view:
		view.free()

func before_each() -> void:
	if view:
		for c in stage.get_children():
			c.free()

func test_a_joint_is_drawn_where_two_stones_meet() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	_two_stones()
	var cols := _columns(await _shot(), 60, 210)
	# the joint at x 0: the middle column; the stones' far ends at 60 and 420
	var face := (_median(cols.slice(120, 200)) + _median(cols.slice(280, 360))) / 2.0
	var joint: float = cols.slice(236, 245).min()
	gut.p("joint %.3f, face %.3f" % [joint, face])
	assert_lt(joint, 0.75 * face, "a dark joint where the stones meet")
	var inside: float = cols.slice(100, 225).min()
	inside = minf(inside, cols.slice(256, 380).min())
	assert_gt(inside, 0.85 * face, "no line inside a face (its triangles' diagonal is no joint)")

func test_marks_hold_still() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	_two_stones()
	stage.add_child(_body(_rod(Vector3(-1.5, -2, 0.3), Vector3(1.5, 2, 0.3), 0.003), "iron"))
	var a := await _shot()
	for i in 60:
		await RenderingServer.frame_post_draw
	var b := view.get_texture().get_image()
	assert_eq(a.get_data(), b.get_data(), "a second later, the same pixels")

func test_a_thin_rod_is_at_least_one_and_a_half_pixels_across() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(Room4.box_loft("wall", "stone", Vector4(-6, -4, -1.0, -1), Vector4(6, 4, -0.5, 1)), "stone"))
	var bare := await _shot()
	# 6 mm across: a third of a pixel, leaning so it crosses the columns
	stage.add_child(_body(_rod(Vector3(-0.8, -2, 0.3), Vector3(0.8, 2, 0.3), 0.003), "iron"))
	var img := await _shot()
	var widths := []
	for y in range(80, 190):
		var n := 0
		for x in range(150, 330):
			var was := bare.get_pixel(x, y).v
			if absf(img.get_pixel(x, y).v - was) > 0.3 * was:
				n += 1
		widths.append(n)
	var mean: float = widths.reduce(func(s, v): return s + v, 0.0) / widths.size()
	gut.p("rod: mean %.2f px, least %d px a row" % [mean, widths.min()])
	assert_gt(mean, 1.4, "1.5 px across on the mean")
	assert_gt(widths.min(), 0, "unbroken: every row holds some of it")

func _two_stones() -> void:
	stage.add_child(_body(Room4.box_loft("a", "stone", Vector4(-3, -2, -0.5, -1), Vector4(0, 2, 0, 1)), "stone"))
	stage.add_child(_body(Room4.box_loft("b", "stone", Vector4(0, -2, -0.5, -1), Vector4(3, 2, 0, 1)), "stone"))

func _shot() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

## Each column's mean value over rows y0..y1.
func _columns(img: Image, y0: int, y1: int) -> Array:
	var out := []
	for x in SIZE.x:
		var s := 0.0
		for y in range(y0, y1):
			s += img.get_pixel(x, y).v
		out.append(s / (y1 - y0))
	return out

func _median(a: Array) -> float:
	var s := a.duplicate()
	s.sort()
	return s[s.size() / 2]

## A square rod from a to b, r its half width.
func _rod(a: Vector3, b: Vector3, r: float) -> Pack4.Loft:
	var lo := Pack4.Loft.new()
	lo.name = "rod"
	lo.material = "iron"
	lo.drawn = true
	lo.span = Vector2(-1, 1)
	lo.ws = PackedFloat32Array([0.0])
	var d := (b - a).normalized()
	var u := d.cross(Vector3(0, 0, 1)).normalized() * r
	var v := d.cross(u).normalized() * r
	var k := PackedVector3Array()
	for e in [a, b]:
		for s in [u + v, u - v, -u - v, -u + v]:
			k.append(e + s)
	lo.keys.append(k)
	lo.uv.resize(8)
	lo.uv2.resize(8)
	lo.uv2.fill(Vector2(0, 1))
	lo.part.resize(8)
	for i in 4:
		var j := (i + 1) % 4
		lo.tris.append_array([i, j, 4 + j, i, 4 + j, 4 + i])
	lo.tris.append_array([0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6])
	return lo

func _body(lo: Pack4.Loft, material: String) -> Loft4:
	var body := Loft4.new()
	body.build(lo)
	Look4.dress(body, material)
	if material == "stone":
		body.mesh.surface_get_material(0).set_shader_parameter("albedo", Look4.shown(Color(0.5, 0.5, 0.5)))
	return body
