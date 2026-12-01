extends GutTest
## Walker4 on synthetic Space4 levels at the fixed 60 Hz tick: the P2 movement facts, three ported from the pilot's test/lost.test.ts, and the two camera.test.ts tests deferred from C1.

const STAIR := preload("res://test/test_stair.gd")
const CHAMBER := preload("res://test/test_space4.gd")
const E := 1e-5

## An intent from a dictionary of its fields.
static func want(d := {}) -> Intent:
	var i := Intent.new()
	for k in d:
		i.set(k, d[k])
	return i

## n ticks of one intent; check(w) after each.
static func hold(w: Walker4, d: Dictionary, n: int, check := Callable()) -> void:
	var i := want(d)
	for k in n:
		w.tick(i)
		if check.is_valid():
			check.call(w)

func test_no_way_past_a_wall_at_his_w_a_way_after_a_slide() -> void:
	var s := STAIR.space([STAIR.slab(-3, 3, 0, 3, 2, 2.5, Vector2(-0.5, 0.5))])
	var w := Walker4.new(s, Vector4(0, 0, 0, 0))
	hold(w, {"fwd": 1}, 180)
	assert_almost_eq(w.feet.z, 2.0 - Space4.BODY, 0.05, "he walked through the wall at his w")
	assert_lt(w.feet.z, 2.0 - Space4.BODY + E)
	assert_has(w.events, "blocked")
	assert_eq(w.feet.w, 0.0, "walking moved him along w")
	hold(w, {"slide": 1}, 60)
	assert_almost_eq(w.feet.w, 1.2, E)
	hold(w, {"fwd": 1}, 120)
	assert_gt(w.feet.z, 3.0, "no way past it after the slide")

func test_he_stands_only_on_whole_steps() -> void:
	# each tread is there only within 0.3 of its own w: walking and sliding up it, the ground under his feet is a tread that holds at his w
	var f := STAIR.flight({"dw": 0.125, "hw": 0.3})
	var s := STAIR.space([f])
	var w := Walker4.new(s, Vector4(0, 0, 1, f.spans[0].x + 0.3))
	var stood := [0]
	var check := func(m: Walker4) -> void:
		assert_true(s.is_free(m.feet, m.up), "in rock at %s" % m.feet)
		if m.height() > 0.0 and absf(s.ground(m.feet, m.up) - m.height()) < E:
			stood[0] += 1
			assert_true(s.solid(m.feet - Vector4(0, 0.01, 0, 0)), "standing on air at %s" % m.feet)
	for k in 16:
		hold(w, {"fwd": 1}, 12, check)
		hold(w, {"slide": 1}, 7, check)
	assert_gt(w.height(), 3.9, "he did not climb it with walk and slide: feet %s" % w.feet)
	assert_gt(stood[0], 100)

func test_a_slide_into_rock_is_refused() -> void:
	var s := STAIR.space([STAIR.slab(-1, 1, 0.5, 3, -1, 1, Vector2(0.6, 1.0))])
	var w := Walker4.new(s, Vector4(0, 0, 0, 0))
	hold(w, {"slide": 1}, 60, func(m: Walker4) -> void: assert_true(s.is_free(m.feet, m.up), "in rock at %s" % m.feet))
	assert_almost_eq(w.feet.w, 0.6 - Space4.BODY, E)
	assert_has(w.events, "blocked")

func test_a_slide_that_takes_the_step_from_under_him_is_refused() -> void:
	var s := STAIR.space([STAIR.slab(-1, 1, 0, 1, -1, 3, Vector2(-0.5, 0.5)), STAIR.slab(-1, 1, 0, 0.5, -1, 3)])
	var w := Walker4.new(s, Vector4(0, 1, 0.5, 0))
	hold(w, {"slide": 1}, 60)
	assert_almost_eq(w.feet.w, 0.5, E)
	assert_eq(w.height(), 1.0)
	hold(w, {"slide": -1}, 120)
	assert_almost_eq(w.feet.w, -0.5, E)
	assert_eq(w.height(), 1.0)

func test_he_climbs_a_flight_whose_up_is_sideways() -> void:
	var s := Space4.new()
	s.add(Space4.Box.new(Vector4(-1, -50, -50, -INF), Vector4(0, 50, 50, INF)))
	s.add(Space4.Flight.new(Vector3(0, 0, 2), Vector3(0, 0, 1), Vector3.RIGHT, 16, 0.4, 0.25, 1.6, 0.3, Space4.leaning(16)))
	var w := Walker4.new(s, Vector4(0, 0, 1, 0), Vector3.RIGHT)
	assert_eq(w.height(), 0.0)
	hold(w, {"fwd": 1}, 240)
	assert_almost_eq(w.height(), 4.0, E, "on the wall's flight his feet are at %s" % w.feet)
	assert_gt(w.feet.z, 8.0)
	assert_eq(w.feet.y, 0.0, "he walked off his heading")
	assert_almost_eq(w.eye().x, 4.0 + Slice4.EYE, 0.01, "his eye is not above his feet along his up")

