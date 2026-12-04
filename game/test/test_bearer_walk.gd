extends GutTest
## T2308: the bearer's rig; T2317 a ghost: he hovers clear of the tread, his crook hangs with him, rest when he stops.

func _walked(seconds: float) -> BearerRig:
	var rig := BearerRig.new()
	for k in roundi(seconds * 60.0):
		rig.step(1.0 / 60.0, Vector3(0, 0, BearerRig.PACE), 0.0, 0.0)
	return rig

func test_he_hovers_clear_of_the_tread_through_a_glide_and_a_stop() -> void:
	var rig := BearerRig.new()
	var least := INF
	var most := 0.0
	for k in 480:
		rig.step(1.0 / 60.0, Vector3(0, 0, BearerRig.PACE if k < 240 else 0.0), 0.4 if k > 120 else 0.0, 0.0)
		least = minf(least, rig.hover)
		most = maxf(most, rig.hover)
	assert_gt(least, 0.08, "never down on the tread")
	assert_lt(most, 0.3, "never far off it")

func test_his_crook_s_shoe_hangs_off_the_ground_and_he_bobs_at_rest() -> void:
	var rig := _walked(2.0)
	var low := INF
	var high := 0.0
	for k in 480:
		rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, 0.0)
		assert_gt(rig.tip().y, 0.05, "the shoe off the ground")
		if k > 240:
			low = minf(low, rig.hover)
			high = maxf(high, rig.hover)
	assert_gt(high - low, 0.02, "a bob at rest")

func test_his_wisps_trail_a_glide_and_swing_past_him_on_a_stop() -> void:
	var rig := _walked(2.0)
	assert_lt(rig.tail.z, -0.2, "his tips behind him")
	assert_gt(rig.lean.x, 0.2, "he leans into it")
	var past := 0.0
	var back := 0.0
	for k in 120:
		rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, 0.0)
		past = maxf(past, rig.tail.z)
		back = minf(back, rig.lean.x)
	assert_gt(past, 0.02, "his tips swing on ahead")
	assert_lt(back, -0.01, "he rocks back past upright")

func test_he_comes_to_rest_and_still_breathes() -> void:
	var rig := _walked(2.0)
	for k in 240:
		rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, 0.0)
	assert_eq(rig.glide, 0.0, "no glide left")
	assert_lt(rig.lean.length(), 0.003, "upright")
	var chest := Vector3(0.15, 1.2, 0.1)
	var a := rig.at(chest)
	for k in 66:
		rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, 0.0)
	assert_gt(rig.at(chest).distance_to(a), 0.001, "his chest moves with his breath")
	assert_lt(rig.swing.length(), 0.2, "his lantern near plumb")

func test_a_slide_sinks_and_turns_him_then_lets_go() -> void:
	var rig := BearerRig.new()
	var head := Vector3(0.0, 1.6, 0.05)
	var up := rig.at(head).y
	for k in 40:
		rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, BearerRig.SLIDE)
	assert_lt(rig.at(head).y, up - 0.03, "he sinks into a slide")
	for k in 120:
		rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, 0.0)
	assert_almost_eq(rig.at(head).y - rig.hover, up - BearerRig.HOVER, 0.01, "and is upright again, his bob apart")

## T2321: the highest of his wisps' tips (rig.gdshaderinc's RIG_WISPS, tip 0.31) as rig_point poses it, his lean apart.
func _tips(rig: BearerRig) -> float:
	var d2 := pow((0.62 - 0.31) / (0.62 - 0.14), 2.0)
	return 0.31 - 0.12 * d2 + (0.5 * Vector2(rig.tail.x, rig.tail.z).length() + 0.012) * d2 + rig.hover - 0.05 * absf(rig.slide)

func test_his_crook_s_shoe_hangs_over_his_wisps_tips_at_rest_and_in_a_glide() -> void:
	var rig := BearerRig.new()
	var least := INF
	for k in 600:
		rig.step(1.0 / 60.0, Vector3(0, 0, BearerRig.PACE if k > 120 and k < 360 else 0.0), 0.5 if k > 240 and k < 300 else 0.0, 0.0)
		least = minf(least, rig.tip().y - _tips(rig))
	assert_gt(least, 0.02, "the shoe over the tips")
