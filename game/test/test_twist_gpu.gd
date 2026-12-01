extends GutTest
## M5 (T2157): at bend 0 the bent cut draws what the flat cut draws (FLIP mean < 0.01), the chamber's lofts and a
## tapered box's tets, under a bowl and a tent; a bowl of 0.4 changes both (GPU only: tools/gpu-test.sh res://test/test_twist_gpu.gd).

const SIZE := Vector2i(960, 540)
## Pack coordinates (z up): the L0 route still's camera over the chamber; the tapered box's three-quarter view.
const EYE := Vector3(1.5, -1.8, 2.0)
const AT := Vector3(1.0, -10.0, -1.2)
const TET_EYE := Vector3(4.0, -5.5, 3.5)
const GATE := 0.01

var view: SubViewport
var cam: Camera3D
var stage: Node3D
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://twist_gpu")
	DirAccess.make_dir_recursive_absolute(out)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	view.add_child(env)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 90.0
	view.add_child(cam)
	stage = Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in Pack4.read("res://pack/chamber.glb").lofts:
		if lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			stage.add_child(body)
	view.add_child(stage)
	add_child(view)

func after_all() -> void:
	Twist4.flat(0.0).show()
	Loft4.slice_at(0.0)
	Tet4.slice_at(CutRef.Slice.make())
	if view:
		view.free()

func test_at_bend_0_the_chamber_is_the_flat_cut_and_a_bowl_of_0_4_is_not() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_twist_gpu.gd")
		return
	cam.look_at_from_position(Pack4.TO_GODOT * EYE, Pack4.TO_GODOT * AT, Vector3.UP)
	for w in [0.0, 1.4]:
		var c := Vector4(EYE.x, EYE.y, 0.0, w)
		Loft4.slice_at(w)
		Twist4.flat(w).show()
		var flat := await _shot("chamber-flat-w%s" % w)
		for b in [["bowl", Twist4.bowl(c, 0.0)], ["tent", Twist4.tent(w, c)]]:
			b[1].show()
			var m := _flip(flat, await _shot("chamber-%s0-w%s" % [b[0], w]))
			gut.p("chamber w %s: FLIP flat against %s at bend 0: %.5f" % [w, b[0], m])
			assert_lt(m, GATE, "the %s at bend 0, w %s" % [b[0], w])
		Twist4.bowl(c, 0.4).show()
		var bent := _flip(flat, await _shot("chamber-bowl4-w%s" % w))
		gut.p("chamber w %s: FLIP flat against a bowl of 0.4: %.4f (%s)" % [w, bent, out])
		assert_gt(bent, GATE, "the gate sees the bend at w %s" % w)
	Twist4.flat(0.0).show()

func test_at_bend_0_the_tapered_box_is_the_flat_cut_and_a_bowl_of_0_4_is_not() -> void:
	if view == null:
		pending("needs a GPU")
		return
	stage.visible = false
	cam.look_at_from_position(Pack4.TO_GODOT * TET_EYE * 0.4, Vector3.ZERO, Vector3.UP)
	# a box at w -1 that shrinks to a third by w 1, so its cut changes with w
	var big := CutRef.box(Vector3(-1, -1, -1), Vector3(1, 1, 1))
	var small := CutRef.box(Vector3(-1, -1, -1) / 3.0, Vector3(1, 1, 1) / 3.0)
	var b := CutRef.loft([big.V, small.V], PackedFloat32Array([-1, 1]), big.F, true)
	var body := Tet4.new()
	body.place = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	view.add_child(body)
	body.build(b.P, b.T, Color(0.58, 0.6, 0.64))
	Tet4.slice_at(CutRef.Slice.make(0.37))
	Twist4.flat(0.37).show()
	var flat := await _shot("tet-flat")
	Twist4.bowl(Vector4(0.5, 0.5, 0, 0.37), 0.0).show()
	var m := _flip(flat, await _shot("tet-bowl0"))
	Twist4.bowl(Vector4(0, 0, 0, 0.0), 0.4).show()
	var bent := _flip(flat, await _shot("tet-bowl4"))
	gut.p("tapered box: FLIP flat against bend 0 %.5f, against a bowl of 0.4 %.4f" % [m, bent])
	assert_lt(m, GATE, "the bowl at bend 0")
	assert_gt(bent, GATE, "the gate sees the bend")
	Twist4.flat(0.0).show()
	body.free()
	stage.visible = true

func _shot(name: String) -> String:
	for i in 4:
		await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [out, name]
	view.get_texture().get_image().save_png(path)
	return path

func _flip(ref: String, test: String) -> float:
	var res: Array = []
	var py := OS.get_environment("HOME") + "/.local/opt/inkwash/bin/python"
	OS.execute(py, [ProjectSettings.globalize_path("res://tools/flip.py"), ref, test], res, true)
	var m := RegEx.create_from_string("mean=([0-9.]+)").search(res[0] if res.size() else "")
	assert_not_null(m, "flip.py: %s" % [res])
	return float(m.get_string(1)) if m else 1.0
