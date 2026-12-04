extends GutTest
## T2314: the feedback layer answers a move and changes no rule: at rest nothing bends and his camera is his walker's;
## a blink fires its beat, its cut and its shell (kata: run backward) and stops him two ticks; all of it ends.

const ROOM := preload("res://rooms/blink.gd")
const TWIST := preload("res://rooms/twist.gd")

var room: Room4

func before_all() -> void:
	room = ROOM.new()

func before_each() -> void:
	Shock4.on = true

func _player(r: Room4) -> Player4:
	var p := Player4.new(r.space(), r.start, r.up)
	p.walker = r.walker()
	p.set_physics_process(false)
	add_child_autofree(p)
	return p

## Ticks as the game runs them: a held tick is not his.
func _run(p: Player4, i: Dictionary, ticks: int) -> int:
	var held := 0
	for t in ticks:
		if p.shock.hold():
			held += 1
			continue
		var it := Intent.new()
		for k in i:
			it.set(k, i[k])
		for m in p.mechanics:
			m.before(p.walker, it)
		p.walker.tick(it)
		for m in p.mechanics:
			m.step(p.walker, it)
		p.shock.tick(p.walker, it, p.mechanics)
		p._place()
	return held

func test_at_rest_nothing_bends_and_the_camera_is_his() -> void:
	var p := _player(room)
	_run(p, {"fwd": 1.0}, 30)
	assert_false(p.shock.effect.busy())
	assert_eq(p.shock.stop, 0)
	assert_eq(p.camera.fov, 75.0)
	var eye := p.walker.eye()
	assert_almost_eq(p.camera.global_position, Pack4.TO_GODOT * Vector3(eye.x, eye.y, eye.z), Vector3.ONE * 1e-5)

func test_a_blink_cuts_the_room_sends_its_shell_and_stops_him() -> void:
	for dir in [1.0, -1.0]:
		var p := _player(room)
		watch_signals(p.shock)
		_run(p, {"blink": true, "slide": dir}, 50)
		assert_lt(p.shock.lens, 0.0, "a held blink draws his view in")
		assert_lt(p.camera.fov, 75.0)
		var held := _run(p, {}, 4)
		assert_has(p.walker.events, "blink")
		assert_almost_eq(p.walker.feet.w, 2.0 * dir, 1e-4)
		assert_signal_emitted_with_parameters(p.shock, "beat", ["blink", Pack4.TO_GODOT * Vector3(-1.5, -5.0, ROOM.FLOOR), dir])
		assert_eq(held, Shock4.BEATS.blink.stop)
		assert_eq(p.shock.shells.size(), 2)
		assert_true(p.shock.shells[1].plane, "the cut")
		var shell: Shock4.Shell = p.shock.shells[0]
		assert_eq(signf(shell.to - shell.from), dir, "outward ana, inward kata")
		assert_true(p.shock.effect.busy())
		_run(p, {}, 240)
		assert_false(p.shock.effect.busy(), "it ends")
		assert_eq(p.camera.fov, 75.0)

func test_a_refused_blink_rebounds_and_moves_nothing() -> void:
	var p := _player(room)
	_run(p, {"blink": true, "slide": 1.0}, 20)
	_run(p, {}, 3)
	assert_has(p.walker.events, "refused")
	assert_eq(p.walker.feet.w, 0.0)
	assert_eq(p.shock.shells.size(), 1)
	assert_false(p.shock.shells[0].plane)

func test_a_stake_sends_its_shell_to_the_reach_and_a_bend_holds_its_crease() -> void:
	var r: Room4 = TWIST.new()
	var p := _player(r)
	_run(p, {"alt": true}, 1)
	assert_has(p.walker.events, "stake")
	assert_eq(p.shock.shells[0].to, Twist4.R)
	_run(p, {"slide": 1.0}, 90)
	assert_eq(p.shock.shells.size(), 0)
	assert_eq(p.shock.effect.shells.size(), 1, "the crease stands while the bend does")
	assert_eq(p.shock.effect.shells[0][1], Twist4.R)

func test_off_it_does_nothing() -> void:
	Shock4.on = false
	var p := _player(room)
	_run(p, {"blink": true, "slide": 1.0}, 50)
	assert_eq(_run(p, {}, 4), 0)
	assert_has(p.walker.events, "blink")
	assert_false(p.shock.effect.busy())
	assert_eq(p.camera.fov, 75.0)
