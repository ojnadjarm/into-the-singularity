extends GutTest
## M6 (T2161): Hold fast: a banded body he holds comes with him along w and keeps the shape he sees; let go, it stays.

const BAR := preload("res://rooms/bar.gd")
const RAFT := preload("res://rooms/raft.gd")
const E := 1e-4
## The test bar: before him across +x, on w -0.4..0.4.
const LO := Vector4(1.0, -0.6, 0.5, -0.4)
const HI := Vector4(1.2, 0.6, 0.8, 0.4)

var space: Space4
var body: Body4
var lo: Pack4.Loft

func before_each() -> void:
	space = Space4.new()
	space.add_slab(Vector3(-20, -20, -1), Vector3(20, 20, 0))
	lo = Room4.box_loft("bar", "stone", LO, HI)
	body = Body4.new([lo], [Space4.Box.new(LO, HI)])
	body.add_to(space)

## Him at the origin facing the bar, looking down at it.
func _walker() -> Walker4:
	var w := Walker4.new(space, Vector4.ZERO, Vector3(0, 0, 1))
	w.slice.look(-0.6)
	return w

## n ticks of intent d through hold (and blink after it, when given).
static func _play(w: Walker4, hold: Hold4, d: Dictionary, n: int, blink: Blink4 = null) -> void:
	for t in n:
		var i := Intent.new()
		for k in d:
			i.set(k, d[k])
		hold.before(w, i)
		if blink:
			blink.before(w, i)
		w.tick(i)
		hold.step(w, i)
		if blink:
			blink.step(w, i)

func _span() -> Vector2:
	var box: AABB = body.parts[0].aabb()
	return body.parts[0].blocks(box.position, box.end)[0]

func test_the_held_body_s_span_moves_by_his_slide_and_a_released_one_not_at_all() -> void:
	var w := _walker()
	var hold := Hold4.new()
	_play(w, hold, {"use": true}, 1)
	assert_eq(hold.held, body, "held on use")
	for t in 20:
		_play(w, hold, {"use": true, "slide": 1.0}, 1)
		assert_almost_eq(_span(), Vector2(LO.w, HI.w) + Vector2(w.feet.w, w.feet.w), Vector2(E, E), "tick %d" % t)
	assert_almost_eq(w.feet.w, 20 * Walker4.SLIDE * Walker4.DT, E, "he slid")
	var at := body.shift
	_play(w, hold, {}, 1)
	assert_null(hold.held, "let go")
	for t in 20:
		_play(w, hold, {"slide": -1.0}, 1)
		assert_eq(body.shift, at, "released, tick %d" % t)
	assert_almost_eq(w.feet.w, at - 20 * Walker4.SLIDE * Walker4.DT, E, "he slid back alone")

func test_a_slide_that_takes_it_into_rock_stops_both_refused() -> void:
	# rock where the bar lies, from w 0.75 on: the bar may reach shift 0.35, he could go on
	space.add(Space4.Box.new(Vector4(LO.x, LO.y, LO.z, 0.75), Vector4(HI.x, HI.y, HI.z, 60)))
	var w := _walker()
	var hold := Hold4.new()
	_play(w, hold, {"use": true, "slide": 1.0}, 40)
	assert_has(w.events, "refused")
	assert_eq(w.events.count("refused"), 1, "said once while pushed")
	assert_lte(_span().y, 0.75 + E, "the bar is in the rock")
	assert_gt(_span().y, 0.75 - Walker4.SLIDE * Walker4.DT - E, "the bar stopped short")
	assert_almost_eq(body.shift, w.feet.w, E, "he stopped with it")
	_play(w, hold, {"slide": 1.0}, 40)
	assert_gt(w.feet.w, 0.8, "let go, he slides on")

