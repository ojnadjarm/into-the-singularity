extends "res://tools/demo/demo.gd"
## T2361: the demo's segments (DEMO_ONLY) played as the demo plays them, no title card, a still at each CAMFIX_SHOTS "key:tick" (ticks from the
## segment's start, its card's 150 included) to CAMFIX_OUT/<key>-<tick>.png (CAMFIX_VIEW=eye: the eye's); a CAMFIX line per segment: mean frame ms (CPU process, GPU, the follow view's own).
## T2366: each still says the follow camera's pitch below his level and the share of the frame his box covers; CAMFIX_TRACE=n: so every n ticks.
## T2472: a shot "key:from-to" is a still each tick of it; CAMFIX_ROOMS: rooms off the demo (thicket,hung,...) played instead, their own path
## in the follow view.

var _shots := {}
var _key := ""
var _tick := 0
var _cpu := 0.0
var _gpu := 0.0
var _cam := 0.0
var _n := 0

func _enter_tree() -> void:
	for s in OS.get_environment("CAMFIX_SHOTS").split(",", false):
		var span := s.get_slice(":", 1).split("-")
		for t in range(span[0].to_int(), span[-1].to_int() + 1):
			_shots["%s:%d" % [s.get_slice(":", 0), t]] = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _ready() -> void:
	var rooms := OS.get_environment("CAMFIX_ROOMS").split(",", false)
	if rooms.is_empty():
		super._ready()
		return
	process_physics_priority = -100
	main = MAIN.instantiate()
	add_child(main)
	add_child(_card)
	for r in rooms:
		main.play(Hub.find(r))
		main.bearer.follows = true
		await _title(r, "")
		var parts := []
		for p in [[{}, 30], "path", [{}, 40]]:
			for q in main.room.path if p is String else [p]:
				var pitch: float = q[0].get("pitch", 0.0) if q[0] is Dictionary else 0.0
				if pitch < -STEEP:
					parts.append([{"view": "eye"}, 1])
				parts.append(q)
				if pitch > STEEP:
					parts.append([{"view": "follow"}, 1])
		for t in _ticks(parts):
			if t[0].has("view"):
				main.bearer.follows = t[0]["view"] == "follow"
				continue
			_press(t[0], t[1])
			await get_tree().physics_frame
		_press({}, Vector2.ZERO)
	get_tree().quit()

func _title(title: String, _line: String) -> void:
	_report()
	_key = title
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
	var every := OS.get_environment("CAMFIX_TRACE").to_int()
	if every > 0 and _tick > CARD and _tick % every == 0 and main.bearer.follows:
		print("CAMFIX trace %s-%d %s" % [_key, _tick, _framing()])
	if _shots.has("%s:%d" % [_key, _tick]):
		var name_ := "%s-%d" % [_key, _tick]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("CAMFIX_OUT").path_join(name_ + ".png"))
		var v: BearerView = main.bearer
		print("CAMFIX still %s cam-eye %.2f thinned %d of %d drawn" % [name_, v.camera.global_position.distance_to(main.player.camera.global_position),
			v.thinned.size() if v.get("thinned") != null else 0, v._slots.size() if v.get("_slots") != null else 0])
		if v.follows:
			print("CAMFIX framing %s %s" % [name_, _framing()])

## The follow camera's pitch below his level (degrees) and the share of the frame his box (0.7 x 1.8 x 0.6 m about his tread) covers.
func _framing() -> String:
	var v: BearerView = main.bearer
	var cam := v.camera
	var up := v.him.global_basis.y
	var pitch := rad_to_deg(asin(clampf(cam.global_basis.z.dot(up), -1.0, 1.0)))
	var lo := Vector2.INF
	var hi := -Vector2.INF
	var size := Vector2(get_viewport().get_visible_rect().size)
	for c in 8:
		var p: Vector3 = v.him.global_transform * Vector3(0.35 if c & 1 else -0.35, 1.8 if c & 2 else 0.0, 0.3 if c & 4 else -0.3)
		if cam.is_position_behind(p):
			return "pitch %.1f share 0.000" % pitch
		var s := cam.unproject_position(p) / size
		lo = lo.min(s)
		hi = hi.max(s)
	lo = lo.clamp(Vector2.ZERO, Vector2.ONE)
	hi = hi.clamp(Vector2.ZERO, Vector2.ONE)
	return "pitch %.1f share %.3f" % [pitch, maxf(0.0, hi.x - lo.x) * maxf(0.0, hi.y - lo.y)]

func _exit_tree() -> void:
	_report()

func _report() -> void:
	if _n > 0:
		print("CAMFIX %s frames %d cpu_ms %.2f gpu_ms %.2f cam_ms %.3f" % [_key, _n, _cpu / _n, _gpu / _n, _cam / _n])
	_cpu = 0.0
	_gpu = 0.0
	_cam = 0.0
	_n = 0