func test_he_steps_up_a_riser_under_step_and_not_one_over() -> void:
	for hu in [[Space4.STEP - 0.02, true], [Space4.STEP + 0.05, false]]:
		var w := Walker4.new(STAIR.space([STAIR.slab(-1, 1, 0, hu[0], 2, 6)]), Vector4(0, 0, 1, 0))
		hold(w, {"fwd": 1}, 60)
		assert_almost_eq(w.height(), hu[0] if hu[1] else 0.0, E, "riser %s" % hu[0])
		assert_eq(w.feet.z > 2.0, hu[1], "riser %s: at z %s" % [hu[0], w.feet.z])

func test_a_walk_over_a_deep_drop_is_refused_off_a_low_edge_he_falls() -> void:
	var w := Walker4.new(STAIR.space([STAIR.slab(-1, 1, 0, 2, -1, 3)]), Vector4(0, 2, 0, 0))
	hold(w, {"fwd": 1}, 120)
	assert_eq(w.height(), 2.0)
	assert_lt(w.feet.z, 3.0 + E)
	var v := Walker4.new(STAIR.space([STAIR.slab(-1, 1, 0, 1, -1, 3)]), Vector4(0, 1, 2.5, 0))
	var heights := []
	hold(v, {"fwd": 1}, 60, func(m: Walker4) -> void: heights.append(m.height()))
	assert_eq(v.height(), 0.0)
	assert_gt(v.feet.z, 3.5)
	var mid := heights.filter(func(h: float) -> bool: return h > 0.0 and h < 1.0 - Space4.STEP)
	assert_gt(mid.size(), 1, "he did not fall over time: %s" % [heights])
	for k in range(1, heights.size()):
		var dh: float = heights[k - 1] - heights[k]
		assert_true(dh < Walker4.FALL * Walker4.DT + E or (dh < Space4.STEP + E and heights[k] == 0.0), "faster than FALL at tick %d" % k)

func test_after_a_fall_into_the_sea_he_is_put_back_at_his_start() -> void:
	var s := Space4.new()
	s.add_slab(Vector3(-1, -1, -1), Vector3(1, 0, 1))
	var w := Walker4.new(s, Vector4(0, 0, 0, 0))
	w.drop = INF
	w.sea = -5.0
	hold(w, {"fwd": 1}, 60)
	hold(w, {}, 120)
	assert_eq(w.fell, 1)
	assert_has(w.events, "fell")
	assert_eq(w.feet, Vector4(0, 0, 0, 0))

## A seeded script of n intents: walk, slide, look and turn mixed.
static func script(seed: int, n: int) -> Array[Intent]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array[Intent] = []
	for k in n:
		out.append(want({"strafe": rng.randf_range(-1, 1), "fwd": rng.randf_range(-0.2, 1), "slide": rng.randf_range(-1, 1),
			"yaw": rng.randf_range(-0.05, 0.05), "pitch": rng.randf_range(-0.02, 0.02), "turn": rng.randf() < 0.1}))
	return out

func test_the_same_intents_twice_give_the_same_state_hash() -> void:
	var hashes := []
	for run in 3:
		var w := Walker4.new(STAIR.space([STAIR.flight({"dw": 0.125, "hw": 0.3}), STAIR.slab(2, 4, 0, 2, 0, 6, Vector2(0.5, 1.5))]),
			Vector4(0, 0, 1, 0))
		var s := script(5, 900)
		if run == 2:
			s[450].slide = -s[450].slide
		for i in s:
			w.tick(i)
		hashes.append(w.state_hash())
		gut.p("run %d: feet %s, hash %d" % [run, w.feet, hashes[-1]])
	assert_eq(hashes[0], hashes[1], "the same intents gave another state")
	assert_ne(hashes[0], hashes[2], "the hash missed a changed intent")

## Port of lost.test.ts: walking never changes w (random walking, looking and turning, held or not).
func test_walking_never_changes_w() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var w := Walker4.new(STAIR.space([STAIR.flight(), STAIR.slab(2, 4, 0, 2, 0, 6, Vector2(-0.5, 0.5))]), Vector4(0, 0, 1, 0))
	for n in 1500:
		var at := w.feet.w
		w.tick(want({"strafe": rng.randf_range(-1, 1), "fwd": rng.randf_range(-1, 1), "yaw": rng.randf() - 0.5,
			"pitch": rng.randf_range(-0.1, 0.1), "turn": rng.randf() < 0.4}))
		assert_eq(w.feet.w, at, "step %d: w moved without a slide" % n)

