extends GutTest
## M11 (T2176): Overturn: a wheel turns a body through w, a quarter turn a press, about its middle in (x, w) or (z, w);
## drawn as tets through the turn, colliding only at its four rests.

const UNFOLD := preload("res://rooms/unfold.gd")
const OVERTURN := preload("res://rooms/overturn.gd")
const Cost := preload("res://test/cost.gd")
const E := 1e-5
const ANGLES := [0.0, PI / 4.0, PI / 2.0, 3.0 * PI / 4.0, PI]

## The rooms' two bodies near the origin (float precision): the stub in (x, w), the flight in (z, w).
func bodies() -> Array[Wheel4.Turned]:
	return [UNFOLD.stub(Vector4.ZERO), OVERTURN.flight(Vector3.ZERO)]

## Its pieces' tets with every point (and outward hint) turned by a about its middle.
static func turned(t: Wheel4.Turned, a: float) -> Array[CutRef.Body]:
	var r := Wheel4.rotation(t.axis, a)
	var out: Array[CutRef.Body] = []
	for b in t.bodies():
		var tb := CutRef.Body.new()
		for p in b.P:
			tb.P.append(t.mid + r * (p - t.mid))
		tb.T = b.T
		for n in b.N:
			tb.N.append(r * n)
		out.append(tb)
	return out

func test_the_turned_body_equals_cut_ref_s_cut_of_the_rotated_tets_at_0_45_90_135_180() -> void:
	for t in bodies():
		for a in ANGLES:
			t.angle = a
			for w in [t.mid.w, t.mid.w + 0.13]:
				var sl := CutRef.Slice.make(w)
				var got := t.cut(sl)
				var ref := turned(t, a)
				var n := 0
				for j in ref.size():
					var want := CutRef.cut(ref[j], sl)
					assert_eq(got[j].V.size(), want.V.size(), "axis %d at %.0f deg, w %.2f, piece %d" % [t.axis, rad_to_deg(a), w, j])
					assert_eq(got[j].F, want.F)
					for i in mini(got[j].V.size(), want.V.size()):
						assert_almost_eq(got[j].V[i], want.V[i], Vector3.ONE * E)
					n += want.F.size()
				assert_gt(n, 0, "axis %d at %.0f deg: something is cut" % [t.axis, rad_to_deg(a)])

## The x length of the solid pieces' cut.
static func length_x(t: Wheel4.Turned, cuts: Array[Dictionary]) -> float:
	var lo := INF
	var hi := -INF
	for j in cuts.size():
		if t.pieces[j][3]:
			for p in cuts[j].V:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
	return hi - lo

func test_at_90_the_bridge_s_cut_is_3_m_long_from_a_0_4_m_stub() -> void:
	var t := bodies()[0]
	var sl := CutRef.Slice.make(t.mid.w)
	var lengths := []
	for a in ANGLES.slice(0, 3):
		t.angle = a
		lengths.append(length_x(t, t.cut(sl)))
	gut.p("unfold: the stub's cut %.3f / %.3f / %.3f m at 0 / 45 / 90 deg" % lengths)
	assert_almost_eq(lengths[0], 0.4, E, "a 0.4 m stub at rest")
	assert_almost_eq(lengths[1], 0.4 / cos(PI / 4.0), E, "it lengthens with the wheel")
	assert_almost_eq(lengths[2], 3.0, E, "a 3 m bridge at a quarter turn")
	t.angle = PI / 2.0
	for c in t.cut(CutRef.Slice.make(t.mid.w + 0.25)):
		assert_eq(c.F.size(), 0, "the bridge is thin along w: gone 0.25 off")

## A point set as sorted rounded keys.
static func keys(cuts: Array, mirror_z := INF) -> Array:
	var out := []
	for c in cuts:
		for p in c.V:
			var q: Vector3 = p
			if mirror_z != INF:
				q.z = 2.0 * mirror_z - q.z
			out.append(Vector3i((q / E * 0.5).round()))
	out.sort()
	return out

func test_at_180_the_flight_is_its_mirror_in_z() -> void:
	var t := bodies()[1]
	var sl := CutRef.Slice.make(t.mid.w)
	t.angle = 0.0
	var up := t.cut(sl)
	t.angle = PI
	var over := t.cut(sl)
	assert_eq(keys(over).size(), keys(up).size())
	var a := keys(over)
	var b := keys(up, t.mid.z)
	var off := 0
	for i in a.size():
		if (a[i] - b[i]).abs() > Vector3i.ONE:
			off += 1
	assert_eq(off, 0, "points off the mirror")

