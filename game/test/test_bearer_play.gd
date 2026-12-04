extends GutTest
## T2315: the bearer in play: he stands on the walker's tread as it walks (stairs too), the follow view leaves the player's camera to its mechanics
## and never stands in stone, his glide leaves a wake (T2317: a ghost, no steps).

const MAIN := preload("res://main.tscn")
var main: Node

func before_each() -> void:
	main = MAIN.instantiate()
	add_child_autofree(main)

func _walk(seconds: float, intent := {"fwd": 1.0}) -> float:
	var view: BearerView = main.bearer
	var p: Player4 = main.player
	var worst := 0.0
	for k in roundi(seconds * 60.0):
		var i := Intent.new()
		for key in intent:
			i.set(key, intent[key])
		for m in p.mechanics:
			m.before(p.walker, i)
		p.walker.tick(i)
		for m in p.mechanics:
			m.step(p.walker, i)
		p._place()
		view._physics_process(1.0 / 60.0)
		view._process(1.0 / 60.0)
		view.him._process(1.0 / 60.0)
		view.dust._process(1.0 / 60.0)
		var w := p.walker
		var ground := w.space.ground(w.feet, w.up)
		var at := Pack4.TO_GODOT.inverse() * view.him.global_position
		worst = maxf(worst, absf(at.dot(w.up) - ground))
	return worst

func test_his_feet_stay_on_the_tread_within_2_cm_as_he_walks_the_chamber_s_stairs() -> void:
	main.bearer.follows = true
	var p: Player4 = main.player
	var from := p.walker.height()
	var worst := _walk(3.0)
	assert_ne(p.walker.height(), from, "he climbed or went down")
	assert_lt(worst, 0.02, "his feet on the tread under him")

func test_the_eye_view_is_the_player_s_camera_and_he_is_not_drawn() -> void:
	var view: BearerView = main.bearer
	assert_false(view.follows, "a test run opens on the eye")
	assert_true(main.player.camera.current)
	assert_false(view.him.visible)
	view.follows = true
	assert_true(view.camera.current, "follow: his camera")
	view.follows = false
	assert_true(main.player.camera.current, "back to the eye")
	assert_false(view.him.visible)

func test_the_follow_camera_looks_where_the_eye_looks_and_stands_clear_of_stone() -> void:
	main.bearer.follows = true
	var view: BearerView = main.bearer
	var p: Player4 = main.player
	for k in 6:
		_walk(0.5, {"fwd": 1.0, "yaw": 0.03})
		var at := Pack4.TO_GODOT.inverse() * view.camera.global_position
		assert_false(p.walker.space.solid(Vector4(at.x, at.y, at.z, p.walker.feet.w)), "the camera in the air")
		assert_almost_eq((-view.camera.global_basis.z).dot(-p.camera.global_basis.z), cos(BearerView.DOWN), 0.01, "the eye's look, a little down")

func test_his_glide_leaves_a_wake_and_hovering_still_none() -> void:
	main.bearer.follows = true
	var dust: BearerDust = main.bearer.dust
	_walk(1.0, {})
	assert_eq(dust.emitted, 0, "no wake still")
	_walk(1.0)
	assert_gt(dust.emitted, 4, "motes off his wisps")
