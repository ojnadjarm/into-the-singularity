extends GutTest
## Light4: a light's share by the slice's distance along w, put on its Light3D when the slice moves.

func after_each() -> void:
	Loft4.slice_at(0.0)

func test_gain_is_whole_at_its_own_w_and_none_past_the_reach() -> void:
	assert_eq(Light4.gain(0.0, 0.3), 1.0)
	assert_eq(Light4.gain(0.3, 0.3), 0.0)
	assert_eq(Light4.gain(-2.0, 0.3), 0.0)
	assert_gt(Light4.gain(0.1, 0.3), Light4.gain(0.2, 0.3))
	assert_eq(Light4.gain(-0.1, 0.3), Light4.gain(0.1, 0.3))

func test_a_light_beside_the_slice_is_dim_and_out_past_its_reach() -> void:
	var lamp := OmniLight3D.new()
	var l4 := Light4.new(1.0, 2.0, 0.3)
	lamp.add_child(l4)
	Loft4.slice_at(1.0)
	add_child_autofree(lamp)
	assert_eq(lamp.light_energy, 2.0)
	Loft4.slice_at(1.15)
	l4._process(0.0)
	assert_almost_eq(lamp.light_energy, 1.5, 1e-5)
	Loft4.slice_at(2.0)
	l4._process(0.0)
	assert_eq(lamp.light_energy, 0.0)

func test_his_lamp_is_warm_shadowed_and_the_films_250_watts() -> void:
	var lamp: OmniLight3D = autofree(Look4.lamp(0.4))
	assert_true(lamp.shadow_enabled)
	assert_eq(lamp.light_color, Look4.shown(Look4.WARM))
	var l4: Light4 = lamp.get_child(0)
	assert_eq(l4.w, 0.4)
	assert_almost_eq(l4.energy, 250.0 / (4.0 * PI ** 2), 1e-6)

func test_the_grade_puts_value_into_the_dark_half_and_keeps_flames() -> void:
	assert_almost_eq(Look4.grade(Color(0.03, 0.03, 0.03)).v, 0.0, 1e-6, "L under 5.6 goes to black")
	var mid := Look4.grade(Color(0.5, 0.5, 0.5))
	assert_almost_eq(mid.r, 0.563, 0.01, "L 53.4 to 59.7")
	var stone := Look4.grade(Color(0.3, 0.32, 0.4))
	assert_gt(stone.b - stone.r, 0.4 - 0.3, "chroma up")
	var flame := Look4.grade(Color(1.0, 0.95, 0.6))
	assert_gt(flame.r - flame.b, 1.0 - 0.6, "a flame goes warmer")
	assert_almost_eq(flame.g, 0.95, 0.05)
	var haze := Look4.grade(Color(1.0, 1.0, 1.0))
	assert_almost_eq(haze.r, haze.b, 0.02, "pale haze as bright is no flame: it takes none of the flame's yellow")