## Ray parity: p inside the closed mesh (a skewed ray, so no edge is hit square on).
static func inside(c: Dictionary, p: Vector3) -> bool:
	var d := Vector3(1.0, 0.0137, 0.0071).normalized()
	var n := 0
	for f in c.F.size() / 3:
		var a: Vector3 = c.V[c.F[3 * f]]
		var e1: Vector3 = c.V[c.F[3 * f + 1]] - a
		var e2: Vector3 = c.V[c.F[3 * f + 2]] - a
		var h := d.cross(e2)
		var det := e1.dot(h)
		if absf(det) < 1e-12:
			continue
		var s := p - a
		var u := s.dot(h) / det
		var q := s.cross(e1)
		var v := d.dot(q) / det
		if u < 0.0 or v < 0.0 or u + v > 1.0:
			continue
		if e2.dot(q) / det > 0.0:
			n += 1
	return n % 2 == 1

## p lies within m of a face of a box (or outside all and within m of one).
static func near_face(boxes: Array, p: Vector4, m: float) -> bool:
	for b in boxes:
		for i in 4:
			if absf(p[i] - b.lo[i]) < m or absf(p[i] - b.hi[i]) < m:
				return true
	return false

func test_rest_colliders_equal_the_cut_on_200_points_at_each_rest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2176
	for t in bodies():
		for k in 4:
			t.angle = k * PI / 2.0
			var shapes := t.rest_shapes(k)
			var boxes := t.rest_boxes(k)
			var lo: Vector4 = boxes[0].lo
			var hi: Vector4 = boxes[0].hi
			for b in boxes:
				lo = lo.min(b.lo)
				hi = hi.max(b.hi)
			lo -= Vector4.ONE * 0.1
			hi += Vector4.ONE * 0.1
			var solid := []
			for j in t.pieces.size():
				if t.pieces[j][3]:
					solid.append(j)
			var hits := 0
			var n := 0
			while n < 200:
				var p := Vector4(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y), rng.randf_range(lo.z, hi.z), rng.randf_range(lo.w, hi.w))
				if near_face(boxes, p, 1e-3):
					continue
				n += 1
				var col := false
				for sh in shapes:
					col = col or sh.solid(p)
				var cuts := t.cut(CutRef.Slice.make(p.w))
				var cut := false
				for j in solid:
					cut = cut or inside(cuts[j], Vector3(p.x, p.y, p.z))
				assert_eq(col, cut, "axis %d rest %d at %s" % [t.axis, k, p])
				hits += int(col)
			assert_between(hits, 10, 190, "axis %d rest %d: points both in and out (%d in)" % [t.axis, k, hits])
	var hung := bodies()[1].rest_shapes(2)[0] as Space4.Flight
	assert_eq(hung.up, Vector3(0, 0, -1), "at the half turn the flight's up is the opposite: the flip walks it")

## Him walked to the room's wheel and turned to it.
func at_wheel(room: Room4) -> Walker4:
	return room.play(room.path.slice(0, 2))

func test_a_refused_turn_leaves_all_as_it_was() -> void:
	var room: Room4 = UNFOLD.new()
	var w := at_wheel(room)
	var s := room.space()
	var rock := Space4.Box.new(Vector4(UNFOLD.X0 + 5.0, -0.5, -0.4, -0.1), Vector4(UNFOLD.X0 + 5.5, 0.5, 0.0, 0.1))
	s.add(rock)
	var shapes := s.shapes.duplicate()
	var feet := w.feet
	room.play([[{"use": true, "slide": 1.0}, 1], [{"use": true}, 60]], Callable(), w)
	assert_has(w.events, "refused")
	assert_does_not_have(w.events, "wheel")
	assert_eq(room.wheel.rest, 0)
	assert_eq(room.wheel.body.angle, 0.0)
	assert_eq(s.shapes, shapes)
	assert_eq(w.feet, feet)
	s.remove(rock)
	# standing on it: refused; beside it on the ledge: not
	var over: Room4 = OVERTURN.new()
	var v := over.walker()
	v.place(Vector4(OVERTURN.EDGE + 0.2, 0, OVERTURN.RISE, 0))
	assert_true(Wheel4.refuses(over.wheel, v, 1), "he stands on the flight")
	v.place(Vector4(OVERTURN.EDGE - 0.5, 0, 0, 0))
	assert_false(Wheel4.refuses(over.wheel, v, 1), "he stands on the ledge")

