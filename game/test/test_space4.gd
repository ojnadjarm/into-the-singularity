extends GutTest
## Space4 against the CPU cut (CutRef) of the same 4D bodies, and the chamber's colliders from film/hall/export.py.

const STAIR := preload("res://test/test_stair.gd")
const W := 50.0
## world.STAIRS[0], the flight he climbed, and the w each step stands upright on since L0 (film/hall/route.py: steps 0-9, 10, 11-22).
const FOOT := Vector3(6.5, -8.5, -4.6)
const RUN := 6.7 / 23
const RISE := 4.58 / 23
const UPRIGHT := [[0, 10, Vector2(0.85, 2.0)], [10, 11, Vector2(0.85, 3.6)], [11, 23, Vector2(2.4, 3.6)]]

var rng := RandomNumberGenerator.new()

## The unit tesseract's body moved by p -> m p + t (hints by the inverse transpose).
static func parallelotope(m: Projection, t: Vector4) -> CutRef.Body:
	var b := CutRef.box(-Vector3.ONE, Vector3.ONE)
	var body := CutRef.loft([b.V, b.V], PackedFloat32Array([-1, 1]), b.F, true)
	var i4 := m.inverse()
	var nm := Projection(Vector4(i4.x.x, i4.y.x, i4.z.x, i4.w.x), Vector4(i4.x.y, i4.y.y, i4.z.y, i4.w.y),
		Vector4(i4.x.z, i4.y.z, i4.z.z, i4.w.z), Vector4(i4.x.w, i4.y.w, i4.z.w, i4.w.w))
	for i in body.P.size():
		body.P[i] = m * body.P[i] + t
	for i in body.N.size():
		body.N[i] = nm * body.N[i]
	return body

## A box in a frame's local axes (along, up, across, w): centre c, half-sizes h.
static func framed(f: Object, c: Vector4, h: Vector4) -> CutRef.Body:
	var m := Projection(Vector4(f.along.x, f.along.y, f.along.z, 0) * h.x, Vector4(f.up.x, f.up.y, f.up.z, 0) * h.y,
		Vector4(f.across.x, f.across.y, f.across.z, 0) * h.z, Vector4(0, 0, 0, h.w))
	var o: Vector3 = f.foot + f.along * c.x + f.up * c.y + f.across * c.z
	return parallelotope(m, Vector4(o.x, o.y, o.z, c.w))

## The bodies of a shape, made from its numbers apart from Space4's queries.
static func bodies(sh: Object) -> Array[CutRef.Body]:
	var out: Array[CutRef.Body] = []
	if sh is Space4.Box:
		var c: Vector4 = (sh.lo + sh.hi) / 2
		var h: Vector4 = (sh.hi - sh.lo) / 2
		out.append(parallelotope(Projection(Vector4(h.x, 0, 0, 0), Vector4(0, h.y, 0, 0), Vector4(0, 0, h.z, 0), Vector4(0, 0, 0, h.w)), c))
	elif sh is Space4.Flight:
		for i in sh.n:
			var s: Vector2 = sh.spans[i]
			if s.x <= s.y:
				out.append(framed(sh, Vector4((2 * i + 1) * sh.run + sh.lap, (2 * i + 1) * sh.rise - sh.th, 0, s.x + s.y) / 2,
					Vector4(sh.run + sh.lap, sh.rise + sh.th, sh.width, s.y - s.x) / 2))
	else:
		# u1 runs along it as its top climbs and its w window leans, u2 its thickness, u3 across, u4 the window
		var L: float = sh.length
		var k: float = sh.rise / L
		var a: Vector3 = sh.along * L / 2 + sh.up * k * L / 2
		var m := Projection(Vector4(a.x, a.y, a.z, sh.dw / 2), Vector4(sh.up.x, sh.up.y, sh.up.z, 0) * sh.th / 2,
			Vector4(sh.across.x, sh.across.y, sh.across.z, 0) * sh.width / 2, Vector4(0, 0, 0, sh.hw))
		var o: Vector3 = sh.foot + a - sh.up * sh.th / 2
		out.append(parallelotope(m, Vector4(o.x, o.y, o.z, sh.w0 + sh.dw / 2)))
	return out

## p inside the closed mesh: its winding number by solid angles (Van Oosterom and Strackee).
static func enclosed(V: PackedVector3Array, F: PackedInt32Array, p: Vector3) -> bool:
	var s := 0.0
	for f in F.size() / 3:
		var a := V[F[3 * f]] - p
		var b := V[F[3 * f + 1]] - p
		var c := V[F[3 * f + 2]] - p
		var la := a.length()
		var lb := b.length()
		var lc := c.length()
		s += 2.0 * atan2(a.dot(b.cross(c)), la * lb * lc + a.dot(b) * lc + b.dot(c) * la + c.dot(a) * lb)
	return absf(s) > TAU

static func in_cut(bs: Array[CutRef.Body], p: Vector4) -> bool:
	for b in bs:
		var c := CutRef.cut(b, CutRef.Slice.make(p.w))
		if c.F.size() > 0 and enclosed(c.V, c.F, Vector3(p.x, p.y, p.z)):
			return true
	return false

