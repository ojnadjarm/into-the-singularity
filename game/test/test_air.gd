extends GutTest
## T2309: the air pass holds each term once and lets it go; an ana-light's bell begins |dw| / TAN down from its light
## (the seal: 3.3 m at w 0), its spot's angle is the bell's on its floor, none lit when the bell ends above it.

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
	assert_eq(AirPass.tier(), [2, 8, 2])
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

func test_the_bell_begins_a_dw_over_tan_down_and_its_spot_is_its_floor_s() -> void:
	var spot := _seal_light()
	var a := AnaLight.at(spot, 6.5)
	assert_eq(spot.light_volumetric_fog_energy, 0.0, "no mist: the bell is the air's")
	Loft4.slice_at(0.0)
	a._process(0.0)
	assert_almost_eq(absf(a.term.vecs[11]) / AnaLight.TAN, 3.33, 0.05, "the seal's bell 3.3 m down at w 0")
	var floor_r := sqrt(6.5 * 6.5 * AnaLight.TAN * AnaLight.TAN - 1.2 * 1.2)
	assert_almost_eq(spot.spot_angle, rad_to_deg(atan(floor_r / 6.5)), 1e-3)
	Loft4.slice_at(1.2)
	a._process(0.0)
	assert_almost_eq(spot.spot_angle, rad_to_deg(atan(AnaLight.TAN)), 1e-3, "whole at its own w")
	Loft4.slice_at(1.2 + 2.4)
	a._process(0.0)
	assert_false(spot.visible, "the bell ends above the floor: none lit there")
	Loft4.slice_at(0.0)
	var t := a.term
	a.queue_free()
	await wait_process_frames(1)
	assert_false(t in AirPass.terms, "gone with it")
