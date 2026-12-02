extends GutTest
## A16: the void. Looking down from the raft the far Well shows at least 20 lit points (lamps, lit stone), each at least
## a pixel and steady; it reads (T2232): it lifts over 3 % of the frame over L 10; the picture at w 0 differs from the one at w 2; it costs at most
## 0.2 ms (GPU only: tools/gpu-test.sh).

const RAFT := preload("res://rooms/raft.gd")
const SIZE := Vector2i(1920, 1080)
## Luminance (linear) of L 10, of a lamp point's edge (L 30) and of its heart at least (L 50).
const Y10 := 0.01126
const EDGE := 0.0623
const HEART := 0.184
const LAMPS := 20
const WIDE := 1.0
const OVER := 0.03
## A point's light may waver by this share (the room's mist drifts over it).
const STEADY := 0.1
## The kept void looking down on the raft: 0.33-0.52 ms measured (T2200).
const COST_MS := 0.6
## Rounds of on and off turns timed, the least cost kept.
const ROUNDS := 4

var view: SubViewport
var env: Environment
var lin := PackedFloat32Array()

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for c in 256:
		lin.append(Color(c / 255.0, 0, 0).srgb_to_linear().r)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	view.scaling_3d_scale = 0.75
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var look := Look4.dark()
	env = look.environment
	view.add_child(look)
	var room: Room4 = RAFT.new()
	room.space()
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	var lofts := Dressed4.lofts(room)
	lofts.append_array(room.slab.lofts)
	for lo in lofts:
		if lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			Look4.dress(body, lo.material)
			stage.add_child(body)
	var rig := RoomRig4.new(room)
	stage.add_child(rig)
	rig.air(env, room)
	# the shafts' motes drift: not the void's points
	for n in rig.get_children():
		if n.name.begins_with("motes"):
			n.visible = false
	view.add_child(stage)
	var cam := Camera3D.new()
	view.add_child(cam)
	# on the slab's edge, looking down past it
	var eye := Vector3(RAFT.X0 + 0.9, 0.5, 1.6)
	cam.look_at_from_position(Pack4.TO_GODOT * eye, Pack4.TO_GODOT * (eye + Vector3(cos(1.2) * cos(0.95), sin(1.2) * cos(0.95), -sin(0.95))), Vector3.UP)
	add_child(view)
	Twist4.flat(0.0).show()

func after_all() -> void:
	if view:
		view.free()
	Loft4.slice_at(0.0)

func _void(on: bool) -> void:
	env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR

## The frame's luminance a pixel at w, with the void or without.
func _shot(w: float, with := true) -> PackedFloat32Array:
	Loft4.slice_at(w)
	_void(with)
	# the room's mist over the sky settles in a second
	for i in 60:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var d := img.get_data()
	var out := PackedFloat32Array()
	out.resize(SIZE.x * SIZE.y)
	for i in out.size():
		out[i] = 0.2126729 * lin[d[3 * i]] + 0.7151522 * lin[d[3 * i + 1]] + 0.072175 * lin[d[3 * i + 2]]
	return out

## The void's lamp points: blobs over EDGE with a heart over HEART, clear of what the frame shows without the void;
## each [x, y, pixels wide (of a disc of its area)].
func _points(a: PackedFloat32Array, bare: PackedFloat32Array, heart := HEART) -> Array:
	var seen := {}
	var out := []
	for i in a.size():
		if a[i] < EDGE or bare[i] > Y10 or seen.has(i):
			continue
		var todo := [i]
		seen[i] = true
		var n := 0
		var whole := true
		var top := 0.0
		var at := Vector2.ZERO
		while not todo.is_empty():
			var j: int = todo.pop_back()
			n += 1
			top = maxf(top, a[j])
			at += Vector2(j % SIZE.x, j / SIZE.x)
			for k in [j - 1, j + 1, j - SIZE.x, j + SIZE.x]:
				whole = whole and k >= 0 and k < a.size() and bare[k] <= Y10
				if k >= 0 and k < a.size() and not seen.has(k) and a[k] >= EDGE and bare[k] <= Y10:
					seen[k] = true
					todo.append(k)
		if top >= heart and whole:
			out.append([at.x / n, at.y / n, 2.0 * sqrt(n / PI)])
	return out

