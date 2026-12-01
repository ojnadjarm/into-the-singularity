extends Node3D
## The whole hall cut on the GPU, unlit or with the look (BENCH_LOOK: materials, the dark, the grade, his lamp,
## the rig and its air; BENCH_NO_AIR, BENCH_NO_SHADOWS, BENCH_DROP=points,spots,...: without, for their cost), from
## BENCH_TWINS n: n stone blocks hung in the shaft beside the rest w, cast into it as far shadows (Shade4); BENCH_TWINS_OFF:
## their twins cast nothing, for the twins' cost), from BENCH_VIEW (default the approved camera): frame ms at rest and sliding (BENCH lines), or STILL_DIR: one picture a w
## of STILL_WS, then quit.

## eye, at (pack coordinates), horizontal field of view, rest w. approved: the 13 mm lens on a 36 mm sensor; foot,
## top: a player's eye at the start and the top of the climbed flight (path/rules.py S0, S1).
const VIEWS := {"approved": [Vector3(9.0, -12.3, 0.5), Vector3(-3.0, -2.0, 2.6), 108.29, 3.2],
	"foot": [Vector3(3.24, -8.5, -0.67), Vector3(-1.0, -8.5, 0.0), 90.0, 0.01],
	"top": [Vector3(0.02, -8.5, 1.53), Vector3(-4.0, -2.0, 3.0), 90.0, 0.78]}
const WARM := 2.0
## The bearer's lamp in the approved frame (hall/wide/scene.py's lights at frame 84).
const LAMP := Vector3(-1.848, -4.127, 0.744)

var seconds := float(OS.get_environment("BENCH_SECONDS")) if OS.has_environment("BENCH_SECONDS") else 10.0
var still_dir := OS.get_environment("STILL_DIR")
var view: Array = VIEWS[OS.get_environment("BENCH_VIEW") if OS.has_environment("BENCH_VIEW") else "approved"]
var look := OS.has_environment("BENCH_LOOK")
var lamp: Light4
var t := 0.0
var rest := PackedFloat32Array()
var slide := PackedFloat32Array()
var gpu := PackedFloat32Array()
var gpu_slide := PackedFloat32Array()

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var p := Pack4.read("res://pack/hall.glb")
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	var tris := 0
	for lo in p.lofts:
		if look and lo.material == "ghost":
			var body := Loft4.new()
			body.build(lo)
			Look4.beside(body)
			stage.add_child(body)
		elif lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			if look:
				Look4.dress(body, lo.material)
			stage.add_child(body)
			tris += lo.tris.size() / 3
	for i in int(OS.get_environment("BENCH_TWINS")) if OS.has_environment("BENCH_TWINS") else 0:
		# on the shaft's axis from the breach toward where it lands, a block a step, beside the rest w
		var at := Vector3(2.0, 5.0, 21.0).lerp(Vector3(-1.65, -2.6, 3.5), 0.45 + 0.06 * i) + Vector3(0.7 * (i % 2) - 0.35, 0, 0)
		var lo := Room4.box_loft("bench_block_%d" % i, "stone", Vector4(at.x - 0.3, at.y - 0.3, at.z - 0.3, view[3] + 0.4),
			Vector4(at.x + 0.3, at.y + 0.3, at.z + 0.3, view[3] + 0.7))
		var body := Loft4.new()
		body.build(lo)
		if look:
			Look4.dress(body, lo.material)
		stage.add_child(body)
	add_child(stage)
	if look:
		var env := Look4.dark()
		add_child(env)
		var rig := Rig4.new()
		rig.shadows = not OS.has_environment("BENCH_NO_SHADOWS")
		stage.add_child(rig)
		if not OS.has_environment("BENCH_NO_AIR"):
			rig.air(env.environment)
		for n in OS.get_environment("BENCH_DROP").split(",", false):
			_drop.call_deferred(rig, n)
		var his := Look4.lamp(view[3])
		his.position = Pack4.TO_GODOT * LAMP
		lamp = his.get_child(0)
		Rig4.share(lamp)
		add_child(his)
	else:
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color.BLACK
		add_child(env)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = view[2]
	cam.far = 1000.0
	add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * view[0], Pack4.TO_GODOT * view[1], Vector3.UP)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Loft4.slice_at(view[3])
	print("BENCH hall %d triangles a cut, built in %d ms, %s, %s" % [tris, Time.get_ticks_msec() - t0, get_viewport().size, RenderingServer.get_video_adapter_name()])
	if still_dir:
		_stills()

func _stills() -> void:
	for w in OS.get_environment("STILL_WS").split_floats(","):
		_slide(w)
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
	if OS.has_environment("BENCH_TWINS_OFF") and Shade4._one:
		for tw in Shade4._one._twins:
			tw[1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sliding := t > WARM + seconds / 2.0
	if sliding:
		_slide(3.25 + 3.25 * sin((t - WARM) * 1.3))
	(slide if sliding else rest).append(delta * 1000.0)
	(gpu_slide if sliding else gpu).append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if t > WARM + seconds:
		print("BENCH twins=%d primitives=%d draws=%d" % [Shade4._one._twins.size() if Shade4._one else 0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		print("BENCH frames=%d rest_p50_ms=%.2f slide_p50_ms=%.2f all_p50_ms=%.2f p95_ms=%.2f gpu_p50_ms=%.2f gpu_rest_p50_ms=%.2f gpu_slide_p50_ms=%.2f" % [
			rest.size() + slide.size(), _p50(rest), _p50(slide), _p50(rest + slide), _q(rest + slide, 0.95), _p50(gpu + gpu_slide), _p50(gpu), _p50(gpu_slide)])
		get_tree().quit()

## A rig part taken out for its cost: points, spots, flames, halos or dust.
func _drop(rig: Rig4, what: String) -> void:
	for c in rig.get_children():
		if (what == "points" and c is OmniLight3D) or (what == "spots" and c is SpotLight3D) or c.name == what:
			c.queue_free()

## The slice at w, his lamp with it.
func _slide(w: float) -> void:
	Loft4.slice_at(w)
	if lamp:
		lamp.w = w

func _p50(d: PackedFloat32Array) -> float:
	return _q(d, 0.5)

func _q(d: PackedFloat32Array, q: float) -> float:
	var s := d.duplicate()
	s.sort()
	return s[clampi(ceili(q * s.size()) - 1, 0, s.size() - 1)]
