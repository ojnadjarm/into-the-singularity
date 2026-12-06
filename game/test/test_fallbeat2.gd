extends GutTest
## T2373: a beat draws his whole view toward the great hole (ShockPass.pull), a hole in sight or not, away at a kata
## end, and lets it go; a small beat draws it less; with the layer off, not at all.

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

func _run(p: Player4, ticks: int) -> void:
	for t in ticks:
		if not p.shock.hold():
			var it := Intent.new()
			p.walker.tick(it)
			p.shock.tick(p.walker, it, p.mechanics)

func test_a_beat_draws_his_view_to_the_great_hole_and_lets_go() -> void:
	for end in [1.0, -1.0]:
		Fall4.still()
		var p := _player()
		_run(p, 2)
		assert_eq(p.shock.effect.pull, Vector3.ZERO, "at rest none")
		assert_false(p.shock.effect.busy())
		p.shock.fire("turn", Vector3.ZERO, end)
		_run(p, 1)
		var small := p.shock.effect.pull
		assert_gt(small.dot(Fall4.dir(0)) * end, 0.0, "toward the great hole ana, away kata")
		p.shock.fire("fell", Vector3.ZERO, end)
		_run(p, 1)
		var great := p.shock.effect.pull
		assert_gt(great.length(), 2.0 * small.length(), "a great beat draws it more")
		assert_between(great.length(), 0.02, 0.08, "felt, never a lurch (rad)")
		assert_almost_eq(absf(great.normalized().dot(Fall4.dir(0))), 1.0, 1e-4)
		assert_true(p.shock.effect.busy(), "drawn with no shell in sight")
		_run(p, 300)
		assert_eq(p.shock.effect.pull, Vector3.ZERO, "let go")
		assert_false(p.shock.effect.busy())

func test_off_his_view_is_not_drawn() -> void:
	Shock4.on = false
	var p := _player()
	p.shock.fire("fell", Vector3.ZERO, 1.0)
	_run(p, 2)
	assert_eq(p.shock.effect.pull, Vector3.ZERO)
