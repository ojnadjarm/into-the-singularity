extends GutTest
## L0 (T2144): the chamber unlit from one fixed camera at three w of the route; the stone changes between each (GPU only: tools/gpu-test.sh).
## The pictures stay in user://route_gpu (ROUTE.md's still is made from them).

## The start's w, the lower half's, the upper half's (film/hall/route.py).
const WS := [0.0, 1.4, 3.0]
const SIZE := Vector2i(960, 720)
## Pack coordinates (z up): above the landing side, down onto the flight, the door wall beyond.
const EYE := Vector3(1.5, -1.8, 2.0)
const AT := Vector3(1.0, -10.0, -1.2)
const GATE := 0.01

var view: SubViewport
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://route_gpu")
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
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 90.0
	view.add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * EYE, Pack4.TO_GODOT * AT, Vector3.UP)
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in Pack4.read("res://pack/chamber.glb").lofts:
		if lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			stage.add_child(body)
	view.add_child(stage)
	add_child(view)

func after_all() -> void:
	if view:
		view.free()

func test_the_stone_changes_between_the_route_s_three_w() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	var shots := []
	for w in WS:
		Loft4.slice_at(w)
		for i in 4:
			await RenderingServer.frame_post_draw
		var path := "%s/route-w%s.png" % [out, w]
		view.get_texture().get_image().save_png(path)
		shots.append(path)
	for k in 2:
		var m := _flip(shots[k], shots[k + 1])
		gut.p("FLIP w %s against w %s: %.4f (%s)" % [WS[k], WS[k + 1], m, out])
		assert_gt(m, GATE, "the picture does not change from w %s to w %s" % [WS[k], WS[k + 1]])

func _flip(ref: String, test: String) -> float:
	var res: Array = []
	var py := OS.get_environment("HOME") + "/.local/opt/inkwash/bin/python"
	OS.execute(py, [ProjectSettings.globalize_path("res://tools/flip.py"), ref, test], res, true)
	var m := RegEx.create_from_string("mean=([0-9.]+)").search(res[0] if res.size() else "")
	assert_not_null(m, "flip.py: %s" % [res])
	return float(m.get_string(1)) if m else 1.0
