extends Node3D
## The whole hall cut on the GPU, unlit or with the look (BENCH_LOOK: materials, the dark, the grade, his lamp,
## the rig and its air; BENCH_NO_AIR, BENCH_NO_SHADOWS, BENCH_DROP=points,spots,...: without, for their cost), from
## BENCH_NO_PAINT: without the strokes (with them, a BENCH paint_ms line: their cost at rest, on and off by turns in one run;
## BENCH_AB=points: the rig's lamp omnis on and off by turns instead, a BENCH points_ms line; BENCH_AB=bake: the lamps'
## light baked into the still stone, or the omnis on it, by turns; BENCH_AB=pack: BENCH_PACK and BENCH_PACK_B by turns;
## BENCH_AB=roots: the roots drawn by distance, those ending under BENCH_ROOTS_UNDER m, shown or not; BENCH_AB=marks: the
## hall built with its marks (Loft4.marks) and without, by turns; BENCH_NO_MARKS: built without them; BENCH_AB_SECONDS:
## the turns' length); BENCH_UNBAKE: the omnis light the still stone, the bake off (the picture before T2180); BENCH_PACK: another pack than res://pack/hall.glb; BENCH_MOVE walk, turn, slide or tour: the camera moves so over BENCH_SECONDS, then quit (for --write-movie);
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

