extends GutTest
## M8 (T2166): the far shadow on the GPU: the seal's screen box is dark exactly when Space4.shaded says so, the slab at
## 5 distances along w from the slice (the body itself in the slice, its twin beside it), in the room's own shaft
## (GPU only: tools/gpu-test.sh res://test/test_shadow_gpu.gd).

const SEAL := preload("res://rooms/seal.gd")
const MAIN := preload("res://scripts/main.gd")
const SIZE := Vector2i(960, 540)
## A box darker than this share of the lit one is shaded.
const DARK := 0.5

var view: SubViewport
var cam: Camera3D
var room: Room4
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://shadow_gpu")
	DirAccess.make_dir_recursive_absolute(out)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(Look4.dark())
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 70.0
	view.add_child(cam)
	room = SEAL.new()
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in SEAL.lofts():
		var n := Loft4.new()
		n.build(lo)
		Look4.dress(n, lo.material)
		stage.add_child(n)
	for b in room.space().bodies:
		for lo in b.lofts:
			var n := Loft4.new()
			n.build(lo)
			Look4.dress(n, lo.material)
			stage.add_child(n)
			b.show(n)
	for l in room.lights():
		stage.add_child(MAIN._hang(l, 0))
	view.add_child(stage)
	add_child(view)

func after_all() -> void:
	Loft4.slice_at(0.0)
	if view:
		view.free()

func test_the_seal_s_box_is_dark_exactly_when_shaded_says_so_at_5_offsets() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_shadow_gpu.gd")
		return
	# low beside the seal, under the slab's height, so the slab in the slice hides none of it
	var c: Vector3 = SEAL.SEAL[0]
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(c.x - 0.6, c.y + 2.2, 0.85), Pack4.TO_GODOT * c, Vector3.UP)
	var box := _box()
	assert_gt(box.get_area(), 3000.0, "the seal is in view")
	var s := room.space()
	var l: Vector3 = SEAL.SHAFT[0]
	Loft4.slice_at(0.0)
	room.slab.shift = 0.0
	Light4.stir += 1
	var lit := _mean(await _shot("home"), box)
	assert_false(s.shaded(l, c, 0.0, SEAL.SHAFT[3]), "home at 2.45: past the reach")
	# the slab's nearest w from the slice 0: in it, then 0.6, 1.6, 1.95 (reach 1.8), home 2.45
	for d in [0.0, 0.6, 1.6, 1.95, 2.45]:
		room.slab.shift = d - (SEAL.SLAB[0].w if d > 0.0 else (SEAL.SLAB[0].w + SEAL.SLAB[1].w) / 2.0)
		Light4.stir += 1
		var m := _mean(await _shot("d%.2f" % d), box)
		var shaded := s.shaded(l, c, 0.0, SEAL.SHAFT[3])
		gut.p("slab %.2f along w: seal mean L %.4f (lit %.4f), shaded %s" % [d, m, lit, shaded])
		assert_eq(m < DARK * lit, shaded, "slab %.2f along w" % d)
	room.slab.shift = 0.0

## The seal plate's screen box, 3 px in.
func _box() -> Rect2:
	var c: Vector3 = SEAL.SEAL[0]
	var h: float = SEAL.SEAL[1]
	var r := Rect2(cam.unproject_position(Pack4.TO_GODOT * c), Vector2.ZERO)
	for k in 4:
		r = r.expand(cam.unproject_position(Pack4.TO_GODOT * (c + Vector3(h if k & 1 else -h, h if k & 2 else -h, 0))))
	return r.grow(-3.0).intersection(Rect2(Vector2.ZERO, SIZE))

func _shot(name: String) -> Image:
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	return img

## Mean luminance in the box (the seal's plate seen from the side is a trapezoid: its middle half).
static func _mean(img: Image, box: Rect2) -> float:
	var r := Rect2i(box.grow_individual(-box.size.x / 4.0, -box.size.y / 4.0, -box.size.x / 4.0, -box.size.y / 4.0))
	var s := 0.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			s += img.get_pixel(x, y).get_luminance()
	return s / maxi(1, r.get_area())
