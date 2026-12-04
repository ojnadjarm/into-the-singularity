extends GutTest
## T2309, T2313: the air pass holds each term once and lets it go; an ana-light's beam is whole from its light while
## the slice is within its mouth along w (the seal at w 0), a bell begun below it past that, its spot's angle the cut's
## on its floor, none lit when the slice is past its reach.

func test_the_pass_holds_a_term_once_and_drops_it() -> void:
	var t := AirTerm.new()
	var had := AirPass.terms.size()
	AirPass.add(t)
	AirPass.add(t)
	assert_eq(AirPass.terms.size(), had + 1)
	AirPass.drop(t)
	assert_eq(AirPass.terms.size(), had)

func test_a_tier_sets_the_air_s_size_steps_and_terms() -> void:
	var was := LensPass.tier
	LensPass.tier = "low"
	assert_eq(AirPass.tier(), [4, 6, 1])
	LensPass.tier = "medium"
	assert_eq(AirPass.tier(), [4, 16, 2])
	LensPass.tier = was

func _seal_light() -> SpotLight3D:
	var stage := Node3D.new()
	var rig := Node3D.new()
	stage.add_child(rig)
	var spot := SpotLight3D.new()
	spot.basis = Basis(Vector3.RIGHT, -PI / 2.0)
	spot.position = Vector3(0, 6.5, 0)
	spot.add_child(Light4.new(1.2, 40.0, 1.8))
	rig.add_child(spot)
	add_child_autofree(stage)
	return spot

func test_the_beam_is_whole_within_its_mouth_a_bell_past_it_and_its_spot_is_its_floor_s() -> void:
	var spot := _seal_light()
	var a := AnaLight.at(spot, 6.5)
	assert_eq(spot.light_volumetric_fog_energy, 0.0, "no mist: the beam is the air's")
	Loft4.slice_at(0.0)
	a._process(0.0)
	assert_lt(absf(a.term.vecs[11]), a.mouth_w(), "the seal's beam whole from its oculus at w 0")
	assert_almost_eq(a.mouth_w() + 6.5 * a.spread_w(), 1.8, 1e-4, "as thick along w as its reach at its floor")
	var whole := AnaLight.MOUTH + 6.5 * AnaLight.TAN
	assert_almost_eq(spot.spot_angle, rad_to_deg(atan(whole * sqrt(1.0 - 1.2 * 1.2 / (1.8 * 1.8)) / 6.5)), 1e-3)
	Loft4.slice_at(1.2 + 1.6)
	a._process(0.0)
	assert_gt((1.6 - a.mouth_w()) / a.spread_w(), 1.0, "past its mouth: a bell begun below its light")
	Loft4.slice_at(1.2)
	a._process(0.0)
	assert_almost_eq(spot.spot_angle, rad_to_deg(atan(whole / 6.5)), 1e-3, "whole at its own w")
	Loft4.slice_at(1.2 + 2.4)
	a._process(0.0)
	assert_false(spot.visible, "the bell ends above the floor: none lit there")
	Loft4.slice_at(0.0)
	var t := a.term
	a.queue_free()
	await wait_process_frames(1)
	assert_false(t in AirPass.terms, "gone with it")
