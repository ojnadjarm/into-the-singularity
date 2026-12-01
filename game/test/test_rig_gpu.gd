extends GutTest
## A2: a rig light's watts reach a surface as the film's do: a floor of albedo a, d under a point light of W watts,
## shows a W / (4 pi^2 d^2) (GPU only: tools/gpu-test.sh).

const SIZE := Vector2i(320, 180)
const ALBEDO := 0.5
const WATTS := 40.0
const HEIGHT := 1.5

var view: SubViewport

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := Look4.dark()
	env.environment.adjustment_enabled = false
	view.add_child(env)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(0, 0, 2), Vector3.ZERO, Vector3.FORWARD)
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	var lo: Pack4.Loft = autofree(preload("res://test/test_light_gpu.gd").new())._box("floor", Vector3(-5, -5, -0.5), Vector3(5, 5, 0), Vector3.ZERO)
	var floor := Loft4.new()
	floor.build(lo)
	Look4.dress(floor, "dark")
	floor.mesh.surface_get_material(0).set_shader_parameter("albedo", Look4.shown(Color(ALBEDO, ALBEDO, ALBEDO)))
	stage.add_child(floor)
	var rig := Rig4.new("res://test/fixtures/rig.json")
	var lamp: OmniLight3D = rig.light({"name": "lamp1", "kind": "point", "pos": [0, 0, HEIGHT], "way": [0, 0, -1], "color": [1, 1, 1], "watts": WATTS,
		"radius": 0.05, "shadow": false, "haze": 0.0, "cone": 0.8, "blend": 0.3, "only": []})
	# far past the floor: its reach does not dim it there
	lamp.omni_range = 100.0
	stage.add_child(lamp)
	rig.free()
	view.add_child(stage)
	add_child(view)

func after_all() -> void:
	if view:
		view.free()
	Loft4.slice_at(0.0)

func test_a_lamps_watts_light_a_floor_as_the_films_do() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	Loft4.slice_at(0.0)
	for i in 4:
		await RenderingServer.frame_post_draw
	var seen := view.get_texture().get_image().get_pixel(SIZE.x / 2, SIZE.y / 2).srgb_to_linear().g
	var want := ALBEDO * WATTS / (4.0 * PI * PI * HEIGHT * HEIGHT)
	gut.p("floor under the lamp: %.4f, the film's %.4f" % [seen, want])
	assert_almost_eq(seen, want, 0.05 * want)
