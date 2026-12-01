extends GutTest
## Port of film/hall/test_path.py on Space4: the played flight of rules.py (T2074), each step a collider whole on its own w; the route is lawful, and no single cut holds it.

const N := 23
const S0 := 11.2
const S1 := 22.25
const PACE := 1.7
const SLOPE := 0.07
const HALF := 0.16
const RAMP := 0.06
const THICK := 21
const FEET := 0.55
## world.STAIRS[0], the climbed flight (pack coordinates, z up).
const FOOT := Vector3(6.5, -8.5, -4.6)
const ALONG := Vector3(-1, 0, 0)
const UP := Vector3(0, 0, 1)
const RUN := 6.7 / N
const RISE := 4.58 / N

var space: Space4
var route: Array[PackedFloat64Array]

func before_all() -> void:
	var spans := PackedVector2Array()
	for i in N:
		var a := span(i)
		spans.append(Vector2(a.x + RAMP, a.y - RAMP))
	space = Space4.new()
	space.add(Space4.Flight.new(FOOT, ALONG, UP, N, RUN, RISE, 2.6, 0.5, spans, 0.03))
	route = plan()

## rules.span: the w between which step i is in the cut at all.
static func span(i: int) -> Vector2:
	var c := SLOPE * (i + 0.5 - S0)
	return Vector2(c - HALF, 60.0 if i >= THICK else c + HALF)

static func under(s: float) -> Array[int]:
	var out: Array[int] = []
	for d in [-FEET, 0.0, FEET]:
		var i := floori(clampf(s + d, 0.0, N - 1e-9))
		if not out.has(i):
			out.append(i)
	return out

static func room(s: float) -> Vector2:
	var r := Vector2(-INF, INF)
	for i in under(s):
		r = Vector2(maxf(r.x, span(i).x + RAMP), minf(r.y, span(i).y - RAMP))
	return r

## rules.plan: w at n places from S0 to S1, the middle of the room smoothed over a step and kept inside it.
static func plan(n := 400) -> Array[PackedFloat64Array]:
	var s := PackedFloat64Array()
	var lo := PackedFloat64Array()
	var hi := PackedFloat64Array()
	var mid := PackedFloat64Array()
	for j in n:
		s.append(S0 + (S1 - S0) * j / (n - 1))
		var r := room(s[j])
		lo.append(r.x)
		hi.append(r.y)
		mid.append((r.x + minf(r.y, r.x + 2 * (HALF - RAMP))) / 2)
	var k := maxi(int(n / (S1 - S0)), 1)
	var w := PackedFloat64Array()
	for j in n:
		var m := 0.0
		for d in range(-k, k + 1):
			m += mid[clampi(j + d, 0, n - 1)]
		w.append(maxf(clampf(m / (2 * k + 1), lo[j], hi[j]), w[j - 1] if j > 0 else -INF))
	return [s, w]

## rules.place: (s, w) t seconds into the play.
func place(t: float) -> Vector2:
	var s := minf(S0 + PACE * t, S1)
	var xs := route[0]
	var j := clampi(xs.bsearch(s) - 1, 0, xs.size() - 2)
	return Vector2(s, lerpf(route[1][j], route[1][j + 1], (s - xs[j]) / (xs[j + 1] - xs[j])))

## Just under the middle of step i's top, at w.
static func tread(i: int, w: float) -> Vector4:
	var p := FOOT + ALONG * (i + 0.5) * RUN + UP * ((i + 1) * RISE - 0.01)
	return Vector4(p.x, p.y, p.z, w)

func test_every_step_under_him_is_whole() -> void:
	var t := 0.0
	while t <= (S1 - S0) / PACE + 1e-9:
		var sw := place(t)
		for i in under(sw.x):
			assert_true(space.solid(tread(i, sw.y)), "t %.3f s %.2f w %.3f step %d" % [t, sw.x, sw.y, i])
		t += 1.0 / 24

func test_no_single_cut_holds_the_route() -> void:
	for k in 300:
		var w := -1.0 + 0.01 * k
		var all := true
		for i in range(int(S0), int(S1) + 1):
			all = all and space.solid(tread(i, w))
		assert_false(all, "w %.2f" % w)

func test_the_slide_is_one_way_and_each_one_inside_slide_room() -> void:
	var t := 0.0
	var last := place(0.0)
	while t < (S1 - S0) / PACE:
		t += 1.0 / 24
		var sw := place(t)
		var i := floori(last.x)
		var p := FOOT + ALONG * last.x * RUN + UP * (i + 1) * RISE
		var feet := Vector4(p.x, p.y, p.z, last.y)
		assert_almost_eq(space.ground(feet, UP), FOOT.z + (i + 1) * RISE, 1e-6, "s %.2f: not on step %d" % [last.x, i])
		var r := space.slide_room(feet, UP)
		assert_true(sw.y >= last.y and sw.y - last.y <= r.y + 1e-6, "s %.2f: w %.4f -> %.4f, room %s" % [last.x, last.y, sw.y, r])
		last = sw
