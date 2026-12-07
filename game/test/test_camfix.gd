extends GutTest
## T2361: the follow camera never shows him through or inside what is drawn: on the hall's stair the dressing between it and his eye thins
## off, the blink room opens on him seen from behind, and on the way out of the slide, blink and bowl rooms (the slide's turn too) it stands
## clear of stone and sees him. Each played as the demo plays it (tools/demo/demo.gd's segments).

const MAIN := preload("res://main.tscn")
const DEMO := preload("res://tools/demo/demo.gd")
## m of girth the camera keeps from stone, as its near plane's corners need; m short of his eye the dressing may stand, and m over his
## tread it stands to be in the way (litter on the floor is not).
const GIRTH := 0.2
const SHORT := 0.4
const LOW := 0.3
var main: Node
var _size: Vector2i

func before_each() -> void:
	# the game's own frame (a headless run is 64 px square): the view's width is what the camera sees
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

func _eye() -> Vector3:
	var e: Vector4 = main.player.walker.eye()
	return Pack4.TO_GODOT * Vector3(e.x, e.y, e.z)

## Stone at a point of the slice drawn.
func _solid(at: Vector3) -> bool:
	var p := Pack4.TO_GODOT.inverse() * at
	return main.player.walker.space.solid(Vector4(p.x, p.y, p.z, Loft4.w))

## Stone on the line a to b (10 cm steps).
func _blocked(a: Vector3, b: Vector3) -> bool:
	var n := ceili(a.distance_to(b) / 0.1)
	for k in range(1, n):
		if _solid(a.lerp(b, float(k) / n)):
			return true
	return false

## Stone within GIRTH of the camera (across its view and along it).
func _grazes(cam: Camera3D) -> bool:
	var b := cam.global_basis
	for o in [Vector3.ZERO, b.x, -b.x, b.y, -b.y, b.z, -b.z]:
		if _solid(cam.global_position + o * GIRTH):
			return true
	return false

func test_on_the_hall_stair_no_dressing_stands_between_the_follow_camera_and_his_eye() -> void:
	var ticks := _segment("hall")
	var plan := Dress4.of(main.room)
	var view: BearerView = main.bearer
	var seen := {}
	for k in ticks.size():
		_tick(ticks[k])
		if not k in [300, 320, 360, 400, 440, 480]:
			continue
		# on the walk down a piece coming into the way is thinning; stood still, it is gone
		var gone := 1.0 if k >= 360 else 1e-6
		var cam := view.camera
		var deep := -(cam.global_transform.affine_inverse() * _eye()).z - SHORT
		var half := tan(deg_to_rad(cam.fov) * 0.5)
		var thinned: Dictionary = view.get("thinned") if view.get("thinned") != null else {}
		for j in plan.props.size():
			var i: Dictionary = plan.props[j]
			if absf(Loft4.w - i.w) >= i.reach or thinned.get(j, 0.0) >= gone:
				continue
			var at: Transform3D = main._stage.global_transform * (i.at as Transform3D)
			var box: AABB = Props4.of(i.kind)[i.variant].mesh.get_aabb()
			var top := -INF
			for c in 8:
				top = maxf(top, view.him.global_basis.y.dot(at * box.get_endpoint(c) - view.him.global_position))
			if top <= LOW:
				continue
			var t := at.affine_inverse()
			for gx in 9:
				for gy in 6:
					var dir: Vector3 = cam.global_basis * Vector3((gx / 8.0 * 2.0 - 1.0) * half * cam.get_viewport().get_visible_rect().size.aspect(), (gy / 5.0 * 2.0 - 1.0) * half, -1.0)
					if box.intersects_segment(t * cam.global_position, t * (cam.global_position + dir * deep)) != null:
						seen["%s at tick %d" % [i.kind, k]] = true
	assert_eq(seen.keys(), [], "dressing drawn nearer the follow camera than his eye")

func test_the_blink_room_opens_on_him_in_the_follow_view() -> void:
	var ticks := _segment("blink")
	for k in 30:
		_tick(ticks[k])
	var view: BearerView = main.bearer
	assert_true(view.camera.current, "the follow camera")
	assert_true(view.him.visible, "he is drawn")
	assert_gt(view.camera.global_position.distance_to(_eye()), BearerView.NEAR + 0.2, "behind him, not at his eye (T2472: over his shoulder in the well)")
	assert_false(_grazes(view.camera), "clear of stone")
	assert_false(_blocked(view.camera.global_position, view.him.global_position + view.him.global_basis.y * 1.2), "he is seen")

func test_on_the_way_out_of_the_slide_blink_and_bowl_rooms_the_follow_camera_stands_clear_and_sees_him() -> void:
	for key in ["slide", "blink", "bowl"]:
		var ticks := _segment(key)
		var view: BearerView = main.bearer
		var bad := {}
		# the room's last moves: the slide's turn and its walk out, the blink's and the bowl's walks out, and the rest after
		var from := ticks.size() - (440 if key == "slide" else 300)
		for k in ticks.size():
			_tick(ticks[k])
			if k < from:
				continue
			var chest: Vector3 = view.him.global_position + view.him.global_basis.y * 1.2
			if _grazes(view.camera):
				bad["grazes stone"] = bad.get("grazes stone", 0) + 1
			if _blocked(view.camera.global_position, chest):
				bad["stone before him"] = bad.get("stone before him", 0) + 1
			if not view.him.visible:
				bad["at his eye"] = bad.get("at his eye", 0) + 1
		assert_eq(bad, {}, "%s: ticks of %d" % [key, ticks.size() - from])

