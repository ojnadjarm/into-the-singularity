extends GutTest
## T2367: the Fall answers a beat: its rings swell at an ana beat, narrow at a kata one, and come back; a refusal
## shuts his view on stone and opens it again; with the layer off, neither.

const ROOM := preload("res://rooms/blink.gd")

var room: Room4

func before_all() -> void:
	room = ROOM.new()

func before_each() -> void:
	Shock4.on = true
	Fall4.depth = 0.0
	Fall4.still()

func after_all() -> void:
	Fall4.still()

func _player() -> Player4:
	var p := Player4.new(room.space(), room.start, room.up)
	p.walker = room.walker()
	p.set_physics_process(false)
	add_child_autofree(p)
	return p

## Ticks as the game runs them, a frame each.
func _run(p: Player4, i: Dictionary, ticks: int) -> void:
	for t in ticks:
		if not p.shock.hold():
			var it := Intent.new()
			for k in i:
				it.set(k, i[k])
			for m in p.mechanics:
				m.before(p.walker, it)
			p.walker.tick(it)
			for m in p.mechanics:
				m.step(p.walker, it)
			p.shock.tick(p.walker, it, p.mechanics)
		Fall4.tick(p.walker.feet.w)

func test_a_blink_swells_the_rings_ana_narrows_them_kata_and_they_come_back() -> void:
	for dir in [1.0, -1.0]:
		Fall4.still()
		var p := _player()
		_run(p, {"blink": true, "slide": dir}, 50)
		assert_eq(Fall4.gulp, 0.0, "a held blink is no beat")
		var rest := Fall4.ring(0, 2.0 * dir)
		_run(p, {}, 2)
		assert_has(p.walker.events, "blink")
		assert_almost_eq(p.walker.feet.w, 2.0 * dir, 1e-4)
		assert_eq(signf(Fall4.gulp), dir, "wider ana, narrower kata")
		assert_gt(absf(Fall4.gulp), 0.2)
		assert_almost_eq(Fall4.now[0].w, rest * maxf(1.0 + Fall4.gulp, Fall4.GULP_FLOOR), 1e-5, "the lens reads the ring swollen")
		_run(p, {}, 240)
		assert_eq(Fall4.gulp, 0.0, "it comes back")
		assert_almost_eq(Fall4.now[0].w, rest, 1e-5)

func test_a_small_beat_moves_them_less_than_a_great_one() -> void:
	Fall4.beat("blink", Vector3.ZERO, 1.0)
	var great := Fall4.gulp
	Fall4.still()
	Fall4.beat("turn", Vector3.ZERO, 1.0)
	assert_gt(Fall4.gulp, 0.0)
	assert_lt(Fall4.gulp, great)

func test_a_ring_never_closes_on_a_beat() -> void:
	for n in 4:
		Fall4.beat("blink", Vector3.ZERO, -1.0)
	assert_gt(Fall4.ring(0, -5.0), 0.0)

func test_a_refusal_shuts_his_view_and_opens_it() -> void:
	var p := _player()
	_run(p, {"blink": true, "slide": 1.0}, 20)
	_run(p, {}, 3)
	assert_has(p.walker.events, "refused")
	assert_gt(p.shock.effect.term.w, 0.0, "shut on stone, the ana end's")
	assert_true(p.shock.effect.busy())
	_run(p, {}, 240)
	assert_eq(p.shock.effect.term.w, 0.0)
	assert_false(p.shock.effect.busy(), "it ends")

func test_off_the_fall_holds_still() -> void:
	Shock4.on = false
	var p := _player()
	_run(p, {"blink": true, "slide": 1.0}, 50)
	_run(p, {}, 4)
	assert_has(p.walker.events, "blink")
	assert_eq(Fall4.gulp, 0.0)