const AB_FRAMES := 20
var AB_SECONDS := float(OS.get_environment("BENCH_AB_SECONDS")) if OS.has_environment("BENCH_AB_SECONDS") else 6.0
var ab := 0
var painted: Array[ShaderMaterial] = []
var ab_what := OS.get_environment("BENCH_AB") if OS.has_environment("BENCH_AB") else "paint"
var omnis: Array[Node] = []
var baked: Array[Loft4] = []
var with := PackedFloat32Array()
var without := PackedFloat32Array()
var move := OS.get_environment("BENCH_MOVE")
var cam: Camera3D

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	if OS.has_environment("BENCH_NO_PAINT"):
		Look4.paint = 0.0
	Loft4.marks = not OS.has_environment("BENCH_NO_MARKS")
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	var tris := _lofts(OS.get_environment("BENCH_PACK") if OS.has_environment("BENCH_PACK") else "res://pack/hall.glb", stage)
	if ab_what == "pack":
		_lofts(OS.get_environment("BENCH_PACK_B"), stage)
	elif ab_what == "marks":
		Loft4.marks = false
		_lofts(OS.get_environment("BENCH_PACK") if OS.has_environment("BENCH_PACK") else "res://pack/hall.glb", stage)
		Loft4.marks = true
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
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = view[2]
	cam.far = 1000.0
	add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * view[0], Pack4.TO_GODOT * view[1], Vector3.UP)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Loft4.slice_at(view[3])
	if OS.has_environment("BENCH_UNBAKE"):
		for c in stage.get_child(0).get_children():
			if c is Loft4 and c.baked:
				_bake(c, false)
	if ab_what in ["pack", "marks"]:
		stage.get_child(1).visible = false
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
	if move != "":
		_move(t / seconds)
		if t > seconds:
			get_tree().quit()
		return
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
	if t > WARM + seconds and look and not OS.has_environment("BENCH_NO_PAINT"):
		# the paint's cost: at rest, with and without it by turns of AB_FRAMES, AB_SECONDS in all
		if ab == 0:
			_slide(view[3])
			for c in get_child(0).get_children() + get_child(0).get_child(0).get_children():
				if c is Loft4 and c.mesh.surface_get_material(0).get_shader_parameter("paint"):
					painted.append(c.mesh.surface_get_material(0))
				if c is Rig4:
					omnis = c.get_children().filter(func(l: Node) -> bool: return l is OmniLight3D)
				if c is Loft4 and c.baked:
					baked.append(c)
		var on := (ab / AB_FRAMES) % 2 == 0
		# the first frames of a turn still carry the last one
		if ab % AB_FRAMES >= 4:
			(with if on else without).append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		ab += 1
		if ab % AB_FRAMES == 0:
			for m in painted if ab_what == "paint" else []:
				m.set_shader_parameter("paint", 0.0 if on else 1.0)
			for l in omnis if ab_what == "points" else []:
				l.visible = not on
			for c in baked if ab_what == "bake" else []:
				_bake(c, not on)
			for c in get_child(0).get_child(0).get_children() if ab_what == "roots" else []:
				if c is Loft4 and c.visibility_range_end > 0.0 and c.visibility_range_end < float(OS.get_environment("BENCH_ROOTS_UNDER") if OS.has_environment("BENCH_ROOTS_UNDER") else "1e9"):
					c.visible = not on
			if ab_what in ["pack", "marks"]:
				get_child(0).get_child(0).visible = not on
				get_child(0).get_child(1).visible = on
		if t < WARM + seconds + AB_SECONDS:
			return
		print("BENCH %s_ms=%.2f with_p50_ms=%.2f without_p50_ms=%.2f" % [ab_what, _p50(with) - _p50(without), _p50(with), _p50(without)])
	if t > WARM + seconds:
		print("BENCH twins=%d primitives=%d draws=%d" % [Shade4._one._twins.size() if Shade4._one else 0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		print("BENCH frames=%d rest_p50_ms=%.2f slide_p50_ms=%.2f all_p50_ms=%.2f p95_ms=%.2f gpu_p50_ms=%.2f gpu_rest_p50_ms=%.2f gpu_slide_p50_ms=%.2f" % [
			rest.size() + slide.size(), _p50(rest), _p50(slide), _p50(rest + slide), _q(rest + slide, 0.95), _p50(gpu + gpu_slide), _p50(gpu), _p50(gpu_slide)])
		get_tree().quit()

## The camera at u (0..1) of its move: a walk toward what it looks at, a turn, a slide along w, or all three a third each.
func _move(u: float) -> void:
	var eye: Vector3 = view[0]
	var at: Vector3 = view[1]
	var e := 0.5 - 0.5 * cos(PI * clampf(u, 0.0, 1.0))
	var kind := move
	if move == "tour":
		kind = ["walk", "turn", "slide"][mini(int(u * 3.0), 2)]
		e = 0.5 - 0.5 * cos(PI * clampf(fmod(u * 3.0, 1.0) if u < 1.0 else 1.0, 0.0, 1.0))
		if kind != "walk":
			eye = eye.lerp(at, 0.18)
		if kind == "slide":
			at = eye + (at - eye).rotated(Vector3(0, 0, 1), -0.35)
	if kind == "walk":
		eye = eye.lerp(at, 0.18 * e)
	elif kind == "turn":
		at = eye + (at - eye).rotated(Vector3(0, 0, 1), -0.35 * e)
	else:
		_slide(view[3] + 0.9 * sin(PI * e))
	cam.look_at_from_position(Pack4.TO_GODOT * eye, Pack4.TO_GODOT * at, Vector3.UP)

## A rig part taken out for its cost: points, spots, flames, halos or dust.
func _drop(rig: Rig4, what: String) -> void:
	for c in rig.get_children():
		if (what == "points" and c is OmniLight3D) or (what == "spots" and c is SpotLight3D) or c.name == what:
			c.queue_free()

## The pack's lofts under one node in stage, dressed with the look: the triangles of a cut drawn.
func _lofts(path: String, stage: Node3D) -> int:
	var p := Pack4.read(path)
	var into := Node3D.new()
	var tris := 0
	for lo in p.lofts:
		if look and lo.material == "ghost":
			var body := Loft4.new()
			body.build(lo)
			Look4.beside(body)
			into.add_child(body)
		elif lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			if look:
				Look4.dress(body, lo.material)
			into.add_child(body)
			tris += lo.tris.size() / 3
	stage.add_child(into)
	return tris

## The lamps' light baked into the loft, or the omnis on it.
func _bake(c: Loft4, on: bool) -> void:
	c.mesh.surface_get_material(0).set_shader_parameter("baked", on)
	c.layers = c.layers & ~1 if on else c.layers | 1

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
