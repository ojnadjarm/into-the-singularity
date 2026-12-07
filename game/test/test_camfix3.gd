extends GutTest
## T2472: in tight rooms (the blink well through its refused blinks, the bowl lane, the thicket, the moth room) the follow camera stays calm,
## keeps stone off its near plane, and in the well (blink-160, blink-400) looks over his shoulder: he large in the frame, the slab no longer
## half of it. Played as the demo plays them (tools/demo/demo.gd's segments; the other rooms by their own path).

const MAIN := preload("res://main.tscn")
const T2 := preload("res://test/test_camfix2.gd")
## Ticks the slice's sweep (a refused blink, the world drawn changing) is let to move the camera after it.
const SWEPT := 3
var main: Node
var _size: Vector2i
var _t2: Node

func before_each() -> void:
	_size = get_window().size
	get_window().size = Vector2i(1280, 720)
	main = MAIN.instantiate()
	add_child_autofree(main)
	_t2 = T2.new()
	_t2.main = main

func after_each() -> void:
	_t2.free()
	get_window().size = _size

## The ticks of a demo segment (key) or of a room played along its path ("room:<name>"), view changes left out.
func _ticks(key: String) -> Array:
	if not key.begins_with("room:"):
		return _t2._segment(key)
	main.play(Hub.find(key.substr(5)))
	main.bearer.follows = true
	var parts := [[{}, 30]]
	parts.append_array(main.room.path)
	parts.append([{}, 40])
	var d: Node = T2.DEMO.new()
	var ticks: Array = d._ticks(parts)
	d.free()
	return ticks.filter(func(t: Array) -> bool: return not t[0].has("view"))

## The follow camera in the frame of his eye's look.
func _rel() -> Transform3D:
	var e: Vector4 = main.player.walker.eye()
	return Transform3D(main.player.camera.global_basis, Pack4.TO_GODOT * Vector3(e.x, e.y, e.z)).affine_inverse() * main.bearer.camera.global_transform

## Stone at the near plane: 2 and 5 cm ahead of the lens across its frame (3 x 3).
func _clips(cam: Camera3D) -> bool:
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	var wide := half * cam.get_viewport().get_visible_rect().size.aspect()
	for d in [0.02, 0.05]:
		for sx in [-1, 0, 1]:
			for sy in [-1, 0, 1]:
				var p := Pack4.TO_GODOT.inverse() * (cam.global_position + cam.global_basis * Vector3(sx * wide * d, sy * half * d, -d))
				if main.player.walker.space.solid(Vector4(p.x, p.y, p.z, Loft4.w)):
					return true
	return false

## Per tick of each tight room (from..to of its ticks, the card's 150 off), the camera moves no more than MOVE m nor turns more than TURN
## degrees in his look's frame (HEAD: blink-432 2.36 m 60 degrees as he leaves the well, moths-1076 1.2 m), save within
## SWEPT ticks of the slice's sweep or where his feet leap (a blink, a turn of the room); and no tick has stone at its near plane.
func test_in_tight_rooms_the_follow_camera_neither_jumps_nor_cuts_stone() -> void:
	const MOVE := 0.7
	const TURN := 20.0
	const ROOMS := {"blink": [151, 450], "bowl": [151, 900], "room:thicket": [151, 760], "room:moths": [151, 1250]}
	var bad := []
	for key in ROOMS:
		main.free()
		main = MAIN.instantiate()
		add_child_autofree(main)
		_t2.main = main
		var ticks := _ticks(key)
		var last := Transform3D()
		var feet: Vector4 = main.player.walker.feet
		var w := Loft4.w
		var still := 0
		for k in mini(ticks.size(), ROOMS[key][1] - 150):
			_t2._tick(ticks[k])
			var rel := _rel()
			still = 0 if absf(Loft4.w - w) > 1e-4 or (main.player.walker.feet as Vector4).distance_to(feet) > 0.5 else still + 1
			w = Loft4.w
			feet = main.player.walker.feet
			if k + 151 >= ROOMS[key][0] and k >= 10 and still > SWEPT:
				var moved := rel.origin.distance_to(last.origin)
				var turned := rad_to_deg(rel.basis.z.angle_to(last.basis.z))
				if moved > MOVE or turned > TURN:
					bad.append("%s-%d moved %.2f turned %.0f" % [key, k + 151, moved, turned])
			if k >= 10 and _clips(main.bearer.camera):
				bad.append("%s-%d stone at the lens" % [key, k + 151])
			last = rel
	assert_eq(bad, [], "tight-room ticks where the follow camera jumps or cuts stone")

## In the blink well's start and wait (blink-160, blink-400) he covers 0.1 of the frame or more (HEAD: 0.057, 0.077) and stone short of him
## less than a quarter of it (HEAD: the bright slab, 0.42, 0.47).
func test_in_the_blink_well_he_is_large_and_the_slab_no_longer_fills_the_frame() -> void:
	const SHARE := 0.1
	const STONE := 0.25
	var bad := []
	var ticks := _ticks("blink")
	for k in 400 - 150:
		_t2._tick(ticks[k])
		if k + 151 in [160, 400]:
			var cam: Camera3D = main.bearer.camera
			var line := "blink-%d share %.3f stone %.2f" % [k + 151, _t2._share(cam), _t2._stone(cam)]
			gut.p(line)
			if _t2._share(cam) < SHARE or _t2._stone(cam) >= STONE:
				bad.append(line)
	assert_eq(bad, [], "well frames where he is small or the slab fills the frame")
