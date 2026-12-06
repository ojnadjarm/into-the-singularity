extends "res://tools/demo/demo.gd"
## T2361: the demo's segments (DEMO_ONLY) played as the demo plays them, no title card, a still at each CAMFIX_SHOTS "key:tick" (ticks from the
## segment's start, its card's 150 included) to CAMFIX_OUT/<key>-<tick>.png (CAMFIX_VIEW=eye: the eye's); a CAMFIX line per segment: mean frame ms (CPU process, GPU, the follow view's own).

var _shots := {}
var _key := ""
var _tick := 0
var _cpu := 0.0
var _gpu := 0.0
var _cam := 0.0
var _n := 0

func _enter_tree() -> void:
	for s in OS.get_environment("CAMFIX_SHOTS").split(",", false):
		_shots[s] = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _title(title: String, _line: String) -> void:
	_report()
	for s in SEGMENTS:
		if s[2] == title:
			_key = s[0]
	_tick = 0
	if OS.get_environment("CAMFIX_VIEW") == "eye":
		main.bearer.follows = false
	for k in CARD:
		await get_tree().physics_frame

## The follow view stepped here, timed.
func _process(delta: float) -> void:
	if main == null or main.bearer == null:
		return
	main.bearer.set_process(false)
	var t := Time.get_ticks_usec()
	main.bearer._process(delta)
	if _tick > CARD:
		_cam += (Time.get_ticks_usec() - t) / 1000.0

func _physics_process(_delta: float) -> void:
	_tick += 1
	# main turns the measure off outside a smoke run; the key card hides the view at this size
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main._card.visible = false
	main.readout.visible = false
	if _tick > CARD:
		_cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_n += 1
	if _shots.has("%s:%d" % [_key, _tick]):
		var name_ := "%s-%d" % [_key, _tick]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("CAMFIX_OUT").path_join(name_ + ".png"))
		var v: BearerView = main.bearer
		print("CAMFIX still %s cam-eye %.2f thinned %d of %d drawn" % [name_, v.camera.global_position.distance_to(main.player.camera.global_position),
			v.thinned.size() if v.get("thinned") != null else 0, v._slots.size() if v.get("_slots") != null else 0])

func _exit_tree() -> void:
	_report()

func _report() -> void:
	if _n > 0:
		print("CAMFIX %s frames %d cpu_ms %.2f gpu_ms %.2f cam_ms %.3f" % [_key, _n, _cpu / _n, _gpu / _n, _cam / _n])
	_cpu = 0.0
	_gpu = 0.0
	_cam = 0.0
	_n = 0
