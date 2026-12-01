extends GutTest
## M8 (T2166): Far shadow: a thick light lights many rooms at once; what stands in it within its reach along w throws
## its shadow into his; a seal in the shaft holds its door shut while lit.

const SEAL := preload("res://rooms/seal.gd")
const E := 1e-6
## A light 6 m over a floor point, a caster 2 m up between them.
const LIGHT := Vector3(0, 0, 6)
const TO := Vector3(0, 0, 0)
const REACH := 1.5
## Ticks that settle a door (0.8 s and a margin).
const SETTLE := 60

var space: Space4

func before_each() -> void:
	space = Space4.new()
	space.add_slab(Vector3(-10, -10, -1), Vector3(10, 10, 0))

## A caster 2 m up over the floor point, its w span 0.2 wide about c.
func _caster(c: float, x := 0.0) -> Space4.Box:
	return Space4.Box.new(Vector4(x - 0.5, -0.5, 2.0, c - 0.1), Vector4(x + 0.5, 0.5, 2.3, c + 0.1))

func test_shaded_at_5_caster_offsets_inside_the_reach_yes_past_it_no() -> void:
	assert_false(space.shaded(LIGHT, TO, 0.0, REACH), "the floor it lies on shades nothing")
	# the caster's nearest w from the slice: 0, 0.7, 1.39, 1.51, 2.4 (reach 1.5), both sides
	for c in [[0.1, true], [0.8, true], [1.49, true], [1.61, false], [2.5, false]]:
		for side in [1.0, -1.0]:
			before_each()
			space.add(_caster(side * c[0]))
			assert_eq(space.shaded(LIGHT, TO, 0.0, REACH), c[1], "caster at w %.2f" % (side * c[0]))
	before_each()
	space.add(_caster(0.1, 3.0))
	assert_false(space.shaded(LIGHT, TO, 0.0, REACH), "off the segment")
	# a loose body's caster moves with its shift
	before_each()
	var b := Body4.new([], [_caster(2.5)])
	b.add_to(space)
	assert_false(space.shaded(LIGHT, TO, 0.0, REACH))
	b.shift = -1.3
	assert_true(space.shaded(LIGHT, TO, 0.0, REACH), "carried to 1.2")
	assert_false(space.shaded(LIGHT, TO, 0.0, REACH, {b.parts[0]: true}), "skipped")

