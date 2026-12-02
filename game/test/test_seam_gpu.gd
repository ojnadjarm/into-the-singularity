extends GutTest
## A10: the seam. A body in its span is the picture it was (test/fixtures/seam: SEAM_GOLDEN=1 writes them); past a
## square end its seam crosses it, ochre at the ana end and blue at the kata end, and its strokes go one by one; it
## holds still at rest; its cost on the bar room sliding (GPU only: tools/gpu-test.sh).

const SIZE := Vector2i(480, 270)
const PX_M := 60.0
const GOLDEN := "res://test/fixtures/seam/"
## Ochre and blue, degrees of hue.
const OCHRE := Vector2(15, 50)
const BLUE := Vector2(195, 235)
## The seam's width on the picture: 1.5 to 3 px at 1080p is 1.1 to 2.3 px drawn (3D scale 0.75).
const WIDTH := Vector2(1.1, 2.3)
const COST_MS := 0.3
const BAR := preload("res://rooms/bar.gd")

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
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(0, 0, 4), Vector3.ZERO, Vector3.FORWARD)

func after_all() -> void:
	if view:
		view.free()
	Loft4.slice_at(0.0)
	Twist4.flat(0.0).show()

func before_each() -> void:
	if view:
		for c in stage.get_children():
			c.free()
		Loft4.slice_at(0.0)

func test_in_its_span_a_body_is_the_picture_it_was() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	var shots := {"still_mid": [Vector3.ZERO, 0.5], "still_end": [Vector3.ZERO, 1.0], "moving_mid": [Vector3(1, 0, 0), 0.4],
		"moving_end": [Vector3(1, 0, 0), 0.0]}
	for id in shots:
		for c in stage.get_children():
			c.free()
		stage.add_child(_body(_wall(shots[id][0])))
		Loft4.slice_at(shots[id][1])
		var img := await _shot()
		img.convert(Image.FORMAT_RGB8)
		var path: String = GOLDEN + id + ".png"
		if OS.has_environment("SEAM_GOLDEN"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GOLDEN))
			img.save_png(ProjectSettings.globalize_path(path))
		var was := Image.load_from_file(ProjectSettings.globalize_path(path))
		assert_not_null(was, "%s: its golden" % id)
		if was:
			was.convert(Image.FORMAT_RGB8)
			assert_gt(_lit(img), 20000, "%s: drawn" % id)
			assert_eq(img.get_data(), was.get_data(), "%s: the pixels before the seam" % id)

func test_past_an_end_its_strokes_go_one_by_one() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(_wall(Vector3.ZERO)))
	Loft4.slice_at(0.5)
	var whole := _lit(await _shot())
	for end in [[1.0, 1.0, "ana"], [0.0, -1.0, "kata"]]:
		Loft4.slice_at(end[0] + 0.1 * end[1])
		var some := _lit(await _shot())
		Loft4.slice_at(end[0] + 0.3 * end[1])
		var none := _lit(await _shot())
		gut.p("%s end: whole %d px, 0.1 past %d (%.0f %%), 0.3 past %d" % [end[2], whole, some, 100.0 * some / whole, none])
		assert_between(float(some) / whole, 0.2, 0.8, "0.1 past the %s end some of it is left" % end[2])
		assert_eq(none, 0, "0.3 past the %s end none" % end[2])

func test_the_seam_is_ochre_at_the_ana_end_and_blue_at_the_kata_end() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(_wall(Vector3.ZERO)))
	for end in [[1.06, OCHRE, "ana"], [-0.06, BLUE, "kata"]]:
		Loft4.slice_at(end[0])
		var b := _band(await _shot())
		gut.p("%s end: seam %d px, hue %.0f, %.2f px wide" % [end[2], b[0], b[1], b[2]])
		assert_gt(b[0], 100, "a seam at the %s end" % end[2])
		assert_between(b[1], end[1].x, end[1].y, "its hue at the %s end" % end[2])
		assert_between(b[2], WIDTH.x, WIDTH.y, "its width at the %s end" % end[2])