## T2366: his share of the frame (none when he is not drawn): his box (0.7 x 1.8 x 0.6 m about his tread) as the camera frames it, times
## the share of 15 points on him (3 across, 5 up) it sees in frame past stone.
func _share(cam: Camera3D) -> float:
	var him: Node3D = main.bearer.him
	if not him.visible:
		return 0.0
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

## The follow camera's pitch below his level, in degrees.
func _pitch(cam: Camera3D) -> float:
	return rad_to_deg(asin(clampf(cam.global_basis.z.dot(main.bearer.him.global_basis.y), -1.0, 1.0)))

## T2366: at the blink room's start and wait, the slide's turn and exit and the blink's walk out (the steepest looks) it frames him as on the
## hall stair and the blink's exit (20 and 37 degrees down, 0.051 and 0.039 of the frame): seen whole enough, never looking steeply down over
## a wall; the other frames stay so (demo stills' ticks, the segment's card of 150 off).
func test_the_follow_camera_keeps_him_framed_not_looking_steeply_down() -> void:
	const PITCH := 40.0
	const SHARE := 0.035
	var bad := []
	for key in ["hall", "blink", "slide", "bowl"]:
		var at: Array = {"hall": [570], "blink": [160, 400, 456, 700], "slide": [660, 920, 960], "bowl": [900]}[key]
		var ticks := _segment(key)
		for k in at.max() - 150:
			_tick(ticks[k])
			if k + 151 in at:
				var cam: Camera3D = main.bearer.camera
				var pitch := _pitch(cam)
				var share := _share(cam)
				gut.p("%s-%d pitch %.1f share %.3f" % [key, k + 151, pitch, share])
				if pitch > PITCH or share < SHARE:
					bad.append("%s-%d pitch %.1f share %.3f" % [key, k + 151, pitch, share])
	assert_eq(bad, [], "frames looking steeply down or showing him small")

## T2370: the share of each half of the frame (left, right) whose sight meets stone nearer than his chest less 0.3 m (8 x 9 rays a half).
func _walled(cam: Camera3D) -> Vector2:
	var chest: Vector3 = main.bearer.him.global_position + main.bearer.him.global_basis.y * 1.2
	var deep := -(cam.global_transform.affine_inverse() * chest).z - 0.3
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var wide := half * cam.get_viewport().get_visible_rect().size.aspect()
	var out := Vector2.ZERO
	for side in 2:
		var hit := 0
		for gx in 8:
			for gy in 9:
				var x := (gx + 0.5) / 8.0 * wide * (1.0 if side == 1 else -1.0)
				var d := cam.global_basis * Vector3(x, (gy / 8.0 * 2.0 - 1.0) * half, -1.0)
				if deep > 0.0 and _blocked(cam.global_position, cam.global_position + d * deep):
					hit += 1
		out[side] = hit / 72.0
	return out

## T2370: degrees between the follow camera's look and his facing, both level.
func _behind(cam: Camera3D) -> float:
	var up: Vector3 = main.bearer.him.global_basis.y
	var look := -cam.global_basis.z
	var face: Vector3 = main.bearer.him.global_basis.z
	return rad_to_deg((look - up * look.dot(up)).angle_to(face - up * face.dot(up)))

## T2370: m from the follow camera to his lantern's flame.
func _lantern(cam: Camera3D) -> float:
	return cam.global_position.distance_to(main.bearer.him.global_transform * (BearerView.FLAME * Bearer.SIZE))

## T2370: at the doorway exits (blink-700, slide-920, slide-960) no wall nearer than him fills a half of the frame; at the blink room's start
## and wait (blink-160, blink-400) he is seen from behind, not the front, his lantern clear of the lens; T2366's other frames stay so.
func test_the_follow_camera_sees_him_from_behind_past_no_near_wall_and_clear_of_his_lantern() -> void:
	const FILL := 0.7
	const TURNED := 75.0
	const LANTERN := 1.2
	var bad := []
	for key in ["hall", "blink", "slide", "bowl"]:
		var at: Array = {"hall": [570], "blink": [160, 400, 456, 700], "slide": [660, 920, 960], "bowl": [900]}[key]
		var ticks := _segment(key)
		for k in at.max() - 150:
			_tick(ticks[k])
			if k + 151 in at:
				var cam: Camera3D = main.bearer.camera
				var fill := _walled(cam)
				var turned := _behind(cam)
				var lantern := _lantern(cam)
				var line := "%s-%d walled %.2f %.2f turned %.0f lantern %.2f" % [key, k + 151, fill.x, fill.y, turned, lantern]
				gut.p(line)
				if maxf(fill.x, fill.y) > FILL or turned > TURNED or lantern < LANTERN:
					bad.append(line)
	assert_eq(bad, [], "frames with a near wall over half the frame, him seen from the front or his lantern at the lens")
