extends GutTest
## L0 (T2144): the chamber's 4D route (film/hall/route.py, ROUTE.md): from the foot of the climbed flight to the gallery only by sliding along w.

const START := Vector4(7.6, -8.5, -4.6, 0.0)
## The gallery: the near wall's walk along the parapet, beyond the door wall (x, y and the floor's z).
const GALLERY := [Vector2(-6.8, -0.5), Vector2(-12.5, -11.3), 0.0]
## The climbed flight (world.STAIRS[0]).
const FOOT := Vector3(6.5, -8.5, -4.6)
const RUN := 6.7 / 23
const RISE := 4.58 / 23
const E := 1e-4

var space: Space4

func before_all() -> void:
	space = Space4.read("res://pack/chamber.json")

## The route: face the flight; slide to the lower half's w, climb it; slide to the upper half's w on the tread both share,
## climb it; slide back to the start's w on the landing, where the door is open; turn to the gallery and walk through.
## Without slides, the same walk at one w.
static func script(slides := true) -> Array:
	var s := 1.0 if slides else 0.0
	return [[{"yaw": PI}, 1], [{"slide": s}, 70], [{"fwd": 1}, 104], [{"slide": s}, 80], [{"fwd": 1}, 124],
		[{"slide": -s}, 150], [{"yaw": PI / 2}, 1], [{"fwd": 1}, 100]]

## The walker after the script from start; every tick he is clear of rock.
func walk(start: Vector4, slides := true) -> Walker4:
	var m := Walker4.new(space, start, Vector3(0, 0, 1))
	for part in script(slides):
		var i := Intent.new()
		for k in part[0]:
			i.set(k, part[0][k])
		for t in part[1]:
			m.tick(i)
			if not space.is_free(m.feet, m.up):
				assert_true(false, "in rock at %s" % m.feet)
				return m
	return m

static func on_gallery(m: Walker4) -> bool:
	return m.feet.x > GALLERY[0].x and m.feet.x < GALLERY[0].y and m.feet.y > GALLERY[1].x and m.feet.y < GALLERY[1].y \
		and absf(m.feet.z - GALLERY[2]) < 0.05

func test_the_start_is_on_the_low_landing() -> void:
	assert_almost_eq(space.ground(START, Vector3(0, 0, 1)), START.z, E)
	assert_true(space.is_free(START, Vector3(0, 0, 1)))

func test_forward_and_the_planned_slides_reach_the_gallery() -> void:
	var m := walk(START)
	assert_true(on_gallery(m), "he ended at %s" % m.feet)
	assert_almost_eq(m.feet.w, 0.0, 0.01, "he passed the door off its w")

func test_forward_alone_at_the_start_w_does_not() -> void:
	var m := walk(START, false)
	assert_false(on_gallery(m), "he reached the gallery without a slide: %s" % m.feet)
	assert_lt(m.feet.z, -4.5, "without a slide he left the low landing: %s" % m.feet)

func test_no_single_w_holds_the_route() -> void:
	for w in [-1.0, 0.0, 0.5, 1.4, 2.2, 3.0, 3.6, 4.5]:
		var m := walk(Vector4(START.x, START.y, START.z, w), false)
		assert_false(on_gallery(m), "at w %s alone he reached the gallery" % w)

func test_the_lower_half_lies_on_its_side_at_the_start_w_and_stands_at_its_own() -> void:
	for i in 10:
		var p := FOOT + Vector3(-(i + 0.5) * RUN, 0, (i + 1) * RISE)
		assert_almost_eq(space.ground(Vector4(p.x, p.y, p.z, 1.4), Vector3(0, 0, 1)), p.z, E, "step %d upright at w 1.4" % i)
		assert_lt(space.ground(Vector4(p.x, p.y, p.z, 0.0), Vector3(0, 0, 1)), p.z - 0.3, "step %d upright at w 0" % i)
	# on its side at w 0: its treads face +y, a walker whose up is +y stands on them
	var q := Vector4(FOOT.x - 0.5 * RUN, -9.6 + RISE, -3.8, 0.0)
	assert_almost_eq(space.ground(q, Vector3(0, 1, 0)), q.y, E, "no sideways tread at %s" % q)

func test_the_door_is_open_only_about_the_start_w() -> void:
	var at := Vector4(-1.5, -11.0, 0.0, 0.0)
	assert_true(space.is_free(at, Vector3(0, 0, 1)), "the door is shut at w 0")
	for w in [1.4, 3.0, -1.0]:
		at.w = w
		assert_false(space.is_free(at, Vector3(0, 0, 1)), "the door is open at w %s" % w)