func test_use_holds_only_a_banded_body_within_2_m_before_him_and_comes_before_the_blink() -> void:
	var w := _walker()
	var hold := Hold4.new()
	var blink := Blink4.new()
	_play(w, hold, {"use": true, "slide": 1.0}, 10, blink)
	assert_eq(hold.held, body)
	assert_false(blink.held, "the blink saw the use")
	assert_almost_eq(body.shift, w.feet.w, E)
	_play(w, hold, {}, 1, blink)
	# turned away, too far, or plain: the use is nobody's
	for c in [[PI, 0.0, true], [0.0, -1.5, true], [0.0, 0.0, false]]:
		body.banded = c[2]
		var v := _walker()
		v.place(Vector4(c[1], 0, 0, body.shift))
		v.slice.yaw(c[0])
		v.slice.look(-0.6)
		_play(v, hold, {"use": true}, 1, blink)
		assert_null(hold.held)
		assert_false(blink.held, "a use with nothing to hold began a blink")
		_play(v, hold, {}, 1, blink)

func test_the_collider_is_the_cpu_cut_of_the_shifted_loft_on_200_points() -> void:
	body.shift = 0.7
	var rng := RandomNumberGenerator.new()
	rng.seed = 2161
	var inside := 0
	for k in 200:
		var p := Vector4(rng.randf_range(0.9, 1.3), rng.randf_range(-0.7, 0.7), rng.randf_range(0.4, 0.9), rng.randf_range(0.0, 1.4))
		var c := body.cut(lo, p.w)
		var want := false
		if c.size() > 0:
			var box := AABB(c[0], Vector3.ZERO)
			for v in c:
				box = box.expand(v)
			var q := Vector3(p.x, p.y, p.z)
			want = q.x >= box.position.x and q.x <= box.end.x and q.y >= box.position.y and q.y <= box.end.y and q.z >= box.position.z \
				and q.z <= box.end.z
		assert_eq(space.solid(p), want, "at %s" % p)
		inside += int(want)
	assert_gt(inside, 30)
	assert_lt(inside, 170)

func test_each_room_s_path_ends_out_and_not_without_use_never_in_rock() -> void:
	for room: Room4 in [BAR.new(), RAFT.new()]:
		var s := room.space()
		var w := room.play(room.path, func(v: Walker4) -> void: assert_true(s.is_free(v.feet, v.up), "%s: in rock at %s" % [room.id, v.feet]))
		assert_true(room.out(w), "%s: not out, at %s" % [room.id, w.feet])
		assert_eq(w.fell, 0, room.id)
		var bare := room.path.map(func(p: Array) -> Array: return [p[0].merged({"use": false}, true), p[1]])
		w = room.play(bare)
		assert_false(room.out(w), "%s: out without use, at %s" % [room.id, w.feet])

func test_same_intents_twice_same_hash() -> void:
	for room: Room4 in [BAR.new(), RAFT.new()]:
		var hashes := []
		for k in 2:
			var w := room.play(room.path)
			hashes.append(hash([w.state_hash(), room.space().bodies.map(func(b: Body4) -> float: return b.shift)]))
		assert_eq(hashes[0], hashes[1], room.id)

func test_the_hold_costs_at_most_0_1_ms_a_tick() -> void:
	var room: Room4 = RAFT.new()
	var hold: Hold4 = room.mech()
	var w := room.walker()
	var us := 0
	var n := 0
	for part in room.path:
		for t in part[1]:
			var i := Intent.new()
			for k in part[0]:
				i.set(k, part[0][k])
			var t0 := Time.get_ticks_usec()
			hold.before(w, i)
			var t1 := Time.get_ticks_usec()
			w.tick(i)
			var t2 := Time.get_ticks_usec()
			hold.step(w, i)
			us += t1 - t0 + Time.get_ticks_usec() - t2
			n += 1
	assert_true(room.out(w))
	gut.p("hold: %.1f us a tick over the raft's %d ticks" % [float(us) / n, n])
	assert_lt(float(us) / n, 100.0)
