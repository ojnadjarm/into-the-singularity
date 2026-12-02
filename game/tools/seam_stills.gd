extends "res://tools/art_sheet.gd"
## A10 evidence: a room from a camera file (SEAM_CAM: an art camera file and ws) on the GPU, no HUD. One still a w to
## SEAM_OUT/<name>-<i>.png; SEAM_MOVE: w runs through ws over SEAM_SECONDS, then quit (for --write-movie); SEAM_BENCH:
## w runs back and forth through ws, the seam on and off by turns of 20 frames, GPU p50 of each (SEAM line).

var ws: Array
var bodies: Array[Loft4] = []
var with := PackedFloat32Array()
var without := PackedFloat32Array()
var frame := 0

func _ready() -> void:
	cam = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SEAM_CAM")))
	ws = cam.ws
	seconds = float(OS.get_environment("SEAM_SECONDS")) if OS.has_environment("SEAM_SECONDS") else 6.0
	if cam.room == "hall":
		_hall()
	else:
		_room()
	_walk(self)
	if OS.has_environment("SEAM_SPANS"):
		for b in bodies:
			print("SEAM span %s %s still=%s" % [b.name, b.ends, b.still])
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_at(ws[0])
	if not (OS.has_environment("SEAM_MOVE") or OS.has_environment("SEAM_BENCH")):
		set_process(false)
		_stills()

func _walk(n: Node) -> void:
	if n is Loft4:
		bodies.append(n)
	for c in n.get_children():
		_walk(c)

## Him at his place at w, one tick played (the hall: the slice at w).
func _at(w: float) -> void:
	if p == null:
		Loft4.slice_at(w)
		return
	p.walker.feet.w = w
	_feed({}, 1)

## w at u (0..1) along ws, eased at each.
func _w(u: float) -> float:
	var x := clampf(u, 0.0, 1.0) * (ws.size() - 1)
	var i := mini(int(x), ws.size() - 2)
	return lerpf(ws[i], ws[i + 1], smoothstep(0.0, 1.0, x - i))

func _stills() -> void:
	for i in ws.size():
		_at(ws[i])
		for k in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s-%d.png" % [OS.get_environment("SEAM_OUT"), cam.name, i])
	print("SEAM done %s" % cam.name)
	get_tree().quit()

func _process(delta: float) -> void:
	t += delta
	if OS.has_environment("SEAM_MOVE"):
		_at(_w(t / seconds))
		if t > seconds:
			get_tree().quit()
		return
	frame += 1
	var on := frame / 20 % 2 == 0
	if frame % 20 == 0:
		for b in bodies:
			b.mesh.surface_get_material(0).set_shader_parameter("seam", 1.0 if on else 0.0)
	_at(_w(0.5 - 0.5 * cos(frame * 0.045)))
	if t > 2.0 and frame % 20 >= 4:
		(with if on else without).append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if t > 2.0 + seconds:
		with.sort()
		without.sort()
		var a := with[with.size() / 2]
		var b := without[without.size() / 2]
		print("SEAM bench room=%s seam_ms=%.2f none_ms=%.2f cost_ms=%.2f frames=%d" % [cam.room, a, b, a - b, with.size() + without.size()])
		get_tree().quit()
