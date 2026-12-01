extends Node3D
## The whole hall cut on the GPU, unlit, from the approved camera: frame ms at rest and sliding (BENCH lines), or
## STILL_DIR: one picture a w of STILL_WS, then quit.

const EYE := Vector3(9.0, -12.3, 0.5)
const AT := Vector3(-3.0, -2.0, 2.6)
## The approved 13 mm lens on a 36 mm sensor, as a horizontal field of view.
const FOV := 108.29
const WARM := 2.0
const REST_W := 3.2

var seconds := float(OS.get_environment("BENCH_SECONDS")) if OS.has_environment("BENCH_SECONDS") else 10.0
var still_dir := OS.get_environment("STILL_DIR")
var t := 0.0
var rest := PackedFloat32Array()
var slide := PackedFloat32Array()
var gpu := PackedFloat32Array()

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var p := Pack4.read("res://pack/hall.glb")
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	var tris := 0
	for lo in p.lofts:
		if lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			stage.add_child(body)
			tris += lo.tris.size() / 3
	add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	add_child(env)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = FOV
	cam.far = 1000.0
	add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * EYE, Pack4.TO_GODOT * AT, Vector3.UP)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Loft4.slice_at(REST_W)
	print("BENCH hall %d triangles a cut, built in %d ms, %s, %s" % [tris, Time.get_ticks_msec() - t0, get_viewport().size, RenderingServer.get_video_adapter_name()])
	if still_dir:
		_stills()

func _stills() -> void:
	for w in OS.get_environment("STILL_WS").split_floats(","):
		Loft4.slice_at(w)
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/cut-%s.png" % [still_dir, w])
		print("BENCH still w %s" % w)
	get_tree().quit()

func _process(delta: float) -> void:
	if still_dir:
		return
	t += delta
	if t < WARM:
		return
	var sliding := t > WARM + seconds / 2.0
	if sliding:
		Loft4.slice_at(3.25 + 3.25 * sin((t - WARM) * 1.3))
	(slide if sliding else rest).append(delta * 1000.0)
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if t > WARM + seconds:
		print("BENCH frames=%d rest_p50_ms=%.2f slide_p50_ms=%.2f all_p50_ms=%.2f p95_ms=%.2f gpu_p50_ms=%.2f" % [rest.size() + slide.size(),
			_p50(rest), _p50(slide), _p50(rest + slide), _q(rest + slide, 0.95), _p50(gpu)])
		get_tree().quit()

func _p50(d: PackedFloat32Array) -> float:
	return _q(d, 0.5)

func _q(d: PackedFloat32Array, q: float) -> float:
	var s := d.duplicate()
	s.sort()
	return s[clampi(ceili(q * s.size()) - 1, 0, s.size() - 1)]