## A third of the points anywhere in lo..hi, the rest in a random shape's box; w in lo.w..hi.w.
func points(shapes: Array, lo: Vector4, hi: Vector4, n: int) -> PackedVector4Array:
	var out := PackedVector4Array()
	for i in n:
		var a := lo
		var b := hi
		if i % 3:
			var box: AABB = shapes[rng.randi() % shapes.size()].aabb().grow(0.1)
			a = Vector4(box.position.x, box.position.y, box.position.z, lo.w)
			b = Vector4(box.end.x, box.end.y, box.end.z, hi.w)
		out.append(Vector4(rng.randf_range(a.x, b.x), rng.randf_range(a.y, b.y), rng.randf_range(a.z, b.z), rng.randf_range(a.w, b.w)))
	return out

func before_each() -> void:
	rng.seed = 11

func test_the_solid_is_inside_the_cpu_cut_of_the_same_bodies_at_200_points() -> void:
	# the pilot's MIX (y up), a box with a span in w, and a flight whose up is x with its own span a step
	var own := PackedVector2Array()
	for i in 6:
		own.append(Vector2(0.3 * i - 0.6, 0.3 * i + 0.2) if i != 3 else Space4.NONE)
	var shapes := [
		STAIR.slab(-3, -1, 0, 2, -3, -1, Vector2(-0.5, 1.5)), STAIR.flight({"foot": Vector3(-2, 0, 0), "n": 8}),
		STAIR.flight({"foot": Vector3(3, 0.5, -2), "axis": "x-", "n": 10, "w0": 0.2, "dw": 0.125, "hw": 0.3}),
		STAIR.ramp({"foot": Vector3(1, 0, 5), "axis": "z-", "len": 4.0, "rise": 1.4, "dw": 1.0, "hw": 0.3}),
		STAIR.ramp({"foot": Vector3(-4, 0, 3), "axis": "x+", "len": 3.0, "rise": 1.0}),
		Space4.Flight.new(Vector3(4, -1, 4), Vector3(0, 0, 1), Vector3(1, 0, 0), 6, 0.3, 0.2, 1.2, 0.25, own, 0.03),
	]
	var s := Space4.new()
	var bs: Array[CutRef.Body] = []
	for sh in shapes:
		s.add(sh)
		bs.append_array(bodies(sh))
	var inside := 0
	for p in points(shapes, Vector4(-6, -1, -5, -1), Vector4(6, 5, 7, 2.5), 200):
		var want := in_cut(bs, p)
		assert_eq(s.solid(p), want, "at %s" % p)
		inside += int(want)
	gut.p("mixed: %d of 200 points inside" % inside)
	assert_true(inside > 15 and inside < 185, "both answers asked: %d inside" % inside)

func test_the_chamber_colliders_load_and_the_tesseract_is_its_pack_body_cut_at_200_points() -> void:
	var s := Space4.read("res://pack/chamber.json")
	assert_not_null(s)
	assert_gt(s.shapes.size(), 100)
	var t: Pack4.Tet = Pack4.read("res://pack/chamber.glb").tets[0]
	var body := CutRef.Body.new()
	for i in t.points.size():
		body.P.append(Vector4(t.points[i].x, t.points[i].y, t.points[i].z, t.w[i]))
	body.T = t.tets
	body.N = t.hints
	var bs: Array[CutRef.Body] = [body]
	var inside := 0
	for i in 200:
		var p := Vector4(rng.randf_range(0.8, 2.2), rng.randf_range(-6.7, -5.3), rng.randf_range(0.3, 1.7), rng.randf_range(-0.3, 1.1))
		var want := in_cut(bs, p)
		assert_eq(s.solid(p), want, "at %s" % p)
		inside += int(want)
	gut.p("tesseract: %d of 200 points inside" % inside)
	assert_gt(inside, 50)

## The middle of the top of step i of the climbed flight, at w.
static func on_step(i: int, w := 0.0) -> Vector4:
	var p := FOOT + Vector3(-(i + 0.5) * RUN, 0, (i + 1) * RISE)
	return Vector4(p.x, p.y, p.z, w)

func test_he_stands_on_each_step_of_the_climbed_flight_on_its_own_w_and_on_no_other() -> void:
	var s := Space4.read("res://pack/chamber.json")
	var up := Vector3(0, 0, 1)
	for i in 23:
		var span: Vector2 = UPRIGHT.filter(func(k): return i >= k[0] and i < k[1])[0][2]
		var w := (span.x + span.y) / 2.0
		var p := on_step(i, w)
		assert_almost_eq(s.ground(p, up), p.z, 1e-4, "step %d" % i)
		assert_true(s.is_free(p, up), "step %d is not free" % i)
		# kata, the lower half on its side (to w 0.75) bars his body 0.25 before its end
		var r := s.slide_room(p, up)
		assert_almost_eq(r.y, span.y - w, 1e-4, "step %d holds ana to the end of its w" % i)
		assert_between(r.x, 0.3, w - span.x + 1e-4, "step %d holds kata within its w" % i)
		assert_false(absf(s.ground(on_step(i, span.y + 0.3), up) - p.z) < 1e-4, "step %d past its w" % i)

func test_one_query_set_on_the_chamber() -> void:
	var s := Space4.read("res://pack/chamber.json")
	var up := Vector3(0, 0, 1)
	var ps := PackedVector4Array()
	for i in 200:
		ps.append(on_step(i % 23, rng.randf_range(0.0, 6.5)) + Vector4(0, rng.randf_range(-1.2, 1.2), 0, 0))
	s.is_free(ps[0], up)
	var t0 := Time.get_ticks_usec()
	for p in ps:
		s.is_free(p, up)
		s.ground(p, up)
		s.slide_room(p, up)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / ps.size()
	gut.p("one query set (free, ground, slide_room) on the chamber: %.3f ms" % ms)
	assert_lt(ms, 2.0)
