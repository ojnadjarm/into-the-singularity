extends GutTest
## A1: his lamp's shadow follows the slide: a bar seen only by its shadow moves with w, and its shadow on the floor
## moves with it (GPU only: tools/gpu-test.sh).

const SIZE := Vector2i(640, 360)
## Pack coordinates (z up): the bar is at x -1 at w 0 and x 1 at w 1; the lamp at z 3 throws it to x -2, x 2.
const LAMP := Vector3(0, 0, 3)

var view: SubViewport
var cam: Camera3D

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(Look4.dark())
	cam = Camera3D.new()
	view.add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(0, 0, 8), Vector3.ZERO, Vector3.FORWARD)
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	stage.add_child(_body(_box("floor", Vector3(-5, -5, -0.5), Vector3(5, 5, 0), Vector3.ZERO)))
	var bar := _body(_box("bar", Vector3(-1.2, -1, 1.4), Vector3(-0.8, 1, 1.6), Vector3(2, 0, 0)))
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	stage.add_child(bar)
	view.add_child(stage)
	var lamp := Look4.lamp()
	lamp.position = Pack4.TO_GODOT * LAMP
	lamp.get_child(0).reach = 100.0
	view.add_child(lamp)
	add_child(view)

func after_all() -> void:
	if view:
		view.free()
	Loft4.slice_at(0.0)

func test_the_bars_shadow_follows_the_slide() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh")
		return
	Loft4.slice_at(0.0)
	var at0 := await _floor()
	assert_gt(at0[1], 0.02, "the floor is lit")
	assert_lt(at0[0], 0.3 * at0[1], "at w 0 the shadow lies at x -2")
	Loft4.slice_at(1.0)
	var at1 := await _floor()
	assert_lt(at1[1], 0.3 * at1[0], "at w 1 the shadow lies at x 2, and x -2 is lit again")

## The floor's value under x -2 and x 2.
func _floor() -> Array:
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	var out := []
	for x in [-2.0, 2.0]:
		var p := cam.unproject_position(Pack4.TO_GODOT * Vector3(x, 0, 0))
		out.append(img.get_pixel(int(p.x), int(p.y)).v)
	gut.p("floor at x -2, 2: %s" % [out])
	return out

func _body(lo: Pack4.Loft) -> Loft4:
	var body := Loft4.new()
	body.build(lo)
	Look4.dress(body, "stone")
	return body

## A box from a to b at w 0 that has moved by slide at w 1.
func _box(name: String, a: Vector3, b: Vector3, slide: Vector3) -> Pack4.Loft:
	var lo := Pack4.Loft.new()
	lo.name = name
	lo.material = "stone"
	lo.drawn = true
	lo.ws = PackedFloat32Array([0.0, 1.0])
	lo.span = Vector2(0.0, 1.0)
	var k0 := PackedVector3Array()
	var k1 := PackedVector3Array()
	for i in 8:
		k0.append(Vector3(b.x if i & 1 else a.x, b.y if i & 2 else a.y, b.z if i & 4 else a.z))
		k1.append(slide)
	lo.keys = [k0, k1]
	lo.uv.resize(8)
	lo.uv2.resize(8)
	lo.uv2.fill(Vector2(0, 1))
	lo.part.resize(8)
	lo.tris = PackedInt32Array([0, 1, 3, 0, 3, 2, 4, 7, 5, 4, 6, 7, 0, 5, 1, 0, 4, 5, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3])
	return lo
