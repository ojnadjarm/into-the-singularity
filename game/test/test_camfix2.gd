extends GutTest
## T2463: the follow camera frames him readable where stone crowds it (blink room's start and wait, the bowl): he stands large enough beside
## it; at the doorway exits (blink-700, slide-920, slide-960) no lintel fills the top of the frame; and there the framing is the same
## whenever its re-pick falls. Played as the demo plays it (tools/demo/demo.gd's segments), the frames of test_camfix.gd.

const MAIN := preload("res://main.tscn")
const DEMO := preload("res://tools/demo/demo.gd")
const AT := {"hall": [570], "blink": [160, 400, 456, 700], "slide": [660, 920, 960], "bowl": [900]}
var main: Node
var _size: Vector2i

func before_each() -> void:
	_size = get_window().size
	get_window().size = Vector2i(1280, 720)
	main = MAIN.instantiate()
	add_child_autofree(main)

func after_each() -> void:
	get_window().size = _size

## The demo's segment key played from its room's start in the follow view: its ticks, [intent, look] each.
func _segment(key: String) -> Array:
	var s: Array
	for x in DEMO.SEGMENTS:
		if x[0] == key:
			s = x
	if s[1] != "":
		main.play(Hub.find(s[1]))
	main.bearer.follows = true
	var parts := []
	for p in s[5]:
		for q in main.room.path if p is String else [p]:
			parts.append(q)
	var d := DEMO.new()
	var ticks: Array = d._ticks(parts)
	d.free()
	return ticks.filter(func(t: Array) -> bool: return not t[0].has("view"))

## One tick of the player and the follow view, as the game steps them.
func _tick(t: Array) -> void:
	var p: Player4 = main.player
	var i := Intent.new()
	i.fwd = t[0].get("fwd", 0.0)
	i.slide = t[0].get("slide", 0.0)
	i.yaw = t[1].x
	i.pitch = t[1].y
	for k in ["use", "blink", "turn", "alt", "lamp", "cast"]:
		i.set(k, t[0].get(k, false))
	for m in p.mechanics:
		m.before(p.walker, i)
	p.walker.tick(i)
	for m in p.mechanics:
		m.step(p.walker, i)
	p._place()
	main.bearer._physics_process(1.0 / 60.0)
	main.bearer._process(1.0 / 60.0)

## Stone on the line a to b (10 cm steps) in the slice drawn.
func _blocked(a: Vector3, b: Vector3) -> bool:
	var n := ceili(a.distance_to(b) / 0.1)
	for k in range(1, n):
		var p := Pack4.TO_GODOT.inverse() * a.lerp(b, float(k) / n)
		if main.player.walker.space.solid(Vector4(p.x, p.y, p.z, Loft4.w)):
			return true
	return false

## The share of the frame his box (0.7 x 1.8 x 0.6 m about his tread) covers, by the share of 15 points on him it sees in frame past stone.
func _share(cam: Camera3D) -> float:
	var him: Node3D = main.bearer.him
	var size := cam.get_viewport().get_visible_rect().size
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for c in 8:
		var p: Vector3 = him.global_transform * Vector3(0.35 if c & 1 else -0.35, 1.8 if c & 2 else 0.0, 0.3 if c & 4 else -0.3)
		if cam.is_position_behind(p):
			return 0.0
		var s := cam.unproject_position(p) / size
		lo = lo.min(s)
		hi = hi.max(s)
	lo = lo.clamp(Vector2.ZERO, Vector2.ONE)
	hi = hi.clamp(Vector2.ZERO, Vector2.ONE)
	var seen := 0
	for i in 3:
		for j in 5:
			var p: Vector3 = him.global_transform * Vector3(-0.25 + 0.25 * i, 0.15 + 0.38 * j, 0.0)
			if not _blocked(cam.global_position, p) and Rect2(Vector2.ZERO, size).has_point(cam.unproject_position(p)):
				seen += 1
	return maxf(0.0, hi.x - lo.x) * maxf(0.0, hi.y - lo.y) * seen / 15.0

## The share of the frame's rays (16 x 9; rows from the top to rows, columns cols) whose sight meets stone nearer than his chest less 0.3 m.
func _stone(cam: Camera3D, rows := 9, cols := Vector2i(0, 16)) -> float:
	var chest: Vector3 = main.bearer.him.global_position + main.bearer.him.global_basis.y * 1.2
	var deep := -(cam.global_transform.affine_inverse() * chest).z - 0.3
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var wide := half * cam.get_viewport().get_visible_rect().size.aspect()
	var hit := 0
	for gx in range(cols.x, cols.y):
		for gy in rows:
			var d := cam.global_basis * Vector3(((gx + 0.5) / 16.0 * 2.0 - 1.0) * wide, (1.0 - (gy + 0.5) / 9.0 * 2.0) * half, -1.0)
			if deep > 0.0 and _blocked(cam.global_position, cam.global_position + d * deep):
				hit += 1
	return hit / float(rows * (cols.y - cols.x))