func test_on_a_bent_slice_the_seam_lies_where_the_bend_leaves_the_body() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(_wall(Vector3.ZERO)))
	# a bowl from w 0.6 at the wall's middle: it passes the wall's ana end (w 1) 1.2 m out
	Twist4.bowl(Vector4(0, 0, 0, 0.6), 0.4, 0.3).show()
	var img := await _shot()
	Twist4.flat(0.0).show()
	if OS.has_environment("SEAM_SHOTS"):
		img.save_png(OS.get_environment("SEAM_SHOTS") + "/bent.png")
	var b := _band(img)
	gut.p("bent: seam %d px, hue %.0f" % [b[0], b[1]])
	assert_gt(b[0], 300, "a seam about the bend")
	assert_between(b[1], OCHRE.x, OCHRE.y, "ochre: the ana end")
	var mid := Vector2i(SIZE / 2)
	assert_gt(img.get_pixelv(mid).v, 0.02, "whole inside it")
	assert_gt(img.get_pixelv(mid + Vector2i(int(1.0 * PX_M), 0)).v, 0.02, "whole up to it")
	assert_lt(img.get_pixelv(mid + Vector2i(int(2.4 * PX_M), 0)).v, 0.02, "gone well past it")

func test_a_root_thins_and_has_no_seam() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	var lo := _wall(Vector3.ZERO)
	lo.taper = 0.2
	stage.add_child(_body(lo))
	Loft4.slice_at(1.1)
	var img := await _shot()
	assert_gt(_lit(img), 1000, "thinning toward its tip")
	assert_eq(_band(img)[0], 0, "no seam on a taper end")
	Loft4.slice_at(1.25)
	assert_eq(_lit(await _shot()), 0, "past its tip nothing")

func test_a_shadow_only_body_gets_none() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	# a floor under a wall a metre over it: past the wall's end its shadow is gone at once
	var floor_ := _wall(Vector3.ZERO)
	floor_.span = Vector2(-5, 5)
	floor_.ws = PackedFloat32Array([-5.0, 5.0])
	stage.add_child(_body(floor_))
	var over := _wall(Vector3.ZERO)
	for i in over.keys[0].size():
		over.keys[0][i] = over.keys[0][i] * 0.5 + Vector3(0, 0, 1)
	var body := _body(over)
	Look4.beside(body)
	stage.add_child(body)
	Loft4.slice_at(1.1)
	var a := await _shot()
	Loft4.slice_at(3.0)
	var b := await _shot()
	assert_eq(a.get_data(), b.get_data(), "0.1 past its end: the floor as with no body over it")

func test_at_rest_it_holds_still() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	stage.add_child(_body(_wall(Vector3.ZERO)))
	Loft4.slice_at(1.1)
	var a := await _shot()
	for i in 60:
		await RenderingServer.frame_post_draw
	var b := view.get_texture().get_image()
	assert_gt(_lit(a), 1000, "half gone")
	assert_eq(a.get_data(), b.get_data(), "a second later, the same pixels")

