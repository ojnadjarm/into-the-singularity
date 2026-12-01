extends GutTest
## M2 (T2158): his lamp finds the dust of what lies beside the cut, within its reach along w (Lamp4).

## The chamber's lower half of the climbed flight: whole on w 0.85..2.0 (pack/chamber.glb).
const LOWER := Vector2(0.85, 2.0)

var pack: Pack4

func before_all() -> void:
	pack = Pack4.read("res://pack/chamber.glb")

func after_each() -> void:
	Loft4.slice_at(0.0)

func _loft(name: String) -> Pack4.Loft:
	for lo in pack.lofts:
		if lo.name == name:
			return lo
	return null

## A lamp under a light at w with energy, and the lower flight's dust body.
func _lamp(w: float, energy: float) -> Array:
	var light := OmniLight3D.new()
	var lamp := Lamp4.new(w, energy)
	light.add_child(lamp)
	var body := Loft4.new()
	body.build(_loft("lower"))
	var dust := lamp.dust_of(_loft("lower"), body)
	add_child_autofree(light)
	add_child_autofree(body)
	add_child_autofree(dust)
	return [light, lamp, dust]

# ported: film/hall/path/rules.py dust()
func test_dust_is_whole_in_the_span_and_none_past_the_reach() -> void:
	for w in [0.85, 1.4, 2.0]:
		assert_almost_eq(Lamp4.dust(LOWER, w, 0.3), 1.0, 1e-6, "in the span at %s" % w)
	assert_almost_eq(Lamp4.dust(LOWER, 0.7, 0.3), 0.5, 1e-6)
	assert_almost_eq(Lamp4.dust(LOWER, 2.15, 0.3), 0.5, 1e-6)
	for w in [0.55, 0.0, -3.0, 2.3, 5.0]:
		assert_almost_eq(Lamp4.dust(LOWER, w, 0.3), 0.0, 1e-6, "past the reach at %s" % w)
	assert_gt(Lamp4.dust(LOWER, 0.8, 0.3), Lamp4.dust(LOWER, 0.6, 0.3))

# ported: ghost.test.ts, the ghost beside him is his slice after the slide there
func test_the_dust_beside_the_cut_is_what_a_slide_to_it_shows() -> void:
	var lo := _loft("lower")
	assert_eq(Loft4.cut(lo, 0.7).size(), 0, "not in his cut at 0.7")
	var seen := Loft4.cut(lo, Lamp4.cut_w(lo.span, 0.7))
	assert_gt(seen.size(), 0)
	assert_eq(seen, Loft4.cut(lo, lo.span.x), "kata of it: its first whole w")
	assert_eq(Loft4.cut(lo, Lamp4.cut_w(lo.span, 2.2)), Loft4.cut(lo, lo.span.y), "ana of it: its last")
	assert_eq(Lamp4.cut_w(lo.span, 1.3), 1.3)

# ported: ghost.test.ts, the far ones off: only what lies within the reach shows, either side
func test_only_what_lies_beside_within_the_reach_shows() -> void:
	var l: Array = _lamp(0.0, 2.0)
	var dust: MeshInstance3D = l[2]
	for at in [[0.0, false], [0.7, true], [1.4, false], [2.15, true], [2.5, false]]:
		Loft4.slice_at(at[0])
		l[1].w = at[0]
		l[1]._process(0.0)
		assert_eq(dust.visible, at[1], "dust at w %s" % at[0])

func test_a_loft_whole_at_every_w_has_no_dust() -> void:
	var lamp: Lamp4 = autofree(Lamp4.new())
	var body: Loft4 = autofree(Loft4.new())
	body.build(_loft("landing"))
	assert_null(lamp.dust_of(_loft("landing"), body))

func test_the_dust_is_cut_as_its_loft_and_lit_by_the_lamp() -> void:
	var l: Array = _lamp(0.7, 2.0)
	var dust: MeshInstance3D = l[2]
	var mat: ShaderMaterial = dust.material_override
	assert_eq(mat.shader, Lamp4.DUST)
	assert_eq(mat.get_shader_parameter("span"), LOWER)
	assert_eq(mat.get_shader_parameter("n_stack"), 2)
	assert_eq(dust.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	Loft4.slice_at(0.7)
	l[1]._process(0.0)
	var c: Color = l[0].light_color.srgb_to_linear()
	assert_almost_eq(mat.get_shader_parameter("light"), Vector3(c.r, c.g, c.b) * 2.0, Vector3.ONE * 1e-5)
	assert_almost_eq(mat.get_shader_parameter("amount"), 0.5, 1e-5)
	assert_eq(mat.get_shader_parameter("lamp_at"), l[0].global_position)

func test_a_lamp_beside_him_in_w_is_dim_in_his_cut_and_its_dust_too() -> void:
	var l: Array = _lamp(0.7, 2.0)
	var mat: ShaderMaterial = l[2].material_override
	Loft4.slice_at(0.55)
	l[1]._process(0.0)
	assert_almost_eq(l[0].light_energy, 2.0 * 0.75, 1e-5)
	var c: Color = l[0].light_color.srgb_to_linear()
	assert_almost_eq(mat.get_shader_parameter("light"), Vector3(c.r, c.g, c.b) * 1.5, Vector3.ONE * 1e-5)
	assert_almost_eq(mat.get_shader_parameter("amount"), 0.5, 1e-5)

func test_the_lamp_off_shows_no_light_and_no_dust() -> void:
	var l: Array = _lamp(0.7, 2.0)
	Loft4.slice_at(0.7)
	l[1]._process(0.0)
	assert_true(l[2].visible)
	l[1].on = false
	l[1]._process(0.0)
	assert_false(l[0].visible)
	assert_false(l[2].visible)
	l[1].on = true
	l[1]._process(0.0)
	assert_true(l[0].visible)
	assert_true(l[2].visible)

func test_his_lamp_is_a_lamp4() -> void:
	var lamp: OmniLight3D = autofree(Look4.lamp(0.4))
	assert_true(lamp.get_child(0) is Lamp4)