## Each frame of AT played, f(key-tick) at it.
func _frames(f: Callable) -> void:
	for key in AT:
		var ticks := _segment(key)
		for k in AT[key].max() - 150:
			_tick(ticks[k])
			if k + 151 in AT[key]:
				f.call("%s-%d" % [key, k + 151])

## Where stone short of him fills a quarter of the frame or more (blink-160/400 by the bright slab, bowl-900 in its lane), he covers at
## least 0.07 of it, seen.
func test_where_stone_crowds_the_frame_he_stands_large_enough() -> void:
	const CROWDED := 0.25
	const FLOOR := 0.07
	var bad := []
	_frames(func(at: String) -> void:
		var cam: Camera3D = main.bearer.camera
		var line := "%s stone %.2f share %.3f fov %.0f" % [at, _stone(cam), _share(cam), cam.fov]
		gut.p(line)
		if _stone(cam) >= CROWDED and _share(cam) < FLOOR:
			bad.append(line))
	assert_eq(bad, [], "frames where he is small beside near stone")

## The top third's middle half (where a lintel over a door spans) is no more than 0.35 stone short of him (slide-920: 0.67 before T2463).
func test_no_lintel_fills_the_top_of_the_frame() -> void:
	const LINTEL := 0.35
	var bad := []
	_frames(func(at: String) -> void:
		var top := _stone(main.bearer.camera, 3, Vector2i(4, 12))
		gut.p("%s top %.2f" % [at, top])
		if top > LINTEL:
			bad.append("%s top %.2f" % [at, top]))
	assert_eq(bad, [], "frames with stone over the top of the frame")

## At the doorway exits the camera stands and looks the same whatever frame its re-pick falls on: its count shifted by 7, 15, 22 frames
## on the way to each, its place within 5 cm and its look within 3 degrees.
func test_the_doorway_framing_holds_whenever_the_re_pick_falls() -> void:
	const SHIFT := {"blink": [300, 600], "slide": [600, 820]}
	const DOORS := {"blink": [700], "slide": [920, 960]}
	var seen := {}
	for o in [0, 7, 15, 22]:
		if o > 0:
			main.free()
			main = MAIN.instantiate()
			add_child_autofree(main)
		for key in DOORS:
			var ticks := _segment(key)
			for k in DOORS[key].max() - 150:
				_tick(ticks[k])
				if k + 151 in SHIFT[key]:
					main.bearer._tick = (main.bearer._tick + o) % BearerView.PROBE
				if k + 151 in DOORS[key]:
					var cam: Camera3D = main.bearer.camera
					var t: Transform3D = main.bearer.him.global_transform.affine_inverse() * cam.global_transform
					seen.get_or_add("%s-%d" % [key, k + 151], []).append(t)
	var bad := []
	for at in seen:
		var ts: Array = seen[at]
		for t in ts:
			var moved: float = (t as Transform3D).origin.distance_to(ts[0].origin)
			var turned := rad_to_deg((t as Transform3D).basis.z.angle_to(ts[0].basis.z))
			gut.p("%s moved %.3f turned %.1f" % [at, moved, turned])
			if moved > 0.05 or turned > 3.0:
				bad.append("%s moved %.3f turned %.1f" % [at, moved, turned])
	assert_eq(bad, [], "doorway frames that change with the re-pick's timing")

## Through the blink room's start and wait (its refused blinks sweep the slice through stone at him) the follow camera never falls into
## his eye: he stays drawn, the camera BearerView.NEAR or more off his eye.
func test_a_refused_blink_never_drops_the_follow_camera_into_his_eye() -> void:
	var ticks := _segment("blink")
	var bad := []
	for k in 420:
		_tick(ticks[k])
		var e: Vector4 = main.player.walker.eye()
		var off: float = main.bearer.camera.global_position.distance_to(Pack4.TO_GODOT * Vector3(e.x, e.y, e.z))
		if k >= 10 and (off < BearerView.NEAR or not main.bearer.him.visible):
			bad.append(k + 151)
	assert_eq(bad, [], "blink-room ticks with the follow camera at his eye")