func test_the_seam_costs_little_on_the_bar_room_sliding() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	if float(FileAccess.get_file_as_string("/proc/loadavg").split(" ")[0]) > OS.get_processor_count() / 2.0:
		pending("a loaded machine: no timing")
		return
	var big := SubViewport.new()
	big.size = Vector2i(1920, 1080)
	big.own_world_3d = true
	big.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	big.scaling_3d_scale = 0.75
	big.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	big.add_child(Look4.dark())
	var room: Room4 = BAR.new()
	room.space()
	var st := Node3D.new()
	st.basis = Pack4.TO_GODOT
	var bodies: Array[Loft4] = []
	var lofts: Array[Pack4.Loft] = Pack4.read("res://pack/chamber.glb").lofts
	lofts.append_array(BAR.lofts())
	lofts.append_array(room.bar.lofts)
	for lo in lofts:
		if lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			Look4.dress(body, lo.material)
			st.add_child(body)
			bodies.append(body)
	big.add_child(st)
	var c := Camera3D.new()
	big.add_child(c)
	var his := Look4.lamp(0.0, 10.0)
	c.add_child(his)
	# in the cell, facing its doorway
	var eye := Vector3(-1.5, -5.0, 1.6)
	c.look_at_from_position(Pack4.TO_GODOT * eye, Pack4.TO_GODOT * (eye + Vector3(0, -1, -0.1)), Vector3.UP)
	add_child(big)
	RenderingServer.viewport_set_measure_render_time(big.get_viewport_rid(), true)
	var ms := [PackedFloat32Array(), PackedFloat32Array()]
	for i in 30:
		await RenderingServer.frame_post_draw
	# on and off by turns of 20 frames, the slice sliding over the doorway's two ends
	for turn in 24:
		var on := turn % 2 == 0
		for b in bodies:
			b.mesh.surface_get_material(0).set_shader_parameter("seam", 1.0 if on else 0.0)
		for i in 20:
			Loft4.slice_at(0.65 * sin((turn / 2 * 20 + i) * 0.11))
			await RenderingServer.frame_post_draw
			if i >= 4:
				ms[0 if on else 1].append(RenderingServer.viewport_get_measured_render_time_gpu(big.get_viewport_rid()))
	big.free()
	ms[0].sort()
	ms[1].sort()
	var with: float = ms[0][ms[0].size() / 2]
	var without: float = ms[1][ms[1].size() / 2]
	gut.p("bar room sliding, GPU p50: seam %.2f ms, none %.2f ms, cost %.2f ms" % [with, without, with - without])
	assert_lt(with - without, COST_MS, "the seam's cost")

func _shot() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

## Pixels that are not black.
func _lit(img: Image) -> int:
	var n := 0
	for y in SIZE.y:
		for x in SIZE.x:
			if img.get_pixel(x, y).v > 0.02:
				n += 1
	return n

## The seam's pixels (bright and coloured: the grey wall has neither): their count, mean hue in degrees, and width.
func _band(img: Image) -> Array:
	var n := 0
	var at := Vector2.ZERO
	var rows := {}
	var cols := {}
	for y in SIZE.y:
		for x in SIZE.x:
			var p := img.get_pixel(x, y)
			if p.s > 0.5 and p.v > 0.35:
				n += 1
				at += Vector2.from_angle(p.h * TAU)
				rows[y] = true
				cols[x] = true
	if n == 0:
		return [0, 0.0, 0.0]
	# a straight line: its pixels a row and a column give its width across
	var h := float(n) / rows.size()
	var v := float(n) / cols.size()
	return [n, fposmod(rad_to_deg(at.angle()), 360.0), h * v / sqrt(h * h + v * v)]

func _body(lo: Pack4.Loft) -> Loft4:
	var body := Loft4.new()
	body.build(lo)
	Look4.dress(body, "stone")
	body.mesh.surface_get_material(0).set_shader_parameter("albedo", Look4.shown(Color(0.5, 0.5, 0.5)))
	return body

## A wall in the plane z 0, 6 by 3 m, whole on w 0..1, its anchor its own xy; at w 1 it has moved by slide.
func _wall(slide: Vector3) -> Pack4.Loft:
	var lo := Pack4.Loft.new()
	lo.name = "wall"
	lo.material = "stone"
	lo.drawn = true
	lo.ws = PackedFloat32Array([0.0, 1.0])
	lo.span = Vector2(0.0, 1.0)
	var k0 := PackedVector3Array([Vector3(-3, -1.5, 0), Vector3(3, -1.5, 0), Vector3(3, 1.5, 0), Vector3(-3, 1.5, 0)])
	lo.keys.append(k0)
	if slide != Vector3.ZERO:
		lo.keys.append(PackedVector3Array([slide, slide, slide, slide]))
	for p in k0:
		lo.uv.append(Vector2(p.x, p.y))
		lo.uv2.append(Vector2(0, 1))
		lo.part.append(7.0)
	lo.tris = PackedInt32Array([0, 1, 2, 0, 2, 3])
	return lo
