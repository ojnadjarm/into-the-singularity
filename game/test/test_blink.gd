extends GutTest
## M3 (T2156): the blink along w (port of the pilot's demo-frame.test.ts): held, the slide turns a dial and the slice
## shows his place that far along w; let go, he is there only where his body is free; his x y z stay.

const ROOM := preload("res://rooms/blink.gd")
const E := 1e-6

var room: Room4
var space: Space4

func before_all() -> void:
	room = ROOM.new()
	space = room.space()

func after_each() -> void:
	for k in [KEY_W, KEY_E, KEY_Q, KEY_SPACE]:
		_key(k, false)

## Held for one tick with the dial turned to d, then let go.
static func blink(r: Room4, w: Walker4, d: float) -> void:
	r.play([[{"blink": true, "slide": d / (Blink4.DIAL * Walker4.DT)}, 1], [{}, 1]], Callable(), w)

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

static func _wheel(up: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	Input.parse_input_event(e)

func test_he_lands_only_where_free_his_x_y_z_kept() -> void:
	var landed := 0
	var refused := 0
	var w := room.walker()
	for xy in [Vector2(-1.5, -5.0), Vector2(-2.2, -6.5), Vector2(-1.0, -8.0), Vector2(-1.5, -10.4)]:
		for k in 41:
			var p := Vector4(xy.x, xy.y, ROOM.FLOOR, -2.0 + k * 0.1)
			if not space.is_free(p, w.up):
				continue
			for j in 25:
				var d := -Blink4.DIAL_MAX + j * 0.25
				w.place(p)
				blink(room, w, d)
				var q := p + Vector4(0, 0, 0, d)
				if d != 0.0 and space.is_free(q, w.up):
					landed += 1
					assert_almost_eq((w.feet - q).length(), 0.0, E, "open at %s dial %s: he is at %s" % [p, d, w.feet])
				else:
					refused += 1
					assert_almost_eq((w.feet - p).length(), 0.0, E, "shut at %s dial %s: he moved to %s" % [p, d, w.feet])
				assert_true(space.is_free(w.feet, w.up), "in rock at %s" % w.feet)
	assert_gt(landed, 100, "landed")
	assert_gt(refused, 100, "refused")

func test_a_wall_that_spans_every_near_w_is_passed_by_a_blink() -> void:
	var s := Space4.new()
	s.add_slab(Vector3(-5, -5, -1), Vector3(5, 5, 0))
	s.add(Space4.Box.new(Vector4(2, -5, 0, -1.5), Vector4(2.3, 5, 3, 1.5)))
	var w := Walker4.new(s, Vector4(0, 0, 0, 0), Vector3(0, 0, 1))
	var r := Room4.new()
	r.mechanic = "blink"
	r.play([[{"fwd": 1.0}, 120]], Callable(), w)
	assert_lt(w.feet.x, 2.0 - Space4.BODY + E, "walked through the wall: %s" % w.feet)
	blink(r, w, 2.0)
	assert_almost_eq(w.feet.w, 2.0, E)
	r.play([[{"fwd": 1.0}, 60]], Callable(), w)
	assert_gt(w.feet.x, 2.3 + Space4.BODY, "past the wall at w 2: %s" % w.feet)
	blink(r, w, -2.0)
	assert_almost_eq(w.feet.w, 0.0, E, "back on his w past the wall")

func test_a_blink_into_rock_leaves_him_where_he_was() -> void:
	for d in [1.0, -1.0, 0.6, -1.2]:
		var w := room.walker()
		blink(room, w, d)
		assert_almost_eq((w.feet - room.start).length(), 0.0, E, "dial %s: %s" % [d, w.feet])
		assert_has(w.events, "refused", "dial %s" % d)
		assert_does_not_have(w.events, "blink")

func test_held_the_slide_turns_the_dial_not_him_and_walking_never_changes_w() -> void:
	var w := room.walker()
	room.play([[{"blink": true, "slide": 1.0}, 30]], Callable(), w)
	var b: Blink4 = room.mech()
	assert_true(b.held)
	assert_almost_eq(b.dial, 30 * Blink4.DIAL * Walker4.DT, 1e-4)
	assert_eq(w.feet.w, room.start.w, "held, the slide moved him")
	room.play([[{"blink": true, "slide": 1.0}, 200]], Callable(), w)
	assert_eq(b.dial, Blink4.DIAL_MAX, "the dial stops at its reach")
	seed(11)
	for t in 600:
		var w0 := w.feet.w
		room.play([[{"blink": true, "fwd": randf() * 2 - 1, "strafe": randf() * 2 - 1, "yaw": randf() - 0.5,
			"slide": randf() * 2 - 1}, 1]], Callable(), w)
		assert_eq(w.feet.w, w0, "walking held")
		assert_lte(absf(b.dial), Blink4.DIAL_MAX)
	room.play([[{}, 1]], Callable(), w)
	assert_false(b.held)
	assert_eq(b.dial, 0.0, "let go, the dial is back at 0")

func test_the_room_is_not_out_without_the_blink() -> void:
	var path := room.path.map(func(p: Array) -> Array: return [p[0].merged({"blink": false}, true), p[1]])
	var w := room.play(path)
	assert_false(room.out(w), "out without a blink at %s" % w.feet)
	assert_almost_eq(w.feet.w, 0.0, 0.2, "slid out of the cell along w")

func test_held_the_slice_is_his_place_dialled_along_w_let_go_he_is_there() -> void:
	var p := Player4.new(space, room.start)
	p.walker.slice.yaw(room.heading)
	add_child_autofree(p)
	_key(KEY_SPACE, true)
	_key(KEY_E, true)
	Input.flush_buffered_events()
	for t in 50:
		p.step()
	var b: Blink4 = Mechanic4.find("blink")
	for m in p.mechanics:
		if m.id == "blink":
			b = m
	assert_almost_eq(b.dial, 2.0, 1e-4)
	assert_eq(p.walker.feet.w, 0.0, "held, he stays on his w")
	assert_almost_eq(Loft4.w, 2.0, 1e-4, "the preview is the slice at w + dial")
	_key(KEY_E, false)
	_wheel(false)
	Input.flush_buffered_events()
	p.step()
	assert_almost_eq(b.dial, 2.0 - Blink4.NOTCH, 1e-4, "a wheel notch turns the dial")
	_wheel(true)
	Input.flush_buffered_events()
	p.step()
	assert_almost_eq(b.dial, 2.0, 1e-4)
	_key(KEY_SPACE, false)
	Input.flush_buffered_events()
	p.step()
	assert_almost_eq(p.walker.feet.w, 2.0, 1e-4, "let go, he is there")
	assert_almost_eq(Loft4.w, 2.0, 1e-4)
	assert_almost_eq(Vector2(p.walker.feet.x, p.walker.feet.y).distance_to(Vector2(room.start.x, room.start.y)), 0.0, 1e-4)

func test_the_wheel_does_nothing_unless_held() -> void:
	var p := Player4.new(space, room.start)
	add_child_autofree(p)
	_wheel(true)
	Input.flush_buffered_events()
	p.step()
	p.step()
	assert_eq(p.walker.feet.w, 0.0)
