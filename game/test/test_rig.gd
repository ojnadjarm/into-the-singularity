extends GutTest
## Rig4: the film's rig (a fixture of pack/rig.json's shape) as Godot lights.

var rig: Rig4

func before_each() -> void:
	rig = Rig4.new("res://test/fixtures/rig.json")
	add_child_autofree(rig)

func after_each() -> void:
	Loft4.slice_at(0.0)

func test_a_spot_is_the_films_cone_colour_and_watts() -> void:
	var shaft: SpotLight3D = rig.get_node("shaft")
	assert_almost_eq(shaft.spot_angle, rad_to_deg(0.5) / 2.0, 1e-4, "Blender's cone is the whole angle")
	assert_eq(shaft.light_color, Look4.shown(Color(1.0, 0.7, 0.42)))
	assert_almost_eq((shaft.basis * Vector3.FORWARD).z, -1.0, 1e-5, "it looks down its way")
	assert_almost_eq(shaft.light_energy, 1000.0 / (4.0 * PI * PI), 1e-4)
	assert_true(shaft.shadow_enabled)

func test_only_the_lights_with_haze_light_the_air() -> void:
	assert_eq(rig.get_node("shaft").light_volumetric_fog_energy, 0.0, "T2246: the shaft lights no air")
	assert_eq(rig.get_node("rake").light_volumetric_fog_energy, 0.0)

func test_a_light_for_some_materials_lights_only_their_layer() -> void:
	assert_eq(rig.get_node("rake").light_cull_mask, Look4.LAYER.step)
	var body := Loft4.new()
	body.build(autofree(preload("res://test/test_light_gpu.gd").new())._box("tread", Vector3.ZERO, Vector3.ONE, Vector3.ZERO))
	Look4.dress(body, "step")
	assert_eq(body.layers & rig.get_node("rake").light_cull_mask, Look4.LAYER.step)
	Look4.dress(body, "stone")
	assert_eq(body.layers & rig.get_node("rake").light_cull_mask, 0)
	body.free()

func test_his_own_lamp_is_not_the_rigs_and_lamps_cast_no_shadow() -> void:
	assert_null(rig.get_node_or_null("own"))
	assert_false(rig.get_node("lamp1").shadow_enabled)

func test_a_rig_light_is_whole_at_every_w() -> void:
	Loft4.slice_at(5.0)
	var l4: Light4 = rig.get_node("shaft").get_child(0)
	l4.show_at(5.0)
	assert_almost_eq(rig.get_node("shaft").light_energy, 1000.0 / (4.0 * PI * PI), 1e-4)

func test_the_rigs_shadows_take_turns_on_a_slide() -> void:
	var a: Light4 = rig.get_node("shaft").get_child(0)
	var b: Light4 = rig.get_node("rake").get_child(0)
	assert_eq(a.every, Rig4.TURNS, "one turn a shadowed light, the last his lamp's")
	assert_ne(a.turn, b.turn)

func test_each_lamp_has_its_flame_and_the_shaft_its_dust() -> void:
	assert_eq(rig.get_node("flames").multimesh.instance_count, 1)
	assert_eq(rig.get_node("halos").multimesh.instance_count, 1)
	assert_eq(rig.get_node("dust").multimesh.instance_count, Rig4.MOTES)

func test_the_air_is_the_films_haze() -> void:
	var env := Environment.new()
	rig.air(env)
	assert_true(env.volumetric_fog_enabled)
	assert_almost_eq(env.volumetric_fog_density, 0.03, 1e-6)
	assert_almost_eq(env.volumetric_fog_anisotropy, 0.55, 1e-6)
