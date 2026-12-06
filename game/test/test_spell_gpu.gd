extends GutTest
## T2368: a landing's flash is strong and readable: in the wick's room a plain cast on the screen never puts more than
## CAP of the picture over L 98 (500 W blew 6.2 %), and still lifts the picture (GPU only: tools/gpu-test.sh).

const MAIN := preload("res://main.tscn")
const Kit := preload("res://tools/still_kit.gd")
## The most of the picture over L 98 in any frame of the flash, and the least its mean L rises (of 100).
const CAP := 0.02
const LIFT := 4.0

var _look := Look4.look

func after_each() -> void:
	Look4.look = _look
	Kit.key(KEY_C, false)
	Input.flush_buffered_events()

func test_a_landing_s_flash_leaves_the_room_readable() -> void:
	if DisplayServer.get_name() == "headless":
		pending("needs a GPU: tools/gpu-test.sh")
		return
	Look4.look = "render"
	var main: Node = MAIN.instantiate()
	add_child_autofree(main)
	main.play(Hub.find("spell"))
	var p: Player4 = main.player
	p.set_physics_process(false)
	var sp: Spell4 = p.mechanics[0]
	var rest := Vector2.ZERO
	var most := 0.0
	var lift := 0.0
	var landed := 0
	for t in 90:
		Kit.key(KEY_C, t >= 20 and t < 38)
		Input.flush_buffered_events()
		if not p.shock.hold():
			p.step()
		if not sp.balls.is_empty() and sp.balls[0].landed:
			landed += 1
		if t != 19 and (landed == 0 or landed > 12):
			continue
		for i in 2:
			await RenderingServer.frame_post_draw
		var m := _white(get_viewport().get_texture().get_image())
		if t == 19:
			rest = m
		else:
			most = maxf(most, m.x)
			lift = maxf(lift, m.y - rest.y)
	gut.p("over L 98: rest %.4f, flash %.4f; mean L +%.1f" % [rest.x, most, lift])
	assert_gt(landed, 12, "the cast landed")
	assert_lt(most, CAP, "the flash blows the picture white")
	assert_gt(lift, LIFT, "no flash")

## The share of img over L 98, and its mean L.
static func _white(img: Image) -> Vector2:
	img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
	var over := 0
	var sum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y).srgb_to_linear()
			var lum := 0.2126729 * c.r + 0.7151522 * c.g + 0.072175 * c.b
			var l := 116.0 * (pow(lum, 1.0 / 3.0) if lum > 0.008856 else 7.787 * lum + 16.0 / 116.0) - 16.0
			sum += l
			over += int(l > 98.0)
	var n := float(img.get_width() * img.get_height())
	return Vector2(over / n, sum / n)
