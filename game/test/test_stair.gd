extends GutTest
## Port of the pilot's test/stair.test.ts on Space4 (pilot y up): the collider facts, walked in 2 cm strides; the walker's own (fall speed, the eye, the bot), the march and the GLSL are not colliders.

const UP := Vector3.UP
const AXES := {"x+": Vector3(1, 0, 0), "x-": Vector3(-1, 0, 0), "z+": Vector3(0, 0, 1), "z-": Vector3(0, 0, -1)}
## The pilot's ALLW: on every w.
const W := 50.0

static func flight(o := {}) -> Space4.Flight:
	var d := {"foot": Vector3(0, 0, 2), "axis": "z+", "n": 16, "run": 0.4, "rise": 0.25, "width": 1.6, "th": 0.3, "w0": 0.0, "dw": 0.0, "hw": W}
	d.merge(o, true)
	return Space4.Flight.new(d.foot, AXES[d.axis], UP, d.n, d.run, d.rise, d.width, d.th, Space4.leaning(d.n, d.w0, d.dw, d.hw))

static func ramp(o := {}) -> Space4.Ramp:
	var d := {"foot": Vector3(0, 0, 2), "axis": "z+", "len": 8.0, "rise": 2.0, "width": 1.6, "th": 0.3, "w0": 0.0, "dw": 0.0, "hw": W}
	d.merge(o, true)
	return Space4.Ramp.new(d.foot, AXES[d.axis], UP, d.len, d.rise, d.width, d.th, d.w0, d.dw, d.hw)

static func slab(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, w := Vector2(-W, W)) -> Space4.Box:
	return Space4.Box.new(Vector4(x0, y0, z0, w.x), Vector4(x1, y1, z1, w.y))

## The shapes over a floor at 0.
static func space(shapes: Array, floor := true) -> Space4:
	var s := Space4.new()
	for sh in shapes:
		s.add(sh)
	if floor:
		s.add_slab(Vector3(-50, -1, -50), Vector3(50, 0, 50))
	return s

## Feet after walking dist along dir in 2 cm strides: each stride lands on the ground (his body clear at the higher of his feet before and after); one into rock, or over a fall deeper than drop, is refused.
static func walk(s: Space4, p: Vector4, dir: Vector3, dist: float, drop := 1.2) -> Vector4:
	for k in roundi(dist / 0.02):
		var q := p + Vector4(dir.x, dir.y, dir.z, 0.0) * 0.02
		var g := s.ground(q, UP)
		if g == -INF or p.y - g > drop:
			break
		q.y = maxf(p.y, g)
		if not s.is_free(q, UP):
			break
		q.y = g
		p = q
	return p

func test_a_walk_up_a_flight_climbs_16_treads_to_feet_4_and_back_down_to_0() -> void:
	var s := space([flight()])
	var p := walk(s, Vector4(0, 0, 1, 0), Vector3(0, 0, 1), 7.3)
	assert_almost_eq(p.y, 4.0, 1e-6)
	assert_almost_eq(p.z, 8.3, 1e-4, "he stopped on the way")
	p = walk(s, p, Vector3(0, 0, -1), 7.3)
	assert_eq(p.y, 0.0)
	assert_almost_eq(p.z, 1.0, 1e-4)

func test_a_riser_higher_than_step_stops_him_one_under_it_does_not() -> void:
	for hu in [[Space4.STEP + 0.05, false], [Space4.STEP - 0.02, true]]:
		var p := walk(space([slab(-1, 1, 0, hu[0], 2, 6)]), Vector4(0, 0, 1, 0), Vector3(0, 0, 1), 1.5)
		assert_almost_eq(p.y, hu[0] if hu[1] else 0.0, 1e-6, "riser %s" % hu[0])
		assert_true(p.z > 2.0 if hu[1] else p.z < 2.0 - 0.2, "riser %s: at z %s" % [hu[0], p.z])

func test_a_walked_step_over_a_drop_is_refused_without_drop_he_steps_off() -> void:
	var s := space([slab(-1, 1, 0, 2, -1, 3)])
	var held := walk(s, Vector4(0, 2, 0, 0), Vector3(0, 0, 1), 2.0)
	assert_eq(held.y, 2.0)
	assert_lt(held.z, 3.0 + 1e-4)
	# without drop the stride off the edge lands on the floor (his fall over time is the walker's, P2)
	var off := walk(s, Vector4(0, 2, 2.9, 0), Vector3(0, 0, 1), 0.2, INF)
	assert_eq(off.y, 0.0)
	assert_gt(off.z, 3.0)

func test_a_slide_that_takes_the_tread_away_ends_there_and_he_is_on_what_is_below() -> void:
	var s := space([slab(-1, 1, 0, 1, -1, 3, Vector2(-0.5, 0.5)), slab(-1, 1, 0, 0.5, -1, 3)])
	var p := Vector4(0, 1, 0.5, 0)
	assert_eq(s.ground(p, UP), 1.0)
	assert_almost_eq(s.slide_room(p, UP), Vector2(0.5, 0.5), Vector2.ONE * 1e-6)
	assert_eq(s.ground(Vector4(0, 1, 0.5, 0.6), UP), 0.5)
	# rock that spans w 0.6 .. 1 where his body is: the slide stops a body short of it
	s.add(slab(-1, 1, 1.5, 3, -1, 3, Vector2(0.6, 1.0)))
	assert_true(s.is_free(p, UP))
	assert_almost_eq(s.slide_room(p, UP), Vector2(0.5, 0.6 - Space4.BODY), Vector2.ONE * 1e-6)
	assert_false(s.is_free(Vector4(0, 1, 0.5, 0.4), UP), "the slide's end is rock")

func test_a_flight_leaning_along_w_shows_4_or_5_treads_on_a_level_slice_and_is_not_climbed_at_one_w() -> void:
	var f := flight({"dw": 0.125, "hw": 0.3})
	var s := space([f])
	for k in 29:
		var w := 0.3 + 0.05 * k
		var n := 0
		for i in 16:
			n += int(s.solid(Vector4(0, (i + 1) * f.rise - 0.01, 2 + (i + 0.5) * f.run, w)))
		assert_true(n == 4 or n == 5, "level at w %s: %d treads" % [w, n])
	var p := walk(s, Vector4(0, 0, 1, f.spans[0].x + 0.3), Vector3(0, 0, 1), 7.3)
	assert_lt(p.y, 1.0, "at one w he stops at %s" % p.y)

func test_a_ramp_is_walked_up_and_down_and_one_whose_window_leans_ends_under_him() -> void:
	var s := space([ramp()])
	var p := walk(s, Vector4(0, 0, 1, 0), Vector3(0, 0, 1), 9.0)
	assert_true(p.y > 1.9 and p.y <= 2.0, "up: feet %s" % p.y)
	p = walk(s, p, Vector3(0, 0, -1), 9.0)
	assert_eq(p.y, 0.0)
	var lv := walk(space([ramp({"dw": 1.0, "hw": 0.3})]), Vector4(0, 0, 1, 0), Vector3(0, 0, 1), 9.0)
	assert_lt(lv.y, 0.8, "level, the leaning ramp ends under him at %s" % lv.y)