func test_shaded_by_a_flight_s_step_on_its_own_span() -> void:
	space.add(Space4.Flight.new(Vector3(-1, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 4, 0.5, 0.25, 1.0, 0.25,
		PackedVector2Array([Vector2(5, 6), Vector2(5, 6), Vector2(0.9, 1.4), Vector2(5, 6)])))
	# the light's ray to the floor point meets step 2 (x 0..0.5 from the foot at -1)
	assert_true(space.shaded(LIGHT, Vector3(0.2, 0, 0), 0.0, REACH), "step 2 at w 0.9")
	assert_false(space.shaded(LIGHT, Vector3(0.2, 0, 0), -1.0, REACH), "1.9 from the slice")

func test_a_twin_is_cut_where_its_body_is_whole_and_shown_only_off_the_span_within_the_reach() -> void:
	var lofts: Array = Pack4.read("res://pack/chamber.glb").lofts.filter(func(lo: Pack4.Loft) -> bool:
		return lo.drawn and (lo.span.x > -Lamp4.ALL or lo.span.y < Lamp4.ALL))
	assert_gt(lofts.size(), 2, "narrow lofts in the chamber")
	var worst := 0.0
	for lo: Pack4.Loft in lofts:
		for shift in [0.0, -1.4]:
			for d in [0.001, 0.5, 1.4]:
				for edge in [lo.span.x, lo.span.y]:
					var slice: float = edge + shift + (d if edge == lo.span.y else -d)
					var twin := Shade4.twin_shift(lo.span, slice, shift)
					var a := Loft4.cut(lo, slice - twin)
					var b := Loft4.cut(lo, edge)
					assert_eq(a.size(), b.size(), "%s: the twin is cut" % lo.name)
					for i in a.size():
						worst = maxf(worst, a[i].distance_to(b[i]))
					assert_true(Shade4.shown(lo.span, slice - shift, REACH), "%s %.3f off" % [lo.name, d])
		var mid := (lo.span.x + lo.span.y) / 2.0
		assert_false(Shade4.shown(lo.span, mid, REACH), "%s in its span: the body casts its own" % lo.name)
		assert_false(Shade4.shown(lo.span, lo.span.y + REACH + 0.01, REACH), "%s past the reach" % lo.name)
	gut.p("shade: twin vs body at the span's edge, worst %.6f m" % worst)
	assert_lt(worst, 1e-3)

## A seal under the light, its door a body on w -0.5..0.5 in a wall 3 m off.
func _seal() -> Seal4.Mark:
	var door := Body4.new([], [Space4.Box.new(Vector4(3.0, -0.6, 0, -0.5), Vector4(3.3, 0.6, 2.4, 0.5))])
	door.banded = false
	door.add_to(space)
	var m := Seal4.Mark.new(TO, 0.0, Vector4(LIGHT.x, LIGHT.y, LIGHT.z, 0.0), REACH, door)
	space.seals.append(m)
	return m

func _play(w: Walker4, n: int) -> void:
	var s := Seal4.new()
	for t in n:
		var i := Intent.new()
		w.tick(i)
		s.step(w, i)

func test_a_lit_seal_holds_its_door_shut_a_shaded_one_opens_it_and_it_closes_when_lit_again() -> void:
	var m := _seal()
	var slab := Body4.new([], [_caster(2.6)])
	slab.add_to(space)
	var w := Walker4.new(space, Vector4(-3, 0, 0, 0), Vector3(0, 0, 1))
	var way := Vector4(3.15, 0, 0, 0)
	_play(w, SETTLE)
	assert_true(m.lit, "lit with the slab at 2.6")
	assert_almost_eq(m.door.shift, 0.0, E)
	assert_false(space.is_free(way, Vector3(0, 0, 1)), "shut")
	var stir := Light4.stir
	slab.shift = -1.4
	_play(w, 24)
	assert_false(m.lit, "shaded with the slab at 1.2")
	assert_almost_eq(m.door.shift, m.open / 2.0, 1e-4, "half open at 0.4 s")
	assert_eq(Light4.stir, stir + 24, "a stir a tick the door moved")
	_play(w, SETTLE)
	assert_almost_eq(m.door.shift, m.open, E)
	assert_true(space.is_free(way, Vector3(0, 0, 1)), "open")
	slab.shift = 0.0
	_play(w, SETTLE)
	assert_true(m.lit)
	assert_false(space.is_free(way, Vector3(0, 0, 1)), "shut again")

func test_a_door_never_closes_on_him() -> void:
	var m := _seal()
	m.door.shift = m.open
	var w := Walker4.new(space, Vector4(3.15, 0, 0, 0), Vector3(0, 0, 1))
	_play(w, SETTLE)
	assert_true(m.lit)
	assert_true(space.is_free(w.feet, w.up), "he stands in the doorway")
	assert_gt(m.door.shift, 0.3, "it waits for him")
	w.place(Vector4(-3, 0, 0, 0))
	_play(w, SETTLE)
	assert_almost_eq(m.door.shift, 0.0, E, "shut once he is out of it")

func test_growth_counts_a_shaded_place_as_dark() -> void:
	var root := Growth4.root("post", Vector4(5.0, -0.15, 0.01, -0.25), Vector4(5.3, 0.15, 2.9, 0.25), 1, -1.0)
	root.add_to(space)
	var w := Walker4.new(space, Vector4(3.0, 0, 0, 0), Vector3(0, 0, 1))
	var g := Growth4.new()
	g.lit = true
	# a pillar of stone between his lamp and the root, beside his slice within the lamp's reach
	var pillar := Body4.new([], [Space4.Box.new(Vector4(4.0, -1.0, 0.0, 0.1), Vector4(4.4, 1.0, 3.0, 0.2))])
	pillar.banded = false
	pillar.add_to(space)
	_grow(w, g, 90)
	assert_almost_eq(root.shift, 0.0, E, "in the pillar's shadow: dark, it stays home")
	pillar.shift = 1.0
	_grow(w, g, 90)
	assert_almost_eq(root.shift, root.aside, E, "the pillar gone past the reach: lit, aside")
	# a flame holds it aside until a body's shadow falls on its home: then it comes back
	g.lit = false
	root.kept = false
	Growth4.keep(space, Vector4(5.15, 3.0, 2.0, 0.0), 1.5)
	assert_true(root.kept)
	_grow(w, g, 90)
	assert_almost_eq(root.shift, root.aside, E, "kept by the flame")
	var screen := Body4.new([], [Space4.Box.new(Vector4(4.5, 1.5, 0.0, 2.0), Vector4(5.8, 1.7, 3.0, 2.3))])
	screen.banded = false
	screen.add_to(space)
	screen.shift = -1.0
	_grow(w, g, 90)
	assert_false(root.kept, "a screen carried into the flame's light")
	assert_almost_eq(root.shift, 0.0, E, "shaded: it comes home")

func _grow(w: Walker4, g: Growth4, n: int) -> void:
	for t in n:
		var i := Intent.new()
		g.before(w, i)
		w.tick(i)
		g.step(w, i)

func test_the_room_teaches_a_flight_s_shadow_lies_on_the_empty_floor_at_w_0() -> void:
	var room: Room4 = SEAL.new()
	var s := room.space()
	var light := Vector3(SEAL.SHAFT[0].x, SEAL.SHAFT[0].y, SEAL.SHAFT[0].z)
	var teeth := 0
	for i in 31:
		for j in 23:
			var p := Vector3(SEAL.X0 + 4.0 + 0.1 * i, 0.6 + 0.1 * j, 0.0)
			if s.shaded(light, p, 0.0, SEAL.SHAFT[3]):
				teeth += 1
				assert_false(s.shaded(light, p, 0.0, Space4.BODY), "nothing in his slice casts it at %s" % p)
	assert_gt(teeth, 100, "the flight's shadow on the floor")

func test_the_seal_room_s_path_ends_out_and_not_without_the_carry() -> void:
	var room: Room4 = SEAL.new()
	var s := room.space()
	var shut := [0]
	var w := room.play(room.path, func(v: Walker4) -> void:
		assert_true(s.is_free(v.feet, v.up), "in rock at %s" % v.feet)
		shut[0] += int(room.seal.lit))
	assert_true(room.out(w), "not out, at %s" % w.feet)
	assert_eq(w.fell, 0)
	assert_gt(shut[0], 0, "the seal was lit at first")
	assert_false(room.seal.lit, "shaded at the end")
	var p := room.path.map(func(q: Array) -> Array: return [q[0].merged({"use": false}, true), q[1]])
	w = room.play(p)
	assert_false(room.out(w), "out without the carry, at %s" % w.feet)
	assert_true(room.seal.lit)
	var hashes := []
	for k in 2:
		w = room.play(room.path)
		hashes.append(hash([w.state_hash(), s.bodies.map(func(b: Body4) -> float: return b.shift)]))
	assert_eq(hashes[0], hashes[1], "same intents, same hash")

func test_a_seal_tick_costs_at_most_0_1_ms() -> void:
	var room: Room4 = SEAL.new()
	var w := room.walker()
	var g := Seal4.new()
	var us := 0
	for t in 60:
		var i := Intent.new()
		var t0 := Time.get_ticks_usec()
		g.step(w, i)
		us += Time.get_ticks_usec() - t0
	gut.p("seal: %.1f us a tick" % (us / 60.0))
	assert_lt(us / 60.0, 100.0)
