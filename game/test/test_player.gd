extends GutTest
## P3 (T2147): the player in the scene: keys and mouse through the input map drive his walker; the chamber is cut at his w.

const ROUTE := preload("res://test/test_route.gd")
const E := 1e-4

var space: Space4
var player: Player4

func before_all() -> void:
	space = Space4.read("res://pack/chamber.json")

func before_each() -> void:
	player = Player4.new(space, ROUTE.START)
	add_child_autofree(player)

func after_each() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_E, KEY_Q]:
		_key(k, false)

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

## One part of a route script ({intent: value}, ticks) as keys and mouse, then its ticks through the player.
static func feed(p: Player4, part: Array) -> void:
	var want: Dictionary = part[0]
	var slide: float = want.get("slide", 0.0)
	_key(KEY_W, want.get("fwd", 0.0) > 0.0)
	_key(KEY_E, slide > 0.0)
	_key(KEY_Q, slide < 0.0)
	if want.has("yaw"):
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(-want.yaw / Player4.MOUSE, 0.0)
		Input.parse_input_event(m)
	Input.flush_buffered_events()
	for t in part[1]:
		p.step()

func test_forward_and_the_route_s_slides_end_on_the_gallery() -> void:
	for part in ROUTE.script():
		feed(player, part)
	assert_true(ROUTE.on_gallery(player.walker), "he ended at %s" % player.walker.feet)

func test_forward_alone_at_w_0_does_not() -> void:
	for part in ROUTE.script(false):
		feed(player, part)
	assert_false(ROUTE.on_gallery(player.walker), "he reached the gallery without a slide: %s" % player.walker.feet)
	assert_lt(player.walker.feet.z, -4.5, "without a slide he left the low landing: %s" % player.walker.feet)

func test_his_w_is_the_slice_and_the_camera_is_at_his_eye() -> void:
	feed(player, [{"slide": 1}, 70])
	var w := player.walker.feet.w
	assert_almost_eq(w, 1.4, 0.01)
	assert_almost_eq(Loft4.w, w, E)
	var eye := player.walker.eye()
	assert_almost_eq(player.camera.global_position.distance_to(Pack4.TO_GODOT * Vector3(eye.x, eye.y, eye.z)), 0.0, E)

func test_d_steps_to_the_camera_s_right_and_the_mouse_turns_the_same_way() -> void:
	feed(player, [{"yaw": PI}, 1])
	var right := player.camera.global_basis.x
	var at := player.camera.global_position
	_key(KEY_D, true)
	Input.flush_buffered_events()
	for t in 10:
		player.step()
	assert_gt((player.camera.global_position - at).dot(right), 0.3, "D did not step to the camera's right")
	var ahead := -player.camera.global_basis.z
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(100, 0)
	Input.parse_input_event(m)
	Input.flush_buffered_events()
	player.step()
	assert_gt((-player.camera.global_basis.z).dot(right), ahead.dot(right) + 0.1, "the mouse to the right did not turn him right")

static func _click(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func test_f_is_the_hand_and_space_the_blink_one_at_a_time() -> void:
	_key(KEY_F, true)
	Input.flush_buffered_events()
	var i := player.read()
	assert_true(i.use)
	assert_false(i.blink, "F began a blink")
	_key(KEY_SPACE, true)
	Input.flush_buffered_events()
	i = player.read()
	assert_true(i.use)
	assert_false(i.blink, "a blink began under a held hand")
	_key(KEY_F, false)
	Input.flush_buffered_events()
	i = player.read()
	assert_false(i.use)
	assert_true(i.blink, "the hand let go: the blink waits no more")
	_key(KEY_SPACE, false)
	Input.flush_buffered_events()
	i = player.read()
	assert_false(i.use or i.blink)

func test_a_click_is_the_hand_but_not_the_click_that_takes_the_mouse_back() -> void:
	_click(true)
	assert_true(player.read().use)
	_click(false)
	player.read()
	player.hush()
	_click(true)
	assert_false(player.read().use, "the click that took the mouse back was a use")
	_click(false)
	player.read()
	_click(true)
	assert_true(player.read().use, "the next click")
	_click(false)
	player.read()

func test_each_verb_s_keys_and_buttons() -> void:
	var want := {"use": [KEY_F, JOY_BUTTON_RIGHT_SHOULDER, MOUSE_BUTTON_LEFT], "blink": [KEY_SPACE, JOY_BUTTON_A],
		"bend": [KEY_R, JOY_BUTTON_LEFT_SHOULDER], "stake": [KEY_G, JOY_BUTTON_Y], "lamp": [KEY_H, JOY_BUTTON_X]}
	for a in want:
		var got := []
		for e in InputMap.action_get_events(a):
			got.append(int(e.physical_keycode) if e is InputEventKey else int(e.button_index))
		assert_eq(got, want[a], a)
