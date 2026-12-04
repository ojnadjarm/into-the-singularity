extends GutTest
## T2308: the bearer's rig: his feet on the tread, his crook's shoe planted, rest when he stands.

func _walked(seconds: float) -> BearerRig:
	var rig := BearerRig.new()
	for k in roundi(seconds * 60.0):
		rig.step(1.0 / 60.0, Vector3(0, 0, BearerRig.PACE), 0.0, 0.0)
	return rig

func test_his_feet_stay_within_2_cm_of_the_tread_through_a_walk() -> void:
	var rig := BearerRig.new()
	var worst := 0.0
	for k in 240:
		rig.step(1.0 / 60.0, Vector3(0, 0, BearerRig.PACE), 0.4 if k > 120 else 0.0, 0.0)
		for x in [-0.12, 0.0, 0.12]:
			worst = maxf(worst, absf(rig.at(Vector3(x, 0.0, 0.05)).y))
	assert_lt(worst, 0.02, "his soles within 2 cm of the ground")

func test_his_crook_s_shoe_does_not_slip_while_planted() -> void:
	var rig := _walked(2.0)
	var gone := 0.0
	var planted := INF
	var slip := 0.0
	var seen := 0
	for k in 240:
		rig.step(1.0 / 60.0, Vector3(0, 0, BearerRig.PACE), 0.0, 0.0)
		gone += BearerRig.PACE / 60.0
		var tip := rig.crook() * BearerRig.TIP
		if fposmod(rig.gait / TAU + 0.1, 1.0) < BearerRig.PLANT:
			if is_inf(planted):
				planted = tip.z + gone
			slip = maxf(slip, absf(tip.z + gone - planted))
			assert_almost_eq(tip.y, 0.0, 0.001, "planted on the ground")
			seen += 1
		else:
			planted = INF
	assert_gt(seen, 40, "it stands planted for a share of each cycle")
	assert_lt(slip, 0.005, "planted, the shoe stays where it stood")

func test_he_comes_to_rest_and_still_breathes() -> void:
	var rig := _walked(2.0)
	for k in 240:
		rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, 0.0)
	assert_eq(rig.walk, 0.0, "no walk left")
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
	assert_almost_eq(rig.at(head).y, up, 0.01, "and stands again")