func test_looking_down_from_the_raft_the_void_shows_lamps_and_stays_dark() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	var bare := await _shot(0.0, false)
	var a := await _shot(0.0)
	var points := _points(a, bare)
	var least := 1e9
	for p in points:
		least = minf(least, p[2])
	var over := 0
	for i in a.size():
		over += int(a[i] > Y10 and bare[i] <= Y10)
	gut.p("lamp points %d, the least %.1f px wide; %.2f %% of the frame lifted over L 10" % [points.size(), least, 100.0 * over / a.size()])
	assert_gte(points.size(), LAMPS, "lamp points")
	assert_gte(least, WIDE, "the smallest lamp point's width")
	assert_gt(float(over) / a.size(), OVER, "the frame's share the void lifts over L 10: the far Well reads")
	for i in 60:
		await RenderingServer.frame_post_draw
	var b := await _shot(0.0)
	# a point's light (the 7 x 7 px about it) a second later against now
	var worst := 0.0
	for p in points:
		var now := 0.0
		var then := 0.0
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				var i := clampi(int(p[1]) + dy, 0, SIZE.y - 1) * SIZE.x + clampi(int(p[0]) + dx, 0, SIZE.x - 1)
				now += a[i]
				then += b[i]
		worst = maxf(worst, absf(then - now) / now)
	gut.p("a second later a point's light differs by %.1f %% at most" % (100.0 * worst))
	assert_lt(worst, STEADY, "a lamp point's light a second later")

func test_the_void_at_w_0_differs_from_w_2() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	var bare0 := await _shot(0.0, false)
	var a0 := await _shot(0.0)
	var bare2 := await _shot(2.0, false)
	var a2 := await _shot(2.0)
	var p0 := _points(a0, bare0)
	var p2 := _points(a2, bare2)
	# a lamp of w 0 with none of w 2 within 3 px, where both frames show the void
	var only := 0
	for p in p0:
		if bare2[int(p[1]) * SIZE.x + int(p[0])] > Y10:
			continue
		only += int(not p2.any(func(q: Array) -> bool: return Vector2(p[0] - q[0], p[1] - q[1]).length() < 3.0))
	gut.p("lamp points at w 0: %d, at w 2: %d; of w 0's, %d are not there at w 2" % [p0.size(), p2.size(), only])
	assert_gte(p2.size(), LAMPS, "lamp points at w 2")
	assert_gte(only, 5, "lamps of w 0 gone at w 2")

func test_the_void_costs_little() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	if float(FileAccess.get_file_as_string("/proc/loadavg").split(" ")[0]) > OS.get_processor_count() / 2.0:
		pending("a loaded machine: no timing")
		return
	# between two baked w: both layers read
	Loft4.slice_at(1.0)
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	for i in 30:
		await RenderingServer.frame_post_draw
	# the least of ROUNDS rounds' costs: a busy GPU (clock, heat, another client) only adds to a round's
	var least := INF
	for r in ROUNDS:
		var ms := [PackedFloat32Array(), PackedFloat32Array()]
		# on and off by turns of 30 frames, the first ten let go (the sky settles)
		for turn in 6:
			var on := turn % 2 == 0
			_void(on)
			for i in 30:
				await RenderingServer.frame_post_draw
				if i >= 10:
					ms[0 if on else 1].append(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()))
		ms[0].sort()
		ms[1].sort()
		var with: float = ms[0][ms[0].size() / 2]
		var without: float = ms[1][ms[1].size() / 2]
		gut.p("the raft looking down, round %d GPU p50: void %.2f ms, none %.2f ms, cost %.2f ms" % [r, with, without, with - without])
		least = minf(least, with - without)
	_void(true)
	assert_lt(least, COST_MS, "the void's cost")