## Port of lost.test.ts: the turn is a held look, eased, back to level on release; he does not walk while turned.
func test_the_turn_is_a_held_look() -> void:
	var w := Walker4.new(STAIR.space([]), Vector4(0, 0, 0, 0))
	w.tick(want({"turn": true}))
	var at := w.feet
	var lifts := [w.slice.lift]
	var t := 0.0
	while t < 1.0 / Walker4.TURN + 0.1:
		w.tick(want({"turn": true, "fwd": 1, "yaw": 0.1}))
		lifts.append(w.slice.lift)
		t += Walker4.DT
	assert_eq(w.slice.lift, 1.0, "held, the slice is fully turned")
	var h := lifts.size() / 2
	assert_true(lifts[0] > 0.0 and lifts[0] < 0.01 and lifts[1] - lifts[0] < lifts[h] - lifts[h - 1], "it starts slow")
	for k in range(1, lifts.size()):
		assert_true(lifts[k] >= lifts[k - 1])
	assert_eq(w.feet, at, "turned, he walked")
	assert_gt(absf(w.slice.view_r().w), 0.999, "turned, his right is w")
	t = 0.0
	while t < 1.0 / Walker4.TURN + 0.1:
		w.tick(Intent.new())
		t += Walker4.DT
	assert_eq(w.slice.lift, 0.0, "released, the slice is level again")
	var b := w.slice.basis()
	assert_true(b[3].w == 1.0 and b[0].w == 0.0 and b[2].w == 0.0, "level: no w in his slice, the same handedness")
	w.tick(want({"fwd": 1}))
	assert_gt(w.feet.z, at.z, "level, he walks again")

## Port of lost.test.ts: the slide is the one way along w, level or turned.
func test_the_slide_is_the_one_way_along_w_level_or_turned() -> void:
	for turn in [false, true]:
		var w := Walker4.new(STAIR.space([]), Vector4(0, 0, 0, 0))
		hold(w, {"turn": turn}, 90)
		var p := w.feet
		hold(w, {"turn": turn, "slide": 1}, 60)
		assert_gt(w.feet.w - p.w, 1.0, "turned %s: no slide along w" % turn)
		assert_true(w.feet.x == p.x and w.feet.z == p.z, "turned %s: the slide left w" % turn)

## Port of camera.test.ts (deferred from C1): the vault (act 2's hollow box on |w| < 1) stops a level walk and yields to a walk through w.
func test_the_vault_stops_a_level_walk_and_yields_to_a_walk_through_w() -> void:
	var walls := [STAIR.slab(1.43, 1.57, 0, 2.57, 3.43, 6.57, Vector2(-1, 1)), STAIR.slab(-1.57, -1.43, 0, 2.57, 3.43, 6.57, Vector2(-1, 1)),
		STAIR.slab(-1.57, 1.57, 0, 2.57, 3.43, 3.57, Vector2(-1, 1)), STAIR.slab(-1.57, 1.57, 0, 2.57, 6.43, 6.57, Vector2(-1, 1))]
	var inside := func(p: Vector4) -> bool: return absf(p.x) < 1.4 and absf(p.z - 5.0) < 1.4 and absf(p.w) < 0.9
	var straight := Walker4.new(STAIR.space(walls), Vector4(0, 0, 0, 0))
	hold(straight, {"fwd": 1}, 200)
	assert_false(inside.call(straight.feet))
	assert_lt(straight.feet.z, 3.5)
	var w := Walker4.new(STAIR.space(walls), Vector4(0, 0, 0, 0))
	hold(w, {"fwd": 1}, 50)
	hold(w, {"slide": 1}, 90)
	hold(w, {"fwd": 1}, 75)
	hold(w, {"slide": -1}, 90)
	assert_true(inside.call(w.feet), "at %s" % w.feet)

## Port of camera.test.ts (deferred from C1): act 1's visitor, a ball of radius 1.3 on w = -2.4 cos(0.35 t), crosses his slice: absent, present, absent.
func test_the_visitor_crosses_the_slice_absent_present_absent() -> void:
	var w := Walker4.new(STAIR.space([]), Vector4(0, 0, -1, 0))
	var seen := func(t: float) -> float:
		var c := Vector4(0, 1.5, 4, -2.4 * cos(0.35 * t))
		return Math4.slice_radius(1.3, (c - w.eye()).dot(w.basis()[3]))
	assert_eq(seen.call(0.0), 0.0)
	assert_almost_eq(seen.call(PI / 0.7), 1.3, E)
	assert_eq(seen.call(PI / 0.35), 0.0)

func test_one_tick_on_the_chamber() -> void:
	var s := Space4.read("res://pack/chamber.json")
	var w := Walker4.new(s, CHAMBER.on_step(5, 3.0), Vector3(0, 0, 1))
	var i := script(3, 600)
	w.tick(i[0])
	var t0 := Time.get_ticks_usec()
	for k in range(1, i.size()):
		w.tick(i[k])
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / (i.size() - 1)
	gut.p("one walker tick on the chamber: %.3f ms (feet %s)" % [ms, w.feet])
	assert_lt(ms, 2.0)