func test_both_rooms_paths_end_out_without_the_wheel_they_do_not() -> void:
	for room in [UNFOLD.new(), OVERTURN.new()]:
		var s: Space4 = room.space()
		var w: Walker4 = room.play(room.path, func(v: Walker4) -> void: assert_true(s.is_free(v.feet, v.up), "%s: in rock at %s" % [room.id, v.feet]))
		assert_true(room.out(w), "%s: not out at %s" % [room.id, w.feet])
		assert_has(w.events, "wheel")
		var none: Array = room.path.map(func(p: Array) -> Array: return [p[0].merged({"use": false}, true), p[1]])
		assert_false(room.out(room.play(none)), "%s: out without the wheel" % room.id)
		var rest: Array = room.path.map(func(p: Array) -> Array: return [p[0].merged({"slide": 0.0}, true), p[1]])
		assert_false(room.out(room.play(rest)), "%s: out with F alone" % room.id)
	var over: Room4 = OVERTURN.new()
	var w := over.play(over.path)
	assert_eq(w.events.count("turn"), 2, "flipped onto the hung flight and back down by the door")

func test_a_quarter_turn_is_0_8_s_eased_in_step_with_the_wheel_under_1_ms_a_tick() -> void:
	var room: Room4 = UNFOLD.new()
	var w := at_wheel(room)
	var m := room.mech()
	var angles := []
	var us := []
	for t in 60:
		var i := Intent.new()
		i.use = true
		i.slide = 1.0
		var t0 := Time.get_ticks_usec()
		m.before(w, i)
		w.tick(i)
		m.step(w, i)
		us.append(Time.get_ticks_usec() - t0)
		angles.append(room.wheel.body.angle)
	gut.p("wheel: a turning tick %d..%d us" % [us.min(), us.max()])
	var n := roundi(Wheel4.TIME * Walker4.HZ)
	assert_almost_eq(angles[n / 2 - 1], PI / 4.0, 0.02, "half way at half the time")
	assert_lt(angles[n - 2], PI / 2.0, "still turning a tick before")
	assert_almost_eq(angles[n - 1], PI / 2.0, 1e-6, "a quarter turn in 0.8 s")
	assert_eq(room.wheel.rest, 1)
	assert_eq(angles[-1], PI / 2.0, "held E turns it once a press")
	for k in angles.size() - 1:
		assert_true(angles[k + 1] >= angles[k], "the stub never swings back on the way")
	var least := Cost.least(func() -> float:
		var r: Room4 = UNFOLD.new()
		var rw := at_wheel(r)
		var rm := r.mech()
		var top := 0
		for t in 60:
			var i := Intent.new()
			i.use = true
			i.slide = 1.0
			var t0 := Time.get_ticks_usec()
			rm.before(rw, i)
			rw.tick(i)
			rm.step(rw, i)
			top = maxi(top, Time.get_ticks_usec() - t0)
		return top)
	gut.p("wheel: the dearest turning tick %.0f us least, quiet-scaled" % least)
	assert_lt(least, 1000.0, "the turn costs under 1 ms a tick")
	# back: the slide the other way
	room.play([[{"use": true}, 1], [{"use": true, "slide": -1.0}, 1], [{"use": true}, 50]], Callable(), w)
	assert_eq(room.wheel.rest, 0)
	assert_almost_eq(room.wheel.body.angle, 0.0, 1e-6, "turned back: a stub again")

func test_same_intents_twice_same_hash() -> void:
	for room in [UNFOLD.new(), OVERTURN.new()]:
		var a: int = room.play(room.path).state_hash()
		var b: int = room.play(room.path).state_hash()
		assert_eq(a, b, room.id)

func test_the_card_says_what_f_and_the_slide_do_at_a_wheel() -> void:
	for room in [UNFOLD.new(), OVERTURN.new()]:
		var card := {}
		for k in Hub.keys(room):
			card[k[0]] = k[1]
		assert_has(card, "F", room.id)
		assert_has(card, "E / Q", room.id)
		assert_string_contains(card.F, "wheel")
