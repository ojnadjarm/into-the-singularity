extends GutTest
## M6 (T2161): the held bar keeps the shape he sees: its screen box (its outline's pixels) is the same before and after a 0.7 slide with it
## (FLIP mean < 0.01) while the whole frame is not, unlit and lit (GPU only: tools/gpu-test.sh res://test/test_hold_gpu.gd).

const BAR := preload("res://rooms/bar.gd")
const SIZE := Vector2i(960, 540)
const GATE := 0.01
const SLID := 0.7

var view: SubViewport
var cam: Camera3D
var room: Room4
var nodes: Array[Loft4] = []
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://hold_gpu")
	DirAccess.make_dir_recursive_absolute(out)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.2, 0.2, 0.2)
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.3, -1, -0.6), Vector3.UP)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 75.0
	view.add_child(cam)
	room = BAR.new()
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	var lofts: Array = Pack4.read("res://pack/chamber.glb").lofts.filter(func(lo: Pack4.Loft) -> bool: return lo.drawn)
	for lo in lofts + BAR.lofts():
		var n := Loft4.new()
		n.build(lo)
		stage.add_child(n)
		nodes.append(n)
	room.space()
	for lo in room.bar.lofts:
		var n := Loft4.new()
		n.build(lo)
		stage.add_child(n)
		room.bar.show(n)
		nodes.append(n)
	view.add_child(stage)
	add_child(view)

func after_all() -> void:
	Loft4.slice_at(0.0)
	if view:
		view.free()

func test_the_held_bar_s_screen_box_is_the_same_after_a_0_7_slide_and_the_frame_is_not() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_hold_gpu.gd")
		return
	# his eye where the room's path takes the bar
	var w := room.play(room.path.slice(0, 3))
	var b := w.basis()
	var e := w.eye()
	cam.global_transform = Transform3D(Basis.looking_at(Pack4.TO_GODOT * Vector3(b[2].x, b[2].y, b[2].z), Pack4.TO_GODOT * Vector3(b[1].x, b[1].y, b[1].z)),
		Pack4.TO_GODOT * Vector3(e.x, e.y, e.z))
	var box := _box()
	gut.p("bar's screen box %s" % box[0])
	assert_gt(box[0].get_area(), 2000.0, "the bar is in view")
	for look in ["unlit", "lit"]:
		if look == "lit":
			for n in nodes:
				Look4.dress(n, "iron" if n.name.begins_with("bar_band") else "stone")
		room.bar.shift = 0.0
		Loft4.slice_at(0.0)
		var a := await _shot("%s-w0" % look)
		room.bar.shift = SLID
		Loft4.slice_at(SLID)
		var c := await _shot("%s-w07" % look)
		var held := _flip(_crop(a, box), _crop(c, box))
		var frame := _flip(a, c)
		gut.p("%s: FLIP the bar's box %.5f, the whole frame %.4f (%s)" % [look, held, frame, out])
		assert_lt(held, GATE, "%s: the held bar changed" % look)
		assert_gt(frame, GATE, "%s: the room did not change" % look)
		room.bar.shift = 0.0
		Loft4.slice_at(SLID)
		var gone := _flip(_crop(a, box), _crop(await _shot("%s-w07-let-go" % look), box))
		gut.p("%s: FLIP the bar's box, slid without it %.4f" % [look, gone])
		assert_gt(gone, GATE, "%s: the gate sees a bar left behind" % look)
	room.bar.shift = 0.0
	Loft4.slice_at(0.0)

## The bar's screen box (its stone's cut at w 0, the bands' gaps left out) and its outline 1.5 px in: [Rect2, PackedVector2Array].
func _box() -> Array:
	var pts := PackedVector2Array()
	for v in room.bar.cut(room.bar.lofts[0], 0.0):
		pts.append(cam.unproject_position(Pack4.TO_GODOT * v))
	var hull: PackedVector2Array = Geometry2D.offset_polygon(Geometry2D.convex_hull(pts), -1.5)[0]
	var r := Rect2(hull[0], Vector2.ZERO)
	for p in hull:
		r = r.expand(p)
	return [r.intersection(Rect2(Vector2.ZERO, SIZE)), hull]

func _shot(name: String) -> String:
	for i in 4:
		await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [out, name]
	view.get_texture().get_image().save_png(path)
	return path

## The box of the picture, black off the bar's outline.
func _crop(path: String, box: Array) -> String:
	var c := path.replace(".png", "-box.png")
	var r := Rect2i(box[0])
	var img := Image.load_from_file(path).get_region(r)
	for y in r.size.y:
		for x in r.size.x:
			if not Geometry2D.is_point_in_polygon(Vector2(r.position.x + x + 0.5, r.position.y + y + 0.5), box[1]):
				img.set_pixel(x, y, Color.BLACK)
	img.save_png(c)
	return c

func _flip(ref: String, test: String) -> float:
	var res: Array = []
	var py := OS.get_environment("HOME") + "/.local/opt/inkwash/bin/python"
	OS.execute(py, [ProjectSettings.globalize_path("res://tools/flip.py"), ref, test], res, true)
	var m := RegEx.create_from_string("mean=([0-9.]+)").search(res[0] if res.size() else "")
	assert_not_null(m, "flip.py: %s" % [res])
	return float(m.get_string(1)) if m else 1.0
