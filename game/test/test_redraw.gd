extends GutTest
## T2169: a slide draws a light's shadow again only when a caster in its range is cut otherwise; the rig and his lamp
## take turns, one redraw a frame.

const KEYED := preload("res://test/test_light_gpu.gd")

func after_each() -> void:
	Loft4.slice_at(0.0)
	Twist4.flat(0.0).show()

func _body(lo: Pack4.Loft) -> Loft4:
	var body := Loft4.new()
	body.build(lo)
	add_child_autofree(body)
	return body

func test_a_one_key_loft_changes_only_where_the_slice_crosses_its_span() -> void:
	var b := _body(Room4.box_loft("box", "stone", Vector4(0, 0, 0, 1.0), Vector4(1, 1, 1, 2.0)))
	assert_true(b.still)
	assert_false(b.changes(1.2, 1.8), "whole between")
	assert_false(b.changes(-3.0, 0.9), "gone before")
	assert_true(b.changes(0.9, 1.1), "comes in")
	assert_true(b.changes(1.9, 2.1), "goes out")
	b.set_instance_shader_parameter("shift", 1.0)
	assert_false(b.changes(2.2, 2.8), "carried by its shift")
	assert_true(b.changes(1.9, 2.1))

func test_a_keyed_loft_changes_across_its_keys_and_a_whole_still_one_is_never_tracked() -> void:
	var k := _body(autofree(KEYED.new())._box("k", Vector3.ZERO, Vector3.ONE, Vector3(0.5, 0, 0)))
	assert_false(k.still)
	assert_true(k.changes(0.3, 0.31))
	assert_false(k.changes(1.5, 2.0), "past its last key")
	assert_has(Loft4.changing, k)
	var lo := Room4.box_loft("whole", "stone", Vector4(0, 0, 0, -100.0), Vector4(1, 1, 1, 100.0))
	var whole := _body(lo)
	assert_does_not_have(Loft4.changing, whole, "one shape at every w")
	remove_child(k)
	assert_does_not_have(Loft4.changing, k, "out of the tree")

func test_a_light_redraws_for_a_changed_caster_in_its_range_only() -> void:
	var lamp := OmniLight3D.new()
	lamp.omni_range = 3.0
	lamp.shadow_enabled = true
	add_child_autofree(lamp)
	var near := _body(Room4.box_loft("near", "stone", Vector4(0, 0, 0, 1.0), Vector4(1, 1, 1, 2.0)))
	assert_false(Light4._moved(lamp, 1.2, 1.8), "nothing new")
	assert_true(Light4._moved(lamp, 0.9, 1.1), "a caster comes in")
	near.position = Vector3(10, 0, 0)
	assert_false(Light4._moved(lamp, 0.9, 1.1), "out of its range")
	near.position = Vector3.ZERO
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	assert_false(Light4._moved(lamp, 0.9, 1.1), "casts none")
	Twist4.tent(0.5, Vector4(0, 0, 0, 0)).show()
	assert_true(Light4._moved(lamp, 1.2, 1.8), "a bent slice: every cut moves")

func test_his_lamp_takes_the_rigs_last_turn() -> void:
	var l := Light4.new()
	Rig4.share(l)
	assert_eq(l.every, Rig4.TURNS)
	assert_eq(l.turn, Rig4.TURNS - 1)
	assert_eq(Rig4.TURNS, Rig4.SHADOWED.size() + 1)
	l.free()
	assert_eq(autofree(Look4.lamp()).omni_shadow_mode, OmniLight3D.SHADOW_CUBE, "his cage's bars on the wall")

func test_a_thin_light_leaves_the_far_shadows_twins_out_so_they_never_draw_its_shadow_again() -> void:
	var thin := OmniLight3D.new()
	thin.shadow_enabled = true
	thin.add_child(Light4.new(0.0, 1.0, Shade4.THICK / 2.0))
	add_child_autofree(thin)
	assert_eq(thin.light_cull_mask & Shade4.LAYER, 0, "a thin light")
	var thick := OmniLight3D.new()
	thick.shadow_enabled = true
	thick.add_child(Light4.new(0.0, 1.0, Shade4.THICK))
	add_child_autofree(thick)
	assert_ne(thick.light_cull_mask & Shade4.LAYER, 0, "a thick light sees them")
