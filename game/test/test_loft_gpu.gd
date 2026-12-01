extends GutTest
## loft_cut.gdshader's cut equals the CPU cut drawn as a still mesh, FLIP mean < 0.01 at 3 w (GPU only: tools/gpu-test.sh).

const WS := [0.4, 2.0, 5.5]
const SIZE := Vector2i(960, 540)
## Film coordinates (z up): the chamber's great trunk, close.
const EYE := Vector3(0.5, -7.0, 2.0)
const AT := Vector3(-1.6, -2.4, 3.0)
const GATE := 0.01

var view: SubViewport
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://loft_gpu")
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
	add_child(view)

func after_all() -> void:
	if view:
		view.free()

func test_the_gpu_cut_equals_the_cpu_cut_at_three_w() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	var p := Pack4.read("res://pack/chamber.glb")
	var gpu := _stage(p.lofts, func(lo): return lo)
	var means := []
	for w in WS:
		gpu.visible = true
		Loft4.slice_at(w)
		var a := await _shot("gpu-%s" % w)
		gpu.visible = false
		var cpu := _stage(p.lofts, func(lo): return _still(lo, w))
		var b := await _shot("cpu-%s" % w)
		cpu.free()
		assert_gt(_lit_share(b), 0.05, "the reference shows the chamber at w %s" % w)
		var m := _flip(b, a)
		means.append(m)
		assert_lt(m, GATE, "FLIP mean at w %s" % w)
	var apart := _flip("%s/cpu-%s.png" % [out, WS[2]], "%s/gpu-%s.png" % [out, WS[0]])
	gut.p("FLIP means %s; w %s against %s: %.4f" % [means, WS[0], WS[2], apart])
	assert_gt(apart, GATE, "the gate sees a change of w")
	gpu.free()

## Every drawn loft of the pack as made by make, under one film-to-Godot node.
func _stage(lofts: Array[Pack4.Loft], make: Callable) -> Node3D:
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in lofts:
		if lo.drawn:
			var made: Pack4.Loft = make.call(lo)
			if made.keys[0].is_empty():  # a loft whose span misses w has no cut
				continue
			var body := Loft4.new()
			body.build(made)
			stage.add_child(body)
	view.add_child(stage)
	return stage

## The loft's CPU cut at w as a one-key loft that never changes.
func _still(lo: Pack4.Loft, w: float) -> Pack4.Loft:
	var src := Loft4.sources(lo)
	var r := Pack4.Loft.new()
	r.name = lo.name
	r.material = lo.material
	r.drawn = true
	r.ws = PackedFloat32Array([0.0])
	r.span = Vector2(-1e6, 1e6)
	r.keys = [Loft4.cut(lo, w)]
	r.uv.resize(src.size())
	r.uv2.resize(src.size())
	r.part.resize(src.size())
	for v in src.size():
		r.uv[v] = lo.uv[src[v]]
		r.uv2[v] = lo.uv2[src[v]]
		r.part[v] = lo.part[src[v]]
	r.tris = lo.tris
	return r

func _shot(name: String) -> String:
	for i in 3:
		await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [out, name]
	view.get_texture().get_image().save_png(path)
	return path

func _lit_share(path: String) -> float:
	var img := Image.load_from_file(path)
	var lit := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			lit += int(img.get_pixel(x, y).v > 0.02)
	return lit / float((img.get_height() / 4) * (img.get_width() / 4))

func _flip(ref: String, test: String) -> float:
	var res: Array = []
	var py := OS.get_environment("HOME") + "/.local/opt/inkwash/bin/python"
	OS.execute(py, [ProjectSettings.globalize_path("res://tools/flip.py"), ref, test], res, true)
	var m := RegEx.create_from_string("mean=([0-9.]+)").search(res[0] if res.size() else "")
	assert_not_null(m, "flip.py: %s" % [res])
	return float(m.get_string(1)) if m else 1.0
