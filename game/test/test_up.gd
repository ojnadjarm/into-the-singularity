extends GutTest
## M1 (T2152): the up-switch: a step from the foot of a flight whose up differs turns his up to it, the view eases over, off it onto normal ground he turns back.

const WALK := preload("res://test/test_walker4.gd")
const RUN := 0.3
const RISE := 0.2
const N := 8
const E := 1e-4
const AXES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]

## The world box of a box in the frame (f, r, u): a along f, b along r, c along u.
static func box(f: Vector3, r: Vector3, u: Vector3, a: Vector2, b: Vector2, c: Vector2, span := Vector2(-INF, INF)) -> Space4.Box:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for k in 8:
		var p := f * (a.y if k & 1 else a.x) + r * (b.y if k & 2 else b.x) + u * (c.y if k & 4 else c.x)
		lo = lo.min(p)
		hi = hi.max(p)
	return Space4.Box.new(Vector4(lo.x, lo.y, lo.z, span.x), Vector4(hi.x, hi.y, hi.z, span.y))

## A landing (top 0 along r, its edge at 0 along f) and, past its edge, a flight along f whose up is u; its first tread
## lies where his middle's pivot puts his feet. Returns the space and the flight.
static func level(f: Vector3, r: Vector3, u: Vector3, rock := false) -> Array:
	var s := Space4.new()
	s.add(box(f, r, u, Vector2(-3, 0), Vector2(-0.4, 0), Vector2(-1.3, 1.3)))
	var fl := Space4.Flight.new(r * Walker4.MID - u * (Walker4.MID + RISE), f, u, N, RUN, RISE, 2.6, 0.5, Space4.leaning(N))
	s.add(fl)
	if rock:
		s.add(box(f, r, u, Vector2(-1, 0.5), Vector2(0.5, 1.2), Vector2(-0.6, -0.3)))
	return [s, fl]

## A walker on the landing 1.5 back from its edge, up r, facing f, the flight his to turn on.
static func walker(lv: Array, f: Vector3, r: Vector3) -> Walker4:
	var p := -f * 1.5
	var w := Walker4.new(lv[0], Vector4(p.x, p.y, p.z, 0), r)
	for k in 4:
		var d := w.to_world(w.slice.F)
		if Vector3(d.x, d.y, d.z).distance_to(f) < E:
			break
		w.slice.yaw(PI / 2)
	w.turns = [lv[1]]
	return w

func free_check(s: Space4) -> Callable:
	return func(m: Walker4) -> void: assert_true(s.is_free(m.feet, m.up), "in rock at %s up %s" % [m.feet, m.up])

static func v3(v: Vector4) -> Vector3:
	return Vector3(v.x, v.y, v.z)

func test_a_step_from_the_foot_turns_his_up_to_the_flight_s_and_he_climbs_it_any_axis() -> void:
	for u: Vector3 in AXES:
		var a := u.abs().max_axis_index()
		var r := Vector3.ZERO
		r[(a + 1) % 3] = 1.0
		var f := Vector3.ZERO
		f[(a + 2) % 3] = 1.0
		var lv := level(f, r, u)
		var w := walker(lv, f, r)
		var ups := []
		WALK.hold(w, {"fwd": 1}, 150, func(m: Walker4) -> void:
			assert_true(lv[0].is_free(m.feet, m.up), "up %s: in rock at %s" % [u, m.feet])
			if ups.is_empty() or ups[-1] != m.up:
				ups.append(m.up))
		assert_eq(ups, [r, u], "up %s: his ups were %s" % [u, ups])
		assert_almost_eq(w.height(), -Walker4.MID + (N - 1) * RISE, E, "up %s: not on the top tread, feet %s" % [u, w.feet])
		assert_almost_eq(lv[0].ground(w.feet, w.up), w.height(), E, "up %s: not standing" % u)
		assert_has(w.events, "turn")

func test_the_view_turns_over_an_ease_not_a_cut_the_same_every_run() -> void:
	var runs := []
	for run in 2:
		var lv := level(Vector3.LEFT, Vector3.BACK, Vector3.UP)
		var w := walker(lv, Vector3.LEFT, Vector3.BACK)
		var seen := []
		WALK.hold(w, {"fwd": 1}, 90, func(m: Walker4) -> void: seen.append([v3(m.basis()[1]), v3(m.eye()), m.up]))
		runs.append(seen)
	var seen: Array = runs[0]
	assert_eq(runs[0], runs[1], "the turn is not the same twice")
	var at := -1
	for k in range(1, seen.size()):
		var turn := rad_to_deg(seen[k - 1][0].angle_to(seen[k][0]))
		assert_lt(turn, 8.0, "tick %d: the view turned %.1f degrees at once" % [k, turn])
		assert_lt(seen[k - 1][1].distance_to(seen[k][1]), 0.12, "tick %d: the eye jumped" % k)
		if at < 0 and seen[k][2] != seen[k - 1][2]:
			at = k
	assert_gt(at, 0, "he never turned")
	var eased := 0
	for k in range(at, seen.size()):
		if seen[k][0].angle_to(Vector3.UP) > 1e-3:
			eased += 1
	gut.p("the turn at tick %d eases over %d ticks" % [at, eased])
	assert_between(eased, 15, 45, "the ease is not short: %d ticks" % eased)
	assert_lt(seen[-1][0].angle_to(Vector3.UP), 1e-6, "the view did not settle on his new up")

func test_leaving_the_flight_onto_ground_with_normal_up_turns_him_back() -> void:
	var lv := level(Vector3.LEFT, Vector3.BACK, Vector3.UP)
	var w := walker(lv, Vector3.LEFT, Vector3.BACK)
	var check := free_check(lv[0])
	WALK.hold(w, {"fwd": 1}, 70, check)
	assert_eq(w.up, Vector3.UP)
	assert_gt(w.height(), -Walker4.MID + 2 * RISE - E, "he did not climb")
	WALK.hold(w, {"yaw": PI}, 1, check)
	WALK.hold(w, {"fwd": 1}, 90, check)
	assert_eq(w.up, Vector3.BACK, "off the flight his up is %s" % w.up)
	assert_almost_eq(w.height(), 0.0, E, "not on the landing: %s" % w.feet)
	assert_gt(w.feet.x, 0.5, "he did not walk back over the landing: %s" % w.feet)
	WALK.hold(w, {}, 60, check)
	assert_lt(v3(w.basis()[1]).angle_to(Vector3.BACK), 1e-6, "the view did not turn back")

func test_a_turn_that_would_put_his_body_in_rock_is_refused() -> void:
	var lv := level(Vector3.LEFT, Vector3.BACK, Vector3.UP, true)
	var w := walker(lv, Vector3.LEFT, Vector3.BACK)
	WALK.hold(w, {"fwd": 1}, 120, free_check(lv[0]))
	assert_eq(w.up, Vector3.BACK, "he turned into rock")
	assert_does_not_have(w.events, "turn")
	assert_between(w.feet.x, -E, 0.1, "he left the landing's edge: %s" % w.feet)
	assert_almost_eq(w.height(), 0.0, E)

func test_without_a_flight_to_turn_on_he_stops_at_the_edge() -> void:
	var lv := level(Vector3.LEFT, Vector3.BACK, Vector3.UP)
	var w := walker(lv, Vector3.LEFT, Vector3.BACK)
	w.turns = []
	WALK.hold(w, {"fwd": 1}, 120)
	assert_eq(w.up, Vector3.BACK)
	assert_between(w.feet.x, -E, 0.1)
