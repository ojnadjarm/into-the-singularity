extends GutTest
## T2290: the atmosphere's core: zone shares sum to 1, a blend is continuous along a line through two zones, a pocket
## lies over its zone, a mix of one mood is itself; slide_v is 0 at rest and signed on a slide.

static func _mood(k: float) -> Mood:
	var m := Mood.new()
	m.fill = Color(k, 0.5, 1.0 - k)
	m.fog_k = 0.01 + 0.04 * k
	m.mist = k
	return m

func _two() -> Atmos4:
	var a := Atmos4.new()
	autofree(a)
	a.add([Zone4.new(Vector4(0, 0, 0, -0.4), Vector4(10, 10, 4, 0.4), _mood(0.0), 2.0, 0.7)] as Array[Zone4], "a")
	a.add([Zone4.new(Vector4(11, 0, 0, 1.1), Vector4(20, 10, 4, 1.9), _mood(1.0), 2.0, 0.7)] as Array[Zone4], "b")
	return a

func test_shares_sum_to_one_wherever_a_zone_reaches() -> void:
	var a := _two()
	for i in 41:
		var p := Vector4(lerpf(0.0, 20.0, i / 40.0), 5.0, 2.0, lerpf(0.0, 1.5, i / 40.0))
		var s := a.shares(p)
		var sum := 0.0
		for z in s:
			sum += s[z]
		assert_true(s.is_empty() or is_equal_approx(sum, 1.0), "sum %.4f at %s" % [sum, p])

func test_a_blend_is_continuous_along_a_line_through_two_zones() -> void:
	var a := _two()
	var last := -1.0
	var steps := 400
	for i in steps + 1:
		var p := Vector4(lerpf(5.0, 15.0, float(i) / steps), 5.0, 2.0, lerpf(0.0, 1.5, float(i) / steps))
		var m := a.at(p)
		assert_not_null(m, "a mood at %s" % p)
		if last >= 0.0:
			assert_lt(absf(m.mist - last), 0.02, "no step at %s" % p)
		last = m.mist
	assert_almost_eq(a.at(Vector4(5, 5, 2, 0)).mist, 0.0, 1e-6)
	assert_almost_eq(a.at(Vector4(15, 5, 2, 1.5)).mist, 1.0, 1e-6)

func test_the_slide_s_midpoint_is_half_each() -> void:
	var a := Atmos4.new()
	autofree(a)
	a.add([Zone4.new(Vector4(0, 0, 0, -0.4), Vector4(10, 10, 4, 0.4), _mood(0.0), 2.0, 0.7)] as Array[Zone4], "a")
	a.add([Zone4.new(Vector4(0, 0, 0, 1.1), Vector4(10, 10, 4, 1.9), _mood(1.0), 2.0, 0.7)] as Array[Zone4], "b")
	assert_almost_eq(a.at(Vector4(5, 5, 2, 0.75)).mist, 0.5, 1e-4)

func test_a_pocket_lies_over_its_zone() -> void:
	var a := Atmos4.new()
	autofree(a)
	a.add([Zone4.new(Vector4(0, 0, 0, -1), Vector4(20, 20, 4, 1), _mood(0.0), 1.0, 0.3),
		Zone4.new(Vector4(8, 8, 0, -1), Vector4(12, 12, 4, 1), _mood(1.0), 1.0, 0.3, 1)] as Array[Zone4], "a")
	assert_almost_eq(a.at(Vector4(10, 10, 2, 0)).mist, 1.0, 1e-6)
	assert_almost_eq(a.at(Vector4(2, 2, 2, 0)).mist, 0.0, 1e-6)
	a.drop("a")
	assert_null(a.at(Vector4(10, 10, 2, 0)))

func test_a_mix_of_one_mood_is_itself() -> void:
	var m := _mood(0.3)
	var x := Mood.mix([m, m] as Array[Mood], PackedFloat32Array([0.2, 0.7]))
	for f in Mood.FIELDS:
		assert_true(is_equal_approx(x.get(f), m.get(f)) if x.get(f) is float else (x.get(f) as Color).is_equal_approx(m.get(f)), f)

func test_slide_v_is_0_at_rest_and_signed_on_a_slide() -> void:
	Field4.reset()
	for i in 30:
		Field4.tick(0.5, 1.0 / 60.0)
	assert_eq(Field4.slide_v, 0.0)
	var w := 0.5
	for i in 30:
		w += Walker4.SLIDE / 60.0
		Field4.tick(w, 1.0 / 60.0)
	assert_gt(Field4.slide_v, 0.9)
	for i in 30:
		w -= Walker4.SLIDE / 60.0
		Field4.tick(w, 1.0 / 60.0)
	assert_lt(Field4.slide_v, -0.9)
	for i in 120:
		Field4.tick(w, 1.0 / 60.0)
	assert_eq(Field4.slide_v, 0.0)
	Field4.reset()

func test_a_ring_widens_on_a_slide_ana_and_with_depth() -> void:
	Fall4.depth = 0.0
	var rest := Fall4.ring(0, 0.0)
	assert_gt(Fall4.ring(0, 0.4), rest)
	assert_gt(Fall4.ring(0, -5.0), 0.0, "a ring never closes")
	Fall4.depth = 1.0
	assert_gt(Fall4.ring(0, 0.0), rest)
	Fall4.depth = 0.0

func test_the_lens_drops_in_shut_rooms_at_low() -> void:
	var was := LensPass.tier
	LensPass.tier = "low"
	assert_true(LensPass.wanted(true))
	assert_false(LensPass.wanted(false))
	LensPass.tier = "medium"
	assert_true(LensPass.wanted(false))
	LensPass.tier = "off"
	assert_false(LensPass.wanted(true))
	LensPass.tier = was
